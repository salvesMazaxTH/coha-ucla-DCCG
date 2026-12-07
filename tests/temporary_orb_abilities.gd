extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.auto_pass = [false, false]
	g.players[0].hand.clear()
	g.players[1].hand.clear()
	g.players[0].mana_sources = [true, true, true, true, true, true]
	g.players[1].mana_sources = [true, true]
	g.players[0].battery = 0
	g.players[1].battery = 0
	g._sync_mana(0)
	g._sync_mana(1)
	g.flush_events()
	return g

func unit(g: GameState, id: String, p := 0) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c

func hand(g: GameState, id: String, p := 0) -> Card:
	var c := Card.new(g._uid(), id, p, "hand")
	g.players[p].hand.append(c)
	return c

func pushed(events: Array, kind: String) -> bool:
	return events.any(func(e): return e.type == "stack_push" and e.item.kind == kind)

func run_entry(g: GameState, card: Card) -> Array:
	var events := g.play_card(0, card.uid)
	check(pushed(events, "creature"), "%s as a creature still has normal response priority" % card.card_id)
	for i in 4:
		if g.find_unit(card.uid) != null or g.phase != "main":
			break
		events.append_array(g.pass_priority(g.decider()))
	return events

func _run() -> void:
	var g := game()
	var eel := hand(g, "eletroad")
	var events := run_entry(g, eel)
	check(g.phase == "effect_choice" and g.decider() == 0 and g.stack.is_empty()
		and not pushed(events, "enter_trigger"), "Eletroad offers its choice on entering, not on the stack")
	check(int(g.players[0].temporary_mana) == 0 and g.choose_effect_option(1, 0).is_empty(),
		"only Eletroad's controller chooses, with no orb until acceptance")
	var gain := g.choose_effect_option(0, 0)
	check(int(g.players[0].temporary_mana) == 6 and g.stack.is_empty() and not pushed(gain, "enter_trigger")
		and g.is_play_restricted(0, CardDB.card("labareda")), "accepting Eletroad gives the orbs and restriction immediately")

	g = game()
	events = run_entry(g, hand(g, "eletroad"))
	g.choose_effect_option(0, 1)
	check(g.phase == "main" and g.stack.is_empty() and int(g.players[0].temporary_mana) == 0
		and not g.is_play_restricted(0, CardDB.card("labareda")), "declining Eletroad stays optional with no response to the ability")

	g = game()
	events = run_entry(g, hand(g, "ajudante_de_gambiarra"))
	check(not pushed(events, "enter_trigger") and int(g.players[0].next_momentum) == 1
		and int(g.players[0].temporary_mana) == 0, "Ajudante schedules its gain immediately without moving payout to this turn")

	g = game()
	var spark := unit(g, "fagulha_bocejante")
	events = g.activate(0, spark.uid)
	check(spark.exhausted and int(g.players[0].temporary_mana) == 1 and g.stack.is_empty()
		and not pushed(events, "unit_ability"), "Fagulha still exhausts to give a temporary orb immediately")
	check(g.activate(0, spark.uid).is_empty(), "Fagulha cannot pay exhaustion again")

	g = game()
	var eryon := unit(g, "eryon")
	var offering := unit(g, "fagulha_bocejante")
	var enemy := unit(g, "fagulha_bocejante", 1)
	check(g.activate(0, eryon.uid, enemy.uid).is_empty() and g.find_unit(offering.uid) != null,
		"Eryon still cannot sacrifice an opponent's creature")
	events = g.activate(0, eryon.uid, offering.uid)
	check(g.find_unit(offering.uid) == null and int(g.players[0].temporary_mana) == 3 and g.stack.is_empty()
		and not pushed(events, "unit_ability") and g.is_play_restricted(0, CardDB.card("labareda")),
		"Eryon sacrifices a real ally, gives the orbs and applies the restriction without using the stack")
	check(not g.can_activate(0, eryon.uid), "Eryon keeps once per turn")

	g = game()
	events = run_entry(g, hand(g, "eryon"))
	check(pushed(events, "enter_trigger") and not g.stack.is_empty()
		and g.stack.back().kind == "enter_trigger", "Eryon's unrelated draw on entry still has a response window")
	g = game()
	var myrra := unit(g, "myrra")
	var vael := unit(g, "vael")
	events = g.activate(0, myrra.uid, vael.uid)
	check(pushed(events, "unit_ability") and not vael.shield, "Myrra still uses the stack and does not resolve early")
	g = game()
	var spell := hand(g, "cristal_de_momentum")
	events = g.play_card(0, spell.uid)
	check(pushed(events, "card") and int(g.players[0].temporary_mana) == 0, "mana-producing spells still use the stack")
	quit(failures)
