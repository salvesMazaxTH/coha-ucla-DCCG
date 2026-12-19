class_name DeckBuilder
extends Control
const HubGlyphIconScript = preload("res://scripts/ui/hub_glyph_icon.gd")
const DeckFormatSealScript = preload("res://scripts/ui/deck_format_seal.gd")
const DeckCardGridScript = preload("res://scripts/ui/deck_card_grid.gd")
const DomainIconRowScript = preload("res://scripts/ui/domain_icon_row.gd")
const DeckLeaderTooltipScript = preload("res://scripts/ui/deck_leader_tooltip.gd")
const BannedRibbonScript = preload("res://scripts/ui/banned_ribbon.gd")
const FormatText35 := preload("res://scripts/ucla35/format_card_text.gd")
const Local35 := preload("res://scripts/ucla35/local_deck_builder.gd")
const Store35 := preload("res://scripts/ucla35/native_deck_store.gd")
const Opening35 := preload("res://scripts/ucla35/opening_match.gd")
const CODE_35 := "UCLA35."
var ucla35_mode := false
var ucla35_format := Opening35.STANDARD_FORMAT
var ucla35_store: DeckStore
var _editing35_owner := ""
## The in-game deck builder: "MEUS DECKS". It lists the player's decks (kept by DeckStore: Supabase while
## signed in, this device otherwise), and edits one in a three-column screen built from the card gallery:
## filters | card catalog | the deck being built, with the engine's own rules (DeckDB) shown live.
##
## The copy limit of a card is a hard stop. Every other rule (deck size, Champion cards, the deck domains, the
## Encarnação) is only a warning, so a deck can be reshuffled through illegal states and saved as a
## draft; the list marks it LEGAL / INCOMPLETO / ILEGAL.

signal closed
signal format_requested(format: String)

var show_format_toggle := false
var deck_format := "standard"

## Target physical size of one logical pixel (in CSS pixels). Below it the builder zooms in.
const COMFORT_CSS_PER_PIXEL := 0.68
const MAX_ZOOM := 1.8
const COMPACT_ZOOM := 1.3 ## from this zoom on, the editor uses the narrower phone layout
## the coloured warning bars under the deck list (INCOMPLETO / ILEGAL / LEGAL / AVISO)
const NOTE_FONT_SIZE := 18 ## message text
const NOTE_TAG_FONT_SIZE := 15 ## the coloured tag on the left
const NOTE_TAG_WIDTH := 100.0
const NOTE_PADDING := Vector2(14, 10) ## space between the bar's border and its content
const NOTE_BACKGROUND_ALPHA := 0.2
const CARD_SCALE := 1.3
const GRID_GAP := 14
const PAGE_SIZE := 24
const DECK_TILE := Vector2(340, 322) # wide enough for EDITAR + DUPLICAR + EXCLUIR on one row
const LEADER_TILE := Vector2(172, 214)
const GOOD := Color("#5fcf80")
const WARN := Color("#e8a23a")
const BAD := Color("#e8484a")
const BANNED_MESSAGE := "Este Líder está BANIDO: só pode ser usado no modo de desenvolvimento."
const BANNED_CARD_MESSAGE := "Esta carta está BANIDA: só pode ser usada no modo de desenvolvimento."
const INFO := Color("#6aa7e8")
const CURVE_SLOTS := 8 ## costs 0..6 and 7 or more

var store: DeckStore
var catalog: CardCatalog
## Tests set this (before adding the builder to the tree) so they never touch the player's real decks.
var local_deck_path := ""

var _pool: Array[String] = [] ## every card a player may put in a deck
var _view := "list"
## Everything except the backdrop and the card inspector lives in `_stage`, which is scaled by `_ui_zoom`:
## on a phone the whole builder grows so buttons and text keep a finger-friendly size.
var _stage: Control
var _ui_zoom := 1.0
var _content: Control
var _modal_layer: Control
var _toast_layer: VBoxContainer
var _modal: Control
var _inspect_overlay: ColorRect
var _list_signature := ""

# the deck being edited
var _deck_id := ""
var _deck_name := ""
var _description := ""
var _leader := ""
var _commander := ""
var _incarnation_id := ""
var _deck_domains: Array[String] = []
var _domain_picker_row: HBoxContainer
var _cards: Dictionary = {}
var _dirty := false
var _saving := false
var _editing_cloud := false
var _load_notes: Array[String] = []

# editor widgets
var _card_flow: HFlowContainer
var _card_scroll: ScrollContainer
var _count_label: Label
var _page_label: Label
var _prev_button: Button
var _next_button: Button
var _legal_toggle: CheckButton
var _rendered_ids: Array[String] = []
var _page := 0
var _tiles: Dictionary = {}
var _tile_scale := 1.0 ## card scale used by the tiles on screen (grown to fill the catalog width)
var _name_edit: LineEdit
var _meters: Dictionary = {}
var _type_labels: Dictionary = {}
var _curve: Control
var _curve_counts: Array = []
var _warnings_box: VBoxContainer
var _list_box: VBoxContainer
var _deck_grid: DeckCardGridScript
var _deck_grid_mode := false
var _view_buttons: Array[Button] = []
var _deck_view_scroll: ScrollContainer
var _deck_view_warning_scroll: ScrollContainer
var _deck_view_reports: Array[Control] = []
var _list_rows: Dictionary = {}
var _save_button: Button
var _status_label: Label
var _incarnation_label: Label
var _commander_header: Panel

# The coach is deliberately advisory: DeckDB remains the authority on what is legal.
# A beginner can turn this on for the current editing session and change its plan at any time.
var _assistant_enabled := false
var _assistant_profile := ""
var _assistant_focus := ""
var _assistant_prompted := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.035, 0.03, 0.055, 0.95)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_ui_zoom = _wanted_zoom()
	_fit_stage()
	resized.connect(_on_resized)
	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_content)
	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_modal_layer)
	var toast_margin := MarginContainer.new()
	toast_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_margin.add_theme_constant_override("margin_bottom", 96)
	toast_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(toast_margin)
	_toast_layer = VBoxContainer.new()
	_toast_layer.alignment = BoxContainer.ALIGNMENT_END
	_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_margin.add_child(_toast_layer)

	for card_id in CardDB.data()["cards"]:
		var id := String(card_id)
		if ucla35_mode:
			if Local35.is_playable(id):
				_pool.append(id)
		elif _commander_mode():
			if DeckDB.commander_card_available(id, deck_format):
				_pool.append(id)
		elif DeckDB.is_card_visible(id) and (DeckDB.is_deckable(id) or CardDB.is_leader_card(id)):
			_pool.append(id)
	var formation := ucla35_mode and ucla35_format == Opening35.FORMATION_FORMAT
	store = ucla35_store if ucla35_mode and not formation and is_instance_valid(ucla35_store) else (Store35.new() if ucla35_mode else DeckStore.new())
	if ucla35_mode and store != ucla35_store:
		store.set("ucla35_format", ucla35_format)
		store.local_path = Local35.FORMATION_SAVE_PATH if formation else Local35.SAVE_PATH
		store.allow_cloud = not formation
		store.use_web_storage = false
	if store != ucla35_store:
		store.deck_format = deck_format
		store.name = "DeckStore"
	if local_deck_path != "":
		store.local_path = local_deck_path
		store.commander_local_path = local_deck_path
		store.grand_commander_local_path = local_deck_path
		store.small_grand_commander_local_path = local_deck_path
		store.use_web_storage = false
		store.allow_cloud = false # a test file means a test: never touch the signed-in account
	if store.get_parent() == null:
		add_child(store)
	store.changed.connect(_on_store_changed)
	store.saved.connect(_on_saved)
	store.failed.connect(_on_failed)
	store.import_finished.connect(_on_import_finished)
	_show_list()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		return
	get_viewport().set_input_as_handled()
	if _inspect_overlay != null:
		_close_inspect()
	elif _modal != null:
		_close_modal()
	else:
		_back()

func _commander_mode() -> bool:
	return DeckDB.is_commander_format(deck_format)


func _grand_commander_mode() -> bool:
	return DeckDB.is_provision_format(deck_format)


func _commander_deck_size() -> int:
	return DeckDB.commander_deck_size(deck_format, _cards)


func _commander_max_copies() -> int:
	return DeckDB.commander_max_copies(deck_format)


func _pick_format(format: String) -> void:
	if _view != "list" or format == deck_format:
		return
	if store.busy:
		_toast("Aguarde a operação com seus decks terminar.", WARN)
		return
	format_requested.emit(format)


func _back() -> void:
	if store.busy:
		_toast("Aguarde a operação com seus decks terminar.", WARN)
		return
	if _view == "edit":
		if _dirty:
			_confirm(
				"Sair sem salvar?",
				"Este deck tem alterações que ainda não foram salvas. Se sair agora, elas serão perdidas.",
				"SAIR SEM SALVAR",
				_show_list,
			)
		else:
			_show_list()
	else:
		closed.emit()

# ================================================================ Comandante

static func _count_copies(cards: Dictionary) -> int:
	var count := 0
	for value in cards.values():
		count += int(value)
	return count


static func _commander_domains(commander_id: String) -> Array[String]:
	var result: Array[String] = []
	if not commander_id.is_empty():
		for domain in CardDB.essences_of(CardDB.card(commander_id)):
			result.append(String(domain))
	return result


static func _commander_errors(deck: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	errors.assign(DeckDB.check_commander_deck(deck).errors)
	return errors


static func _missing_commander_item(error: String) -> bool:
	return error.begins_with("Escolha uma criatura") or error.begins_with("O deck precisa ter ")


func _classify_commander(deck: Dictionary) -> Dictionary:
	var errors := _commander_errors(deck)
	var status := "legal"
	if not errors.is_empty():
		var over := _count_copies(deck["cards"]) > DeckDB.commander_deck_size(deck_format, deck["cards"])
		status = "illegal" if over or errors.any(func(error: String) -> bool: return not _missing_commander_item(error)) else "draft"
	return {"status": status, "errors": errors}


func _commander_totals() -> Dictionary:
	var outside := 0
	for card_id in _cards:
		if _outside_deck_domain(card_id):
			outside += int(_cards[card_id])
	return {"total": _count_copies(_cards), "required_total": _commander_deck_size(), "incompatible_copies": outside}


func _pick_commander(title: String, on_pick: Callable) -> void:
	var panel := PanelContainer.new()
	var width := minf(_stage.size.x - 120.0, 760.0)
	var height := minf(_stage.size.y - 100.0, 665.0)
	panel.custom_minimum_size = Vector2(width, height)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_lbl(title, 23, UITheme.GOLD_LIGHT, "title_bold"))
	box.add_child(_lbl("Criaturas Míticas e Campeãs elegíveis", 18, UITheme.TEXT_DIM, "body"))
	var search := LineEdit.new()
	search.placeholder_text = "Buscar por nome ou domínio"
	search.add_theme_font_size_override("font_size", 22)
	search.custom_minimum_size.y = 46
	box.add_child(search)
	var list := ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_font_size_override("font_size", 22)
	list.add_theme_constant_override("v_separation", 9)
	box.add_child(list)
	var ids: Array[String] = _pool.filter(func(id: String) -> bool: return DeckDB.commander_eligible(id))
	ids.sort_custom(func(a: String, b: String) -> bool:
		return String(CardDB.card(a)["name"]).naturalnocasecmp_to(String(CardDB.card(b)["name"])) < 0)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	buttons.add_child(_btn("CANCELAR", _close_modal, false, 16))
	var inspect := _btn("VER CARTA", func():
		var selected := list.get_selected_items()
		if not selected.is_empty():
			_inspect(String(list.get_item_metadata(selected[0]))), false, 16)
	buttons.add_child(inspect)
	var pick := func():
		var selected := list.get_selected_items()
		if not selected.is_empty():
			var id := String(list.get_item_metadata(selected[0]))
			_close_modal()
			on_pick.call(id)
	var choose := _btn("ESCOLHER", pick, true, 16)
	buttons.add_child(choose)
	list.item_selected.connect(func(_index: int):
		choose.disabled = false
		inspect.disabled = false)
	list.item_activated.connect(func(_index: int): pick.call())
	var filter := func(query: String):
		list.clear()
		choose.disabled = true
		inspect.disabled = true
		for id in ids:
			var card := CardDB.card(id)
			var name := String(card["name"])
			var domains := CardDB.essence_names(card)
			if not query.strip_edges().is_empty() and not (name + " " + domains).to_lower().contains(query.strip_edges().to_lower()):
				continue
			var rarity := "Campeã" if card.get("rarity") == "champion" else "Mítica"
			var entry := list.add_item("%s    ·    %s    ·    %s" % [name, rarity, domains])
			list.set_item_metadata(entry, id)
		if list.item_count == 0:
			list.add_item("Nenhum Comandante encontrado.")
			list.set_item_disabled(0, true)
	search.text_changed.connect(filter)
	filter.call("")
	_open_modal(panel, false)


func _fits_replacement_commander(card_id: String, commander_id: String) -> bool:
	return DeckDB.commander_card_fits(card_id, commander_id, deck_format) and (
		not _grand_commander_mode() or DeckDB.card_name_key(card_id) != DeckDB.card_name_key(commander_id))


func _set_commander(id: String) -> void:
	var invalid := 0
	for card_id in _cards:
		var copies := int(_cards[card_id])
		if not _fits_replacement_commander(card_id, id):
			invalid += copies
		else:
			invalid += maxi(0, copies - DeckDB.commander_copy_limit(card_id, id, deck_format))
	var change := func():
		_commander = id
		_deck_domains = _commander_domains(id)
		for card_id in _cards.keys():
			if not _fits_replacement_commander(card_id, id):
				_cards.erase(card_id)
			else:
				_cards[card_id] = mini(int(_cards[card_id]), DeckDB.commander_copy_limit(card_id, id, deck_format))
		_dirty = true
		_show_editor()
	if invalid > 0:
		_confirm("Trocar Comandante?", "%d carta(s) ficarão fora das regras e serão removidas." % invalid, "TROCAR", change)
	else:
		change.call()


func _build_commander_header() -> Control:
	_commander_header = Panel.new()
	_commander_header.custom_minimum_size.y = 108
	_commander_header.clip_contents = true
	_populate_commander_header()
	return _commander_header


func _populate_commander_header() -> void:
	if not is_instance_valid(_commander_header):
		return
	var holder := _commander_header
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
	var has_commander := not _commander.is_empty()
	var bg := Color(0.06, 0.055, 0.085, 1.0)
	var accent := _leader_color(_commander, true)
	holder.add_theme_stylebox_override("panel", UITheme.box(bg, 10, Color(accent, 0.7), 2))
	var portrait := _leader_portrait(_commander, Vector2(_deck_panel_width() - 24, 108), bg, true)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(portrait)
	var card := CardDB.card(_commander) if has_commander else {}
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.position = Vector2(14, 11)
	info.size.x = _deck_panel_width() - (122 if has_commander else 66)
	holder.add_child(info)
	info.add_child(_lbl("COMANDANTE" if has_commander else "COMANDANTE PENDENTE", 15, UITheme.GOLD_LIGHT, "heavy"))
	if has_commander:
		var title := _lbl(String(card["name"]), 22, UITheme.GOLD_LIGHT, "title_bold")
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.add_theme_constant_override("outline_size", 5)
		title.add_theme_color_override("font_outline_color", Color.BLACK)
		info.add_child(title)
	var hint := _lbl("Domínio: %s" % CardDB.essence_names(card) if has_commander else
		"A primeira criatura Mítica ou Campeã adicionada vira seu Comandante.", 16, accent.lightened(0.4))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_constant_override("outline_size", 4)
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	info.add_child(hint)
	if not has_commander:
		return
	var actions := VBoxContainer.new()
	actions.position = Vector2(_deck_panel_width() - 117, 10)
	actions.size.x = 78
	actions.add_theme_constant_override("separation", 4)
	for button in [
		_btn("VER", func(): _inspect(_commander), false, 14),
		_btn("TROCAR", func(): _pick_commander("TROCAR O COMANDANTE", _set_commander), false, 14),
	]:
		button.custom_minimum_size = Vector2(78, 33)
		actions.add_child(button)
	holder.add_child(actions)


