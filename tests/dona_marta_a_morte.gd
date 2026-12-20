extends SceneTree

const ID := "dona_marta_a_morte"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func game() -> GameState:
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.summon_window = false
	g.stack.clear()
	g.turn = 5
	g.players[0]["mana_sources"] = [true, true, true]
	g.players[0]["momentum"] = 3
	g.flush_events()
	return g

func put(g: GameState, p: int, card_id: String) -> Card:
	var c := Card.new(g._uid(), card_id, p, "board")
	c.enter_board(false)
	g.players[p]["board"].append(c)
	return c

func resolve(g: GameState) -> void:
	for i in 30:
		if g.stack.is_empty():
			return
		g.pass_priority(g.priority)

func remove_by(g: GameState, p: int, action: String, victim: Card) -> void:
	EffectRegistry.parse({"action": action, "target": "any_unit"}).apply(EffectContext.new(g, p), victim.uid)

func _run() -> void:
	var cd := CardDB.card(ID)
	ck(not cd.is_empty() and not str(CardDB.errors()).contains(ID), "card data valid")
	ck(cd.cost == 5 and cd.atk == 4 and cd.hp == 4 and cd.keywords.is_empty() and cd.rarity == "champion" and cd.essence == "trevas" and cd.element == "sombra" and cd.tribe == ["divindade"], "agreed attributes")

	var g := game()
	var m := put(g, 0, ID)
	var cheap := put(g, 0, "lobo_de_tapete")
	var payer := put(g, 0, "lobo_da_serra_muda")
	var enemy := put(g, 1, "draco_asa_curta")
	var expensive := put(g, 1, "lobo_do_ultimo_portao")
	m.sick = true
	ck(g.can_activate(0, m.uid) and g.extra_cost_payers(0, m.uid) == [payer.uid], "ready on entry turn, viable payer filtered")
	ck(g.activation_targets_for_payer(0, m.uid, payer.uid) == [enemy.uid], "5 at cap and 6 rejected")
	ck(g.activate(0, m.uid, expensive.uid, payer.uid).is_empty() and g.activate(0, m.uid, enemy.uid, cheap.uid).is_empty() and g.budget(0, false) == 3, "illegal pairs cannot pay anything")
	g.activate(0, m.uid, enemy.uid, payer.uid)
	ck(payer.zone == "graveyard" and enemy.zone == "board" and g.stack.size() == 1 and g.budget(0, false) == 2, "sacrifice paid before the separate stack item resolves")
	resolve(g)
	ck(enemy.zone == "graveyard" and m.atk == 5 and m.hp == 5 and not g.can_activate(0, m.uid), "ability destroys, own growth resolves, once per turn")

	g = game()
	m = put(g, 0, ID)
	var left := put(g, 1, "lobo_de_tapete")
	var right := put(g, 1, "lobo_de_tapete")
	remove_by(g, 0, "destroy", left)
	remove_by(g, 0, "destroy", right)
	g.check_state()
	ck(g.stack.size() == 2, "two enemy creatures destroyed give two Pilha triggers")
	resolve(g)
	ck(m.atk == 6 and m.hp == 6, "no limit on destruction growth")

	g = game()
	m = put(g, 0, ID)
	var doomed := put(g, 1, "lobo_de_tapete")
	g.deal_damage(doomed.uid, 20, m)
	remove_by(g, 0, "destroy", doomed)
	g.check_state()
	var sacrificed := put(g, 1, "lobo_de_tapete")
	g.kill_as_sacrifice(sacrificed, 1000)
	g.check_state()
	remove_by(g, 0, "banish", put(g, 1, "lobo_de_tapete"))
	remove_by(g, 1, "destroy", put(g, 1, "lobo_de_tapete"))
	remove_by(g, 0, "destroy", put(g, 0, "lobo_de_tapete"))
	g.check_state()
	ck(g.stack.is_empty() and m.atk == 4, "damage, sacrifice, banishment, enemy effects and ally victims do not count")

	var protected_unit := put(g, 1, "a_vagante_sombria")
	remove_by(g, 0, "destroy", protected_unit)
	g.check_state()
	var insured := put(g, 1, "lobo_de_tapete")
	g.arm_survival_ward(1, 0, 2)
	remove_by(g, 0, "destroy", insured)
	g.check_state()
	ck(g.stack.is_empty() and protected_unit.zone == "board" and insured.zone == "board", "prevented destroys do not count")
	g.deal_damage(insured.uid, 20, m)
	g.check_state()
	ck(g.stack.is_empty(), "prevented destroy does not leak attribution to later damage")

	g = game()
	var hand_marta := Card.new(g._uid(), ID, 0, "hand")
	g.players[0]["hand"].append(hand_marta)
	var hand_stats := [hand_marta.atk, hand_marta.hp]
	remove_by(g, 0, "destroy", put(g, 1, "lobo_de_tapete"))
	g.check_state()
	ck(g.stack.is_empty() and [hand_marta.atk, hand_marta.hp] == hand_stats, "Marta in hand never grows")
	var ui_script := load("res://scripts/ui/main.gd") as Script
	ck(ui_script != null and ui_script.can_instantiate(), "table controller compiles with project autoloads")

	g = game()
	m = put(g, 0, ID)
	payer = put(g, 0, "lobo_de_tapete")
	enemy = put(g, 1, "lobo_do_ultimo_pedaco")
	expensive = put(g, 1, "lobo_do_ultimo_portao")
	ck(SimpleAI._pick_sacrifice_destroy(g, 0, m.uid) == {"payer": payer.uid, "target": enemy.uid}, "AI picks a compatible advantageous pair")
	g.activate(0, m.uid, enemy.uid, payer.uid)
	g.return_to_hand(enemy)
	resolve(g)
	ck(payer.zone == "graveyard" and enemy.zone == "hand" and m.atk == 4, "target leaving makes the ability fizzle without refund or growth")
	_test_zone_growth()
	quit(failures)


