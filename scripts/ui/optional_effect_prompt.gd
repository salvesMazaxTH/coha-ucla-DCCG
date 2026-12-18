extends VBoxContainer
## Portrait-and-two-button optional choice, ported from the UCLA 3 Voltexz prompt.
## The host owns the veil and the rules. This control only returns activate/skip once.

const CARD_SCALE := 3.35
const COLUMN_WIDTH := 452.0

var _answered := Callable()
var _done := false
var _accept: Button
var _skip: Button


func setup(card_id: String, detail: String, callback: Callable, instance: Dictionary = {},
		title := "EFEITO OPCIONAL", can_activate := true, can_skip := true, commander_rules := false, view_table: Button = null,
		accept_label := "ATIVAR EFEITO", skip_label := "PULAR EFEITO") -> VBoxContainer:
	name = "OptionalEffectPrompt"
	_answered = callback
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 58)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	var portrait := CardView.new().setup(card_id, instance, CARD_SCALE)
	portrait.commander_rules = commander_rules
	portrait.name = "OptionalSourceCard"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)

	var column := VBoxContainer.new()
	column.name = "OptionalDecision"
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.custom_minimum_size.x = COLUMN_WIDTH
	column.add_theme_constant_override("separation", 20)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	column.add_child(_label(title, "title_bold", 28, UITheme.GOLD_LIGHT, 5))
	if not detail.strip_edges().is_empty():
		column.add_child(_label(CommanderWording.render(detail, commander_rules), "bold", 23, UITheme.TEXT, 2))
	_accept = _choice_button(accept_label, true, can_activate)
	_skip = _choice_button(skip_label, false, can_skip)
	column.add_child(_accept)
	column.add_child(_skip)
	if view_table != null:
		column.add_child(view_table)
	return self


func _label(text_value: String, face: String, px: int, ink: Color, outline: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", UITheme.font(face))
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_outline_color", Color("#070811"))
	label.add_theme_constant_override("outline_size", outline)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _choice_button(text_value: String, value: bool, allowed: bool) -> Button:
	var face := Color("#2f7fe0") if value else Color("#1e3a66")
	var rim := Color("#8cc4ff") if value else Color("#5f86bf")
	var lip := Color("#164a96") if value else Color("#0f2140")
	var button := Button.new()
	button.name = "ActivateEffect" if value else "SkipEffect"
	button.text = text_value
	button.disabled = not allowed
	button.custom_minimum_size = Vector2(COLUMN_WIDTH, 92)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UITheme.font("title_bold"))
	button.add_theme_font_size_override("font_size", 28)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("#8290a8"))
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	button.add_theme_constant_override("outline_size", 4)
	button.add_theme_stylebox_override("normal", _raised_face(face, lip, 7, Color(0, 0, 0, 0.55)))
	button.add_theme_stylebox_override("hover", _raised_face(face.lightened(0.15), lip.lightened(0.08), 7, Color(rim, 0.6)))
	button.add_theme_stylebox_override("pressed", _raised_face(face.darkened(0.15), lip, 2, Color(0, 0, 0, 0.4)))
	button.add_theme_stylebox_override("disabled", _raised_face(face.darkened(0.55), lip.darkened(0.4), 7, Color(0, 0, 0, 0.3)))
	var focus := UITheme.box(Color.TRANSPARENT, 14, rim.lightened(0.22), 2)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(_answer.bind(value))
	return button


func _raised_face(face: Color, lip: Color, lip_height: int, glow: Color) -> StyleBoxFlat:
	var style := UITheme.box(face, 14)
	style.border_color = lip
	style.border_width_bottom = lip_height
	style.shadow_color = glow
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 14 + (7 - lip_height)
	style.content_margin_bottom = 14
	return style


func _answer(value: bool) -> void:
	if _done or (value and _accept.disabled) or (not value and _skip.disabled):
		return
	_done = true
	_accept.disabled = true
	_skip.disabled = true
	var click_audio := get_node_or_null("/root/Sfx")
	if click_audio != null:
		click_audio.call("play", "ui_click")
	if _answered.is_valid():
		_answered.call(value)