func _autofill_commander() -> void:
	if _commander.is_empty():
		_toast("Adicione uma criatura Mítica ou Campeã para definir o Comandante primeiro.", WARN)
		return
	var missing := _commander_deck_size() - _count_copies(_cards)
	if missing <= 0:
		_toast("O deck já tem as %d cartas de compra." % _commander_deck_size(), WARN)
		return
	var legal := _pool.filter(func(id: String) -> bool:
		return DeckDB.commander_card_fits(id, _commander, deck_format) and (
			deck_format != DeckDB.COMMANDER_FORMAT or id != DeckDB.FRAGMENT_CARD_ID or _cards.has(id)))
	var slots := [11, 16, 16, 13, 11, 7] if deck_format == DeckDB.XG_COMMANDER_FORMAT else ([7, 10, 11, 9, 8, 6] if _grand_commander_mode() else [5, 9, 9, 7, 5, 4])
	for id in _cards:
		if DeckDB.is_provision(id):
			continue
		var slot := clampi(int(CardDB.card(id).get("cost", 1)), 1, slots.size()) - 1
		slots[slot] -= int(_cards[id])
	var added := 0
	legal.shuffle()
	if _grand_commander_mode():
		var provisions := legal.filter(DeckDB.is_provision)
		legal = legal.filter(func(id: String) -> bool: return not DeckDB.is_provision(id))
		if provisions.is_empty():
			_toast("Nenhuma Provisão compatível com o Comandante ainda.", WARN)
			return
		var provision_total := DeckDB.provision_count(_cards)
		var target_provisions := 15 if deck_format == DeckDB.XG_COMMANDER_FORMAT else 8
		var provisions_to_add := mini(maxi(0, target_provisions - provision_total), missing)
		if provision_total + provisions_to_add < DeckDB.min_provisions(deck_format):
			_toast("Libere espaço no deck para completar o mínimo de %d Provisões." % DeckDB.min_provisions(deck_format), WARN)
			return
		for i in range(provisions_to_add):
			var id: String = provisions[i % provisions.size()]
			_cards[id] = int(_cards.get(id, 0)) + 1
			added += 1
	# Place curve-appropriate additions first, then use the remaining legal copies if a bucket is sparse.
	for use_curve in [true, false]:
		for round_index in range(_commander_max_copies()):
			for id in legal:
				if added >= missing:
					break
				var slot := clampi(int(CardDB.card(id).get("cost", 1)), 1, slots.size()) - 1
				var current := int(_cards.get(id, 0))
				if current > round_index or current >= _copy_limit(id) or _commander_champion_cap_reached(id) or (use_curve and int(slots[slot]) <= 0):
					continue
				_cards[id] = current + 1
				slots[slot] -= 1
				added += 1
				if added >= missing:
					break
			if added >= missing:
				break
		if added >= missing:
			break
	if added > 0:
		_mark_dirty()
		_render_cards()
		_refresh_deck_panel()
	_toast("%d carta(s) adicionada(s)." % added, GOOD if added == missing else WARN)


# ================================================================ zoom (phones)

## How much to zoom so one logical pixel is at least COMFORT_CSS_PER_PIXEL on the real screen.
## 1.0 on a PC monitor; about 1.75 on a phone held sideways.
func _wanted_zoom() -> float:
	var visible_height := get_viewport().get_visible_rect().size.y
	if visible_height <= 0.0:
		return 1.0
	var screen_scale := maxf(1.0, DisplayServer.screen_get_scale())
	var css_per_pixel := float(get_window().size.y) / visible_height / screen_scale
	if css_per_pixel <= 0.0:
		return 1.0
	return clampf(COMFORT_CSS_PER_PIXEL / css_per_pixel, 1.0, MAX_ZOOM)

func _fit_stage() -> void:
	_stage.scale = Vector2.ONE * _ui_zoom
	_stage.position = Vector2.ZERO
	_stage.size = size / _ui_zoom

func _on_resized() -> void:
	var was_compact := _is_compact()
	var old_zoom := _ui_zoom
	_ui_zoom = _wanted_zoom()
	_fit_stage()
	if _modal != null and _modal.name == "BuilderFormatPicker":
		_close_modal()
	if _view != "edit" or is_equal_approx(old_zoom, _ui_zoom):
		return
	if was_compact != _is_compact():
		_rebuild_editor.call_deferred()
	else:
		_render_cards.call_deferred()

## Rebuilds the editor with the same deck (used when the screen switches between phone and PC layout).
func _rebuild_editor() -> void:
	if _view != "edit":
		return
	var was_dirty := _dirty
	_show_editor()
	_dirty = was_dirty

func _is_compact() -> bool:
	return _ui_zoom >= COMPACT_ZOOM

func _sidebar_width() -> float:
	return 250.0 if _is_compact() else 300.0

func _deck_panel_width() -> float:
	return 430.0 if _is_compact() else 500.0

## Cards stay about the same size on screen (a bit bigger on phones), whatever the zoom.
func _card_scale() -> float:
	return CARD_SCALE * (1.10 if _is_compact() else 1.08) / _ui_zoom

## Grows the cards (up to 7.5%) so whole columns fill the catalog width, leaving no gap at the right.
func _fitted_card_scale() -> float:
	var base := _card_scale()
	if _card_scroll == null or not is_instance_valid(_card_scroll):
		return base
	var width := _card_scroll.size.x - _card_scroll.get_v_scroll_bar().get_combined_minimum_size().x - 2.0
	if width <= 0.0:
		return base
	var columns := maxi(1, floori((width + GRID_GAP) / (CardView.BASE.x * base + GRID_GAP)))
	var filling := ((width + GRID_GAP) / columns - GRID_GAP) / CardView.BASE.x
	return minf(filling, base * 1.075)

func _on_catalog_resized() -> void:
	if not is_equal_approx(_fitted_card_scale(), _tile_scale):
		_render_cards.call_deferred()

# ================================================================ helpers

static func _lbl(text: String, font_size: int, color: Color, kind := "bold") -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_override("font", UITheme.font(kind))
	return label

static func _btn(text: String, on_press: Callable, primary := false, font_size := 16) -> Button:
	var button := Button.new()
	button.text = text
	if primary:
		button.theme_type_variation = "PrimaryButton"
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(func():
		Sfx.play("ui_click")
		on_press.call())
	return button

static func _margin(horizontal: int, vertical: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", horizontal)
	margin.add_theme_constant_override("margin_right", horizontal)
	margin.add_theme_constant_override("margin_top", vertical)
	margin.add_theme_constant_override("margin_bottom", vertical)
	return margin

static func _essence_color(essence_id: String) -> Color:
	return Color(String(CardDB.essence(essence_id).get("color", "#8a8f98")))

static func _leader_color(leader_id: String, commander := false) -> Color:
	if leader_id == "":
		return Color("#8a8f98")
	var domains := CardDB.essences_of(CardDB.card(leader_id)) if commander else CardDB.leader_essences(CardDB.leader(leader_id))
	return _essence_color(String(domains[0])) if not domains.is_empty() else Color("#8a8f98")

static func _top_crop(tex: Texture2D, window: Vector2, focus := 0.06) -> Texture2D:
	if tex == null:
		return null
	var ts := tex.get_size()
	var crop_h := minf(ts.y, ts.x * window.y / window.x)
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(0, (ts.y - crop_h) * focus, ts.x, crop_h)
	return atlas

## The Leader's portrait cropped to `window`, with its lower half melting into `bg`.
static func _leader_portrait(leader_id: String, window: Vector2, bg: Color, commander := false) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = window
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if leader_id != "":
		var ld: Dictionary = CardDB.card(leader_id) if commander else CardDB.leader(leader_id)
		var art := TextureRect.new()
		var art_path := String(ld.get("art", ""))
		var texture := CardView.thumbnail(art_path) if commander else CardView.texture(art_path)
		art.texture = _top_crop(texture, window, float(ld.get("art_focus", 0.06)))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(art)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(bg, 0.0), Color(bg, 1.0)])
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill_from = Vector2(0, 0.35)
	fade.fill_to = Vector2(0, 1)
	var veil := TextureRect.new()
	veil.texture = fade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(veil)
	return holder

func _clear_content() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_tiles.clear()
	_list_rows.clear()
	_view_buttons.clear()
	_deck_view_reports.clear()
	_meters.clear()
	_type_labels.clear()

func _toast(text: String, color := UITheme.GOLD_LIGHT) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.07, 0.06, 0.1, 0.96), 10, Color(color, 0.8), 2, 12))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := _lbl(text, 19, color)
	label.custom_minimum_size = Vector2(0, 0)
	panel.add_child(label)
	_toast_layer.add_child(panel)
	var tween := panel.create_tween()
	tween.tween_interval(3.2)
	tween.tween_property(panel, "modulate:a", 0.0, 0.4)
	tween.tween_callback(panel.queue_free)

# ================================================================ modals

func _open_modal(body: Control, close_on_backdrop := true) -> void:
	_close_modal()
	_modal = Control.new()
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	if close_on_backdrop:
		shade.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed:
				_close_modal())
	_modal.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(body)
	_modal.add_child(center)
	_modal_layer.add_child(_modal)

func _close_modal() -> void:
	if _modal == null:
		return
	var old := _modal
	_modal = null
	old.queue_free()

func _confirm(title: String, text: String, ok_text: String, on_ok: Callable) -> void:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(_lbl(title, 26, UITheme.GOLD_LIGHT, "title_bold"))
	var body := _lbl(text, 18, UITheme.TEXT, "body")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(460, 0)
	box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	row.add_child(_btn("CANCELAR", _close_modal))
	row.add_child(_btn(ok_text, func():
		_close_modal()
		on_ok.call(), true))
	box.add_child(row)
	_open_modal(panel)

## Leader (and optionally a ready-made deck to start from) chooser. `on_pick(leader_id, template_id)`.
func _pick_leader(title: String, with_templates: bool, on_pick: Callable, on_cancel := Callable()) -> void:
	var panel := PanelContainer.new()
	var width := minf(_stage.size.x - 120.0, 1320.0)
	var height := minf(_stage.size.y - 100.0, 860.0)
	panel.custom_minimum_size = Vector2(width, height)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_lbl(title, 28, UITheme.GOLD_LIGHT, "title_bold"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 14)
	scroll.add_child(inner)
	var leader_ids: Array = DeckDB.visible_leader_ids()
	leader_ids.sort_custom(
		func(a, b): return String(CardDB.leader(String(a))["name"]).naturalnocasecmp_to(String(CardDB.leader(String(b))["name"])) < 0,
	)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 14)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(flow)
	for leader_id in leader_ids:
		flow.add_child(_leader_tile(String(leader_id), func():
			_close_modal()
			on_pick.call(String(leader_id), "")))
	if with_templates:
		inner.add_child(_lbl("OU PARTA DE UM DECK PRONTO", 18, Color(UITheme.GOLD, 0.8), "title"))
		var template_flow := HFlowContainer.new()
		template_flow.add_theme_constant_override("h_separation", 10)
		template_flow.add_theme_constant_override("v_separation", 10)
		template_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_child(template_flow)
		for deck_id in DeckDB.available_ids():
			var template: Dictionary = DeckDB.get_deck(deck_id)
			var template_banned := DeckDB.is_deck_banned(deck_id)
			var template_button := _btn(String(template["name"]), func():
				if template_banned:
					_toast(BANNED_MESSAGE, BAD)
					return
				_close_modal()
				on_pick.call(String(template["leader"]), deck_id), false, 16)
			if template_banned:
				template_button.clip_contents = true
				BannedRibbonScript.attach(template_button)
			template_button.tooltip_text = "%s — %s" % [
				CardDB.leader(String(template["leader"]))["name"],
				String(template.get("description", "")),
			]
			template_flow.add_child(template_button)
	var cancel_row := HBoxContainer.new()
	cancel_row.alignment = BoxContainer.ALIGNMENT_END
	cancel_row.add_child(_btn("CANCELAR", func():
		_close_modal()
		if on_cancel.is_valid():
			on_cancel.call()))
	box.add_child(cancel_row)
	_open_modal(panel, false)

func _leader_tile(leader_id: String, on_click: Callable) -> Control:
	var ld: Dictionary = CardDB.leader(leader_id)
	var color := _leader_color(leader_id)
	var bg := Color(0.06, 0.055, 0.085, 0.96)
	var tile := Panel.new()
	tile.custom_minimum_size = LEADER_TILE
	tile.clip_contents = true
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.add_theme_stylebox_override("panel", UITheme.box(bg, 12, Color(color, 0.6), 2, 6))
	var portrait := _leader_portrait(leader_id, Vector2(LEADER_TILE.x - 8, LEADER_TILE.y * 0.68), bg)
	portrait.position = Vector2(4, 4)
	portrait.size = Vector2(LEADER_TILE.x - 8, LEADER_TILE.y * 0.68)
	tile.add_child(portrait)
	var name_label := _lbl(String(ld["name"]), 20, UITheme.GOLD_LIGHT, "title_bold")
	name_label.position = Vector2(6, LEADER_TILE.y - 62)
	name_label.size = Vector2(LEADER_TILE.x - 12, 28)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tile.add_child(name_label)
	var domains := _lbl(CardDB.leader_essence_names(ld), 15, color.lightened(0.35))
	domains.position = Vector2(6, LEADER_TILE.y - 32)
	domains.size = Vector2(LEADER_TILE.x - 12, 22)
	domains.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	domains.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tile.add_child(domains)
	tile.tooltip_text = "%s\n%s" % [ld["name"], String(ld.get("ability", {}).get("text", ""))]
	var banned := DeckDB.is_leader_banned(leader_id)
	if banned:
		BannedRibbonScript.attach(tile)
	tile.mouse_entered.connect(func(): tile.modulate = Color(1.12, 1.12, 1.12))
	tile.mouse_exited.connect(func(): tile.modulate = Color.WHITE)
	tile.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("ui_click")
			if banned:
				_toast(BANNED_MESSAGE, BAD)
				return
			on_click.call())
	return tile

func _inspect(card_id: String) -> void:
	_close_inspect()
	_inspect_overlay = ColorRect.new()
	_inspect_overlay.color = Color(0, 0, 0, 0.82)
	_inspect_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inspect_overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_close_inspect())
	add_child(_inspect_overlay) # outside the zoomed stage: the big card already sizes itself to the screen
	var face_builder := Callable()
	var card_rules := _format_printed_override(card_id)
	if ucla35_mode:
		face_builder = func(card_scale: float) -> CardView:
			var face := CardView.new().setup(card_id, card_rules, card_scale)
			face.ucla35_stat_badges = true
			return face
	CardOverlay.build(_inspect_overlay, size.x, card_id, card_rules, -1, "", 0, {}, _commander_mode(), true, face_builder)

func _format_printed_override(card_id: String) -> Dictionary:
	if ucla35_mode and ucla35_format == Opening35.FORMATION_FORMAT:
		var card := CardDB.card(card_id)
		var rules := FormatText35.rules_text(card.merged({"id":card_id},true),ucla35_format)
		if rules != String(card.get("text","")):
			return {"over":{"text":rules}}
	return {}

func _close_inspect() -> void:
	if _inspect_overlay == null:
		return
	var old := _inspect_overlay
	_inspect_overlay = null
	old.queue_free()

# ================================================================ list view

func _show_list() -> void:
	_view = "list"
	_close_inspect()
	_close_modal()
	_clear_content()
	_list_signature = _signature()
	var margin := _margin(36, 24)
	_content.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	header.add_child(_btn("‹ MENU", _back, false, 18))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var heading := _lbl("MEUS DECKS", 40, UITheme.GOLD_LIGHT, "title_bold")
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(heading)
	var subtitle := _lbl("Monte, edite e guarde suas listas.", 18, Color("#b3aabd"), "body")
	subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(subtitle)
	header.add_child(titles)
	var decks := store.list()
	header.add_child(_build_deck_capacity(decks.size(), store.deck_limit()))
	var import_code := _btn("IMPORTAR CÓDIGO", _open_import_code, false, 16)
	import_code.tooltip_text = "Importar um deck pelo código"
	import_code.clip_text = true
	import_code.custom_minimum_size.x = 144.0
	header.add_child(import_code)
	header.resized.connect(func():
		var compact := header.size.x < 700.0
		heading.add_theme_font_size_override("font_size", 26 if compact else 40)
		import_code.text = "IMPORTAR" if compact else "IMPORTAR CÓDIGO"
		import_code.custom_minimum_size.x = 112.0 if compact else 160.0
		subtitle.text = "Suas listas de jogo." if compact else "Monte, edite e guarde suas listas.")
	page.add_child(header)
	if show_format_toggle:
		page.add_child(_build_format_selector())
	page.add_child(_build_banner())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 20)
	flow.add_theme_constant_override("v_separation", 20)
	scroll.add_child(flow)
	flow.add_child(_new_deck_tile())
	for deck in decks:
		flow.add_child(_deck_tile(deck))

func _build_deck_capacity(used: int, limit: int) -> Control:
	var stats := VBoxContainer.new()
	stats.name = "DeckCapacity"
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 5)
	var count := _lbl("%d / %d decks" % [used, limit], 18, UITheme.GOLD_LIGHT, "bold")
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_child(count)
	var meter := ProgressBar.new()
	meter.custom_minimum_size = Vector2(92.0, 3.0)
	meter.max_value = maxi(1, limit)
	meter.value = used
	meter.show_percentage = false
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("background", UITheme.box(Color("#332a3b"), 2))
	meter.add_theme_stylebox_override("fill", UITheme.box(Color("#d4aa65"), 2))
	stats.add_child(meter)
	return stats


func _build_format_selector() -> Control:
	var row := HBoxContainer.new()
	row.name = "FormatSelector"
	var selector := _format_tab(deck_format, true)
	selector.name = "CurrentDeckFormat"
	selector.custom_minimum_size.x = 360.0
	selector.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(selector)
	return row


