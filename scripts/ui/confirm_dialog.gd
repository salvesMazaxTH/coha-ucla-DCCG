extends CanvasLayer
## Generic modal confirmation in the match's visual style (title, message, cancel/confirm).

signal confirmed
signal cancelled

const UI := preload("res://scripts/ui/ui_theme.gd")

var heading_text := ""
var message_text := ""
var cancel_text := "CANCELAR"
var confirm_text := "CONFIRMAR"

func _ready() -> void:
	layer = 150
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.make()
	add_child(root)

	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.012, 0.025, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(maxf(320.0, minf(560.0, get_viewport().get_visible_rect().size.x - 40.0)), 0)
	panel.add_theme_stylebox_override("panel", UI.box(Color("#17121a"), 16, Color("#f1ae43"), 2, 28))
	center.add_child(panel)

	var padding := MarginContainer.new()
	for side in ["left", "right"]:
		padding.add_theme_constant_override("margin_%s" % side, 28)
	for side in ["top", "bottom"]:
		padding.add_theme_constant_override("margin_%s" % side, 26)
	panel.add_child(padding)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	padding.add_child(body)

	var heading := Label.new()
	heading.text = heading_text
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", UI.font_for_text("title_bold", heading.text))
	heading.add_theme_font_size_override("font_size", 29)
	heading.add_theme_color_override("font_color", Color("#ffd47b"))
	body.add_child(heading)

	var rule := ColorRect.new()
	rule.color = Color("#b47d32")
	rule.custom_minimum_size.y = 2
	body.add_child(rule)

	var message := Label.new()
	message.text = message_text
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_override("font", UI.font("body"))
	message.add_theme_font_size_override("font_size", 19)
	message.add_theme_color_override("font_color", UI.TEXT_DIM)
	body.add_child(message)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	body.add_child(actions)

	var back := Button.new()
	back.text = cancel_text
	back.custom_minimum_size = Vector2(200, 54)
	back.theme_type_variation = &"Button"
	back.add_theme_font_override("font", UI.font("heavy"))
	back.add_theme_font_size_override("font_size", 17)
	back.pressed.connect(_cancel)
	actions.add_child(back)

	var accept := Button.new()
	accept.text = confirm_text
	accept.custom_minimum_size = Vector2(220, 54)
	accept.theme_type_variation = &"PrimaryButton"
	accept.add_theme_font_override("font", UI.font_for_text("plate_name", accept.text))
	accept.add_theme_font_size_override("font_size", 17)
	accept.pressed.connect(_confirm)
	actions.add_child(accept)

	back.grab_focus()
	var appear := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	root.modulate.a = 0.0
	appear.tween_property(root, "modulate:a", 1.0, 0.18)

func _confirm() -> void:
	hide()
	confirmed.emit()
	queue_free()

func _cancel() -> void:
	hide()
	cancelled.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
