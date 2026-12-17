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
	var hand = view._hand_view
	ck(view._opening.snapshot().players[0].hand.size() == 4 and hand._cards.size() == 4, "opening mounts three cards and the crystal")
	ck(hand._ids.has("cristal_de_momentum"), "crystal rendered")
	view._opening.draw(0, 3)
	ck(hand._cards.size() == 6 and hand.clip_contents, "six real faces use a clipped fan")
	ck(bounds(hand._cards[2]).intersects(bounds(hand._cards[3])), "neighbouring cards overlap")
	ck(hand._cards[0].rotation < 0.0 and hand._cards[5].rotation > 0.0, "fan fans outward")
	for screen in [Vector2(1280,720), Vector2(1920,1080), Vector2(800,360)]:
		view.size = screen
		view._layout()
		var frame := bounds(hand)
		var avatar := bounds(view._life[0])
		var ok := true
		for card in hand._cards:
			var full := bounds(card)
			var visible := frame.intersection(full)
			ok = ok and visible.size.y > 0 and visible.size.y < full.size.y and not visible.intersects(avatar)
			for slot in view._slots.values():
				ok = ok and not visible.intersects(bounds(slot))
		ck(ok, "resting fan is buried and clear of HUD and field at %s" % screen)
	var idle_y: float = hand._cards[3].position.y
	var idle_center: float = bounds(hand._cards[3]).get_center().x
	hand._set_hover(3,false)
	var hover: Control = hand._cards[3]
	ck(hover.position.y < idle_y and is_zero_approx(hover.rotation) and hover.scale.x > 1.0, "hover rises, straightens and enlarges")
	ck(bounds(hand).encloses(bounds(hover)) and absf(bounds(hover).get_center().x - idle_center) < 0.5, "raised card stays fully visible without sliding sideways")
	hand._set_hover(-1,false)
	ck(is_equal_approx(hand._cards[3].position.y, idle_y), "mouse out restores resting pose")
	var full_hand: Array = hand._ids.duplicate()
	hand.show_hand(full_hand.slice(0,3))
	var middle: Control = hand._cards[1]
	var mid_x := bounds(middle).get_center().x
	hand._set_hover(1,false)
	ck(absf(bounds(middle).get_center().x - mid_x) < 0.5 and is_zero_approx(middle.rotation), "middle card of three rises perfectly centered")
	hand.show_hand(full_hand)
	var clicked := []
	view.hand_card_inspected.connect(func(id,index): clicked.append([id,index]))
	var which: int = hand._ids.find("cristal_de_momentum")
	hand._on_card_inspected(which)
	ck(clicked == [["cristal_de_momentum",which]] and is_instance_valid(view._card_overlay), "inspect event opens the standard overlay")
	ck(view._card_overlay.get_node_or_null("UCLA35InspectFace") != null and not hand.interaction_enabled, "overlay uses a 3.5 face and blocks card clicks behind")
	var rich := false
	for node in view._card_overlay.get_children():
		if node is RichTextLabel and node.text.contains("Cristal de Momentum"):
			rich = true
	ck(rich, "standard rich text shows the full card")
	view.close_card_overlay()
	ck(hand.interaction_enabled and not is_instance_valid(view._card_overlay), "close restores normal controls")
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for frame in 3:
		await process_frame
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		view.set_momentum(0, [true, true, false])
		view.set_momentum(1, [true, false])
		view.set_card_at(0, 1, 1, CardDB.card("aldren_bastiao_dos_vivos"), 5, {"summoning_sick": false})
		view.set_card_at(1, 0, 1, CardDB.card("vael"), 3, {"summoning_sick": false})
		view.set_card_at(0, 2, 2, CardDB.card("lucien"), 4, {"summoning_sick": false})
		hand._set_hover(3,false)
		for frame in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		ck(root.get_texture().get_image().save_png(args[0]) == OK, "capture actual hover")
	view.queue_free()
	await process_frame
	quit(failures)