func _open_builder_format_picker(anchor: Button) -> void:
	if _modal != null and _modal.name == "BuilderFormatPicker":
		_close_modal()
		return
	_close_modal()
	_modal = Control.new()
	_modal.name = "BuilderFormatPicker"
	_modal_layer.add_child(_modal)
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.tree_exited.connect(func():
		if is_instance_valid(anchor) and anchor.is_inside_tree():
			anchor.grab_focus())

	var dismiss := Button.new()
	dismiss.flat = true
	dismiss.focus_mode = Control.FOCUS_NONE
	dismiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dismiss.pressed.connect(_close_modal)
	_modal.add_child(dismiss)

	var popup := PanelContainer.new()
	popup.name = "FormatOptions"
	var shell := UITheme.box(Color("#100f18"), 12, Color("#52465f"), 1, 12)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		shell.set_content_margin(side, 7.0)
	popup.add_theme_stylebox_override("panel", shell)
	_modal.add_child(popup)
	var anchor_pos := _stage.get_global_transform().affine_inverse() * anchor.global_position
	var popup_width := minf(maxf(anchor.size.x, 415.0), _stage.size.x - 32.0)
	var below := _stage.size.y - anchor_pos.y - anchor.size.y - 24.0
	var above := anchor_pos.y - 24.0
	var height := minf(float(DeckDB.FORMATS.size() * 76 + 50), maxf(112.0, maxf(below, above)))
	var place_below := below >= height or below >= above
	popup.position = Vector2(
		clampf(anchor_pos.x, 16.0, maxf(16.0, _stage.size.x - popup_width - 16.0)),
		maxf(8.0, anchor_pos.y + anchor.size.y + 8.0 if place_below else anchor_pos.y - height - 8.0))
	popup.size = Vector2(popup_width, height)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 5)
	popup.add_child(layout)
	var heading := _lbl("FORMATO DE JOGO", 16, UITheme.GOLD_LIGHT, "title_bold")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.custom_minimum_size.y = 24.0
	layout.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.name = "FormatScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	layout.add_child(scroll)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 7)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(options)
	var buttons: Array[Button] = []
	for format: String in DeckDB.FORMATS:
		var choice := _format_tab(format)
		options.add_child(choice)
		buttons.append(choice)
		if format == deck_format:
			choice.grab_focus.call_deferred()
	for i in buttons.size():
		var previous := buttons[posmod(i - 1, buttons.size())]
		var next := buttons[(i + 1) % buttons.size()]
		buttons[i].focus_neighbor_top = buttons[i].get_path_to(previous)
		buttons[i].focus_previous = buttons[i].get_path_to(previous)
		buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(next)
		buttons[i].focus_next = buttons[i].get_path_to(next)


func _format_tab(format: String, opens_picker := false) -> Button:
	var active := format == deck_format
	var accent := DeckFormatSealScript.accent_for(format)
	var title := DeckDB.format_label(format)
	var meta := "%d cartas + Encarnação" % DeckDB.DECK_SIZE
	if DeckDB.is_commander_format(format):
		meta = "%d cartas + Comandante" % DeckDB.commander_deck_size(format)

	var button := Button.new()
	button.text = title
	button.pressed.connect(func():
		Sfx.play("ui_click")
		if opens_picker:
			_open_builder_format_picker(button)
		else:
			_close_modal()
			_pick_format(format))
	button.name = format
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 69)
	button.clip_text = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var base := Color("#191722")
	var fill := base.lerp(accent, 0.13) if active else base
	var border := accent.darkened(0.34) if active else Color("#332d3e")
	button.add_theme_stylebox_override("normal", UITheme.box(fill, 8, border))
	button.add_theme_stylebox_override("hover", UITheme.box(fill.lerp(accent, 0.07), 8, accent.darkened(0.27)))
	button.add_theme_stylebox_override("pressed", UITheme.box(fill.lerp(accent, 0.20), 8, accent))
	button.add_theme_stylebox_override("hover_pressed", UITheme.box(fill.lerp(accent, 0.20), 8, accent))
	button.add_theme_stylebox_override("focus", UITheme.box(Color.TRANSPARENT, 8, Color("#fff0b8"), 2))
	# Let the native Button retain its spoken title and input behavior; draw the two-line content separately.
	for color_key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_outline_color"]:
		button.add_theme_color_override(color_key, Color.TRANSPARENT)
	button.tooltip_text = ("Alterar formato de jogo"+ "\n" if opens_picker else "") + _format_tab_tooltip(format, title, meta, active)

	var glyph := DeckFormatSealScript.make(format, active)
	glyph.position = Vector2(15, 14)
	button.add_child(glyph)
	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_theme_constant_override("separation", 1)
	button.add_child(copy)
	var name_label := _lbl(title, 25, Color("#fff3db") if active else Color("#e4dfeb"), "title_bold")
	var meta_label := _lbl(meta, 17, Color("#d6cfe0") if active else Color("#b3aabd"), "body")
	for line: Label in [name_label, meta_label]:
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.add_child(line)
	button.resized.connect(func():
		var compact := button.size.x < 285.0
		var inset := 13.0 if compact else 67.0
		glyph.scale = Vector2.ONE * (0.64 if compact else 1.0)
		glyph.position = Vector2(12, 5) if compact else Vector2(15, 14)
		copy.position = Vector2(inset + (29.0 if compact else 0.0), 10.0)
		copy.size.x = maxf(0.0, button.size.x - copy.position.x - (42.0 if opens_picker else (20.0 if active else 10.0)))
		var face := UITheme.font("bold" if compact else "title_bold")
		var type_size := 21 if compact else 25
		while type_size > 14 and face.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, type_size).x > copy.size.x:
			type_size -= 1
		# At phone width it is better to keep the full title than spend a third of the tile on its seal.
		if button.size.x < 200.0 or (compact and type_size <= 16):
			glyph.visible = false
			copy.position.x = inset
			copy.size.x = maxf(0.0, button.size.x - inset - (20.0 if active else 10.0))
			type_size = 17 if button.size.x < 200.0 else 20
			while type_size > 13 and face.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, type_size).x > copy.size.x:
				type_size -= 1
		else:
			glyph.visible = true
		if compact:
			copy.position.y = 15.0
			glyph.position.y = 12.0
		name_label.add_theme_font_override("font", face)
		name_label.add_theme_font_size_override("font_size", type_size)
		meta_label.add_theme_font_size_override("font_size", 14 if compact else 17))
	if opens_picker:
		HubGlyphIconScript.attach_to_button(button, HubGlyphIconScript.Kind.ARROW_DOWN, 16.0, accent, "right", 16.0)
	if active:
		button.draw.connect(func():
			if not opens_picker:
				var x := button.size.x - 14.0
				button.draw_colored_polygon(PackedVector2Array([Vector2(x, 10), Vector2(x + 4, 14), Vector2(x, 18), Vector2(x - 4, 14)]), accent)
			button.draw_rect(Rect2(14.0, button.size.y - 3.0, button.size.x - 28.0, 2.0), accent))
	return button


static func _format_tab_tooltip(format: String, title: String, meta: String, active: bool) -> String:
	var heading := title + (" · em exibição" if active else "")
	if not DeckDB.is_commander_format(format):
		return "%s\n%s · até %d cópias por carta (salvo restrições)." % [heading, meta, DeckDB.MAX_COPIES]
	var rule := "Até %d cópias por carta (salvo restrições)." % DeckDB.commander_max_copies(format)
	if DeckDB.is_provision_format(format):
		rule = "%d–%d Provisões; demais, uma por nome." % [DeckDB.min_provisions(format), DeckDB.max_provisions(format)]
	return "%s\n%s · %d de Vida inicial\n%s\n%s" % [
		heading, meta, DeckDB.commander_starting_hp(format), rule, "\n".join([DeckDB.mill_format_note(format), DeckDB.fixed_heal_format_note(format)])]


func _signature() -> String:
	var parts: Array[String] = [str(store.is_cloud()), store.account_name(), str(store.local_decks().size())]
	if ucla35_mode:
		parts.append(String(store.get("cloud_status")))
	for deck in store.list():
		parts.append("%s@%s" % [deck["id"], deck["updated_at"]])
	return "|".join(parts)

func _build_banner() -> Control:
	if ucla35_mode and ucla35_format == Opening35.FORMATION_FORMAT:
		return _note("50 cartas; até 4 por carta (2 por Campeã) e até 30 Elites. Seus decks deste formato ficam neste dispositivo.", INFO, "Batalha de Formação")
	if ucla35_mode and store.is_cloud():
		var status := String(store.get("cloud_status"))
		if status == "loading":
			return _note("Carregando apenas os decks do UCLA 3.5.", INFO, "Conta Google")
		if status == "error":
			var row := HBoxContainer.new()
			var note := _note(String(store.get("cloud_error"))+" Seus decks locais não foram alterados.",WARN,"Conta Google")
			note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(note)
			row.add_child(_btn("TENTAR DE NOVO",func(): store.call("refresh_cloud"),false))
			return row
	var cloud := store.is_cloud()
	var accent := GOOD if cloud else WARN
	var panel := PanelContainer.new()
	var style := UITheme.box(Color(accent, 0.09), 10, Color(accent, 0.42))
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var auth := get_node_or_null("/root/SupabaseAuth")
	if cloud:
		texts.add_child(_lbl("Conta Google: %s" % store.account_name(), 20, GOOD))
		texts.add_child(_lbl("24 espaços exclusivos do UCLA 3.5. Seus decks do UCLA 1 não aparecem aqui." if ucla35_mode else "Seus decks ficam salvos na nuvem e acompanham você em qualquer aparelho.", 16, UITheme.TEXT_DIM, "body"))
		var local_count: int = store.pending_local_imports().size() if ucla35_mode else store.local_decks().size()
		if local_count > 0:
			var import := _btn(("%s %d DECK%s DESTE DISPOSITIVO" % ["COPIAR" if ucla35_mode else "IMPORTAR", local_count, "" if local_count == 1 else "S"]), func():
				_toast("Importando seus decks para a conta…", INFO)
				store.import_local_decks(), true)
			if ucla35_mode:
				var actions := VBoxContainer.new()
				row.add_child(actions)
				actions.add_child(import)
				var dismiss := _btn("OCULTAR AVISO", func(): store.dismiss_local_imports(), false, 14)
				dismiss.tooltip_text = "Oculta o aviso nesta conta e neste dispositivo. Não exclui decks."
				dismiss.disabled = store.busy
				import.disabled = store.busy
				actions.add_child(dismiss)
			else:
				row.add_child(import)
	else:
		texts.add_child(_lbl("Modo convidado", 20, WARN))
		texts.add_child(
			_lbl(("Seus decks ficam salvos só neste dispositivo. Entre com Google para guardá-los na nuvem (e trazer "
				+ "os que já criou).") if not ucla35_mode else "20 cartas, até duas cópias por carta (uma por Campeã), até 12 Elites e dois domínios. Entre com Google para usar os 24 espaços do UCLA 3.5 na nuvem.", 16, UITheme.TEXT_DIM, "body"),
		)
		if auth != null and auth.is_session_checked():
			row.add_child(_btn("ENTRAR COM GOOGLE", func():
				auth.sign_in_with_google(), true))
	for line: Label in texts.get_children():
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return panel

func _classify(leader: String, cards: Dictionary, incarnation_id := "", domain_selection: Variant = null) -> Dictionary:
	if leader == "":
		return {"status": "illegal", "errors": ["O Líder deste deck não existe mais. Abra o deck para escolher outro."]}
	var errors := DeckDB.validate_cards(leader, cards, incarnation_id, domain_selection)
	var total: int = DeckDB.stats(leader, cards, incarnation_id, domain_selection)["total"]
	var hard := errors.filter(func(message: String) -> bool:
		var size_problem := message.begins_with("deck tem ") and total < DeckDB.required_deck_size(cards)
		return not size_problem and not message.begins_with("o deck precisa de exatamente 1 Encarnação") and message != DeckDB.DECK_DOMAIN_REQUIRED)
	var status := "legal"
	if not hard.is_empty():
		status = "illegal"
	elif not errors.is_empty():
		status = "draft"
	return {"status": status, "errors": errors}

func _humanize(message: String) -> String:
	var result := message
	var colon := result.find(": ")
	if colon > 0 and CardDB.data()["cards"].has(result.left(colon)):
		result = String(CardDB.card(result.left(colon))["name"]) + result.substr(colon)
	if result.ends_with(")"):
		var open := result.rfind("(")
		if open >= 0:
			var inner := result.substr(open + 1, result.length() - open - 2)
			if CardDB.data()["cards"].has(inner):
				result = result.left(open) + "(" + String(CardDB.card(inner)["name"]) + ")"
	return result

func _deck_tile(deck: Dictionary) -> Control:
	var commander_mode := _commander_mode()
	var leader := String(deck.get("commander", "") if commander_mode else deck["leader"])
	var portrait_id := String(deck.get("featured", "")) if ucla35_mode else leader
	var color := _leader_color(portrait_id, commander_mode or ucla35_mode)
	var bg := Color(0.06, 0.055, 0.085, 0.96)
	var verdict := _classify_35(deck["cards"], deck.get("domains", [])) if ucla35_mode else (_classify_commander(deck) if commander_mode else _classify(leader, deck["cards"], String(deck.get("incarnation_id", "")), DeckDB.domain_selection_in(deck)))
	var status: String = verdict["status"]
	var status_color := GOOD if status == "legal" else (WARN if status == "draft" else BAD)
	var tile := Panel.new()
	tile.custom_minimum_size = DECK_TILE
	tile.clip_contents = true
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.add_theme_stylebox_override("panel", UITheme.box(bg, 12, Color(color, 0.6), 2, 8))
	var art_h := 150.0
	var portrait := _leader_portrait(portrait_id, Vector2(DECK_TILE.x - 8, art_h), bg, commander_mode or ucla35_mode)
	portrait.position = Vector2(4, 4)
	portrait.size = Vector2(DECK_TILE.x - 8, art_h)
	tile.add_child(portrait)

	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UITheme.box(Color(status_color.darkened(0.55), 0.95), 8, status_color, 2))
	badge.add_child(
		_lbl({"legal": "LEGAL", "draft": "INCOMPLETO", "illegal": "ILEGAL"}[status], 14, status_color.lightened(0.3), "heavy"),
	)
	badge.position = Vector2(12, 12)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(badge)

	var name_label := _lbl(String(deck["name"]), 22, UITheme.GOLD_LIGHT, "title_bold")
	name_label.position = Vector2(12, art_h - 22)
	name_label.size = Vector2(DECK_TILE.x - 24, 32)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(name_label)
	var drawn: int = _count_copies(deck["cards"]) if commander_mode or ucla35_mode else (DeckDB.stats(leader, deck["cards"], String(deck.get("incarnation_id", "")))["total"] if leader != "" else 0)
	var required: int = Opening35.deck_size(ucla35_format) if ucla35_mode else (DeckDB.commander_deck_size(deck_format, deck["cards"]) if commander_mode else DeckDB.required_deck_size(deck["cards"]))
	var leader_line := "%d/%d cartas" % [drawn, required]
	if commander_mode and leader != "":
		leader_line += " + Comandante"
	if leader != "":
		var hero := CardDB.card(leader) if commander_mode else CardDB.leader(leader)
		DeckLeaderTooltipScript.attach(tile, String(hero["name"]))
	var leader_row := HBoxContainer.new()
	leader_row.add_theme_constant_override("separation", 4)
	leader_row.position = Vector2(12, art_h + 8)
	leader_row.size = Vector2(DECK_TILE.x - 24, 28)
	leader_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sub := _lbl(leader_line, 16, color.lightened(0.35))
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leader_row.add_child(sub)
	var domain_row := DomainIconRowScript.new().setup(
		deck.get("domains", []) if ucla35_mode else (_commander_domains(leader) if commander_mode else DeckDB.domains_in(leader, deck["cards"], String(deck.get("incarnation_id", "")), DeckDB.domain_selection_in(deck))),
		23.0,
		2,
	)
	domain_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	leader_row.add_child(domain_row)
	tile.add_child(leader_row)
	var note_text := "Pronto para jogar." if status == "legal" else _humanize(String(verdict["errors"][0]))
	if not (deck["problems"] as Array).is_empty():
		note_text = String(deck["problems"][0])
	var note := _lbl(note_text, 14, status_color.lightened(0.15), "body")
	note.position = Vector2(12, art_h + 38)
	note.size = Vector2(DECK_TILE.x - 24, 40)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.max_lines_visible = 2
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(note)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	buttons.position = Vector2(10, DECK_TILE.y - 52)
	buttons.size = Vector2(DECK_TILE.x - 20, 42)
	var edit := _btn("EDITAR", func(): _open_editor(deck), true, 15)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(edit)
	buttons.add_child(_btn("DUPLICAR", func(): _duplicate(deck), false, 14))
	buttons.add_child(_btn("EXCLUIR", func(): _ask_delete(deck), false, 14))
	tile.add_child(buttons)
	if not ucla35_mode and ((not commander_mode and leader != "" and DeckDB.is_leader_banned(leader)) \
			or (commander_mode and DeckDB.is_card_banned(leader)) \
			or (not commander_mode and DeckDB.is_card_banned(DeckDB.resolved_incarnation_id(leader, String(deck.get("incarnation_id", ""))))) or DeckDB.has_banned_card(deck.get("cards", {}))):
		BannedRibbonScript.attach(tile)
	tile.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if DeckLeaderTooltipScript.consume_tap(tile):
				return
			Sfx.play("ui_click")
			_open_editor(deck))
	return tile

