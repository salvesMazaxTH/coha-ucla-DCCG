extends SceneTree
const ID := "aldren_bastiao_dos_vivos"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func unit(g: GameState, p: int, name: String) -> Card:
	var c := Card.new(g._uid(), name, p, "board")
	c.enter_board(false)
	g.players[p]["board"].append(c)
	return c

func settle(g: GameState) -> void:
	g.check_state()
	for i in 30:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func run() -> void:
	var data := CardDB.card(ID)
	verify(data.get("cost") == 6 and data.get("atk") == 4 and data.get("hp") == 7 and data.get("tribe") == ["ascendido"], "Aldren data")
	verify(not str(CardDB.errors()).contains(ID), "Aldren schema validated")
	var g := GameState.new("fogo", "agua", 98)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.turn = 5
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.summon_window = false
	g.stack.clear()
	g.self_response_enabled = false
	g.gain_momentum(0, 9)
	var a := Card.new(g._uid(), ID, 0, "hand")
	g.players[0]["hand"].append(a)
	var ally := unit(g, 0, "vigia_do_primeiro_sino")
	var other := unit(g, 0, "hospitaleira_do_alvorecer")
	var foe := unit(g, 1, "lobo_da_serra_muda")
	# Multiple legal allies test that the controller, not the engine, chooses the bond.
	g.play_card(0, a.uid)
	settle(g)
	verify(g.has_kw(a, "inabalavel"), "Aldren has Inabalavel")
	verify(g.phase == "enter_target", "Ao Entrar opens target picker")
	g.choose_enter_target(0, ally.uid)
	settle(g)
	verify(int(g.damage_links.get(a.uid, 0)) == ally.uid, "Ao Entrar resolves on chosen ally")
	var old_a := g.hp_left(a)
	var old_ally := g.hp_left(ally)
	verify(g.deal_damage(ally.uid, 1, foe) == 0 and g.hp_left(ally) == old_ally and g.hp_left(a) == old_a, "linked noncombat damage vanishes")
	g.turn += 2
	verify(g.deal_damage(ally.uid, 1, foe) == 0 and g.hp_left(ally) == old_ally, "bond survives later turns")
	verify(g.deal_combat_damage(ally.uid, 1, foe) == 1 and g.hp_left(ally) == old_ally - 1 and g.hp_left(a) == old_a, "combat damage is not redirected")
	var combat := g.combat_system()
	g.combat_damage = true
	g.deal_combat_damage(GameState.LEADER_UID[1], 1, ally)
	g.deal_combat_damage(GameState.LEADER_UID[1], 1, ally)
	g.deal_combat_damage(GameState.LEADER_UID[1], 1, other)
	g.combat_damage = false
	var deck_size: int = g.players[0]["deck"].size()
	combat.finish_combat()
	settle(g)
	verify(ally.counters == 1 and other.counters == 0, "first surviving ally to hit the enemy Leader gains one marker")
	verify(g.players[0]["deck"].size() == deck_size - 1, "one card drawn")
	g.turn += 1
	g.combat_damage = true
	g.deal_combat_damage(GameState.LEADER_UID[1], 1, a)
	g.deal_combat_damage(GameState.LEADER_UID[1], 0, other)
	g.combat_damage = false
	g.deal_fight_damage(foe.uid, 1, other)
	combat.finish_combat()
	settle(g)
	verify(a.counters == 0 and g.players[0]["deck"].size() == deck_size - 1, "Aldren himself, zero damage and fight do not trigger")
	combat.blocker_assignments[ally.uid] = [foe.uid]
	g.combat_damage = true
	g.deal_combat_damage(foe.uid, 1, ally)
	g.combat_damage = false
	combat.finish_combat()
	settle(g)
	verify(ally.counters == 2 and g.players[0]["deck"].size() == deck_size - 2, "positive blocker damage qualifies on a later turn")
	g.turn += 1
	g.combat_damage = true
	g.deal_combat_damage(GameState.LEADER_UID[1], 1, ally)
	g.combat_damage = false
	g.players[0]["board"].erase(ally)
	g._move(ally,"hand")
	combat.finish_combat()
	settle(g)
	verify(g.players[0]["deck"].size() == deck_size - 2, "ally leaving before combat ends does not earn a card")
	verify(not g.damage_links.has(a.uid), "bond clears when recipient leaves")
	g.players[0]["board"].append(ally)
	g._move(ally,"board")
	ally.enter_board(false)
	verify(g.deal_damage(ally.uid, 1, foe) == 1, "returning same instance does not regain bond")
	g.link_noncombat_damage(a,ally)
	g.players[0]["board"].erase(a)
	g._move(a,"hand")
	verify(not g.damage_links.has(a.uid), "bond clears when protector leaves")
	quit(1 if failures else 0)
