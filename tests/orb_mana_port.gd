extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _new_game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	return g

func _run() -> void:
	var game := _new_game()
	_check(game.mana_orb_count(0) == 2 and game.mana_orb_count(1) == 0 and game.budget(0, false) == 2 and game.budget(1, false) == 0, "only the active player starts with two full orbs")
	_check_opening_orb_timing()
	_check(game.players[0].reservoir.is_empty() and game.players[1].reservoir.is_empty(), "mulligan creates no Reservoir cards")
	_check(game.players[0].hand.size() == 4 and game.players[1].hand.size() == 5 and game.players[1].hand.back().card_id == GameState.SECOND_PLAYER_CRYSTAL_ID, "only second player gets Crystal after mulligan")
	_check_crystal()
	_check(game.battery_pays({"speed": "instantaneo"}) and not game.battery_pays({"speed": "lento"}), "only fast actions qualify for Battery")
	game.gain_momentum(0, 3)
	game.pay_momentum(0, 3, true)
	_check(int(game.players[0].battery) == 0 and game.players[0].mana_sources == [false, true] and int(game.players[0].temporary_mana) == 3, "fast payment uses Battery, then regular orbs")
	game.pay_momentum(0, 2, false)
	_check(game.players[0].mana_sources == [false, false] and int(game.players[0].temporary_mana) == 2, "regular costs spend permanent before temporary")
	game.gain_empty_mana_orbs(0, 1)
	_check(game.mana_orb_count(0) == 3 and game.budget(0, false) == 2, "ramp grants an empty orb without usable mana")
	game._finish_turn()
	_check(int(game.players[0].temporary_mana) == 0 and game.budget(0, false) == 0, "temporary expires as the turn ends")
	_check(game.mana_orb_count(1) == 2 and game.budget(1, false) == 2, "second player's first turn starts at two")
	game._finish_turn()
	_check(game.mana_orb_count(0) == 4 and game.budget(0, false) == 4 and int(game.players[0].battery) == 2, "own refill and natural growth happen together")
	game.gain_empty_mana_orbs(0, 50)
	_check(game.mana_orb_count(0) == 10 and game.budget(0, false) == 4, "permanent limit is ten")
	var snapshot := StateView.snapshot(game, 1)
	var remote := RemoteState.new("fogo", "agua")
	remote.apply_snapshot(JSON.parse_string(JSON.stringify(snapshot)))
	_check(remote.players[0].mana_sources == game.players[0].mana_sources and remote.budget(0, true) == game.budget(0, true), "wire snapshot preserves exact orb and Battery state")
	var rejects := CardDB.errors().filter(func(e): return "eletroad" in e or "espirito_carregado" in e or "naira_raiz_do_trovao" in e or "raizes_profundas" in e)
	_check(rejects.is_empty(), "four target cards validate: " + str(rejects))
	_check_ramp_cards()
	_check_eletroad(false)
	_check_eletroad(true)
	_check_refill_cards()
	_check_battery_refill()
	quit(1 if failures else 0)

func _check_opening_orb_timing() -> void:
	var pairs := [
		["fogo", "agua"],
		["commander:prebuilt:mare_de_cerco", "commander:prebuilt:tempestade_de_brasa"],
		["grand_commander:prebuilt:rito_das_ossadas", "grand_commander:prebuilt:oficina_das_engrenagens"],
	]
	for decks in pairs:
		for first in range(2):
			var g := GameState.new(decks[0], decks[1], 44, first)
			var second := g.opponent(first)
			var format: String = g.players[first]["deck_format"]
			var note := "%s, first seat %d: " % [format, first]
			_check(g.mana_orb_count(first) == 0 and g.mana_orb_count(second) == 0, note + "mulligan has no permanent orbs")
			g.mulligan(0, [])
			g.mulligan(1, [])
			_check(g.mana_orb_count(first) == 2 and g.mana_orb_count(second) == 0, note + "first upkeep grants only the active player's opening orbs")
			var instant := Card.new(g._uid(), "descarga_de_ideias", second, "hand")
			g.players[second].hand.append(instant)
			_check(g.budget(second, true) == g.battery_cap(second) and not g.can_play(second, instant.uid, true), note + "no four-cost instant before own upkeep, base Battery retained")
			var wire := RemoteState.new()
			wire.apply_snapshot(StateView.snapshot(g, second))
			_check(wire.mana_orb_count(second) == 0 and wire.next_turn_mana_orb_count(second) == 2, note + "online state and next-turn forecast agree")
			g._finish_turn()
			_check(g.active == second and g.mana_orb_count(second) == 2 and g.budget(second, false) == 2, note + "second upkeep grants two full permanent orbs")
			g._finish_turn()
			_check(g.active == first and g.mana_orb_count(first) == 3 and g.mana_orb_count(second) == 2, note + "subsequent upkeep still adds just one")


