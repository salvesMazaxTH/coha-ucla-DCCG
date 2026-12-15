extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 482)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.players[0]["leader_hp"] = 20
	g.players[1]["leader_hp"] = 20
	g.phase = "combat"
	g.step = "attackers"
	g.window = "attacks"
	g.stack.clear()
	g.flush_events()
	return g


func _body(g: GameState, p: int, attack: int, life: int, kw: Array = []) -> Card:
	var c := Card.new(g._uid(), "serpente_marinha", p, "board")
	c.enter_board(false)
	c.sick = false
	c.atk = attack
	c.hp = life
	c.keywords.assign(kw)
	g.players[p].board.append(c)
	return c


func _run() -> void:
	var g := _game()
	var big := _body(g, 0, 6, 6)
	var small := _body(g, 0, 1, 4)
	var guard := _body(g, 1, 0, 1, ["provocacao"])
	var large_first: Array[int] = [big.uid, small.uid]
	var small_first: Array[int] = [small.uid, big.uid]
	var rng_before := g.rng.state
	_check(SimpleAI._preview_order_into_provocation(g, 0, large_first) == 1, "old large-first order sends 1 to the Leader")
	_check(SimpleAI._preview_order_into_provocation(g, 0, small_first) == 6, "small clears the guard and 6 goes to the Leader")
	_check(SimpleAI._order_into_provocation(g, 0, large_first) == small_first, "AI sends the smaller attacker first when it clears the guard")
	_check(guard.damage == 0 and not big.exhausted and g.rng.state == rng_before and g.players[1].leader_hp == 20, "preview does not mutate live combat or RNG")
	g.combat_system().selected_attackers.assign(large_first)
	_check(not SimpleAI._try_attack(g, 0).is_empty() and g.combat_system().declared_attackers == small_first, "normal AI declares the improved formation")

	g = _game()
	big = _body(g, 0, 6, 6)
	small = _body(g, 0, 1, 4)
	guard = _body(g, 1, 0, 5, ["provocacao"])
	large_first = [big.uid, small.uid]
	small_first = [small.uid, big.uid]
	_check(SimpleAI._preview_order_into_provocation(g, 0, small_first) == 0, "small-first does not pass damage if it cannot clear the guard")
	_check(SimpleAI._order_into_provocation(g, 0, large_first) == large_first, "when only the big hit can clear the guard, it stays first")
	small.keywords.append("toque_letal")
	_check(SimpleAI._order_into_provocation(g, 0, large_first) == small_first, "Toque Letal changes which attacker should lead")
	guard.exhausted = true
	_check(SimpleAI._order_into_provocation(g, 0, large_first) == large_first, "exhausted Provocacao does not trigger reordering")

	g = _game()
	big = _body(g, 0, 7, 7)
	var medium := _body(g, 0, 3, 4)
	small = _body(g, 0, 1, 4)
	_body(g, 1, 0, 1, ["provocacao"])
	_body(g, 1, 0, 3, ["provocacao"])
	large_first = [big.uid, medium.uid, small.uid]
	var expected: Array[int] = [small.uid, medium.uid, big.uid]
	_check(SimpleAI._order_into_provocation(g, 0, large_first) == expected, "AI clears two different guards with the smaller attackers")
	_check(SimpleAI._preview_order_into_provocation(g, 0, expected) == 7, "both interceptions are exhausted before the 7-hit")

	g = _game()
	big = _body(g, 0, 6, 6)
	big.rapidez = 1
	small = _body(g, 0, 1, 4)
	_body(g, 1, 0, 1, ["provocacao"])
	large_first = [big.uid, small.uid]
	small_first = [small.uid, big.uid]
	_check(SimpleAI._preview_order_into_provocation(g, 0, small_first) == 1, "Rapidez still strikes first even when listed second")
	_check(SimpleAI._order_into_provocation(g, 0, large_first) == large_first, "AI keeps the order if Rapidez makes both formations equivalent")
	quit(1 if failures > 0 else 0)
