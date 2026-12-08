extends SceneTree

var failures := 0

func _initialize() -> void:
	_test.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _unit(game: GameState, p: int, mastery: bool) -> Card:
	var c := Card.new(game._uid(), "druida_das_falhas", p, "board")
	c.enter_board(false)
	if mastery:
		c.keywords.append("maestria")
	game.players[p]["board"].append(c)
	return c

func _give(game: GameState, p: int, id: String) -> Card:
	var c := Card.new(game._uid(), id, p, "hand")
	game.players[p]["hand"].append(c)
	return c

func _test() -> void:
	var game := GameState.new("fogo", "agua", 42)
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.phase = "main"
	game.step = "main1"
	game.priority = game.active
	game.auto_pass[0] = false
	game.auto_pass[1] = false
	var p := game.active
	var q := game.opponent(p)
	var holder := _unit(game, p, true)
	var allied := _unit(game, p, true)
	var plain := _unit(game, p, false)
	var enemy := _unit(game, q, true)
	var hand := _give(game, p, "druida_das_falhas")
	hand.keywords.append("maestria")
	var base := game.atk_of(holder)
	var base_hp := holder.hp_total()

	var first := _give(game, p, "carga_acumulada")
	game.play_card(p, first.uid)
	_check(holder.temp_atk == 0 and holder.temp_hp == 0, "Maestria does not fire when its spell is cast")
	game.pass_priority(p)
	var events := game.pass_priority(q)
	_check(holder.temp_atk == 1 and allied.temp_atk == 1 and game.atk_of(holder) == base + 1
		and holder.temp_hp == 1 and allied.temp_hp == 1 and holder.hp_total() == base_hp + 1,
		"one successfully resolved own spell grants each allied Maestria unit +1/+1")
	_check(plain.temp_atk == 0 and hand.temp_atk == 0 and enemy.temp_atk == 0
		and plain.temp_hp == 0 and hand.temp_hp == 0 and enemy.temp_hp == 0,
		"no bonus for ordinary units, cards in hand or enemy Maestria units")
	_check(events.any(func(e): return e.get("type") == "buff" and e.get("uid") == holder.uid and e.get("keyword") == "maestria" and e.get("atk") == 1 and e.get("hp") == 1)
		and not events.any(func(e): return e.get("type") in ["trigger", "stack_push"]),
		"the buff identifies Maestria without emitting a separate trigger or stack item")
	_check(holder.stat_sources.any(func(s): return s.get("source") == holder.card_id and s.get("until") == "end_turn" and s.get("atk") == 1 and s.get("hp") == 1),
		"the +1/+1 bonus records a source and end-of-turn expiry")

	var removed := _give(game, p, "carga_acumulada")
	game.play_card(p, removed.uid)
	game.pass_priority(p)
	game.stack_system().counter(q, int(game.stack[-1]["sid"]))
	_check(holder.temp_atk == 1 and holder.temp_hp == 1, "countered spell gives no Maestria")
	game.priority = p
	game.stack_passed = false

	var fizzles := _give(game, p, "labareda")
	game.play_card(p, fizzles.uid, enemy.uid)
	game.players[q]["board"].erase(enemy)
	game.pass_priority(p)
	events = game.pass_priority(q)
	_check(holder.temp_atk == 1 and holder.temp_hp == 1 and events.any(func(e): return e.get("type") == "fizzle"),
		"a spell that fizzles gives no Maestria")

	var next := _give(game, p, "carga_acumulada")
	allied.silence()
	game.play_card(p, next.uid)
	game.pass_priority(p)
	game.pass_priority(q)
	_check(holder.temp_atk == 2 and holder.temp_hp == 2 and allied.temp_atk == 0 and allied.temp_hp == 0, "Maestria can stack; a silenced unit gains no bonus")
	game._finish_turn()
	_check(holder.temp_atk == 0 and holder.temp_hp == 0 and holder.hp_total() == base_hp and holder.stat_sources.all(func(s): return s.get("until") != "end_turn"),
		"both Maestria bonuses expire together at the end of the turn")
	quit(1 if failures else 0)
