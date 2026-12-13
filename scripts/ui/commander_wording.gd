class_name CommanderWording
extends RefCounted
## Display-only format vocabulary. CardDB and all target/effect identifiers stay in Padrão wording.

const HIT_TRIGGER := "Ao Atingir o Adversário"

# Sentences with two different subjects, pronouns or non-player mechanics need agreement, not a noun swap.
const AGREEMENT := [
	["Acumula a Vida recuperada pelo seu Líder e por suas criaturas enquanto estiver em campo.", "Acumula a Vida que você ganha e a que suas criaturas recuperam enquanto estiver em campo."],
	["se acumulou 25 de Vida, executa o Líder inimigo.", "se acumulou 25 de Vida, o jogador adversário perde a partida."],
	["coloca 1 marcador de Veneno no Líder inimigo. Depois, se ele tiver 7 ou mais marcadores de Veneno, ele morre.", "coloca 1 marcador de Veneno no jogador adversário. Depois, se ele tiver 7 ou mais marcadores de Veneno, ele perde a partida."],
	["se esta criatura golpeou o Líder inimigo neste turno e ele tem 4 ou menos de Vida, executa-o.", "se esta criatura golpeou o jogador adversário neste turno e ele tem 4 ou menos de Vida, ele perde a partida."],
	["às criaturas e ao Líder inimigos", "às criaturas inimigas e ao jogador adversário"],
	["do domínio do seu Líder", "do domínio Neutra"],
	["seu Líder e todas as suas criaturas recuperam 3 de Vida", "você ganha 3 de Vida e todas as suas criaturas recuperam 3 de Vida"],
	["seu Líder e cada criatura aliada recuperam 2 de Vida", "você ganha 2 de Vida e cada criatura aliada recupera 2 de Vida"],
	["1 de dano ao Líder inimigo para cada Vida que seu Líder e suas criaturas recuperaram", "1 de dano ao jogador adversário para cada ponto de Vida que você ganhou ou que suas criaturas recuperaram"],
	["Uma criatura aliada ou o seu Líder, à sua escolha, recupera 3 de Vida e é purificado (perde os marcadores de Veneno e Sangramento e, se for uma criatura, perde Queimadura). Se a cura passar do que faltava, concede +1 de Vida máxima permanente ao alvo.", "Você ganha 3 de Vida ou uma criatura aliada à sua escolha recupera 3 de Vida. O alvo perde Veneno e Sangramento. Se for uma criatura, também perde Queimadura e, se a cura exceder a Vida que faltava, recebe +1 de Vida máxima permanente."],
	["você pode escolher uma criatura aliada ou o seu Líder; o alvo recupera 6 de Vida", "você pode ganhar 6 de Vida ou fazer uma criatura aliada à sua escolha recuperar 6 de Vida"],
	["seu Líder ou uma criatura aliada recuperar Vida", "você ganhar Vida ou uma criatura aliada recuperar Vida"],
	["Uma criatura inimiga ou o Líder inimigo não pode recuperar Vida pelos próximos 2 turnos de quem o controla.", "Escolhe o jogador adversário ou uma criatura inimiga. O jogador escolhido não pode ganhar Vida; a criatura escolhida não pode recuperar Vida. Dura 2 turnos de quem controla o alvo."],
	["você pode escolher um Líder; a Vida máxima dele passa a ser 15 e nenhum efeito pode alterá-la pelo resto da partida. Depois, ele recupera toda a Vida.", "você pode escolher um jogador; a Vida máxima dele passa a ser 15 e nenhum efeito pode alterá-la pelo resto da partida. Depois, ele recupera toda a Vida."],
	["o próximo dano que uma criatura aliada ou seu Líder, à sua escolha, sofreria neste turno", "o próximo dano que você ou uma criatura aliada sofreria neste turno (você escolhe o alvo)"],
	["a primeira criatura aliada que morreria, seria banida ou sacrificada, ou seu Líder se fosse morrer antes, fica com 1 de Vida em vez disso", "a próxima criatura aliada que fosse morrer, ser banida ou ser sacrificada fica com 1 de Vida em vez disso. Se você fosse morrer antes dela, fica com 1 de Vida no lugar"],
	["Seu Líder e essas criaturas são purificados (perdem todos os marcadores de Veneno, Queimadura e Sangramento)", "Remove de você e dessas criaturas todos os marcadores de Veneno, Queimadura e Sangramento"],
	["todas as suas criaturas recuperam toda a Vida e são purificadas, e o seu Líder é purificado", "todas as suas criaturas recuperam toda a Vida; depois, purifica você e todas elas"],
	["o seu Líder não pode ser destruído de modo algum, mesmo com 0 ou menos de Vida. Se esta criatura sai de campo ou perde a Constante com o Líder nessa condição, ele é destruído", "você não pode ser derrotado, mesmo com 0 ou menos de Vida. Se esta criatura sair de campo ou perder a Constante enquanto você estiver nessa condição, você perde a partida"],
	["ao seu Líder, sem deixá-lo com menos de 1 de Vida", "a você, sem reduzir sua Vida a menos de 1"],
	["com o seu Líder em 10 ou menos de Vida", "se você tiver 10 ou menos de Vida"],
	["de criaturas e de Líderes", "de criaturas e jogadores"],
	["O dano que esta criatura causa cura seu Líder (até a Vida inicial ou máxima dele).", "Você ganha Vida igual ao dano causado por esta criatura."],
	["Uma criatura ou Líder Sem cura não recupera Vida: curas, Roubo de Vida e Regeneração não fazem nada nele. O número é quantos turnos de quem o controla ainda faltam. Purificar e aumentar a Vida máxima ainda funcionam.", "Uma criatura Sem cura não recupera Vida. Um jogador Sem cura não ganha Vida, nem com Roubo de Vida. O número indica quantos turnos ainda faltam. Purificar ainda funciona; aumentar a Vida máxima de uma criatura também."],
	["Máximo de 10 de Vida recuperada por turno", "Máximo de 10 de Vida ganha por turno"],
	["Não afeta Líderes", "Não afeta jogadores"],
	["O efeito acontece quando a criatura causa dano a um Líder.", "O efeito acontece quando a criatura causa dano ao jogador adversário."],
	["cada Líder", "cada jogador"],
	["um Líder", "um jogador"],
	["o Líder com 15 ou mais", "o jogador adversário com 15 ou mais de Vida"],
	["os marcadores de Veneno do Líder não decaem", "os marcadores de Veneno do jogador adversário não decaem"],
	["ao Líder dele", "ao jogador adversário"],
	["incluindo o Líder", "incluindo o jogador adversário"],
	["pode ser o Líder", "pode ser o jogador adversário"],
	["Ao Atingir o Líder", HIT_TRIGGER],
	["ao Líder também", "ao jogador adversário também"],
]

