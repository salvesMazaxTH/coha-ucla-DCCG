extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	_check(CardDB.errors().is_empty(), "catalog validates: " + str(CardDB.errors()))
	_drex()
	_nerithia()
	_nerithia_block_combat()
	quit(1 if failures else 0)

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 57)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()
	g.priority = g.active
	for player in g.players:
		player["leader_id"] = "mali_magarc"
		player["leader_hp"] = 10
		player["battery"] = 0
	return g

func _place(g: GameState, id: String, owner: int) -> Card:
	var c := Card.new(g._uid(), id, owner, "board")
	c.enter_board(false)
	g.players[owner]["board"].append(c)
	return c

func _drain(g: GameState) -> void:
	g.check_state()
	for i in 32:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	g.flush_events()

func _drex() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var drex := _place(g, "drex", p)
	var ally := _place(g, "torren", p)
	var victim := _place(g, "leone_daverio", q)
	_check(drex.atk == 2 and drex.hp == 4 and drex.armor == 0 and drex.has_kw("escudo") and drex.has_kw("roubo_de_vida"), "Drex retains the printed 2/4 and both keywords")
	g.add_dot_markers(victim, "sangramento", 1)
	g.resolve_dot(victim, "sangramento")
	_drain(g)
	_check(drex.atk == 3 and drex.hp == 4 and drex.armor == 1 and g.players[p].leader_hp == 10, "first trigger gives attack and armor without healing")
	g.emit_unit_healed(ally, 1, "spell")
	g.emit_unit_healed(ally, 1, "unit", drex)
	_drain(g)
	_check(drex.atk == 3 and g.players[p].leader_hp == 10, "spell healing and Drex's own healing do not qualify")
	drex.damage = 1
	var effect := HealEffect.new()
	effect.setup({"action": "heal_unit", "target": "ally_unit", "amount": 1})
	var context := EffectContext.new(g, p)
	context.self_uid = ally.uid
	effect.apply(context, drex.uid)
	_drain(g)
	_check(drex.atk == 4 and drex.armor == 2 and g.players[p].leader_hp == 15, "second trigger from another allied creature gives both buffs and heals 5")
	g.add_leader_dot_markers(q, "sangramento", 1)
	g._resolve_leader_dot(q, "sangramento")
	_drain(g)
	_check(drex.atk == 4 and drex.armor == 2 and g.players[p].leader_hp == 15, "a third trigger does not exceed the shared per-turn cap")
	g.turn += 1
	g.add_leader_dot_markers(q, "sangramento", 1)
	g._resolve_leader_dot(q, "sangramento")
	_drain(g)
	_check(drex.atk == 5 and drex.armor == 3 and g.players[p].leader_hp == 15, "the first trigger of a new turn buffs again without healing")
	g.add_leader_dot_markers(q, "sangramento", 1)
	g._resolve_leader_dot(q, "sangramento")
	_drain(g)
	_check(drex.atk == 6 and drex.armor == 4 and g.players[p].leader_hp == 20, "second Bleeding trigger on the new turn heals 5")
	g = _game()
	p = g.active
	q = g.opponent(p)
	drex = _place(g, "drex", p)
	drex.sick = false
	ally = _place(g, "torren", p)
	g.players[p]["mana_sources"] = [true, true, true]
	g._sync_mana(p)
	g.activate(p, drex.uid, ally.uid)
	_drain(g)
	_check(g.leader_dot_markers(q, "sangramento") == 3 and g.find_unit(ally.uid) == null and g.players[p].momentum == 2,
		"sacrificing another ally pays 1 orb and applies three markers even on an empty enemy board")
	_check(not g.can_activate(p, drex.uid), "Drex can activate only once per turn")
	g.turn += 1
	var payer := Card.new(g._uid(), "labareda", p, "hand")
	g.players[p]["hand"].append(payer)
	g.activate(p, drex.uid, payer.uid)
	_drain(g)
	_check(g.leader_dot_markers(q, "sangramento") == 6 and payer.zone == "graveyard" and g.players[p].momentum == 1,
		"discard also pays the cost and again puts exactly three markers")

func _nerithia() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var ner := _place(g, "nerithia", p)
	_check(int(ner.data().get("cost")) == 5 and ner.atk == 4 and ner.hp == 5 and ner.armor == 1
		and not ner.has_kw("rompante") and not ner.has_kw("roubo_de_vida") and ner.has_kw("imunidade_trevas"), "Nerithia costs 5 and has 4/5, Armor 1 and Protection against Trevas")
	var dark := _place(g, "leone_daverio", q)
	g.combat_damage = true
	_check(g.deal_combat_damage(ner.uid, 4, dark) == 0 and ner.damage == 0 and ner.armor == 1,
		"Protection prevents opposing Trevas combat damage without spending Armor")
	g.combat_damage = false
	g.fire_trigger(ner, "on_challenge")
	_drain(g)
	_check(ner.atk_total() == 4, "no stronger ally leaves her Attack unchanged")
	_check(g.players[p].leader_hp == 13 and g.players[q].leader_hp == 10, "being blocked heals only her Leader for 3 even with no stronger ally")
	var ally := _place(g, "torren", p)
	ally.atk = 7
	g.fire_trigger(ner, "on_challenge")
	_drain(g)
	_check(ner.atk_total() == 7 and ner.atk == 4 and ner.temp_atk == 3, "being blocked copies the highest allied Attack temporarily")
	_check(g.players[p].leader_hp == 16, "healing still resolves alongside the Attack copy")
	g.deal_combat_damage(GameState.LEADER_UID[q], 7, ner)
	_drain(g)
	_check(g.players[p].leader_hp == 16, "Nerithia no longer heals her Leader on combat damage")
	ner.damage = 30
	_drain(g)
	_check(ner.zone == "hand" and ner.cost_mod == 2, "dies and returns to hand costing 7")
	g._summon(p, ner, false, 0, {}, false, -1, false, true)
	ner.damage = 30
	_drain(g)
	_check(ner.zone == "hand" and ner.cost_mod == 4, "second death increases the cost to 9")
	_check(g.players[p].leader_hp == 16, "death does not heal her Leader")

func _nerithia_block_combat() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var ner := _place(g, "nerithia", p)
	ner.sick = false
	var blocker := _place(g, "rato_de_esgoto", q)
	var combat := g.combat_system()
	combat.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(combat.toggle_attacker(p, ner.uid) and combat.declare_attackers(p), "Nerithia attacks through the combat flow")
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(g.players[p].leader_hp == 10, "declaring Nerithia as attacker does not heal")
	_check(combat.assign_blocker(q, ner.uid, blocker.uid) and combat.confirm_blockers(q), "opponent confirms a block on Nerithia")
	_drain(g)
	_check(g.players[p].leader_hp == 13, "confirmed combat block heals her Leader for 3 before combat damage")
