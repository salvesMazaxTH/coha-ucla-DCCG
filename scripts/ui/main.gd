extends Control
## Table screen: menu, board rendering, input state machine, AI driver,
## hot-seat pass screen and the full-screen card summary overlay.

@export var ucla35_frontend := false
const UCLA35_BOARD := preload("res://scenes/ucla35_board.tscn")
const UCLA35_OPENING := preload("res://scripts/ucla35/opening_match.gd")
const UCLA35_PREBUILTS := preload("res://data/ucla35/prebuilts.json")
const UCLA35_FORMATION_PREBUILTS := "res://data/ucla35/formation_prebuilts.json"
const UCLA35_FORMATION_PREFIX := "ucla35:formation:"
const UCLA35_LOCAL_DECKS := preload("res://scripts/ucla35/local_deck_builder.gd")
const UCLA35_DECK_STORE := preload("res://scripts/ucla35/native_deck_store.gd")
var _ucla35_deck_store: DeckStore
var _ucla35_board: Control
var _ucla35_builder: Control
var _ucla35_catalog_overlay: Control
var _ucla35_deck_pair: Array[String] = []
var _ucla35_series: RefCounted
var _ucla35_vs_ai := true
const ONLINE35 := preload("res://scripts/ucla35/online_wire.gd")
var _ucla35_online_game := -1
var _ucla35_online_series: Dictionary = {}

const CommanderWordingScript = preload("res://scripts/ui/commander_wording.gd")
const ProvocationWarningScript = preload("res://scripts/ui/provocation_warning.gd")
const AttackArrowScript = preload("res://scripts/ui/attack_arrow.gd")
const CombatRowLayoutScript = preload("res://scripts/ui/combat_row_layout.gd")

const ChronicleRowScript = preload("res://scripts/ui/chronicle_row.gd")
const ChroniclePanelScript = preload("res://scripts/ui/chronicle_panel.gd")
const ManaOrbHudScript = preload("res://scripts/ui/mana_orb_hud.gd")
const ChronicleSceneScript = preload("res://scripts/ui/chronicle_scene.gd")
const FxLibraryScript = preload("res://scripts/ui/fx_library.gd")
const FxShotsScript = preload("res://scripts/ui/fx_shots.gd")
const FxCastsScript = preload("res://scripts/ui/fx_casts.gd")
const ChronicleLogScript = preload("res://scripts/ui/chronicle_log.gd")
const TableAnimatorScript = preload("res://scripts/ui/table_animator.gd")
const TableOverlaysScript = preload("res://scripts/ui/table_overlays.gd")
const IllustratedChoicePrompt = preload("res://scripts/ui/illustrated_choice_prompt.gd")
const OptionalEffectPrompt = preload("res://scripts/ui/optional_effect_prompt.gd")
const MatchSeries = preload("res://scripts/engine/match_series.gd")
const MenuScreensScript = preload("res://scripts/ui/menu_screens.gd")
const DevToolsPanelScript = preload("res://scripts/ui/dev_tools_panel.gd")

const SEL := Color("#ffd23f")
const TARGET := Color("#ff5050")
const OK := Color("#4dff88")
const ICE := FxLibraryScript.ICE
## An exhausted (tapped) unit lies sideways on the table, like a tapped Magic card.
const TAPPED_TILT_DEGREES := 90.0
## A tapped card shrinks only a little: lying down it is wider than its cell, so on a crowded row
## it overlaps its neighbours a bit instead of turning tiny.
const TAPPED_MIN_SCALE := 0.85
## A tapped unit steps forward: its front edge sits this many pixels closer to the middle of the table
## than the front edge of the standing units, so "the cards in the front line" are the ones that can be attacked.
const TAPPED_FRONT_ADVANCE := 26.0
const TAPPED_FRONT_ADVANCE_PHONE := 16.0 # the phone lanes are taller, so tapped cards stop sooner before the divider
const COL_W := 232.0 ## right HUD column width
const STAGE_H := 1034.0
const BOT := 134.0 ## extra stage height under the boards: room for the Leader plate between the board and the hand
const STAGE_MAX_W := 2100.0
var stage_w := 1600.0 ## logical width: 1600 or wider, follows the window aspect
var col_x := 1352.0
var lane_cx := 882.0
var _deck_watch_states := { } ## player -> watched-card state last render ("waiting"/"ready"/"blocked")
var deck_piles := { } ## player -> LeaderView.DeckPile: each deck, drawn by the right edge of the table (see _render_piles)
var graveyard_piles := { } ## player -> GraveyardPile: each graveyard, a face-up pile right beside its deck
var motes: CPUParticles2D

const OnceTurnTracker = preload("res://scripts/ui/once_turn_tracker.gd")
const ArtifactRailScript = preload("res://scripts/ui/artifact_rail.gd")
const ArtifactGridScript = preload("res://scripts/ui/artifact_grid.gd")
var artifact_grid: ArtifactGridScript
var _artifact_rails := {}

var g: GameState
var vs_ai := true
var viewer := 0 ## whose perspective is drawn
var pending_pass := false
var _over_from := -1 ## index in layer of the first game-over node (-1 = none this frame)
const KO_OVERLAY_DELAY := 0.7 ## the result screen shows this long after the Leader's last hit
var leader_ko_time := -1.0 ## time of the last Leader HP change in the current animation
var net: NetClient ## online match link (null offline)
var dev_mode_enabled := false
var dev_tools_panel: DevToolsPanel
var deck_builder: DeckBuilder ## the "MEUS DECKS" screen while it is open
var menu_screen_showing := false ## the title screen (entry or full menu) is what is on screen now
var online := false
var opp_online := true
var join_slots: Label ## the room-code display of the join screen; null on every other screen (the keyboard types into it)
var hub_stats_refresh_at := -30000
var hub_scroll: ScrollContainer ## the deck hub's scrolling gallery (null/freed outside the hub)
var _fps_counter: Label
var _fps_counter_visible := false
var _perf_diagnostics := false
var _fps_sample_seconds := 0.0
var _fps_sample_frames := 0

# input state
var picked: Array = [] ## discard selection
var combat_arrows: Array = []
var _subtract_combat_damage := false
var targeting := { } ## {"kind": hand|incarnation|ability|enter|block, "uid": int, "spec": String}

var chronicle_log: ChronicleLog ## match history data: text lines and structured Chronicle entries
var _chronicle_seen_seq := 0 ## entries up to this number were already drawn once (newer ones glow as they appear)
var _chronicle_list_rect := Rect2() ## where the Chronicle list is on the stage (empty when it is not drawn)
var chronicle_scene: ChronicleScene ## the big panel that replays a hovered Chronicle row beside the list
var _chronicle_rows_box: VBoxContainer ## holds the ChronicleRow nodes of the current screen
## Match-table panels that stay alive between redraws (only their changes are drawn again). They sit
## right below `layer`, so veils and windows of the layer still cover them. Emptied off the match table.
var table_panels: Control
var chronicle_panel: ChroniclePanel
var _keep_table_panels := false ## set by _render_now: the clear_table it calls keeps the panels
## Cards, Leaders, piles and buttons of the match table kept between redraws (see table_keeper.gd).
var table_keeper := TableKeeper.new()
var _layer_is_match_table := false ## the current `layer` was drawn by _render_now, so its pieces can be kept
const TABLE_DECORATION := "table_decoration" ## meta of tags and badges added on top of a kept piece
var bg: TextureRect ## table surface, baked once into bg_vp (the live shader was too heavy for weak phones)
var bg_vp: SubViewport
var bg_rect: ColorRect
var bg_mat: ShaderMaterial
var table: TableView
var layer: Control
var overlay: Control
var search_overlay: Control
## A "choose one" window shown only on this client (nothing is sent to the server until an option is picked):
## {"title": String, "subtitle": String, "options": [{"title", "detail", "enabled", "reason", "callback"}]}
## Empty when closed. Built by _open_option_prompt and drawn by _render_option_prompt.
var option_prompt := { }
var grave_view: Control ## graveyard viewer (child of Main, outlives render_table)
var decklist_view: DecklistView ## a deck's card list, opened from the deck selection hub (child of Main)
var concede_view: Control ## "concede?" confirmation (child of Main, outlives render_table)
var conceded := -1 ## player who gave up this match (-1 = nobody); only used for the game-over text
var finger_press_position := Vector2.ZERO ## where the current touch began
var finger_is_swiping := false ## true once the current touch moved past SWIPE_START_DISTANCE
var views := { } ## uid (or "cmd<p>") -> Control on screen, for animations
var _locked_hand_uids := { } ## hand card uid -> true if it was chained (play restriction) in the previous render
const LOCK_STAGGER_SECONDS := 0.07 ## delay between the chain lock-ins of cards locked at the same moment
const MAX_LOCK_SOUNDS := 4 ## a full hand locking at once plays at most this many clanks
var hand_uids := { } ## viewer's hand cards in the current render
var enemy_hand_backs := {} ## uid -> hand view (back or revealed), kept apart from targetable views
var enemy_hand_count: Label
var entry_interdiction_badges := {} ## player -> public ward counter in the current render
const HandLimitWarningScript = preload("res://scripts/ui/hand_limit_warning.gd")
var _hand_limit_warning: Control
var _hand_limit_display_count := 0
var hint_text := "" ## the tip pill fades out after a few seconds and returns when the player seems lost
var hint_since := 0
var hint_until := 0
var last_input_ms := 0
var hint_pill: Control
var aim_arrow: AimArrow ## targeting arrow from the source to the pointer
var aim_drag := false ## the press that started aiming is still held: releasing on a target fires
var aim_start := Vector2.ZERO
var aim_src := Vector2.ZERO ## global source point (leader gem, command card)
var _aim_drag_view: CardView
var fx: Control ## persistent layer above the table: ghosts, floats, embers
var fx_library: FxLibrary ## card flights, combat effects and glow primitives (moved out of this file)
var fx_shots: FxShots ## projectile / slash / boon shot pipeline, built on fx_library
var menu_screens: MenuScreens ## title menu, deck hub, online room screens and deck list (moved out of this file)
var table_overlays: TableOverlays ## card overlay, pause menu, graveyard viewer and search reveal (moved out of this file)
var table_animator: TableAnimator ## plays each batch of events on the table (moved out of this file)
var fx_leader_death: FxLeaderDeath ## what plays when a Leader dies, before the result screen
var fx_executions: FxExecutions ## executions with a look of their own (a card's "execution_style")
var fx_summons: FxSummons ## summons with an entrance of their own (a card's "summon_style")
var fx_casts: FxCasts ## cast animations of spells and area triggers (a wall of fire, a flood...), built on fx_library
var ai_timer: Timer
var _stack_hold_timer_sid := 0
## Animations are never cut short: while one is still playing, the next batch of events waits here
## (the engine has already applied it; only the showing is postponed) and plays when the table settles.
var _animation_busy_until_ms := 0
var _waiting_event_batches: Array = [] ## each entry is one Array of events, in the order they happened
var _waiting_events_timer: Timer
## While the table is busy (see _table_busy) the engine may already be ahead of what the screen shows,
## so redrawing would spoil the future (a unit that dies in the waiting batch would vanish before its
## fight is shown). render_table only takes note, and the redraw happens once the table settles.
var _render_when_settled := false
## Clicks given while the table is busy are not judged against a screen that is out of date: each one
## waits here, in order, and runs once the last animation has ended (the player's "next move" buffer).
var _queued_inputs: Array[Callable] = []

## "PASSAR TUDO" is a switch. Turning it on waits PASS_ALL_UNDO_SECONDS on this screen first (a misclick is
## undone with no network and no race); turning it off, and the real turning on, are confirmed by the server.
const PASS_ALL_UNDO_SECONDS := 1.5
const PASS_ALL_SERVER_TIMEOUT_SECONDS := 4.0
var _pass_all_arming := false ## inside the undo window: nothing was sent yet
var _pass_all_arming_id := 0 ## tells an old undo timer from the current one
var _pass_all_waiting_for_server := false ## sent, but the snapshot has not shown the new state yet
var _pass_all_expected_state := false ## what the snapshot should show when the server has answered
var _replaying_queued_inputs := false ## true while _run_queued_inputs is running them
## Fires when the animation that is playing now ends, to redraw and run the waiting clicks.
var _settle_timer: Timer
## A unit picked to attack while the table was busy (its click is still waiting in _queued_inputs):
## an arrow already follows the pointer from it, so the player sees the pick counted. 0 = none.

var _hand_views_in_order: Array = [] ## the viewer's hand cards, left to right, from the last render


## "Modo leve": renders at the 1600x900 base size and upscales (fewer pixels, softer text).
func apply_light_mode(on: bool, save := false) -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if on else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if save:
		var cf := ConfigFile.new()
		cf.load("user://settings.cfg") # keep the other settings (sound, music, auto-pass) in the file
		cf.set_value("ui", "light", on)
		cf.save("user://settings.cfg")


## Phones default to light mode until the player picks one explicitly.
func is_light_mode_on() -> bool:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") != Error.OK:
		return _is_phone()
	return bool(cf.get_value("ui", "light", _is_phone()))


## "Auto-passe": the engine skips priority windows where you have nothing legal to do.
func _auto_pass_on() -> bool:
	var cf := ConfigFile.new()
	return cf.load("user://settings.cfg") != Error.OK or bool(cf.get_value("game", "auto_pass", true))


func _set_auto_pass(on: bool) -> void:
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	cf.set_value("game", "auto_pass", on)
	cf.save("user://settings.cfg")
	if g == null:
		return
	if g is RemoteState:
		(g as RemoteState).set_auto_pass(viewer, on)
		return
	var ev := []
	for i in 2:
		if not is_ai(i):
			ev += g.set_auto_pass(i, on)
	if on and not ev.is_empty():
		for e in ev:
			chronicle_log.log_event(e)
		_show_events(ev)
	else:
		render_table()


func _is_phone() -> bool:
	return (
		OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
		or (OS.has_feature("web") and DisplayServer.is_touchscreen_available())
	)


## Board unit cards are bigger on phones (the lanes have spare width and the stat numbers get too small).
## The Leaders and the divider stay put, so the phone lanes start a little higher to fit the taller card.
func board_card_scale() -> float:
	return 1.3 if _is_phone() else 1.15


func board_lane_y(player: int) -> float:
	var on_phone := _is_phone()
	if player == viewer:
		return 438.0 if on_phone else 460.0
	return 152.0 if on_phone else 172.0


func _ready() -> void:
	dev_mode_enabled = DeckDB.development_mode_enabled()
	# Main covers the whole stage: with the default STOP filter it swallowed every press on empty
	# table, so `_unhandled_input` (tap outside / right click cancels an aim) never saw it
	mouse_filter = Control.MOUSE_FILTER_PASS
	fx_library = FxLibraryScript.new(self)
	fx_shots = FxShotsScript.new(self, fx_library)
	fx_casts = FxCastsScript.new(self, fx_library)
	fx_leader_death = FxLeaderDeath.new(self, fx_library)
	fx_executions = FxExecutions.new(self, fx_library)
	fx_summons = FxSummons.new(self, fx_library)
	table_animator = TableAnimatorScript.new(self, fx_library, fx_shots, fx_casts)
	chronicle_log = ChronicleLogScript.new(self)
	table_overlays = TableOverlaysScript.new(self)
	menu_screens = MenuScreensScript.new(self)
	# the logical screen is as tall as the stage, so a 16:9 window shows all of it (not a cropped middle)
	get_window().content_scale_size = Vector2i(1600, int(STAGE_H))
	apply_light_mode(is_light_mode_on())
	dev_tools_panel = DevToolsPanelScript.new()
	dev_tools_panel.action_requested.connect(_on_dev_tool_action)
	dev_tools_panel.close_requested.connect(_close_dev_tools)
	# starts hidden: it only opens with F12 during a local match in development mode (modo_desenvolvimento.bat)
	dev_tools_panel.hide()
	add_child(dev_tools_panel)
	# phones: trim the purely decorative work (see GraphicsQuality)
	if _is_phone():
		GraphicsQuality.use_phone_settings()
	Engine.max_fps = GraphicsQuality.max_fps
	theme = UITheme.make()
	_perf_diagnostics = _performance_diagnostics_requested()
	HitchLog.enabled = _perf_diagnostics
	if _perf_diagnostics:
		_toggle_fps_counter()
	bg_vp = SubViewport.new()
	bg_vp.size = Vector2i(int(GraphicsQuality.table_bake_height * 16.0 / 9.0), GraphicsQuality.table_bake_height)
	bg_vp.disable_3d = true
	bg_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(bg_vp)
	bg_rect = ColorRect.new()
	bg_rect.size = Vector2(bg_vp.size)
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://scripts/ui/shaders/table.gdshader")
	bg_mat.set_shader_parameter("aspect", 1600.0 / 900.0)
	bg_mat.set_shader_parameter("divider_y", TableView.DIVIDER_Y / STAGE_H)
	bg_rect.material = bg_mat
	bg_vp.add_child(bg_rect)
	bg = TextureRect.new()
	bg.texture = bg_vp.get_texture()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	get_viewport().size_changed.connect(_fit_viewport)
	_fit_viewport()
	table = TableView.new()
	add_child(table)
	if GraphicsQuality.show_motes:
		motes = _motes()
		add_child(motes)
	_fit_viewport()
	fx = Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	fx_library.prewarm_fx.call_deferred()
	fx_library.prewarm_all_shaders.call_deferred()
	ai_timer = Timer.new()
	ai_timer.one_shot = true
	ai_timer.wait_time = 0.55
	ai_timer.timeout.connect(_ai_step)
	add_child(ai_timer)
	_waiting_events_timer = Timer.new()
	_waiting_events_timer.one_shot = true
	_waiting_events_timer.timeout.connect(_play_waiting_events)
	add_child(_waiting_events_timer)
	_settle_timer = Timer.new()
	_settle_timer.one_shot = true
	_settle_timer.timeout.connect(_on_table_settled)
	add_child(_settle_timer)
	net = NetClient.new()
	net.ucla35 = ucla35_frontend
	if ucla35_frontend:
		net.match_format = ONLINE35.FORMAT
	add_child(net)
	net.message.connect(_on_net)
	net.link_changed.connect(_on_link)
	SupabaseAuth.state_changed.connect(menu_screens.on_supabase_auth_state_changed)
	if ucla35_frontend:
		_ucla35_deck_store = UCLA35_DECK_STORE.new()
		_ucla35_deck_store.name = "UCLA35DeckStore"
		_ucla35_deck_store.local_path = UCLA35_LOCAL_DECKS.SAVE_PATH
		add_child(_ucla35_deck_store)
		_ucla35_deck_store.changed.connect(menu_screens._on_player_decks_changed)
		menu_screens.show_menu()
		return
	menu_screens.show_menu()
	_load_scenario()


## Dev only: `-- --scenario=<name>` starts a match vs the AI set up by tests/scenarios/<name>.gd
## (static func setup(g)). The script may declare PLAYER_DECK / ENEMY_DECK; the default is Maré vs Fogo.
func _load_scenario() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--scenario="):
			continue
		var script: GDScript = load("res://tests/scenarios/%s.gd" % a.trim_prefix("--scenario="))
		if script.has_method("prepare"):
			script.prepare()
		var scenario_constants := script.get_script_constant_map()
		start_match(true, String(scenario_constants.get("PLAYER_DECK", "agua")), String(scenario_constants.get("ENEMY_DECK", "fogo")))
		script.setup(g)
		g.auto_pass[0] = _auto_pass_on()
		pending_pass = false
		chronicle_log.log_lines = ["Cenário de teste carregado."]
		chronicle_log.chronicle_entries.clear()
		render_table()


## The stage is 900 tall and at least 1600 wide: on wider windows (phones in
## landscape) it grows sideways, so the table uses the space instead of leaving
## empty bands. Anchored overlays follow because Main itself is the stage.
func _fit_viewport() -> void:
	var vp := get_viewport().get_visible_rect().size
	var w := clampf(STAGE_H * vp.x / max(1.0, vp.y), 1600.0, STAGE_MAX_W)
	var changed := not is_equal_approx(w, stage_w)
	stage_w = w
	col_x = w - 16.0 - COL_W
	TableView.layout(col_x - 16.0)
	lane_cx = TableView.ENEMY_LANE.get_center().x
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(w, STAGE_H)
	position = (vp - size) / 2.0
	if is_instance_valid(dev_tools_panel):
		dev_tools_panel.position = Vector2(stage_w - dev_tools_panel.size.x - 18.0, 18.0)
	bg.position = -position
	bg.size = vp
	var bake_height := GraphicsQuality.table_bake_height
	var bake_width := int(bake_height * vp.x / maxf(1.0, vp.y))
	bg_vp.size = Vector2i(bake_width, bake_height)
	bg_rect.size = Vector2(bake_width, bake_height)
	bg_mat.set_shader_parameter("aspect", vp.x / vp.y)
	bg_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if motes:
		motes.position = Vector2(w / 2.0, STAGE_H / 2.0)
		motes.emission_rect_extents = Vector2(w / 2.0 + 20.0, STAGE_H / 2.0)
	if is_instance_valid(_ucla35_board):
		_ucla35_board.position = -position
		_ucla35_board.size = vp
		return
	if changed and layer:
		if ucla35_frontend:
			if not is_instance_valid(_ucla35_builder):
				menu_screens.redraw_ucla35_frontend.call_deferred()
			return
		if table.visible and g:
			render_table.call_deferred()
		elif not table.visible and not is_instance_valid(deck_builder):
			menu_screens.show_menu.call_deferred() # the deck builder stretches with the stage by itself


## Slow drifting embers over the whole screen, for depth.
func _motes() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 46
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(800, 470)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(820, 470)
	p.direction = Vector2(0.2, -1)
	p.spread = 25.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.85, 0.5, 0.0))
	ramp.add_point(0.3, Color(1, 0.85, 0.5, 0.35))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 0.85, 0.5, 0.0))
	p.color_ramp = ramp
	return p


## Repaints the background. `marble_floor` = true only for a match: menus keep the plain dark slate
## so the marble battle table does not show behind the menu art.
func set_background_tints(top: Color, bottom: Color, intensity := 1.0, marble_floor := false) -> void:
	bg_mat.set_shader_parameter("marble_floor", marble_floor)
	bg_mat.set_shader_parameter("top_tint", top)
	bg_mat.set_shader_parameter("bottom_tint", bottom)
	bg_mat.set_shader_parameter("intensity", intensity)
	bg_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _leader_color(p: int) -> Color:
	return Color(CardDB.essence(CardDB.leader_essences(CardDB.leader(g.players[p]["leader_id"]))[0])["color"])

# ---------------------------------------------------------------- match start and online link


var _offline_series: MatchSeries
var _series_decks: Array[String] = []
var _remote_series: Dictionary = {}


func clear_match_series() -> void:
	_offline_series = null
	_series_decks.clear()
	_remote_series.clear()


func start_match(ai: bool, deck_a: String, deck_b: String, first_player := 0, best_of_three := false) -> void:
	if ucla35_frontend:
		_ucla35_deck_pair.assign([deck_a, deck_b])
		_ucla35_vs_ai = ai
		_ucla35_series = MatchSeries.new(first_player) if ai and best_of_three else null
		_ucla35_start_round(first_player)
		return
	clear_match_series()
	if ai and best_of_three:
		_offline_series = MatchSeries.new(first_player)
		_series_decks.assign([deck_a, deck_b])
	_start_offline_round(ai, deck_a, deck_b, first_player)


func _ucla35_deck_ids(format: String = UCLA35_OPENING.STANDARD_FORMAT) -> Array[String]:
	if format == UCLA35_OPENING.FORMATION_FORMAT:
		return _ucla35_formation_deck_ids()
	var ids: Array[String] = []
	DeckDB.clear_custom("ucla35:")
	for key in ["farol", "brasa"]:
		var id := "ucla35:prebuilt:" + String(key)
		DeckDB.register_ucla35_deck(id, UCLA35_PREBUILTS.data[key], true)
		ids.append(id)
	if not is_instance_valid(_ucla35_deck_store):
		return ids
	_ucla35_deck_store.call("refresh_if_stale")
	for row: Dictionary in _ucla35_deck_store.list():
		var cards: Array[String] = []
		for card_id in row.cards:
			for i in int(row.cards[card_id]):
				cards.append(String(card_id))
		if not UCLA35_OPENING.validate_deck(cards,row.domains).is_empty():
			continue
		var names := PackedStringArray()
		for domain in row.domains:
			names.append(String(CardDB.essence(domain).get("name",domain)))
		var id := String(row.id)
		DeckDB.register_ucla35_deck(id,{"label":row.name,"domains":row.domains,"domain_label":" / ".join(names),"desc":row.description,"featured":row.featured,"cards":cards},false)
		ids.append(id)
	return ids

func _ucla35_formation_deck_ids() -> Array[String]:
	DeckDB.clear_custom(UCLA35_FORMATION_PREFIX)
	var ids: Array[String] = []
	var prototypes: JSON = load(UCLA35_FORMATION_PREBUILTS) if ResourceLoader.exists(UCLA35_FORMATION_PREBUILTS) else null
	if prototypes != null and prototypes.data is Dictionary:
		for key in prototypes.data:
			var deck: Dictionary = prototypes.data[key]
			if not UCLA35_OPENING.validate_deck(deck.cards, deck.domains, UCLA35_OPENING.FORMATION_FORMAT).is_empty():
				continue
			var id := UCLA35_FORMATION_PREFIX + "prebuilt:" + String(key)
			DeckDB.register_ucla35_deck(id, deck, true)
			ids.append(id)
	var records: Dictionary = UCLA35_LOCAL_DECKS.saved_decks(UCLA35_LOCAL_DECKS.FORMATION_SAVE_PATH, UCLA35_OPENING.FORMATION_FORMAT)
	for key in records:
		var id := UCLA35_FORMATION_PREFIX + "user:" + String(key).trim_prefix(UCLA35_LOCAL_DECKS.ID_PREFIX)
		DeckDB.register_ucla35_deck(id, records[key], false)
		ids.append(id)
	return ids

func _ucla35_open_builder(format: String = UCLA35_OPENING.STANDARD_FORMAT, return_to := Callable()) -> void:
	var builder := DeckBuilder.new()
	builder.ucla35_mode = true
	builder.ucla35_format = format
	if format == UCLA35_OPENING.STANDARD_FORMAT:
		builder.ucla35_store = _ucla35_deck_store
		if is_instance_valid(_ucla35_deck_store):
			_ucla35_deck_store.call("refresh_if_stale")
	builder.size = Vector2(stage_w, STAGE_H)
	_ucla35_builder = builder
	_ucla35_builder.closed.connect(func():
		_ucla35_builder = null
		if return_to.is_valid():
			return_to.call_deferred()
		else:
			menu_screens.show_menu.call_deferred())
	layer.add_child(_ucla35_builder)

func _ucla35_inspect_catalog_card(id: String) -> void:
	if is_instance_valid(_ucla35_catalog_overlay):
		_ucla35_catalog_overlay.queue_free()
	var veil := ColorRect.new()
	veil.size = Vector2(stage_w, STAGE_H)
	veil.color = Color(0, 0, 0, 0.82)
	veil.z_index = 45
	veil.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_ucla35_close_catalog_card())
	add_child(veil)
	_ucla35_catalog_overlay = veil
	var d := CardDB.card(id)
	var script := preload("res://scripts/ucla35/board_card_view.gd")
	CardOverlay.build(veil, stage_w, id, {}, -1, "", 0, {}, false, false,
		func(scale_factor: float) -> Control:
			var card := script.new()
			card.size = Vector2(120, 170) * scale_factor
			card.ready.connect(func():
				card.present(d, maxi(1, int(d.get("power", d.get("atk", 1)))) if d.get("type") == "unit" else 0, 0))
			return card)
	var close_button := make_button("FECHAR", _ucla35_close_catalog_card)
	close_button.size = Vector2(150, 52)
	close_button.position = Vector2(stage_w - 190, 42)
	veil.add_child(close_button)

func _ucla35_close_catalog_card() -> void:
	if is_instance_valid(_ucla35_catalog_overlay):
		_ucla35_catalog_overlay.queue_free()
	_ucla35_catalog_overlay = null

func _ucla35_start_round(first_seat: int) -> void:
	var formation := _ucla35_deck_pair[0].begins_with(UCLA35_FORMATION_PREFIX)
	if formation != _ucla35_deck_pair[1].begins_with(UCLA35_FORMATION_PREFIX):
		menu_screens.show_hub(true, "Os dois decks precisam ser do mesmo formato.")
		return
	var format := UCLA35_OPENING.FORMATION_FORMAT if formation else UCLA35_OPENING.STANDARD_FORMAT
	var a := DeckDB.get_deck(_ucla35_deck_pair[0])
	var b := DeckDB.get_deck(_ucla35_deck_pair[1])
	var board := UCLA35_BOARD.instantiate()
	board.name = "UCLA35LocalMatch"
	add_child(board)
	var errors: Array
	if formation:
		errors = board.start_match(a.draw_cards, a.domains, b.draw_cards, b.domains, first_seat, randi(), format)
	else:
		errors = board.start_match(a.draw_cards, a.domains, b.draw_cards, b.domains, first_seat, randi())
	if not errors.is_empty():
		board.queue_free()
		menu_screens.show_hub(true, " ".join(errors))
		return
	_ucla35_board = board
	layer.hide()
	bg.hide()
	if is_instance_valid(motes):
		motes.hide()
	var vp := get_viewport().get_visible_rect().size
	board.position = -position
	board.size = vp
	board.leave_after_result.connect(_ucla35_leave_result)
	board.combat_finished.connect(_ucla35_round_finished)
	board.enable_local_play(not _ucla35_vs_ai)
	board.configure_match_settings(_ucla35_leave_from_settings, toggle_fullscreen)
	Sfx.play("card_shuffle")
	Music.play_match()

func _handle_online35(m: Dictionary) -> bool:
	match m.get("t", ""):
		"room":
			# Do not reopen the waiting screen over a still-visible board on a reconnect.
			if is_instance_valid(_ucla35_board):
				net.want_resume = true
				net.remember()
				return true
			return false
		"start35", "state35":
			var state := ONLINE35.decode(String(m.get("payload","")))
			if state.is_empty():
				return true
			var game := int(state.series.get("game",0))
			if not is_instance_valid(_ucla35_board) or game != _ucla35_online_game:
				if is_instance_valid(_ucla35_board):
					remove_child(_ucla35_board)
					_ucla35_board.queue_free()
				clear_table()
				var board := UCLA35_BOARD.instantiate()
				board.name = "UCLA35OnlineMatch"
				add_child(board)
				_ucla35_board = board
				_ucla35_online_game = game
				board._local_play = true
				board._online_sender = net.send
				board._hand_view.enable_power_preview()
				board.configure_match_settings(_ucla35_leave_from_settings, toggle_fullscreen)
				board.position = -position
				board.size = get_viewport().get_visible_rect().size
				board.leave_after_result.connect(_ucla35_online_result)
				board.checkpoint_presentation_finished.connect(_ucla35_sync_online_result)
				layer.hide()
				bg.hide()
				if is_instance_valid(motes):
					motes.hide()
				Music.play_match()
			online = true
			_ucla35_online_series = state.series
			_ucla35_board._online_link = net.up
			_ucla35_board.set_online_snapshot(state)
			if not bool(state.rival_connected):
				show_toast("Oponente desconectado.")
			_ucla35_sync_online_result.call_deferred()
			return true
		"reject":
			if is_instance_valid(_ucla35_board):
				_ucla35_board.set_online_link(net.up)
			show_toast("Ação inválida.")
			return true
		"error":
			if is_instance_valid(_ucla35_board) and online:
				net.forget()
				net.disconnect_server()
				online = false
				_ucla35_leave_board(true)
				menu_screens.show_online(String(m.get("msg","Erro.")))
				return true
	return false

func _ucla35_sync_online_result() -> void:
	if not is_instance_valid(_ucla35_board) or _ucla35_online_series.is_empty() or _ucla35_board._checkpoint_presenting:
		return
	for _attempt in 30:
		if not is_instance_valid(_ucla35_board) or _ucla35_board._winner < 0:
			return
		var overlay: Control = _ucla35_board._game_over_overlay
		if is_instance_valid(overlay):
			var button := overlay.find_child("ReturnFromResult",true,false) as Button
			if button == null:
				return
			var score: Array = _ucla35_online_series.get("score",[0,0])
			button.tooltip_text = "Série %d × %d" % [int(score[net.seat]),int(score[1-net.seat])]
			var panel := button.get_parent()
			var series_label := panel.get_node_or_null("OnlineSeriesScore") as Label
			if series_label == null:
				series_label = make_label("",20,UITheme.GOLD_LIGHT,HORIZONTAL_ALIGNMENT_CENTER,"bold")
				series_label.name = "OnlineSeriesScore"
				panel.add_child(series_label)
				panel.move_child(series_label,button.get_index())
			series_label.text = button.tooltip_text
			var retire := panel.get_node_or_null("RetireOnlineSeries") as Button
			if int(_ucla35_online_series.get("winner",-1)) < 0:
				if retire == null:
					retire = make_button("ABANDONAR SÉRIE",func():
						if net.up:
							net.send({"t":"series_retire","game":_ucla35_online_game}))
					retire.name = "RetireOnlineSeries"
					retire.custom_minimum_size.y = 46
					panel.add_child(retire)
				retire.disabled = not net.up
			elif retire != null:
				retire.queue_free()
			if int(_ucla35_online_series.get("winner",-1)) < 0:
				var ready: Array = _ucla35_online_series.get("ready",[false,false])
				var submitted := bool(ready[net.seat])
				button.text = "AGUARDANDO OPONENTE" if submitted else "PRÓXIMA PARTIDA"
				button.disabled = submitted or not net.up
			else:
				button.text = "VOLTAR AO MENU"
				button.disabled = false
			return
		await get_tree().create_timer(0.06).timeout

func _ucla35_online_result() -> void:
	if not _ucla35_online_series.is_empty() and int(_ucla35_online_series.get("winner",-1)) < 0:
		if net.up:
			net.send({"t":"series_ready","game":_ucla35_online_game})
		return
	net.send({"t":"leave35"})
	net.forget()
	net.disconnect_server()
	online = false
	_ucla35_online_game = -1
	_ucla35_online_series = {}
	_ucla35_leave_board(true)

func _ucla35_round_finished(winner: int) -> void:
	if winner < 0 or _ucla35_series == null:
		return
	if not _ucla35_series.finish(winner, func(): return randi_range(0,1)):
		return
	var panel: Control = _ucla35_board._game_over_overlay
	if not is_instance_valid(panel):
		return
	var button := panel.find_child("ReturnFromResult", true, false) as Button
	if button != null and _ucla35_series.winner < 0:
		button.text = "PRÓXIMA PARTIDA"
	var title := panel.find_child("ResultTitle",true,false) as Label
	if title != null:
		var score: Label = make_label("SÉRIE %d × %d" % [_ucla35_series.score[0], _ucla35_series.score[1]], 20, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "bold")
		title.get_parent().add_child(score)
		title.get_parent().move_child(score, 1)

func _ucla35_leave_result() -> void:
	if is_instance_valid(_ucla35_board) and _ucla35_series != null and _ucla35_series.waiting(_ucla35_series.game_no):
		_ucla35_series.confirm(0, _ucla35_series.game_no)
		_ucla35_series.confirm(1, _ucla35_series.game_no)
		if _ucla35_series.advance():
			remove_child(_ucla35_board)
			_ucla35_board.queue_free()
			_ucla35_board = null
			_ucla35_start_round(_ucla35_series.first_seat)
			return
	_ucla35_leave_board(true)

func _ucla35_leave_from_settings() -> void:
	# Leaving the board is not conceding. Keep the existing Online resume token.
	if online:
		if not net.code.is_empty() and not net.token.is_empty():
			net.remember()
		online = false
		net.disconnect_server()
		_ucla35_online_game = -1
		_ucla35_online_series = {}
	_ucla35_leave_board(true)

func _ucla35_leave_board(home: bool) -> void:
	if is_instance_valid(_ucla35_board):
		remove_child(_ucla35_board)
		_ucla35_board.queue_free()
		_ucla35_board = null
	_ucla35_series = null
	bg.show()
	if is_instance_valid(motes):
		motes.show()
	Music.stop()
	if home:
		menu_screens.show_menu()
	else:
		menu_screens.show_hub(true)

func _start_offline_round(ai: bool, deck_a: String, deck_b: String, first_player: int) -> void:
	if online:
		net.disconnect_server()
		online = false
	vs_ai = ai
	g = GameState.new(deck_a, deck_b, 0, first_player)
	g.stack_system().show_auto_passed_triggers = true
	_stack_hold_timer_sid = 0
	_queue_deck_arts([deck_a, deck_b])

	_locked_hand_uids.clear()
	fx_executions.unmade_leader_uids.clear()
	for i in 2:
		g.auto_pass[i] = _auto_pass_on() or is_ai(i)
	CardDB.reroll_flavor()
	Sfx.play("card_shuffle")
	Music.play_match()
	chronicle_log.log_lines = ["Partida iniciada. Mantenha a mão inicial ou troque todas as cartas."]
	chronicle_log.chronicle_entries.clear()
	conceded = -1
	viewer = 0
	pending_pass = not vs_ai
	_reset_input()
	reset_animation_state()
	render_table()


func _reset_input() -> void:
	_token_picker_player = -1
	if g == null or g.window != "damage_assignment":
		_subtract_combat_damage = false
	picked.clear()
	targeting = { }


## Queues every art the two decks can show (cards, Leaders, Encarnações) to load in the background
## during the mulligan, so no card stalls the game the first time it is drawn.
## The deck at `own_seat` is queued first: its cards are the ones about to be drawn, and on a phone
## (where the art cache has a limit) the opponent's deck may be left to load on demand.
func _queue_deck_arts(deck_ids: Array, own_seat := 0) -> void:
	CardView.queue_art_preload(deck_art_files(deck_ids, own_seat))


## Every art the decks can show (Leader, cards, Encarnação), the deck at `own_seat` first.
func deck_art_files(deck_ids: Array, own_seat := 0) -> Array:
	var art_files: Array = []
	var ordered_deck_ids: Array = deck_ids.duplicate()
	if own_seat == 1:
		ordered_deck_ids.reverse()
	for deck_id in ordered_deck_ids:
		if not DeckDB.has(String(deck_id)):
			continue
		var deck := DeckDB.get_deck(String(deck_id))
		if deck.get("format", "") == "ucla35":
			for card_id in deck["cards"]:
				art_files.append(CardDB.card(card_id).get("art", ""))
			continue
		var leader_data := CardDB.leader(deck["leader"])
		art_files.append(leader_data.get("art", ""))
		var card_ids: Array = deck["cards"].keys()
		card_ids.append(deck.get("incarnation_id", leader_data.get("incarnation", "")))
		for card_id in card_ids:
			if CardDB.data()["cards"].has(card_id):
				art_files.append(CardDB.card(card_id).get("art", ""))
	return art_files


func _on_link(up: bool) -> void:
	if ucla35_frontend:
		if online and is_instance_valid(_ucla35_board):
			_ucla35_board.set_online_link(false)
			show_toast("Reconectando à partida." if up else "Conexão perdida. Reconectando.")
		return
	if not online or g == null:
		return
	if up:
		show_toast("Reconectado.")
	else:
		show_toast("Conexão perdida… reconectando.")
	if g.phase == "over" and not _remote_series.is_empty():
		render_table()


## An online match can use the players' own decks. The server sends their contents (already validated
## there) under "room:" ids, and both clients register them like any other deck.
func _register_room_decks(deck_data: Variant) -> void:
	if not deck_data is Dictionary:
		return
	for deck_id in deck_data:
		var deck: Variant = deck_data[deck_id]
		if String(deck_id).begins_with(DeckDB.ROOM_PREFIX) and deck is Dictionary:
			if DeckDB.is_commander_format(deck.get("format", "")):
				DeckDB.register_commander_deck(String(deck_id), deck)
				continue
			DeckDB.register_custom(
				String(deck_id),
				String(deck.get("name", "")),
				String(deck.get("description", "")),
				String(deck.get("leader", "")),
				deck.get("cards", { }),
				String(deck.get("incarnation_id", "")),
				DeckDB.domain_selection_in(deck),
			)


func _on_net(m: Dictionary) -> void:
	if dev_mode_enabled:
		net.disconnect_server()
		online = false
		return
	if ucla35_frontend and _handle_online35(m):
		return
	match m.get("t", ""):
		"room":
			if net.requested_series and not bool(m.get("best_of_three", false)):
				net.requested_series = false
				net.disconnect_server()
				online = false
				menu_screens.show_online("O servidor ainda não oferece Melhor de 3.")
				return
			net.requested_series = false
			net.code = m["code"]
			net.match_format = String(m.get("format", "standard"))
			net.token = m["token"]
			net.seat = m["seat"]
			net.want_resume = true
			net.remember()
			if m["seat"] == 0:
				var note := "Melhor de 3 · Aguardando oponente…" if m.get("best_of_three", false) else "Aguardando o oponente entrar…"
				menu_screens.show_wait(note, m["code"])
		"series_invite":
			menu_screens.show_series_invite(str(m["code"]), str(m["invite_id"]))
		"series_state":
			_remote_series = m.get("series", {})
			if g != null and g.phase == "over":
				render_table()
		"start":
			_offline_series = null
			_series_decks.clear()
			var previous_game := int(_remote_series.get("game", 0))
			_remote_series = m.get("series", {})
			var game_no := int(_remote_series.get("game", 0))
			var d: Array = m["decks"]
			_register_room_decks(m.get("deck_data", { })) # the players' own decks, before anything looks them up
			var rs := RemoteState.new(d[0], d[1])
			_queue_deck_arts(d, int(m["seat"]))
			rs.seat = m["seat"]
			rs.send = func(action: Dictionary) -> void:
				if game_no > 0:
					action["series_game"] = game_no
				net.send(action)
			rs.apply_snapshot(m["snap"])
			if not (g is RemoteState) or previous_game != game_no: # a reconnect keeps the lines already seen
				CardDB.reroll_flavor()
			g = rs
			# always resend: a toggle made while disconnected never reached the server
			rs.set_auto_pass(rs.seat, _auto_pass_on())
			vs_ai = false
			online = true
			Music.play_match() # a reconnect in the middle of a match keeps the music going
			viewer = m["seat"]
			pending_pass = false
			opp_online = true
			if chronicle_log.log_lines.is_empty() or m.get("snap", { }).get("turn", 0) == 0:
				chronicle_log.log_lines = ["Partida online iniciada."]
				chronicle_log.chronicle_entries.clear()
				conceded = -1
			_reset_input()
			reset_animation_state()
			render_table()
		"events":
			if not (g is RemoteState):
				return
			_remote_series = m.get("series", _remote_series)
			(g as RemoteState).apply_snapshot(m["snap"])
			if _pass_all_waiting_for_server and bool(g.skip_rest_of_turn[viewer]) == _pass_all_expected_state:
				_pass_all_waiting_for_server = false # the server confirmed the PASSAR TUDO switch
			_reset_input()
			for e in m["events"]:
				chronicle_log.log_event(e)
			_show_events(m["events"])
		"reject":
			show_toast("Ação inválida.")
			Sfx.play("ui_error")
			_stop_waiting_for_pass_all()
		"opponent":
			opp_online = m["connected"]
			show_toast("Oponente reconectou." if opp_online else "Oponente desconectou.")
		"stats_saved":
			hub_stats_refresh_at = Time.get_ticks_msec()
			SupabaseAuth.refresh_deck_stats()
		"stats_error":
			show_toast(String(m.get("msg", "Erro ao registrar estatísticas.")))
		"error":
			net.forget()
			online = false
			menu_screens.show_online(String(m.get("msg", "Erro.")))

# ---------------------------------------------------------------- actions


func handle_action_result(events: Array) -> void:
	if g is RemoteState:
		return ## the server answers with "events" (see _on_net)
	if events.is_empty():
		show_toast("Ação inválida.")
		Sfx.play("ui_error")
		render_table() # brings back the action button that greyed out when it was pressed
		return
	_reset_input()
	for e in events:
		chronicle_log.log_event(e)
	var d := g.decider()
	if not vs_ai and d != viewer and g.phase != "over" and g.stack_system().presentation_hold_sid() == 0:
		viewer = d
		pending_pass = true
	_show_events(events)


func _ai_step() -> void:
	if g == null or g.phase == "over" or (is_instance_valid(dev_tools_panel) and dev_tools_panel.visible) or not is_ai(g.decider()):
		return
	if g.stack_system().presentation_hold_sid() != 0:
		return
	var ev := SimpleAI.step(g, g.decider())
	if ev.is_empty():
		return
	for e in ev:
		chronicle_log.log_event(e)
	_reset_input()
	_show_events(ev)


## Re-renders and animates from the previous frame's positions; the AI
## waits for the animations to play out before its next move.
func _show_events(events: Array) -> void:
	var remaining_ms := _animation_busy_until_ms - Time.get_ticks_msec()
	if remaining_ms > 0 or not _waiting_event_batches.is_empty():
		# an animation is still playing (or others are already waiting): get in line instead of
		# redrawing the table, which would cut the running animation short
		_waiting_event_batches.append(events)
		_waiting_events_timer.start(maxf(remaining_ms / 1000.0, 0.05))
		return
	_play_events(events)


## Plays the oldest waiting batch; the next one (if any) follows when this one settles.
func _play_waiting_events() -> void:
	if _waiting_event_batches.is_empty() or g == null:
		_waiting_event_batches.clear()
		return
	_play_events(_waiting_event_batches.pop_front())
	if not _waiting_event_batches.is_empty():
		_waiting_events_timer.start(maxf((_animation_busy_until_ms - Time.get_ticks_msec()) / 1000.0, 0.05))


func _play_events(events: Array) -> void:
	HitchLog.note_events(events)
	var old := fx_library.snapshot_views()
	var pile_origins := _token_projectile_origins(events)
	_mark_replay_combat_tokens(events, old)
	var departed_piles := _capture_departing_pile_members(events, old)
	var pile_targets := _capture_pile_effect_targets(events)
	var previous_wards := {}
	for uid in GameState.LEADER_UID:
		var leader: LeaderView = views.get(uid)
		if is_instance_valid(leader):
			var badge: Control = entry_interdiction_badges.get(GameState.LEADER_UID.find(uid))
			var count := int(badge.get_meta(&"charges", 0)) if is_instance_valid(badge) else 0
			previous_wards[uid] = [leader.serene_ward.until_turn, leader.serene_ward.shown_turns, count]
	leader_ko_time = -1.0
	_over_from = -1
	# Start from the displayed state, not engine state ahead of the replay. Apply it only once.
	_render_now(previous_wards if not pending_pass and fx != null else {}, true)
	pile_origins.merge(_token_projectile_origins(events), true)
	var replacements := _find_pile_replacements(events, departed_piles)
	pile_targets.merge(_capture_pile_effect_targets(events), true)
	var departures := _remaining_pile_departures(departed_piles)
	var end := table_animator.animate(events, old, _waiting_event_batches, pile_origins, replacements, departures, pile_targets)
	if g.phase == "over":
		_render_when_settled = true # show the result after the final animation batch
	_animation_busy_until_ms = Time.get_ticks_msec() + int(end * 1000.0)
	_settle_timer.start(maxf(end, 0.05))
	_schedule_stack_hold(end)
	# the Victory/Defeat screen waits for the killing blow to land instead of spoiling it
	if g.phase == "over" and _waiting_event_batches.is_empty():
		# same moment as the Victory/Defeat screen (the last batch only, so a queue of batches does not announce it early)
		var jingle_delay := maxf(leader_ko_time + KO_OVERLAY_DELAY, end) if leader_ko_time >= 0.0 else end
		Sfx.play_in(_match_end_sound(), jingle_delay)
		# the music dies away just as the jingle starts, so the jingle is heard on its own
		get_tree().create_timer(jingle_delay).timeout.connect(Music.fade_out.bind(1.5))
	if g.phase == "over" and _over_from >= 0 and end > 0.0:
		var delay := maxf(leader_ko_time + KO_OVERLAY_DELAY, end) if leader_ko_time >= 0.0 else end
		for n in layer.get_children().slice(_over_from):
			n.modulate.a = 0.0
			var otw: Tween = n.create_tween()
			otw.tween_interval(delay)
			otw.tween_property(n, "modulate:a", 1.0, 0.35)
	if not ai_timer.is_stopped():
		ai_timer.start(max(0.55, end + 0.2))


## Arm only after the stack snapshot is drawn. AI and hot-seat use the same local clock.
func _schedule_stack_hold(animation_end: float) -> void:
	if online or g == null or g is RemoteState:
		return
	var sid := g.stack_system().presentation_hold_sid()
	if sid == 0 or sid == _stack_hold_timer_sid:
		return
	_stack_hold_timer_sid = sid
	var delay := maxf(animation_end, g.stack_system().presentation_delay(false))
	get_tree().create_timer(delay).timeout.connect(_finish_stack_hold.bind(g, sid))


func _finish_stack_hold(match_state: GameState, sid: int) -> void:
	if g != match_state or _stack_hold_timer_sid != sid or online:
		return
	_stack_hold_timer_sid = 0
	var events := match_state.stack_system().resume_presentation(sid)
	if not events.is_empty():
		handle_action_result(events)


## The jingle for the end of the match: the fanfare for whoever won on this screen, the defeat sting for
## whoever lost (online each client gets its own), and a plain turn chime for a draw. Hot-seat is one
## device shared by both players, so it can only play one of them: the fanfare.
func _match_end_sound() -> String:
	if g.winner >= 2:
		return "turn_start"
	if online:
		return "victory" if g.winner == viewer else "defeat"
	if vs_ai:
		return "victory" if g.winner == 0 else "defeat"
	return "victory"


func is_ai(p: int) -> bool:
	return vs_ai and p == 1

# ---------------------------------------------------------------- render


func clear_table() -> void:
	# A state update can arrive while the full-screen card overlay is open (AI, online opponent,
	# animation batch...). Remove it before rebuilding the table, otherwise the old overlay survives
	# over the new layer for a frame and leaves duplicated/offset UI behind.
	table_overlays.close_overlay()
	menu_screens.close_decklist()
	join_slots = null
	menu_screen_showing = false
	search_overlay = null
	if _keep_table_panels and _layer_is_match_table and is_instance_valid(layer):
		table_keeper.begin(layer) # one match redraw after another: the unchanged pieces stay
	else:
		table_keeper.clear()
		if layer:
			layer.queue_free()
		layer = Control.new()
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_layer_is_match_table = _keep_table_panels
	if not _keep_table_panels:
		drop_table_panels()
	if table_panels == null:
		table_panels = Control.new()
		table_panels.set_anchors_preset(Control.PRESET_FULL_RECT)
		table_panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(table_panels)
	table_panels.move_to_front()
	layer.move_to_front()
	if fx:
		fx.move_to_front()
	if is_instance_valid(_fps_counter):
		_fps_counter.move_to_front()
	_chronicle_list_rect = Rect2()
	if chronicle_scene and chronicle_scene.visible:
		chronicle_scene.move_to_front()
		# if the next screen has no Chronicle (menu, game over...), the scene must not stay open
		call_deferred("_hide_chronicle_scene_without_list")
	views.clear()
	# The arrow pool belongs to the persistent FX layer, not the rebuilt table.
	hand_uids.clear()
	enemy_hand_backs.clear()
	entry_interdiction_badges.clear()
	enemy_hand_count = null
	_hand_limit_warning = null


## Frees the persistent match-table panels (Chronicle): a new match or a screen without them.
func drop_table_panels() -> void:
	_close_artifact_grid()
	if table_panels:
		for panel in table_panels.get_children():
			table_panels.remove_child(panel)
			panel.queue_free()
	chronicle_panel = null
	_chronicle_rows_box = null


## A table piece kept from the last redraw, if it was built from the same `signature` (see TableKeeper);
## null = build a new one and hand it to table_keeper.keep(). A kept piece loses the tags and target
## badges of the last redraw (this one adds them again where they still apply), and a card goes back to rest.
func _kept_piece(piece_name: String, signature: Array, keep_zoom := false) -> Control:
	var piece: Control = table_keeper.reuse(layer, piece_name, signature)
	if piece == null:
		return null
	for child in piece.get_children():
		if child.has_meta(TABLE_DECORATION):
			piece.remove_child(child)
			child.queue_free()
	if piece is CardView:
		(piece as CardView).return_to_rest(keep_zoom)
	return piece


## Pivot in the middle of the piece; set only when it moves, since setting it redraws the piece.
func _center_pivot(piece: Control) -> void:
	if piece.pivot_offset != piece.size / 2.0:
		piece.pivot_offset = piece.size / 2.0


func reset_animation_state() -> void:
	if table_animator != null:
		table_animator.handoff_forecasts.clear()
	# a new screen or match: nothing from the previous one should still be waiting to play or stay on the table
	drop_table_panels()
	_layer_is_match_table = false # the next match starts on a fresh table, with no piece of this one
	_waiting_event_batches.clear()
	_animation_busy_until_ms = 0
	_render_when_settled = false
	_queued_inputs.clear()


	_pass_all_arming = false
	_pass_all_waiting_for_server = false


	if _settle_timer:
		_settle_timer.stop()
	combat_arrows.clear()
	_token_replay_ids.clear()
	_token_replay_hordes.clear()
	_token_replay_visual = [{}, {}]
	_token_focus_uid = 0
	_token_picker_horde = false
	_token_combat_ids.clear()
	_token_idle_snapshots.clear()
	_token_shelf_plans = [{}, {}]
	if fx:
		for c in fx.get_children():
			c.queue_free()


## True while the screen has not caught up with the game: an animation is still playing, or batches of
## events the engine already applied are still waiting to be shown.
func _table_busy() -> bool:
	return Time.get_ticks_msec() < _animation_busy_until_ms or not _waiting_event_batches.is_empty()


## Redraws the table, unless an animation is playing: then the redraw waits until the table settles
## (drawing now would cut the animation short and could show things that have not happened on screen yet).
func render_table() -> void:
	if _table_busy():
		_render_when_settled = true
		return
	_render_now()


## The last animation ended: draw the table if something asked for it meanwhile, then run the clicks
## the player gave during the animation, in the order they were given.
func _on_table_settled() -> void:
	if g == null or not _waiting_event_batches.is_empty():
		return # the next batch plays first (_play_waiting_events), and it starts this timer again
	var remaining_ms := _animation_busy_until_ms - Time.get_ticks_msec()
	if remaining_ms > 0:
		_settle_timer.start(remaining_ms / 1000.0) # the timer fired a hair early: wait the rest
		return


	var token_poses := {}
	if not _token_replay_ids.is_empty():
		for uid in _token_replay_ids:
			var token_view: CardView = views.get(uid)
			if is_instance_valid(token_view):
				token_poses[uid] = {"pose": fx_library.pose_of(token_view), "card_id": token_view.card_id, "inst": token_view.inst}
		_token_replay_ids.clear()
		_render_when_settled = true
	if not _token_replay_hordes.is_empty():
		_token_replay_hordes.clear()
		_token_replay_visual = [{}, {}]
		_render_when_settled = true
	if _render_when_settled:
		_render_now()
	var return_time := table_animator.return_stacked_tokens(token_poses)
	if return_time > 0.0:
		_animation_busy_until_ms = Time.get_ticks_msec() + ceili(return_time * 1000.0)
		_settle_timer.start(return_time)
		return
	_run_queued_inputs()


## Runs the waiting clicks one by one. If one of them starts a new animation (an attack, a play...),
## the rest keep waiting for that one to end too: each click always sees the table it was aimed at.
func _run_queued_inputs() -> void:
	_replaying_queued_inputs = true
	while not _queued_inputs.is_empty() and not _table_busy() and g != null:
		var next_input: Callable = _queued_inputs.pop_front()
		next_input.call()
	_replaying_queued_inputs = false


## True when a click must wait in _queued_inputs instead of running now: the table is still animating,
## or older clicks are already waiting (they go first).
func _input_must_wait() -> bool:
	return _table_busy() or (not _replaying_queued_inputs and not _queued_inputs.is_empty())


## Runs the input now, or stores it to run once the table settles (see _input_must_wait).
func run_or_queue_input(input: Callable) -> void:
	if _input_must_wait():
		_queued_inputs.append(input)
	else:
		input.call()


## Same idea, for the top of a click handler: when the table is busy, stores `input` (usually the
## handler itself, bound to a uid or player rather than to a view that the next redraw replaces)
## and returns true so the handler stops. The stored input re-checks everything when it runs.
func _wait_for_table(input: Callable) -> bool:
	if not _input_must_wait():
		return false
	_queued_inputs.append(input)
	return true


func _render_now(previous_wards: Dictionary = {}, defer_game_over := false) -> void:
	_render_when_settled = false
	_keep_table_panels = true
	clear_table()
	_keep_table_panels = false
	drag_gap_slot = -1 # fresh board views have no gap
	var previous_tokens := _token_combat_ids.duplicate()
	var token_origins := [_token_deployment_origins(0), _token_deployment_origins(1)]
	_collect_combat_tokens()
	_refresh_attack_badge_numbers()
	_token_idle_snapshots = {}
	for p in 2:
		for card: Card in g.players[p]["board"]:
			if card.is_token() and not _token_combat_ids.has(card.uid):
				_token_idle_snapshots[card.uid] = {"owner": p, "card_id": card.card_id, "inst": card.to_dict(), "key": card.token_stack_key()}
	var me := viewer
	var op := g.opponent(me)
	set_background_tints(_leader_color(op), _leader_color(me), 1.0, true)
	table.enemy_color = _leader_color(op)
	table.my_color = _leader_color(me)
	table.sockets = [Rect2(SANCTUARY_X, SANCTUARY_Y_OP, SANCTUARY_W, 264), Rect2(SANCTUARY_X, SANCTUARY_Y_ME, SANCTUARY_W, 264)]
	table.visible = true
	table.queue_redraw()
	if g.phase == "over":
		table_overlays.close_concede()
	if pending_pass or g.phase in ["search", "over"]:
		table_overlays.close_graveyard()
	else:
		table_overlays.refresh_graveyard()
	if pending_pass:
		drop_table_panels()
		_render_pass()
		table_keeper.finish()
		return
	# draw order = depth: the hands sit at the back, the Leaders in front of them, the units on top
	_render_command(op, Vector2(SANCTUARY_X + 1, SANCTUARY_Y_OP + 6.0))
	_render_command(me, Vector2(SANCTUARY_X + 1, SANCTUARY_Y_ME + 6.0))
	_render_enemy_hand(op)
	_render_hand(me)
	_render_hand_limit_warning()
	_render_leader(op, Vector2(lane_cx - LeaderView.CX, LEADER_Y_OP), previous_wards)
	_render_leader(me, Vector2(lane_cx - LeaderView.CX, LEADER_Y_ME), previous_wards)
	_sync_enter_aim()
	_render_token_shelf(op)
	_render_token_shelf(me)
	_render_board(op, board_lane_y(op))
	_render_board(me, board_lane_y(me))
	_sync_enter_aim()
	_render_permanent_rails(op)
	_render_permanent_rails(me)
	if g.phase in ["search", "over", "mulligan", "discard"]:
		_close_artifact_grid()
	else:
		_refresh_artifact_grid()
	_place_combat_units()
	_render_attack_order_badges()
	_animate_token_deployment(previous_tokens, token_origins)
	_render_provocation_warning()
	_sync_effect_choice_prompt()
	_render_side()
	table_keeper.finish() # before the game-over nodes are counted: pieces that left the table go now
	_render_hint()
	if g.phase == "search":
		table_overlays.render_search_reveal()
	_render_option_prompt()
	_render_token_picker()
	if g.phase == "over" and not defer_game_over:
		_over_from = layer.get_child_count()
		_render_game_over()
	if g.phase != "over" and is_ai(g.decider()) and ai_timer.is_stopped() and g.stack_system().presentation_hold_sid() == 0:
		ai_timer.start() # not while it is already counting: every redraw would push the AI's move back


## Full-screen veil over the table with a centered panel.
func make_veil(alpha := 0.72) -> PanelContainer:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var pc := PanelContainer.new()
	var sb := UITheme.panel(14)
	sb.set_content_margin_all(36)
	sb.border_color = Color(UITheme.GOLD, 0.6)
	sb.shadow_size = 40
	pc.add_theme_stylebox_override("panel", sb)
	layer.add_child(pc)
	return pc


func center_in_screen(pc: Control) -> void:
	pc.reset_size()
	pc.position = (size - pc.size) / 2.0


## Opens the generic "choose one" window. `options` is an Array of {"title", "detail", "enabled", "reason", "callback"};
## a disabled option is greyed out and its `reason` is shown in the subtitle. Future "Escolha um..." effects reuse it.
func _open_option_prompt(title: String, options: Array, card_id := "") -> void:
	option_prompt = { "title": title, "options": options, "card_id": card_id }
	render_table()


func _choice_prompt_options(options: Array, available: Callable, select: Callable) -> Array:
	var result: Array = []
	for index in options.size():
		var option: Dictionary = options[index]
		result.append(
			{
				"title": String(option.get("title", "")),
				"detail": String(option.get("detail", "")),
				"enabled": bool(available.call(index)),
				"reason": String(option.get("reason", "não há alvo válido.")),
				"callback": select.bind(index),
			}
		)
	return result


func _close_option_prompt() -> void:
	if option_prompt.is_empty():
		return
	if option_prompt.get("mandatory", false):
		return
	option_prompt = { }
	render_table()


func _commit_prompt_option(index: int) -> void:
	var options: Array = option_prompt.get("options", [])
	if index < 0 or index >= options.size() or not bool(options[index].get("enabled", true)):
		return
	var callback: Callable = options[index]["callback"]
	option_prompt = {}
	Sfx.play("ui_click")
	callback.call()


## Detect permission to run one effect, not a choice between two distinct effects.
## An empty (or blank presentation-only) branch is a skip. A targeted mode
## keeps the existing choice layout unless it explicitly asks before aiming.
func _optional_effect_indices(raw_modes: Array) -> Dictionary:
	if raw_modes.size() != 2 or g.pending_effect_choice.has("chooser"):
		return {}
	var yes := -1
	var skip := -1
	for i in raw_modes.size():
		var effects: Array = raw_modes[i].get("effects", [])
		if g.target_spec(effects) != "" and not raw_modes[i].get("confirm_before_aim", false):
			return {}
		var empty := true
		for effect in effects:
			if effect.get("action", "") != "shout" or not String(effect.get("shout", "")).is_empty():
				empty = false
		if empty:
			skip = i
		else:
			yes = i
	return {"yes": yes, "skip": skip} if yes >= 0 and skip >= 0 else {}


## Draws the action choice using either a binary invitation or illustrated paths.
func _render_option_prompt() -> void:
	if option_prompt.is_empty():
		return
	if g == null or g.phase in ["search", "over"] or not viewer_can_act():
		option_prompt = { } # the game moved on (or it is no longer this player's turn to decide)
		return
	var options: Array = option_prompt["options"]
	var commander_rules := commander_rules_enabled()
	if commander_rules:
		options = options.duplicate(true)
		for option: Dictionary in options:
			for field in ["title", "detail", "reason"]:
				if option.has(field):
					var raw := String(option[field])
					# Provision details were rendered when built, so never apply the numerical override twice.
					option[field] = CommanderWordingScript.render_fixed_healing(raw, commander_rules) if option_prompt.get("effect_choice", false) else CommanderWordingScript.render(raw)
	var source := String(option_prompt.get("card_id", ""))
	var binary: Dictionary = option_prompt.get("optional_effect", {})
	if not source.is_empty() and not binary.is_empty() and option_prompt.get("viewing_table", false):
		table_overlays.render_choice_minimized("      VOLTAR %s ESCOLHA" % char(192), func():
			option_prompt["viewing_table"] = false
			render_table())
		return
	var pc := make_veil(0.84)
	if not source.is_empty() and not binary.is_empty():
		var yes := int(binary["yes"])
		var skip := int(binary["skip"])
		var active: Dictionary = options[yes]
		var detail := String(active.get("detail", ""))
		if detail.is_empty():
			detail = String(active.get("title", ""))
		var view := OptionalEffectPrompt.new()
		var view_table := table_overlays.make_view_table_button(func():
			option_prompt["viewing_table"] = true
			render_table())
		pc.add_child(view.setup(source, detail,
			func(accepted: bool): _commit_prompt_option(yes if accepted else skip),
			{}, "EFEITO OPCIONAL", bool(active.get("enabled", true)), bool(options[skip].get("enabled", true)), commander_rules, view_table))
		center_in_screen.call_deferred(pc)
		return
	if not source.is_empty() and options.size() in [2, 3, 4]:
		var back := Callable() if option_prompt.get("mandatory", false) else _close_option_prompt
		var view := IllustratedChoicePrompt.new()
		pc.add_child(view.setup(source, String(option_prompt["title"]),
			String(option_prompt.get("subtitle", "Escolha uma das opções.")), options, _commit_prompt_option, back, commander_rules))
		center_in_screen.call_deferred(pc)
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	pc.add_child(box)
	box.add_child(make_label(String(option_prompt["title"]), 30, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 6))
	# the reasons why some blocks are not clickable
	var reasons: Array = []
	for option: Dictionary in options:
		if not bool(option.get("enabled", true)) and String(option.get("reason", "")) != "":
			reasons.append("%s: %s" % [option["title"], option["reason"]])
	var subtitle_text := String(option_prompt.get("subtitle", "Escolha uma das opções.")) if reasons.is_empty() else "\n".join(reasons)
	var subtitle := make_label(
		subtitle_text,
		18,
		UITheme.TEXT_DIM if not reasons.is_empty() else UITheme.TEXT,
		HORIZONTAL_ALIGNMENT_CENTER,
		"body",
	)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(minf(stage_w - 160.0, 720.0), 0)
	box.add_child(subtitle)
	var blocks := HBoxContainer.new()
	blocks.add_theme_constant_override("separation", 20)
	blocks.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(blocks)
	var block_width := clampf((minf(stage_w - 160.0, 720.0) - 20.0 * (options.size() - 1)) / options.size(), 200.0, 340.0)
	for option: Dictionary in options:
		var enabled: bool = bool(option.get("enabled", true))
		var callback: Callable = option["callback"]
		var block := Button.new()
		block.custom_minimum_size = Vector2(block_width, 230)
		block.disabled = not enabled
		block.text = "%s\n\n%s" % [option["title"], option.get("detail", "")]
		block.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_theme_font_size_override("font_size", 22)
		block.pressed.connect(Sfx.play.bind("ui_click"))
		block.pressed.connect(
			func():
				option_prompt = { }
				callback.call(),
		)
		blocks.add_child(block)
	if not option_prompt.get("mandatory", false):
		var cancel_button := make_button("CANCELAR", _close_option_prompt)
		cancel_button.custom_minimum_size = Vector2(360, 52)
		cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(cancel_button)
	center_in_screen.call_deferred(pc)


func _sync_effect_choice_prompt() -> void:
	if g.phase != "effect_choice" or not viewer_can_act():
		if option_prompt.get("effect_choice", false):
			option_prompt = { }
		return
	if not targeting.is_empty() or option_prompt.get("effect_choice", false):
		return
	var raw_modes: Array = g.pending_effect_choice.get("options", [])
	var options := _choice_prompt_options(raw_modes, g.effect_choice_available, _select_effect_option)
	var forced_by_opponent: bool = g.pending_effect_choice.has("chooser")
	var title := "O OPONENTE EXIGE UMA ESCOLHA" if forced_by_opponent else "ESCOLHA UM EFEITO"
	option_prompt = { "title": title, "options": options, "mandatory": true, "effect_choice": true,
		"card_id": String(g.pending_effect_choice.get("card_id", "")) }
	if g.pending_effect_choice.get("sofi_forecast", false):
		option_prompt["title"] = "PREVISÃO DE SOFI"
		option_prompt["subtitle"] = "Sua previsão fica em segredo até o fim do turno."
	else:
		option_prompt["optional_effect"] = _optional_effect_indices(raw_modes)


func _select_effect_option(index: int) -> void:
	if g.phase != "effect_choice" or not viewer_can_act() or not g.effect_choice_available(index):
		render_table()
		return
	var mode: Dictionary = g.pending_effect_choice["options"][index]
	var spec := g.target_spec(mode.get("effects", []))
	if spec == "":
		handle_action_result(g.choose_effect_option(viewer, index))
		return
	var uid := int(g.pending_effect_choice["uid"])
	targeting = { "kind": "effect_choice", "uid": uid, "spec": spec, "mode": index }
	if views.has(uid) and is_instance_valid(views[uid]):
		begin_aim(visual_rect_of(views[uid] as Control).get_center())
	render_table()


func open_activation_cost_prompt(ability_uid: int) -> void:
	# with a single way to pay (Cornélia: only sacrifice) asking "which cost?" is a pointless step: go straight to it
	if g.activation_cost_options(ability_uid).size() == 1:
		_select_activation_cost_option(0, ability_uid)
		return
	var options := _choice_prompt_options(
		g.activation_cost_options(ability_uid),
		func(index: int):
			return g.activation_cost_option_available(viewer, ability_uid, index),
		_select_activation_cost_option.bind(ability_uid),
	)
	var source := g.find_unit(ability_uid)
	if source == null:
		source = g.find_relic(ability_uid)
	_open_option_prompt("PAGUE O CUSTO ADICIONAL", options, source.card_id if source != null else "")


func _select_activation_cost_option(index: int, ability_uid: int) -> void:
	if (
		not viewer_can_act() or not g.can_activate(viewer, ability_uid)
		or not g.activation_cost_option_available(viewer, ability_uid, index)
	):
		render_table()
		return
	var option: Dictionary = g.activation_cost_options(ability_uid)[index]
	match option["pick"]:
		"hand_card":
			handle_action_result(g.begin_activation_discard(viewer, ability_uid))
		"other_ally_unit", "other_ally_unit_with_armor":
			targeting = { "kind": "unit_cost", "uid": ability_uid, "spec": "extra_cost_payer", "mode": index }
			if views.has(ability_uid) and is_instance_valid(views[ability_uid]):
				begin_aim(visual_rect_of(views[ability_uid] as Control).get_center())
			render_table()
		_:
			push_error("Unsupported activation cost choice: %s" % option["pick"])


func _render_pass() -> void:
	var p := viewer
	var pc := make_veil(0.55)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(460, 0)
	box.add_theme_constant_override("separation", 16)
	pc.add_child(box)
	box.add_child(make_label("PASSE O DISPOSITIVO", 30, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 6))
	box.add_child(
		make_label(
			"Jogador %d · %s" % [p + 1, CardDB.leader(g.players[p]["leader_id"])["name"]],
			20,
			UITheme.TEXT,
			HORIZONTAL_ALIGNMENT_CENTER,
			"bold",
		)
	)
	var b := make_button(
		"ESTOU PRONTO",
		func():
			pending_pass = false
			render_table()
			table_animator.show_handoff_forecasts(),
		true,
	)
	b.pressed.connect(
		func():
			b.disabled = true,
	) # answers at once even if the redraw waits for an animation
	b.custom_minimum_size = Vector2(460, 56)
	box.add_child(b)
	center_in_screen.call_deferred(pc)


func _render_leader(p: int, pos: Vector2, previous_wards: Dictionary = {}) -> void:
	var pl: Dictionary = g.players[p]
	var uid: int = GameState.LEADER_UID[p]
	var hp: int = pl["leader_hp"]
	var down: bool = g.leader_is_down(p) # an undying Leader keeps its plate even at 0 or less Vida
	var shown := not ((down or g.phase == "over") and fx_executions.unmade_leader_uids.has(uid))
	var dot_markers := {
		"veneno": g.leader_dot_markers(p, "veneno"),
		"sangramento": g.leader_dot_markers(p, "sangramento"),
		"sem_cura": CardView.heal_block_turns_left(int(pl["leader_heal_blocked_until"]), g.turn),
		"congelar": g.leader_dot_markers(p, "congelar"), # TEMP pseudo 4th marker for the status-badge scenario
	}
	var requiem: int = g.requiem_cards(p).size() if p == viewer and not is_ai(p) and g.phase in ["main", "combat"] else 0
	var leader_ability: Dictionary = CardDB.leader(pl["leader_id"])["ability"]
	# passives with a per-turn limit (Thálvaressa) show how many uses are spent; the engine wipes the count every turn start
	var ability_uses := int(pl.get("passive_uses", 0)) if leader_ability.has("max_per_turn") else -1
	# an ability paid in Vida that grows with the player's own turns (Sengoku) tells its current price in the tooltip
	var life_cost_now: int = g.ability_life_cost(p, leader_ability) if leader_ability.has("life_cost") else -1
	var commander_damage := int(pl.get("commander_combat_damage", 0))
	var commander_limit: int = g.commander_damage_limit(p)
	var leader_signature := [
		pl["leader_id"], hp, shown, pl["leader_max"], dot_markers, g.leader_negations_left(p), requiem,
		p == viewer and g.can_use_ability(p, true) and not is_ai(p), ability_uses, life_cost_now,
		_is_target(uid), _is_first_target(uid), g.active == p and g.phase != "mulligan",
		commander_damage, commander_limit,
	]
	var leader_piece := "leader%d" % p
	var lv: LeaderView = _kept_piece(leader_piece, leader_signature)
	# an animation may have left the kept plate showing another Vida (it steps the HP hit by hit)
	if lv != null and (lv.hp != hp or lv.top_destroyed != down or lv.visible != shown):
		table_keeper.drop(leader_piece)
		lv = null
	if lv == null:
		lv = LeaderView.new().setup(pl["leader_id"], p)
		lv.hp = hp
		lv.top_destroyed = down
		lv.visible = shown
		lv.hp_max = pl["leader_max"]
		lv.set_commander_damage(commander_damage, commander_limit)
		lv.shows_deck_pile = false # both decks and graveyards sit by the right edge of the table (see _render_piles)
		lv.shows_graveyard = false
		lv.dot_markers = dot_markers
		lv.ward_hits = g.leader_negations_left(p)
		lv.requiem = requiem
		lv.ability_ready = leader_signature[7]
		lv.ability_uses = ability_uses
		lv.ability_life_cost_now = life_cost_now
		lv.targetable = leader_signature[10]
		lv.target_selected = leader_signature[11]
		lv.active = leader_signature[12]
		lv.ability_clicked.connect(
			func():
				_on_ability(p),
		)
		lv.portrait_clicked.connect(
			func():
				_on_leader_click(p),
		)
		lv.grave_clicked.connect(
			func():
				table_overlays.show_graveyard(p),
		)
		table_keeper.keep(layer, leader_piece, lv, leader_signature)
	else:
		_leader_back_to_rest(lv)
	lv.position = pos
	if previous_wards.has(uid):
		var before: Array = previous_wards[uid]
		lv.serene_ward.sync(before[0], int(before[0]) - int(before[1]) + 1)
	else:
		var ward_until := int(pl.get("survival_ward", {}).get("until_turn", -1)) if g.survival_ward_active(p) else -1
		lv.serene_ward.sync(ward_until, g.turn)
	lv.deck = pl["deck"].size()
	lv.fatigue = g.fatigue_next(p)
	lv.grave = pl["graveyard"].size()
	views[uid] = lv
	_render_entry_interdiction_badge(p, pos, previous_wards.get(uid, []))
	if lv.target_selected:
		_add_target_badges(lv, _target_selection_numbers(uid))
	var sources: Array = pl.get("mana_sources", [])
	var temporary := int(pl.get("temporary_mana", 0))
	var battery := int(pl.get("battery", 0))
	var battery_cap := g.battery_cap(p)
	var nature_mana := int(pl.get("nature_mana", 0))
	var mana_signature := [sources, temporary, battery, battery_cap, nature_mana]
	var mana_piece := "mana_orbs%d" % p
	var mana_hud: Control = _kept_piece(mana_piece, mana_signature)
	if mana_hud == null:
		mana_hud = ManaOrbHudScript.new()
		mana_hud.setup(sources, temporary, battery, battery_cap, nature_mana)
		table_keeper.keep(layer, mana_piece, mana_hud, mana_signature)
	# Keep both players' resources by their Leader, off the lane and clear of the ability label.
	var hud_min := mana_hud.get_combined_minimum_size()
	var hud_x := _mana_hud_x(hud_min.x)
	var hud_y := TableView.MY_LANE.end.y + 13.0
	if p != viewer:
		hud_y = maxf(10.0, minf(pos.y + 62.0 - hud_min.y * 0.5, TableView.ENEMY_LANE.position.y - hud_min.y - 12.0))
	mana_hud.position = Vector2(hud_x, hud_y)


## A kept Leader plate goes back to how a new one starts, in case an animation faded, shook or raised it.
## Public pending Interdições: stays by the Leader, does not cover either play row.
func _render_entry_interdiction_badge(p: int, anchor: Vector2, previous: Array) -> void:
	var piece := "entry_interdiction%d" % p
	var panel: PanelContainer = _kept_piece(piece, [])
	if panel == null:
		panel = PanelContainer.new()
		panel.name = &"EntryInterdiction"
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rim := UITheme.box(Color("#122331"), 8, Color("#437d91"), 1, 3)
		rim.set_content_margin_all(6.0)
		panel.add_theme_stylebox_override("panel", rim)
		panel.add_child(make_label("", 14, Color("#bfefff"), HORIZONTAL_ALIGNMENT_CENTER, "bold"))
		table_keeper.keep(layer, piece, panel, [])
	panel.position = anchor + Vector2(200.0, 84.0)
	entry_interdiction_badges[p] = panel
	var count := int(previous[2]) if previous.size() > 2 else (g.players[p].get("entry_interdictions", []) as Array).size()
	set_entry_interdiction_badge(p, count)


func set_entry_interdiction_badge(p: int, count: int) -> void:
	var panel: PanelContainer = entry_interdiction_badges.get(p)
	if not is_instance_valid(panel):
		return
	panel.set_meta(&"charges", count)
	panel.visible = count > 0
	if count > 0:
		panel.get_child(0).text = "VETO ARMADO · %d" % count
		panel.reset_size()


func _leader_back_to_rest(leader_view: LeaderView) -> void:
	if leader_view.modulate != Color.WHITE:
		leader_view.modulate = Color.WHITE
	if leader_view.scale != Vector2.ONE:
		leader_view.scale = Vector2.ONE
	if leader_view.rotation != 0.0:
		leader_view.rotation = 0.0
	if leader_view.z_index != 0:
		leader_view.z_index = 0


const HAND_SCALE := 1.4875 ## hand cards are cut at the bottom, so they can be bigger than the room they take
const HAND_SCALE_MIN := 1.3
const HAND_VISIBLE := 0.78 ## share of a hand card's height that shows (the rest hangs off the screen until hover/click)
const ENEMY_HAND_SCALE := 0.8
const REVEALED_ENEMY_HAND_SCALE := 0.54
const ENEMY_HAND_SHOWN := 0.3 ## share of an (upside-down) enemy card that peeks in from the top edge
const HAND_SHRINK_FROM := 7 ## the hand keeps its full size up to this many cards
const HAND_SHRINK_TO := 10
const SANCTUARY_SCALE := 1.48 ## Incarnation card in the Sanctuary
## The Sanctuaries sit in the left margin, each beside its own lane.
const SANCTUARY_X := 20.0
const SANCTUARY_Y_OP := 132.0
const SANCTUARY_Y_ME := 440.0
const SANCTUARY_W := 180.0
const LEADER_Y_OP := 4.0 ## Leader plates: centered, between each hand and its board
const LEADER_Y_ME := 656.0
const EHAND_DX := 190.0 ## the opponent hand fans out beside their Leader


func _render_command(p: int, pos: Vector2) -> void:
	var l: Dictionary = g.players[p]["incarnation"]
	if p == viewer:
		var title := "COMANDANTE" if g.players[p]["leader_id"] == CardDB.LEADERLESS_ID else "SANTUÁRIO"
		var caption: Label = _kept_piece("sanctuary_caption", [title])
		if caption == null:
			caption = make_label(title, 13, Color(UITheme.GOLD, 0.7), HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 3)
			caption.size = Vector2(SANCTUARY_W, 16)
			table_keeper.keep(layer, "sanctuary_caption", caption, [title])
		caption.position = pos + Vector2(-1, -20)
	if not l["in_zone"]:
		var where := "EM CAMPO"
		if l.get("retired", false):
			where = "NO DECK"
		elif g.incarnation_in_hand(p):
			where = "NA MÃO"
		var where_piece := "sanctuary_where%d" % p
		var empty: Label = _kept_piece(where_piece, [where])
		if empty == null:
			empty = make_label(where, 12, Color(UITheme.TEXT, 0.35), HORIZONTAL_ALIGNMENT_CENTER, "title", 2)
			empty.size = Vector2(SANCTUARY_W, 20)
			table_keeper.keep(layer, where_piece, empty, [where])
		empty.position = pos + Vector2(-1, 115)
		return
	var sanctuary_instance := { "permanent_buffs": l.get("permanent_buffs", { }), "incarnation_casts": int(l["casts"]) }
	if int(l.get("lasting_growth_atk", 0)) != 0 or int(l.get("lasting_growth_hp", 0)) != 0:
		sanctuary_instance["lasting_growth_atk"] = int(l.get("lasting_growth_atk", 0))
		sanctuary_instance["lasting_growth_hp"] = int(l.get("lasting_growth_hp", 0))
	var cost_now := g.incarnation_cost(p)
	var cost_without_provision := g.incarnation_cost(p, false)
	var provision_state := g.incarnation_provision_discount_state(p)
	var cost_override := maxi(0, cost_now - 1) if provision_state == "pending" else cost_now
	if cost_override < cost_without_provision:
		sanctuary_instance["sanctuary_provision_state"] = provision_state
		sanctuary_instance["sanctuary_cost_now"] = cost_now
	var display_instance := display_instance_for_id(l["card_id"], p, 0, sanctuary_instance)
	var text_suffix: String = table_overlays.scale_suffix(p, CardDB.card(l["card_id"]), l["card_id"])
	var snowball_level := int(g.players[p]["snowball"])
	var sanctuary_piece := "sanctuary%d" % p
	var sanctuary_signature := [l["card_id"], display_instance, cost_override, text_suffix, snowball_level]
	var v: CardView = _kept_piece(sanctuary_piece, sanctuary_signature)
	if v != null and v.inst != display_instance:
		table_keeper.drop(sanctuary_piece)
		v = null
	if v == null:
		v = new_format_card(l["card_id"], display_instance, SANCTUARY_SCALE)
		v.cost_override = cost_override
		v.text_suffix = text_suffix
		v.snowball_level = snowball_level
		v.left_clicked.connect(
			func(_v):
				_on_incarnation(p),
		)
		v.right_clicked.connect(table_overlays.show_overlay)
		table_keeper.keep(layer, sanctuary_piece, v, sanctuary_signature)
	_center_pivot(v)
	v.position = pos
	if v.rotation != 0.0:
		v.rotation = 0.0
	if v.scale != Vector2.ONE:
		v.scale = Vector2.ONE
	var outline := Color.TRANSPARENT
	if p == viewer and (targeting.get("kind") == "incarnation" or (targeting.get("kind") == "room_banish" and targeting["uid"] == 0)):
		outline = SEL
	elif p == viewer and g.can_cast_incarnation(p) and not is_ai(p):
		outline = OK
	v.highlight = outline
	views["cmd%d" % p] = v


## Builds the instance data used by every card outside the board. Persistent upgrades are stored on
## the player's shared state rather than on the printed card JSON, so this keeps Santuário, hand,
## search, stack and graveyard views honest about what that player currently owns.
func display_instance_for_id(card_id: String, owner: int, uid := 0, base_instance: Dictionary = { }) -> Dictionary:
	var instance := base_instance.duplicate(true)
	if uid != 0:
		instance["uid"] = uid
	if g == null or owner < 0 or owner >= g.players.size() or card_id == "":
		return instance
	if not CardDB.data().get("cards", { }).has(card_id):
		return instance
	if instance.get("incarnation", false):
		instance["incarnation_casts"] = int(g.players[owner]["incarnation"]["casts"])
	var cd := CardDB.card(card_id)
	if cd.get("critico_growth", false):
		var shared_critico := int(g.players[owner].get("critico_growth", { }).get(card_id, 0))
		if shared_critico > int(instance.get("critico", 0)):
			instance["critico"] = shared_critico
	var lasting_growth: Dictionary = g.players[owner].get("lasting_growth", { }).get(card_id, { })
	if not lasting_growth.is_empty():
		instance["lasting_growth_atk"] = int(lasting_growth["atk"])
		instance["lasting_growth_hp"] = int(lasting_growth["hp"])
	return instance


## A presentation flag only: matches use the existing player targeting identifiers.
func commander_rules_enabled() -> bool:
	return g != null and not g.players.is_empty() and String(g.players[0]["leader_id"]) == CardDB.LEADERLESS_ID


func new_format_card(card_id: String, instance: Dictionary = {}, size_scale := 1.0) -> CardView:
	var card := CardView.new().setup(card_id, instance, size_scale)
	card.commander_rules = commander_rules_enabled()
	return card


# Keep the experiment limited to permanents actually on the board, not inspect views.
func _new_battlefield_card(card_id: String, instance: Dictionary, size_scale: float) -> CardView:
	var card := new_format_card(card_id, instance, size_scale)
	card.battlefield_stats_only = true
	return card


func display_instance_for_card(card: Card) -> Dictionary:
	if card == null:
		return { }
	return display_instance_for_id(card.card_id, card.owner, card.uid, card.to_dict())


## Stage y of the top / bottom edge of the screen. The window can show more than the stage (black
## bands on tall windows); hands hang off these real edges, so the cut is the edge of the screen.
func _screen_top() -> float:
	return -position.y


func _screen_bottom() -> float:
	return get_viewport().get_visible_rect().end.y - position.y


## Hidden cards keep the old fan; known copies sit upright and can be inspected, never targeted.
func _render_enemy_hand(p: int) -> void:
	var hand: Array = g.players[p]["hand"]
	var n := hand.size()
	for i in n:
		var card: Card = hand[i]
		var revealed := card.revealed_in_hand and not card.card_id.is_empty()
		var face_id := card.card_id if revealed else ""
		var k := float(i) - (n - 1) / 2.0
		var piece := "enemy_hand%d" % i
		var signature := [card.uid, face_id] if revealed else []
		var v: CardView = _kept_piece(piece, signature)
		if v == null:
			var instance := {"uid": card.uid} if revealed else {}
			v = new_format_card(face_id, instance, REVEALED_ENEMY_HAND_SCALE if revealed else ENEMY_HAND_SCALE)
			v.face_down = not revealed
			if revealed:
				v.left_clicked.connect(table_overlays.show_overlay)
				v.right_clicked.connect(table_overlays.show_overlay)
			table_keeper.keep(layer, piece, v, signature)
		enemy_hand_backs[card.uid] = v
		v.show()
		v.remove_meta(&"draw_pending")
		v.mouse_filter = Control.MOUSE_FILTER_STOP if revealed else Control.MOUSE_FILTER_IGNORE
		_center_pivot(v)
		v.rotation = 0.0 if revealed else PI - deg_to_rad(k * 4.0)
		v.z_index = 2 if revealed else 0
		var top := _screen_top() + 2.0
		if not revealed:
			top = _screen_top() - v.size.y * (1.0 - ENEMY_HAND_SHOWN) + k * k * 1.2
		v.position = Vector2(lane_cx + EHAND_DX + k * 30 - v.size.x / 2.0, top)
	if n > 0:
		var count_signature := ["%d" % n]
		var cnt: Label = _kept_piece("enemy_hand_count", count_signature)
		if cnt == null:
			cnt = make_label(count_signature[0], 15, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "heavy", 5)
			cnt.size = Vector2(30, 20)
			table_keeper.keep(layer, "enemy_hand_count", cnt, count_signature)
		enemy_hand_count = cnt
		sync_enemy_hand_count()


func sync_enemy_hand_count() -> void:
	if not is_instance_valid(enemy_hand_count):
		return
	var n := 0
	for v: CardView in enemy_hand_backs.values():
		if not v.has_meta(&"draw_pending"):
			n += 1
	enemy_hand_count.visible = n > 0
	enemy_hand_count.text = str(n)
	enemy_hand_count.position = Vector2(lane_cx + EHAND_DX + (n - 1) / 2.0 * 30 + 52, _screen_top() + 18.0)


## Horizontal cell of the unit at `index` in a lane holding `count` units: x = left edge, y = width.
## The lane is centered, so adding a unit shifts every cell (used to open a gap while dragging).
const TokenShelfScript := preload("res://scripts/ui/token_shelf.gd")
var _token_side_has_piles := [false, false]
var _token_shelf_plans := [{}, {}]
const TOKEN_SHELF_GAP := 7.0
const OWN_TOKEN_SHELF_MAX_SCALE := 1.20
var _token_picker_player := -1
var _token_picker_key := ""
var _token_picker_page := 0
var _token_combat_ids := {}
var _token_replay_ids := {}
var _token_idle_snapshots := {}
var _token_multiline := [false, false]
var _token_formation_active := false
const COMBAT_ROW_CAP := 10
var _token_formation_rows := [[], []]
var _token_horde_cards := [[], []]
var _token_horde_views := [null, null]
var _token_focus_uid := 0
var _token_picker_horde := false
var _token_replay_hordes := {}
var _token_replay_visual := [{}, {}]


## Combatants remain ordinary CardViews with their exact UID. Only uncommitted tokens are stacked.
func _collect_combat_tokens() -> void:
	_token_combat_ids = _token_replay_ids.duplicate()
	for uid in _token_replay_hordes:
		_token_combat_ids[uid] = true
	var important := {}
	if g.phase == "combat":
		var combat := g.combat_system()
		var attackers: Array = combat.declared_attackers if not combat.declared_attackers.is_empty() else combat.selected_attackers
		for uid: int in attackers:
			_token_combat_ids[uid] = true
		for uid: int in combat.blocker_assignments:
			_token_combat_ids[uid] = true
			important[uid] = true
		for uid: int in combat.block_assignments:
			important[uid] = true
		var focus := int(targeting.get("uid", _token_focus_uid))
		if focus > 0:
			important[focus] = 2
			for uid: int in combat.block_assignments.get(focus, []):
				important[uid] = 2
			for uid: int in combat.blocker_assignments.get(focus, []):
				important[uid] = 2
			if focus == _token_focus_uid or targeting.get("kind") == "block":
				_token_combat_ids[focus] = true
	else:
		_token_focus_uid = 0
	_token_formation_active = not _token_replay_hordes.is_empty()
	_token_horde_views = [null, null]
	for p in 2:
		var row: Array = []
		var members: Array = []
		var horde: Array = []
		for card: Card in g.players[p]["board"]:
			if not card.is_token():
				row.append(card)
			elif _token_combat_ids.has(card.uid):
				if _token_replay_hordes.has(card.uid):
					horde.append(card)
				else:
					members.append(card)
		if not members.is_empty():
			_token_formation_active = true
		var slots := maxi(0, COMBAT_ROW_CAP - int(g.players[p]["frozen_slots"]) - row.size())
		if members.size() > slots or not horde.is_empty() or not _token_replay_visual[p].is_empty():
			slots = maxi(0, slots - 1)
		var selected := {}
		# Stable order within each priority: focused pairs, blocked combatants, everyone else.
		for priority in [2, 1, 0]:
			for member: Card in members:
				if selected.size() >= slots:
					break
				if int(important.get(member.uid, 0)) == priority:
					selected[member.uid] = true
		for member: Card in members:
			if selected.has(member.uid):
				row.append(member)
			else:
				horde.append(member)
		_token_formation_rows[p] = row
		_token_horde_cards[p] = horde


func _combat_token_row(p: int) -> Array:
	return _token_formation_rows[p]


func _combat_layout_plan(p: int, count: int, reserve_shelf := true) -> Dictionary:
	var lane := TableView.MY_LANE if p == viewer else TableView.ENEMY_LANE
	var width := (_board_available_width(p) if reserve_shelf else lane.size.x) - 20.0
	var cols := clampi(count, 1, COMBAT_ROW_CAP)
	var pitch := width / cols
	var scale := minf(board_card_scale(), minf((pitch - 7.0) / CardView.BASE.x, (lane.size.y - 22.0) / CardView.BASE.y))
	return {"lane": lane, "width": width, "scale": scale, "columns": cols, "rows": 1, "count": cols}


func _combat_column_pitch(plan: Dictionary) -> float:
	return minf(float(plan["width"]) / int(plan["columns"]), CardView.BASE.x * float(plan["scale"]) + 16.0)


func _combat_card_center(p: int, index: int, plan: Dictionary) -> Vector2:
	var lane: Rect2 = plan["lane"]
	var cols: int = plan["columns"]
	var r := floori(float(index) / cols)
	var index_in_row := index % cols
	var members := mini(cols, int(plan["count"]) - r * cols)
	var pitch := _combat_column_pitch(plan)
	var center_x := lane.position.x + 10 + float(plan["width"]) * 0.5
	var row_h := (CardView.BASE.y * float(plan["scale"])) + 7.0
	var direction := 1.0 if p == viewer else -1.0
	var front := lane.position.y if p == viewer else lane.end.y
	return Vector2(center_x + (index_in_row - (members - 1) * 0.5) * pitch, front + direction * (11.0 + (r + 0.5) * row_h))


## Fallback for actors arriving and resolving in the same network/AI event batch.
func token_replay_pose(owner: int, slot: int, count: int) -> Dictionary:
	var plan := _combat_layout_plan(owner, maxi(count, 1), false)
	return {"c": _combat_card_center(owner, slot, plan), "rot": 0.0, "w": CardView.BASE.x * float(plan["scale"])}


func _mark_replay_combat_tokens(events: Array, old: Dictionary) -> void:
	if not events.any(func(e): return e.get("type") == "combat_damage"):
		return
	var live := {}
	var candidates: Array = [{}, {}]
	for p in 2:
		for card: Card in g.players[p]["board"]:
			live[card.uid] = card
		for card: Card in _token_horde_cards[p]:
			_token_replay_hordes[card.uid] = p
		if not _token_horde_cards[p].is_empty():
			_token_replay_visual[p] = _horde_face_data(_token_horde_cards[p])
	var seen := {}
	for event: Dictionary in events:
		if event.get("type") not in ["damage", "combat_damage", "attack", "block", "block_assigned", "combat_strike", "shield_break", "dodge", "supreme_shield_break", "death_prevented", "leader_hit_negated", "lethal_ward"]:
			continue
		for k: String in ["src", "uid", "attacker", "blocker", "source", "target"]:
			var uid := int(event.get(k, 0))
			if uid <= 0 or seen.has(uid) or _token_replay_hordes.has(uid):
				continue
			seen[uid] = true
			var card: Card = live.get(uid)
			if card != null and card.is_token():
				candidates[card.owner][uid] = {"owner": card.owner, "card_id": card.card_id, "inst": card.to_dict(), "key": card.token_stack_key()}
			elif _token_idle_snapshots.has(uid):
				var data: Dictionary = _token_idle_snapshots[uid]
				candidates[int(data["owner"])][uid] = data
	for p in 2:
		var normal_count := 0
		for card: Card in _token_formation_rows[p]:
			normal_count += int(not card.is_token())
		var room := maxi(0, COMBAT_ROW_CAP - normal_count - int(g.players[p]["frozen_slots"]))
		var found: Dictionary = candidates[p]
		if found.size() > room or not _token_replay_visual[p].is_empty():
			room = maxi(0, room - 1)
		var kept := 0
		var hidden := []
		for on_table in [true, false]:
			for uid: int in found:
				if old.has(uid) != on_table:
					continue
				if kept >= room:
					_token_replay_hordes[uid] = p
					hidden.append(found[uid])
					old.erase(uid)
					continue
				if live.has(uid):
					_token_replay_ids[uid] = true
				if not on_table:
					var data: Dictionary = found[uid]
					old[uid] = {"pose": token_replay_pose(p, normal_count + kept, normal_count + mini(room, found.size())), "card_id": data["card_id"], "inst": data["inst"], "hand": false, "collapsed_token": true}
				kept += 1
		if not hidden.is_empty():
			if _token_replay_visual[p].is_empty():
				_token_replay_visual[p] = {"card_id": hidden[0]["card_id"], "inst": _horde_stack_inst(hidden[0]["inst"]), "count": 0, "types": {}}
			_token_replay_visual[p]["count"] += hidden.size()
			for data: Dictionary in hidden:
				_token_replay_visual[p]["types"][data.get("key", data["card_id"])] = true


func _horde_stack_inst(inst: Dictionary) -> Dictionary:
	return {"atk": inst.get("atk", 0), "hp": inst.get("hp", 1), "damage": 0, "temp_atk": 0, "over": inst.get("over", {})}


func _horde_face_data(members: Array) -> Dictionary:
	var types := {}
	for c: Card in members:
		types[c.token_stack_key()] = true
	var top: Card = members[0]
	return {"card_id": top.card_id, "inst": _token_stack_face(top), "count": members.size(), "types": types}


func horde_replay_pose(owner: int) -> Dictionary:
	var data: Dictionary = _token_replay_visual[owner].duplicate()
	var v: Control = _token_horde_views[owner]
	if is_instance_valid(v):
		data.merge(fx_library.pose_of(v), true)
		data["view"] = v
	else:
		var plan := _combat_layout_plan(owner, COMBAT_ROW_CAP, false)
		data.merge({"c": _combat_card_center(owner, COMBAT_ROW_CAP - 1, plan), "rot": 0.0, "w": _combat_column_pitch(plan)}, true)
	return data


func _render_combat_horde(p: int, cell_index: int, plan: Dictionary) -> void:
	var members: Array = _token_horde_cards[p]
	var replay: Dictionary = _token_replay_visual[p]
	if members.is_empty() and replay.is_empty():
		return
	var data := _horde_face_data(members) if replay.is_empty() else replay
	var count := int(data["count"])
	var types: int = data["types"].size()
	var hot := not targeting.is_empty() and _horde_has_target(p)
	var piece := "token_horde%d" % p
	var sig := [data["card_id"], data["inst"], count, types, hot]
	var widget: Control = _kept_piece(piece, sig)
	if widget == null:
		widget = TokenShelfScript.new()
		var front := _new_battlefield_card(data["card_id"], data["inst"], 0.84)
		var detail := "%d TIPOS" % types if types > 1 else ""
		widget.setup(front, count, 0, detail, "Veja a composição da horda e escolha uma ficha individual.", hot, _leader_color(p))
		var badge: Label = widget.get_node("TokenCount")
		badge.text = "HORDA ×%d" % count
		badge.add_theme_font_size_override("font_size", 21)
		badge.size.y = 30.0
		badge.position.y = -6.0
		widget.name = "CombatHorde%d" % p
		widget.open_requested.connect(_open_horde_picker.bind(p))
		widget.target_or_open_requested.connect(_target_or_open_horde.bind(p))
		table_keeper.keep(layer, piece, widget, sig)
	var factor := minf(1.0, (_combat_column_pitch(plan) - 5.0) / widget.size.x)
	widget.scale = Vector2.ONE * factor
	widget.position = (_combat_card_center(p, cell_index, plan) - Vector2(widget.size.x * 0.5, 77.0) * factor).round()
	_token_horde_views[p] = widget


func _horde_has_target(p: int) -> bool:
	for c: Card in _token_horde_cards[p]:
		if _is_target(c.uid):
			return true
	return false


func _horde_picker_groups(p: int) -> Dictionary:
	var piles := {}
	for card: Card in _token_horde_cards[p]:
		var key := card.token_stack_key()
		if not piles.has(key):
			piles[key] = []
		piles[key].append(card)
	return piles


func _target_or_open_horde(p: int) -> void:
	if _can_quick_target_tokens():
		if _wait_for_table(_target_or_open_horde.bind(p)):
			return
		var groups := _horde_picker_groups(p)
		if groups.size() == 1 and _try_target_equivalent_tokens(groups.values()[0]):
			return
	_open_horde_picker(p)


func _open_horde_picker(p: int) -> void:
	if _token_horde_cards[p].is_empty() or g.phase != "combat":
		return
	_token_picker_horde = true
	_token_picker_player = p
	_token_picker_key = ""
	_token_picker_page = 0
	render_table()


func _animate_token_deployment(previous: Dictionary, origins: Array) -> void:
	if g.phase != "combat" or g.window not in ["attacks", "blockers"] or not _token_replay_ids.is_empty():
		return
	# New attackers and blockers peel out of their pile. Unchanged actors and replay positions stay put.
	for uid in _token_combat_ids:
		if previous.has(uid):
			continue
		var view: CardView = views.get(uid)
		var card := g.find_unit(uid)
		if not is_instance_valid(view) or card == null or not card.is_token():
			continue
		var final := view.position
		var old_shelves: Dictionary = origins[card.owner]
		var origin: Vector2 = old_shelves.get(card.token_stack_key(), old_shelves[""])
		view.position = origin - view.size * 0.5
		var motion := view.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		view.set_meta(&"token_departure", motion)
		motion.tween_property(view, "position", final, 0.18)


func _board_available_width(p: int) -> float:
	return TableView.ENEMY_LANE.size.x - float(_token_shelf_plans[p].get("reserved", 0.0)) if p >= 0 else TableView.ENEMY_LANE.size.x


func board_cell(count: int, index: int, p := -1) -> Vector2:
	var width := _board_available_width(p)
	var w: float = min(146.0 * board_card_scale() / 1.15, (width - 20.0) / max(1, count))
	var x0 := TableView.ENEMY_LANE.position.x + width * 0.5 - count * w / 2.0
	return Vector2(x0 + index * w, w)


func _render_board(p: int, y: float) -> void:
	var board := _combat_token_row(p)
	var has_horde: bool = not _token_horde_cards[p].is_empty() or not _token_replay_visual[p].is_empty()
	var slots_taken: int = laid_out_slots(p) + board.size() - g.slots_used(p) + int(has_horde)
	var expanded := _token_formation_active and slots_taken > 0
	var plan := _combat_layout_plan(p, slots_taken) if expanded else {}
	var grid := expanded
	_token_multiline[p] = expanded and int(plan["rows"]) > 1
	if not grid:
		_render_frozen_slots(p, y, slots_taken, board.size())
	else:
		_render_wrapped_frozen_slots(p, board.size(), plan)
		if has_horde:
			_render_combat_horde(p, slots_taken - 1, plan)
	for i in board.size():
		var unit: Card = board[i]
		var unit_view_data := unit.to_dict()
		if g.phase == "combat" and not g.has_kw(unit, "pacifista"):
			var life_strike := g.has_combat_life_charge(unit)
			if not life_strike:
				for source: Card in g.players[p]["board"]:
					if g._is_life_strike_source(source):
						life_strike = true
						break
			if life_strike:
				unit_view_data["combat_life_highlight"] = true
		if g.has_combat_life_charge(unit):
			var granted: Array = unit_view_data.get("aura_keywords", [])
			if not granted.has("sobrepujanca"):
				granted.append("sobrepujanca")
			unit_view_data["aura_keywords"] = granted
		if CardView.repulsao_of_view(unit.data(), unit_view_data) > 0:
			unit_view_data["repulsao_total"] = g.repulsao_of(unit)
		if int(unit.dot_markers.get("queimadura", 0)) > 0:
			unit_view_data["burn_damage"] = g.dot_damage("queimadura", unit, 1)
		unit_view_data["armor_total"] = g.armor_of(unit) # includes Armadura given by adjacent allies
		unit_view_data["constant_sources"] = g.constant_sources_of(unit) # who gives each Constante bonus (card overlay)
		unit_view_data["heal_block_turns_left"] = CardView.heal_block_turns_left(unit.heal_blocked_until, g.turn)
		# summoning sickness is only worth showing while it really keeps the unit from attacking
		unit_view_data["summoning_sick"] = unit.sick and not g.has_kw(unit, "rompante")
		# Condicional uses already spent THIS turn (Seymour's "(0/2)"): the stored count belongs to the turn it was spent in
		if int(unit.data().get("conditional_uses_per_turn", 0)) > 0:
			unit_view_data["conditional_uses_now"] = unit.conditional_uses if unit.conditional_uses_turn == g.turn else 0
		var once_readings := OnceTurnTracker.read(unit, g.turn)
		if not once_readings.is_empty():
			unit_view_data["once_turn_readings"] = once_readings
		# live "N/2" counters of effects that fire every N events (Mali), so the player can track each count
		var event_counters := unit.event_counters()
		if not event_counters.is_empty():
			unit_view_data["event_counters"] = event_counters
		# Constantes that depend on the deck (Ottilia): whether the bonus is on right now
		var constant_conditions := g.constant_conditions_of(unit)
		if not constant_conditions.is_empty():
			unit_view_data["constant_conditions"] = constant_conditions
		var cell := board_cell(slots_taken, i, p)
		var face_scale := minf(board_card_scale(), (cell.y - 3.0) / CardView.BASE.x) if _token_side_has_piles[p] else board_card_scale()
		if expanded:
			face_scale = minf(face_scale, float(plan["scale"]))
		var card_size := (CardView.BASE * face_scale).round()
		var card_position := Vector2(roundf(cell.x + (cell.y - card_size.x) / 2.0), roundf(y)) # whole pixels keep the card text crisp
		var card_rotation := 0.0
		var card_scale := Vector2.ONE
		# exhausted (tapped) units lie sideways: they already attacked or used an ability, and the
		# enemy can challenge them. Lying down, the card's height runs along the row, so it shrinks
		# toward its cell width — but never below TAPPED_MIN_SCALE: on a full row it just overlaps
		# the neighbours slightly, which looks more natural than a tiny card.
		if grid:
			card_position = (_combat_card_center(p, i, plan) - card_size * 0.5).round()
			if unit.exhausted:
				# Keep the tapped pose even when tokens reflow the formation. Fit the rotated face within its column.
				card_rotation = deg_to_rad(TAPPED_TILT_DEGREES)
				card_scale = Vector2.ONE * minf(1.0, (_combat_column_pitch(plan) - 6.0) / card_size.y)
		elif unit.exhausted:
			card_rotation = deg_to_rad(TAPPED_TILT_DEGREES)
			var fit_cell_scale := (cell.y - 6.0) / card_size.y
			card_scale = Vector2.ONE * clampf(fit_cell_scale, TAPPED_MIN_SCALE, 1.0)
			# Lying down, the card's width runs across the lane, so keeping its center would pull its front
			# edge BACK from the standing units. Instead we place that edge ahead of theirs, toward the divider.
			var lying_half_depth := card_size.x * card_scale.x / 2.0
			var standing_front_edge_y := y if p == viewer else y + card_size.y # the edge facing the divider
			var tapped_advance := TAPPED_FRONT_ADVANCE_PHONE if _is_phone() else TAPPED_FRONT_ADVANCE
			var tapped_center_y: float
			if p == viewer:
				tapped_center_y = standing_front_edge_y - tapped_advance + lying_half_depth
			else:
				tapped_center_y = standing_front_edge_y + tapped_advance - lying_half_depth
			card_position.y = roundf(tapped_center_y - card_size.y / 2.0)
		# the card of the last redraw stays (not drawn again) while what it shows is the same
		var unit_piece := "unit%d" % unit.uid
		var text_suffix: String = table_overlays.scale_suffix(p, CardDB.card(unit.card_id), unit.card_id)
		var unit_signature := [unit.card_id, unit_view_data, face_scale, text_suffix]
		var v: CardView = _kept_piece(unit_piece, unit_signature)
		if v != null and (v.dragging or v.inst != unit_view_data):
			table_keeper.drop(unit_piece) # a drag in progress is cut, as before; live data left changed is redrawn
			v = null
		var is_new_view := v == null
		if is_new_view:
			v = _new_battlefield_card(unit.card_id, unit_view_data, face_scale)
			v.text_suffix = text_suffix
			v.left_clicked.connect(_on_unit_click)
			v.right_clicked.connect(table_overlays.show_overlay)
			v.drag_started.connect(_unit_drag_start)
		_center_pivot(v)
		if v.has_meta(&"token_departure"):
			var motion: Tween = v.get_meta(&"token_departure")
			if motion and motion.is_valid():
				motion.kill()
			v.remove_meta(&"token_departure")
		v.position = card_position
		v.rotation = card_rotation
		v.scale = card_scale
		_decorate_unit(v, unit, p)
		# On touch a blocker can be dragged to the attacker it will stop.
		v.draggable = CardView.touch_ui() and p == viewer and viewer_can_act() and targeting.is_empty() \
				and g.combat_system().in_blockers_window(viewer)
		if is_new_view:
			table_keeper.keep(layer, unit_piece, v, unit_signature)
		views[unit.uid] = v
		if unit.card_id == "blyskartri":
			for counter: Dictionary in event_counters:
				if counter["event"] == "unit_speed_gained":
					_place_impulse_badge(v, counter)
					break
		else:
			var readings := PackedStringArray()
			for counter: Dictionary in event_counters:
				readings.append("%d/%d" % [int(counter["count"]), int(counter["goal"])])
			var limit := int(unit.data().get("conditional_uses_per_turn", 0))
			if limit > 1:
				readings.append("%d/%d" % [int(unit_view_data.get("conditional_uses_now", 0)), limit])
			if not readings.is_empty():
				_place_progress_badge(v, " | ".join(readings))
		v.tooltip_text = OnceTurnTracker.tooltip(OnceTurnTracker.battlefield_readings(once_readings))
		_place_once_turn_badge(v, once_readings)
		if not grid or face_scale >= 0.62:
			_combat_tags(v, unit)
		if unit.is_token() and _token_combat_ids.has(unit.uid) and targeting.is_empty():
			v.highlight = SEL if g.combat_system().selected_attackers.has(unit.uid) or g.combat_system().declared_attackers.has(unit.uid) else OK
		if unit.is_frozen():
			_tag(v, "CONGELADA", ICE)
		if unit.is_stunned():
			_tag(v, "ATORDOADA", CardView.STUN_COL)
		if not unit.equipped_cards.is_empty():
			_render_equipment_preview(unit, p, v, y)
			_render_equipment_badge(unit, p, v, y, card_size)


## Same attachment model as the order badge, but opposite it on the face.
## Use the visual bounds so the counter stays upright when the creature taps.
func _place_impulse_badge(v: CardView, counter: Dictionary) -> void:
	var tracker := v.get_node_or_null("ImpulseTracker")
	if tracker == null:
		tracker = preload("res://scripts/ui/impulse_tracker.gd").new()
		tracker.name = &"ImpulseTracker"
		tracker.z_index = 19
		v.add_child(tracker)
	tracker.call("place_on", v, _is_phone())
	tracker.call("sync_count", int(counter["count"]), int(counter["goal"]))


## Ratios that used to share a line with the rules tag. Keep just the live numbers.
func _place_progress_badge(v: CardView, text: String) -> void:
	var badge := make_label(text, 14, Color("#dcf5ec"), HORIZONTAL_ALIGNMENT_CENTER, "heavy", 2)
	badge.name = &"BoardProgress"
	badge.set_meta(TABLE_DECORATION, true)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.z_index = 13
	var plate := UITheme.box(Color("#15202b"), 6, Color("#66889b"), 1)
	plate.content_margin_left = 6
	plate.content_margin_right = 6
	plate.content_margin_top = 2
	plate.content_margin_bottom = 2
	badge.add_theme_stylebox_override("normal", plate)
	v.add_child(badge)
	badge.reset_size()
	var pose := v.get_transform()
	var center := pose * (v.size * 0.5)
	badge.rotation = -v.rotation
	badge.scale = Vector2.ONE / v.scale
	badge.position = pose.affine_inverse() * (center - badge.size * 0.5).round()


func _place_once_turn_badge(v: CardView, readings: Array[Dictionary]) -> void:
	readings = OnceTurnTracker.battlefield_readings(readings)
	if readings.is_empty():
		return
	var statuses := PackedStringArray()
	var spent_count := 0
	for entry: Dictionary in readings:
		statuses.append("1/1" if entry.spent else "0/1")
		if entry.spent:
			spent_count += 1
	var ink := Color("#d8f7ef") if spent_count == 0 else Color("#e8dbf7") if spent_count < readings.size() else Color("#c4c6ce")
	var edge := Color("#628f87") if spent_count == 0 else Color("#7d6c96") if spent_count < readings.size() else Color("#666978")
	var badge := make_label(" | ".join(statuses), 12, ink, HORIZONTAL_ALIGNMENT_CENTER, "heavy", 2)
	badge.name = &"BoardTurnUses"
	badge.set_meta(TABLE_DECORATION, true)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A child of the face, not a global overlay: cannot cover the stack or modals.
	var plate := UITheme.box(Color("#161d29"), 6, edge, 1)
	plate.content_margin_left = 5
	plate.content_margin_right = 5
	plate.content_margin_top = 1
	plate.content_margin_bottom = 1
	badge.add_theme_stylebox_override("normal", plate)
	v.add_child(badge)
	badge.reset_size()
	var pose := v.get_transform()
	var center := pose * (v.size * 0.5)
	const GROWTH := 1.7
	const TOP_INSET := 2.0
	# Use the visible top edge, even when the card is turned sideways.
	var half_height := (absf(pose.x.y) * v.size.x + absf(pose.y.y) * v.size.y) * 0.5
	badge.rotation = -v.rotation
	badge.scale = Vector2.ONE * GROWTH / v.scale
	badge.position = pose.affine_inverse() * Vector2(
		center.x - badge.size.x * GROWTH * 0.5,
		center.y - half_height + TOP_INSET,
	)


func _render_equipment_preview(unit: Card, owner: int, unit_view: CardView, board_y: float) -> void:
	var preview_count := mini(2, unit.equipped_cards.size())
	for preview_index in preview_count:
		var worn_index := unit.equipped_cards.size() - preview_count + preview_index
		var worn: Card = unit.equipped_cards[worn_index]
		var equipment_data := { "uid": worn.uid }
		if worn.durability_left() >= 0:
			equipment_data["durability_left"] = worn.durability_left()
		var preview := _new_battlefield_card(worn.card_id, equipment_data, board_card_scale())
		var peek := 6 + 6 * preview_index
		preview.position = Vector2(
			unit_view.position.x + 4 + 4 * preview_index,
			roundf(board_y + peek if owner == viewer else board_y - peek),
		)
		if viewer_can_act() and _is_target(worn.uid):
			preview.highlight = TARGET
			preview.left_clicked.connect(func(_card: CardView): _click_worn_preview(worn.uid))
		preview.right_clicked.connect(table_overlays.show_overlay)
		layer.add_child(preview)
		layer.move_child(preview, unit_view.get_index())
		views["eqpreview%d_%d" % [unit.uid, preview_index]] = preview


func _render_equipment_badge(unit: Card, owner: int, unit_view: CardView, board_y: float, card_size: Vector2) -> void:
	var equipment_count := unit.equipped_cards.size()
	var badge := Button.new()
	badge.text = "%d EQ." % equipment_count
	badge.custom_minimum_size = Vector2(78, 28)
	badge.size = badge.custom_minimum_size
	badge.add_theme_font_size_override("font_size", 13)
	badge.focus_mode = Control.FOCUS_NONE
	badge.z_index = 20
	var tooltip := "Clique para inspecionar os equipamentos:"
	for index in mini(4, equipment_count):
		var worn: Card = unit.equipped_cards[index]
		tooltip += "\n- " + String(CardDB.card(worn.card_id).get("name", worn.card_id))
	if equipment_count > 4:
		tooltip += "\n- e mais %d" % (equipment_count - 4)
	badge.tooltip_text = tooltip
	badge.pressed.connect(_equipment_badge_clicked.bind(unit.uid))
	var x := roundf(unit_view.position.x + (unit_view.size.x - badge.size.x) / 2.0)
	var y := roundf(board_y + card_size.y + 14.0 if owner == viewer else board_y - badge.size.y - 14.0)
	badge.position = Vector2(x, y)
	layer.add_child(badge)
	views["eqbadge%d" % unit.uid] = badge


## A tapped, not Congelada Provocação unit holds the barrier on the divider (drawn by TableView) shut
## except in front of itself. Returns whether `unit` is holding it right now.
## Cards are rebuilt on every render, so we remember last render's state per unit: one that was not
## barring and now is makes the barrier slam shut at its x. A unit seen for the first time only
## slams when it just entered (Provocação enters tapped).
## Loose artifacts and enchantments share table space, not rules or pickers.
const ENCHANT_TINT := Color("#bb9dea")
const PERMANENT_GAP := 16.0
const DESKTOP_PERMANENT_GAP := 8.0
const DESKTOP_ENEMY_SANCTUARY_GAP := 16.0
var _desktop_permanent_rects := {}

func _mana_hud_x(width: float) -> float:
	return lane_cx - LeaderView.CX - width - 39.0


func _phone_enemy_rail(p: int) -> bool:
	return p != viewer and _is_phone()


func _side_rail_rect(p: int) -> Rect2:
	if _phone_enemy_rail(p):
		# The upper right belongs to the opponent's hand. Anchor public permanents to
		# the other side of the resource display, above the Sanctuary and battle lane.
		var edge := _mana_hud_x(ManaOrbHudScript.FRAME_WIDTH) - ManaOrbHudScript.FRAME_BLEED.x - 12.0
		var start := maxf(SANCTUARY_X, edge - 450.0)
		return Rect2(start, 2.0, edge - start, ArtifactRailScript.HEIGHT)
	var left := lane_cx + 120.0
	var right := col_x - (98.0 if p == viewer else 214.0) # opponent still needs room for the exile pile
	return Rect2(left, 680.0 if p == viewer else 8.0, maxf(220.0, right - left), ArtifactRailScript.HEIGHT)


func _desktop_permanent_rect(p: int) -> Rect2:
	var edge := _mana_hud_x(ManaOrbHudScript.FRAME_WIDTH) - ManaOrbHudScript.FRAME_BLEED.x - 12.0
	var left := maxf(SANCTUARY_X, -position.x + 12.0)
	var width := clampf(edge - left, 220.0, 330.0)
	if p != viewer:
		# Use the space above the stage when available, without clipping stacked cards.
		var top := maxf(1.0 - DESKTOP_ENEMY_SANCTUARY_GAP, _screen_top() + 1.0)
		return Rect2(left, top, width, SANCTUARY_Y_OP - DESKTOP_ENEMY_SANCTUARY_GAP - top)
	var y := SANCTUARY_Y_ME + 309.0
	const HEIGHT := 150.0
	# Measure the resting fan, including the rotated corners of prepared cards.
	# A large hand narrows this strip instead of forcing every card into a thumbnail.
	for view: CardView in _hand_views_in_order:
		var rest: Dictionary = view.get_meta("rest", {})
		var pos: Vector2 = rest.get("pos", view.position)
		var rot: float = rest.get("rot", view.rotation)
		var pivot := view.pivot_offset
		var bounds := Transform2D(rot, pos + pivot - pivot.rotated(rot)) * Rect2(Vector2.ZERO, view.size)
		if bounds.position.y < y + HEIGHT + 5.0 and bounds.end.y > y:
			width = minf(width, bounds.position.x - left - 9.0)
	return Rect2(left, y, maxf(width, 85.0), HEIGHT)


func _desktop_permanent_scale(p: int, total: int, area: Rect2) -> float:
	var height_scale := (area.size.y - 11.0) / CardView.BASE.y
	var width_scale := (area.size.x - ArtifactRailScript.INSET * 2.0 - (26.0 if total > 1 else 0.0)) / CardView.BASE.x
	var preferred := (0.82 if p == viewer else 0.72) if total <= 3 else ArtifactRailScript.CARD_SCALE
	return clampf(minf(height_scale, width_scale), 0.45, preferred)


func _partition_desktop_permanents(area: Rect2, artifacts: int, charms: int, face_scale: float) -> Array[Rect2]:
	if artifacts == 0 or charms == 0:
		return [area, area]
	var usable := area.size.x - DESKTOP_PERMANENT_GAP
	var face_width := ArtifactRailScript.INSET * 2.0 + CardView.BASE.x * face_scale
	if usable < face_width * 2.0:
		# Shared fan: leave a clickable edge on the artifact rather than shrinking both faces.
		var first_rect := Rect2(area.position, Vector2(face_width, area.size.y))
		var second_rect := Rect2(Vector2(area.end.x - face_width, area.position.y), first_rect.size)
		return [first_rect, second_rect]
	var first := face_width + minf(artifacts - 1, 5) * 65.0
	var second := face_width + minf(charms - 1, 5) * 65.0
	var min_artifacts := face_width + (ArtifactRailScript.OVERFLOW_WIDTH if artifacts > 1 else 0.0)
	var min_charms := face_width + (ArtifactRailScript.OVERFLOW_WIDTH if charms > 1 else 0.0)
	var reserve_both := usable >= min_artifacts + min_charms
	var width := clampf(usable * first / (first + second), min_artifacts if reserve_both else face_width,
		usable - (min_charms if reserve_both else face_width))
	return [Rect2(area.position, Vector2(width, area.size.y)),
		Rect2(area.position + Vector2(width + DESKTOP_PERMANENT_GAP, 0.0), Vector2(usable - width, area.size.y))]


## Both player perspectives use the left shelf. The opponent on phones keeps its
## separate, top-left rail above the sanctuary to avoid the hand and play lane.
func _uses_left_permanent_shelf(p: int) -> bool:
	return p == viewer or not _is_phone()


func enchantment_rail_rect(p: int) -> Rect2:
	if _uses_left_permanent_shelf(p):
		return _desktop_permanent_rects[p][1] if _desktop_permanent_rects.has(p) else _desktop_permanent_rect(p)
	var rect := _side_rail_rect(p)
	var width := clampf(rect.size.x * 0.35, 103.0, 246.0)
	return Rect2(rect.end.x - width, rect.position.y, width, rect.size.y)


func artifact_rail_rect(p: int) -> Rect2:
	if _uses_left_permanent_shelf(p):
		return _desktop_permanent_rects[p][0] if _desktop_permanent_rects.has(p) else _desktop_permanent_rect(p)
	var rect := _side_rail_rect(p)
	if g != null and not g.players[p].get("enchantments", []).is_empty():
		rect.size.x = enchantment_rail_rect(p).position.x - rect.position.x - PERMANENT_GAP
	return rect


func _open_artifact_grid(p: int, enchantments := false) -> void:
	if g == null or _input_must_wait() or aim_drag:
		return
	_close_artifact_grid()
	table_overlays.close_overlay()
	table_overlays.close_graveyard()
	artifact_grid = ArtifactGridScript.new()
	artifact_grid.setup(Vector2(stage_w, STAGE_H), p, p == viewer, _leader_color(p), commander_rules_enabled(), enchantments)
	artifact_grid.closed.connect(_close_artifact_grid)
	artifact_grid.chosen.connect(_choose_grid_artifact)
	add_child(artifact_grid)
	_refresh_artifact_grid()
	Sfx.play("ui_click")


func _close_artifact_grid() -> void:
	if not is_instance_valid(artifact_grid):
		return
	var old := artifact_grid
	artifact_grid = null
	remove_child(old)
	old.queue_free()


func _choose_grid_artifact(card: CardView, inspect: bool) -> void:
	var uid := card.uid
	if g == null or not is_instance_valid(artifact_grid):
		return
	var relic: Card = g.find_enchantment(uid) if artifact_grid.enchantments else g.find_relic(uid)
	if relic == null:
		_refresh_artifact_grid()
		return
	if not targeting.is_empty() and not inspect:
		if viewer_can_act() and _is_target(uid) and not _input_must_wait():
			_close_artifact_grid()
			_fire_target(uid)
		return
	# The grid keeps its scroll position behind the detail overlay. The detail overlay already owns Ativar and Equipar.
	table_overlays.show_overlay(card)


func _artifact_view_data(relic: Card) -> Dictionary:
	var data := { "uid": relic.uid, "compact_artifact": true, "supreme_shield": relic.supreme_shield }
	if relic.durability_left() >= 0:
		data["durability_left"] = relic.durability_left()
	if relic.data().has("momentum_store"):
		data["stored_momentum"] = relic.stored_momentum
	var goal := int(relic.data().get("healing_goal", 0))
	if goal > 0:
		data["healing_goal"] = goal
		data["healing_progress"] = relic.healing_progress
	return data


func _refresh_artifact_grid() -> void:
	if not is_instance_valid(artifact_grid) or g == null:
		return
	var p := artifact_grid.side
	var entries: Array = []
	for group: Array in _artifact_groups(p, artifact_grid.enchantments):
		var relic: Card = group.back()
		var aiming := not targeting.is_empty()
		var legal := _is_target(relic.uid)
		var can_equip := not artifact_grid.enchantments and not aiming and p == viewer and viewer_can_act() and g.can_equip_from_field(viewer, relic.uid)
		entries.append({
			"id": relic.card_id, "view": _artifact_view_data(relic), "count": group.size(),
			"suffix": table_overlays.scale_suffix(p, CardDB.card(relic.card_id), relic.card_id),
			"name": card_name(relic.card_id), "outline": TARGET if legal else (OK if can_equip else Color.TRANSPARENT),
			"ability": not aiming and p == viewer and viewer_can_act() and g.can_activate(viewer, relic.uid, true)
		})
	artifact_grid.refresh(entries, not targeting.is_empty())


func artifact_aim_origin(uid: int) -> Vector2:
	var source: Control = views.get(uid)
	if is_instance_valid(source):
		return visual_rect_of(source).get_center()
	var relic := g.find_relic(uid)
	if relic != null:
		return layer.get_global_transform() * artifact_rail_rect(relic.owner).get_center()
	var charm: Card = g.find_enchantment(uid)
	return layer.get_global_transform() * enchantment_rail_rect(charm.owner).get_center() if charm != null else Vector2.ZERO


## In table order by first occurrence, just like the Fonte piles. Distinct live states never share a face.
func _artifact_groups(p: int, enchantments := false) -> Array:
	var groups: Array = []
	var indices := {}
	for relic: Card in (g.players[p].get("enchantments", []) if enchantments else g.players[p]["relics"]):
		var state := relic.to_dict()
		state.erase("uid")
		var selected := not _target_selection_numbers(relic.uid).is_empty() or _is_target(relic.uid) \
			or int(targeting.get("uid", 0)) == relic.uid
		var identity := var_to_str([state, relic.durability_left(), relic.exhausted, relic.activated_turn == g.turn,
			relic.activated_zone_used, relic.used_turn, relic.zone_used_effects, relic.uid if selected else 0])
		if not indices.has(identity):
			indices[identity] = groups.size()
			groups.append([])
		(groups[indices[identity]] as Array).append(relic)
	return groups


func _render_permanent_rails(p: int) -> void:
	var artifacts := _artifact_groups(p)
	var charms := _artifact_groups(p, true)
	var left_shelf := _uses_left_permanent_shelf(p)
	var scale := ArtifactRailScript.CARD_SCALE
	if left_shelf:
		var area := _desktop_permanent_rect(p)
		scale = _desktop_permanent_scale(p, artifacts.size() + charms.size(), area)
		_desktop_permanent_rects[p] = _partition_desktop_permanents(area, artifacts.size(), charms.size(), scale)
	_render_side_rail(p, false, artifacts, scale)
	if not charms.is_empty():
		_render_side_rail(p, true, charms, scale if left_shelf else 0.54)


func _render_side_rail(p: int, enchantments: bool, groups: Array, scale: float) -> void:
	var left_shelf := _uses_left_permanent_shelf(p)
	var rect := enchantment_rail_rect(p) if enchantments else artifact_rail_rect(p)
	var face_width := CardView.BASE.x * scale + 2.0 * ArtifactRailScript.INSET
	var compact: bool = rect.size.x < face_width + ArtifactRailScript.OVERFLOW_WIDTH if left_shelf else (
		enchantments or not g.players[p].get("enchantments", []).is_empty())
	var pitch := 57.0 if left_shelf and enchantments else ArtifactRailScript.PITCH
	var overflow := groups.size() > ArtifactRailScript.capacity(rect.size.x, false, scale, pitch)
	if not left_shelf and compact and overflow:
		scale = minf(scale, 0.55)
	var capacity := ArtifactRailScript.capacity(rect.size.x, overflow and not compact, scale, pitch)
	var visible_groups := groups if not overflow else groups.slice(-capacity)
	var hidden := groups.size() - visible_groups.size()
	var hidden_targets := false
	var hidden_goals: Array[Dictionary] = []
	for i in range(hidden):
		var relic: Card = groups[i].back()
		hidden_targets = hidden_targets or _is_target(relic.uid)
		var goal := int(relic.data().get("healing_goal", 0))
		if goal > 0:
			hidden_goals.append({"name": card_name(relic.card_id), "progress": relic.healing_progress,
				"goal": goal, "count": groups[i].size()})
	var piece := ("enchantment_rail%d" if enchantments else "artifact_rail%d") % p
	var tint := ENCHANT_TINT if enchantments else _leader_color(p)
	var signature := [rect.size, hidden, hidden_targets, tint, compact, left_shelf, hidden_goals]
	var rail: Control = _kept_piece(piece, signature)
	if rail == null:
		rail = ArtifactRailScript.new()
		rail.setup(rect.size.x, tint, hidden, hidden_targets, enchantments, compact, rect.size.y, left_shelf, hidden_goals)
		rail.overflow_requested.connect(_open_artifact_grid.bind(p, enchantments))
		table_keeper.keep(layer, piece, rail, signature)
	rail.position = rect.position
	if not enchantments:
		_artifact_rails[p] = rail
	var right_anchor := 0.0
	if _phone_enemy_rail(p) and not visible_groups.is_empty():
		var last := ArtifactRailScript.card_offset(visible_groups.size() - 1, visible_groups.size(), rect.size.x, overflow and not compact, scale)
		var reserve := ArtifactRailScript.OVERFLOW_WIDTH if overflow and not compact else 0.0
		right_anchor = maxf(0.0, rect.size.x - reserve - ArtifactRailScript.INSET - last.x - CardView.BASE.x * scale)
	for j in visible_groups.size():
		var group: Array = visible_groups[j]
		var relic: Card = group.back()
		var relic_view_data := _artifact_view_data(relic)
		var once_readings := OnceTurnTracker.read(relic, g.turn)
		if not once_readings.is_empty():
			relic_view_data["once_turn_readings"] = once_readings
		var healing_goal := int(relic_view_data.get("healing_goal", 0))
		if healing_goal > 0:
			relic_view_data["board_healing_badge"] = true
		var relic_piece := ("enchantment%d" if enchantments else "relic%d") % relic.uid
		var text_suffix: String = table_overlays.scale_suffix(p, CardDB.card(relic.card_id), relic.card_id)
		var relic_signature := [relic.card_id, relic_view_data, scale, text_suffix, group.size()]
		var v: CardView = _kept_piece(relic_piece, relic_signature)
		if v != null and (v.dragging or v.inst != relic_view_data):
			table_keeper.drop(relic_piece)
			v = null
		var is_new_view := v == null
		if is_new_view:
			v = _new_battlefield_card(relic.card_id, relic_view_data, scale)
			v.text_suffix = text_suffix
			v.tooltip_text = card_name(relic.card_id)
			v.left_clicked.connect(_on_enchantment_click if enchantments else _on_relic_click)
			v.right_clicked.connect(table_overlays.show_overlay)
			if not enchantments:
				v.drag_started.connect(_relic_drag_start) # only fires while the relic is draggable
			ArtifactRailScript.dress_stack(v, group.size())
			if healing_goal > 0:
				var tracker := ArtifactRailScript.healing_badge(relic.healing_progress, healing_goal)
				tracker.position = Vector2(roundf((v.size.x - tracker.size.x) / 2.0), v.size.y - tracker.size.y + 2.0)
				v.add_child(tracker)
			var storage_limit := int(relic.data().get("momentum_store", 0))
			if storage_limit > 0:
				# Centered on the face, above the bottom-right durability shield.
				var charge := make_label("%d/%d" % [relic.stored_momentum, storage_limit], 15, Color("#dcf5ec"), HORIZONTAL_ALIGNMENT_CENTER, "heavy", 3)
				charge.name = &"StoredMomentumCount"
				charge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				charge.size = Vector2(v.size.x, 22)
				charge.position.y = roundf(v.size.y * 0.48 - charge.size.y * 0.5)
				v.add_child(charge)
		_center_pivot(v)
		v.position = rect.position + ArtifactRailScript.card_offset(j, visible_groups.size(), rect.size.x, overflow and not compact, scale) + Vector2(right_anchor, 0.0)
		v.ability_ready = p == viewer and targeting.is_empty() and viewer_can_act() and g.can_activate(viewer, relic.uid, true)
		var can_equip := not enchantments and p == viewer and targeting.is_empty() and viewer_can_act() and g.can_equip_from_field(viewer, relic.uid)
		v.draggable = can_equip and not _input_must_wait()
		var outline := OK if can_equip else Color.TRANSPARENT
		var selected_numbers: Array = [] if enchantments else _target_selection_numbers(relic.uid)
		if not selected_numbers.is_empty():
			outline = SEL
			_add_target_badges(v, selected_numbers)
		elif _is_target(relic.uid):
			outline = TARGET
		v.highlight = outline
		if is_new_view:
			table_keeper.keep(layer, relic_piece, v, relic_signature)
		var once_tooltip := OnceTurnTracker.tooltip(OnceTurnTracker.battlefield_readings(once_readings))
		v.tooltip_text = card_name(relic.card_id) + ("\n" + once_tooltip if not once_tooltip.is_empty() else "")
		_place_once_turn_badge(v, once_readings)
		views[relic.uid] = v


func _normal_row(p: int) -> Array:
	return g.players[p]["board"].filter(func(card: Card): return not card.is_token())


func _token_groups(p: int) -> Dictionary:
	var piles := {}
	for card: Card in g.players[p]["board"]:
		if not card.is_token() or _token_combat_ids.has(card.uid):
			continue
		var key := card.token_stack_key()
		if not piles.has(key):
			piles[key] = []
		piles[key].append(card)
	return piles


## Idle piles use the free lane in every phase: only actual combat actors take
## space away from them, never the transition into the combat phase by itself.
func _token_shelf_plan(p: int, piles: Dictionary) -> Dictionary:
	var keys: Array = piles.keys()
	if keys.is_empty():
		return {"keys": [], "hidden": 0, "reserved": 0.0}
	var lane := TableView.ENEMY_LANE
	var has_horde: bool = not _token_horde_cards[p].is_empty() or not _token_replay_visual[p].is_empty()
	var creature_slots := laid_out_slots(p) + _combat_token_row(p).size() - g.slots_used(p) + int(has_horde)
	var regular_pitch := CardView.BASE.x * board_card_scale() * 0.87
	var available := lane.size.x - (creature_slots * regular_pitch + 20.0 if creature_slots > 0 else 18.0)
	var capacity := maxi(1, floori((available + TOKEN_SHELF_GAP) / (TokenShelfScript.WIDTH + TOKEN_SHELF_GAP)))
	var shown := mini(capacity, keys.size())
	var gaps := (shown - 1) * TOKEN_SHELF_GAP
	var shelf_scale := 1.0
	# Keep the old visible count/overflow threshold. Spend only genuinely spare
	# horizontal space on larger own piles, without squeezing a combat horde.
	if p == viewer and not has_horde:
		shelf_scale = clampf((available - gaps) / (shown * TokenShelfScript.WIDTH), 1.0, OWN_TOKEN_SHELF_MAX_SCALE)
	var span := shown * TokenShelfScript.WIDTH * shelf_scale + gaps
	return {"keys": keys.slice(0, shown), "hidden": keys.size() - shown, "reserved": span + 10.0, "span": span, "scale": shelf_scale}


func _token_shelf_scale(p: int) -> float:
	return float(_token_shelf_plans[p].get("scale", 1.0))


func _token_shelf_position(p: int, index := 0) -> Vector2:
	var plan: Dictionary = _token_shelf_plans[p]
	var y := board_lane_y(p) + (9.0 if p == viewer else 0.0)
	if plan.has("span"):
		var shelf_scale := _token_shelf_scale(p)
		if shelf_scale > 1.0:
			# Grow upward first; the higher mobile starting position may also
			# use a little room below rather than overlap the central divider.
			y = clampf(y - TokenShelfScript.HEIGHT * (shelf_scale - 1.0),
				TableView.MY_LANE.position.y + 2.0, TableView.MY_LANE.end.y - TokenShelfScript.HEIGHT * shelf_scale)
		var lane := TableView.ENEMY_LANE
		var span := float(plan["span"])
		var x := lane.end.x - span - 7.0
		var count := laid_out_slots(p)
		if not _token_formation_active and count == 0:
			x = lane.get_center().x - span * 0.5
		elif not _token_formation_active:
			var last := board_cell(count, count - 1, p)
			x = minf(x, last.x + last.y + 9.0)
		return Vector2(x + index * (TokenShelfScript.WIDTH * shelf_scale + TOKEN_SHELF_GAP), y)
	return _combat_token_shelf_position(p)


func _token_shelf_anchor(p: int, index: int, offset: Vector2) -> Vector2:
	return _token_shelf_position(p, index) + offset * _token_shelf_scale(p)


func _token_deployment_origins(p: int) -> Dictionary:
	var keys: Array = _token_shelf_plans[p].get("keys", [])
	var origin := Vector2(62, 86)
	# Hidden stacks launch from their shared +N shelf; without a shelf use the old fallback.
	var by_key := {"": _token_shelf_anchor(p, maxi(0, keys.size() - 1), origin)}
	for index in keys.size():
		by_key[keys[index]] = _token_shelf_anchor(p, index, origin)
	return by_key


func _combat_token_shelf_position(p: int) -> Vector2:
	var count := laid_out_slots(p) + _combat_token_row(p).size() - g.slots_used(p)
	var right := TableView.ENEMY_LANE.end.x - TokenShelfScript.WIDTH - 7.0
	var lane := TableView.ENEMY_LANE
	var x := lane.get_center().x - TokenShelfScript.WIDTH / 2.0 if count == 0 else right
	if count > 0 and count < 8 and not _token_formation_active:
		var last := board_cell(count, count - 1, p)
		x = minf(right, last.x + last.y + 6.0)
	return Vector2(x, board_lane_y(p) + (9 if p == viewer else 0))


## Capture the visible face of a stacked token before the table draws the new state.
func _pile_replacement_face(info: Dictionary, allow_overflow := false) -> Dictionary:
	var p := int(info["owner"])
	var key: String = info["key"]
	var plan: Dictionary = _token_shelf_plans[p]
	var keys: Array = plan.get("keys", [])
	var idx := keys.find(key)
	var hidden := idx < 0
	if hidden:
		if not allow_overflow or keys.is_empty() or int(plan.get("hidden", 0)) == 0:
			return {}
		idx = keys.size() - 1
	var to_fx := fx.get_global_transform_with_canvas().affine_inverse() * layer.get_global_transform_with_canvas()
	var card_size := CardView.BASE * 0.84
	return {
		"card_id": info["card_id"],
		"inst": info["inst"],
		"pose": {"c": to_fx * _token_shelf_anchor(p, idx, Vector2(16, 16) + card_size * 0.5),
			"rot": 0.0, "w": (to_fx.basis_xform(Vector2(card_size.x * _token_shelf_scale(p), 0.0))).length()},
		"has_overflow": idx == keys.size() - 1 and int(plan.get("hidden", 0)) > 0,
		"hidden": hidden,
	}


## An effect can hit a ficha without bringing it out of its idle pile.
func _capture_pile_effect_targets(events: Array) -> Dictionary:
	var result := {}
	if not is_instance_valid(layer) or not is_instance_valid(fx):
		return result
	for e: Dictionary in events:
		if e["type"] not in ["damage", "heal", "shield_break", "buff", "dot", "freeze", "exhaust", "stun", "condemn", "tide_mark", "magic_shield_break", "supreme_shield_break"]:
			continue
		if e.get("combat_hit", false):
			continue
		var uid := int(e.get("uid", 0))
		if result.has(uid) or views.has(uid) or not _token_idle_snapshots.has(uid):
			continue
		var face := _pile_replacement_face(_token_idle_snapshots[uid], true)
		if not face.is_empty():
			result[uid] = face["pose"]["c"]
	return result


func _remaining_pile_departures(departed: Dictionary) -> Array:
	if departed.is_empty():
		return []
	var live := [_token_groups(0), _token_groups(1)]
	for key: Array in departed:
		if departed[key].get("hidden", false) or live[int(key[0])].has(key[1]):
			departed[key]["pose"]["c"] += Vector2(-22, -23)
	return departed.values()


func _capture_departing_pile_members(events: Array, old: Dictionary) -> Dictionary:
	var departed := {}
	if not is_instance_valid(layer) or not is_instance_valid(fx):
		return departed
	for e: Dictionary in events:
		if e["type"] != "death":
			continue
		var uid := int(e["uid"])
		if old.has(uid) or _token_replay_hordes.has(uid) or not _token_idle_snapshots.has(uid):
			continue
		var info: Dictionary = _token_idle_snapshots[uid]
		var key := [info["owner"], info["key"]]
		if departed.has(key):
			continue # One representative per visible pile, even for mass replacements.
		var face := _pile_replacement_face(info, true)
		if not face.is_empty():
			face["uid"] = uid
			departed[key] = face
	return departed


func _find_pile_replacements(events: Array, departed: Dictionary) -> Array:
	var result := []
	if departed.is_empty():
		return result
	var seen_deaths := {}
	for e: Dictionary in events:
		var uid := int(e.get("uid", 0))
		match e["type"]:
			"death":
				seen_deaths[uid] = true
			"summon":
				if views.has(uid) or not _token_idle_snapshots.has(uid):
					continue
				var info: Dictionary = _token_idle_snapshots[uid]
				var key := [info["owner"], info["key"]]
				if not departed.has(key) or not seen_deaths.has(departed[key]["uid"]):
					continue
				var fresh := _pile_replacement_face(info)
				if fresh.is_empty():
					continue
				fresh["uid"] = uid
				var shelf: Control
				for node in layer.get_children():
					if not node.is_queued_for_deletion() and node.get_meta(&"token_shelf_owner", -1) == key[0] and node.get_meta(&"token_shelf_key", "") == key[1]:
						shelf = node as Control
						break
				var pair := {"dead": departed[key], "fresh": fresh, "shelf": null}
				if is_instance_valid(shelf) and not fresh["has_overflow"] and _token_groups(int(key[0]))[key[1]].size() == 1:
					pair["shelf"] = shelf
				else:
					# Don't cover any surviving members or the +N control.
					for face: Dictionary in [pair["dead"], fresh]:
						face["pose"]["c"] += Vector2(-22, -23)
				result.append(pair)
				departed.erase(key)
	return result


## Snapshot pile origins for firing tokens, including tokens that leave the board
## before the final render. Positions are shared by all members of a visible pile.
func _token_projectile_origins(events: Array) -> Dictionary:
	var origins := {}
	if not is_instance_valid(layer) or not is_instance_valid(fx):
		return origins
	var to_fx := fx.get_global_transform_with_canvas().affine_inverse() * layer.get_global_transform_with_canvas()
	for e: Dictionary in events:
		if e["type"] not in ["trigger", "resolve", "effect_choice_chosen"]:
			continue
		var uid := int(e.get("uid", 0))
		if not _token_idle_snapshots.has(uid) or origins.has(uid):
			continue
		var info: Dictionary = _token_idle_snapshots[uid]
		var p := int(info["owner"])
		var keys: Array = _token_shelf_plans[p].get("keys", [])
		if keys.is_empty():
			continue
		var index := keys.find(info["key"])
		if index < 0:
			index = keys.size() - 1 # Hidden piles share the +N shelf.
		origins[uid] = to_fx * _token_shelf_anchor(p, index, Vector2(59, 77))
	return origins


func _token_shelf_center_local(p: int, uid := 0) -> Vector2:
	var keys: Array = _token_shelf_plans[p].get("keys", [])
	var c: Card = g.find_unit(uid) if uid > 0 else null
	var index := keys.find(c.token_stack_key()) if c != null else 0
	if index < 0:
		index = maxi(0, keys.size() - 1)
	return _token_shelf_anchor(p, index, Vector2(59, 77))


func _token_shelf_center(p: int, uid := 0) -> Vector2:
	return layer.get_global_transform() * _token_shelf_center_local(p, uid)


## Aiming bypasses normal GUI handling, so pick the actual pile under the pointer.
func _token_shelf_hit(p: int, screen_pos: Vector2) -> int:
	var plan: Dictionary = _token_shelf_plans[p]
	var keys: Array = plan.get("keys", [])
	var local_point := layer.get_global_transform().affine_inverse() * screen_pos
	var shelf_scale := _token_shelf_scale(p)
	for i in keys.size():
		var point_in_pile := (local_point - _token_shelf_position(p, i)) / shelf_scale
		if Rect2(Vector2.ZERO, Vector2(TokenShelfScript.WIDTH, 166)).has_point(point_in_pile):
			return i
		if i == keys.size() - 1 and int(plan["hidden"]) > 0 and Rect2(9, 168, TokenShelfScript.WIDTH - 18, 29).has_point(point_in_pile):
			return keys.size()
	return -1


func _token_states(c: Card) -> Array:
	var states: Array = []
	if c.is_stunned(): states.append("Atordoada")
	if c.is_frozen(): states.append("Congelada")
	if c.exhausted: states.append("Virada")
	if c.sick and not g.has_kw(c, "rompante"): states.append("Enjoada")
	if c.is_silenced(): states.append("Silenciada")
	if c.damage > 0: states.append("Ferida")
	if c.shield or c.magic_shield or c.supreme_shield: states.append("Com Escudo")
	for status in c.dot_markers:
		if int(c.dot_markers[status]) > 0:
			states.append(String(status).capitalize())
	return states


func _token_stack_face(c: Card) -> Dictionary:
	return {"atk": c.atk, "hp": c.hp, "damage": 0, "temp_atk": 0, "over": c.over}


func _render_token_shelf(p: int) -> void:
	var piles := _token_groups(p)
	_token_side_has_piles[p] = not piles.is_empty()
	var plan := _token_shelf_plan(p, piles)
	_token_shelf_plans[p] = plan
	var keys: Array = plan["keys"]
	for index in keys.size():
		var key: String = keys[index]
		var is_last := index == keys.size() - 1
		var remaining := int(plan["hidden"]) if is_last else 0
		var overflow_highlight := Color.TRANSPARENT
		if remaining > 0:
			for hidden_key: String in piles:
				if hidden_key in keys:
					continue
				var hidden_pile: Array = piles[hidden_key]
				if not targeting.is_empty() and hidden_pile.any(func(c: Card): return _is_target(c.uid)):
					overflow_highlight = TARGET
					break
				if _top_combat_token(p, hidden_pile) != 0:
					overflow_highlight = OK
					break
		_render_token_pile(p, key, piles[key], index, remaining, overflow_highlight, bool(plan.get("combat", false)))


func _render_token_pile(p: int, key: String, biggest: Array, index: int, remaining: int, overflow_highlight: Color, combat_shelf: bool) -> void:
	var hot := biggest.any(func(c: Card): return _is_target(c.uid))
	var state_counts := {}
	for card: Card in biggest:
		for status: String in _token_states(card):
			state_counts[status] = int(state_counts.get(status, 0)) + 1
	var attack_count := 0
	var block_count := 0
	if g.phase == "combat":
		var combat := g.combat_system()
		var attacks: Array = combat.declared_attackers if not combat.declared_attackers.is_empty() else combat.selected_attackers
		for card: Card in biggest:
			attack_count += int(card.uid in attacks)
			block_count += int(combat.blocker_assignments.has(card.uid))
	var primary := ""
	var captions: Array[String] = []
	for state: String in state_counts:
		var line := "%s %d/%d" % [state, state_counts[state], biggest.size()]
		captions.append(line)
		if primary.is_empty() or state == "Atordoada":
			primary = "%d/%d ATORD." % [state_counts[state], biggest.size()] if state == "Atordoada" else line
	if attack_count > 0 or block_count > 0:
		primary = "%d ATACAM" % attack_count if attack_count > 0 else "%d BLOQUEIAM" % block_count
	var representative: Card = biggest[0]
	# Stack art is an identifier, never the live state of one arbitrary member.
	var top := _top_combat_token(p, biggest)
	var piece := "token_shelf%d_%s" % [p, key]
	var stack_face := _token_stack_face(representative)
	var wounds := _token_wound_text(biggest)
	if not wounds.is_empty():
		primary = wounds
	var signature := [representative.card_id, stack_face, biggest.size(), remaining, primary, captions, hot, overflow_highlight, top, _leader_color(p), combat_shelf]
	var shelf: Control = _kept_piece(piece, signature)
	if shelf == null:
		var front := _new_battlefield_card(representative.card_id, stack_face, 0.84)
		front.highlight = OK if top != 0 else Color.TRANSPARENT
		shelf = TokenShelfScript.new()
		shelf.name = "TokenShelf%d" % p
		shelf.set_meta("token_shelf_owner", p)
		shelf.set_meta("token_shelf_key", key)
		var shortcut: Callable = _press_combat_token.bind(top) if top != 0 else Callable()
		shelf.setup(front, biggest.size(), remaining, primary, " · ".join(captions), hot, _leader_color(p), shortcut, "%d/%d" % [representative.atk, representative.hp], overflow_highlight)
		shelf.open_requested.connect(_open_token_picker.bind(p, "" if combat_shelf else key))
		shelf.target_or_open_requested.connect(_target_or_open_token_pile.bind(p, "" if combat_shelf else key))
		shelf.overflow_requested.connect(_open_token_picker.bind(p))
		table_keeper.keep(layer, piece, shelf, signature)
	shelf.scale = Vector2.ONE * _token_shelf_scale(p)
	shelf.position = _token_shelf_position(p, index)


func _top_combat_token(p: int, group: Array) -> int:
	if p != viewer or not viewer_can_act() or not targeting.is_empty():
		return 0
	var combat := g.combat_system()
	if combat.in_attacks_window(viewer):
		for c: Card in group:
			if not combat.selected_attackers.has(c.uid) and g.can_attack(c):
				return c.uid
	elif combat.in_blockers_window(viewer):
		var attackers: Array[Card] = []
		for attacker_uid in combat.declared_attackers:
			var attacker := g.find_unit(attacker_uid)
			if attacker != null:
				attackers.append(attacker)
		for c: Card in group:
			for attacker in attackers:
				if combat.can_assign_blocker_card(attacker, c):
					return c.uid
	return 0


func _press_combat_token(uid: int) -> void:
	if _wait_for_table(_press_combat_token.bind(uid)):
		return
	var c := g.find_unit(uid)
	if c == null or not c.is_token() or _top_combat_token(c.owner, [c]) == 0:
		return
	if g.combat_system().in_blockers_window(viewer):
		if _block_click(c) and targeting.get("kind") == "block":
			aim_drag = true
	elif g.combat_system().in_attacks_window(viewer):
		_unit_uid_click_acted(uid)


## Only skip the picker when every member is an interchangeable legal target.
func _target_or_open_token_pile(p: int, key: String) -> void:
	if not key.is_empty() and _can_quick_target_tokens():
		if _wait_for_table(_target_or_open_token_pile.bind(p, key)):
			return
		var group: Array = _token_groups(p).get(key, [])
		if _try_target_equivalent_tokens(group):
			return
	_open_token_picker(p, key)


func _can_quick_target_tokens() -> bool:
	return not targeting.is_empty() and targeting.get("kind") != "block" and viewer_can_act()


func _try_target_equivalent_tokens(group: Array) -> bool:
	if group.is_empty():
		return false
	var first: Card = group[0]
	var candidates: Dictionary = {}
	for uid: int in _aim_target_ids():
		candidates[uid] = true
	if not candidates.has(first.uid):
		return false
	if group.size() > 1:
		# Being the source or the first pick can matter even when both choices are legal.
		var source_uid := int(targeting.get("uid", 0))
		if first.uid == source_uid or _is_first_target(first.uid):
			return false
		var fields := first.token_target_state_fields()
		var combat := g.combat_system()
		for i in range(1, group.size()):
			var c: Card = group[i]
			if not candidates.has(c.uid) or c.uid == source_uid or _is_first_target(c.uid):
				return false
			if g.phase == "combat" and (
				combat.block_assignments.get(c.uid, []) != combat.block_assignments.get(first.uid, [])
				or combat.blocker_assignments.get(c.uid, []) != combat.blocker_assignments.get(first.uid, [])
				or combat.combat_block_counts.get(c.uid, 0) != combat.combat_block_counts.get(first.uid, 0)
			):
				return false
			for field in fields:
				if c.get(field) != first.get(field):
					return false
	_fire_target(first.uid)
	return true


func _open_token_picker(p: int, key := "") -> void:
	_token_picker_horde = false
	if g == null or g.phase in ["mulligan", "search", "discard", "over"]:
		return
	_token_picker_player = p
	_token_picker_key = key
	_token_picker_page = 0
	render_table()


func _close_token_picker() -> void:
	_token_picker_horde = false
	_token_picker_player = -1
	_token_picker_key = ""
	_token_picker_page = 0
	render_table()


func _token_picker_group(key: String) -> void:
	_token_picker_key = key
	_token_picker_page = 0
	render_table()


func _token_picker_step(by: int) -> void:
	_token_picker_page += by
	render_table()


func _token_actionable(c: Card) -> bool:
	if not viewer_can_act():
		return false
	if not targeting.is_empty():
		return _is_target(c.uid) or (targeting.get("kind") == "block" and int(targeting.get("uid", 0)) == c.uid)
	var combat := g.combat_system()
	return _combat_unit_is_pickable(c) or (combat.in_attacks_window(viewer) and combat.selected_attackers.has(c.uid)) \
		or (combat.in_blockers_window(viewer) and (combat.block_assignments.has(c.uid) or combat.blocker_assignments.has(c.uid)))


func _select_token(uid: int, inspect: bool) -> void:
	if _wait_for_table(_select_token.bind(uid, inspect)):
		return
	var c := g.find_unit(uid)
	if c == null or not c.is_token():
		_close_token_picker()
		return
	if _token_picker_horde and g.phase == "combat":
		_token_focus_uid = uid
	_token_picker_horde = false
	_token_picker_player = -1
	if not inspect and _unit_uid_click_acted(uid):
		render_table()
		return
	# The overlay copies all card information synchronously. The view is not a table actor.
	render_table()
	var preview := new_format_card(c.card_id, c.to_dict(), 1.0)
	table_overlays.show_overlay(preview)
	preview.free()


func _render_token_picker() -> void:
	if _token_picker_player < 0:
		return
	if g.phase in ["mulligan", "search", "discard", "over"] or not option_prompt.is_empty():
		_token_picker_player = -1
		return
	var piles := _horde_picker_groups(_token_picker_player) if _token_picker_horde else _token_groups(_token_picker_player)
	if piles.is_empty():
		_token_picker_player = -1
		return
	if not piles.has(_token_picker_key):
		_token_picker_key = ""
	var has_group := not _token_picker_key.is_empty()
	var own := _token_picker_player == viewer
	var accent := Color("#dfc497")
	var pc := make_veil(0.79)
	pc.name = &"TokenPicker"
	var frame := UITheme.box(Color("#131b25"), 18, Color("#70654f"), 1, 30)
	frame.set_content_margin_all(26)
	pc.add_theme_stylebox_override("panel", frame)
	var root_box := VBoxContainer.new()
	var panel_width := minf(stage_w - 92.0, 1640.0)
	root_box.custom_minimum_size.x = panel_width
	root_box.add_theme_constant_override("separation", 14)
	pc.add_child(root_box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	root_box.add_child(header)
	if has_group:
		var back := make_button("‹  Todas as pilhas", _token_picker_group.bind(""))
		back.custom_minimum_size = Vector2(200, 54)
		header.add_child(back)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var collection := "SUAS FICHAS" if own else "FICHAS DO OPONENTE"
	var group: Array = piles[_token_picker_key] if has_group else []
	if has_group:
		var sample: Card = group[0]
		heading.add_child(make_label(collection + "    /    %s" % sample.data()["name"], 30, Color("#f1e8d7"), HORIZONTAL_ALIGNMENT_LEFT, "title_bold"))
		var wound_text := _token_wound_text(group)
		heading.add_child(make_label("%d/%d da pilha · %d fichas%s" % [sample.atk, sample.hp, group.size(), " · " + wound_text if not wound_text.is_empty() else ""], 20, accent))
	else:
		heading.add_child(make_label(collection, 36, Color("#f1e8d7"), HORIZONTAL_ALIGNMENT_LEFT, "title_bold"))
		heading.add_child(make_label("Escolha uma pilha para ver as fichas uma a uma.", 20, Color("#c5ced9")))
	var close := make_button("Voltar à mesa  ×", _close_token_picker)
	close.custom_minimum_size = Vector2(180, 54)
	header.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 656.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	root_box.add_child(scroll)
	var centered := CenterContainer.new()
	centered.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(centered)
	var gallery := GridContainer.new()
	gallery.name = &"TokenGallery"
	gallery.add_theme_constant_override("h_separation", 16)
	gallery.add_theme_constant_override("v_separation", 14)
	centered.add_child(gallery)
	var tile_width := 220.0
	var available_columns := mini(4 if _is_phone() else 7, int((panel_width - 20.0) / (tile_width + 16.0)))
	# Keep up to eight different piles in one sweep on desktop without shrinking the card art.
	if not has_group and not _is_phone() and piles.size() > available_columns:
		available_columns = mini(8, int((panel_width - 6.0) / (171.0 + 16.0)))
		tile_width = floorf((panel_width - 22.0 - 16.0 * (available_columns - 1)) / available_columns)
	gallery.columns = maxi(1, available_columns)

	if not has_group:
		for key: String in piles:
			var stack: Array = piles[key]
			var c: Card = stack[0]
			var valid := stack.any(func(t: Card): return _token_actionable(t))
			_token_gallery_card(gallery, c, tile_width, stack.size(), _token_wound_text(stack), valid, _token_picker_group.bind(key))
	else:
		var members := group.duplicate()
		var ranking := {}
		for c: Card in members:
			ranking[c.uid] = c.damage * 4 + _token_states(c).size() + (20 if c.is_stunned() else 0) + (100000 if _token_actionable(c) else 0)
		members.sort_custom(func(a: Card, b: Card): return ranking[a.uid] > ranking[b.uid] or (ranking[a.uid] == ranking[b.uid] and a.uid < b.uid))
		var per_page := gallery.columns * 2
		var pages := maxi(1, ceili(float(members.size()) / per_page))
		_token_picker_page = clampi(_token_picker_page, 0, pages - 1)
		var first := _token_picker_page * per_page
		for i in range(first, mini(members.size(), first + per_page)):
			var c: Card = members[i]
			var actionable := _token_actionable(c)
			_token_gallery_card(gallery, c, tile_width, 0, " · ".join(_token_states(c)), actionable,
				_select_token.bind(c.uid, not actionable), _select_token.bind(c.uid, true) if actionable else Callable())
		if pages > 1:
			var footer := HBoxContainer.new()
			footer.alignment = BoxContainer.ALIGNMENT_CENTER
			footer.add_theme_constant_override("separation", 18)
			root_box.add_child(footer)
			var back := make_button("‹ Anterior", _token_picker_step.bind(-1))
			var next := make_button("Próxima ›", _token_picker_step.bind(1))
			back.disabled = _token_picker_page == 0
			next.disabled = _token_picker_page == pages - 1
			footer.add_child(back)
			footer.add_child(make_label("%d / %d" % [_token_picker_page + 1, pages], 20, accent))
			footer.add_child(next)
	center_in_screen.call_deferred(pc)


func _token_wound_text(group: Array) -> String:
	var wounded := 0
	for c: Card in group:
		if c.damage > 0:
			wounded += 1
	return "" if wounded == 0 else ("%d ferida" if wounded == 1 else "%d feridas") % wounded


func _token_gallery_card(parent: Control, c: Card, width: float, copies: int, detail: String, actionable: bool, action: Callable, inspect := Callable()) -> void:
	var is_stack := copies > 0
	var tile := Control.new()
	tile.name = ("TokenStack%d" if is_stack else "TokenMember%d") % c.uid
	tile.custom_minimum_size = Vector2(width, 306)
	parent.add_child(tile)
	var ink := Color("#ddc696")
	var edge := Color("#7cdccc") if actionable else Color("#68614d")
	var click := Button.new()
	click.name = &"Open"
	click.custom_minimum_size = Vector2(width, 306)
	click.size = click.custom_minimum_size
	click.add_theme_stylebox_override("normal", UITheme.box(Color("#1d2732"), 12, edge, 1))
	click.add_theme_stylebox_override("hover", UITheme.box(Color("#263540"), 12, edge.lightened(0.35), 2))
	click.add_theme_stylebox_override("pressed", UITheme.box(Color("#18242d"), 12, edge.lightened(0.25), 2))
	click.pressed.connect(action)
	click.tooltip_text = String(c.data()["name"])
	if not detail.is_empty():
		click.tooltip_text += "\n" + detail
	tile.add_child(click)
	var art := new_format_card(c.card_id, _token_stack_face(c) if is_stack else c.to_dict(), 1.16)
	art.position = Vector2(roundf((width - CardView.BASE.x * 1.16) * 0.5), 15)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if copies > 1:
		for i in range(mini(2, copies - 1), 0, -1):
			var backing := Panel.new()
			backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
			backing.position = art.position + Vector2(i * 6.0, i * 3.0)
			backing.rotation = deg_to_rad(i * 2.0)
			backing.size = (CardView.BASE * 1.16).round()
			backing.add_theme_stylebox_override("panel", UITheme.box(Color("#17232c"), 6, Color("#9e8967"), 1))
			click.add_child(backing)
	click.add_child(art)
	art.set_process(false)
	if is_stack:
		var count := make_label("×%d" % copies, 21, Color("#fff1d0"), HORIZONTAL_ALIGNMENT_CENTER, "heavy")
		count.name = &"TokenPileCount"
		count.position = Vector2(width - 87.0, 25)
		count.size = Vector2(68, 31)
		var badge := UITheme.box(Color("#141b22"), 6, ink, 1)
		count.add_theme_stylebox_override("normal", badge)
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		click.add_child(count)
	var title := make_label(String(c.data()["name"]), 18, Color("#f3ebe1"), HORIZONTAL_ALIGNMENT_CENTER, "bold")
	title.position = Vector2(9, 218)
	title.size = Vector2(width - 18.0, 25)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	click.add_child(title)
	if is_stack:
		var stats := make_label("%d/%d" % [c.atk, c.hp], 25, ink, HORIZONTAL_ALIGNMENT_CENTER, "heavy")
		stats.name = &"TokenStats"
		stats.position = Vector2(8, 243)
		stats.size = Vector2(width - 16.0, 32)
		stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
		click.add_child(stats)
	else:
		var half := floorf((width - 28.0) / 2.0)
		var attack := c.atk_total()
		_token_stat_badge(click, &"TokenMaximum", "MÁXIMO", Vector2(11, 241), half, attack, c.hp_total(), false)
		_token_stat_badge(click, &"TokenCurrent", "ATUAL", Vector2(width - 11.0 - half, 241), half, attack, c.hp_left(), c.damage > 0)
		click.tooltip_text += "\nMáximo e Atual: Ataque / Vida"
	var caption := detail if not detail.is_empty() else ("Abrir pilha" if is_stack else ("Selecionar" if actionable else "Inspecionar"))
	var note := make_label(caption, 16, Color("#f2a891") if is_stack and not detail.is_empty() else Color("#becdd7"), HORIZONTAL_ALIGNMENT_CENTER, "bold")
	note.name = &"TokenDetail"
	note.position = Vector2(8, 285)
	note.size = Vector2(width - 16.0, 19)
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	click.add_child(note)
	if inspect.is_valid():
		var info := make_button("i", inspect)
		info.tooltip_text = "Inspecionar esta ficha"
		info.position = Vector2(width - 52.0, 12)
		info.custom_minimum_size = Vector2(40, 40)
		click.add_child(info)


func _token_stat_badge(parent: Control, id: StringName, caption: String, at: Vector2, width: float, attack: int, life: int, wounded: bool) -> void:
	var bg := Color("#131c26") if not wounded else Color("#372526")
	var rim := Color("#344653") if not wounded else Color("#795047")
	var tile := Panel.new()
	tile.name = id
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.position = at
	tile.size = Vector2(width, 43)
	tile.add_theme_stylebox_override("panel", UITheme.box(bg, 6, rim, 1))
	parent.add_child(tile)
	var label := make_label(caption, 13, Color("#ffd0be") if wounded else Color("#bbcbd8"), HORIZONTAL_ALIGNMENT_CENTER, "bold")
	label.position = Vector2(0, 3)
	label.size = Vector2(width, 15)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(label)
	var n := make_label("%d/%d" % [attack, life], 23, Color("#ffb29c") if wounded else Color("#f5ead7"), HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	n.name = &"Value"
	n.position = Vector2(0, 16)
	n.size = Vector2(width, 25)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(n)


## How many cells the lane of player p is divided into: taken slots plus the ones frozen by Rei Gelado.
func laid_out_slots(p: int) -> int:
	return g.slots_used(p) + int(g.players[p]["frozen_slots"])


## Slots frozen by Rei Gelado: tiles at the end of the lane covered in the same ice as a frozen unit
## (FrozenSlotView). Nothing can be played into them.
func _render_frozen_slots(p: int, y: float, slots_taken: int, first_frozen_slot := -1) -> void:
	var frozen_count: int = int(g.players[p]["frozen_slots"])
	if first_frozen_slot < 0:
		first_frozen_slot = g.slots_used(p)
	for j in frozen_count:
		var tile := FrozenSlotView.new()
		tile.owner_player = p
		var cell := board_cell(slots_taken, first_frozen_slot + j, p)
		tile.size = CardView.BASE * minf(board_card_scale(), (cell.y - 3.0) / CardView.BASE.x)
		tile.position = Vector2(cell.x + (cell.y - tile.size.x) / 2.0, y)
		layer.add_child(tile)
		_tag(tile, "CONGELADO", ICE)


func _render_wrapped_frozen_slots(p: int, offset: int, plan: Dictionary) -> void:
	for i in int(g.players[p]["frozen_slots"]):
		var tile := FrozenSlotView.new()
		tile.owner_player = p
		tile.size = CardView.BASE * float(plan["scale"])
		tile.position = _combat_card_center(p, offset + i, plan) - tile.size * 0.5
		layer.add_child(tile)


func _on_enchantment_click(v: CardView) -> void:
	_on_relic_click(v)


func _on_relic_click(v: CardView) -> void:
	if viewer_can_act() and not targeting.is_empty() and _wait_for_table(_pick_target_when_settled.bind(v.uid)):
		return
	if viewer_can_act() and not targeting.is_empty() and _is_target(v.uid):
		_fire_target(v.uid)
	elif targeting.is_empty():
		table_overlays.show_overlay(v)


func _relic_drag_start(v: CardView) -> void:
	if not viewer_can_act() or not targeting.is_empty() or _input_must_wait() \
			or not g.can_equip_from_field(viewer, v.uid, true):
		return
	var artifact := g.find_relic(v.uid)
	if artifact == null:
		return
	var effects: Array = g.card_of(artifact).get("equip_from_field", { }).get("effects", [])
	var spec := g.target_spec(effects)
	if spec == "":
		return
	targeting = { "kind": "field_equip", "uid": v.uid, "spec": spec }
	aim_src = visual_rect_of(v).get_center()
	aim_start = Vector2.INF
	aim_drag = true
	_aim_drag_view = v
	v.highlight = SEL
	for uid in views:
		if uid is int and g.find_unit(uid) != null and views[uid] is CardView:
			(views[uid] as CardView).highlight = TARGET if _is_target(uid) else Color.TRANSPARENT


## A relic (or a spell on the stack) picked as a target during an animation: fires once the table
## settles, if it is still a valid target.
func _pick_target_when_settled(uid: int) -> void:
	if viewer_can_act() and not targeting.is_empty() and _is_target(uid):
		_fire_target(uid)


func _decorate_unit(v: CardView, unit: Card, p: int) -> void:
	v.floating = g.has_kw(unit, "voo")
	v.pacifist_ribbons = g.phase == "combat" and g.has_kw(unit, "pacifista")
	v.spiritual_dodge_active = g.has_aimed_dodge(unit)
	# reminder for new players: "Ao Ativar" (and Transformar) can be used now, even the turn it is summoned
	v.ability_ready = (
		p == viewer and targeting.is_empty() and viewer_can_act()
		and (g.can_activate(viewer, unit.uid, true) or g.can_transform(viewer, unit.uid))
	)
	# during combat, a unit with effective Rapidez gets sparks (frozen or stunned units lose it)
	v.rapidez_sparks = (
		g.window != "" and CardView.rapidez_of_view(CardDB.card(unit.card_id), v.inst) > 0 \
				and not v.inst.has("frozen")
		and not v.inst.has("stunned")
	)
	# the outline is worked out first and set once: a kept card is only drawn again if it really changed
	var outline := Color.TRANSPARENT
	var selected_numbers := _target_selection_numbers(unit.uid)
	if not selected_numbers.is_empty():
		outline = SEL
		_add_target_badges(v, selected_numbers)
	elif _is_target(unit.uid):
		outline = TARGET
		if int(v.inst.get("repulsao_total", 0)) > 0 and targeting.get("kind") in ["hand", "ability", "unit_ability", "field_equip", "enter"]:
			var first := int(targeting.get("first", 0))
			var extra := g.repulsao_tax(viewer, [first, unit.uid]) - g.repulsao_tax(viewer, [first])
			if extra > 0:
				_tag(v, "+%d MOMENTUM · REPULSÃO" % extra, UITheme.MOMENTUM)
	elif not _worn_targets(unit).is_empty():
		outline = TARGET
		_tag(v, "MIRAR EQUIPAMENTO", TARGET)
	elif targeting.get("kind") == "block" and targeting["uid"] == unit.uid:
		outline = SEL # the blocker being aimed right now
	elif g.combat_system().in_attacks_window(viewer) and g.combat_system().selected_attackers.has(unit.uid):
		outline = SEL # picked to attack
	elif targeting.is_empty() and viewer_can_act() and _combat_unit_is_pickable(unit):
		outline = OK if p == viewer else TARGET
	v.highlight = outline


func _alive(v) -> bool:
	return v != null and is_instance_valid(v) and not v.is_queued_for_deletion() and v.visible


## Small enamel tag above a card ("ATACA", "BLOQUEIA"...).
func _make_table_tag(t: String, col: Color, font_px: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := UITheme.box(Color(col.darkened(0.7), 0.92), 4, col, 1, 4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := make_label(t, font_px, col.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(label)
	pc.set_meta(TABLE_DECORATION, true)
	return pc


func _tag(v: Control, t: String, col: Color, font_px := 11) -> void:
	var pc := _make_table_tag(t, col, font_px)
	var tag_count := 0
	for child in v.get_children():
		if child is PanelContainer:
			tag_count += 1
	v.add_child(pc)
	pc.reset_size()
	pc.position = Vector2((v.size.x - pc.size.x) / 2.0, -maxf(22.0, pc.size.y + 3.0) - tag_count * 22)


## Large numbered badges on targets already committed by a multi-target effect.
## They sit over the centre of the card art, making the pick order readable at a glance.
## Repeated targets get one badge per pick ("1" and "2").
func _add_target_badges(v: Control, numbers: Array) -> void:
	if v is CardView and v.battlefield_stats_only:
		var picks := PackedStringArray()
		for n in numbers:
			picks.append(str(n))
		_tag(v, "ALVO " + " · ".join(picks), SEL)
		return
	var badge_size := 60.0
	for i in numbers.size():
		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(badge_size, badge_size)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.z_index = 12
		var sb := UITheme.box(Color("#171221", 0.96), badge_size / 2.0, SEL, 3, 6)
		badge.add_theme_stylebox_override("panel", sb)
		badge.add_child(make_label(str(numbers[i]), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, "heavy", 6))
		badge.set_meta(TABLE_DECORATION, true)
		v.add_child(badge)
		badge.reset_size()
		var art_center := Vector2(v.size.x * 0.5, v.size.y * 0.3353)
		if v is LeaderView:
			art_center = LeaderView.ART.get_center()
		var x := art_center.x + (i - (numbers.size() - 1) / 2.0) * 48.0 - badge_size / 2.0
		badge.position = Vector2(x, art_center.y - badge_size / 2.0)


## The picks made so far by the current targeting flow, indexed from 1 for the UI.
func _target_selection_numbers(uid: int) -> Array:
	if targeting.is_empty():
		return []
	var picks: Array = targeting.get("picks", [])
	if picks.is_empty() and targeting.has("first") and not targeting.get("first_is_stack", false):
		picks = [targeting["first"]]
	var out: Array = []
	for i in picks.size():
		if int(picks[i]) == uid:
			out.append(i + 1)
	return out


## Full size up to HAND_SHRINK_FROM cards, then two steps down to HAND_SCALE_MIN at HAND_SHRINK_TO.
## Steps instead of a smooth shrink: each new size makes every hand card paint a new photo (a hitch on phones).
func _hand_scale(n: int) -> float:
	var t := clampf(float(n - HAND_SHRINK_FROM) / float(HAND_SHRINK_TO - HAND_SHRINK_FROM), 0.0, 1.0)
	t = ceilf(t * 2.0) / 2.0
	return lerpf(HAND_SCALE, HAND_SCALE_MIN, t)


## The cleanup preview is separate from the action hints and never intercepts card input.
func _render_hand_limit_warning() -> void:
	if g.phase in ["mulligan", "discard", "over"] or g.pending_search.get("discard_hand", false):
		return # Actual discard instructions take over, including discard forced by another effect.
	if g.opening_cleanup_exempt(viewer):
		return
	var n: int = g.players[viewer]["hand"].size() # Preparar cards are shown alongside the fan, not in hand.
	var limit := GameState.HAND_LIMIT
	if n <= limit:
		return
	var signature := [limit]
	var warning: Control = _kept_piece("hand_limit_warning", signature)
	if warning == null:
		warning = HandLimitWarningScript.new()
		warning.setup()
		table_keeper.keep(layer, "hand_limit_warning", warning, signature)
	_hand_limit_warning = warning
	# The old right shelf is clear now, opposite the permanents in both layouts.
	var shelf := _side_rail_rect(viewer)
	warning.position = Vector2(shelf.end.x - warning.size.x, minf(shelf.position.y, _screen_bottom() - warning.size.y - 18.0))
	_show_hand_limit_count(n)


func _show_hand_limit_count(count: int) -> void:
	_hand_limit_display_count = count
	if is_instance_valid(_hand_limit_warning):
		_hand_limit_warning.set_count(count, GameState.HAND_LIMIT)

func _stage_hand_limit_arrivals(arrivals: int) -> void:
	if is_instance_valid(_hand_limit_warning) and arrivals > 0:
		_show_hand_limit_count(_hand_limit_display_count - arrivals)


func _hand_limit_card_landed() -> void:
	if is_instance_valid(_hand_limit_warning):
		_show_hand_limit_count(_hand_limit_display_count + 1)


const HAND_EXILE_GAP := 0.9 ## prepared cards sit apart from the playable hand fan.


func _hand_fan_geometry(main_n: int, exile_n: int, cw: float) -> Dictionary:
	var step: float = minf(cw * 0.85, (TableView.ENEMY_LANE.size.x - 20.0 - cw) / maxf(1.0, main_n - 1))
	var ang: float = minf(5.0, 36.0 / maxf(1.0, main_n))
	var fan_w: float = (main_n - 1) * step + cw if main_n > 0 else 0.0
	var exile_gap: float = cw * HAND_EXILE_GAP if main_n > 0 and exile_n > 0 else 0.0
	var exile_step: float = cw * 0.85
	var exile_w: float = (exile_n - 1) * exile_step + cw if exile_n > 0 else 0.0
	var block_left: float = lane_cx - (fan_w + exile_gap + exile_w) / 2.0
	var overflow: float = block_left + fan_w + exile_gap + exile_w - (col_x - 16.0)
	if overflow > 0.0 and exile_n > 0:
		block_left = maxf(8.0, block_left - overflow)
	return {
		"step": step, "angle": ang, "center": block_left + fan_w / 2.0,
		"exile_x": block_left + fan_w + exile_gap, "exile_step": exile_step,
	}


func _hand_fan_slot(fan: Dictionary, main_n: int, index: int, width: float, rest_y: float) -> Dictionary:
	if index >= main_n:
		return {"pos": Vector2(fan["exile_x"] + (index - main_n) * fan["exile_step"], rest_y), "rot": 0.0}
	var k := index - (main_n - 1) / 2.0
	return {
		"pos": Vector2(fan["center"] + k * fan["step"] - width / 2.0, rest_y + k * k * 1.4),
		"rot": deg_to_rad(k * fan["angle"]),
	}


## The model already owns drawn cards, but the fan only makes room for cards that have landed.
## Use the same fan math as the resting view and keep the final card size during the animation.
func hand_arrival_poses(in_flight: Dictionary) -> Dictionary:
	var hand_count: int = g.players[viewer]["hand"].size()
	var exile_count := _hand_views_in_order.size() - hand_count
	var landing_hand := hand_count
	var landing_exile := exile_count
	for i in _hand_views_in_order.size():
		var view: CardView = _hand_views_in_order[i]
		if in_flight.has(view.uid):
			if i < hand_count:
				landing_hand -= 1
			else:
				landing_exile -= 1
	var sc := _hand_scale(hand_count)
	var cw := CardView.BASE.x * sc
	var rest_y := _screen_bottom() - CardView.BASE.y * sc * HAND_VISIBLE
	var final_fan := _hand_fan_geometry(hand_count, exile_count, cw)
	var compact_fan := _hand_fan_geometry(landing_hand, landing_exile, cw)
	var poses := {}
	var landed_idx := 0
	for i in _hand_views_in_order.size():
		var view: CardView = _hand_views_in_order[i]
		if in_flight.has(view.uid):
			continue
		var final_slot := _hand_fan_slot(final_fan, hand_count, i, view.size.x, rest_y)
		var slot := _hand_fan_slot(compact_fan, landing_hand, landed_idx, view.size.x, rest_y)
		var saved: Dictionary = view.get_meta("rest", {})
		var pos: Vector2 = slot["pos"] + (saved.get("pos", final_slot["pos"]) - final_slot["pos"])
		var rot: float = slot["rot"]
		var pivot := view.pivot_offset
		poses[view.uid] = {"c": pos + pivot + (view.size / 2.0 - pivot).rotated(rot), "rot": rot, "w": view.size.x}
		landed_idx += 1
	return poses


func _render_hand(p: int) -> void:
	var hand: Array = g.players[p]["hand"]
	var main_n := hand.size()
	var exiled: Array = g.prepared_cards(p) if p == viewer else []
	if not exiled.is_empty():
		hand = hand + exiled
	var n := hand.size()
	_hand_views_in_order.clear()
	var sc := _hand_scale(main_n)
	var cw: float = CardView.BASE.x * sc
	var fan := _hand_fan_geometry(main_n, exiled.size(), cw)
	# MTG Arena style: the hand hangs off the bottom edge of the screen, so only HAND_VISIBLE of each
	# card shows. Hovered, dragged or selected cards rise by the hidden part and show whole.
	var hidden_height := CardView.BASE.y * sc * (1.0 - HAND_VISIBLE)
	var rise := hidden_height + 14.0
	var rest_y := _screen_bottom() - CardView.BASE.y * sc * HAND_VISIBLE
	var now_locked_uids := { } # hand card uid -> true, for every card chained in this render
	var newly_locked_count := 0 # cards that got chained since the previous render (for the ripple delay)
	var unlock_sound_played := false # one latch sound even when several cards are freed together
	var view_under_cursor: CardView = null # a kept card the cursor is still on stays lifted, on top of the fan
	for i in n:
		var hand_card: Card = hand[i]
		var in_exile := i >= main_n
		var ready_prepared := in_exile and g.is_prepared_ready(p, hand_card)
		var card_data := CardDB.card(hand_card.card_id)
		var display_instance := display_instance_for_card(hand_card)
		var cost_override := -1
		if ready_prepared:
			cost_override = 0
		elif not in_exile and g.is_subito_play(p, card_data):
			cost_override = g.subito_cost(p, card_data, hand_card) # Súbito: summoned now at its Súbito cost
		elif g.cost_of(p, card_data, hand_card) != int(card_data["cost"]):
			cost_override = g.cost_of(p, card_data, hand_card)
		var text_suffix: String = table_overlays.scale_suffix(p, card_data, hand_card.card_id)
		var snowball_level := int(g.players[p]["snowball"])
		var text_bonuses: Dictionary = g.live_text_bonuses(p, card_data) # amplified damage/draw (Ottilia) shows as "*N*"
		var hand_piece := "hand%d" % hand_card.uid
		var hand_signature := [hand_card.card_id, display_instance, sc, cost_override, text_suffix, snowball_level, text_bonuses]
		var v: CardView = _kept_piece(hand_piece, hand_signature, true)
		if v != null and (v.dragging or v.inst != display_instance):
			table_keeper.drop(hand_piece)
			v = null
		var is_new_view := v == null
		if is_new_view:
			v = new_format_card(hand_card.card_id, display_instance, sc)
			v.cost_override = cost_override
			v.text_suffix = text_suffix
			v.snowball_level = snowball_level
			v.text_bonuses = text_bonuses
			v.left_clicked.connect(_on_hand_click)
			v.right_clicked.connect(table_overlays.show_overlay)
			v.drag_started.connect(_hand_drag_start)
			v.drag_moved.connect(_hand_drag_move)
			v.drag_ended.connect(_hand_drag_end)
			v.mouse_entered.connect(_hand_hover.bind(v, true))
			v.mouse_exited.connect(_hand_hover.bind(v, false))
		var hand_pivot := Vector2(v.size.x / 2.0, v.size.y)
		if v.pivot_offset != hand_pivot:
			v.pivot_offset = hand_pivot
		var slot_pose := _hand_fan_slot(fan, main_n, i, v.size.x, rest_y)
		var pos: Vector2 = slot_pose["pos"]
		var rot: float = slot_pose["rot"]
		if in_exile:
			_mark_prepared_card(v, ready_prepared)
		if card_data.get("type") == "provision" and not in_exile and g.provision_options(p, hand_card.uid).has(GameState.PROVISION_TRADE):
			_tag(v, "TROCA DISPONÍVEL", Color("#639f91"))
		var outline := Color.TRANSPARENT
		if picked.has(hand_card.uid):
			pos.y -= rise + 20.0 # selected / targeted cards are raised and show whole
			outline = TARGET if g.phase == "discard" else SEL
		elif targeting.get("uid", 0) == hand_card.uid and targeting.get("kind") in ["hand", "room_banish"]:
			pos.y -= rise + 20.0
			outline = SEL
		elif g.phase in ["main", "combat"] and g.can_play(p, hand_card.uid, true) and not is_ai(p):
			outline = OK
		v.highlight = outline
		v.draggable = (
			p == viewer and g.phase in ["main", "combat"] and targeting.is_empty()
			and viewer_can_act() and g.can_play(p, hand_card.uid, true)
		)
		var rest := { "pos": pos, "rot": rot, "idx": i, "rise": rise }
		var stays_lifted: bool = (
			not is_new_view and v.hovered and not CardView.touch_ui() and v.get_meta("rest", { }) == rest
		)
		v.set_meta("rest", rest) # where a dragged card flies back to when the table can't be redrawn yet
		if stays_lifted:
			view_under_cursor = v
		else:
			_stop_hand_tween(v)
			v.zoom = 1.0
			v.hit_pad = 0.0
			v.position = pos
			v.rotation = rot
		# Chain lock (ChainLockFx): an effect forbids playing this card right now (Liam Tornagron's "custo 5 ou
		# mais", any restrict_play). Only a card that was free in the previous render plays the lock-in
		# animation; one that was locked and is free again plays the unlock.
		var forbidden := p == viewer and not is_ai(p) and g.is_play_restricted(p, card_data)
		if forbidden:
			if not _locked_hand_uids.has(hand_card.uid):
				var lock_delay := newly_locked_count * LOCK_STAGGER_SECONDS # a quick ripple along the hand
				v.play_lock_in(lock_delay)
				if newly_locked_count < MAX_LOCK_SOUNDS:
					Sfx.play_in("chain_lock", lock_delay + ChainLockFx.SNAP_AT * ChainLockFx.LOCK_IN_SECONDS)
				newly_locked_count += 1
			else:
				v.locked = true
			now_locked_uids[hand_card.uid] = true
		elif _locked_hand_uids.has(hand_card.uid):
			v.play_unlock()
			if not unlock_sound_played:
				Sfx.play("chain_unlock")
				unlock_sound_played = true
		if is_new_view:
			table_keeper.keep(layer, hand_piece, v, hand_signature)
		views[hand_card.uid] = v
		hand_uids[hand_card.uid] = true
		_hand_views_in_order.append(v)
	_locked_hand_uids = now_locked_uids
	if view_under_cursor != null:
		view_under_cursor.move_to_front()


## One static decoration per visible prepared card, removed by TableKeeper when the card leaves exile.
func _mark_prepared_card(v: CardView, ready: bool) -> void:
	v.modulate = Color(0.89, 0.81, 1.0) if not ready else Color(0.97, 0.91, 1.0)
	var pc := PanelContainer.new()
	var sb := UITheme.box(Color(0.22, 0.10, 0.38, 0.95), 8, Color(0.74, 0.56, 1.0), 2, 4)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := "PREPARADA · 0" if ready else "PREPARADA"
	var ink := Color(0.93, 0.86, 1.0)
	if v.inst.has("exile_discount_turn"):
		var exiled_card := g.castable_card(viewer, v.uid)
		caption = "EXÍLIO · %d" % g.cost_of(viewer, CardDB.card(v.card_id), exiled_card)
		v.modulate = Color.WHITE
	if (v.inst.get("over", {}) as Dictionary).get("thorson_exiled_spell", false):
		caption = "EXÍLIO · 0"
		v.modulate = Color.WHITE
	if v.inst.has("plunder_until"):
		caption = "PILHADA" if int(v.inst["plunder_until"]) > g.turn else "PILHADA · ÚLTIMO TURNO"
		v.modulate = Color.WHITE
		sb.bg_color = Color("#2b2220")
		sb.border_color = Color("#bb855d")
		ink = Color("#ffe1b5")
	pc.add_child(make_label(caption, 12, ink, HORIZONTAL_ALIGNMENT_CENTER, "heavy", 3))
	pc.set_meta(TABLE_DECORATION, true)
	v.add_child(pc)
	pc.reset_size()
	pc.position = Vector2((v.size.x - pc.size.x) / 2.0, 6.0)


## Fan card lifts, straightens and grows under the cursor, and sits above its
## neighbours (GUI picking follows tree order) until the cursor leaves.
func _hand_hover(v: CardView, on: bool) -> void:
	if not is_instance_valid(v) or v.is_queued_for_deletion() or CardView.touch_ui() or v.dragging:
		return
	if not v.has_meta("rest"):
		return
	var rest: Dictionary = v.get_meta("rest")
	_stop_hand_tween(v)
	var tw := v.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	v.set_meta("tw", tw)
	if on:
		v.move_to_front()
		v.hit_pad = 40.0
		tw.tween_property(v, "position", rest["pos"] + Vector2(0, -rest["rise"]), 0.14)
		tw.tween_property(v, "rotation", 0.0, 0.14)
		tw.tween_property(v, "zoom", 1.28, 0.14)
	else:
		_put_hand_card_back_in_fan(v)
		v.hit_pad = 0.0
		tw.tween_property(v, "position", rest["pos"], 0.14)
		tw.tween_property(v, "rotation", rest["rot"], 0.14)
		tw.tween_property(v, "zoom", 1.0, 0.14)


func _stop_hand_tween(v: CardView) -> void:
	if v.has_meta("tw"):
		var old: Tween = v.get_meta("tw")
		if old and old.is_valid():
			old.kill()
		v.remove_meta("tw")


## A hand card that was raised on top of everything (hover, drag) goes back between its neighbours in the fan.
func _put_hand_card_back_in_fan(v: CardView) -> void:
	if v.get_parent() != layer:
		return # an old card the table no longer holds
	var fan_index := _hand_views_in_order.find(v)
	if fan_index == -1:
		return
	for next_index in range(fan_index + 1, _hand_views_in_order.size()):
		var next_view = _hand_views_in_order[next_index]
		if is_instance_valid(next_view) and next_view.get_parent() == layer:
			var before_next: int = next_view.get_index()
			if v.get_index() < before_next:
				before_next -= 1
			layer.move_child(v, before_next)
			return
	for previous_index in range(fan_index - 1, -1, -1):
		var previous_view = _hand_views_in_order[previous_index]
		if is_instance_valid(previous_view) and previous_view.get_parent() == layer:
			var after_previous: int = previous_view.get_index()
			if v.get_index() > after_previous:
				after_previous += 1
			layer.move_child(v, after_previous)
			return


## Drag & drop: a playable hand card follows the pointer and is played when released over
## the board (above PLAY_LINE); released over the hand it snaps back.
## The line sits at the lower 20% of our Leader plate; the card counts as played when its top edge
## crosses the line, so the pointer does not need to reach it too.
const PLAY_LINE := LEADER_Y_ME + LeaderView.SIZE.y * 0.8 + 1.25
var drag_gap_slot := -1 ## slot the board is currently opened at while a unit is dragged (-1 = no gap)


func _hand_drag_start(v: CardView) -> void:
	if v.has_meta("tw"):
		var old: Tween = v.get_meta("tw")
		if old and old.is_valid():
			old.kill()
	v.move_to_front()
	v.set_meta("aim", _hand_spec(v) != "")
	var tw := v.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(v, "rotation", 0.0, 0.12)
	tw.tween_property(v, "zoom", 1.12, 0.12)
	_hand_drag_move(v)


## Board position a unit dropped at local x would take: the number of our units whose centre is
## to its left. Measured on the resting layout (no gap) so the slot does not flicker as the gap opens.
func _drop_slot(x: float) -> int:
	var count: int = laid_out_slots(viewer)
	var slot := 0
	for i in _normal_row(viewer).size():
		var cell := board_cell(count, i, viewer)
		if x > cell.x + cell.y / 2.0:
			slot += 1
	return slot


## Hearthstone style: our units slide apart to leave a gap at `slot` (-1 = close it again).
func _show_drop_gap(slot: int) -> void:
	if slot == drag_gap_slot:
		return
	drag_gap_slot = slot
	var board := _normal_row(viewer)
	var count: int = laid_out_slots(viewer) + (1 if slot >= 0 else 0)
	for i in board.size():
		var unit: Card = board[i]
		var unit_view: Control = views.get(unit.uid)
		if not is_instance_valid(unit_view):
			continue
		var cell := board_cell(count, i + (1 if slot >= 0 and i >= slot else 0), viewer)
		var new_x := cell.x + (cell.y - unit_view.size.x) / 2.0
		var shift := new_x - unit_view.position.x
		var tw := unit_view.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(unit_view, "position:x", new_x, 0.12)
		var equipment_badge: Control = views.get("eqbadge%d" % unit.uid)
		if is_instance_valid(equipment_badge):
			var badge_tw := equipment_badge.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			badge_tw.tween_property(equipment_badge, "position:x", equipment_badge.position.x + shift, 0.12)
		for preview_index in mini(2, unit.equipped_cards.size()):
			var equipment_preview: Control = views.get("eqpreview%d_%d" % [unit.uid, preview_index])
			if is_instance_valid(equipment_preview):
				var preview_tw := equipment_preview.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				preview_tw.tween_property(equipment_preview, "position:x", equipment_preview.position.x + shift, 0.12)


func _dragged_hand_card_is_over_play_line(v: CardView, pointer_position: Vector2) -> bool:
	return pointer_position.y - v.size.y * 0.75 < PLAY_LINE


func _hand_drag_move(v: CardView) -> void:
	var m := layer.get_global_transform().affine_inverse() * v.input_position
	var over_play_line := _dragged_hand_card_is_over_play_line(v, m)
	var card_type := String(CardDB.card(v.card_id)["type"])
	var is_unit := card_type == "unit"
	var rail: Control = _artifact_rails.get(viewer)
	if is_instance_valid(rail):
		rail.set_receptive(card_type == "artifact" and not _input_must_wait() and g.can_play(viewer, v.uid, true))
	# during an animation the board is left alone (the gap would fight the moving units) and no aim
	# starts: the card just follows the finger, and dropping it plays it once the animation ends
	var table_busy := _input_must_wait()
	if (
		is_unit and over_play_line and viewer_can_act()
		and not v.get_meta("aim", false) and not table_busy and g.can_play(viewer, v.uid, true)
	):
		_show_drop_gap(_drop_slot(m.x))
	elif not table_busy:
		_show_drop_gap(-1)
	if (
		v.get_meta("aim", false) and (TableView.MY_LANE.has_point(m) or (card_type == "artifact" and artifact_rail_rect(viewer).has_point(m)))
		and targeting.is_empty() and viewer_can_act() and not table_busy and g.can_play(viewer, v.uid, true)
	):
		# a targeted card crossing into the board turns into an aim: it goes back to the hand
		# (raised) and an arrow follows the finger; releasing on a target plays it there
		# (a unit with a sacrifice cost also remembers the slot it was dragged to)
		targeting = _hand_aim(v, _hand_spec(v), _drop_slot(m.x))
		aim_drag = true
		_aim_drag_view = v
		aim_start = Vector2.INF
		render_table()
		return
	v.position = m - Vector2(v.size.x / 2.0, v.size.y * 0.75)
	v.highlight = SEL if over_play_line else OK


func _hand_drag_end(v: CardView) -> void:
	var rail: Control = _artifact_rails.get(viewer)
	if is_instance_valid(rail):
		rail.set_receptive(false)
	v.modulate = Color.WHITE
	var m := layer.get_global_transform().affine_inverse() * v.input_position
	var over_play_line := _dragged_hand_card_is_over_play_line(v, m)
	if _input_must_wait():
		# an animation is playing: the card flies back to the hand and, if it was dropped on the board,
		# is played from there as soon as the animation ends
		_hand_card_back_to_rest(v)
		if over_play_line and viewer_can_act():
			_queued_inputs.append(_play_hand_card_when_settled.bind(v.uid, _drop_slot(m.x)))
			v.highlight = SEL
		return
	drag_gap_slot = -1
	if over_play_line and viewer_can_act():
		_play_from_hand(v, _drop_slot(m.x))
	else:
		render_table()


## A dragged hand card glides back to its place in the fan (used when the table can't be redrawn yet).
func _hand_card_back_to_rest(v: CardView) -> void:
	if not v.has_meta("rest"):
		return
	var rest: Dictionary = v.get_meta("rest")
	_put_hand_card_back_in_fan(v)
	_stop_hand_tween(v)
	var tw := v.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	v.set_meta("tw", tw)
	tw.tween_property(v, "position", rest["pos"], 0.18)
	tw.tween_property(v, "rotation", rest["rot"], 0.18)
	tw.tween_property(v, "zoom", 1.0, 0.18)


## Plays a hand card that was dropped on the board during an animation (if it can still be played).
func _play_hand_card_when_settled(uid: int, slot: int) -> void:
	var view = views.get(uid)
	if viewer_can_act() and is_instance_valid(view) and view is CardView and hand_uids.has(uid):
		_play_from_hand(view, slot)


const CHRONICLE_PANEL_HEIGHT := 300.0


## The Chronicle: a scrolling list of event rows, newest at the bottom. Turns are separated by thin
## dividers. Pointing at (or tapping) a row opens the big ChronicleScene beside the column.
## The panel stays alive during the match; each redraw only adds and removes rows.
func _render_chronicle() -> void:
	if not is_instance_valid(chronicle_panel):
		chronicle_panel = ChroniclePanelScript.new().build(self, Vector2(COL_W, CHRONICLE_PANEL_HEIGHT))
		chronicle_panel.row_focused.connect(_show_chronicle_scene)
		chronicle_panel.card_clicked.connect(_show_chronicle_card_overlay)
		table_panels.add_child(chronicle_panel)
	chronicle_panel.position = Vector2(col_x, 14)
	_chronicle_rows_box = chronicle_panel.rows_box
	_chronicle_list_rect = chronicle_panel.list_rect()

	var shown: Array = chronicle_log.chronicle_entries
	if shown.is_empty() and not chronicle_log.log_lines.is_empty():
		shown = [
			{ "text": chronicle_log.log_lines[-1], "kind": "info", "icon": "dot", "accent": UITheme.GOLD, "label": "EVENTO", "seq": 0 }
		]
	var open_seq: int = chronicle_scene.shown_seq() if chronicle_scene else -1
	chronicle_panel.show_entries(shown, _chronicle_is_ally, open_seq, _chronicle_seen_seq)
	for raw: Dictionary in shown:
		_chronicle_seen_seq = maxi(_chronicle_seen_seq, int(raw.get("seq", 0)))


## True when the entry was done by the player looking at the screen.
func _chronicle_is_ally(chronicle_entry: Dictionary) -> bool:
	return int(chronicle_entry.get("actor", -1)) == viewer


## Opens (or moves) the big scene beside the Chronicle column for the row being pointed at.
func _show_chronicle_scene(row: ChronicleRow) -> void:
	if chronicle_scene == null:
		chronicle_scene = ChronicleSceneScript.new()
		chronicle_scene.card_clicked.connect(_show_chronicle_card_overlay)
		add_child(chronicle_scene)
	var previous_seq := chronicle_scene.shown_seq()
	chronicle_scene.commander_rules = commander_rules_enabled()
	var top_left := Vector2(col_x - 18.0 - ChronicleScene.PANEL_SIZE.x, 14.0)
	var row_center_y := (get_global_transform().affine_inverse() * row.get_global_rect().get_center()).y
	chronicle_scene.show_entry(row.entry, row.is_ally, top_left, row_center_y)
	# only one row looks "open" at a time
	for sibling in row.get_parent().get_children():
		if sibling is ChronicleRow:
			sibling.set_active(sibling == row)
	if previous_seq != chronicle_scene.shown_seq():
		row.queue_redraw()


func _show_chronicle_card_overlay(card_id: String) -> void:
	if not CardDB.data().get("cards", { }).has(card_id):
		return
	table_overlays.show_overlay(new_format_card(card_id))


func _hide_chronicle_scene() -> void:
	if chronicle_scene == null or not chronicle_scene.visible:
		return
	chronicle_scene.hide_scene()
	if is_instance_valid(_chronicle_rows_box):
		for row in _chronicle_rows_box.get_children():
			row.set_active(false)


## Called after a redraw: the scene closes when the new screen has no Chronicle list.
func _hide_chronicle_scene_without_list() -> void:
	if _chronicle_list_rect.size == Vector2.ZERO:
		_hide_chronicle_scene()


func _render_side() -> void:
	_render_chronicle()

	# turn plaque
	var phase_names := {
		"mulligan": "Mulligan",
		"main": "Fase Principal",
		"discard": "Descarte",
		"over": "Fim de jogo",
		"combat": "Combate · " + { "pre_combat": "Preparação", "attacks": "Ataques" }.get(g.window, ""),
		"search": "Busca",
		"enter_target": "Ao Entrar · alvo",
		"enter_tapped": "Provocação · entrada",
	}
	var mine := _viewer_has_decision() and not is_ai(viewer)
	var my_turn := g.active == viewer
	if g.phase == "mulligan":
		my_turn = mine
	var ph_t: String = phase_names.get(g.phase, g.phase)
	if g.phase == "main":
		ph_t = {
			"upkeep": "Início do turno",
			"draw": "Compra",
			"main1": "Fase Principal 1",
			"main2": "Fase Principal 2",
			"end": "Fim do Turno",
			"cleanup": "Limpeza",
		}.get(g.step, ph_t)
	elif g.phase == "combat":
		ph_t = {
			"begin_combat": "Combate · Início do Combate",
			"attackers": "Combate · Atacantes",
			"attackers_response": "Combate · Resposta aos Atacantes",
			"blockers": "Combate · Bloqueadores",
			"blockers_response": "Combate · Resposta aos Bloqueadores",
			"damage_assignment": "Combate · Atribuição de Dano",
			"damage": "Combate · Dano",
			"end_combat": "Combate · Fim do Combate",
		}.get(g.step, ph_t)
	if not g.stack.is_empty():
		ph_t = "Resposta · pilha %d" % g.stack.size()
	elif g.summon_window:
		ph_t = "Resposta · invocação"
	var d := g.decider()
	var who := ""
	if mine:
		who = "SUA VEZ" if my_turn else "SUA PRIORIDADE"
	elif is_ai(d):
		who = "VEZ DA IA"
	elif online:
		who = "VEZ DO OPONENTE"
	else:
		who = "VEZ DO JOGADOR %d" % (d + 1)
	var show_moon := _show_full_moon_badge()
	var plaque_signature := [mine, my_turn, ph_t, who, Sfx.is_enabled(), show_moon]
	var tp: Panel = _kept_piece("turn_plaque", plaque_signature)
	if tp == null:
		tp = _make_turn_plaque(mine, my_turn, ph_t, who, show_moon)
		table_keeper.keep(layer, "turn_plaque", tp, plaque_signature)
	tp.position = Vector2(col_x, 326)

	# actions
	var y := 424.0
	if mine:
		var buttons := _action_buttons()
		for index in buttons.size():
			var button_height := 56.0 if buttons[index].theme_type_variation == "PrimaryButton" else 40.0
			_place_action_button("action_button%d" % index, buttons[index], Vector2(col_x, y), Vector2(COL_W, button_height))
			y += button_height + 10
	elif g.phase != "over":
		var wait_title := "AGUARDANDO MÃO" if g.phase == "mulligan" else "TURNO DO OPONENTE"
		var wait: Button = _kept_piece("wait_button", [wait_title])
		if wait == null:
			wait = make_button(
				wait_title,
				func():
					pass,
			)
			wait.disabled = true
			wait.size = Vector2(COL_W, 56)
			table_keeper.keep(layer, "wait_button", wait, [wait_title])
		wait.position = Vector2(col_x, y)
		y += 66.0
	if _pass_all_switch_available():
		var pass_all_title := _pass_all_switch_title()
		var pass_all_signature := [pass_all_title, _pass_all_switch_is_on()]
		var pass_all: Button = _kept_piece("pass_all_switch", pass_all_signature)
		if pass_all == null:
			pass_all = _pass_all_switch()
			pass_all.size = Vector2(COL_W, 48)
			table_keeper.keep(layer, "pass_all_switch", pass_all, pass_all_signature)
		pass_all.position = Vector2(col_x, y)
	_render_piles(viewer)
	_render_piles(1 - viewer)
	_render_stack()
	var ap_on := _auto_pass_on()
	var ap: Button = _kept_piece("auto_pass_switch", [ap_on])
	if ap == null:
		ap = make_toggle_button(
			"AUTO-PASSE",
			ap_on,
			func():
				_set_auto_pass(not _auto_pass_on()),
		)
		ap.size = Vector2(COL_W, 48)
		ap.tooltip_text = "Pula sozinho as janelas em que você não tem nenhuma jogada válida."
		table_keeper.keep(layer, "auto_pass_switch", ap, [ap_on])
	ap.position = Vector2(col_x, 772.0 + BOT)
	var half := (COL_W - 8.0) / 2.0
	# during the match "Menu" opens the pause menu (settings, concede, leave); once it is over there is nothing left to pause
	var match_over := g.phase == "over"
	var menu: Button = _kept_piece("menu_button", [match_over])
	if menu == null:
		menu = make_button("Menu", menu_screens.show_menu if match_over else table_overlays.open_pause_menu)
		menu.size = Vector2(COL_W if match_over else half, 52)
		menu.add_theme_font_size_override("font_size", 20)
		table_keeper.keep(layer, "menu_button", menu, [match_over])
	menu.position = Vector2(col_x, 832.0 + BOT)
	if not match_over:
		var cc: Button = _kept_piece("concede_button", ["Conceder"])
		if cc == null:
			cc = make_button("Conceder", table_overlays.ask_concede)
			cc.size = Vector2(half, 52)
			cc.add_theme_font_size_override("font_size", 18)
			cc.tooltip_text = "Desiste da partida: o oponente vence."
			table_keeper.keep(layer, "concede_button", cc, ["Conceder"])
		cc.position = Vector2(col_x + half + 8.0, 832.0 + BOT)


## Only public cards on the battlefield can expose the lunar UI.
func _show_full_moon_badge() -> bool:
	if g == null or g.phase in ["mulligan", "over"] or not g.is_full_moon():
		return false
	for side: Dictionary in g.players:
		for unit: Card in side["board"]:
			if unit.zone == "board" and CardDB.card(unit.card_id).has("moon_form"):
				return true
	return false


## The plaque above the action buttons: whose turn it is, the phase and who must act now.
func _make_turn_plaque(mine: bool, my_turn: bool, phase_text: String, who: String, show_moon := false) -> Panel:
	var tp := Panel.new()
	tp.size = Vector2(COL_W, 84)
	tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := UITheme.panel()
	if mine:
		tsb.border_color = Color(UITheme.GOLD, 0.85)
		tsb.shadow_color = Color(UITheme.GOLD, 0.2)
	tp.add_theme_stylebox_override("panel", tsb)
	# no turn number on purpose: the global counter counts both players' turns, which confuses
	var tt := make_label(
		"SEU TURNO" if my_turn else "TURNO DO OPONENTE",
		24 if my_turn else 20,
		UITheme.GOLD_LIGHT,
		HORIZONTAL_ALIGNMENT_CENTER,
		"title_bold",
		4,
	)
	tt.position = Vector2(0, 4)
	tt.size = Vector2(COL_W, 30)
	tp.add_child(tt)
	var text_inset := 43.0 if show_moon else 0.0
	var status_width := COL_W - text_inset
	var phase_font: Font = UITheme.font("bold")
	var phase_width := phase_font.get_string_size(phase_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var phase_size := clampi(roundi(17.0 * (status_width - 12.0) / maxf(1.0, phase_width)), 11, 17)
	var ph := make_label(phase_text, phase_size, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold")
	ph.position = Vector2(text_inset, 33)
	ph.size = Vector2(status_width, 22)
	tp.add_child(ph)
	var wl := make_label(who, 15, UITheme.GOLD if mine else Color(UITheme.TEXT, 0.5), HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 3)
	wl.position = Vector2(text_inset, 57)
	wl.size = Vector2(status_width, 22)
	tp.add_child(wl)
	var sound_button := _sound_icon_button(36.0)
	sound_button.position = Vector2(COL_W - 40.0, 4.0)
	tp.add_child(sound_button)
	if show_moon:
		tp.add_child(_full_moon_badge())
	return tp


func _full_moon_badge() -> Control:
	var badge := ColorRect.new()
	badge.name = "FullMoonBadge"
	badge.position = Vector2(2.0, 34.0)
	badge.size = Vector2(43.0, 43.0)
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	badge.tooltip_text = "Lua Cheia"
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/ui/shaders/full_moon.gdshader")
	material.set_shader_parameter("hud_indicator", true)
	badge.material = material
	return badge


## An action button from _action_buttons(): the one already on the table is kept when it reads the same,
## and the fresh copy is thrown away before it is ever drawn.
func _place_action_button(piece_name: String, fresh_button: Button, button_position: Vector2, button_size: Vector2) -> void:
	var signature := [g.phase, fresh_button.text, fresh_button.theme_type_variation, fresh_button.tooltip_text]
	var button: Button = _kept_piece(piece_name, signature)
	if button == null:
		button = fresh_button
		button.size = button_size
		table_keeper.keep(layer, piece_name, button, signature)
	else:
		# a press greys out every action button: the kept one must take the state it has now
		if button.disabled != fresh_button.disabled:
			button.disabled = fresh_button.disabled
		if button.has_focus():
			button.release_focus()
		fresh_button.free()
	button.position = button_position


## Each player's deck and graveyard sit side by side, like the two piles of a real TCG table, far
## enough from the hand that a drawn card is seen leaving the deck and travelling to it.
## The viewer's piles are in the HUD column, just above AUTO-PASSE. The opponent's mirror them at the
## top, right beside the Chronicle (the column itself is taken there): graveyard first, then the deck
## nearest the column, so both decks are on the same side of the screen.
const PILE_CARD_SCALE := 0.7
const PILE_GAP := 24.0 ## space between a deck and its graveyard
const VIEWER_PILE_GAP_ABOVE_AUTO_PASS := 22.0 ## room for the count badges under the viewer's piles
const OPPONENT_PILE_TOP := 16.0 ## the opponent's piles fit between the top of the screen and their board
const OPPONENT_PILE_GAP_BEFORE_COLUMN := 18.0


func _render_piles(player: int) -> void:
	var card_size := CardView.BASE * PILE_CARD_SCALE
	var deck_position: Vector2
	var graveyard_position: Vector2
	if player == viewer:
		var piles_left := col_x + (COL_W - card_size.x * 2.0 - PILE_GAP) / 2.0
		var piles_top := 772.0 + BOT - VIEWER_PILE_GAP_ABOVE_AUTO_PASS - card_size.y
		deck_position = Vector2(piles_left, piles_top)
		graveyard_position = Vector2(piles_left + card_size.x + PILE_GAP, piles_top)
	else:
		deck_position = Vector2(col_x - OPPONENT_PILE_GAP_BEFORE_COLUMN - card_size.x, OPPONENT_PILE_TOP)
		graveyard_position = deck_position - Vector2(card_size.x + PILE_GAP, 0)
	# a card that jumps into play from the deck (Rusco) is shown only to its owner: it is hidden information
	var watch := { }
	if player == viewer:
		var watches := g.deck_summon_watches(player)
		if not watches.is_empty():
			watch = watches[0]
	var deck_piece := "deck_pile%d" % player
	var deck_pile: LeaderView.DeckPile = _kept_piece(deck_piece, [watch])
	if deck_pile == null:
		deck_pile = LeaderView.DeckPile.new()
		deck_pile.commander_rules = commander_rules_enabled()
		deck_pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deck_pile.card_scale = PILE_CARD_SCALE
		deck_pile.base_top_left = Vector2.ZERO
		deck_pile.set_watch(watch)
		deck_pile.watch_tapped.connect(
			func(card_id: String):
				table_overlays.show_overlay(new_format_card(card_id, { }, 1.0)),
		)
		table_keeper.keep(layer, deck_piece, deck_pile, [watch])
	deck_pile.position = deck_position
	deck_pile.show_count(g.players[player]["deck"].size(), g.fatigue_next(player))
	var watch_state := String(watch.get("state", ""))
	if watch_state == "ready" and _deck_watch_states.get(player, "") != "ready":
		deck_pile.ignite()
	_deck_watch_states[player] = watch_state
	deck_piles[player] = deck_pile
	var graveyard: Array = g.players[player]["graveyard"]
	var top_card_id := ""
	var top_instance := { }
	if not graveyard.is_empty():
		var top_card: Card = graveyard.back()
		top_card_id = top_card.card_id
		top_instance = display_instance_for_id(top_card_id, player, top_card.uid)
	# only the viewer can cast Réquiem spells from their own graveyard: no green glow on the opponent's
	var castable_requiem: int = table_overlays.requiem_uids(viewer).size() if player == viewer else 0
	var graveyard_piece := "graveyard_pile%d" % player
	var graveyard_signature := [graveyard.size(), top_card_id, top_instance, castable_requiem]
	var graveyard_pile: GraveyardPile = _kept_piece(graveyard_piece, graveyard_signature)
	if graveyard_pile == null:
		graveyard_pile = GraveyardPile.new().setup(graveyard.size(), top_card_id, top_instance, castable_requiem, PILE_CARD_SCALE, commander_rules_enabled())
		graveyard_pile.clicked.connect(
			func():
				table_overlays.show_graveyard(player),
		)
		table_keeper.keep(layer, graveyard_piece, graveyard_pile, graveyard_signature)
	graveyard_pile.position = graveyard_position
	graveyard_piles[player] = graveyard_pile


## Where `player`'s graveyard is on the stage: milled cards land there, Réquiem spells rise from it.
func graveyard_pose(player: int) -> Dictionary:
	var graveyard_pile = graveyard_piles.get(player)
	if is_instance_valid(graveyard_pile):
		return { "c": graveyard_pile.position + graveyard_pile.top_center(), "rot": 0.0, "w": graveyard_pile.card_size_on_screen().x }
	var leader_view = views.get(GameState.LEADER_UID[player])
	if leader_view is LeaderView:
		return { "c": leader_view.position + LeaderView.GRAVE_CENTER, "rot": 0.0, "w": LeaderView.deck_card_width() * 0.6 }
	return { "c": Vector2(lane_cx, LEADER_Y_ME if player == viewer else 30.0), "rot": 0.0, "w": LeaderView.deck_card_width() * 0.6 }


## Where the top card of `player`'s deck is on the stage, and how wide it is there:
## cards drawn, milled or summoned from the deck start their flight from this pose.
func _deck_top_pose(player: int) -> Dictionary:
	var deck_size: int = g.players[player]["deck"].size()
	var deck_pile = deck_piles.get(player)
	if is_instance_valid(deck_pile):
		return { "c": deck_pile.position + deck_pile.top_center(deck_size), "rot": 0.0, "w": deck_pile.card_width() }
	var leader_view = views.get(GameState.LEADER_UID[player])
	if leader_view is LeaderView:
		return { "c": leader_view.position + LeaderView.deck_top_center(deck_size), "rot": 0.0, "w": LeaderView.deck_card_width() }
	return { "c": Vector2(lane_cx, LEADER_Y_ME if player == viewer else 30.0), "rot": 0.0, "w": LeaderView.deck_card_width() }


## The stack as a pile of full cards at the right edge of the table, oldest on top and the
## next one to resolve in front (Arena style). Tap/right-click/hold a card to read it; the
## front card shows its targets by default; hover or pin any visible item to inspect it.
const STACK_SCALE := 1.3
const STACK_STEP := 80.0 ## vertical peek per card; shrinks when the pile would not fit
const STACK_MAX_H := 590.0
const STACK_MAX := 6
var _stack_seen := { } ## sid -> true for items already drawn once (only new ones animate in)
var _stack_preview_layer: Control
var _stack_preview_items := {}
var _stack_preview_anchors := {}
var _stack_preview_buttons := {}
var _stack_preview_centers := {}
var _stack_preview_hidden := Vector2.ZERO
var _stack_preview_top := 0
var _stack_hover_sid := 0
var _stack_pinned_sid := 0
var _stack_page := 0


func _render_stack() -> void:
	_stack_preview_items.clear()
	_stack_preview_anchors.clear()
	_stack_preview_buttons.clear()
	_stack_preview_centers.clear()
	_stack_preview_hidden = Vector2.ZERO
	_stack_preview_layer = null
	_stack_preview_top = 0
	_stack_hover_sid = 0
	if g.stack.is_empty():
		_stack_seen.clear()
		_stack_pinned_sid = 0
		_stack_page = 0
		return
	var cw := CardView.BASE.x * STACK_SCALE
	var ch := CardView.BASE.y * STACK_SCALE
	var total: int = g.stack.size()
	var last_page := ceili(float(total) / STACK_MAX) - 1
	_stack_page = clampi(_stack_page, 0, last_page)
	var slice_end := total - _stack_page * STACK_MAX
	var hidden := maxi(0, slice_end - STACK_MAX)
	var items: Array = g.stack.slice(hidden, slice_end)
	var pw := cw + 32.0
	var step := STACK_STEP
	if items.size() > 1:
		step = minf(STACK_STEP, (STACK_MAX_H - 84.0 - ch) / (items.size() - 1))
	var ph := 44.0 + ch + step * (items.size() - 1) + 40.0
	var px := col_x - 14.0 - pw
	var py := clampf(TableView.DIVIDER_Y - ph / 2.0, 118.0, 700.0 - ph)
	var back := Panel.new()
	back.position = Vector2(px, py)
	back.size = Vector2(pw, ph)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := UITheme.box(Color(0.035, 0.03, 0.06, 0.88), 14, Color(UITheme.GOLD, 0.6), 2, 22)
	bsb.shadow_color = Color(UITheme.GOLD, 0.2)
	back.add_theme_stylebox_override("panel", bsb)
	layer.add_child(back)
	var head := make_label("PILHA · %d" % g.stack.size(), 16, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 3)
	head.position = Vector2(px, py + 10)
	head.size = Vector2(pw, 22)
	layer.add_child(head)
	if hidden > 0:
		var older := _stack_page_button("+%d antigas" % hidden, 1)
		older.position = Vector2(px + pw - older.size.x - 9.0, py + 24)
		layer.add_child(older)
		_stack_preview_hidden = older.position + older.size * 0.5
	if _stack_page > 0:
		var newer := _stack_page_button("Mais recentes", -1)
		newer.position = Vector2(px + 9.0, py + 24)
		layer.add_child(newer)
		if _stack_preview_hidden == Vector2.ZERO:
			_stack_preview_hidden = newer.position + newer.size * 0.5
	var cx := px + 16.0
	var y0 := py + 44.0
	var seen := { }
	for i in items.size():
		var it: Dictionary = items[i]
		var sid: int = it["sid"]
		seen[sid] = true
		var pos := Vector2(cx, y0 + step * i)
		var is_front := i == items.size() - 1
		var strip_h := minf(step, ch)
		_stack_preview_items[sid] = it
		_stack_preview_centers[sid] = pos + Vector2(cw / 2.0, strip_h / 2.0)
		_stack_preview_anchors[sid] = Vector2(px - 4.0, pos.y + strip_h / 2.0)
		var node: Control
		if it["kind"] == "ability":
			node = _stack_ability_card(it, Vector2(cw, ch))
		else:
			var stack_owner := int(it.get("player", 0))
			var stack_card_id := String(it["card_id"])
			if stack_card_id.is_empty():
				stack_card_id = String(g.players[stack_owner]["incarnation"].get("card_id", ""))
			var v := new_format_card(
				stack_card_id,
				display_instance_for_id(stack_card_id, stack_owner, int(it.get("uid", 0))),
				STACK_SCALE,
			)
			v.snowball_level = int(g.players[stack_owner]["snowball"])
			v.text_bonuses = g.live_text_bonuses(stack_owner, CardDB.card(stack_card_id))
			v.text_suffix = table_overlays.scale_suffix(stack_owner, CardDB.card(stack_card_id), stack_card_id)
			v.left_clicked.connect(
				func(view: CardView):
					# a spell on the stack picked as a target during an animation waits for its turn
					if viewer_can_act() and not targeting.is_empty() and _wait_for_table(_pick_target_when_settled.bind(sid)):
						return
					if _is_target(sid):
						_fire_target(sid)
					else:
						table_overlays.show_overlay(view),
			)
			v.right_clicked.connect(table_overlays.show_overlay)
			if _is_target(sid):
				v.highlight = SEL
			node = v
		node.position = pos
		layer.add_child(node)
		node.mouse_entered.connect(_hover_stack_item.bind(sid, true))
		node.mouse_exited.connect(_hover_stack_item.bind(sid, false))
		var picks := _stack_item_picks(it)
		if not picks.is_empty():
			var preview := _stack_preview_button(sid, picks.values())
			preview.position = Vector2(cw - 56.0, strip_h - 27.0)
			node.add_child(preview)
			_stack_preview_buttons[sid] = preview
		# owner tab on the left edge: whose spell is whose, at a glance
		var tab := Panel.new()
		tab.position = Vector2(cx - 9.0, pos.y + 4.0)
		tab.size = Vector2(6, (ch if is_front else step) - 8.0)
		tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab.add_theme_stylebox_override("panel", UITheme.box(_leader_color(it["player"]), 3))
		layer.add_child(tab)
		if it["kind"] in ["unit_ability", "artifact_equip", "subito", "enter_trigger", "trigger", "creature"]:
			var rb := _stack_pill(
				{
					"unit_ability": "AO ATIVAR", "artifact_equip": "EQUIPAR", "subito": "SÚBITO", "enter_trigger": "AO ENTRAR",
					"trigger": _trigger_pill_text(String(it.get("trigger_as", ""))), "creature": "CRIATURA",
				}[
				it["kind"]
				],
				UITheme.GOLD_LIGHT,
			)
			rb.position = Vector2(cx + 6.0, pos.y + 4.0)
			layer.add_child(rb)
		var price := _counter_price(sid)
		if price != "":
			var pb := _stack_pill(price, SEL)
			pb.position = Vector2(cx + cw - 8.0 - pb.size.x, pos.y + 4.0)
			layer.add_child(pb)
		if not _stack_seen.has(sid):
			node.modulate.a = 0.0
			node.position = pos + Vector2(-70, 0)
			var tw := node.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(node, "modulate:a", 1.0, 0.22)
			tw.tween_property(node, "position", pos, 0.26)
	for item: Dictionary in g.stack:
		seen[int(item["sid"])] = true
	_stack_seen = seen
	# caption under the pile: who owns the next thing to resolve, and its speed
	var top: Dictionary = g.stack[-1]
	var sp: String = { "lento": "Lento", "rapido": "Rápido", "instantaneo": "Instantâneo" }.get(top["speed"], "")
	var cap := make_label(
		"%s · %s\nresolve primeiro" % [player_name(top["player"]), sp],
		13,
		Color(UITheme.TEXT, 0.7),
		HORIZONTAL_ALIGNMENT_CENTER,
		"body",
	)
	if _stack_page > 0:
		cap.text = "Itens anteriores\nresolvem depois"
	cap.position = Vector2(px, py + ph - 38.0)
	cap.size = Vector2(pw, 34)
	layer.add_child(cap)
	_stack_preview_top = int(top["sid"]) if _stack_page == 0 else 0
	if not _stack_preview_items.has(_stack_pinned_sid):
		_stack_pinned_sid = 0
	_stack_preview_layer = Control.new()
	_stack_preview_layer.name = &"StackTargetPreview"
	_stack_preview_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_stack_preview_layer)
	_refresh_stack_target_preview()


func _stack_page_button(label: String, direction: int) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(82, 20)
	button.size = button.custom_minimum_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 11)
	button.pressed.connect(func():
		_stack_page += direction
		_stack_pinned_sid = 0
		render_table())
	return button


func _stack_item_picks(it: Dictionary) -> Dictionary:
	var result := {}
	var first := int(it.get("uid", 0)) if it.get("kind") == "block" else int(it.get("target", 0))
	if first != 0:
		result[first] = [1]
	var second := int(it.get("target2", 0))
	if second != 0:
		if result.has(second):
			result[second].append(2)
		else:
			result[second] = [2]
	return result


func _stack_preview_button(sid: int, numbers: Array) -> Button:
	var button := Button.new()
	button.name = &"PreviewTargets"
	button.size = Vector2(50, 24)
	button.text = "ALVOS" if numbers.size() > 1 or numbers[0].size() > 1 else "ALVO"
	button.tooltip_text = "Mostrar os alvos deste item da Pilha"
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UITheme.font("heavy"))
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_stylebox_override("normal", UITheme.box(Color("#191424"), 6, Color("#8b74b8"), 1))
	button.add_theme_stylebox_override("hover", UITheme.box(Color("#302044"), 6, Color("#d5bbff"), 1))
	button.add_theme_stylebox_override("pressed", UITheme.box(Color("#442b56"), 6, Color("#e4cfff"), 1))
	button.mouse_entered.connect(_hover_stack_item.bind(sid, true))
	button.mouse_exited.connect(_hover_stack_item.bind(sid, false))
	button.pressed.connect(_pin_stack_item.bind(sid))
	return button


func _hover_stack_item(sid: int, entered: bool) -> void:
	if CardView.touch_ui() or not _stack_preview_items.has(sid):
		return
	if entered:
		_stack_hover_sid = sid
	elif _stack_hover_sid == sid:
		_stack_hover_sid = 0
	_refresh_stack_target_preview()


func _pin_stack_item(sid: int) -> void:
	if not _stack_preview_items.has(sid):
		return
	_stack_pinned_sid = 0 if _stack_pinned_sid == sid else sid
	_refresh_stack_target_preview()


func _stack_preview_target(target_id: int) -> Variant:
	if _stack_preview_centers.has(target_id):
		return _stack_preview_centers[target_id]
	if views.get(target_id) is Control and is_instance_valid(views[target_id]):
		return fx_library.pose_of(views[target_id])["c"]
	var target := g.find_unit(target_id)
	if target != null and target.is_token():
		return _token_shelf_center_local(target.owner, target_id)
	if _stack_preview_hidden != Vector2.ZERO and g.stack.any(func(it: Dictionary) -> bool: return int(it["sid"]) == target_id):
		return _stack_preview_hidden
	return null


func _refresh_stack_target_preview() -> void:
	if not is_instance_valid(_stack_preview_layer):
		return
	for child in _stack_preview_layer.get_children():
		_stack_preview_layer.remove_child(child)
		child.queue_free()
	var sid := _stack_hover_sid if _stack_hover_sid != 0 else _stack_pinned_sid
	if sid == 0:
		sid = _stack_preview_top
	for button_sid in _stack_preview_buttons:
		_stack_preview_buttons[button_sid].set_pressed_no_signal(button_sid == sid)
	if not _stack_preview_items.has(sid):
		return
	var picks := _stack_item_picks(_stack_preview_items[sid])
	for target_id in picks:
		var to = _stack_preview_target(target_id)
		if to == null:
			continue # no public target position (e.g. the target has already left play)
		var arrow := AimArrow.new() # the same animated dashed curve as UCLA 3
		arrow.from = _stack_preview_anchors[sid]
		arrow.to = to
		arrow.locked = true
		arrow.z_index = 32 # above cards, below inspection/menu overlays
		_stack_preview_layer.add_child(arrow)
		if picks.size() > 1 or picks[target_id].size() > 1:
			var tags := PackedStringArray()
			for n in picks[target_id]:
				tags.append(str(n))
			var badge := _stack_pill("ALVO " + " / ".join(tags), SEL)
			badge.position = to + Vector2(15, -28)
			badge.z_index = 33
			_stack_preview_layer.add_child(badge)


func _stack_pill(t: String, col: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UITheme.box(Color(0.03, 0.03, 0.05, 0.92), 9, Color(col, 0.8), 1)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override("panel", sb)
	pc.add_child(make_label(t, 12, col, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	pc.reset_size()
	return pc


## A Leader ability on the stack: a card-sized plate (it has no card art).
func _stack_ability_card(it: Dictionary, sz: Vector2) -> Control:
	var sid: int = it["sid"]
	var lead := CardDB.leader(g.players[it["player"]]["leader_id"])
	var pnl := Panel.new()
	pnl.size = sz
	var sb := UITheme.box(Color(0.08, 0.06, 0.12), 10, Color(UITheme.GOLD, 0.85), 2, 8)
	sb.bg_color = Color(0.09, 0.07, 0.14)
	if _is_target(sid):
		sb.border_color = SEL
		sb.set_border_width_all(4)
		pnl.mouse_filter = Control.MOUSE_FILTER_STOP
		pnl.gui_input.connect(
			func(ev: InputEvent):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					_fire_target(sid),
		)
	else:
		pnl.mouse_filter = Control.MOUSE_FILTER_STOP # hover still inspects a Leader ability
	pnl.add_theme_stylebox_override("panel", sb)
	var nm := make_label(String(lead["ability"]["name"]), 19, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 3)
	nm.position = Vector2(8, 8)
	nm.size = Vector2(sz.x - 16, 56)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pnl.add_child(nm)
	var sub := make_label(
		"Habilidade de Líder\n%s" % String(lead.get("name", "")),
		13,
		Color(UITheme.TEXT, 0.7),
		HORIZONTAL_ALIGNMENT_CENTER,
		"body",
	)
	sub.position = Vector2(8, sz.y - 54)
	sub.size = Vector2(sz.x - 16, 44)
	pnl.add_child(sub)
	return pnl


## "Anular: N" for a stack item while a counter is choosing its target ("" otherwise).
func _counter_price(sid: int) -> String:
	if targeting.get("spec") != "enemy_stack" or not _is_target(sid):
		return ""
	for hand_card: Card in g.players[viewer]["hand"]:
		if hand_card.uid == targeting["uid"]:
			var card_data := CardDB.card(hand_card.card_id)
			var punishment := _stack_punishment(card_data, sid)
			if punishment >= 0:
				return "Dano: %d" % punishment # Represália Ardente: it punishes, it does not anular
			var extra := g.counter_extra(card_data, sid)
			return "Anular: %d" % (g.cost_of(viewer, card_data) + extra) + (" (+%d)" % extra if extra > 0 else "")
	return ""


## True for a spell that answers a stack item with damage instead of an anular (Represália Ardente).
func _punishes_stack(card_data: Dictionary) -> bool:
	for effect in card_data.get("effects", []):
		if effect.get("action") == "damage_leader_by_stack_cost":
			return true
	return false


## Damage a "punish by cost" spell (Represália Ardente) would deal to the Leader of whoever played stack item
## `sid`, or -1 when the card has no such effect.
func _stack_punishment(card_data: Dictionary, sid: int) -> int:
	if not _punishes_stack(card_data):
		return -1
	for effect in card_data["effects"]:
		for item in g.stack:
			if item["sid"] == sid:
				return mini(g.stack_cost(item), int(effect.get("max", 999)))
	return -1


## Contextual hint in a pill on the central divider.
func _render_hint() -> void:
	hint_pill = null
	var t := _hint()
	if t == "" or g.phase == "over":
		hint_text = ""
		hint_until = 0
		return
	var combat_choice := g.phase == "combat" and g.window in ["attacks", "blockers", "damage_assignment"]
	var pc := PanelContainer.new()
	var sb := UITheme.box(Color(0.03, 0.03, 0.05, 0.94), 20, Color(UITheme.GOLD, 0.75), 2, 8)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := SEL if not targeting.is_empty() or g.phase == "enter_tapped" else UITheme.TEXT
	pc.add_child(make_label(t, 20 if combat_choice else 26, col, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	layer.add_child(pc)
	pc.reset_size()
	var hint_y := TableView.MY_LANE.end.y - pc.size.y - 11.0 if combat_choice else TableView.DIVIDER_Y + 18
	pc.position = Vector2(TableView.ENEMY_LANE.get_center().x - pc.size.x / 2.0, hint_y)
	var now := Time.get_ticks_msec()
	if t != hint_text:
		hint_text = t
		hint_since = now
		hint_until = 0
	hint_pill = pc
	if not targeting.is_empty() or g.phase in ["search", "discard", "enter_tapped", "effect_choice"]:
		return # choices in progress keep their instructions on screen
	var duration := BLOCK_HINT_MS if _has_block_hint() else HINT_MS
	var left := maxi(hint_since + duration, hint_until) - now
	if left <= 0:
		pc.modulate.a = 0.0
	else:
		_hint_fade(pc, left / 1000.0)


const HINT_MS := 3500
const BLOCK_HINT_MS := 2200


func _has_block_hint() -> bool:
	return g.phase == "combat" and g.window == "blockers" and targeting.is_empty()


func _hint_fade(pc: Control, hold: float) -> void:
	var tw := pc.create_tween()
	tw.tween_property(pc, "modulate:a", 1.0, 0.2)
	tw.tween_interval(hold)
	tw.tween_property(pc, "modulate:a", 0.0, 0.5)


## Bring the tip back (idle for long, or a click that did nothing).
func _hint_nudge() -> void:
	if not is_instance_valid(hint_pill) or hint_pill.modulate.a > 0.01 or not viewer_can_act():
		return
	var hold := BLOCK_HINT_MS if _has_block_hint() else 5000
	hint_until = Time.get_ticks_msec() + hold
	_hint_fade(hint_pill, hold / 1000.0)


func _process(dt: float) -> void:
	HitchLog.end_frame(dt)
	CardView.load_queued_arts()
	if is_instance_valid(hub_scroll) and not hub_scroll.is_queued_for_deletion() and hub_scroll.is_visible_in_tree():
		menu_screens.refresh_hub_stats_if_due()
	_update_aim()
	_sync_combat_arrows()
	if _fps_counter_visible and is_instance_valid(_fps_counter):
		_fps_sample_seconds += dt
		_fps_sample_frames += 1
		if _fps_sample_seconds >= 0.5:
			var fps := roundi(_fps_sample_frames / _fps_sample_seconds)
			_fps_counter.text = _performance_summary(fps) if _perf_diagnostics else "FPS %d" % fps
			_fps_sample_seconds = 0.0
			_fps_sample_frames = 0
	if g and Time.get_ticks_msec() - last_input_ms > 15000:
		last_input_ms = Time.get_ticks_msec()
		_hint_nudge()


func _hint() -> String:
	if targeting.get("kind") == "effect_choice":
		return "Escolha um alvo para o efeito · botão direito/Esc volta às opções."
	if g.phase == "effect_choice":
		if g.pending_effect_choice.get("sofi_forecast", false):
			return "Escolha sua previsão." if viewer_can_act() else "O oponente está fazendo uma previsão secreta."
		return "Escolha um efeito." if viewer_can_act() else "O oponente está escolhendo um efeito."
	if g.phase == "search":
		if g.pending_search.get("sofi_vision", false):
			return "Veja os topos dos decks e a mão do oponente." if viewer_can_act() else "O oponente está vendo a visão de Sofi."
		if g.pending_search.get("summon_from", false):
			return "Escolha uma carta para invocar de graça, ou não invoque nenhuma."
		if g.pending_search.get("hand_summon", false):
			return "Escolha uma carta Campeã da sua mão para entrar em campo de graça."
		if g.pending_search.get("own_hand_bottom", false):
			return "Escolha uma carta da sua mão para ir ao fundo do deck (e comprar %d), ou não escolha nenhuma." % int(
				g.pending_search.get("draw_after", 1)
			)
		if g.pending_search.get("hand_bottom", false):
			if int(g.pending_search.get("cost_increase", 0)) > 0:
				return "Escolha uma carta da mão do oponente para custar %d a mais, ou não escolha nenhuma." % int(
					g.pending_search["cost_increase"]
				)
			return "Escolha uma carta da mão do oponente para ir ao fundo do deck dele, ou não escolha nenhuma."
		if g.pending_search.get("sacrifice_pick", false):
			return "Escolha uma criatura sua para sacrificar."
		if g.pending_search.get("scry", false):
			var scry_place := "o cemitério" if g.pending_search.get("send_to", "bottom") == "graveyard" else "o fundo do deck"
			return "Toque nas cartas que vão para %s; as outras voltam ao topo, na ordem escolhida." % scry_place
		if g.pending_search.get("thorson_imprint", false):
			return "Escolha um feitiço de Tormenta no seu cemitério para banir e copiar."
		if g.pending_search.get("grave_copy_to_hand", false) and g.pending_search.get("grave_owner", g.pending_search["player"]) != g.pending_search["player"]:
			return "Escolha um feitiço do cemitério do oponente para copiar."
		if g.pending_search.get("grave", false) and not g.pending_search.get("grave_optional", false):
			return "Escolha uma carta do seu cemitério para devolver à sua mão."
		if g.pending_search.get("grave_optional", false):
			return "Rebobinar: escolha uma carta do cemitério para levar à mão, ou não pegue nenhuma."
		if g.pending_search.get("discard_hand", false):
			return "Escolha uma carta da sua mão para descartar."
		return "Escolha uma das cartas reveladas."
	if targeting.get("kind") == "enter":
		var which := "segundo alvo" if g.pending_enter.has("first") else "alvo"
		return "Ao Entrar de %s: toque no %s ou pule o efeito." % [card_name(g.pending_enter.get("card_id", "")), which]
	if targeting.get("kind") == "room_banish":
		var banish_prompt := "Campo cheio: toque na criatura ou artefato seu que será banido para abrir espaço" if CardView.touch_ui() \
				else "Campo cheio: clique na criatura ou artefato seu que será banido para abrir espaço"
		return banish_prompt + " · toque fora cancela." if CardView.touch_ui() else banish_prompt + " · botão direito/Esc cancela."
	if targeting.get("kind") == "unit_cost":
		var cost_prompt := "Custo adicional: toque noutra criatura aliada para sacrificá-la" if CardView.touch_ui() \
				else "Custo adicional: clique noutra criatura aliada para sacrificá-la"
		return cost_prompt + " · toque fora cancela." if CardView.touch_ui() else cost_prompt + " · botão direito/Esc cancela."
	if targeting.get("kind") == "block":
		return "Aponte o bloqueador para o atacante · toque fora cancela." if CardView.touch_ui() else "Aponte o bloqueador para o atacante · botão direito/Esc cancela."
	if not targeting.is_empty():
		if targeting.get("cost_only", false):
			var cost: Dictionary = CardDB.card(targeting["card_id"])["extra_cost"]
			if cost.get("kind", "") == "sacrifice":
				return "Escolha uma criatura aliada para sacrificar."
			return "Escolha a criatura que paga o custo extra desta carta."
		if targeting.get("first_is_stack", false):
			return "Escolha a criatura que paga o custo extra desta carta."
		if targeting.has("first"):
			var second_hint := (
				"1º alvo escolhido. Escolha o 2º alvo (pode ser o mesmo)."
				if CardDB.card(targeting["card_id"]).get("same_target_ok", false)
				else "1º alvo escolhido. Escolha o 2º alvo."
			)
			return second_hint
		var t := (
			"Arraste até o alvo (ou toque nele) · toque fora cancela."
			if CardView.touch_ui()
			else "Arraste até o alvo (ou clique nele) · botão direito/Esc cancela."
		)
		if targeting["spec"] == "enemy_stack":
			t = "Toque no feitiço/habilidade da pilha que quer anular."
			if targeting.has("card_id") and _punishes_stack(CardDB.card(targeting["card_id"])): # an Ao Ativar has no card_id
				t = "Toque no feitiço/habilidade da pilha que quer punir."
		return t
	if g.phase == "mulligan" and not g.can_decide_opening_hand(viewer):
		return "Mão definida. Aguardando o outro jogador."
	if not _viewer_has_decision() or is_ai(viewer):
		return ""
	if g.phase in ["main", "combat"] and g.skip_rest_of_turn[viewer] and g.active != viewer and not g.stack.is_empty():
		return "PASSAR TUDO está ligado, mas esta jogada mataria o seu Líder: responda com um Instantâneo ou passe."
	if g.phase in ["main", "combat"] and g.stack_passed and not g.stack.is_empty():
		return "O oponente passou: empilhe outro Instantâneo ou passe para resolver o topo da pilha."
	if g.phase in ["main", "combat"] and not g.stack.is_empty():
		return "Responda com um Instantâneo ou passe para resolver o topo da pilha."
	if g.phase == "main" and g.summon_window:
		return "Criatura invocada: responda com um efeito Rápido/Instantâneo ou passe."
	if g.phase == "main":
		match g.step:
			"upkeep":
				if viewer == g.active:
					return "Início do seu turno: só você tem prioridade. Jogue um Instantâneo ou passe para a compra."
				return "Início do turno do oponente: você só recebe prioridade se houver algo na pilha."
			"draw":
				if viewer == g.active:
					return "Compra: só você tem prioridade. Jogue um Instantâneo ou passe para a Fase Principal 1."
				return "Compra do oponente: você só recebe prioridade se houver algo na pilha."
			"end":
				if viewer == g.active:
					return "Fim do turno: jogue um Instantâneo ou passe para a limpeza."
				return "Fim do turno do oponente: com prioridade, jogue Rápido ou Instantâneo."
			"cleanup":
				return "Limpeza do turno."
	match g.phase:
		"combat":
			match g.window:
				"pre_combat":
					if viewer == g.active:
						return "Antes dos ataques: efeitos Rápidos/Instantâneos ou passe."
					return "O oponente vai atacar: responda com Rápidos/Instantâneos ou passe."
				"attacks":
					if viewer != g.active:
						return "O oponente está escolhendo os atacantes."
					var picked_count := g.combat_system().selected_attackers.size()
					if picked_count == 0:
						return "Escolha suas criaturas atacantes ou encerre o combate."
					return "Escolha mais atacantes ou declare os %d selecionados." % picked_count
				"blockers":
					if viewer == g.active:
						return "O oponente está escolhendo os bloqueadores."
					if not g.combat_system().block_assignments.is_empty():
						return ""
					return "Clique numa criatura sua pronta e depois no atacante que ela bloqueia · CONFIRMAR BLOQUEIOS quando acabar."
				"damage_assignment":
					if viewer != g.active:
						return "O atacante está dividindo o dano entre os bloqueadores."
					return (("Toque num bloqueador para %s 1 de dano." % ("tirar" if _subtract_combat_damage else "dar")) if CardView.touch_ui() else "Divida o dano: clique num bloqueador para dar +1, Shift+clique para tirar 1 · CONFIRMAR DANO.")
				"attackers_response", "blockers_response":
					if g.combat_system().is_reacting(viewer):
						return "Jogue Rápido/Instantâneo ou passe; o combate prossegue depois que ambos passarem."
					return "O oponente pode reagir antes do combate prosseguir..."
				"end_combat":
					if g.combat_system().is_reacting(viewer):
						return "Fim do combate: jogue Rápido/Instantâneo ou passe para a Fase Principal 2."
					return "O oponente pode reagir antes da Fase Principal 2."
		"mulligan":
			return "Mantenha as %d cartas ou troque a mão toda, uma vez e sem penalidade." % g.opening_hand_size(viewer)
		"discard":
			return "Mão acima do limite: escolha %d para descartar." % (g.players[viewer]["hand"].size() - GameState.HAND_LIMIT)
		"main":
			if CardView.touch_ui():
				return "Arraste cartas para o campo · toque: ver carta · quando acabar, IR PARA O COMBATE"
			return "Arraste cartas para o campo · clique: ver carta · quando acabar, IR PARA O COMBATE"
	return ""


## "RESOLVER" when passing now makes the stack resolve (the other player already passed on it);
## otherwise it just hands the turn to respond over, so it stays "PASSAR".
func _pass_button_label() -> String:
	var passing_resolves: bool = not g.stack.is_empty() and g.stack_passed
	return "RESOLVER" if passing_resolves else "PASSAR"


## The "PASSAR TUDO" switch only exists during the opponent's turn: on your own turn there is nothing to pass.
func _pass_all_switch_available() -> bool:
	return g.phase in ["main", "combat"] and g.active != viewer and not is_ai(viewer)


## "PASSAR TUDO": from the opponent's next play on, you are not asked for responses until their turn ends.
## It shows what the server confirmed, "DESFAZER" during the local undo window and "…" while waiting for the server.
func _pass_all_switch() -> Button:
	var button := make_toggle_button(_pass_all_switch_title(), _pass_all_switch_is_on(), _on_pass_all_pressed)
	button.tooltip_text = (
		"Não pergunta mais por respostas até o turno do oponente acabar. "
		+ "Vale a partir da próxima jogada dele; só avisa se ela for matar o seu Líder."
	)
	return button


func _pass_all_switch_is_on() -> bool:
	return _pass_all_arming or g.skip_rest_of_turn[viewer]


func _pass_all_switch_title() -> String:
	if _pass_all_arming:
		return "DESFAZER"
	if _pass_all_waiting_for_server and g.skip_rest_of_turn[viewer] != _pass_all_expected_state:
		return "…"
	return "PASSAR TUDO"


func _on_pass_all_pressed() -> void:
	if _pass_all_arming: # still inside the undo window: take it back here, nothing was sent
		_pass_all_arming = false
		render_table()
		return
	if _pass_all_waiting_for_server:
		return # the server has not answered the last press yet
	if g.skip_rest_of_turn[viewer]:
		_send_pass_all(false)
		return
	_pass_all_arming = true
	_pass_all_arming_id += 1
	var arming_id := _pass_all_arming_id
	get_tree().create_timer(PASS_ALL_UNDO_SECONDS).timeout.connect(
		func():
			if _pass_all_arming and arming_id == _pass_all_arming_id:
				_pass_all_arming = false
				_send_pass_all(true),
	)
	render_table()


## Sends the switch to the engine (or the server). Online, the switch keeps showing "…" until the snapshot echoes it.
func _send_pass_all(on: bool) -> void:
	if g == null or g.phase not in ["main", "combat"] or (on and g.active == viewer):
		render_table() # the turn changed while the press was waiting: nothing to switch any more
		return
	if g is RemoteState:
		_pass_all_waiting_for_server = true
		_pass_all_expected_state = on
		get_tree().create_timer(PASS_ALL_SERVER_TIMEOUT_SECONDS).timeout.connect(_stop_waiting_for_pass_all)
	run_or_queue_input(
		func():
			handle_action_result(g.pass_rest_of_turn(viewer) if on else g.cancel_pass_rest_of_turn(viewer)),
	)
	render_table()


## The server never answered (or refused): the switch goes back to showing the real state.
func _stop_waiting_for_pass_all() -> void:
	if _pass_all_waiting_for_server:
		_pass_all_waiting_for_server = false
		if g != null:
			render_table()


func _action_buttons() -> Array:
	var out: Array = []
	if targeting.get("kind", "") == "hand" and targeting.has("first") and CardDB.card(targeting["card_id"]).get("optional_second_target", false):
		out.append(_action_button("JOGAR COM 1 ALVO", func(): _fire_target(0), true))
		return out
	match g.phase:
		"mulligan":
			var exchange := _action_button("MULLIGAR", func(): _choose_opening_hand(true))
			exchange.tooltip_text = "Embaralhe a mão inicial no deck e compre %d cartas. Uma vez, sem penalidade." % g.opening_hand_size(viewer)
			out.append(exchange)
			out.append(_action_button("MANTER MÃO", func(): _choose_opening_hand(false), true))
		"combat":
			var combat := g.combat_system()
			if combat.in_attacks_window(viewer):
				# Order like the Magic simulator: with nothing picked, ESCOLHER TODOS leads and ENCERRAR COMBATE follows;
				# once at least one attacker is picked, DECLARAR ATACANTES leads, then ESCOLHER TODOS, then ENCERRAR COMBATE.
				var picked_attackers := combat.selected_attackers.size()
				var can_pick_more := _attackable_count() > picked_attackers
				if picked_attackers > 0:
					out.append(
						_action_button(
							"DECLARAR ATACANTES (%d)" % picked_attackers,
							func():
								handle_action_result(g.declare_attackers(viewer)),
							true,
						)
					)
				if can_pick_more:
					out.append(
						_action_button(
							"ESCOLHER TODOS",
							func():
								handle_action_result(g.select_all_attackers(viewer)),
							picked_attackers == 0,
						)
					)
				out.append(
					_action_button(
						"ENCERRAR COMBATE",
						func():
							handle_action_result(g.end_combat(viewer)),
						picked_attackers == 0 and not can_pick_more,
					)
				)
			elif combat.in_blockers_window(viewer):
				var block_count := combat.blocker_assignments.size()
				var confirm_blocks := _action_button(
					"CONFIRMAR BLOQUEIOS (%d)" % block_count if block_count > 0 else "NÃO BLOQUEAR",
					func():
						handle_action_result(g.confirm_blockers(viewer)),
					true,
				)
				# Intimidação: a block that is too weak cannot be confirmed (the label says why, as Android has no tooltips)
				var short_blocks := combat.short_blocked_attackers()
				if not short_blocks.is_empty():
					confirm_blocks.text = "BLOQUEIO INCOMPLETO · INTIMIDAÇÃO"
					confirm_blocks.disabled = true
					confirm_blocks.tooltip_text = (
						"Um atacante com Intimidação só pode ser bloqueado se o ATK dos bloqueadores somar %d ou mais. "
						+ "Some mais bloqueadores a ele ou desfaça esse bloqueio."
					) % CombatSystem.INTIMIDATE_ATK_TOTAL
					for uid in short_blocks:
						var minimum := combat.individual_blocker_minimum(g.find_unit(uid))
						if minimum > 0:
							confirm_blocks.text = "INCLUA UMA BLOQUEADORA COM %d OU MAIS DE ATQ" % minimum
							confirm_blocks.tooltip_text = "Essa exigência é individual: não vale somar Ataque de bloqueadoras menores."
							break
				out.append(confirm_blocks)
			elif combat.in_damage_assignment_window(viewer):
				if CardView.touch_ui():
					out.append(_action_button("TOQUE: −1 DANO" if _subtract_combat_damage else "TOQUE: +1 DANO", _toggle_damage_touch_mode))
				var confirm_damage := _action_button(
					"CONFIRMAR DANO",
					func():
						handle_action_result(g.confirm_damage_assignments(viewer)),
					true,
				)
				if not combat.damage_assignments_are_legal():
					confirm_damage.disabled = true
					confirm_damage.tooltip_text = "Distribua o dano disponível, respeitando a ordem dos bloqueadores."
				out.append(confirm_damage)
				if combat.has_edited_damage_split():
					out.append(
						_action_button(
							"REPOR DANO AUTOMÁTICO",
							func():
								handle_action_result(g.reset_damage_assignment(viewer)),
						)
					)
			else:
				out.append(
					_action_button(
						_pass_button_label(),
						func():
							handle_action_result(g.pass_priority(viewer)),
						true,
					)
				)
		"main":
			if not g.stack.is_empty() or g.summon_window or g.priority != g.active \
					or g.step not in ["main1", "main2"]:
				out.append(
					_action_button(
						_pass_button_label(),
						func():
							handle_action_result(g.pass_priority(viewer)),
						true,
					)
				)
			elif g.step == "main1" and g.can_go_to_combat(viewer):
				out.append(
					_action_button(
						"IR PARA O COMBATE",
						func():
							handle_action_result(g.go_to_combat(viewer)),
						true,
					)
				)
				out.append(
					_action_button(
						"Encerrar turno",
						func():
							handle_action_result(g.end_turn(viewer)),
					)
				)
			else:
				out.append(
					_action_button(
						"ENCERRAR TURNO",
						func():
							handle_action_result(g.end_turn(viewer)),
						true,
					)
				)
		"enter_tapped":
			out.append(_action_button("ENTRAR EXAURIDA", func(): handle_action_result(g.choose_enter_tapped(viewer, true)), true))
			out.append(_action_button("ENTRAR PRONTA", func(): handle_action_result(g.choose_enter_tapped(viewer, false)), true))
		"enter_target":
			if g.pending_enter.get("required", false):
				return out
			out.append(
				_action_button(
					"PULAR EFEITO",
					func():
						handle_action_result(g.choose_enter_target(viewer, 0)),
					true,
				)
			)
		"discard":
			var need: int = g.players[viewer]["hand"].size() - GameState.HAND_LIMIT
			var b := _action_button(
				"DESCARTAR (%d/%d)" % [picked.size(), need],
				func():
					handle_action_result(g.discard(viewer, picked.duplicate())),
				true,
			)
			b.disabled = picked.size() != need
			out.append(b)
	return out


func _series_result() -> Dictionary:
	if online:
		return _remote_series
	if _offline_series == null:
		return {}
	_offline_series.finish(g.winner, func() -> int: return randi_range(0, 1))
	return _offline_series.snapshot()


func _series_action(action: String, game_no: int) -> void:
	if g == null or g.phase != "over":
		return
	if online:
		if net.up:
			net.send({"t": action, "game": game_no})
		return
	if _offline_series == null:
		return
	if action == "series_retire":
		if _offline_series.retire(viewer, game_no):
			render_table()
		return
	if _offline_series.confirm(viewer, game_no):
		_offline_series.confirm(1 - viewer, game_no)
		if _offline_series.advance():
			_start_offline_round(true, _series_decks[0], _series_decks[1], _offline_series.first_seat)


func _series_seat_name(seat: int) -> String:
	if seat == viewer:
		return "Você"
	return "IA" if vs_ai else "Oponente"


func _render_series_score(box: VBoxContainer, series: Dictionary) -> void:
	var score: Array = series["score"]
	var winner := int(series["winner"])
	var last_winner := int(series["last_winner"])
	var retired := int(series["retired"])
	var game_no := int(series["game"])
	var header := "MELHOR DE 3 · PLACAR FINAL" if winner >= 0 else "MELHOR DE 3 · PLACAR DA SÉRIE"
	box.add_child(make_label(header, 19, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for seat in [viewer, 1 - viewer]:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var edge := Color("#a98652") if seat == viewer else Color("#5e8195")
		var frame := UITheme.box(Color("#192431"), 10, edge, 1)
		frame.set_content_margin_all(7)
		card.add_theme_stylebox_override("panel", frame)
		row.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		card.add_child(column)
		column.add_child(make_label(_series_seat_name(seat), 20, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
		column.add_child(make_label(str(score[seat]), 48, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	if winner >= 0:
		var headline := "VOCÊ VENCEU A SÉRIE" if winner == viewer else "VOCÊ PERDEU A SÉRIE"
		box.add_child(make_label(headline, 26, UITheme.GOLD_LIGHT if winner == viewer else Color("#e0a8a0"), HORIZONTAL_ALIGNMENT_CENTER, "bold"))
		if retired >= 0:
			box.add_child(make_label("%s desistiu da série." % _series_seat_name(retired), 18, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
		var leave := make_button("VOLTAR AO MENU", func():
			if online:
				net.forget()
			menu_screens.show_menu(), true)
		leave.custom_minimum_size.y = 52
		box.add_child(leave)
		return
	var opener := int(series["next_first"])
	var matchup := "%s começa a próxima" % _series_seat_name(opener)
	if opener == viewer:
		matchup = "Você começa a próxima"
	var note := "Empate sem ponto. A rodada será repetida." if last_winner == 2 else "Rodada %d de até 3" % int(series["round"])
	box.add_child(make_label("%s  ·  %s" % [note, matchup], 18, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var ready: Array = series["ready"]
	var btn_text := "PRÓXIMA PARTIDA"
	if ready[viewer]:
		btn_text = "AGUARDANDO O OUTRO JOGADOR…"
	elif online and not net.up:
		btn_text = "RECONECTANDO…"
	elif online and ready[1 - viewer]:
		btn_text = "PRÓXIMA PARTIDA · OPONENTE PRONTO"
	var button := make_button(btn_text, _series_action.bind("series_ready", game_no), true)
	button.disabled = ready[viewer] or (online and not net.up)
	button.custom_minimum_size.y = 54
	box.add_child(button)
	var retire := make_button("Desistir da série", _series_action.bind("series_retire", game_no))
	retire.custom_minimum_size.y = 46
	retire.disabled = online and not net.up
	box.add_child(retire)


func _render_game_over() -> void:
	var pc := make_veil()
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 14)
	pc.add_child(box)
	var txt := "EMPATE" if g.winner == 2 else "JOGADOR %d VENCEU" % (g.winner + 1)
	var won := true
	if online and g.winner < 2:
		won = g.winner == viewer
		txt = "VITÓRIA" if won else "DERROTA"
	elif vs_ai and g.winner < 2:
		won = g.winner == 0
		txt = "VITÓRIA" if won else "DERROTA"
	# A draw is neither gold (victory) nor red (defeat): a calm silver, with the same size and glow
	var is_draw := g.winner == 2
	var title_color := UITheme.GOLD_LIGHT if won else Color("#e0a8a0")
	var glow_color := UITheme.GOLD if won else UITheme.HP
	if is_draw:
		title_color = Color("#dfe3ec")
		glow_color = Color("#9aa3b8")
	var big := make_label(txt, 64 if txt.length() < 10 else 44, title_color, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 10)
	big.add_theme_color_override("font_shadow_color", Color(glow_color, 0.35))
	big.add_theme_constant_override("shadow_outline_size", 24)
	big.add_theme_constant_override("shadow_offset_x", 0)
	big.add_theme_constant_override("shadow_offset_y", 0)
	box.add_child(big)
	if g.winner < 2:
		var sub := "%s triunfa na arena" % CardDB.leader(g.players[g.winner]["leader_id"])["name"]
		if conceded >= 0:
			sub = "%s desistiu da partida" % ("Você" if (vs_ai and conceded == 0) else player_name(conceded))
		elif g.commander_damage_defeat(g.opponent(g.winner)):
			sub = "Derrota por %d de dano de combate de Comandante" % g.commander_damage_limit(g.opponent(g.winner))
		box.add_child(make_label(sub, 18, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	else:
		var draw_reason := "Os dois Líderes caíram juntos"
		if g.commander_damage_defeat(0) or g.commander_damage_defeat(1):
			draw_reason = "Os dois jogadores perderam no mesmo combate"
		box.add_child(make_label(draw_reason, 18, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var series := _series_result()
	if not series.is_empty():
		_render_series_score(box, series)
	else:
		var b := make_button("VOLTAR AO MENU", menu_screens.show_menu, true)
		b.custom_minimum_size = Vector2(520, 54)
		box.add_child(b)
	center_in_screen.call_deferred(pc)

# ---------------------------------------------------------------- input


## Window <-> full screen (F11 or the menu button). In a browser this is the page's full screen,
## which the browser only allows right after a key press or tap, which is what calls this.
func toggle_fullscreen() -> void:
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_full else DisplayServer.WINDOW_MODE_FULLSCREEN)


## Android: the hitch meter turned on or off in the SERVIDOR screen.
func set_hitch_meter(turned_on: bool) -> void:
	_perf_diagnostics = turned_on
	HitchLog.enabled = turned_on
	if is_instance_valid(_fps_counter):
		_fps_counter.queue_free()
		_fps_counter = null
	_fps_counter_visible = false
	if turned_on:
		_toggle_fps_counter()


func _toggle_fps_counter() -> void:
	_fps_counter_visible = not _fps_counter_visible
	if not is_instance_valid(_fps_counter):
		_fps_counter = make_label("FPS 0", 26 if _perf_diagnostics else 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, "bold", 4)
		_fps_counter.position = Vector2(14, 12)
		_fps_counter.size = Vector2(1500, 420) if _perf_diagnostics else Vector2(150, 32)
		if _perf_diagnostics:
			var dark_backing := StyleBoxFlat.new()
			dark_backing.bg_color = Color(0, 0, 0, 0.78)
			dark_backing.set_content_margin_all(10)
			_fps_counter.add_theme_stylebox_override("normal", dark_backing)
			_fps_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fps_counter.z_index = 1000
		add_child(_fps_counter)
	_fps_sample_seconds = 0.0
	_fps_sample_frames = 0
	_fps_counter.visible = _fps_counter_visible
	_fps_counter.move_to_front()


func _performance_diagnostics_requested() -> bool:
	if OS.has_feature("android"):
		return bool(GraphicsQuality.app_option("hitch_meter", false))
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('perf') === '1'"))


func _performance_summary(fps: int) -> String:
	var mib := 1024.0 * 1024.0
	var memory_now := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	var memory_peak := int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX))
	var texture_memory := int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	var buffer_memory := int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED))
	var node_count := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var art_stats := CardView.texture_cache_stats()
	var photo_stats := CardPhotoStudio.cache_stats()
	var art_mib := float(art_stats["estimated_bytes"]) / mib
	var photo_mib := float(photo_stats["pixels"]) * 4.0 / mib
	return (
		"FPS %d · Godot %d/%d MB · nós %d\nGPU: texturas %d MB / buffers %d MB\n"
		+ "Artes: %d (%d carregadas, ~%.0f MB) · fila %d\nFotos: %d (~%.0f MB) · pedidos %d · pendentes %d\n"
		+ "Engasgos:\n" + "\n".join(HitchLog.recent_hitches)
	) % [
		fps,
		roundi(memory_now / mib),
		roundi(memory_peak / mib),
		node_count,
		roundi(texture_memory / mib),
		roundi(buffer_memory / mib),
		art_stats["entries"],
		art_stats["loaded"],
		art_mib,
		art_stats["preload_queue"],
		photo_stats["photos"],
		photo_mib,
		photo_stats["requests"],
		photo_stats["unfinished"],
	]


func _close_dev_tools() -> void:
	if not is_instance_valid(dev_tools_panel):
		return
	dev_tools_panel.hide()
	if g != null and g.phase != "over" and is_ai(g.decider()) and ai_timer.is_stopped():
		ai_timer.start(0.55)


func _toggle_dev_tools() -> void:
	if not dev_mode_enabled:
		return
	if dev_tools_panel.visible:
		_close_dev_tools()
		return
	if g == null or online or g is RemoteState or not table.visible or g.phase == "over":
		return
	dev_tools_panel.refresh(g, vs_ai, viewer)
	dev_tools_panel.show()
	ai_timer.stop()


func _on_dev_tool_action(action: String, parameters: Dictionary) -> void:
	if not dev_mode_enabled or g == null or online or g is RemoteState or g.phase == "over":
		dev_tools_panel.set_result("Ação disponível apenas em uma partida local ativa.", true)
		return
	var state := g as GameState
	var player := int(parameters.get("player", -1))
	var events: Array = []
	match action:
		"draw_cards":
			events = state.debug_draw_cards(player, int(parameters.get("amount", 1)))
		"draw_specific":
			var card_id := String(parameters.get("card_id", ""))
			var found := false
			for card: Card in state.players[player]["deck"] if player >= 0 and player < state.players.size() else []:
				if card.card_id == card_id:
					found = true
					break
			if not found:
				dev_tools_panel.set_result("Essa carta não está mais no deck selecionado.", true)
				return
			events = state.debug_draw_specific_card(player, card_id)
		"add_momentum":
			events = state.debug_add_momentum(player, int(parameters.get("amount", 1)))
		"refill_momentum":
			events = state.debug_refill_momentum(player)
		"refill_battery":
			events = state.debug_refill_battery(player)
		"raise_leader_max":
			events = state.debug_raise_leader_max(player, int(parameters.get("amount", 1)))
		"heal_leader":
			events = state.debug_heal_leader(player)
		"damage_leader":
			events = state.debug_damage_leader(player, int(parameters.get("amount", 1)))
		_:
			dev_tools_panel.set_result("Ferramenta de desenvolvimento desconhecida.", true)
			return
	dev_tools_panel.refresh(g, vs_ai, viewer)
	if events.is_empty():
		render_table()
		dev_tools_panel.set_result("Nenhuma mudança foi necessária.")
		return
	for event in events:
		chronicle_log.log_event(event)
	_show_events(events)
	dev_tools_panel.set_result("Ação aplicada.")


func _input(e: InputEvent) -> void:
	if ucla35_frontend and is_instance_valid(_ucla35_board):
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode == KEY_F11:
				toggle_fullscreen()
				if _ucla35_board.match_settings_open():
					_ucla35_board._match_settings.refresh_fullscreen.call_deferred()
				get_viewport().set_input_as_handled()
			elif e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and not _ucla35_board._combat_button.disabled and not _ucla35_board.match_settings_open() and not _ucla35_board.grave_browser_open() and not is_instance_valid(_ucla35_board._card_overlay) and not is_instance_valid(_ucla35_board._game_over_overlay):
				_ucla35_board._combat_button.pressed.emit()
				get_viewport().set_input_as_handled()
		return
	if ucla35_frontend and is_instance_valid(_ucla35_catalog_overlay) and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_ucla35_close_catalog_card()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F12 and dev_mode_enabled:
		_toggle_dev_tools()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F3:
		_toggle_fps_counter()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(concede_view):
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			table_overlays.close_concede()
			get_viewport().set_input_as_handled()
		# Let GUI events reach the modal, not table keyboard shortcuts or drag handlers.
		return
	if is_instance_valid(overlay) and overlay.name == &"PlaySacrificePicker" and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		table_overlays.close_overlay()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(artifact_grid) and e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if overlay:
				table_overlays.close_overlay()
			else:
				_close_artifact_grid()
			get_viewport().set_input_as_handled()
			return
		if e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			return
	# Let the graveyard cost panel's own buttons take keyboard input instead of advancing the match.
	if table_overlays.picking_graveyard_cost() and e is InputEventKey and e.pressed:
		if e.keycode == KEY_ESCAPE:
			table_overlays.close_graveyard()
			get_viewport().set_input_as_handled()
		return
	# here (not in _unhandled_input) so a button that kept the focus from a click does not swallow Space / Enter
	if e is InputEventKey and e.pressed and not e.echo:
		var key_used := false
		if join_slots != null:
			key_used = menu_screens.join_screen_key(e)
		elif e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			key_used = menu_screens.press_main_action_with_keyboard()
		if key_used:
			get_viewport().set_input_as_handled()
			return
	if aim_drag and e is InputEventScreenTouch and not e.pressed:
		_aim_release(get_viewport().get_canvas_transform().affine_inverse() * e.position, true)
	elif aim_drag and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_aim_release()
	if e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey:
		last_input_ms = Time.get_ticks_msec()
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		CardView.touched = true
	if e is InputEventScreenTouch and e.pressed:
		finger_press_position = e.position
		finger_is_swiping = false
	# the Chronicle scene stays open while the pointer is on the list; moving or tapping elsewhere closes it
	if chronicle_scene and chronicle_scene.visible and (e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed)):
		var pointer := get_local_mouse_position()
		var scene_hover_rect := chronicle_scene.get_global_rect()
		scene_hover_rect.size.x = maxf(scene_hover_rect.end.x, _chronicle_list_rect.position.x) - scene_hover_rect.position.x
		if not _chronicle_list_rect.has_point(pointer) and not scene_hover_rect.has_point(pointer):
			_hide_chronicle_scene()
	if grave_view and table_overlays.grave_scroll_input(e):
		get_viewport().set_input_as_handled()
	elif table_overlays.search_scroll_input(e):
		get_viewport().set_input_as_handled()
	elif decklist_view == null and is_instance_valid(hub_scroll) and menu_screens.hub_scroll_input(e): # the deck list scrolls itself
		get_viewport().set_input_as_handled()


## Drag-aim released: on a target fires; barely moved (a plain click on the source) keeps
## click-targeting; anywhere else cancels, like dropping the card back.
func _aim_release(gp := Vector2.INF, from_touch := false) -> void:
	aim_drag = false
	var drag_view := _aim_drag_view
	_aim_drag_view = null
	if is_instance_valid(drag_view):
		drag_view.finish_pointer_interaction()
	if targeting.is_empty() or not viewer_can_act():
		return
	if gp == Vector2.INF:
		gp = get_global_mouse_position()
	if not from_touch:
		get_viewport().set_input_as_handled()
	if _input_must_wait():
		# an animation is playing: what is a legal target is decided once it ends, so remember the
		# card under the pointer (any card) and pick it then
		var card_uid := _card_uid_at(gp)
		if card_uid != 0 and card_uid != targeting.get("uid", 0):
			_queued_inputs.append(_click_card_when_settled.bind(card_uid))
		return
	for p in 2:
		var horde: Control = _token_horde_views[p]
		if is_instance_valid(horde) and visual_rect_of(horde).has_point(gp):
			_target_or_open_horde(p)
			return
		var hit := _token_shelf_hit(p, gp)
		if hit < 0:
			continue
		if targeting.get("kind") == "block" and p == viewer:
			return # tapped the source: keep the arrow for a separate tap on the attacker
		var plan: Dictionary = _token_shelf_plans[p]
		var keys: Array = plan.get("keys", [])
		_target_or_open_token_pile(p, String(keys[hit]) if hit < keys.size() and not plan.get("combat", false) else "")
		return
	var hovered_bearer := g.find_unit(_card_uid_at(gp))
	if _pick_worn_target(hovered_bearer):
		return
	var u := _target_at(gp)
	if u != 0:
		_fire_target(u)
		return
	if _warn_unreachable(_card_uid_at(gp)):
		return
	# Dropping an untargeted spell onto open board begins the separate tap to pay its cost.
	if targeting.get("cost_only", false) and is_instance_valid(drag_view):
		var pointer := layer.get_global_transform().affine_inverse() * gp
		if _dragged_hand_card_is_over_play_line(drag_view, pointer):
			begin_aim(gp)
			render_table()
			return
	if (
		gp.distance_to(aim_start) < CardView.DRAG_PX * 2.0 or targeting.has("first")
		or targeting["spec"] == "enemy_stack" or targeting["kind"] == "enter"
	):
		return
	targeting = { }
	render_table()


func _unhandled_input(e: InputEvent) -> void:
	if ucla35_frontend and is_instance_valid(_ucla35_board):
		return
	if is_instance_valid(concede_view):
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and g and not overlay:
		_hint_nudge() # a click that hit nothing: the player may be lost
	if overlay and e is InputEventMouseButton and e.pressed:
		table_overlays.close_overlay()
		return
	if decklist_view and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		if overlay:
			table_overlays.close_overlay() # Esc peels off the topmost window first: the card, then the list
		else:
			menu_screens.close_decklist()
		return
	if grave_view and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		table_overlays.close_graveyard()
		return
	if _token_picker_player >= 0 and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_close_token_picker()
		return
	if not option_prompt.is_empty() and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		_close_option_prompt() # Esc backs out of the "choose one" window
		return
	var cancel: bool = (e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE) \
			or (e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_RIGHT or CardView.touch_ui()))
	if cancel and g and not targeting.is_empty() and targeting["kind"] != "enter":
		if _input_must_wait():
			_queued_inputs.append(_cancel_targeting) # cancels in order, after the clicks already waiting
		else:
			_cancel_targeting()


## Drops the current aim (attacker, targeted card...); an Ao Entrar target can only be skipped by its button.
func _cancel_targeting() -> void:
	if not targeting.is_empty() and targeting["kind"] != "enter":
		targeting = { }
		render_table()


func _viewer_has_decision() -> bool:
	if g.phase == "mulligan":
		return g.can_decide_opening_hand(viewer)
	return g.decider() == viewer


func viewer_can_act() -> bool:
	return _viewer_has_decision() and not is_ai(viewer) and not pending_pass


func _choose_opening_hand(redraw: bool) -> void:
	if g.can_decide_opening_hand(viewer):
		handle_action_result(g.choose_opening_hand(viewer, redraw))


func _on_hand_click(v: CardView) -> void:
	if not viewer_can_act():
		return
	if targeting.get("kind") in ["hand", "room_banish"] and targeting["uid"] == v.uid:
		targeting = { }
		render_table()
		return
	match g.phase:
		"mulligan":
			table_overlays.show_overlay(v)
		"discard":
			if not v.inst.has("prepared_turn") and not v.inst.has("plunder_until") and not v.inst.has("exile_discount_turn") \
					and not (v.inst.get("over", {}) as Dictionary).get("thorson_exiled_spell", false):
				_toggle_pick(v.uid, g.players[viewer]["hand"].size() - GameState.HAND_LIMIT)
		"main", "combat":
			table_overlays.show_overlay(v) # a click/tap only inspects; playing is drag & drop (no misclicks)


## slot: where a unit enters our board (-1 = rightmost); only drag & drop picks one.
func _play_from_hand(v: CardView, slot := -1) -> void:
	if not g.can_play(viewer, v.uid, true):
		show_toast("Não dá para jogar essa carta agora.")
		render_table()
		return
	var sacrifice_spec := _hand_sacrifice_spec(CardDB.card(v.card_id))
	if not sacrifice_spec.is_empty():
		var hand_uid := v.uid
		var card_id := v.card_id
		var payers := _hand_sacrifice_payers(hand_uid, card_id)
		render_table()
		table_overlays.pick_play_sacrifice(card_id, payers, _choose_hand_sacrifice.bind(hand_uid, card_id, slot))
		return
	if CardDB.card(v.card_id).get("type") == "provision":
		_open_provision_prompt(v.uid, v.card_id)
		return
	var spec := _hand_spec(v)
	if spec != "":
		targeting = _hand_aim(v, spec, slot)
		begin_aim(Vector2.ZERO)
		render_table()
	elif CardDB.card(v.card_id)["type"] != "unit" and g.is_dud(viewer, CardDB.card(v.card_id)):
		# allowed (it can bait a counter), but never by accident
		render_table()
		table_overlays.ask_confirm(
			"SEM EFEITO AGORA",
			"Não há nada para reviver no seu cemitério. Jogar mesmo assim?",
			"JOGAR MESMO ASSIM",
			"CANCELAR",
			_play_dud.bind(v.uid),
		)
	elif _needs_room_banish(v.card_id):
		_begin_room_banish(v.uid, v.card_id, slot)
	else:
		handle_action_result(g.play_card(viewer, v.uid, 0, 0, slot))


func _open_provision_prompt(uid: int, card_id: String) -> void:
	if not viewer_can_act():
		return
	var modes := g.provision_options(viewer, uid)
	var options: Array = []
	var cycle := g.provision_has_deck_copy(viewer, card_id)
	var already_used := g.provision_mode_used(viewer, card_id)
	var effect := String(CardDB.card(card_id).get("provision_effect", ""))
	var effects := {
		"nature_creature_momentum": ["Reservar para Natureza", "Ganhe 2 orbes temporários só para jogar criaturas de Natureza."],
		"empty_battery": ["Recarregar Bateria", "Recarregue 2 de Bateria."],
		"grave_stock": ["Alimentar o cemitério", "Ponha as 2 cartas do topo do seu deck no cemitério."],
		"flow_restoration": ["Água Restauradora", "Seu Líder recupera 1 de Vida e você compra 1 carta."],
		"furia_spark": ["Faísca Impulsiva", "Cause 1 de dano a um inimigo aleatório, incluindo o Líder inimigo."],
		"mountain_armor": ["Reforço de Cascalho", "Uma criatura aliada aleatória ganha Armadura 1 até o início do seu próximo turno."],
		"devotion_heal": ["Prece de Acolhimento", "Uma criatura aliada à sua escolha ganha +1 de Vida permanente, uma vez por criatura enquanto estiver em campo."],
		"commander_relief": ["Proteger o Comandante", "No seu próximo turno, ele custa 1 de Momentum a menos no Santuário. Se estiver em campo agora e morrer depois, volta ao Santuário com uma invocação a menos na taxa em vez de se aposentar."],
	}
	for mode: int in modes:
		var title := ""
		var detail := ""
		match mode:
			GameState.PROVISION_DOMAIN:
				if already_used:
					title = "Só Ciclo"
					detail = "O efeito deste nome já foi usado no turno."
				else:
					var option: Array = effects.get(effect, ["Efeito da Provisão", "Aplique o efeito impresso."])
					title = option[0]
					detail = CommanderWordingScript.render_card(String(option[1]), card_id, commander_rules_enabled())
			GameState.PROVISION_SCRY:
				title = "Vislumbrar 2"
				detail = "Veja as duas cartas do topo e decida quais ficam."
			GameState.PROVISION_TRADE:
				title = "Trocar por 1 carta"
				detail = "Compre uma carta em vez de aplicar o efeito da Provisão."
		if mode != GameState.PROVISION_TRADE:
			detail += " Depois, faça o Ciclo." if cycle else " Não há cópia para o Ciclo."
		options.append({"title": "%s · 1" % title, "detail": detail, "enabled": true, "callback": _commit_provision_mode.bind(uid, mode)})
	if not options.is_empty():
		_open_option_prompt("JOGAR PROVISÃO", options, card_id)


func _commit_provision_mode(uid: int, mode: int) -> void:
	if viewer_can_act() and g.provision_options(viewer, uid).has(mode):
		var card := g.castable_card(viewer, uid)
		if mode == GameState.PROVISION_DOMAIN and card != null and card.data().get("provision_effect", "") == "devotion_heal" and not g.provision_mode_used(viewer, card.card_id):
			targeting = {"kind": "provision", "uid": uid, "card_id": card.card_id, "spec": "ally_unit", "mode": mode}
			begin_aim(Vector2.ZERO)
			render_table()
			return
		handle_action_result(g.play_card(viewer, uid, mode))
	else:
		render_table()


## True when playing this card takes a field slot and the field is full: the player must banish one of
## their own permanents to make room.
func _needs_room_banish(card_id: String) -> bool:
	if g.has_free_slot(viewer):
		return false
	var card_data := CardDB.card(card_id)
	return g.takes_field_slot(card_data, g.is_subito_play(viewer, card_data))


## Opens the "which permanent do you banish to make room?" pick. hand_uid is 0 for the Encarnação.
## target / target2 are the picks already made for the card's own effect (0 if it has none).
func _begin_room_banish(hand_uid: int, card_id: String, slot := -1, target := 0, target2 := 0) -> void:
	targeting = {
		"kind": "room_banish",
		"uid": hand_uid,
		"card_id": card_id,
		"spec": "room_banish",
		"slot": slot,
		"target": target,
		"target2": target2,
	}
	var source_view = views.get(hand_uid) if hand_uid != 0 else views.get("cmd%d" % viewer)
	begin_aim(visual_rect_of(source_view).get_center() if is_instance_valid(source_view) else Vector2.ZERO)
	render_table()


## Casts a Réquiem spell from the graveyard through the same flow as a hand card (target aiming, dud confirm).
func cast_requiem(uid: int, card_id: String) -> void:
	var stand_in := new_format_card(card_id, { "uid": uid }, 1.0) # only its uid/card_id are read
	_play_from_hand(stand_in)
	stand_in.free()


func _play_dud(uid: int) -> void:
	table_overlays.close_concede()
	if g != null and g.can_play(viewer, uid):
		handle_action_result(g.play_card(viewer, uid, 0))


## Payment is chosen in a modal; no game action is sent until all choices are complete.
func _hand_sacrifice_spec(cd: Dictionary) -> String:
	if cd.get("cost_sacrifice", false):
		return "ally_unit"
	var cost: Dictionary = cd.get("extra_cost", {})
	return String(cost.get("target", "")) if cost.get("kind", "") == "sacrifice" else ""


func _hand_sacrifice_payers(hand_uid: int, card_id: String) -> Array:
	var cd := CardDB.card(card_id)
	var spec := _hand_sacrifice_spec(cd)
	if spec.is_empty():
		return []
	if cd.get("cost_sacrifice", false):
		return g.card_targets(viewer, cd, g.castable_card(viewer, hand_uid))
	return g.valid_targets(viewer, spec)


func _choose_hand_sacrifice(payer: int, hand_uid: int, card_id: String, slot: int) -> void:
	if g == null or not viewer_can_act() or not g.can_play(viewer, hand_uid, true) \
			or not _hand_sacrifice_payers(hand_uid, card_id).has(payer):
		show_toast("Esta criatura não pode pagar o custo agora.")
		render_table()
		return
	var cd := CardDB.card(card_id)
	if cd.get("cost_sacrifice", false):
		handle_action_result(g.play_card(viewer, hand_uid, payer, 0, slot))
		return
	var spec := g.card_spec(cd)
	if spec.is_empty():
		handle_action_result(g.play_card(viewer, hand_uid, 0, payer, slot))
		return
	targeting = {"kind": "hand", "uid": hand_uid, "card_id": card_id, "slot": slot, "spec": spec, "sacrifice_payer": payer}
	var source_view = views.get(hand_uid)
	begin_aim(visual_rect_of(source_view).get_center() if is_instance_valid(source_view) else Vector2.ZERO)
	render_table()


## Target spec of a playable hand card that needs a target now ("" if it plays straight away).
func _hand_spec(v: CardView) -> String:
	var cd := CardDB.card(v.card_id)
	if not _hand_sacrifice_spec(cd).is_empty():
		return "" # payment is a modal choice, not drag-to-target
	var spec := g.card_spec(cd)
	if spec.is_empty() and cd.has("extra_cost"):
		return g.second_spec(cd) # untargeted spell, but the additional cost still needs a payer
	var playable := g.castable_card(viewer, v.uid)
	if spec != "" and (not g.card_targets(viewer, cd, playable).is_empty() or g.targets_blocked_by_reach(viewer, spec)):
		return spec # blocked only by Salvaguarda: aim anyway, aiming at that unit explains the refusal
	return ""


func _hand_aim(v: CardView, spec: String, slot: int) -> Dictionary:
	var cd := CardDB.card(v.card_id)
	return {
		"kind": "hand", "uid": v.uid, "card_id": v.card_id, "spec": spec, "slot": slot,
		"cost_only": cd.has("extra_cost") and g.card_spec(cd).is_empty(),
	}


## Starts click-targeting from `src` (global; ZERO = the pointer). Card drags start their aim
## explicitly, so a touch that opened an action cannot be mistaken for a held mouse press.
func begin_aim(src: Vector2) -> void:
	aim_src = src if src != Vector2.ZERO else get_global_mouse_position()
	aim_start = get_global_mouse_position()
	aim_drag = false


## On-screen rectangle a card really covers. get_global_rect() ignores rotation, so for a tapped
## (sideways) card it points at the wrong area; this one turns the card's corners with it.
func visual_rect_of(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


## Valid target (unit or leader) under a global point; 0 if none. Tapped cards may overlap their
## neighbours, so when two are under the point the one drawn on top wins.
func _target_at(gp: Vector2) -> int:
	var found_uid := 0
	var found_draw_order := -1
	for k in views:
		if k is int and k != 0 and _is_target(k) and not hand_uids.has(k):
			var c: Control = views[k]
			if is_instance_valid(c) and visual_rect_of(c).has_point(gp) and c.get_index() > found_draw_order:
				found_uid = k
				found_draw_order = c.get_index()
	return found_uid


func _update_aim() -> void:
	var on: bool = (
		g != null and not targeting.is_empty() and targeting.get("spec") != "enemy_stack"
		and viewer_can_act() and g.phase in ["main", "combat", "enter_target", "effect_choice"]
	)
	if not on:
		if is_instance_valid(aim_arrow):
			aim_arrow.visible = false
		aim_drag = false
		return
	if not is_instance_valid(aim_arrow):
		aim_arrow = AimArrow.new()
		fx.add_child(aim_arrow)
	aim_arrow.visible = true
	aim_arrow.move_to_front()
	var src := aim_src
	if (
		targeting["kind"] in ["hand", "enter", "block", "room_banish", "effect_choice"]
		and views.has(targeting["uid"]) and is_instance_valid(views[targeting["uid"]])
	):
		var r: Rect2 = visual_rect_of(views[targeting["uid"]] as Control)
		src = Vector2(r.get_center().x, r.position.y + r.size.y * 0.3)
	var inv := fx.get_global_transform().affine_inverse()
	var gp := get_global_mouse_position()
	aim_arrow.from = inv * src
	aim_arrow.to = inv * gp
	aim_arrow.locked = _target_at(gp) != 0


func _toggle_pick(uid: int, cap: int) -> void:
	if picked.has(uid):
		picked.erase(uid)
	elif picked.size() < cap:
		picked.append(uid)
	render_table()


func _on_incarnation(p: int) -> void:
	if p != viewer or not viewer_can_act():
		return
	if _wait_for_table(_on_incarnation.bind(p)):
		return
	if not g.can_cast_incarnation(p):
		return
	if not g.has_free_slot(p):
		_begin_room_banish(0, g.players[p]["incarnation"]["card_id"])
		return
	handle_action_result(g.cast_incarnation(p)) # its Ao Entrar target (if any) is picked once it is on the board


## While our Ao Entrar waits for a target, aim from the unit on the board; the choice is
## optional (the side button skips it), so it cannot be cancelled away.
func _sync_enter_aim() -> void:
	if targeting.get("kind") == "block" and not (viewer_can_act() and g.combat_system().in_blockers_window(viewer)):
		targeting = { } # the blockers window closed while the blocker was being picked
	if g.phase != "enter_target" or not viewer_can_act():
		if targeting.get("kind") == "enter":
			targeting = { }
		return
	var uid := int(g.pending_enter["uid"])
	var first_pick := int(g.pending_enter.get("first", 0)) # set once the first of two picks is made
	if targeting.get("kind") != "enter" or targeting["uid"] != uid or int(targeting.get("first", 0)) != first_pick:
		var asked_spec: String = g.pending_enter["spec2"] if first_pick != 0 else g.pending_enter["spec"]
		targeting = { "kind": "enter", "uid": uid, "spec": asked_spec, "card_id": g.pending_enter["card_id"] }
		if first_pick != 0:
			targeting["first"] = first_pick
		aim_drag = false
		aim_start = Vector2.INF
	if views.has(uid) and is_instance_valid(views[uid]):
		(views[uid] as CardView).highlight = SEL


func _on_ability(p: int) -> void:
	if not viewer_can_act():
		return
	if _wait_for_table(_on_ability.bind(p)):
		return
	if not g.can_use_ability(p, true):
		return
	var leader: Dictionary = CardDB.leader(g.players[p]["leader_id"])
	var power: Dictionary = leader["ability"]
	if g.ability_graveyard_cost_amount(power) > 0:
		table_overlays.close_overlay()
		table_overlays.show_graveyard(p, true)
		return
	if power.has("extra_cost"):
		var payers := g.leader_ability_cost_payers(p)
		render_table()
		table_overlays.pick_play_sacrifice("", payers, _choose_leader_sacrifice.bind(p), "ativar %s" % str(power["name"]))
		return
	var spec := g.target_spec(power["effects"])
	if spec != "":
		targeting = { "kind": "ability", "uid": 0, "spec": spec }
		var lv: Control = views.get(GameState.LEADER_UID[p])
		begin_aim(lv.get_global_transform() * LeaderView.AC if is_instance_valid(lv) else Vector2.ZERO)
		render_table()
	else:
		handle_action_result(g.use_ability(p, 0))


func choose_leader_grave_cost(p: int, uids: Array) -> void:
	if g == null or p != viewer or not viewer_can_act():
		return
	if _wait_for_table(choose_leader_grave_cost.bind(p, uids)):
		return
	var ability: Dictionary = CardDB.leader(g.players[p]["leader_id"])["ability"]
	var needed := g.ability_graveyard_cost_amount(ability)
	if needed <= 0 or not g.can_use_ability(p) or g.selected_graveyard_cost_cards(p, ability, uids).size() != needed:
		show_toast("Esses feitiços não podem pagar o custo agora.")
		return
	handle_action_result(g.use_ability(p, 0, 0, uids))


func _choose_leader_sacrifice(payer: int, p: int) -> void:
	if viewer == p and viewer_can_act() and g.can_use_ability(p) and g.leader_ability_cost_payers(p).has(payer):
		handle_action_result(g.use_ability(p, 0, payer))
	else:
		render_table()


func on_search_choice(card_uid: int) -> void:
	if not viewer_can_act() or _wait_for_table(on_search_choice.bind(card_uid)):
		return
	if g.phase != "search":
		return
	handle_action_result(g.choose_search(viewer, card_uid))


## Vislumbrar / Garimpar: `away` leave the deck, `top` go back on top (first = new top card).
func on_scry_choice(away: Array, top: Array) -> void:
	if not viewer_can_act() or _wait_for_table(on_scry_choice.bind(away, top)):
		return
	if g.phase != "search":
		return
	handle_action_result(g.resolve_scry(viewer, away, top))


func _is_target(uid: int) -> bool:
	if targeting.is_empty():
		return false
	if targeting["kind"] == "block":
		var combat := g.combat_system()
		return combat.in_blockers_window(viewer) and combat.declared_attackers.has(uid) and combat.can_assign_blocker_card(g.find_unit(uid), g.find_unit(int(targeting["uid"])))
	return _aim_target_ids().has(uid)


## Non-combat targets for the current aim. Resolve once when checking a whole pile.
func _aim_target_ids() -> Array:
	if targeting["kind"] == "provision":
		return g.provision_devotion_targets(viewer, targeting["card_id"])
	if targeting.get("cost_only", false):
		return g.valid_targets(viewer, targeting["spec"])
	if targeting["kind"] == "effect_choice":
		return g.effect_choice_targets(int(targeting["mode"]))
	if targeting["spec"] == "enemy_stack":
		if targeting["kind"] == "hand":
			var countering := g.castable_card(viewer, int(targeting["uid"]))
			if countering != null:
				return g.card_targets(viewer, CardDB.card(countering.card_id), countering)
		if targeting["kind"] == "unit_ability": # an Ao Ativar that counters: same filters as the spell
			return g.valid_targets(viewer, "enemy_stack", int(targeting["uid"]), false, _aimed_effects())
		return []
	if targeting["kind"] == "unit_ability" and targeting.has("payer"):
		return g.activation_targets_for_payer(viewer, int(targeting["uid"]), int(targeting["payer"]))
	if targeting["kind"] == "unit_cost":
		return g.activation_cost_option_targets(viewer, int(targeting["uid"]), int(targeting["mode"]))
	if targeting["kind"] == "room_banish":
		return g.room_banish_options(viewer)
	if targeting["kind"] == "field_equip":
		return g.equip_targets_from_field(viewer, int(targeting["uid"]))
	var ids := g.valid_targets(viewer, targeting["spec"], targeting.get("uid", 0), false, _aimed_effects())
	if targeting.has("sacrifice_payer"):
		ids.erase(targeting["sacrifice_payer"])
	if (
		targeting.has("first") and not targeting.get("first_is_stack", false)
		and not CardDB.card(targeting["card_id"]).get("same_target_ok", false)
	):
		ids.erase(targeting["first"]) # the sacrificed unit is already gone
	return ids


## The effects the current aim is choosing a target for, so targets that cannot satisfy their
## "requires_markers" (Ponto Final Sem Vírgula) are not highlighted nor accepted.
func _aimed_effects() -> Array:
	match targeting["kind"]:
		"hand", "enter":
			return CardDB.card(targeting["card_id"]).get("effects", [])
		"ability":
			return CardDB.leader(g.players[viewer]["leader_id"])["ability"]["effects"]
		"unit_ability":
			var activator := g.find_unit(targeting["uid"])
			if activator == null:
				activator = g.find_relic(targeting["uid"])
			if activator != null:
				return g.card_of(activator).get("activated", { }).get("effects", [])
		"field_equip":
			var artifact := g.find_equip_artifact(targeting["uid"])
			if artifact != null:
				return g.card_of(artifact).get("equip_from_field", { }).get("effects", [])
	return []


## True when a multi-target effect has already committed this uid as its first pick.
## It stays separate from `_is_target`: Relâmpagos Gêmeos may legally pick it again,
## but it must remain visibly distinct from the still-available second targets.
func _is_first_target(uid: int) -> bool:
	return (
		not targeting.is_empty() and targeting.has("first")
		and not targeting.get("first_is_stack", false) and int(targeting["first"]) == uid
	)


func _fire_target(uid: int, confirmed := false) -> void:
	if targeting["kind"] == "room_banish" and not confirmed:
		# banishing is permanent and the click is easy to mis-aim (beginners, distracted players): always ask first
		var banished_name := _permanent_name(uid)
		table_overlays.ask_confirm(
			"BANIR %s?" % banished_name.to_upper(),
			"Para abrir espaço no campo, %s será banido(a) do jogo e não volta." % banished_name,
			"BANIR E JOGAR",
			"CANCELAR",
			_confirm_room_banish_target.bind(int(targeting["uid"]), uid),
		)
		return
	if targeting["kind"] == "field_equip" and not confirmed:
		var unit := g.find_unit(uid)
		if unit != null and not unit.has_equipment_room():
			table_overlays.ask_confirm(
				"SUBSTITUIR EQUIPAMENTO?",
				"Esta criatura já está no limite de Equipamentos. Se continuar, o mais antigo volta à área de artefatos.",
				"EQUIPAR ASSIM MESMO",
				"CANCELAR",
				_confirm_equipment_target.bind(int(targeting["uid"]), uid),
			)
			return
	match targeting["kind"]:
		"provision":
			handle_action_result(g.play_card(viewer, int(targeting["uid"]), int(targeting["mode"]), uid))
		"hand":
			if targeting.has("sacrifice_payer"):
				var payer := int(targeting["sacrifice_payer"])
				var hand_uid := int(targeting["uid"])
				if not _hand_sacrifice_payers(hand_uid, targeting["card_id"]).has(payer):
					_cancel_targeting()
					show_toast("Esta criatura não pode mais pagar o custo.")
					return
				handle_action_result(g.play_card(viewer, hand_uid, uid, payer, targeting.get("slot", -1)))
				return
			if targeting.get("cost_only", false):
				handle_action_result(g.play_card(viewer, targeting["uid"], 0, uid, targeting.get("slot", -1)))
				return
			var spec2 := g.second_spec(CardDB.card(targeting["card_id"]))
			if spec2 != "" and not targeting.has("first"):
				# second step: pick the damage target after the sacrifice
				targeting = {
					"kind": "hand",
					"uid": targeting["uid"],
					"card_id": targeting["card_id"],
					"spec": spec2,
					"first": uid,
					"first_is_stack": targeting["spec"] == "enemy_stack",
				}
				if targeting["first_is_stack"]:
					targeting["picks"] = [] # the first pick was a stack item, not a unit to number
				else:
					targeting["picks"] = [uid]
				render_table()
			elif _needs_room_banish(targeting["card_id"]):
				# the card's own target is chosen; the permanent to banish is the last pick
				var first_pick: int = targeting["first"] if targeting.has("first") else uid
				var second_pick: int = uid if targeting.has("first") else 0
				_begin_room_banish(targeting["uid"], targeting["card_id"], targeting.get("slot", -1), first_pick, second_pick)
			elif targeting.has("first"):
				handle_action_result(g.play_card(viewer, targeting["uid"], targeting["first"], uid))
			else:
				handle_action_result(g.play_card(viewer, targeting["uid"], uid, 0, targeting.get("slot", -1)))
		"room_banish":
			var hand_uid: int = targeting["uid"]
			var slot: int = targeting.get("slot", -1)
			if hand_uid == 0:
				handle_action_result(g.cast_incarnation(viewer, 0, slot, uid))
			else:
				handle_action_result(g.play_card(viewer, hand_uid, targeting["target"], targeting["target2"], slot, uid))
		"incarnation":
			handle_action_result(g.cast_incarnation(viewer, uid))
		"ability":
			handle_action_result(g.use_ability(viewer, uid))
		"unit_ability":
			handle_action_result(g.activate(viewer, targeting["uid"], uid, int(targeting.get("payer", 0))))
		"unit_cost":
			var paying_unit := g.find_unit(int(targeting["uid"]))
			var ability_spec := g.target_spec(paying_unit.data()["activated"]["effects"]) if paying_unit != null else ""
			if ability_spec == "":
				handle_action_result(g.activate(viewer, targeting["uid"], uid))
			else:
				# the sacrifice is chosen; the ability's own target comes next (Cornélia Aldrovane)
				targeting = { "kind": "unit_ability", "uid": paying_unit.uid, "spec": ability_spec, "payer": uid }
				if views.has(paying_unit.uid) and is_instance_valid(views[paying_unit.uid]):
					begin_aim(visual_rect_of(views[paying_unit.uid] as Control).get_center())
				render_table()
		"field_equip":
			handle_action_result(g.equip_from_field(viewer, targeting["uid"], uid))
		"enter":
			handle_action_result(g.choose_enter_target(viewer, uid))
		"block":
			var blocker_uid := int(targeting["uid"])
			targeting = { }
			handle_action_result(g.assign_blocker(viewer, uid, blocker_uid))
		"effect_choice":
			handle_action_result(g.choose_effect_option(viewer, int(targeting["mode"]), uid))


## Name of the unit or artifact the player picked to banish.
func _permanent_name(uid: int) -> String:
	var permanent := g.find_unit(uid)
	if permanent == null:
		permanent = g.find_relic(uid)
	return String(CardDB.card(permanent.card_id)["name"]) if permanent != null else "a carta escolhida"


func _confirm_room_banish_target(hand_uid: int, target_uid: int) -> void:
	table_overlays.close_concede()
	if (
		g == null or not viewer_can_act() or targeting.get("kind") != "room_banish" \
				or int(targeting.get("uid", 0)) != hand_uid
		or not _is_target(target_uid)
	):
		targeting = { }
		render_table()
		return
	_fire_target(target_uid, true)


func _confirm_equipment_target(hand_uid: int, target_uid: int) -> void:
	table_overlays.close_concede()
	if (
		g == null or not viewer_can_act() or targeting.get("kind") != "field_equip" \
				or int(targeting.get("uid", 0)) != hand_uid
		or not _is_target(target_uid)
	):
		targeting = { }
		render_table()
		return
	_fire_target(target_uid, true)


func _on_leader_click(p: int) -> void:
	if viewer_can_act() and _input_must_wait() and _aiming_or_waiting():
		_queue_card_click(GameState.LEADER_UID[p])
		return
	if viewer_can_act() and _is_target(GameState.LEADER_UID[p]):
		_fire_target(GameState.LEADER_UID[p])


## A click on a unit on the field does its job (fire a target, pick an attacker/blocker...);
## when it has nothing to do there it opens the card overlay instead, like a click in the hand.
## During an animation the click waits and runs when it ends (see _queued_inputs).
func _worn_targets(unit: Card) -> Array[int]:
	var legal: Array[int] = []
	if unit == null or targeting.get("spec", "") not in ["enemy_artifact", "ally_artifact", "any_artifact_or_enchantment"] or not viewer_can_act():
		return legal
	for worn: Card in unit.equipped_cards:
		if _is_target(worn.uid):
			legal.append(worn.uid)
	return legal


func _pick_worn_target(unit: Card) -> bool:
	var legal := _worn_targets(unit)
	if legal.is_empty():
		return false
	if legal.size() == 1 and not _is_target(unit.uid):
		_fire_target(legal[0])
	else:
		table_overlays.show_equipment_collection(unit, unit.owner, true)
	return true


func _equipment_badge_clicked(bearer_uid: int) -> void:
	var unit := g.find_unit(bearer_uid)
	if unit == null:
		return
	if not targeting.is_empty():
		if viewer_can_act() and not _wait_for_table(_equipment_badge_clicked.bind(bearer_uid)):
			_pick_worn_target(unit)
		return
	table_overlays.show_equipment_collection(unit, unit.owner)


func _click_worn_preview(uid: int) -> void:
	if _wait_for_table(_click_worn_preview.bind(uid)):
		return
	_pick_target_when_settled(uid)


func _on_unit_click(v: CardView) -> void:
	if _input_must_wait() and _click_should_wait(v.uid):
		_queue_card_click(v.uid)
		return
	if not _unit_click_acted(v):
		table_overlays.show_overlay(v)


## Touch: drag a blocker onto an attacker to assign it.
func _unit_drag_start(v: CardView) -> void:
	if _input_must_wait() and _click_should_wait(v.uid):
		_queue_card_click(v.uid) # picked during an animation: the release is handled by _input
		return
	if not viewer_can_act() or not targeting.is_empty():
		return
	if _unit_click_acted(v):
		aim_drag = true # the press is still held, so the release decides
		_aim_drag_view = v


## True while an aim is open or clicks are already waiting: the next click on a card is a target pick.
func _aiming_or_waiting() -> bool:
	return not targeting.is_empty() or not _queued_inputs.is_empty()


## Should a click on this unit, given during an animation, wait for it to end? Yes when it is meant to
## act (pick a target, pick one of our attackers); a plain look at a card opens its overlay right away.
func _click_should_wait(_uid: int) -> bool:
	if not viewer_can_act():
		return false
	if _aiming_or_waiting():
		return true
	var combat := g.combat_system()
	return combat.in_attacks_window(viewer) or combat.in_blockers_window(viewer) \
			or combat.in_damage_assignment_window(viewer)


## Enqueue a combat selection or target until the visible board catches up.
func _queue_card_click(uid: int) -> void:
	_queued_inputs.append(_click_card_when_settled.bind(uid))


## Runs a click stored during an animation, now that the screen shows the real table. The card may be
## gone or no longer a legal target. Drop a stale aim rather than acting on a different unit.
func _click_card_when_settled(uid: int) -> void:
	if not viewer_can_act():
		return
	var acted := false
	if uid < 0:
		if _is_target(uid):
			_fire_target(uid)
			acted = true
	else:
		var view = views.get(uid)
		if is_instance_valid(view) and view is CardView:
			acted = _unit_click_acted(view)
	if not acted and not targeting.is_empty() and targeting["kind"] != "enter":
		show_toast("Esse alvo não está mais disponível.")
		_cancel_targeting()


## uid of the unit or Leader drawn under a global point, legal target or not (0 if none).
func _card_uid_at(gp: Vector2) -> int:
	var found_uid := 0
	var found_draw_order := -1
	for k in views:
		if k is int and k != 0 and not hand_uids.has(k):
			var c: Control = views[k]
			if is_instance_valid(c) and visual_rect_of(c).has_point(gp) and c.get_index() > found_draw_order:
				found_uid = k
				found_draw_order = c.get_index()
	return found_uid


## Runs the click's action and returns true, or returns false when the click had no action.
func _unit_click_acted(v: CardView) -> bool:
	return _unit_uid_click_acted(v.uid)


func _unit_uid_click_acted(uid: int) -> bool:
	if not viewer_can_act():
		return false
	var unit := g.find_unit(uid)
	if unit == null:
		return true
	var combat := g.combat_system()
	# our blocks: pick a blocker, then an arrow follows the finger to the attacker it stops
	if combat.in_blockers_window(viewer) and (targeting.is_empty() or targeting.get("kind") == "block"):
		return _block_click(unit)
	if not targeting.is_empty():
		if _pick_worn_target(unit):
			return true
		if _is_target(uid):
			_fire_target(uid)
			return true
		return _warn_unreachable(uid) # explained; the aim stays open
	# Each click adds or removes an attacker before the declaration.
	if combat.in_attacks_window(viewer) and unit.owner == viewer:
		if not g.can_attack(unit) and not combat.selected_attackers.has(unit.uid):
			show_toast("Essa criatura não pode atacar agora.")
			return true
		handle_action_result(g.toggle_attacker(viewer, unit.uid))
		return true
	if combat.in_damage_assignment_window(viewer) and unit.owner != viewer:
		return _damage_click(unit)
	return false


## Aiming an effect at an enemy unit with Salvaguarda: says why it is refused (true), the aim stays open.
func _warn_unreachable(uid: int) -> bool:
	if targeting.is_empty() or targeting["kind"] == "block" or _is_target(uid):
		return false
	var unit := g.find_unit(uid)
	if unit == null or unit.owner == viewer or not g.has_kw(unit, "salvaguarda"):
		return false
	show_toast("Salvaguarda: essa criatura não pode ser alvo.")
	return true


## card_id of the Provocação waiting for the "enter exhausted?" choice ("" if none).
func _pending_tap_card_id() -> String:
	if g.pending_tap.is_empty():
		return ""
	var unit := g.find_unit(int(g.pending_tap[0]))
	return unit.card_id if unit != null else ""

func _attackable_count() -> int:
	var total := 0
	for unit: Card in g.players[viewer]["board"]:
		if g.can_attack(unit):
			total += 1
	return total


func _combat_unit_is_pickable(unit: Card) -> bool:
	var combat := g.combat_system()
	if combat.in_attacks_window(viewer):
		return unit.owner == viewer and g.can_attack(unit) and not combat.selected_attackers.has(unit.uid)
	if combat.in_blockers_window(viewer):
		if targeting.get("kind") == "block":
			return false
		if unit.owner != viewer:
			return false
		for attacker_uid in combat.declared_attackers:
			if combat.block_candidates_for(attacker_uid, viewer).has(unit.uid):
				return true
		return false
	if combat.in_damage_assignment_window(viewer):
		return unit.owner != viewer and _damage_attacker_of(unit.uid) != 0
	return false


var _attack_badge_numbers: Dictionary = {}


## The preview mirrors the first damage exchange: Rapidez first, selection order within a wave.
## Compute it once per redraw so a large token horde doesn't make rendering quadratic.
func _refresh_attack_badge_numbers() -> void:
	_attack_badge_numbers.clear()
	if g.phase != "combat":
		return
	var combat := g.combat_system()
	var attackers := combat.declared_attackers if not combat.declared_attackers.is_empty() else combat.selected_attackers
	if attackers.is_empty():
		return
	var speeds := {}
	for side in g.players:
		for unit: Card in side["board"]:
			speeds[unit.uid] = combat.strike_step(unit)
	var waves := {}
	for uid in attackers:
		if not speeds.has(uid):
			continue
		var speed := int(speeds[uid])
		if not waves.has(speed):
			waves[speed] = []
		waves[speed].append(uid)
	var number := 1
	for speed in CombatSystem.STRIKE_STEPS:
		for uid in waves.get(speed, []):
			_attack_badge_numbers[uid] = number
			number += 1


## Attach to the face after the row has finished packing. Counter the card's tilt and
## scale so the badge stays horizontal and legible, without detaching from a lunge.
func _render_attack_order_badges() -> void:
	if _attack_badge_numbers.is_empty():
		return
	var declared := not g.combat_system().declared_attackers.is_empty()
	var placements: Array = []
	for uid in _attack_badge_numbers:
		var v: CardView = views.get(uid) as CardView
		if not _alive(v):
			continue
		var face: Rect2 = v.get_transform() * Rect2(Vector2.ZERO, v.size)
		# In both seats the face has a screen-bottom stats badge and may have a top-edge use counter.
		# Keep attack order above both, including tapped enemy cards in a packed row.
		var badge_bottom := face.position.y - 4.0
		var number := int(_attack_badge_numbers[uid])
		var caption := ("ATACA %d" if declared else "ATACANTE %d") % number
		var badge := _make_table_tag(caption, SEL, 14)
		badge.name = &"AttackOrderBadge"
		badge.z_index = 6
		v.add_child(badge)
		badge.reset_size()
		var y := badge_bottom - badge.size.y
		var rect := Rect2(Vector2(face.get_center().x - badge.size.x * 0.5, y), badge.size)
		placements.append({"view": v, "badge": badge, "rect": rect, "number": number})
	for entry: Dictionary in placements:
		var v: CardView = entry["view"]
		var badge: PanelContainer = entry["badge"]
		var rect: Rect2 = entry["rect"]
		# Dense token formations keep the same readable font, but display just the order.
		for other: Dictionary in placements:
			if other["badge"] != badge and rect.grow(3.0).intersects(other["rect"]):
				var label := badge.get_child(0) as Label
				label.text = "#%d" % entry["number"]
				badge.reset_size()
				rect.position.x += (rect.size.x - badge.size.x) * 0.5
				break
		badge.rotation = -v.rotation
		badge.scale = Vector2.ONE / v.scale
		badge.position = v.get_transform().affine_inverse() * rect.position.round()


func _combat_tags(v: CardView, unit: Card) -> void:
	if g.phase != "combat":
		return
	var combat := g.combat_system()
	if combat.blocker_assignments.has(unit.uid):
		var label := "BLOQUEIA"
		if combat.in_blockers_window(viewer) and unit.owner == viewer:
			var blocked: Array = combat.blocker_assignments[unit.uid]
			var order: Array = combat.block_assignments.get(blocked[0], []) if blocked.size() == 1 else []
			if order.size() > 1:
				label = "BLOQUEIA %d" % (order.find(unit.uid) + 1)
		_tag(v, label, OK)
	# Intimidação: how much ATK its blockers add up to so far, against the total it demands
	if g.window == "blockers" and combat.declared_attackers.has(unit.uid) and g.has_kw(unit, "intimidacao") \
			and not (combat.block_assignments.get(unit.uid, []) as Array).is_empty() \
			and not combat.provocation_attackers.has(unit.uid):
		var short := combat.intimidation_shortfall(unit, combat.block_assignments.get(unit.uid, [])) > 0
		_tag(
			v,
			"INTIM • 1 COM 4 OU MAIS DE ATQ" if combat.individual_blocker_minimum(unit) > 0 else \
				"INTIM %d/%d" % [combat.block_atk_total(unit.uid), CombatSystem.INTIMIDATE_ATK_TOTAL],
			TARGET if short else OK,
		)
	if g.window == "damage_assignment":
		var attacker_uid := _damage_attacker_of(unit.uid)
		if attacker_uid != 0:
			_tag(v, "DANO %d" % int(combat.damage_assignments[attacker_uid][unit.uid]), TARGET)


func _block_click(unit: Card) -> bool:
	var combat := g.combat_system()
	if targeting.get("kind") == "block" and _is_target(unit.uid):
		_fire_target(unit.uid)
		return true
	if unit.owner == viewer:
		if targeting.get("kind") == "block" and int(targeting["uid"]) == unit.uid:
			_cancel_targeting() # a second click on the same blocker gives up
			return true
		var assigned: Array = combat.blocker_assignments.get(unit.uid, [])
		var can_take_more := false
		for attacker_uid in combat.declared_attackers:
			if combat.block_candidates_for(attacker_uid, viewer).has(unit.uid):
				can_take_more = true
				break
		if not can_take_more:
			if assigned.is_empty():
				return false # not a blocker: the card opens instead
			for attacker_uid in assigned.duplicate():
				handle_action_result(g.unassign_blocker(viewer, unit.uid, int(attacker_uid)))
			return true
		targeting = { "kind": "block", "uid": unit.uid, "spec": "block" }
		var blocker_view: Variant = views.get(unit.uid)
		if blocker_view is Control and is_instance_valid(blocker_view):
			begin_aim(visual_rect_of(blocker_view as Control).get_center())
		elif unit.is_token():
			var horde: Control = _token_horde_views[unit.owner]
			begin_aim(visual_rect_of(horde).get_center() if _token_horde_cards[unit.owner].has(unit) and is_instance_valid(horde) else _token_shelf_center(unit.owner, unit.uid))
		render_table()
		return true
	# a unit of theirs
	if not combat.declared_attackers.has(unit.uid):
		return false
	var blockers: Array = combat.block_assignments.get(unit.uid, [])
	if not blockers.is_empty():
		for blocker_uid in blockers.duplicate():
			handle_action_result(g.unassign_blocker(viewer, int(blocker_uid), unit.uid))
		return true
	if targeting.get("kind") == "block":
		show_toast("Essa criatura não pode bloquear esse atacante.")
		return true
	return false


func _damage_attacker_of(blocker_uid: int) -> int:
	var combat := g.combat_system()
	for attacker_uid in combat.damage_assignments:
		var split: Dictionary = combat.damage_assignments[attacker_uid]
		if not split.has(blocker_uid):
			continue
		if combat.damage_split_has_choice(int(attacker_uid)):
			return int(attacker_uid)
	return 0


func _toggle_damage_touch_mode() -> void:
	_subtract_combat_damage = not _subtract_combat_damage
	render_table()


func _damage_click(unit: Card) -> bool:
	var attacker_uid := _damage_attacker_of(unit.uid)
	if attacker_uid == 0:
		return false
	var combat := g.combat_system()
	var attacker := g.find_unit(attacker_uid)
	var split: Dictionary = combat.damage_assignments[attacker_uid]
	var order: Array = combat.blocker_order_for(attacker_uid)
	var total := 0
	for amount in split.values():
		total += int(amount)
	var power: int = g.strike_power_of(attacker)
	if Input.is_key_pressed(KEY_SHIFT) or (CardView.touch_ui() and _subtract_combat_damage):
		if int(split.get(unit.uid, 0)) <= 0:
			return true
		handle_action_result(g.adjust_damage_assignment(viewer, attacker_uid, unit.uid, -1))
		if not combat.attack_tramples(attacker):
			for other_uid in order:
				if int(other_uid) != unit.uid and split.has(int(other_uid)):
					handle_action_result(g.adjust_damage_assignment(viewer, attacker_uid, int(other_uid), 1))
					break
		return true
	if total >= power:
		var donor := 0
		for index in range(order.size() - 1, -1, -1):
			var other_uid := int(order[index])
			if other_uid != unit.uid and int(split.get(other_uid, 0)) > 0:
				donor = other_uid
				break
		if donor == 0:
			return true
		handle_action_result(g.adjust_damage_assignment(viewer, attacker_uid, donor, -1))
	handle_action_result(g.adjust_damage_assignment(viewer, attacker_uid, unit.uid, 1))
	return true


func _place_combat_units() -> void:
	# Token combat uses separate, facing formations. Arrows connect the individual cards without
	# piling up blockers on the opponent's row; the ordinary replay owns all lunges.
	if g == null or g.phase != "combat" or g.combat_system().damage_dealt or _token_formation_active:
		return
	var combat := g.combat_system()
	var original_positions := {}
	for p in 2:
		for unit: Card in g.players[p]["board"]:
			var unit_view: Control = views.get(unit.uid)
			if is_instance_valid(unit_view):
				original_positions[unit.uid] = unit_view.position
	var attackers: Array = combat.declared_attackers if not combat.declared_attackers.is_empty() else combat.selected_attackers
	for uid in attackers:
		var view = views.get(int(uid))
		var unit = g.find_unit(int(uid))
		if view is CardView and is_instance_valid(view) and unit != null and not _token_multiline[unit.owner]:
			view.position.y += -26.0 if unit.owner == viewer else 26.0
	var placed_blockers := {}
	for attacker_uid in combat.block_assignments:
		var attacker = views.get(int(attacker_uid))
		if not attacker is CardView or not is_instance_valid(attacker):
			continue
		var ar := visual_rect_of(attacker)
		var blockers: Array = combat.block_assignments[attacker_uid]
		for index in blockers.size():
			if placed_blockers.has(int(blockers[index])):
				continue
			var blocker = views.get(int(blockers[index]))
			var blocking_unit := g.find_unit(int(blockers[index]))
			if blocking_unit != null and _token_multiline[blocking_unit.owner]:
				continue
			if not blocker is CardView or not is_instance_valid(blocker):
				continue
			var br := visual_rect_of(blocker)
			var x := ar.get_center().x + (index - (blockers.size() - 1) / 2.0) * br.size.x * 0.7 - br.get_center().x
			var y := minf(0.0, ar.end.y + 12.0 - br.position.y) if br.get_center().y > ar.get_center().y else maxf(0.0, ar.position.y - 12.0 - br.end.y)
			var local_shift: Vector2 = layer.get_global_transform().affine_inverse().basis_xform(Vector2(x, y))
			blocker.position += local_shift
			blocker.move_to_front()
			placed_blockers[int(blockers[index])] = true
	# Blocking can move a card into another card's space. Reserve each actual rotated width,
	# including tapped attackers that are still in the row, and shrink the row only if needed.
	for p in 2:
		if not _token_multiline[p]:
			_pack_combat_row(p)
		for unit: Card in g.players[p]["board"]:
			var unit_view: Control = views.get(unit.uid)
			if not is_instance_valid(unit_view) or not original_positions.has(unit.uid):
				continue
			var shift: Vector2 = unit_view.position - original_positions[unit.uid]
			var badge: Control = views.get("eqbadge%d" % unit.uid)
			if is_instance_valid(badge):
				badge.position += shift
			for index in mini(2, unit.equipped_cards.size()):
				var preview: Control = views.get("eqpreview%d_%d" % [unit.uid, index])
				if is_instance_valid(preview):
					preview.position += shift



## Highlight the defender that will actually intercept while the attacker chooses.
func _render_provocation_warning() -> void:
	if g.active != viewer or g.phase != "combat" or g.window != "attacks":
		return
	var protector := g.combat_system().oldest_ready_provocation(g.opponent(viewer))
	if protector == null:
		return
	var card_view: Control = views.get(protector.uid)
	if not is_instance_valid(card_view):
		return
	var warning: Control = _kept_piece("provocation_warning", [])
	if warning == null:
		warning = ProvocationWarningScript.new()
		table_keeper.keep(layer, "provocation_warning", warning, [])
	warning.configure(card_view, card_name(protector.card_id), true)


func _pack_combat_row(p: int) -> void:
	var entries: Array = []
	for card: Card in g.players[p]["board"]:
		var view: Control = views.get(card.uid)
		if not is_instance_valid(view):
			continue
		var rect: Rect2 = view.get_transform() * Rect2(Vector2.ZERO, view.size)
		entries.append({ "view": view, "center": rect.get_center().x, "width": rect.size.x })
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["center"] < b["center"])
	var widths: Array = []
	var desired: Array = []
	for entry: Dictionary in entries:
		widths.append(entry["width"])
		desired.append(entry["center"])
	var result: Dictionary = CombatRowLayoutScript.arrange(widths, desired, TableView.ENEMY_LANE.position.x + 8.0, TableView.ENEMY_LANE.position.x + _board_available_width(p) - 8.0, 8.0)
	for i in entries.size():
		var view: Control = entries[i]["view"]
		view.scale *= float(result["scale"])
		var rect: Rect2 = view.get_transform() * Rect2(Vector2.ZERO, view.size)
		view.position.x += float(result["centers"][i]) - rect.get_center().x


func _sync_combat_arrows() -> void:
	var attackers: Array = []
	if g != null and g.phase == "combat" and not g.combat_system().damage_dealt:
		var combat := g.combat_system()
		attackers = combat.declared_attackers if not combat.declared_attackers.is_empty() else combat.selected_attackers
	if attackers.is_empty() and combat_arrows.is_empty():
		return
	var crowded := _token_formation_active and attackers.size() > 6
	var hover_uid := _card_uid_at(get_global_mouse_position()) if crowded and not CardView.touch_ui() else 0
	var focus := hover_uid if hover_uid > 0 else int(targeting.get("uid", _token_focus_uid))
	var inv := fx.get_global_transform().affine_inverse()
	var used := 0
	for uid in attackers:
		var view = views.get(int(uid))
		if not view is Control or not is_instance_valid(view):
			continue
		var unit = g.find_unit(int(uid))
		if unit == null:
			continue
		if used >= combat_arrows.size():
			combat_arrows.append(AttackArrowScript.new())
			fx.add_child(combat_arrows[used])
		var arrow = combat_arrows[used]
		used += 1
		var rect := visual_rect_of(view)
		var forward := -1.0 if unit.owner == viewer else 1.0
		var start := Vector2(rect.get_center().x, (rect.position.y if forward < 0 else rect.end.y) + forward * 3.0)
		var blockers: Array = g.combat_system().block_assignments.get(int(uid), [])
		var target = views.get(int(blockers[0])) if not blockers.is_empty() else null
		var finish: Vector2
		if target is Control and is_instance_valid(target):
			var br := visual_rect_of(target)
			finish = Vector2(br.get_center().x, (br.end.y if forward < 0 else br.position.y) - forward * 4.0)
			if absf(finish.y - start.y) < 16.0:
				finish.y = start.y + forward * 16.0
			arrow.blocked = true
		else:
			var player_view = views.get(GameState.LEADER_UID[g.opponent(unit.owner)])
			var px := visual_rect_of(player_view).get_center().x if player_view is Control and is_instance_valid(player_view) else start.x + 1.0
			var lean := clampf((px - start.x) * 0.4, -26.0, 26.0)
			if absf(lean) < 12.0:
				lean = 12.0 if lean >= 0.0 else -12.0
			finish = start + Vector2(lean, forward * 46.0)
			arrow.blocked = false
		var featured := focus > 0 and (int(uid) == focus or blockers.has(focus))
		arrow.modulate.a = 1.0 if not crowded or featured else 0.30
		arrow.color = SEL
		arrow.visible = true
		arrow.set_process(true)
		arrow.move_to_front()
		arrow.aim(inv * start, inv * finish)
		# The familiar primary arrow stays; show the other real block connections in the token formation.
		if _token_formation_active and blockers.size() > 1 and attackers.size() <= 24:
			for wing in range(1, blockers.size()):
				var second: Control = views.get(int(blockers[wing]))
				if not is_instance_valid(second):
					continue
				if used >= combat_arrows.size():
					combat_arrows.append(AttackArrowScript.new())
					fx.add_child(combat_arrows[used])
				var branch := combat_arrows[used] as AttackArrow
				used += 1
				var br := visual_rect_of(second)
				var next_finish := Vector2(br.get_center().x, (br.end.y if forward < 0 else br.position.y) - forward * 4.0)
				branch.blocked = true
				branch.modulate.a = 1.0 if not crowded or (focus > 0 and focus in [int(uid), int(blockers[wing])]) else 0.30
				branch.color = Color(SEL, 0.72)
				branch.visible = true
				branch.set_process(true)
				branch.move_to_front()
				branch.aim(inv * start, inv * next_finish)
	for index in range(used, combat_arrows.size()):
		if is_instance_valid(combat_arrows[index]):
			combat_arrows[index].visible = false
			combat_arrows[index].set_process(false)


func _trigger_pill_text(trigger_as: String) -> String:
	var names := { "on_death": "AO MORRER", "on_attack": "AO ATACAR", "on_enter": "AO ENTRAR", "on_cast": "AO CONJURAR" }
	var catalog_label := String(CardDB.data()["triggers"].get(trigger_as, {}).get("name", "GATILHO"))
	return String(names.get(trigger_as, catalog_label.to_upper()))


# ---------------------------------------------------------------- log

var _toast_node: Label
var _toast_tw: Tween


## Short transient message (refused actions) instead of log spam.
func show_toast(t: String) -> void:
	if _toast_node and is_instance_valid(_toast_node):
		_toast_node.queue_free()
	if _toast_tw:
		_toast_tw.kill()
	var l := make_label(t, 24, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "bold", 4)
	l.add_theme_stylebox_override("normal", UITheme.box(Color(0.03, 0.03, 0.05, 0.92), 20, Color(UITheme.GOLD, 0.8), 2, 10))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(l)
	l.reset_size()
	l.position = Vector2(lane_cx - l.size.x / 2.0, 400)
	_toast_node = l
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.1)
	_toast_tw.tween_property(l, "modulate:a", 0.0, 0.4)
	_toast_tw.tween_callback(l.queue_free)


func _log(t: String) -> void:
	chronicle_log.add_line(t)


func player_name(p: int) -> String:
	if online:
		return "Você" if p == viewer else "Oponente"
	return "IA" if is_ai(p) else "J%d" % (p + 1)


func card_name(id: String) -> String:
	return CardDB.card(id)["name"]

# ---------------------------------------------------------------- widgets


func make_label(t: String, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, kind := "", outline := 0) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	if kind != "":
		l.add_theme_font_override("font", UITheme.font(kind))
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func make_button(t: String, cb: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = t
	if primary:
		b.theme_type_variation = "PrimaryButton"
	b.pressed.connect(Sfx.play.bind("ui_click"))
	b.pressed.connect(cb)
	return b


## A small round-corner button with a speaker drawn on it (no font needed): sound waves when the sound
## effects are on, a cross when they are off. Pressing it flips the setting (saved by Sfx).
func _sound_icon_button(button_size: float) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(button_size, button_size)
	button.size = Vector2(button_size, button_size)
	button.tooltip_text = "Liga/desliga os efeitos sonoros."
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(button_size / 2.0, button_size / 2.0)
	var draw_speaker := func():
		var sound_on := Sfx.is_enabled()
		var color: Color = (UITheme.UCLA35_BUTTON_ICE if ucla35_frontend else UITheme.GOLD_LIGHT) if sound_on else Color(UITheme.TEXT, 0.5)
		icon.draw_colored_polygon(
			PackedVector2Array([Vector2(-10, -4), Vector2(-5, -4), Vector2(1, -9), Vector2(1, 9), Vector2(-5, 4), Vector2(-10, 4)]),
			color,
		)
		if sound_on:
			icon.draw_arc(Vector2(1, 0), 6.0, -0.8, 0.8, 8, color, 2.0)
			icon.draw_arc(Vector2(1, 0), 11.0, -0.8, 0.8, 10, color, 2.0)
		else:
			icon.draw_line(Vector2(6, -5), Vector2(14, 5), UITheme.HP, 2.0)
			icon.draw_line(Vector2(6, 5), Vector2(14, -5), UITheme.HP, 2.0)
	icon.draw.connect(draw_speaker)
	button.add_child(icon)
	button.pressed.connect(
		func():
			Sfx.set_enabled(not Sfx.is_enabled())
			Sfx.play("ui_toggle") # heard only when it was just turned on
			icon.queue_redraw(),
	)
	return button


## A volume slider with a "VOLUME DOS EFEITOS 70%" title (menu): the sound effects, or the music when
## `for_music` is true (each has its own volume). Moving it changes the volume live and saves it;
## letting go plays a click so the new level can be heard right away.
func make_volume_slider(control_size: Vector2, for_music := false) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = control_size
	holder.size = control_size
	var title_label := make_label("", 15, UITheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, "bold")
	title_label.position = Vector2(4, 0)
	title_label.size = Vector2(control_size.x, 22)
	holder.add_child(title_label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = roundf((Music.get_volume() if for_music else Sfx.get_volume()) * 100.0)
	slider.position = Vector2(0, 24)
	slider.size = Vector2(control_size.x, control_size.y - 24.0)
	holder.add_child(slider)
	var title_text := "VOLUME DA MÚSICA  %d%%" if for_music else "VOLUME DOS EFEITOS  %d%%"
	var refresh_title := func(percent: float):
		title_label.text = title_text % int(percent)
	refresh_title.call(slider.value)
	slider.value_changed.connect(
		func(percent: float):
			if for_music:
				Music.set_volume(percent / 100.0)
			else:
				Sfx.set_volume(percent / 100.0)
			refresh_title.call(percent),
	)
	slider.drag_ended.connect(
		func(_value_changed: bool):
			Sfx.play("ui_click"),
	)
	return holder


## An on/off button shown as a sliding switch instead of the words "LIGADO"/"desligado":
## Light track with the knob on the right when on, dark track with the knob on the left when off.
func make_toggle_button(title: String, is_on: bool, on_press: Callable) -> Button:
	var button := Button.new()
	button.pressed.connect(Sfx.play.bind("ui_toggle"))
	button.pressed.connect(on_press)
	var title_label := make_label(title, 17, UITheme.TEXT if is_on else UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "bold")
	title_label.position = Vector2(16, 0)
	title_label.size = Vector2(150, 48)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(title_label)
	var switch_size := Vector2(52, 26)
	var switch_area := Control.new()
	switch_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# anchored to the right edge and vertical middle of the button, so it stays put whatever size the button gets
	switch_area.anchor_left = 1.0
	switch_area.anchor_right = 1.0
	switch_area.anchor_top = 0.5
	switch_area.anchor_bottom = 0.5
	switch_area.offset_left = -switch_size.x - 16.0
	switch_area.offset_right = -16.0
	switch_area.offset_top = -switch_size.y / 2.0
	switch_area.offset_bottom = switch_size.y / 2.0
	# the title fills the button's height so it is centred vertically
	title_label.anchor_bottom = 1.0
	title_label.offset_bottom = 0.0
	switch_area.draw.connect(
		func():
			var track := UITheme.box(
				(Color(UITheme.UCLA35_BUTTON_ICE, 0.95) if ucla35_frontend else Color(UITheme.GOLD, 0.95)) if is_on else Color("#172238") if ucla35_frontend else Color(0.1, 0.09, 0.14, 0.95),
				13,
				(Color("#dcf1ff") if ucla35_frontend else UITheme.GOLD_LIGHT) if is_on else Color("#526a86") if ucla35_frontend else Color(UITheme.TEXT, 0.35),
				2,
			)
			switch_area.draw_style_box(track, Rect2(Vector2.ZERO, switch_size))
			var knob_radius := switch_size.y / 2.0 - 5.0
			var knob_x := switch_size.x - switch_size.y / 2.0 if is_on else switch_size.y / 2.0
			switch_area.draw_circle(
				Vector2(knob_x, switch_size.y / 2.0),
				knob_radius,
				(UITheme.UCLA35_BUTTON_INK if ucla35_frontend else UITheme.INK) if is_on else Color(UITheme.TEXT, 0.55),
			),
	)
	button.add_child(switch_area)
	return button


## "BLOQUEAR (N)": tap to pick the blocker among the highlighted units, tap again to give up.
## Greyed out when no block is possible; the hint above says why.
## Why the viewer cannot block the declared attack right now ("" when they can).
## The "pass action" buttons (PASSAR, ENCERRAR TURNO, IR PARA O COMBATE...). Pressing one greys out
## all of them at once, so the press clearly counted and can't be sent twice; if an animation is still
## playing, the action waits for it and runs by itself as soon as the table settles.
func _action_button(text: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	var caption_width := UITheme.font("bold").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	if caption_width > COL_W - 18.0:
		button.add_theme_font_size_override("font_size", clampi(floori(20.0 * (COL_W - 18.0) / caption_width), 13, 20))
		button.clip_text = true
	if primary:
		button.theme_type_variation = "PrimaryButton"
	button.add_to_group("action_buttons")
	button.pressed.connect(Sfx.play.bind("ui_click"))
	button.pressed.connect(
		func():
			for action_button: Button in get_tree().get_nodes_in_group("action_buttons"):
				action_button.disabled = true
			run_or_queue_input(action),
	)
	return button


## Crops a tall portrait to a wide window, anchored near the top so the face stays in frame
## (a centered crop shows the torso instead).
func crop_portrait_to_top(tex: Texture2D, window: Vector2, focus := 0.06) -> Texture2D:
	if tex == null:
		return null
	var ts := tex.get_size()
	var ch := minf(ts.y, ts.x * window.y / window.x)
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, (ts.y - ch) * focus, ts.x, ch)
	return at