const REFERENCES := [
	["a Vida do seu Líder", "a sua Vida"], ["Vida do Líder inimigo", "Vida do jogador adversário"],
	["do seu Líder", "de você"], ["do Líder aliado", "de você"],
	["ao seu Líder", "a você"], ["ao Líder aliado", "a você"], ["no seu Líder", "em você"], ["no Líder aliado", "em você"],
	["o seu Líder", "você"], ["o Líder aliado", "você"], ["seu Líder", "você"], ["Líder aliado", "você"],
	["do Líder inimigo", "do jogador adversário"], ["ao Líder inimigo", "ao jogador adversário"],
	["no Líder inimigo", "no jogador adversário"], ["o Líder inimigo", "o jogador adversário"],
	["Líder inimigo", "jogador adversário"], ["Líder adversário", "jogador adversário"],
	["Líder oponente", "jogador adversário"], ["ambos os Líderes", "ambos os jogadores"],
]

# A player gaining life is distinct from healing a creature or returning a card.
const PLAYER_LIFE_VERBS := {
	"recupera": "ganha", "recuperar": "ganhar", "recuperou": "ganhou",
	"cura": "ganha", "curar": "ganhar", "curou": "ganhou",
}

static var _player_heal := RegEx.create_from_string("(?i)(você|(?:o )?jogador adversário|cada jogador) (não pode )?(recupera|recuperar|recuperou|cura|curar|curou)(?= (?:[0-9]+(?: ou mais)? de |a mesma quantidade de )?Vida\\b)")
static var _mixed_heal := RegEx.create_from_string("(?i)uma criatura aliada ou (?:o )?seu líder, à sua escolha, recupera ([0-9]+) de Vida")
# Only numerical healing of a player; leave totals, thresholds, creature heals and proportional clauses alone.
static var _shared_player_heal := RegEx.create_from_string("(?i)(?:o )?seu líder e ((?:todas as suas criaturas|cada criatura aliada|cada uma das suas criaturas em campo)) recuperam ([0-9]+) de Vida")
static var _healing_condition_end := RegEx.create_from_string("(?i)\\b(?:se|quando|sempre que)\\s+$")
static var _fixed_player_heal := RegEx.create_from_string("(?i)\\b((?:você|(?:o )?jogador adversário|cada jogador|ambos os jogadores) (?:pode (?:comprar [0-9]+ cartas? e )?)?ganh(?:a|ar|am) )([0-9]+)(?= de Vida\\b(?! (?:por|para cada|vezes|ou mais|a cada|multiplicad)))")
static var _cache := {}
# Match only explicit mill quantities, never draw, discard, or "cartas moídas" thresholds.
static var _mill_rule := RegEx.create_from_string("(?i)(mói )([0-9]+) cartas?\\b")
static var _provision_mill_rule := RegEx.create_from_string("(?i)((?:põe|ponha) as )([0-9]+) cartas? do topo\\b")


