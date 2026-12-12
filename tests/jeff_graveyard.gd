extends SceneTree

const JEFF := "jeff"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _table() -> GameState:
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
	g.players[0]["incarnation"]["in_zone"] = false
	g.flush_events()
	return g

func _dies(g: GameState, id: String) -> Card:
	var c := Card.new(g._uid(), id, 0, "board")
	c.enter_board(false)
	g.players[0]["board"].append(c)
	c.damage = 100
	g.check_state()
	return c

func _run() -> void:
	var printed := CardDB.card(JEFF)
	_check(CardDB.errors().filter(func(e): return "jeff" in e).is_empty(), "Jeff catalog valid")
	var view := CardView.new()
	var badges := str(view._panel_lines(printed))
	view.free()
	_check("Condicional" in badges and not "Ao Morrer" in badges, "card face uses Condicional, not Ao Morrer")
	_check("Condicional: quando esta carta vai para o cemitério" in printed["text"] and not "Ao Morrer" in printed["text"], "overlay describes entering the graveyard")
	for zone: String in ["hand", "deck", "graveyard", "banished", "sanctuary"]:
		var g := _table()
		var c := Card.new(g._uid(), JEFF, 0, zone)
		if zone == "sanctuary":
			g.players[0]["incarnation"]["card_id"] = JEFF
			g.players[0]["incarnation"]["in_zone"] = true
		else:
			g.players[0][zone].append(c)
		_dies(g, "draco_asa_curta")
		var own: Dictionary = StateView.snapshot(g, 0)["players"][0]["lasting_growth"]
		var remote: Dictionary = StateView.snapshot(g, 1)["players"][0]["lasting_growth"]
		_check(own.get(JEFF, {}).get("atk") == 1 and remote.is_empty(), "private growth in " + zone)
		_check(g.stack.is_empty() and g._pending.is_empty() and not JSON.stringify(g.flush_events()).contains(JEFF), "no stack or log about Jeff in " + zone)
	for origin: String in ["hand", "deck"]:
		var g := _table()
		var c := Card.new(g._uid(), JEFF, 0, origin)
		g.players[0][origin].append(c)
		_dies(g, "draco_asa_curta")
		if origin == "hand":
			g._discard_whole_hand(0)
		else:
			var mill := EffectRegistry.parse({"action": "mill", "target": "none", "amount": 1})
			mill.apply(EffectContext.new(g, 0, ""), 0)
		_check(c.zone == "graveyard" and c.pending_self_revive_turn == 6 and not g._resolve_delayed_self_revives(), "not this turn after leaving " + origin)
		g.turn = 6
		_check(g._resolve_delayed_self_revives() and c.zone == "board" and c.atk == 3 and c.hp == 3 and not g.players[0]["graveyard"].has(c), "returns next end step with growth counted once, from " + origin)
	var g := _table()
	var incarnation := Card.new(g._uid(), JEFF, 0, "board")
	incarnation.enter_board(true)
	g.players[0]["incarnation"]["card_id"] = JEFF
	g.players[0]["board"].append(incarnation)
	incarnation.damage = 100
	g.check_state()
	_check(incarnation.zone == "graveyard" and not g.players[0]["incarnation"]["in_zone"] and incarnation.pending_self_revive_turn == 6, "incarnation still waits in graveyard")
	g.turn = 6
	_check(g._resolve_delayed_self_revives() and incarnation.zone == "board" and incarnation.incarnation, "returns as incarnation")
	# Leaving the graveyard cancels the old return.
	var banished_game := _table()
	var moved := Card.new(banished_game._uid(), JEFF, 0, "hand")
	banished_game.players[0]["hand"].append(moved)
	banished_game._discard_whole_hand(0)
	banished_game.players[0]["graveyard"].erase(moved)
	banished_game.players[0]["banished"].append(moved)
	banished_game._move(moved, "banished")
	banished_game.turn = 6
	_check(moved.pending_self_revive_turn == 0 and not banished_game._resolve_delayed_self_revives(), "cannot return after leaving the graveyard")
	quit(failures)
