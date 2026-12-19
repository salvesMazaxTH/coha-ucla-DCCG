class_name MenuScreens
extends RefCounted
## The screens around a match: title menu, Google sign-in, deck hub (AI, hot-seat and online),
## room code entry, waiting room and the deck list. Main (`host`) owns the stage they are drawn on.

const DeckFormatSealScript = preload("res://scripts/ui/deck_format_seal.gd")
const HubGlyphIconScript = preload("res://scripts/ui/hub_glyph_icon.gd")
const DomainIconRowScript = preload("res://scripts/ui/domain_icon_row.gd")
const DeckLeaderTooltipScript = preload("res://scripts/ui/deck_leader_tooltip.gd")
const BannedRibbonScript = preload("res://scripts/ui/banned_ribbon.gd")
var account_button: Button
var profile_button: Button
var profile_view: ProfileView ## the player's statistics window (child of Main)
var _account_was_signed_in := false
var _session_was_checked := false
## The entry screen (Google / guest) comes before the mode buttons; this turns true once the player
## signed in or chose to play as a guest, and back to false when they sign out.
var _entered_menu := false
var _google_logo_texture: Texture2D
var code_entry := ""
var hub_format := "standard"
var sel_deck := "" ## deck picked in the hub (a prebuilt id, or a DeckDB.PLAYER_PREFIX id for one of the player's own)
var commander_deck_stores := {}
var deck_store: DeckStore ## the player's saved decks (MEUS DECKS), listed in the hub; created on first use
var incomplete_player_decks := 0 ## saved decks that are not ready to play, so the hub leaves them out
var _hub_args: Array = [] ## the arguments of the last show_hub call, to redraw it when the player's decks arrive
var hub_hotseat := false ## the deck hub's two-step flow is picking decks for hot-seat (player 1, then player 2) instead of AI
const Opening35 := preload("res://scripts/ucla35/opening_match.gd")
var _ucla35_local_format := Opening35.STANDARD_FORMAT
var hub_scroll_y := 0 ## how far the gallery was scrolled, kept across the hub's redraws
var hub_drag_distance := 0.0 ## how far the current press has dragged the gallery (a long drag isn't a tap)
var hub_collapsed := { } ## collapsed macro-sections and prebuilt subsections, preserved across redraws
## Picking a deck only swaps the showcase and the two tiles' highlight: redrawing the whole hub took seconds on a phone.
var _hub_showcase: Control
var _hub_tiles := { } ## deck id -> its tile in the gallery
## The showcase opens with the small art and switches to the full art only after the player stops on a deck,
## so quick picks never wait for a big art to load.
const SHOWCASE_FULL_ART_DELAY := 0.4
## Time per frame spent opening arts behind the "Preparando a partida" screen (the bar still moves on a phone).
const MATCH_LOADING_BUDGET_MS := 50
const DECK_TILE_BACKGROUND := Color(0.06, 0.055, 0.085, 0.94)
const COVER_HISTORY_PATH := "user://menu_cover.cfg"
const MENU_SUBTITLE_FONT_SIZE := 18 ## the small hint under each title-menu button
const MENU_SUBTITLE_COLOR := Color(0.93, 0.9, 0.84, 0.85) ## near-opaque cream so the hint reads on the busy art
const DECK_TILE_NAME_FONT_SIZES := [21, 19, 17, 15, 13] ## tried in order until the deck name fits its zone on the tile
const HUB_MARGIN := 40.0 ## space between the hub's panels and the stage sides
const HUB_TILE := Vector2(210, 236) ## original chip height, with the Leader line replaced by domain seals
const HUB_TILE_GAP := 20.0
const HUB_TILE_PAD := 10.0 ## room around the gallery's tiles for the hover zoom
## The gallery's two macro-sections. Prebuilt decks are grouped below by the set of their Leader's incarnation.
const HUB_SECTIONS := [
	{ "id": DeckDB.SECTION_LEADERS, "title": "DECKS PRÉ-PRONTOS DOS LÍDERES" },
	{
		"id": DeckDB.SECTION_MINE,
		"title": "MEUS DECKS",
		"hint": (
			"Você ainda não tem nenhum deck pronto. Monte um em MEUS DECKS, no menu inicial: "
			+ "%d cartas mais a Encarnação (ou %d com Fragmento de Rai’Emofitir)." % [DeckDB.DECK_SIZE, DeckDB.FRAGMENT_DECK_SIZE]
		),
	},
]
const HUB_EMPTY_HINT_H := 72.0 ## height of the hint that stands in for the tiles of an empty section
const HUB_SECTION_TITLE_H := 48.0 ## height of a macro-section's collapsible title row
const HUB_SUBSECTION_TITLE_H := 40.0 ## height of a prebuilt subsection's collapsible title row
const HUB_SUBSECTION_INDENT := 22.0
const HUB_SECTION_GAP := 28.0 ## empty space between the end of one section and the next title
const HUB_SUBSECTION_GAP := 16.0
const HUB_DRAG_SLOP := 12.0 ## pixels a press may move and still count as a tap on a deck
var ai_deck := "" ## deck the AI plays, picked in the second step of the AI hub ("" = a random other deck)

const FIRST_CHOICES := ["random", "me", "ai"] ## who takes turn 1 against the AI, cycled by one button
const FIRST_CHOICE_LABELS := { "random": "ALEATÓRIO", "me": "VOCÊ", "ai": "A IA" }
var first_choice := "random" ## the pick above; it survives between matches

var _updater_pruned := false
var _menu_cover: Array[String] = []
var host


func _init(host_node) -> void:
	host = host_node


var best_of_three := false


func redraw_ucla35_frontend() -> void:
	if is_instance_valid(host.hub_scroll) and host.hub_scroll.is_visible_in_tree() and _hub_args.size() == 3:
		hub_scroll_y = host.hub_scroll.scroll_vertical
		show_hub(_hub_args[0], _hub_args[1], _hub_args[2])
	else:
		show_menu()

func show_menu() -> void:
	_ucla35_local_format = Opening35.STANDARD_FORMAT
	best_of_three = false
	host.clear_match_series()
	hub_format = "standard"
	# Auth and settings redraw an already-open title; visits from another screen roll a new pair.
	if not host.menu_screen_showing or _menu_cover.is_empty():
		_roll_menu_cover()
	if host.online:
		host.net.disconnect_server() ## the saved session stays: RETOMAR PARTIDA in the lobby
		host.online = false
	DeckDB.clear_custom(DeckDB.ROOM_PREFIX) # decks of a finished online match; "resume" sends them again
	host.g = null
	Music.stop()
	host.table_overlays.close_concede()
	host.reset_animation_state()
	host.clear_table()
	host.table.visible = false
	host.set_background_tints(Color("#3f7bd9"), Color("#e0572b"), 1.6)
	for side in _menu_cover.size():
		var art := _menu_cover[side]
		var tex := CardView.thumbnail(art) if host.is_light_mode_on() else CardView.texture(art)
		if tex == null:
			continue
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.position = Vector2(0.0 if side == 0 else host.stage_w - 640.0, 0.0)
		tr.size = Vector2(640, host.STAGE_H)
		tr.flip_h = side == 1
		tr.set_meta("menu_cover_art", art)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/ui/shaders/art_fade.gdshader")
		sm.set_shader_parameter("fade_from_right", 1.0 if side == 0 else 0.0)
		sm.set_shader_parameter("strength", 0.55)
		sm.set_shader_parameter("panel_size", tr.size)
		tr.material = sm
		host.layer.add_child(tr)
	var title_ink: Color = CardView.BACK_LETTER_INK if host.ucla35_frontend else UITheme.GOLD_LIGHT
	var title: Label = host.make_label("UCLA 3.5" if host.ucla35_frontend else "UCLA", 120, title_ink, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 14)
	if host.ucla35_frontend:
		# Keep the icon's exact navy fills, with a blue-white edge so the wordmark stays legible on dark art.
		title.add_theme_color_override("font_outline_color", Color("#bed4f0"))
	title.add_theme_color_override("font_shadow_color", Color(CardView.BACK_LETTER_RIM if host.ucla35_frontend else UITheme.GOLD, 0.62 if host.ucla35_frontend else 0.35))
	title.add_theme_constant_override("shadow_outline_size", 22)
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.position = Vector2(0, 140)
	title.size = Vector2(host.stage_w, 140)
	host.layer.add_child(title)
	# the acronym alone says nothing to a new player, so the full name sits right under it
	var full_name: Label = host.make_label(
		"ULTIMATE CLASH OF LEGENDS OF ATECRA",
		24,
		title_ink if host.ucla35_frontend else Color(UITheme.GOLD, 0.85),
		HORIZONTAL_ALIGNMENT_CENTER,
		"title",
		3 if host.ucla35_frontend else 6,
	)
	if host.ucla35_frontend:
		full_name.add_theme_color_override("font_outline_color", Color("#c4d9f1"))
	full_name.position = Vector2(0, 284)
	full_name.size = Vector2(host.stage_w, 34)
	host.layer.add_child(full_name)
	host.layer.add_child(ornament(Vector2(host.stage_w / 2.0, 340), 260))
	host.menu_screen_showing = true
	# a session restored from an earlier visit skips the entry screen
	if SupabaseAuth.is_signed_in():
		_entered_menu = true
	if _entered_menu:
		_add_menu_mode_buttons()
	else:
		_add_entry_buttons()
	if OS.has_feature("android"):
		if not _updater_pruned:
			_updater_pruned = true
			preload("res://scripts/ui/android_updater.gd").prune_cache()
		var updater: Button = host.make_button("ATUALIZAR JOGO", func():
			var dialog = preload("res://scripts/ui/android_updater.gd").new()
			host.layer.add_child(dialog)
			dialog.open(host)
		)
		updater.position = Vector2(host.stage_w - 300, 28)
		updater.size = Vector2(276, 55)
		updater.tooltip_text = "Verifica se há uma versão nova no PC."
		host.layer.add_child(updater)
	var lt: Button = host.make_toggle_button(
		"MODO LEVE",
		host.is_light_mode_on(),
		func():
			host.apply_light_mode(not host.is_light_mode_on(), true)
			show_menu.call_deferred(),
	)
	lt.position = Vector2(host.stage_w - 300, 790.0 + host.BOT)
	lt.size = Vector2(280, 52)
	host.layer.add_child(lt)
	var sound_toggle: Button = host.make_toggle_button(
		"SOM",
		Sfx.is_enabled(),
		func():
			Sfx.set_enabled(not Sfx.is_enabled())
			show_menu.call_deferred(),
	)
	sound_toggle.position = Vector2(host.stage_w - 300, 662.0 + host.BOT)
	sound_toggle.size = Vector2(280, 52)
	host.layer.add_child(sound_toggle)
	var volume_control: Control = host.make_volume_slider(Vector2(280, 52))
	volume_control.position = Vector2(host.stage_w - 300, 598.0 + host.BOT)
	host.layer.add_child(volume_control)
	# the music has its own switch and volume, stacked above the sound effects ones
	var music_toggle: Button = host.make_toggle_button(
		"MÚSICA",
		Music.is_enabled(),
		func():
			Music.set_enabled(not Music.is_enabled())
			show_menu.call_deferred(),
	)
	music_toggle.position = Vector2(host.stage_w - 300, 534.0 + host.BOT)
	music_toggle.size = Vector2(280, 52)
	host.layer.add_child(music_toggle)
	var music_volume_control: Control = host.make_volume_slider(Vector2(280, 52), true)
	music_volume_control.position = Vector2(host.stage_w - 300, 470.0 + host.BOT)
	host.layer.add_child(music_volume_control)
	var fs: Button = host.make_button("Tela cheia (F11)", host.toggle_fullscreen)
	fs.position = Vector2(host.stage_w - 300, 790.0 + host.BOT - 64.0)
	fs.size = Vector2(280, 52)
	host.layer.add_child(fs)
	var ver: Label = host.make_label(_version_text(), 13, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, "body")
	ver.position = Vector2(host.stage_w - 300, 864.0 + host.BOT)
	ver.size = Vector2(280, 20)
	host.layer.add_child(ver)
	_queue_hub_arts()


