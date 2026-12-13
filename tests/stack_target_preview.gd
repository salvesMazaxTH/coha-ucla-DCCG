extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func arrows(main) -> Array:
	return main._stack_preview_layer.get_children().filter(func(node): return node is AimArrow)

func item(sid: int, id: String, aim: int, aim2 := 0, kind := "card") -> Dictionary:
	return {"sid": sid, "player": 1, "kind": kind, "uid": 0, "card_id": id, "target": aim, "target2": aim2, "speed": "rapido"}

func _run() -> void:
	root.size = Vector2i(1024, 768)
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
	game.active = 1
	game.priority = 0
	game.summon_window = false
	var a := Card.new(game._uid(), "lobo_de_tapete", 0, "board")
	var b := Card.new(game._uid(), "dona_marta_a_morte", 0, "board")
	a.enter_board(false)
	b.enter_board(false)
	game.players[0]["board"].append_array([a, b])
	var ice := game._uid()
	var trigger := game._uid()
	var top := game._uid()
	game.stack.assign([item(ice, "estilhaco_gelido", a.uid), item(trigger, "weyne", 0, 0, "trigger"), item(top, "estilhaco_gelido", b.uid)])
	main._render_now()
	main.ai_timer.stop()
	ck(arrows(main).size() == 1 and arrows(main)[0].from == main._stack_preview_anchors[top] and arrows(main)[0].to == main._stack_preview_target(b.uid), "front item is still shown by default")
	var preview: Button = main._stack_preview_buttons[ice]
	preview.pressed.emit()
	ck(arrows(main).size() == 1 and arrows(main)[0].from == main._stack_preview_anchors[ice] and arrows(main)[0].to == main._stack_preview_target(a.uid), "non-front Estilhaco traces to its declared target before it resolves")
	ck(game.stack.size() == 3 and game.priority == 0 and preview.button_pressed, "preview does not pass priority or play a response")
	if not CardView.touch_ui():
		main._hover_stack_item(top, true)
		ck(arrows(main).size() == 1 and arrows(main)[0].to == main._stack_preview_target(b.uid), "desktop hover can temporarily inspect another item")
		main._hover_stack_item(trigger, true)
		ck(arrows(main).is_empty(), "unannounced or automatic targets are not guessed")
		main._hover_stack_item(trigger, false)
		ck(arrows(main).size() == 1 and arrows(main)[0].to == main._stack_preview_target(a.uid), "leaving hover restores the pinned item")
	preview.pressed.emit()
	game.stack[0]["target2"] = b.uid
	main._render_now()
	main._stack_preview_buttons[ice].pressed.emit()
	ck(arrows(main).size() == 2 and main._stack_preview_layer.get_child_count() == 4, "both targets get a trace and ordered badges")
	game.stack[0]["target2"] = a.uid
	main._render_now()
	ck(arrows(main).size() == 1 and main._stack_preview_layer.get_child_count() == 2, "a double pick on one target has one trace")
	game.stack.append(item(game._uid(), "oferenda_ao_vazio", ice))
	main._render_now()
	main._stack_preview_buttons[game.stack.back().sid].pressed.emit()
	ck(arrows(main).size() == 1 and arrows(main)[0].to == main._stack_preview_centers[ice], "counterspell traces to the chosen stack item")
	while game.stack.size() <= main.STACK_MAX:
		game.stack.append(item(game._uid(), "estilhaco_gelido", b.uid))
	main._render_now()
	var older: Array = main.layer.get_children().filter(func(node): return node is Button and node.text.begins_with("+") and node.text.ends_with(" antigas"))
	ck(not older.is_empty() and not main._stack_preview_items.has(ice), "deep stack has a control for older entries")
	if not older.is_empty():
		older.back().pressed.emit()
		await process_frame
		ck(main._stack_preview_buttons.has(ice), "you can browse to a buried targeted item")
	game.stack.clear()
	main._render_now()
	ck(main._stack_preview_layer == null and main._stack_pinned_sid == 0, "clearing the pile forgets old previews")
	main.queue_free()
	await process_frame
	quit(failures)
