extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, name: String) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failures += 1

func _game() -> GameState:
	var game := GameState.new("naira_big_ramp", "fogo", 42)
	game.auto_pass = [false, false]
	game.mulligan(0, [])
	game.mulligan(1, [])
	return game

func _flush(game: GameState) -> void:
	for i in range(25):
		if game.stack.is_empty():
			break
		game.pass_priority(game.priority)

func _run() -> void:
	_check(CardDB.errors().filter(func(e): return "naira" in e).is_empty(), "Naira validates")
	var art := String(CardDB.leader("naira").art)
	var portrait := CardView.texture(art)
	var thumb := CardView.thumbnail(art)
	_check(art == "natureza/naira_lider.webp" and portrait != null and absf(float(portrait.get_width()) / portrait.get_height() - 1122.0 / 1402.0) < 0.002
		and thumb != null and thumb.get_size() == Vector2(384, 480), "Dedicated leader art and mobile thumbnail")
	var deck := DeckDB.get_deck("naira_big_ramp")
	_check(DeckDB.validate("naira_big_ramp").is_empty() and DeckDB.card_count("naira_big_ramp") == 29
		and DeckDB.resolved_incarnation_id(deck.leader) == "naira_raiz_do_trovao", "29 draw cards and the original Incarnation")
	var g := _game()
	_flush(g)
	_check(g.players[0].leader_id == "naira" and g.mana_orb_count(0) == 2 and not g.can_use_ability(0), "Starts at two and has no activation button")
	var milestones := [3, 4, 6, 7, 9, 10, 10]
	for n in milestones:
		var hand: int = g.players[0].hand.size()
		g._start_turn(0, false)
		_flush(g)
		_check(g.mana_orb_count(0) == n, "Maintenance yields " + str(n) + " orbs")
		_check(g.players[0].hand.size() == hand + (1 if n == 10 and int(g.players[0]["own_turns_started"]) == 7 else 0), "Only the first time at ten draws")
	g = _game()
	_flush(g)
	g.gain_empty_mana_orbs(0, 1)
	g._start_turn(0, false)
	_flush(g)
	_check(g.mana_orb_count(0) == 4 and g.empty_mana_orbs(0) == 0, "An early card orb does not add an extra passive orb at four")
	g = _game()
	_flush(g)
	g.gain_empty_mana_orbs(0, 6)
	g._start_turn(0, false)
	_flush(g)
	_check(g.mana_orb_count(0) == 9 and g.empty_mana_orbs(0) == 0, "Nine is no longer a passive orb threshold")
	g = _game()
	_flush(g)
	var hand_before: int = g.players[0].hand.size()
	g.gain_momentum(0, 10)
	_check(not g.players[0].get("orb_milestone_reached", false), "Temporary mana does not count")
	g.gain_empty_mana_orbs(0, 8)
	g.check_state()
	_flush(g)
	_check(g.mana_orb_count(0) == 10 and g.players[0].hand.size() == hand_before + 1, "Ramp from any source draws once")
	g.gain_empty_mana_orbs(0, 1)
	g.check_state()
	_flush(g)
	_check(g.players[0].hand.size() == hand_before + 1, "Attempts at the cap do not draw again")
	g = _game()
	_flush(g)
	g.gain_empty_mana_orbs(0, 7)
	g._start_turn(0, false)
	_flush(g)
	_check(g.mana_orb_count(0) == 10 and g.players[0].hand.size() == 5, "Natural growth to ten also draws")
	quit(1 if failures else 0)
