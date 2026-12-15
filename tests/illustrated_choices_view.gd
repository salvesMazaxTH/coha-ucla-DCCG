extends SceneTree

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		fails += 1

func _unit(g: GameState, id: String, p: int) -> Card:
	var card := Card.new(g._uid(), id, p, "board")
	card.enter_board(false)
	g.players[p].board.append(card)
	return card

func _capture(file_name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(args[0].path_join(file_name)) == OK, "capture " + file_name)

func _reset_board(main) -> GameState:
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.players[0].leader_id = "mali_magarc"
	g.players[1].leader_id = "mali_magarc"
	g.auto_pass = [false, false]
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.stack.clear()
	g.summon_window = false
	main.viewer = 0
	main.pending_pass = false
	main.option_prompt = {}
	return g

func _run() -> void:
	GraphicsQuality.use_phone_settings()
	root.size = Vector2i(1280, 827)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var g := _reset_board(main)
	_unit(g, "sofi_awikgnos", 0)
	g._start_turn(1, false)
	main.render_table()
	await process_frame
	await process_frame
	var panel: Node = main.layer.find_child("IllustratedChoicePrompt", true, false)
	_check(panel != null and panel.find_child("ChoiceTile2", true, false) is Button, "Sofi uses three illustrated paths")
	_check(main.layer.find_child("OptionalEffectPrompt", true, false) == null, "Sofi does not use binary confirmation")
	await _capture("sofi.png")
	if panel != null:
		(panel.find_child("ChoiceTile2", true, false) as Button).pressed.emit()
		_check(g._forecasts.size() == 1 and g._forecasts[0].option == 2, "Sofi tile preserves the sealed choice index")

	g = _reset_board(main)
	var eel := _unit(g, "eletroad", 0)
	g.players[0].mana_sources = [true, false, false, false, false]
	g.players[1].mana_sources = [true, true]
	g._sync_mana(0)
	g._sync_mana(1)
	g.fire_trigger(eel, "on_enter")
	g.check_state()
	for i in 10:
		if g.phase == "effect_choice" or g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	main.render_table()
	await process_frame
	await process_frame
	panel = main.layer.find_child("OptionalEffectPrompt", true, false)
	_check(panel != null and panel.find_child("ActivateEffect", true, false) is Button and panel.find_child("SkipEffect", true, false) is Button, "Eletroad uses the Voltexz permission panel")
	await _capture("eletroad.png")
	if panel != null:
		var peek := panel.find_child("ViewTable", true, false) as Button
		_check(peek != null, "optional panel has the same View Table control as search")
		if peek != null:
			var saved := g.pending_effect_choice.duplicate(true)
			peek.pressed.emit()
			await process_frame
			await process_frame
			_check(g.phase == "effect_choice" and g.pending_effect_choice == saved, "viewing the table leaves the effect pending")
			_check(main.layer.find_child("OptionalEffectPrompt", true, false) == null and main.views.has(eel.uid), "the board is visible without the optional panel")
			var restore := main.layer.find_child("RestoreChoice", true, false) as Button
			_check(restore != null, "a restore control stays above the visible table")
			if restore != null:
				restore.pressed.emit()
				await process_frame
				await process_frame
				panel = main.layer.find_child("OptionalEffectPrompt", true, false)
				_check(panel != null and g.pending_effect_choice == saved, "restoring shows the same unresolved choice")
	if panel != null:
		(panel.find_child("SkipEffect", true, false) as Button).pressed.emit()
		_check(g.phase != "effect_choice" and int(g.players[0].temporary_mana) == 0, "skipping Eletroad does not grant orbs")

	g = _reset_board(main)
	var drex := _unit(g, "drex", 0)
	drex.sick = false
	g.players[0].mana_sources = [true, true, true, true, true, true, true, true]
	g._sync_mana(0)
	var initial_hand: int = g.players[0].hand.size()
	main.open_activation_cost_prompt(drex.uid)
	await process_frame
	await process_frame
	panel = main.layer.find_child("IllustratedChoicePrompt", true, false)
	_check(panel != null and panel.find_child("ChoiceTile1", true, false) is Button, "Drex uses two illustrated payment choices")
	if panel != null:
		var discard := panel.find_child("ChoiceTile0", true, false) as Button
		var sacrifice := panel.find_child("ChoiceTile1", true, false) as Button
		_check(not discard.disabled and sacrifice.disabled, "alternative with no sacrifice target remains unavailable")
		await _capture("drex.png")
		discard.pressed.emit()
		_check(g.phase == "search" and int(g.pending_search.get("then_activate", 0)) == drex.uid and g.players[0].hand.size() == initial_hand, "choosing a payment mode still waits for the chosen card")
	main.queue_free()
	await process_frame
	quit(1 if fails else 0)
