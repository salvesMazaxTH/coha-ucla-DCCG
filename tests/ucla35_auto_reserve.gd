extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func board(hand: Array, momentum: int) -> Control:
	var view := Board.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,23)
	view._opening._players[0].hand = hand
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	view._filled[0] = momentum
	view._refresh_local()
	return view
func desk_point(v: Control, p: Vector2) -> Vector2:
	return v._canvas.get_global_transform_with_canvas() * p
func run() -> void:
	var first := Vector3i(0,3,0)
	var second := Vector3i(0,3,1)
	var unit := CardDB.card("lobo_de_tapete")
	var v := board(["lobo_de_tapete","lobo_de_tapete"],8)
	v.set_card_at(0,3,0,unit,2)
	v._hand_view.card_dragged.emit(0,desk_point(v,Vector2(726,508)))
	ck(v._slots[second].highlighted and not v._slots[Vector3i(0,3,2)].highlighted, "drag highlights one automatic reserve slot")
	v._hand_view.card_released.emit(0,desk_point(v,Vector2(726,1085)),true)
	ck(not v._combat_board.has(second) and v._filled[0]==8, "release outside sensitive area does not play")
	v._hand_view.card_dragged.emit(0,desk_point(v,Vector2(726,508)))
	v._hand_view.card_released.emit(0,desk_point(v,Vector2(726,508)),true)
	ck(v._combat_board.has(second) and v._combat_board[second].live.summoning_sick, "release on table goes to first free reserve space")
	while v._animating_entry > 0:
		await process_frame
	v._hand_view.card_released.emit(0,Vector2.ZERO,false)
	ck(v._combat_board.has(Vector3i(0,3,2)) and v._local_hand(0).is_empty(), "hand click plays ordinary creature directly too")
	v.queue_free()
	await process_frame
	for pay: bool in [true,false]:
		var r := board(["cervo_musgoso"],3)
		r._hand_view.card_released.emit(0,desk_point(r,Vector2(680,450)),true)
		var accept: Button = r._card_overlay.find_child("ActivateEffect",true,false)
		var normal: Button = r._card_overlay.find_child("SkipEffect",true,false)
		ck(accept.text == "Rompante (1) - Pagar (1)" and normal.text == "Jogar normalmente" and r._card_overlay.find_child("OptionalSourceCard",true,false) != null and r._filled[0]==3, "native portrait overlay shows both choices before payment")
		if pay:
			accept.pressed.emit()
		else:
			normal.pressed.emit()
		ck(r._combat_board.has(first) and r._filled[0]==(0 if pay else 1) and bool(r._combat_board[first].live.summoning_sick)!=pay, "confirm places first free and honors Rush choice")
		r.queue_free()
		await process_frame
	var no_rush := board(["cervo_musgoso"],2)
	no_rush._hand_view.card_released.emit(0,Vector2.ZERO,false)
	ck(no_rush._combat_board.has(first) and no_rush._filled[0]==0 and not is_instance_valid(no_rush._card_overlay), "unaffordable Rush does not add a prompt")
	no_rush.queue_free()
	await process_frame
	var full := board(["lobo_de_tapete"],8)
	for col in 5:
		full.set_card_at(0,3,col,unit,2)
	full._hand_view.card_released.emit(0,desk_point(full,Vector2(726,508)),true)
	ck(full._combat_board.size()==5 and full._filled[0]==8 and full._local_hand(0).size()==1, "full reserve never spends Momentum or loses card")
	full.queue_free()
	await process_frame
	quit(failures)