func _test_zone_growth() -> void:
	var g := game()
	var m := put(g, 0, ID)
	var other := Card.new(g._uid(), ID, 0, "hand")
	g.players[0]["hand"].append(other)
	remove_by(g, 0, "destroy", put(g, 1, ID))
	g.check_state()
	resolve(g)
	ck(m.atk == 5 and m.hp == 5 and other.lasting_growth_atk == 0, "opposing Marta counts, but growth does not leak to other copies")
	m.temp_atk = 2
	g.return_to_hand(m)
	ck(m.zone == "hand" and m.lasting_growth_atk == 1 and m.lasting_growth_hp == 1, "bounce keeps her own growth")
	g.players[0]["hand"].erase(m)
	g.players[0]["deck"].append(m)
	g._move(m, "deck")
	g.players[0]["deck"].erase(m)
	g._summon(0, m, false, 0)
	ck(m.atk == 5 and m.hp == 5, "deck and replay keep growth but clear temporary bonus")
	remove_by(g, 1, "destroy", m)
	g.check_state()
	ck(m.zone == "graveyard" and m.lasting_growth_atk == 1, "destruction keeps her own growth in graveyard")
	g.players[0]["graveyard"].erase(m)
	g._summon(0, m, false, 0)
	ck(m.atk == 5 and m.hp == 5, "reviving the same card restores growth once")

	g = game()
	g.players[0]["incarnation"]["card_id"] = ID
	g.players[0]["incarnation"]["in_zone"] = false
	g.players[0]["incarnation"]["casts"] = 1
	m = put(g, 0, ID)
	m.incarnation = true
	remove_by(g, 0, "destroy", put(g, 1, "lobo_de_tapete"))
	g.check_state()
	resolve(g)
	remove_by(g, 1, "destroy", m)
	g.check_state()
	var sanctuary: Dictionary = g.players[0]["incarnation"]
	ck(sanctuary["in_zone"] and sanctuary.get("lasting_growth_atk", 0) == 1 and sanctuary.get("lasting_growth_hp", 0) == 1, "commander death stores her growth in sanctuary")
	ck(StateView.snapshot(g, 0)["players"][0]["incarnation"].get("lasting_growth_atk", 0) == 1, "sanctuary growth is present in online snapshot")
	g.players[0]["mana_sources"] = [true, true, true, true, true, true, true, true, true, true]
	g.players[0]["momentum"] = 10
	g.cast_incarnation(0)
	resolve(g)
	var board: Array = g.players[0]["board"].filter(func(c: Card): return c.card_id == ID)
	ck(board.size() == 1 and board[0].uid != m.uid and board[0].atk == 5 and board[0].hp == 5, "recasting from sanctuary restores growth on new instance")
	if not board.is_empty():
		g.players[0]["incarnation"]["casts"] = 30
		remove_by(g, 1, "banish", board[0])
		var retired: Card = g.players[0]["deck"][0]
		ck(g.players[0]["incarnation"].get("retired", false) and retired.card_id == ID and retired.lasting_growth_atk == 1 and retired.lasting_growth_hp == 1, "banishment and forced retirement preserve growth at the bottom of deck")
