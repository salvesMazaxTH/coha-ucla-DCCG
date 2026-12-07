extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func enemy_flights(main) -> Array:
	return main.fx.get_children().filter(func(n): return n.has_meta(&"enemy_draw_flight"))

func _run() -> void:
	root.size = Vector2i(1280, 827)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.flush_events()
	main.render_table()
	await process_frame
	var initial: int = game.players[1].hand.size()
	var effect := DrawEffect.new()
	effect.setup({"action": "draw", "amount": 2})
	effect.apply(EffectContext.new(game, 1), 0)
	var draws := game.flush_events().filter(func(e): return e.type == "draw")
	check(draws.size() == 2 and not draws[0].routine, "effect gives the opponent two non-routine draws")
	# The same visible cue used by Sofi to lead into her reward. A draw must not be shown
	# by the final snapshot before the reveal, including when a later batch has arrived.
	game._draw(1, 1, true)
	var next := game.flush_events().filter(func(e): return e.type == "draw")
	var snapshot := StateView.snapshot(game, 0)
	var wire: Dictionary = JSON.parse_string(JSON.stringify(snapshot))
	var remote := RemoteState.new("fogo", "agua")
	remote.apply_snapshot(wire)
	check(remote.players[1].hand.back().card_id.is_empty(), "opponent cards remain masked on the wire")
	main.g = remote
	main.online = true
	main.vs_ai = false
	main._waiting_event_batches.append(next)
	var batch: Array = [{"type": "sofi_forecast_revealed", "player": 1, "option": 1, "hit": true}]
	batch.append_array(StateView.filter_events(draws, 0))
	main._play_events(batch)
	var a: CardView = main.enemy_hand_backs[draws[0].uid]
	var b: CardView = main.enemy_hand_backs[draws[1].uid]
	var later: CardView = main.enemy_hand_backs[next[0].uid]
	var flights := enemy_flights(main)
	check(flights.size() == 2, "one flight per draw coming from effect")
	check(not a.visible and not b.visible and not later.visible and main.enemy_hand_count.text == str(initial),
		"the fan and its count wait until a card reaches the hand")
	check(flights.all(func(c): return c.face_down and c.card_id.is_empty() and not c.visible),
		"flight starts hidden and never uses card face data")
	if not flights.is_empty():
		var origin: Vector2 = main._deck_top_pose(1).c
		check(main.fx_library.pose_of(flights[0]).c.distance_to(origin) < 1.0, "flight starts at opponent deck")
	await create_timer(0.80).timeout
	check(flights[0].visible and flights[0].face_down and not a.visible, "after reveal the card flies face down before landing")
	await create_timer(0.82).timeout
	check(a.visible and b.visible and not later.visible and main.enemy_hand_count.text == str(initial + 2),
		"both cards land; the queued turn draw stays out of the fan")
	check(enemy_flights(main).is_empty(), "flight nodes were freed")
	main._waiting_event_batches.clear()
	main._play_events(next)
	check(enemy_flights(main).size() == 1, "routine opponent draw gets the same flight")
	await create_timer(0.82).timeout
	check(main.enemy_hand_count.text == str(initial + 3) and enemy_flights(main).is_empty(), "routine flight settles and increments the count")

	main.online = false
	main.vs_ai = true
	main.g = game
	game.phase = "combat"
	game.active = 1
	game.priority = 0
	game.window = "blockers"
	main._render_hint()
	check(is_instance_valid(main.hint_pill) and main.hint_pill.modulate.a > 0.9, "block instruction starts visible")
	await create_timer(3.05).timeout
	check(main.hint_pill.modulate.a < 0.02, "block instruction is gone before 3.1 seconds")
	main._hint_nudge()
	await create_timer(0.26).timeout
	check(main.hint_pill.modulate.a > 0.9, "block instruction can still come back if needed")
	game.combat_system().block_assignments = {11: [21]}
	main._render_hint()
	check(main.hint_pill == null, "instruction no longer shows once a block is assigned")
	main.queue_free()
	await process_frame
	quit(failures)