## Only scan metadata: the two winners are the only cover textures we load.
static func _cover_pool() -> Array[String]:
	var pool: Array[String] = []
	var seen := {}
	for raw_id in CardDB.data()["cards"]:
		var card_id := String(raw_id)
		var card := CardDB.card(card_id)
		if card.get("rarity", "") != "champion" or card.get("type", "") != "unit":
			continue
		if not DeckDB.is_card_visible(card_id) or DeckDB.is_card_banned(card_id):
			continue
		if card.get("token", false) or card.get("transform_only", false) or card.get("undraftable", false):
			continue
		var art := String(card.get("art", ""))
		if not art.is_empty() and not seen.has(art) and ResourceLoader.exists("res://assets/portraits/" + art, "Texture2D"):
			pool.append(art)
			seen[art] = true
	return pool


static func _draw_cover_pair(pool: Array[String], previous: Array) -> Array[String]:
	var fresh: Array[String] = pool.filter(func(art): return art not in previous)
	fresh.shuffle()
	# Small catalogs may not have enough fresh art. Reuse only what is needed, never duplicate a side.
	if fresh.size() < 2:
		var fallback: Array[String] = pool.filter(func(art): return art in previous)
		fallback.shuffle()
		fresh.append_array(fallback)
	return fresh.slice(0, 2)


func _roll_menu_cover() -> void:
	var config := ConfigFile.new()
	if config.load(COVER_HISTORY_PATH) == OK:
		var old: Variant = config.get_value("cover", "portraits", [])
		if _menu_cover.is_empty() and old is Array:
			_menu_cover.assign(old.filter(func(entry): return entry is String))
	_menu_cover = _draw_cover_pair(_cover_pool(), _menu_cover)
	config.set_value("cover", "portraits", _menu_cover)
	config.save(COVER_HISTORY_PATH)


## "v0.6 Alpha", plus when and from which commit the APK was built (written by gerar_apk.bat).
func _version_text() -> String:
	var text := "v%s Alpha" % ProjectSettings.get_setting("application/config/version")
	if not FileAccess.file_exists("res://data/build_info.json"):
		return text
	var build_info = JSON.parse_string(FileAccess.get_file_as_string("res://data/build_info.json"))
	if build_info is Dictionary:
		text += " · %s · %s" % [build_info["built_at"], build_info["commit"]]
	return text


## The deck hub shows every deck's Leader art at once, which froze the phone when it opened,
## so those arts load in the background while the menu sits still.
func _queue_hub_arts() -> void:
	if host.ucla35_frontend:
		var arts: Array = []
		for deck_id in host._ucla35_deck_ids():
			arts.append(_deck_portrait_data(DeckDB.get_deck(deck_id)).get("art", ""))
		CardView.queue_art_preload(arts)
		return
	var leader_ids: Array[String] = []
	for deck_id in DeckDB.available_ids():
		leader_ids.append(String(DeckDB.get_deck(deck_id)["leader"]))
	if deck_store != null:
		for saved_deck in deck_store.list():
			leader_ids.append(String(saved_deck["leader"]))
	var art_files: Array = []
	for leader_id in leader_ids:
		if CardDB.data()["leaders"].has(leader_id):
			art_files.append(String(CardDB.leader(leader_id).get("art", "")))
	CardView.queue_art_preload(art_files)
	# the chosen deck's showcase is big enough to need the full art
	var showcase_deck := sel_deck
	if not DeckDB.has(showcase_deck) and not DeckDB.available_ids().is_empty():
		showcase_deck = DeckDB.available_ids()[0]
	if DeckDB.has(showcase_deck):
		var showcase_leader := CardDB.leader(String(DeckDB.get_deck(showcase_deck)["leader"]))
		CardView.queue_art_preload([String(showcase_leader.get("art", ""))], true)


