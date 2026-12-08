class_name CommanderWording
extends RefCounted
## Display-only format vocabulary. CardDB and all target/effect identifiers stay in Padrão wording.

const HIT_TRIGGER := "Ao Atingir o Adversário"

# Sentences with two different subjects, pronouns or non-player mechanics need agreement, not a noun swap.
const AGREEMENT := [
	["às criaturas e ao Líder inimigos", "às criaturas inimigas e ao jogador adversário"],
	["do domínio do seu Líder", "do domínio Neutra"],
	["seu Líder e todas as suas criaturas recuperam 3 de Vida", "você e todas as suas criaturas recuperam 3 de Vida"],
	["seu Líder e cada criatura aliada recuperam 2 de Vida", "você e cada criatura aliada recuperam 2 de Vida"],
	["1 de dano ao Líder inimigo para cada Vida que seu Líder e suas criaturas recuperaram", "1 de dano ao jogador adversário para cada ponto de Vida que você e suas criaturas recuperaram"],
	["Uma criatura aliada ou o seu Líder, à sua escolha, recupera 3 de Vida e é purificado (perde os marcadores de Veneno e Sangramento e, se for uma criatura, perde Queimadura).", "Escolhe você ou uma criatura aliada. O alvo recupera 3 de Vida e perde Veneno e Sangramento. Se for uma criatura, também perde Queimadura."],
	["Escolhe você ou uma criatura aliada.", "Você escolhe o alvo: você ou uma criatura aliada."],
	["Uma criatura aliada ou o seu Líder, à sua escolha, recupera 1 de Vida.", "Você escolhe quem recupera 1 de Vida: você ou uma criatura aliada."],
	["uma criatura aliada ou seu Líder, à sua escolha, recupera ", "você escolhe quem recupera "],
	["você escolhe quem recupera 2 de Vida.", "você escolhe quem recupera 2 de Vida: você ou uma criatura aliada."],
	["você escolhe quem recupera 3 de Vida.", "você escolhe quem recupera 3 de Vida: você ou uma criatura aliada."],
	["o próximo dano que uma criatura aliada ou seu Líder, à sua escolha, sofreria neste turno", "o próximo dano que você ou uma criatura aliada sofreria neste turno (você escolhe o alvo)"],
	["a primeira criatura aliada que morreria, seria banida ou sacrificada, ou seu Líder se fosse morrer antes, fica com 1 de Vida em vez disso", "a próxima criatura aliada que fosse morrer, ser banida ou ser sacrificada fica com 1 de Vida em vez disso. Se você fosse morrer antes dela, fica com 1 de Vida no lugar"],
	["Seu Líder e essas criaturas são purificados (perdem todos os marcadores de Veneno, Queimadura e Sangramento)", "Remove de você e dessas criaturas todos os marcadores de Veneno, Queimadura e Sangramento"],
	["todas as suas criaturas recuperam toda a Vida e são purificadas, e o seu Líder é purificado", "todas as suas criaturas recuperam toda a Vida; depois, purifica você e todas elas"],
	["o seu Líder não pode ser destruído de modo algum, mesmo com 0 ou menos de Vida. Se esta criatura sai de campo ou perde a Constante com o Líder nessa condição, ele é destruído", "você não pode ser derrotado, mesmo com 0 ou menos de Vida. Se esta criatura sair de campo ou perder a Constante enquanto você estiver nessa condição, você perde a partida"],
	["ao seu Líder, sem deixá-lo com menos de 1 de Vida", "a você, sem reduzir sua Vida a menos de 1"],
	["com o seu Líder em 10 ou menos de Vida", "se você tiver 10 ou menos de Vida"],
	["de criaturas e de Líderes", "de criaturas e jogadores"],
	["O dano que esta criatura causa cura seu Líder (até a Vida inicial ou máxima dele).", "Você recupera Vida igual ao dano que esta criatura causa (até a sua Vida inicial ou máxima)."],
	["Uma criatura ou Líder Sem cura", "Uma criatura ou jogador Sem cura"],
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

static var _cache := {}


static func render(text: String, enabled := true) -> String:
	if not enabled or not text.containsn("líder"):
		return text
	if _cache.has(text):
		return String(_cache[text])
	var result := text
	for row in AGREEMENT:
		result = _replace_sentence_case(result, row[0], row[1])
	# Target selection and healing are worded as the player's action, not healing something "de você".
	result = result.replace("Recupera 3 de Vida do seu Líder ou de uma criatura aliada à sua escolha.",
		"Você escolhe quem recupera 3 de Vida: você ou uma criatura aliada.")
	for row in REFERENCES:
		result = _replace_sentence_case(result, row[0], row[1])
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