func _new_deck_tile() -> Control:
	var tile := Panel.new()
	tile.custom_minimum_size = DECK_TILE
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.GOLD, 0.05), 12, Color(UITheme.GOLD, 0.5), 2, 4))
	var plus := _lbl("+", 96, Color(UITheme.GOLD_LIGHT, 0.7), "title_bold")
	plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plus.offset_bottom = -30
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(plus)
	var caption := _lbl("NOVO DECK", 24, UITheme.GOLD_LIGHT, "title_bold")
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -80
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(caption)
	tile.mouse_entered.connect(func(): tile.modulate = Color(1.12, 1.12, 1.12))
	tile.mouse_exited.connect(func(): tile.modulate = Color.WHITE)
	tile.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("ui_click")
			_new_deck())
	return tile

func _new_deck() -> void:
	if store.is_full():
		_toast("Limite de %d decks atingido. Exclua algum para criar outro." % store.deck_limit(), WARN)
		return
	if ucla35_mode:
		_open_editor({"id":"","name":"Novo deck","cards":{},"domains":[]})
		return
	if _commander_mode():
		_open_editor({"id": "", "name": "Novo deck", "commander": "", "cards": {}})
		return
	_pick_leader("NOVO DECK — ESCOLHA O LÍDER", true, func(leader_id: String, template_id: String):
		var fresh := {
			"id": "",
			"name": "Novo deck",
			"description": "",
			"leader": leader_id,
			"incarnation_id": String(CardDB.leader(leader_id)["incarnation"]),
			"cards": {},
			"domains": DeckDB.fixed_domains(leader_id),
			"problems": [],
		}
		if template_id != "":
			var template: Dictionary = DeckDB.get_deck(template_id)
			fresh["name"] = "Meu " + String(template["name"])
			fresh["description"] = String(template.get("description", ""))
			fresh["incarnation_id"] = String(template.get("incarnation_id", CardDB.leader(leader_id)["incarnation"]))
			fresh["cards"] = (template["cards"] as Dictionary).duplicate()
			fresh["domains"] = DeckDB.domains_in(leader_id, fresh["cards"], fresh["incarnation_id"], DeckDB.domain_selection_in(template))
		_open_editor(fresh, template_id != ""))

func _duplicate(deck: Dictionary) -> void:
	if store.is_full():
		_toast("Limite de %d decks atingido." % store.deck_limit(), WARN)
		return
	var copy_name := ("Cópia de " + String(deck["name"])).left(DeckStore.MAX_NAME)
	if ucla35_mode:
		store.save_deck("", copy_name, "", deck["cards"], String(deck.get("description", "")), "", deck.get("domains", []))
		return
	if _commander_mode():
		store.save_commander_deck("", copy_name, String(deck.get("commander", "")), deck["cards"], String(deck.get("description", "")))
		return
	store.save_deck(
		"",
		copy_name,
		deck["leader"],
		deck["cards"],
		deck["description"],
		String(deck.get("incarnation_id", "")),
	)

func _ask_delete(deck: Dictionary) -> void:
	_confirm(
		"Excluir deck",
		"Excluir \"%s\"? Isso não pode ser desfeito." % deck["name"],
		"EXCLUIR",
		func(): store.delete_deck(String(deck["id"])),
	)

# ================================================================ store events

func _on_store_changed() -> void:
	if ucla35_mode and _view == "edit" and _editing35_owner != String(store.call("_identity")):
		_saving = false
		_show_list()
		_toast("A conta mudou. A lista anterior foi fechada.",WARN)
		return
	if _view == "list":
		if _signature() != _list_signature and _modal == null:
			_show_list()
	elif store.is_cloud() != _editing_cloud:
		_editing_cloud = store.is_cloud()
		_deck_id = ""
		_dirty = true
		_toast(
			"Seu destino mudou (%s). Salve de novo para guardar este deck."
			% ("conta Google" if _editing_cloud else "este dispositivo"),
			WARN,
		)
		_update_save_state()

func _on_saved(deck: Dictionary) -> void:
	if _view == "edit" and _saving:
		_saving = false
		_deck_id = String(deck["id"])
		_dirty = false
		_editing_cloud = bool(deck["cloud"])
		_toast("Deck salvo", GOOD)
		_update_save_state()
	elif _view == "list":
		_toast("Deck salvo", GOOD)

func _on_failed(message: String) -> void:
	_saving = false
	_toast(message, BAD)
	if _view == "edit":
		_update_save_state()

func _on_import_finished(imported: int, failed_count: int) -> void:
	if failed_count > 0:
		_toast(
			"%d deck%s importado%s; %d não foi possível importar (continuam neste dispositivo)." % [
				imported,
				"" if imported == 1 else "s",
				"" if imported == 1 else "s",
				failed_count,
			],
			WARN,
		)
	else:
		_toast(
			"%d deck%s importado%s para a sua conta." % [imported, "" if imported == 1 else "s", "" if imported == 1 else "s"],
			GOOD,
		)
	if _view == "list":
		_show_list()

# ================================================================ editor

func _open_editor(deck: Dictionary, start_dirty := false) -> void:
	_deck_id = String(deck["id"])
	_deck_name = String(deck["name"])
	_description = String(deck.get("description", ""))
	_leader = String(deck.get("leader", ""))
	_commander = String(deck.get("commander", "")) if _commander_mode() else ""
	_incarnation_id = "" if _commander_mode() else String(deck.get("incarnation_id", ""))
	_cards = (deck["cards"] as Dictionary).duplicate()
	if ucla35_mode:
		_deck_domains.assign(deck.get("domains", []))
	else:
		_deck_domains = _commander_domains(_commander) if _commander_mode() else DeckDB.resolve_deck_domains(_leader, _cards, DeckDB.domain_selection_in(deck), _incarnation_id)
	_dirty = start_dirty
	_saving = false
	_editing_cloud = store.is_cloud()
	if ucla35_mode:
		_editing35_owner = String(store.call("_identity"))
	_load_notes.clear()
	_assistant_enabled = false
	_assistant_profile = ""
	_assistant_focus = ""
	_assistant_prompted = _commander_mode() or ucla35_mode # The new deck opens straight into the editor.
	for problem in deck.get("problems", []):
		_load_notes.append(String(problem))
	if _commander_mode() or ucla35_mode:
		_show_editor()
		return
	if _leader == "":
		# the saved Leader no longer exists: a new one is needed before the editor can be built
		_pick_leader("ESCOLHA UM NOVO LÍDER PARA ESTE DECK", false, func(leader_id: String, _template: String): _set_leader(leader_id))
		return
	_ensure_incarnation()
	_show_editor()

func _ensure_incarnation() -> void:
	if _commander_mode():
		return
	_incarnation_id = DeckDB.resolved_incarnation_id(_leader, _incarnation_id)
	if int(_cards.get(_incarnation_id, 0)) <= 0:
		_cards[_incarnation_id] = 1

func _set_leader(leader_id: String) -> void:
	if DeckDB.is_leader_banned(leader_id):
		_toast(BANNED_MESSAGE, BAD)
		return
	var previous_incarnation := _incarnation_id
	_leader = leader_id
	_deck_domains = DeckDB.fixed_domains(leader_id)
	_incarnation_id = previous_incarnation if CardDB.is_incarnation_option(leader_id, previous_incarnation) else String(
		CardDB.leader(leader_id)["incarnation"],
	)
	_ensure_incarnation()
	_dirty = true
	_show_editor()

func _show_editor() -> void:
	_view = "edit"
	_close_inspect()
	_clear_content()
	catalog = CardCatalog.new(_grand_commander_mode(), true, _pool if ucla35_mode else null)
	catalog.sort_option = 1
	_page = 0
	var margin := _margin(10, 8) if _is_compact() else _margin(22, 18)
	_content.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10 if _is_compact() else 16)
	margin.add_child(row)
	row.add_child(_build_sidebar())
	row.add_child(_build_catalog())
	row.add_child(_build_deck_panel())
	_render_cards.call_deferred()
	_refresh_deck_panel()
	if not _assistant_prompted:
		_assistant_prompted = true
		_offer_deck_assistant.call_deferred()

func _build_sidebar() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(_sidebar_width(), 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	box.add_child(_lbl("CATÁLOGO", 26, UITheme.GOLD_LIGHT, "title_bold"))
	var help := _lbl(
		"Clique numa carta para adicioná-la. Botão direito (ou segurar) mostra os detalhes.",
		15,
		UITheme.TEXT_DIM,
		"body",
	)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(_sidebar_width() - 40, 0)
	help.visible = not _is_compact()
	box.add_child(help)
	catalog.build_controls(box, _sidebar_width() - 40, _restart_pages)
	return panel

func _build_catalog() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	_count_label = _lbl("", 20, UITheme.GOLD_LIGHT)
	_count_label.clip_text = true
	_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_count_label)
	_legal_toggle = CheckButton.new()
	_legal_toggle.text = "Só legais"
	_legal_toggle.add_theme_font_size_override("font_size", 18)
	_legal_toggle.button_pressed = true
	_legal_toggle.tooltip_text = ("Mostra Neutras e cartas que compartilham um domínio com o deck, "
		+ "respeitando o limite de Campeãs. Cartas que já estão no deck continuam aparecendo.")
	if _commander_mode():
		_legal_toggle.tooltip_text = "Antes de escolher o Comandante, mostra todo o catálogo. Depois, mostra Neutras e cartas que compartilham um domínio com ele."
	_legal_toggle.toggled.connect(func(_on: bool): _restart_pages())
	top.add_child(_legal_toggle)
	_prev_button = _btn("‹", func(): _change_page(-1), false, 24)
	_prev_button.custom_minimum_size = Vector2(52, 44)
	_prev_button.tooltip_text = "Página anterior"
	top.add_child(_prev_button)
	_page_label = _lbl("", 18, UITheme.TEXT_DIM)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.custom_minimum_size = Vector2(70, 0)
	top.add_child(_page_label)
	_next_button = _btn("›", func(): _change_page(1), false, 24)
	_next_button.custom_minimum_size = Vector2(52, 44)
	_next_button.tooltip_text = "Próxima página"
	top.add_child(_next_button)
	outer.add_child(top)
	_card_scroll = ScrollContainer.new()
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_card_scroll)
	_card_flow = HFlowContainer.new()
	_card_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_card_flow.last_wrap_alignment = FlowContainer.LAST_WRAP_ALIGNMENT_BEGIN
	_card_flow.add_theme_constant_override("h_separation", GRID_GAP)
	_card_flow.add_theme_constant_override("v_separation", GRID_GAP)
	_card_scroll.add_child(_card_flow)
	_card_scroll.resized.connect(_on_catalog_resized)
	return panel

func _restart_pages() -> void:
	_page = 0
	_render_cards()

func _change_page(delta: int) -> void:
	_page = maxi(0, _page + delta)
	_render_cards()
	_card_scroll.scroll_vertical = 0

func _visible_ids() -> Array[String]:
	var pool: Array = _pool
	if _legal_toggle != null and _legal_toggle.button_pressed:
		pool = _legally_addable(_pool)
	return catalog.filtered_ids(pool)

## The cards of `pool` that one more copy keeps legal (Champion limit and the domain rules), plus the
## ones already in the deck so they can still be adjusted.
func _legally_addable(pool: Array) -> Array:
	if ucla35_mode:
		return pool.filter(func(id: String): return _cards.has(id) or _deck_domains.is_empty() or not _outside_deck_domain(id))
	if _commander_mode():
		if _commander.is_empty():
			return pool
		return pool.filter(func(id: String) -> bool: return id == _commander or _cards.has(id) or DeckDB.commander_card_fits(id, _commander, deck_format))
	var totals := DeckDB.stats(_leader, _cards, _incarnation_id, _deck_domains)
	var domains := DeckDB.allowed_domains(_leader, _cards, _deck_domains, _incarnation_id)
	var elite_is_full: bool = totals["elite"] >= DeckDB.MAX_ELITE_CARDS
	var result: Array = []
	for card_id in pool:
		if int(_cards.get(card_id, 0)) > 0:
			result.append(card_id)
			continue
		if elite_is_full and DeckDB.counts_toward_elite_limit(_leader, card_id):
			continue
		if DeckDB.card_fits_domains(card_id, domains, _leader):
			result.append(card_id)
	return result

## Re-draws the catalog only when the deck change made some card appear or disappear from it.
func _refresh_catalog_if_changed() -> void:
	if _card_flow == null or not is_instance_valid(_card_flow) or not _legal_toggle.button_pressed:
		return
	if _visible_ids() != _rendered_ids:
		_render_cards()

func _render_cards() -> void:
	if _card_flow == null or not is_instance_valid(_card_flow):
		return
	for child in _card_flow.get_children():
		_card_flow.remove_child(child)
		child.queue_free()
	_tiles.clear()
	_tile_scale = _fitted_card_scale()
	var ids := _visible_ids()
	_rendered_ids = ids
	var total_pages := maxi(1, ceili(float(ids.size()) / PAGE_SIZE))
	_page = clampi(_page, 0, total_pages - 1)
	var first := _page * PAGE_SIZE
	var last := mini(first + PAGE_SIZE, ids.size())
	_count_label.text = "%d cartas" % ids.size() if _is_compact() else "%d de %d cartas" % [ids.size(), _pool.size()]
	_page_label.text = "%d / %d" % [_page + 1, total_pages]
	_prev_button.disabled = _page == 0
	_next_button.disabled = _page >= total_pages - 1
	for index in range(first, last):
		_card_flow.add_child(_card_tile(ids[index]))
	CardView.load_queued_arts()

func _card_tile(card_id: String) -> Control:
	var card_scale := _tile_scale
	var cell_w := CardView.BASE.x * card_scale
	var button_height := 40.0 if _is_compact() else 36.0
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(cell_w, CardView.BASE.y * card_scale + button_height + 8.0)
	var card := CardView.new().setup(card_id, _format_printed_override(card_id), card_scale)
	card.ucla35_stat_badges = ucla35_mode
	card.commander_rules = _commander_mode()
	card.set_process(false)
	card.tooltip_text = "%s\n%s" % [CardDB.card(card_id)["name"], card_id]
	card.left_clicked.connect(func(_view: CardView): _add_card(card_id))
	card.right_clicked.connect(func(_view: CardView): _inspect(card_id))
	holder.add_child(card)

	var frame := Panel.new()
	frame.position = Vector2.ZERO
	frame.size = card.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_box := UITheme.box(Color.TRANSPARENT, 8, UITheme.GOLD_LIGHT, 3)
	frame_box.bg_color = Color(UITheme.GOLD, 0.0)
	frame.add_theme_stylebox_override("panel", frame_box)
	holder.add_child(frame)
	if DeckDB.is_card_banned(card_id):
		BannedRibbonScript.attach(holder)

	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.04, 0.08, 0.94), 12, UITheme.GOLD_LIGHT, 2))
	var badge_label := _lbl("", 17, UITheme.GOLD_LIGHT, "heavy")
	badge.add_child(badge_label)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(badge)

	# compact: no counter (the badge shows copies/limit), the two buttons share the whole width
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 6)
	controls.position = Vector2(0, card.size.y + 6.0)
	controls.size = Vector2(cell_w, button_height)
	var minus := _btn("-", func(): _remove_card(card_id), false, 24)
	minus.custom_minimum_size = Vector2(44, button_height)
	minus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(minus)
	var counter := _lbl("", 19, UITheme.TEXT)
	counter.custom_minimum_size = Vector2(48, 0)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.visible = not _is_compact()
	controls.add_child(counter)
	var plus := _btn("+", func(): _add_card(card_id), false, 24)
	plus.custom_minimum_size = Vector2(44, button_height)
	plus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(plus)
	holder.add_child(controls)
	_tiles[card_id] = {
		"frame": frame_box,
		"cell_w": cell_w,
		"badge": badge,
		"badge_label": badge_label,
		"counter": counter,
		"minus": minus,
		"plus": plus,
	}
	_refresh_tile(card_id)
	return holder

