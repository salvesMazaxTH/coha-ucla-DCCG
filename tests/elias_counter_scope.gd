extends SceneTree

var fails := 0
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var g := GameState.new("fogo", "agua", 42)
	g.choose_opening_hand(0, false)
	g.choose_opening_hand(1, false)
	g.pass_priority(0)
	g.pass_priority(0)
	var elias := Card.new(g._uid(), "elias_oraculo", 1, "board")
	elias.enter_board(false)
	elias.sick = false
	g.players[1].board.append(elias)
	var ability: Dictionary = CardDB.card("elias_oraculo")["activated"]
	for row: Array in [
		["card", "bola_de_neve", 2, true],
		["card", "bola_de_neve", 3, false],
		["ability", "", 2, true],
		["unit_ability", "elias_oraculo", 2, true],
		["artifact_equip", "cristal_do_poder", 2, true],
		["unit_ability", "elias_oraculo", 3, false],
		["enter_trigger", "zeladora_shhh", 0, false],
		["trigger", "zeladora_shhh", 0, false],
		["creature", "arruaceiro", 1, false],
		["subito", "arruaceiro", 1, false],
	]:
		g.stack.clear()
		g.stack_system().push(0, row[0], 10, row[1], 0, "instantaneo", 0, false, {"paid_cost": row[2]})
		g.priority = 1
		var sid := int(g.stack.back().sid)
		var aims := g.valid_targets(1, "enemy_stack", elias.uid, false, ability.effects)
		var ok: bool = aims.has(sid) == bool(row[3])
		print(("PASS " if ok else "FAIL ") + str(row))
		fails += 0 if ok else 1
	quit(1 if fails else 0)
