extends SceneTree
## Focused gameplay coverage for the Set 3 Genivaldo/Pousio pair.
const BARGE := "seu_genivaldo_da_balsa"
const SOWER := "semeadora_do_pousio"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 44)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	for p in 2:
		g.players[p]["hand"].clear()
		g.players[p]["deck"] = g.players[p]["deck"].filter(func(c: Card): return c.card_id != "rusco")
		g.players[p]["mana_sources"] = [true, true, true, true, true, true, true, true]
		g._sync_mana(p)
	return g

func _hand(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "hand")
	g.players[p]["hand"].append(c)
	return c

func _put(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	g.players[p]["board"].append(c)
	return c

func _resolve(g: GameState) -> void:
	for i in 20:
		if g.phase not in ["main", "combat"] or (g.stack.is_empty() and not g.summon_window):
			break
		g.pass_priority(g.decider())

func _end(g: GameState) -> void:
	g.step = "main2"
	var previous := g.turn
	g.end_turn(g.active)
	for i in 20:
		if g.turn != previous or g.phase not in ["main", "combat"]:
			break
		g.pass_priority(g.decider())

func _barge() -> void:
	for pick in ["ally", "decline", "token", "none"]:
		var g := _game()
		var foe := _put(g, 1, "lobo_do_ultimo_pedaco")
		var ally := _put(g, 0, "mudinha_do_dossel" if pick == "token" else "lobo_do_ultimo_pedaco") if pick != "none" else null
		var c := _hand(g, 0, BARGE)
		var start_cards: int = g.players[0]["deck"].size()
		_check(not g.play_card(0, c.uid).is_empty(), "Genivaldo plays from hand: " + pick)
		if pick != "none":
			_check(g.phase == "enter_target", "Genivaldo offers optional target")
			_check(g.choose_enter_target(0, c.uid).is_empty() and g.choose_enter_target(0, foe.uid).is_empty(),
				"Genivaldo cannot return himself or an enemy")
			g.choose_enter_target(0, 0 if pick == "decline" else ally.uid)
		_resolve(g)
		var bought: int = start_cards - g.players[0]["deck"].size()
		_check(bought == (1 if pick == "ally" else 0), "Genivaldo only draws after actual return: " + pick)
		if pick == "ally":
			_check(ally.zone == "hand" and g.players[0]["hand"].has(ally), "selected creature returns to your hand")
		elif pick == "token":
			_check(ally.zone == "" and not g.players[0]["hand"].has(ally), "token vanishes normally, without drawing")
		elif pick == "decline":
			_check(ally.zone == "board", "declining leaves ally in play")

func _sower() -> void:
	for mode in ["idle", "unit", "artifact", "spell", "sanctuary", "summon", "opponent", "reject", "last_turn"]:
		var g := _game()
		_put(g, 0, SOWER)
		var before: int = g.players[0]["deck"].size()
		match mode:
			"unit", "artifact", "spell":
				var id: String = {"unit":"lobo_do_ultimo_pedaco","artifact":"cristal_de_momentum","spell":"labareda"}[mode]
				var c := _hand(g, 0, id)
				var target := _put(g, 1, "leone_daverio").uid if mode == "spell" else 0
				_check(not g.play_card(0, c.uid, target).is_empty(), "Sower setup plays " + mode)
				_resolve(g)
			"sanctuary":
				_check(not g.cast_incarnation(0).is_empty(), "Sower setup casts from Sanctuary")
				_resolve(g)
			"summon":
				var c := Card.new(g._uid(), "lobo_do_ultimo_pedaco", 0)
				g._summon(0, c, false, 0, {}, false)
				_check(c.zone == "board", "effect summon really enters")
			"opponent":
				g.active = 1
				g.priority = 1
			"reject":
				var c := _hand(g, 0, "labareda")
				_check(g.play_card(0, c.uid).is_empty(), "illegal card play is rejected")
			"last_turn":
				var c := _hand(g, 0, "lobo_do_ultimo_pedaco")
				_check(not g.play_card(0, c.uid).is_empty(), "play happened in previous turn")
				_resolve(g)
				g.turn += 2  # model the later turn after the opponents pass
		_end(g)
		var expected := 2 if mode in ["idle", "summon", "reject", "last_turn"] else 0
		# After ending the opponent's turn, stop before the new own turn's draw.
		_check(before - g.players[0]["deck"].size() == expected, "Sower buys %d at end for %s" % [expected, mode])

func _run() -> void:
	var errors := CardDB.errors().filter(func(e: String): return BARGE in e or SOWER in e)
	_check(errors.is_empty(), "catalog validates both entries: " + str(errors))
	_barge()
	_sower()
	quit(0 if failures == 0 else 1)