## Entry screen: before the mode buttons, the player either signs in with Google or goes on as a guest.
func _add_entry_buttons() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.position = Vector2(host.stage_w / 2.0 - 210, 410)
	column.custom_minimum_size = Vector2(420, 0)
	host.layer.add_child(column)
	if not SupabaseAuth.is_session_checked():
		# still looking for a saved session: no buttons yet, so they don't flash and vanish
		column.add_child(host.make_label("Verificando sua conta…", 18, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
		return
	var google := _google_sign_in_button()
	google.disabled = not SupabaseAuth.can_sign_in()
	google.tooltip_text = "Entre pelo aplicativo para usar sua conta." if google.disabled else ""
	column.add_child(google)
	var account_hint := "Use sua conta do UCLA. Os decks do 3.5 ficam separados." if host.ucla35_frontend else "Salva seu perfil e seus decks na nuvem"
	column.add_child(host.make_label(account_hint, 14, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var guest_button: Button = host.make_button(
		"ENTRAR COMO CONVIDADO",
		func() -> void:
			_entered_menu = true
			show_menu(),
	)
	guest_button.custom_minimum_size = Vector2(420, 58)
	column.add_child(guest_button)
	column.add_child(
		host.make_label("Joga sem conta; nada fica salvo na nuvem", 14, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body")
	)


## The standard "Sign in with Google" button, following Google's branding rules: white background,
## thin grey border, the four-colour G on the left and dark grey text (Roboto Medium when the system
## has it). It is drawn bigger than Google's 40 px because the whole stage is scaled down on phones.
func _google_sign_in_button() -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(420, 58)
	button.tooltip_text = "Entrar com a sua conta Google."
	var normal_style := UITheme.box(Color("#ffffff"), 6, Color("#747775"), 1)
	var hover_style := UITheme.box(Color("#f2f2f2"), 6, Color("#747775"), 1)
	var pressed_style := UITheme.box(Color("#e3e3e3"), 6, Color("#747775"), 1)
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("hover_pressed", pressed_style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(Sfx.play.bind("ui_click"))
	button.pressed.connect(_start_google_sign_in)
	# logo and text side by side, centred inside the button
	var content_row := HBoxContainer.new()
	content_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content_row.add_theme_constant_override("separation", 14)
	content_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content_row)
	var logo := TextureRect.new()
	logo.texture = _google_logo()
	logo.custom_minimum_size = Vector2(26, 26)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_row.add_child(logo)
	var google_font := SystemFont.new()
	google_font.font_names = PackedStringArray(["Roboto", "Segoe UI", "Helvetica Neue", "Arial"])
	google_font.font_weight = 500
	google_font.fallbacks = [UITheme.font("bold")]
	var text_label: Label = host.make_label("Entrar com o Google", 20, Color("#1f1f1f"), HORIZONTAL_ALIGNMENT_LEFT)
	text_label.add_theme_font_override("font", google_font)
	text_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content_row.add_child(text_label)
	return button


## Google's official four-colour "G", built from its SVG once and reused.
func _google_logo() -> Texture2D:
	if _google_logo_texture:
		return _google_logo_texture
	var svg_source := """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>
<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
</svg>"""
	var logo_image := Image.new()
	# drawn at 2x so it stays sharp when the stage is scaled up on big screens
	logo_image.load_svg_from_string(svg_source, 2.0)
	_google_logo_texture = ImageTexture.create_from_image(logo_image)
	return _google_logo_texture


## The deck builder takes over the whole stage; its way back is the title menu.
func open_deck_builder(format := "standard") -> void:
	host.clear_table()
	host.table.visible = false
	if host.ucla35_frontend:
		host._ucla35_open_builder()
		return
	var builder := DeckBuilder.new()
	builder.deck_format = format
	builder.show_format_toggle = true
	builder.format_requested.connect(func(picked: String): open_deck_builder.call_deferred(picked))
	builder.closed.connect(func():
		host.deck_builder = null
		show_menu.call_deferred())
	host.deck_builder = builder
	host.layer.add_child(builder)


## The full title menu, once the player is in: the three ways to play, the deck builder and the account button.
func _add_menu_mode_buttons() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.position = Vector2(host.stage_w / 2.0 - 210, 390)
	box.custom_minimum_size = Vector2(420, 0)
	host.layer.add_child(box)
	var mode_options: Array = [
		[
			"JOGAR CONTRA A IA",
			"Escolha o seu deck e o da IA",
			func() -> void:
				_ucla35_local_format = Opening35.STANDARD_FORMAT
				hub_hotseat = false
				show_hub(true),
			true,
		],
		[
			"HOT-SEAT",
			"Dois jogadores no mesmo aparelho, cada um com o deck que quiser",
			func() -> void:
				_ucla35_local_format = Opening35.STANDARD_FORMAT
				hub_hotseat = true
				show_hub(true),
			false,
		],
	]
	if not host.dev_mode_enabled:
		mode_options.append(
			[
				"ONLINE",
				"Jogar contra outra pessoa por código de sala",
				func() -> void:
					show_hub(false),
				false,
			]
		)
	mode_options.append(["MEUS DECKS", "Crie, edite e guarde seus próprios decks", open_deck_builder, false])
	for opt in mode_options:
		var b: Button = host.make_button(opt[0], opt[2], opt[3])
		b.custom_minimum_size = Vector2(420, 58)
		b.tooltip_text = opt[1]
		box.add_child(b)
		var sub: Label = host.make_label(opt[1], MENU_SUBTITLE_FONT_SIZE, MENU_SUBTITLE_COLOR, HORIZONTAL_ALIGNMENT_CENTER, "body")
		# the longer hint (hot-seat) wraps instead of pushing the column wider than the buttons
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(sub)
	# a guest can still link a Google account later from here
	account_button = host.make_button("ENTRAR COM GOOGLE", _on_account_button_pressed)
	account_button.position = Vector2(24, 24)
	account_button.size = Vector2(300, 52)
	account_button.tooltip_text = "Vincule sua conta para salvar perfil e decks."
	host.layer.add_child(account_button)
	profile_button = host.make_button("PERFIL", open_profile)
	profile_button.position = Vector2(336, 24)
	profile_button.size = Vector2(150, 52)
	profile_button.tooltip_text = "Suas estatísticas das partidas online."
	host.layer.add_child(profile_button)
	_update_account_button()
	if host.ucla35_frontend:
		account_button.disabled = not SupabaseAuth.can_sign_in() and not SupabaseAuth.is_signed_in()
		profile_button.disabled = true
		profile_button.tooltip_text = "Estatísticas de conta ainda não disponíveis no UCLA 3.5."


func _open_formation_builder(ai: bool) -> void:
	host.clear_table()
	host.table.visible = false
	host._ucla35_open_builder(Opening35.FORMATION_FORMAT, func(): show_hub(ai))


func _on_account_button_pressed() -> void:
	if SupabaseAuth.is_signed_in():
		SupabaseAuth.sign_out()
	else:
		_start_google_sign_in()


var _oauth_browser_status := ""

func _start_google_sign_in() -> void:
	SupabaseAuth.sign_in_with_google()
	# on the web the page itself goes to Google; the executable opens a separate browser window
	if not OS.has_feature("web") and not (host.ucla35_frontend and OS.has_feature("android")):
		host.show_toast("Abrimos o navegador: entre com o Google lá e depois volte ao jogo.")


func on_supabase_auth_state_changed(auth_state: Dictionary) -> void:
	_update_account_button()
	var signed_in_now := bool(auth_state.get("signed_in", false))
	var session_checked_now := bool(auth_state.get("session_checked", false))
	if host.menu_screen_showing:
		if signed_in_now and not _entered_menu:
			# came back from Google (or a saved session was found): go into the full menu
			_entered_menu = true
			show_menu.call_deferred()
		elif not signed_in_now and _account_was_signed_in:
			# signed out: back to the entry screen
			_entered_menu = false
			show_menu.call_deferred()
		elif session_checked_now and not _session_was_checked and not _entered_menu:
			# the saved-session check finished with no session: show the entry buttons
			show_menu.call_deferred()
	_session_was_checked = session_checked_now
	var error_message := String(auth_state.get("error", ""))
	if not error_message.is_empty():
		host.show_toast(error_message)
	elif bool(auth_state.get("signed_in", false)) and not _account_was_signed_in:
		var profile: Dictionary = auth_state.get("profile", { })
		host.show_toast("Conta Google conectada%s" % (": %s" % String(profile.get("username", "")) if not profile.is_empty() else "."))
	else:
		var browser := String(auth_state.get("oauth_browser", ""))
		if browser != _oauth_browser_status and browser == "dispatched":
			host.show_toast("Continue no navegador. Se ele não aparecer, toque em Entrar com Google novamente para escolher um.")
	_oauth_browser_status = String(auth_state.get("oauth_browser", ""))
	_account_was_signed_in = bool(auth_state.get("signed_in", false))


func _update_account_button() -> void:
	if is_instance_valid(profile_button):
		profile_button.visible = SupabaseAuth.is_signed_in() and not host.ucla35_frontend
	if not SupabaseAuth.is_signed_in():
		close_profile()
	if not is_instance_valid(account_button):
		return
	if SupabaseAuth.is_signed_in():
		var profile: Dictionary = SupabaseAuth.state.get("profile", { })
		var username := String(profile.get("username", String(SupabaseAuth.state.get("user", {}).get("metadata", {}).get("full_name", "CONTA CONECTADA"))))
		account_button.text = "SAIR DA CONTA · %s" % username.to_upper()
		account_button.tooltip_text = "Sessão Google ativa. Toque para sair."
	else:
		account_button.text = "ENTRAR COM GOOGLE"
		account_button.tooltip_text = "Vincule sua conta para salvar perfil e decks."


## A thin gold rule with a diamond in the middle, for headings.
func ornament(center: Vector2, half: float) -> Control:
	var o := Control.new()
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.position = center
	o.draw.connect(
		func():
			for i in 20:
				var k := float(i) / 20.0
				var a := (1.0 - k) * 0.8
				var x0 := 10 + (half - 10) * k
				var x1 := 10 + (half - 10) * (k + 0.05)
				o.draw_line(Vector2(-x0, 0), Vector2(-x1, 0), Color(UITheme.GOLD, a), 1.5)
				o.draw_line(Vector2(x0, 0), Vector2(x1, 0), Color(UITheme.GOLD, a), 1.5)
			o.draw_colored_polygon(PackedVector2Array([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)]), UITheme.GOLD),
	)
	return o

# ---------------------------------------------------------------- online


func show_online(msg := "") -> void:
	if msg != "" and host.net != null:
		hub_format = host.net.match_format
	show_hub(false, msg)


func _hub_format_label(format: String, local35: bool) -> String:
	if local35:
		return "Batalha de Formação" if format == Opening35.FORMATION_FORMAT else "Padrão"
	return DeckDB.format_label(format)

func _show_format_switch(ai: bool) -> void:
	# A compact control belongs to the deck gallery rather than competing with the screen title.
	var local35: bool = host.ucla35_frontend
	var active_format := (_ucla35_local_format if ai else (Opening35.FORMATION_FORMAT if hub_format == Opening35.FORMATION_FORMAT else Opening35.STANDARD_FORMAT)) if local35 else hub_format
	var button: Button = host.make_button(_hub_format_label(active_format, local35).to_upper(), func():
		_open_format_picker(ai))
	button.name = "FormatPickerButton"
	button.position = Vector2(host.stage_w - HUB_MARGIN - 355.0, 102)
	button.size = Vector2(355, 52)
	button.tooltip_text = "Alterar formato de jogo"
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UITheme.font("title_bold"))
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", UITheme.GOLD_LIGHT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := UITheme.box(Color("#181a26"), 7, Color("#a18750"), 2, 6)
	normal.content_margin_left = 36
	normal.content_margin_right = 38
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#302a30")
	hover.border_color = UITheme.GOLD_LIGHT
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", UITheme.box(Color.TRANSPARENT, 8, UITheme.GOLD_LIGHT, 2))
	HubGlyphIconScript.attach_to_button(button, HubGlyphIconScript.Kind.ARROW_DOWN, 13, UITheme.GOLD_LIGHT, "right", 16)
	var seal := DeckFormatSealScript.make(active_format, true, 26.0)
	seal.position = Vector2(6, 13)
	button.add_child(seal)
	host.layer.add_child(button)


func _open_format_picker(ai: bool) -> void:
	if is_instance_valid(host.layer.get_node_or_null("FormatPickerOverlay")):
		return
	var local35: bool = host.ucla35_frontend
	var formats: Array = [Opening35.STANDARD_FORMAT, Opening35.FORMATION_FORMAT] if local35 else Array(DeckDB.FORMATS)
	var active_format := (_ucla35_local_format if ai else (Opening35.FORMATION_FORMAT if hub_format == Opening35.FORMATION_FORMAT else Opening35.STANDARD_FORMAT)) if local35 else hub_format
	var overlay := Control.new()
	overlay.name = "FormatPickerOverlay"
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(host.stage_w, host.STAGE_H)
	overlay.z_index = 100
	host.layer.add_child(overlay)
	# The transparent scrim closes the panel on an outside click without activating the deck underneath.
	var dismiss := Button.new()
	dismiss.position = Vector2.ZERO
	dismiss.size = overlay.size
	dismiss.flat = true
	dismiss.focus_mode = Control.FOCUS_NONE
	dismiss.pressed.connect(overlay.queue_free)
	overlay.add_child(dismiss)
	var panel := Panel.new()
	panel.position = Vector2(host.stage_w - HUB_MARGIN - 420.0, 160)
	panel.size = Vector2(420, 60 + formats.size() * 80)
	panel.add_theme_stylebox_override("panel", UITheme.box(Color("#11131d"), 9, Color("#a78b52"), 2, 18))
	overlay.add_child(panel)
	var heading: Label = host.make_label("FORMATO DE JOGO", 17, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "title_bold")
	heading.position = Vector2(22, 16)
	heading.size = Vector2(370, 28)
	panel.add_child(heading)
	var descriptions := {
		"standard": "29 cartas + Encarnação",
		DeckDB.COMMANDER_FORMAT: "39 cartas + Comandante",
		DeckDB.GRAND_COMMANDER_FORMAT: "%d cartas + Comandante" % DeckDB.commander_deck_size(DeckDB.GRAND_COMMANDER_FORMAT),
		DeckDB.XG_COMMANDER_FORMAT: "%d cartas + Comandante" % DeckDB.commander_deck_size(DeckDB.XG_COMMANDER_FORMAT),
	}
	if local35:
		descriptions = {
			Opening35.STANDARD_FORMAT: "20 cartas · duelos · 3 Estrelas",
			Opening35.FORMATION_FORMAT: "50 cartas · batalhas de campo · 5 Estrelas",
		}
	for i in formats.size():
		var format: String = formats[i]
		var selected := format == active_format
		var option: Button = host.make_button("", func():
			if not selected:
				if local35:
					if ai:
						_ucla35_local_format = format
					else:
						hub_format = Opening35.FORMATION_FORMAT if format == Opening35.FORMATION_FORMAT else "ucla35"
					best_of_three = false
				else:
					hub_format = format
				sel_deck = ""
				ai_deck = ""
				hub_scroll_y = 0
				show_hub.call_deferred(ai)
			overlay.queue_free())
		option.name = "ModeOption_" + format
		option.position = Vector2(12, 50 + i * 80)
		option.size = Vector2(396, 72)
		option.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		option.tooltip_text = descriptions[format] if local35 else "\n".join([DeckDB.mill_format_note(format), DeckDB.fixed_heal_format_note(format)]).strip_edges()
		var normal := UITheme.box(Color("#30291f") if selected else Color("#1b1d2a"), 5, Color("#c9a65a") if selected else Color("#41414a"), 1)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color("#3a3030")
		hover.border_color = UITheme.GOLD_LIGHT
		option.add_theme_stylebox_override("normal", normal)
		option.add_theme_stylebox_override("hover", hover)
		option.add_theme_stylebox_override("pressed", hover)
		option.add_theme_stylebox_override("focus", UITheme.box(Color.TRANSPARENT, 5, UITheme.GOLD_LIGHT, 2))
		var name_label: Label = host.make_label(_hub_format_label(format, local35).to_upper(), 20, UITheme.GOLD_LIGHT if selected else UITheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, "title_bold")
		name_label.position = Vector2(58, 9)
		name_label.size = Vector2(300, 28)
		option.add_child(name_label)
		var detail: Label = host.make_label(descriptions[format], 16, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "body")
		detail.position = Vector2(58, 39)
		detail.size = Vector2(300, 24)
		var seal := DeckFormatSealScript.make(format, selected, 34.0)
		seal.position = Vector2(14, 19)
		option.add_child(seal)
		option.add_child(detail)
		if selected:
			HubGlyphIconScript.attach_to_button(option, HubGlyphIconScript.Kind.CHECK, 17, UITheme.GOLD_LIGHT, "right", 18)
		panel.add_child(option)
		if selected:
			option.grab_focus.call_deferred()


func _commander_deck_ids() -> Array[String]:
	DeckDB.clear_custom(DeckDB.commander_prefix(hub_format))
	incomplete_player_decks = 0
	var ids := DeckDB.commander_prebuilt_ids(hub_format)
	if not commander_deck_stores.has(hub_format):
		var created := DeckStore.new()
		created.deck_format = hub_format
		host.add_child(created)
		commander_deck_stores[hub_format] = created
		created.changed.connect(_on_commander_decks_changed.bind(hub_format))
	var store: DeckStore = commander_deck_stores[hub_format]
	for deck: Dictionary in store.list():
		var deck_id := str(deck.get("id", ""))
		if not deck_id.begins_with(DeckDB.commander_prefix(hub_format) + "prebuilt:") and DeckDB.register_commander_deck(deck_id, deck, true):
			ids.append(deck_id)
		else:
			incomplete_player_decks += 1
	return ids


# Read the Commander's own portrait and domains in the gallery; never display a Leader here.
func _deck_portrait_data(deck: Dictionary) -> Dictionary:
	if deck.get("format", "") == "ucla35":
		var id := String(deck.get("featured", ""))
		var card: Dictionary = CardDB.data().cards.get(id, {})
		return {"name": card.get("name", ""), "essences": deck["domains"], "art": card.get("art", ""), "art_focus": 0.10}
	if not DeckDB.is_commander_format(deck.get("format", "")):
		return CardDB.leader(deck["leader"])
	var commander := CardDB.card(deck["commander"])
	return {"name": commander["name"], "essences": CardDB.essences_of(commander),
		"art": commander.get("art", ""), "art_focus": 0.10}


## Deck hub, shared by both modes: pick a prebuilt deck from the grid, then either go on to pick the
## AI's deck (ai = true) or create a room / go on to join one by code (online).
## `choosing_ai_deck` is the AI mode's second step: the same grid, but the pick is the AI's deck.
func show_hub(ai: bool, msg := "", choosing_ai_deck := false) -> void:
	if host.dev_mode_enabled and not ai:
		host.show_toast("Modo de desenvolvimento: partidas online desativadas.")
		return
	host.reset_animation_state()
	host.clear_table()
	host.table.visible = false
	host.set_background_tints(Color("#3f7bd9"), Color("#e0572b"), 1.6)
	_hub_args = [ai, msg, choosing_ai_deck]
	if host.ucla35_frontend:
		if hub_format != Opening35.FORMATION_FORMAT:
			hub_format = "ucla35"
	else:
		refresh_hub_stats_if_due()
	var commander_mode := DeckDB.is_commander_format(hub_format)
	var is_formation: bool = host.ucla35_frontend and (_ucla35_local_format if ai else hub_format) == Opening35.FORMATION_FORMAT
	var ids: Array[String] = []
	if host.ucla35_frontend:
		ids.assign(host._ucla35_deck_ids(Opening35.FORMATION_FORMAT if is_formation else Opening35.STANDARD_FORMAT))
	elif commander_mode:
		ids = _commander_deck_ids()
	else:
		_refresh_player_decks()
		ids = DeckDB.available_ids()
		for deck_id in DeckDB.custom_ids(DeckDB.PLAYER_PREFIX):
			if DeckDB.is_deck_visible(deck_id):
				ids.append(deck_id)
	var playable_ids: Array[String] = ids.filter(func(deck_id: String) -> bool:
		return not DeckDB.is_deck_banned(deck_id))
	if not playable_ids.has(sel_deck):
		sel_deck = "" if playable_ids.is_empty() else playable_ids[0]
	if ai_deck != "" and not playable_ids.has(ai_deck):
		ai_deck = ""
	var title: Label = host.make_label(
		"BATALHA DE FORMAÇÃO" if is_formation else (("HOT-SEAT" if hub_hotseat else "CONTRA A IA") if ai else "ONLINE"),
		56,
		UITheme.GOLD_LIGHT,
		HORIZONTAL_ALIGNMENT_CENTER,
		"title_bold",
		8,
	)
	title.position = Vector2(0, 24)
	title.size = Vector2(host.stage_w, 72)
	host.layer.add_child(title)
	if not choosing_ai_deck:
		_show_format_switch(ai)
	else:
		host.layer.add_child(ornament(Vector2(host.stage_w / 2.0, 108), 240))
	var subtitle := "Jogador 1: escolha o seu deck" if hub_hotseat else "Escolha o seu deck"
	if choosing_ai_deck:
		subtitle = "Jogador 2: escolha o seu deck" if hub_hotseat else "Escolha o deck da IA (ou deixe no aleatório)"
	if is_formation:
		subtitle = ("Online · " if not ai else ("Hot-seat · " if hub_hotseat else "Contra a IA · ")) + subtitle
	# A message (e.g. the server refused the room) must be impossible to miss: the screen snaps back to
	# this hub, so a small grey line was easy to overlook and looked like "the button does nothing".
	var sub: Label
	if msg != "":
		sub = host.make_label(msg, 28, Color("#ff9d7a"), HORIZONTAL_ALIGNMENT_CENTER, "bold", 4)
	else:
		sub = host.make_label(subtitle, 22, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold")
	sub.position = Vector2(0, 127 if choosing_ai_deck or host.ucla35_frontend else 107)
	sub.size = Vector2(host.stage_w, 40)
	host.layer.add_child(sub)

	# Layout: the chosen deck in a big showcase on the left (full description, never cut), and every
	# deck as a fixed-size tile in a gallery on the right. More decks only make the gallery taller,
	# and it scrolls (wheel or finger), so the tiles never shrink however many decks there are.
	var body_top := 172.0
	var body_bottom: float = host.STAGE_H - 112.0
	var body_h := body_bottom - body_top
	var showcase_w := 560.0
	var selected_id := ai_deck if choosing_ai_deck else sel_deck
	var showcase := _deck_showcase(selected_id, Vector2(showcase_w, body_h), choosing_ai_deck)
	showcase.position = Vector2(HUB_MARGIN, body_top)
	host.layer.add_child(showcase)
	_hub_showcase = showcase
	_hub_tiles.clear()

	var gallery_x := HUB_MARGIN + showcase_w + 32.0
	var gallery_w: float = host.stage_w - gallery_x - HUB_MARGIN
	var prebuilt_ids: Array[String] = []
	var player_ids: Array[String] = []
	for deck_id in ids:
		if DeckDB.section_of(deck_id) == DeckDB.SECTION_MINE:
			player_ids.append(deck_id)
		else:
			prebuilt_ids.append(deck_id)
	var prebuilt_subsections := [] if commander_mode or host.ucla35_frontend else _hub_prebuilt_subsections(prebuilt_ids)
	if choosing_ai_deck and not commander_mode and not host.ucla35_frontend:
		if prebuilt_subsections.is_empty():
			prebuilt_subsections.append({ "id": "classic", "title": "ESSENCIAIS CLÁSSICOS", "ids": [] })
		prebuilt_subsections[0]["ids"].push_front("")

	var gallery_sections: Array = []
	for section in HUB_SECTIONS:
		var section_id := String(section["id"])
		var section_title := String(section["title"])
		if host.ucla35_frontend:
			if section_id == DeckDB.SECTION_LEADERS:
				if choosing_ai_deck and not hub_hotseat:
					prebuilt_ids.push_front("")
				gallery_sections.append({"id": section_id, "title": "DECKS PRÉ-PRONTOS", "ids": prebuilt_ids})
			else:
				gallery_sections.append({"id": section_id, "title": "MEUS DECKS", "ids": player_ids,
					"hint": "Monte um deck de 50 cartas em Meus Decks de Formação, abaixo." if is_formation else "Monte um deck local de 20 cartas no menu Meus Decks."})
			continue
		if commander_mode and section_id == DeckDB.SECTION_LEADERS:
			if choosing_ai_deck and not hub_hotseat:
				prebuilt_ids.push_front("")
			gallery_sections.append({"id": section_id, "title": "DECKS PRÉ-PRONTOS · " + DeckDB.format_label(hub_format).to_upper(), "ids": prebuilt_ids,
				"hint": "Nenhum deck pré-pronto está disponível."})
			continue
		if section_id == DeckDB.SECTION_MINE and incomplete_player_decks > 0:
			section_title += "  ·  %d incompleto%s em MEUS DECKS" % [
				incomplete_player_decks,
				"" if incomplete_player_decks == 1 else "s",
			]
		if section_id == DeckDB.SECTION_LEADERS:
			gallery_sections.append(
				{
					"id": section_id,
					"title": section_title,
					"subsections": prebuilt_subsections,
					"hint": "Nenhum deck pré-pronto está disponível." if prebuilt_subsections.is_empty() else "",
				}
			)
		else:
			gallery_sections.append({ "id": section_id, "title": section_title, "ids": player_ids, "hint": "Monte um deck em Meus Decks: %d cartas mais o Comandante." % DeckDB.commander_deck_size(hub_format) if commander_mode else section.get("hint", "") })
	var columns := maxi(1, int((gallery_w + HUB_TILE_GAP) / (HUB_TILE.x + HUB_TILE_GAP)))
	var content_h := 2.0 * HUB_TILE_PAD
	for i in gallery_sections.size():
		var section: Dictionary = gallery_sections[i]
		content_h += HUB_SECTION_TITLE_H
		if not _hub_section_collapsed(_hub_macro_key(String(section["id"]))):
			content_h += _hub_macro_body_height(section, columns)
		if i < gallery_sections.size() - 1:
			content_h += HUB_SECTION_GAP
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(gallery_x, body_top)
	scroll.size = Vector2(gallery_w, body_h)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# the gallery scrolls by finger or wheel (see hub_scroll_input), so the bar would only add clutter
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	host.layer.add_child(scroll)
	host.hub_scroll = scroll
	var content := Control.new()
	# a few pixels of room around the tiles so the hover zoom and the gold border aren't clipped
	content.custom_minimum_size = Vector2(gallery_w, content_h)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(content)
	var grid_w := columns * HUB_TILE.x + (columns - 1) * HUB_TILE_GAP
	var grid_x := (gallery_w - grid_w) / 2.0
	var selected_tile: Control = null
	var section_top := HUB_TILE_PAD
	for section_index in gallery_sections.size():
		var section: Dictionary = gallery_sections[section_index]
		var section_id := String(section["id"])
		var macro_key := _hub_macro_key(section_id)
		var macro_collapsed := _hub_section_collapsed(macro_key)
		_add_hub_section_title(
			content,
			String(section["title"]),
			Vector2(grid_x, section_top),
			grid_w,
			macro_key,
			section_id,
			macro_collapsed,
			true,
			scroll,
			ai,
			msg,
			choosing_ai_deck,
		)
		section_top += HUB_SECTION_TITLE_H
		if not macro_collapsed:
			if section.has("subsections"):
				var subsections: Array = section["subsections"]
				if subsections.is_empty():
					_add_hub_section_body(
						content,
						section,
						grid_x,
						section_top,
						grid_w,
						columns,
						selected_id,
						choosing_ai_deck,
					)
					section_top += _hub_section_body_height(section, columns)
				else:
					for subsection_index in subsections.size():
						var subsection: Dictionary = subsections[subsection_index]
						var subsection_id := String(subsection["id"])
						var subsection_key := _hub_subsection_key(subsection_id)
						var subsection_collapsed := _hub_section_collapsed(subsection_key)
						_add_hub_section_title(
							content,
							String(subsection["title"]),
							Vector2(grid_x + HUB_SUBSECTION_INDENT, section_top),
							grid_w - HUB_SUBSECTION_INDENT,
							subsection_key,
							subsection_id,
							subsection_collapsed,
							false,
							scroll,
							ai,
							msg,
							choosing_ai_deck,
						)
						section_top += HUB_SUBSECTION_TITLE_H
						if not subsection_collapsed:
							var subsection_tile := _add_hub_section_body(
								content,
								subsection,
								grid_x,
								section_top,
								grid_w,
								columns,
								selected_id,
								choosing_ai_deck,
							)
							if subsection_tile != null:
								selected_tile = subsection_tile
							section_top += _hub_section_body_height(subsection, columns)
						if subsection_index < subsections.size() - 1:
							section_top += HUB_SUBSECTION_GAP
			else:
				var section_tile := _add_hub_section_body(
					content,
					section,
					grid_x,
					section_top,
					grid_w,
					columns,
					selected_id,
					choosing_ai_deck,
				)
				if section_tile != null:
					selected_tile = section_tile
				section_top += _hub_section_body_height(section, columns)
		if section_index < gallery_sections.size() - 1:
			section_top += HUB_SECTION_GAP
	# edge fades: a hint that there are more decks above or below
	if content_h > body_h:
		for at_top in [true, false]:
			var edge := _hub_edge_fade(at_top)
			edge.position = Vector2(gallery_x, body_top if at_top else body_bottom - 48.0)
			edge.size = Vector2(gallery_w, 48)
			host.layer.add_child(edge)
			scroll.get_v_scroll_bar().value_changed.connect(
				func(_v: float) -> void:
					_update_hub_edge(edge, scroll, at_top),
			)
			_update_hub_edge.call_deferred(edge, scroll, at_top)
	_restore_hub_scroll.call_deferred(scroll, hub_scroll_y, selected_tile)
	var y := body_bottom + 20.0

	var actions: Array = []
	if is_formation and not choosing_ai_deck:
		actions.append(["MEUS DECKS DE FORMAÇÃO", _open_formation_builder.bind(ai), false, 340.0])
	if playable_ids.is_empty():
		pass
	elif ai and not choosing_ai_deck:
		actions.append(
			[
				"PRÓXIMO: DECK DO JOGADOR 2" if hub_hotseat else "PRÓXIMO: DECK DA IA",
				func() -> void:
					hub_scroll_y = 0
					show_hub.call_deferred(true, "", true),
				true,
			]
		)
	elif ai:
		if not hub_hotseat:
			# cycles ALEATÓRIO -> VOCÊ -> A IA; the label changes in place so the deck gallery is not rebuilt
			var first_button_holder: Array = [null]
			actions.append(
				[
					_first_choice_text(),
					func() -> void:
						first_choice = FIRST_CHOICES[(FIRST_CHOICES.find(first_choice) + 1) % FIRST_CHOICES.size()]
						var first_button: Button = first_button_holder[0]
						if is_instance_valid(first_button):
							first_button.text = _first_choice_text(),
					false,
					330.0,
					first_button_holder,
				]
			)
		actions.append(
			[
				"JOGAR",
				func() -> void:
					var opponent_deck := ai_deck
					if opponent_deck == "":
						var others := playable_ids.filter(
							func(d: String) -> bool:
								return d != sel_deck,
						)
						opponent_deck = String(others.pick_random()) if not others.is_empty() else sel_deck
					var first_player := 0
					if not hub_hotseat:
						first_player = _vs_ai_first_player()
					_start_match_after_loading(not hub_hotseat, sel_deck, opponent_deck, first_player, not hub_hotseat and best_of_three),
				true,
			]
		)
	elif host.net.load_session() and host.net.match_format == hub_format:
		actions.append(
			[
				"RETOMAR PARTIDA (%s)" % host.net.code,
				func() -> void:
					host.online = true
					host.net.resume(),
				true,
			]
		)
	if not ai and not playable_ids.is_empty():
		actions.append(
			[
				"CRIAR SALA",
				func() -> void:
					host.online = true
					host.net.create(sel_deck, hub_format, best_of_three)
					show_wait("Criando sala…"),
				true,
			]
		)
		actions.append(
			[
				"ENTRAR COM CÓDIGO",
				func() -> void:
					code_entry = ""
					_show_join(),
				false,
			]
		)
		if OS.has_feature("android"):
			actions.append(["SERVIDOR", _show_server_address, false])
	if not playable_ids.is_empty() and ((ai and choosing_ai_deck and not hub_hotseat) or not ai):
		var length_option := ["", Callable(), false, 408.0, null, "series_length"]
		var target_index := actions.size() - 1 if ai else maxi(0, actions.size() - (3 if OS.has_feature("android") else 2))
		actions.insert(target_index, length_option)
	# one row: Voltar on the left, then the actions
	var bw := 400.0
	var back_w := 240.0
	var row_w := back_w
	for action in actions:
		row_w += (float(action[3]) if action.size() > 3 else bw) + 24.0
	var width_factor := minf(1.0, (host.stage_w - 32.0) / row_w)
	var gap := 24.0 * width_factor
	var bx: float = (host.stage_w - row_w * width_factor) / 2.0
	# from the AI-deck step, Voltar goes back to picking your own deck
	var back_action: Callable = show_menu
	if choosing_ai_deck:
		back_action = func() -> void:
			hub_scroll_y = 0
			show_hub.call_deferred(true)
	var bk: Button = host.make_button("Voltar", back_action)
	bk.position = Vector2(bx, y)
	bk.size = Vector2(back_w * width_factor, 72)
	host.layer.add_child(bk)
	var action_x := bx + back_w * width_factor + gap
	for action in actions:
		var action_w := (float(action[3]) if action.size() > 3 else bw) * width_factor
		if action.size() > 5 and action[5] == "series_length":
			_add_series_length_selector(Vector2(action_x, y), action_w)
			action_x += action_w + gap
			continue
		var b: Button = host.make_button(action[0], action[1], action[2])
		b.position = Vector2(action_x, y)
		b.size = Vector2(action_w, 72)
		host.layer.add_child(b)
		if action.size() > 4:
			b.tooltip_text = "Escolha quem joga primeiro: Aleatório, Você ou a IA."
			action[4][0] = b # the button that rewrites its own label (see "who starts")
		action_x += action_w + gap


func _add_series_length_selector(pos: Vector2, width: float) -> void:
	var strip := HBoxContainer.new()
	strip.position = pos
	strip.size = Vector2(width, 72)
	strip.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for i in 2:
		var is_series := i == 1
		var button: Button = host.make_button("Melhor de 3" if is_series else "Partida única",
			func(): best_of_three = is_series)
		button.add_theme_font_size_override("font_size", 17)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(is_series == best_of_three)
		button.tooltip_text = "Quem vencer duas partidas leva a série." if is_series else "Uma partida decide o confronto."
		strip.add_child(button)
	host.layer.add_child(strip)


## Height of the deck tiles below a section title, or of its empty-state hint.
func _hub_section_body_height(section: Dictionary, columns: int) -> float:
	var tile_count: int = section.get("ids", []).size()
	if tile_count == 0:
		return HUB_EMPTY_HINT_H if String(section.get("hint", "")) != "" else 0.0
	var rows := ceili(float(tile_count) / float(columns))
	return rows * HUB_TILE.y + (rows - 1) * HUB_TILE_GAP


func _hub_macro_body_height(section: Dictionary, columns: int) -> float:
	if not section.has("subsections"):
		return _hub_section_body_height(section, columns)
	var subsections: Array = section["subsections"]
	if subsections.is_empty():
		return _hub_section_body_height(section, columns)
	var height := 0.0
	for i in subsections.size():
		var subsection: Dictionary = subsections[i]
		height += HUB_SUBSECTION_TITLE_H
		if not _hub_section_collapsed(_hub_subsection_key(String(subsection["id"]))):
			height += _hub_section_body_height(subsection, columns)
		if i < subsections.size() - 1:
			height += HUB_SUBSECTION_GAP
	return height


## Set 1's prebuilt decks are the classic essentials; later sets use their registered full names.
func _hub_prebuilt_subsections(deck_ids: Array[String]) -> Array:
	var classic_ids: Array[String] = []
	var set_groups := { }
	for deck_id in deck_ids:
		var deck := DeckDB.get_deck(deck_id)
		var leader_id := String(deck["leader"])
		var incarnation_id := String(CardDB.leader(leader_id)["incarnation"])
		var set_number := CardDB.set_number_of(CardDB.card(incarnation_id))
		if set_number <= 1:
			classic_ids.append(deck_id)
			continue
		if not set_groups.has(set_number):
			set_groups[set_number] = []
		var group_ids: Array = set_groups[set_number]
		group_ids.append(deck_id)
	var subsections: Array = []
	if not classic_ids.is_empty():
		subsections.append({ "id": "classic", "title": "ESSENCIAIS CLÁSSICOS", "ids": classic_ids })
	for set_number in CardDB.set_numbers():
		if int(set_number) <= 1 or not set_groups.has(int(set_number)):
			continue
		subsections.append(
			{ "id": "set_%d" % int(set_number), "title": CardDB.set_full_name(int(set_number)), "ids": set_groups[int(set_number)] }
		)
	return subsections


func _hub_macro_key(section_id: String) -> String:
	return (DeckDB.commander_prefix(hub_format) + "macro:" if DeckDB.is_commander_format(hub_format) else "macro:") + section_id


func _hub_subsection_key(subsection_id: String) -> String:
	return "subsection:" + subsection_id


func _hub_section_collapsed(key: String) -> bool:
	return bool(hub_collapsed.get(key, false))


func _toggle_hub_section(key: String, scroll: ScrollContainer, ai: bool, msg: String, choosing_ai_deck: bool) -> void:
	hub_collapsed[key] = not _hub_section_collapsed(key)
	if is_instance_valid(scroll):
		hub_scroll_y = scroll.scroll_vertical
	show_hub.call_deferred(ai, msg, choosing_ai_deck)


func _add_hub_section_body(
	content: Control,
	section: Dictionary,
	grid_x: float,
	y: float,
	grid_w: float,
	columns: int,
	selected_id: String,
	choosing_ai_deck: bool,
) -> Control:
	var section_ids: Array = section.get("ids", [])
	if section_ids.is_empty():
		var hint_text := String(section.get("hint", ""))
		if hint_text != "":
			var hint: Label = host.make_label(hint_text, 18, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "body")
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.position = Vector2(grid_x, y)
			hint.size = Vector2(grid_w, HUB_EMPTY_HINT_H)
			content.add_child(hint)
		return null
	var selected_tile: Control = null
	for i in section_ids.size():
		var id: String = section_ids[i]
		var tile := deck_tile(id, HUB_TILE, id == selected_id)
		tile.position = Vector2(grid_x + (i % columns) * (HUB_TILE.x + HUB_TILE_GAP), y + (i / columns) * (HUB_TILE.y + HUB_TILE_GAP))
		if id == selected_id:
			selected_tile = tile
		tile.gui_input.connect(_on_hub_tile_input.bind(tile, id, choosing_ai_deck))
		content.add_child(tile)
		_hub_tiles[id] = tile
	return selected_tile


func _on_hub_tile_input(ev: InputEvent, tile: Control, id: String, choosing_ai_deck: bool) -> void:
	# picks on release, and not at the end of a scroll drag
	var mb := ev as InputEventMouseButton
	if mb == null or mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or hub_drag_distance > HUB_DRAG_SLOP:
		return
	if DeckLeaderTooltipScript.consume_tap(tile):
		return
	if id != "" and DeckDB.is_deck_banned(id):
		Sfx.play("ui_click")
		host.show_toast("Este deck contém uma escolha BANIDA e não pode ser jogado.")
		return
	var previous_id := ai_deck if choosing_ai_deck else sel_deck
	if previous_id == id:
		return
	if choosing_ai_deck:
		ai_deck = id
	else:
		sel_deck = id
	_show_hub_selection(previous_id, id, choosing_ai_deck)


## Moves the highlight to the picked deck and swaps the showcase, leaving the rest of the hub as it is.
func _show_hub_selection(previous_id: String, id: String, choosing_ai_deck: bool) -> void:
	if is_instance_valid(_hub_tiles.get(previous_id)):
		_mark_deck_tile(_hub_tiles[previous_id], previous_id, false)
	if is_instance_valid(_hub_tiles.get(id)):
		_mark_deck_tile(_hub_tiles[id], id, true)
	if not is_instance_valid(_hub_showcase):
		return
	var showcase := _deck_showcase(id, _hub_showcase.size, choosing_ai_deck)
	showcase.position = _hub_showcase.position
	var parent := _hub_showcase.get_parent()
	parent.add_child(showcase)
	parent.move_child(showcase, _hub_showcase.get_index())
	_hub_showcase.queue_free()
	_hub_showcase = showcase


## Registers the player's saved decks (MEUS DECKS) in DeckDB so the hub, the match and the deck list treat
## them like prebuilt ones. Only decks that already pass every rule can be played; the rest are counted.
func _refresh_player_decks() -> void:
	if deck_store == null:
		use_deck_store(DeckStore.new())
	DeckDB.clear_custom(DeckDB.PLAYER_PREFIX)
	incomplete_player_decks = 0
	for saved_deck in deck_store.list():
		var leader_id := String(saved_deck["leader"])
		var selection: Variant = DeckDB.domain_selection_in(saved_deck)
		if leader_id == "" or not DeckDB.validate_cards(leader_id, saved_deck["cards"], String(saved_deck.get("incarnation_id", "")), selection).is_empty():
			incomplete_player_decks += 1
			continue
		DeckDB.register_custom(
			DeckDB.PLAYER_PREFIX + String(saved_deck["id"]),
			String(saved_deck["name"]),
			String(saved_deck["description"]),
			leader_id,
			saved_deck["cards"],
			String(saved_deck.get("incarnation_id", "")),
			selection,
		)


func use_deck_store(store: DeckStore) -> void:
	deck_store = store
	host.add_child(deck_store)
	deck_store.changed.connect(_on_player_decks_changed)


## The account's decks arrive (or change) after the hub was drawn: draw it again with them.
func _on_commander_decks_changed(format: String) -> void:
	if hub_format == format:
		_on_player_decks_changed()


func _on_player_decks_changed() -> void:
	if is_instance_valid(host.hub_scroll) and host.hub_scroll.is_visible_in_tree() and _hub_args.size() == 3:
		hub_scroll_y = host.hub_scroll.scroll_vertical
		show_hub.call_deferred(_hub_args[0], _hub_args[1], _hub_args[2])


func refresh_hub_stats_if_due() -> void:
	if host.ucla35_frontend:
		return
	if SupabaseAuth.is_signed_in() and Time.get_ticks_msec() - host.hub_stats_refresh_at >= 30000:
		host.hub_stats_refresh_at = Time.get_ticks_msec()
		SupabaseAuth.refresh_deck_stats()


## Puts the deck gallery back where it was scrolled before the redraw, then makes sure the chosen
## deck's tile is in view (e.g. when coming back to the hub with a deck far down the list).
func _restore_hub_scroll(scroll: ScrollContainer, scroll_y: int, selected_tile: Control) -> void:
	if not is_instance_valid(scroll):
		return
	scroll.scroll_vertical = scroll_y
	if selected_tile != null and is_instance_valid(selected_tile):
		scroll.ensure_control_visible(selected_tile)


## A strip that fades the gallery's top or bottom edge into the background.
func _hub_edge_fade(at_top: bool) -> TextureRect:
	var fade := GradientTexture2D.new()
	var grad := Gradient.new()
	var dark := Color(0.02, 0.02, 0.035)
	grad.colors = PackedColorArray([Color(dark, 0.9), Color(dark, 0.0)] if at_top else [Color(dark, 0.0), Color(dark, 0.9)])
	fade.gradient = grad
	fade.fill_from = Vector2(0, 0)
	fade.fill_to = Vector2(0, 1)
	var edge := TextureRect.new()
	edge.texture = fade
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return edge


## Shows an edge fade only while there is more gallery hidden past that edge.
func _update_hub_edge(edge: Control, scroll: ScrollContainer, at_top: bool) -> void:
	if not is_instance_valid(edge) or not is_instance_valid(scroll):
		return
	var bar := scroll.get_v_scroll_bar()
	var hidden_past_edge := bar.value > 1.0 if at_top else bar.value < bar.max_value - bar.page - 1.0
	edge.modulate.a = 1.0 if hidden_past_edge else 0.0


## Wheel and finger-drag scrolling of the deck gallery (the tiles swallow those events before the
## ScrollContainer sees them). Also measures how far a press has moved, so a drag doesn't pick a deck.
func hub_scroll_input(e: InputEvent) -> bool:
	if not is_instance_valid(host.hub_scroll) or not host.hub_scroll.is_visible_in_tree():
		return false
	var xf: Transform2D = host.hub_scroll.get_global_transform_with_canvas()
	var local: Vector2 = xf.affine_inverse() * e.position if "position" in e else Vector2(-1, -1)
	var inside := Rect2(Vector2.ZERO, host.hub_scroll.size).has_point(local)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		hub_drag_distance = 0.0 # a new press: nothing dragged yet
		return false
	if not inside:
		return false
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		host.hub_scroll.scroll_vertical += (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1) * 120
		return true
	var drag_y := 0.0
	if e is InputEventScreenDrag:
		drag_y = e.relative.y
	elif e is InputEventMouseMotion and not CardView.touched and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		drag_y = e.relative.y # mouse drag on desktop (on phones the finger already came as a ScreenDrag)
	else:
		return false
	hub_drag_distance += absf(drag_y)
	if hub_drag_distance > HUB_DRAG_SLOP:
		host.hub_scroll.scroll_vertical -= int(drag_y / xf.get_scale().y)
	return true


## The big panel on the left of the hub: the chosen deck's Leader art, name, Leader line, Encarnação,
## full description and size. `id` "" is the AI's "random deck" choice.
func _deck_showcase(id: String, size: Vector2, choosing_ai_deck: bool) -> Control:
	var bg := Color(0.06, 0.055, 0.085, 0.96)
	var p := Panel.new()
	p.size = size
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var who := ("DECK DO JOGADOR 2" if hub_hotseat else "DECK DA IA") if choosing_ai_deck else (
		"JOGADOR 1" if hub_hotseat else "SEU DECK"
	)
	if id == "":
		p.add_theme_stylebox_override("panel", UITheme.box(bg, 16, UITheme.GOLD, 3, 20))
		var missing := sel_deck.is_empty()
		var mark: Label = host.make_label("?" if not missing else "·", 220, Color(UITheme.GOLD_LIGHT, 0.5), HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 8)
		mark.position = Vector2(0, size.y * 0.12)
		mark.size = Vector2(size.x, 300)
		p.add_child(mark)
		_showcase_text(
			p,
			size,
			who,
			"Nenhum deck pronto" if missing else "Deck Aleatório",
			"",
			UITheme.GOLD_LIGHT,
			"Crie um deck legal neste formato para jogar." if missing else "A IA joga com um dos outros decks, sorteado na hora de começar.",
			"",
			size.y * 0.5,
		)
		return p
	var d := DeckDB.get_deck(id)
	var ld := _deck_portrait_data(d)
	var col := Color(String(CardDB.essence(CardDB.leader_essences(ld)[0]).get("color", "#8a8f98")))
	p.add_theme_stylebox_override("panel", UITheme.box(bg, 16, Color(col, 0.85), 3, 20))
	var art_h := size.y * 0.5
	var art := TextureRect.new()
	var art_file := String(ld.get("art", ""))
	var art_window := Vector2(size.x - 8, art_h)
	var art_focus := float(ld.get("art_focus", 0.06))
	if CardView.has_full_art(art_file):
		art.texture = host.crop_portrait_to_top(CardView.texture(art_file), art_window, art_focus)
	else:
		art.texture = host.crop_portrait_to_top(CardView.thumbnail(art_file), art_window, art_focus)
		host.get_tree().create_timer(SHOWCASE_FULL_ART_DELAY).timeout.connect(
			func() -> void:
				if is_instance_valid(art) and art.is_inside_tree():
					art.texture = host.crop_portrait_to_top(CardView.texture(art_file), art_window, art_focus),
		)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.position = Vector2(4, 4)
	art.size = Vector2(size.x - 8, art_h)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(art)
	p.add_child(_art_fade(bg, Vector2(4, 4 + art_h * 0.45), Vector2(size.x - 8, art_h * 0.55 + 1)))
	if d.get("format", "") == "ucla35":
		_showcase_text(p, size, who, String(d["name"]), CardDB.leader_essence_names(ld), col,
			String(d.get("description", "")), "%d cartas" % d.get("draw_cards", []).size() if id.begins_with("ucla35:formation:") else "%d cartas distintas" % DeckDB.card_count(id), art_h - 30.0)
		p.add_child(_decklist_button(id, size))
		return p
	var leader_line := "%d de Vida do Jogador · %s" % [DeckDB.commander_starting_hp(d.get("format", "")), CardDB.leader_essence_names(ld)] if DeckDB.is_commander_format(d.get("format", "")) \
		else "%s · %d de vida · %s" % [ld["name"], CardDB.leader_starting_hp(ld), CardDB.leader_essence_names(ld)]
	var incarnation_id := DeckDB.resolved_incarnation_id(String(d["leader"]), String(d.get("incarnation_id", "")))
	var footer := "%d cartas · %s: %s" % [DeckDB.card_count(id),
		"Comandante" if DeckDB.is_commander_format(d.get("format", "")) else "Encarnação", CardDB.card(incarnation_id)["name"]]
	_showcase_text(p, size, who, String(d["name"]), leader_line, col, String(d.get("description", "")), footer, art_h - 30.0)
	p.add_child(_decklist_button(id, size))
	return p


## A small "list" pill in the showcase's top right corner: opens the deck's card list (DecklistView).
func _decklist_button(id: String, showcase_size: Vector2) -> Button:
	var button_size := Vector2(176.0, 64.0)
	var button := Button.new()
	button.custom_minimum_size = button_size
	button.size = button_size
	button.position = Vector2(showcase_size.x - button_size.x - 18.0, 18.0)
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = "Ver a lista de cartas do deck."
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(40.0, button_size.y / 2.0)
	icon.draw.connect(
		func():
			# the universal "list" icon: three lines, each with a bullet in front
			for line_y in [-14.0, 0.0, 14.0]:
				icon.draw_circle(Vector2(-18.0, line_y), 3.5, UITheme.GOLD_LIGHT)
				icon.draw_line(Vector2(-8.0, line_y), Vector2(20.0, line_y), UITheme.GOLD_LIGHT, 3.5),
	)
	button.add_child(icon)
	var caption: Label = host.make_label("LISTA", 26, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "bold")
	caption.position = Vector2(80.0, 0.0)
	caption.size = Vector2(button_size.x - 88.0, button_size.y)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(caption)
	button.pressed.connect(Sfx.play.bind("ui_click"))
	button.pressed.connect(
		func():
			_open_decklist(id),
	)
	return button

# ---------------------------------------------------------------- deck list


## Opens the deck list window. A tap on one of its cards shows the match's own card overlay on top of it.
func _open_decklist(deck_id: String) -> void:
	close_decklist()
	host.decklist_view = DecklistView.new().open(deck_id, Vector2(host.stage_w, host.STAGE_H))
	host.decklist_view.closed.connect(close_decklist)
	host.decklist_view.card_chosen.connect(_show_decklist_card.bind(DeckDB.is_commander_format(DeckDB.get_deck(deck_id).get("format", ""))))
	host.add_child(host.decklist_view)


func close_decklist() -> void:
	if host.decklist_view == null:
		return
	var old_view: DecklistView = host.decklist_view
	host.decklist_view = null
	if old_view.get_parent() != null:
		old_view.get_parent().remove_child(old_view)
	old_view.queue_free()


func open_profile() -> void:
	close_profile()
	profile_view = ProfileView.new().open(Vector2(host.stage_w, host.STAGE_H))
	profile_view.closed.connect(close_profile)
	profile_view.card_chosen.connect(_show_decklist_card)
	host.add_child(profile_view)


func close_profile() -> void:
	if profile_view == null:
		return
	var old_view := profile_view
	profile_view = null
	if old_view.get_parent() != null:
		old_view.get_parent().remove_child(old_view)
	old_view.queue_free()


## The overlay needs a CardView to read from; a plain printed card (no match state) is enough here.
func _show_decklist_card(card_id: String, commander_rules := false) -> void:
	if host.ucla35_frontend:
		host._ucla35_inspect_catalog_card(card_id)
		return
	var printed_card := CardView.new().setup(card_id, { }, 1.0)
	printed_card.commander_rules = commander_rules
	host.table_overlays.show_overlay(printed_card)
	printed_card.free()


## The showcase's text block, from `top` down: a small "SEU DECK" tag, the deck name, the Leader line,
## the full description (wrapped, and smaller only if it would not fit) and a footer.
func _showcase_text(
	p: Control,
	size: Vector2,
	who: String,
	deck_name: String,
	leader_line: String,
	col: Color,
	description: String,
	footer: String,
	top: float,
) -> void:
	var tag: Label = host.make_label(who, 15, Color(UITheme.GOLD, 0.9), HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 3)
	tag.position = Vector2(20, top - 26.0)
	tag.size = Vector2(size.x - 40, 22)
	p.add_child(tag)
	var nm: Label = host.make_label(deck_name, 40, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 8)
	nm.position = Vector2(20, top - 6.0)
	nm.size = Vector2(size.x - 40, 52)
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	p.add_child(nm)
	var y := top + 50.0
	if leader_line != "":
		var lead: Label = host.make_label(leader_line, 19, col.lightened(0.35), HORIZONTAL_ALIGNMENT_CENTER, "bold", 3)
		lead.position = Vector2(20, y)
		lead.size = Vector2(size.x - 40, 26)
		lead.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		p.add_child(lead)
		y += 32.0
	p.add_child(ornament(Vector2(size.x / 2.0, y + 8.0), 140))
	y += 26.0
	var footer_h := 40.0 if footer != "" else 0.0
	var room := size.y - y - footer_h - 16.0
	var blurb: Label = host.make_label(description, 23, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "body", 3)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.position = Vector2(32, y)
	blurb.size = Vector2(size.x - 64, room)
	# a very long description steps the font down until it fits, instead of being cut off
	for font_size in [23, 21, 19, 17]:
		blurb.add_theme_font_size_override("font_size", font_size)
		if blurb.get_line_count() * blurb.get_line_height() <= room:
			break
	p.add_child(blurb)
	if footer != "":
		var foot: Label = host.make_label(footer, 17, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold", 3)
		foot.position = Vector2(20, size.y - footer_h)
		foot.size = Vector2(size.x - 40, 24)
		foot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		p.add_child(foot)


## A gradient that melts the bottom of a portrait into the panel color.
func _art_fade(bg: Color, pos: Vector2, size: Vector2) -> TextureRect:
	var fade := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(bg, 0.0), Color(bg, 1.0)])
	fade.gradient = grad
	fade.fill_from = Vector2(0, 0)
	fade.fill_to = Vector2(0, 1)
	var veil := TextureRect.new()
	veil.texture = fade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.position = pos
	veil.size = size
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return veil


## One deck in the hub gallery: Leader art, deck name and domain seals. Always the same size (the full
## description lives in the showcase). `id` "" is the AI's "random deck" tile.
func deck_tile(id: String, size: Vector2, selected: bool) -> Control:
	var p := Panel.new()
	p.size = size
	p.pivot_offset = size / 2.0
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var art_h := size.y * 0.6
	var deck_name := "Aleatório"
	var leader_name := "sorteado ao jogar"
	if id == "":
		var mark: Label = host.make_label("?", 96, Color(UITheme.GOLD_LIGHT, 0.55), HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 6)
		mark.position = Vector2(0, art_h * 0.12)
		mark.size = Vector2(size.x, art_h)
		p.add_child(mark)
	else:
		var d := DeckDB.get_deck(id)
		var ld := _deck_portrait_data(d)
		deck_name = String(d["name"])
		leader_name = String(ld["name"])
		var art := TextureRect.new()
		art.texture = host.crop_portrait_to_top(
			CardView.thumbnail(String(ld.get("art", ""))),
			Vector2(size.x - 8, art_h),
			float(ld.get("art_focus", 0.06)),
		)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.position = Vector2(4, 4)
		art.size = Vector2(size.x - 8, art_h)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(art)
		p.add_child(_art_fade(DECK_TILE_BACKGROUND, Vector2(4, 4 + art_h * 0.5), Vector2(size.x - 8, art_h * 0.5 + 1)))
	# the name gets the zone between the art and domain seals, and never grows past it: it shrinks
	# step by step until it fits in two lines, and only a name too long even for the smallest step is cut with "…"
	var nm: Label = host.make_label(
		deck_name,
		DECK_TILE_NAME_FONT_SIZES[0],
		UITheme.GOLD_LIGHT,
		HORIZONTAL_ALIGNMENT_CENTER,
		"title_bold",
		5,
	)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	nm.position = Vector2(8, art_h - 14.0)
	nm.size = Vector2(size.x - 16, size.y - 34.0 - nm.position.y)
	for font_size in DECK_TILE_NAME_FONT_SIZES:
		nm.add_theme_font_size_override("font_size", font_size)
		if nm.get_line_count() <= 2 and nm.get_line_count() * nm.get_line_height() <= nm.size.y:
			break
	nm.max_lines_visible = 2
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.clip_text = true
	p.tooltip_text = deck_name
	p.add_child(nm)
	if id != "":
		var domain_deck := DeckDB.get_deck(id)
		var incarnation_id := DeckDB.resolved_incarnation_id(
			String(domain_deck["leader"]),
			String(domain_deck.get("incarnation_id", "")),
		)
		var domains: Array = domain_deck["domains"] if host.ucla35_frontend or DeckDB.is_commander_format(domain_deck.get("format", "")) else DeckDB.domains_in(
			String(domain_deck["leader"]), domain_deck.get("cards", {}), incarnation_id, DeckDB.domain_selection_in(domain_deck))
		DeckLeaderTooltipScript.attach(p, leader_name)
		if not host.ucla35_frontend:
			_add_deck_tile_stats(p, nm, id)
		var domain_row := DomainIconRowScript.new().setup(domains, 24.5, 2)
		domain_row.position = Vector2(8, size.y - 31.0)
		domain_row.size = Vector2(size.x - 16, 28)
		p.add_child(domain_row)
	if id != "" and DeckDB.is_deck_banned(id):
		BannedRibbonScript.attach(p)
	_mark_deck_tile(p, id, selected)
	# hover (mouse only): a gentle lift so the gallery feels alive on desktop
	p.mouse_entered.connect(
		func() -> void:
			if not CardView.touched:
				p.create_tween().tween_property(p, "scale", Vector2.ONE * 1.04, 0.12),
	)
	p.mouse_exited.connect(
		func() -> void:
			p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.12),
	)
	return p


## The border color of a deck tile: the Leader's first domain, or gold for the AI's random tile.
func _deck_tile_color(id: String) -> Color:
	if id == "":
		return UITheme.GOLD_LIGHT
	var leader := _deck_portrait_data(DeckDB.get_deck(id))
	return Color(String(CardDB.essence(CardDB.leader_essences(leader)[0]).get("color", "#8a8f98")))


## The gold border and check badge of the chosen deck's tile (or their removal).
func _mark_deck_tile(tile: Control, id: String, selected: bool) -> void:
	var border := UITheme.GOLD if selected else Color(_deck_tile_color(id), 0.55)
	tile.add_theme_stylebox_override(
		"panel",
		UITheme.box(DECK_TILE_BACKGROUND, 12, border, 4 if selected else 2, 12 if selected else 6),
	)
	var badge := tile.get_node_or_null("SelectedBadge")
	if badge != null and not selected:
		tile.remove_child(badge)
		badge.queue_free()
	elif badge == null and selected:
		# drawn with shapes: the "✔" character is missing from the web font and showed as a broken square on phones
		var check := HubGlyphIconScript.make(HubGlyphIconScript.Kind.CHECK, 18.0, UITheme.GOLD_LIGHT)
		var new_badge := PanelContainer.new()
		new_badge.name = "SelectedBadge"
		new_badge.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.GOLD.darkened(0.6), 0.95), 15, UITheme.GOLD, 2))
		new_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		new_badge.custom_minimum_size = Vector2(32, 32)
		new_badge.add_child(check)
		new_badge.position = Vector2(tile.size.x - 42, 10)
		tile.add_child(new_badge)


