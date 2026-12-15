extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func run_drain(g: GameState, amount: int, player := 0) -> void:
	g._run_effect_dicts(player, [{"action": "drain", "amount": amount}], "", 0, 0)

func _run() -> void:
	var schema_errors: Array[String] = []
	CardDB._validate_effects(func(msg): schema_errors.append(str(msg)), [{"action": "drain", "amount": 1}])
	check(schema_errors.is_empty(), "Drenar JSON needs only action and amount")
	CardDB._validate_effects(func(msg): schema_errors.append(str(msg)), [{"action": "drain", "amount": -2, "target": "own_leader"}])
	check(schema_errors.size() == 2, "Drenar rejects invalid amount and target")
	var g := GameState.new("fogo", "agua", 42)
	g.players[0]["leader_hp"] = 10
	g.players[1]["leader_hp"] = 12
	g.players[0]["deck_format"] = "commander"
	g.players[1]["damage_negated_left"] = 2
	g.players[1]["damage_negated_until"] = g.turn + 1
	g.flush_events()
	run_drain(g, 5)
	check(g.players[1]["leader_hp"] == 7 and g.players[0]["leader_hp"] == 15, "loss and proportional heal; not halved in Commander")
	check(g.players[1]["damage_negated_left"] == 2, "damage immunity is untouched")
	var emitted := g.flush_events()
	check(emitted.any(func(e): return e.get("reason") == "drain") and not emitted.any(func(e): return e.get("type") == "damage"), "loss event is not damage")
	g.players[0]["leader_heal_blocked_until"] = g.turn + 1
	run_drain(g, 2)
	check(g.players[1]["leader_hp"] == 5 and g.players[0]["leader_hp"] == 15, "Sem Cura stops only the gain")
	g.players[0]["leader_heal_blocked_until"] = -1
	g.players[1]["leader_hp"] = 2
	run_drain(g, 8)
	check(g.players[1]["leader_hp"] == 0 and g.players[0]["leader_hp"] == 17, "no heal for excess over remaining Vida")
	run_drain(g, 1)
	check(g.players[0]["leader_hp"] == 17, "no loss means no gain")
	g.check_leaders()
	check(g.phase == "over" and g.winner == 0, "zero Vida loses normally")
	var k := CardDB.keyword("drenar")
	check(k.get("name") == "Drenar" and k.get("category") == "action", "action glossary entry")
	check(CardView.keyword_ranges("Drena 1.") == [[0, 7]] and CardView.keyword_color_for_name("Drena") == CardView.ACTION_KEYWORD_COL, "Drena 1 uses action style")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.players[0]["leader_hp"] = 12
	game.players[1]["leader_hp"] = 14
	game.flush_events()
	main.render_table()
	await process_frame
	# Two replays in one batch, in opposite directions, with enough overlap to reveal
	# crossed anchors, overwritten HP changes and lingering drawing nodes.
	GraphicsQuality.use_phone_settings()
	run_drain(game, 3)
	run_drain(game, 2, 1)
	main._play_events(game.flush_events())
	main.ai_timer.stop()
	var transfers: Array = main.fx.get_children().filter(func(node): return node.get_script() == preload("res://scripts/ui/life_transfer_fx.gd"))
	var me := GameState.LEADER_UID[0]
	var them := GameState.LEADER_UID[1]
	check(transfers.size() == 2, "two drains schedule independent transfers")
	if transfers.size() == 2:
		check(transfers[0]._source == main.views[them] and transfers[0]._receiver == main.views[me], "first drain flows toward player 0")
		check(transfers[1]._source == main.views[me] and transfers[1]._receiver == main.views[them], "second drain flows toward player 1")
		check(transfers[0]._samples == 14 and transfers[0]._motes == 4, "phone quality uses a bounded geometry and mote count")
		var overlapped := false
		for i in 24:
			await create_timer(0.07).timeout
			if is_instance_valid(transfers[0]) and is_instance_valid(transfers[1]):
				overlapped = overlapped or (transfers[0].visible and transfers[1].visible)
		check(overlapped, "opposite transfers can briefly overlap")
		check(not is_instance_valid(transfers[0]) and not is_instance_valid(transfers[1]), "both transfers clean up")
	check(main.views[me].hp == 13 and main.views[them].hp == 13, "displayed Leader totals settle at the engine values")
	game.players[0]["leader_heal_blocked_until"] = game.turn + 1
	run_drain(game, 1)
	main._play_events(game.flush_events())
	await process_frame
	var extraction = main.fx.get_node_or_null("DrainExtraction")
	check(extraction != null and extraction._receiver == null and main.fx.get_node_or_null("DrainTransfer") == null, "blocked healing plays only the extraction")
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
