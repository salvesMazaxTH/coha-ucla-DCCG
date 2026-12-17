extends SceneTree
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Prebuilts := preload("res://data/ucla35/prebuilts.json")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func run() -> void:
	var scene: PackedScene = load(String(ProjectSettings.get_setting("application/run/main_scene")))
	var menu := scene.instantiate()
	root.add_child(menu)
	await process_frame
	ck(menu._home.visible and not menu._picker.visible and menu._board == null, "real launch enters home")
	menu._play.pressed.emit()
	ck(not menu._home.visible and menu._picker.visible and menu._deck_buttons.size() == 2, "Jogar opens two deck choices")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
		ck(root.get_texture().get_image().save_png(args[0]) == OK, "capture actual deck picker")
	var ids: Array = menu.IDS
	for i in ids.size():
		var deck: Dictionary = Prebuilts.data[ids[i]]
		var rival: Dictionary = Prebuilts.data[ids[1 - i]]
		ck(deck.domains == (["devocao", "fluxo"] if i == 0 else ["furia", "natureza"]), "correct domains " + ids[i])
		ck(deck.cards.size() == 15 and Opening.validate_deck(deck.cards, deck.domains).is_empty(), "15 legal distinct cards " + ids[i])
		menu._deck_buttons[i].pressed.emit()
		ck(is_instance_valid(menu._board) and not menu._menu.visible, "deck button opens real board " + ids[i])
		if not is_instance_valid(menu._board):
			break
		var board: Control = menu._board
		var snap: Dictionary = board._opening.snapshot()
		for side in 2:
			var player: Dictionary = snap.players[side]
			var hand: Array = player.hand.duplicate()
			if side == 1 - snap.first:
				ck(hand.has(Opening.CRYSTAL), "second player has the Crystal")
				hand.erase(Opening.CRYSTAL)
			var all: Array = player.deck + hand
			all.sort()
			var expected: Array = (deck.cards if side == 0 else rival.cards).duplicate()
			expected.sort()
			ck(player.life == 20 and hand.size() == 3 and all == expected, "selected lists really populate both hands and decks")
		ck(not board._demo_hand_button.visible, "no demo opening inside a real setup")
		menu._back.pressed.emit()
		ck(menu._board == null and menu._menu.visible and menu._picker.visible, "exit returns to deck picker")
	menu.queue_free()
	await process_frame
	quit(failures)