static func render_card(text: String, card_id: String, enabled: bool) -> String:
	var result := render_fixed_healing(text, enabled)
	if DeckDB.mill_amount(1, card_id, enabled) == 1:
		return result
	if result.containsn("mói "):
		result = _render_mill_amount(result, _mill_rule, card_id)
	if card_id == "despojos_do_velorio":
		result = _render_mill_amount(result, _provision_mill_rule, card_id, " do topo")
	return result


## For raw, printed text only. Already-effective engine messages must use render() instead.
static func render_fixed_healing(text: String, enabled: bool) -> String:
	var result := render(text, enabled)
	if not enabled or not result.containsn("ganh"):
		return result
	var matches := _fixed_player_heal.search_all(result)
	for i in range(matches.size() - 1, -1, -1):
		var matched := matches[i]
		if _healing_condition_end.search(result.left(matched.get_start())) != null:
			continue
		var count := DeckDB.fixed_leader_heal_amount(int(matched.get_string(2)), enabled)
		result = result.left(matched.get_start(2)) + str(count) + result.substr(matched.get_end(2))
	return result


static func _render_mill_amount(text: String, pattern: RegEx, card_id: String, suffix := "") -> String:
	var result := text
	var matches := pattern.search_all(text)
	for i in range(matches.size() - 1, -1, -1):
		var matched := matches[i]
		var count := DeckDB.mill_amount(int(matched.get_string(2)), card_id, true)
		var replacement := "%s%d cartas%s" % [matched.get_string(1), count, suffix]
		result = result.left(matched.get_start()) + replacement + result.substr(matched.get_end())
	return result


static func render(text: String, enabled := true) -> String:
	if not enabled or not (text.containsn("líder") or text.containsn("recuper") or text.containsn("cura")):
		return text
	if _cache.has(text):
		return String(_cache[text])
	var result := text
	for matched in _shared_player_heal.search_all(result):
		var group := matched.get_string(1)
		var verb := "recuperam" if group.to_lower().begins_with("todas") else "recupera"
		var amount := matched.get_string(2)
		var replacement := "você ganha %s de Vida e %s %s %s de Vida" % [amount, group, verb, amount]
		if matched.get_string().left(1) == matched.get_string().left(1).to_upper():
			replacement = replacement.left(1).to_upper() + replacement.substr(1)
		result = result.replace(matched.get_string(), replacement)
	for row in AGREEMENT:
		result = _replace_sentence_case(result, row[0], row[1])
	result = _replace_sentence_case(result, "Recupera 3 de Vida do seu Líder ou de uma criatura aliada à sua escolha.",
		"Você ganha 3 de Vida ou uma criatura aliada à sua escolha recupera 3 de Vida.")
	# The same single-target choice appears on several cards at different amounts.
	for matched in _mixed_heal.search_all(result):
		var amount := matched.get_string(1)
		result = _replace_sentence_case(result, matched.get_string(),
			"você ganha %s de Vida ou uma criatura aliada à sua escolha recupera %s de Vida" % [amount, amount])
	for row in REFERENCES:
		result = _replace_sentence_case(result, row[0], row[1])
	for matched in _player_heal.search_all(result):
		var verb := matched.get_string(3).to_lower()
		var prefix := matched.get_string(1) + " " + matched.get_string(2)
		result = result.replace(matched.get_string(), prefix + String(PLAYER_LIFE_VERBS[verb]))
	result = _replace_sentence_case(result, "você pode comprar 1 carta e recuperar 5 de Vida", "você pode comprar 1 carta e ganhar 5 de Vida")
	result = result.replace("quande você", "quando você")
	if _cache.size() > 512:
		_cache.clear()
	_cache[text] = result
	return result


static func _replace_sentence_case(text: String, before: String, after: String) -> String:
	var result := text.replace(before, after)
	var start := before.left(1).to_upper() + before.substr(1)
	if start != before:
		result = result.replace(start, after.left(1).to_upper() + after.substr(1))
	return result
