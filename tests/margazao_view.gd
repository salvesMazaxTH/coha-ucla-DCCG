extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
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
	var n: int = g.players[0].hand.size()
	var texture := CardView.raw_art_texture(String(CardDB.card("margazao").art))
	var art_ok := texture != null and texture.get_size() == Vector2(1120, 1400)
	var plundered: Card = g.plunder(0, 1)[0]
	var ev := g.flush_events()
	for e in ev:
		main.chronicle_log.log_event(e)
	main._play_events(ev)
	var v: CardView = main.views.get(plundered.uid)
	var from: Vector2 = main._deck_top_pose(1).c
	var flight_ok: bool = v != null and main.fx_library.pose_of(v).c.distance_to(from) < 1.0 and not v.visible
	var label_ok := false
	if v != null:
		for child in v.get_children():
			if child.has_meta(main.TABLE_DECORATION):
				label_ok = child.get_child(0).text == "PILHADA"
	var hand_ok: bool = main._hand_limit_warning == null and g.players[0].hand.size() == n
	await create_timer(0.8).timeout
	var settles := v != null and v.visible and not v.face_down
	print("Margazao UI: art=", art_ok, ", origin=", flight_ok, ", badge=", label_ok, ", hand=", hand_ok, ", settles=", settles)
	main.queue_free()
	await process_frame
	quit(0 if art_ok and flight_ok and label_ok and hand_ok and settles else 1)
