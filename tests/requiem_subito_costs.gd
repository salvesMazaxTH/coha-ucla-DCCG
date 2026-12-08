extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	var cova := Card.new(g._uid(), "cova_rasa", 0, "graveyard")
	g.players[0]["graveyard"].append(cova)
	g.players[0]["mana_sources"] = [true, true, false]
	g.players[0]["temporary_mana"] = 0
	g.players[0]["battery"] = 0
	g._sync_mana(0)
	_check(not g.can_play(0, cova.uid), "Réquiem needs the extra orb")
	g.players[0]["mana_sources"][2] = true
	g._sync_mana(0)
	_check(g.can_play(0, cova.uid), "Cova Rasa can be cast from grave for 3")
	g.play_card(0, cova.uid)
	_check(g.players[0]["momentum"] == 0 and not g.stack.is_empty() and g.stack_system().stack_cost(g.stack[0]) == 3, "Réquiem pays 3 and shows 3 on the stack")
	for i in range(8):
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	_check(cova.zone == "banished", "Réquiem still banishes the card")
	for id in ["cova_rasa", "chamado_do_alem", "tributo_ao_abismo"]:
		var def := CardDB.card(id)
		var spell := Card.new(g._uid(), id, 0, "graveyard")
		_check(g.cost_of(0, def, spell) == int(def.cost) + 1 and def.text.contains("Réquiem (1 a mais)"), id + " has +1 in rules and text")
	var aurelia := Card.new(g._uid(), "aurelia_cabo_solto", 1, "hand")
	g.players[1]["hand"].append(aurelia)
	_check(g.cost_of(1, aurelia.data(), aurelia) == 3 and g.subito_cost(1, aurelia.data(), aurelia) == 4, "Aurelia costs 3 normally or 4 with Súbito")
	aurelia.discount = 1
	_check(g.subito_cost(1, aurelia.data(), aurelia) == 3, "Aurelia retains discounts with the +1 premium")
	var zefiran := Card.new(g._uid(), "zefiran_varkesh", 1, "hand")
	zefiran.discount = 3
	_check(g.subito_cost(1, zefiran.data(), zefiran) == 10, "Zefiran still has fixed Súbito 10")
	_check(CardDB.errors().is_empty(), "Card catalog validates")
	quit(failures)
