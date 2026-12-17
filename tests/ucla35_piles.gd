extends SceneTree
const Table := preload("res://scenes/ucla35_board.tscn")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func bounds(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)

func run() -> void:
	var view := Table.instantiate()
	root.add_child(view)
	await process_frame
	view._demo_hand_button.pressed.emit()
	ck(view._deck_piles[0]._shown_count == 12 and view._deck_piles[1]._shown_count == 12, "both original deck badges start at twelve")
	ck(view._graveyard_piles[0].count == 0 and view._graveyard_piles[1].count == 0, "graveyards are empty at opening")
	ck(view._opponent_hand._backs.size() == 3, "three concealed cards render for the opponent")
	view._opening.draw(1, 9)
	view._opening.draw(0, 9)
	ck(view._deck_piles[1]._shown_count == 9 and view._deck_piles[0]._shown_count == 10, "each deck badge follows actual draw and cap")
	var hidden := true
	for card in view._opponent_hand._backs:
		hidden = hidden and card.face_down and card.rotation > 2.8 and card.mouse_filter == Control.MOUSE_FILTER_IGNORE
	ck(hidden and view._opponent_hand._backs.size() == 6 and view._opponent_hand.clip_contents, "six upside-down backs clipped at top, never interactive")
	view.set_card_at(0, 0, 0, CardDB.card("irina_lancachamas"), 4, {"summoning_sick": false})
	view.set_card_at(1, 0, 0, CardDB.card("lucien"), 4, {"summoning_sick": false})
	var token := CardDB.card("vael").duplicate()
	token["token"] = true
	view.set_card_at(1, 1, 1, token, 1, {"summoning_sick": false})
	view.set_card_at(0, 1, 1, CardDB.card("aldren_bastiao_dos_vivos"), 5, {"summoning_sick": false})
	await view.end_turn()
	ck(view._graveyards == [["irina_lancachamas"], ["lucien"]], "combat casualties enter their owner's pile once; token does not")
	ck(view._graveyard_piles[0].count == 1 and view._graveyard_piles[1].count == 1, "real graveyard badges update after combat")
	view._graveyard_piles[1].clicked.emit()
	ck(is_instance_valid(view._card_overlay), "opponent graveyard opens for public inspection")
	view.close_card_overlay()
	var clear := true
	for screen in [Vector2(1280,720), Vector2(1920,1080), Vector2(800,360)]:
		view.size = screen
		view._layout()
		var fan := bounds(view._opponent_hand)
		for side in 2:
			for pile in [view._deck_piles[side], view._graveyard_piles[side]]:
				var rect := bounds(pile)
				clear = clear and not rect.intersects(fan) and not rect.intersects(bounds(view._life[side]))
				for slot in view._slots.values():
					clear = clear and not rect.intersects(bounds(slot))
	ck(clear, "both pile pairs clear the field, avatars and fan at three sizes")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.set_momentum(0,[true,true,false])
		view.set_momentum(1,[true,false])
		for frame in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		ck(root.get_texture().get_image().save_png(args[0]) == OK, "render real UI")
	view.queue_free()
	await process_frame
	quit(failures)
