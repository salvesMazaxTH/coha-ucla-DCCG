extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	var game := GameState.new("fogo", "agua", 42, 1)
	var hand: Array = game.players[1].hand.duplicate()
	var order: Array = game.players[1].deck.duplicate()
	var other: Array = game.players[0].hand.duplicate()
	check(hand.size() == 4 and other.size() == 4 and order.size() == 25, "4 opening cards and 25 in deck")
	check(game.mulligan(1, [hand[0].uid]).is_empty() and
		game.mulligan(1, [hand[0].uid, hand[0].uid, hand[1].uid, hand[2].uid]).is_empty() and
		game.players[1].hand == hand and game.players[1].deck == order, "partial and duplicate decisions are atomic rejections")
	var ev := game.choose_opening_hand(1, false)
	check(not ev.is_empty() and game.players[1].hand == hand and game.players[1].deck == order,
		"keep neither moves cards nor shuffles the deck")
	var masked := StateView.snapshot(game, 1)
	var remote := RemoteState.new()
	remote.seat = 1
	remote.apply_snapshot(masked)
	check(not remote.can_decide_opening_hand(1) and remote.can_decide_opening_hand(0) and
		masked.players[0].hand.all(func(c): return c.card_id == ""), "reconnect sees decision state but not opponent card faces")
	check(game.choose_opening_hand(1, true).is_empty() and game.phase == "mulligan", "no second decision")
	ev = game.choose_opening_hand(0, true)
	check(ev.filter(func(e): return e.type == "draw" and e.player == 0).size() == 4 and
		game.players[0].hand.size() == 5 and game.players[0].hand.back().card_id == GameState.SECOND_PLAYER_CRYSTAL_ID and
		game.players[0].deck.size() == 25 and game.players[0].graveyard.is_empty(),
		"full redraw makes four draws without penalty, then second player gets the Crystal")
	check(game.turn == 1 and game.active == 1 and game.players[1].hand == hand, "only starts after both, first player skips draw")
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth:
		auth.set_process(false)
	var board = load("res://scenes/main.tscn").instantiate()
	root.add_child(board)
	await process_frame
	board.start_match(true, "fogo", "agua")
	board.ai_timer.stop()
	await process_frame
	var swap: Button = _button(board, "MULLIGAR")
	var keep: Button = _button(board, "MANTER MÃO")
	check(swap != null and keep != null and swap.tooltip_text.contains("4 cartas"), "real table has both choices and 4-card tooltip")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0])
	if swap != null:
		swap.pressed.emit()
		await process_frame
		check(board.g.players[0].mulligan_done and board.g.players[0].hand.size() == 4, "MULLIGAR button redraws four cards")
	var commander := GameState.new("commander:prebuilt:mare_de_cerco", "commander:prebuilt:tempestade_de_brasa", 42)
	check(commander.players[0].deck_format == DeckDB.COMMANDER_FORMAT and commander.players[0].hand.size() == 4 and commander.players[1].hand.size() == 4,
		"regular Comandante still opens with four")
	board.start_match(true, "grand_commander:prebuilt:rito_das_ossadas", "grand_commander:prebuilt:oficina_das_engrenagens")
	board.ai_timer.stop()
	await process_frame
	var grand: GameState = board.g
	check(grand.players[0].deck_format == DeckDB.GRAND_COMMANDER_FORMAT and grand.players[0].hand.size() == 7 and grand.players[1].hand.size() == 7 and grand.players[0].deck.size() == 82,
		"Grande Comandante opens with seven drawn from the 89-card deck on both seats")
	remote.apply_snapshot(StateView.snapshot(grand, 0))
	check(remote.opening_hand_size(0) == 7 and remote.players[0].hand.size() == 7 and remote.players[1].hand.size() == 7,
		"online snapshot presents seven opening cards")
	swap = _button(board, "MULLIGAR")
	check(swap != null and swap.tooltip_text.contains("7 cartas"), "Grande Comandante shows the seven-card tooltip")
	if swap != null:
		swap.pressed.emit()
		await process_frame
		check(grand.players[0].mulligan_done and grand.players[0].hand.size() == 7 and grand.players[0].deck.size() == 82,
			"Grande Comandante mulligan redraws seven without penalty")
	grand.choose_opening_hand(1, false)
	check(grand.players[0].hand.size() == 7 and grand.players[1].hand.size() == 8 and grand.players[1].hand.back().card_id == GameState.SECOND_PLAYER_CRYSTAL_ID,
		"Grande Comandante gives the Crystal separately without changing first-player draw")
	board.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _button(board: Node, label: String) -> Button:
	for n: Node in board.find_children("*", "Button", true, false):
		if n.text == label and n.is_visible_in_tree():
			return n
	return null
