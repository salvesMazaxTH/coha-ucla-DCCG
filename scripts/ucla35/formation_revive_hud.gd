extends ColorRect
## Explicit creature selection from the Formation graveyard for Ossuário.
signal choice_requested(index: int)
signal card_inspected(id: String)
const UI := preload("res://scripts/ucla35/visual/theme.gd")
var _list: VBoxContainer
var _title: Label
var _hint: Label
var _cancel: Button
var _choices: Array = []
var _submitting := false

func _ready() -> void:
	size = Vector2(1440, 1130)
	color = Color("#080a14cc")
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 44
	theme = UITheme.make()
	var panel := Panel.new()
	panel.position = Vector2(415, 253)
	panel.size = Vector2(610, 624)
	panel.add_theme_stylebox_override("panel", UI.box(Color("#171a28"), 16, Color("#8e744a"), 2, 18))
	add_child(panel)
	_title = _label(panel, "OSSUÁRIO SEM FUNDO", Rect2(20, 15, 570, 42), 29, UI.GOLD_LIGHT)
	_hint = _label(panel, "Escolha uma criatura do seu Cemitério.", Rect2(20, 62, 570, 42), 23, Color("#f6eee3"))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(26, 120)
	scroll.size = Vector2(558, 413)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 9)
	scroll.add_child(_list)
	_cancel = Button.new()
	_cancel.position = Vector2(182, 551)
	_cancel.size = Vector2(246, 49)
	_cancel.text = "CANCELAR"
	_cancel.pressed.connect(_choose.bind(-1))
	panel.add_child(_cancel)
	hide()

func _label(parent: Control, value: String, rect: Rect2, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UI.font("heavy"))
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label

func present(choices: Array, title := "OSSUÁRIO SEM FUNDO", hint := "Escolha uma criatura do seu Cemitério.", allow_cancel := true) -> void:
	_title.text = title
	_hint.text = hint
	_cancel.visible = allow_cancel
	if choices.is_empty():
		dismiss()
		return
	if not visible or _choices != choices:
		_choices = choices.duplicate(true)
		for old in _list.get_children():
			_list.remove_child(old)
			old.queue_free()
		for entry: Dictionary in _choices:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_list.add_child(row)
			var select := Button.new()
			select.text = "(%d)  %s" % [int(entry.cost), String(entry.name)]
			select.tooltip_text = String(entry.name)
			select.custom_minimum_size.y = 48
			select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			select.clip_text = true
			select.alignment = HORIZONTAL_ALIGNMENT_LEFT
			select.theme_type_variation = "PrimaryButton"
			select.pressed.connect(_choose.bind(int(entry.index)))
			row.add_child(select)
			var inspect := Button.new()
			inspect.text = "VER"
			inspect.custom_minimum_size = Vector2(70, 48)
			inspect.pressed.connect(func(): card_inspected.emit(String(entry.id)))
			row.add_child(inspect)
	_submitting = false
	_cancel.disabled = false
	show()

func dismiss() -> void:
	_choices.clear()
	hide()

func _choose(index: int) -> void:
	if not visible or _submitting or (index < 0 and not _cancel.visible) or (index >= 0 and not _choices.any(func(choice): return int(choice.index) == index)):
		return
	_submitting = true
	_cancel.disabled = true
	choice_requested.emit(index)
