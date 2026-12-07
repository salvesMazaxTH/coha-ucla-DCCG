extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	return g

func _put(g: GameState, owner: int, id: String, face: Dictionary = {}) -> Card:
	var unit := Card.new(g._uid(), id, owner, "board")
	unit.enter_board(false, face)
	g.players[owner].board.append(unit)
	return unit

func _run() -> void:
	var g := _game()
	var unit := _put(g, 0, "labareda", {"atk": 13, "hp": 9})
	var foe := _put(g, 1, "labareda", {"atk": 12, "hp": 8})
	_check(g.hp_left(unit) == 9 and g.hp_left(foe) == 8, "fixtures use split attack and life")
	unit.damage = 2
	unit.armor = 3
	unit.shield = true
	unit.magic_shield = true
	g.add_dot_markers(unit, "queimadura", 2)
	g.flush_events()
	g.add_dot_markers(unit, "queimadura", 3)
	var repeat_burn := {"action": "add_dot", "dot": "queimadura", "target": "enemy_unit", "amount": 3}
	g._apply_effect(1, repeat_burn, unit.uid)
	_check(g.flush_events().is_empty() and unit.magic_shield, "repeat burn emits no application or shield event and leaves magic shield intact")
	_check(SimpleAI._dot_is_pointless_on(g, unit.uid, [repeat_burn]), "AI sees repeat burn as pointless")
	var legacy := unit.to_dict()
	legacy["dot_markers"] = {"queimadura": 3, "veneno": 2}
	legacy["burn"] = 5
	var restored := Card.from_dict(legacy, "board", unit.owner)
	_check(restored.dot_markers == {"queimadura": 1, "veneno": 2}, "legacy snapshot normalizes burn without changing poison")
	g.add_dot_markers(foe, "queimadura", 2)
	g.add_leader_dot_markers(0, "queimadura", 1)
	_check(int(unit.dot_markers.get("queimadura", 0)) == 1, "burn is binary, even with magnitude and repeat")
	_check(g.leader_dot_markers(0, "queimadura") == 0, "burn cannot affect a leader")
	_check(g.dot_damage("queimadura", unit, 1) == 3, "uses half remaining Vida, rounded down, not attack or maximum")
	g._resolve_dot_markers(0)
	_check(g.hp_left(unit) == 7, "burn does not tick at the end of the turn")
	g._start_turn(1, false)
	_check(g.hp_left(unit) == 4 and g.hp_left(foe) == 4, "both boards burn at the start of a turn")
	_check(unit.shield and unit.magic_shield and unit.armor == 3, "burn bypasses ordinary protections without consuming them")
	g._start_turn(0, false)
	_check(g.hp_left(unit) == 2 and g.hp_left(foe) == 2 and unit.dot_markers.has("queimadura"), "burn persists and recalculates on the next turn")
	unit.keywords.append("indestrutivel")
	g._start_turn(1, false)
	_check(g.hp_left(unit) == 2 and g.hp_left(foe) == 1 and unit.dot_markers.has("queimadura"), "indestructible blocks damage, not the burn state")
	_check(g.dot_damage("queimadura", foe, 1) == 1, "minimum burn damage at one Vida is one")
	_check(g.dot_damage("queimadura", unit, 1) == 0, "indestructible still prevents burn damage")
	g._start_turn(0, false)
	_check(g.find_unit(foe.uid) == null and g.hp_left(foe) <= 0, "burn kills a creature with one Vida on the next tick")
	g.cleanse_unit_markers(unit)
	_check(not unit.dot_markers.has("queimadura"), "purification clears burning")
	g.add_dot_markers(unit, "queimadura", 3)
	_check(unit.dot_markers.get("queimadura", 0) == 1, "purified creature can be burned again")

	g = _game()
	unit = _put(g, g.active, "labareda", {"atk": 2, "hp": 20})
	g.add_dot_markers(unit, "veneno", 2)
	g.add_dot_markers(unit, "sangramento", 1)
	g._resolve_dot_markers(g.active)
	_check(g.hp_left(unit) == 20, "own-turn poison and bleeding are unripe at first end step")
	g.add_dot_markers(unit, "veneno", 1)
	g._resolve_dot_markers(g.active)
	_check(g.hp_left(unit) == 14 and int(unit.dot_markers.get("veneno", 0)) == 1
		and not unit.dot_markers.has("sangramento"), "only ripe markers tick for 2 each and are consumed")
	g.hold_veneno_for_everyone(2)
	g.turn += 1
	g._resolve_dot_markers(g.active)
	_check(g.hp_left(unit) == 12 and int(unit.dot_markers.get("veneno", 0)) == 1, "held poison hurts without consuming its markers")
	var metal := _put(g, g.active, "moedor_de_sucata", {"atk": 2, "hp": 9})
	_check(not g.unit_is_immune_to_dot(metal, "veneno") and not g.unit_is_immune_to_dot(metal, "sangramento"), "Metal alone grants no immunity")

	g = _game()
	unit = _put(g, g.active, "labareda", {"atk": 5, "hp": 9})
	var freeze: Effect = EffectRegistry.parse({"action": "freeze", "amount": 2, "target": "enemy_unit"})
	freeze.apply(EffectContext.new(g, 1 - unit.owner), unit.uid)
	freeze.apply(EffectContext.new(g, 1 - unit.owner), unit.uid)
	_check(unit.frozen == 4 and not unit.exhausted and not g.can_attack(unit)
		and not g.combat_system().unit_can_block(unit), "freeze stacks, does not tap, prevents attacks and blocks")
	g._decay_unit_markers(unit)
	_check(unit.frozen == 3, "owner's end step removes one marker, not all")
	quit(1 if failures else 0)
