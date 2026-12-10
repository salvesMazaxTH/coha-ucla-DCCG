extends SceneTree
## Headless expectations for the AI's decisions at mandatory combat windows.

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.priority = g.active
	return g

func _unit(g: GameState, id: String, p: int, power: int, health: int, tags: Array) -> Card:
	CardDB.data()["cards"][id] = {"name": id, "type": "unit", "atk": power, "hp": health,
		"keywords": tags, "effects": [], "cost": 1, "rarity": "uncommon", "essence": "neutra"}
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c

func _run() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var c := g.combat_system()
	var a := _unit(g, "ai_simultaneous_a", p, 3, 4, [])
	var b := _unit(g, "ai_simultaneous_b", p, 2, 4, [])
	g.players[q]["leader_hp"] = 5
	g.phase = "combat"
	c.start_attacks()
	var first := SimpleAI.step(g, p)
	_check(not first.is_empty() and c.declared_attackers == [a.uid, b.uid],
		"AI declares two attackers together instead of direct attacks")
	g = _game()
	p = g.active
	q = g.opponent(p)
	c = g.combat_system()
	var threatening := _unit(g, "ai_intimidating_attacker", p, 7, 6, ["intimidacao", "sobrepujanca"])
	var blocker_a := _unit(g, "ai_group_blocker_a", q, 2, 2, [])
	var blocker_b := _unit(g, "ai_group_blocker_b", q, 2, 3, [])
	g.players[q]["leader_hp"] = 5
	g.phase = "combat"
	c.start_attacks()
	c.toggle_attacker(p, threatening.uid)
	c.declare_attackers(p)
	_finish_stack(g)
	c.start_blockers()
	var before := g.budget(q, false)
	var block := SimpleAI.step(g, q)
	_check(not block.is_empty() and c.blocker_order_for(threatening.uid) == [blocker_a.uid, blocker_b.uid]
		and g.budget(q, false) == before, "AI groups blockers against lethal Intimidation without spending orbs")
	_finish_stack(g)
	_check(g.window == "blockers_response" and g.priority == p, "AI block declaration opens the response window directly")
	c.start_damage_assignment()
	_check(not SimpleAI.step(g, p).is_empty() and int(g.players[q]["leader_hp"]) == 3, "AI confirms damage including overflow")
	_check_block_plans()
	quit(failures)


func _check_block_plans() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var a := _unit(g, "ai_double_trade_atk", p, 6, 6, [])
	var left := _unit(g, "ai_double_trade_left", q, 3, 3, [])
	var right := _unit(g, "ai_double_trade_right", q, 3, 3, [])
	g.players[q]["leader_hp"] = 25
	_open_block_plan(g, a)
	_check(g.combat_system().blocker_order_for(a.uid) == [left.uid, right.uid],
		"AI double-blocks outside lethal when two individually losing blockers can kill a valuable attacker")
	g = _game()
	p = g.active
	q = g.opponent(p)
	a = _unit(g, "ai_double_trample_atk", p, 9, 12, ["sobrepujanca"])
	left = _unit(g, "ai_double_trample_left", q, 0, 4, [])
	right = _unit(g, "ai_double_trample_right", q, 0, 4, [])
	g.players[q]["leader_hp"] = 5
	_open_block_plan(g, a)
	_check(g.combat_system().blocker_order_for(a.uid) == [left.uid, right.uid],
		"AI adds a second blocker when only the pair survives Sobrepujanca")
	g = _game()
	p = g.active
	q = g.opponent(p)
	a = _unit(g, "ai_single_enough_atk", p, 3, 3, [])
	left = _unit(g, "ai_single_enough_good", q, 4, 4, [])
	right = _unit(g, "ai_single_enough_spare", q, 1, 1, [])
	_open_block_plan(g, a)
	_check(g.combat_system().blocker_order_for(a.uid) == [left.uid], "AI does not commit a second blocker when one wins for free")
	g = _game()
	p = g.active
	q = g.opponent(p)
	a = _unit(g, "ai_bad_exchange_atk", p, 5, 10, [])
	left = _unit(g, "ai_bad_exchange_left", q, 1, 1, [])
	right = _unit(g, "ai_bad_exchange_right", q, 1, 1, [])
	g.players[q]["leader_hp"] = 25
	_open_block_plan(g, a)
	_check(g.combat_system().blocker_order_for(a.uid).is_empty(), "AI takes a nonlethal hit instead of wasting blockers")


func _open_block_plan(g: GameState, attacker: Card) -> void:
	var c := g.combat_system()
	var p := g.active
	g.phase = "combat"
	c.start_attacks()
	c.toggle_attacker(p, attacker.uid)
	c.declare_attackers(p)
	_finish_stack(g)
	c.start_blockers()
	SimpleAI.step(g, g.opponent(p))


func _finish_stack(g: GameState) -> void:
	for i in 40:
		if g.stack.is_empty():
			break
		g.stack_system().pass_once()
