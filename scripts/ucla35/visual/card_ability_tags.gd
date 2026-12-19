extends RefCounted
## Shared trigger vocabulary for the physical card and its detail overlay.
const TRIGGER_PATTERN := r"(?i)(Ao Causar Dano de Combate ao Jogador Inimigo|Ao Causar Dano ao Jogador Inimigo|Ao Atingir o Jogador Inimigo|No Início do Turno do Oponente|No Início do Seu Turno|Ao Início do Turno do Oponente|Ao Início do Turno|Ao Entrar em Confronto|Ao Entrar um Aliado|Ao Entrar um Inimigo|Ao Entrar|Ao Mover|No Deck|Ao Ser Destruído um Aliado|Ao Ser Destruída|Ao Jogar|Ao Morrer um Aliado|Ao Morrer|Ao Ir Carta Aliada ao Cemitério|Ao Ativar|Ativar|Ao Atacar|Ao Fim do Turno|Custo adicional|Constante|Condicional|Prelúdio)((?: \([^)]*\))*):"
const KEYWORD_COLOR := Color("#ffe7a0")
const TRIGGER_COLOR := Color("#ff9a4a")
const KEYWORD_NAMES := {
	"reforco": "Reforço", "infiltracao": "Infiltração",
	"mobilidade": "Mobilidade", "provocacao": "Provocação", "rompante": "Rompante",
	"maestria": "Maestria", "toque_letal": "Toque Letal", "roubo_de_vida": "Roubo de Vida",
	"salvaguarda": "Salvaguarda", "escudo": "Escudo", "inabalavel": "Inabalável", "escudo_magico": "Escudo Mágico",
	"indestrutivel": "Indestrutível", "regeneracao": "Regeneração",
	"repulsao": "Repulsão", "voo": "Voo", "rapidez": "Rapidez", "critico": "Crítico",
}
static var _trigger_regex: RegEx

static func triggers() -> RegEx:
	if _trigger_regex == null:
		_trigger_regex = RegEx.create_from_string(TRIGGER_PATTERN)
	return _trigger_regex

static func collect(definition: Dictionary) -> Array[Dictionary]:
	var tags: Array[Dictionary] = []
	var seen := {}
	for keyword in definition.get("keywords", []):
		var parts := String(keyword).strip_edges().to_lower().split(":")
		var id := String(parts[0])
		if not KEYWORD_NAMES.has(id):
			continue
		var label := String(KEYWORD_NAMES[id])
		if id in ["voo", "repulsao", "rapidez", "critico"]:
			label += " %d" % (int(parts[1]) if parts.size() > 1 else 1)
		_append(tags, seen, label, KEYWORD_COLOR)
	var rapidez := int(definition.get("rapidez", 0))
	if rapidez > 0:
		_append(tags, seen, "Rapidez %d" % rapidez, KEYWORD_COLOR)
	for label: String in printed_triggers(definition):
		_append(tags, seen, label, TRIGGER_COLOR)
	# UCLA 2 also prints Constante for continuous abilities that have no timing hook.
	if definition.has("conditional_power_bonus") or definition.has("power_per_own_graveyard_creature"):
		_append(tags, seen, "Constante", TRIGGER_COLOR)
	return tags

static func printed_triggers(definition: Dictionary) -> Array[String]:
	var labels: Array[String] = []
	var text := String(definition.get("rules_text", definition.get("text", "")))
	for found in triggers().search_all(text):
		var label := found.get_string(1)
		if not labels.has(label):
			labels.append(label)
	return labels

static func _append(tags: Array[Dictionary], seen: Dictionary, label: String, color: Color) -> void:
	if seen.has(label.to_lower()):
		return
	seen[label.to_lower()] = true
	tags.append({"text": label, "color": color})
