extends Control

signal discard_choice_completed

const AimArrowScript := preload("res://scripts/ui/aim_arrow.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const ManaOrb := preload("res://scripts/ui/mana_orb.gd")
const Rules := preload("res://scripts/game/game_rules.gd")
const CardOverlay := preload("res://scripts/ui/card_overlay.gd")
const DecklistView := preload("res://scripts/ui/decklist_view.gd")
const DrawFlight := preload("res://scripts/ui/draw_flight.gd")
const CardView := preload("res://scripts/game/field_card_view.gd")
const PowerDamageBadge := preload("res://scripts/game/power_damage_badge.gd")
const CombatReadinessBadge := preload("res://scripts/game/combat_readiness_badge.gd")
const EngineScript := preload("res://scripts/game/game_engine.gd")
const CardCatalog := preload("res://scripts/game/card_catalog.gd")
const SpellDropZone := preload("res://scripts/game/spell_drop_zone.gd")
const LocationFurniture := preload("res://scripts/game/location_furniture.gd")
const PileView := preload("res://scripts/game/pile_view.gd")
const PlayerHud := preload("res://scripts/game/player_hud.gd")
const ArtFadeShader := preload("res://scripts/ui/shaders/art_fade.gdshader")
const TableShader := preload("res://scripts/ui/shaders/table.gdshader")
const FreshUnitShader := preload("res://scripts/ui/shaders/fresh_unit.gdshader")

const ROOTS_DECK_PATH := "res://data/decks/prebuilt/raizes_do_trovao.json"
const ASHES_DECK_PATH := "res://data/decks/prebuilt/cinzas_e_sangue.json"

var combat_huds: Dictionary = {}
var combat_animating := false
var combat_visual_snapshot: Dictionary = {}

var game_engine: RefCounted
var card_catalog: Dictionary = {}
var deck_catalog: Dictionary = {}
var selected_deck_id := ""
var target_arrow: Control
var deck_views: Dictionary = {}
var pending_draw_uids: Dictionary = {}
var target_hand_views: Dictionary = {}
var pending_target_action_index := -1
var pending_sacrifice_action_index := -1
var status_message := ""
var event_log: Array[String] = []
var processed_event_count := 0
var drop_views: Array = []
var field_furniture_views: Array = []
var active_drag_payload: Dictionary = {}
var active_drag_source: Control = null
var active_drag_source_modulate := Color.WHITE
var active_drag_source_mouse_filter := Control.MOUSE_FILTER_STOP

func _ready() -> void:
	theme = UI.make()
	game_engine = EngineScript.new()
	card_catalog = CardCatalog.load_cards()
	deck_catalog["raizes_do_trovao"] = _load_json(ROOTS_DECK_PATH)
	deck_catalog["cinzas_e_sangue"] = _load_json(ASHES_DECK_PATH)
	_build_menu()

func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Arquivo de jogo não encontrado: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON de jogo inválido: %s" % path)
		return {}
	return parsed

func _clear_screen() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func _add_background(match_table: bool = false) -> void:
	var background := ColorRect.new()
	background.color = Color("#09090d")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if match_table:
		var table_material := ShaderMaterial.new()
		table_material.shader = TableShader
		table_material.set_shader_parameter("marble_floor", true)
		table_material.set_shader_parameter("top_tint", Color("#355b7e"))
		table_material.set_shader_parameter("bottom_tint", Color("#803b2c"))
		table_material.set_shader_parameter("divider_y", 0.48)
		table_material.set_shader_parameter("aspect", get_viewport_rect().size.x / maxf(1.0, get_viewport_rect().size.y))
		table_material.set_shader_parameter("intensity", 0.68)
		background.material = table_material
	add_child(background)

func _build_menu() -> void:
	_clear_screen()
	_add_portrait_background("naira_raiz_do_trovao", "irina_lancachamas", 0.72)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, 52)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 36)
	add_child(margin)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	content.add_child(_label("UCLA", 112, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	content.add_child(_label("ULTIMATE CLASH OF LEGENDS OF ATECRA", 24, Color(UI.GOLD, 0.92), HORIZONTAL_ALIGNMENT_CENTER, "title"))
	content.add_child(_ornament())
	var tagline := _label("DOIS LOCAIS · CONFRONTOS SIMULTÂNEOS · UMA VIDA COMPARTILHADA", 15, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	content.add_child(tagline)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 36
	content.add_child(spacer)
	var play := _button("JOGAR", true)
	play.custom_minimum_size = Vector2(390, 62)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(_build_deck_hub)
	content.add_child(play)
	var fullscreen := _button("TELA CHEIA", false)
	fullscreen.custom_minimum_size = Vector2(270, 46)
	fullscreen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fullscreen.pressed.connect(_toggle_fullscreen)
	content.add_child(fullscreen)
	var footer := _label("30 DE VIDA · 25 CARTAS · 2 PREBUILTS", 13, Color(UI.TEXT_DIM, 0.84), HORIZONTAL_ALIGNMENT_CENTER, "bold")
	content.add_child(footer)

func _add_portrait_background(left_card_id: String, right_card_id: String, darkness: float) -> void:
	_add_background()
	for entry in [[left_card_id, false], [right_card_id, true]]:
		var card_id := String(entry[0])
		var definition: Dictionary = card_catalog.get(card_id, {})
		var art_path := String(definition.get("art", ""))
		if art_path.is_empty() or not ResourceLoader.exists(art_path):
			continue
		var image := TextureRect.new()
		image.texture = load(art_path)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.anchor_top = 0
		image.anchor_bottom = 1
		image.anchor_left = 0 if not bool(entry[1]) else 0.5
		image.anchor_right = 0.54 if not bool(entry[1]) else 1
		image.flip_h = bool(entry[1])
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fade_material := ShaderMaterial.new()
		fade_material.shader = ArtFadeShader
		fade_material.set_shader_parameter("fade_from_right", 0.0 if bool(entry[1]) else 1.0)
		fade_material.set_shader_parameter("strength", 0.82)
		image.material = fade_material
		add_child(image)
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.027, 0.045, darkness)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _build_deck_hub() -> void:
	_clear_screen()
	if selected_deck_id.is_empty():
		selected_deck_id = "raizes_do_trovao"
	_add_portrait_background("naira_raiz_do_trovao", "irina_lancachamas", 0.87)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, 42)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 24)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)
	var top := HBoxContainer.new()
	var back := _button("‹  INÍCIO", false)
	back.custom_minimum_size = Vector2(180, 46)
	back.pressed.connect(_build_menu)
	top.add_child(back)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(_label("CONTRA A IA", 42, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	heading.add_child(_ornament())
	heading.add_child(_label("Escolha o seu deck", 20, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	top.add_child(heading)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 180
	top.add_child(spacer)
	page.add_child(top)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 32)
	page.add_child(body)
	body.add_child(_deck_showcase(selected_deck_id))
	var gallery := VBoxContainer.new()
	gallery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gallery.add_theme_constant_override("separation", 14)
	gallery.add_child(_label("DECKS PRÉ-PRONTOS", 20, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, "heavy"))
	for deck_id in ["raizes_do_trovao", "cinzas_e_sangue"]:
		gallery.add_child(_build_deck_tile(deck_id, deck_id == selected_deck_id))
	body.add_child(gallery)
	var start := _button("JOGAR COM ESTE DECK", true)
	start.custom_minimum_size = Vector2(350, 58)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(_start_game.bind(selected_deck_id))
	page.add_child(start)

func _deck_showcase(deck_id: String) -> Control:
	var deck: Dictionary = deck_catalog.get(deck_id, {})
	var cover_id := "naira_raiz_do_trovao" if deck_id == "raizes_do_trovao" else "irina_lancachamas"
	var cover: Dictionary = card_catalog.get(cover_id, {})
	var accent := Color("#4a9a3c") if deck_id == "raizes_do_trovao" else Color("#cf4a20")
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 560
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", UI.box(Color("#100e16"), 16, Color(accent, 0.85), 3, 0))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	frame.add_child(content)
	var art_area := Control.new()
	art_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_area.size_flags_stretch_ratio = 1.0
	art_area.clip_contents = true
	content.add_child(art_area)
	var art := TextureRect.new()
	var art_path := String(cover.get("art", ""))
	if ResourceLoader.exists(art_path):
		art.texture = load(art_path)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_area.add_child(art)
	var fade := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.06, 0.055, 0.085, 0), Color(0.06, 0.055, 0.085, 1)])
	fade.gradient = gradient
	fade.fill_from = Vector2(0, 0)
	fade.fill_to = Vector2(0, 1)
	var veil := TextureRect.new()
	veil.texture = fade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.anchor_top = 0.45
	veil.anchor_right = 1
	veil.anchor_bottom = 1
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_area.add_child(veil)
	var list_button := _button("☷  LISTA", false)
	list_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	list_button.offset_left = -194
	list_button.offset_right = -18
	list_button.offset_top = 18
	list_button.offset_bottom = 82
	list_button.tooltip_text = "Ver a lista de cartas do deck."
	list_button.pressed.connect(_open_decklist.bind(deck_id))
	art_area.add_child(list_button)
	var details := VBoxContainer.new()
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.size_flags_stretch_ratio = 1.0
	details.add_theme_constant_override("separation", 10)
	content.add_child(details)
	details.add_child(_label("SEU DECK", 15, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	details.add_child(_label(String(deck.get("name", deck_id)), 40, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	var profile := "NATUREZA · TORMENTA" if deck_id == "raizes_do_trovao" else "FÚRIA · TREVAS"
	details.add_child(_label("%s · %s" % [cover.get("name", ""), profile], 19, accent.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	details.add_child(_ornament())
	var description := _label(String(deck.get("description", "")), 23, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "bold")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(description)
	details.add_child(_label("25 cartas", 17, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	return frame

func _open_decklist(deck_id: String) -> void:
	var view := DecklistView.new()
	view.setup(deck_catalog.get(deck_id, {}), card_catalog)
	view.card_chosen.connect(func(card_id: String):
		var card: Dictionary = card_catalog.get(card_id, {})
		_open_card_overlay(card, int(card.get("cost", 0)), int(card.get("power", 0)), ""))
	add_child(view)

func _build_deck_tile(deck_id: String, selected: bool) -> Control:
	var deck: Dictionary = deck_catalog.get(deck_id, {})
	var cover_card_id := "naira_raiz_do_trovao" if deck_id == "raizes_do_trovao" else "irina_lancachamas"
	var tile := Button.new()
	tile.text = ""
	tile.custom_minimum_size = Vector2(460, 118)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("normal", UI.box(Color("#15131b", 0.94), 8, UI.GOLD if selected else Color(UI.GOLD, 0.34), 2 if selected else 1, 8))
	tile.add_theme_stylebox_override("hover", UI.box(Color("#25202b", 0.98), 8, UI.GOLD_LIGHT, 2, 10))
	tile.add_theme_stylebox_override("pressed", UI.box(Color("#0c0a10", 0.98), 8, UI.GOLD_LIGHT, 2, 2))
	tile.pressed.connect(_select_deck.bind(deck_id))
	var art_path := String(card_catalog.get(cover_card_id, {}).get("art", ""))
	var art := TextureRect.new()
	if ResourceLoader.exists(art_path):
		art.texture = load(art_path)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.anchor_right = 0.32
	art.anchor_bottom = 1
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(art)
	var tint := ColorRect.new()
	tint.color = Color(0.04, 0.035, 0.05, 0.34)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(tint)
	var text := VBoxContainer.new()
	text.anchor_left = 0.34
	text.anchor_right = 0.97
	text.anchor_top = 0.08
	text.anchor_bottom = 0.92
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 4)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(text)
	text.add_child(_label(String(deck.get("name", deck_id)), 21, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "title_bold"))
	var profile := "NATUREZA · TORMENTA" if deck_id == "raizes_do_trovao" else "FÚRIA · TREVAS"
	text.add_child(_label(profile, 14, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, "heavy"))
	text.add_child(_label("25 cartas", 13, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "bold"))
	return tile

func _select_deck(deck_id: String) -> void:
	selected_deck_id = deck_id
	_build_deck_hub()

func _ornament() -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 18
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var left := ColorRect.new()
	left.color = Color(UI.GOLD, 0.58)
	left.custom_minimum_size = Vector2(190, 1)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	row.add_child(_label("◆  ◇  ◆", 13, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, "heavy"))
	var right := ColorRect.new()
	right.color = Color(UI.GOLD, 0.58)
	right.custom_minimum_size = Vector2(190, 1)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	return row

func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _start_game(deck_id: String) -> void:
	if not deck_catalog.has(deck_id) or card_catalog.is_empty():
		status_message = "Não foi possível carregar os dados desta partida."
		return
	selected_deck_id = deck_id
	var opponent_deck_id := "cinzas_e_sangue" if deck_id == "raizes_do_trovao" else "raizes_do_trovao"
	var own_deck := _expand_deck(deck_catalog[deck_id])
	var ai_deck := _expand_deck(deck_catalog[opponent_deck_id])
	var result: Dictionary = game_engine.new_game(own_deck, ai_deck, card_catalog)
	if not bool(result.get("ok", false)):
		push_error("Deck inválido: %s" % " ".join(result.get("errors", [])))
		return
	pending_target_action_index = -1
	pending_sacrifice_action_index = -1
	status_message = "Escolha uma carta da sua mão. Planeje em segredo; confirme quando terminar."
	event_log.clear()
	processed_event_count = 0
	_mark_pending_draws(0)
	_append_new_events()
	_render_game()
	await _animate_draw_events(0, "all")

func _expand_deck(deck: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var card_counts: Dictionary = deck.get("cards", {})
	for card_id_value in card_counts.keys():
		var card_id := String(card_id_value)
		for _copy_index in range(int(card_counts[card_id_value])):
			result.append(card_id)
	return result

func _render_game() -> void:
	target_hand_views.clear()
	_clear_screen()
	drop_views.clear()
	field_furniture_views.clear()
	_add_background(true)
	var snapshot: Dictionary = combat_visual_snapshot if not combat_visual_snapshot.is_empty() else game_engine.get_snapshot(0)
	if snapshot.is_empty():
		_build_menu()
		return
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, 16)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 12)
	add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	margin.add_child(content)
	var players: Array = snapshot.get("players", [])
	content.add_child(_build_player_row(1, players[1]))
	var turn_info := HBoxContainer.new()
	turn_info.alignment = BoxContainer.ALIGNMENT_CENTER
	turn_info.add_child(_label("TURNO %d" % int(snapshot.get("turn", 1)), 16, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	turn_info.add_child(_label("  ·  INICIATIVA: %s  ·  REVELAÇÃO SIMULTÂNEA" % ("VOCÊ" if int(snapshot.get("initiative", 0)) == 0 else "IA"), 11, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "heavy"))
	content.add_child(turn_info)
	var board := HBoxContainer.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.add_theme_constant_override("separation", 12)
	content.add_child(board)
	board.add_child(_build_location(snapshot, 0))
	board.add_child(_build_location(snapshot, 1))
	board.add_child(_build_action_stack(players[0]))
	content.add_child(_build_player_row(0, players[0]))
	content.add_child(_build_hand(snapshot))
	content.add_child(_build_planning_controls(snapshot))
	content.add_child(_build_event_log())

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var drag_data: Variant = get_viewport().gui_get_drag_data()
		if typeof(drag_data) == TYPE_DICTIONARY and String(drag_data.get("source", "")) == "hand_card":
			active_drag_payload = drag_data.duplicate(true)
			var source_uid := int(active_drag_payload.get("uid", -1))
			if target_hand_views.has(source_uid) and is_instance_valid(target_hand_views[source_uid]):
				active_drag_source = target_hand_views[source_uid]
				active_drag_source_modulate = active_drag_source.modulate
				active_drag_source_mouse_filter = active_drag_source.mouse_filter
				var hidden_modulate := active_drag_source_modulate
				hidden_modulate.a = 0.0
				active_drag_source.modulate = hidden_modulate
				active_drag_source.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var direct_spell := String(active_drag_payload.get("card_type", "")) == "spell" and not bool(active_drag_payload.get("needs_target", false))
			for target in drop_views:
				target.set_drag_glow(active_drag_payload, true)
				# Valid card slots still receive the drop; invalid areas can bubble to the neutral root target.
				target.mouse_filter = Control.MOUSE_FILTER_PASS
			for furniture in field_furniture_views:
				furniture.set_spell_drop_glow(direct_spell)
	elif what == NOTIFICATION_DRAG_END:
		for target in drop_views:
			target.set_drag_glow({}, false)
			target.mouse_filter = Control.MOUSE_FILTER_STOP
		for furniture in field_furniture_views:
			furniture.set_spell_drop_glow(false)
		var dragged_uid := int(active_drag_payload.get("uid", -1))
		var queued_uids: Array = []
		if game_engine != null:
			var players: Array = game_engine.get_snapshot(0).get("players", [])
			if not players.is_empty():
				queued_uids = players[0].get("reserved_card_uids", [])
		if not queued_uids.has(dragged_uid) and is_instance_valid(active_drag_source):
			active_drag_source.modulate = active_drag_source_modulate
			active_drag_source.mouse_filter = active_drag_source_mouse_filter
		active_drag_source = null
		active_drag_payload.clear()

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	# Neutral fallback for card drags: invalid drops do nothing instead of showing a blocked cursor.
	return typeof(data) == TYPE_DICTIONARY and String(data.get("source", "")) == "hand_card"

func _drop_data(_at_position: Vector2, _data: Variant) -> void:
	pass

func _build_player_row(player_index: int, player_state: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 137
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mana_area := Control.new()
	mana_area.custom_minimum_size = Vector2(210, 137)
	var mana_display := _build_mana_orbs(player_state, player_index == 0)
	mana_display.size = mana_display.get_combined_minimum_size()
	mana_display.position = Vector2(10, (137.0 - mana_display.size.y) / 2.0)
	mana_area.add_child(mana_display)
	row.add_child(mana_area)
	var avatar_center := CenterContainer.new()
	avatar_center.custom_minimum_size.y = 137
	avatar_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hud := PlayerHud.new().setup(player_index, int(player_state.get("life", 0)))
	combat_huds[player_index] = hud
	avatar_center.add_child(hud)
	row.add_child(avatar_center)
	var pile_area := CenterContainer.new()
	pile_area.custom_minimum_size = Vector2(236, 137)
	pile_area.add_child(_build_piles(player_index, player_state))
	row.add_child(pile_area)
	return row

func _build_piles(player_index: int, player_state: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var deck := PileView.new()
	deck_views[player_index] = deck
	deck.count = int(player_state.get("deck_count", player_state.get("deck", []).size()))
	deck.tooltip_text = "Deck: %d cartas" % deck.count
	deck.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(deck)
	var discarded: Array = player_state.get("discard", [])
	var grave := PileView.new()
	grave.graveyard = true
	grave.count = discarded.size()
	if not discarded.is_empty():
		var card_id := String(discarded.back().get("card_id", ""))
		var art_path := String(card_catalog.get(card_id, {}).get("art", ""))
		if ResourceLoader.exists(art_path):
			grave.top_art = load(art_path)
	grave.tooltip_text = "Cemitério: %d cartas · clique para consultar" % grave.count
	grave.pressed.connect(_show_graveyard.bind(player_index, discarded.duplicate(true)))
	row.add_child(grave)
	return row

func _build_action_stack(player_state: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 145
	var style := UI.box(Color(0.035, 0.03, 0.05, 0.82), 10, Color(UI.GOLD, 0.3), 1, 5)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	panel.add_child(body)
	body.add_child(_label("PILHA", 16, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	body.add_child(_label("SUAS AÇÕES", 11, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "heavy"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	scroll.add_child(stack)
	var plan: Array = player_state.get("plan", [])
	if plan.is_empty():
		stack.add_child(_label("Vazia", 13, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	for index in range(plan.size()):
		var action: Dictionary = plan[index]
		var definition: Dictionary = card_catalog.get(String(action.get("card_id", "")), {})
		var view := CardView.new()
		view.inspected.connect(_inspect_card.bind(view))
		view.custom_minimum_size = Vector2(102, 138)
		view.set_card(String(definition.get("name", "")), int(definition.get("cost", 0)), int(definition.get("power", 0)), true, String(definition.get("rules_text", "")), false, "", "", false, true, String(definition.get("art", "")), definition)
		stack.add_child(view)
	return panel

func _show_graveyard(player_index: int, discarded: Array) -> void:
	var popup := AcceptDialog.new()
	popup.title = "SEU CEMITÉRIO" if player_index == 0 else "CEMITÉRIO DA IA"
	popup.dialog_text = "Nenhuma carta no cemitério." if discarded.is_empty() else "\n".join(discarded.map(func(card): return String(card_catalog.get(String(card.get("card_id", "")), {}).get("name", card.get("card_id", "")))))
	popup.confirmed.connect(popup.queue_free)
	popup.canceled.connect(popup.queue_free)
	add_child(popup)
	popup.popup_centered(Vector2i(500, 400))

func _available_mana(player_state: Dictionary) -> int:
	return int(player_state.get("mana", 0)) - int(player_state.get("reserved_mana", 0))

func _build_mana_orbs(player_state: Dictionary, show_reserved: bool) -> Control:
	var display := VBoxContainer.new()
	display.add_theme_constant_override("separation", 1)
	display.tooltip_text = "Orbes com borda violeta são temporários e desaparecem ao fim do turno."
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var sources: Array = player_state.get("mana_sources", [])
	var temporary_mana := int(player_state.get("temporary_mana", 0))
	var reserved := int(player_state.get("reserved_mana", 0)) if show_reserved else 0
	var used_reservations := 0
	var full_count := 0
	for source_index in range(mini(sources.size(), 10)):
		var full := bool(sources[source_index])
		if full:
			full_count += 1
		var is_available := full and used_reservations >= reserved
		if full and not is_available:
			used_reservations += 1
		var token := ManaOrb.new()
		token.filled = is_available
		token.tooltip_text = "Orbe cheio" if is_available else ("Mana reservada para as ações planejadas" if full else "Orbe vazio: enche no próximo turno")
		row.add_child(token)
	for _index in range(temporary_mana):
		var token := ManaOrb.new()
		token.temporary = true
		token.filled = used_reservations >= reserved
		if not token.filled:
			used_reservations += 1
		token.tooltip_text = "Orbe temporário cheio: desaparece ao fim do turno" if token.filled else "Orbe temporário reservado para ações planejadas"
		row.add_child(token)
	display.add_child(row)
	var count_text := "%d/%d" % [full_count, sources.size()]
	if temporary_mana > 0:
		count_text += " +%d" % temporary_mana
	var count_label := _label(count_text, 14, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	count_label.tooltip_text = "Fontes cheias / total de fontes; +N indica mana temporária neste turno."
	count_label.custom_minimum_size.x = row.get_combined_minimum_size().x
	display.add_child(count_label)
	return display

func _build_location(snapshot: Dictionary, location: int) -> PanelContainer:
	var location_names := ["LOCAL 1 · ESQUERDA", "LOCAL 2 · DIREITA"]
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var field_style := UI.box(Color.TRANSPARENT, 0)
	field_style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", field_style)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	panel.add_child(body)
	var title_row := HBoxContainer.new()
	var title := _label(location_names[location], 18, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "title_bold")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	title_row.add_child(_label("%s A RESOLVER" % ("1º" if location == 0 else "2º"), 12, UI.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, "heavy"))
	body.add_child(title_row)
	var arena := SpellDropZone.new()
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.custom_minimum_size.y = 354
	var players: Array = snapshot.get("players", [])
	var own_state: Dictionary = players[0]
	arena.configure({
		"enabled": String(snapshot.get("phase", "")) == "planning" and pending_target_action_index < 0 and pending_sacrifice_action_index < 0,
		"available_mana": _available_mana(own_state),
	})
	arena.data_dropped.connect(_on_spell_zone_drop)
	body.add_child(arena)
	var furniture := LocationFurniture.new()
	furniture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_furniture_views.append(furniture)
	arena.add_child(furniture)
	var lanes := VBoxContainer.new()
	lanes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lanes.mouse_filter = Control.MOUSE_FILTER_PASS
	lanes.add_theme_constant_override("separation", 26)
	arena.add_child(lanes)
	lanes.add_child(_build_board_lane(snapshot, 1, location, players[1]))
	lanes.add_child(_build_board_lane(snapshot, 0, location, players[0]))
	return panel

func _build_board_lane(snapshot: Dictionary, player_index: int, location: int, player_state: Dictionary) -> VBoxContainer:
	var accent := Color("#e8484a") if player_index == 0 else Color("#68a9ff")
	var players: Array = snapshot.get("players", [])
	var own_state: Dictionary = players[0]
	var available_mana := _available_mana(own_state)
	var drop_blocked := String(snapshot.get("phase", "")) != "planning" or pending_target_action_index >= 0 or pending_sacrifice_action_index >= 0
	var lane := VBoxContainer.new()
	lane.mouse_filter = Control.MOUSE_FILTER_PASS
	lane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lane.alignment = BoxContainer.ALIGNMENT_CENTER
	lane.add_theme_constant_override("separation", 3)
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.custom_minimum_size.y = 170
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var board: Array = player_state.get("board", [])
	var units: Array = board[location]
	for slot in range(Rules.SLOTS_PER_LOCATION):
		var unit: Variant = units[slot]
		var planned: Dictionary = {}
		if player_index == 0 and unit == null:
			for action in own_state.get("plan", []):
				if String(action.get("card_type", "")) == "creature" and int(action.get("location", -1)) == location and int(action.get("slot", -1)) == slot:
					planned = action
					break
		var view := CardView.new()
		view.inspected.connect(_inspect_card.bind(view))
		view.custom_minimum_size = Vector2(80, 113)
		view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		view.set_meta("unit_uid", int(unit.get("uid", -1)) if unit != null else -1)
		view.activated.connect(_on_field_card_activated.bind(player_index, location, slot))
		view.data_dropped.connect(_on_card_drop)
		var caption_text := "ESPAÇO %d" % (slot + 1)
		if unit == null and not planned.is_empty():
			var planned_definition: Dictionary = card_catalog.get(String(planned.get("card_id", "")), {})
			view.set_card(String(planned_definition.get("name", "")), int(planned.get("cost", planned_definition.get("cost", 0))), int(planned_definition.get("power", 0)), true, String(planned_definition.get("rules_text", "")), false, "", "PLANEJADA", false, true, String(planned_definition.get("art", "")), planned_definition)
			view.modulate = Color(1, 1, 1, 0.7)
		elif unit == null:
			view.set_card("", 0, 0, false, "", false, caption_text, "", true, false)
		else:
			var definition: Dictionary = card_catalog.get(String(unit.get("card_id", "")), {})
			var power_state: Dictionary = game_engine.get_power_breakdown(unit)
			var power := int(power_state["current_power"])
			var card_status := _status_summary(unit.get("statuses", {}))
			if _definition_has_keyword(definition, "salvaguarda"):
				card_status = "SALV" if card_status.is_empty() else card_status + " · SALV"
			if bool(unit.get("statuses", {}).get("magic_shield", false)):
				card_status = "ESCUDO" if card_status.is_empty() else card_status + " · ESCUDO"
			caption_text = String(definition.get("name", unit.get("card_id", "")))
			var is_pending_target := pending_target_action_index >= 0 and player_index == 1
			view.set_card(caption_text, game_engine.get_card_cost(player_index, definition, unit), power, true, String(definition.get("rules_text", "")), is_pending_target, "", card_status, true, true, String(definition.get("art", "")), definition)
			if not game_engine.can_fight_in_current_combat(unit):
				var fresh_material := ShaderMaterial.new()
				fresh_material.shader = FreshUnitShader
				view.material = fresh_material
				view.add_child(CombatReadinessBadge.new())
			var base_power := int(unit.get("base_power", definition.get("power", 0)))
			var damage_marked := int(power_state["damage_marked"])
			var maximum_power := int(power_state["maximum_power"])
			if damage_marked > 0 or maximum_power != base_power or power != maximum_power:
				view.add_child(PowerDamageBadge.new().setup(damage_marked, maximum_power, power))
		var drop_role := "unit_slot" if player_index == 0 else "unit_target"
		view.configure_drop(drop_role, {
			"player": player_index,
			"empty": unit == null and planned.is_empty(),
			"occupied": unit != null,
			"uid": int(unit.get("uid", -1)) if unit != null else -1,
			"location": location,
			"slot": slot,
			"available_mana": available_mana,
			"blocked": drop_blocked,
			"safeguarded": unit != null and player_index == 1 and _definition_has_keyword(card_catalog.get(String(unit.get("card_id", "")), {}), "salvaguarda"),
		})
		drop_views.append(view)
		row.add_child(view)
	row.resized.connect(_layout_board_slots.bind(row))
	_layout_board_slots.call_deferred(row)
	lane.add_child(row)
	return lane

func _build_hand(snapshot: Dictionary) -> Control:
	var panel := Control.new()
	panel.custom_minimum_size.y = 260
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var players: Array = snapshot.get("players", [])
	var own: Dictionary = players[0]
	var reserved_uids: Array = own.get("reserved_card_uids", [])
	var visible_cards: Array = []
	for card in own.get("hand", []):
		if not reserved_uids.has(int(card.get("uid", -1))):
			visible_cards.append(card)
	var available_mana := _available_mana(own)
	var planning_open := String(snapshot.get("phase", "")) == "planning" and pending_target_action_index < 0 and pending_sacrifice_action_index < 0
	var creatures_only := false
	for planned in own.get("plan", []):
		creatures_only = creatures_only or bool(planned.get("creatures_only_prelude", false))
	for card in visible_cards:
		var card_uid := int(card.get("uid", -1))
		if reserved_uids.has(card_uid):
			continue
		var definition: Dictionary = card_catalog.get(String(card.get("card_id", "")), {})
		var cost: int = game_engine.get_card_cost(0, definition, card)
		var blocked_spell := creatures_only and Rules.canonical_card_type(definition.get("type", "")) == "spell"
		var can_drag := planning_open and cost <= available_mana and not blocked_spell
		var unavailable_note := "" if can_drag else ("SÓ CRIATURAS NESTE TURNO" if blocked_spell else "ALVO PENDENTE" if pending_target_action_index >= 0 else "SACRIFÍCIO PENDENTE" if pending_sacrifice_action_index >= 0 else "MANA INSUFICIENTE" if cost > available_mana else "")
		var view := CardView.new()
		target_hand_views[card_uid] = view
		view.inspected.connect(_inspect_card.bind(view))
		view.visible = not pending_draw_uids.has(card_uid)
		view.custom_minimum_size = Vector2(112, 150)
		view.set_card(String(definition.get("name", card.get("card_id", ""))), cost, int(definition.get("power", 0)), true, String(definition.get("rules_text", "")), false, "", unavailable_note, false, true, String(definition.get("art", "")), definition)
		view.configure_drag({
			"source": "hand_card",
			"uid": card_uid,
			"card_id": String(card.get("card_id", "")),
			"card_type": Rules.canonical_card_type(definition.get("type", "")),
			"cost": cost,
			"needs_target": _definition_needs_chosen_unit(definition),
			"needs_sacrifice": bool(definition.get("cost_sacrifice", false)),
		}, can_drag)
		view.size = Vector2(112, 150)
		view.pivot_offset = Vector2(56, 150)
		panel.add_child(view)
		view.mouse_entered.connect(_hand_hover.bind(view, true))
		view.mouse_exited.connect(_hand_hover.bind(view, false))
	panel.resized.connect(_layout_hand.bind(panel))
	panel.set_meta("fan_cards", panel.get_children())
	_layout_hand.call_deferred(panel)
	return panel

func _layout_hand(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	var cards: Array = panel.get_meta("fan_cards", [])
	var count := cards.size()
	if count == 0:
		return
	# UCLA 2 hand scale reduced by 12%: 1.309 through seven cards, down to 1.144 at ten.
	var hand_scale := 0.88 * lerpf(1.4875, 1.3, clampf(float(count - 7) / 3.0, 0.0, 1.0))
	var card_size := Vector2(120, 170) * hand_scale
	var step := minf(card_size.x * 0.85, maxf(20.0, (panel.size.x - card_size.x - 28.0) / maxi(1, count - 1)))
	var angle := minf(5.0, 36.0 / maxi(1, count))
	for index in range(count):
		var item: Variant = cards[index]
		if not is_instance_valid(item):
			continue
		var view: Control = item
		view.custom_minimum_size = card_size
		view.size = card_size
		view.pivot_offset = Vector2(card_size.x / 2, card_size.y)
		var k := float(index) - float(count - 1) / 2.0
		var resting := Vector2(panel.size.x / 2.0 + k * step - card_size.x / 2, 8.0 + k * k * 1.4)
		view.set_meta("fan_pos", resting)
		view.set_meta("fan_rotation", deg_to_rad(k * angle))
		if not bool(view.get_meta("fan_hover", false)):
			view.position = resting
			view.rotation = deg_to_rad(k * angle)

func _hand_hover(view: Control, active: bool) -> void:
	if not is_instance_valid(view) or not view.has_meta("fan_pos"):
		return
	view.set_meta("fan_hover", active)
	view.z_index = 10 if active else 0
	var tween := view.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(view, "position", view.get_meta("fan_pos") + Vector2(0, -35 if active else 0), 0.14)
	tween.tween_property(view, "rotation", 0.0 if active else view.get_meta("fan_rotation"), 0.14)
	tween.tween_property(view, "scale", Vector2(1.15, 1.15) if active else Vector2.ONE, 0.14)

func _build_planning_controls(snapshot: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 66
	row.add_theme_constant_override("separation", 9)
	var snapshot_players: Array = snapshot.get("players", [])
	var plan: Array = snapshot_players[0].get("plan", [])
	var status := _label(_current_prompt(snapshot, plan), 14, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, "bold")
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(status)
	var undo := _button("DESFAZER ÚLTIMA", false)
	undo.disabled = String(snapshot.get("phase", "")) != "planning" or plan.is_empty()
	undo.pressed.connect(_undo_last_action)
	row.add_child(undo)
	var is_game_over := String(snapshot.get("phase", "")) == "game_over"
	var confirm_text := "VOLTAR AO MENU" if is_game_over else "CONFIRMAR AÇÕES E RESOLVER"
	var confirm := _button(confirm_text, true)
	var target_pending := pending_target_action_index >= 0
	target_pending = target_pending or pending_sacrifice_action_index >= 0
	for action in plan:
		target_pending = target_pending or bool(action.get("awaiting_target", false))
		target_pending = target_pending or bool(action.get("awaiting_sacrifice", false))
	confirm.disabled = (String(snapshot.get("phase", "")) != "planning" or target_pending) and not is_game_over
	confirm.pressed.connect(_build_menu if is_game_over else _on_confirm_turn)
	row.add_child(confirm)
	return row

func _build_event_log() -> Control:
	var label := _label(" · ".join(event_log.slice(maxi(0, event_log.size() - 4))), 12, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "bold")
	label.custom_minimum_size.y = 22
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

func _current_prompt(snapshot: Dictionary, plan: Array) -> String:
	if String(snapshot.get("phase", "")) == "game_over":
		var winner := int(snapshot.get("winner", -1))
		return "EMPATE" if winner == 2 else ("VOCÊ VENCEU!" if winner == 0 else "A IA VENCEU")
	if pending_target_action_index >= 0:
		return "A criatura está no espaço escolhido. Agora selecione o alvo do Ao Entrar antes de continuar."
	if pending_sacrifice_action_index >= 0:
		return "Clique em outra criatura sua no campo para sacrificá-la como custo. O sacrifício é mostrado agora só para você; o adversário vê na resolução."
	if not status_message.is_empty():
		return status_message
	if plan.is_empty():
		return "Arraste criaturas para espaços, feitiços sem alvo para o campo e feitiços com alvo para uma criatura inimiga. Sua mão fica privada até ambos confirmarem."
	var queued_names: Array[String] = []
	for action in plan:
		queued_names.append(String(card_catalog.get(String(action.get("card_id", "")), {}).get("name", action.get("card_id", ""))))
	return "No plano (%d): %s · continue arrastando ou confirme para revelar junto com a IA." % [plan.size(), ", ".join(queued_names)]

func _on_field_card_activated(player_index: int, location: int, slot: int) -> void:
	var snapshot: Dictionary = game_engine.get_snapshot(0)
	if String(snapshot.get("phase", "")) == "planning" and pending_sacrifice_action_index >= 0:
		if player_index != 0:
			return
		var own_target: Variant = _board_unit(snapshot, player_index, location, slot)
		if own_target == null:
			return
		var own_plan: Array = snapshot.get("players", [])[0].get("plan", [])
		if pending_sacrifice_action_index >= own_plan.size() or int(own_target.get("uid", -1)) == int(own_plan[pending_sacrifice_action_index].get("card_uid", -2)):
			return
		var sacrifice_result: Dictionary = game_engine.set_action_sacrifice(0, pending_sacrifice_action_index, int(own_target.get("uid", -1)))
		if bool(sacrifice_result.get("ok", false)):
			pending_sacrifice_action_index = -1
			status_message = "%s reservado como sacrifício. O custo será pago ao revelar os planos." % String(card_catalog.get(String(own_target.get("card_id", "")), {}).get("name", "A criatura"))
		else:
			status_message = "Sacrifício inválido: %s" % " ".join(sacrifice_result.get("errors", []))
		_render_game()
		return
	if String(snapshot.get("phase", "")) != "planning" or pending_target_action_index < 0 or player_index != 1:
		var unit: Variant = _board_unit(snapshot, player_index, location, slot)
		if unit != null:
			var definition: Dictionary = card_catalog.get(String(unit.get("card_id", "")), {})
			var power := int(game_engine.get_power_breakdown(unit)["current_power"])
			_open_card_overlay(definition, game_engine.get_card_cost(player_index, definition, unit), power, _status_summary(unit.get("statuses", {})), int(unit.get("uid", -1)) if player_index == 0 else -1)
		return
	var target: Variant = _board_unit(snapshot, player_index, location, slot)
	if target == null:
		return
	var target_definition: Dictionary = card_catalog.get(String(target.get("card_id", "")), {})
	if _definition_has_keyword(target_definition, "salvaguarda"):
		status_message = "Salvaguarda impede escolher essa criatura como alvo."
		_render_game()
		return
	var result: Dictionary = game_engine.set_action_targets(0, pending_target_action_index, [{"kind":"unit","uid":int(target.get("uid", -1))}])
	if bool(result.get("ok", false)):
		pending_target_action_index = -1
		status_message = "Alvo do Ao Entrar escolhido. A criatura já está reservada no plano."
	else:
		status_message = "Alvo inválido: %s" % " ".join(result.get("errors", []))
	_render_game()

func _on_card_drop(payload: Dictionary, role: String, context: Dictionary) -> void:
	if String(game_engine.get_snapshot(0).get("phase", "")) != "planning" or pending_target_action_index >= 0 or pending_sacrifice_action_index >= 0:
		return
	var action: Dictionary = {"card_uid":int(payload.get("uid", -1)),"targets":[]}
	match role:
		"unit_slot":
			if String(payload.get("card_type", "")) != "creature":
				return
			action["location"] = int(context.get("location", -1))
			action["slot"] = int(context.get("slot", -1))
			if bool(payload.get("needs_target", false)):
				action["defer_target"] = true
			if bool(payload.get("needs_sacrifice", false)):
				if bool(context.get("occupied", false)):
					action["sacrifice_uid"] = int(context.get("uid", -1))
				else:
					action["defer_sacrifice"] = true
		"unit_target":
			if String(payload.get("card_type", "")) != "spell" or not bool(payload.get("needs_target", false)):
				return
			action["targets"] = [{"kind":"unit","uid":int(context.get("uid", -1))}]
		_:
			return
	_queue_dropped_card(payload, action)

func _on_spell_zone_drop(payload: Dictionary) -> void:
	if String(game_engine.get_snapshot(0).get("phase", "")) != "planning" or pending_target_action_index >= 0 or pending_sacrifice_action_index >= 0:
		return
	if String(payload.get("card_type", "")) != "spell" or bool(payload.get("needs_target", false)):
		return
	_queue_dropped_card(payload, {"card_uid":int(payload.get("uid", -1)),"targets":[]})

func _queue_dropped_card(payload: Dictionary, action: Dictionary) -> void:
	if String(payload.get("card_id", "")) == "eletroad" and not action.has("use_prelude"):
		var players: Array = game_engine.get_snapshot(0).get("players", [])
		if players.size() == 2 and players[0].get("mana_sources", []).size() > players[1].get("mana_sources", []).size():
			var choice := ConfirmationDialog.new()
			choice.title = "Eletroad · Prelúdio"
			choice.dialog_text = "Ganhar 1 orbe temporário cheio? Neste turno você só poderá jogar criaturas."
			choice.ok_button_text = "Ganhar orbe"
			choice.cancel_button_text = "Não usar"
			choice.confirmed.connect(func(): action["use_prelude"] = true; choice.queue_free(); _queue_dropped_card(payload, action))
			choice.canceled.connect(func(): action["use_prelude"] = false; choice.queue_free(); _queue_dropped_card(payload, action))
			add_child(choice)
			choice.popup_centered(Vector2i(570, 200))
			return
	if String(payload.get("card_id", "")) == "voltexz" and not action.has("use_entry_effect"):
		var choice := ConfirmationDialog.new()
		choice.title = "Voltexz · Ao Entrar"
		choice.dialog_text = "Usar o efeito ao entrar? Fortalece as outras aliadas neste Local e esvazia todas as Fontes cheias restantes na resolução."
		choice.ok_button_text = "Usar efeito"
		choice.cancel_button_text = "Pular efeito"
		choice.confirmed.connect(func(): action["use_entry_effect"] = true; choice.queue_free(); _queue_dropped_card(payload, action))
		choice.canceled.connect(func(): action["use_entry_effect"] = false; choice.queue_free(); _queue_dropped_card(payload, action))
		add_child(choice)
		choice.popup_centered(Vector2i(570, 200))
		return
	var result: Dictionary = game_engine.queue_action(0, action)
	if bool(result.get("ok", false)):
		var card_id := String(payload.get("card_id", ""))
		var card_name := String(card_catalog.get(card_id, {}).get("name", card_id))
		if bool(action.get("defer_target", false)):
			var players: Array = game_engine.get_snapshot(0).get("players", [])
			pending_target_action_index = players[0].get("plan", []).size() - 1
			status_message = "%s está reservado no espaço escolhido. Agora escolha o alvo do Ao Entrar." % card_name
		elif bool(action.get("defer_sacrifice", false)):
			var sacrifice_players: Array = game_engine.get_snapshot(0).get("players", [])
			pending_sacrifice_action_index = sacrifice_players[0].get("plan", []).size() - 1
			status_message = "%s saiu da mão e entrou no plano. Escolha outra criatura aliada para sacrificar." % card_name
		elif action.has("sacrifice_uid"):
			status_message = "%s foi planejado no espaço da criatura sacrificada." % card_name
		else:
			status_message = "%s saiu da mão e foi adicionada ao plano." % card_name
	else:
		status_message = "Não foi possível jogar: %s" % " ".join(result.get("errors", []))
	call_deferred("_render_game")

func _undo_last_action() -> void:
	var snapshot: Dictionary = game_engine.get_snapshot(0)
	var plan: Array = snapshot.get("players", [])[0].get("plan", [])
	if plan.is_empty():
		return
	var result: Dictionary = game_engine.unqueue_action(0, plan.size() - 1)
	status_message = "Última ação removida." if bool(result.get("ok", false)) else "Não foi possível desfazer essa ação."
	if pending_target_action_index == plan.size() - 1:
		pending_target_action_index = -1
	if pending_sacrifice_action_index == plan.size() - 1:
		pending_sacrifice_action_index = -1
	_render_game()

func _on_confirm_turn() -> void:
	if String(game_engine.get_snapshot(0).get("phase", "")) != "planning":
		return
	if pending_target_action_index >= 0 or pending_sacrifice_action_index >= 0:
		status_message = "Complete a seleção pendente antes de confirmar o turno."
		_render_game()
		return
	if combat_animating:
		return
	var combat_event_start: int = game_engine.state.get("events", []).size()
	_plan_ai()
	var ai_commit: Dictionary = game_engine.commit_plan(1)
	if not bool(ai_commit.get("ok", false)):
		status_message = "A IA não conseguiu confirmar o plano."
		_render_game()
		return
	var player_commit: Dictionary = game_engine.commit_plan(0)
	if not bool(player_commit.get("ok", false)):
		status_message = "Não foi possível confirmar: %s" % " ".join(player_commit.get("errors", []))
		_render_game()
		return
	status_message = ""
	await _resolve_pending_discards_ui()
	_mark_pending_draws(combat_event_start)
	var preparation_start := combat_event_start
	var events: Array = game_engine.state.get("events", [])
	for index in range(combat_event_start - 1, -1, -1):
		if String(events[index].get("type", "")) == "turn_started":
			preparation_start = index + 1
			break
	await _animate_draw_events(preparation_start, "preparation")
	await _animate_sacrifice_replay(combat_event_start)
	await _animate_draw_events(combat_event_start, "effects")
	await _animate_combat_events(combat_event_start)
	_append_new_events()
	_render_game()
	await _animate_draw_events(combat_event_start, "turn")

func _plan_ai() -> void:
	for _planned_action in range(8):
		var snapshot: Dictionary = game_engine.get_snapshot(1)
		if String(snapshot.get("phase", "")) != "planning":
			return
		var ai: Dictionary = snapshot.get("players", [])[1]
		var available_mana := int(ai.get("mana", 0)) - int(ai.get("reserved_mana", 0))
		var hand: Array = ai.get("hand", [])
		var best_action: Dictionary = {}
		var best_score := -100000.0
		var ai_creatures_only := false
		for planned in ai.get("plan", []):
			ai_creatures_only = ai_creatures_only or bool(planned.get("creatures_only_prelude", false))
		for card in hand:
			var card_id := String(card.get("card_id", ""))
			if ai.get("reserved_card_uids", []).has(int(card.get("uid", -1))):
				continue
			var definition: Dictionary = card_catalog.get(card_id, {})
			var cost: int = game_engine.get_card_cost(1, definition, card)
			if cost > available_mana:
				continue
			var card_type := Rules.canonical_card_type(definition.get("type", ""))
			if ai_creatures_only and card_type == "spell":
				continue
			if card_type == "creature":
				var target := _best_ai_target(snapshot, definition)
				if _definition_needs_chosen_unit(definition) and target.is_empty():
					continue
				for location in range(2):
					for slot in range(Rules.SLOTS_PER_LOCATION):
						if _board_unit(snapshot, 1, location, slot) != null or _ai_slot_reserved(ai, location, slot):
							continue
						var power := int(definition.get("power", 0))
						var score := float(power) * 1.15 - float(cost) * 0.24
						if _board_unit(snapshot, 0, location, slot) == null:
							score += 1.2
						else:
							var foe_power := _current_power(_board_unit(snapshot, 0, location, slot))
							if power >= foe_power:
								score += 1.0
						if score > best_score:
							best_score = score
							best_action = {"card_uid":int(card.get("uid", -1)),"location":location,"slot":slot,"targets":[target] if not target.is_empty() else []}
			elif card_type == "spell":
				var needs_target := _definition_needs_chosen_unit(definition)
				var target := _best_ai_target(snapshot, definition)
				if needs_target and target.is_empty():
					continue
				var score := _spell_score(definition) - float(cost) * 0.18
				if score > best_score:
					best_score = score
					best_action = {"card_uid":int(card.get("uid", -1)),"targets":[target] if not target.is_empty() else []}
		if best_action.is_empty():
			return
		var chosen_card: Dictionary = {}
		for card in hand:
			if int(card.get("uid", -1)) == int(best_action.get("card_uid", -1)):
				chosen_card = card
				break
		if String(chosen_card.get("card_id", "")) == "eletroad":
			var has_spell := false
			for planned in ai.get("plan", []):
				has_spell = has_spell or String(planned.get("card_type", "")) == "spell"
			best_action["use_prelude"] = not has_spell and ai.get("mana_sources", []).size() > snapshot["players"][0].get("mana_sources", []).size()
		var queued: Dictionary = game_engine.queue_action(1, best_action)
		if not bool(queued.get("ok", false)):
			return

func _spell_score(definition: Dictionary) -> float:
	var score := 2.5
	for effect in definition.get("effects", []):
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		var op := String(effect.get("op", ""))
		if op in ["damage", "destroy"]:
			score += 2.2 + float(effect.get("amount", 0)) * 0.45
		elif op == "damage_player":
			score += float(effect.get("amount", 0)) * 0.7
		elif op in ["draw", "draw_cards"]:
			score += float(effect.get("amount", 0)) * 1.2
	return score

func _best_ai_target(snapshot: Dictionary, definition: Dictionary) -> Dictionary:
	if not _definition_needs_chosen_unit(definition):
		return {}
	var best_target: Dictionary = {}
	var best_value := -100000.0
	var effect_groups: Array = []
	for key in ["etb", "effects", "spell_effects"]:
		if typeof(definition.get(key, [])) == TYPE_ARRAY:
			effect_groups.append_array(definition.get(key, []))
	var damage := 0
	var destroys := false
	for effect in effect_groups:
		if typeof(effect) != TYPE_DICTIONARY or String(effect.get("target", "")) not in ["chosen", "selected"]:
			continue
		var op := String(effect.get("op", ""))
		if op in ["damage", "deal_damage", "damage_unit"]:
			damage = maxi(damage, int(effect.get("amount", 0)))
		if op in ["destroy", "destroy_unit"]:
			destroys = true
	var enemy: Dictionary = snapshot.get("players", [])[0]
	for location in range(2):
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var unit: Variant = _board_unit(snapshot, 0, location, slot)
			if unit == null:
				continue
			var target_definition: Dictionary = card_catalog.get(String(unit.get("card_id", "")), {})
			if _definition_has_keyword(target_definition, "salvaguarda"):
				continue
			var power := _current_power(unit)
			var value := float(power) * 0.35
			if destroys or (damage > 0 and damage >= power):
				value += 5.0
			else:
				value += minf(float(damage), float(power)) * 0.3
			if value > best_value:
				best_value = value
				best_target = {"kind":"unit","uid":int(unit.get("uid", -1))}
	return best_target

func _ai_slot_reserved(ai_state: Dictionary, location: int, slot: int) -> bool:
	for action in ai_state.get("plan", []):
		if String(action.get("card_type", "")) == "creature" and int(action.get("location", -1)) == location and int(action.get("slot", -1)) == slot:
			return true
	return false

func _definition_needs_chosen_unit(definition: Dictionary) -> bool:
	for key in ["etb", "on_enter", "effects", "spell_effects"]:
		var effects: Variant = definition.get(key, [])
		if typeof(effects) != TYPE_ARRAY:
			continue
		for effect in effects:
			if typeof(effect) != TYPE_DICTIONARY:
				continue
			var op := String(effect.get("op", effect.get("type", ""))).to_lower()
			if String(effect.get("target", "")) in ["chosen", "selected"] and op in ["damage", "deal_damage", "damage_unit", "destroy", "destroy_unit", "add_status", "apply_status", "remove_status", "cleanse_status", "buff_power", "modify_power", "heal", "heal_unit"]:
				return true
	return false

func _card_in_hand(snapshot: Dictionary, uid: int) -> Dictionary:
	var players: Array = snapshot.get("players", [])
	if players.is_empty():
		return {}
	for card in players[0].get("hand", []):
		if int(card.get("uid", -1)) == uid:
			return card
	return {}

func _board_unit(snapshot: Dictionary, player_index: int, location: int, slot: int) -> Variant:
	var players: Array = snapshot.get("players", [])
	if player_index < 0 or player_index >= players.size() or location < 0 or location >= 2 or slot < 0 or slot >= Rules.SLOTS_PER_LOCATION:
		return null
	var board: Array = players[player_index].get("board", [])
	if location >= board.size():
		return null
	return board[location][slot]

func _current_power(unit: Dictionary) -> int:
	if game_engine != null:
		return int(game_engine.get_power_breakdown(unit)["current_power"])
	return int(unit.get("base_power", 0)) + int(unit.get("permanent_power_bonus", 0)) + int(unit.get("temporary_power_bonus", 0)) - int(unit.get("damage", 0))

func _status_summary(statuses: Dictionary) -> String:
	var parts: Array[String] = []
	if int(statuses.get("bleeding", 0)) > 0:
		parts.append("SANG %d" % int(statuses.get("bleeding", 0)))
	if int(statuses.get("poison", 0)) > 0:
		parts.append("VEN %d" % int(statuses.get("poison", 0)))
	if bool(statuses.get("burning", false)):
		parts.append("QUEIM")
	return " · ".join(parts)

func _definition_has_keyword(definition: Dictionary, keyword: String) -> bool:
	var keywords: Variant = definition.get("keywords", [])
	if typeof(keywords) != TYPE_ARRAY:
		return false
	for value in keywords:
		var normalized := String(value).strip_edges().to_lower()
		if normalized == keyword.to_lower() or (keyword == "salvaguarda" and normalized == "safeguard"):
			return true
	return false

func _append_new_events() -> void:
	if game_engine == null or game_engine.state.is_empty():
		return
	var events: Array = game_engine.state.get("events", [])
	for index in range(processed_event_count, events.size()):
		var line := _format_event(events[index])
		if not line.is_empty():
			event_log.append(line)
			if event_log.size() > 12:
				event_log.pop_front()
	processed_event_count = events.size()

func _format_event(event: Dictionary) -> String:
	var data: Dictionary = event.get("data", {})
	var player := int(data.get("player", -1))
	var who := "Você" if player == 0 else "IA"
	var card_id := String(data.get("card_id", data.get("source", "")))
	var card_name := String(card_catalog.get(card_id, {}).get("name", card_id))
	match String(event.get("type", "")):
		"turn_started":
			return "Turno %d começa." % int(data.get("turn", 1))
		"unit_entered":
			return "%s colocou %s." % [who, card_name]
		"unit_combat_skipped":
			return "%s ainda não luta no turno em que entra." % card_name
		"spell_resolved":
			return "%s resolveu %s." % [who, card_name]
		"unit_died":
			return "%s morreu: %s." % [who, card_name]
		"provocation_resolved":
			var target_id := String(data.get("target_card_id", ""))
			var target_name := String(card_catalog.get(target_id, {}).get("name", target_id))
			if not bool(data.get("added_clash", false)):
				return "%s: %s já enfrenta %s no espaço oposto." % [who, card_name, target_name]
			return "%s usou Provocação: o confronto de %s no espaço %d foi redirecionado para %s." % [who, target_name, int(data.get("target_slot", -1)) + 1, card_name]
		"mana_sources_gained":
			var amount := int(data.get("amount", 0))
			var orb_label := "orbe de mana vazio" if amount == 1 else "orbes de mana vazios"
			var fill_label := "ele enche" if amount == 1 else "eles enchem"
			return "%s ganhou %d %s; %s no próximo turno." % [who, amount, orb_label, fill_label]
		"temporary_mana_gained":
			return "%s ganhou %d de mana temporária com Fagulha Bocejante." % [who, int(data.get("amount", 0))]
		"lifesteal_healed":
			return "%s recuperou %d de Vida com Roubo de Vida." % [who, int(data.get("amount", 0))]
		"safeguard_blocked":
			return "Salvaguarda protegeu %s de um efeito inimigo direcionado." % card_catalog.get(String(data.get("card_id", "")), {}).get("name", "uma criatura")
		"magic_shield_blocked":
			return "Escudo Mágico de %s bloqueou o efeito e foi quebrado." % card_catalog.get(String(data.get("card_id", "")), {}).get("name", "uma criatura")
		"player_damaged":
			return "%s perde %d de Vida." % ["Você" if player == 0 else "IA", int(data.get("amount", 0))]
		"status_tick":
			return "Sangramento, Veneno e Queimadura causam dano no começo do turno."
		"game_over":
			var winner := int(data.get("winner", -1))
			return "Partida empatada." if winner == 2 else ("Você venceu a partida!" if winner == 0 else "A IA venceu a partida.")
		_:
			return ""

func _label(text_value: String, font_size: int, color: Color, alignment: int, font_kind: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI.font_for_text(font_kind, text_value))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(text_value: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text_value
	button.theme_type_variation = &"PrimaryButton" if primary else &"Button"
	button.custom_minimum_size = Vector2(160, 44)
	button.add_theme_font_override("font", UI.font_for_text("plate_name" if primary else "bold", text_value))
	button.add_theme_font_size_override("font_size", 15)
	return button

func _inspect_card(view: Control) -> void:
	_open_card_overlay(view.card_definition, view.mana_cost, view.card_power, view.card_status, int(view.get_meta("unit_uid", -1)))

func _open_card_overlay(definition: Dictionary, cost: int, power: int, status: String, source_uid: int = -1) -> void:
	var overlay := CardOverlay.new()
	overlay.definition = definition.duplicate(true)
	overlay.cost = cost
	overlay.power = power
	overlay.status = status
	if source_uid >= 0 and definition.has("activated") and not combat_animating:
		overlay.activate_callback = func():
			var result: Dictionary = game_engine.queue_activation(0, source_uid)
			var activation: Dictionary = definition.get("activated", {})
			status_message = "Prelúdio resolvido agora; seus efeitos já podem ser usados." if bool(result.get("ok", false)) and String(activation.get("resolutionPhase", "")) == "preparation" else ("Ativação planejada." if bool(result.get("ok", false)) else " ".join(result.get("errors", [])))
			_render_game()
	add_child(overlay)

func _layout_board_slots(row: Control) -> void:
	if not is_instance_valid(row):
		return
	var gap := 10.0
	var width := maxf(80, minf((row.size.x - 32 - gap * 3) / 4, (row.size.y - 16) * 120.0 / 170.0))
	var slot_size := Vector2(width, width * 170.0 / 120.0)
	var left := (row.size.x - width * 4 - gap * 3) / 2
	for index in range(row.get_child_count()):
		var slot: Control = row.get_child(index)
		slot.size = slot_size
		slot.position = Vector2(left + index * (width + gap), (row.size.y - slot_size.y) / 2)

func _animate_combat_events(event_start: int) -> void:
	var events: Array = game_engine.state.get("events", []).slice(event_start)
	combat_animating = true
	var index := 0
	while index < events.size():
		var event: Dictionary = events[index]
		index += 1
		if String(event.get("type", "")) != "location_combat_started":
			continue
		var boards: Array = event.get("data", {}).get("boards", [])
		var combat_turn := int(event.get("data", {}).get("turn", game_engine.state.get("turn", 1)))
		var combat_location := int(event.get("data", {}).get("location", -1))
		var pairs: Array = []
		var spills: Array = []
		var damage_events: Array = []
		var has_fresh_unit := false
		if boards.size() == 2 and combat_location >= 0:
			for owner in range(2):
				var board: Array = boards[owner]
				if combat_location >= board.size():
					continue
				for unit in board[combat_location]:
					if unit != null and int(unit.get("entered_turn", 0)) == combat_turn:
						has_fresh_unit = true
		while index < events.size() and String(events[index].get("type", "")) != "location_combat_ended":
			if String(events[index].get("type", "")) == "clash":
				pairs.append(events[index]["data"])
			if String(events[index].get("type", "")) == "combat_overflow":
				spills.append(events[index]["data"])
			if String(events[index].get("type", "")) == "unit_damaged":
				damage_events.append(events[index]["data"])
			index += 1
		if (pairs.is_empty() and spills.is_empty() and not has_fresh_unit) or boards.size() != 2:
			continue
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "combat"
		combat_visual_snapshot["turn"] = combat_turn
		for owner in range(2):
			combat_visual_snapshot["players"][owner]["board"] = boards[owner].duplicate(true)
			combat_visual_snapshot["players"][owner]["plan"] = []
			combat_visual_snapshot["players"][owner]["life"] = int(event["data"]["life"][owner])
		_render_game()
		var blocker := Control.new()
		blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		blocker.mouse_filter = Control.MOUSE_FILTER_STOP
		blocker.z_index = 100
		add_child(blocker)
		await get_tree().process_frame
		await get_tree().process_frame
		var actors: Dictionary = {}
		for view in drop_views:
			var uid := int(view.get_meta("unit_uid", -1))
			if uid >= 0:
				actors[uid] = view
		# Stable left-to-right order. Every emitted duel is awaited in full.
		pairs.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.get("slot", 0)) < int(b.get("slot", 0)))
		for pair in pairs:
			var first := int(pair.get("first_uid", -1))
			var second := int(pair.get("second_uid", -1))
			if actors.has(first) and actors.has(second):
				var motion := create_tween().set_parallel(true)
				_schedule_clash(motion, actors[first], actors[second])
				motion.tween_interval(0.575)
				await motion.finished
		# Apply simultaneous combat damage only after all strikes of this Local.
		for damage in damage_events:
			var uid := int(damage.get("uid", -1))
			if actors.has(uid):
				var actor: Control = actors[uid]
				actor.card_power = int(damage.get("power", 0))
				actor.queue_redraw()
				if actor.card_power <= 0:
					actor.hide()
		spills.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.get("slot", 0)) < int(b.get("slot", 0)))
		for spill in spills:
			var uid := int(spill.get("uid", -1))
			var target := int(spill.get("player", -1))
			if actors.has(uid) and combat_huds.has(target):
				await _animate_overflow(actors[uid], combat_huds[target], int(spill.get("amount", 0)))
		if has_fresh_unit and pairs.is_empty() and spills.is_empty():
			await get_tree().create_timer(0.65).timeout
		blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

func _schedule_clash(motion: Tween, first: Control, second: Control) -> void:
	var first_center := first.global_position + first.size / 2
	var second_center := second.global_position + second.size / 2
	var delta := second_center - first_center
	if delta.length() < 1:
		return
	var direction := delta.normalized()
	# Stop with the leading edges touching, rather than overlapping centers.
	var first_extent := minf(first.size.x / maxf(absf(direction.x), 0.001), first.size.y / maxf(absf(direction.y), 0.001)) / 2
	var second_extent := minf(second.size.x / maxf(absf(direction.x), 0.001), second.size.y / maxf(absf(direction.y), 0.001)) / 2
	var travel := maxf(0, delta.length() - first_extent - second_extent + 5) / 2
	for actor in [first, second]:
		var start: Vector2 = actor.position
		var offset := direction * travel * (1.0 if actor == first else -1.0)
		var rest_z: int = actor.z_index
		actor.z_index = 20
		# UCLA 2 timing and easing: anticipation, fast contact, hold, return.
		motion.tween_property(actor, "position", start - offset * 0.22, 0.1375).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		motion.tween_property(actor, "position", start + offset, 0.1375).set_delay(0.1375).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		motion.tween_property(actor, "position", start, 0.23).set_delay(0.345).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		motion.tween_property(actor, "modulate", Color("#ffd2ae"), 0.035).set_delay(0.275)
		motion.tween_property(actor, "modulate", Color.WHITE, 0.12).set_delay(0.31)
		motion.tween_property(actor, "z_index", rest_z, 0).set_delay(0.575)

func _animate_overflow(source: Control, target: Control, amount: int) -> void:
	var bolt := Panel.new()
	bolt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bolt.z_index = 120
	bolt.size = Vector2(16, 16)
	bolt.add_theme_stylebox_override("panel", UI.box(Color("#ffe8a4"), 8, Color("#ff9a42"), 2, 8))
	bolt.position = source.global_position + source.size / 2 - bolt.size / 2
	add_child(bolt)
	var destination := target.global_position + target.size / 2
	var flight := create_tween()
	flight.tween_property(bolt, "position", destination - bolt.size / 2, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await flight.finished
	bolt.queue_free()
	target.life = maxi(0, int(target.life) - amount)
	target.queue_redraw()
	var number := _label("−%d" % amount, 30, Color("#ff7e63"), HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.z_index = 120
	number.position = destination - Vector2(40, 25)
	number.size = Vector2(80, 50)
	add_child(number)
	var impact := create_tween().set_parallel(true)
	# Two readable damage blinks, with a short hold and a visible gap.
	for blink in range(2):
		var delay := float(blink) * 0.5
		impact.tween_property(target, "modulate", Color(1.0, 0.55, 0.44, 0.28), 0.14).set_delay(delay)
		impact.tween_property(target, "modulate", Color.WHITE, 0.14).set_delay(delay + 0.26)
	impact.tween_property(number, "position:y", number.position.y - 36, 0.38)
	impact.tween_property(number, "modulate:a", 0.0, 0.22).set_delay(0.16)
	await impact.finished
	number.queue_free()

func _process(_delta: float) -> void:
	var dragging_spell_target := not active_drag_payload.is_empty() and String(active_drag_payload.get("card_type", "")) == "spell" and bool(active_drag_payload.get("needs_target", false))
	var pending_target_ready := pending_target_action_index >= 0 and active_drag_payload.is_empty()
	var aiming := not combat_animating and (pending_target_ready or dragging_spell_target)
	if not aiming:
		if is_instance_valid(target_arrow):
			target_arrow.hide()
			target_arrow.set_process(false)
		return
	if not is_instance_valid(target_arrow):
		target_arrow = AimArrowScript.new()
		add_child(target_arrow)
	var origin := Vector2.ZERO
	var found := false
	if dragging_spell_target:
		var uid := int(active_drag_payload.get("uid", -1))
		if target_hand_views.has(uid) and is_instance_valid(target_hand_views[uid]):
			var source: Control = target_hand_views[uid]
			origin = source.get_global_transform() * (source.size / 2)
			found = true
	elif pending_target_ready:
		var snapshot: Dictionary = game_engine.get_snapshot(0)
		var plan: Array = snapshot.get("players", [])[0].get("plan", [])
		if pending_target_action_index < plan.size():
			var action: Dictionary = plan[pending_target_action_index]
			for view in drop_views:
				var context: Dictionary = view.drop_context
				if int(context.get("player", -1)) == 0 and int(context.get("location", -1)) == int(action.get("location", -2)) and int(context.get("slot", -1)) == int(action.get("slot", -2)):
					origin = view.get_global_transform() * (view.size / 2)
					found = true
	if not found:
		target_arrow.hide()
		target_arrow.set_process(false)
		return
	var pointer := get_global_mouse_position()
	var locked := false
	for view in drop_views:
		if not view.get_global_rect().has_point(pointer):
			continue
		if dragging_spell_target:
			locked = view._accepts_drag_payload(active_drag_payload)
		else:
			var context: Dictionary = view.drop_context
			locked = int(context.get("player", -1)) == 1 and bool(context.get("occupied", false)) and not bool(context.get("safeguarded", false))
		if locked:
			pointer = view.get_global_transform() * (view.size / 2)
			break
	target_arrow.from = origin
	target_arrow.to = pointer
	target_arrow.locked = locked
	target_arrow.show()
	target_arrow.set_process(true)

func _animate_sacrifice_replay(event_start: int) -> void:
	for event in game_engine.state.get("events", []).slice(event_start):
		if String(event.get("type", "")) != "sacrifices_revealed":
			continue
		combat_animating = true
		var data: Dictionary = event["data"]
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "resolving_creatures"
		for owner in range(2):
			combat_visual_snapshot["players"][owner]["board"] = data["boards"][owner].duplicate(true)
			combat_visual_snapshot["players"][owner]["life"] = int(data["life"][owner])
			combat_visual_snapshot["players"][owner]["plan"] = []
		_render_game()
		var blocker := Control.new()
		blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		blocker.mouse_filter = Control.MOUSE_FILTER_STOP
		blocker.z_index = 100
		add_child(blocker)
		await get_tree().process_frame
		await get_tree().process_frame
		for record in data.get("victims", []):
			for view in drop_views:
				if int(view.get_meta("unit_uid", -1)) != int(record["uid"]):
					continue
				var fade := create_tween()
				fade.tween_property(view, "modulate", Color(0.65, 0.35, 0.9, 1), 0.16)
				fade.tween_property(view, "modulate:a", 0.0, 0.3)
				await fade.finished
		blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

func _mark_pending_draws(event_start: int) -> void:
	pending_draw_uids.clear()
	for event in game_engine.state.get("events", []).slice(event_start):
		if String(event.get("type", "")) == "card_drawn" and int(event["data"].get("player", -1)) == 0:
			pending_draw_uids[int(event["data"].get("uid", -1))] = true

func _animate_draw_events(event_start: int, stage: String) -> void:
	var draws: Array = []
	var recent: Array = game_engine.state.get("events", []).slice(event_start)
	for event in recent:
		if String(event.get("type", "")) != "card_drawn":
			continue
		var data: Dictionary = event["data"]
		var preparation_draw := String(data.get("phase", "")) == "planning"
		if stage == "preparation" and (not preparation_draw or int(data.get("player", -1)) != 1):
			continue
		if stage != "preparation" and preparation_draw:
			continue
		var turn_draw := String(data.get("phase", "")) == "turn_start"
		if stage == "effects" and turn_draw or stage == "turn" and not turn_draw:
			continue
		draws.append(data)
	if draws.is_empty():
		return
	combat_animating = true
	if stage == "effects":
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "resolving_actions"
		for event in recent:
			if String(event.get("type", "")) == "location_combat_started":
				for owner in range(2):
					combat_visual_snapshot["players"][owner]["board"] = event["data"]["boards"][owner].duplicate(true)
					combat_visual_snapshot["players"][owner]["life"] = int(event["data"]["life"][owner])
					combat_visual_snapshot["players"][owner]["plan"] = []
				break
		_render_game()
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 100
	add_child(blocker)
	await get_tree().process_frame
	await get_tree().process_frame
	var last_flight: Tween
	var flight_index := 0
	for data in draws:
		var owner := int(data.get("player", -1))
		var uid := int(data.get("uid", -1))
		if not deck_views.has(owner) or not is_instance_valid(deck_views[owner]):
			continue
		var destination: Control = target_hand_views.get(uid) if owner == 0 else null
		if owner == 0 and not is_instance_valid(destination):
			pending_draw_uids.erase(uid)
			continue
		var deck: Control = deck_views[owner]
		var start_center: Vector2 = deck.get_global_transform() * (PileView.CARD_RECT.get_center())
		var finish_center := Vector2(size.x / 2 + 140, 8)
		var finish_size := Vector2(96, 136)
		var finish_rotation := 0.0
		if owner == 0:
			finish_center = destination.get_global_transform() * (destination.size / 2)
			finish_size = destination.size
			finish_rotation = destination.rotation
		var definition: Dictionary = card_catalog.get(String(data.get("card_id", "")), {}).duplicate(true) if owner == 0 else {}
		if owner == 0:
			definition["cost"] = destination.mana_cost
		last_flight = DrawFlight.play(self, start_center, finish_center, finish_size, finish_rotation, definition, owner == 0, float(flight_index) * 0.18, func():
			pending_draw_uids.erase(uid)
			if is_instance_valid(destination):
				destination.show()
		)
		flight_index += 1
	if last_flight != null:
		await last_flight.finished
	blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

func _resolve_pending_discards_ui() -> void:
	var requests: Array = game_engine.pending_discard_choices()
	while not requests.is_empty():
		var request: Dictionary = requests[0]
		var owner := int(request.get("player", -1))
		var players: Array = game_engine.get_snapshot(owner).get("players", [])
		var hand: Array = players[owner].get("hand", []) if owner >= 0 and owner < players.size() else []
		if hand.is_empty():
			break
		if owner != 0:
			game_engine.complete_pending_discard(owner, int(hand.back().get("uid", -1)))
			requests = game_engine.pending_discard_choices()
			continue
		combat_animating = true
		var popup := PopupPanel.new()
		popup.theme = UI.make()
		popup.exclusive = true
		var body := VBoxContainer.new()
		body.custom_minimum_size = Vector2(360, 0)
		body.add_theme_constant_override("separation", 8)
		var heading := _label("DIABRETE SOMBRIO · DESCARTE 1 CARTA", 17, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold")
		body.add_child(heading)
		body.add_child(_label("Escolha uma carta da sua mão para descartar.", 14, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
		for card in hand:
			var card_id := String(card.get("card_id", ""))
			var card_name := String(card_catalog.get(card_id, {}).get("name", card_id))
			var button := _button(card_name, false)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var card_uid := int(card.get("uid", -1))
			button.pressed.connect(_complete_diabrete_discard.bind(popup, card_uid))
			body.add_child(button)
		popup.add_child(body)
		add_child(popup)
		popup.popup_centered(Vector2i(420, 160 + hand.size() * 48))
		await discard_choice_completed
		combat_animating = false
		requests = game_engine.pending_discard_choices()

func _complete_diabrete_discard(popup: PopupPanel, card_uid: int) -> void:
	var result: Dictionary = game_engine.complete_pending_discard(0, card_uid)
	if not bool(result.get("ok", false)):
		return
	popup.queue_free()
	discard_choice_completed.emit()
