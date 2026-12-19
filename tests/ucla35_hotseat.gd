extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, title: String) -> void:
	print(("PASS " if ok else "FAIL ") + title)
	if not ok:
		failures += 1

func show_handoff(view: Control) -> void:
	var reveal: Button = view._handoff.find_child("RevealHotseatHand", true, false)
	reveal.pressed.emit()

func wait_entry(view: Control) -> void:
	for frame in 600:
		if view._animating_entry == 0 and not view._resolving_card_fx:
			return
		await process_frame

func run() -> void:
	var view := Stage.instantiate()
	root.add_child(view)
	await process_frame
	var d: Dictionary = Decks.data.brasa
	check(view.start_match(d.cards, d.domains, d.cards, d.domains, 0, 17).is_empty(), "valid hot-seat decks")
	check("cristal_de_momentum" in view._local_hand(1) and "cristal_de_momentum" not in view._local_hand(0), "second seat still receives the Crystal")
	view._opening._players[0].hand = ["lobo_de_tapete"]
	view._opening._players[1].hand = ["bola_de_fogo", "cervo_musgoso"]
	var foe := Vector3i(0, 0, 0)
	view.set_card_at(foe.x, foe.y, foe.z, CardDB.card("lobo_de_tapete"), 4)
	view.enable_local_play(true)
	check(view._max_orbs == [1, 1] and view._filled == [1, 1], "hot-seat starts at one orb for each seat")
	view._filled[1] = 2 # Fund the separate pre-end response test.
	check(view._hand_view._ids.is_empty() and is_instance_valid(view._handoff), "no hand visible on startup")
	show_handoff(view)
	check(view._hand_view._ids == ["lobo_de_tapete"] and view._visible_seat == 0 and view._opponent_hand._backs.size() == 2, "seat one sees its own hand and only two opposing backs")
	view.open_card_overlay("lobo_de_tapete")
	view._combat_button_pressed()
	check(view._priority.offered_seat() == 1 and is_instance_valid(view._handoff), "seat two must acknowledge legal response")
	check(not is_instance_valid(view._card_overlay) and view._hand_view._ids.is_empty() and not view._hand_view.interaction_enabled, "handoff conceals both hands and clears a private overlay")
	view._on_local_release(0, Vector2.ZERO, false)
	check(view._selection == -1, "no hidden selection while handing off")
	show_handoff(view)
	check(view._hand_view._ids == ["bola_de_fogo", "cervo_musgoso"] and view._hand_view._playable == [0], "seat two can use only legal response, not a slow creature")
	view._on_local_release(0, Vector2.ZERO, false)
	view._on_board_inspected(foe.x, foe.y, foe.z)
	check(view._local_hand(1) == ["cervo_musgoso"] and view._combat_board[foe].damage == 2, "seat two casts from its real hand")
	await wait_entry(view)
	for frame in 600:
		if view._priority.active == 1:
			break
		await process_frame
	check(view._priority.active == 1 and not view._ai_pending, "new turn for the human seat, with no AI")
	if is_instance_valid(view._handoff):
		show_handoff(view)
	check(view._visible_seat == 1 and "cervo_musgoso" in view._hand_view._ids, "private seat two hand in its own turn")
	view._filled[1] = 4
	var cervo: int = view._local_hand(1).find("cervo_musgoso")
	view._on_local_release(cervo, Vector2.ZERO, false)
	check(view._play_prompt == "rush" and is_instance_valid(view._card_overlay), "seat two gets its own native Rompante overlay")
	var reserve := Vector3i(1, 3, 0)
	var front := Vector3i(1, 1, 1)
	view._card_overlay.find_child("ActivateEffect",true,false).pressed.emit()
	check(view._combat_board.has(reserve) and not view._combat_board.get(reserve, {}).get("live", {}).get("summoning_sick", true) and view._filled[1] == 1, "seat two spends 2+1, entering its reserve ready")
	await wait_entry(view)
	view._on_board_inspected(reserve.x, reserve.y, reserve.z)
	view._on_board_inspected(front.x, front.y, front.z)
	check(view._combat_board.has(front) and view._combat_board.get(front, {}).get("live", {}).get("exhausted", false), "seat two moves and exhausts its creature")
	await wait_entry(view)
	view._combat_button_pressed()
	for frame in 600:
		if view._priority.active == 0:
			break
		await process_frame
	check(is_instance_valid(view._handoff) and view._hand_view._ids.is_empty(), "turn returning to seat one is private")
	show_handoff(view)
	check(view._visible_seat == 0 and "lobo_de_tapete" in view._hand_view._ids and not "cervo_musgoso" in view._hand_view._ids, "seat one cannot see seat two's card faces")
	quit(0 if failures == 0 else 1)
