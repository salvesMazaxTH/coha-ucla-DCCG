extends SceneTree
## Uses the catalog card and the real declared-attack/block/damage/stack flow.

const ID := "cisalhador_cinetico"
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
	g.priority = g.active
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	for player in g.players:
		player["leader_id"] = "mali_magarc"
		player.hand.clear()
	return g


func _unit(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c


func _fixture(g: GameState, p: int, power: int, health: int, tags := []) -> Card:
	var id := "lucretia_test_%d" % g._uid()
	CardDB.data().cards[id] = {"name": id, "type": "unit", "atk": power, "hp": health,
		"keywords": tags, "effects": [], "cost": 1, "rarity": "uncommon", "essence": "neutra"}
	return _unit(g, id, p)


func _engage(g: GameState, attacker: Card, blockers: Array) -> bool:
	var p := g.active
	var q := g.opponent(p)
	var combat := g.combat_system()
	var stack := g.stack_system()
	combat.start_combat(p)
	stack.pass_once()
	stack.pass_once()
	if not combat.toggle_attacker(p, attacker.uid) or not combat.declare_attackers(p):
		return false
	stack.pass_once()
	stack.pass_once()
	return true



func _run() -> void:
	var data := CardDB.card(ID)
	_check(CardDB.errors().filter(func(e): return String(e).contains(ID)).is_empty(), "catalog validation")
	_check(data.cost == 4 and data.atk == 3 and data.hp == 3 and data.rapidez == 2 and data.rarity == "epic", "printed stats")
	_check(ResourceLoader.exists("res://assets/portraits/" + data.art) and ResourceLoader.exists("res://assets/portrait_thumbs/" + data.art), "portrait and thumb")
	for battery in [0, 1, 2]:
		var g := _game()
		var p := g.active
		var a := _unit(g, ID, p)
		var b := _fixture(g, g.opponent(p), 0, 10)
		g.players[p]["battery"] = battery
		var momentum: int = g.players[p]["momentum"]
		_check(_engage(g, a, []), "real attack")
		_check(g.players[p]["battery"] == maxi(0, battery - 1), "spends one battery only")
		_check(g.players[p]["momentum"] == momentum, "no Momentum spent")
		_check(b.damage == (2 if battery else 0), "random damage only with battery")
	var g := _game()
	var p := g.active
	var a := _unit(g, ID, p)
	g.players[p]["battery"] = 1
	_check(_engage(g, a, []), "attack against empty board")
	_check(g.players[p]["battery"] == 1, "no valid enemy, no battery lost")
	g = _game()
	p = g.active
	a = _unit(g, ID, p)
	var foe := _fixture(g, g.opponent(p), 0, 8)
	foe.shield = true
	g.players[p]["battery"] = 1
	_check(_engage(g, a, []), "attack into shield")
	_check(g.players[p]["battery"] == 0 and not foe.shield and foe.damage == 0, "paid hit consumes shield normally")
	g = _game()
	p = g.active
	a = _unit(g, ID, p)
	var b := _fixture(g, g.opponent(p), 1, 2)
	g.players[p]["battery"] = 1
	_check(SimpleAI._attack_plan(g, p).has(a.uid), "AI selects viable attack")
	_check(_engage(g, a, []), "AI's plan can resolve")
	_check(g.find_unit(b.uid) == null and g.players[p]["battery"] == 0, "attack kills vulnerable foe")
	print("Cisalhador checks complete: ", failures, " failures")
	quit(failures)