func _refresh_tile(card_id: String) -> void:
	if not _tiles.has(card_id):
		return
	var tile: Dictionary = _tiles[card_id]
	var copies := int(_cards.get(card_id, 0))
	var limit := _copy_limit(card_id)
	var reserved := _commander_mode() and card_id == _commander
	var shown_copies := copies + int(reserved)
	var shown_limit := limit + int(reserved)
	(tile["frame"] as StyleBoxFlat).bg_color = Color(UITheme.GOLD, 0.12 if shown_copies > 0 else 0.0)
	(tile["frame"] as StyleBoxFlat).border_color = Color(UITheme.GOLD_LIGHT, 1.0 if shown_copies > 0 else 0.0)
	(tile["badge"] as Control).visible = shown_copies > 0
	(tile["badge_label"] as Label).text = "CMD" if reserved else ("%d/%d" % [copies, limit] if _is_compact() else "×%d" % copies)
	(tile["badge"] as Control).tooltip_text = "Uma cópia reservada como Comandante" if reserved else ""
	var badge := tile["badge"] as Control
	badge.reset_size()
	var badge_y := 4.0
	if ucla35_mode:
		badge_y = CardView.BASE.y * _tile_scale - badge.size.y - 5.0
	badge.position = Vector2(float(tile["cell_w"]) - badge.size.x - 4.0, badge_y)
	var counter := tile["counter"] as Label
	counter.text = "%d/%d" % [shown_copies, shown_limit]
	counter.add_theme_color_override("font_color", UITheme.GOLD_LIGHT if copies >= limit else UITheme.TEXT)
	(tile["minus"] as Button).disabled = copies <= (1 if card_id == _incarnation_id else 0)
	var champion_capped := _commander_champion_cap_reached(card_id)
	(tile["plus"] as Button).disabled = copies >= limit or card_id == _incarnation_id or champion_capped or _outside_deck_domain(card_id)
	(tile["plus"] as Button).tooltip_text = _commander_champion_cap_message() if champion_capped else ("Única: só 1 cópia no deck de compra." if limit == 1 and DeckDB.has_unique_copy_limit(card_id) else "")

func _build_deck_panel() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(_deck_panel_width(), 0)
	var compact := _is_compact()
	# the footer stays pinned; everything above it scrolls as one piece when the screen is short
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)
	var panel_scroll := ScrollContainer.new()
	panel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(panel_scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_scroll.add_child(box)

	_name_edit = LineEdit.new()
	_name_edit.text = _deck_name
	_name_edit.max_length = DeckStore.MAX_NAME
	_name_edit.placeholder_text = "Nome do deck"
	_name_edit.add_theme_font_size_override("font_size", 22)
	_name_edit.custom_minimum_size = Vector2(0, 42)
	_name_edit.text_changed.connect(func(text: String):
		_deck_name = text
		_mark_dirty())
	box.add_child(_name_edit)

	if not ucla35_mode:
		box.add_child(_build_leader_header())
	if not _commander_mode():
		box.add_child(_build_domain_picker())
	box.add_child(_build_meters())
	if not _commander_mode() and not ucla35_mode:
		box.add_child(_build_incarnation_row())
	var coach_row := HBoxContainer.new()
	coach_row.add_theme_constant_override("separation", 8)
	var coach_title := _lbl("ASSISTENTE" if compact else "ASSISTENTE DE DECK", 17, INFO, "heavy")
	coach_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coach_row.add_child(coach_title)
	for coach_button in [
		_btn("CONFIGURAR" if _assistant_enabled else "ATIVAR", _offer_deck_assistant, false, 16),
		_btn("COMPLETAR", _autofill_deck, false, 16),
	]:
		if ucla35_mode and coach_button.text != "COMPLETAR":
			coach_button.free()
			continue
		coach_button.custom_minimum_size = Vector2(0, 40)
		coach_row.add_child(coach_button)
	box.add_child(coach_row)

	var type_row := HBoxContainer.new()
	type_row.tooltip_text = "Cartas de compra por tipo, sem o Comandante." if _commander_mode() else "Cartas no deck por tipo, sem a Encarnação reservada."
	var types := [["unit", "Criaturas"], ["spell", "Feitiços"], ["artifact", "Artefatos"]]
	if not ucla35_mode:
		types.append(["enchantment", "Encantamentos"])
	else:
		type_row.tooltip_text = "Cartas de compra, por tipo."
	for definition in types:
		var label := _lbl("", 15 if compact else 17, UITheme.TEXT_DIM)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		type_row.add_child(label)
		_type_labels[definition[0]] = {"label": label, "title": definition[1]}
	box.add_child(type_row)

	_curve = Control.new()
	_curve.custom_minimum_size = Vector2(0, 70 if compact else 96)
	_curve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curve.draw.connect(_draw_curve)
	box.add_child(_curve)

	# compact: the inner lists grow instead of scrolling, so the panel has a single scroll
	var warnings_scroll := ScrollContainer.new()
	warnings_scroll.custom_minimum_size = Vector2(0, 0 if compact else 128)
	warnings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if compact:
		warnings_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(warnings_scroll)
	_warnings_box = VBoxContainer.new()
	_warnings_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warnings_box.add_theme_constant_override("separation", 5)
	warnings_scroll.add_child(_warnings_box)

	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.custom_minimum_size = Vector2(0, 0 if compact else 200)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if compact:
		list_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(list_scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 4)
	var projections := VBoxContainer.new()
	projections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(projections)
	projections.add_child(_list_box)
	_deck_grid = DeckCardGridScript.new()
	_deck_grid.setup(_deck_panel_width() - 58.0, _commander_mode(), true, ucla35_mode)
	_deck_grid.inspect_requested.connect(_inspect)
	_deck_grid.add_requested.connect(_add_card)
	_deck_grid.remove_requested.connect(_remove_card)
	projections.add_child(_deck_grid)
	_deck_view_scroll = list_scroll
	_deck_view_warning_scroll = warnings_scroll
	_deck_view_reports.assign([type_row, _curve])
	var view_bar := HBoxContainer.new()
	view_bar.add_theme_constant_override("separation", 6)
	var view_title := _lbl("CARTAS DO DECK", 15, UITheme.TEXT_DIM, "heavy")
	view_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	view_bar.add_child(view_title)
	var group := ButtonGroup.new()
	for in_grid: bool in [false, true]:
		var button := _btn("GRADE" if in_grid else "LISTA", _set_deck_grid_mode.bind(in_grid), false, 15)
		button.custom_minimum_size = Vector2(72, 34)
		button.toggle_mode = true
		button.button_group = group
		button.tooltip_text = "Cartas em três colunas" if in_grid else "Lista compacta do deck"
		view_bar.add_child(button)
		_view_buttons.append(button)
	box.add_child(view_bar)
	box.move_child(view_bar, list_scroll.get_index())
	_apply_deck_view_mode()

	_status_label = _lbl("", 16, UITheme.TEXT_DIM, "body")
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_status_label)
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	var import_button := _btn("IMPORTAR CÓDIGO" if compact else "IMPORTAR DECKCODE", _open_import_code, false, 16)
	import_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	import_button.custom_minimum_size = Vector2(0, 42)
	code_row.add_child(import_button)
	var export_button := _btn("EXPORTAR CÓDIGO" if compact else "EXPORTAR DECKCODE", _export_code, false, 16)
	export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_button.custom_minimum_size = Vector2(0, 42)
	code_row.add_child(export_button)
	box.add_child(code_row)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	for footer_button in [_btn("‹ VOLTAR", _back, false, 18), _btn("LIMPAR", _ask_clear, false, 18)]:
		footer_button.custom_minimum_size = Vector2(0, 50)
		footer.add_child(footer_button)
	_save_button = _btn("SALVAR DECK", _save, true, 19)
	_save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_button.custom_minimum_size = Vector2(0, 50)
	footer.add_child(_save_button)
	outer.add_child(footer)
	return panel

func _build_incarnation_row() -> Control:
	var incarnation_row := HBoxContainer.new()
	incarnation_row.add_theme_constant_override("separation", 8)
	_incarnation_label = _lbl("", 17, UITheme.GOLD_LIGHT, "bold")
	_incarnation_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_incarnation_label.clip_text = true
	incarnation_row.add_child(_incarnation_label)
	var change_incarnation := _btn("TROCAR", _open_incarnation_picker, false, 16)
	change_incarnation.custom_minimum_size = Vector2(0, 40)
	incarnation_row.add_child(change_incarnation)
	_refresh_incarnation_label()
	return incarnation_row


func _refresh_incarnation_label() -> void:
	if _incarnation_label == null or not is_instance_valid(_incarnation_label) or not CardDB.data()["cards"].has(_incarnation_id):
		return
	_incarnation_label.text = "Encarnação: %s" % String(CardDB.card(_incarnation_id)["name"])

func _open_incarnation_picker() -> void:
	var options := CardDB.incarnation_options(_leader)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(_stage.size.x - 100.0, 700.0), 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_lbl("ESCOLHA A ENCARNAÇÃO", 26, UITheme.GOLD_LIGHT, "title_bold"))
	var explanation := _lbl(
		("Uma cópia fica no Santuário. Ao trocar, a cópia reservada atual é substituída; cópias extras continuam no "
			+ "deck e seguem o limite normal."),
		16,
		UITheme.TEXT_DIM,
		"body",
	)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(explanation)
	for card_id in options:
		var cd: Dictionary = CardDB.card(card_id)
		var marker := " (atual)" if card_id == _incarnation_id else ""
		var option_text := "%s%s · custo %d\n%s" % [cd.get("name", card_id), marker, int(cd.get("cost", 0)), CommanderWording.render_card(String(cd.get("text", "")), card_id, _commander_mode())]
		var option_button := _btn(option_text, func():
			_select_incarnation(card_id), false, 17)
		option_button.custom_minimum_size = Vector2(620, 64)
		box.add_child(option_button)
	var close_row := HBoxContainer.new()
	close_row.alignment = BoxContainer.ALIGNMENT_END
	close_row.add_child(_btn("FECHAR", _close_modal))
	box.add_child(close_row)
	_open_modal(panel, false)

func _select_incarnation(card_id: String) -> void:
	if not CardDB.is_incarnation_option(_leader, card_id):
		_toast("Essa carta não pode ser a Encarnação deste Líder.", BAD)
		return
	if int(_cards.get(card_id, 0)) > 1:
		_toast("Reduza esta carta a 1 cópia antes de escolhê-la como Encarnação.", WARN)
		return
	var previous_id := _incarnation_id
	if int(_cards.get(card_id, 0)) <= 0:
		var previous_copies := int(_cards.get(previous_id, 0))
		if previous_copies > 1:
			_cards[previous_id] = previous_copies - 1
		else:
			_cards.erase(previous_id)
		_cards[card_id] = 1
	_incarnation_id = card_id
	_close_modal()
	_mark_dirty()
	_refresh_tile(previous_id)
	_refresh_tile(card_id)
	_refresh_deck_panel()

## A short, plain-language interview. It gives the analysis a declared game plan instead of
## pretending that every legal pile of cards has the same goal.
func _offer_deck_assistant() -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(_stage.size.x - 100.0, 650.0), 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(_lbl("ASSISTENTE DE DECK", 28, UITheme.GOLD_LIGHT, "title_bold"))
	var intro := _lbl(
		("Quer usar o assistente? Ele acompanha as escolhas deste deck e aponta problemas de construção. Ele só "
			+ "aconselha: você continua no controle."),
		17,
		UITheme.TEXT,
		"body",
	)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(590, 0)
	box.add_child(intro)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_child(_btn("NÃO USAR AGORA", func():
		_assistant_enabled = false
		_refresh_deck_panel()
		_close_modal()))
	actions.add_child(_btn("USAR ASSISTENTE", func():
		_close_modal()
		_ask_archetype(), true))
	box.add_child(actions)
	_open_modal(panel, false)

func _ask_archetype() -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(_stage.size.x - 100.0, 700.0), 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(_lbl("QUAL É O PLANO DO DECK?", 26, UITheme.GOLD_LIGHT, "title_bold"))
	box.add_child(
		_lbl(
			"Não existe resposta errada. O assistente vai comparar suas cartas com a estratégia escolhida.",
			16,
			UITheme.TEXT_DIM,
			"body",
		),
	)
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", 7)
	box.add_child(choices)
	for choice in [
		["aggro", "AGGRO", "Vencer cedo, pressionando desde os primeiros turnos."],
		["midrange", "MIDRANGE", "Disputar bem o meio de jogo com ameaças consistentes."],
		["control", "CONTROL", "Responder ao rival e vencer com calma no fim do jogo."],
		["combo", "COMBO", "Montar uma combinação ou uma sinergia poderosa."],
		["unsure", "NÃO SEI AINDA", "Quero montar e aprender o que cada tipo de carta faz."],
	]:
		var key := String(choice[0])
		choices.add_child(_btn("%s — %s" % [choice[1], choice[2]], func():
			_assistant_profile = key
			_close_modal()
			_ask_assistant_focus(), false, 17))
	var back := HBoxContainer.new()
	back.alignment = BoxContainer.ALIGNMENT_END
	back.add_child(_btn("VOLTAR", _offer_deck_assistant))
	box.add_child(back)
	_open_modal(panel, false)

func _ask_assistant_focus() -> void:
	var options: Array = []
	match _assistant_profile:
		"aggro": options = [
			["burn", "DANO DIRETO", "Quero finalizar o Líder adversário com magias e efeitos de dano."],
			["board", "CRIATURAS RÁPIDAS", "Quero lotar a mesa cedo e atacar com criaturas baratas."],
		]
		"midrange": options = [
			["pressure", "PRESSÃO CONSTANTE", "Quero curvas equilibradas e ameaças em todo turno."],
			["value", "VALOR", "Quero cartas que trocam bem e geram vantagens."],
		]
		"control": options = [
			["removal", "MUITAS RESPOSTAS", "Quero remover ou atrapalhar as ameaças do rival."],
			["late", "FINAL DE JOGO", "Quero sobreviver e ganhar com cartas fortes mais tarde."],
		]
		"combo": options = [
			["spells", "COMBO DE EFEITOS", "Quero achar peças com compras e magias."],
			["tribal", "SINERGIA DE TRIBO", "Quero muitas cartas da mesma tribo trabalhando juntas."],
		]
		_: options = [
			["learn", "APRENDER", "Quero dicas gerais enquanto experimento."],
			["balanced", "EQUILIBRADO", "Quero um deck versátil sem compromisso com um plano único."],
		]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(_stage.size.x - 100.0, 650.0), 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_lbl("MAIS UMA PERGUNTA", 26, UITheme.GOLD_LIGHT, "title_bold"))
	box.add_child(_lbl("O que você mais quer que este deck faça?", 17, UITheme.TEXT, "body"))
	for option in options:
		var key := String(option[0])
		box.add_child(_btn("%s — %s" % [option[1], option[2]], func():
			_assistant_focus = key
			_assistant_enabled = true
			_close_modal()
			_refresh_deck_panel(), false, 17))
	var back := HBoxContainer.new()
	back.alignment = BoxContainer.ALIGNMENT_END
	back.add_child(_btn("VOLTAR", _ask_archetype))
	box.add_child(back)
	_open_modal(panel, false)

## Shareable, versioned deck code (the compact format lives in DeckCode).
func _make_deck_code() -> String:
	if ucla35_mode:
		var payload := {"name":_deck_name,"cards":_ids_35(_cards),"domains":_deck_domains}
		if ucla35_format != Opening35.STANDARD_FORMAT:
			payload["format"] = ucla35_format
		return CODE_35 + Marshalls.utf8_to_base64(JSON.stringify(payload))
	if _commander_mode():
		return DeckCode.encode_commander(_deck_name, _commander, _cards, deck_format)
	return DeckCode.encode(_deck_name.strip_edges(), _leader, _incarnation_id, _cards, _deck_domains)

