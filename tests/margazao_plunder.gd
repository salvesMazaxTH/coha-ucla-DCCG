extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func game() -> GameState:
	var g := GameState.new("fogo", "agua", 31)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.players[0]["mana_sources"] = []
	g.players[0]["temporary_mana"] = 0
	g.players[0]["battery"] = 0
	g.players[1]["deck"].clear()
	g.stack.clear()
	g.flush_events()
	return g


func add_top(g: GameState, id: String, owner: int) -> Card:
	var card := Card.new(g._uid(), id, owner, "deck")
	g.players[owner]["deck"].append(card)
	return card


func resolve(g: GameState) -> Array:
	var events: Array = []
	for i in 12:
		if g.stack.is_empty():
			break
		events.append_array(g.pass_priority(g.priority))
	return events


func _run() -> void:
	var data := CardDB.card("margazao")
	check(data.get("rarity") == "mythic" and int(data["cost"]) == 5 and data["atk"] == 4 and data["hp"] == 4,
		"Margazao loads as a 5-cost 4/4 Mythic")
	check(data["tribe"] == ["dragao", "pirata"] and data["keywords"].has("voo") and not data.has("tribute"),
		"Dragon Pirate with Flying, without Tribute")
	var g := game()
	var drake := add_top(g, "drake", 1)
	var another := add_top(g, "drake", 1)
	var enemy := GameState.LEADER_UID[1]
	var margazao := Card.new(g._uid(), "margazao", 0, "board")
	margazao.enter_board(false)
	g.players[0]["board"].append(margazao)
	g.deal_combat_damage(enemy, 4, margazao)
	g.check_state()
	var first_events := resolve(g)
	g.deal_combat_damage(enemy, 4, margazao)
	g.check_state()
	resolve(g)
	check(g.players[1]["deck"] == [drake] and g.prepared_cards(0) == [another],
		"combat damage plunders only one top card per turn")
	check(first_events.any(func(e): return e.type == "plunder" and e.cards == ["drake"]),
		"plunder event tells both sides which card was turned face up")
	var snapshot := StateView.snapshot(g, 1)
	var remote := RemoteState.new("fogo", "agua")
	remote.apply_snapshot(JSON.parse_string(JSON.stringify(snapshot)))
	var shown: Card = remote.prepared_cards(0).front()
	check(shown.card_id == "drake" and shown.plunder_home == 1 and remote.is_plunder_ready(0, shown),
		"Face-up offer and ownership survive the network round trip")
	var budget := g.cost_of(0, CardDB.card("drake"), another)
	check(budget > 0 and not g.can_play(0, another.uid), "plundered cards require their real mana cost")
	g.players[0]["mana_sources"] = [true,true,true,true,true,true,true]
	g._sync_mana(0)
	check(g.can_play(0, another.uid) and not g.can_play(1, another.uid), "only the plunderer can cast the offer")
	var play_events := g.play_card(0, another.uid)
	resolve(g)
	check(play_events.any(func(e): return e.type == "play" and e.get("plundered", false) and not e.get("prepared", false) and e.cost == budget),
		"play reports full cost and distinguishes Pilhagem from Preparar")
	check(g.players[0]["board"].has(another) and another.rightful_owner() == 1, "resolved creature stays with controller but keeps real owner")
	g.return_to_hand(another)
	check(g.players[1]["hand"].has(another) and another.owner == 1, "a bounced plundered unit returns to its real owner's hand")

	var multi := game()
	var leftover := add_top(multi, "drake", 1)
	var pick := add_top(multi, "drake", 1)
	multi.plunder(0, 2)
	multi.players[0]["mana_sources"] = [true,true,true,true,true,true,true]
	multi._sync_mana(0)
	multi.play_card(0, pick.uid)
	check(multi.players[1]["banished"].has(leftover) and not multi.is_plunder_ready(0, leftover),
		"casting one card closes the other offers in that group")
	var timed := game()
	var expired := add_top(timed, "drake", 1)
	timed.plunder(0, 1)
	timed._start_turn(1, false)
	timed._start_turn(0, false)
	check(timed.is_plunder_ready(0, expired), "offer still works through the plunderer's next turn")
	timed._start_turn(1, false)
	check(expired.owner == 1 and timed.players[1]["banished"].has(expired) and timed.prepared_cards(0).is_empty(),
		"unused offer expires without returning the card to the deck")
	var life_before: int = timed.players[1]["leader_hp"]
	check(timed.plunder(0, 2).is_empty() and timed.players[1]["leader_hp"] == life_before,
		"plundering an empty deck does not cause fatigue")
	var spell_game := game()
	var spell := add_top(spell_game, "fagulhame", 1)
	spell_game.active = 1
	spell_game.priority = 0
	spell_game.phase = "combat"
	spell_game.window = "pre_combat"
	spell_game.plunder(0, 1)
	check(spell.plunder_until == spell_game.turn + 1, "plundering on the enemy turn lasts through your next turn")
	spell_game.players[0]["mana_sources"] = [true, true, true]
	spell_game._sync_mana(0)
	check(spell_game.can_play(0, spell.uid), "a plundered quick spell can be used in its ordinary response window")
	spell_game.play_card(0, spell.uid)
	resolve(spell_game)
	check(spell_game.players[1]["graveyard"].has(spell) and spell.owner == 1,
		"a resolved plundered spell reaches its real owner's graveyard")
	quit(failures)
