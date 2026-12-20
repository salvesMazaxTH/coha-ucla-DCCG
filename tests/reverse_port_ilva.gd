extends SceneTree

const ILVA := "ilva_irma_dos_tigres"
const TIGRE := "tigre_do_capim_alto"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var g := GameState.new("fogo", "agua", 71)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.players[0]["mana_sources"] = [true, true, true, true, true, true]
	g._sync_mana(0)
	g.players[0]["hand"].clear()
	var ilva := Card.new(g._uid(), ILVA, 0, "hand")
	g.players[0]["hand"].append(ilva)
	g.play_card(0, ilva.uid)
	for _i in range(12):
		if g.stack.is_empty() and g.window.is_empty() and not g.summon_window:
			break
		g.pass_priority(g.priority)
	var found := 0
	var ilva_on_board := false
	for unit: Card in g.players[0]["board"]:
		if unit == ilva:
			ilva_on_board = unit.atk == 1 and unit.hp_left() == 2
		if unit != null and unit.card_id == TIGRE:
			found += 1
			if unit.atk != 6 or unit.hp_left() != 5 or not unit.keywords.has("intimidacao"):
				push_error("Tigre deveria ser 6/5 com Intimidacao.")
				quit(1)
				return
	var ok: bool = ilva_on_board and found == 1 and DeckDB.is_deckable(ILVA) and not DeckDB.is_deckable(TIGRE) and not CardDB.card(TIGRE).get("token", false)
	for id in [ILVA, TIGRE]:
		ok = ok and ResourceLoader.exists("res://assets/portraits/" + String(CardDB.card(id).get("art", "")))
		ok = ok and ResourceLoader.exists("res://assets/portrait_thumbs/" + String(CardDB.card(id).get("art", "")))
	print("PASS Ilva + Tigre via play_card" if ok else "FAIL Ilva + Tigre, encontrados: %s" % found)
	quit(0 if ok else 1)
