extends CanvasLayer
## UCLA 2 card detail layout, adapted to UCLA 3's single Power stat.
const CardView := preload("res://scripts/game/field_card_view.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
var activate_callback := Callable()
var definition: Dictionary = {}
var cost := 0
var power := 0
var status := ""
var content: Control
var big: Control
var panel: RichTextLabel
var close: Button

func _ready() -> void:
	layer = 100
	content = Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.theme = UI.make()
	add_child(content)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.015, 0.012, 0.025, 0.96)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			queue_free()
	)
	content.add_child(backdrop)
	big = CardView.new()
	big.set_card(String(definition.get("name", "")), cost, power, true, "", false, "", "", false, false, String(definition.get("art", "")), definition)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(big)
	panel = RichTextLabel.new()
	panel.bbcode_enabled = true
	panel.selection_enabled = true
	panel.add_theme_font_size_override("normal_font_size", 28)
	panel.add_theme_font_size_override("bold_font_size", 28)
	var rarity := String({"common": "Comum", "epic": "Épica", "legendary": "Lendária", "champion": "Campeão"}.get(String(definition.get("rarity", "")), ""))
	var kind := "Criatura" if String(definition.get("type", "")) == "creature" else "Feitiço"
	panel.text = "[font_size=48][color=#e8c25a]%s[/color][/font_size]\n[color=#aaaaaa]%s · %s · custo %d[/color]\n\n" % [_escape(String(definition.get("name", ""))), kind, rarity, cost]
	if kind == "Criatura":
		panel.text += "[b]Poder atual: %d[/b]\n\n" % power
	panel.text += _escape(String(definition.get("rules_text", "")))
	if not status.is_empty():
		panel.text += "\n\n[color=#aff2e0]%s[/color]" % _escape(status)
	var flavor := String(definition.get("flavor_text", ""))
	if not flavor.is_empty():
		panel.text += "\n\n[i]%s[/i]" % _escape(flavor)
	content.add_child(panel)
	close = Button.new()
	close.text = "FECHAR · Esc"
	close.pressed.connect(queue_free)
	content.add_child(close)
	content.resized.connect(_layout)
	_layout()
	close.grab_focus()
	if activate_callback.is_valid():
		var activate := Button.new()
		activate.text = "PLANEJAR ATIVAÇÃO · 5 mana"
		activate.position = Vector2(panel.position.x, content.size.y - 65)
		activate.size = Vector2(330, 45)
		activate.pressed.connect(func(): activate_callback.call(); queue_free())
		content.add_child(activate)

func _layout() -> void:
	var stage := content.size
	# Same big-card / side-panel composition as UCLA 2, fitted to the viewport.
	var scale_factor := minf(stage.x / 1600.0, stage.y / 900.0)
	var card_scale := minf(4.18, (stage.y - 150 * scale_factor) / 170.0)
	var card_size := Vector2(120, 170) * card_scale
	var panel_x := stage.x / 2.0 - 90 * scale_factor
	big.position = Vector2(panel_x - 28 * scale_factor - card_size.x, (stage.y - card_size.y) / 2)
	big.custom_minimum_size = card_size
	big.size = card_size
	panel.position = Vector2(panel_x, 135 * scale_factor)
	panel.size = Vector2(stage.x - panel_x - 40 * scale_factor, stage.y - 220 * scale_factor)
	close.position = Vector2(stage.x - 195 * scale_factor, 30 * scale_factor)
	close.size = Vector2(165 * scale_factor, 44 * scale_factor)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()

func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
