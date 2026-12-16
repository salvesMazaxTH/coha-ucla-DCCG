extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func run() -> void:
	var ids := ["cheia_da_primavera", "rai_imortal_imperfeito", "viprax", "augusto"]
	var settings := ["standard", DeckDB.COMMANDER_FORMAT, DeckDB.GRAND_COMMANDER_FORMAT, DeckDB.XG_COMMANDER_FORMAT]
	for id in ids:
		var raw := String(CardDB.card(id).text)
		for format in settings:
			var is_cmd := DeckDB.is_commander_format(format)
			var rendered := CommanderWording.render_card(raw, id, is_cmd)
			check(rendered.contains("perde a partida") and not rendered.containsn("executa") if is_cmd else rendered == raw, id + " / " + format)
	var cheia := String(CardDB.card("cheia_da_primavera").text)
	var text := CommanderWording.render_card(cheia, "cheia_da_primavera", true)
	check(text.contains("se acumulou 30 de Vida, o jogador adversário perde a partida.") and text.contains("recupera 1 de Vida"), "Cheia mantém meta de 30 e cura da criatura")
	check(not text.contains("25 de Vida"), "Cheia não usa limiar antigo")
	for id in ["serene", "camara_de_extase"]:
		check(CommanderWording.render_card(String(CardDB.card(id).text), id, true).contains("perder a partida"), id + ": prevenção de derrota")
	var steal := CommanderWording.render(String(CardDB.keyword("roubo_de_vida").text), true)
	check(steal.contains("você ganha Vida") and steal.contains("Isso inclui dano de Luta.") and not steal.contains("dele"), "Roubo de Vida no glossário de Comandante")
	quit(1 if failures else 0)
