extends SceneTree

var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1

func _run() -> void:
	GraphicsQuality.use_phone_settings()
	root.size = Vector2i(1280, 827)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.players[0].leader_id = "mali_magarc"
	game.players[1].leader_id = "mali_magarc"
	var sofi := Card.new(game._uid(), "sofi_awikgnos", 0, "board")
	sofi.enter_board(false)
	game.players[0].board.append(sofi)
	game._start_turn(1, false)
	game.choose_effect_option(0, 2)
	game.flush_events()
	main.render_table()
	await process_frame
	_check(main.fx.get_node_or_null("SofiForecastReveal") == null, "no VFX while the forecast is sealed")
	# Same reveal and draw events that production sends at end of the opponent's turn.
	game._complete_end_step()
	var events := game.flush_events()
	var draws := events.filter(func(e): return e.type == "draw" and e.player == 0 and not e.get("routine", false))
	_check(draws.size() == 2, "engine awarded two non-routine cards")
	main._play_events(events)
	main.ai_timer.stop()
	await create_timer(0.33).timeout
	var panel := main.fx.get_node_or_null("SofiForecastReveal") as Control
	_check(panel != null and panel.visible and panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "result visible before hand flights, no interception")
	if draws.size() == 2:
		_check(not main.views[draws[0].uid].visible and not main.views[draws[1].uid].visible, "both reward cards still hidden during the reveal")
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]) == OK, "reduced profile frame captured")
	await create_timer(0.58).timeout
	if draws.size() == 2:
		_check(main.views[draws[0].uid].visible and main.views[draws[1].uid].visible, "both reward cards start their normal flight afterwards")
	await create_timer(0.88).timeout
	_check(main.fx.get_node_or_null("SofiForecastReveal") == null, "transient VFX is freed after replay")
	main.pending_pass = true
	main.table_animator.animate([{"type":"sofi_forecast_revealed","hit":false,"option":1}], {})
	_check(main.fx.get_node_or_null("SofiForecastReveal") == null, "hotseat has no banner behind handoff veil")
	main.pending_pass = false
	main.table_animator.show_handoff_forecasts()
	await create_timer(0.21).timeout
	var miss := main.fx.get_node_or_null("SofiForecastReveal") as Control
	_check(miss != null and miss.visible, "public result returns after the hotseat handoff")
	main.table_animator.show_forecast_reveal({"type":"sofi_forecast_revealed","hit":true,"option":2}, 0.08)
	await create_timer(0.24).timeout
	var visible_plates: Array = main.fx.get_children().filter(func(n): return n.has_meta(&"sofi_result_plate") and n.visible)
	_check(visible_plates.size() == 1 and not is_instance_valid(miss), "two nearby results never stack live plates")
	main.table_animator.show_forecast_reveal({"type":"sofi_forecast_revealed","hit":false,"option":0})
	await create_timer(1.56).timeout
	visible_plates = main.fx.get_children().filter(func(n): return n.has_meta(&"sofi_result_plate") and n.visible)
	_check(visible_plates.size() == 1, "a missed forecast stays visible after the hit banner would expire")
	await create_timer(0.50).timeout
	_check(main.fx.get_children().filter(func(n): return n.has_meta(&"sofi_result_plate")).is_empty(), "longer miss banner still cleans itself up")
	main.queue_free()
	await process_frame
	quit(1 if failed else 0)
