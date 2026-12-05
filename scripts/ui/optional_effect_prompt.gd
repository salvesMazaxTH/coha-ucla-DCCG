extends CanvasLayer
## "EFEITO OPCIONAL" prompt: dim veil, the card art big on the left, and a column with two large raised
## buttons on the right (ATIVAR EFEITO / PULAR EFEITO). Mandatory: only the buttons answer it.
## Usage: add_child(prompt) after filling the fields; `answered` is called once with true (activate) or false (skip).
const CardView := preload("res://scripts/game/field_card_view.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const ClickSound := preload("res://assets/sfx/confirmation_001.ogg")

var definition: Dictionary = {}
var cost := 0
var power := 0
var title_text := "EFEITO OPCIONAL"
## Short explanation of what activating does (optional, shown under the title).
var detail_text := ""
var yes_label := "ATIVAR EFEITO"
var no_label := "PULAR EFEITO"
var answered := Callable()

var content: Control
var big: Control
var column: VBoxContainer
var _done := false

func _ready() -> void:
	layer = 110
	content = Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.theme = UI.make()
	add_child(content)
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0.82)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	content.add_child(veil)
	big = CardView.new()
	big.set_card(String(definition.get("name", "")), cost, power, true, "", false, "", "", false, false, String(definition.get("art", "")), definition)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(big)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(column)
	column.add_child(_title_label())
	if not detail_text.is_empty():
		column.add_child(_detail_label())
	column.add_child(_choice_button(yes_label, &"BlueButton", true))
	column.add_child(_choice_button(no_label, &"BlueSkipButton", false))
	content.resized.connect(_layout)
	_layout()

func _layout() -> void:
	var stage := content.size
	var scale_factor := minf(stage.x / 1600.0, stage.y / 900.0)
	var card_scale := minf(4.18, (stage.y - 150 * scale_factor) / 170.0)
	var card_size := Vector2(120, 170) * card_scale
	var panel_x := stage.x / 2.0 - 90 * scale_factor
	var top := (stage.y - card_size.y) / 2.0
	big.position = Vector2(panel_x - 28 * scale_factor - card_size.x, top)
	big.custom_minimum_size = card_size
	big.size = card_size
	var column_width := minf(stage.x - 40 * scale_factor - panel_x, 520.0 * maxf(scale_factor, 0.6))
	column.position = Vector2(panel_x, top)
	column.size = Vector2(column_width, card_size.y)
	for child in column.get_children():
		if child is Button:
			child.custom_minimum_size = Vector2(column_width, 92.0 * maxf(scale_factor, 0.6))

func _title_label() -> Label:
	var label := Label.new()
	label.text = title_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI.font_for_text("title_bold", title_text))
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", UI.GOLD_LIGHT)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 6)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _detail_label() -> Label:
	var label := Label.new()
	label.text = detail_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI.font_for_text("bold", detail_text))
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", UI.TEXT)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _choice_button(text_value: String, variation: StringName, value: bool) -> Button:
	var button := Button.new()
	button.text = text_value
	button.theme_type_variation = variation
	button.add_theme_font_override("font", UI.font_for_text("title_bold", text_value))
	button.custom_minimum_size = Vector2(0, 92)
	button.pressed.connect(_answer.bind(value))
	return button

func _answer(value: bool) -> void:
	if _done:
		return
	_done = true
	var sound := AudioStreamPlayer.new()
	sound.stream = ClickSound
	sound.finished.connect(sound.queue_free)
	get_parent().add_child(sound)
	sound.play()
	var callback := answered
	queue_free()
	if callback.is_valid():
		callback.call(value)
