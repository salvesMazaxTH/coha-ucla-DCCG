extends Control
## The new client's real stage. Match controllers supply state through set_life / set_card_at.
## Location and column indices remain stable; coordinates affect presentation only.
signal slot_inspected(side: int, location: int, column: int)
signal hand_card_inspected(card_id: String, hand_index: int)
const LocalHandView := preload("res://scripts/ucla35/hand_view.gd")
const StandardCardOverlay := preload("res://scripts/ui/card_overlay.gd")
signal combat_lunge_started(source: Vector3i, target: Variant)
signal combat_column_focus_changed(location: int, column: int, focused: bool)
signal combat_finished(winner: int)
signal checkpoint_field_compared(field: int)
signal checkpoint_presentation_finished
signal response_offered(side: int, occupied_stack: bool)
signal stack_item_resolved(item: Dictionary)
signal leave_after_result
const Priority := preload("res://scripts/ucla35/combat_priority.gd")
const PositionalCombat := preload("res://scripts/ucla35/positional_combat.gd")
const Dominance := preload("res://scripts/ucla35/dominance_rules.gd")
const FieldRotation := preload("res://scripts/ucla35/battlefield_rotation.gd")
const FieldModifiers := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const FieldLocationView := preload("res://scripts/ucla35/battlefield_location_view.gd")
const OptionalEffectPrompt35 := preload("res://scripts/ui/optional_effect_prompt.gd")
const IllustratedChoicePrompt35 := preload("res://scripts/ui/illustrated_choice_prompt.gd")
const FieldPowerTracker := preload("res://scripts/ucla35/battlefield_power_tracker.gd")
const CheckpointNotice := preload("res://scripts/ucla35/checkpoint_notice.gd")
const StarScoreboard := preload("res://scripts/ucla35/star_scoreboard.gd")
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const Furniture := preload("res://scripts/ucla35/visual/location_furniture.gd")
const BoardCard := preload("res://scripts/ucla35/board_card_view.gd")
const Marble := preload("res://scripts/ucla35/visual/table.gdshader")
const PlayerHud := preload("res://scripts/ucla35/visual/player_hud.gd")
const AVATAR_CENTER_X := 720.0
const AVATAR_TOP_Y := [920.0, 6.0]
const AVATAR_SCALE := 0.82
const STAGE_SIZE := Vector2(1440, 1130)
# Match the lower action row in UCLA 1 table_overlays.gd (820 + BOT).
const INSPECT_ACTION_Y := 954.0
const HAND_PLAY_AREA := Rect2(22, 145, 1396, 805)
const LOCATIONS := ["ESQUERDA", "DIREITA", "CENTRO"]
const ORIGINS := [Vector2(22, 307), Vector2(888, 307), Vector2(562, 307)]
const FIELD_WIDTHS := [530.0, 530.0, 316.0]
const COLUMNS := 5
const TIGER := "tigre_do_capim_alto"
const FLOOD := "julgamento_da_era_afogada"
const FLOOD_MAX_RETREATED := 2
const DROWN := "afogar"
const PICADA := "picada_surpresa"
const PONTO := "ponto_final_sem_virgula"
const GLACIAL_BLOCK := "bloco_glacial"
const SummonBurst := preload("res://scripts/ui/summon_burst.gd")
const SHROUD := "pacto_de_mortalha"
const OFFERING := "oferenda_ao_vazio"
const GEADA := "geada_relampago"
const INVESTIDA := "investida_da_manada"
const LAST_TOLL := "ultima_badalada"
const ROOTS := "raizes_profundas"
var _units_only := [false, false]
var _last_toll_active := false
const DAMAGING_SPELLS := ["bola_de_fogo", "sentenca_do_badalo", "lanca_das_mares", GEADA]
const VETO := "veto_do_limiar"
const NERAQA := "negacao_de_neraqa"
const PIRA := "pira_mundo"
const CONTRACORRENTE := "contracorrente"
const STACK_COUNTERS := [NERAQA, OFFERING, CONTRACORRENTE]
const TARGETED_SPELLS := DAMAGING_SPELLS + [DROWN, PICADA, PONTO]

const OpeningMatch := preload("res://scripts/ucla35/opening_match.gd")
const MomentumOrb := preload("res://scripts/ui/mana_orb.gd")
const STARTING_LIFE := OpeningMatch.STARTING_LIFE
const STARTING_MOMENTUM := 1
const BATTERY_CAP := 2
const PILE_CARD_SCALE := 0.64
const PILE_ORIGINS := [Vector2(65, 801), Vector2(65, 92)]
const PILE_SPACING := 103.0
const MOMENTUM_PILE_OFFSET := Vector2(92, 24)
const MomentumHud := preload("res://scripts/ui/mana_orb_hud.gd")
const MOMENTUM_ICON_SIZE := 24.0
const OpponentHand := preload("res://scripts/ucla35/opponent_hand_view.gd")

var _canvas: Control
var _table_background: TextureRect
var _field_arenas: Array[Control] = []
var _reserve_panels: Array[Panel] = []
var _reserve_labels: Array[Label] = []
var _table_touch_id := -1
var _table_touch_serial := 0
var _table_touch_slot := Vector3i(-1, -1, -1)
var _table_touch_origin := Vector2.ZERO
var _table_touch_consumed := false
var _board_pointer_slot := Vector3i(-1,-1,-1)
var _board_pointer_origin := Vector2.ZERO
var _board_move_ghost: Control
var _landscape_extra := 0.0
const MatchSettings := preload("res://scripts/ucla35/match_settings.gd")
var _settings_gear: Button
var _match_settings: MatchSettings
var _return_from_settings: Callable
var _toggle_settings_fullscreen: Callable
var _momentum_titles: Array[Label] = []
var _slots: Dictionary = {}
var _life: Array[Control] = [] # no avatars in the dominance experiment
var _stars := [0, 0]
var _tiebreak_power: Array = []
var _star_block_through_round := [0, 0]
var _checkpoint_label: Label
var _checkpoint_presenting := false
var _checkpoint_replay: Dictionary = {}
var _last_checkpoint_replayed := 0
var _star_board: Control
var _field_totals: Array = []
var _field_power_trackers: Array[Control] = []
var _sweeping_field_casualties := false
var _field_location_views: Array[Control] = []
var _field_rotation := FieldRotation.new()
var _summon_rng := RandomNumberGenerator.new()
var _field_retreat_spent := [false, false]
var _retreated_this_turn := [0, 0]
var _field_damage_spent := [false, false]
var _first_arrival_spent := [[false, false], [false, false]]
var _full_lane_was := [[false, false], [false, false]]
var _full_lane_claimed := [false, false]
var _skipped_star_rounds: Array[int] = []
var _tiger_grove_fired := false
var _field_followups: Array[Dictionary] = []
var _draining_field_followups := false
var _move_source := Vector3i(-1, -1, -1)
var _play_prompt := ""
var _pira_mode := -1
var _pira_picker: Control
var _pira_key: Array = []
var _marta_activation_serial := 0
const NAELTHOS_RENEWAL := "naelthos_renewal"
var _naelthos_activation_serial := 0
const MARTA_POWER := "marta_sacrifice_power"
const ESTHER_READY := "esther_sacrifice_ready"
const FULGUR_EXECUTION := "fulgur_execution"
var _fulgur_serial := 0
var _esther_activation_serial := 0
var _survival_wards := [false, false]
# Only bonuses explicitly marked as carried survive a return to hand/deck.
var _carried_move_power: Array[Dictionary] = [{}, {}]
var _played_card_this_turn := [false, false]
var _momentum_rows: Array[HBoxContainer] = []
var _momentum_counts: Array[Label] = []
var _battery_meters: Array[MomentumHud.BatteryMeter] = []
var _deck_piles: Array[LeaderView.DeckPile] = []
const GraveyardBrowser := preload("res://scripts/ucla35/graveyard_browser.gd")
var _grave_browser: GraveyardBrowser
var _grave_browser_seat := -1
var _graveyard_piles: Array[GraveyardPile] = []
var _graveyards: Array = [[], []]
# Indices distinguish destroyed units from identical cards milled/discarded/countered.
var _destroyed_grave_entries: Array = [{}, {}]
var _destroyed_printed_power := 0
var _allies_destroyed := [0, 0]
var _banked_momentum_turns := [0, 0]
var _pending_rebirth: Array = [[], []]
var _pending_field_revivals: Array = [[], []]
var _rebirth_used: Array = [{}, {}]
var _opponent_hand: Control
var _opening := OpeningMatch.new()
var _hand_view: Control
var _card_overlay: ColorRect
var _game_over_overlay: ColorRect
var _aim_arrow: AimArrow
var _demo_hand_button: Button
var _combat_board: Dictionary = {}
var _combat_life: Array = [STARTING_LIFE, STARTING_LIFE]
var _winner := -1
var _combat_busy := false
var _combat_column_focus: Panel
var _combat_column_fx: Array[Tween] = []
var _combat_button: Button
var _concede_button: Button
var _concede_dialog: ConfirmationDialog
var _priority := Priority.new()
var _response_provider: Callable
var _pumping_priority := false
var _local_play := false
var _hotseat := false
const OnlineWire := preload("res://scripts/ucla35/online_wire.gd")
var _online_authority := false
var _online_sender: Callable
var _online_rev := -1
var _online_awaiting := false
var _online_link := false
var _online_public_fx: Array[Dictionary] = []

func _submit_online(action: String, fields := {}) -> bool:
	if not _online_link or _online_awaiting or _checkpoint_presenting:
		return false
	var m: Dictionary = fields.duplicate()
	m.merge({"t":"act35","a":action,"rev":_online_rev})
	_online_awaiting = true
	_online_sender.call(m)
	_refresh_local()
	return true

func set_online_link(up: bool) -> void:
	_online_link = up
	_online_awaiting = false
	_refresh_local()

func set_online_snapshot(state: Dictionary) -> void:
	var old_board := _combat_board
	var new_board := {}
	for pos: Vector3i in state.board:
		var unit: Dictionary = state.board[pos]
		new_board[pos] = {"definition":CardDB.card(String(unit.id)), "power":int(unit.power),"damage":int(unit.damage),"live":unit.live}
	var first_snapshot := _online_rev < 0
	var fresh_revision := int(state.rev) > _online_rev
	var old_stars := _stars
	var checkpoint: Dictionary = state.get("checkpoint_replay", {})
	var replay_turn := int(checkpoint.get("turn", 0))
	var play_checkpoint := replay_turn > _last_checkpoint_replayed and fresh_revision and not first_snapshot and not _checkpoint_presenting and DisplayServer.get_name() != "headless"
	_last_checkpoint_replayed = maxi(_last_checkpoint_replayed, replay_turn)
	if play_checkpoint:
		_checkpoint_presenting = true
	var old_turn: int = _opening._turn
	_online_rev = int(state.rev)
	_online_awaiting = false
	_opening._players.clear()
	for p: Dictionary in state.players:
		var hidden_deck: Array = []
		hidden_deck.resize(int(p.deck_count))
		_opening._players.append({"deck":hidden_deck,"hand":p.hand,"life":STARTING_LIFE})
	_match_format = String(state.get("match_format", "standard"))
	_opening._format = _match_format
	_opening._mulligan_done.assign(state.get("mulligan_done",[true,true]))
	_formation_discard_seat = int(state.get("formation_discard",-1))
	_formation_turn = int(state.get("formation_turn",-1))
	_formation_stars._pending = state.get("occupation",[[],[]])
	_field_damage_spent = state.get("field_damage_spent",[false,false])
	_field_retreat_spent = state.get("field_retreat_spent",[false,false])
	_survival_wards.assign(state.get("survival_wards",[false,false]))
	_destroyed_grave_entries = state.get("destroyed_grave_entries",[{},{}])
	_hand_view.formation_hand = _is_formation()
	_opponent_hand.formation_hand = _is_formation()
	_star_board.set_goal(5 if _is_formation() else 3)
	_clear_formation_selection()
	if _is_formation():
		_prepare_formation_opening()
	_opening._turn = int(state.turn)
	_opening._active = int(state.active)
	_opening._first = int(state.first)
	_priority.active = int(state.active)
	_priority.holder = int(state.holder)
	_priority.stack.assign(state.stack)
	_priority.combat_requested = bool(state.pre_end)
	_priority.combat_running = bool(state.settling)
	_pending_enter_target = state.pending
	_duel_turn = int(state.get("duel_turn", -1))
	_duel_mode = false
	_winner = int(state.winner)
	_stars = state.stars
	_tiebreak_power = state.get("tiebreak_power", [])
	_allies_destroyed = state.get("allies_destroyed", [0, 0])
	_banked_momentum_turns = state.get("banked_momentum_turns", [0, 0])
	_units_only = state.get("units_only", [false, false])
	_filled = state.filled
	_battery = state.get("battery", [0, 0])
	_max_orbs = state.max_orbs
	_temp_orbs = state.temp
	_last_toll_active = bool(state.get("last_toll", false))
	_field_rotation.active_effects.assign(state.effects)
	for zone in Dominance.FRONT_COUNT:
		_update_field_location(zone)
	_skipped_star_rounds.assign(state.skipped)
	_star_block_through_round = state.star_blocks
	_graveyards = state.grave
	_serene_ward.assign(state.serene)
	_retreated_this_turn = state.retreated
	_entry_veto.assign(state.veto)
	_next_unit_deploy_turn.assign(state.next_deploy)
	_standard_deploy_turn.assign(state.get("standard_deploy_turn", [-1, -1]))
	_incursion_deploy.assign(state.incursion)
	_carried_move_power.assign(state.carried)
	_selection = -1
	_pira_mode = -1
	_move_source = Vector3i(-1,-1,-1)
	_clear_drag_ghost()
	close_card_overlay()
	var flights := []
	var spent := {}
	if not first_snapshot and DisplayServer.get_name() != "headless":
		for pos: Vector3i in new_board:
			var id := _catalog_id(new_board[pos].definition)
			if old_board.has(pos) and _catalog_id(old_board[pos].definition) == id:
				continue
			var from := Vector3i(-1,-1,-1)
			for prior: Vector3i in old_board:
				if prior.x == pos.x and not spent.has(prior) and (not new_board.has(prior) or _catalog_id(new_board[prior].definition) != id) and _catalog_id(old_board[prior].definition) == id:
					from = prior
					spent[prior] = true
					break
			var origin := _stage_pose(_slots[from]) if from.x >= 0 else _hand_origin(pos.x,-1)
			flights.append([pos,id,origin])
		for prior: Vector3i in old_board:
			if not spent.has(prior) and (not new_board.has(prior) or _catalog_id(old_board[prior].definition) != _catalog_id(new_board[prior].definition)):
				var cross_wait := 0.0
				if fresh_revision and state.get("spell_fx", []).any(func(fx): return fx.get("trigger") == "david_execution" and prior in fx.get("targets", [])):
					cross_wait = 0.33
				if fresh_revision and state.get("spell_fx", []).any(func(fx): return fx.get("trigger") == "battlefield_duel" and (prior == fx.get("source") or prior == fx.get("targets", []).back())):
					cross_wait = 1.10
				_animate_card_death(prior,old_board[prior],cross_wait)
	_combat_board = new_board
	for seat in 2:
		_refresh_graveyard(seat)
	_show_opening(_opening.snapshot())
	_render_combat_snapshot(_combat_board,[])
	var scorer := -1
	for seat in 2:
		if int(_stars[seat]) > int(old_stars[seat]) and not first_snapshot:
			scorer = seat
	_update_dominance_hud(scorer)
	if play_checkpoint:
		_present_online_checkpoint(checkpoint)
	elif not _checkpoint_presenting and not first_snapshot and old_turn != _opening._turn:
		_present_checkpoint_notice(_opening._turn)
	for flight in flights:
		_play_ucla1_entry(flight[1],new_board[flight[0]].definition,flight[2],_slots[flight[0]])
	if fresh_revision and not first_snapshot and DisplayServer.get_name() != "headless":
		for visual: Dictionary in state.get("spell_fx",[]):
			if visual.get("trigger") == "battlefield_duel":
				_play_online_duel(visual, old_board)
			else:
				_play_online_spell_fx(visual)
	_refresh_local()

func _play_online_duel(visual: Dictionary, old_board: Dictionary) -> void:
	var attacker: Vector3i = visual.source
	var original: Vector3i = visual.targets[0]
	var defender: Vector3i = visual.targets[1]
	var ghost_views := {}
	for slot: Vector3i in [attacker, defender]:
		if not _slots.has(slot) or not old_board.has(slot):
			return
	for slot: Vector3i in [attacker, defender]:
		var real: Control = _slots[slot]
		if _combat_board.has(slot):
			continue
		var ghost := _make_visual_card(old_board[slot].definition, int(old_board[slot].power) - int(old_board[slot].damage), real.size)
		ghost.name = "DuelingCard"
		_pose_flight_card(ghost, _stage_pose(real))
		ghost_views[slot] = ghost
	await _animate_duel_native(attacker, original, defender, ghost_views)
	for ghost: Control in ghost_views.values():
		if is_instance_valid(ghost):
			ghost.queue_free()

## Public mill events expose only the already-discarded IDs, never remaining deck order.
func _show_local_mill(victim_seat: int, cards: Array) -> void:
	if victim_seat not in [0, 1] or cards.is_empty():
		return
	var count: int = _opening._players[victim_seat].deck.size() + cards.size()
	if _online_authority:
		_online_public_fx.append({"id":String(cards[0]),"seat":victim_seat,"trigger":"deck_mill","targets":[],"event":{"cards":cards.duplicate(),"deck_count_before":count}})
	else:
		_play_mill_cards(victim_seat, cards, count)

func _play_mill_cards(seat: int, cards: Array, count: int) -> void:
	if seat not in [0, 1] or cards.is_empty() or _deck_piles.size() <= seat:
		return
	var pile := _deck_piles[seat]
	var deck_pose := {"c":pile.position + pile.top_center(count),"rot":0.0,"w":pile.card_width()}
	# The original grave-pile destination is retained as an animation anchor, not a permanent HUD element.
	var grave_pose := {"c":deck_pose.c + Vector2(PILE_SPACING,0),"rot":0.0,"w":pile.card_width() * 0.6}
	var shown_pose := {"c":deck_pose.c + Vector2(0,170.0 * signf(STAGE_SIZE.y * 0.5 - deck_pose.c.y)),"rot":0.0,"w":140.0}
	var stagger := minf(0.1, 0.4 / cards.size())
	for index in cards.size():
		var id := String(cards[index])
		var definition := CardDB.card(id)
		if definition.is_empty():
			continue
		var ghost := _make_visual_card(definition,int(definition.get("power",0)),Vector2(140,198.333))
		ghost.name = "MilledCardFlight"
		ghost.z_index = 30
		ghost.hide()
		_pose_flight_card(ghost,deck_pose)
		var flight := ghost.create_tween()
		flight.tween_interval(index * stagger)
		flight.tween_callback(ghost.show)
		flight.tween_method(func(seconds: float):
			var pose: Dictionary
			if seconds < 0.2:
				pose = _mill_blend_pose(deck_pose,shown_pose,seconds / 0.2)
			elif seconds < 0.4:
				pose = shown_pose
			else:
				var progress := (seconds - 0.4) / 0.24
				pose = _mill_blend_pose(shown_pose,grave_pose,progress)
				ghost.modulate.a = 1.0 - progress * progress
			_pose_flight_card(ghost,pose),
			0.0,0.64,0.64)
		flight.tween_callback(ghost.queue_free)

func _mill_blend_pose(from: Dictionary, to: Dictionary, progress: float) -> Dictionary:
	var eased := ease(clampf(progress,0.0,1.0),-2.0) if progress < 1.0 else 1.0
	return {"c":from.c.lerp(to.c,eased),"rot":lerp_angle(from.rot,to.rot,eased),"w":lerpf(from.w,to.w,eased)}

func _play_online_spell_fx(visual: Dictionary) -> void:
	var id := String(visual.id)
	var seat := int(visual.seat)
	var trigger := String(visual.get("trigger","on_play"))
	var source: Variant = visual.get("source",seat)
	if trigger == "deck_mill":
		_play_mill_cards(seat, visual.event.get("cards", []), int(visual.event.get("deck_count_before", 0)))
		return
	if trigger == "summon_landing":
		for target: Vector3i in visual.targets:
			if _catalog_id(_combat_board.get(target, {}).get("definition", {})) == id:
				_play_summon_burst(id, target)
		return
	if trigger == "david_execution":
		for target: Vector3i in visual.targets:
			_play_david_execution_fx(target, bool(visual.event.get("immune", false)))
		return
	if trigger == "ally_destruction_prevented":
		if source is Vector3i and _catalog_id(_combat_board.get(source, {}).get("definition", {})) == id:
			_play_ally_prevention_glow(source)
		return
	if trigger == "on_play":
		_play_ucla1_entry(id,CardDB.card(id),_hand_origin(seat,-1))
	var targets: Array = visual.targets
	var event: Dictionary = visual.event
	# Match the original reveal-to-cast timing without delaying the authoritative game.
	await get_tree().create_timer(0.38 if trigger == "on_play" else 0.05,false).timeout
	if is_inside_tree():
		play_card_effect_fx(id,trigger,source,targets,event)


var _visible_seat := 0
var _handoff: ColorRect
var _handoff_label: Label
var _max_orbs := [STARTING_MOMENTUM, STARTING_MOMENTUM]
var _filled := [STARTING_MOMENTUM, STARTING_MOMENTUM]
var _temp_orbs := [0, 0]
var _battery := [0, 0]
var _started_own_turn := [false, false]
var _selection := -1
var _offering_pick: Dictionary = {}
var _ai_pending := false
var _next_unit_deploy_turn: Array[int] = [-1, -1]
var _standard_deploy_turn: Array[int] = [-1, -1]
var _incursion_deploy: Array[Dictionary] = [{}, {}]
var _constant_rng := RandomNumberGenerator.new()
var _entry_veto: Array[int] = [0, 0]
var _entry_veto_through_turn: Array[int] = [0, 0]
var _duel_turn := -1
var _duel_mode := false
const OssuaryRules := preload("res://scripts/ucla35/artifact_reserve_rules.gd")
const OSSUARY_REVIVE := "ossuary_revive"
var _ossuary_picker: Control
var _tribute_picker: Control
var _ossuary_source := Vector3i(-1, -1, -1)
const FormationDamage := preload("res://scripts/ucla35/formation_damage.gd")
const FormatCardText := preload("res://scripts/ucla35/format_card_text.gd")
const FormationCombat := preload("res://scripts/ucla35/formation_combat.gd")
const FormationStars := preload("res://scripts/ucla35/formation_stars.gd")
const StackHud := preload("res://scripts/ucla35/response_stack_hud.gd")
var _stack_hud: StackHud
var _match_format := "standard"
var _formation_stars := FormationStars.new()
var _formation_select := false
var _formation_turn := -1
var _formation_attackers: Array[Vector3i] = []
var _formation_badges: Array[Label] = []
var _formation_mulligan_hud: Control
var _formation_discard_hud: Control
var _formation_discard_seat := -1
var _formation_end_triggers_turn := -1
var _duel_button: Button
var _counter_panel: PanelContainer
var _counter_title: Label
var _counter_rows: VBoxContainer
var _counter_ui_key: Array = []
const RoundStatusHud := preload("res://scripts/ucla35/round_status_hud.gd")
var _round_status_hud: RoundStatusHud
var _turn_hint: Label
var _deployment_hud: Label
var _drag_ghost: Control
var _drag_index := -1
var _animating_entry := 0
var _resolving_card_fx := false
var _pending_enter_target: Dictionary = {}
var _result_wait := false
var fx: Control
var fx_casts
var fx_shots
var fx_executions
var _fx_library
var table_animator
var _fx_locations: Array = []
var _fx_reserve_seat := -1
var _serene_ward: Array[bool] = [false, false]
var _spell_origin: Control

func _ready() -> void:
	_canvas = Control.new()
	_canvas.size = STAGE_SIZE
	add_child(_canvas)
	_create_background()
	_spell_origin = Control.new()
	_spell_origin.position = Vector2(720, 524)
	_spell_origin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_spell_origin)
	for location in LOCATIONS.size():
		_create_location(location)
	for side in 2:
		_create_reserve(side)
	_create_star_score()
	_update_dominance_hud()
	_create_resources()
	_create_piles()
	_create_hand_view()
	_create_concede_button()
	_create_combat_button()
	_opening.changed.connect(_show_opening)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var zoom := minf(size.x / STAGE_SIZE.x, size.y / STAGE_SIZE.y)
	if zoom <= 0.0:
		return
	_canvas.scale = Vector2.ONE * zoom
	_canvas.position = (size - STAGE_SIZE * zoom) * 0.5
	var mobile := _use_mobile_table()
	_landscape_extra = maxf(0.0, size.x / zoom - STAGE_SIZE.x) if mobile else 0.0
	var wing := _landscape_extra * 0.5
	_table_background.position.x = -wing
	_table_background.size.x = STAGE_SIZE.x + _landscape_extra
	for field in _field_arenas.size():
		var arena: Control = _field_arenas[field]
		# Give most of the extra width to the five-slot fields.
		var width: float = FIELD_WIDTHS[field] + _landscape_extra * (0.20 if field == Dominance.MIDDLE_FIELD else 0.40)
		var offsets := [-wing, wing - _landscape_extra * 0.40, -_landscape_extra * 0.10]
		var left: float = ORIGINS[field].x + offsets[field]
		arena.position.x = left
		arena.size.x = width
		_field_power_trackers[field].position.x = left
		_field_power_trackers[field].size.x = width
		_field_location_views[field].size.x = width - 20.0
		var capacity := FieldModifiers.zone_capacity(field)
		var pitch := 104.0 if capacity == FieldModifiers.CAPACITY else 100.0
		var face := Vector2(92, 129)
		var row_pitch := 210.0
		var first_y := 12.0
		var banner := _field_location_views[field]
		if mobile:
			var card_w := clampf(floorf((width - 22.0 - 20.0 * (capacity - 1)) / capacity), 82.0, 126.0)
			face = Vector2(card_w, roundf(card_w * 170.0 / 120.0))
			pitch = card_w + 20.0
			row_pitch = 244.0
			first_y = 10.0
			_field_power_trackers[field].position.y = 280.0
			_field_power_trackers[field].size.y = 38.0
			arena.position.y = 322.0
			arena.size.y = 448.0
			banner.position.y = 191.0
			banner.size.y = 59.0
		var start := (width - ((capacity - 1) * pitch + face.x)) * 0.5
		for side in 2:
			for column in capacity:
				var card: Control = _slots[Vector3i(side, field, column)]
				card.position = Vector2(start + column * pitch, first_y + (1 - side) * row_pitch)
				_resize_board_face(card, face)
	if mobile:
		_star_board.position.y = 6.0
		_checkpoint_label.position.y = 69.0
		for side in 2:
			var panel := _reserve_panels[side]
			var top := 794.0 if side == 0 else 109.0
			panel.position.y = top
			panel.size.y = 166.0
			_reserve_labels[side].position.y = top - 22.0
			for column in COLUMNS:
				var reserve_card: Control = _slots[Vector3i(side, Dominance.RESERVE, column)]
				reserve_card.position.x = 26.0 + column * 124.0
				_resize_board_face(reserve_card, Vector2(106, 150))
	for side in 2:
		_deck_piles[side].position.x = PILE_ORIGINS[side].x - wing
		var pile_position := _deck_piles[side].position
		var battery_start := pile_position + MOMENTUM_PILE_OFFSET
		if _is_formation():
			battery_start += Vector2(92, 0)
			if is_instance_valid(_graveyard_piles[side]):
				_graveyard_piles[side].position = pile_position + Vector2(92, 0)
		# Orbs may extend across the width of the reserve only in the row above it.
		var start := battery_start
		var reserve_top := _reserve_panels[side].position.y
		if side == 0:
			start.y = reserve_top + 7.0
		_momentum_titles[side].position = start
		_momentum_counts[side].position = start + Vector2(94, -3)
		_momentum_rows[side].position = Vector2(start.x, minf(start.y - 29.0, reserve_top - MOMENTUM_ICON_SIZE))
		_battery_meters[side].position = start + Vector2(0, 26)
		_momentum_counts[side].size.x = 42.0
	_combat_button.position.x = 1180.0 + wing
	_duel_button.position.x = 1180.0 + wing
	_turn_hint.position.x = 1180.0 + wing
	_layout_response_chrome()
	if is_instance_valid(_formation_mulligan_hud):
		_formation_mulligan_hud.position.x = 1168.0 + wing
	_update_formation_badges()
	_deployment_hud.position.x = 1180.0 + wing
	_counter_panel.position.x = 1060.0 + wing
	_opponent_hand.position.x = 943.0 + wing
	_settings_gear.position.x = 48.0 - wing
	for overlay in [_card_overlay, _game_over_overlay, _handoff, _formation_discard_hud, _ossuary_picker, _tribute_picker, _match_settings, _grave_browser]:
		if is_instance_valid(overlay):
			_fit_modal_wings(overlay)

func _resize_board_face(card: Control, dimensions: Vector2) -> void:
	if card.size == dimensions and card.custom_minimum_size == dimensions:
		return
	card.custom_minimum_size = dimensions
	card.size = dimensions
	card.pivot_offset = dimensions * 0.5
	card.queue_redraw()

func _use_mobile_table() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")

func configure_match_settings(return_action: Callable, fullscreen_action: Callable) -> void:
	_return_from_settings = return_action
	_toggle_settings_fullscreen = fullscreen_action

func match_settings_open() -> bool:
	return is_instance_valid(_match_settings) and _match_settings.visible

func _open_match_settings() -> void:
	if not _local_play or _online_authority or match_settings_open() or is_instance_valid(_handoff) or is_instance_valid(_card_overlay):
		return
	_hand_view.interaction_enabled = false
	_hand_view._set_hover(-1, false)
	_match_settings.open(_can_concede(), _online_sender.is_valid(), _return_from_settings.is_valid(), not OS.has_feature("mobile") and _toggle_settings_fullscreen.is_valid())

func _close_match_settings(restore_focus := true) -> void:
	if not match_settings_open():
		return
	_match_settings.hide()
	_hand_view.interaction_enabled = not is_instance_valid(_handoff) and not is_instance_valid(_card_overlay)
	if restore_focus and _settings_gear.visible:
		_settings_gear.grab_focus()

func _settings_return() -> void:
	_close_match_settings(false)
	if _return_from_settings.is_valid():
		_return_from_settings.call_deferred()

func _settings_fullscreen() -> void:
	if _toggle_settings_fullscreen.is_valid():
		_toggle_settings_fullscreen.call()
		_match_settings.refresh_fullscreen.call_deferred()

func _fit_modal_wings(overlay: ColorRect, dismissible := false) -> void:
	for side in 2:
		var wing_name := "SideVeil%d" % side
		var wing := overlay.get_node_or_null(wing_name) as ColorRect
		if wing == null:
			wing = ColorRect.new()
			wing.name = wing_name
			wing.mouse_filter = Control.MOUSE_FILTER_STOP
			if dismissible:
				wing.gui_input.connect(func(e: InputEvent):
					if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
						wing.accept_event()
						close_card_overlay())
			overlay.add_child(wing)
		var width := _landscape_extra * 0.5
		wing.color = overlay.color
		wing.position = Vector2(-width if side == 0 else STAGE_SIZE.x, 0)
		wing.size = Vector2(width, STAGE_SIZE.y)
		wing.visible = width > 0.0

func _create_background() -> void:
	# The original marble shader is static. Bake it once rather than shade every frame.
	var bake := SubViewport.new()
	bake.size = Vector2i(STAGE_SIZE)
	bake.disable_3d = true
	bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(bake)
	var paint := ColorRect.new()
	paint.size = STAGE_SIZE
	var material := ShaderMaterial.new()
	material.shader = Marble
	material.set_shader_parameter("marble_floor", true)
	material.set_shader_parameter("top_tint", Color("#803b2c"))
	material.set_shader_parameter("bottom_tint", Color("#355b7e"))
	material.set_shader_parameter("divider_y", 0.48)
	material.set_shader_parameter("intensity", 0.68)
	paint.material = material
	bake.add_child(paint)
	_table_background = TextureRect.new()
	_table_background.texture = bake.get_texture()
	_table_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_table_background.size = STAGE_SIZE
	_table_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_table_background)

func _create_location(location: int) -> void:
	var origin: Vector2 = ORIGINS[location]
	var field_width: float = FIELD_WIDTHS[location]
	var capacity := FieldModifiers.zone_capacity(location)
	var tracker := FieldPowerTracker.new()
	tracker.name = "BattlefieldPower%d" % location
	tracker.position = origin
	tracker.size = Vector2(field_width, 34)
	_canvas.add_child(tracker)
	_field_power_trackers.append(tracker)
	var enemy := _label("0", origin + Vector2(0, 0), 190, 23, Color("#ffad9a"), "heavy", HORIZONTAL_ALIGNMENT_LEFT)
	var own := _label("0", origin + Vector2(field_width - 190, 0), 190, 23, Color("#a9d6ff"), "heavy", HORIZONTAL_ALIGNMENT_RIGHT)
	enemy.name = "Power%dEnemy" % location
	own.name = "Power%dOwn" % location
	_field_totals.append([own, enemy])
	own.hide()
	enemy.hide()
	var arena := Furniture.new()
	arena.position = origin + Vector2(0, 37)
	arena.size = Vector2(field_width, 379)
	_canvas.add_child(arena)
	_field_arenas.append(arena)
	var pitch := 104.0 if capacity == FieldModifiers.CAPACITY else 100.0
	var start_x := (field_width - ((capacity - 1) * pitch + 92.0)) * 0.5
	for row in 2:
		for column in capacity:
			_add_zone_slot(arena, Vector3i(1 - row, location, column), Vector2(start_x + column * pitch, 12 + row * 210), Vector2(92, 129))
	var banner := FieldLocationView.new()
	banner.name = "BattlefieldLocation%d" % location
	banner.position = Vector2(10, 153)
	banner.size = Vector2(field_width - 20, 63)
	arena.add_child(banner)
	_field_location_views.append(banner)
	_update_field_location(location)

func _create_reserve(side: int) -> void:
	var origin := Vector2(393, 775 if side == 0 else 114)
	var tint := Color("#a9d6ff") if side == 0 else Color("#ffad9a")
	_reserve_labels.append(_label("RETAGUARDA", origin, 654, 22, tint, "title_bold", HORIZONTAL_ALIGNMENT_CENTER))
	var panel := Panel.new()
	panel.position = origin + Vector2(0, 31)
	panel.size = Vector2(654, 144)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UITheme.box(Color("#1a1625"), 11, Color(tint, 0.38), 2))
	_canvas.add_child(panel)
	_reserve_panels.append(panel)
	for column in COLUMNS:
		_add_zone_slot(panel, Vector3i(side, Dominance.RESERVE, column), Vector2(36 + column * 124, 10), Vector2(88, 124))

func _add_zone_slot(parent: Control, slot: Vector3i, position: Vector2, dimensions: Vector2) -> void:
	var card := BoardCard.new()
	card.position = position
	card.size = dimensions
	card.custom_minimum_size = dimensions
	card.show_board_readiness = true
	card.native_touch = _use_mobile_table()
	card.is_battlefield_slot = slot.y < Dominance.FRONT_COUNT
	parent.add_child(card)
	card.present({}, 0, slot.z)
	card.inspected.connect(_on_board_inspected.bind(slot.x, slot.y, slot.z))
	card.activated.connect(_on_board_inspected.bind(slot.x, slot.y, slot.z))
	_slots[slot] = card
	card.separate_inspection = true
	card.context_inspected.connect(_inspect_slot.bind(slot))

func _field_effect(zone: int) -> String:
	return _field_rotation.active_effects[zone] if zone >= 0 and zone < _field_rotation.active_effects.size() else ""

func _update_field_location(zone: int, animate := false) -> void:
	if zone >= _field_location_views.size():
		return
	if zone == Dominance.MIDDLE_FIELD:
		_field_location_views[zone].set_location("CENTRO", "Campo neutro \u00b7 Sem efeito", false)
		return
	var id := _field_effect(zone)
	var info := FieldRotation.info(id)
	var title := String(info.get("name", LOCATIONS[zone]))
	var rules := String(info.get("text", "%dº turno de quem começou" % (zone + 2)))
	_field_location_views[zone].set_location(title, rules, not id.is_empty(), animate)

func _create_star_score() -> void:
	_star_board = StarScoreboard.new()
	_star_board.name = "StarScoreboard"
	_star_board.position = Vector2(505, 14)
	_star_board.size = Vector2(430, 59)
	_canvas.add_child(_star_board)
	_checkpoint_label = _label("", Vector2(485, 77), 470, 17, UI.GOLD_LIGHT, "heavy", HORIZONTAL_ALIGNMENT_CENTER)
	_checkpoint_label.name = "StarCheckpointLabel"

func _update_dominance_hud(scored: int = -1, counted_totals: Array = [], counted_raw: Array = [], counted_scales: Array = [], during_checkpoint := false, awarded := 1) -> void:
	if _checkpoint_presenting and not during_checkpoint:
		return
	_star_board.set_stars(_stars, scored, awarded)
	if _is_formation():
		_update_formation_score(scored)
		return
	var turn := int(_opening.snapshot().turn)
	var checkpoint := Dominance.next_checkpoint(turn, _skipped_star_rounds)
	var current_round := maxi(1, (turn + 1) >> 1)
	var active_checkpoint := turn > 0 and _winner < 0 and current_round == checkpoint
	_checkpoint_label.add_theme_color_override("font_color", UI.GOLD if active_checkpoint else CheckpointNotice.AMBER)
	if _winner >= 0 or turn == 0:
		_checkpoint_label.text = ""
	elif current_round in _skipped_star_rounds:
		_checkpoint_label.text = CheckpointNotice.SKIPPED_TEXT
	elif active_checkpoint:
		_checkpoint_label.text = CheckpointNotice.ACTIVE_TEXT
	elif checkpoint == current_round + 1:
		_checkpoint_label.text = CheckpointNotice.UPCOMING_TEXT
	else:
		_checkpoint_label.text = "CHECKPOINT: RODADA %d" % checkpoint
	var totals := counted_totals if counted_totals.size() == Dominance.FRONT_COUNT else Dominance.totals(_combat_board, _power_field_effects())
	var raw := counted_raw if counted_raw.size() == Dominance.FRONT_COUNT else Dominance.totals(_combat_board, _power_field_effects(), false)
	var leading_seat := -1
	var at_stake := 0
	if active_checkpoint and counted_totals.is_empty():
		var effects := _power_field_effects()
		var projected := totals.duplicate(true)
		FieldModifiers.ignore_lowest(projected, _combat_board, effects)
		leading_seat = Dominance._leading_seat(projected)
		if leading_seat >= 0 and _star_block_through_round[leading_seat] == current_round:
			leading_seat = -1
		at_stake = Dominance.checkpoint_award(_stars, current_round, leading_seat, projected)
	_star_board.set_at_stake(leading_seat, at_stake)
	if scored >= 0 and awarded == 2:
		_checkpoint_label.text = "TRÊS CAMPOS · 2 ESTRELAS"
		_checkpoint_label.add_theme_color_override("font_color", UI.GOLD)
	_set_field_scorepoints(totals, raw, scored >= 0, counted_scales)

func _set_field_scorepoints(totals: Array, raw: Array, scored := false, counted_scales: Array = []) -> void:
	for field in Dominance.FRONT_COUNT:
		var labels := ["J1", "J2"] if _hotseat else ["VOCÊ", "OPONENTE"]
		var scales: Array = counted_scales[field] if counted_scales.size() == Dominance.FRONT_COUNT else [FieldModifiers.total_multiplier(_combat_board, field, 0),FieldModifiers.total_multiplier(_combat_board, field, 1)]
		_field_power_trackers[field].set_scorepoints(totals[field], labels, scored, raw[field], scales)
		for side in 2:
			var counter: Label = _field_totals[field][side]
			var ahead: bool = totals[field][side] > totals[field][1 - side]
			var name := "VOCÊ" if side == 0 else "OPONENTE"
			if _hotseat:
				name = "J%d" % (side + 1)
			counter.text = "%s %d" % [name, totals[field][side]]
			counter.add_theme_color_override("font_color", Color("#f8d583") if ahead else (Color("#a9d6ff") if side == 0 else Color("#ffad9a")))

func _label(value: String, xy: Vector2, width: float, pixels: int, tint: Color, kind: String, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = value
	label.position = xy
	label.size.x = width
	label.horizontal_alignment = alignment
	label.add_theme_font_override("font", UI.font_for_text(kind, value))
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(label)
	return label

func set_card_at(side: int, location: int, column: int, definition: Dictionary, power: int, live: Dictionary = {}) -> bool:
	var coordinate := Vector3i(side, location, column)
	var slot = _slots.get(coordinate)
	if slot == null or _combat_busy or (_local_play and bool(definition.get("token", false))):
		return false
	var live_state := live.duplicate(true)
	live_state.erase("armor_total")
	if definition.is_empty():
		_combat_board.erase(coordinate)
	else:
		if _is_formation() and location < Dominance.FRONT_COUNT and _catalog_id(definition) == "jeff":
			live_state["formation_jeff_anchored"] = true
		var previous: Dictionary = _combat_board.get(coordinate, {})
		if not live_state.has("summoning_sick"):
			if previous.is_empty() or previous.get("definition", {}) != definition:
				live_state["summoning_sick"] = not _opening.snapshot().players.is_empty()
			else:
				live_state["summoning_sick"] = bool(previous.get("live", {}).get("summoning_sick", false))
		var keywords: Array = live_state.get("keywords", definition.get("keywords", []))
		if not live_state.has("shield") and ("escudo" in keywords or "escudo_magico" in keywords):
			live_state["shield"] = true
		var marked := int(live_state.get("damage", 0))
		var entering_power := power + marked
		if bool(definition.get("ucla35_uses_death_power", false)):
			var baseline := _death_power_for(side)
			live_state["death_power_baseline"] = baseline
			entering_power += baseline - _unit_power(definition)
		_combat_board[coordinate] = {"definition": definition.duplicate(true), "power": entering_power, "damage": marked, "live": live_state}
	var bonus := FieldModifiers.power_bonus(_combat_board, coordinate, _field_rotation.active_effects)
	slot.present(definition, _current_power(_combat_board, coordinate), column, _unit_presentation(_combat_board.get(coordinate, {}), bonus))
	_update_dominance_hud()
	return true

func set_life(side: int, amount: int) -> void:
	if side >= 0 and side < _life.size():
		_life[side].life = amount
		_combat_life[side] = amount
		_opening.sync_life(side, amount)

func _create_player_huds() -> void:
	for side in 2:
		var tint := Color("#83a8d1") if side == 0 else Color("#f2998a")
		var hud := PlayerHud.new()
		_canvas.add_child(hud)
		hud.setup(side, STARTING_LIFE)
		hud.scale = Vector2.ONE * AVATAR_SCALE
		hud.position = Vector2(AVATAR_CENTER_X - 64.0 * AVATAR_SCALE, AVATAR_TOP_Y[side])
		hud.tooltip_text = "Sua Vida" if side == 0 else "Vida adversária"
		_life.append(hud)
		hud.gui_input.connect(_on_player_target.bind(side))
		_label("VOCÊ" if side == 0 else "ADVERSÁRIO", Vector2(592, 945) if side == 0 else Vector2(793, AVATAR_TOP_Y[side] + 5), 68 if side == 0 else 260, 19, tint, "title_bold", HORIZONTAL_ALIGNMENT_RIGHT if side == 0 else HORIZONTAL_ALIGNMENT_LEFT)

## Anchor for future direct-damage lunges. The avatar doesn't move between seats or turns.
func player_target_global(side: int) -> Vector2:
	if side < 0 or side >= _life.size():
		return Vector2.ZERO
	return _life[side].get_global_transform() * PlayerHud.AVATAR_CENTER

func _create_resources() -> void:
	for side in 2:
		var color := Color("#a9d6ff") if side == 0 else Color("#ffad9a")
		var start: Vector2 = PILE_ORIGINS[side] + MOMENTUM_PILE_OFFSET
		_momentum_titles.append(_label("MOMENTUM", start, 110, 15, color, "heavy"))
		var count := _label("0/0", start + Vector2(113, -3), 63, 19, UI.GOLD_LIGHT, "heavy")
		count.name = "MomentumCount%d" % side
		_momentum_counts.append(count)
		var row := HBoxContainer.new()
		row.position = start + Vector2(0, 28)
		row.add_theme_constant_override("separation", 2)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.add_child(row)
		_momentum_rows.append(row)
		var battery := MomentumHud.BatteryMeter.new()
		battery.name = "MomentumBattery%d" % side
		battery.compact = true
		battery.setup(0, BATTERY_CAP)
		battery.size = battery.custom_minimum_size
		_canvas.add_child(battery)
		_battery_meters.append(battery)

func _create_piles() -> void:
	for side in 2:
		var deck := LeaderView.DeckPile.new()
		deck.name = "DeckPile%d" % side
		deck.card_scale = PILE_CARD_SCALE
		deck.base_top_left = Vector2.ZERO
		deck.position = PILE_ORIGINS[side]
		deck.size = CardView.BASE * PILE_CARD_SCALE
		deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.add_child(deck)
		deck.show_count(0, 0)
		_deck_piles.append(deck)
		_graveyard_piles.append(null)

func _refresh_graveyard(side: int) -> void:
	if _is_formation():
		if not _online_sender.is_valid():
			_sync_death_power(_combat_board)
		_legacy_refresh_graveyard(side)
		if is_instance_valid(_grave_browser) and _grave_browser_seat == side:
			_grave_browser.refresh_if_changed(_graveyards[side])
	elif is_instance_valid(_graveyard_piles[side]):
		_graveyard_piles[side].queue_free()
		_graveyard_piles[side] = null

func _legacy_refresh_graveyard(side: int) -> void:
	var old := _graveyard_piles[side]
	if is_instance_valid(old):
		_canvas.remove_child(old)
		old.queue_free()
	var cards: Array = _graveyards[side]
	var top := String(cards.back()) if not cards.is_empty() else ""
	var pile := GraveyardPile.new().setup(cards.size(), top, {}, 0, PILE_CARD_SCALE)
	pile.name = "GraveyardPile%d" % side
	pile.position = _deck_piles[side].position + Vector2(92, 0)
	pile.tooltip_text = "Abrir Cemitério"
	pile.clicked.connect(_show_graveyard.bind(side))
	_graveyard_piles[side] = pile
	_canvas.add_child(pile)

func _reset_graveyards() -> void:
	_graveyards = [[], []]
	_destroyed_grave_entries = [{}, {}]
	_destroyed_printed_power = 0
	_allies_destroyed = [0, 0]
	_banked_momentum_turns = [0, 0]
	_battery = [0, 0]
	_pending_rebirth = [[], []]
	_pending_field_revivals = [[], []]
	_units_only = [false, false]
	_rebirth_used = [{}, {}]
	_played_card_this_turn = [false, false]
	for side in 2:
		_refresh_graveyard(side)

func _record_combat_deaths(before: Dictionary, after: Dictionary, visual_delays: Dictionary = {}) -> void:
	var dirty := [false, false]
	var destroyed_by_side := [0, 0]
	for slot: Vector3i in before:
		if after.has(slot):
			continue
		var unit: Dictionary = before[slot]
		_animate_card_death(slot, unit, float(visual_delays.get(slot, 0.0)))
		var definition: Dictionary = unit.get("definition", {})
		if definition.get("type") == "unit":
			_allies_destroyed[slot.x] += 1
		if definition.get("token", false):
			continue
		var id := _catalog_id(definition)
		if id.is_empty():
			continue
		var owner := int(unit.get("live", {}).get("owner", slot.x))
		if owner not in [0, 1]:
			owner = slot.x
		_graveyards[owner].append(id)
		if definition.get("type") == "unit":
			destroyed_by_side[slot.x] += 1
			var printed: Dictionary = CardDB.card(id)
			_destroyed_printed_power += maxi(0, int(printed.get("power", 0)))
			_destroyed_grave_entries[owner][_graveyards[owner].size() - 1] = true
		if bool(definition.get("ucla35_rebirth", false)) and not _rebirth_used[owner].has(id):
			# Fenix's printed match limit is checked before any death echo.
			_rebirth_used[owner][id] = true
			_pending_rebirth[owner].append(id)
		var death_effect: Dictionary = definition.get("ucla35_on_destroyed", {})
		if death_effect.get("action", "") == "revive_random_field":
			# Link the scheduled return to this exact destroyed copy, not just the card ID.
			_pending_field_revivals[slot.x].append({"owner":owner, "index":_graveyards[owner].size() - 1, "turn":_opening._turn, "id":id})
		elif not death_effect.is_empty():
			var once := bool(death_effect.get("once_per_match",false))
			var key := "destroyed:" + id
			if not once or not _rebirth_used[owner].has(key):
				if once:
					_rebirth_used[owner][key] = true
				var copies := 2 if _field_effect(slot.y) == "death_echo" and not once else 1
				for _copy in copies:
					var item := {"destroyed_action":death_effect.action,"seat":owner,"id":id,"amount":int(death_effect.get("amount",1))}
					if death_effect.action == "buff_ally_in_death_zone":
						item["source"] = slot
						item["seat"] = slot.x
					_field_followups.append(item)
		dirty[owner] = true
	for source: Vector3i in after:
		if destroyed_by_side[source.x] == 0:
			continue
		var bearer: Dictionary = after[source].definition
		var listen: Dictionary = bearer.get("ucla35_on_ally_destroyed", {})
		if listen.get("action") == "summon_skeleton":
			for count in int(destroyed_by_side[source.x]):
				_field_followups.append({"destroyed_action":"ally_destroyed_summon_skeleton","seat":source.x,"source":source,"id":_catalog_id(bearer)})
		if int(bearer.get("ucla35_artifact_death_mill", 0)) > 0:
			for count in int(destroyed_by_side[source.x]):
				_field_followups.append({"destroyed_action":"ossuary_death_mill","seat":source.x,"source":source,"id":_catalog_id(bearer),"amount":int(bearer.ucla35_artifact_death_mill)})
	for side in 2:
		if dirty[side]:
			_refresh_graveyard(side)
	_sync_death_power(after)
	_drain_field_followups()

func _death_power_for(seat: int) -> int:
	if not _is_formation():
		return _destroyed_printed_power
	var sum := 0
	for id in _graveyards[seat]:
		var card := CardDB.card(String(id))
		if card.get("type","") == "unit":
			sum += maxi(0,int(card.get("power",0)))
	return sum

func _sync_death_power(board: Dictionary) -> void:
	var totals: Array[int] = [-1,-1]
	for slot: Vector3i in board:
		var unit: Dictionary = board[slot]
		if not bool(FieldModifiers.constant_value(unit, "ucla35_uses_death_power")) and not unit.live.has("death_power_baseline"):
			continue
		var printed := _unit_power(unit.definition)
		var baseline := int(unit.live.get("death_power_baseline", printed))
		if totals[slot.x] < 0:
			totals[slot.x] = _death_power_for(slot.x)
		var now := totals[slot.x] if bool(FieldModifiers.constant_value(unit, "ucla35_uses_death_power")) else printed
		unit.power += now - baseline
		if bool(FieldModifiers.constant_value(unit, "ucla35_uses_death_power")):
			unit.live["death_power_baseline"] = now
		else:
			unit.live.erase("death_power_baseline")

func _show_graveyard(side: int) -> void:
	if not _is_formation() or side not in [0, 1] or is_instance_valid(_card_overlay) or is_instance_valid(_handoff) or _formation_discard_seat >= 0 or match_settings_open():
		return
	if is_instance_valid(_grave_browser):
		_close_grave_browser()
	_hand_view._set_hover(-1, false)
	_hand_view.interaction_enabled = false
	_grave_browser = GraveyardBrowser.new()
	_grave_browser.name = "GraveyardBrowser"
	_grave_browser_seat = side
	_canvas.add_child(_grave_browser)
	_fit_modal_wings(_grave_browser)
	_grave_browser.dismissed.connect(_close_grave_browser)
	_grave_browser.inspect_card.connect(_inspect_grave_card)
	var title := "Cemitério do jogador %d" % (side + 1) if _hotseat else ("Seu cemitério" if side == 0 else "Cemitério do oponente")
	_grave_browser.present(_graveyards[side], title, _match_format)

func _inspect_grave_card(id: String) -> void:
	_grave_browser.viewer_inspecting = true
	open_card_overlay(id)
	_grave_browser.viewer_inspecting = true

func _close_grave_browser() -> void:
	if not is_instance_valid(_grave_browser):
		return
	_grave_browser.hide()
	_grave_browser.queue_free()
	_grave_browser = null
	_grave_browser_seat = -1
	_hand_view.interaction_enabled = not is_instance_valid(_card_overlay) and not is_instance_valid(_handoff) and not match_settings_open()

func grave_browser_open() -> bool:
	return is_instance_valid(_grave_browser)

func set_momentum(side: int, orbs: Array, temporary: int = 0) -> void:
	if side < 0 or side >= _momentum_rows.size():
		return
	var temp := maxi(0, temporary)
	var available := temp
	for orb in orbs:
		if bool(orb):
			available += 1
	_momentum_counts[side].text = "%d/%d" % [available, orbs.size() + temp]
	var row := _momentum_rows[side]
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for full in orbs:
		var orb := MomentumOrb.new()
		orb.filled = bool(full)
		orb.tooltip_text = "Orbe de Momentum cheio" if orb.filled else "Orbe de Momentum vazio"
		row.add_child(orb)
	if temporary > 0:
		var orb := MomentumOrb.new()
		orb.filled = true
		orb.temporary = true
		orb.stack_count = temporary
		orb.tooltip_text = "Momentum temporário"
		row.add_child(orb)

func start_match(deck_a: Array, domains_a: Array, deck_b: Array, domains_b: Array, first: int, seed_value: int, format := "standard") -> Array[String]:
	if _combat_busy:
		return ["O combate ainda está resolvendo."]
	_hand_view.formation_hand = format == "formation"
	_opponent_hand.formation_hand = format == "formation"
	var errors := _opening.start(deck_a, domains_a, deck_b, domains_b, first, seed_value, format)
	if errors.is_empty():
		_match_format = format
		_formation_stars.reset()
		_formation_turn = -1
		_formation_discard_seat = -1
		_formation_end_triggers_turn = -1
		_clear_formation_selection()
		_star_board.set_goal(5 if _is_formation() else 3)
		_pending_enter_target.clear()
		_duel_turn = -1
		_duel_mode = false
		_next_unit_deploy_turn = [-1, -1]
		_standard_deploy_turn = [-1, -1]
		_incursion_deploy = [{}, {}]
		_constant_rng.seed = seed_value ^ 0x4E45535241
		_entry_veto = [0, 0]
		_entry_veto_through_turn = [0, 0]
		_priority.reset(first)
		_last_toll_active = false
		var excluded_fields: Array[String] = []
		if _is_formation():
			excluded_fields.append("star_truce")
		_field_rotation.reset(seed_value, first, excluded_fields)
		_summon_rng.seed = seed_value ^ 0x5449474552
		_field_retreat_spent = [false, false]
		_field_damage_spent = [false, false]
		_first_arrival_spent = [[false, false], [false, false]]
		_full_lane_was = [[false, false], [false, false]]
		_full_lane_claimed = [false, false]
		_skipped_star_rounds.clear()
		_tiger_grove_fired = false
		_field_followups.clear()
		for zone in Dominance.FRONT_COUNT:
			_update_field_location(zone)
		_combat_board.clear()
		_carried_move_power = [{}, {}]
		_show_opening(_opening.snapshot())
		_stars = [0, 0]
		_tiebreak_power.clear()
		_checkpoint_replay = {}
		_last_checkpoint_replayed = 0
		_star_block_through_round = [0, 0]
		_survival_wards = [false, false]
		_serene_ward = [false, false]
		_move_source = Vector3i(-1, -1, -1)
		_reset_graveyards()
		_winner = -1
		_combat_life = [STARTING_LIFE, STARTING_LIFE]
		_render_combat_snapshot({}, _combat_life)
		_layout()
		if is_instance_valid(_demo_hand_button):
			_demo_hand_button.hide()
		_update_combat_button()
	return errors

func _show_opening(snapshot: Dictionary) -> void:
	for side in 2:
		var player: Dictionary = snapshot.players[side]
		_deck_piles[side].show_count(player.deck.size(), 0)
		set_life(side, int(player.life))
		if not _hotseat:
			if side == 0:
				_hand_view.show_hand(player.hand, _carried_move_power[side], _hand_cost_overrides(side))
			else:
				_opponent_hand.show_count(player.hand.size())
	if _hotseat:
		_render_hotseat_hands()

## The old precombat response window is now a single window before scoring.
func end_turn() -> bool:
	if _combat_busy or _winner >= 0 or _opening.snapshot().players.is_empty():
		return false
	_combat_busy = true
	_move_source = Vector3i(-1, -1, -1)
	_update_combat_button()
	var active_seat := int(_opening.snapshot().active)
	var turn := int(_opening.snapshot().turn)
	if _local_play and (not _is_formation() or _formation_end_triggers_turn != turn):
		_resolve_local_end_triggers(active_seat)
		if _is_formation():
			_formation_end_triggers_turn = turn
	if _is_formation() and _opening.excess_cards(active_seat) > 0:
		if _online_authority or _hotseat or active_seat == 0:
			_formation_discard_seat = active_seat
			_combat_busy = false
			_refresh_local()
			return true
		_discard_formation_ai(active_seat)
	_played_card_this_turn = [false, false]
	var blocked: Array[int] = []
	for seat in 2:
		if _star_block_through_round[seat] == ((turn + 1) >> 1):
			blocked.append(seat)
	var result := Dominance.settle(_combat_board, _stars, turn, _power_field_effects(), active_seat, _skipped_star_rounds, blocked, not _is_formation())
	if _is_formation():
		var scoring := _formation_stars.end_turn(_stars, active_seat, _formation_control(_combat_board), turn, (1 - active_seat) in blocked)
		for key in ["stars", "winner", "scorer", "awarded"]:
			result[key] = scoring[key]
	_clear_formation_selection()
	if result.checkpoint:
		var scales: Array = []
		for field in Dominance.FRONT_COUNT:
			scales.append([FieldModifiers.total_multiplier(_combat_board, field, 0), FieldModifiers.total_multiplier(_combat_board, field, 1)])
		var checkpoint := {"turn":turn, "prior":_stars.duplicate(), "totals":result.totals, "raw":result.raw_totals, "scales":scales, "scorer":int(result.scorer), "awarded":int(result.awarded)}
		if _online_authority:
			_checkpoint_replay = checkpoint
		elif DisplayServer.get_name() != "headless":
			_checkpoint_presenting = true
			await _compare_checkpoint_fields(checkpoint)
			_checkpoint_presenting = false
	_stars = result.stars
	_winner = int(result.winner)
	_tiebreak_power = result.tiebreak_power
	# Present the award against the marked Power that actually earned it.
	_update_dominance_hud(int(result.scorer), result.totals, result.raw_totals, [], false, int(result.awarded))
	if int(result.scorer) >= 0 and DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.94).timeout
	_combat_board = result.board
	if result.checkpoint or (_is_formation() and turn % 2 == 0) or (not _is_formation() and turn == int(Dominance.CHECKPOINT_ROUNDS.back()) * 2):
		_last_toll_active = false
	_sync_death_power(_combat_board)
	_sacrifice_incursion_units(int(_opening.snapshot().turn))
	_survival_wards = [false, false]
	_serene_ward = [false, false]
	_field_retreat_spent = [false, false]
	_field_damage_spent = [false, false]
	_render_combat_snapshot(_combat_board, [])
	if _local_play:
		_temp_orbs[active_seat] = 0
	_units_only = [false, false]
	if _winner < 0:
		_opening.begin_next_turn()
		if _local_play:
			_advance_local_fields()
		_update_dominance_hud()
		await _present_checkpoint_notice(int(_opening.snapshot().turn))
	_combat_busy = false
	_priority.finish_combat(maxi(0, int(_opening.snapshot().active)))
	if _local_play and _winner < 0:
		_begin_local_turn()
	else:
		_drain_field_followups()
		_refresh_local()
	_update_combat_button()
	combat_finished.emit(_winner)
	return true

func _compare_checkpoint_fields(checkpoint: Dictionary) -> void:
	_star_board.set_stars(checkpoint.prior)
	_star_board.set_at_stake(-1)
	_checkpoint_label.text = "CHECANDO OS CAMPOS"
	_checkpoint_label.add_theme_color_override("font_color", UI.GOLD)
	_set_field_scorepoints(checkpoint.totals, checkpoint.raw, false, checkpoint.scales)
	# Storage order is left/right/center; reveal the fields in screen order.
	for field in [0, Dominance.MIDDLE_FIELD, 1]:
		_checkpoint_label.text = "CHECAGEM  ·  %s" % ["ESQUERDA", "DIREITA", "CENTRO"][field]
		var field_focus: Panel
		var headless := DisplayServer.get_name() == "headless"
		if not headless:
			field_focus = _checkpoint_field_frame(field, checkpoint.totals[field])
		_field_power_trackers[field].play_checkpoint_compare(checkpoint.totals[field])
		checkpoint_field_compared.emit(field)
		await get_tree().create_timer(FieldPowerTracker.HEADLESS_BEAT_SECONDS if headless else FieldPowerTracker.CHECKPOINT_BEAT_SECONDS).timeout
		if is_instance_valid(field_focus):
			field_focus.queue_free()
		_field_power_trackers[field].finish_checkpoint_compare()

func _checkpoint_field_frame(field: int, totals: Array) -> Panel:
	var arena: Control = _field_arenas[field]
	var frame := Panel.new()
	frame.name = "CheckpointFieldFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.z_index = 9
	arena.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := UI.box(Color.TRANSPARENT, 13, Color(UI.GOLD_LIGHT, 0.8), 3)
	style.draw_center = false
	frame.add_theme_stylebox_override("panel", style)
	frame.modulate.a = 0.0
	var winner_tint: Color = UI.GOLD_LIGHT if totals[0] == totals[1] else FieldPowerTracker.TEAM[0 if totals[0] > totals[1] else 1]
	var duration := FieldPowerTracker.CHECKPOINT_BEAT_SECONDS
	var tween := frame.create_tween()
	tween.tween_property(frame, "modulate:a", 1.0, duration * 0.23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(duration * 0.15)
	tween.tween_property(style, "border_color", Color(winner_tint, 0.92), duration * 0.12)
	tween.tween_interval(duration * 0.34)
	tween.tween_property(frame, "modulate:a", 0.0, duration * 0.15)
	return frame

func _present_online_checkpoint(checkpoint: Dictionary) -> void:
	await _compare_checkpoint_fields(checkpoint)
	var scorer := int(checkpoint.scorer)
	_update_dominance_hud(scorer, checkpoint.totals, checkpoint.raw, checkpoint.scales, true, int(checkpoint.get("awarded", 1)))
	if scorer >= 0:
		await get_tree().create_timer(0.94).timeout
	_checkpoint_presenting = false
	_update_dominance_hud()
	_refresh_local()
	checkpoint_presentation_finished.emit()

func _sacrifice_incursion_units(turn: int) -> void:
	if turn < 2 or turn % 2 != 0:
		return
	var round_number := turn >> 1
	var before := _combat_board.duplicate()
	for slot: Vector3i in before:
		if int(before[slot].live.get("incursion_sacrifice_round", -1)) == round_number:
			_combat_board.erase(slot)
	if before.size() != _combat_board.size():
		_record_combat_deaths(before, _combat_board)

func _present_checkpoint_notice(turn: int) -> void:
	if _is_formation():
		return
	var kind := CheckpointNotice.notice_kind(turn, _skipped_star_rounds)
	if kind.is_empty() or DisplayServer.get_name() == "headless":
		return
	var notice := CheckpointNotice.new()
	notice.set_notice(STAGE_SIZE, turn, kind)
	_canvas.add_child(notice)
	await notice.play(kind)

func _resolve_local_end_triggers(side: int) -> void:
	if _played_card_this_turn[side]:
		return
	for slot: Vector3i in _combat_board:
		if slot.x != side:
			continue
		var effect: Dictionary = _combat_board[slot].definition.get("ucla35_turn_end", {})
		if effect.get("action", "") == "draw_if_no_card_played":
			_opening.draw(side, int(effect.get("amount", 1)))

func _replay_combat_columns(events: Array, previous: Dictionary) -> void:
	var at := 0
	var quick := DisplayServer.get_name() == "headless"
	while at < events.size():
		var key := Vector2i(int(events[at].location), int(events[at].column))
		var end := at + 1
		while end < events.size() and Vector2i(int(events[end].location), int(events[end].column)) == key:
			end += 1
		var has_clash := false
		for i in range(at, end):
			for hit in events[i].strikes:
				has_clash = has_clash or hit.target is Vector3i

		_combat_column_focus = _make_combat_column_focus(key.x, key.y)
		_combat_column_fx.clear()
		combat_column_focus_changed.emit(key.x, key.y, true)
		await get_tree().create_timer(0.01 if quick else (0.50 if has_clash else 0.40)).timeout
		var shifted := {}
		for i in range(at, end):
			var event: Dictionary = events[i]
			var provocation: Dictionary = event.get("provocation", {})
			if not provocation.is_empty() and shifted.is_empty():
				shifted = await _approach_provoked_slot(provocation)
			await _replay_combat_hit(event)
			_record_combat_deaths(previous, event.board)
			_render_combat_snapshot(event.board, event.life)
			previous = event.board
			var same_pair: bool = i + 1 < end and events[i + 1].get("provocation", {}) == provocation
			if not shifted.is_empty() and not same_pair:
				await _return_provoker(shifted, event.board.has(provocation.source))
				shifted.clear()

		# Damage floats and dissolves can overlap their own column, but never the next one.
		for effect in _combat_column_fx:
			if effect.is_running():
				await effect.finished
		_combat_column_fx.clear()
		await get_tree().create_timer(0.01 if quick else (0.45 if has_clash else 0.35)).timeout
		_canvas.remove_child(_combat_column_focus)
		_combat_column_focus.queue_free()
		_combat_column_focus = null
		combat_column_focus_changed.emit(key.x, key.y, false)
		at = end

## Like UCLA 3, slide the provoker sideways to face the selected creature and return after the duel.
## Only the view moves; logical slots and authoritative event/strike order never change.
func _approach_provoked_slot(info: Dictionary, views := {}) -> Dictionary:
	var source: Control = views.get(info.source, _slots.get(info.source))
	var target: Control = views.get(info.target, _slots.get(info.target))
	if not is_instance_valid(source) or not is_instance_valid(target):
		return {}
	var home := source.position
	var source_x := _combat_position(info.source, views).x
	var target_x := _combat_position(info.target, views).x
	var original_z := source.z_index
	source.z_index = 20
	await _slide_provoker(source, home + Vector2(target_x - source_x, 0))
	return {"card": source, "home": home, "z": original_z}

func _return_provoker(shift: Dictionary, survived: bool) -> void:
	var card: Control = shift.card
	if not is_instance_valid(card):
		return
	if survived:
		await _slide_provoker(card, shift.home)
	else:
		# Its death ghost stays where the blow landed; the empty slot goes back immediately.
		card.position = shift.home
	card.z_index = int(shift.z)

func _slide_provoker(card: Control, destination: Vector2) -> void:
	var duration := 0.025 if DisplayServer.get_name() == "headless" else 0.32
	var tween := create_tween()
	tween.tween_property(card, "position", destination, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished

func _make_combat_column_focus(location: int, column: int) -> Panel:
	var inverse := _canvas.get_global_transform_with_canvas().affine_inverse()
	var first: Control = _slots[Vector3i(0, location, column)]
	var second: Control = _slots[Vector3i(1, location, column)]
	var first_rect := inverse * first.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, first.size)
	var second_rect := inverse * second.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, second.size)
	var rect := first_rect.merge(second_rect).grow(5.0)
	var glow := Panel.new()
	glow.name = "CombatColumnGlow"
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = 15
	glow.position = rect.position
	glow.size = rect.size
	glow.add_theme_stylebox_override("panel", UI.box(Color(1.0, 0.83, 0.32, 0.06), 10, Color(1.0, 0.83, 0.32, 0.85), 3, 18))
	_canvas.add_child(glow)
	return glow

func _effective_maximum(board: Dictionary, slot: Vector3i) -> int:
	if not board.has(slot):
		return 0
	return int(board[slot].power) + FieldModifiers.power_bonus(board, slot, _field_rotation.active_effects) - FieldModifiers.status_penalty(board[slot])

func _power_field_effects() -> Array:
	var active := _field_rotation.active_effects
	return FieldModifiers.with_last_toll(active) if _last_toll_active else active

func _current_power(board: Dictionary, slot: Vector3i) -> int:
	return FieldModifiers.current_power(board, slot, _power_field_effects())

func _has_lethal_marked_damage(slot: Vector3i) -> bool:
	var damage := int(_combat_board.get(slot, {}).get("damage", 0))
	return damage > 0 and damage >= _effective_maximum(_combat_board, slot)

func _unit_presentation(unit: Dictionary, bonus := 0) -> Dictionary:
	if unit.is_empty():
		return {}
	var visual: Dictionary = unit.get("live", {}).duplicate()
	# Read the authoritative snapshot fields, not the stale placement metadata.
	visual["damage"] = int(unit.get("damage", 0))
	visual["maximum_power"] = maxi(0, int(unit.get("power", 0)) + bonus - FieldModifiers.status_penalty(unit))
	return visual

func _render_combat_snapshot(board: Dictionary, _life_snapshot: Array) -> void:
	if _local_play:
		_check_first_full_draw(board)
	for coordinate in _slots:
		var unit: Dictionary = board.get(coordinate, {})
		var slot = _slots[coordinate]
		var bonus := FieldModifiers.power_bonus(board, coordinate, _field_rotation.active_effects)
		slot.present(unit.get("definition", {}), _current_power(board, coordinate), coordinate.z, _unit_presentation(unit, bonus))
	_update_dominance_hud()

func _combat_position(target: Variant, views := {}) -> Vector2:
	var global_point: Vector2
	if target is Vector3i:
		var card = views.get(target, _slots.get(target))
		if card == null:
			return Vector2.INF
		global_point = card.get_global_transform() * (card.size * 0.5)
	else:
		global_point = player_target_global(int(target))
	return _canvas.get_global_transform().affine_inverse() * global_point

func _replay_combat_hit(event: Dictionary, views := {}) -> void:
	var actors: Array[Dictionary] = []
	var used := {}
	var strikes: Array = event.get("strikes", [])
	for hit in strikes:
		var coordinate = hit.source
		var card = views.get(coordinate, _slots.get(coordinate))
		if card == null:
			continue
		var target = hit.target
		var endpoint := _combat_position(target, views)
		if endpoint == Vector2.INF:
			continue
		if used.has(coordinate):
			continue # An excess-damage event never pulls the attacker away from its clash.
		used[coordinate] = true
		combat_lunge_started.emit(coordinate, target)
		var start := _combat_position(coordinate, views)
		var delta := endpoint - start
		if delta.length_squared() < 1.0:
			continue
		# UCLA 3 wind-up, contact/hold, and eased return. Direct hits travel farther and point at the avatar itself.
		var travel := delta * 0.30 if target is Vector3i else delta.normalized() * maxf(0.0, delta.length() - 55.0)
		actors.append({"card": card, "home": card.position, "travel": travel, "z": card.z_index, "color": card.modulate})
		card.z_index = 30
	if actors.is_empty():
		return
	var speed := 0.06 if DisplayServer.get_name() == "headless" else 0.46
	var motion := create_tween()
	motion.tween_method(func(t: float) -> void:
		var amount: float
		if t < 0.22:
			amount = -0.22 * sin(t / 0.22 * PI / 2.0)
		elif t < 0.48:
			var progress := (t - 0.22) / 0.26
			amount = lerpf(-0.22, 1.0, smoothstep(0.0, 1.0, progress))
		elif t < 0.59:
			amount = 1.0
		else:
			amount = 1.0 - smoothstep(0.59, 1.0, t)
		for actor in actors:
			if is_instance_valid(actor.card):
				actor.card.position = actor.home + actor.travel * amount
				actor.card.modulate = Color("#ffd2ae") if t >= 0.48 and t < 0.59 else actor.color,
		0.0, 1.0, speed)
	var impact := create_tween()
	impact.tween_interval(speed * 0.48)
	impact.tween_callback(func() -> void: _show_strike_impact(strikes, event.get("life", [])))
	await motion.finished
	for actor in actors:
		if is_instance_valid(actor.card):
			actor.card.position = actor.home
			actor.card.modulate = actor.color
			actor.card.z_index = actor.z

func _show_strike_impact(strikes: Array, life: Array) -> void:
	for hit in strikes:
		var amount := int(hit.damage)
		if amount <= 0:
			continue
		var endpoint := _combat_position(hit.target)
		if endpoint == Vector2.INF:
			continue
		if hit.target is int and hit.target >= 0 and hit.target < mini(_life.size(), life.size()):
			_life[hit.target].life = int(life[hit.target])
		var marker := _label("−%d" % amount, endpoint - Vector2(43, 16), 86, 32, Color("#ff8f7d"), "heavy", HORIZONTAL_ALIGNMENT_CENTER)
		marker.z_index = 40
		marker.add_theme_color_override("font_outline_color", Color("#120c11"))
		marker.add_theme_constant_override("outline_size", 4)
		var rise := create_tween().set_parallel(true)
		var headless := DisplayServer.get_name() == "headless"
		rise.tween_property(marker, "position:y", marker.position.y - 23.0, 0.03 if headless else 0.38)
		rise.tween_property(marker, "modulate:a", 0.0, 0.035 if headless else 0.41).set_delay(0.005 if headless else 0.06)
		rise.chain().tween_callback(marker.queue_free)
		if is_instance_valid(_combat_column_focus):
			_combat_column_fx.append(rise)

func _create_concede_button() -> void:
	_settings_gear = MatchSettings.GearButton.new()
	_settings_gear.name = "MatchSettingsGear"
	_settings_gear.theme = UITheme.make()
	_settings_gear.position = Vector2(48, 952)
	_settings_gear.size = Vector2(63, 57)
	_settings_gear.tooltip_text = "Configurações e opções da partida"
	_settings_gear.mouse_entered.connect(_settings_gear.queue_redraw)
	_settings_gear.mouse_exited.connect(_settings_gear.queue_redraw)
	_settings_gear.pressed.connect(_open_match_settings)
	_settings_gear.hide()
	_canvas.add_child(_settings_gear)
	_match_settings = MatchSettings.new()
	_match_settings.name = "MatchSettings"
	_canvas.add_child(_match_settings)
	_fit_modal_wings(_match_settings)
	_concede_button = _match_settings.concede
	_match_settings.dismissed.connect(_close_match_settings)
	_match_settings.return_requested.connect(_settings_return)
	_match_settings.fullscreen_requested.connect(_settings_fullscreen)
	_match_settings.concede_requested.connect(func():
		_close_match_settings(false)
		_ask_concede())

func _can_concede() -> bool:
	if not _local_play or _online_authority or _winner >= 0 or _checkpoint_presenting:
		return false
	if _online_sender.is_valid():
		return _online_link and not _online_awaiting
	return not _combat_busy and not _priority.combat_running and not _resolving_card_fx and _animating_entry == 0 and (not _hotseat or (_visible_seat in [0, 1] and not is_instance_valid(_handoff)))

func _update_concede_button() -> void:
	_settings_gear.visible = _local_play and not _online_authority and _winner < 0
	_concede_button.disabled = not _can_concede() or is_instance_valid(_concede_dialog)
	if _winner >= 0 and match_settings_open():
		_close_match_settings(false)
	if _winner >= 0 and is_instance_valid(_concede_dialog):
		_close_concede_dialog()

func _ask_concede() -> void:
	if not _can_concede() or is_instance_valid(_concede_dialog):
		return
	var seat := _visible_seat if _hotseat else 0
	var dialog := ConfirmationDialog.new()
	_concede_dialog = dialog
	dialog.name = "ConfirmConcede"
	dialog.title = "Conceder partida"
	dialog.dialog_text = ("Jogador %d, quer conceder esta partida? " % (seat + 1) if _hotseat else "Quer conceder esta partida? ") + "O oponente vence."
	dialog.ok_button_text = "Conceder"
	dialog.cancel_button_text = "Continuar jogando"
	dialog.confirmed.connect(_confirm_concede.bind(seat))
	dialog.canceled.connect(_close_concede_dialog)
	add_child(dialog)
	_update_concede_button()
	dialog.popup_centered()
	dialog.get_cancel_button().grab_focus()

func _close_concede_dialog() -> void:
	var dialog := _concede_dialog
	_concede_dialog = null
	if is_instance_valid(dialog):
		dialog.hide()
		dialog.queue_free()
	_update_concede_button()

func _confirm_concede(seat: int) -> void:
	_close_concede_dialog()
	if not _can_concede() or (_hotseat and seat != _visible_seat):
		return
	if _online_sender.is_valid():
		_submit_online("concede")
		return
	_winner = 1 - seat
	_tiebreak_power = []
	_pending_enter_target.clear()
	_play_prompt = ""
	_duel_mode = false
	_move_source = Vector3i(-1, -1, -1)
	_refresh_local()
	combat_finished.emit(_winner)

func _create_combat_button() -> void:
	_stack_hud = StackHud.new()
	_stack_hud.name = "PublicResponseStack"
	_stack_hud.position = Vector2(1062, 211)
	_canvas.add_child(_stack_hud)
	_round_status_hud = RoundStatusHud.new()
	_round_status_hud.name = "RoundStatusHud"
	_round_status_hud.position = Vector2(1092, 117)
	_canvas.add_child(_round_status_hud)
	_combat_button = Button.new()
	_combat_button.position = Vector2(1180, 818)
	_combat_button.size = Vector2(232, 56)
	_combat_button.theme = UITheme.make()
	_combat_button.theme_type_variation = "PrimaryButton"
	_combat_button.clip_text = true
	var sfx := get_node_or_null("/root/Sfx")
	if sfx != null:
		_combat_button.pressed.connect(Callable(sfx, "play").bind("ui_click"))
	_duel_button = Button.new()
	_duel_button.name = "ChallengeDuel"
	_duel_button.position = Vector2(1180,752)
	_duel_button.size = Vector2(232,52)
	_duel_button.theme = UITheme.make()
	_duel_button.tooltip_text = "Um duelo por turno. Exaura um aliado para enfrentar o inimigo à frente."
	_duel_button.pressed.connect(_duel_button_pressed)
	_duel_button.hide()
	_canvas.add_child(_duel_button)
	_turn_hint = _label("", Vector2(1180, 883), 232, 18, UI.TEXT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_turn_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deployment_hud = _label("DESTACAMENTO · —", Vector2(1180, 970), 232, 17, UI.GOLD_LIGHT, "heavy", HORIZONTAL_ALIGNMENT_CENTER)
	_deployment_hud.name = "StandardDeploymentCounter"
	_deployment_hud.tooltip_text = "Uma vez por turno, jogue uma criatura da mão direto num campo que você controla."
	_update_deployment_hud()
	_combat_button.pressed.connect(_combat_button_pressed)
	_canvas.add_child(_combat_button)
	_create_counter_picker()
	_update_combat_button()

func _create_counter_picker() -> void:
	_counter_panel = PanelContainer.new()
	_counter_panel.name = "ResponseStackPicker"
	_counter_panel.position = Vector2(1060, 580)
	_counter_panel.size = Vector2(352, 188)
	_counter_panel.z_index = 50
	_counter_panel.theme = UITheme.make()
	_counter_panel.add_theme_stylebox_override("panel", UITheme.box(Color("#1b1628"), 9, Color("#caa75c"), 2))
	var layout := VBoxContainer.new()
	_counter_panel.add_child(layout)
	_counter_title = Label.new()
	_counter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_counter_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 145
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	_counter_rows = VBoxContainer.new()
	_counter_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_counter_rows)
	var close := Button.new()
	close.text = "Voltar"
	close.pressed.connect(func():
		_selection = -1
		_refresh_local())
	layout.add_child(close)
	_canvas.add_child(_counter_panel)
	_counter_panel.hide()

func _refresh_counter_picker(index: int, id: String, targets: Array) -> void:
	if not is_instance_valid(_counter_panel):
		return
	if _pending_enter_target.has("counter_tax"):
		var tax: int = _pending_enter_target.counter_tax
		var payer := _seat_in_control()
		var visible := _visible_seat == payer and not _online_authority
		_counter_panel.visible = visible
		var tax_key := ["counter_tax", payer, _pending_enter_target.target]
		if not visible:
			_counter_ui_key = []
		elif _counter_ui_key != tax_key:
			_counter_ui_key = tax_key
			_clear_counter_rows()
			_counter_title.text = "CONTRACORRENTE"
			for pay: bool in [true, false]:
				var option := Button.new()
				option.custom_minimum_size.y = 45
				option.text = "Pagar (%d)" % tax if pay else "Deixar anular"
				option.pressed.connect(_finish_counter_tax.bind(payer, pay))
				_counter_rows.add_child(option)
		return
	var show := id in STACK_COUNTERS and index == _selection and _drag_index < 0 and not targets.is_empty() and _offering_pick.is_empty()
	_counter_panel.visible = show
	if not show:
		_counter_ui_key = []
		return
	var key := [_visible_seat, index, id, targets.duplicate()]
	_counter_title.text = "PILHA: ALVO DA OFERENDA" if id == OFFERING else "PILHA: ALVO DA NEGA\u00c7\u00c3O"
	if id == CONTRACORRENTE:
		_counter_title.text = "PILHA: ALVO DA CONTRACORRENTE"
	if key == _counter_ui_key:
		return
	_counter_ui_key = key
	_clear_counter_rows()
	for sid: int in targets:
		var button := Button.new()
		button.custom_minimum_size.y = 32
		var item := _priority.stack_item(sid)
		var name := String(CardDB.card(String(item.get("id", ""))).get("name", ""))
		var price := _counter_extra(item, id)
		button.text = "%s %s" % ["Habilidade:" if item.has("activated_action") else "Feiti\u00e7o:", name]
		if price > 0:
			button.text += " (+%d)" % price
		button.pressed.connect(_pick_counter_target.bind(index, sid))
		_counter_rows.add_child(button)

func _clear_counter_rows() -> void:
	for child in _counter_rows.get_children():
		_counter_rows.remove_child(child)
		child.queue_free()

func _make_play_prompt(kind: String) -> PanelContainer:
	var veil := _new_inspection_overlay(false)
	_play_prompt = kind
	veil.name = "CardPlayChoice"
	veil.color = Color(0,0,0,0.84)
	_fit_modal_wings(veil)
	veil.z_index = 90
	var middle := CenterContainer.new()
	middle.size = STAGE_SIZE
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(middle)
	var panel := PanelContainer.new()
	var frame := UITheme.panel(14)
	frame.set_content_margin_all(36)
	frame.border_color = Color(UITheme.GOLD,0.6)
	frame.shadow_size = 40
	panel.add_theme_stylebox_override("panel",frame)
	middle.add_child(panel)
	return panel

func _request_local_play(seat: int, index: int, target: Variant) -> bool:
	if target is Vector3i and _offering_pick.get("seat") == seat and _offering_pick.get("index") == index:
		return _play_local_card(seat, index, int(_offering_pick.sid), false, target)
	if not _play_prompt.is_empty() or not _legal_targets(seat,index).has(target) or _animating_entry > 0:
		return false
	var id := String(_local_hand(seat)[index])
	if target is Vector3i and _can_choose_rush(seat,id):
		_selection = index
		var extra := _rush_cost(id)
		var panel := _make_play_prompt("rush")
		var view := OptionalEffectPrompt35.new()
		panel.add_child(view.setup(id,"Entre pronta e possa se mover neste turno.",
			_confirm_rush_choice.bind(seat,index,id,target), {}, "ROMPANTE", true, true, false, null,
			"Rompante (%d) - Pagar (%d)" % [extra,extra], "Jogar normalmente"))
		return true
	return _play_local_card(seat,index,target)

func _confirm_rush_choice(pay: bool, seat: int, index: int, id: String, target: Vector3i) -> void:
	if _play_prompt != "rush":
		return
	close_card_overlay()
	var hand := _local_hand(seat)
	if seat == _visible_seat and index >= 0 and index < hand.size() and String(hand[index]) == id and (not pay or _can_choose_rush(seat,id)):
		_play_local_card(seat,index,target,pay)
	_refresh_local()

func _open_pira_modes(index: int) -> void:
	if _visible_seat < 0 or _animating_entry > 0 or not _legal_targets(_visible_seat,index).has(0):
		return
	var hand := _local_hand(_visible_seat)
	if index >= hand.size() or String(hand[index]) != PIRA:
		return
	_selection = index
	_pira_mode = -1
	_refresh_pira_zone_picker()
	var panel := _make_play_prompt("pira")
	var view := IllustratedChoicePrompt35.new()
	var options := [
		{"title":"Incendiar Retaguarda","detail":"Cause %d de dano a todas as criaturas de uma Retaguarda." % _flat_damage(PIRA,2)},
		{"title":"Incendiar campo","detail":"Cause %d de dano a todas as criaturas de um campo de batalha." % _flat_damage(PIRA,3)}
	]
	panel.add_child(view.setup(PIRA,"ESCOLHA UM EFEITO","Depois, escolha a zona.",options,_choose_pira_mode.bind(index),_cancel_play_prompt))

func _cancel_play_prompt() -> void:
	close_card_overlay()
	_pira_mode = -1
	_selection = -1
	_refresh_local()

func _choose_pira_mode(mode: int, index: int) -> void:
	if _play_prompt != "pira" or mode not in [0,1]:
		return
	close_card_overlay()
	_selection = index
	_pira_mode = mode
	_refresh_local()

func _pira_zone_rect(area: int) -> Rect2:
	var zone := mini(area,Dominance.RESERVE)
	var rect := Rect2()
	for slot: Vector3i in _slots:
		if slot.y != zone or (zone == Dominance.RESERVE and slot.x != area - Dominance.FRONT_COUNT):
			continue
		var card: Control = _slots[slot]
		var pos := _canvas.get_global_transform_with_canvas().affine_inverse() * (card.get_parent() as Control).get_global_transform_with_canvas() * card.position
		var box := Rect2(pos,card.size)
		rect = box if not rect.has_area() else rect.merge(box)
	return rect.grow(3)

func _refresh_pira_zone_picker() -> void:
	var hand := _local_hand(_visible_seat) if _visible_seat >= 0 else []
	var show := _pira_mode >= 0 and _selection >= 0 and _selection < hand.size() and String(hand[_selection]) == PIRA and _play_prompt.is_empty()
	var key := [_visible_seat,_selection,_pira_mode] if show else []
	if key == _pira_key:
		return
	_pira_key = key
	if is_instance_valid(_pira_picker):
		_canvas.remove_child(_pira_picker)
		_pira_picker.queue_free()
		_pira_picker = null
	if not show:
		return
	_pira_picker = Control.new()
	_pira_picker.name = "PiraZonePicker"
	_pira_picker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pira_picker.z_index = 50
	_canvas.add_child(_pira_picker)
	var choices := [3,4] if _pira_mode == 0 else [0,1,2]
	for area: int in choices:
		var zone_button := Button.new()
		zone_button.name = "PiraZone%d" % area
		var box := _pira_zone_rect(area)
		zone_button.position = box.position
		zone_button.size = box.size
		zone_button.theme = UITheme.make()
		zone_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var name := String(["ESQUERDA","DIREITA","CENTRO"][area]) if area < 3 else ("SUA RETAGUARDA" if area - 3 == _visible_seat else "RETAGUARDA INIMIGA")
		zone_button.text = "%s  |  %d DANO" % [name,3 if area < 3 else 2]
		zone_button.add_theme_stylebox_override("normal",UITheme.box(Color("#30150899"),8,Color("#f5b454"),2))
		zone_button.add_theme_stylebox_override("hover",UITheme.box(Color("#532109cc"),8,Color("#ffde96"),3))
		zone_button.add_theme_font_override("font",UITheme.font("heavy"))
		zone_button.pressed.connect(_confirm_pira_zone.bind(area))
		_pira_picker.add_child(zone_button)
	var back := Button.new()
	back.text = "VOLTAR AOS MODOS"
	back.position = Vector2(1180,752)
	back.size = Vector2(232,48)
	back.theme = UITheme.make()
	back.pressed.connect(_open_pira_modes.bind(_selection))
	_pira_picker.add_child(back)

func _confirm_pira_zone(area: int) -> void:
	if _pira_mode < 0 or (_pira_mode == 0) != (area >= 3):
		return
	var hand := _local_hand(_visible_seat) if _visible_seat >= 0 else []
	if _selection < 0 or _selection >= hand.size() or String(hand[_selection]) != PIRA:
		_cancel_play_prompt()
		return
	_pira_mode = -1
	if not _play_local_card(_visible_seat,_selection,area):
		_refresh_local()

func _pick_counter_target(index: int, sid: int) -> void:
	if not _legal_targets(_visible_seat, index).has(sid):
		return
	if _local_hand(_visible_seat)[index] == OFFERING:
		_offering_pick = {"seat":_visible_seat,"index":index,"sid":sid}
		_refresh_local()
	else:
		_play_local_card(_visible_seat, index, sid)

func _layout_response_chrome() -> void:
	var wing := _landscape_extra * 0.5
	var preview := _stack_hud.visible and _stack_hud.has_card_face()
	_stack_hud.position = Vector2(1062.0 + wing, 72.0 if preview else 211.0)
	_round_status_hud.position = Vector2(135.0 - wing, 212.0) if preview else Vector2(1092.0 + wing, 117.0)
	_round_status_hud.scale = Vector2.ONE * (0.80 if preview else 1.0)
	_stack_hud.queue_redraw()

func _update_round_status() -> void:
	var turn := int(_opening._turn)
	var phase := ""
	if _winner >= 0:
		phase = "Partida encerrada"
	elif _checkpoint_presenting or _combat_busy:
		phase = "Checando controle"
	elif _online_sender.is_valid() and not _online_link:
		phase = "Reconectando…"
	var response := _seat_in_control() if not _pending_enter_target.is_empty() else _priority.offered_seat()
	_round_status_hud.present((turn + 1) >> 1, int(_opening._active), response, _hotseat and not _online_authority, phase, DisplayServer.get_name() != "headless")

func _update_combat_button() -> void:
	if not is_instance_valid(_combat_button):
		return
	_update_concede_button()
	_update_round_status()
	_stack_hud.sync(self)
	_layout_response_chrome()
	if _is_formation() and (_opening.is_mulligan() or _formation_discard_seat >= 0):
		_combat_button.disabled = true
		_combat_button.text = "MULLIGAN" if _opening.is_mulligan() else "DESCARTE"
		return
	if _winner >= 0:
		_combat_button.disabled = true
		_combat_button.text = ["VITÓRIA", "DERROTA", "EMPATE"][_winner]
		return
	if _checkpoint_presenting:
		_combat_button.disabled = true
		_combat_button.text = "CHECANDO CONTROLE"
		return
	if _formation_select:
		_combat_button.text = "CONFIRMAR BATALHA"
		_combat_button.disabled = _formation_attackers.is_empty() or not _can_move_now(_visible_seat)
		return
	var started: bool = not _opening.snapshot().players.is_empty()
	_combat_button.disabled = _combat_busy or (started and _winner >= 0)
	if _combat_busy:
		_combat_button.text = "CHECANDO CONTROLE"
	elif _priority.offered_seat() >= 0:
		_combat_button.text = "PASSAR"
		_combat_button.disabled = false
	elif started:
		_combat_button.text = "ENCERRAR TURNO" if _winner < 0 else ("VITÓRIA" if _winner == 0 else ("EMPATE" if _winner == 2 else "DERROTA"))
	else:
		_combat_button.text = "ENCERRAR TURNO"

	if _online_sender.is_valid() and (_seat_in_control() != 0 or not _online_link or _online_awaiting):
		_combat_button.disabled = true
		_combat_button.text = ("VEZ DO ADVERSÁRIO" if _seat_in_control() != 0 else "AGUARDANDO SERVIDOR") if _online_link else "RECONECTANDO..."
		return
	if _local_play:
		if _pending_enter_target.has("duel"):
			_combat_button.text = "NÃO BLOQUEAR"
			_combat_button.disabled = _visible_seat != _seat_in_control() or is_instance_valid(_handoff) or _animating_entry > 0
			return
		if _picking_marta_sacrifice() or _picking_esther():
			_combat_button.text = "CANCELAR"
			_combat_button.disabled = _combat_busy or is_instance_valid(_handoff) or _animating_entry > 0 or _resolving_card_fx
			return
		if _pending_enter_target.get("activation_pick") == FULGUR_EXECUTION:
			_combat_button.text = "CANCELAR" if _pending_enter_target.chosen.is_empty() else "CONFIRMAR"
			_combat_button.disabled = _combat_busy or is_instance_valid(_handoff) or _animating_entry > 0 or _resolving_card_fx
			return
		if _pending_enter_target.get("enter_action") == "captain_rally":
			_combat_button.text = "CONFIRMAR" if not _pending_enter_target.chosen.is_empty() else "PULAR BÔNUS"
			_combat_button.disabled = _combat_busy or is_instance_valid(_handoff) or _animating_entry > 0 or _resolving_card_fx
			return
		if _optional_constant_swap():
			_combat_button.text = "N\u00c3O TROCAR"
			_combat_button.disabled = _combat_busy or is_instance_valid(_handoff) or _animating_entry > 0 or _resolving_card_fx
			return
		var offered := _priority.offered_seat()
		var waiting := not _hotseat and (offered == 1 or (offered == -1 and _priority.active == 1 and _winner < 0))
		if waiting and not _combat_busy:
			_combat_button.text = "VEZ DO ADVERSÁRIO"
		_combat_button.disabled = _combat_button.disabled or waiting or is_instance_valid(_handoff) or _priority.combat_running or _animating_entry > 0 or _resolving_card_fx or not _pending_enter_target.is_empty()

func _optional_constant_swap() -> bool:
	return _pending_enter_target.get("move_action", "") == "swap_constant"

func _skip_constant_swap() -> bool:
	if not _optional_constant_swap():
		return false
	_pending_enter_target = {}
	_pump_priority()
	_refresh_local()
	_schedule_local_ai()
	return true

func _picking_marta_sacrifice() -> bool:
	return _pending_enter_target.get("activation_pick") == MARTA_POWER

func _picking_esther() -> bool:
	return _pending_enter_target.get("activation_pick") == ESTHER_READY

func _finish_enter_choice() -> bool:
	if _online_sender.is_valid():
		if _seat_in_control() != 0 or not (_optional_constant_swap() or _picking_marta_sacrifice() or _picking_esther() or _pending_enter_target.get("activation_pick") == FULGUR_EXECUTION or _pending_enter_target.get("enter_action") == "captain_rally"):
			return false
		return _submit_online("continue")
	if _pending_enter_target.get("activation_pick") == FULGUR_EXECUTION:
		var pick := _pending_enter_target
		_pending_enter_target = {}
		if not pick.chosen.is_empty():
			return _commit_fulgur_execution(pick.source, pick.chosen)
		_pump_priority()
		_refresh_local()
		_schedule_local_ai()
		return true
	if _picking_marta_sacrifice() or _picking_esther():
		_pending_enter_target = {}
		_pump_priority()
		_refresh_local()
		_schedule_local_ai()
		return true
	if _pending_enter_target.get("enter_action") == "captain_rally":
		var item := _pending_enter_target
		_pending_enter_target = {}
		if not item.chosen.is_empty():
			_queue_captain_rally(item)
		_pump_priority()
		_refresh_local()
		_schedule_local_ai()
		return true
	return _skip_constant_swap()

func _combat_button_pressed() -> void:
	if match_settings_open() or grave_browser_open():
		return
	if _is_formation() and (_opening.is_mulligan() or _formation_discard_seat >= 0):
		return
	if _formation_select:
		if not _combat_button.disabled:
			_commit_formation_battle(_visible_seat, _formation_attackers.duplicate())
		return
	if _pending_enter_target.has("duel"):
		if not _combat_button.disabled and _visible_seat == _seat_in_control():
			_finish_duel_block(_visible_seat)
		return
	_duel_mode = false
	if _online_sender.is_valid():
		if not _combat_button.disabled and _seat_in_control() == 0:
			_submit_online("continue")
		return
	if not is_instance_valid(_handoff) and _animating_entry == 0 and not _resolving_card_fx and _finish_enter_choice():
		return
	if not _play_prompt.is_empty() or _pira_mode >= 0 or is_instance_valid(_handoff) or _animating_entry > 0 or _resolving_card_fx or not _pending_enter_target.is_empty():
		return
	_selection = -1
	_move_source = Vector3i(-1, -1, -1)
	var offered := _priority.offered_seat()
	if offered >= 0:
		pass_response(offered)
		return
	if _opening.snapshot().players.is_empty():
		_load_combat_example()
	request_combat()

func _load_combat_example() -> void:
	_reset_graveyards()
	_combat_board.clear()
	_combat_life = [STARTING_LIFE, STARTING_LIFE]
	_winner = -1
	_render_combat_snapshot({}, _combat_life)
	# Local illustration of each animation type; not a deck or a match against another account.
	set_card_at(0, 0, 0, CardDB.card("irina_lancachamas"), 5)
	set_card_at(1, 0, 0, CardDB.card("lucien"), 3)
	set_card_at(0, 1, 1, CardDB.card("vael"), 2, {"rapidez": 1, "keywords": ["rapidez:1", "sobrepujanca"]})
	set_card_at(1, 1, 1, CardDB.card("isarelis"), 1, {"rapidez": 0, "keywords": []})
	set_card_at(0, Dominance.MIDDLE_FIELD, 1, CardDB.card("voltexz"), 3, {"keywords": []})
	set_card_at(1, Dominance.MIDDLE_FIELD, 0, CardDB.card("istrava_voz_do_pacto"), 2, {"keywords": []})

## The hand/cost/target layer supplies only actually legal response speeds (after its own validation).
func set_response_provider(provider: Callable) -> void:
	_response_provider = provider

func can_play_priority_card(side: int, speed: String) -> bool:
	return _priority.can_cast(side, speed)

func play_priority_card(side: int, speed: String, item: Dictionary) -> bool:
	if not _priority.play(side, speed, item):
		return false
	if item.has("paid_sacrifice"):
		_sacrifice_at(side, item.paid_sacrifice)
	if _local_play and item.has("id") and not item.has("activated_action"):
		_played_card_this_turn[side] = true
	if _local_play and side != _priority.active and speed in ["rapido", "instantaneo"] and not item.has("activated_action") and CardDB.card(String(item.get("id", ""))).get("type", "") == "spell":
		_queue_reactive_spell_cast(side)
	_pump_priority()
	return true

func queue_priority_trigger(item: Dictionary) -> void:
	_priority.queue_trigger(item)
	_pump_priority()

func _response_available(side: int) -> bool:
	if not _response_provider.is_valid():
		return false
	var speeds = _response_provider.call(side)
	if not speeds is Array:
		return false
	return speeds.any(func(speed): return _priority.can_cast(side, String(speed)))

func pass_response(side: int) -> bool:
	if not _consume_priority(side):
		return false
	_pump_priority()
	return true

func _consume_priority(side: int) -> bool:
	var outcome := _priority.pass_priority(side)
	if outcome.kind == "invalid":
		return false
	if outcome.kind == "resolved":
		stack_item_resolved.emit(outcome.item)
	return true

func request_combat() -> bool:
	if _combat_busy or _winner >= 0 or not _pending_enter_target.is_empty() or not _priority.request_combat():
		return false
	_pump_priority()
	return true

func _pump_priority() -> void:
	if _pumping_priority or _resolving_card_fx or not _pending_enter_target.is_empty():
		return
	_pumping_priority = true
	while _priority.offered_seat() >= 0:
		var seat := _priority.offered_seat()
		if _response_available(seat):
			_update_combat_button()
			_pumping_priority = false
			response_offered.emit(seat, not _priority.stack.is_empty())
			return
		if not _consume_priority(seat) or _resolving_card_fx or not _pending_enter_target.is_empty():
			break
	_pumping_priority = false
	if _resolving_card_fx or not _pending_enter_target.is_empty():
		_update_combat_button()
		return
	_drain_field_followups()
	if not _priority.stack.is_empty() or not _pending_enter_target.is_empty():
		return
	if _priority.begin_combat_if_ready():
		_end_priority_combat.call_deferred()
	else:
		_update_combat_button()

func _end_priority_combat() -> void:
	if not await end_turn():
		_priority.finish_combat(maxi(0, int(_opening.snapshot().active)))
		_update_combat_button()


func _create_hand_view() -> void:
	_opponent_hand = OpponentHand.new()
	_opponent_hand.name = "OpponentHand"
	_opponent_hand.position = Vector2(943, 0)
	_opponent_hand.size = Vector2(465, 62)
	_opponent_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_opponent_hand)
	_hand_view = LocalHandView.new()
	_hand_view.touch_layout = _use_mobile_table()
	_hand_view.size = STAGE_SIZE
	_hand_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_hand_view)
	_hand_view.card_inspected.connect(_on_hand_inspected)
	_hand_view.card_dragged.connect(_on_local_drag)
	_hand_view.card_released.connect(_on_local_release)
	_demo_hand_button = Button.new()
	_demo_hand_button.text = "TESTAR MÃO"
	_demo_hand_button.position = Vector2(48, 956)
	_demo_hand_button.size = Vector2(172, 48)
	_demo_hand_button.theme = UI.make()
	_demo_hand_button.pressed.connect(_load_hand_example)
	_canvas.add_child(_demo_hand_button)

func _load_hand_example() -> void:
	if _combat_busy:
		return
	var decks: Dictionary = preload("res://data/ucla35/prebuilts.json").data
	start_match(decks.farol.cards, decks.farol.domains, decks.brasa.cards, decks.brasa.domains, 1, 35)

func _on_hand_inspected(id: String, index: int) -> void:
	if is_instance_valid(_handoff):
		return
	hand_card_inspected.emit(id, index)
	var d := CardDB.card(id)
	var bonus := int(_carried_move_power[_visible_seat].get(id, 0)) if _visible_seat in [0, 1] else 0
	var power := _unit_power(d) + bonus if _local_play and d.get("type") == "unit" else -1
	var live := {"maximum_power": power} if bonus > 0 else {}
	if _local_play and _visible_seat in [0, 1]:
		live["effective_cost"] = _effective_card_cost(_visible_seat, id)
	open_card_overlay(id, power, live)

func _on_board_inspected(side: int, location: int, column: int) -> void:
	slot_inspected.emit(side, location, column)
	var slot := Vector3i(side, location, column)
	if is_instance_valid(_handoff) or not _play_prompt.is_empty() or _pira_mode >= 0:
		return
	var viewer := _visible_seat
	if _formation_select:
		_toggle_formation_attacker(slot)
		return
	if _pending_enter_target.has("duel"):
		if viewer == _seat_in_control() and _duel_blockers(_pending_enter_target.source).has(slot):
			_finish_duel_block(viewer, slot)
		return
	if _duel_mode:
		if slot.x == viewer and _declare_duel(slot):
			return
		_duel_mode = false
		_refresh_local()
		return
	if not _pending_enter_target.is_empty():
		_choose_enter_target(slot)
		return
	if _selection >= 0 and viewer >= 0:
		var hand := _local_hand(viewer)
		if slot.x == viewer and slot.y == Dominance.RESERVE and _selection < hand.size() and _auto_reserve_card(String(hand[_selection])):
			if _play_selected_into_reserve():
				return
		elif _request_local_play(viewer, _selection, slot):
			return
	if _move_source.x == viewer:
		if slot == _move_source:
			_move_source = Vector3i(-1, -1, -1)
			_refresh_local()
			return
		if _move_unit(_move_source, slot):
			return
	if _available_slot_ability(slot) != "":
		_inspect_slot(slot)
		return
	if side == viewer and _can_move_now(viewer) and not _local_move_targets(slot).is_empty():
		_selection = -1
		_move_source = slot
		_refresh_local()
		return
	_inspect_slot(slot)

func _inspect_slot(slot: Vector3i) -> bool:
	if is_instance_valid(_handoff):
		return false
	var unit: Dictionary = _combat_board.get(slot, {})
	if unit.is_empty():
		return false
	var id := _catalog_id(unit.definition)
	var rules_x := open_card_overlay(id, _current_power(_combat_board, slot), _unit_presentation(unit, FieldModifiers.power_bonus(_combat_board, slot, _field_rotation.active_effects)))
	var action := _available_slot_ability(slot)
	if not action.is_empty() and is_instance_valid(_card_overlay):
		var button := Button.new()
		button.name = "ActivateInspectedCreature"
		var cost := str(int(unit.definition.get("ucla35_activated", {}).get("cost", 0)))
		match action:
			OSSUARY_REVIVE:
				var cfg: Dictionary = unit.definition.ucla35_artifact_reanimate
				cost = "%d + %d de Durabilidade" % [cfg.cost, cfg.durability_cost]
			"serene_sacrifice":
				cost = "sacrifique esta Constante"
			MARTA_POWER, ESTHER_READY:
				cost = "sacrifique um aliado daqui"
		button.text = "Ativar (%s)" % cost
		button.theme_type_variation = &"PrimaryButton"
		button.position = Vector2(rules_x, INSPECT_ACTION_Y)
		button.custom_minimum_size = Vector2(520, 96)
		var sfx := get_node_or_null("/root/Sfx")
		if sfx != null:
			button.pressed.connect(sfx.play.bind("ui_click"))
		button.pressed.connect(func():
			if not is_same(_combat_board.get(slot), unit) or _available_slot_ability(slot) != action:
				close_card_overlay()
				return
			close_card_overlay()
			_activate_local_ability(slot.x, action, slot))
		_card_overlay.add_child(button)
		if _can_move_now(slot.x) and not _local_move_targets(slot).is_empty():
			var move_button := Button.new()
			move_button.text = "Mover criatura"
			move_button.position = Vector2(rules_x + 540.0, INSPECT_ACTION_Y)
			move_button.custom_minimum_size = Vector2(230, 96)
			move_button.pressed.connect(func():
				close_card_overlay()
				_selection = -1
				_move_source = slot
				_refresh_local())
			_card_overlay.add_child(move_button)
	return true

func _available_slot_ability(slot: Vector3i) -> String:
	if slot.x != _visible_seat or is_instance_valid(_handoff) or not _combat_board.has(slot):
		return ""
	if _ossuary_available(slot):
		return OSSUARY_REVIVE
	var action := String(_combat_board[slot].definition.get("ucla35_activated", {}).get("action", ""))
	return action if not action.is_empty() and _local_ability_source(slot.x, action, slot) == slot else ""

func _is_creature_at(slot: Variant) -> bool:
	return slot is Vector3i and _combat_board.has(slot) and _combat_board[slot].definition.get("type", "unit") != "artifact"

func _ossuary_choices(seat: int) -> Array[Dictionary]:
	return OssuaryRules.revival_choices(_graveyards[seat], _destroyed_grave_entries[seat], _is_formation())

func _ossuary_available(source: Vector3i) -> bool:
	if source.y != Dominance.RESERVE or not _combat_board.has(source) or not _can_move_now(source.x):
		return false
	var state: Dictionary = _combat_board[source]
	var config: Dictionary = state.definition.get("ucla35_artifact_reanimate", {})
	return not config.is_empty() and _available_momentum(source.x) >= int(config.cost) and int(state.live.get("durability", 0)) >= int(config.durability_cost) and _first_reserve_slot(source.x).x >= 0 and not _ossuary_choices(source.x).is_empty()

func _request_ossuary_revive(source: Vector3i) -> bool:
	if not _ossuary_available(source):
		return false
	if _online_sender.is_valid() and not _is_formation():
		return _submit_online("activate", {"ability":OSSUARY_REVIVE,"source":OnlineWire.encode_target(source)})
	var choices := _ossuary_choices(source.x)
	if not _is_formation():
		return _pay_ossuary_revive(source, int(choices[_summon_rng.randi_range(0, choices.size() - 1)].index))
	if not _hotseat and source.x == 1:
		choices.sort_custom(func(a: Dictionary,b: Dictionary): return int(a.cost) > int(b.cost))
		return _pay_ossuary_revive(source, int(choices[0].index))
	if not is_instance_valid(_ossuary_picker):
		var picker_script := load("res://scripts/ucla35/formation_revive_hud.gd") as Script
		if picker_script == null:
			return false
		_ossuary_picker = picker_script.new()
		_canvas.add_child(_ossuary_picker)
		_ossuary_picker.choice_requested.connect(_choose_ossuary_revive)
		_ossuary_picker.card_inspected.connect(func(id): open_card_overlay(id))
		_fit_modal_wings(_ossuary_picker)
	_ossuary_source = source
	_ossuary_picker.present(choices)
	return true

func _choose_ossuary_revive(index: int) -> void:
	var source := _ossuary_source
	_ossuary_source = Vector3i(-1, -1, -1)
	_ossuary_picker.dismiss()
	if index >= 0:
		if _online_sender.is_valid():
			_submit_online("ossuary35", {"source": OnlineWire.encode_target(source), "index":index})
		else:
			_pay_ossuary_revive(source, index)

func _pay_ossuary_revive(source: Vector3i, index: int) -> bool:
	if not _ossuary_available(source) or not _ossuary_choices(source.x).any(func(row): return int(row.index) == index):
		return false
	var artifact: Dictionary = _combat_board[source]
	var config: Dictionary = artifact.definition.ucla35_artifact_reanimate
	var cost := int(config.cost)
	var item := {"activated_action":OSSUARY_REVIVE,"id":_catalog_id(artifact.definition),"seat":source.x,"source":source,"paid_cost":cost,"grave_index":index,"revival_id":String(_graveyards[source.x][index])}
	_spend_local_momentum(source.x, cost)
	artifact.live.durability -= int(config.durability_cost)
	if int(artifact.live.durability) <= 0:
		var before := _combat_board.duplicate()
		_combat_board.erase(source)
		_record_combat_deaths(before,_combat_board)
	_render_combat_snapshot(_combat_board, [])
	return play_priority_card(source.x, String(config.speed), item)

func _resolve_ossuary_revive(item: Dictionary) -> void:
	var seat := int(item.seat)
	var index := int(item.grave_index)
	var id := String(item.revival_id)
	var landing := _first_reserve_slot(seat)
	if landing.x < 0 or index < 0 or index >= _graveyards[seat].size() or _graveyards[seat][index] != id:
		return
	if not _is_formation() and not _destroyed_grave_entries[seat].has(index):
		return
	var was_rebirth: bool = _destroyed_grave_entries[seat].has(index) and _pending_rebirth[seat].has(id) and _destroyed_grave_index(seat,id,true) == index
	if not _spawn_card_at(id, landing, _stage_pose(_slots[item.source]), true):
		return
	_remove_grave_entry(seat,index)
	if was_rebirth:
		_pending_rebirth[seat].erase(id)
	_refresh_graveyard(seat)
	_queue_allied_arrival(landing,CardDB.card(id))
	_queue_field_arrival(landing)
	_drain_field_followups()

func _is_formation() -> bool:
	return _match_format == "formation"

func _formation_control(board: Dictionary) -> Array:
	var effects := _power_field_effects()
	var values := Dominance.totals(board, effects)
	FieldModifiers.ignore_lowest(values, board, effects)
	return values

func _update_formation_score(scored := -1) -> void:
	if _winner >= 0:
		_checkpoint_label.text = ""
	elif scored in [0, 1]:
		_checkpoint_label.text = "BATALHA DE FORMAÇÃO  ·  +1 ESTRELA"
	else:
		var a: Array = _formation_stars.pending_fields(0)
		var b: Array = _formation_stars.pending_fields(1)
		_checkpoint_label.text = "BATALHA DE FORMAÇÃO  ·  5 ESTRELAS" if a.is_empty() and b.is_empty() else "OCUPAÇÃO  ·  FIM DA RODADA"
		_checkpoint_label.tooltip_text = "Azul: %s\nVermelho: %s" % [_formation_field_names(a), _formation_field_names(b)]
		_checkpoint_label.mouse_filter = Control.MOUSE_FILTER_PASS
		_checkpoint_label.add_theme_color_override("font_color", UI.GOLD_LIGHT)
		_star_board.set_at_stake(0 if not a.is_empty() else (1 if not b.is_empty() else -1))
	var totals := _formation_control(_combat_board)
	_set_field_scorepoints(totals, Dominance.totals(_combat_board, _power_field_effects(), false))

func _formation_field_names(fields: Array) -> String:
	var labels := PackedStringArray()
	for field: int in fields:
		labels.append(["Esquerda", "Direita", "Centro"][field])
	return " e ".join(labels) if not labels.is_empty() else "sem Ocupação em disputa"

func _formation_defenders(seat: int, field: int) -> Array[Vector3i]:
	var defenders: Array[Vector3i] = []
	for column in FieldModifiers.zone_capacity(field):
		var slot := Vector3i(1 - seat, field, column)
		if _combat_board.has(slot):
			defenders.append(slot)
	return defenders

func _formation_candidates(seat: int) -> Array[Vector3i]:
	var choices: Array[Vector3i] = []
	if not _is_formation() or not _can_move_now(seat) or _formation_turn == _opening._turn:
		return choices
	for field in Dominance.FRONT_COUNT:
		if _formation_defenders(seat, field).is_empty():
			continue
		for column in FieldModifiers.zone_capacity(field):
			var slot := Vector3i(seat, field, column)
			if _duel_ready(slot):
				choices.append(slot)
	return choices

func _toggle_formation_attacker(slot: Vector3i) -> void:
	if not slot in _formation_candidates(_visible_seat) or (not _formation_attackers.is_empty() and slot.y != _formation_attackers[0].y):
		return
	if slot in _formation_attackers:
		_formation_attackers.erase(slot)
	else:
		_formation_attackers.append(slot)
	_refresh_local()

func _formation_preview(picks: Array[Vector3i] = []) -> Dictionary:
	var attackers := _formation_attackers if picks.is_empty() else picks
	if attackers.is_empty():
		return {}
	var seat := attackers[0].x
	return FormationCombat.preview(_combat_board, attackers, _formation_defenders(seat, attackers[0].y), _power_field_effects(), [_ward_can_save(0, true), _ward_can_save(1, true)], _field_damage_spent)

func _clear_formation_selection() -> void:
	_formation_select = false
	_formation_attackers.clear()
	_update_formation_badges()

func _update_formation_badges() -> void:
	for badge in _formation_badges:
		badge.hide()
		badge.queue_free()
	_formation_badges.clear()
	if not _formation_select or _formation_attackers.is_empty():
		return
	var preview := _formation_preview()
	for hit: Dictionary in preview.get("hits", []):
		var target: Vector3i = hit.target
		var card: Control = _slots[target]
		var at := _stage_pose(card)
		var amount := int(hit.get("damage", 0))
		var value := "−%d%s" % [amount, " · cai" if hit.get("destroyed", false) else ""]
		var badge := _label(value, at.c + Vector2(-52, -27), 104, 24, Color("#ffd5bf"), "heavy", HORIZONTAL_ALIGNMENT_CENTER)
		badge.z_index = 27
		badge.add_theme_color_override("font_outline_color", Color("#170b15"))
		badge.add_theme_constant_override("outline_size", 9)
		_formation_badges.append(badge)

func _commit_formation_battle(seat: int, attackers: Array[Vector3i]) -> bool:
	var choices := _formation_candidates(seat)
	if not _is_formation() or attackers.is_empty():
		return false
	var field := attackers[0].y
	var unique := {}
	for slot in attackers:
		if slot.y != field or not slot in choices or unique.has(slot):
			return false
		unique[slot] = true
	if _online_sender.is_valid():
		return _submit_online("battle35", {"attackers": attackers.map(OnlineWire.encode_target)})
	var old := _combat_board
	var before := _formation_control(old)
	var projected := _formation_preview(attackers)
	_formation_turn = _opening._turn
	_clear_formation_selection()
	_render_combat_snapshot(old, [])
	var arena: Control = _field_arenas[field]
	if DisplayServer.get_name() != "headless":
		_combat_busy = true
		_refresh_local()
		var pulse := create_tween()
		pulse.tween_property(arena, "self_modulate", Color("#ffe1a8"), 0.14)
		pulse.tween_property(arena, "self_modulate", Color.WHITE, 0.24)
		await get_tree().create_timer(0.22).timeout
		if not is_inside_tree():
			return false
		_combat_busy = false
	_combat_board = projected.board
	for side in 2:
		if projected.wards_spent[side]:
			_spend_survival_ward(side)
		if projected.damage_reduction_spent[side]:
			_field_damage_spent[side] = true
	var after := _formation_control(_combat_board)
	var award := _formation_stars.conquest(_stars, seat, field, before, after, _opening._turn, _star_block_through_round[seat] == ((_opening._turn + 1) >> 1))
	_stars = award.stars
	_winner = award.winner
	_record_combat_deaths(old, _combat_board)
	_show_strike_impact(projected.hits, [])
	_render_combat_snapshot(_combat_board, [])
	_pump_priority()
	_refresh_local()
	if award.scorer >= 0:
		_update_dominance_hud(award.scorer)
	if _winner >= 0:
		combat_finished.emit(_winner)
	else:
		_schedule_local_ai()
	return true

func _ai_formation_battle() -> bool:
	var all := _formation_candidates(1)
	var before := _formation_control(_combat_board)
	var best := 1.8
	var selected: Array[Vector3i] = []
	for field in Dominance.FRONT_COUNT:
		var local: Array[Vector3i] = []
		local.assign(all.filter(func(slot): return slot.y == field))
		if local.is_empty():
			continue
		var plans: Array = [local]
		for slot in local:
			var singleton: Array[Vector3i] = [slot]
			plans.append(singleton)
		for picks: Array[Vector3i] in plans:
			var preview := _formation_preview(picks)
			var after := _formation_control(preview.board)
			var value := _field_pressure(after) - _field_pressure(before)
			for hit in preview.hits:
				var target: Vector3i = hit.target
				var weight := 1.0 if target.x == 0 else -1.18
				value += weight * (float(hit.damage) * 0.30 + (2.0 if hit.destroyed else 0.0))
			if before[field][0] > before[field][1] and after[field][1] > after[field][0] and not _formation_stars.has_conquered(1, field):
				value += 5.0
			if value > best:
				best = value
				selected.assign(picks)
	if selected.is_empty():
		return false
	_commit_formation_battle(1, selected)
	return true

func _duel_ready(slot: Vector3i) -> bool:
	if slot.y < 0 or slot.y >= Dominance.FRONT_COUNT or not _combat_board.has(slot):
		return false
	var live: Dictionary = _combat_board[slot].live
	return not bool(live.get("summoning_sick", false)) and not bool(live.get("exhausted", false)) and not FieldModifiers.constant_value(_combat_board[slot], "ucla35_duel_role_lock")

func _can_duel(source: Vector3i) -> bool:
	if _is_formation():
		return false
	if not _can_move_now(source.x) or _duel_turn == _opening._turn or not _duel_ready(source):
		return false
	var opponent := Vector3i(1 - source.x, source.y, source.z)
	var unit: Dictionary = _combat_board.get(opponent, {})
	var keywords: Array = unit.get("live", {}).get("keywords", unit.get("definition", {}).get("keywords", []))
	return not unit.is_empty() and "inalcancavel" not in keywords

func _duel_attackers(seat: int) -> Array[Vector3i]:
	var actors: Array[Vector3i] = []
	if _can_move_now(seat) and _duel_turn != _opening._turn:
		for slot: Vector3i in _combat_board:
			if slot.x == seat and _can_duel(slot):
				actors.append(slot)
	return actors

func _duel_blockers(defender: Vector3i) -> Array[Vector3i]:
	var actors: Array[Vector3i] = []
	for column in FieldModifiers.zone_capacity(defender.y):
		var slot := Vector3i(defender.x, defender.y, column)
		if absi(slot.z - defender.z) == 1 and _duel_ready(slot):
			actors.append(slot)
	return actors

func _duel_button_pressed() -> void:
	if is_instance_valid(_handoff):
		return
	if _is_formation():
		if _formation_select:
			_clear_formation_selection()
		elif not _formation_candidates(_visible_seat).is_empty():
			_selection = -1
			_clear_drag_ghost()
			_move_source = Vector3i(-1, -1, -1)
			_formation_select = true
		_refresh_local()
		return
	if _pending_enter_target.has("duel"):
		# The highlighted candidates are clickable directly; focus the first for keyboard play.
		var eligible := _duel_blockers(_pending_enter_target.source)
		if not eligible.is_empty():
			_duel_slot_button(eligible.front())
		return
	if _duel_attackers(_visible_seat).is_empty():
		return
	_selection = -1
	_move_source = Vector3i(-1,-1,-1)
	_duel_mode = not _duel_mode
	_refresh_local()

func _duel_slot_button(slot: Vector3i) -> void:
	# Choosing a highlighted card commits the block. Merely clicking BLOQUEAR doesn't pick for the player.
	_duel_button.tooltip_text = "Clique em um aliado destacado para bloquear."
	_turn_hint.text = "Escolha um aliado pronto na coluna vizinha."
	var view: Control = _slots[slot]
	if view.focus_mode != Control.FOCUS_NONE:
		view.grab_focus()

func _declare_duel(attacker: Vector3i) -> bool:
	if not _can_duel(attacker):
		return false
	if _online_sender.is_valid():
		return _submit_online("duel", {"source":OnlineWire.encode_target(attacker)})
	_duel_turn = _opening._turn
	_duel_mode = false
	_move_source = Vector3i(-1,-1,-1)
	_combat_board[attacker].live.exhausted = true
	var defender := Vector3i(1 - attacker.x, attacker.y, attacker.z)
	var choices := _duel_blockers(defender)
	if not choices.is_empty() and (defender.x == 0 or _hotseat or _online_authority):
		_pending_enter_target = {"duel":true, "source":defender, "origin":attacker}
		_render_combat_snapshot(_combat_board, [])
		_refresh_local()
		return true
	var block := defender
	if not choices.is_empty():
		var best := _duel_trade_value(attacker, defender)
		for candidate in choices:
			var value := _duel_trade_value(attacker, candidate) + 0.5
			if value < best:
				best = value
				block = candidate
	_resolve_duel(attacker, defender, block)
	return true

func _finish_duel_block(seat: int, blocker := Vector3i(-1,-1,-1)) -> bool:
	if not _pending_enter_target.has("duel") or _seat_in_control() != seat:
		return false
	var defender: Vector3i = _pending_enter_target.source
	if blocker.x >= 0 and not _duel_blockers(defender).has(blocker):
		return false
	if _online_sender.is_valid():
		return seat == 0 and _submit_online("duel_block", {"target":OnlineWire.encode_target(blocker) if blocker.x >= 0 else -1})
	var attacker: Vector3i = _pending_enter_target.origin
	_pending_enter_target = {}
	_resolve_duel(attacker, defender, blocker if blocker.x >= 0 else defender)
	return true

func _resolve_duel(attacker: Vector3i, original: Vector3i, defender: Vector3i) -> void:
	if defender != original:
		_combat_board[defender].live.exhausted = true
	if _online_authority:
		_online_public_fx.append({"id":_catalog_id(_combat_board[attacker].definition),"seat":attacker.x,"trigger":"battlefield_duel","source":attacker,"targets":[original,defender],"event":{}})
	elif DisplayServer.get_name() != "headless":
		_combat_busy = true
		_refresh_local()
		await _animate_duel_native(attacker, original, defender)
		if not is_inside_tree():
			return
		_combat_busy = false
	_resolve_local_fight(attacker, defender)
	_render_combat_snapshot(_combat_board, [])
	_pump_priority()
	_refresh_local()
	_schedule_local_ai()

func _animate_duel_native(attacker: Vector3i, original: Vector3i, defender: Vector3i, views := {}) -> void:
	var blocker: Control = views.get(defender, _slots.get(defender))
	var challenged: Control = views.get(original, _slots.get(original))
	var swap := original != defender and is_instance_valid(blocker) and is_instance_valid(challenged)
	var blocker_home := Vector2.ZERO
	var challenged_home := Vector2.ZERO
	var blocker_z := 0
	var challenged_z := 0
	if swap:
		blocker_home = blocker.position
		challenged_home = challenged.position
		blocker_z = blocker.z_index
		challenged_z = challenged.z_index
		blocker.z_index = 23
		challenged.z_index = 20
		var delta := _combat_position(original, views).x - _combat_position(defender, views).x
		await _slide_duel_swap(blocker, challenged, blocker_home + Vector2(delta, 0), challenged_home - Vector2(delta, 0))
	await _replay_combat_hit({"strikes":[{"source":attacker,"target":defender,"damage":0},{"source":defender,"target":attacker,"damage":0}]}, views)
	if swap:
		await _slide_duel_swap(blocker, challenged, blocker_home, challenged_home)
		blocker.z_index = blocker_z
		challenged.z_index = challenged_z

func _slide_duel_swap(blocker: Control, challenged: Control, blocker_end: Vector2, challenged_end: Vector2) -> void:
	var duration := 0.025 if DisplayServer.get_name() == "headless" else 0.32
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(blocker,"position",blocker_end,duration)
	tween.tween_property(challenged,"position",challenged_end,duration)
	await tween.finished

func _duel_trade_value(attacker: Vector3i, defender: Vector3i) -> float:
	var projected := _combat_board.duplicate(true)
	var first_power := _current_power(_combat_board, attacker)
	var second_power := _current_power(_combat_board, defender)
	var first := Dominance.deal_effect_damage(projected, defender, first_power, _ward_can_save(defender.x, true), FieldModifiers.power_bonus(_combat_board, defender, _field_rotation.active_effects), true, not FieldModifiers.is_protected(defender, _field_rotation.active_effects, _combat_board, true), true)
	var second := Dominance.deal_effect_damage(projected, attacker, second_power, _ward_can_save(attacker.x, true), FieldModifiers.power_bonus(_combat_board, attacker, _field_rotation.active_effects), true, not FieldModifiers.is_protected(attacker, _field_rotation.active_effects, _combat_board, true), true)
	return float(int(first.damage) - int(second.damage)) * 0.65 + (2.5 if not projected.has(defender) else 0.0) - (3.0 if not projected.has(attacker) else 0.0)

func _ai_duel() -> bool:
	var best := 1.2
	var chosen := Vector3i(-1,-1,-1)
	for attacker in _duel_attackers(1):
		var defender := Vector3i(0,attacker.y,attacker.z)
		var value := _duel_trade_value(attacker, defender)
		for alternative in _duel_blockers(defender):
			value = minf(value, _duel_trade_value(attacker, alternative))
		if value > best:
			best = value
			chosen = attacker
	return chosen.x >= 0 and _declare_duel(chosen)

func _can_move_now(seat: int) -> bool:
	if _checkpoint_presenting or (_is_formation() and (_opening.is_mulligan() or _formation_discard_seat >= 0)):
		return false
	if _online_sender.is_valid() and (seat != 0 or not _online_link or _online_awaiting):
		return false
	return _local_play and seat == _priority.active and not _combat_busy and _winner < 0 and _animating_entry == 0 and not _resolving_card_fx and _pending_enter_target.is_empty() and _priority.can_cast(seat, "lento")

func _local_move_targets(source: Vector3i) -> Array[Vector3i]:
	if source.x < 0 or source.x > 1:
		return []
	if _is_formation() and _combat_board.has(source):
		var actor: Dictionary = _combat_board[source]
		if _catalog_id(actor.definition) == "jeff" and (source.y < Dominance.FRONT_COUNT or bool(actor.live.get("formation_jeff_anchored", false))):
			return []
	var effects := _field_rotation.active_effects
	var budget := _available_momentum(source.x)
	return Dominance.move_targets(_combat_board, source, effects).filter(func(target: Vector3i): return FieldModifiers.move_cost(target, effects) <= budget)

func _move_unit(source: Vector3i, target: Vector3i) -> bool:
	if not _can_move_now(source.x) or not _slots.has(target) or not _local_move_targets(source).has(target):
		return false
	if _online_sender.is_valid():
		return _submit_online("move",{"source":OnlineWire.encode_target(source),"target":OnlineWire.encode_target(target)})
	var origin := _stage_pose(_slots[source])
	var dominated_before := false
	if target.y < Dominance.FRONT_COUNT:
		var previous: Array = Dominance.totals(_combat_board, _power_field_effects())[target.y]
		dominated_before = previous[source.x] > previous[1 - source.x]
	var free_retreat := FieldModifiers.free_retreat(source, target, _field_rotation.active_effects, _field_retreat_spent)
	if not Dominance.move_unit(_combat_board, source, target, _field_rotation.active_effects):
		return false
	var toll := FieldModifiers.move_cost(target, _field_rotation.active_effects)
	_spend_local_momentum(source.x, toll)
	if free_retreat:
		_combat_board[target].live.erase("exhausted")
		_field_retreat_spent[source.x] = true
	_move_source = Vector3i(-1, -1, -1)
	var d: Dictionary = _combat_board[target].definition
	_render_combat_snapshot(_combat_board, [])
	_play_ucla1_entry(_catalog_id(d), d, origin, _slots[target])
	_queue_on_move(source, target, dominated_before)
	_refresh_local()
	return true

func _catalog_id(definition: Dictionary) -> String:
	var catalog: Dictionary = CardDB.data()["cards"]
	var id := String(definition.get("_ucla35_id", definition.get("id", "")))
	if catalog.has(id):
		return id
	var title := String(definition.get("name", ""))
	for key in catalog:
		if not title.is_empty() and catalog[key].get("name", "") == title:
			return String(key)
	return ""

func _new_inspection_overlay(dismissible := true) -> ColorRect:
	close_card_overlay()
	_hand_view._set_hover(-1, false)
	_hand_view.interaction_enabled = false
	var overlay := ColorRect.new()
	overlay.size = STAGE_SIZE
	overlay.color = Color(0, 0, 0, 0.82)
	overlay.theme = UITheme.make()
	overlay.z_index = 45
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	if dismissible:
		overlay.gui_input.connect(func(e: InputEvent):
			if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
				overlay.accept_event()
				close_card_overlay())
	_canvas.add_child(overlay)
	_fit_modal_wings(overlay, dismissible)
	_card_overlay = overlay
	_update_aim_arrow(get_global_mouse_position())
	return overlay

func open_card_overlay(id: String, power: int = -1, live: Dictionary = {}) -> float:
	if not CardDB.data()["cards"].has(id):
		return -1.0
	var overlay := _new_inspection_overlay()
	var card := BoardCard.new()
	card.name = "UCLA35InspectFace"
	var raw := CardDB.card(id).merged({"id":id},true)
	var definition := FormatCardText.definition(raw, _match_format)
	if _is_formation() and definition.get("text","") != raw.get("text",""):
		live = live.duplicate(true)
		var over: Dictionary = live.get("over", {})
		over["text"] = definition.text
		live["over"] = over
	if power < 0:
		definition["hide_unassigned_power"] = not definition.has("power")
	var rules_x := StandardCardOverlay.build(overlay, STAGE_SIZE.x, id, live, -1, "", 0, {}, false, false,
		func(card_scale: float) -> Control:
			card.size = Vector2(120, 170) * card_scale
			return card)
	card.present(definition, int(definition.get("power", 0)) if power < 0 else power, 0, live)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in overlay.get_children():
		if child is RichTextLabel:
			child.mouse_filter = Control.MOUSE_FILTER_STOP
			child.scroll_active = true
	_add_close_button(overlay)
	return rules_x

func _add_close_button(overlay: Control) -> void:
	var button := Button.new()
	button.text = "FECHAR"
	button.position = Vector2(1195, 48)
	button.size = Vector2(190, 62)
	button.pressed.connect(close_card_overlay)
	overlay.add_child(button)

func close_card_overlay() -> void:
	_play_prompt = ""
	if is_instance_valid(_card_overlay):
		_canvas.remove_child(_card_overlay)
		_card_overlay.queue_free()
		_card_overlay = null
	if is_instance_valid(_hand_view):
		_hand_view.interaction_enabled = not is_instance_valid(_handoff) and not grave_browser_open() and not match_settings_open()
	if grave_browser_open():
		_grave_browser.viewer_inspecting = false

func _unhandled_key_input(event: InputEvent) -> void:
	if grave_browser_open() and event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_card_overlay):
			close_card_overlay()
		else:
			_close_grave_browser()
		get_viewport().set_input_as_handled()
		return
	if match_settings_open():
		if event.is_action_pressed("ui_cancel"):
			_close_match_settings()
			get_viewport().set_input_as_handled()
		return
	if _formation_select and event.is_action_pressed("ui_cancel"):
		_clear_formation_selection()
		_refresh_local()
		get_viewport().set_input_as_handled()
		return
	if _duel_mode and event.is_action_pressed("ui_cancel"):
		_duel_mode = false
		_refresh_local()
		get_viewport().set_input_as_handled()
		return
	if (not _play_prompt.is_empty() or _pira_mode >= 0) and event.is_action_pressed("ui_cancel"):
		_cancel_play_prompt()
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(_card_overlay) and not is_instance_valid(_handoff) and event.is_action_pressed("ui_cancel") and _finish_enter_choice():
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(_card_overlay) and (_selection >= 0 or _move_source.x >= 0) and event.is_action_pressed("ui_cancel"):
		_selection = -1
		_move_source = Vector3i(-1, -1, -1)
		_refresh_local()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_card_overlay) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_card_overlay()

## After start_match(). The default retains the one-human-versus-AI mode.
func enable_local_play(hotseat := false) -> void:
	if _local_play:
		return
	_local_play = true
	_hotseat = hotseat
	_update_dominance_hud()
	_visible_seat = -1 if hotseat else 0
	_hand_view.enable_power_preview()
	_selection = -1
	_filled = [STARTING_MOMENTUM, STARTING_MOMENTUM]
	_max_orbs = [STARTING_MOMENTUM, STARTING_MOMENTUM]
	_temp_orbs = [0, 0]
	_battery = [0, 0]
	_started_own_turn = [false, false]
	_response_provider = _response_speeds
	stack_item_resolved.connect(_resolve_local_card)
	response_offered.connect(_local_response_offered)
	combat_finished.connect(_schedule_local_ai)
	if not hotseat and not _online_sender.is_valid():
		var ai_resume := Timer.new()
		ai_resume.name = "LocalAIResume"
		ai_resume.wait_time = 0.75
		ai_resume.timeout.connect(_schedule_local_ai)
		add_child(ai_resume)
		ai_resume.start()
	if _is_formation() and _opening.is_mulligan():
		_prepare_formation_opening()
		_refresh_local()
	else:
		_begin_local_turn()

func _prepare_formation_opening() -> void:
	if not is_instance_valid(_formation_mulligan_hud):
		_formation_mulligan_hud = preload("res://scripts/ucla35/formation_mulligan_hud.gd").new()
		_formation_mulligan_hud.position = Vector2(1168.0 + _landscape_extra * 0.5, 772)
		_formation_mulligan_hud.z_index = 29
		_formation_mulligan_hud.decision_requested.connect(_choose_formation_mulligan)
		_canvas.add_child(_formation_mulligan_hud)
	if not _online_authority and not _online_sender.is_valid() and not _hotseat and _opening.can_decide_mulligan(1):
		var cheap := _local_hand(1).filter(func(id): return CardDB.card(id).get("type", "") == "unit" and _card_cost(id) <= 3)
		_opening.choose_mulligan(1, cheap.is_empty())

func _choose_formation_mulligan(seat: int, redraw: bool) -> void:
	if not _is_formation() or seat != _visible_seat:
		return
	if _online_sender.is_valid():
		if _opening.can_decide_mulligan(seat):
			_submit_online("mulligan35", {"redraw":redraw})
	else:
		_apply_formation_mulligan(seat, redraw)

func _apply_formation_mulligan(seat: int, redraw: bool) -> bool:
	if not _is_formation() or not _opening.choose_mulligan(seat, redraw):
		return false
	if _opening.is_mulligan():
		_refresh_local()
	else:
		_formation_mulligan_hud.dismiss()
		_priority.reset(_opening._active)
		_begin_local_turn()
	return true

func _formation_opening_seat() -> int:
	for seat in 2:
		if _opening.can_decide_mulligan(seat):
			return seat
	return -1

func _sync_formation_prompts() -> void:
	if not _is_formation():
		return
	if is_instance_valid(_formation_mulligan_hud):
		if _opening.is_mulligan() and (_opening.can_decide_mulligan(_visible_seat) if _online_sender.is_valid() else _visible_seat == _formation_opening_seat()) and not is_instance_valid(_handoff):
			_formation_mulligan_hud.present(_visible_seat, _local_hand(_visible_seat).size())
		else:
			_formation_mulligan_hud.dismiss()
	if _formation_discard_seat < 0 or _visible_seat != _formation_discard_seat or is_instance_valid(_handoff):
		if is_instance_valid(_formation_discard_hud):
			_formation_discard_hud.dismiss()
		return
	if not is_instance_valid(_formation_discard_hud):
		var script := load("res://scripts/ucla35/formation_discard_hud.gd") as Script
		if script == null:
			return
		_formation_discard_hud = script.new()
		_formation_discard_hud.z_index = 44
		_formation_discard_hud.discard_requested.connect(_choose_formation_discard)
		_formation_discard_hud.card_inspected.connect(func(id): open_card_overlay(id))
		_canvas.add_child(_formation_discard_hud)
		_fit_modal_wings(_formation_discard_hud)
	_formation_discard_hud.present(_formation_discard_seat, _local_hand(_formation_discard_seat), _opening.excess_cards(_formation_discard_seat))

func _discard_formation_ai(seat: int) -> void:
	var hand := _local_hand(seat)
	var rank: Array[int] = []
	for i in hand.size():
		rank.append(i)
	rank.sort_custom(func(a, b): return _card_cost(String(hand[a])) > _card_cost(String(hand[b])))
	_record_formation_discard(seat, rank.slice(0, _opening.excess_cards(seat)))

func _record_formation_discard(seat: int, indices: Array) -> bool:
	var discarded := _opening.discard_excess(seat, indices)
	if discarded.is_empty():
		return false
	_graveyards[seat].append_array(discarded)
	_refresh_graveyard(seat)
	return true

func _choose_formation_discard(seat: int, indices: Array) -> void:
	if not _is_formation() or seat != _formation_discard_seat or seat != _visible_seat:
		return
	if _online_sender.is_valid():
		_submit_online("discard35", {"indices":indices})
	else:
		_apply_formation_discard(seat,indices)

func _apply_formation_discard(seat: int, indices: Array) -> bool:
	if not _is_formation() or seat != _formation_discard_seat or not _record_formation_discard(seat, indices):
		return false
	_formation_discard_seat = -1
	if is_instance_valid(_formation_discard_hud):
		_formation_discard_hud.dismiss()
	_end_priority_combat.call_deferred()
	return true

func _seat_in_control() -> int:
	if _is_formation():
		if _formation_discard_seat >= 0:
			return _formation_discard_seat
		if _opening.is_mulligan():
			return _formation_opening_seat()
	if not _pending_enter_target.is_empty():
		return int(_pending_enter_target.source.x)
	var offered := _priority.offered_seat()
	return offered if offered >= 0 else _priority.active

func _render_hotseat_hands() -> void:
	if _visible_seat < 0 or _visible_seat != _seat_in_control() or is_instance_valid(_handoff):
		_hand_view.show_hand([])
		_opponent_hand.show_count(0)
	else:
		_hand_view.show_hand(_local_hand(_visible_seat), _carried_move_power[_visible_seat], _hand_cost_overrides(_visible_seat))
		_opponent_hand.show_count(_local_hand(1 - _visible_seat).size())

func _sync_hotseat() -> void:
	var seat := _seat_in_control()
	if _winner >= 0:
		return
	if _visible_seat == seat and not is_instance_valid(_handoff):
		_render_hotseat_hands()
		return
	_close_match_settings(false)
	_close_grave_browser()
	_visible_seat = -1
	_selection = -1
	_pira_mode = -1
	_refresh_pira_zone_picker()
	_move_source = Vector3i(-1, -1, -1)
	_clear_drag_ghost()
	close_card_overlay()
	_hand_view._pressed = -1
	_hand_view._dragging = false
	_hand_view.interaction_enabled = false
	_render_hotseat_hands()
	if not is_instance_valid(_handoff):
		_handoff = ColorRect.new()
		_handoff.name = "HotseatHandoff"
		_handoff.color = Color("#10111a")
		_handoff.size = STAGE_SIZE
		_handoff.z_index = 90
		_handoff.mouse_filter = Control.MOUSE_FILTER_STOP
		_handoff.theme = UITheme.make()
		_canvas.add_child(_handoff)
		_fit_modal_wings(_handoff)
		var center := CenterContainer.new()
		center.size = STAGE_SIZE
		_handoff.add_child(center)
		var choices := VBoxContainer.new()
		choices.custom_minimum_size.x = 360
		choices.add_theme_constant_override("separation", 22)
		center.add_child(choices)
		_handoff_label = Label.new()
		_handoff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_handoff_label.add_theme_font_size_override("font_size", 34)
		choices.add_child(_handoff_label)
		var reveal := Button.new()
		reveal.name = "RevealHotseatHand"
		reveal.text = "MOSTRAR MINHA MÃO"
		reveal.custom_minimum_size.y = 58
		reveal.theme_type_variation = "PrimaryButton"
		reveal.pressed.connect(_accept_hotseat_handoff)
		choices.add_child(reveal)
	_handoff_label.text = "Passe para o Jogador %d" % (seat + 1)

func _accept_hotseat_handoff() -> void:
	if not is_instance_valid(_handoff):
		return
	_canvas.remove_child(_handoff)
	_handoff.queue_free()
	_handoff = null
	_handoff_label = null
	_visible_seat = _seat_in_control()
	_hand_view.interaction_enabled = true
	_refresh_local()

func _advance_local_fields() -> void:
	var snapshot := _opening.snapshot()
	var turn := int(snapshot.turn)
	var changed_field := _field_rotation.advance(int(snapshot.active), (turn + 1) >> 1)
	if changed_field < 0:
		return
	_field_revealed(changed_field, turn)
	_update_field_location(changed_field, true)

func _field_revealed(zone: int, turn: int) -> void:
	_first_arrival_spent[zone] = [false, false]
	_full_lane_claimed[zone] = false
	for seat in 2:
		_full_lane_was[zone][seat] = FieldModifiers.count_on_side(_combat_board, seat, zone) == FieldModifiers.zone_capacity(zone)
	if _field_effect(zone) == "star_truce":
		var skipped := Dominance.next_checkpoint(turn, _skipped_star_rounds)
		if skipped > 0:
			_skipped_star_rounds.append(skipped)

func _check_first_full_draw(board: Dictionary) -> void:
	for zone in Dominance.MIDDLE_FIELD:
		if _field_effect(zone) != "first_full_draw" or _full_lane_claimed[zone]:
			continue
		var filled: Array[int] = []
		for seat in 2:
			var full := FieldModifiers.count_on_side(board, seat, zone) == FieldModifiers.zone_capacity(zone)
			if full and not _full_lane_was[zone][seat]:
				filled.append(seat)
			_full_lane_was[zone][seat] = full
		if not filled.is_empty():
			_full_lane_claimed[zone] = true
			if filled.size() == 1:
				_opening.draw(filled[0], 2)

func _try_grove_tigers(turn: int) -> Array[Vector3i]:
	var arrivals: Array[Vector3i] = []
	if turn != 9 or _tiger_grove_fired:
		return arrivals
	_tiger_grove_fired = true
	for zone in Dominance.MIDDLE_FIELD:
		if _field_effect(zone) != "tiger_grove":
			continue
		var origin := _stage_pose(_field_location_views[zone])
		for seat in 2:
			var free := _free_field_slots(seat).filter(func(slot): return slot.y == zone)
			if not free.is_empty():
				var landing: Vector3i = free[_summon_rng.randi_range(0, free.size() - 1)]
				if _spawn_tiger_at(landing, origin):
					arrivals.append(landing)
	return arrivals

func _begin_local_turn() -> void:
	_retreated_this_turn = [0, 0]
	var seat := _priority.active
	if int(_opening.snapshot().turn) > _entry_veto_through_turn[seat]:
		_entry_veto[seat] = 0
		_entry_veto_through_turn[seat] = 0
	_advance_local_fields()
	var tiger_arrivals := _try_grove_tigers(int(_opening.snapshot().turn))
	for slot: Vector3i in _combat_board:
		if slot.x == seat:
			var unit: Dictionary = _combat_board[slot]
			unit.live.erase("exhausted")
			unit.live.erase("summoning_sick")
	_resolve_rebirths(seat)
	_resolve_field_revivals(seat)
	_apply_local_field_maintenance(seat)
	_apply_contested_opponent_turn_growth(seat)
	_render_combat_snapshot(_combat_board, [])
	if _started_own_turn[seat]:
		# Only the unspent permanent orbs about to be refreshed are carried forward.
		var saved := int(_filled[seat])
		_battery[seat] = mini(BATTERY_CAP, int(_battery[seat]) + saved)
		if saved >= 2:
			_banked_momentum_turns[seat] += 1
		_max_orbs[seat] = mini(10, int(_max_orbs[seat]) + 1)
	_filled[seat] = _max_orbs[seat]
	_apply_turn_start_field_draw(seat)
	_started_own_turn[seat] = true
	for landing in tiger_arrivals:
		var tiger := CardDB.card(TIGER)
		_queue_allied_arrival(landing, tiger)
		_queue_field_arrival(landing)
	_drain_field_followups()
	_refresh_local()
	_schedule_local_ai()

func _apply_turn_start_field_draw(seat: int) -> void:
	for slot: Vector3i in _combat_board:
		if slot.x != seat or slot.y >= Dominance.FRONT_COUNT:
			continue
		var unit: Dictionary = _combat_board[slot]
		var effect: Dictionary = unit.definition.get("ucla35_turn_start_field_draw", {})
		if effect.is_empty() or int(_max_orbs[seat]) < int(effect.threshold):
			continue
		_opening.draw(seat, int(effect.amount))

func _apply_local_field_maintenance(seat: int) -> void:
	for slot: Vector3i in _combat_board:
		if slot.x != seat or slot.y >= Dominance.FRONT_COUNT:
			continue
		var unit: Dictionary = _combat_board[slot]
		var growth := int(unit.definition.get("ucla35_maintenance_field_growth", 0))
		if growth <= 0 or int(unit.damage) > 0 or int(unit.live.get("poison", 0)) > 0 or int(unit.live.get("bleeding", 0)) > 0:
			continue
		unit.power += growth
		if _online_authority or DisplayServer.get_name() != "headless":
			play_card_effect_fx(_catalog_id(unit.definition), "on_maintenance", slot, [slot], {"type":"buff"})

func _apply_contested_opponent_turn_growth(active: int) -> void:
	for slot: Vector3i in _combat_board:
		if slot.x == active or slot.y >= Dominance.FRONT_COUNT:
			continue
		var unit: Dictionary = _combat_board[slot]
		var growth := int(unit.definition.get("ucla35_opponent_turn_contested_growth", 0))
		if growth <= 0 or FieldModifiers.count_on_side(_combat_board, active, slot.y) == 0:
			continue
		unit.power += growth
		if _online_authority or DisplayServer.get_name() != "headless":
			play_card_effect_fx(_catalog_id(unit.definition), "on_opp_upkeep", slot, [slot], {"type":"buff"})

func _resolve_rebirths(seat: int) -> void:
	var waiting: Array = _pending_rebirth[seat]
	_pending_rebirth[seat] = []
	for id: String in waiting:
		var definition := CardDB.card(id).duplicate()
		definition["_ucla35_id"] = id
		for column in Dominance.CAPACITY:
			var slot := Vector3i(seat, Dominance.RESERVE, column)
			if _combat_board.has(slot):
				continue
			if _consume_entry_veto(seat, id):
				break
			if set_card_at(seat, Dominance.RESERVE, column, definition, _unit_power(definition), {"summoning_sick": true, "owner": seat}):
				var grave_index := _destroyed_grave_index(seat, id, true)
				if grave_index >= 0:
					_remove_grave_entry(seat, grave_index)
			break

func _opposite_slot(source: Vector3i) -> Vector3i:
	return Vector3i(1 - source.x, source.y, source.z)

func _queue_reactive_spell_cast(seat: int) -> void:
	for source: Vector3i in _battlefield_units():
		if source.x != seat:
			continue
		var owner_unit: Dictionary = _combat_board[source]
		var effect: Dictionary = owner_unit.definition.get("ucla35_on_spell_cast", {})
		var target := _opposite_slot(source)
		if effect.is_empty() or owner_unit.live.get("spell_cast_trigger_used", false) or not _combat_board.has(target):
			continue
		owner_unit.live["spell_cast_trigger_used"] = true
		_priority.queue_trigger({"position_action": effect.action, "source": source, "target": target, "target_id": _catalog_id(_combat_board[target].definition), "id": _catalog_id(owner_unit.definition), "amount": int(effect.amount)})

func _remove_grave_entry(seat: int, index: int) -> void:
	_graveyards[seat].remove_at(index)
	var shifted := {}
	for previous: int in _destroyed_grave_entries[seat]:
		if previous != index:
			shifted[previous - int(previous > index)] = true
	_destroyed_grave_entries[seat] = shifted
	for controller in 2:
		for entry: Dictionary in _pending_field_revivals[controller].duplicate():
			if int(entry.owner) != seat:
				continue
			if int(entry.index) == index:
				_pending_field_revivals[controller].erase(entry)
			elif int(entry.index) > index:
				entry.index -= 1

func _destroyed_grave_index(seat: int, id: String, oldest := false) -> int:
	var count: int = _graveyards[seat].size()
	var indices := range(count) if oldest else range(count - 1, -1, -1)
	for index in indices:
		if _destroyed_grave_entries[seat].has(index) and String(_graveyards[seat][index]) == id:
			return index
	return -1

func _last_destroyed_creature_index(seat: int) -> int:
	for index in range(_graveyards[seat].size() - 1, -1, -1):
		var card := CardDB.card(String(_graveyards[seat][index]))
		if card.get("type", "") == "unit" and not bool(card.get("ucla35_summon_only", false)):
			return index
	return -1

func _local_ability_source(seat: int, requested := "survival_ward", exact := Vector3i(-1,-1,-1)) -> Vector3i:
	var unavailable := Vector3i(-1, -1, -1)
	if not _local_play or seat < 0 or seat > 1 or _checkpoint_presenting or _combat_busy or _winner >= 0 or _animating_entry > 0 or _resolving_card_fx or not _pending_enter_target.is_empty():
		return unavailable
	if _online_sender.is_valid() and (seat != 0 or not _online_link or _online_awaiting):
		return unavailable
	if requested == "serene_sacrifice" and _serene_ward[seat]:
		return unavailable
	if requested == "survival_ward" and bool(_survival_wards[seat]):
		return unavailable
	for slot: Vector3i in _combat_board:
		if slot.x != seat or (exact.x >= 0 and slot != exact):
			continue
		var unit: Dictionary = _combat_board[slot]
		var ability: Dictionary = unit.definition.get("ucla35_activated", {})
		if ability.get("action", "") != requested:
			continue
		if requested == "serene_sacrifice":
			if not FieldModifiers.constant_value(unit, "ucla35_ally_indestructible"):
				continue
		elif requested not in [MARTA_POWER, ESTHER_READY] and (unit.live.get("exhausted", false) or unit.live.get("summoning_sick", false)):
			continue
		if requested == MARTA_POWER and _allies_in_zone(seat, slot.y, slot).is_empty():
			continue
		if requested == ESTHER_READY and (unit.live.get("esther_used_round", -1) == (_opening._turn >> 1) or _esther_sacrifices(slot).is_empty()):
			continue
		if requested == FULGUR_EXECUTION and (unit.live.get("fulgur_execution_used", false) or _fulgur_candidates(slot, []).is_empty()):
			continue
		if not _priority.can_cast(seat, String(ability.speed)):
			continue
		if requested == "push_opposite":
			var target := _opposite_slot(slot)
			if not FieldModifiers.is_middle_column(slot) or not Dominance.can_move_by_effect(_combat_board, target, _first_reserve_slot(target.x), _field_rotation.active_effects):
				continue
		if requested == "recover_last_destroyed" and (not FieldModifiers.is_middle_column(slot) or (not _is_formation() and _local_hand(seat).size() >= OpeningMatch.HAND_LIMIT) or _last_destroyed_creature_index(seat) < 0):
			continue
		if int(ability.cost) <= _available_momentum(seat):
			return slot
	return unavailable

func _activate_local_ability(seat: int, action := "survival_ward", exact := Vector3i(-1,-1,-1)) -> bool:
	if action == OSSUARY_REVIVE:
		return exact.x == seat and _request_ossuary_revive(exact)
	var source := _local_ability_source(seat, action, exact)
	if source.x < 0:
		return false
	if _online_sender.is_valid():
		return _submit_online("activate",{"ability":action,"source":OnlineWire.encode_target(source)})
	var unit: Dictionary = _combat_board[source]
	var ability: Dictionary = unit.definition.ucla35_activated
	if action in [MARTA_POWER, ESTHER_READY, FULGUR_EXECUTION]:
		_pending_enter_target = {"activation_pick":action, "source":source, "chosen":[]}
		_duel_mode = false
		_move_source = Vector3i(-1,-1,-1)
		_refresh_local()
		return true
	if action == "serene_sacrifice":
		unit.live["sacrificed_constant"] = "ucla35_ally_indestructible"
		unit.live.get("stolen_constant", {}).erase("ucla35_ally_indestructible")
		if unit.live.get("stolen_constant", {}).is_empty():
			unit.live.erase("stolen_constant")
			unit.live.erase("stolen_constant_from")
	else:
		unit.live["exhausted"] = true
	_spend_local_momentum(seat, int(ability.cost))
	_render_combat_snapshot(_combat_board, [])
	var item := {"activated_action": ability.action, "seat": seat, "source": source, "id": _catalog_id(unit.definition), "paid_cost": int(ability.cost)}
	if action == NAELTHOS_RENEWAL:
		_naelthos_activation_serial += 1
		unit.live["naelthos_renewal_serial"] = _naelthos_activation_serial
		item["source_serial"] = _naelthos_activation_serial
	if action == "push_opposite":
		var target := _opposite_slot(source)
		item["target"] = target
		item["target_id"] = _catalog_id(_combat_board[target].definition)
	var played := play_priority_card(seat, String(ability.speed), item)
	_refresh_local()
	# Some abilities resolve without an animation (for example, a push spent on Escudo).
	# There is no landing callback in that case to resume the AI.
	_schedule_local_ai()
	return played

func _response_speeds(seat: int) -> Array:
	var result: Array = []
	if _local_ability_source(seat).x >= 0 or _local_ability_source(seat, "serene_sacrifice").x >= 0 or _local_ability_source(seat, NAELTHOS_RENEWAL).x >= 0:
		result.append("instantaneo")
	if _local_ability_source(seat, FULGUR_EXECUTION).x >= 0:
		result.append("rapido")
	var hand := _local_hand(seat)
	for i in hand.size():
		if not _legal_targets(seat, i).is_empty():
			result.append(_card_speed(String(hand[i])))
	return result

func _local_hand(seat: int) -> Array:
	var players: Array = _opening.snapshot().players
	return players[seat].hand if not players.is_empty() else []

func _card_speed(id: String) -> String:
	return String(CardDB.card(id).get("speed", "lento"))

func _direct_spell_damage(id: String) -> int:
	for effect: Dictionary in CardDB.card(id).get("effects", []):
		if effect.get("trigger") == "on_play" and effect.get("action") == "damage":
			return _flat_damage(id, maxi(0, int(effect.get("amount", 0))))
	return 0

func _flat_damage(id: String, base: int) -> int:
	return FormationDamage.amount(_match_format, base, id, FormationDamage.FLAT)

func _card_cost(id: String) -> int:
	return int(CardDB.card(id).get("cost", 2 if id == "sentenca_do_badalo" else 0))

func _rush_cost(id: String) -> int:
	return clampi(int(CardDB.card(id).get("ucla35_rush_cost", 0)), 0, 3)

func _has_next_unit_deploy(seat: int) -> bool:
	return seat in [0, 1] and _priority.active == seat and _next_unit_deploy_turn[seat] == int(_opening.snapshot().turn)

func _incursion_zone(seat: int) -> int:
	if seat not in [0, 1] or _priority.active != seat:
		return -1
	var permit: Dictionary = _incursion_deploy[seat]
	return int(permit.zone) if int(permit.get("turn", -1)) == int(_opening.snapshot().turn) else -1

func _direct_deploy_rule(definition: Dictionary) -> String:
	var keywords: Array = definition.get("keywords", [])
	if "reforco" in keywords:
		return "ally_present"
	if "infiltracao" in keywords:
		return "enemy_control"
	return String(definition.get("ucla35_direct_deploy", ""))

func _update_deployment_hud() -> void:
	if not is_instance_valid(_deployment_hud):
		return
	var active := _visible_seat in [0,1] and _opening._turn > 0 and _priority.active == _visible_seat
	var available := _standard_deploy_available(_visible_seat)
	var meter := ("1/1" if available else "0/1") if active else "—"
	_deployment_hud.text = "DESTACAMENTO · " + meter
	_deployment_hud.add_theme_color_override("font_color", UI.GOLD_LIGHT if available else Color("#abb5c4"))

func _standard_deploy_available(seat: int) -> bool:
	return seat in [0, 1] and _opening._turn > 0 and _priority.active == seat and _standard_deploy_turn[seat] != _opening._turn

func _special_deploy_fronts(seat: int, definition: Dictionary) -> Array[int]:
	var fronts := Dominance.direct_deploy_fields(_combat_board, seat, _direct_deploy_rule(definition), _power_field_effects())
	if _has_next_unit_deploy(seat):
		for zone in Dominance.direct_deploy_fields(_combat_board, seat, "own_control", _power_field_effects()):
			if zone not in fronts:
				fronts.append(zone)
	var incursion := _incursion_zone(seat)
	if incursion >= 0 and incursion not in fronts:
		fronts.append(incursion)
	return fronts

func _direct_deploy_fronts(seat: int, definition: Dictionary) -> Array[int]:
	var fronts := _special_deploy_fronts(seat, definition)
	if _standard_deploy_available(seat):
		for zone in Dominance.direct_deploy_fields(_combat_board, seat, "own_control", _power_field_effects()):
			if zone not in fronts:
				fronts.append(zone)
	return fronts.filter(func(zone: int): return _zone_has_required_ally(seat, zone, definition))

func _zone_has_required_ally(seat: int, zone: int, definition: Dictionary) -> bool:
	return not bool(definition.get("ucla35_requires_ally_in_zone", false)) or not _allies_in_zone(seat, zone, Vector3i(-1,-1,-1)).is_empty()

func _auto_reserve_card(id: String) -> bool:
	var definition := CardDB.card(id)
	if definition.get("type", "") == "artifact" and definition.has("ucla35_artifact_reanimate"):
		return true
	if definition.get("type", "") != "unit" or not _direct_deploy_rule(definition).is_empty():
		return false
	if _has_next_unit_deploy(_visible_seat) or _incursion_zone(_visible_seat) >= 0 or _standard_deploy_available(_visible_seat):
		var direct := _direct_deploy_fronts(_visible_seat, definition)
		for slot: Vector3i in _free_field_slots(_visible_seat):
			if slot.y in direct:
				return false
	return true

func _can_choose_rush(seat: int, id: String) -> bool:
	return _rush_cost(id) > 0 and _card_cost(id) + _rush_cost(id) <= _available_momentum(seat)

func _play_selected_into_reserve() -> bool:
	if _visible_seat < 0 or _selection < 0:
		return false
	var hand := _local_hand(_visible_seat)
	if _selection >= hand.size() or not _auto_reserve_card(String(hand[_selection])):
		return false
	var slot := _first_reserve_slot(_visible_seat)
	return slot.x >= 0 and _request_local_play(_visible_seat, _selection, slot)

func _unit_power(d: Dictionary) -> int:
	# Temporary playtest baseline. Explicit 3.5 Power wins over migrated UCLA 1 stats.
	return maxi(0, int(d.power)) if d.has("power") else maxi(1, int(d.get("atk", 1)))

func _repulsion_tax(seat: int, target: Variant) -> int:
	return Dominance.repulsion_tax(_combat_board, seat, target)

func _available_momentum(seat: int, for_spell := false) -> int:
	return int(_filled[seat]) + int(_temp_orbs[seat]) + (int(_battery[seat]) if for_spell else 0)

func _gain_empty_orbs(seat: int, amount: int) -> void:
	_max_orbs[seat] = mini(10, int(_max_orbs[seat]) + amount)

func _spend_local_momentum(seat: int, cost: int, for_spell := false) -> void:
	var spent_temp := mini(cost, int(_temp_orbs[seat]))
	_temp_orbs[seat] -= spent_temp
	var remaining := cost - spent_temp
	if for_spell:
		var spent_battery := mini(remaining, int(_battery[seat]))
		_battery[seat] -= spent_battery
		remaining -= spent_battery
	_filled[seat] -= remaining

func _counter_extra(item: Dictionary, counter_id := NERAQA) -> int:
	if item.is_empty() or bool(item.get("uncounterable", false)):
		return -1
	var card := CardDB.card(String(item.get("id", "")))
	if item.has("activated_action"):
		if bool(card.get("ucla35_activated", {}).get("uncounterable", false)):
			return -1
	elif item.has("enter_action") or item.has("move_action") or item.has("position_action") or item.has("destroyed_action") or card.get("type", "") != "spell" or bool(card.get("uncounterable", false)):
		return -1
	var cost := int(item.get("paid_cost", card.get("ucla35_activated", {}).get("cost", 0) if item.has("activated_action") else card.get("cost", 0)))
	var rule: Dictionary = CardDB.card(counter_id).get("ucla35_counter", {})
	if int(rule.get("unless_pay", 0)) > 0:
		return 0
	return 0 if cost <= int(rule.get("max_cost", 4)) else int(rule.get("extra_cost", -1))

func _cancel_enemy_stack_item(owner: int, sid: int) -> void:
	var cancelled := _priority.remove_stack_item(sid)
	if not cancelled.is_empty() and not cancelled.has("activated_action"):
		_graveyards[owner].append(String(cancelled.get("id", "")))
		_refresh_graveyard(owner)

func _finish_counter_tax(seat: int, pay: bool) -> bool:
	if not _pending_enter_target.has("counter_tax") or _seat_in_control() != seat:
		return false
	var tax: int = _pending_enter_target.counter_tax
	if pay and _available_momentum(seat) < tax:
		return false
	if _online_sender.is_valid():
		return seat == 0 and _submit_online("counter_tax", {"pay":pay})
	var sid: int = _pending_enter_target.target
	_pending_enter_target = {}
	if pay:
		_spend_local_momentum(seat, tax)
	else:
		_cancel_enemy_stack_item(seat, sid)
	_pump_priority()
	_refresh_local()
	return true

func _counter_targets(seat: int, counter_id := NERAQA) -> Array:
	var targets: Array = []
	for i in range(_priority.stack.size() - 1, -1, -1):
		var item: Dictionary = _priority.stack[i]
		if int(item.get("seat", -1)) != 1 - seat:
			continue
		var extra := _counter_extra(item, counter_id)
		if extra >= 0 and _card_cost(counter_id) + extra <= _available_momentum(seat, true):
			targets.append(int(item.sid))
	return targets

func _consume_entry_veto(enemy: int, id: String) -> bool:
	var seat := 1 - enemy
	if _entry_veto[seat] <= 0 or int(CardDB.card(id).get("cost", 99)) > _entry_veto[seat]:
		return false
	_entry_veto[seat] = 0
	_entry_veto_through_turn[seat] = 0
	return true

func _effective_card_cost(seat: int, id: String) -> int:
	var card := CardDB.card(id)
	var discount := int(card.get("ucla35_discount_per_ally_destroyed", 0)) * int(_allies_destroyed[seat])
	var bank: Dictionary = card.get("ucla35_saved_momentum_discount", {})
	if bank.is_empty():
		return maxi(0, _card_cost(id) - discount)
	var saved := int(_banked_momentum_turns[seat]) * int(bank.amount)
	return maxi(int(bank.floor), _card_cost(id) - discount - saved)

func _hand_cost_overrides(seat: int) -> Dictionary:
	var overrides := {}
	for id: String in _local_hand(seat):
		var effective := _effective_card_cost(seat, id)
		if effective != _card_cost(id):
			overrides[id] = effective
	return overrides

func _spell_or_card_price(seat: int, id: String, target: Variant) -> int:
	if id == NERAQA:
		return _card_cost(id) + maxi(0, _counter_extra(_priority.stack_item(int(target))))
	var discount := FieldModifiers.spell_discount(seat, target, _field_rotation.active_effects) if id in TARGETED_SPELLS else 0
	return maxi(0, _effective_card_cost(seat, id) - discount) + _repulsion_tax(seat, target)

func _legal_targets(seat: int, index: int) -> Array:
	if _checkpoint_presenting or (_is_formation() and (_opening.is_mulligan() or _formation_discard_seat >= 0)):
		return []
	if _online_sender.is_valid() and (seat != 0 or not _online_link or _online_awaiting):
		return []
	if _combat_busy or _winner >= 0 or _resolving_card_fx or not _pending_enter_target.is_empty():
		return []
	var hand := _local_hand(seat)
	if index < 0 or index >= hand.size():
		return []
	var id := String(hand[index])
	var definition := CardDB.card(id)
	if _units_only[seat] and definition.get("type", "") != "unit":
		return []
	if bool(definition.get("unreleased", false)):
		return []
	if not _priority.can_cast(seat, _card_speed(id)) or (id not in TARGETED_SPELLS and _effective_card_cost(seat, id) > _available_momentum(seat, definition.get("type", "") == "spell")):
		return []
	if id == FLOOD:
		return [-1] if int(_retreated_this_turn[seat]) <= FLOOD_MAX_RETREATED else []
	if id in [OpeningMatch.CRYSTAL, VETO, INVESTIDA, LAST_TOLL, ROOTS]:
		return [-1]
	if id in [NERAQA, CONTRACORRENTE]:
		return _counter_targets(seat, id)
	if id == OFFERING:
		return _counter_targets(seat, id) if not _sacrifice_targets(seat).is_empty() else []
	if id == SHROUD:
		return _sacrifice_targets(seat) if not _shroud_targets(seat, _card_cost(id)).is_empty() else []
	if id == "tributo_ao_abismo":
		return _sacrifice_targets(seat)
	if id == "cova_rasa":
		return [-1]
	if id == PIRA:
		return [0,1,2,3,4]
	var targets: Array = []
	if definition.get("type", "") == "artifact" and definition.has("ucla35_artifact_reanimate"):
		for column in Dominance.CAPACITY:
			var slot := Vector3i(seat, Dominance.RESERVE, column)
			if not _combat_board.has(slot):
				targets.append(slot)
	elif definition.get("type", "") == "unit":
		var fronts := _direct_deploy_fronts(seat, definition)
		for coordinate: Vector3i in _slots:
			if coordinate.x == seat and not _combat_board.has(coordinate) and ((coordinate.y == Dominance.RESERVE and _zone_has_required_ally(seat, coordinate.y, definition)) or coordinate.y in fronts):
				targets.append(coordinate)
	elif id in TARGETED_SPELLS:
		for coordinate: Vector3i in _combat_board:
			var valid := _spell_target_legal(seat, id, coordinate)
			if valid and _spell_or_card_price(seat, id, coordinate) <= _available_momentum(seat, true):
				targets.append(coordinate)

	return targets

func _spell_target_legal(seat: int, id: String, coordinate: Vector3i) -> bool:
	if not _is_creature_at(coordinate):
		return false
	if id in [DROWN, "bola_de_fogo"]:
		return true
	if id == PICADA:
		return coordinate.x != seat
	if id == PONTO:
		return coordinate.x != seat and int(_combat_board[coordinate].live.get("poison", 0)) >= _poison_threshold()
	return coordinate.y < Dominance.FRONT_COUNT and (coordinate.x != seat or id not in ["sentenca_do_badalo", GEADA])

func _poison_threshold() -> int:
	return int(CardDB.card(PONTO).get("ucla35_required_poison", 3))

func _spell_visual_event(id: String) -> Dictionary:
	return {"type":"destroy" if id in [DROWN, PONTO] else ("status" if id == PICADA else "damage")}

func _sacrifice_targets(seat: int) -> Array[Vector3i]:
	var slots: Array[Vector3i] = []
	for slot: Vector3i in _combat_board:
		if slot.x == seat and _is_creature_at(slot):
			slots.append(slot)
	return slots

func _weakest_allies_in_zone(seat: int, zone: int, omit: Vector3i) -> Array[Vector3i]:
	var tied: Array[Vector3i] = []
	var weakest := INF
	for ally in _allies_in_zone(seat, zone, omit):
		var power := _current_power(_combat_board, ally)
		if power < weakest:
			tied.clear()
			weakest = power
		if power == weakest:
			tied.append(ally)
	return tied

func _sacrifice_at(seat: int, target: Vector3i) -> bool:
	if not _is_creature_at(target) or target.x != seat:
		return false
	var before := _combat_board.duplicate()
	_combat_board.erase(target)
	_record_combat_deaths(before, _combat_board)
	_render_combat_snapshot(_combat_board, [])
	return true

func _ai_sacrifice_target(seat: int) -> Vector3i:
	var best := Vector3i(-1, -1, -1)
	var lowest := INF
	for slot: Vector3i in _sacrifice_targets(seat):
		var cost := _current_power(_combat_board, slot) * (0.55 if slot.y == Dominance.RESERVE else 1.0)
		if cost < lowest:
			lowest = cost
			best = slot
	return best

func _shroud_targets(seat: int, reserving := 0) -> Array[Vector3i]:
	var targets: Array[Vector3i] = []
	for slot: Vector3i in _combat_board:
		if slot.x != seat and _is_creature_at(slot) and _repulsion_tax(seat, slot) <= _available_momentum(seat, true) - reserving:
			targets.append(slot)
	return targets

func _shroud_target_value(seat: int, target: Vector3i) -> float:
	if FieldModifiers.is_protected(target, _field_rotation.active_effects, _combat_board):
		return -2.0
	if bool(_combat_board[target].live.get("shield", false)) or _ward_can_save(target.x, true):
		return 0.5
	return 2.0 + _current_power(_combat_board, target) - float(_repulsion_tax(seat, target))

func _finish_shroud(seat: int, target: Vector3i) -> void:
	if target not in _shroud_targets(seat):
		return
	_spend_local_momentum(seat, _repulsion_tax(seat, target), true)
	var before := _combat_board.duplicate()
	if _online_authority or DisplayServer.get_name() != "headless":
		play_card_effect_fx(SHROUD, "on_play", seat, [target], {"type":"destroy"})
	_destroy_from_local_effect(seat, target)
	_record_combat_deaths(before, _combat_board)
	_render_combat_snapshot(_combat_board, [])

func _play_local_card(seat: int, index: int, target: Variant, rush_choice := false, sacrifice := Vector3i(-1,-1,-1)) -> bool:
	if _animating_entry > 0 or not _legal_targets(seat, index).has(target):
		return false
	var id := String(_local_hand(seat)[index])
	if id == OFFERING:
		if sacrifice.x < 0 and not _hotseat and seat == 1:
			sacrifice = _ai_sacrifice_target(seat)
		if sacrifice not in _sacrifice_targets(seat):
			return false
	if _online_sender.is_valid():
		return _submit_online("play",{"index":index,"target":OnlineWire.encode_target(target),"rush":rush_choice,"sacrifice":OnlineWire.encode_target(sacrifice)})
	var origin := _hand_origin(seat, index)
	var cost := _spell_or_card_price(seat, id, target)
	var extra := _rush_cost(id)
	var paid: bool = extra > 0 and cost + extra <= _filled[seat] + _temp_orbs[seat] and ((not _hotseat and seat == 1) or rush_choice)
	if paid:
		cost += extra
	var unit_play: bool = CardDB.card(id).get("type", "") == "unit"
	var field_play: bool = unit_play and target is Vector3i and target.y < Dominance.FRONT_COUNT
	# Legal targets are checked before the unit joins the board. Prefer existing
	# permissions (including Kaelma with her sacrifice) over the standard entry.
	if field_play and target.y not in _special_deploy_fronts(seat, CardDB.card(id)):
		_standard_deploy_turn[seat] = _opening._turn
	var incursion: int = (int(_opening.snapshot().turn) + 1) >> 1 if field_play and target.y == _incursion_zone(seat) else -1
	if unit_play:
		_incursion_deploy[seat] = {}
	if unit_play and _has_next_unit_deploy(seat):
		_next_unit_deploy_turn[seat] = -1
	_spend_local_momentum(seat, cost, CardDB.card(id).get("type", "") == "spell")
	_opening.remove_from_hand(seat, index)
	if seat == _visible_seat:
		_selection = -1
	_clear_drag_ghost()
	var item := {"seat": seat, "id": id, "target": target, "visual_origin": origin, "rush_paid": paid, "unit_play": unit_play, "direct_field_play": field_play, "incursion_round": incursion, "paid_cost": cost}
	if id == OFFERING:
		item["paid_sacrifice"] = sacrifice
		_offering_pick = {}
	elif id in [SHROUD, "tributo_ao_abismo"]:
		item["sacrifice_id"] = _catalog_id(_combat_board[target].definition)
	var played := play_priority_card(seat, _card_speed(id), item)
	_refresh_local()
	return played

func _resolve_local_card(item: Dictionary) -> void:
	if item.has("destroyed_action"):
		if item.destroyed_action == "ossuary_death_mill":
			if _combat_board.has(item.source) and _catalog_id(_combat_board[item.source].definition) == item.id:
				_mill_local_deck(int(item.seat), int(item.amount))
		elif item.destroyed_action == "draw":
			_opening.draw(int(item.seat), int(item.amount))
		elif item.destroyed_action == "ally_destroyed_summon_skeleton":
			var source: Vector3i = item.source
			if _combat_board.has(source) and _catalog_id(_combat_board[source].definition) == item.id:
				_summon_local_skeleton(source)
		elif item.destroyed_action == "buff_ally_in_death_zone":
			var target: Vector3i = item.target
			if target in _effect_candidates(item) and _catalog_id(_combat_board[target].definition) == item.target_id:
				_combat_board[target].power += int(item.amount)
				_render_combat_snapshot(_combat_board, [])
				if _online_authority or DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_death", item.source, [target], {"type":"buff"})
		elif item.destroyed_action == "return_self_to_hand":
			var owner := int(item.seat)
			var index := _destroyed_grave_index(owner, String(item.id))
			if index >= 0 and _opening.add_to_hand(owner, String(item.id)):
				_remove_grave_entry(owner, index)
				_refresh_graveyard(owner)
		_refresh_local()
		return
	if item.get("position_action", "") == "countercurrent":
		var target: Vector3i = item.target
		if _combat_board.has(target) and _catalog_id(_combat_board[target].definition) == item.target_id:
			var unit: Dictionary = _combat_board[target]
			var reduction := mini(int(item.amount), maxi(0, _current_power(_combat_board, target) - 1))
			if reduction > 0 and not Dominance.consume_effect_shield(unit, item.source.x != target.x):
				unit.power -= reduction
				unit.live["temporary_power"] = int(unit.live.get("temporary_power", 0)) - reduction
				_render_combat_snapshot(_combat_board, [])
				if _online_authority or DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_spell_cast", item.source, [target], {"type":"buff"})
		_render_combat_snapshot(_combat_board, [])
		_refresh_local()
		return
	if item.get("activated_action", "") == FULGUR_EXECUTION:
		_resolve_fulgur_execution(item)
		return
	if item.get("activated_action", "") == ESTHER_READY:
		for pos: Vector3i in _combat_board:
			var ally: Dictionary = _combat_board[pos]
			if ally.live.get("esther_ready_serial", -1) != item.target_serial:
				continue
			ally.live.erase("esther_ready_serial")
			if pos.x == int(item.seat) and pos.y < Dominance.FRONT_COUNT:
				ally.live.erase("exhausted")
				if _online_authority or DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_activated", item.source, [pos], {"type":"buff"})
			break
		_render_combat_snapshot(_combat_board, [])
		_refresh_local()
		return
	if item.get("activated_action", "") == MARTA_POWER:
		for pos: Vector3i in _combat_board:
			var marta: Dictionary = _combat_board[pos]
			if _catalog_id(marta.definition) == item.id and marta.live.get("marta_sacrifice_serial", -1) == item.source_serial:
				marta.live.erase("marta_sacrifice_serial")
				marta.power += 1
				if _online_authority or DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_activated", pos, [pos], {"type":"buff"})
				break
		_render_combat_snapshot(_combat_board, [])
		_refresh_local()
		return
	if item.get("activated_action", "") == "push_opposite":
		var target: Vector3i = item.target
		if _combat_board.has(target) and _catalog_id(_combat_board[target].definition) == item.target_id:
			var destination := _first_reserve_slot(target.x)
			var effects := _field_rotation.active_effects
			if Dominance.can_move_by_effect(_combat_board, target, destination, effects):
				var origin := _stage_pose(_slots[target])
				if not Dominance.consume_effect_shield(_combat_board[target], int(item.seat) != target.x) and Dominance.move_by_effect(_combat_board, target, destination, effects):
					var unit: Dictionary = _combat_board[destination]
					_render_combat_snapshot(_combat_board, [])
					_play_ucla1_entry(_catalog_id(unit.definition), unit.definition, origin, _slots[destination])
					_queue_on_move(target, destination)
		_render_combat_snapshot(_combat_board, [])
		_refresh_local()
		return
	if item.get("activated_action", "") == OSSUARY_REVIVE:
		_resolve_ossuary_revive(item)
		_refresh_local()
		return
	if item.get("activated_action", "") == NAELTHOS_RENEWAL:
		_resolve_naelthos_renewal(item)
		return
	if item.get("activated_action", "") == "recover_last_destroyed":
		var seat := int(item.seat)
		var index := _last_destroyed_creature_index(seat)
		if index >= 0:
			var recovered := String(_graveyards[seat][index])
			if _opening.add_to_hand(seat, recovered):
				_remove_grave_entry(seat, index)
				_pending_rebirth[seat].erase(recovered)
				_refresh_graveyard(seat)
		_refresh_local()
		return
	if item.get("activated_action", "") == "serene_sacrifice":
		_serene_ward[int(item.seat)] = true
		_refresh_local()
		return
	if item.get("activated_action", "") == "survival_ward":
		_survival_wards[int(item.seat)] = true
		_refresh_local()
		return
	if item.has("move_action"):
		_resolve_move_effect(item)
		return
	if item.has("enter_action"):
		if not bool(item.get("self_enter", false)) or not _consume_entry_veto(int(item.source.x), String(item.id)):
			_resolve_enter_effect(item)
		else:
			_refresh_local()
		return
	var id := String(item.get("id", ""))
	var has_fx := id in [FLOOD, PIRA, INVESTIDA, LAST_TOLL] or (id in TARGETED_SPELLS and _effect_view(item.target) != null)
	if has_fx and item.has("visual_origin") and DisplayServer.get_name() != "headless":
		_resolving_card_fx = true
		_finish_card_with_fx.call_deferred(item)
	else:
		_apply_local_card(item)

func _finish_card_with_fx(item: Dictionary) -> void:
	var id := String(item.id)
	_play_ucla1_entry(id, CardDB.card(id), item.visual_origin)
	_refresh_local()
	await get_tree().create_timer(0.38).timeout
	if not is_inside_tree():
		return
	var impact := 0.0
	if id == PIRA:
		var zone := int(item.target)
		impact = play_card_effect_fx(id, "on_play", int(item.seat), _pira_targets(zone,_combat_board), {"type":"damage","area":true,"locations":[mini(zone,Dominance.RESERVE)],"reserve_seat":zone - Dominance.FRONT_COUNT if zone >= Dominance.FRONT_COUNT else -1})
	elif id == LAST_TOLL:
		impact = play_card_effect_fx(id, "on_play", int(item.seat), _battlefield_units(), {"type":"status","area":true,"locations":range(Dominance.FRONT_COUNT)})
	elif id == FLOOD:
		impact = play_card_effect_fx(id, "on_play", int(item.seat), _battlefield_units(), {"type":"destroy", "area":true, "locations":range(Dominance.FRONT_COUNT)})
	elif id == INVESTIDA:
		impact = play_card_effect_fx(id, "on_play", int(item.seat), _investida_targets(int(item.seat), _combat_board), {"type":"buff","area":true,"locations":range(Dominance.FRONT_COUNT)})
	else:
		impact = play_card_effect_fx(id, "on_play", int(item.seat), [item.target], _spell_visual_event(id))
	if impact > 0:
		await get_tree().create_timer(impact).timeout
	if not is_inside_tree():
		return
	var effect_only := item.duplicate()
	effect_only.erase("visual_origin")
	_resolving_card_fx = false
	_apply_local_card(effect_only)
	_pump_priority()
	_schedule_local_ai()

func _battlefield_units() -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for slot: Vector3i in _combat_board:
		if slot.y < Dominance.FRONT_COUNT:
			result.append(slot)
	return result

func _investida_targets(seat: int, board: Dictionary) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for slot: Vector3i in board:
		if slot.x == seat and slot.y < Dominance.FRONT_COUNT:
			result.append(slot)
	return result

func _pira_targets(area: int, board: Dictionary) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	if area < 0 or area > 4:
		return result
	var zone := mini(area, Dominance.RESERVE)
	for seat in 2:
		if zone == Dominance.RESERVE and seat != area - Dominance.FRONT_COUNT:
			continue
		for col in FieldModifiers.zone_capacity(zone):
			var slot := Vector3i(seat,zone,col)
			if board.has(slot) and board[slot].definition.get("type", "unit") != "artifact":
				result.append(slot)
	return result

func _ward_can_save(side: int, hostile: bool) -> bool:
	return bool(_serene_ward[side]) or (hostile and bool(_survival_wards[side]))

func _spend_survival_ward(side: int) -> void:
	if _serene_ward[side]:
		_serene_ward[side] = false
	else:
		_survival_wards[side] = false

func _deal_local_effect_damage(seat: int, target: Vector3i, amount: int, deferred_deaths := false, duel := false, area := false) -> Dictionary:
	if not _is_creature_at(target):
		return {"target":target,"damage":0}
	var recipient := Dominance.damage_recipient(_combat_board, target, duel)
	if amount > 0 and _combat_board.has(recipient) and _field_effect(recipient.y) == "first_damage_reduce" and not bool(_field_damage_spent[recipient.x]) and not FieldModifiers.is_indestructible_creature(_combat_board[recipient]) and (duel or not Dominance._inabalavel(_combat_board[recipient])):
		_field_damage_spent[recipient.x] = true
		if amount == 1:
			if recipient != target:
				var live: Dictionary = _combat_board[recipient].live
				live["damage_guard_used"] = int(live.get("damage_guard_used", 0)) + 1
			return {"target":recipient, "damage":0}
		amount -= 1
	var bonus := FieldModifiers.power_bonus(_combat_board, recipient, _field_rotation.active_effects)
	var hostile := seat != recipient.x
	var can_save := _ward_can_save(recipient.x, hostile)
	var can_destroy := not FieldModifiers.is_protected(recipient, _field_rotation.active_effects, _combat_board, duel)
	var unit: Dictionary = _combat_board.get(recipient, {})
	var previous_damage := int(unit.get("damage", 0))
	var maximum := maxi(0, int(unit.get("power", 0)) + bonus - FieldModifiers.status_penalty(unit))
	var hit := Dominance.deal_effect_damage(_combat_board, target, amount, can_save, bonus, hostile, can_destroy and (not deferred_deaths or can_save), duel, area)
	if hit.get("saved", false):
		_spend_survival_ward(recipient.x)
	if not duel and not can_destroy and int(hit.get("damage", 0)) > 0 and (previous_damage == 0 or previous_damage < maximum) and int(unit.get("damage", 0)) >= maximum:
		_feedback_ally_prevention(recipient)
	return hit

func _apply_local_status(seat: int, target: Vector3i, status: String, amount: int, lock_movement := false) -> bool:
	if amount <= 0 or status not in ["poison", "bleeding"] or not _is_creature_at(target):
		return false
	var unit: Dictionary = _combat_board[target]
	if Dominance.consume_effect_shield(unit, seat != target.x):
		return false
	unit.live[status] = int(unit.live.get(status, 0)) + amount
	if status == "poison" and lock_movement:
		unit.live["poison_move_lock"] = true
	if _has_lethal_marked_damage(target):
		var before := _combat_board.duplicate()
		_destroy_from_local_effect(seat, target)
		if not _combat_board.has(target):
			_record_combat_deaths(before, _combat_board)
	return true

func _feedback_david_execution(id: String, source: Vector3i, target: Vector3i, immune: bool) -> void:
	if _online_authority:
		_online_public_fx.append({"id":id,"seat":source.x,"source":source,"trigger":"david_execution","targets":[target],"event":{"immune":immune}})
	elif DisplayServer.get_name() != "headless":
		_play_david_execution_fx(target, immune)

func _play_david_execution_fx(target: Vector3i, immune: bool) -> void:
	var slot: Control = _slots.get(target)
	if not is_instance_valid(slot) or not _ensure_card_fx():
		return
	var pose := _stage_pose(slot)
	# The same cross and geometry used for Isarelis' creature destruction in UCLA 1.
	_fx_library.cross_slash_fx(pose.c, slot.size * (float(pose.w) / slot.size.x) * 0.55, Color("#ff4040"), 0.0)
	if not immune:
		return
	var marker := _label("IMUNE", pose.c - Vector2(67,28), 134, 29, Color("#ffe9af"), "heavy", HORIZONTAL_ALIGNMENT_CENTER)
	marker.name = "DavidImmunity"
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.z_index = 60
	marker.modulate.a = 0.0
	marker.add_theme_color_override("font_outline_color", Color("#120c11"))
	marker.add_theme_constant_override("outline_size", 4)
	var rise := marker.create_tween()
	rise.tween_interval(0.19)
	rise.tween_property(marker, "modulate:a", 1.0, 0.07)
	rise.tween_property(marker, "position:y", marker.position.y - 26, 0.40)
	rise.parallel().tween_property(marker, "modulate:a", 0.0, 0.26).set_delay(0.14)
	rise.tween_callback(marker.queue_free)

func _feedback_ally_prevention(target: Vector3i) -> void:
	var source := FieldModifiers.ally_prevention_source(target, _field_rotation.active_effects, _combat_board)
	if source.x < 0:
		return
	if _online_authority:
		if _online_public_fx.any(func(fx): return fx.get("trigger") == "ally_destruction_prevented" and fx.get("source") == source):
			return
		_online_public_fx.append({"id":_catalog_id(_combat_board[source].definition),"seat":source.x,"source":source,"trigger":"ally_destruction_prevented","targets":[],"event":{}})
	elif DisplayServer.get_name() != "headless":
		_play_ally_prevention_glow(source)

func _play_ally_prevention_glow(source: Vector3i) -> void:
	var slot: Control = _slots.get(source)
	if not is_instance_valid(slot) or slot.has_node("AllyProtectionPulse"):
		return
	var glow := Panel.new()
	glow.name = "AllyProtectionPulse"
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.position = Vector2(-2,-2)
	glow.size = slot.size + Vector2(4,4)
	glow.z_index = 5
	glow.modulate.a = 0.0
	glow.add_theme_stylebox_override("panel", UI.box(Color(1.0,0.84,0.47,0.11), 9, Color(1.0,0.92,0.68,0.85), 2, 9))
	slot.add_child(glow)
	var fade := glow.create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_property(glow, "modulate:a", 0.82, 0.12)
	fade.tween_property(glow, "modulate:a", 0.0, 0.42)
	fade.tween_callback(glow.queue_free)

func _destroy_from_local_effect(seat: int, target: Vector3i, area := false) -> void:
	if not _is_creature_at(target):
		return
	if FieldModifiers.is_protected(target, _field_rotation.active_effects, _combat_board):
		_feedback_ally_prevention(target)
		return
	var hostile := seat != target.x
	if not area and Dominance.consume_effect_shield(_combat_board[target], hostile):
		return
	if _ward_can_save(target.x, hostile):
		_spend_survival_ward(target.x)
		var unit: Dictionary = _combat_board[target]
		var reduction := _effective_maximum(_combat_board, target) - int(unit.damage) - 1
		unit.power -= reduction
		unit.live["turn_power_adjustment"] = int(unit.live.get("turn_power_adjustment", 0)) - reduction
	else:
		_combat_board.erase(target)

func _capture_online_spell_fx(item: Dictionary) -> void:
	var id := String(item.id)
	var seat := int(item.seat)
	var target: Variant = item.target
	var visual := {"id":id,"seat":seat,"targets":[],"event":{}}
	if id == PIRA:
		var area := int(target)
		visual.targets = _pira_targets(area,_combat_board)
		visual.event = {"type":"damage","area":true,"locations":[mini(area,Dominance.RESERVE)],"reserve_seat":area-Dominance.FRONT_COUNT if area >= Dominance.FRONT_COUNT else -1}
	elif id == LAST_TOLL:
		visual.targets = _battlefield_units()
		visual.event = {"type":"status","area":true,"locations":range(Dominance.FRONT_COUNT)}
	elif id == FLOOD:
		visual.targets = _battlefield_units()
		visual.event = {"type":"destroy","area":true,"locations":range(Dominance.FRONT_COUNT)}
	elif id == INVESTIDA:
		visual.targets = _investida_targets(seat, _combat_board)
		visual.event = {"type":"buff", "area":true, "locations":range(Dominance.FRONT_COUNT)}
	elif id in TARGETED_SPELLS and target is Vector3i and _combat_board.has(target):
		visual.targets = [target]
		visual.event = _spell_visual_event(id)
	else:
		return
	_online_public_fx.append(visual)

func _apply_local_card(item: Dictionary) -> void:
	if _online_authority and item.has("id") and item.has("seat") and item.has("target"):
		_capture_online_spell_fx(item)
	if not item.has("id") or not item.has("seat"):
		return
	var id := String(item.id)
	var seat := int(item.seat)
	var target = item.target
	var d := FormatCardText.definition(CardDB.card(id), _match_format)
	if d.has("ucla35_self_mill"):
		_resolve_self_mill(id, seat, target, d, item)
	elif id == VETO:
		_entry_veto[seat] = int(d.get("ucla35_entry_veto", 6))
		_entry_veto_through_turn[seat] = int(_opening.snapshot().turn) + (1 if seat == _priority.active else 2)
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	elif id in STACK_COUNTERS:
		var pending := _priority.stack_item(int(target))
		var payer := 1 - seat
		if int(pending.get("seat", -1)) == payer and _counter_extra(pending, id) >= 0:
			var tax := int(d.get("ucla35_counter", {}).get("unless_pay", 0))
			if tax > 0 and _available_momentum(payer) >= tax:
				if payer == 0 or _hotseat or _online_authority:
					_pending_enter_target = {"counter_tax":tax, "source":Vector3i(payer,Dominance.RESERVE,0), "target":int(target)}
				else:
					_spend_local_momentum(payer, tax)
			else:
				_cancel_enemy_stack_item(payer, int(target))
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	elif id == SHROUD:
		if _combat_board.has(target) and _catalog_id(_combat_board[target].definition) == item.get("sacrifice_id", "") and _sacrifice_at(seat, target):
			var enemies := _shroud_targets(seat)
			if enemies.size() > 1 and (_hotseat or seat == 0):
				_pending_enter_target = {"enter_action":"shroud_destroy","source":target}
			elif not enemies.is_empty():
				var best: Vector3i = enemies.front()
				for enemy in enemies:
					if _shroud_target_value(seat, enemy) > _shroud_target_value(seat, best):
						best = enemy
				_finish_shroud(seat, best)
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	elif id == OpeningMatch.CRYSTAL:
		_temp_orbs[seat] += 1
	elif id == PIRA:
		var area := int(target)
		var amount := _flat_damage(PIRA, 3 if area < Dominance.FRONT_COUNT else 2)
		var hits: Array = []
		for victim in _pira_targets(area,_combat_board):
			hits.append(_deal_local_effect_damage(seat, victim, amount, true, false, true))
		_check_field_casualties()
		if not hits.is_empty():
			_show_strike_impact(hits, [])
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	elif id == ROOTS:
		if _controls_any_field(seat):
			_gain_empty_orbs(seat, 1)
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	elif id == LAST_TOLL:
		_last_toll_active = true
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	elif id == INVESTIDA:
		for ally in _investida_targets(seat, _combat_board):
			var unit: Dictionary = _combat_board[ally]
			var amount := int(d.get("ucla35_field_power", 2))
			unit.power += amount
			unit.live["temporary_power"] = int(unit.live.get("temporary_power", 0)) + amount
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	elif id == FLOOD:
		var before := _combat_board.duplicate()
		for zone in Dominance.FRONT_COUNT:
			for column in FieldModifiers.zone_capacity(zone):
				for side in 2:
					_destroy_from_local_effect(seat, Vector3i(side, zone, column), true)
		_record_combat_deaths(before, _combat_board)
		_graveyards[seat].append(id)
	elif id in [PICADA, PONTO, DROWN]:
		if target is Vector3i and _spell_target_legal(seat, id, target):
			if id == PICADA:
				_apply_local_status(seat, target, "poison", int(d.get("ucla35_poison_amount", 2)))
			else:
				var before := _combat_board.duplicate()
				_destroy_from_local_effect(seat, target)
				_record_combat_deaths(before, _combat_board)
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	elif d.get("type", "") == "artifact":
		if target is Vector3i and target.x == seat and target.y == Dominance.RESERVE and not _combat_board.has(target):
			d["_ucla35_id"] = id
			set_card_at(seat, target.y, target.z, d, 0, {"owner":seat,"summoning_sick":false,"durability":int(d.get("durability", 1))})
	elif d.get("type", "") == "unit":
		if not target is Vector3i or target.x != seat or not _slots.has(target) or _combat_board.has(target):
			return
		if _consume_entry_veto(seat, id):
			_graveyards[seat].append(id)
			_refresh_graveyard(seat)
			_refresh_local()
			return
		d["_ucla35_id"] = id
		var carried := int(_carried_move_power[seat].get(id, 0))
		var enters := {"summoning_sick": not bool(item.get("rush_paid", false)), "owner": seat}
		if bool(d.get("ucla35_requires_ally_in_zone", false)):
			enters["played_zone"] = target.y
		if carried > 0:
			enters["carried_move_power"] = carried
		if int(item.get("incursion_round", -1)) > 0:
			enters["incursion_sacrifice_round"] = int(item.incursion_round)
		if set_card_at(target.x, target.y, target.z, d, _unit_power(d) + carried, enters):
			_carried_move_power[seat].erase(id)
	else:
		var dealt := _direct_spell_damage(id)
		var did_hit: bool = target is Vector3i and _combat_board.has(target)
		if target is Vector3i and _combat_board.has(target):
			var before := _combat_board.duplicate()
			var hit: Dictionary
			# One hostile spell application: the targeted Escudo absorbs both parts.
			if id == GEADA and Dominance.consume_effect_shield(_combat_board[target], seat != target.x):
				hit = {"target":target, "damage":0, "shielded":true}
			else:
				hit = _deal_local_effect_damage(seat, target, dealt)
				if id == GEADA and _combat_board.has(target):
					var chilled: Dictionary = _combat_board[target]
					var keywords: Array = chilled.live.get("keywords", chilled.definition.get("keywords", []))
					if "imune_congelamento" not in keywords:
						chilled.live["frozen"] = true
			dealt = int(hit.damage)
			target = hit.target
			if not _combat_board.has(target):
				_record_combat_deaths(before, _combat_board)
		if did_hit:
			_show_strike_impact([{"target": target, "damage": dealt}], _combat_life)
			if _winner >= 0 and DisplayServer.get_name() != "headless":
				_result_wait = true
				get_tree().create_timer(0.48).timeout.connect(func():
					_result_wait = false
					_present_game_over())
		_graveyards[seat].append(id)
		_refresh_graveyard(seat)
	_render_combat_snapshot(_combat_board, _combat_life)
	if item.has("visual_origin"):
		var landing: Control = _slots.get(target) if d.get("type", "") in ["unit","artifact"] else null
		_play_ucla1_entry(id, d, item.visual_origin, landing)
	if d.get("type", "") == "unit":
		_queue_on_enter(id, target, d.get("ucla35_on_enter", []), bool(item.get("rush_paid", false)), bool(item.get("direct_field_play", false)))
		_queue_allied_arrival(target, d)
		_queue_field_arrival(target)
		_drain_field_followups()
	_refresh_local()

func _queue_allied_arrival(arrival: Vector3i, entering: Dictionary) -> void:
	var tribes: Array = entering.get("tribe", [])
	var listeners: Array[Dictionary] = []
	for slot: Vector3i in _battlefield_units():
		if slot.x != arrival.x or slot == arrival:
			continue
		var unit: Dictionary = _combat_board[slot]
		var effect: Dictionary = unit.definition.get("ucla35_on_ally_enter", {})
		if effect.is_empty() or bool(unit.live.get("ally_enter_trigger_used", false)):
			continue
		if not effect.get("tribe_any", []).any(func(tribe): return tribes.has(tribe)):
			continue
		unit.live["ally_enter_trigger_used"] = true
		listeners.append({"enter_action": effect.action, "amount": int(effect.amount), "source": slot, "id": _catalog_id(unit.definition)})
	for item: Dictionary in listeners:
		queue_priority_trigger(item)

func _resolve_naelthos_renewal(item: Dictionary) -> void:
	var original: Vector3i = item.source
	var source := original
	for pos: Vector3i in _combat_board:
		var unit: Dictionary = _combat_board[pos]
		if unit.live.get("naelthos_renewal_serial", -1) == item.source_serial:
			source = pos
			unit.live.erase("naelthos_renewal_serial")
			unit.power += 1
			break
	var touched: Array = []
	for ally: Vector3i in _allies_in_zone(int(item.seat),source.y,Vector3i(-1,-1,-1)):
		var unit: Dictionary = _combat_board[ally]
		unit.damage = 0
		var live: Dictionary = unit.live
		for status in ["poison","bleeding"]:
			var n := int(live.get(status,0)) - 1
			if n > 0:
				live[status] = n
			else:
				live.erase(status)
		if not live.has("poison"):
			live.erase("poison_move_lock")
		touched.append(ally)
	if (_online_authority or DisplayServer.get_name() != "headless") and not touched.is_empty():
		play_card_effect_fx(item.id,"on_activated",source,touched,{"type":"buff","locations":[source.y]})
	_render_combat_snapshot(_combat_board,[])
	_refresh_local()

func _queue_field_arrival(arrival: Vector3i) -> void:
	if arrival.y < 0 or arrival.y >= Dominance.FRONT_COUNT or not _combat_board.has(arrival):
		return
	for seat in 2:
		for source: Vector3i in _allies_in_zone(seat, arrival.y, arrival):
			var unit: Dictionary = _combat_board[source]
			var effect: Dictionary = unit.definition.get("ucla35_on_field_arrival", {})
			if effect.is_empty() or bool(unit.live.get("ally_enter_trigger_used", false)):
				continue
			if bool(effect.get("enemy_only",false)) and seat == arrival.x:
				continue
			var item := {"enter_action": effect.action, "amount": int(effect.amount), "source": source, "id": _catalog_id(unit.definition)}
			if item.enter_action != "draw_on_enemy_arrival" and _effect_candidates(item).is_empty():
				continue
			unit.live["ally_enter_trigger_used"] = true
			_field_followups.append(item)

## Only adapted 3.5 effects run here; legacy rules are not silently enabled.
func _queue_on_enter(id: String, source: Vector3i, definitions: Array, rush_paid := false, direct_field_play := false) -> void:
	if definitions.is_empty():
		return
	for slot: Vector3i in _combat_board:
		if slot.x == source.x and slot != source and FieldModifiers.constant_value(_combat_board[slot], "ucla35_double_ally_enter"):
			# Arauto is a deliberate exception to Contador: exactly one repeat.
			_field_followups.push_front({"kind":"enter_repeat", "id":id, "target":source, "definitions":definitions.duplicate(true), "rush_paid":rush_paid, "direct":direct_field_play})
			break
	_dispatch_on_enter(id, source, definitions, rush_paid, direct_field_play)
	_drain_field_followups()

func _dispatch_on_enter(id: String, source: Vector3i, definitions: Array, rush_paid := false, direct_field_play := false) -> void:
	# A single Ao Entrar per adapted creature. Its action gets its own item on the Pilha.
	if definitions.is_empty():
		return
	var effect: Dictionary = definitions.front()
	var item := {"enter_action": effect.action, "id": id, "source": source, "amount": int(effect.amount), "self_enter":true}
	if effect.action == "gain_empty_orb_if_behind":
		item["threshold"] = int(effect.threshold)
	if effect.action == "sacrifice_weakest_ally_here":
		item["played_zone"] = int(_combat_board.get(source, {}).get("live", {}).get("played_zone", source.y))
	match effect.target:
		"enemy_here_on_direct_play":
			if direct_field_play and source.y < Dominance.FRONT_COUNT:
				_queue_targeted_move_effect(item)
		"source_location", "no_choice":
			queue_priority_trigger(item)
		"captain_allies":
			item["chosen"] = []
			if _effect_candidates(item).is_empty():
				return
			if _hotseat or source.x == 0:
				_pending_enter_target = item
			else:
				item.chosen = _captain_best_targets(source.x, int(item.amount))
				if not item.chosen.is_empty():
					_queue_captain_rally(item)
		"enemy_controlled_field", "ally_in_enemy_controlled_field", "lone_enemy", "enemy_on_front", "enemy_reserve", "lone_ally":
			_queue_targeted_move_effect(item)
		"enemy_field":
			item["count"] = int(effect.get("count", 2))
			var choices := _effect_candidates(item)
			if choices.is_empty():
				return
			var occupied: Array[int] = []
			for enemy: Vector3i in choices:
				if not occupied.has(enemy.y):
					occupied.append(enemy.y)
			if occupied.size() > 1 and (_hotseat or _online_authority or source.x == 0):
				_pending_enter_target = item
			else:
				var best_field := occupied.front() as int
				var best := -INF
				for zone: int in occupied:
					var available := _allies_in_zone(1 - source.x, zone, source)
					var score := 0.0
					for enemy: Vector3i in available:
						score += _reserve_damage_target_score(source.x, enemy, int(item.amount), String(item.id))
					score *= float(mini(available.size(), int(item.count))) / float(available.size())
					if score > best:
						best = score
						best_field = zone
				item["field"] = best_field
				queue_priority_trigger(item)
		"ally_here_for_momentum":
			if int(_filled[source.x]) > 0:
				if _effect_candidates(item).is_empty():
					queue_priority_trigger(item)
				else:
					_queue_targeted_move_effect(item)
		"standard_allies":
			if _effect_candidates(item).is_empty():
				return
			if _hotseat or source.x == 0:
				_pending_enter_target = item
			else:
				var best_field := _captain_best_targets(source.x, int(item.amount), Dominance.CAPACITY)
				if not best_field.is_empty():
					item["field"] = best_field.front().y
					queue_priority_trigger(item)
		"exhausted_reserve_ally", "unready_reserve_ally":
			if effect.target == "exhausted_reserve_ally" and not rush_paid:
				return
			var targets := _effect_candidates(item)
			if targets.is_empty():
				return
			if (_hotseat or source.x == 0) and targets.size() > 1:
				_pending_enter_target = item
				return
			var best: Vector3i = targets.front()
			for candidate: Vector3i in targets:
				if int(_combat_board[candidate].power) > int(_combat_board[best].power):
					best = candidate
			item["target"] = best
			queue_priority_trigger(item)

func _drain_field_followups() -> void:
	if _combat_busy or _draining_field_followups or _pumping_priority or _resolving_card_fx or not _pending_enter_target.is_empty():
		return
	_draining_field_followups = true
	while not _field_followups.is_empty() and _priority.stack.is_empty() and _pending_enter_target.is_empty():
		var item: Dictionary = _field_followups.pop_front()
		if item.get("destroyed_action", "") == "buff_ally_in_death_zone":
			_queue_targeted_move_effect(item)
			if not _pending_enter_target.is_empty():
				_refresh_local()
			continue
		if item.has("destroyed_action"):
			queue_priority_trigger(item)
			continue
		if item.get("enter_action", "") == "draw_on_enemy_arrival":
			queue_priority_trigger(item)
			continue
		if item.get("enter_action", "") == "grant_field_ally_power":
			_queue_targeted_move_effect(item)
			if not _pending_enter_target.is_empty():
				_refresh_local()
			continue
		var target: Vector3i = item.target
		if item.get("kind", "") == "enter_repeat":
			_dispatch_on_enter(item.id, target, item.definitions, bool(item.rush_paid), bool(item.direct))
			if not _pending_enter_target.is_empty():
				_refresh_local()
			continue
		if not _combat_board.has(target) or _catalog_id(_combat_board[target].definition) != item.id:
			continue
		if item.kind == "arrival":
			_queue_on_enter(item.id, target, item.definitions, false)
			if not _pending_enter_target.is_empty():
				_refresh_local()
		else:
			_queue_on_move_once(item.origin, target, bool(item.dominated))
	_draining_field_followups = false

func _queue_on_move(origin: Vector3i, destination: Vector3i, dominated_before := false) -> void:
	if _is_formation() and destination.y < Dominance.FRONT_COUNT and _combat_board.has(destination) and _catalog_id(_combat_board[destination].definition) == "jeff":
		_combat_board[destination].live["formation_jeff_anchored"] = true
	if origin.y < Dominance.FRONT_COUNT and destination.y == Dominance.RESERVE and _combat_board.has(destination):
		var live: Dictionary = _combat_board[destination].live
		var turn := int(_opening.snapshot().turn)
		if int(live.get("last_retreat_turn", -1)) != turn:
			live["last_retreat_turn"] = turn
			_retreated_this_turn[destination.x] += 1
	if origin.y != destination.y and _combat_board.has(destination) and _field_effect(destination.y) == "first_arrival_destroy":
		if not _first_arrival_spent[destination.y][destination.x]:
			_first_arrival_spent[destination.y][destination.x] = true
			var before := _combat_board.duplicate()
			# A battlefield rule is not an enemy effect. It does not spend Escudo or Serene.
			_destroy_from_local_effect(destination.x, destination)
			_record_combat_deaths(before, _combat_board)
			_render_combat_snapshot(_combat_board, [])
			_drain_field_followups()
			return
	if origin.y != destination.y and _combat_board.has(destination):
		var definition: Dictionary = _combat_board[destination].definition
		var id := _catalog_id(definition)
		match _field_effect(destination.y):
			"arrival_echo":
				var definitions: Array = definition.get("ucla35_on_enter", [])
				if not definitions.is_empty():
					_field_followups.append({"kind":"arrival","target":destination,"id":id,"definitions":definitions.duplicate(true)})
			"move_echo":
				if not definition.get("ucla35_on_move", {}).is_empty():
					_field_followups.append({"kind":"move","target":destination,"id":id,"origin":origin,"dominated":dominated_before})
	if origin.y != destination.y:
		_queue_field_arrival(destination)
	_queue_on_move_once(origin, destination, dominated_before)
	_drain_field_followups()

## An out-of-play return rebuilds the creature on its next play. Moving to its
## Retaguarda is not a return; it keeps the same unit and once-per-life flags.
func _return_local_unit(slot: Vector3i, destination: String) -> bool:
	if not _combat_board.has(slot) or destination not in ["hand", "deck_top", "deck_bottom"]:
		return false
	var unit: Dictionary = _combat_board[slot]
	var seat := int(unit.live.get("owner", slot.x))
	var id := _catalog_id(unit.definition)
	if id.is_empty() or bool(unit.definition.get("ucla35_summon_only", false)):
		return false
	var moved := _opening.add_to_hand(seat, id) if destination == "hand" else _opening.return_to_deck(seat, id, destination == "deck_top")
	if not moved:
		return false
	_carried_move_power[seat][id] = int(unit.live.get("carried_move_power", 0))
	_combat_board.erase(slot)
	_show_opening(_opening.snapshot())
	_render_combat_snapshot(_combat_board, [])
	_refresh_local()
	return true

func _titan_targets(board: Dictionary, source: Vector3i, minimum: int, limit: int) -> Array[Vector3i]:
	var choices: Array[Vector3i] = []
	if source.y >= Dominance.FRONT_COUNT:
		return choices
	for column in FieldModifiers.zone_capacity(source.y):
		var slot := Vector3i(1 - source.x, source.y, column)
		if board.has(slot) and _current_power(board, slot) >= minimum:
			choices.append(slot)
	choices.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		var pa := _current_power(board, a)
		var pb := _current_power(board, b)
		return a.z < b.z if pa == pb else pa > pb)
	return choices.slice(0, limit)

func _echoable_allied_arrivals(source: Vector3i, board: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for col in FieldModifiers.zone_capacity(source.y):
		var slot := Vector3i(source.x,source.y,col)
		if slot == source or not board.has(slot):
			continue
		var d: Dictionary = board[slot].definition
		var definitions: Array = d.get("ucla35_on_enter", [])
		if definitions.is_empty():
			continue
		# Replay the ordinary trigger, not a new card play or a paid Rompante.
		if definitions.front().get("target", "") in ["enemy_here_on_direct_play","exhausted_reserve_ally"]:
			continue
		events.append({"kind":"arrival","target":slot,"id":_catalog_id(d),"definitions":definitions.duplicate(true)})
	return events

func _queue_on_move_once(origin: Vector3i, destination: Vector3i, dominated_before := false) -> void:
	var unit: Dictionary = _combat_board.get(destination, {})
	var definition: Dictionary = unit.get("definition", {})
	var effect: Dictionary = definition.get("ucla35_on_move", {})
	if effect.is_empty() or origin.y == destination.y or FieldModifiers.move_trigger_blocked(origin, destination, _field_rotation.active_effects):
		return
	var item := {"move_action": String(effect.action), "source": destination, "origin": origin, "id": _catalog_id(definition)}
	match item.move_action:
		"glacial_blocks":
			if not _open_glacial_slots(destination, _combat_board).is_empty():
				item["amount"] = _glacial_block_limit(destination, effect)
				queue_priority_trigger(item)
		"echo_allied_arrivals_in_zone":
			if not _echoable_allied_arrivals(destination,_combat_board).is_empty():
				queue_priority_trigger(item)
		"suppress_constants_once":
			if destination.y < Dominance.FRONT_COUNT and not bool(unit.live.get("move_once_spent", false)):
				queue_priority_trigger(item)
		"grant_incursion_deploy":
			if destination.y < Dominance.FRONT_COUNT and not dominated_before and destination.x == _priority.active:
				queue_priority_trigger(item)
		"claim_center_once":
			if destination.y == Dominance.MIDDLE_FIELD and not bool(unit.live.get("move_once_spent", false)):
				item["amount"] = int(effect.get("amount", 4))
				queue_priority_trigger(item)
		"fell_titans_once":
			item["minimum"] = int(effect.get("minimum", 6))
			item["limit"] = int(effect.get("limit", 2))
			if not bool(unit.live.get("move_once_spent", false)) and not _titan_targets(_combat_board, destination, item.minimum, item.limit).is_empty():
				queue_priority_trigger(item)
		"match_highest_power_here":
			if _local_highest_ally_power_delta(_combat_board, destination) > 0:
				queue_priority_trigger(item)
		"scout_power":
			if destination.y < Dominance.FRONT_COUNT and _allies_in_zone(destination.x,destination.y,destination).is_empty():
				queue_priority_trigger(item)
		"rescue_ally":
			if origin.y < Dominance.FRONT_COUNT and destination.y == Dominance.RESERVE:
				_queue_targeted_move_effect(item)
		"shield_ally", "lower_enemy_power_to_one", "swap_constant":
			if destination.y < Dominance.FRONT_COUNT:
				_queue_targeted_move_effect(item)
		"sting_opposite":
			var target := _opposite_slot(destination)
			if destination.y < Dominance.FRONT_COUNT and _combat_board.has(target):
				item["target"] = target
				item["target_id"] = _catalog_id(_combat_board[target].definition)
				queue_priority_trigger(item)
		"damage_if_precontrolled":
			if destination.y < Dominance.FRONT_COUNT and dominated_before:
				item["amount"] = int(effect.get("amount", 0))
				_queue_targeted_move_effect(item)

func _fulgur_eligible(slot: Vector3i, source_power: int) -> bool:
	return _combat_board.has(slot) and (bool(_combat_board[slot].live.get("exhausted", false)) or _current_power(_combat_board, slot) < source_power)

func _fulgur_candidates(source: Vector3i, selected: Array) -> Array[Vector3i]:
	var targets: Array[Vector3i] = []
	if source.y >= Dominance.FRONT_COUNT or not _combat_board.has(source):
		return targets
	var remaining := _available_momentum(source.x) - int(_combat_board[source].definition.ucla35_activated.cost)
	for slot: Vector3i in selected:
		remaining -= _repulsion_tax(source.x, slot)
	var power := _current_power(_combat_board, source)
	if remaining >= 0:
		for slot: Vector3i in _allies_in_zone(1 - source.x, source.y, source):
			if slot not in selected and _fulgur_eligible(slot, power) and _repulsion_tax(source.x, slot) <= remaining:
				targets.append(slot)
	return targets

func _commit_fulgur_execution(source: Vector3i, chosen: Array) -> bool:
	if chosen.is_empty() or chosen.size() > 2 or _local_ability_source(source.x, FULGUR_EXECUTION, source) != source:
		_refresh_local()
		return false
	var unit: Dictionary = _combat_board[source]
	var ability: Dictionary = unit.definition.ucla35_activated
	var cost := int(ability.cost)
	var valid: Array[Vector3i] = []
	for slot: Vector3i in chosen:
		if slot not in _fulgur_candidates(source, valid):
			_refresh_local()
			return false
		cost += _repulsion_tax(source.x, slot)
		valid.append(slot)
	_fulgur_serial += 1
	unit.live["fulgur_execution_used"] = true
	unit.live["fulgur_execution_source"] = _fulgur_serial
	unit.live["exhausted"] = true
	for slot: Vector3i in valid:
		_combat_board[slot].live["fulgur_execution_target"] = _fulgur_serial
	var old_filled := int(_filled[source.x])
	var old_temp := int(_temp_orbs[source.x])
	_spend_local_momentum(source.x, cost)
	var item := {"activated_action":FULGUR_EXECUTION, "seat":source.x, "source":source, "id":_catalog_id(unit.definition),
		"source_serial":_fulgur_serial, "source_power":_current_power(_combat_board, source), "paid_cost":int(ability.cost), "chosen":valid}
	var played := play_priority_card(source.x, String(ability.speed), item)
	if not played:
		_filled[source.x] = old_filled
		_temp_orbs[source.x] = old_temp
		unit.live.erase("fulgur_execution_used")
		unit.live.erase("fulgur_execution_source")
		unit.live.erase("exhausted")
		for slot: Vector3i in valid:
			_combat_board[slot].live.erase("fulgur_execution_target")
	_render_combat_snapshot(_combat_board, [])
	_refresh_local()
	_schedule_local_ai()
	return played

func _resolve_fulgur_execution(item: Dictionary) -> void:
	var source: Vector3i = item.source
	var power := int(item.source_power)
	var marked: Array[Vector3i] = []
	for slot: Vector3i in _combat_board:
		var unit: Dictionary = _combat_board[slot]
		if unit.live.get("fulgur_execution_source", -1) == item.source_serial:
			unit.live.erase("fulgur_execution_source")
			power = _current_power(_combat_board, slot)
		if unit.live.get("fulgur_execution_target", -1) == item.source_serial:
			unit.live.erase("fulgur_execution_target")
			if slot.x != source.x and slot.y == source.y:
				marked.append(slot)
	var targets := marked.filter(func(slot: Vector3i): return _fulgur_eligible(slot, power))
	var before := _combat_board.duplicate()
	if not targets.is_empty() and (_online_authority or DisplayServer.get_name() != "headless"):
		play_card_effect_fx(item.id, "on_activated", source, targets, {"type":"destroy"})
	for slot: Vector3i in targets:
		_destroy_from_local_effect(source.x, slot)
	_record_combat_deaths(before, _combat_board)
	_render_combat_snapshot(_combat_board, [])
	_refresh_local()

func _esther_ready_targets(seat: int, sacrifice: Vector3i) -> Array[Vector3i]:
	var candidates: Array[Vector3i] = []
	for zone in Dominance.FRONT_COUNT:
		for slot: Vector3i in _allies_in_zone(seat, zone, sacrifice):
			var live: Dictionary = _combat_board[slot].live
			if live.get("exhausted", false) and not live.get("summoning_sick", false):
				candidates.append(slot)
	return candidates

func _esther_sacrifices(source: Vector3i) -> Array[Vector3i]:
	return _allies_in_zone(source.x, source.y, source).filter(
		func(slot: Vector3i): return not _esther_ready_targets(source.x, slot).is_empty())

func _commit_esther(source: Vector3i, sacrifice: Vector3i, target: Vector3i) -> bool:
	if _local_ability_source(source.x, ESTHER_READY, source) != source or sacrifice not in _esther_sacrifices(source) or target not in _esther_ready_targets(source.x, sacrifice):
		_refresh_local()
		return false
	var unit: Dictionary = _combat_board[source]
	var ally: Dictionary = _combat_board[target]
	_esther_activation_serial += 1
	ally.live["esther_ready_serial"] = _esther_activation_serial
	unit.live["esther_used_round"] = _opening._turn >> 1
	var item := {"activated_action":ESTHER_READY, "seat":source.x, "source":source,
		"id":_catalog_id(unit.definition), "target_serial":_esther_activation_serial,
		"paid_cost":0, "paid_sacrifice":sacrifice}
	var started := play_priority_card(source.x, String(unit.definition.ucla35_activated.speed), item)
	if not started:
		unit.live.erase("esther_used_round")
		ally.live.erase("esther_ready_serial")
	_refresh_local()
	_schedule_local_ai()
	return started

func _commit_marta_sacrifice(source: Vector3i, target: Vector3i) -> bool:
	var unit: Dictionary = _combat_board.get(source, {})
	var ability: Dictionary = unit.get("definition", {}).get("ucla35_activated", {})
	if ability.get("action") != MARTA_POWER or target not in _allies_in_zone(source.x, source.y, source):
		_refresh_local()
		return false
	_marta_activation_serial += 1
	unit.live["marta_sacrifice_serial"] = _marta_activation_serial
	var item := {"activated_action":MARTA_POWER, "seat":source.x, "source":source, "id":_catalog_id(unit.definition),
		"source_serial":_marta_activation_serial, "paid_cost":0, "paid_sacrifice":target}
	var started := play_priority_card(source.x, String(ability.speed), item)
	if not started:
		unit.live.erase("marta_sacrifice_serial")
	_refresh_local()
	_schedule_local_ai()
	return started

func _allies_in_zone(side: int, zone: int, omit: Vector3i) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	for col in FieldModifiers.zone_capacity(zone):
		var slot := Vector3i(side, zone, col)
		if slot != omit and _is_creature_at(slot):
			found.append(slot)
	return found

func _first_reserve_slot(side: int) -> Vector3i:
	for col in Dominance.CAPACITY:
		var slot := Vector3i(side, Dominance.RESERVE, col)
		if not _combat_board.has(slot):
			return slot
	return Vector3i(-1, -1, -1)

func _queue_captain_rally(item: Dictionary) -> void:
	var selected_ids := {}
	for target: Vector3i in item.chosen:
		if _combat_board.has(target):
			selected_ids[target] = _catalog_id(_combat_board[target].definition)
	item["selected_ids"] = selected_ids
	queue_priority_trigger(item)

func _captain_best_targets(seat: int, amount: int, limit := 2) -> Array[Vector3i]:
	var best: Array[Vector3i] = []
	var best_value := -INF
	for zone in Dominance.FRONT_COUNT:
		var allies := _allies_in_zone(seat, zone, Vector3i(-1,-1,-1))
		if allies.is_empty():
			continue
		var candidates: Array[Vector3i] = []
		candidates.assign(allies.slice(0, limit))
		var future := _combat_board.duplicate(true)
		for ally: Vector3i in candidates:
			future[ally].power += amount
		var value := _field_pressure(Dominance.totals(future, _power_field_effects())) + float(candidates.size()) * 0.6
		if value > best_value:
			best_value = value
			best = candidates
	return best

func _effect_candidates(item: Dictionary) -> Array[Vector3i]:
	var source: Vector3i = item.source
	if item.get("destroyed_action", "") == "buff_ally_in_death_zone":
		return _allies_in_zone(source.x, source.y, source)
	if item.get("activation_pick") == FULGUR_EXECUTION:
		return _fulgur_candidates(source, item.chosen)
	if item.get("activation_pick") == ESTHER_READY:
		return _esther_ready_targets(source.x, item.paid_sacrifice) if item.has("paid_sacrifice") else _esther_sacrifices(source)
	if item.get("activation_pick") == MARTA_POWER:
		return _allies_in_zone(source.x, source.y, source)
	if item.get("enter_action") == "shroud_destroy":
		return _shroud_targets(source.x)
	if item.get("enter_action", "") == "random_damage_in_chosen_field":
		var enemies: Array[Vector3i] = []
		for zone in Dominance.FRONT_COUNT:
			enemies.append_array(_allies_in_zone(1 - source.x, zone, source))
		return enemies
	if item.get("enter_action", "") == "spend_momentum_gift":
		return _allies_in_zone(source.x, source.y, source)
	if item.get("enter_action", "") == "standard_rally":
		var choices: Array[Vector3i] = []
		for zone in Dominance.FRONT_COUNT:
			choices.append_array(_allies_in_zone(source.x, zone, Vector3i(-1,-1,-1)))
		return choices
	if item.get("enter_action", "") == "captain_rally":
		var chosen: Array = item.chosen
		var candidates: Array[Vector3i] = []
		for zone in Dominance.FRONT_COUNT:
			if not chosen.is_empty() and chosen.front().y != zone:
				continue
			for ally: Vector3i in _allies_in_zone(source.x, zone, Vector3i(-1, -1, -1)):
				if ally not in chosen:
					candidates.append(ally)
		return candidates
	if item.get("enter_action", "") == "grant_field_ally_power":
		return _allies_in_zone(source.x, source.y, source)
	if item.get("enter_action", "") == "damage_enemy_on_entry_field" and source.y < Dominance.FRONT_COUNT:
		return _allies_in_zone(1 - source.x, source.y, source)
	if item.get("enter_action", "") == "damage_enemy_reserve":
		return _allies_in_zone(1 - source.x, Dominance.RESERVE, source)
	if item.get("enter_action", "") == "buff_lone_ally":
		var lone_allies: Array[Vector3i] = []
		for zone in Dominance.FRONT_COUNT:
			var allies := _allies_in_zone(source.x, zone, Vector3i(-1, -1, -1))
			if allies.size() == 1:
				lone_allies.append(allies.front())
		return lone_allies
	if item.get("enter_action", "") == "fight_enemy_on_front":
		var fighters: Array[Vector3i] = []
		for target: Vector3i in _battlefield_units():
			if target.x != source.x:
				fighters.append(target)
		return fighters
	if item.get("enter_action", "") == "damage_lone_enemy":
		var lone: Array[Vector3i] = []
		for zone in Dominance.FRONT_COUNT:
			var enemies := _allies_in_zone(1 - source.x, zone, source)
			if enemies.size() == 1:
				lone.append(enemies.front())
		return lone
	if item.get("enter_action", "") == "retreat_from_enemy_control":
		var allies: Array[Vector3i] = []
		if _first_reserve_slot(source.x).x >= 0:
			var totals := Dominance.totals(_combat_board, _power_field_effects())
			for zone in Dominance.FRONT_COUNT:
				if totals[zone][1 - source.x] > totals[zone][source.x]:
					for ally in _allies_in_zone(source.x, zone, source):
						if Dominance.can_move_by_effect(_combat_board, ally, _first_reserve_slot(source.x), _field_rotation.active_effects):
							allies.append(ally)
		return allies
	if item.get("enter_action", "") == "damage_enemy_in_controlled_field":
		var options: Array[Vector3i] = []
		var totals := Dominance.totals(_combat_board, _power_field_effects())
		for zone in Dominance.FRONT_COUNT:
			if totals[zone][1 - source.x] > totals[zone][source.x]:
				options.append_array(_allies_in_zone(1 - source.x, zone, source))
		return options
	match item.get("move_action", ""):
		"rescue_ally":
			var origin: Vector3i = item.origin
			var reserve := _first_reserve_slot(source.x)
			return _allies_in_zone(origin.x, origin.y, origin).filter(func(ally: Vector3i): return Dominance.can_move_by_effect(_combat_board, ally, reserve, _field_rotation.active_effects))
		"shield_ally":
			return _allies_in_zone(source.x, source.y, source)
		"damage_if_precontrolled":
			return _allies_in_zone(1 - source.x, source.y, source)
		"lower_enemy_power_to_one":
			return _power_reduction_targets(source.x, source.y)
		"swap_constant":
			if source.y < Dominance.FRONT_COUNT and _combat_board.has(source) and _catalog_id(_combat_board[source].definition) == item.id and not _active_constant_key(_combat_board[source]).is_empty():
				return _constant_donors(source.x, source.y)
			return []
	if item.get("enter_action", "") == "ready_ally_if_enemy_controls_both":
		var targets: Array[Vector3i] = []
		if not Dominance.totals(_combat_board, _power_field_effects()).all(func(field): return field[1 - source.x] > field[source.x]):
			return targets
		for ally: Vector3i in _allies_in_zone(source.x, Dominance.RESERVE, source):
			var live: Dictionary = _combat_board[ally].live
			if bool(live.get("exhausted", false)) or bool(live.get("summoning_sick", false)):
				targets.append(ally)
		return targets
	if item.get("enter_action", "") == "ready_exhausted_reserve_ally":
		var exhausted: Array[Vector3i] = []
		for ally: Vector3i in _allies_in_zone(source.x, Dominance.RESERVE, source):
			var live: Dictionary = _combat_board[ally].live
			if bool(live.get("exhausted", false)) and not bool(live.get("summoning_sick", false)):
				exhausted.append(ally)
		return exhausted
	return []

func _power_reduction_targets(side: int, zone: int) -> Array[Vector3i]:
	var targets: Array[Vector3i] = []
	if zone < 0 or zone >= Dominance.FRONT_COUNT:
		return targets
	for slot: Vector3i in _allies_in_zone(1 - side, zone, Vector3i(-1, -1, -1)):
		if _current_power(_combat_board, slot) in [2, 3]:
			targets.append(slot)
	return targets

func _queue_targeted_move_effect(item: Dictionary) -> void:
	var seat: int = item.source.x
	var targets := _affordable_effect_candidates(item)
	if targets.is_empty():
		return
	if item.get("move_action", "") == "swap_constant":
		if _hotseat or seat == 0:
			_pending_enter_target = item
			return
		var choice := Vector3i(-1,-1,-1)
		var best_score := 0.0
		for target: Vector3i in targets:
			var score := _constant_swap_score(item.source, target)
			if score > best_score:
				choice = target
				best_score = score
		if choice.x >= 0:
			item["target"] = choice
			item["target_id"] = _catalog_id(_combat_board[choice].definition)
			_spend_local_momentum(seat, _repulsion_tax(seat, choice))
			queue_priority_trigger(item)
		return
	if (_hotseat or seat == 0) and targets.size() > 1:
		_pending_enter_target = item
		return
	var chosen: Vector3i = targets.front()
	for target: Vector3i in targets:
		var current: Dictionary = _combat_board[target]
		var best: Dictionary = _combat_board[chosen]
		if item.get("enter_action", "") == "fight_enemy_on_front":
			if _fight_target_score(item.source, target) > _fight_target_score(item.source, chosen):
				chosen = target
		elif item.get("enter_action", "") in ["damage_enemy_reserve", "damage_enemy_on_entry_field"]:
			if _reserve_damage_target_score(seat, target, int(item.amount), String(item.id)) > _reserve_damage_target_score(seat, chosen, int(item.amount), String(item.id)):
				chosen = target
		elif item.get("move_action", "") == "lower_enemy_power_to_one":
			if _current_power(_combat_board, target) > _current_power(_combat_board, chosen):
				chosen = target
		elif int(current.power) > int(best.power) or (item.get("move_action", "") == "shield_ally" and not bool(current.live.get("shield", false)) and bool(best.live.get("shield", false))):
			chosen = target
	item["target"] = chosen
	if item.get("enter_action", "") == "fight_enemy_on_front" or item.get("destroyed_action", "") == "buff_ally_in_death_zone":
		item["target_id"] = _catalog_id(_combat_board[chosen].definition)
	_spend_local_momentum(seat, _repulsion_tax(seat, chosen))
	queue_priority_trigger(item)

func _local_highest_ally_power_delta(board: Dictionary, source: Vector3i) -> int:
	if source.y < 0 or source.y >= Dominance.FRONT_COUNT or not board.has(source):
		return 0
	var starting := _current_power(board, source)
	var highest := starting
	for slot: Vector3i in board:
		if slot.x == source.x and slot.y == source.y and slot != source:
			highest = maxi(highest, _current_power(board, slot))
	return highest - starting

func _resolve_move_effect(item: Dictionary) -> void:
	var source: Vector3i = item.source
	var unit: Dictionary = _combat_board.get(source, {})
	match item.move_action:
		"glacial_blocks":
			_summon_glacial_blocks(source, int(item.amount))
		"echo_allied_arrivals_in_zone":
			_field_followups.append_array(_echoable_allied_arrivals(source,_combat_board))
		"suppress_constants_once":
			if source.y < Dominance.FRONT_COUNT and not unit.is_empty() and _catalog_id(unit.definition) == item.id and not bool(unit.live.get("move_once_spent", false)):
				unit.live["move_once_spent"] = true
				var affected: Array[Vector3i] = []
				for slot: Vector3i in _battlefield_units():
					if slot.y != source.y or _active_constant_key(_combat_board[slot]).is_empty():
						continue
					_combat_board[slot].live["constant_suppressed"] = true
					affected.append(slot)
				_sync_death_power(_combat_board)
				_check_field_casualties()
				if not affected.is_empty() and (_online_authority or DisplayServer.get_name() != "headless"):
					play_card_effect_fx(item.id, "on_move", source, affected, {"type":"buff", "locations":[source.y]})
		"swap_constant":
			var target: Vector3i = item.target
			if _effect_candidates(item).has(target) and _catalog_id(_combat_board[target].definition) == item.target_id:
				if not Dominance.consume_effect_shield(_combat_board[target], true):
					_exchange_constants(_combat_board, source, target)
					_check_field_casualties()
					if _online_authority or DisplayServer.get_name() != "headless":
						play_card_effect_fx(item.id, "on_move", target, [source], {"type":"buff"})
		"grant_incursion_deploy":
			if not unit.is_empty() and _catalog_id(unit.definition) == item.id and source.x == _priority.active:
				_incursion_deploy[source.x] = {"turn":int(_opening.snapshot().turn), "zone":source.y}
		"claim_center_once":
			if source.y == Dominance.MIDDLE_FIELD and not unit.is_empty() and _catalog_id(unit.definition) == item.id and not bool(unit.live.get("move_once_spent", false)):
				unit.live["move_once_spent"] = true
				unit.power += int(item.amount)
				unit.live["carried_move_power"] = int(unit.live.get("carried_move_power", 0)) + int(item.amount)
				if _online_authority or DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_move", source, [source], {"type":"buff"})
		"fell_titans_once":
			if not unit.is_empty() and _catalog_id(unit.definition) == item.id and not bool(unit.live.get("move_once_spent", false)):
				var targets := _titan_targets(_combat_board, source, int(item.minimum), int(item.limit))
				if not targets.is_empty():
					unit.live["move_once_spent"] = true
					var previous := _combat_board.duplicate()
					var visual_delays := {}
					for target in targets:
						var immune := FieldModifiers.is_protected(target, _field_rotation.active_effects, _combat_board)
						_feedback_david_execution(String(item.id), source, target, immune)
						_destroy_from_local_effect(source.x, target)
						visual_delays[target] = 0.33
					_record_combat_deaths(previous, _combat_board, visual_delays)
		"sting_opposite":
			var target: Vector3i = item.target
			if _combat_board.has(target) and _catalog_id(_combat_board[target].definition) == item.target_id:
				_apply_local_status(source.x, target, "poison", 1, true)
		"match_highest_power_here":
			if not unit.is_empty() and _catalog_id(unit.definition) == item.id:
				var gain := _local_highest_ally_power_delta(_combat_board, source)
				if gain > 0:
					unit.power += gain
					unit.live["temporary_power"] = int(unit.live.get("temporary_power", 0)) + gain
					if _online_authority or DisplayServer.get_name() != "headless":
						play_card_effect_fx(item.id, "on_move", source, [source], {"type":"buff"})
		"scout_power":
			if not unit.is_empty() and _catalog_id(unit.definition) == item.id and _allies_in_zone(source.x,source.y,source).is_empty():
				unit.power += 1
				unit.live["temporary_power"] = int(unit.live.get("temporary_power", 0)) + 1
		"lower_enemy_power_to_one":
			if _effect_candidates(item).has(item.target):
				var enemy: Dictionary = _combat_board[item.target]
				var reduction := _current_power(_combat_board, item.target) - 1
				if not Dominance.consume_effect_shield(enemy, source.x != item.target.x):
					enemy.power -= reduction
					enemy.live["temporary_power"] = int(enemy.live.get("temporary_power", 0)) - reduction
				if DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_move", source, [item.target], {"type":"buff"})
		"shield_ally":
			if _effect_candidates(item).has(item.target):
				var ally: Dictionary = _combat_board[item.target]
				ally.live["shield"] = true
				if DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_move", source, [item.target], {"type":"buff"})
		"damage_if_precontrolled":
			if _effect_candidates(item).has(item.target):
				var target: Vector3i = item.target
				var previous := _combat_board.duplicate()
				var hit := _deal_local_effect_damage(source.x, target, _flat_damage(String(item.id),int(item.amount)))
				if _online_authority or DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_move", source, [target], {"type":"damage"})
				_show_strike_impact([hit], [])
				if not _combat_board.has(hit.target):
					_record_combat_deaths(previous, _combat_board)
		"rescue_ally":
			if _effect_candidates(item).has(item.target):
				_retreat_ally_by_effect(item.target)
	_render_combat_snapshot(_combat_board, [])
	_refresh_local()

func _retreat_ally_by_effect(ally_slot: Vector3i) -> void:
	var landing := _first_reserve_slot(ally_slot.x)
	if landing.x < 0 or not _combat_board.has(ally_slot):
		return
	var old_pose := _stage_pose(_slots[ally_slot])
	if not Dominance.move_by_effect(_combat_board, ally_slot, landing, _field_rotation.active_effects):
		return
	var ally: Dictionary = _combat_board[landing]
	_render_combat_snapshot(_combat_board, [])
	_play_ucla1_entry(_catalog_id(ally.definition), ally.definition, old_pose, _slots[landing])
	_queue_on_move(ally_slot, landing)

func _affordable_effect_candidates(item: Dictionary) -> Array[Vector3i]:
	# The opposing card is a shortcut to choose its field, not a creature target.
	if item.get("enter_action", "") == "random_damage_in_chosen_field" or item.get("activation_pick") == FULGUR_EXECUTION:
		return _effect_candidates(item)
	var seat: int = item.source.x
	var available := _available_momentum(seat, item.get("enter_action") == "shroud_destroy")
	return _effect_candidates(item).filter(func(target: Vector3i): return _repulsion_tax(seat, target) <= available)

func _choose_enter_target(target: Vector3i) -> bool:
	if _online_sender.is_valid():
		return _seat_in_control() == 0 and _affordable_effect_candidates(_pending_enter_target).has(target) and _submit_online("choose",{"target":OnlineWire.encode_target(target)})
	if _pending_enter_target.is_empty() or not _affordable_effect_candidates(_pending_enter_target).has(target):
		return false
	var item := _pending_enter_target
	if item.get("activation_pick") == FULGUR_EXECUTION:
		item.chosen.append(target)
		if item.chosen.size() >= 2 or _fulgur_candidates(item.source, item.chosen).is_empty():
			return _finish_enter_choice()
		_refresh_local()
		return true
	if item.get("activation_pick") == ESTHER_READY:
		if not item.has("paid_sacrifice"):
			item["paid_sacrifice"] = target
			_refresh_local()
			return true
		_pending_enter_target = {}
		return _commit_esther(item.source, item.paid_sacrifice, target)
	if item.get("activation_pick") == MARTA_POWER:
		var source: Vector3i = item.source
		_pending_enter_target = {}
		return _commit_marta_sacrifice(source, target)
	if item.get("enter_action") == "shroud_destroy":
		_pending_enter_target = {}
		_finish_shroud(int(item.source.x), target)
		_pump_priority()
		_refresh_local()
		_schedule_local_ai()
		return true
	if item.get("enter_action") == "captain_rally":
		item.chosen.append(target)
		if item.chosen.size() >= 2 or _effect_candidates(item).is_empty():
			_finish_enter_choice()
		else:
			_refresh_local()
		return true
	_pending_enter_target = {}
	if item.get("enter_action") in ["standard_rally", "random_damage_in_chosen_field"]:
		item["field"] = target.y
	item["target"] = target
	if item.get("enter_action", "") == "fight_enemy_on_front" or item.get("move_action", "") == "swap_constant" or item.get("destroyed_action", "") == "buff_ally_in_death_zone":
		item["target_id"] = _catalog_id(_combat_board[target].definition)
	var seat: int = item.source.x
	if item.get("enter_action") != "random_damage_in_chosen_field":
		_spend_local_momentum(seat, _repulsion_tax(seat, target))
	queue_priority_trigger(item)
	_refresh_local()
	# The entry animation may already be over while the human chose an ally.
	_schedule_local_ai()
	return true

func _controls_any_field(seat: int) -> bool:
	for field: Array in Dominance.totals(_combat_board, _power_field_effects()):
		if field[seat] > field[1 - seat]:
			return true
	return false

func _reserve_damage_target_score(seat: int, target: Vector3i, amount: int, id: String) -> float:
	var board := _combat_board.duplicate(true)
	var hit := Dominance.deal_effect_damage(board, target, _flat_damage(id,amount), bool(_survival_wards[target.x]))
	return (10.0 if not board.has(target) else 0.0) + float(hit.damage) + (0.25 if hit.get("shielded", false) else 0.0) - _repulsion_tax(seat, target) * 0.5

func _fight_target_score(source: Vector3i, target: Vector3i) -> float:
	var power := _current_power(_combat_board, source)
	var opposing := _current_power(_combat_board, target)
	var enemy: Dictionary = _combat_board[target]
	var enemy_defended := bool(enemy.live.get("shield", false))
	var survives := opposing < power or bool(_combat_board[source].live.get("shield", false))
	var removes := not enemy_defended and power >= opposing and power > 0
	return (12.0 if removes else 0.0) + (10.0 if survives else 0.0) + (opposing * 0.5 if removes else -opposing * 0.5) - _repulsion_tax(source.x, target) * 0.6

func _resolve_local_fight(first: Vector3i, second: Vector3i) -> void:
	if first.x == second.x or not _combat_board.has(first) or not _combat_board.has(second):
		return
	# Snapshot both strikes before applying either. Record deaths only once both strikes resolve.
	var first_power := _current_power(_combat_board, first)
	var second_power := _current_power(_combat_board, second)
	var before := _combat_board.duplicate()
	var strikes := [
		_deal_local_effect_damage(first.x, second, first_power, false, true),
		_deal_local_effect_damage(second.x, first, second_power, false, true),
	]
	_record_combat_deaths(before, _combat_board)
	_show_strike_impact(strikes, [])

func _resolve_field_revivals(seat: int) -> void:
	for entry: Dictionary in _pending_field_revivals[seat].duplicate():
		if int(entry.turn) >= _opening._turn or not _pending_field_revivals[seat].has(entry):
			continue
		_pending_field_revivals[seat].erase(entry)
		_revive_in_open_zone(seat, String(entry.id), int(entry.owner), int(entry.index))

func _revive_in_open_zone(seat: int, id: String, owner: int, grave_index: int) -> void:
	if grave_index < 0 or grave_index >= _graveyards[owner].size() or not _destroyed_grave_entries[owner].has(grave_index) or _graveyards[owner][grave_index] != id:
		return
	var available := _free_field_slots(seat)
	var landing := _first_reserve_slot(seat) if available.is_empty() else available[_summon_rng.randi_range(0, available.size() - 1)]
	if landing.x < 0 or _consume_entry_veto(seat, id):
		return
	var definition := CardDB.card(id).duplicate(true)
	definition["_ucla35_id"] = id
	if not set_card_at(seat, landing.y, landing.z, definition, _unit_power(definition), {"summoning_sick":true, "owner":owner}):
		return
	_remove_grave_entry(owner, grave_index)
	_refresh_graveyard(owner)
	_feedback_summon_landing(id, landing)
	_queue_allied_arrival(landing, definition)
	_queue_field_arrival(landing)

func _revive_random_destroyed_ally(source: Vector3i, max_cost: int) -> void:
	var seat := source.x
	var landing := _first_reserve_slot(seat)
	if landing.x < 0:
		return
	var candidates: Array[int] = []
	for index in range(_graveyards[seat].size()):
		if not _destroyed_grave_entries[seat].has(index):
			continue
		var definition := CardDB.card(String(_graveyards[seat][index]))
		if definition.get("type") == "unit" and int(definition.get("cost", max_cost + 1)) <= max_cost:
			candidates.append(index)
	if candidates.is_empty():
		return
	var picked := candidates[_summon_rng.randi_range(0, candidates.size() - 1)]
	var id := String(_graveyards[seat][picked])
	var consumes_scheduled_rebirth: bool = _pending_rebirth[seat].has(id) and _destroyed_grave_index(seat, id, true) == picked
	if _spawn_card_at(id, landing, _stage_pose(_slots[source]), true):
		_remove_grave_entry(seat, picked)
		if consumes_scheduled_rebirth:
			_pending_rebirth[seat].erase(id)
		_refresh_graveyard(seat)
		_queue_allied_arrival(landing, CardDB.card(id))
		_queue_field_arrival(landing)

func _free_field_slots(seat: int) -> Array[Vector3i]:
	var free: Array[Vector3i] = []
	for zone in Dominance.FRONT_COUNT:
		for column in FieldModifiers.zone_capacity(zone):
			var slot := Vector3i(seat, zone, column)
			if not _combat_board.has(slot):
				free.append(slot)
	return free

func _summon_tiger(source: Vector3i) -> void:
	var options := _free_field_slots(source.x)
	if options.is_empty():
		return
	var landing: Vector3i = options[_summon_rng.randi_range(0, options.size() - 1)]
	if _spawn_tiger_at(landing, _stage_pose(_slots[source])):
		_queue_allied_arrival(landing, CardDB.card(TIGER))
		_queue_field_arrival(landing)
		_drain_field_followups()

func _summon_local_skeleton(source: Vector3i) -> void:
	var options: Array[Vector3i] = []
	for column in FieldModifiers.zone_capacity(source.y):
		var slot := Vector3i(source.x, source.y, column)
		if not _combat_board.has(slot):
			options.append(slot)
	if options.is_empty():
		return
	var landing: Vector3i = options[_summon_rng.randi_range(0, options.size() - 1)]
	var id := "esqueleto_guerreiro"
	if _spawn_card_at(id, landing, _stage_pose(_slots[source])):
		_queue_allied_arrival(landing, CardDB.card(id))
		_queue_field_arrival(landing)

func _open_glacial_slots(source: Vector3i, board: Dictionary) -> Array[Vector3i]:
	var options: Array[Vector3i] = []
	if source.x not in [0, 1] or source.y < 0 or source.y >= Dominance.FRONT_COUNT:
		return options
	for column in FieldModifiers.zone_capacity(source.y):
		var slot := Vector3i(1 - source.x, source.y, column)
		if not board.has(slot):
			options.append(slot)
	return options

func _glacial_block_limit(destination: Vector3i, effect: Dictionary) -> int:
	return int(effect.get("middle_amount", 1)) if destination.y == Dominance.MIDDLE_FIELD else int(effect.get("amount", 2))

func _summon_glacial_blocks(source: Vector3i, amount: int) -> void:
	var options := _open_glacial_slots(source, _combat_board)
	if options.is_empty():
		return
	var origin := _stage_pose(_slots[source])
	var arrivals: Array[Vector3i] = []
	for i in mini(amount, options.size()):
		var landing: Vector3i = options.pop_at(_summon_rng.randi_range(0, options.size() - 1))
		if _spawn_card_at(GLACIAL_BLOCK, landing, origin):
			arrivals.append(landing)
	for landing in arrivals:
		_queue_allied_arrival(landing, CardDB.card(GLACIAL_BLOCK))
		_queue_field_arrival(landing)


func _feedback_summon_landing(id: String, landing: Vector3i) -> void:
	if _online_authority:
		_online_public_fx.append({"id":id,"seat":landing.x,"source":landing,"trigger":"summon_landing","targets":[landing],"event":{}})
	elif DisplayServer.get_name() != "headless":
		_play_summon_burst(id, landing)

func _play_summon_burst(id: String, landing: Vector3i) -> void:
	var slot: Control = _slots.get(landing)
	if is_instance_valid(slot):
		var pose := _stage_pose(slot)
		var tint := Color("#7fe0b8")
		match id:
			"esqueleto_guerreiro": tint = Color("#b99aee")
			GLACIAL_BLOCK: tint = Color("#8fdbff")
		# Same staged motes, flash and light pillar used by the original summon helper.
		var burst := SummonBurst.new().setup(pose.c, float(pose.w), tint)
		burst.name = "SummonLandingBurst"
		_canvas.add_child(burst)


func _spawn_tiger_at(landing: Vector3i, origin: Dictionary) -> bool:
	return _spawn_card_at(TIGER, landing, origin)

func _spawn_card_at(id: String, landing: Vector3i, origin: Dictionary, from_grave := false) -> bool:
	if _consume_entry_veto(landing.x, id):
		if not from_grave:
			_graveyards[landing.x].append(id)
			_refresh_graveyard(landing.x)
		return false
	var definition := CardDB.card(id).duplicate(true)
	definition["_ucla35_id"] = id
	if not set_card_at(landing.x, landing.y, landing.z, definition, _unit_power(definition), {"summoning_sick":true,"owner":landing.x}):
		return false
	_play_ucla1_entry(id, definition, origin, _slots[landing])
	_feedback_summon_landing(id, landing)
	return true

func _cheap_battlefield_units(board: Dictionary, limit: int) -> Array[Vector3i]:
	var units: Array[Vector3i] = []
	for slot: Vector3i in board:
		var cost := int(board[slot].definition.get("cost", -1))
		if slot.y < Dominance.FRONT_COUNT and cost >= 1 and cost <= limit:
			units.append(slot)
	return units

func _active_constant_key(unit: Dictionary) -> String:
	for key: String in FieldModifiers.CONSTANT_KEYS:
		if FieldModifiers.constant_value(unit, key):
			return key
	return ""

func _constant_donors(seat: int, only_zone := -1) -> Array[Vector3i]:
	var donors: Array[Vector3i] = []
	for zone in Dominance.FRONT_COUNT:
		if only_zone >= 0 and zone != only_zone:
			continue
		for candidate: Vector3i in _allies_in_zone(1 - seat, zone, Vector3i(-1, -1, -1)):
			if not _active_constant_key(_combat_board[candidate]).is_empty():
				donors.append(candidate)
	return donors

func _remove_active_constant(unit: Dictionary, key: String) -> void:
	if unit.live.get("stolen_constant", {}).has(key):
		unit.live.erase("stolen_constant")
		unit.live.erase("stolen_constant_from")
	else:
		unit.live["lost_constant"] = key

func _give_active_constant(unit: Dictionary, key: String, value: Variant, donor_name: String) -> void:
	if unit.live.get("lost_constant", "") == key and unit.definition.get(key, null) == value:
		unit.live.erase("lost_constant")
	else:
		unit.live["stolen_constant"] = {key:value}
		unit.live["stolen_constant_from"] = donor_name

func _exchange_constants(board: Dictionary, source: Vector3i, target: Vector3i) -> void:
	var a: Dictionary = board[source]
	var b: Dictionary = board[target]
	var a_key := _active_constant_key(a)
	var b_key := _active_constant_key(b)
	var a_value: Variant = FieldModifiers.constant_value(a, a_key)
	var b_value: Variant = FieldModifiers.constant_value(b, b_key)
	_remove_active_constant(a, a_key)
	_remove_active_constant(b, b_key)
	_give_active_constant(a, b_key, b_value, String(b.definition.get("name", "")))
	_give_active_constant(b, a_key, a_value, String(a.definition.get("name", "")))
	_sync_death_power(board)

func _constant_swap_score(source: Vector3i, target: Vector3i) -> float:
	if bool(_combat_board[target].live.get("shield", false)):
		return 0.0
	var after_board := _combat_board.duplicate(true)
	_exchange_constants(after_board, source, target)
	var before := Dominance.totals(_combat_board, _power_field_effects())
	var after := Dominance.totals(after_board, _power_field_effects())
	var value := -0.5 * _repulsion_tax(source.x, target)
	for field in Dominance.FRONT_COUNT:
		value += float(after[field][source.x] - before[field][source.x] - after[field][target.x] + before[field][target.x])
	for slot in [source, target]:
		var guard_gain := int(bool(FieldModifiers.constant_value(after_board[slot], "ucla35_damage_guard"))) - int(bool(FieldModifiers.constant_value(_combat_board[slot], "ucla35_damage_guard")))
		value += guard_gain * (0.35 if slot == source else -0.35)
	return value

func _steal_local_constant(source: Vector3i, id: String) -> void:
	var thief: Dictionary = _combat_board.get(source, {})
	if thief.is_empty() or _catalog_id(thief.definition) != id or thief.live.has("stolen_constant"):
		return
	var donors := _constant_donors(source.x)
	if donors.is_empty():
		return
	var target := donors[_constant_rng.randi_range(0, donors.size() - 1)]
	var donor: Dictionary = _combat_board[target]
	if Dominance.consume_effect_shield(donor, true):
		return
	var key := _active_constant_key(donor)
	thief.live["stolen_constant"] = {key: FieldModifiers.constant_value(donor, key)}
	thief.live["stolen_constant_from"] = String(donor.definition.get("name", ""))
	_remove_active_constant(donor, key)
	_sync_death_power(_combat_board)
	_check_field_casualties()
	if _online_authority or DisplayServer.get_name() != "headless":
		play_card_effect_fx(id, "on_enter", target, [source], {"type":"buff"})

func _resolve_self_mill(id: String, seat: int, target: Variant, card: Dictionary, item: Dictionary) -> void:
	var config: Dictionary = card.ucla35_self_mill
	var can_mill := true
	if config.reward == "recover_chosen":
		can_mill = target is Vector3i and target.x == seat and _combat_board.has(target) and _catalog_id(_combat_board[target].definition) == item.get("sacrifice_id", "")
		if can_mill:
			can_mill = _sacrifice_at(seat, target)
	if can_mill:
		var offset: int = _graveyards[seat].size()
		var milled := _mill_local_deck(seat, FormatCardText.self_mill_amount(card, _match_format))
		if config.reward == "draw_if_creature":
			if milled.any(func(card_id): return CardDB.card(card_id).get("type", "") == "unit"):
				_opening.draw(seat, 1)
		elif not milled.is_empty() and (_is_formation() or _local_hand(seat).size() < OpeningMatch.HAND_LIMIT):
			if not _hotseat and not _online_authority and seat == 1:
				var picked := 0
				for i in range(1, milled.size()):
					if _card_cost(milled[i]) > _card_cost(milled[picked]):
						picked = i
				_remove_grave_entry(seat, offset + picked)
				_opening.add_to_hand(seat, milled[picked])
			elif milled.size() == 1:
				_remove_grave_entry(seat, offset)
				_opening.add_to_hand(seat, milled[0])
			else:
				var choices: Array = []
				for i in milled.size():
					var card_id := milled[i]
					choices.append({"id":card_id,"index":offset+i,"cost":_card_cost(card_id),"name":String(CardDB.card(card_id).get("name",card_id))})
				_pending_enter_target = {"source":target,"tribute_recover":choices}
	_graveyards[seat].append(id)
	_refresh_graveyard(seat)

func _sync_tribute_picker() -> void:
	if _online_authority:
		return
	var choices: Array = _pending_enter_target.get("tribute_recover", [])
	if choices.is_empty() or _seat_in_control() != _visible_seat or is_instance_valid(_handoff):
		if is_instance_valid(_tribute_picker):
			_tribute_picker.dismiss()
		return
	if not is_instance_valid(_tribute_picker):
		_tribute_picker = preload("res://scripts/ucla35/formation_revive_hud.gd").new()
		_canvas.add_child(_tribute_picker)
		_tribute_picker.choice_requested.connect(_choose_tribute_recovery)
		_tribute_picker.card_inspected.connect(func(id): open_card_overlay(id))
		_fit_modal_wings(_tribute_picker)
	_tribute_picker.present(choices, "TRIBUTO AO ABISMO", "Escolha uma carta moída para pôr na mão.", false)

func _choose_tribute_recovery(index: int) -> void:
	if _online_sender.is_valid():
		_submit_online("tribute_recovery35", {"index":index})
	else:
		_apply_tribute_recovery(_visible_seat,index)

func _apply_tribute_recovery(seat: int, index: int) -> bool:
	var choices: Array = _pending_enter_target.get("tribute_recover", [])
	if _seat_in_control() != seat or index < 0 or index >= _graveyards[seat].size():
		return false
	var id := String(_graveyards[seat][index])
	if not choices.any(func(row): return int(row.index) == index and row.id == id):
		return false
	_pending_enter_target = {}
	_remove_grave_entry(seat,index)
	_opening.add_to_hand(seat,id)
	_refresh_graveyard(seat)
	_refresh_local()
	_pump_priority()
	_schedule_local_ai()
	return true

func _mill_local_deck(seat: int, amount: int) -> Array[String]:
	var cards := _opening.mill(seat, amount)
	if cards.is_empty():
		return cards
	_graveyards[seat].append_array(cards)
	_refresh_graveyard(seat)
	_show_local_mill(seat, cards)
	# Count actual cards milled by either player. The remainder follows each
	# creature between zones but resets if that card leaves the board.
	for slot: Vector3i in _combat_board:
		var listener: Dictionary = _combat_board[slot]
		var threshold := int(listener.definition.get("ucla35_gain_per_milled", 0))
		if threshold <= 0:
			continue
		var total := int(listener.live.get("mill_progress", 0)) + cards.size()
		listener.power += floori(float(total) / float(threshold))
		listener.live["mill_progress"] = total % threshold
	return cards

func _resolve_enter_effect(item: Dictionary) -> void:
	var source: Vector3i = item.source
	var targets: Array = []
	var kind := "buff"
	match item.enter_action:
		"gain_empty_orb_if_behind":
			var ours := int(_max_orbs[source.x])
			if ours <= int(item.threshold) or ours < int(_max_orbs[1 - source.x]):
				_gain_empty_orbs(source.x, int(item.amount))
		"gain_empty_orb_if_not_ahead":
			if int(_max_orbs[source.x]) <= int(_max_orbs[1 - source.x]):
				_gain_empty_orbs(source.x, int(item.amount))
		"refill_orbs_with_unit_lock":
			if int(_max_orbs[source.x]) != int(_max_orbs[1 - source.x]):
				var empty := int(_max_orbs[source.x]) - int(_filled[source.x])
				var refill := clampi(empty, 0, int(item.amount))
				if refill > 0:
					_filled[source.x] += refill
					_units_only[source.x] = true
		"draw_both":
			_opening.draw(source.x, int(item.amount))
			_opening.draw(1 - source.x, int(item.amount))
		"revive_random_destroyed_ally":
			_revive_random_destroyed_ally(source, int(item.amount))
		"mill_both":
			_mill_local_deck(source.x, int(item.amount))
			_mill_local_deck(1 - source.x, int(item.amount))
		"cleanse_allies_here":
			for ally: Vector3i in _allies_in_zone(source.x, source.y, source):
				var live: Dictionary = _combat_board[ally].live
				var affected := int(live.get("poison", 0)) > 0 or int(live.get("bleeding", 0)) > 0
				if affected:
					live.erase("poison")
					live.erase("bleeding")
					live.erase("poison_move_lock")
					targets.append(ally)
		"claim_first_star":
			if _stars[source.x] == 0 and Dominance.checkpoint_scorer(_combat_board, _power_field_effects()) == source.x:
				if _is_formation():
					var award := _formation_stars.grant(_stars, source.x, _opening._turn)
					if award.awarded == 1:
						_stars = award.stars
						_update_dominance_hud(source.x)
				else:
					_stars[source.x] = 1
					_star_block_through_round[source.x] = (int(_opening.snapshot().turn) + 1) >> 1
					_update_dominance_hud(source.x)
		"sacrifice_weakest_ally_here":
			var weakest := _weakest_allies_in_zone(source.x, int(item.played_zone), source)
			if not weakest.is_empty():
				_sacrifice_at(source.x, weakest[_summon_rng.randi_range(0, weakest.size() - 1)])
		"sweep_cheap_fields":
			var casualties := _cheap_battlefield_units(_combat_board, int(item.amount))
			if not casualties.is_empty():
				var before := _combat_board.duplicate()
				if _online_authority or DisplayServer.get_name() != "headless":
					play_card_effect_fx(item.id, "on_enter", source, casualties, {"type":"destroy", "area":true, "locations":range(Dominance.FRONT_COUNT)})
				for victim in casualties:
					_destroy_from_local_effect(source.x, victim, true)
				_record_combat_deaths(before, _combat_board)
		"summon_tiger":
			_summon_tiger(source)
		"steal_enemy_constant":
			_steal_local_constant(source, String(item.id))
		"grant_next_unit_own_field":
			if source.x == _priority.active:
				_next_unit_deploy_turn[source.x] = int(_opening.snapshot().turn)
		"fight_enemy_on_front":
			var target: Vector3i = item.target
			if _combat_board.has(source) and _catalog_id(_combat_board[source].definition) == item.id and _effect_candidates(item).has(target) and _catalog_id(_combat_board[target].definition) == item.target_id:
				_resolve_local_fight(source, target)
		"ready_ally_if_enemy_controls_both":
			var target: Vector3i = item.target
			if _effect_candidates(item).has(target):
				var unit: Dictionary = _combat_board[target]
				unit.live.erase("summoning_sick")
				unit.live.erase("exhausted")
				targets = [target]
		"damage_enemy_in_controlled_field", "damage_lone_enemy", "damage_enemy_reserve", "damage_enemy_on_entry_field":
			if _effect_candidates(item).has(item.target):
				var target: Vector3i = item.target
				var previous := _combat_board.duplicate()
				var hit := _deal_local_effect_damage(source.x, target, _flat_damage(String(item.id),int(item.amount)))
				_show_strike_impact([hit], [])
				if not _combat_board.has(hit.target):
					_record_combat_deaths(previous, _combat_board)
				kind = "damage"
				targets = [target]
		"rally_field":
			for target: Vector3i in _allies_in_zone(source.x, source.y, Vector3i(-1, -1, -1)):
				var ally: Dictionary = _combat_board[target]
				ally.power += int(item.amount)
				ally.live["temporary_power"] = int(ally.live.get("temporary_power", 0)) + int(item.amount)
				targets.append(target)
		"ready_exhausted_reserve_ally":
			var target: Vector3i = item.target
			if _effect_candidates(item).has(target):
				_combat_board[target].live.erase("exhausted")
				targets = [target]
		"power_if_opponent_leads":
			var self_unit: Dictionary = _combat_board.get(source, {})
			if not self_unit.is_empty() and _catalog_id(self_unit.definition) == item.id and _controls_any_field(1 - source.x):
				self_unit.power += int(item.amount)
				targets = [source]
		"draw_on_enemy_arrival":
			_opening.draw(source.x,int(item.amount))
		"draw_if_established":
			if not _allies_in_zone(source.x, Dominance.RESERVE, source).is_empty() and _controls_any_field(source.x):
				_opening.draw(source.x, int(item.amount))
		"retreat_from_enemy_control":
			if _effect_candidates(item).has(item.target):
				_retreat_ally_by_effect(item.target)
		"buff_lone_ally":
			if _effect_candidates(item).has(item.target):
				var ally: Dictionary = _combat_board[item.target]
				ally.power += int(item.amount)
				ally.live["temporary_power"] = int(ally.live.get("temporary_power", 0)) + int(item.amount)
				targets = [item.target]
		"random_damage_in_chosen_field":
			var zone := int(item.field)
			if zone in range(Dominance.FRONT_COUNT):
				var candidates := _allies_in_zone(1 - source.x, zone, source)
				var strikes: Array = []
				var before := _combat_board.duplicate()
				for unused in mini(int(item.count), candidates.size()):
					var chosen: Vector3i = candidates.pop_at(_summon_rng.randi_range(0, candidates.size() - 1))
					targets.append(chosen)
					strikes.append(_deal_local_effect_damage(source.x, chosen, _flat_damage(String(item.id),int(item.amount))))
				kind = "damage"
				_record_combat_deaths(before, _combat_board)
				if not strikes.is_empty():
					_show_strike_impact(strikes, [])
		"spend_momentum_gift":
			var amount := int(_filled[source.x])
			_filled[source.x] = 0
			var target: Vector3i = item.get("target", Vector3i(-1,-1,-1))
			if amount > 0 and _effect_candidates(item).has(target):
				_combat_board[target].power += amount
				targets = [target]
		"standard_rally":
			if int(item.field) in range(Dominance.FRONT_COUNT):
				for ally: Vector3i in _allies_in_zone(source.x, int(item.field), Vector3i(-1, -1, -1)):
					_combat_board[ally].power += int(item.amount)
					targets.append(ally)
		"captain_rally":
			var chosen: Array = item.chosen
			if not chosen.is_empty():
				var zone: int = chosen.front().y
				for ally: Vector3i in chosen.slice(0, 2):
					if ally.x == source.x and ally.y == zone and zone < Dominance.FRONT_COUNT and ally not in targets and _combat_board.has(ally) and _catalog_id(_combat_board[ally].definition) == item.selected_ids.get(ally):
						_combat_board[ally].power += int(item.amount)
						targets.append(ally)
		"grant_field_ally_power":
			if _effect_candidates(item).has(item.target):
				_combat_board[item.target].power += int(item.amount)
				targets = [item.target]

	_render_combat_snapshot(_combat_board, _combat_life)
	if (_online_authority or DisplayServer.get_name() != "headless") and not targets.is_empty():
		play_card_effect_fx(item.id, "on_enter", source, targets, {"type": kind, "locations": [source.y]})
	_refresh_local()

func _check_field_casualties() -> void:
	if _sweeping_field_casualties or _combat_board.is_empty():
		return
	var before := _combat_board.duplicate()
	var changed := true
	while changed:
		changed = false
		for slot: Vector3i in _combat_board.keys():
			if _has_lethal_marked_damage(slot) and not FieldModifiers.is_protected(slot, _field_rotation.active_effects, _combat_board):
				if _serene_ward[slot.x]:
					_destroy_from_local_effect(slot.x, slot)
				else:
					_combat_board.erase(slot)
				changed = true
	if before.size() != _combat_board.size():
		_sweeping_field_casualties = true
		_record_combat_deaths(before, _combat_board)
		_render_combat_snapshot(_combat_board, [])
		_sweeping_field_casualties = false

func _refresh_local() -> void:
	if not _local_play:
		return
	if not _online_sender.is_valid():
		_check_field_casualties()
	if _is_formation():
		_formation_stars.observe(_formation_control(_combat_board))
		_update_formation_score()
	for seat in 2:
		var row: Array = []
		for orb in int(_max_orbs[seat]):
			row.append(orb < int(_filled[seat]))
		set_momentum(seat, row, _temp_orbs[seat])
		_battery_meters[seat].setup(_battery[seat], BATTERY_CAP)
	if _hotseat and not _online_authority:
		_sync_hotseat()
	elif not _hotseat and is_instance_valid(_hand_view):
		_hand_view.show_hand(_local_hand(0), _carried_move_power[0], _hand_cost_overrides(0))
	_sync_formation_prompts()
	_sync_tribute_picker()
	var active_indices: Array = []
	var hand := _local_hand(_visible_seat) if _visible_seat >= 0 else []
	for i in hand.size():
		if not _legal_targets(_visible_seat, i).is_empty():
			active_indices.append(i)
	if _selection not in active_indices:
		_selection = -1
	if _selection < 0:
		_pira_mode = -1
	_refresh_pira_zone_picker()

	var placement_index := _drag_index if _drag_index >= 0 else _selection
	var targets := _legal_targets(_visible_seat, placement_index) if _visible_seat >= 0 else []
	var placement_id := String(hand[placement_index]) if placement_index >= 0 and placement_index < hand.size() else ""
	if not _offering_pick.is_empty() and (placement_id != OFFERING or placement_index != int(_offering_pick.index) or _visible_seat != int(_offering_pick.seat) or int(_offering_pick.sid) not in targets):
		_offering_pick = {}
	_refresh_counter_picker(placement_index, placement_id, targets)
	var deployment_rule := ""
	var auto_reserve := false
	if placement_index >= 0 and placement_index < hand.size():
		var id := String(hand[placement_index])
		if CardDB.card(id).get("type", "") == "unit":
			deployment_rule = "direct" if not _auto_reserve_card(id) else ""
		auto_reserve = _auto_reserve_card(id) and not targets.is_empty()
		if auto_reserve:
			targets = [_first_reserve_slot(_visible_seat)]
	var showing_placement := not deployment_rule.is_empty() and not targets.is_empty()
	if not _offering_pick.is_empty():
		targets = _sacrifice_targets(_visible_seat)
	var battle_choices := _formation_candidates(_visible_seat)
	var duel_attackers := _duel_attackers(_visible_seat)
	var defending := _pending_enter_target.has("duel") and _visible_seat == _seat_in_control() and not is_instance_valid(_handoff)
	_duel_mode = _duel_mode and not duel_attackers.is_empty()
	_duel_button.visible = defending or not duel_attackers.is_empty()
	_duel_button.disabled = _online_sender.is_valid() and _online_awaiting
	_duel_button.text = "BLOQUEAR" if defending else ("CANCELAR DUELO" if _duel_mode else "DESAFIAR DUELO")
	if _is_formation():
		_duel_button.visible = not battle_choices.is_empty() or _formation_select
		_duel_button.text = "CANCELAR BATALHA" if _formation_select else "FORMAR ATAQUE"
		_duel_button.tooltip_text = "Uma batalha por turno. Selecione criaturas prontas do mesmo campo."
	if _formation_select:
		active_indices.clear()
		var field: int = _formation_attackers[0].y if not _formation_attackers.is_empty() else -1
		var eligible: Array[Vector3i] = []
		eligible.assign(battle_choices.filter(func(slot): return field < 0 or slot.y == field))
		targets = eligible
	elif defending:
		targets = _duel_blockers(_pending_enter_target.source)
	elif _duel_mode:
		targets = duel_attackers
	elif not _pending_enter_target.is_empty() and (not _online_sender.is_valid() or _seat_in_control() == 0):
		targets = _affordable_effect_candidates(_pending_enter_target)
	elif _move_source.x >= 0:
		targets = _local_move_targets(_move_source)
	_hand_view.set_playable(active_indices, _selection)
	for coordinate in _slots:
		var slot = _slots[coordinate]
		slot.set_drag_glow({}, false)
		slot.ability_glow = not _available_slot_ability(coordinate).is_empty()
		slot.highlighted = coordinate in targets or coordinate == _move_source or coordinate in _formation_attackers
		if slot.occupied:
			var tax := _repulsion_tax(_visible_seat, coordinate) if _visible_seat >= 0 and coordinate in targets else 0
			var live: Dictionary = _combat_board.get(coordinate, {}).get("live", {})
			var from_name := String(live.get("stolen_constant_from", ""))
			slot.tooltip_text = "Repulsão: +%d Momentum para mirar." % tax if tax > 0 else "Botão direito para inspecionar."
			if not from_name.is_empty():
				slot.tooltip_text += "\nConstante roubada de %s." % from_name
			if bool(live.get("constant_suppressed", false)):
				slot.tooltip_text += "\nConstante desativada at\u00e9 o fim da rodada."
			if live.has("lost_constant"):
				slot.tooltip_text += "\nConstante roubada pelo oponente."
			if live.has("sacrificed_constant"):
				slot.tooltip_text += "\nConstante sacrificada nesta passagem em jogo."
			if live.has("incursion_sacrifice_round"):
				slot.tooltip_text += "\nSacrifique ap\u00f3s a checagem desta rodada."
		elif (showing_placement or auto_reserve) and coordinate in targets:
			slot.tooltip_text = "Jogar na Retaguarda" if coordinate.y == Dominance.RESERVE else "Jogar direto neste campo"
			if coordinate.y == _incursion_zone(coordinate.x):
				slot.tooltip_text += "\nIncurs\u00e3o: sacrifique ap\u00f3s a checagem da rodada."
		elif _move_source.x >= 0 and coordinate in targets and FieldModifiers.move_cost(coordinate, _field_rotation.active_effects) > 0:
			slot.tooltip_text = "Pedágio: custa 1 Momentum para mover para cá."
		else:
			slot.tooltip_text = "Espaço livre"
		slot.queue_redraw()
	if _online_sender.is_valid() and not _pending_enter_target.is_empty() and _seat_in_control() != 0:
		_turn_hint.text = "O oponente está escolhendo."
	elif not _pending_enter_target.is_empty():
		if _pending_enter_target.has("tribute_recover"):
			_turn_hint.text = "Tributo ao Abismo: escolha uma das cartas moídas."
		elif _pending_enter_target.get("activation_pick") == FULGUR_EXECUTION:
			_turn_hint.text = "Fulgurvoltz: escolha até dois inimigos destacados ou confirme."
		elif _picking_esther():
			_turn_hint.text = "Escolha um aliado exaurido em um campo." if _pending_enter_target.has("paid_sacrifice") else "Escolha outro aliado na zona da Esther para sacrificar."
		elif _picking_marta_sacrifice():
			_turn_hint.text = "Escolha outro aliado na zona da Marta para sacrificar."
		elif _pending_enter_target.get("destroyed_action", "") == "buff_ally_in_death_zone":
			_turn_hint.text = "Escolha um aliado na zona onde o Rato foi destruído."
		elif _optional_constant_swap():
			_turn_hint.text = "Escolha um inimigo neste campo para trocar Constantes, ou pule."
		elif _pending_enter_target.has("duel"):
			_turn_hint.text = "Escolha um aliado pronto deste campo."
		elif _pending_enter_target.has("counter_tax"):
			_turn_hint.text = "Pague para manter o efeito na Pilha, ou deixe anular."
		elif _pending_enter_target.get("enter_action") == "captain_rally":
			_turn_hint.text = "Escolha até dois aliados no mesmo campo." if _pending_enter_target.chosen.is_empty() else "Escolha outro aliado neste campo ou confirme."
		elif _pending_enter_target.get("enter_action") == "shroud_destroy":
			_turn_hint.text = "Pacto de Mortalha: escolha um inimigo para destruir."
		elif _pending_enter_target.get("enter_action") == "random_damage_in_chosen_field":
			_turn_hint.text = "Lucien: clique em um inimigo para escolher o campo. Os alvos serão aleatórios."
		elif _pending_enter_target.get("enter_action") == "spend_momentum_gift":
			_turn_hint.text = "Voltexz: escolha outro aliado nesta zona."
		elif _pending_enter_target.get("enter_action") == "standard_rally":
			_turn_hint.text = "Clique em um aliado para fortalecer todo o seu lado daquele campo."
		elif _pending_enter_target.get("enter_action", "") == "damage_enemy_in_controlled_field":
			_turn_hint.text = "Escolha uma criatura inimiga num campo que o oponente controla."
		elif _pending_enter_target.get("enter_action", "") == "ready_ally_if_enemy_controls_both":
			_turn_hint.text = "Escolha outra criatura aliada na sua Retaguarda."
		elif _pending_enter_target.get("enter_action", "") == "damage_enemy_on_entry_field":
			_turn_hint.text = "Escolha um inimigo neste campo."
		elif _pending_enter_target.get("enter_action", "") == "damage_enemy_reserve":
			_turn_hint.text = "Escolha um inimigo na Retaguarda do oponente."
		elif _pending_enter_target.get("enter_action", "") == "buff_lone_ally":
			_turn_hint.text = "Escolha um aliado que esteja sozinho do seu lado em um campo."
		elif _pending_enter_target.get("enter_action", "") == "fight_enemy_on_front":
			_turn_hint.text = "Escolha um inimigo em qualquer campo para lutar."
		elif _pending_enter_target.get("enter_action", "") == "damage_lone_enemy":
			_turn_hint.text = "Escolha um inimigo que esteja sozinho do lado dele no campo."
		elif _pending_enter_target.get("enter_action", "") == "retreat_from_enemy_control":
			_turn_hint.text = "Escolha um aliado num campo que o oponente controla."
		elif _pending_enter_target.get("enter_action", "") == "grant_field_ally_power":
			_turn_hint.text = "Escolha outra criatura aliada neste campo de batalha."
		elif _pending_enter_target.get("enter_action", "") == "ready_exhausted_reserve_ally":
			_turn_hint.text = "Escolha um aliado exaurido na sua Retaguarda."
		else:
			_turn_hint.text = "Escolha uma criatura inimiga." if _pending_enter_target.get("move_action", "") in ["damage_if_precontrolled", "lower_enemy_power_to_one"] else ("Escolha um aliado." if _pending_enter_target.has("move_action") else "Escolha um aliado vizinho.")
	elif _formation_select:
		var preview := _formation_preview()
		_turn_hint.text = "Escolha quem vai atacar." if preview.is_empty() else "ATAQUE %d   ·   DEFESA %d" % preview.outgoing
	elif _duel_mode:
		_turn_hint.text = "Escolha um aliado pronto com um inimigo à frente."
	elif not _offering_pick.is_empty():
		_turn_hint.text = "Oferenda ao Vazio: escolha um aliado para sacrificar."
	elif placement_id in [SHROUD, "tributo_ao_abismo"]:
		_turn_hint.text = "Escolha um aliado para sacrificar."
	elif auto_reserve:
		_turn_hint.text = "Solte na mesa para jogar na Retaguarda."
	elif showing_placement:
		var has_field := targets.any(func(target): return target is Vector3i and target.y < Dominance.FRONT_COUNT)
		var has_reserve := targets.any(func(target): return target is Vector3i and target.y == Dominance.RESERVE)
		if has_field and has_reserve:
			_turn_hint.text = "Jogue num campo iluminado ou na Retaguarda."
		elif has_field:
			_turn_hint.text = "Jogue num campo iluminado. Retaguarda cheia."
		else:
			_turn_hint.text = "Apenas Retaguarda: nenhum campo válido com espaço."
	elif _move_source.x >= 0:
		_turn_hint.text = "Escolha o destino."
	elif _selection >= 0:
		_turn_hint.text = "Escolha um alvo na Pilha." if placement_id in STACK_COUNTERS else ("Escolha um campo ou Retaguarda." if placement_id == PIRA else "Escolha um alvo ou espaço iluminado.")
	else:
		var hints := PackedStringArray()
		if _incursion_zone(_visible_seat) >= 0:
			hints.append("Incursão liberada.")
		elif _visible_seat >= 0 and _entry_veto[_visible_seat] > 0:
			hints.append("Veto armado.")
		if _visible_seat >= 0 and _units_only[_visible_seat]:
			hints.append("Eletroad: só criaturas.")
		elif _has_next_unit_deploy(_visible_seat):
			hints.append("Próxima criatura pode entrar direto.")
		_turn_hint.text = "\n".join(hints)
	_update_deployment_hud()
	_turn_hint.add_theme_color_override("font_color", Color("#a9d6ff") if _priority.active == 0 else Color("#ffad9a"))
	_update_formation_badges()
	_update_combat_button()
	_update_aim_arrow(get_global_mouse_position())
	_present_game_over()

func _local_response_offered(_seat: int, _occupied: bool) -> void:
	_refresh_local()
	_schedule_local_ai()

func _schedule_local_ai(_ignored: int = -1) -> void:
	if _online_authority or (_is_formation() and (_opening.is_mulligan() or _formation_discard_seat >= 0)) or not _local_play or _online_sender.is_valid() or _hotseat or _ai_pending or _winner >= 0 or _combat_busy or _animating_entry > 0 or _resolving_card_fx or not _pending_enter_target.is_empty():
		return
	if _priority.offered_seat() != 1 and (_priority.offered_seat() != -1 or _priority.active != 1):
		return
	_ai_pending = true
	_run_local_ai.call_deferred()

func _run_local_ai() -> void:
	if _hotseat:
		return
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.30).timeout
	_ai_pending = false
	if not is_inside_tree() or _winner >= 0 or _combat_busy or _animating_entry > 0 or _resolving_card_fx or not _pending_enter_target.is_empty():
		return
	var offered := _priority.offered_seat()
	if _priority.combat_running or (offered != 1 and (offered != -1 or _priority.active != 1)):
		return
	if offered == 1 and not _priority.stack.is_empty() and _local_ability_source(1, "serene_sacrifice").x >= 0:
		var threat: Dictionary = _priority.stack.back()
		var threat_target = threat.get("target")
		var from_enemy := int(threat.get("seat", threat.get("source", Vector3i(-1, -1, -1)).x)) == 0
		var protects: bool = from_enemy and threat.get("id", "") == FLOOD and _battlefield_units().any(func(slot): return slot.x == 1)
		if from_enemy and threat_target is Vector3i and threat_target.x == 1 and _combat_board.has(threat_target) and not FieldModifiers.is_protected(threat_target, _field_rotation.active_effects, _combat_board):
			var amount := int(threat.get("amount", _direct_spell_damage(String(threat.get("id", "")))))
			var preview := Dominance.deal_effect_damage(_combat_board.duplicate(true), threat_target, amount, true)
			protects = bool(preview.get("saved", false)) or (threat.get("id", "") == DROWN and not bool(_combat_board[threat_target].live.get("shield", false)))
		if protects and _activate_local_ability(1, "serene_sacrifice"):
			return
	var fulgur := _local_ability_source(1, FULGUR_EXECUTION)
	if fulgur.x >= 0:
		var picks: Array[Vector3i] = []
		for unused in 2:
			var options := _fulgur_candidates(fulgur, picks)
			options = options.filter(func(slot: Vector3i):
				return not FieldModifiers.is_protected(slot, _field_rotation.active_effects, _combat_board) and not bool(_combat_board[slot].live.get("shield", false)))
			if options.is_empty():
				break
			options.sort_custom(func(a: Vector3i, b: Vector3i): return _current_power(_combat_board,a) > _current_power(_combat_board,b))
			picks.append(options.front())
		if not picks.is_empty() and (picks.size() == 2 or _current_power(_combat_board, picks.front()) >= 4):
			if _commit_fulgur_execution(fulgur, picks):
				return
	var naelthos := _local_ability_source(1, NAELTHOS_RENEWAL)
	if naelthos.x >= 0:
		var wounded := _allies_in_zone(1,naelthos.y,Vector3i(-1,-1,-1)).any(func(slot):
			var unit: Dictionary = _combat_board[slot]
			return int(unit.damage) > 0 or int(unit.live.get("poison",0)) > 0 or int(unit.live.get("bleeding",0)) > 0)
		if wounded and _activate_local_ability(1,NAELTHOS_RENEWAL):
			return
	var pusher := _local_ability_source(1, "push_opposite")
	if pusher.x >= 0:
		var totals: Array = Dominance.totals(_combat_board, _power_field_effects())[pusher.y]
		if int(totals[0]) >= int(totals[1]) and _activate_local_ability(1, "push_opposite"):
			return
	if _local_ability_source(1, "recover_last_destroyed").x >= 0 and _activate_local_ability(1, "recover_last_destroyed"):
		return
	var marta := _local_ability_source(1, MARTA_POWER)
	if marta.x >= 0:
		for ally: Vector3i in _allies_in_zone(1, marta.y, marta):
			if _current_power(_combat_board, ally) == 0 and _commit_marta_sacrifice(marta, ally):
				return
	var esther := _local_ability_source(1, ESTHER_READY)
	if esther.x >= 0:
		for ally: Vector3i in _esther_sacrifices(esther):
			if _current_power(_combat_board, ally) <= 1:
				for target: Vector3i in _esther_ready_targets(1, ally):
					if _current_power(_combat_board, target) >= 3 and _commit_esther(esther, ally, target):
						return
	for slot: Vector3i in _combat_board.keys():
		if slot.x == 1 and _ossuary_available(slot) and _request_ossuary_revive(slot):
			return
	if (_ai_formation_battle() if _is_formation() else _ai_duel()) or _ai_move_ready():
		return
	var hand := _local_hand(1)
	var best := -INF
	var index := -1
	var picked: Variant
	var crystal := -1
	for i in hand.size():
		var id := String(hand[i])
		var targets := _legal_targets(1, i)
		if id == OpeningMatch.CRYSTAL and not targets.is_empty():
			crystal = i
			continue
		var d := CardDB.card(id)
		for target in targets:
			var score := _ai_card_score(d, id, target)
			if score > best:
				best = score
				index = i
				picked = target
	if index >= 0 and best > 0:
		_play_local_card(1, index, picked)
		_schedule_local_ai()
	elif crystal >= 0 and hand.any(func(id): return _card_cost(String(id)) == int(_filled[1]) + 1):
		_play_local_card(1, crystal, -1)
		_schedule_local_ai()
	elif offered == 1:
		pass_response(1)
		_schedule_local_ai()
	else:
		request_combat()
	_refresh_local()

func _field_pressure(totals: Array) -> float:
	var rank := 0.0
	for line: Array in totals:
		var delta := int(line[1]) - int(line[0])
		rank += clampf(float(delta), -5.0, 5.0) * 0.55
	var counts := Dominance.fields_controlled(totals)
	return rank + (3.0 * (counts[1] - counts[0])) + (10.0 if counts[1] > counts[0] else (-10.0 if counts[0] > counts[1] else 0.0))

func _ai_move_ready() -> bool:
	if not _can_move_now(1):
		return false
	var totals := Dominance.totals(_combat_board, _power_field_effects())
	var best := 0.0
	var source := Vector3i(-1, -1, -1)
	var destination := source
	for slot: Vector3i in _combat_board:
		if slot.x != 1:
			continue
		var unit: Dictionary = _combat_board[slot]
		for target in _local_move_targets(slot):
			if target.y == Dominance.RESERVE:
				continue
			var future := _combat_board.duplicate()
			if not Dominance.move_by_effect(future, slot, target, _field_rotation.active_effects):
				continue
			future[target] = unit.duplicate(true)
			future[target].live["exhausted"] = true
			var move_effect: Dictionary = unit.definition.get("ucla35_on_move", {})
			var action := String(move_effect.get("action", ""))
			if FieldModifiers.move_trigger_blocked(slot, target, _field_rotation.active_effects):
				action = ""
			var lethal_arrival := _field_effect(target.y) == "first_arrival_destroy" and not bool(_first_arrival_spent[target.y][1])
			if lethal_arrival:
				future.erase(target)
				action = ""
			if not bool(unit.live.get("move_once_spent", false)):
				if action == "claim_center_once" and target.y == Dominance.MIDDLE_FIELD:
					future[target].power += int(move_effect.get("amount", 4))
				elif action == "fell_titans_once":
					for titan in _titan_targets(future, target, int(move_effect.get("minimum", 6)), int(move_effect.get("limit", 2))):
						if not bool(future[titan].live.get("shield", false)) and not bool(_survival_wards[titan.x]) and not FieldModifiers.is_protected(titan, _field_rotation.active_effects, future):
							future.erase(titan)
			if action == "match_highest_power_here" and future.has(target):
				future[target].power += _local_highest_ally_power_delta(future, target)
			var projection := Dominance.totals(future, _power_field_effects())
			if action == "lower_enemy_power_to_one":
				var reduction := 0
				for enemy_slot: Vector3i in _power_reduction_targets(slot.x, target.y):
					reduction = maxi(reduction, _current_power(_combat_board, enemy_slot) - 1)
				projection[target.y][0] -= reduction
			var toll := FieldModifiers.move_cost(target, _field_rotation.active_effects)
			var value := (0.05 if slot.y == Dominance.RESERVE else 0.0) + _field_pressure(projection) - _field_pressure(totals) - 0.25 * toll
			if action == "echo_allied_arrivals_in_zone":
				value += _ai_arrival_echo_value(target,future)
			elif action == "glacial_blocks":
				value += mini(_glacial_block_limit(target, move_effect), _open_glacial_slots(target, future).size()) * 0.9
			if lethal_arrival:
				value -= float(_current_power(_combat_board, slot)) * 0.35
				if slot.y == Dominance.RESERVE and _allies_in_zone(1, Dominance.RESERVE, slot).any(func(other): return _current_power(_combat_board, other) >= _current_power(_combat_board, slot) + 2):
					value += 1.2
			if value > best:
				best = value
				source = slot
				destination = target
	if source.x == 1 and _move_unit(source, destination):
		return true
	return _ai_retreat(totals)

## Retreat conservatively: only from a packed field we're already losing, and
## only with a stronger replacement or a plausible lane to redeploy into.
func _ai_retreat_value(source: Vector3i, totals: Array) -> float:
	var unit: Dictionary = _combat_board[source]
	if source.y < Dominance.FRONT_COUNT and unit.definition.get("ucla35_on_move", {}).get("action", "") == "echo_allied_arrivals_in_zone":
		var reserve := _first_reserve_slot(source.x)
		if reserve.x >= 0 and not FieldModifiers.move_trigger_blocked(source,reserve,_field_rotation.active_effects):
			var future := _combat_board.duplicate()
			future.erase(source)
			var tradeoff := _field_pressure(Dominance.totals(future,_power_field_effects())) - _field_pressure(totals)
			var echo_value := _ai_arrival_echo_value(reserve,future)
			if echo_value > 0.0:
				return maxf(0.0, echo_value + tradeoff - 0.6)
	if source.y >= Dominance.FRONT_COUNT or totals[source.y][1] >= totals[source.y][0]:
		return 0.0
	var capacity := FieldModifiers.zone_capacity(source.y)
	if _allies_in_zone(1, source.y, source).size() != capacity - 1:
		return 0.0
	var power := _current_power(_combat_board, source)
	var price := float(power) * 0.12
	if bool(_combat_board[source].live.get("shield", false)):
		price += 0.45
	var base := _field_pressure(totals)
	var best := 0.0
	for replacement in _allies_in_zone(1, Dominance.RESERVE, source):
		if not FieldModifiers.relocation_allowed(replacement, source, _field_rotation.active_effects):
			continue
		var replace_unit: Dictionary = _combat_board[replacement]
		if bool(replace_unit.live.get("poison_move_lock", false)) and int(replace_unit.live.get("poison", 0)) > 0:
			continue
		var future := _combat_board.duplicate()
		future.erase(source)
		future.erase(replacement)
		future[source] = replace_unit.duplicate(true)
		future[source].live["exhausted"] = true
		var projected := Dominance.totals(future, _power_field_effects())
		var gain: int = projected[source.y][1] - totals[source.y][1]
		if gain > 0:
			var delay := 0.7 if bool(replace_unit.live.get("exhausted", false)) or bool(replace_unit.live.get("summoning_sick", false)) else 1.0
			best = maxf(best, delay * (maxf(0.0, _field_pressure(projected) - base) + 0.65 * gain) - price)
	if power >= 2:
		for zone in Dominance.FRONT_COUNT:
			if zone == source.y or totals[zone][1] > totals[zone][0]:
				continue
			for column in FieldModifiers.zone_capacity(zone):
				var target := Vector3i(1, zone, column)
				if _combat_board.has(target):
					continue
				var future := _combat_board.duplicate()
				if not Dominance.move_by_effect(future, source, target, _field_rotation.active_effects):
					continue
				future[target] = future[target].duplicate(true)
				future[target].live["exhausted"] = true
				var projected := Dominance.totals(future, _power_field_effects())
				# Don't retreat just to pile up more Power in another lost lane.
				if projected[zone][1] >= projected[zone][0]:
					best = maxf(best, (_field_pressure(projected) - base) * 0.65 - price - FieldModifiers.move_cost(target, _field_rotation.active_effects) * 0.25)
	return best

func _ai_arrival_echo_value(destination: Vector3i, board: Dictionary) -> float:
	var value := 0.0
	var seat := destination.x
	var enemy := 1 - seat
	var totals := Dominance.totals(board,_power_field_effects())
	var enemies := false
	for zone in Dominance.FRONT_COUNT:
		enemies = enemies or FieldModifiers.count_on_side(board,enemy,zone) > 0
	for item in _echoable_allied_arrivals(destination,board):
		var effects: Array = item.definitions
		match effects.front().get("action", ""):
			"summon_tiger":
				if range(Dominance.FRONT_COUNT).any(func(zone): return FieldModifiers.count_on_side(board,seat,zone) < FieldModifiers.zone_capacity(zone)):
					value += 4.5
			"draw_if_established":
				if (_is_formation() or _local_hand(seat).size() < OpeningMatch.HAND_LIMIT) and FieldModifiers.count_on_side(board,seat,Dominance.RESERVE) > int(item.target.y == Dominance.RESERVE) and totals.any(func(field): return field[seat] > field[enemy]):
					value += 1.9
			"damage_enemy_reserve":
				if FieldModifiers.count_on_side(board,enemy,Dominance.RESERVE) > 0:
					value += 0.8
			"damage_enemy_in_controlled_field", "damage_lone_enemy", "fight_enemy_on_front":
				if enemies:
					value += 0.65
			"power_if_opponent_leads":
				if totals.any(func(field): return field[enemy] > field[seat]):
					value += 0.7
			"buff_lone_ally":
				if range(Dominance.FRONT_COUNT).any(func(zone): return FieldModifiers.count_on_side(board,seat,zone) == 1):
					value += 0.85
			"steal_enemy_constant":
				if not board[item.target].live.has("stolen_constant") and not _constant_donors(seat).is_empty():
					value += 1.0
	return minf(value,6.0)

func _ai_retreat(totals: Array) -> bool:
	var landing := _first_reserve_slot(1)
	if landing.x < 0:
		return false
	var chosen := Vector3i(-1, -1, -1)
	var best := 0.0
	for slot: Vector3i in _combat_board:
		if slot.x != 1 or slot.y >= Dominance.FRONT_COUNT or not _local_move_targets(slot).has(landing):
			continue
		var value := _ai_retreat_value(slot, totals)
		if value > best:
			best = value
			chosen = slot
	return chosen.x >= 0 and _move_unit(chosen, landing)

func _ai_card_score(d: Dictionary, id: String, target: Variant) -> float:
	var totals := Dominance.totals(_combat_board, _power_field_effects())
	if id in STACK_COUNTERS:
		var pending := _priority.stack_item(int(target))
		if pending.is_empty():
			return -1.0
		var value := 3.0 + _card_cost(String(pending.get("id", ""))) * 0.4 - _counter_extra(pending, id) * 0.35
		if id == CONTRACORRENTE and _available_momentum(0) >= int(d.get("ucla35_counter", {}).get("unless_pay", 0)):
			return 0.45 if _available_momentum(1, true) >= 4 else -1.0
		if id == OFFERING:
			value -= 1.0 + float(_current_power(_combat_board, _ai_sacrifice_target(1))) * 0.75
		return value
	if id == SHROUD:
		var best := -2.0
		for enemy in _shroud_targets(1, _card_cost(id)):
			best = maxf(best, _shroud_target_value(1, enemy))
		return best - 1.5 - _current_power(_combat_board, target) * (0.55 if target.y == Dominance.RESERVE else 1.0)
	if d.get("type", "") == "artifact":
		return 3.0 if _first_reserve_slot(1).x >= 0 and not _ossuary_choices(1).is_empty() else 0.5
	if id == "cova_rasa":
		return 2.5 if _opening._players[1].deck.size() > FormatCardText.self_mill_amount(d, _match_format) else -1.0
	if id == "tributo_ao_abismo":
		return 2.5 - _current_power(_combat_board, target) if not _opening._players[1].deck.is_empty() else -1.0
	if id == ROOTS:
		return 4.2 - float(_max_orbs[1]) * 0.2 if int(_max_orbs[1]) < 10 and _controls_any_field(1) else -1.0
	if id == LAST_TOLL:
		if _last_toll_active:
			return -1.0
		var capped := FieldModifiers.with_last_toll(_field_rotation.active_effects)
		var after := Dominance.totals(_combat_board, capped)
		var swing := _field_pressure(after) - _field_pressure(totals)
		var scores_after := Dominance.checkpoint_scorer(_combat_board, capped)
		var soon := Dominance.next_checkpoint(_opening._turn, _skipped_star_rounds) * 2 - _opening._turn <= 1
		var star_swing := (float(scores_after == 1) - float(scores_after == 0)) if soon else 0.0
		return swing + star_swing * 1.5 - 2.0
	if id == INVESTIDA:
		var future := _combat_board.duplicate(true)
		var allies := _investida_targets(1, future)
		if allies.is_empty():
			return -1.0
		for ally in allies:
			future[ally].power += int(d.get("ucla35_field_power", 2))
		var after := Dominance.totals(future, _power_field_effects())
		var swing := _field_pressure(after) - _field_pressure(totals)
		var scoring_now := ((int(_opening.snapshot().turn) + 1) >> 1) in Dominance.CHECKPOINT_ROUNDS
		return float(allies.size()) * 0.55 + swing * (1.5 if scoring_now else 0.75) - 2.0
	if id == PIRA:
		var amount := _flat_damage(PIRA, 3 if int(target) < Dominance.FRONT_COUNT else 2)
		var future := _combat_board.duplicate(true)
		var impact := 0.0
		for victim in _pira_targets(int(target), future):
			var protected := FieldModifiers.is_protected(victim, _field_rotation.active_effects, future)
			var bonus := FieldModifiers.power_bonus(future, victim, _field_rotation.active_effects)
			var previous := _current_power(future, victim)
			var hit := Dominance.deal_effect_damage(future,victim,amount,false,bonus,victim.x == 0,not protected,false,true)
			var value := mini(previous, int(hit.damage)) * 0.45 + (2.0 if not future.has(victim) else 0.0)
			impact += value if victim.x == 0 else -value
		return impact + _field_pressure(Dominance.totals(future, _power_field_effects())) - _field_pressure(totals) - 3.0
	if id == VETO:
		if _entry_veto[1] > 0:
			return -1.0
		for pending: Dictionary in _priority.stack:
			if int(pending.get("seat", pending.get("source", Vector3i(-1,-1,-1)).x)) != 0:
				continue
			var incoming := String(pending.get("id", ""))
			if CardDB.card(incoming).get("type", "") == "unit" and _card_cost(incoming) <= 6 and not pending.has("move_action") and not pending.has("activated_action") and not pending.has("position_action") and not pending.has("destroyed_action"):
				return 4.0 + _card_cost(incoming) * 0.5
		return 2.0 if _priority.active == 0 and _priority.stack.is_empty() and _available_momentum(1, true) >= 5 else -1.0
	if id == FLOOD:
		var own := 0
		var enemy := 0
		for field: Array in totals:
			own += int(field[1])
			enemy += int(field[0])
		for slot: Vector3i in _battlefield_units():
			if FieldModifiers.is_protected(slot, _field_rotation.active_effects, _combat_board):
				if slot.x == 1:
					own -= _current_power(_combat_board, slot)
					continue
				enemy -= _current_power(_combat_board, slot)
		return maxf(0.0, float(enemy - own) * 0.6 - _field_pressure(totals)) if enemy > 0 else -1.0
	var projection: Array = totals.duplicate(true)
	if d.get("type", "") == "unit":
		var power := _death_power_for(1) if bool(d.get("ucla35_uses_death_power", false)) else _unit_power(d)
		var printed_arrivals: Array = d.get("ucla35_on_enter", [])
		if _stars[1] == 0 and not printed_arrivals.is_empty() and printed_arrivals.front().get("action") == "claim_first_star":
			var preview := _combat_board.duplicate()
			preview[target] = {"definition": d, "power":power, "damage":0, "live":{"summoning_sick":true}}
			if Dominance.checkpoint_scorer(preview, _power_field_effects()) == 1:
				return 15.0
			if target.y == Dominance.RESERVE:
				return -0.5
		if bool(d.get("ucla35_requires_ally_in_zone", false)):
			var potential := _weakest_allies_in_zone(1, target.y, target)
			if potential.is_empty():
				return -1.0
			var loss := _current_power(_combat_board, potential.front())
			return 2.0 + float(power - loss) * 1.2
		if target.y == Dominance.RESERVE:
			var effects: Array = d.get("ucla35_on_enter", [])
			if not effects.is_empty() and effects.front().get("action") == "sweep_cheap_fields":
				var future := _combat_board.duplicate()
				var allies := 0
				var enemies := 0
				var shield_bonus := 0.0
				var ward_available := bool(_survival_wards[0])
				for unit_slot in _cheap_battlefield_units(future, int(effects.front().get("amount", 2))):
					if FieldModifiers.is_protected(unit_slot, _field_rotation.active_effects, future):
						continue
					if unit_slot.x == 0 and bool(future[unit_slot].live.get("shield", false)):
						shield_bonus += 0.25
						continue
					if unit_slot.x == 0 and ward_available:
						ward_available = false
						continue
					allies += int(unit_slot.x == 1)
					enemies += int(unit_slot.x == 0)
					future.erase(unit_slot)
				return 1.5 + 0.6 * (enemies - allies) + shield_bonus + _field_pressure(Dominance.totals(future, _power_field_effects())) - _field_pressure(totals)
			if not effects.is_empty() and effects.front().get("action") == "summon_tiger":
				var landings := _free_field_slots(target.x)
				if landings.is_empty():
					return 0.0
				var expected := 0.0
				for landing in landings:
					var future := _combat_board.duplicate()
					future[landing] = {"definition":CardDB.card(TIGER),"power":_unit_power(CardDB.card(TIGER)),"damage":0,"live":{"summoning_sick":true}}
					expected += _field_pressure(Dominance.totals(future, _power_field_effects())) - _field_pressure(totals)
				return 2.0 + expected / float(landings.size())
			if not effects.is_empty() and effects.front().get("action") == "grant_next_unit_own_field":
				if _controls_any_field(1) and _local_hand(1).any(func(card_id): return card_id != id and CardDB.card(card_id).get("type", "") == "unit" and _card_cost(card_id) + _card_cost(id) <= _available_momentum(1)):
					return 5.0 + power * 0.2
			if not effects.is_empty() and effects.front().get("action") == "standard_rally":
				return 3.0 + float(_captain_best_targets(1, int(effects.front().amount), Dominance.CAPACITY).size()) * 1.8
			if not effects.is_empty() and effects.front().get("action") == "captain_rally":
				return 1.0 + power * 0.2 + float(_captain_best_targets(1, int(effects.front().amount)).size()) * 1.5
			if not effects.is_empty() and effects.front().get("action") == "steal_enemy_constant":
				return 2.0 + float(_constant_donors(1).size() > 0) * 3.0
			return 1.0 + power * 0.2
		var future := _combat_board.duplicate()
		future[target] = {"definition":d, "power":power,"damage":0,"live":{"summoning_sick":true}}
		projection = Dominance.totals(future, _power_field_effects())
		var entry_bonus := 0.0
		var effects: Array = d.get("ucla35_on_enter", [])
		if not effects.is_empty() and effects.front().get("action") == "damage_enemy_on_entry_field":
			var item := {"source": target, "enter_action":"damage_enemy_on_entry_field"}
			for enemy in _effect_candidates(item):
				if _repulsion_tax(1, enemy) <= _available_momentum(1) - _card_cost(id):
					entry_bonus = maxf(entry_bonus, _reserve_damage_target_score(1, enemy, int(effects.front().amount), id))
		var sacrifice_cost := 4.5 if target.y == _incursion_zone(1) else 0.0
		return 7.0 + power * 0.4 + _field_pressure(projection) - _field_pressure(totals) - target.z * 0.01 + entry_bonus - sacrifice_cost
	if target is Vector3i and target.x == 0 and id == PICADA:
		var unit: Dictionary = _combat_board[target]
		var removal := mini(_current_power(_combat_board, target), int(d.get("ucla35_poison_amount", 2)))
		if bool(unit.live.get("shield", false)):
			return 0.3
		if target.y < Dominance.FRONT_COUNT:
			projection[target.y][0] -= removal
		return float(removal) + _field_pressure(projection) - _field_pressure(totals) - _repulsion_tax(1, target) * 0.4
	if target is Vector3i and target.x == 0 and id in [DROWN, PONTO]:
		if bool(_combat_board[target].live.get("shield", false)) or FieldModifiers.is_protected(target, _field_rotation.active_effects, _combat_board):
			return -1.0
		var power := _current_power(_combat_board, target)
		var removed := maxi(0, power - 1) if _survival_wards[0] else power
		if target.y < Dominance.FRONT_COUNT:
			projection[target.y][0] -= removed
		return float(removed) - 1.0 + _field_pressure(projection) - _field_pressure(totals) - _repulsion_tax(1, target) * 0.4
	if target is Vector3i and target.x == 0:
		var preview := _combat_board.duplicate(true)
		if id == GEADA and bool(preview[target].live.get("shield", false)):
			return 0.5 - _repulsion_tax(1, target) * 0.4
		var recipient := Dominance.damage_recipient(preview, target)
		var wall := _field_effect(recipient.y) == "first_damage_reduce" and not bool(_field_damage_spent[recipient.x])
		var bonus := FieldModifiers.power_bonus(_combat_board, recipient, _field_rotation.active_effects)
		var hit := Dominance.deal_effect_damage(preview, target, maxi(0, _direct_spell_damage(id) - int(wall)), bool(_survival_wards[target.x]), bonus)
		if id == GEADA:
			if preview.has(target):
				var keywords: Array = preview[target].live.get("keywords", preview[target].definition.get("keywords", []))
				if "imune_congelamento" not in keywords:
					preview[target].live["frozen"] = true
			var power_lost := _current_power(_combat_board, target) - _current_power(preview, target)
			return 1.0 + float(power_lost) * 0.55 + _field_pressure(Dominance.totals(preview, _power_field_effects())) - _field_pressure(totals) - _repulsion_tax(1, target) * 0.4
		var removed := mini(int(hit.damage), _current_power(_combat_board, hit.target))
		if hit.target.y < Dominance.FRONT_COUNT:
			projection[hit.target.y][0] -= removed
		return 2.0 + removed + _field_pressure(projection) - _field_pressure(totals) - _repulsion_tax(1, target) * 0.4
	return -1.0

func _on_local_drag(index: int, point: Vector2) -> void:
	_move_source = Vector3i(-1, -1, -1)
	if _visible_seat < 0 or _legal_targets(_visible_seat, index).is_empty():
		_clear_drag_ghost()
		return
	if _drag_index != index:
		_clear_drag_ghost()
		_drag_index = index
		_refresh_local()
	var id := String(_local_hand(_visible_seat)[index])
	var d := CardDB.card(id)
	# Spells aim from the card in the hand; only creatures get a placement preview.
	if d.get("type", "") != "unit":
		_update_aim_arrow(point)
		return
	if not is_instance_valid(_drag_ghost):
		_drag_ghost = BoardCard.new()
		_drag_ghost.z_index = 35
		_drag_ghost.size = Vector2(104, 147)
		_canvas.add_child(_drag_ghost)
		_drag_ghost.present(d, _unit_power(d) + int(_carried_move_power[_visible_seat].get(id, 0)), index, {"effective_cost": _effective_card_cost(_visible_seat, id)})
		_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_drag_ghost.modulate.a = 0.86
	_drag_ghost.position = _canvas.get_global_transform_with_canvas().affine_inverse() * point - _drag_ghost.size * 0.5
	_update_aim_arrow(point)

func _clear_drag_ghost() -> void:
	_drag_index = -1
	if is_instance_valid(_drag_ghost):
		_drag_ghost.hide()
		_drag_ghost.queue_free()
	_drag_ghost = null

func _on_local_release(index: int, point: Vector2, dragged: bool) -> void:
	_offering_pick = {}
	if not _play_prompt.is_empty() or _pira_mode >= 0:
		return
	_move_source = Vector3i(-1, -1, -1)
	_clear_drag_ghost()
	var targets := _legal_targets(_visible_seat, index) if _visible_seat >= 0 else []
	if targets.is_empty():
		_refresh_local()
		return
	if dragged:
		var local_point := _canvas.get_global_transform_with_canvas().affine_inverse() * point
		if not _hand_play_area().has_point(local_point):
			_refresh_local()
			return
	var id := String(_local_hand(_visible_seat)[index])
	if id == PIRA:
		_open_pira_modes(index)
		return
	if _auto_reserve_card(id):
		var destination := _first_reserve_slot(_visible_seat)
		if destination.x >= 0:
			_request_local_play(_visible_seat, index, destination)
		return
	elif dragged:
		for target in targets:
			if target is Vector3i and _point_in_control(point, _slots[target]):
				_request_local_play(_visible_seat, index, target)
				return
	if targets == [-1]:
		_play_local_card(_visible_seat, index, -1)
		return
	_selection = -1 if _selection == index and not dragged else index
	_refresh_local()

func _hand_play_area() -> Rect2:
	return HAND_PLAY_AREA.grow_individual(_landscape_extra * 0.5, 0, _landscape_extra * 0.5, 0)

func _point_in_control(point: Vector2, node: Control) -> bool:
	return Rect2(Vector2.ZERO, node.size).has_point(node.get_global_transform_with_canvas().affine_inverse() * point)

func _on_player_target(event: InputEvent, side: int) -> void:
	if _selection < 0:
		return
	if ((event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) or event is InputEventScreenTouch) and event.pressed:
		if _play_local_card(_visible_seat, _selection, side):
			get_viewport().set_input_as_handled()

func _hand_origin(seat: int, index: int) -> Dictionary:
	var cards: Array = _hand_view._cards if seat == _visible_seat else _opponent_hand._backs
	if index >= 0 and index < cards.size():
		var card: Control = cards[index]
		return _stage_pose(card)
	return {"c": Vector2(720, 1100) if seat == _visible_seat else _opponent_hand.position + Vector2(232, 15), "rot": 0.0, "w": 100.0}

func _stage_pose(control: Control) -> Dictionary:
	var transform := _canvas.get_global_transform_with_canvas().affine_inverse() * control.get_global_transform_with_canvas()
	return {"c": transform * (control.size * 0.5), "rot": transform.get_rotation(), "w": control.size.x * transform.get_scale().x}

func _pose_flight_card(card: Control, pose: Dictionary) -> void:
	var zoom: float = pose.w / card.size.x
	card.pivot_offset = card.size * 0.5
	card.position = pose.c - card.pivot_offset
	card.rotation = pose.rot
	card.scale = Vector2.ONE * zoom

func _make_visual_card(d: Dictionary, power: int, dims: Vector2, live: Dictionary = {}) -> Control:
	var card := BoardCard.new()
	card.custom_minimum_size = dims
	card.size = dims
	_canvas.add_child(card)
	card.present(d, power, 0, live)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card

func _play_ucla1_entry(id: String, d: Dictionary, origin: Dictionary, slot: Control = null) -> void:
	if _online_authority:
		return
	var is_unit := is_instance_valid(slot)
	var spell := not is_unit
	var destination: Dictionary = _stage_pose(slot) if is_unit else {"c": Vector2(720, 524), "rot": 0.0, "w": 136.0}
	var dims := slot.size if is_unit else Vector2(120, 170)
	var current := int(slot.card_power) if is_unit else 0
	var ghost := _make_visual_card(d, current, dims)
	ghost.name = "HandPlayFlight"
	ghost.z_index = 31
	if is_unit:
		slot.modulate.a = 0.0
	_animating_entry += 1
	_pose_flight_card(ghost, origin)
	# UCLA 1 play animation: cubic, arcing hand-to-slot flight, then a small landing bounce.
	var quick := DisplayServer.get_name() == "headless"
	var flight := ghost.create_tween()
	var travel_time := (0.42 if is_unit else 0.35) if not quick else 0.025
	var arc := 70.0 if is_unit else 40.0
	flight.tween_method(func(t: float):
		var start: Vector2 = origin.c
		var finish: Vector2 = destination.c
		var center := start.lerp(finish, t)
		center.y -= arc * 4.0 * t * (1.0 - t)
		_pose_flight_card(ghost, {"c": center, "rot": lerp_angle(origin.rot, destination.rot, t), "w": lerpf(origin.w, destination.w, t)}),
		0.0, 1.0, travel_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if is_unit:
		flight.tween_callback(func():
			var sfx := get_node_or_null("/root/Sfx")
			if sfx != null:
				sfx.play("card_place"))
		var rest := Vector2.ONE * float(destination.w) / ghost.size.x
		flight.tween_property(ghost, "scale", rest * 1.10, 0.06 if not quick else 0.01)
		flight.tween_property(ghost, "scale", rest, 0.10 if not quick else 0.01)
	elif spell:
		flight.tween_interval(0.20 if not quick else 0.01)
		flight.tween_property(ghost, "modulate:a", 0.0, 0.16 if not quick else 0.01)
	# An interrupted or freed visual must not keep the match waiting for a landing.
	# The guard belongs to the stage, not to the transient card or its tween.
	var completion := {"done": false}
	var finish := func():
		if completion.done:
			return
		completion.done = true
		if not is_inside_tree():
			return
		if is_instance_valid(slot):
			slot.modulate.a = 1.0
		if is_instance_valid(ghost):
			ghost.queue_free()
		_animating_entry = maxi(0, _animating_entry - 1)
		_refresh_local()
		_schedule_local_ai()
	flight.tween_callback(finish)
	get_tree().create_timer(0.18 if quick else 1.25, false).timeout.connect(finish)

func _animate_card_death(coordinate: Vector3i, unit: Dictionary, delay := 0.0) -> void:
	if _online_authority:
		return
	var slot: Control = _slots.get(coordinate)
	var definition: Dictionary = unit.get("definition", {})
	if not is_instance_valid(slot) or definition.is_empty():
		return
	var ghost := _make_visual_card(definition, int(slot.card_power), slot.size)
	ghost.name = "FallingCard"
	ghost.z_index = 26
	# Avoid detached keyword/status icons lingering over the dissolving face.
	ghost._medals.hide()
	_pose_flight_card(ghost, _stage_pose(slot))
	var burn := ShaderMaterial.new()
	burn.shader = preload("res://scripts/ui/shaders/dissolve.gdshader")
	burn.set_shader_parameter("size", ghost.size)
	burn.set_shader_parameter("edge_color", Color("#da8c62") if coordinate.x == 0 else Color("#ff695b"))
	ghost.material = burn
	var tween := ghost.create_tween()
	var duration := 0.06 if DisplayServer.get_name() == "headless" else 0.60
	tween.tween_method(func(value: float):
		burn.set_shader_parameter("progress", value), 0.0, 1.0, duration).set_ease(Tween.EASE_IN).set_delay(delay if DisplayServer.get_name() != "headless" else 0.0)
	tween.tween_callback(ghost.queue_free)
	if is_instance_valid(_combat_column_focus):
		_combat_column_fx.append(tween)

func _present_game_over() -> void:
	if _online_authority or not _local_play or _winner not in [0, 1, 2] or _combat_busy or _animating_entry > 0 or _result_wait or _checkpoint_presenting or is_instance_valid(_game_over_overlay):
		return
	_selection = -1
	_clear_drag_ghost()
	_hand_view.set_playable([], -1)
	var veil := _new_inspection_overlay(false)
	veil.name = "MatchResult"
	# Do not allow table clicks through the result screen.
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_overlay = null
	_game_over_overlay = veil
	var panel := PanelContainer.new()
	var style := UITheme.box(Color("#16121b"), 14, Color(UITheme.GOLD, 0.6), 2, 34)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	var center := CenterContainer.new()
	center.size = STAGE_SIZE
	veil.add_child(center)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520,0)
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var result := Label.new()
	result.name = "ResultTitle"
	result.text = ["VITÓRIA", "DERROTA", "EMPATE"][_winner]
	if _hotseat and _winner != 2:
		result.text = "VITÓRIA DO JOGADOR %d" % (_winner + 1)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_font_override("font", UITheme.font("title_bold"))
	result.add_theme_font_size_override("font_size", 64)
	var tint: Color = [UITheme.GOLD_LIGHT, Color("#e0a8a0"), Color("#dfe3ec")][_winner]
	result.add_theme_color_override("font_color", tint)
	result.add_theme_color_override("font_shadow_color", Color(tint, 0.35))
	result.add_theme_constant_override("shadow_outline_size", 18)
	box.add_child(result)
	var score := Label.new()
	score.text = "Suas estrelas: %d  ·  Estrelas adversárias: %d" % [int(_stars[0]), int(_stars[1])]
	if _hotseat:
		score.text = "Jogador 1: %d  ·  Jogador 2: %d" % [int(_stars[0]), int(_stars[1])]
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(score)
	if _tiebreak_power.size() == 2:
		var power_score := Label.new()
		power_score.name = "TiebreakPower"
		power_score.text = "Desempate por Poder nos campos: %d × %d" % _tiebreak_power
		power_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(power_score)
	var back := Button.new()
	back.name = "ReturnFromResult"
	back.text = "VOLTAR AO MENU"
	back.theme_type_variation = &"PrimaryButton"
	back.custom_minimum_size.y = 54
	back.pressed.connect(func(): _leave_result.call_deferred())
	box.add_child(back)
	back.grab_focus()
	var sfx := get_node_or_null("/root/Sfx")
	if sfx != null and _winner != 2:
		sfx.play("victory" if _hotseat or _winner == 0 else "defeat")

func _update_aim_arrow(point: Vector2) -> void:
	var index := _drag_index if _drag_index >= 0 else _selection
	var hand := _local_hand(_visible_seat) if _local_play and _visible_seat >= 0 else []
	var aiming: bool = index >= 0 and index < hand.size() and String(hand[index]) in TARGETED_SPELLS
	if not aiming or _combat_busy or _winner >= 0 or _animating_entry > 0 or is_instance_valid(_card_overlay):
		if is_instance_valid(_aim_arrow):
			_aim_arrow.hide()
			_aim_arrow.set_process(false)
		return
	if not is_instance_valid(_aim_arrow):
		_aim_arrow = AimArrow.new()
		_aim_arrow.name = "TargetingArrow"
		_canvas.add_child(_aim_arrow)
	var origin := _hand_origin(_visible_seat,index)
	_aim_arrow.from = origin.c
	_aim_arrow.to = _canvas.get_global_transform_with_canvas().affine_inverse() * point
	var targets := _legal_targets(_visible_seat,index)
	_aim_arrow.locked = false
	for target in targets:
		var node: Control = _slots.get(target) if target is Vector3i else null
		if is_instance_valid(node) and _point_in_control(point,node):
			_aim_arrow.locked = true
			break
	_aim_arrow.show()
	_aim_arrow.set_process(true)

func _table_touch_is_blocked() -> bool:
	return (is_instance_valid(_tribute_picker) and _tribute_picker.visible) or grave_browser_open() or match_settings_open() or is_instance_valid(_card_overlay) or is_instance_valid(_game_over_overlay) or is_instance_valid(_handoff) or is_instance_valid(_concede_dialog)

func _board_move_grabbable(slot: Vector3i) -> bool:
	return slot.x == _visible_seat and not _table_touch_is_blocked() and _selection < 0 and _drag_index < 0 and not _duel_mode and not _formation_select and _pira_mode < 0 and _play_prompt.is_empty() and _can_move_now(slot.x) and not _local_move_targets(slot).is_empty() and not (is_instance_valid(_ossuary_picker) and _ossuary_picker.visible)

func _preview_board_drag(slot: Vector3i, point: Vector2) -> bool:
	if not _board_move_grabbable(slot):
		return false
	if not is_instance_valid(_board_move_ghost):
		_move_source = slot
		_refresh_local()
		var unit: Dictionary = _combat_board[slot]
		_board_move_ghost = _make_visual_card(unit.definition, _current_power(_combat_board,slot), _slots[slot].size, _unit_presentation(unit))
		_board_move_ghost.z_index = 36
		_board_move_ghost.modulate.a = 0.88
	_board_move_ghost.position = _canvas.get_global_transform_with_canvas().affine_inverse() * point - _board_move_ghost.size * 0.5
	return true

func _drop_board_drag(source: Vector3i, point: Vector2, canceled := false) -> void:
	if not is_instance_valid(_board_move_ghost):
		return
	_board_move_ghost.hide()
	_board_move_ghost.queue_free()
	_board_move_ghost = null
	_move_source = Vector3i(-1,-1,-1)
	if not canceled and source.x >= 0 and _board_move_grabbable(source):
		var legal := _local_move_targets(source)
		for target in legal:
			if _point_in_control(point, _slots[target]) and _move_unit(source,target):
				return
		if source.y != Dominance.RESERVE and _point_in_control(point, _reserve_panels[source.x]):
			for target in legal:
				if target.y == Dominance.RESERVE and _move_unit(source,target):
					return
	_refresh_local()

func _desktop_board_drag(event: InputEvent) -> bool:
	if not is_instance_valid(_hand_view) or not visible or event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_board_pointer_slot = Vector3i(-1,-1,-1)
			if _hand_view._index_at(event.position) < 0:
				for slot: Vector3i in _combat_board:
					if _point_in_control(event.position,_slots[slot]) and _board_move_grabbable(slot):
						_board_pointer_slot = slot
						_board_pointer_origin = event.position
						break
		else:
			var source := _board_pointer_slot
			_board_pointer_slot = Vector3i(-1,-1,-1)
			if is_instance_valid(_board_move_ghost):
				if _slots.has(source):
					_slots[source]._inspect_press = false
				_drop_board_drag(source,event.position)
				return true
	elif event is InputEventMouseMotion and _board_pointer_slot.x >= 0:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_drop_board_drag(_board_pointer_slot,event.position,true)
			_board_pointer_slot = Vector3i(-1,-1,-1)
		elif event.position.distance_to(_board_pointer_origin) > LocalHandView.TOUCH_SLOP:
			return _preview_board_drag(_board_pointer_slot,event.position)
	return false

func _input(event: InputEvent) -> void:
	if _desktop_board_drag(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		_update_aim_arrow(event.position)
	if not _use_mobile_table() or not is_instance_valid(_hand_view):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _table_touch_id >= 0 or _table_touch_is_blocked() or _hand_view._index_at(event.position) >= 0:
				return
			if _settings_gear.visible and _point_in_control(event.position, _settings_gear):
				return
			if (_counter_panel.visible and _point_in_control(event.position, _counter_panel)) or (_stack_hud.visible and _point_in_control(event.position, _stack_hud)) or (_formation_discard_seat >= 0) or (is_instance_valid(_ossuary_picker) and _ossuary_picker.visible):
				return
			if _is_formation():
				for side in 2:
					if is_instance_valid(_graveyard_piles[side]) and _point_in_control(event.position, _graveyard_piles[side]):
						_table_touch_id = event.index
						_table_touch_slot = Vector3i(side, -1, -1)
						_table_touch_origin = event.position
						_table_touch_consumed = false
						get_viewport().set_input_as_handled()
						return
			for slot: Vector3i in _slots:
				if not _point_in_control(event.position, _slots[slot]):
					continue
				_table_touch_id = event.index
				_table_touch_slot = slot
				_table_touch_origin = event.position
				_table_touch_consumed = false
				_table_touch_serial += 1
				get_viewport().set_input_as_handled()
				var serial := _table_touch_serial
				if _combat_board.has(slot):
					var id := _catalog_id(_combat_board[slot].definition)
					get_tree().create_timer(LocalHandView.HOLD_SECONDS).timeout.connect(func():
						if _table_touch_serial == serial and _table_touch_id >= 0 and not _table_touch_consumed and not _table_touch_is_blocked() and _combat_board.has(slot) and _catalog_id(_combat_board[slot].definition) == id:
							_table_touch_consumed = _inspect_slot(slot))
				break
		elif event.index == _table_touch_id:
			_table_touch_id = -1
			_table_touch_serial += 1
			get_viewport().set_input_as_handled()
			if is_instance_valid(_board_move_ghost):
				_drop_board_drag(_table_touch_slot,event.position,event.canceled)
			elif not _table_touch_consumed and not event.canceled and not _table_touch_is_blocked() and event.position.distance_to(_table_touch_origin) <= LocalHandView.TOUCH_SLOP:
				var slot := _table_touch_slot
				if slot.y == -1 and _is_formation():
					_show_graveyard(slot.x)
				else:
					_on_board_inspected(slot.x, slot.y, slot.z)
	elif event is InputEventScreenDrag and event.index == _table_touch_id:
		get_viewport().set_input_as_handled()
		if is_instance_valid(_board_move_ghost) or event.position.distance_to(_table_touch_origin) > LocalHandView.TOUCH_SLOP:
			if not _table_touch_consumed or is_instance_valid(_board_move_ghost):
				_preview_board_drag(_table_touch_slot,event.position)
			_table_touch_consumed = true
			_table_touch_serial += 1

func _leave_result() -> void:
	leave_after_result.emit()

func _ensure_card_fx() -> bool:
	if fx_shots != null:
		return true
	var library_script := load("res://scripts/ui/fx_library.gd") as Script
	var casts_script := load("res://scripts/ui/fx_casts.gd") as Script
	var shots_script := load("res://scripts/ui/fx_shots.gd") as Script
	var executions_script := load("res://scripts/ui/fx_executions.gd") as Script
	if not library_script.can_instantiate() or not casts_script.can_instantiate() or not shots_script.can_instantiate() or not executions_script.can_instantiate():
		return false
	fx = Control.new()
	fx.name = "LegacyCardEffects"
	fx.z_index = 42
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(fx)
	table_animator = self
	_fx_library = library_script.new(self)
	fx_casts = casts_script.new(self, _fx_library)
	fx_shots = shots_script.new(self, _fx_library)
	fx_executions = executions_script.new(self, _fx_library)
	return true

func _visual_fx_center(control: Control) -> Vector2:
	if control in _life:
		return _combat_position(_life.find(control))
	return _stage_pose(control).c

func _visual_fx_arena() -> Rect2:
	var area := Rect2()
	var has_slots := false
	for key in _slots:
		if not _fx_locations.is_empty() and key.y not in _fx_locations:
			continue
		if _fx_reserve_seat >= 0 and key.y == Dominance.RESERVE and key.x != _fx_reserve_seat:
			continue
		var card: Control = _slots[key]
		var transform := _canvas.get_global_transform_with_canvas().affine_inverse() * card.get_global_transform_with_canvas()
		var rect := transform * Rect2(Vector2.ZERO, card.size)
		area = area.merge(rect) if has_slots else rect
		has_slots = true
	return area

func elem_color(id: String) -> Color:
	var domains := CardDB.essences_of(CardDB.card(id))
	return Color(CardDB.essence(domains.front()).get("color", "#ffffff")) if not domains.is_empty() else Color.WHITE

func _effect_view(coordinate: Variant) -> Control:
	if coordinate is Vector3i:
		return _slots.get(coordinate)
	if coordinate is int and coordinate in [0, 1]:
		var reveal := _canvas.get_node_or_null("HandPlayFlight") as Control
		return reveal if is_instance_valid(reveal) else _spell_origin
	return null

## Native effects supply the card, its trigger and its resolved targets.
## The donor chooses the specific hit_fx/cast_fx, element, boon and area styles.
func play_card_effect_fx(id: String, trigger: String, source: Variant, targets: Array, event: Dictionary = {}) -> float:
	if _online_authority:
		var seat := int(source.x) if source is Vector3i else int(source)
		_online_public_fx.append({"id":id,"seat":seat,"source":source,"trigger":trigger,"targets":targets.duplicate(),"event":event.duplicate(true)})
		return 0.0
	var from := _effect_view(source)
	if from == null or not _ensure_card_fx():
		return 0.0
	var aimed: Array[Control] = []
	var locations: Array = event.get("locations", []).duplicate()
	for coordinate in targets:
		var target := _effect_view(coordinate)
		if target != null:
			aimed.append(target)
		if coordinate is Vector3i and coordinate.y not in locations:
			locations.append(coordinate.y)
	if aimed.is_empty() and not event.get("area", false):
		return 0.0
	var style: String = fx_casts.style_of(id)
	if fx_casts.is_area(id, trigger) or (event.get("area", false) and style in fx_casts.AREA_STYLES):
		_fx_locations = locations
		_fx_reserve_seat = int(event.get("reserve_seat", -1))
		var time_to_hit: float = fx_casts.area_cast(id, _visual_fx_center(from), 0.0)
		_fx_locations = []
		_fx_reserve_seat = -1
		return time_to_hit
	var kind: String = fx_shots.spell_hit_style(id) if trigger == "on_play" else fx_shots.hit_style_of_card(id)
	if event.has("type") and fx_shots.is_boon_event(event):
		kind = "boon"
	var hue: Color = fx_shots.spell_shot_color(id, elem_color(id).lightened(0.25)) if trigger == "on_play" else fx_shots.bolt_color({"type":"damage"} if event.is_empty() else event)
	var finish := 0.0
	for i in aimed.size():
		var delay := i * 0.11
		finish = maxf(finish, delay + float(fx_shots.effect_hit(kind, from, aimed[i], delay, hue, i == 0)))
	return finish