## Alternate the name with this account's online record without moving the domain seals.
func _add_deck_tile_stats(tile: Control, name_label: Label, deck_id: String) -> void:
	var stats_box := Control.new()
	stats_box.name = "DeckStats"
	stats_box.position = name_label.position
	stats_box.size = name_label.size
	stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.modulate.a = 0.0
	tile.add_child(stats_box)
	var status := String(SupabaseAuth.state.get("stats_status", "guest"))
	if not SupabaseAuth.is_signed_in():
		status = "guest"
	if status != "ready":
		var message := "ENTRE NA CONTA" if status == "guest" else ("CARREGANDO…" if status == "loading" else "INDISPONÍVEL")
		var hint: Label = host.make_label(message, 16, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold")
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.size = stats_box.size
		stats_box.add_child(hint)
	else:
		var record := { }
		for row in SupabaseAuth.state.get("deck_stats", []):
			if row is Dictionary and String(row.get("deck_key", "")) == deck_id:
				record = row
				break
		var games := int(record.get("games", 0))
		var wins := int(record.get("wins", 0))
		var losses := int(record.get("losses", 0))
		var draws := int(record.get("draws", 0))
		tile.tooltip_text = "%s\n%d partidas · %d vitórias · %d derrotas · %d empate%s" % [
			tile.tooltip_text,
			games,
			wins,
			losses,
			draws,
			"" if draws == 1 else "s",
		]
		var parts := [
			{ "name": "Games", "text": "%d J" % games, "color": UITheme.TEXT },
			{ "name": "Separator1", "text": "·", "color": UITheme.TEXT },
			{ "name": "Wins", "text": "%d V" % wins, "color": Color("#58c77d") },
			{ "name": "Separator2", "text": "·", "color": UITheme.TEXT },
			{ "name": "Losses", "text": "%d D" % losses, "color": Color("#dc5b5b") },
		]
		var totals_size := 17
		var font := UITheme.font("bold")
		while totals_size > 7:
			var total_width := 16.0
			for part in parts:
				total_width += font.get_string_size(part.text, HORIZONTAL_ALIGNMENT_LEFT, -1, totals_size).x
			if total_width <= stats_box.size.x:
				break
			totals_size -= 1
		var totals := HBoxContainer.new()
		totals.name = "Totals"
		totals.alignment = BoxContainer.ALIGNMENT_CENTER
		totals.add_theme_constant_override("separation", 4)
		totals.size = Vector2(stats_box.size.x, 24)
		totals.mouse_filter = Control.MOUSE_FILTER_IGNORE
		totals.clip_contents = true
		stats_box.add_child(totals)
		for part in parts:
			var label: Label = host.make_label(part.text, totals_size, part.color, HORIZONTAL_ALIGNMENT_CENTER, "bold")
			label.name = part.name
			totals.add_child(label)
		var rate_text := "%d%% VITÓRIAS" % roundi(100.0 * wins / games) if games > 0 else "SEM PARTIDAS"
		if draws > 0:
			rate_text += " · %d E" % draws
		var rate_size := 16
		while rate_size > 7 and font.get_string_size(rate_text, HORIZONTAL_ALIGNMENT_LEFT, -1, rate_size).x > stats_box.size.x:
			rate_size -= 1
		var rate: Label = host.make_label(rate_text, rate_size, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "bold")
		rate.name = "WinRate"
		rate.position = Vector2(0, 24)
		rate.size = Vector2(stats_box.size.x, 22)
		rate.clip_text = true
		stats_box.add_child(rate)
		var bar := ColorRect.new()
		bar.name = "ResultsBar"
		bar.position = Vector2(4, stats_box.size.y - 10)
		bar.size = Vector2(stats_box.size.x - 8, 7)
		bar.color = Color("#35343b")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stats_box.add_child(bar)
		var win_width := bar.size.x * float(wins) / games if games > 0 else 0.0
		var loss_width := bar.size.x * float(losses) / games if games > 0 else 0.0
		for segment in [
			{ "name": "Wins", "x": 0.0, "width": win_width, "color": Color("#58c77d") },
			{ "name": "Losses", "x": win_width, "width": loss_width, "color": Color("#dc5b5b") },
		]:
			var rect := ColorRect.new()
			rect.name = segment.name
			rect.position.x = segment.x
			rect.size = Vector2(segment.width, bar.size.y)
			rect.color = segment.color
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.add_child(rect)
	tile.tree_entered.connect(
		func() -> void:
			var tween := tile.create_tween().set_loops()
			tween.tween_interval(3.5)
			tween.tween_property(name_label, "modulate:a", 0.0, 0.45)
			tween.parallel().tween_property(stats_box, "modulate:a", 1.0, 0.45)
			tween.tween_interval(3.5)
			tween.tween_property(name_label, "modulate:a", 1.0, 0.45)
			tween.parallel().tween_property(stats_box, "modulate:a", 0.0, 0.45),
	)


## A full-width button gives each gallery level a clear, independently collapsible header.
func _add_hub_section_title(
	content: Control,
	title_text: String,
	pos: Vector2,
	width: float,
	key: String,
	node_name: String,
	collapsed: bool,
	macro: bool,
	scroll: ScrollContainer,
	ai: bool,
	msg: String,
	choosing_ai_deck: bool,
) -> void:
	var button := Button.new()
	button.name = ("HubMacro_" if macro else "HubSubsection_") + node_name
	button.text = title_text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.position = pos
	button.size = Vector2(width, HUB_SECTION_TITLE_H if macro else HUB_SUBSECTION_TITLE_H)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UITheme.font("title_bold" if macro else "bold"))
	button.add_theme_font_size_override("font_size", 22 if macro else 18)
	var accent := UITheme.UCLA35_BUTTON_ICE if host.ucla35_frontend else UITheme.GOLD_LIGHT
	var rim := Color("#668bb3") if host.ucla35_frontend else UITheme.GOLD
	var fill := Color("#17273e") if host.ucla35_frontend else (Color("#171a27") if macro else Color("#1a222f"))
	button.add_theme_color_override("font_color", accent if macro else UITheme.TEXT)
	button.add_theme_color_override("font_hover_color", accent)
	var normal := UITheme.box(fill, 6, Color(rim, 0.55 if macro else 0.3), 1)
	normal.set_border_width_all(0)
	if macro:
		normal.border_width_bottom = 2
	else:
		normal.border_width_left = 3
	normal.set_content_margin_all(10)
	# room on the left for the arrow icon (drawn with shapes: the "▸" and "▾" characters are missing
	# from the web font and showed as broken squares on phones)
	var arrow_size := 16.0 if macro else 14.0
	normal.content_margin_left = 10.0 + arrow_size + 10.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#25405c") if host.ucla35_frontend else Color("#292538" if macro else "#252f3d")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.pressed.connect(Sfx.play.bind("ui_click"))
	button.pressed.connect(_toggle_hub_section.bind(key, scroll, ai, msg, choosing_ai_deck))
	var arrow_kind = HubGlyphIconScript.Kind.ARROW_RIGHT if collapsed else HubGlyphIconScript.Kind.ARROW_DOWN
	var arrow := HubGlyphIconScript.make(arrow_kind, arrow_size, accent if macro else UITheme.TEXT)
	arrow.position = Vector2(10.0, (button.size.y - arrow_size) * 0.5)
	button.add_child(arrow)
	content.add_child(button)


