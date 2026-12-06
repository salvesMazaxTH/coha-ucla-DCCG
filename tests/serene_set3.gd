extends SceneTree

var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	for player in g.players:
		player.leader_id = "mali_magarc"
	return g

func _unit(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c

func _pass(g: GameState) -> void:
	for i in 8:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func _run() -> void:
	var cd := CardDB.card("serene")
	_check(CardDB.errors().is_empty() and cd.set == 3 and cd.rarity == "champion", "Serene validates in set 3")
	_check(ResourceLoader.exists("res://assets/portraits/devocao/serene.webp"), "original portrait imported")
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var serene := _unit(g, "serene", p)
	var creature := _unit(g, "torren", p)
	var damaged := _unit(g, "torren", p)
	var foe := _unit(g, "torren", q)
	g.players[p].battery = 2
	_check(g.can_activate(p, serene.uid), "fast activation can use the Battery")
	g.activate(p, serene.uid)
	_pass(g)
	_check(g.survival_ward_active(p) and serene.exhausted, "activation resolves and arms one charge")
	_check(g.return_to_hand(creature) and g.survival_ward_active(p), "bounce does not consume the charge")
	creature = _unit(g, "torren", p)
	g.kill_leader_outright(p)
	_check(g.players[p].leader_hp == 1 and not g.survival_ward_active(p), "direct execution saves the Leader at 1")
	g.arm_survival_ward(p, serene.uid, 2)
	g.deal_damage(GameState.LEADER_UID[p], 9, null)
	g.check_leaders()
	_check(g.players[p].leader_hp == 1 and not g.survival_ward_active(p) and g.phase != "over", "lethal damage consumes the same Leader ward")

	g.arm_survival_ward(p, serene.uid, 2)
	g.banish_unit(creature)
	_check(g.find_unit(creature.uid) == creature and creature.hp_left() == 1 and not g.survival_ward_active(p), "banish instead leaves a creature at 1")
	g.arm_survival_ward(p, serene.uid, 2)
	var sacrifice: Effect = EffectRegistry.parse({"action": "sacrifice", "target": "ally_unit",
		"then": [{"action": "heal_leader", "target": "none", "amount": 5}]})
	var context := EffectContext.new(g, p)
	sacrifice.apply(context, damaged.uid)
	_check(not damaged.sacrificed and damaged.hp_left() == 1 and context.sacrificed_count == 0 and g.players[p].leader_hp == 1,
		"prevented sacrifice does not count or run then effects")

	g.arm_survival_ward(p, serene.uid, 2)
	g.combat_damage = true
	var doomed := _unit(g, "serene", p)
	foe.keywords.append("toque_letal")
	g.deal_combat_damage(doomed.uid, 1, foe)
	g.combat_damage = false
	g.check_state()
	_check(g.find_unit(doomed.uid) == doomed and doomed.hp_left() == 1 and not g.survival_ward_active(p), "lethal touch leaves the ally at 1")

	var other := _unit(g, "torren", p)
	other.damage = other.hp_total() - 2
	foe.damage = foe.hp_total() - 1
	g._start_turn(q, false)
	_pass(g)
	_check(creature.hp_left() == 1 and not serene.shield, "the enemy Maintenance does not trigger Serene")
	g._start_turn(p, false)
	_pass(g)
	_check(creature.damage == 0 and damaged.damage == 0 and doomed.damage == 0 and other.hp_left() == 2 and foe.hp_left() == 1
		and g.players[p].leader_hp == 1, "own Maintenance heals only allied creatures at exactly 1, not the Leader or enemy")
	_check(serene.shield and not doomed.shield and not other.shield, "only the unhurt Serene gains Shield before the healing resolves")
	_check(String(cd.text).begins_with("No Início da Sua Manutenção:") and "Ao Ativar (2)" in cd.text, "both champion abilities appear in the card text")
	g.arm_survival_ward(p, serene.uid, 2)
	g.turn += 1
	_check(g.survival_ward_active(p), "protection lasts through the next turn")
	g.turn += 1
	_check(not g.survival_ward_active(p), "unspent protection expires")

	g.arm_survival_ward(p, serene.uid, 2)
	var destroy: Effect = EffectRegistry.parse({"action": "destroy", "target": "enemy_unit"})
	destroy.apply(EffectContext.new(g, q), serene.uid)
	g.check_state()
	_check(g.find_unit(serene.uid) == serene and serene.hp_left() == 1, "destroy is replaced, including on Serene herself")
	destroy.apply(EffectContext.new(g, q), serene.uid)
	g.check_state()
	_check(g.find_unit(serene.uid) == null, "a second destruction kills normally")
	quit(0 if failed == 0 else 1)
