extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
var exited := false
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func stage() -> Control:
	var view := Stage.instantiate()
	root.add_child(view)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	view.start_match(a.cards,a.domains,b.cards,b.domains,0,222)
	view.enable_local_play()
	return view
func run() -> void:
	var view := stage()
	await process_frame
	view._opening._players[0].hand = ["sentenca_do_badalo", "bola_de_fogo"]
	view._show_opening(view._opening.snapshot())
	view._filled[0] = 4
	view._max_orbs[0] = 4
	var unit := Vector3i(1,0,0)
	view.set_card_at(unit.x,unit.y,unit.z,CardDB.card("lucien"),6,{"summoning_sick":false})
	view.set_life(1,3)
	view._refresh_local()
	var victim: Control = view._slots[unit]
	var point := victim.get_global_transform_with_canvas() * (victim.size * 0.5)
	var hand = view._hand_view
	var card: Control = hand._cards[0]
	var origin := card.get_global_transform_with_canvas() * Vector2(10,28)
	hand._begin_pointer(origin)
	hand._move_pointer(point)
	ck(view._drag_index == 0 and not is_instance_valid(view._drag_ghost), "dragging a spell never creates a cursor card")
	ck(is_instance_valid(view._aim_arrow) and view._aim_arrow.visible and view._aim_arrow.locked, "original arrow locks onto a valid creature")
	ck(view._aim_arrow.from.is_equal_approx(view._hand_origin(0,0).c), "arrow starts at the card in hand")
	var empty: Vector2 = view._canvas.get_global_transform_with_canvas() * Vector2(1200,503)
	hand._move_pointer(empty)
	ck(not view._aim_arrow.locked, "arrow does not lock on empty area")
	hand._end_pointer(empty)
	view._update_aim_arrow(point)
	ck(view._selection == 0 and hand._cards[0].highlighted and view._aim_arrow.locked and not is_instance_valid(view._drag_ghost), "dropping on the board selects the spell with arrow only")
	view._on_board_inspected(unit.x,unit.y,unit.z)
	ck(view._selection == -1 and not view._aim_arrow.visible, "target click casts and clears aim")
	ck(view._combat_board[unit].damage == 0 and view._resolving_card_fx, "impact waits for the original projectile")
	await create_timer(1.15).timeout
	ck(view._combat_board[unit].damage == 3 and not view._resolving_card_fx, "Sentenca hits at the end of the flight")
	ck(view.fx_shots != null and view.fx_shots.spell_hit_style("bola_de_fogo") == "fogo", "Fireball uses the dedicated original projectile")
	ck(view.play_card_effect_fx("fagulhame", "on_play", 0, [unit], {"area":true}) > 0.0 and view.fx.get_child_count() > 0, "original area cast produces real FX")
	await create_timer(1.35).timeout
	ck(view._play_local_card(0,0,1), "Fireball cast onto the avatar")
	await create_timer(1.8).timeout
	var result = view._game_over_overlay
	ck(view._combat_life[1] == 0 and is_instance_valid(result) and result.find_child("ResultTitle",true,false).text.begins_with("VIT"), "lethal projectile shows victory")
	view.leave_after_result.connect(func(): exited = true)
	if is_instance_valid(result):
		result.find_child("ReturnFromResult",true,false).pressed.emit()
		await process_frame
		ck(exited, "return button sends the menu action")
	view.queue_free()
	await process_frame
	var defeat := stage()
	defeat.set_card_at(1,2,1,CardDB.card("lucien"),30,{"summoning_sick":false})
	await defeat.end_turn()
	var lose = defeat._game_over_overlay
	ck(is_instance_valid(lose) and lose.find_child("ResultTitle",true,false).text == "DERROTA", "lethal combat shows defeat after replay")
	defeat.queue_free()
	await process_frame
	quit(failures)
