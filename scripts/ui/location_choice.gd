extends CanvasLayer

signal chosen(location: int)

const CardView := preload("res://scripts/game/field_card_view.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")

var definition: Dictionary = {}
var snapshot: Dictionary = {}

func _ready() -> void:
	layer = 110
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.make()
	add_child(root)
	var veil := ColorRect.new()
	veil.color = Color(0.015, 0.025, 0.045, 0.91)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 55)
	center.add_child(layout)
	var card := CardView.new()
	card.custom_minimum_size = Vector2(230, 330)
	card.set_card(String(definition.get("name", "")), int(definition.get("cost", 0)), 0, true, "", false, "", "", false, false, String(definition.get("art", "")), definition)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(card)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 450
	column.add_theme_constant_override("separation", 14)
	layout.add_child(column)
	var eyebrow := Label.new()
	eyebrow.text = "AVALANCHE  /  FEITIÇO DE GELO"
	eyebrow.add_theme_color_override("font_color", Color("8ac8da"))
	eyebrow.add_theme_font_size_override("font_size", 14)
	column.add_child(eyebrow)
	var title := Label.new()
	title.text = "Escolha o Local"
	title.add_theme_font_override("font", UI.font_for_text("title_bold", title.text))
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("fff0c6"))
	column.add_child(title)
	var detail := Label.new()
	detail.text = "A avalanche atingirá as criaturas inimigas presentes no Local escolhido quando o feitiço resolver."
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 17)
	detail.add_theme_color_override("font_color", Color("bed0d2"))
	column.add_child(detail)
	for loc in range(2):
		var count := 0
		for unit in snapshot["players"][1]["board"][loc]:
			if unit != null:
				count += 1
		var button := Button.new()
		button.text = ("I   ·   ESQUERDA" if loc == 0 else "II   ·   DIREITA") + "     %d inimiga(s)" % count
		button.custom_minimum_size.y = 68
		button.theme_type_variation = &"BlueButton"
		button.pressed.connect(_select.bind(loc))
		column.add_child(button)
	var cancel := Button.new()
	cancel.text = "CANCELAR"
	cancel.custom_minimum_size.y = 44
	cancel.pressed.connect(queue_free)
	column.add_child(cancel)
	root.modulate.a = 0.0
	create_tween().tween_property(root, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _select(location: int) -> void:
	chosen.emit(location)
	queue_free()
