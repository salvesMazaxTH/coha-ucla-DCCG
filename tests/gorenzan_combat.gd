extends SceneTree
## Uses the catalog card and the real declared-attack/block/damage/stack flow.

const ID := "gorenzan_quebra_serra"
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
	var id := "gorenzan_test_%d_%d_%d" % [p, power, health]
	CardDB.data().cards[id] = {"name": id, "type": "unit", "atk": power, "hp": health,
		"keywords": tags, "effects": [], "cost": 1, "rarity": "uncommon", "essence": "neutra"}
	return _unit(g, id, p)


func _resolve_stack(g: GameState) -> void:
	g.flush_pending_to_stack()
	for _i in 16:
		if g.stack.is_empty():
			break
		g.stack_system().pass_once()
		g.flush_pending_to_stack()


func _engage(g: GameState, attacker: Card, blocker: Card, with_noncombat := false) -> bool:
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
	if not combat.assign_blocker(q, attacker.uid, blocker.uid) or not combat.confirm_blockers(q):
		return false
	if with_noncombat:
		# These land in the blockers' response window and must not inflate the eventual return.
		g.deal_damage(blocker.uid, 2, null)
		g.deal_fight_damage(blocker.uid, 1, attacker)
	stack.pass_once()
	stack.pass_once()
	if g.window == "damage_assignment":
		combat.confirm_damage_assignments(p)
	return g.window == "end_combat"


func _finish(g: GameState) -> void:
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_resolve_stack(g)


func _entry() -> void:
	var g := _game()
	var p := g.active
	var ally_a := _fixture(g, p, 1, 3)
	var ally_b := _fixture(g, p, 1, 4)
	var foe := _fixture(g, g.opponent(p), 1, 5)
	var card := Card.new(g._uid(), ID, p, "hand")
	g.players[p].hand.append(card)
	g.players[p]["mana_sources"].assign([true, true, true, true, true, true, true])
	g._sync_mana(p)
	_check(not g.play_card(p, card.uid).is_empty(), "real card can be played")
	_resolve_stack(g)
	_check(card.zone == "board" and g.armor_of(card) == 1 and g.armor_of(ally_a) == 1
		and g.armor_of(ally_b) == 1 and g.armor_of(foe) == 0, "Ao Entrar grants own team except Gorenzan")
	_check(ally_a.armor == 1 and ally_a.turn_armor == 0 and ally_a.temp_armor == 0, "allied armor is permanent")


func _combat(kind: String, incoming: int, expected: int) -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var owner := p if kind == "attacker" else q
	var enemy := g.opponent(owner)
	var gorenzan := _unit(g, ID, owner)
	var foe := _fixture(g, enemy, incoming, 12, ["ataque_duplo"] if kind == "double" else [])
	if kind == "shield":
		gorenzan.shield = true
	var hp_before := int(g.players[enemy]["leader_hp"])
	var attacker := gorenzan if owner == p else foe
	var blocker := foe if owner == p else gorenzan
	_check(_engage(g, attacker, blocker, kind == "noncombat"), "declared combat with blocker: " + kind)
	_check(int(g.players[enemy]["leader_hp"]) == hp_before, "no retaliation before combat ends: " + kind)
	if kind == "aftermath":
		g.deal_damage(gorenzan.uid, 99, null)
		g.check_state()
		_check(gorenzan.zone != "board", "unit can die before the end-of-combat window closes")
	g.flush_events()
	_finish(g)
	var events := g.flush_events()
	if expected > 0:
		_check(events.any(func(event) -> bool: return event.get("type") == "damage" and event.get("uid") == GameState.LEADER_UID[enemy] and not event.get("combat_hit", false)), "retaliation is effect damage: " + kind)
	_check(hp_before - int(g.players[enemy]["leader_hp"]) == expected, "exact post-mitigation effect damage: " + kind)
	if kind == "noncombat":
		_check(gorenzan.damage == 1 + 1 + incoming - 1, "noncombat and Luta actually landed")
	if kind == "attacker":
		gorenzan.exhausted = false
		_check(_engage(g, attacker, blocker), "another combat in same turn")
		_finish(g)
		_check(hp_before - int(g.players[enemy]["leader_hp"]) == expected, "once per copy per turn")
		g.turn += 1
		gorenzan.exhausted = false
		_check(_engage(g, attacker, blocker), "another combat next turn")
		_finish(g)
		_check(hp_before - int(g.players[enemy]["leader_hp"]) > expected, "new turn resets the limit")


func _run() -> void:
	var c := CardDB.card(ID)
	_check(c.get("rarity") == "champion" and c.get("set") == 3 and c.get("cost") == 7
		and c.get("atk") == 4 and c.get("hp") == 9 and c.get("keywords").is_empty() and c.get("armor") == 1
		and c.get("essence") == ["furia", "montanha"] and c.get("tribe") == ["demonio"]
		and not c.get("unreleased", false), "catalog card and release metadata")
	_check(not CardDB.errors().any(func(error: String) -> bool: return ID in error),
		"Gorenzan passes catalog validation")
	_entry()
	_combat("attacker", 2, 1)
	_combat("blocker", 3, 2)
	_combat("armor", 1, 1)
	_combat("shield", 6, 0)
	_combat("fatal", 10, 0)
	_combat("aftermath", 3, 0)
	_combat("noncombat", 3, 2)
	_combat("double", 3, 4)
	quit(failures)
