extends ColorRect
## Port of the UCLA 1 graveyard viewer, using the 3.5 deck faces and actual grave entries.
const Glyphs := preload("res://scripts/ui/hub_glyph_icon.gd")
const FILTERS := [["all", "TODAS"], ["unit", "CRIATURAS"], ["spell", "FEITIÇOS"], ["artifact", "ARTEFATOS"], ["enchantment", "ENCANTAMENTOS"]]
const WIDTH := 1180.0
const HEIGHT := 800.0
const CART_SCALE := 1.1
signal dismissed
signal inspect_card(id: String)

var viewer_inspecting := false
var _panel: PanelContainer
var _scroll: ScrollContainer
var _grid: GridContainer
var _cards: Array = []
var _owner := ""
var _format := "formation"
var _filter := "all"
var _touch_id := -1
var _origin := Vector2.ZERO
var _last_swipe := -1000
var _swiping := false

func _ready() -> void:
	color = Color(0, 0, 0, 0.78)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UITheme.make()
	z_index = 44
	size = Vector2(1440, 1130)
	_panel = PanelContainer.new()
	_panel.name = "GraveyardBrowserPanel"
	var plate := UITheme.panel(14)
	plate.set_content_margin_all(28)
	plate.set_border_width_all(2)
	plate.border_color = Color(UITheme.GOLD, 0.6)
	plate.shadow_size = 40
	plate.bg_color = Color("#0e0c14", 0.97)
	_panel.add_theme_stylebox_override("panel", plate)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.custom_minimum_size = Vector2(minf(size.x - 80.0, WIDTH), HEIGHT)
	_panel.size = _panel.custom_minimum_size
	_panel.position = (size - _panel.size) * 0.5
	add_child(_panel)
	gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			accept_event()
			dismissed.emit())

func present(cards: Array, owner: String, format: String) -> void:
	var new_view := owner != _owner
	_owner = owner
	_format = format
	if new_view:
		_filter = "all"
	_refresh(cards, not new_view)

func refresh_if_changed(cards: Array) -> void:
	if _cards != cards:
		_refresh(cards, true)

func _refresh(cards: Array, keep_scroll: bool) -> void:
	var old_scroll := _scroll.scroll_vertical if keep_scroll and is_instance_valid(_scroll) else 0
	_cards = cards.duplicate()
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	_scroll = null
	_grid = null
	var entries := _cards.duplicate()
	entries.reverse()
	var counts := {"all": entries.size(), "unit": 0, "spell": 0, "artifact": 0, "enchantment": 0}
	for id: String in entries:
		var card := CardDB.card(id)
		var kind := String(card.get("type", ""))
		if counts.has(kind):
			counts[kind] += 1
		if CardDB.is_unit_artifact(card):
			counts.artifact += 1

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_panel.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	head.add_child(titles)
	var title := _label("CEMITÉRIO", 34, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "title_bold")
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	titles.add_child(title)
	titles.add_child(_label("%s · %d %s" % [_owner, entries.size(), "carta" if entries.size() == 1 else "cartas"], 17, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "body"))
	var close := _button("", false, func(): dismissed.emit())
	close.name = "CloseGraveyard"
	close.tooltip_text = "Fechar Cemitério"
	close.custom_minimum_size = Vector2(52, 48)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Glyphs.attach_to_button(close, Glyphs.Kind.CLOSE, 22.0, UITheme.TEXT, "center")
	head.add_child(close)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.GOLD, 0.3)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	for spec in FILTERS:
		var key: String = spec[0]
		var tab := _button("%s  %d" % [spec[1], counts[key]], _filter == key, _change_filter.bind(key))
		tab.name = "Filter_" + key
		tab.custom_minimum_size.y = 44
		tab.disabled = key != "all" and counts[key] == 0
		tabs.add_child(tab)

	var shown := entries
	if _filter != "all":
		shown = entries.filter(func(id): return CardDB.has_type(CardDB.card(id), _filter))
	if shown.is_empty():
		var empty := VBoxContainer.new()
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.alignment = BoxContainer.ALIGNMENT_CENTER
		empty.add_theme_constant_override("separation", 8)
		empty.add_child(_label("?", 72, Color(UITheme.TEXT, 0.25), HORIZONTAL_ALIGNMENT_CENTER))
		empty.add_child(_label("Nenhuma carta aqui." if entries.is_empty() else "Nenhuma carta deste tipo.", 24, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "title"))
		box.add_child(empty)
		return

	_scroll = ScrollContainer.new()
	_scroll.name = "GraveyardScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.name = "GraveyardCardGrid"
	_grid.columns = maxi(1, int((_panel.custom_minimum_size.x - 72.0) / 146.0))
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid)
	for id: String in shown:
		var d := CardDB.card(id)
		var instance := {}
		var rules := preload("res://scripts/ucla35/format_card_text.gd").rules_text(d.merged({"id":id},true),_format)
		if rules != String(d.get("text","")):
			instance["over"] = {"text":rules}
		var card := CardView.new().setup(id, instance, CART_SCALE)
		card.ucla35_stat_badges = true
		card.left_clicked.connect(_card_clicked.bind(id))
		card.right_clicked.connect(_card_clicked.bind(id))
		_grid.add_child(card)
	CardView.load_queued_arts()
	_restore_scroll.call_deferred(_scroll, old_scroll)

func _restore_scroll(target: ScrollContainer, value: int) -> void:
	if is_instance_valid(target):
		target.scroll_vertical = value

func _change_filter(key: String) -> void:
	_filter = key
	_refresh(_cards.duplicate(), false)

func _button(caption: String, primary: bool, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	if primary:
		button.theme_type_variation = "PrimaryButton"
	button.pressed.connect(pressed)
	return button

func _label(value: String, px: int, color_value: Color, align: HorizontalAlignment, kind := "") -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", px)
	if not kind.is_empty():
		label.add_theme_font_override("font", UITheme.font(kind))
	label.add_theme_color_override("font_color", color_value)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _card_clicked(_card: CardView, id: String) -> void:
	if not viewer_inspecting and Time.get_ticks_msec() - _last_swipe > 250:
		inspect_card.emit(id)

func _input(event: InputEvent) -> void:
	if not visible or viewer_inspecting or not is_instance_valid(_scroll):
		return
	if event is InputEventScreenTouch and not event.pressed:
		if event.index == _touch_id:
			_touch_id = -1
			_swiping = false
		return
	if not "position" in event:
		return
	var xf := _scroll.get_global_transform_with_canvas()
	var local: Vector2 = xf.affine_inverse() * event.position
	if event is InputEventScreenDrag and event.index == _touch_id:
		_swiping = _swiping or event.position.distance_to(_origin) > 12.0
		if _swiping:
			_scroll.scroll_vertical -= int(event.relative.y / maxf(0.001, xf.get_scale().y))
			_last_swipe = Time.get_ticks_msec()
		return
	if not Rect2(Vector2.ZERO, _scroll.size).has_point(local):
		return
	if event is InputEventScreenTouch and event.pressed:
		_touch_id = event.index
		_origin = event.position
		_swiping = false
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll.scroll_vertical += (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1) * 120
		get_viewport().set_input_as_handled()
