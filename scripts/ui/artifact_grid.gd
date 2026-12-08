extends Control
## A scrollable gallery of both visible and hidden piles. Only rows in view have CardViews.

const Rail = preload("res://scripts/ui/artifact_rail.gd")
const COLS := 6
const CARD_SCALE := 0.86
const ROW := 188
const CELL := 137
const PANEL_SIZE := Vector2(898, 682)

signal closed
signal chosen(card: CardView, inspect: bool)

var side := 0
var enchantments := false
var _scroll: ScrollContainer
var _canvas: Control
var _heading: Label
var _hint: Label
var _entries: Array = []
var _mounted := {}
var _touch_index := -1
var _touch_y := 0.0
var _touch_total := 0.0
var _swiping := false


var _commander_rules := false


func setup(stage_size: Vector2, player: int, mine: bool, tint: Color, commander_rules := false, show_enchantments := false) -> void:
	enchantments = show_enchantments
	_commander_rules = commander_rules
	side = player
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 44
	gui_input.connect(func(event: InputEvent):
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
			closed.emit()
	)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.018, 0.035, 0.77)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	var panel := Panel.new()
	panel.position = ((stage_size - PANEL_SIZE) / 2.0).round()
	panel.size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var edge := Color("#bb9dea") if enchantments else Color("#bc9d69").lerp(tint, 0.27)
	panel.add_theme_stylebox_override("panel", UITheme.box(Color("#100e18"), 15, edge, 1, 20))
	add_child(panel)
	var accent_line := ColorRect.new()
	accent_line.position = Vector2(29, 77)
	accent_line.size = Vector2(PANEL_SIZE.x - 58, 1)
	accent_line.color = Color(edge, 0.52)
	accent_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(accent_line)
	var title := "Seus artefatos" if mine else "Artefatos do oponente"
	if enchantments:
		title = "Seus encantamentos" if mine else "Encantamentos do oponente"
	_heading = _label(title, 29, Color("#eddef6") if enchantments else Color("#f5e6c8"))
	_heading.position = Vector2(29, 17)
	panel.add_child(_heading)
	_hint = _label("", 16, Color("#c8b79f"))
	_hint.position = Vector2(30, 53)
	panel.add_child(_hint)
	var close := Button.new()
	close.text = "Fechar"
	close.focus_mode = Control.FOCUS_NONE
	close.position = Vector2(PANEL_SIZE.x - 122, 21)
	close.size = Vector2(94, 40)
	close.add_theme_font_size_override("font_size", 17)
	close.add_theme_stylebox_override("normal", UITheme.box(Color("#231b29"), 7, Color(edge, 0.60), 1))
	close.add_theme_stylebox_override("hover", UITheme.box(Color("#382838"), 7, edge, 1))
	close.pressed.connect(func(): closed.emit())
	panel.add_child(close)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(26, 91)
	_scroll.size = Vector2(PANEL_SIZE.x - 49, PANEL_SIZE.y - 110)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float): _mount_rows())
	panel.add_child(_scroll)
	_canvas = Control.new()
	_canvas.custom_minimum_size.x = COLS * CELL
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_canvas)


func _label(value: String, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", UITheme.font("bold"))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func refresh(entries: Array, aiming: bool) -> void:
	var count := 0
	for entry: Dictionary in entries:
		count += int(entry["count"])
	var kind := ("encantamento" if count == 1 else "encantamentos") if enchantments else ("artefato" if count == 1 else "artefatos")
	_hint.text = "%d %s · %s" % [count, kind, "Selecione um alvo destacado" if aiming else "Toque ou clique para inspecionar"]
	if entries == _entries:
		return
	_entries = entries
	for index in _mounted.keys():
		_unmount(index)
	_canvas.custom_minimum_size.y = 6 + ceili(float(entries.size()) / COLS) * ROW
	_mount_rows()


func _unmount(index: int) -> void:
	var view: CardView = _mounted[index]
	_canvas.remove_child(view)
	view.queue_free()
	_mounted.erase(index)


func _mount_rows() -> void:
	if not is_instance_valid(_canvas):
		return
	var first := maxi(0, floori(float(_scroll.scroll_vertical) / ROW) - 1) * COLS
	var last := mini(_entries.size(), (ceili(float(_scroll.scroll_vertical + _scroll.size.y) / ROW) + 1) * COLS)
	for index: int in _mounted.keys():
		if index < first or index >= last:
			_unmount(index)
	for index in range(first, last):
		if _mounted.has(index):
			continue
		var entry: Dictionary = _entries[index]
		var view := CardView.new().setup(entry["id"], entry["view"], CARD_SCALE)
		view.commander_rules = _commander_rules
		view.position = Vector2(15 + (index % COLS) * CELL, 14 + (index / COLS) * ROW)
		view.text_suffix = entry["suffix"]
		view.tooltip_text = entry["name"]
		view.highlight = entry["outline"]
		view.ability_ready = entry["ability"]
		view.left_clicked.connect(func(card: CardView): chosen.emit(card, false))
		view.right_clicked.connect(func(card: CardView): chosen.emit(card, true))
		Rail.dress_stack(view, int(entry["count"]))
		_canvas.add_child(view)
		_mounted[index] = view


func _input(event: InputEvent) -> void:
	if not is_instance_valid(_scroll) or not is_visible_in_tree() or get_parent().get("overlay") != null:
		return
	if event is InputEventScreenTouch:
		if event.pressed and Rect2(Vector2.ZERO, _scroll.size).has_point(_scroll.get_global_transform_with_canvas().affine_inverse() * event.position):
			_touch_index = event.index
			_touch_y = (_scroll.get_global_transform_with_canvas().affine_inverse() * event.position).y
			_touch_total = 0.0
			_swiping = false
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			if _swiping:
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var local_pos: Vector2 = _scroll.get_global_transform_with_canvas().affine_inverse() * event.position
		var dy: float = local_pos.y - _touch_y
		_touch_y = local_pos.y
		_touch_total += dy
		if not _swiping and absf(_touch_total) >= 9.0:
			_swiping = true
			dy = _touch_total
			for view: CardView in _mounted.values():
				view.finish_pointer_interaction()
		if _swiping:
			_scroll.scroll_vertical -= roundi(dy)
			get_viewport().set_input_as_handled()