## Join screen: 4-letter room code keypad, entering with the deck picked in the hub.
func _show_join(msg := "") -> void:
	host.reset_animation_state()
	host.clear_table()
	host.table.visible = false
	host.set_background_tints(Color("#3f7bd9"), Color("#e0572b"), 1.6)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.position = Vector2(host.stage_w / 2.0 - 300, 90)
	box.custom_minimum_size = Vector2(600, 0)
	host.layer.add_child(box)
	box.add_child(host.make_label("ENTRAR NA SALA", 48, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 8))
	box.add_child(
		host.make_label(
			msg if msg != "" else "Deck: %s" % DeckDB.get_deck(sel_deck)["name"],
			22,
			UITheme.TEXT,
			HORIZONTAL_ALIGNMENT_CENTER,
			"bold",
		)
	)
	var slots: Label = host.make_label(_code_text(), 64, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 6)
	host.join_slots = slots
	box.add_child(slots)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for ch in ROOM_CODE_LETTERS:
		var kb: Button = host.make_button(ch, _type_room_code_letter.bind(ch))
		kb.custom_minimum_size = Vector2(68, 60)
		kb.add_theme_font_size_override("font_size", 26)
		grid.add_child(kb)
	var back: Button = host.make_button("⌫", _erase_room_code_letter)
	back.custom_minimum_size = Vector2(68, 60)
	back.add_theme_font_size_override("font_size", 26)
	grid.add_child(back)
	var go: Button = host.make_button("ENTRAR NA SALA", _join_typed_room, true)
	go.custom_minimum_size = Vector2(600, 64)
	box.add_child(go)
	var bk: Button = host.make_button(
		"Voltar",
		func() -> void:
			show_online(),
	)
	bk.custom_minimum_size = Vector2(600, 52)
	box.add_child(bk)


