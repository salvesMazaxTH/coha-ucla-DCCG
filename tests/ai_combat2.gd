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
	_check(not SimpleAI.step(g, p).is_empty() and g.window == "blockers_response", "AI confirms blocker order")
	c.start_damage_assignment()
	_check(not SimpleAI.step(g, p).is_empty() and int(g.players[q]["leader_hp"]) == 3, "AI confirms damage including overflow")
	quit(failures)


func _finish_stack(g: GameState) -> void:
	for i in 40:
		if g.stack.is_empty():
			break
		g.stack_system().pass_once()
