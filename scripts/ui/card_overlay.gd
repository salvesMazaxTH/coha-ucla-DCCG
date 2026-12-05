extends CanvasLayer
## UCLA 2 card detail layout, adapted to UCLA 3's single Power stat.
const CardView := preload("res://scripts/game/field_card_view.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Rules := preload("res://scripts/game/game_rules.gd")
const DomainIconRow := preload("res://scripts/ui/domain_icon_row.gd")
var activate_callback := Callable()
var definition: Dictionary = {}
var cost := 0
var power := 0
var status := ""
var content: Control
var big: Control
var column: VBoxContainer
var head: RichTextLabel
var panel: RichTextLabel
var close: Button

const GLOSSARY := {
	"mobilidade": ["Mobilidade", "#a8e5f3", "Uma vez enquanto estiver em campo, antes de qualquer outra ação na preparação, arraste esta criatura para qualquer espaço vazio, neste Local ou no outro."],
	"preludio": ["Prelúdio", "#9fd9ff", "Habilidade que resolve imediatamente durante a preparação, antes da confirmação do plano. Seus efeitos podem ser usados no plano deste turno."],
	"rapidez": ["Rapidez X", "#ffe18a", "Em um confronto, se esta criatura tiver Rapidez maior que a oponente, causa dano primeiro. Se esse golpe for letal, a criatura atingida não revida; se não for, revida com o Poder que restaria após recebê-lo. Rapidez igual ou ausente: os danos são simultâneos."],
	"provocacao": ["Provocação", "#ffc66b", "No combate deste local, a criatura inimiga apta a lutar no menor espaço disponível enfrenta esta criatura no lugar de seu confronto normal. Esta criatura mantém seu próprio confronto. Os danos de combate são simultâneos; depois, sobreviventes diante de um espaço vazio causam seu Poder restante à Vida inimiga."],
	"voo": ["Voo X", "#bfe6ff", "Decolar custa X de mana, planejada e paga como uma ação; pousar é grátis. Só uma alternância por turno. Criaturas entram em campo no chão. Voadora e terrestre não se enfrentam: ambas atacam o jogador inimigo com o próprio Poder. Dano direto de feitiço ou efeito, ou Congelado, derruba a criatura ao chão. Criatura Congelada não pode decolar."],
	"repulsao": ["Repulsão", "#8fc8ff", "O adversário paga mana extra igual ao nível de Repulsão ao escolher esta criatura como alvo. Efeitos sem alvo escolhido não pagam esse custo."],
	"rompante": ["Rompante", "#ff9c68", "Esta criatura pode lutar e causar dano à Vida inimiga no turno em que entra."],
	"maestria": ["Maestria", "#ffd76b", "Depois que um feitiço aliado resolve, esta criatura é fortalecida em 2 neste turno."],
	"toque_letal": ["Toque Letal", "#d4e866", "Qualquer dano de combate ou de efeito causado por esta criatura a outra criatura a destrói. Indestrutível ainda a protege."],
	"indestrutivel": ["Indestrutível", "#ffe9a8", "Esta criatura não recebe dano (de combate, efeitos ou status) e não é destruída por efeitos de destruição."],
	"regeneracao": ["Regeneração", "#8df0a0", "No começo de cada turno, antes do dano de Veneno, Sangramento e Queimadura, todo o dano marcado nesta criatura é removido."],
	"roubo_de_vida": ["Roubo de Vida", "#e782a5", "O dano causado por esta criatura faz seu controlador recuperar Vida, até 30 de Vida."],
	"salvaguarda": ["Salvaguarda", "#a5e4b4", "Impede efeitos inimigos que escolham esta criatura como alvo."],
	"escudo": ["Escudo", "#9fe3ff", "Anula completamente a próxima instância de dano (de combate ou de efeito) que esta criatura receberia e então é quebrado. Dano de Veneno, Sangramento e Queimadura não o atinge."],
	"escudo_magico": ["Escudo Mágico", "#99d8ff", "Bloqueia o primeiro efeito inimigo que escolher esta criatura como alvo e então é consumido."],
	"veneno": ["Veneno", "#a3db82", "Cada marcador causa 1 de dano no começo do turno e permanece na criatura."],
	"sangramento": ["Sangramento", "#ef8b8b", "Cada marcador causa 1 de dano no começo do turno e permanece na criatura."],
	"queimadura": ["Queimadura", "#ffae72", "Causa dano igual à metade do Poder atual, arredondada para baixo, no começo do turno. Não acumula."],
	"congelado": ["Congelado", "#9fdcff", "Neste turno, a criatura congelada não causa o dano dela: é atacada sem revidar e não transborda dano à Vida do jogador sem opositor. Não acumula e termina após o combate do turno."]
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
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	head = _make_text_label(true)
	column.add_child(head)
	panel = _make_text_label(false)
	var rarity := String({"common": "Incomum", "epic": "Épica", "mythic": "Mítica", "champion": "Campeã"}.get(String(definition.get("rarity", "")), ""))
	var kind := "Criatura" if String(definition.get("type", "")) == "creature" else "Feitiço"
	head.text = "[font_size=48][color=#e8c25a]%s[/color][/font_size]\n[color=#aaaaaa]%s · %s · custo %d[/color]\n\n" % [_escape(String(definition.get("name", ""))), kind, rarity, cost]
	if kind == "Criatura":
		head.text += "[b]Poder atual: %d[/b]\n" % power
	var card_domains := Rules.card_domains(definition)
	if kind == "Criatura":
		head.text += "\n"
	if not card_domains.is_empty():
		column.add_child(_domain_line(card_domains))
	var body := String(definition.get("rules_text", ""))
	panel.text = "[font_size=32]%s[/font_size]" % _colorize_rules(_escape(body))
	var glossary_ids: Array = []
	if Rules.repulsion_level(definition) > 0 and not glossary_ids.has("repulsao"):
		glossary_ids.append("repulsao")
	for keyword in definition.get("keywords", []):
		var keyword_name := String(keyword).strip_edges().to_lower()
		if keyword_name.begins_with("rapidez"):
			keyword_name = "rapidez"
		elif keyword_name.begins_with("voo"):
			keyword_name = "voo"
		if GLOSSARY.has(keyword_name) and not glossary_ids.has(keyword_name):
			glossary_ids.append(keyword_name)
	if int(definition.get("rapidez", 0)) > 0 and not glossary_ids.has("rapidez"):
		glossary_ids.append("rapidez")
	for id in GLOSSARY:
		var body_contains_keyword := body.to_lower().contains(String(GLOSSARY[id][0]).to_lower())
		if id == "escudo":
			body_contains_keyword = RegEx.create_from_string(r"(?i)(?<!\p{L})Escudo(?! Mágico)(?!\p{L})").search(body) != null
		if id == "rapidez":
			body_contains_keyword = body.to_lower().contains("rapidez")
		if id == "voo":
			body_contains_keyword = RegEx.create_from_string(r"(?i)(?<!\p{L})Voo(?!\p{L})").search(body) != null
		if body_contains_keyword and not glossary_ids.has(id):
			glossary_ids.append(id)
	for id in glossary_ids:
		if GLOSSARY.has(id):
			var entry: Array = GLOSSARY[id]
			var glossary_title := String(entry[0])
			if id == "rapidez":
				glossary_title = "Rapidez %d" % int(definition.get("rapidez", 0))
			if id == "voo":
				glossary_title = "Voo %d" % Rules.flight_level(definition)
			panel.text += "\n\n[color=%s][b]%s[/b][/color] — %s" % [entry[1], glossary_title, entry[2]]
	if not status.is_empty():
		panel.text += "\n\n[color=#aff2e0]%s[/color]" % _escape(status)
	var flavor := String(definition.get("flavor_text", ""))
	if not flavor.is_empty():
		panel.text += "\n\n[i]%s[/i]" % _escape(flavor)
	column.add_child(panel)
	content.add_child(column)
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
		activate.position = Vector2(column.position.x, content.size.y - 65)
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
	column.position = Vector2(panel_x, 135 * scale_factor)
	column.size = Vector2(stage.x - panel_x - 40 * scale_factor, stage.y - 220 * scale_factor)
	close.position = Vector2(stage.x - 195 * scale_factor, 30 * scale_factor)
	close.size = Vector2(165 * scale_factor, 44 * scale_factor)

func _make_text_label(fit: bool) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.selection_enabled = true
	label.fit_content = fit
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if fit else Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("normal_font_size", 28)
	label.add_theme_font_size_override("bold_font_size", 28)
	return label

## Domain seal(s) with the full name beside them, replacing the badge the physical card no longer carries.
func _domain_line(card_domains: Array) -> Control:
	var box := VBoxContainer.new()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.add_child(DomainIconRow.new().setup(card_domains, 34.0, 4))
	var label := Label.new()
	label.text = Rules.domain_names(card_domains)
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color("#aaaaaa"))
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(label)
	box.add_child(line)
	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	box.add_child(gap)
	return box

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()

func _escape(text: String) -> String:
	return text.replace("[", "[lb]")

func _colorize_rules(body: String) -> String:
	var triggers := RegEx.create_from_string(r"(?i)(Ao Causar Dano de Combate ao Jogador Inimigo|Ao Causar Dano ao Jogador Inimigo|Ao Atingir o Jogador Inimigo|Ao Início do Turno|Ao Entrar|Ao Jogar|Ao Morrer um Aliado|Ao Morrer|Ao Ir Carta Aliada ao Cemitério|Ao Ativar|Ativar|Ao Atacar|Ao Fim do Turno|Ao Início do Turno do Oponente|Custo adicional|Constante|Condicional|Prelúdio)((?: \([^)]*\))*):")
	var keywords := RegEx.create_from_string(r"(?i)(?<!\p{L})(Mobilidade|Escudo Mágico|Escudo|Roubo de Vida|Indestrutível|Regeneração|Provocação|Repulsão(?: \d+)?|Rompante|Maestria|Toque Letal|Salvaguarda|Rapidez(?: \d+)?|Voo(?: \d+)?|Veneno|Sangramento|Queimadura|Congelad[oa]s?)(?!\p{L})")
	var spans: Array = []
	for match_result in triggers.search_all(body):
		spans.append({"start": match_result.get_start(), "end": match_result.get_end(), "color": "ff9a4a"})
	for match_result in keywords.search_all(body):
		var overlap := false
		for span in spans:
			if match_result.get_start() < span.end and match_result.get_end() > span.start:
				overlap = true
		if not overlap:
			spans.append({"start": match_result.get_start(), "end": match_result.get_end(), "color": "ffe9a8"})
	spans.sort_custom(func(a, b): return a.start > b.start)
	for span in spans:
		var start := int(span.start)
		var end := int(span.end)
		body = body.substr(0, start) + "[b][color=#%s]%s[/color][/b]" % [span.color, body.substr(start, end - start)] + body.substr(end)
	return body
