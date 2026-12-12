extends SceneTree

var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1

func _card_in(g: GameState, id: String, p: int, zone: String) -> Card:
	var c := Card.new(g._uid(), id, p, zone)
	g.players[p][zone].append(c)
	if zone == "board":
		c.enter_board(false)
	return c

func _settle(g: GameState) -> void:
	for i in 40:
		g.stack_system().settle()
		if g.stack.is_empty() and not g.summon_window:
			break
		g.pass_priority(g.priority)

func _run() -> void:
	const ARCH := "o_arquivista"
	const ECHO := "eco_de_indice"
	var errors := CardDB.errors()
	_check(CardDB.card(ARCH).essence == "neutra" and not DeckDB.is_outside_leader_domain("vaelor_valkaitor", ARCH), "Archivist is Neutral and available to a Furia deck")
	_check(errors.is_empty(), "catalog validates: " + str(errors))
	for id in [ARCH, ECHO]:
		var d := CardDB.card(id)
		_check(CardDB.set_number_of(d) == 3 and ResourceLoader.exists("res://assets/portraits/" + d.art)
			and ResourceLoader.exists("res://assets/portrait_thumbs/" + d.art), id + " is loaded with original art and thumbnail")
	var g := GameState.new("fogo", "agua", 217)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	var p := g.active
	var q := 1 - p
	for seat in [p, q]:
		g.players[seat]["deck"].clear()
		g.players[seat]["hand"].clear()
		_card_in(g, "leone_daverio", seat, "deck")
		_card_in(g, "leone_daverio", seat, "deck")
		_card_in(g, "labareda", seat, "hand")
	var echo := _card_in(g, ECHO, p, "board")
	g.flush_events()
	g.fire_trigger(echo, "on_turn_end")
	g.flush_pending_to_stack()
	var quiet := g.flush_events()
	_check(g.stack.is_empty() and not quiet.any(func(ev: Dictionary) -> bool:
		return ev.get("type") in ["stack_push", "trigger"]), "Eco with no mill produces no stack item or trigger feedback")
	_settle(g)
	_check(echo.atk_total() == 1, "Eco does not grow with no enemy mills")
	var arch := Card.new(g._uid(), ARCH, p)
	g._summon(p, arch, false, 0, {}, true, -1, true)
	_settle(g)
	_check(g.phase == "search" and g.decider() == p and g.pending_search.get("own_hand_discard", false), "only the controller gets the optional discard picker")
	var rejected_uid: int = g.players[q]["graveyard"].back().uid
	_check(g.choose_search(p, rejected_uid).is_empty() and g.phase == "search", "opponent card cannot pay the optional discard")
	var chosen_uid: int = g.players[p]["hand"][0].uid
	g.choose_search(p, chosen_uid)
	_settle(g)
	_check(g.players[p]["hand"].size() == 1 and g.players[p]["hand"][0].card_id == "leone_daverio", "chosen discard is followed by one draw")
	for seat in [p, q]:
		var grave: Array = g.players[seat]["graveyard"]
		_check(grave.size() == 2 and grave.any(func(c: Card) -> bool: return c.card_id == "leone_daverio"),
			"ETB discards one and mills a Champion without exemption for player " + str(seat))
	_check(arch.atk_total() == 4 and arch.hp_total() == 5, "initial four milling/discard events do not buff yet")

	_check(echo.atk_total() == 1, "the first enemy mill does not buff Eco before end")
	g.flush_events()
	g.fire_trigger(echo, "on_turn_end")
	g.flush_pending_to_stack()
	var offered := g.flush_events()
	_check(g.stack.any(func(it: Dictionary) -> bool: return it.get("uid") == echo.uid)
		and offered.any(func(ev: Dictionary) -> bool: return ev.get("type") == "stack_push"),
		"Eco after milling enters the actual stack normally")
	_settle(g)
	_check(echo.atk_total() == 2, "Eco gains +1 attack at end of own turn after one enemy mill")
	var mill := {"action":"mill", "target":"none", "amount":1, "who":"enemy"}
	var discard := {"action":"discard_hand_random", "target":"none", "amount":1, "who":"self"}
	g._apply_effect(p, mill, 0)
	_settle(g)
	_check(arch.atk_total() == 4 and echo.atk_total() == 2, "another mill does not buff Eco on the spot")
	_card_in(g, "labareda", p, "hand")
	g._apply_effect(p, discard, 0)
	_settle(g)
	_check(arch.atk_total() == 5 and arch.hp_total() == 6, "sixth mixed mill/discard event gives permanent +1/+1")
	for i in 4:
		g.turn += 2
		_check(g.cards_milled_this_turn(q) == 0, "new turn never carries prior mills")
		for j in 2:
			_card_in(g, "labareda", q, "deck")
		g._apply_effect(p, {"action":"mill","target":"none","amount":2,"who":"enemy"}, 0)
		_settle(g)
		g.fire_trigger(echo, "on_turn_end")
		_settle(g)
	_check(echo.atk_total() == 4, "Eco caps growth at permanent +3")
	for accept: bool in [false, true]:
		var cg := GameState.new("fogo", "agua", 217)
		cg.mulligan(0, [])
		cg.mulligan(1, [])
		cg.phase = "main"
		cg.step = "main1"
		cg.priority = cg.active
		var owner := cg.active
		for seat in 2:
			cg.players[seat].deck_format = DeckDB.COMMANDER_FORMAT
			cg.players[seat].hand.clear()
			cg.players[seat].deck.clear()
			_card_in(cg, "labareda", seat, "hand")
			for j in 3:
				_card_in(cg, "leone_daverio", seat, "deck")
		var a := Card.new(cg._uid(), ARCH, owner)
		cg._summon(owner, a, false, 0, {}, true, -1, true)
		_settle(cg)
		var chosen: Card = cg.players[owner].hand[0]
		cg.choose_search(owner, chosen.uid if accept else 0)
		_settle(cg)
		_check(cg.players[owner].hand.size() == 1 and cg.players[owner].hand[0].card_id == ("leone_daverio" if accept else "labareda"),
			"accept replaces the discard, decline preserves the hand")
		_check(a.atk_total() == (5 if accept else 4), "commander mills four; only accepting adds the sixth loss")
	quit(1 if failed else 0)
