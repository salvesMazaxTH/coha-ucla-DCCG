extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _uids(cards: Array) -> Array:
	return cards.map(func(card: Card): return card.uid)

func _give(game: GameState, p: int, id: String) -> Card:
	var card := Card.new(game._uid(), id, p, "hand")
	game.players[p]["hand"].append(card)
	return card

func _start() -> GameState:
	var game := GameState.new("fogo", "agua", 42)
	for i in 2:
		if game.phase == "mulligan":
			game.mulligan(game.decider(), [])
	game.phase = "main"
	game.step = "main2"
	game.priority = game.active
	for p in 2:
		game.auto_pass[p] = false
		game.stops[p] = {}
	game.flush_events()
	return game

func _run() -> void:
	_check(GameState.HAND_LIMIT == 7, "the maximum after cleanup is seven")
	_engine_checks()
	await _ui_checks()
	quit(1 if failures else 0)

func _engine_checks() -> void:
	var game := _start()
	var p := game.active
	var q := game.opponent(p)
	var own: Dictionary = game.players[p]
	var other: Dictionary = game.players[q]
	var strike := _give(game, p, "labareda")
	while own.hand.size() < 7:
		_give(game, p, "carga_acumulada")
	while other.hand.size() < 9:
		_give(game, q, "carga_acumulada")
	var enemy_before := _uids(other.hand)
	game._draw(p, 2)
	_check(game.phase == "main" and own.hand.size() == 9, "midturn overdraw keeps both cards")
	var initial := _uids(own.hand)
	_check(game.discard(p, [initial[0], initial[1]]).is_empty() and _uids(own.hand) == initial,
		"the cleanup command is refused outside cleanup")

	var all_cards: Dictionary = CardDB.data()["cards"]
	const TRIGGER_ID := "test_hand_cleanup_trigger"
	var fixture := CardDB.card("druida_das_falhas").duplicate(true)
	fixture["effects"] = [{"trigger": "on_turn_end", "action": "draw", "target": "none", "amount": 1}]
	all_cards[TRIGGER_ID] = fixture
	var source := Card.new(game._uid(), TRIGGER_ID, p, "board")
	source.enter_board(false)
	own.board.append(source)

	game.end_turn(p)
	game.pass_priority(q)
	_check(game.phase == "main" and game.step == "end" and game.stack.size() == 1 and own.hand.size() == 9,
		"end-step trigger waits on the stack before cleanup or any discard")
	var response := game.play_card(p, strike.uid, source.uid)
	_check(not response.is_empty() and game.stack.size() == 2 and own.hand.size() == 8,
		"an instant response can be played before cleanup")
	game.pass_priority(p)
	game.pass_priority(q)
	_check(source.damage == 2 and game.stack.size() == 1 and game.phase == "main",
		"response resolves before the end-step draw trigger")
	game.pass_priority(p)
	game.pass_priority(q)
	_check(game.step == "end" and game.phase == "main" and own.hand.size() == 9,
		"end-step draw resolves before the final empty response window")
	game.pass_priority(p)
	var cleanup_events := game.pass_priority(q)
	_check(game.phase == "discard" and game.step == "cleanup" and game.decider() == p,
		"cleanup asks only the active player to discard")
	_check(cleanup_events.any(func(e): return e.get("type") == "discard_required" and e.get("count") == 2)
		and _uids(other.hand) == enemy_before, "cleanup counts the exact excess and leaves the other hand untouched")

	if own.hand.size() != 9 or game.phase != "discard":
		all_cards.erase(TRIGGER_ID)
		return
	var held := _uids(own.hand)
	var first: int = held[3]
	var second: int = held[6]
	_check(game.discard(p, [first]).is_empty() and game.discard(p, [first, second, held[0]]).is_empty(),
		"too few or too many cards are rejected")
	_check(game.discard(p, [first, first]).is_empty() and game.discard(p, [first, enemy_before[0]]).is_empty()
		and game.discard(q, enemy_before.slice(0, 2)).is_empty() and _uids(own.hand) == held and game.phase == "discard",
		"duplicate, foreign and wrong-player submissions are rejected atomically")
	var discard_events := game.discard(p, [second, first]).filter(func(e): return e.get("type") == "discard")
	_check(discard_events.map(func(e): return e.get("uid")) == [second, first] and _uids(own.graveyard).has(first)
		and _uids(own.graveyard).has(second) and _uids(own.hand) == held.filter(func(uid): return uid not in [first, second]),
		"only the two chosen cards go to the graveyard and seven remain")
	_check(game.active == q and enemy_before.all(func(uid): return uid in _uids(other.hand)),
		"turn advances and no preexisting opposing hand card is removed")
	all_cards.erase(TRIGGER_ID)

func _cleanup_button(main) -> Button:
	for child in get_nodes_in_group("action_buttons"):
		if child is Button and main.is_ancestor_of(child) and child.text.begins_with("DESCARTAR (") and not child.is_queued_for_deletion():
			return child
	return null

func _ui_checks() -> void:
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(false, "fogo", "agua")
	var game := _start()
	main.g = game
	var p := game.active
	var q := game.opponent(p)
	main.viewer = p
	main.pending_pass = false
	while game.players[p]["hand"].size() < 9:
		_give(game, p, "carga_acumulada")
	game.end_turn(p)
	game.pass_priority(q)
	main.render_table()
	await process_frame
	_check(_cleanup_button(main) == null, "live UI does not offer discard in the end-step response window")
	game.pass_priority(p)
	game.pass_priority(q)
	main.render_table()
	await process_frame
	var button := _cleanup_button(main)
	_check(button != null and button.text == "DESCARTAR (0/2)" and button.disabled,
		"live UI requests 2 selections and starts with confirmation disabled")
	if button == null or main._hand_views_in_order.size() < 3:
		main.queue_free()
		return
	var first: int = main._hand_views_in_order[2].uid
	var second: int = main._hand_views_in_order[4].uid
	main._on_hand_click(main._hand_views_in_order[2])
	button = _cleanup_button(main)
	_check(button != null and button.text == "DESCARTAR (1/2)" and button.disabled,
		"live UI disables confirmation after only one card is selected")
	main._on_hand_click(main._hand_views_in_order[4])
	button = _cleanup_button(main)
	_check(button != null and button.text == "DESCARTAR (2/2)" and not button.disabled,
		"live UI enables confirmation only for the exact excess")
	if button != null and not button.disabled:
		if not OS.get_cmdline_user_args().is_empty():
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			var factor := Vector2(picture.get_size()) / root.get_visible_rect().size
			var rect := button.get_global_rect().grow(6.0)
			var crop := Rect2i(rect.position * factor, rect.size * factor)
			_check(picture.get_region(crop).save_png(OS.get_cmdline_user_args()[0]) == OK,
				"desktop render captured the enabled cleanup control")
		button.pressed.emit()
		for i in 3:
			await process_frame
		_check(game.players[p]["hand"].size() == 7 and first in _uids(game.players[p]["graveyard"])
			and second in _uids(game.players[p]["graveyard"]), "live UI confirms the two selected cards and keeps seven")
	main.queue_free()
	await process_frame