func _decode_deck_code(code: String) -> Dictionary:
	if ucla35_mode:
		var plain := code.strip_edges()
		if not plain.begins_with(CODE_35) or plain.length() > 12000:
			return {"error":"Este código não é de um deck UCLA 3.5."}
		var decoded35: Variant = JSON.parse_string(Marshalls.base64_to_utf8(plain.trim_prefix(CODE_35)))
		if not decoded35 is Dictionary or not decoded35.get("cards") is Array or not decoded35.get("domains") is Array:
			return {"error":"Código de deck inválido."}
		if decoded35.get("format", Opening35.STANDARD_FORMAT) != ucla35_format:
			return {"error":"Este código pertence a outro formato do UCLA 3.5."}
		var cards := {}
		for id in decoded35.cards:
			if not id is String or not Local35.is_playable(id):
				return {"error":"O código contém carta indisponível."}
			cards[id] = int(cards.get(id, 0)) + 1
		var issues := Opening35.validate_quantities(_ids_35(cards), ucla35_format)
		if not issues.is_empty():
			return {"error":issues[0]}
		var domains: Array = decoded35.domains
		if domains.size() > 2 or _count_copies(cards) > Opening35.deck_size(ucla35_format):
			return {"error":"O formato aceita até 2 domínios e %d cartas." % Opening35.deck_size(ucla35_format)}
		for domain in domains:
			if not domain is String or not DeckDB.domain_options().has(domain) or domains.count(domain) > 1:
				return {"error":"Domínio inválido ou repetido."}
		return {"deck":{"id":"","name":String(decoded35.get("name","Deck importado")),"cards":cards,"domains":domains}}
	var decoded := DeckCode.decode(code)
	if decoded.has("error"):
		return decoded
	var parsed: Dictionary = decoded["payload"]
	var code_format := String(parsed.get("format", "standard"))
	if code_format != deck_format:
		return {"error": "Este código é de %s. Selecione esse formato em Meus Decks para importá-lo." % DeckDB.format_label(code_format)}
	if _commander_mode():
		return _decode_commander_deck_code(parsed)
	var leader := String(parsed.get("leader", ""))
	if not CardDB.data()["leaders"].has(leader):
		return {"error": "O deckCode contém um Líder desconhecido."}
	if DeckDB.is_leader_banned(leader):
		return {"error": BANNED_MESSAGE}
	var raw_cards: Variant = parsed.get("cards", {})
	if not raw_cards is Dictionary:
		return {"error": "A lista de cartas do deckCode está inválida."}
	var cards: Dictionary = {}
	var incarnation := String(parsed.get("incarnation_id", CardDB.leader(leader)["incarnation"]))
	if not CardDB.is_incarnation_option(leader, incarnation):
		return {"error": "O deckCode escolhe uma carta que não pode ser a Encarnação deste Líder."}
	for raw_id in raw_cards:
		var card_id := String(raw_id)
		var value: Variant = raw_cards[raw_id]
		var is_whole_number: bool = (value is int or value is float) and float(value) == float(int(value))
		if not is_whole_number or int(value) < 1 or int(value) > DeckStore.MAX_CARD_COPIES:
			return {"error": "Quantidade inválida para a carta %s." % card_id}
		if not CardDB.data()["cards"].has(card_id):
			return {"error": "O deckCode contém uma carta desconhecida: %s." % card_id}
		if card_id != incarnation and not DeckDB.is_deckable(card_id, leader):
			return {"error": "A carta %s não pode entrar em um deck." % card_id}
		if DeckDB.is_card_banned(card_id):
			return {"error": BANNED_CARD_MESSAGE}
		if int(value) > 1 and DeckDB.has_unique_copy_limit(card_id):
			return {"error": "%s: Única. Só pode haver 1 cópia no deck de compra." % CardDB.card(card_id)["name"]}
		cards[card_id] = int(value)
	var selection: Variant = DeckDB.domain_selection_in(parsed)
	if parsed.has("domains"):
		var invalid := DeckDB.domain_selection_error(leader, selection, true)
		if not invalid.is_empty():
			return {"error": invalid}
	return {
		"deck": {
			"id": "",
			"name": DeckStore.clean_name(String(parsed.get("name", "Deck importado"))),
			"description": String(parsed.get("description", "")),
			"leader": leader,
			"incarnation_id": incarnation,
			"domains": DeckDB.resolve_deck_domains(leader, cards, selection, incarnation),
			"cards": cards,
			"problems": [],
		}
	}

func _decode_commander_deck_code(parsed: Dictionary) -> Dictionary:
	if not parsed.get("commander") is String or not parsed.get("cards") is Dictionary:
		return {"error": "Este código de Comandante está incompleto ou corrompido."}
	var commander := CardDB.canonical_card_id(String(parsed["commander"]))
	if not DeckDB.commander_eligible(commander):
		return {"error": "O código precisa indicar uma criatura Mítica ou Campeã elegível como Comandante."}
	var errors := _commander_errors(parsed)
	for error in errors:
		if not _missing_commander_item(error):
			return {"error": _humanize(error)}
	var required := DeckDB.commander_deck_size(deck_format, parsed["cards"])
	if _count_copies(parsed["cards"]) > required:
		return {"error": "%s permite até %d cartas de compra." % [DeckDB.format_label(deck_format), required]}
	var cards: Dictionary = {}
	for raw_id in parsed["cards"]:
		cards[CardDB.canonical_card_id(String(raw_id))] = int(parsed["cards"][raw_id])
	return {"deck": {"id": "", "name": DeckStore.clean_name(String(parsed.get("name", "Deck importado"))),
		"commander": commander, "cards": cards, "problems": []}}


func _open_import_code() -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(_stage.size.x - 100.0, 680.0), 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_lbl("IMPORTAR DECKCODE", 26, UITheme.GOLD_LIGHT, "title_bold"))
	var help := _lbl(
		"Cole aqui o código do deck. O deck será aberto no builder como um rascunho; salve para guardar.",
		16,
		UITheme.TEXT_DIM,
		"body",
	)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)
	var input := TextEdit.new()
	input.custom_minimum_size = Vector2(620, 110)
	input.placeholder_text = "UCLA35.…" if ucla35_mode else "CSA4.…"
	box.add_child(input)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_child(_btn("CANCELAR", _close_modal))
	actions.add_child(_btn("IMPORTAR DECK", func():
		var result := _decode_deck_code(input.text)
		if result.has("error"):
			_toast(String(result["error"]), BAD)
			return
		_close_modal()
		if _view == "edit":
			_confirm(
				"Importar deckCode?",
				"O deckCode vai substituir o conteúdo que está aberto. O deck importado será um novo deck.",
				"SUBSTITUIR",
				func(): _open_editor(result["deck"], true),
			)
		else:
			_open_editor(result["deck"], true), true))
	box.add_child(actions)
	_open_modal(panel, false)
	input.grab_focus()

func _export_code() -> void:
	var code := _make_deck_code()
	DisplayServer.clipboard_set(code)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(_stage.size.x - 100.0, 680.0), 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_lbl("DECKCODE COPIADO", 26, UITheme.GOLD_LIGHT, "title_bold"))
	var help := _lbl(
		"O código já está na área de transferência. Você também pode selecioná-lo e copiar daqui:",
		16,
		UITheme.TEXT_DIM,
		"body",
	)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)
	var output := TextEdit.new()
	output.text = code
	output.custom_minimum_size = Vector2(620, 110)
	output.editable = false
	box.add_child(output)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_child(_btn("FECHAR", _close_modal, true))
	box.add_child(actions)
	_open_modal(panel, false)

func _build_leader_header() -> Control:
	if _commander_mode():
		return _build_commander_header()
	var bg := Color(0.06, 0.055, 0.085, 1.0)
	var holder := Panel.new()
	holder.custom_minimum_size = Vector2(0, 100)
	holder.clip_contents = true
	holder.add_theme_stylebox_override("panel", UITheme.box(bg, 10, Color(_leader_color(_leader), 0.7), 2))
	var portrait := _leader_portrait(_leader, Vector2(_deck_panel_width() - 24, 100), bg)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(portrait)
	var info := VBoxContainer.new()
	info.position = Vector2(14, 14)
	info.size = Vector2(_deck_panel_width() - 200, 70)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ld: Dictionary = CardDB.leader(_leader)
	var title := _lbl(String(ld["name"]), 24, UITheme.GOLD_LIGHT, "title_bold")
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(title)
	var domains := _lbl(
		"Domínio: %s · Vida %d" % [CardDB.leader_essence_names(ld), CardDB.leader_starting_hp(ld)],
		16,
		_leader_color(_leader).lightened(0.4),
	)
	domains.add_theme_constant_override("outline_size", 4)
	domains.add_theme_color_override("font_outline_color", Color.BLACK)
	info.add_child(domains)
	holder.add_child(info)
	holder.tooltip_text = String(ld.get("ability", {}).get("text", ""))
	var change := _btn("TROCAR LÍDER", func():
		_pick_leader("TROCAR O LÍDER", false, func(leader_id: String, _template: String):
			if leader_id != _leader:
				_set_leader(leader_id)), false, 15)
	change.position = Vector2(_deck_panel_width() - 24 - 146, 14)
	change.size = Vector2(134, 38)
	holder.add_child(change)
	return holder

func _build_domain_picker() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.add_child(_lbl("DOMÍNIOS DO DECK", 15, UITheme.GOLD_LIGHT, "bold"))
	_domain_picker_row = HBoxContainer.new()
	_domain_picker_row.add_theme_constant_override("separation", 8)
	box.add_child(_domain_picker_row)
	_refresh_domain_pickers()
	return box

func _refresh_domain_pickers() -> void:
	for child in _domain_picker_row.get_children():
		_domain_picker_row.remove_child(child)
		child.queue_free()
	var fixed := [] if ucla35_mode else DeckDB.fixed_domains(_leader)
	for slot in DeckDB.DECK_DOMAIN_COUNT:
		var selected := _deck_domains[slot] if slot < _deck_domains.size() else ""
		var selector := OptionButton.new()
		selector.custom_minimum_size = Vector2(0, 38)
		selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selector.clip_text = true
		selector.add_theme_font_size_override("font_size", 16)
		var tint := Color(CardDB.essence(selected)["color"]) if selected != "" else UITheme.GOLD
		selector.add_theme_stylebox_override("normal", UITheme.box(Color(0.07, 0.065, 0.10), 7, Color(tint, 0.60), 1))
		_domain_picker_row.add_child(selector)
		if slot < fixed.size():
			selector.add_item(String(CardDB.essence(fixed[slot])["name"]))
			selector.disabled = true
			selector.tooltip_text = "Domínio fixo do Líder"
			continue
		selector.add_item("Escolher domínio" if slot == 0 else "Sem segundo domínio")
		selector.set_item_metadata(0, "")
		for domain in DeckDB.domain_options():
			if _deck_domains.has(domain) and domain != selected:
				continue
			selector.add_item(String(CardDB.essence(domain)["name"]))
			selector.set_item_metadata(selector.item_count - 1, domain)
			if domain == selected:
				selector.select(selector.item_count - 1)
		selector.disabled = slot > _deck_domains.size()
		selector.tooltip_text = ("Escolha o primeiro domínio do deck." if slot == 0 else "O segundo domínio é opcional.") + " Trocar não remove cartas."
		selector.item_selected.connect(func(index: int):
			_select_deck_domain(slot, String(selector.get_item_metadata(index))))

func _select_deck_domain(slot: int, domain: String) -> void:
	if (not ucla35_mode and slot < DeckDB.fixed_domains(_leader).size()) or slot > _deck_domains.size() or slot >= DeckDB.DECK_DOMAIN_COUNT:
		return
	if domain == "":
		if slot < _deck_domains.size():
			_deck_domains.remove_at(slot)
	elif not DeckDB.domain_options().has(domain) or _deck_domains.has(domain):
		return
	elif slot < _deck_domains.size():
		_deck_domains[slot] = domain
	else:
		_deck_domains.append(domain)
	_mark_dirty()
	# Rebuild after OptionButton's item_selected handler has finished.
	_refresh_domain_pickers.call_deferred()
	_render_cards()
	_refresh_deck_panel()

func _build_meters() -> Control:
	_meters.clear()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	var rules := [["total", "Cartas", "Cartas no deck de compra, sem a Encarnação. Com pelo menos um Fragmento de Rai’Emofitir, o total exigido passa a %d." % DeckDB.FRAGMENT_DECK_SIZE],
			["elite", "Campeãs", "Máximo de %d Campeãs, incluindo a Encarnação. Uma cópia de cada." % DeckDB.MAX_ELITE_CARDS
				+ (" As tribos da passiva do Líder não contam para esse limite." if not DeckDB.deckbuilding_exempt_tribes(_leader).is_empty() else "")],
			["domains", "Domínios", "Neutras entram em qualquer deck. As demais precisam compartilhar pelo menos um dos domínios declarados."
				+ (" As tribos da passiva do Líder ignoram a restrição de domínio." if not DeckDB.deckbuilding_exempt_tribes(_leader).is_empty() else "")],
			["inc", "Encarnação", "O deck precisa de exatamente 1 Encarnação do Líder."]]
	if ucla35_mode:
		rules = [["total","Cartas","%d cartas; até %d por carta (%d por Campeã) e até %d Elites." % [Opening35.deck_size(ucla35_format), 4 if ucla35_format == Opening35.FORMATION_FORMAT else 2, 2 if ucla35_format == Opening35.FORMATION_FORMAT else 1, Opening35.elite_limit(ucla35_format)]],["domains","Domínios","Um ou dois domínios; Neutras não ocupam domínio."],["elite","Elites","Até %d cópias somadas de Míticas e Campeãs." % Opening35.elite_limit(ucla35_format)]]
	if _commander_mode():
		var total_rule := "%d cartas de compra, além do Comandante." % DeckDB.commander_deck_size(deck_format)
		if deck_format == DeckDB.COMMANDER_FORMAT:
			total_rule += " Com Fragmento de Rai’Emofitir: %d cartas e até %d cópias dele." % [DeckDB.COMMANDER_FRAGMENT_DECK_SIZE, DeckDB.COMMANDER_FRAGMENT_MAX_COPIES]
		rules = [["total", "Cartas", total_rule],
			["domains", "Domínios", "Neutras ou cartas que compartilham um domínio com o Comandante."],
			["commander", "Comandante", "Uma criatura Mítica ou Campeã reservada no Santuário. O deck de compra não pode ter criaturas com o mesmo nome."],
			["commander_champions", "Campeões", "Até %d cópias de Campeões nas cartas de compra. O Comandante não conta. Até três cópias por carta." % DeckDB.COMMANDER_MAX_CHAMPION_COPIES]]
		if _grand_commander_mode():
			rules[3] = ["provisions", "Provisões", "De %d a %d no deck. Podem ter o mesmo nome. As demais cartas ficam limitadas a uma por nome." % [DeckDB.min_provisions(deck_format), DeckDB.max_provisions(deck_format)]]
	for definition in rules:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 2)
		cell.tooltip_text = definition[2]
		var line := HBoxContainer.new()
		var title := _lbl(definition[1], 15, UITheme.TEXT_DIM)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(title)
		var badges := HBoxContainer.new()
		badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(badges)
		var value := _lbl("", 17, UITheme.TEXT, "heavy")
		line.add_child(value)
		cell.add_child(line)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10)
		bar.add_theme_stylebox_override("background", UITheme.box(Color(1, 1, 1, 0.08), 5))
		cell.add_child(bar)
		_meters[definition[0]] = {"bar": bar, "value": value, "badges": badges}
		grid.add_child(cell)
	return grid

func _set_meter(key: String, amount: int, maximum: int, color: Color, caption := "") -> void:
	var meter: Dictionary = _meters[key]
	var bar := meter["bar"] as ProgressBar
	bar.max_value = maxi(1, maximum)
	bar.value = mini(amount, maximum)
	bar.add_theme_stylebox_override("fill", UITheme.box(color, 5))
	var value := meter["value"] as Label
	value.text = caption if caption != "" else "%d/%d" % [amount, maximum]
	value.add_theme_color_override("font_color", color.lightened(0.25))

func _set_meter_badges(key: String, domains: Array) -> void:
	var badges := _meters[key]["badges"] as HBoxContainer
	for child in badges.get_children():
		badges.remove_child(child)
		child.queue_free()
	badges.add_child(DomainIconRowScript.new().setup(domains, 18.0, 2))

