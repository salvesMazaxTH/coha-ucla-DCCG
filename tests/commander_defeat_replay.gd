extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func _run() -> void:
	var spark_script = load("res://scripts/ui/commander_defeat_spark.gd")
	check(spark_script.counter_pulse(0.12) > 0.9 and spark_script.counter_pulse(0.36) > 0.9 and spark_script.counter_pulse(0.60) > 0.9, "counter has three distinct flash peaks")
	check(spark_script.counter_pulse(0.24) < 0.01 and spark_script.counter_pulse(0.48) < 0.01, "counter flashes have dark intervals")
	root.size = Vector2i(1280, 827)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.phase = "main"
	game.step = "main1"
	game.players[1]["deck_format"] = DeckDB.GRAND_COMMANDER_FORMAT
	game.players[1]["leader_hp"] = 20
	game.players[1]["commander_combat_damage"] = 17
	var attacker := Card.new(game._uid(), "aren_marevoth", 0, "board")
	attacker.enter_board(false)
	game.players[0]["board"].append(attacker)
	game.flush_events()
	main.render_table()
	await process_frame
	game.players[1]["leader_hp"] = 19
	game.players[1]["commander_combat_damage"] = 18
	game.phase = "over"
	game.winner = 0
	var events: Array = [
		{"type": "combat_damage", "player": 0},
		{"type": "damage", "uid": GameState.LEADER_UID[1], "src": attacker.uid, "amount": 1, "hp_after": 19, "combat_hit": true, "commander_damage_delta": 1},
		{"type": "game_over", "winner": 0, "commander_defeats": [false, true]},
	]
	main._play_events(events)
	var leader: LeaderView = main.views[GameState.LEADER_UID[1]]
	check(main._over_from == -1, "result is absent when replay begins")
	check(leader.commander_damage == 17 and not leader.top_destroyed, "counter and portrait show the state before the fatal hit")
	check(main.leader_ko_time > 0.7 and main._table_busy(), "commander spark and shatter are included in replay duration")
	await create_timer(0.2).timeout
	check(main._over_from == -1 and not leader.top_destroyed, "result and portrait shatter do not appear before the attack")
	await create_timer(maxf(0.05, float(main.leader_ko_time) - 0.1)).timeout
	check(leader.top_destroyed, "portrait shatters with positive leader HP")
	var remaining := maxf(0.0, float(main._animation_busy_until_ms - Time.get_ticks_msec()) / 1000.0)
	await create_timer(remaining + 0.4).timeout
	check(main._over_from >= 0, "result appears after the final animation")
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