## Android: where the home PC that hosts the matches is (its Wi-Fi IP and the serve_web port).
func _show_server_address() -> void:
	host.reset_animation_state()
	host.clear_table()
	host.table.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.position = Vector2(host.stage_w / 2.0 - 300, 120)
	box.custom_minimum_size = Vector2(600, 0)
	host.layer.add_child(box)
	box.add_child(host.make_label("SERVIDOR", 48, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 8))
	box.add_child(
		host.make_label(
			"IP do PC que roda o atualizar_e_servir, com a porta",
			22,
			UITheme.TEXT,
			HORIZONTAL_ALIGNMENT_CENTER,
			"bold",
		)
	)
	var address_edit := LineEdit.new()
	address_edit.text = NetClient.server_address(host.ucla35_frontend)
	address_edit.placeholder_text = NetClient.default_address(host.ucla35_frontend)
	address_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	address_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	address_edit.add_theme_font_size_override("font_size", 34)
	address_edit.custom_minimum_size = Vector2(600, 72)
	box.add_child(address_edit)
	var save: Button = host.make_button(
		"SALVAR",
		func() -> void:
			var address := address_edit.text.strip_edges()
			NetClient.save_server_address(address if address != "" else NetClient.default_address(host.ucla35_frontend), host.ucla35_frontend)
			if host.net != null:
				host.net.disconnect_server()
			show_online("Servidor: %s" % NetClient.server_address(host.ucla35_frontend)),
		true,
	)
	save.custom_minimum_size = Vector2(600, 64)
	box.add_child(save)
	box.add_child(_app_option_switch("Fotos das cartas", "card_photos", _set_card_photos))
	box.add_child(_app_option_switch("Medidor de engasgos", "hitch_meter", host.set_hitch_meter))
	var back: Button = host.make_button("Voltar", func() -> void: show_online())
	back.custom_minimum_size = Vector2(600, 52)
	box.add_child(back)