func _draw_curve() -> void:
	var font := UITheme.font("bold")
	var width := _curve.size.x - 20.0
	var slot_w := width / CURVE_SLOTS
	var baseline := minf(70.0, _curve.size.y - 27.0)
	var tallest := 1
	for count in _curve_counts:
		tallest = maxi(tallest, int(count))
	for slot in _curve_counts.size():
		var left := 10.0 + slot * slot_w
		var count := int(_curve_counts[slot])
		var bar_h := (baseline - 14.0) * float(count) / tallest
		if count > 0:
			var bar := Rect2(left + 5.0, baseline - bar_h, slot_w - 10.0, bar_h)
			_curve.draw_rect(bar, Color(DecklistRow.COST_COLOR, 0.9))
			_curve.draw_rect(Rect2(bar.position, Vector2(bar.size.x, 3.0)), DecklistRow.COST_COLOR.lightened(0.5))
			_curve.draw_string(
				font,
				Vector2(left, bar.position.y - 3.0),
				str(count),
				HORIZONTAL_ALIGNMENT_CENTER,
				slot_w,
				14,
				UITheme.TEXT,
			)
		var last := slot == CURVE_SLOTS - 1
		_curve.draw_string(font, Vector2(left, baseline + (13.0 if last else 18.0)), str(slot), HORIZONTAL_ALIGNMENT_CENTER, slot_w, 15, UITheme.TEXT_DIM)
		if last:
			_curve.draw_string(font, Vector2(left, baseline + 24.0), "ou mais", HORIZONTAL_ALIGNMENT_CENTER, slot_w, 10, UITheme.TEXT_DIM)
	_curve.draw_line(Vector2(10, baseline), Vector2(_curve.size.x - 10, baseline), Color(UITheme.GOLD, 0.5), 2.0)
	_curve.draw_string(font, Vector2(10, 12), "CURVA DE CUSTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(UITheme.GOLD, 0.7))

# ---------------------------------------------------------------- editing

func _copy_limit(card_id: String) -> int:
	if ucla35_mode:
		return Opening35.copy_limit(card_id, ucla35_format)
	if _grand_commander_mode():
		if DeckDB.is_provision(card_id):
			return clampi(DeckDB.max_provisions(deck_format) - DeckDB.provision_count(_cards) + int(_cards.get(card_id, 0)), 0, DeckDB.max_provisions(deck_format))
		var name := DeckDB.card_name_key(card_id)
		if not _commander.is_empty() and DeckDB.card_name_key(_commander) == name:
			return 0
		for id in _cards:
			if id != card_id and DeckDB.card_name_key(id) == name:
				return 0
	return DeckDB.commander_copy_limit(card_id, _commander, deck_format) if _commander_mode() else DeckDB.copy_limit(card_id)


func _commander_champion_cap_reached(card_id: String) -> bool:
	return deck_format == DeckDB.COMMANDER_FORMAT and not _commander.is_empty() \
		and DeckDB.counts_as_commander_champion(card_id) \
		and DeckDB.commander_champion_count(_cards) >= DeckDB.COMMANDER_MAX_CHAMPION_COPIES


func _commander_champion_cap_message() -> String:
	return "Comandante: até %d cópias de Campeões no deck de compra." % DeckDB.COMMANDER_MAX_CHAMPION_COPIES


func _outside_deck_domain(card_id: String) -> bool:
	if ucla35_mode:
		var domains := CardDB.essences_of(CardDB.card(card_id))
		return not domains.has("neutra") and not domains.any(func(domain): return domain in _deck_domains)
	if _commander_mode():
		return not _commander.is_empty() and not DeckDB.commander_card_fits(card_id, _commander, deck_format)
	return DeckDB.is_outside_leader_domain(_leader, card_id, _cards, _deck_domains, _incarnation_id)

func _add_card(card_id: String) -> void:
	if ucla35_mode and Opening35.is_elite(card_id) and Opening35.elite_count(_ids_35(_cards)) >= Opening35.elite_limit(ucla35_format):
		_toast("Limite de %d Elites (Míticas e Campeãs)." % Opening35.elite_limit(ucla35_format), WARN)
		return
	if ucla35_mode and (not Local35.is_playable(card_id) or _count_copies(_cards) >= Opening35.deck_size(ucla35_format)):
		_toast("O deck já tem %d cartas." % Opening35.deck_size(ucla35_format) if _count_copies(_cards) >= Opening35.deck_size(ucla35_format) else "Esta carta não está jogável neste formato.", WARN)
		return
	if DeckDB.is_provision(card_id) and not _grand_commander_mode():
		return
	if _commander_mode():
		if not DeckDB.commander_card_available(card_id, deck_format):
			return
		if DeckDB.commander_name_reserved(card_id, _commander):
			_toast("Só no Santuário: o deck de compra não pode ter criaturas com o mesmo nome do Comandante.", WARN)
			return
		if _commander.is_empty() and DeckDB.commander_eligible(card_id):
			_commander = card_id
			_deck_domains = _commander_domains(card_id)
			_populate_commander_header()
			_cards_changed(card_id)
			return # reserved copy goes straight to the Sanctuary, not into the draw pile
	if _outside_deck_domain(card_id):
		_toast("Esta carta não compartilha domínio com o Comandante." if _commander_mode()
			else ("Escolha o primeiro domínio do deck." if _deck_domains.is_empty() else "Esta carta não compartilha domínio com o deck."), BAD)
		return
	if DeckDB.is_card_banned(card_id):
		_toast(BANNED_CARD_MESSAGE, BAD)
		return
	var copies := int(_cards.get(card_id, 0))
	if card_id == _incarnation_id:
		_toast("A Encarnação escolhida fica limitada a 1 cópia.", WARN)
		return
	if _grand_commander_mode() and _count_copies(_cards) >= _commander_deck_size():
		_toast("O deck já tem as %d cartas de compra." % _commander_deck_size(), WARN)
		return
	if _commander_champion_cap_reached(card_id):
		_toast(_commander_champion_cap_message(), WARN)
		return
	var limit := _copy_limit(card_id)
	if copies >= limit:
		if _grand_commander_mode() and DeckDB.is_provision(card_id):
			_toast("%s: o máximo é %d Provisões no total." % [DeckDB.format_label(deck_format), DeckDB.max_provisions(deck_format)], WARN)
			return
		if _grand_commander_mode() and limit == 0:
			_toast("%s: só pode haver uma carta de cada nome." % DeckDB.format_label(deck_format), WARN)
			return
		_toast("%s: o máximo é %d cópia%s." % [CardDB.card(card_id)["name"], limit, "" if limit == 1 else "s"], WARN)
		return
	_cards[card_id] = copies + 1
	_cards_changed(card_id)

func _remove_card(card_id: String) -> void:
	var copies := int(_cards.get(card_id, 0))
	if copies <= (1 if card_id == _incarnation_id else 0):
		if card_id == _incarnation_id:
			_toast("Escolha outra Encarnação antes de remover esta última cópia.", WARN)
		return
	if copies == 1:
		_cards.erase(card_id)
	else:
		_cards[card_id] = copies - 1
	_cards_changed(card_id)

func _cards_changed(card_id: String) -> void:
	_mark_dirty()
	_refresh_tile(card_id)
	if deck_format == DeckDB.COMMANDER_FORMAT and DeckDB.counts_as_commander_champion(card_id):
		for id in _tiles:
			if id != card_id and DeckDB.counts_as_commander_champion(id):
				_refresh_tile(id)
	if _grand_commander_mode() and DeckDB.is_provision(card_id):
		for id in _tiles:
			if id != card_id and DeckDB.is_provision(id):
				_refresh_tile(id)
	_refresh_deck_panel()

func _ask_clear() -> void:
	var retained := "os domínios ficam" if ucla35_mode else ("o Comandante fica" if _commander_mode() else "o Líder e a Encarnação ficam")
	_confirm("Limpar o deck?", "Todas as cartas de compra serão removidas (%s)." % retained, "LIMPAR", func():
		_cards.clear()
		if not ucla35_mode:
			_ensure_incarnation()
		_mark_dirty()
		_render_cards()
		_refresh_deck_panel())

## "COMPLETAR": fills the rest of the deck following the plan chosen in the Deck Assistant (a balanced
## deck when the assistant is off). Only the missing cards are added; the cards already chosen stay.
func _autofill_deck() -> void:
	if ucla35_mode:
		if _deck_domains.is_empty():
			_toast("Escolha um domínio antes de completar.", WARN)
			return
		var candidates: Array = _pool.filter(func(id): return not _outside_deck_domain(id))
		candidates.sort_custom(func(a, b):
			var ca := CardDB.card(a)
			var cb := CardDB.card(b)
			var pa := absf(float(ca.get("cost", 0)) - 3.0) - float(ca.get("power", 0)) * 0.1
			var pb := absf(float(cb.get("cost", 0)) - 3.0) - float(cb.get("power", 0)) * 0.1
			return String(a) < String(b) if is_equal_approx(pa, pb) else pa < pb)
		var missing := Opening35.deck_size(ucla35_format) - _count_copies(_cards)
		var added := 0
		var elites := Opening35.elite_count(_ids_35(_cards))
		for copy_number in range(1, 5 if ucla35_format == Opening35.FORMATION_FORMAT else 3):
			for id in candidates:
				if added >= missing:
					break
				var count := int(_cards.get(id, 0))
				if count >= mini(copy_number, Opening35.copy_limit(id, ucla35_format)):
					continue
				var elite := Opening35.is_elite(id)
				if elite and elites >= Opening35.elite_limit(ucla35_format):
					continue
				_cards[id] = count + 1
				added += 1
				elites += int(elite)
		if added > 0:
			_mark_dirty()
			_render_cards()
			_refresh_deck_panel()
		_toast("%d cartas adicionadas." % added, GOOD if added == missing else WARN)
		return
	if _commander_mode():
		_autofill_commander()
		return
	if _deck_domains.is_empty():
		_toast("Escolha o primeiro domínio antes de completar o deck.", WARN)
		return
	var required := DeckDB.required_deck_size(_cards)
	var missing_cards := required - int(DeckDB.stats(_leader, _cards, _incarnation_id)["total"])
	if missing_cards <= 0:
		_toast("O deck já atingiu o tamanho exigido (%d cartas)." % required, WARN)
		return
	var profile := _assistant_profile if _assistant_enabled else "unsure"
	var focus := _assistant_focus if _assistant_enabled else ""
	var allowed_pool: Array = _pool.filter(func(card_id: String) -> bool: return not DeckDB.is_card_banned(card_id))
	var filled := DeckAutofill.complete(_leader, _incarnation_id, _cards, allowed_pool, profile, focus, _deck_domains)
	_cards = filled["cards"]
	_mark_dirty()
	_render_cards()
	_refresh_deck_panel()
	var added := int(filled["added"])
	if added < missing_cards:
		_toast("Só foi possível adicionar %d de %d cartas: não restam cartas válidas para este Líder." % [added, missing_cards], WARN)
	elif _assistant_enabled:
		_toast("%d cartas adicionadas seguindo o plano do assistente." % added, GOOD)
	else:
		_toast("%d cartas adicionadas com uma curva equilibrada. Ative o assistente para escolher um plano." % added, GOOD)

func _mark_dirty() -> void:
	_dirty = true
	_update_save_state()

func _save() -> void:
	if _saving or (_commander_mode() and _commander.is_empty()):
		return
	_saving = true
	_update_save_state()
	if _commander_mode():
		store.save_commander_deck(_deck_id, _deck_name, _commander, _cards, _description)
	else:
		store.save_deck(_deck_id, _deck_name, _leader, _cards, _description, _incarnation_id, _deck_domains)

func _update_save_state() -> void:
	if _save_button == null or not is_instance_valid(_save_button):
		return
	_save_button.disabled = _saving or (_commander_mode() and _commander.is_empty())
	_save_button.text = "SALVANDO…" if _saving else "SALVAR DECK"
	var destination := "na conta Google" if _editing_cloud else "neste dispositivo"
	if _saving:
		_status_label.text = "Salvando %s…" % destination
		_status_label.add_theme_color_override("font_color", INFO)
	elif _commander_mode() and _commander.is_empty():
		_status_label.text = "Defina um Comandante para salvar."
		_status_label.add_theme_color_override("font_color", WARN)
	elif _dirty:
		_status_label.text = "Alterações não salvas (serão guardadas %s)" % destination
		_status_label.add_theme_color_override("font_color", WARN)
	else:
		_status_label.text = "Tudo salvo %s" % destination
		_status_label.add_theme_color_override("font_color", GOOD)

func _ids_35(cards: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for id in cards:
		for i in int(cards[id]):
			ids.append(String(id))
	return ids

func _classify_35(cards: Dictionary, domains: Array) -> Dictionary:
	var errors := Opening35.validate_deck(_ids_35(cards), domains, ucla35_format)
	var status := "legal" if errors.is_empty() else "draft"
	for issue in errors:
		if not issue.begins_with("O deck de compra precisa") and not issue.begins_with("Escolha um ou dois"):
			status = "illegal"
	if _count_copies(cards) > Opening35.deck_size(ucla35_format):
		status = "illegal"
	return {"status":status, "errors":errors}

func _refresh_deck_panel() -> void:
	if _list_box == null or not is_instance_valid(_list_box) or _view != "edit":
		return
	_refresh_catalog_if_changed()
	var domains := _deck_domains if ucla35_mode else (_commander_domains(_commander) if _commander_mode() else DeckDB.allowed_domains(_leader, _cards, _deck_domains, _incarnation_id))
	var totals := {"total":_count_copies(_cards),"required_total":Opening35.deck_size(ucla35_format),"incompatible_copies":_ids_35(_cards).filter(_outside_deck_domain).size()} if ucla35_mode else (_commander_totals() if _commander_mode() else DeckDB.stats(_leader, _cards, _incarnation_id, _deck_domains))
	var total: int = totals["total"]
	var required: int = totals["required_total"]
	_set_meter("total", total, required, GOOD if total == required else (WARN if total < required else BAD))
	if _commander_mode():
		_set_meter("commander", int(not _commander.is_empty()), 1, WARN if _commander.is_empty() else GOOD)
		if _grand_commander_mode():
			var provisions := DeckDB.provision_count(_cards)
			_set_meter("provisions", provisions, DeckDB.max_provisions(deck_format),
				BAD if provisions > DeckDB.max_provisions(deck_format) else (WARN if provisions < DeckDB.min_provisions(deck_format) else GOOD),
				"%d / %d–%d" % [provisions, DeckDB.min_provisions(deck_format), DeckDB.max_provisions(deck_format)])
		else:
			var champions := DeckDB.commander_champion_count(_cards)
			var champion_limit := DeckDB.COMMANDER_MAX_CHAMPION_COPIES
			_set_meter("commander_champions", champions, champion_limit, BAD if champions > champion_limit else GOOD)
	elif ucla35_mode:
		var elites := Opening35.elite_count(_ids_35(_cards))
		_set_meter("elite", elites, Opening35.elite_limit(ucla35_format), BAD if elites > Opening35.elite_limit(ucla35_format) else GOOD)
	else:
		var exempt: int = totals["elite_exempt"]
		var elite_caption := "%d/%d  (+%d livres)" % [totals["elite"], DeckDB.MAX_ELITE_CARDS, exempt] if exempt > 0 else ""
		_set_meter("elite", totals["elite"], DeckDB.MAX_ELITE_CARDS, GOOD if totals["elite"] <= DeckDB.MAX_ELITE_CARDS else BAD, elite_caption)
		_set_meter("inc", totals["incarnation"], 1, GOOD if totals["incarnation"] == 1 else BAD)
	var outside: int = totals["incompatible_copies"]
	_set_meter("domains", domains.size(), maxi(1, domains.size()), BAD if outside > 0 else (WARN if domains.is_empty() else GOOD),
		"%d fora" % outside if outside > 0 else str(domains.size()))
	_set_meter_badges("domains", domains)

	_curve_counts = []
	_curve_counts.resize(CURVE_SLOTS)
	_curve_counts.fill(0)
	var type_counts := {"unit": 0, "spell": 0, "artifact": 0, "enchantment": 0}
	var incarnation := _incarnation_id
	for card_id in _cards:
		var card: Dictionary = CardDB.card(card_id)
		var slot := mini(int(card["cost"]), CURVE_SLOTS - 1)
		var copies := int(_cards[card_id])
		if String(card_id) == incarnation:
			copies -= 1
		copies = maxi(0, copies)
		_curve_counts[slot] += copies
		var card_type := String(card.get("type", ""))
		if type_counts.has(card_type):
			type_counts[card_type] += copies
	for card_type in type_counts:
		if not _type_labels.has(card_type):
			continue
		var entry: Dictionary = _type_labels[card_type]
		(entry["label"] as Label).text = "%s: %d" % [entry["title"], type_counts[card_type]]
	_curve.queue_redraw()

	_refresh_incarnation_label()
	var errors: Array[String] = _classify_35(_cards, _deck_domains).errors if ucla35_mode else (_commander_errors({"format": deck_format, "commander": _commander, "cards": _cards}) if _commander_mode() else DeckDB.validate_cards(_leader, _cards, _incarnation_id, _deck_domains))
	_refresh_warnings(errors, totals)
	_refresh_deck_cards_view(incarnation)
	_update_save_state()

func _refresh_warnings(errors: Array[String], totals: Dictionary) -> void:
	for child in _warnings_box.get_children():
		_warnings_box.remove_child(child)
		child.queue_free()
	if errors.is_empty():
		_warnings_box.add_child(_note("Deck legal: pronto para jogar.", GOOD, "LEGAL"))
	for message in errors:
		var size_problem := (_commander_mode() and _missing_commander_item(message)) or message.begins_with("deck tem ") or message.begins_with("o deck precisa de exatamente 1 Encarnação") or message == DeckDB.DECK_DOMAIN_REQUIRED or (ucla35_mode and (message.begins_with("O deck de compra precisa") or message.begins_with("Escolha um ou dois")))
		_warnings_box.add_child(
			_note(
				_humanize(message),
				WARN if size_problem and int(totals["total"]) <= int(totals["required_total"]) else BAD,
				"INCOMPLETO" if size_problem and int(totals["total"]) <= int(totals["required_total"]) else "ILEGAL",
			),
		)
	for coach_note in _coach_notes():
		_warnings_box.add_child(_note(String(coach_note["text"]), coach_note["color"] as Color, String(coach_note["tag"])))
	for load_note in _load_notes:
		_warnings_box.add_child(_note(load_note, INFO, "AVISO"))

## Heuristics are intentionally conservative and start after a few non-incarnation cards.
## They explain a mismatch with the player's stated plan; they never make a deck illegal.
func _coach_notes() -> Array[Dictionary]:
	var notes: Array[Dictionary] = []
	if not _assistant_enabled:
		return notes
	var total := 0
	var cheap := 0 # cost 0-2
	var middle := 0 # cost 3-5
	var middle_units := 0 # units that present pressure during the midgame
	var expensive := 0 # cost 6+
	var spells := 0
	var units := 0
	var cheap_units := 0
	var late_threats := 0 # sizeable units that can close a control game
	var burn := 0
	var unrestricted_targeted_removal := 0
	var unrestricted_global_removal := 0
	var card_selection := 0
	var control_draw := 0
	var control_point := 0
	var control_area := 0
	var soft_removal := 0
	var sustain := 0
	var repeatable_sustain := 0
	var tribe: Dictionary = {}
	var incarnation := _incarnation_id
	for card_id in _cards:
		var copies := int(_cards[card_id])
		if String(card_id) == incarnation:
			copies -= 1
		if copies <= 0:
			continue
		var card: Dictionary = CardDB.card(String(card_id))
		var cost := int(card.get("cost", 0))
		total += copies
		if cost <= 2:
			cheap += copies
		elif cost <= 5:
			middle += copies
		else:
			expensive += copies
		if String(card.get("type", "")) == "spell":
			spells += copies
		if String(card.get("type", "")) == "unit":
			units += copies
			if cost <= 2:
				cheap_units += copies
			elif cost <= 5:
				middle_units += copies
			if cost >= 6:
				late_threats += copies
		for specie in card.get("tribe", []):
			tribe[String(specie)] = int(tribe.get(String(specie), 0)) + copies
		# what the card does for the counts below (shared with the deck auto-fill, so both agree)
		var card_traits := DeckAutofill.traits_of(card)
		if card_traits["card_selection"]:
			card_selection += copies
		if card_traits["targeted_removal"]:
			unrestricted_targeted_removal += copies
		if card_traits["global_removal"]:
			unrestricted_global_removal += copies
		if card_traits["control_draw"]:
			control_draw += copies
		if card_traits["control_point"]:
			control_point += copies
		if card_traits["control_area"]:
			control_area += copies
		if card_traits["burn"]:
			burn += copies
		if card_traits["soft_removal"]:
			soft_removal += copies
		if card_traits["sustain"]:
			sustain += copies
		if card_traits["repeatable_sustain"]:
			repeatable_sustain += copies
	var plan_name: String = String(
		{
			"aggro": "Aggro",
			"midrange": "Midrange",
			"control": "Control",
			"combo": "Combo",
			"unsure": "exploração",
		}.get(_assistant_profile, ""),
	)
	notes.append({
		"text": "Plano acompanhado: %s. O assistente atualiza estas dicas a cada carta adicionada ou removida." % plan_name,
		"color": INFO,
		"tag": "ASSISTENTE",
	})
	if total < 12:
		notes.append({
			"text": ("Ainda há poucas cartas para julgar a estratégia (%d/12). Continue montando; as dicas mais "
				+ "fortes aparecem quando a base do deck existir.") % total,
			"color": INFO,
			"tag": "EM ANÁLISE",
		})
		return notes
	var value_midrange := _assistant_profile == "midrange" and _assistant_focus == "value"
	if _assistant_profile != "control" and not value_midrange and unrestricted_targeted_removal < 2:
		notes.append({
			"text": "Normalmente, recomenda-se ter pelo menos 2 cópias de remoção direta irrestrita; o deck tem %d."
			% unrestricted_targeted_removal,
			"color": WARN,
			"tag": "MÉDIO",
		})
	if _assistant_profile != "control" and unrestricted_global_removal < 1:
		notes.append({
			"text": "Normalmente, recomenda-se ter pelo menos 1 cópia de remoção global irrestrita; o deck tem %d."
			% unrestricted_global_removal,
			"color": WARN,
			"tag": "MÉDIO",
		})
	if _assistant_profile != "control" and card_selection < 1 and not value_midrange:
		notes.append({
			"text": ("Normalmente, recomenda-se ter pelo menos 1 forma de comprar ou selecionar uma carta do deck "
				+ "para a mão; o deck tem %d.") % card_selection,
			"color": WARN,
			"tag": "MÉDIO",
		})
	match _assistant_profile:
		"aggro":
			var cheap_for_aggro := cheap
			var grave_message := ("Seu aggro tem poucas jogadas baratas (%d). Sem presença nos turnos iniciais, ele "
				+ "perde seu maior ponto forte.")
			var medium_message := ("O aggro já tem alguma presença inicial, mas %d cartas baratas ainda deixam pouco "
				+ "espaço para pressionar cedo.")
			if _assistant_focus == "board":
				cheap_for_aggro = cheap_units
				var note := "Artefatos ocupam um espaço na Retaguarda, mas não disputam campos." if ucla35_mode else "Magias e artefatos não ocupam espaços da mesa como criaturas."
				grave_message = "Seu plano de lotar a mesa cedo tem poucas criaturas de custo 0 a 2 (%d). " + note
				medium_message = ("Só %d criaturas de custo 0 a 2 podem deixar pouca presença para lotar a mesa cedo; "
					+ "priorize criaturas baratas.")
			var cheap_grave_threshold := maxi(8, ceili(total * 0.35))
			if cheap_for_aggro < cheap_grave_threshold:
				notes.append({"text": grave_message % cheap_for_aggro, "color": BAD, "tag": "MUITO GRAVE"})
			elif cheap_for_aggro < maxi(10, ceili(total * 0.45)):
				notes.append({"text": medium_message % cheap_for_aggro, "color": WARN, "tag": "MÉDIO"})
			if expensive > ceili(total * 0.25):
				notes.append({
					"text": ("A curva está pesada para aggro: %d cartas custam 6 ou mais. Troque parte delas por "
						+ "pressão cedo.") % expensive,
					"color": WARN,
					"tag": "MÉDIO",
				})
			if _assistant_focus == "burn":
				if burn == 0:
					notes.append({
						"text": ("Você escolheu aggro de dano direto, mas o deck não tem dano ao Líder adversário. "
							+ "Adicione finalizadores de burn ou escolha outro plano."),
						"color": BAD,
						"tag": "MUITO GRAVE",
					})
				elif burn < 4:
					notes.append({
						"text": ("Há só %d cartas de dano direto. Um burn mais confiável normalmente precisa de mais "
							+ "formas de fechar a partida.") % burn,
						"color": WARN,
						"tag": "MÉDIO",
					})
		"midrange":
			var middle_grave_threshold := ceili(total * 0.40)
			if middle < middle_grave_threshold:
				notes.append({
					"text": "Faltam cartas de custo 3 a 5 (%d). Midrange precisa ocupar bem o meio da partida." % middle,
					"color": BAD,
					"tag": "GRAVE",
				})
			elif middle < ceili(total * 0.50):
				notes.append({
					"text": ("A curva de meio de jogo está quase lá, mas %d cartas de custo 3 a 5 podem deixar "
						+ "alguns turnos sem pressão.") % middle,
					"color": WARN,
					"tag": "MÉDIO",
				})
			if cheap < 4:
				notes.append({
					"text": "Poucas cartas baratas podem fazer você perder o tabuleiro antes das ameaças médias chegarem.",
					"color": WARN,
					"tag": "MÉDIO",
				})
			if _assistant_focus == "pressure" and middle_units < ceili((_commander_deck_size() if _commander_mode() else DeckDB.required_deck_size(_cards)) * 0.30):
				notes.append({
					"text": "Pressão constante precisa de ameaças no meio da curva: há só %d criaturas de custo 3 a 5." % middle_units,
					"color": WARN,
					"tag": "MÉDIO",
				})
			elif _assistant_focus == "value":
				if unrestricted_targeted_removal < 3:
					notes.append({
						"text": ("Midrange de valor ganha com trocas favoráveis: há só %d remoções diretas "
							+ "irrestritas (meta: 3).") % unrestricted_targeted_removal,
						"color": WARN,
						"tag": "MÉDIO",
					})
				if card_selection < 3:
					notes.append({
						"text": ("Midrange de valor precisa manter recursos: há só %d formas de comprar ou "
							+ "selecionar cartas (meta: 3).") % card_selection,
						"color": WARN,
						"tag": "MÉDIO",
					})
				if soft_removal < 2:
					notes.append({
						"text": ("Midrange de valor também precisa de respostas flexíveis: há só %d efeitos que "
							+ "enfraquecem ou tiram criaturas inimigas.") % soft_removal,
						"color": WARN,
						"tag": "MÉDIO",
					})
		"control":
			for role in [
				[control_draw, DeckAutofill.CONTROL_DRAW_GOAL, "compra de cartas"],
				[control_point, DeckAutofill.CONTROL_POINT_GOAL, "remoção pontual"],
				[control_area, DeckAutofill.CONTROL_AREA_GOAL, "remoção em área"],
			]:
				if int(role[0]) < int(role[1]):
					notes.append({
						"text": "Control: %s (%d/%d cartas recomendadas)." % [role[2], role[0], role[1]],
						"color": WARN,
						"tag": "MÉDIO",
					})
			if soft_removal < 3:
				notes.append({
					"text": ("Controle também se beneficia de respostas flexíveis: há só %d efeitos de dano, "
						+ "controle ou enfraquecimento de criaturas.") % soft_removal,
					"color": WARN,
					"tag": "MÉDIO",
				})
			if sustain < 2:
				notes.append({
					"text": "Para vencer por desgaste, há só %d cartas de cura ou proteção." % sustain,
					"color": WARN,
					"tag": "MÉDIO",
				})
			if repeatable_sustain < 1:
				notes.append({
					"text": "Considere uma fonte recorrente de cura ou proteção para sustentar o plano de desgaste.",
					"color": WARN,
					"tag": "MÉDIO",
				})
			if _assistant_focus == "late":
				if late_threats < 3:
					notes.append({
						"text": ("Você escolheu vencer no fim de jogo, mas há só %d criaturas grandes (custo 6 ou mais). "
							+ "Inclua mais finalizadores para transformar o controle da mesa em vitória.") % late_threats,
						"color": BAD,
						"tag": "GRAVE",
					})
				elif late_threats < 7:
					notes.append({
						"text": ("O plano de fim de jogo já tem %d criaturas grandes, mas pode faltar uma margem de "
							+ "finalizadores para fechar partidas longas com consistência.") % late_threats,
						"color": WARN,
						"tag": "MÉDIO",
					})
		"combo":
			if _assistant_focus == "spells":
				if spells < 6:
					notes.append({
						"text": ("Um combo de efeitos ainda tem poucas magias (%d). Defina as peças e inclua meios "
							+ "de encontrá-las.") % spells,
						"color": BAD,
						"tag": "GRAVE",
					})
				elif spells < 9:
					notes.append({
						"text": ("O plano de combo já tem algumas magias, mas %d ainda pode ser pouco para encontrar "
							+ "as peças com regularidade.") % spells,
						"color": WARN,
						"tag": "MÉDIO",
					})
				if card_selection > 0 and card_selection < 3:
					notes.append({
						"text": ("Combos precisam de consistência: só %d cartas compram ou selecionam cartas. "
							+ "Procure mais formas de achar suas peças.") % card_selection,
						"color": WARN,
						"tag": "MÉDIO",
					})
			else:
				var dominant := 0
				for specie in tribe:
					dominant = maxi(dominant, int(tribe[specie]))
				if dominant < 8:
					notes.append({
						"text": ("A sinergia de tribo ainda não apareceu: a tribo mais presente ocupa só %d cartas. "
							+ "Concentre mais o deck numa tribo.") % dominant,
						"color": BAD,
						"tag": "GRAVE",
					})
				elif dominant < 12:
					notes.append({
						"text": ("A tribo principal já aparece em %d cartas, mas mais cópias podem deixar a sinergia "
							+ "de tribo mais consistente.") % dominant,
						"color": WARN,
						"tag": "MÉDIO",
					})
		"unsure":
			if cheap < 4:
				notes.append({
					"text": "Dica de iniciante: coloque algumas cartas de custo 0 a 2 para ter o que jogar cedo.",
					"color": WARN,
					"tag": "DICA",
				})
			if units == 0:
				notes.append({
					"text": ("O deck ainda não tem criaturas. Criaturas ajudam a disputar a mesa e tornam a primeira "
						+ "versão mais fácil de jogar."),
					"color": WARN,
					"tag": "DICA",
				})
	return notes

func _note(text: String, color: Color, tag: String) -> Control:
	var panel := PanelContainer.new()
	var panel_style := UITheme.box(Color(color, NOTE_BACKGROUND_ALPHA), 8, Color(color, 0.75), 2)
	panel_style.content_margin_left = NOTE_PADDING.x
	panel_style.content_margin_right = NOTE_PADDING.x
	panel_style.content_margin_top = NOTE_PADDING.y
	panel_style.content_margin_bottom = NOTE_PADDING.y
	panel.add_theme_stylebox_override("panel", panel_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var chip := _lbl(tag, NOTE_TAG_FONT_SIZE, color.lightened(0.35), "heavy")
	chip.custom_minimum_size = Vector2(NOTE_TAG_WIDTH, 0)
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(chip)
	var message := _lbl(text, NOTE_FONT_SIZE, UITheme.TEXT, "body")
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message.custom_minimum_size = Vector2(_deck_panel_width() - NOTE_TAG_WIDTH - 2.0 * NOTE_PADDING.x - 40.0, 0)
	row.add_child(message)
	return panel

func _set_deck_grid_mode(in_grid: bool) -> void:
	if _deck_grid_mode == in_grid:
		return
	_deck_grid_mode = in_grid
	_apply_deck_view_mode()
	_deck_view_scroll.scroll_vertical = 0
	_refresh_deck_cards_view(_incarnation_id)


func _apply_deck_view_mode() -> void:
	_list_box.visible = not _deck_grid_mode
	_deck_grid.visible = _deck_grid_mode
	_view_buttons[int(_deck_grid_mode)].set_pressed_no_signal(true)
	for i in _view_buttons.size():
		_view_buttons[i].theme_type_variation = &"PrimaryButton" if i == int(_deck_grid_mode) else &""
	for widget in _deck_view_reports:
		widget.visible = not _deck_grid_mode
	if not _is_compact():
		_deck_view_scroll.custom_minimum_size.y = 294.0 if _deck_grid_mode else 200.0
		_deck_view_warning_scroll.custom_minimum_size.y = 46.0 if _deck_grid_mode else 128.0


func _refresh_deck_cards_view(incarnation: String) -> void:
	if not _deck_grid_mode:
		_refresh_list(incarnation)
		return
	var reserved := _commander if _commander_mode() else incarnation
	_deck_grid.show_deck(_cards, reserved,
		func(id: String) -> bool:
			return (not _grand_commander_mode() or _count_copies(_cards) < _commander_deck_size()) and int(_cards.get(id, 0)) < _copy_limit(id) and not _outside_deck_domain(id) and not _commander_champion_cap_reached(id),
		func(id: String) -> bool:
			return int(_cards.get(id, 0)) > 0)

func _refresh_list(incarnation: String) -> void:
	var ordered: Array = DeckDB.sorted_cards(_cards).keys()
	ordered.erase(incarnation)
	if _cards.has(incarnation):
		ordered.push_front(incarnation)
	for card_id in _list_rows.keys():
		if not _cards.has(card_id):
			var stale: Control = _list_rows[card_id]["wrap"]
			_list_box.remove_child(stale)
			stale.queue_free()
			_list_rows.erase(card_id)
	for index in ordered.size():
		var card_id := String(ordered[index])
		if not _list_rows.has(card_id):
			_list_rows[card_id] = _make_list_row(card_id, card_id == incarnation)
			_list_box.add_child(_list_rows[card_id]["wrap"])
		var entry: Dictionary = _list_rows[card_id]
		var row := entry["row"] as DecklistRow
		row.copies = int(_cards[card_id])
		row.is_incarnation = card_id == incarnation
		row.queue_redraw()
		if entry.has("plus"):
			(entry["plus"] as Button).disabled = (row.copies >= _copy_limit(card_id) or card_id == incarnation
				or _commander_champion_cap_reached(card_id) or _outside_deck_domain(card_id))
			(entry["plus"] as Button).tooltip_text = _commander_champion_cap_message() if _commander_champion_cap_reached(card_id) else ""
			(entry["minus"] as Button).disabled = row.copies <= (1 if card_id == incarnation else 0)
		_list_box.move_child(entry["wrap"], index)

func _make_list_row(card_id: String, is_incarnation: bool) -> Dictionary:
	var wrap := HBoxContainer.new()
	wrap.add_theme_constant_override("separation", 6)
	var row := DecklistRow.new().setup(card_id, int(_cards[card_id]), is_incarnation)
	row.tapped.connect(_inspect)
	row.tooltip_text = "Clique para ver a carta"
	wrap.add_child(row)
	var entry := {"wrap": wrap, "row": row}
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var plus := _btn("+", func(): _add_card(card_id), false, 18)
	plus.custom_minimum_size = Vector2(44, 38)
	var minus := _btn("-", func(): _remove_card(card_id), false, 18)
	minus.custom_minimum_size = Vector2(44, 38)
	minus.disabled = int(_cards[card_id]) <= (1 if is_incarnation else 0)
	buttons.add_child(plus)
	buttons.add_child(minus)
	wrap.add_child(buttons)
	entry["plus"] = plus
	entry["minus"] = minus
	return entry
