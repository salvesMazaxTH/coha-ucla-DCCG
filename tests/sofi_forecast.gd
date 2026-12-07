extends SceneTree

const SOFI := "sofi_awikgnos"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()
	for player in g.players:
		player.leader_id = "mali_magarc"
	return g

func _unit(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	g.players[p].board.append(c)
	return c

func _begin(g: GameState, choice: int) -> void:
	g._start_turn(1, false)
	g.choose_effect_option(0, choice)

func _reveal(g: GameState) -> Dictionary:
	g._complete_end_step()
	var result: Dictionary = {}
	var reward_draws := 0
	for e in g.flush_events():
		if e.type == "sofi_forecast_revealed":
			result = e
		if e.type == "draw" and e.player == 0 and not e.get("routine", false):
			reward_draws += 1
	result["reward_draws"] = reward_draws
	return result

func _run() -> void:
	var cd := CardDB.card(SOFI)
	_check(CardDB.errors().is_empty(), "catalog errors: " + str(CardDB.errors()))
	_check(cd.get("cost") == 5 and cd.get("atk") == 3 and cd.get("hp") == 5 and cd.get("rarity") == "champion" and cd.get("set") == 2, "Sofi is a 5 mana 3/5 champion in Nuliterra")
	var g := _game()
	var sofi := _unit(g, SOFI, 0)
	var own: Card = g.players[0].deck.back()
	var foe: Card = g.players[1].deck.back()
	g.fire_trigger(sofi, "on_enter")
	g.check_state()
	for i in 6:
		if g.phase == "search" or g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	var owner_vision: Dictionary = StateView.snapshot(g, 0).pending_search
	var other_vision: Dictionary = StateView.snapshot(g, 1).pending_search
	var cards: Array = owner_vision.get("cards", [])
	_check(g.phase == "search" and g.decider() == 0 and owner_vision.get("sofi_vision", false), "resolved Ao Entrar opens private vision")
	_check(cards.size() == 2 + g.players[1].hand.size() and cards[0].uid == own.uid and cards[1].uid == foe.uid, "vision reads both exact tops and the opponent hand")
	_check(other_vision.get("cards", []) == [], "non-owner snapshot has no vision payload")
	_check(g.choose_search(1, 0).is_empty() and g.choose_search(0, own.uid).is_empty(), "wrong seat or attempting to pick an actual card does not resolve vision")
	g.choose_search(0, 0)
	_check(g.phase != "search" and g.players[0].deck.back() == own and g.players[1].deck.back() == foe, "closing vision did not move or draw any card")

	g._start_turn(1, false)
	_check(g.phase == "effect_choice" and g.decider() == 0 and g.pending_effect_choice.get("sofi_forecast"), "controller commits forecast in the opponent opening")
	_check(g.choose_effect_option(1, 0).is_empty() and g.choose_effect_option(0, -1).is_empty(), "wrong seat and invalid votes are rejected")
	var secret_events := g.choose_effect_option(0, 0)
	_check(g.phase != "effect_choice" and not JSON.stringify(StateView.snapshot(g, 1)).contains("_forecasts") and not JSON.stringify(secret_events).contains('"option":'), "vote does not travel in snapshots or pre-reveal events")
	g.deal_damage(GameState.LEADER_UID[1], 1, null)
	sofi.damage = 99
	g.check_state()
	var reveal := _reveal(g)
	_check(reveal.get("hit") == false and reveal.get("outcome") == 2 and reveal.get("reward_draws") == 0, "first outcome matters; later death does not win or draw")

	g = _game()
	sofi = _unit(g, SOFI, 0)
	_begin(g, 0)
	g.banish_unit(sofi)
	var casualty := _unit(g, "serene", 1)
	casualty.damage = 99
	g.check_state()
	reveal = _reveal(g)
	_check(reveal.get("hit") == true and reveal.get("outcome") == 1 and reveal.get("reward_draws") == 2, "sealed correct vote resolves after Sofi leaves and draws exactly two")
	g._start_turn(1, false)
	_check(g.phase != "effect_choice", "no new prediction after she leaves")

	for choice in [0, 1]:
		g = _game()
		_unit(g, SOFI, 0)
		_begin(g, choice)
		g.begin_forecast_batch()
		casualty = _unit(g, "serene", 1)
		casualty.damage = 99
		g.deal_damage(GameState.LEADER_UID[0], 1, null)
		g.check_state()
		g.end_forecast_batch()
		reveal = _reveal(g)
		_check(reveal.get("hit") == true and reveal.get("outcome") == 3, "simultaneous first events reward prediction " + str(choice))

	g = _game()
	sofi = _unit(g, SOFI, 0)
	_begin(g, 2)
	g.banish_unit(_unit(g, "serene", 1))
	g.return_to_hand(_unit(g, "serene", 1))
	reveal = _reveal(g)
	_check(reveal.get("hit") == true and reveal.get("outcome") == 0, "banish and bounce are not death; neither wins")
	g._start_turn(1, false)
	_check(g.pending_effect_choice.get("sofi_forecast"), "a living Sofi forecasts again")
	var bot_events := SimpleAI.step(g, 0)
	_check(g.phase != "effect_choice" and not bot_events.is_empty(), "AI commits a legal forecast")
	quit(0 if failures == 0 else 1)
