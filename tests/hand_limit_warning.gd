extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	root.size = Vector2i(1600, 1034)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g._draw(0, GameState.HAND_LIMIT - g.players[0].hand.size())
	g.flush_events()
	main._render_now()
	check(main._hand_limit_warning == null, "exactly seven is not over the limit")
	g._draw(0, 2)
	main._play_events(g.flush_events())
	var warning: Control = main._hand_limit_warning
	check(is_instance_valid(warning) and not warning.visible and main._hand_limit_display_count == 7,
		"warning does not show before the two drawn cards reach the hand")
	await create_timer(0.68).timeout
	check(warning.visible and warning.excess_label.text == "1 carta" and warning.ratio_label.text == "8 / 7",
		"first arrival displays the singular forecast")
	await create_timer(0.7).timeout
	check(warning.excess_label.text == "2 cartas" and warning.ratio_label.text == "9 / 7", "second arrival updates the forecast")
	check(warning.mouse_filter == Control.MOUSE_FILTER_IGNORE and warning.get_global_rect().end.x < TableView.LANE_X
		and warning.get_global_rect().end.y <= root.get_visible_rect().end.y, "plate is in the margin and cannot intercept the fan")
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]) == OK, "captured real rendered table")
	g.players[0].hand.pop_back()
	g.players[0].hand.pop_back()
	main._render_now()
	check(main._hand_limit_warning == null, "the panel goes away after the hand returns to seven")
	g._draw(0, 2)
	g.flush_events()
	g.active = 1
	main._render_now()
	check(main._hand_limit_warning != null, "extra cards on the opponent turn still forecast the viewer's own turn")
	g.active = 0
	g._complete_end_step()
	check(g.phase == "discard", "cleanup rule still requires players to choose discards")
	main._render_now()
	check(main._hand_limit_warning == null, "normal discard instructions replace forecast during cleanup")
	main.queue_free()
	await process_frame
	quit(failures)
