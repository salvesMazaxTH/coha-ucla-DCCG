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

const GLOSSARY := {
	"preludio": ["Prelúdio", "#9fd9ff", "Habilidade que resolve imediatamente durante a preparação, antes da confirmação do plano. Seus efeitos podem ser usados no plano deste turno."],
	"provocacao": ["Provocação", "#ffc66b", "No combate deste local, a criatura inimiga apta a lutar no menor espaço disponível enfrenta esta criatura no lugar de seu confronto normal. Esta criatura mantém seu próprio confronto. Os danos de combate são simultâneos; depois, sobreviventes diante de um espaço vazio causam seu Poder restante à Vida inimiga."],
	"rompante": ["Rompante", "#ff9c68", "Esta criatura pode lutar e causar dano à Vida inimiga no turno em que entra."],
	"roubo_de_vida": ["Roubo de Vida", "#e782a5", "O dano causado por esta criatura cura seu controlador, até 30 de Vida."],
	"salvaguarda": ["Salvaguarda", "#a5e4b4", "Impede efeitos inimigos que escolham esta criatura como alvo."],
	"escudo_magico": ["Escudo Mágico", "#99d8ff", "Bloqueia o primeiro efeito inimigo que escolher esta criatura como alvo e então é consumido."],
	"veneno": ["Veneno", "#a3db82", "Cada acúmulo causa 1 de dano no começo do turno e permanece na criatura."],
	"sangramento": ["Sangramento", "#ef8b8b", "Cada acúmulo causa 1 de dano no começo do turno e permanece na criatura."],
	"queimadura": ["Queimadura", "#ffae72", "Causa dano igual à metade do Poder atual, arredondada para baixo, no começo do turno. Não acumula."]
}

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
	var body := String(definition.get("rules_text", ""))
	var explanation := "Provocação — no combate deste local, a criatura inimiga no menor espaço ocupado troca sua luta normal por um confronto contra esta criatura; esta mantém sua luta normal. Se sobreviver, ela sempre causa seu Poder restante à Vida quando o espaço oposto da coluna original estiver vazio."
	body = body.replace(explanation, "Provocação.")
	panel.text += "[font_size=32]%s[/font_size]" % _escape(body)
	var glossary_ids: Array = definition.get("keywords", []).duplicate()
	for id in GLOSSARY:
		if body.to_lower().contains(String(GLOSSARY[id][0]).to_lower()) and not glossary_ids.has(id):
			glossary_ids.append(id)
	for id in glossary_ids:
		if GLOSSARY.has(id):
			var entry: Array = GLOSSARY[id]
			panel.text += "\n\n[color=%s][b]%s[/b][/color] — %s" % [entry[1], entry[0], entry[2]]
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
		var activated: Dictionary = definition.get("activated", {})
		var activation_cost := maxi(0, int(activated.get("cost", 0)))
		if String(activated.get("resolutionPhase", "")) == "preparation":
			activate.text = "PRELÚDIO · ATIVAR (%d)" % activation_cost
		else:
			activate.text = "PLANEJAR ATIVAÇÃO · %d mana" % activation_cost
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