func _check_crystal() -> void:
	var g := GameState.new("fogo", "agua", 43, 1)
	g.choose_opening_hand(0, true)
	_check(g.players[0].hand.size() == 4, "Crystal is not part of the mulligan")
	var events := g.choose_opening_hand(1, false)
	_check(g.players[0].hand.size() == 5 and g.players[1].hand.size() == 4 and g.players[1].deck.size() == 25, "initiative seat gets no Crystal or opening draw")
	_check(events.any(func(e): return e.type == "card_created" and e.player == 0 and e.card_id == GameState.SECOND_PLAYER_CRYSTAL_ID), "Crystal delivery is recorded once")
	var crystal: Card = g.players[0].hand.back()
	_check(crystal.card_id == GameState.SECOND_PLAYER_CRYSTAL_ID and g.choose_opening_hand(1, false).is_empty(), "repeat mulligan cannot create a second Crystal")
	g._finish_turn()
	for i in range(8):
		if g.can_play(0, crystal.uid):
			break
		g.pass_priority(g.priority)
	_check(g.players[0].deck.size() == 24, "second player still draws on their first turn")
	g.players[0].battery = 0
	_check(not g.play_card(0, crystal.uid).is_empty(), "Crystal can be cast normally")
	for i in range(8):
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	_check(int(g.players[0].temporary_mana) == 1 and g.budget(0, false) == 3 and g.mana_orb_count(0) == 2 and int(g.players[0].battery) == 0, "Crystal adds exactly one temporary orb and no Battery or permanent orbs")
	g._finish_turn()
	_check(int(g.players[0].temporary_mana) == 0, "Crystal mana expires at turn end")


func _check_ramp_cards() -> void:
	var g := _new_game()
	g._finish_turn() # Both players now have had their opening upkeep and are tied.
	var p := g.active
	var ally := Card.new(g._uid(), "espirito_carregado", p, "board")
	ally.enter_board(false)
	g.players[p].board.append(ally)
	g._begin_enter(p, ally, 0, false, false)
	_check(g.mana_orb_count(p) == 3 and g.budget(p, false) == 2, "Espírito ramps when tied")
	g._begin_enter(p, ally, 0, false, false)
	_check(g.mana_orb_count(p) == 3, "Espírito does not ramp when ahead")
	var naira := Card.new(g._uid(), "naira_raiz_do_trovao", p, "board")
	naira.enter_board(false)
	g.players[p].board.append(naira)
	var before: int = g.players[p].hand.size()
	g._begin_enter(p, naira, 0, false, false)
	_check(g.phase == "effect_choice", "Naira offers an empty orb while at or below her threshold")
	g.choose_effect_option(p, 0)
	_check(g.mana_orb_count(p) == 4 and g.players[p].hand.size() == before, "Naira's entry grants one empty orb without drawing")
	var roots: Effect = EffectRegistry.parse_list(CardDB.card("raizes_profundas").effects)[0]
	roots.apply(EffectContext.new(g, p), 0)
	_check(g.mana_orb_count(p) == 5 and g.budget(p, false) == 2 and CardDB.card("raizes_profundas").cost == 2, "Raízes adds one empty orb, at source cost 2")

func _check_eletroad(accept: bool) -> void:
	var g := _new_game()
	var p := g.active
	g.gain_empty_mana_orbs(p, 3)
	g.refill_mana_orbs(p, 3)
	var card := Card.new(g._uid(), "eletroad", p, "hand")
	g.players[p].hand.append(card)
	var ctx := EffectContext.new(g, p, "on_enter")
	ctx.self_uid = card.uid
	g.pay_momentum(p, 5, false)
	card.enter_board(false)
	g.players[p].hand.erase(card)
	g.players[p].board.append(card)
	g._begin_enter(p, card, 0, false, false)
	_check(g.phase == "effect_choice" and g.decider() == p, "Eletroad offers an explicit choice")
	g.choose_effect_option(p, 0 if accept else 1)
	_check(int(g.players[p].temporary_mana) == 0 and g.empty_mana_orbs(p) == (0 if accept else 5),
		"Eletroad %s refills only permanent orbs" % ("accepted" if accept else "declined"))
	_check(g.is_play_restricted(p, CardDB.card("labareda")) == accept and not g.is_play_restricted(p, CardDB.card("espirito_carregado")), "Eletroad restriction applies only after accepting")


func _check_refill_cards() -> void:
	for card_id: String in ["lady_vultrixana", "druida_das_falhas"]:
		var g := _new_game()
		var p := g.active
		g.pay_momentum(p, 2, false)
		g.gain_momentum(p, 3)
		var unit := Card.new(g._uid(), card_id, p, "board")
		unit.enter_board(false)
		g.players[p].board.append(unit)
		g._begin_enter(p, unit, 0, false, false)
		var expected := [true, false] if card_id == "lady_vultrixana" else [true, true]
		_check(g.players[p].mana_sources == expected and int(g.players[p].temporary_mana) == 3,
			"%s refills spent orbs without counting temporary mana" % card_id)

func _check_battery_refill() -> void:
	for cap: int in [2, 3]:
		var g := _new_game()
		var p := g.active
		g.players[p].leader_id = "mali_magarc"
		g.players[p].battery = 0
		if cap == 3:
			var agiota := Card.new(g._uid(), "agiota_das_nuvens", p, "board")
			agiota.enter_board(false)
			g.players[p].board.append(agiota)
		for i in range(2):
			g.players[p].graveyard.append(Card.new(g._uid(), "labareda", p, "graveyard"))
		_check(g.can_use_ability(p), "Mali can activate with two spells in graveyard")
		g.use_ability(p, 0, 0, g.players[p].graveyard.map(func(c: Card): return c.uid))
		for i in range(8):
			if g.stack.is_empty():
				break
			g.pass_priority(g.priority)
		_check(int(g.players[p].battery) == 1, "Mali restores only one orb with a Battery cap of %d" % cap)
		if cap == 3:
			g.players[p].battery = 0
			var gain: Effect = EffectRegistry.parse_list([{"action": "gain_battery", "amount": 1}])[0]
			gain.apply(EffectContext.new(g, p), 0)
			_check(int(g.players[p].battery) == 1, "ordinary Battery gain still adds exactly its amount")