## A button that turns an app option on and off, saved for the next time the app opens.
func _app_option_switch(title: String, option_name: String, apply: Callable) -> Button:
	var button: Button = host.make_button("", func() -> void: pass)
	var show_state := func() -> void:
		var turned_on := bool(GraphicsQuality.app_option(option_name, false))
		button.text = "%s: %s" % [title, "LIGADO" if turned_on else "DESLIGADO"]
	show_state.call()
	button.pressed.connect(
		func() -> void:
			var turned_on := not bool(GraphicsQuality.app_option(option_name, false))
			GraphicsQuality.save_app_option(option_name, turned_on)
			apply.call(turned_on)
			show_state.call()
	)
	button.custom_minimum_size = Vector2(600, 56)
	return button


func _set_card_photos(turned_on: bool) -> void:
	GraphicsQuality.bake_card_faces = turned_on


func _code_text() -> String:
	return code_entry + "_".repeat(4 - code_entry.length())


## Letters a room code can use (no I, L or O: they look like 1 and 0).
const ROOM_CODE_LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ"


func _type_room_code_letter(letter: String) -> void:
	if code_entry.length() < 4:
		code_entry += letter
		host.join_slots.text = _code_text()


func _erase_room_code_letter() -> void:
	code_entry = code_entry.substr(0, code_entry.length() - 1)
	host.join_slots.text = _code_text()


