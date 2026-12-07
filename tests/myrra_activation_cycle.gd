extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _setup() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.auto_pass = [false, false]
	return g

func _main(g: GameState, active: int, priority: int) -> void:
	g._start_turn(active, false)
	g.phase = "main"
	g.step = "main1"
	g.priority = priority
	g.flush_events()

func _unit(g: GameState, id: String) -> Card:
	var c := Card.new(g._uid(), id, 0, "board")
	c.enter_board(false)
	g.players[0].board.append(c)
	return c

func _activate(g: GameState, myrra: Card, vael: Card) -> void:
	var value_before := g.budget(0, true)
	var events := g.activate(0, myrra.uid, vael.uid)
	_check(events.any(func(e): return e.type == "stack_push" and e.item.kind == "activated") or not g.stack.is_empty(),
		"Myrra still activates through the stack")
	_check(g.budget(0, true) == value_before - 2, "Activation still costs two")
	for i in 4:
		if g.stack.is_empty():
			break
		g.pass_priority(g.decider())

func _run() -> void:
	var g := _setup()
	var myrra := _unit(g, "myrra")
	var vael := _unit(g, "vael")
	_main(g, 0, 0)
	_check(g.can_activate(0, myrra.uid), "Ready in own turn")
	_activate(g, myrra, vael)
	_check(vael.has_kw("escudo"), "Activation preserves Shield")
	_check(Card.from_dict(myrra.to_dict(), "board", 0).activated_turn == g.turn, "Cooldown survives a card snapshot")
	g.priority = 0
	_check(not g.can_activate(0, myrra.uid), "Second activation denied in same turn")
	_main(g, 1, 0)
	_check(g.can_cast_speed(0, "rapido") and g.budget(0, true) >= 2, "Opponent turn offers valid Fast priority and resources")
	_check(not g.can_activate(0, myrra.uid), "Opponent turn does not recharge own-turn activation")
	_main(g, 0, 0)
	_check(g.can_activate(0, myrra.uid), "Ready at the start of the next own turn")

	g = _setup()
	myrra = _unit(g, "myrra")
	vael = _unit(g, "vael")
	_main(g, 1, 0)
	_check(g.can_activate(0, myrra.uid), "Unused activation may be used on opponent turn")
	_activate(g, myrra, vael)
	g.priority = 0
	_check(not g.can_activate(0, myrra.uid), "Only one use during opponent turn")
	_main(g, 0, 0)
	_check(g.can_activate(0, myrra.uid), "Opponent-turn use recharges at the very next own turn")
	quit(0 if failures == 0 else 1)
