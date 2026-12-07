extends SceneTree

const ID := "desacordo_tri_uno"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _put(g: GameState, owner: int, id: String, face: Dictionary = {}) -> Card:
	var unit := Card.new(g._uid(), id, owner, "board")
	unit.enter_board(false, face)
	g.players[owner]["board"].append(unit)
	return unit

func _run() -> void:
	var cd := CardDB.card(ID)
	_check(CardDB.errors().is_empty() and cd.name == "Desacordo Tri-uno"
		and CardDB.set_number_of(cd) == 3 and cd.rarity == "mythic"
		and cd.essence == "furia" and cd.cost == 8 and cd.atk == 6 and cd.hp == 5, "set 3 Furia Mythic 6/5 for 8")
	_check(DeckDB.is_deckable(ID) and ResourceLoader.exists("res://assets/portraits/" + cd.art)
		and ResourceLoader.exists("res://assets/portrait_thumbs/" + cd.art), "deckable with original art and thumbnail")
	var g := GameState.new("fogo", "agua", 897)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	var p := g.active
	var q := g.opponent(p)
	var monster := _put(g, p, ID)
	monster.sick = true
	var ally := _put(g, p, "rato_de_esgoto", {"atk": 1, "hp": 9})
	var enemies: Array[Card] = []
	for i in 4:
		enemies.append(_put(g, q, "rato_de_esgoto", {"atk": 1, "hp": 9}))
	var hp_before := int(g.players[q]["leader_hp"])
	var combat := g.combat_system()
	combat.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(combat.toggle_attacker(p, monster.uid) and combat.declare_attackers(p), "Rompante allows declaration on arrival")
	for i in 10:
		g.stack_system().settle()
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	_check(enemies.filter(func(u: Card) -> bool: return u.damage == 3).size() == 3
		and enemies.filter(func(u: Card) -> bool: return u.damage == 0).size() == 1, "attack hits three different enemies once before blockers")
	_check(ally.damage == 0 and int(g.players[q]["leader_hp"]) == hp_before, "does not hit allies or the leader")
	for enemy in enemies.slice(1):
		g.players[q]["board"].erase(enemy)
	enemies[0].damage = 0
	g._run_effect_dicts(p, [cd.effects[0]], "on_attack", 0, monster.uid)
	_check(enemies[0].damage == 3, "only one hit with a single eligible enemy")
	quit(1 if failures else 0)