func _join_typed_room() -> void:
	if code_entry.length() == 4:
		host.online = true
		host.net.join(code_entry, sel_deck, hub_format)
		show_wait("Entrando na sala…")


## The physical keyboard types into the join screen like its on-screen keypad does.
## Returns true when the key was used.
func join_screen_key(key: InputEventKey) -> bool:
	if host.join_slots == null:
		return false
	if key.keycode == KEY_BACKSPACE:
		_erase_room_code_letter()
		return true
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_join_typed_room()
		return true
	var letter := char(key.unicode).to_upper()
	if key.unicode != 0 and ROOM_CODE_LETTERS.contains(letter):
		_type_room_code_letter(letter)
		return true
	return false


## Space / Enter during a game press the main action button on screen (PASSAR, RESOLVER, ENCERRAR
## TURNO, IR PARA O COMBATE...), the same as clicking it. Choices that need a deliberate answer
## (mulligan, enter tapped, discard...) are left to the mouse.
func press_main_action_with_keyboard() -> bool:
	if host.g == null or host.g.phase not in ["main", "combat"] or host.overlay or host.grave_view or host.concede_view:
		return false
	for action_button: Button in host.get_tree().get_nodes_in_group("action_buttons"):
		if (
				action_button.theme_type_variation == "PrimaryButton" and not action_button.disabled \
					and action_button.is_visible_in_tree()
			and not action_button.is_queued_for_deletion()
		):
			action_button.pressed.emit()
			return true
	return false


func _first_choice_text() -> String:
	return "COMEÇA: %s" % FIRST_CHOICE_LABELS[first_choice]


func _vs_ai_first_player() -> int:
	match first_choice:
		"me":
			return 0
		"ai":
			return 1
		_:
			return randi_range(0, 1)


## Opens every art the two decks can show behind a "Preparando a partida" screen, then starts the match,
## so the mulligan and the first hand never stall to open an art.
func _start_match_after_loading(ai: bool, deck_a: String, deck_b: String, first_player := 0, series := false) -> void:
	if DeckDB.is_deck_banned(deck_a) or DeckDB.is_deck_banned(deck_b):
		host.show_toast("Este deck contém uma escolha BANIDA e não pode ser jogado.")
		return
	host.reset_animation_state()
	host.clear_table()
	host.table.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	box.position = Vector2(host.stage_w / 2.0 - 300, 420)
	box.custom_minimum_size = Vector2(600, 0)
	host.layer.add_child(box)
	box.add_child(host.make_label("Preparando a partida…", 28, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(600, 12)
	bar.add_theme_stylebox_override("background", UITheme.box(Color(1, 1, 1, 0.08), 6))
	bar.add_theme_stylebox_override("fill", UITheme.box(UITheme.GOLD_LIGHT, 6))
	box.add_child(bar)
	var art_files: Array = host.deck_art_files([deck_a, deck_b])
	bar.max_value = maxi(1, art_files.size())
	await host.get_tree().process_frame # the screen shows before the first art opens
	var start_ms := Time.get_ticks_msec()
	for index in art_files.size():
		CardView.thumbnail(String(art_files[index]))
		if Time.get_ticks_msec() - start_ms >= MATCH_LOADING_BUDGET_MS:
			bar.value = index + 1
			await host.get_tree().process_frame
			if not is_instance_valid(bar) or not bar.is_inside_tree():
				return # another screen took over while loading
			start_ms = Time.get_ticks_msec()
	host.start_match(ai, deck_a, deck_b, first_player, series)


func show_series_invite(code: String, invite_id: String) -> void:
	host.reset_animation_state()
	host.clear_table()
	host.table.visible = false
	var popup: PanelContainer = host.make_veil(0.56)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 470
	column.add_theme_constant_override("separation", 16)
	popup.add_child(column)
	column.add_child(host.make_label("SALA %s" % code, 19, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	column.add_child(host.make_label("MELHOR DE 3", 42, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	column.add_child(host.make_label("Duas vitórias decidem o confronto.", 21, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var enter: Button = host.make_button("ENTRAR NA SÉRIE", func():
		host.net.join(code, sel_deck, hub_format, invite_id)
		show_wait("Entrando na série…"), true)
	var back: Button = host.make_button("Voltar", func():
		host.net.disconnect_server()
		host.online = false
		_show_join())
	for button: Button in [enter, back]:
		button.custom_minimum_size.y = 54
		column.add_child(button)
	host.center_in_screen.call_deferred(popup)


func show_wait(text: String, show_code := "") -> void:
	host.reset_animation_state()
	host.clear_table()
	host.table.visible = false
	host.set_background_tints(Color("#3f7bd9"), Color("#e0572b"), 1.6)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	box.position = Vector2(host.stage_w / 2.0 - 300, 260)
	box.custom_minimum_size = Vector2(600, 0)
	host.layer.add_child(box)
	if show_code != "":
		box.add_child(host.make_label("CÓDIGO DA SALA", 26, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
		box.add_child(host.make_label(show_code, 120, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 12))
	box.add_child(host.make_label(text, 28, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	var c: Button = host.make_button(
		"Cancelar",
		func():
			if host.ucla35_frontend and host.net.up and not host.net.code.is_empty():
				host.net.send({"t":"leave35"})
			host.net.forget()
			if host.net != null:
				host.net.disconnect_server()
			host.online = false
			show_menu(),
	)
	c.custom_minimum_size = Vector2(600, 56)
	box.add_child(c)
