extends CanvasLayer
## Confirmation shown before resolving a turn when the player's hand is at its limit.

signal confirmed
signal cancelled

const UI := preload("res://scripts/ui/ui_theme.gd")

var hand_size := 0
var hand_limit := 7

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
	panel.custom_minimum_size = Vector2(maxf(320.0, minf(650.0, get_viewport().get_visible_rect().size.x - 40.0)), 0)
	panel.add_theme_stylebox_override("panel", UI.box(Color("#17121a"), 16, Color("#f1ae43"), 2, 28))
	center.add_child(panel)

	var padding := MarginContainer.new()
	padding.add_theme_constant_override("margin_left", 28)
	padding.add_theme_constant_override("margin_right", 28)
	padding.add_theme_constant_override("margin_top", 26)
	padding.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(padding)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	padding.add_child(body)

	var heading_row := HBoxContainer.new()
	heading_row.alignment = BoxContainer.ALIGNMENT_CENTER
	heading_row.add_theme_constant_override("separation", 16)
	body.add_child(heading_row)

	var warning_icon := PanelContainer.new()
	warning_icon.custom_minimum_size = Vector2(64, 64)
	warning_icon.add_theme_stylebox_override("panel", UI.box(Color("#f1ae43"), 16, Color("#ffe3a0"), 2, 8))
	heading_row.add_child(warning_icon)
	var icon_label := Label.new()
	icon_label.text = "!"
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_label.add_theme_font_override("font", UI.font("heavy"))
	icon_label.add_theme_font_size_override("font_size", 48)
	icon_label.add_theme_color_override("font_color", Color("#241608"))
	warning_icon.add_child(icon_label)

	var heading := Label.new()
	heading.text = "ATENÇÃO · MÃO CHEIA"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", UI.font_for_text("title_bold", heading.text))
	heading.add_theme_font_size_override("font_size", 29)
	heading.add_theme_color_override("font_color", Color("#ffd47b"))
	heading_row.add_child(heading)

	var rule := ColorRect.new()
	rule.color = Color("#b47d32")
	rule.custom_minimum_size.y = 2
	body.add_child(rule)

	var count_label := Label.new()
	count_label.text = "Sua mão está com %d cartas; o limite é %d." % [hand_size, hand_limit]
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	count_label.add_theme_font_override("font", UI.font("heavy"))
	count_label.add_theme_font_size_override("font_size", 21)
	count_label.add_theme_color_override("font_color", UI.TEXT)
	body.add_child(count_label)

	var details := Label.new()
	details.text = "Se, depois de resolver o turno, sua mão continuar acima de %d cartas, as cartas mais recentes serão descartadas automaticamente no fim dele." % hand_limit
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_override("font", UI.font("body"))
	details.add_theme_font_size_override("font_size", 19)
	details.add_theme_color_override("font_color", UI.TEXT_DIM)
	body.add_child(details)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	body.add_child(actions)

	var back := Button.new()
	back.text = "VOLTAR AO PLANO"
	back.custom_minimum_size = Vector2(220, 54)
	back.theme_type_variation = &"Button"
	back.add_theme_font_override("font", UI.font("heavy"))
	back.add_theme_font_size_override("font_size", 17)
	back.pressed.connect(_cancel)
	actions.add_child(back)

	var resolve := Button.new()
	resolve.text = "CONFIRMAR E RESOLVER"
	resolve.custom_minimum_size = Vector2(250, 54)
	resolve.theme_type_variation = &"PrimaryButton"
	resolve.add_theme_font_override("font", UI.font_for_text("plate_name", resolve.text))
	resolve.add_theme_font_size_override("font_size", 17)
	resolve.pressed.connect(_confirm)
	actions.add_child(resolve)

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
