extends SceneTree
## Exercises the actual arena controller and its awaited online actions/replay.
const Main := preload("res://scripts/game/main.gd")
var arenas: Array = []
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1

func _wait_for(condition: Callable, label: String, timeout_ms: int = 30000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			_check(true, label)
			return true
		await process_frame
	_check(false, label)
	return false

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var port := int(args[0]) if not args.is_empty() else 18073
	for seat in range(2):
		var arena := Main.new()
		arena.size = Vector2(1600, 1034)
		root.add_child(arena)
		arena.online_client.config_path = "user://arena_test_%d.cfg" % seat
		arena.online_client.save_address("ws://127.0.0.1:%d" % port)
		arena.selected_deck_id = "raizes_do_trovao"
		arenas.append(arena)
	arenas[0]._online_create()
	if not await _wait_for(func(): return not arenas[0].online_client.room_code.is_empty(), "arena creates room"):
		quit(1)
		return
	arenas[1]._online_join(arenas[0].online_client.room_code)
	if not await _wait_for(func(): return arenas[0].online_in_match and arenas[1].online_in_match and not arenas[0].online_draining and not arenas[1].online_draining, "both arena clients finish initial draw"):
		quit(1)
		return
	for seat in range(2):
		_check(not arenas[seat].opening_hand_pending, "online starts without legacy mulligan")
		_check(arenas[seat].target_hand_views.size() == 3, "arena renders own hand")
	for turn in range(2):
		for seat in range(2):
			var arena: Control = arenas[seat]
			for card in arena.game_engine.state.players[0].hand:
				var definition: Dictionary = arena.card_catalog[String(card.card_id)]
				if definition.type == "creature" and int(definition.cost) <= int(arena.game_engine.state.players[0].mana):
					var result: Dictionary = await arena._game_action("queue_action", [{"card_uid": int(card.uid), "location": 0, "slot": turn, "targets": [], "defer_target": true}])
					_check(bool(result.ok), "arena queues authoritative creature")
					arena._render_game()
					break
		await arenas[0]._on_confirm_turn(true)
		_check(arenas[0].turn_resolving and arenas[0].confirm_button.disabled, "first arena locks while waiting")
		await arenas[1]._on_confirm_turn(true)
		var expected_revision := turn + 1
		if not await _wait_for(func(): return int(arenas[0].online_client.last_revision) >= expected_revision and int(arenas[1].online_client.last_revision) >= expected_revision and not arenas[0].turn_resolving and not arenas[1].turn_resolving, "both arenas complete sequential replay", 60000):
			quit(1)
			return
		for arena in arenas:
			_check(not arena.confirm_button.disabled, "confirm unlocks after online replay")
			_check(int(arena.game_engine.state.turn) == turn + 2, "arena displays next turn")
	for arena in arenas:
		arena.online_client.close()
		arena.queue_free()
	await process_frame
	print("ONLINE ARENA: %d failures" % failures)
	quit(1 if failures else 0)
