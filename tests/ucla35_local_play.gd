extends SceneTree
const Table := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Combat := preload("res://scripts/ucla35/positional_combat.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, title: String) -> void:
	print(("PASS " if ok else "FAIL ") + title)
	if not ok:
		failures += 1

func center(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size * 0.5)

func release(view: Control, index: int, point: Vector2) -> void:
	var hand = view._hand_view
	var card: Control = hand._cards[index]
	var origin := card.get_global_transform_with_canvas() * Vector2(card.size.x * 0.1, 28)
	hand._begin_pointer(origin)
	hand._move_pointer(point)
	hand._end_pointer(point)

func run() -> void:
	var view := Table.instantiate()
	root.add_child(view)
	await process_frame
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	check(view.start_match(a.cards, a.domains, b.cards, b.domains, 0, 89).is_empty(), "open local board")
	view._opening._players[0].hand = ["lobo_de_tapete", "dragaozinho_flamejante", "scamarlate_violeta"]
	view._opening._players[1].hand = ["vigia_do_primeiro_sino", "hospitaleira_do_alvorecer", "cristal_de_momentum"]
	view._show_opening(view._opening.snapshot())
	view.set_momentum(0, [true,true,true,true,true,true,false], 0)
	view.set_momentum(1, [true,false], 2)
	check(view._momentum_counts[0].text == "6/7" and view._momentum_counts[1].text == "3/4", "both counters show full over total orbs including temporary")
	view.enable_local_play()
	await process_frame
	check(view._momentum_counts[0].text == "2/2", "starting count resets with live state")
	check(view._momentum_rows[0].get_child_count() == 2 and view._hand_view._cards[0].hand_playable and not view._hand_view._cards[2].hand_playable, "two initial orbs and glow only for affordable cards")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	right.position = view._hand_view._cards[0].get_global_transform_with_canvas() * Vector2(10, 28)
	root.push_input(right, true)
	check(is_instance_valid(view._card_overlay) and view._card_overlay.get_node_or_null("UCLA35InspectFace") != null, "right click opens standard inspection even for a playable card")
	check(view._local_hand(0).size() == 3 and view._selection == -1, "right click does not select or play")
	view.close_card_overlay()
	var field: Vector2 = view._canvas.get_global_transform_with_canvas() * Vector2(1200, 503)
	release(view, 0, field)
	check(view._selection == 0 and view._hand_view._cards[0].highlighted and view._slots[Vector3i(0,0,0)].highlighted and not view._slots[Vector3i(1,0,0)].highlighted, "drop on field selects yellow card and allied slots")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[0]) == OK, "capture actual green and yellow glows")
	view._on_board_inspected(0,0,0)
	check(view._combat_board.has(Vector3i(0,0,0)) and view._filled[0] == 1 and view._momentum_counts[0].text == "1/2" and view._local_hand(0).size() == 2, "click lit slot summons and pays")
	check(view._animating_entry == 1 and view._canvas.get_node_or_null("HandPlayFlight") != null, "hand play animates an actual card")
	while view._animating_entry > 0:
		await process_frame
	release(view, 0, center(view._slots[Vector3i(0,1,2)]))
	check(view._combat_board.has(Vector3i(0,1,2)) and view._filled[0] == 0 and view._local_hand(0).size() == 1, "direct drag summons and pays")
	check(view._combat_button.theme_type_variation == "PrimaryButton" and view._combat_button.text == "ENCERRAR TURNO", "original gold end-turn button")
	while view._animating_entry > 0:
		await process_frame
	view._combat_button.pressed.emit()
	for frame in 600:
		await process_frame
		if view._opening.snapshot().turn >= 3:
			break
	check(view._opening.snapshot().turn >= 3 and view._priority.active == 0 and view._max_orbs[0] == 3, "AI plays then returns turn and grows Momentum")
	check(view._combat_board.keys().any(func(k): return k.x == 1) or not view._graveyards[1].is_empty(), "AI truly deployed a card instead of passing forever")
	check(int(CardDB.card("julgamento_da_era_afogada").cost) == 8, "Julgamento costs eight in this client")
	var slot := Vector3i(0,0,0)
	var foe := Vector3i(1,0,0)
	var fresh := {"definition": {"keywords": ["rompante"]}, "power": 3, "live": {"summoning_sick": true}, "damage": 0}
	var normal := {"definition": {}, "power": 2, "live": {"summoning_sick": true}, "damage": 0}
	var ready := normal.duplicate(true)
	ready.live.summoning_sick = false
	check(Combat.resolve({slot: fresh}, [20,20]).life == [20,17], "fresh Rompante hits Life")
	check(not Combat.resolve({slot: fresh, foe: ready}, [20,20]).board.has(foe), "fresh Rompante clashes")
	check(Combat.resolve({slot: fresh, foe: normal}, [20,20]).life == [20,20] and Combat.resolve({slot: fresh, foe: normal}, [20,20]).events.is_empty(), "opposite creature with normal sickness still freezes the lane")
	view.queue_free()
	await process_frame
	quit(failures)
