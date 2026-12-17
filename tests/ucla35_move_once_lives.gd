extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const MARCO := "marco_andante"
const DAVID := "david_ruina_dos_titas"
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func pause_move(v) -> void:
	for frame in 180:
		if v._animating_entry == 0:
			return
		await process_frame
func fresh(hand: Array) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.brasa
	v.start_match(d.cards,d.domains,d.cards,d.domains,0,88)
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v.enable_local_play(true)
	v._filled[0] = 10
	return v
func place(v, x: Vector3i, id: String, power: int, state := {}) -> void:
	v.set_card_at(x.x,x.y,x.z,CardDB.card(id),power,state)
func ready(v, x: Vector3i) -> void:
	if v._combat_board.has(x):
		v._combat_board[x].live.erase("exhausted")
		v._combat_board[x].live.erase("summoning_sick")
func run() -> void:
	var d: Dictionary = Decks.data.brasa
	var list: Array = d.cards.duplicate()
	list[0] = MARCO
	list[1] = DAVID
	ck(Opening.validate_deck(list,d.domains).is_empty(), "both Neutral cards can be included in the real deck builder")
	var reserve := Vector3i(0,Rules.RESERVE,0)
	var center := Vector3i(0,Rules.MIDDLE_FIELD,0)
	var left := Vector3i(0,0,0)
	var v := fresh([MARCO])
	ck(v._play_local_card(0,0,reserve) and v._combat_board[reserve].power == 1, "Marco printed Power is 1")
	await pause_move(v)
	ready(v,reserve)
	ck(v._move_unit(reserve,left) and v._combat_board[left].power == 1 and not v._combat_board[left].live.has("move_once_spent"), "wrong field does not spend Marco's trigger")
	await pause_move(v)
	ready(v,left)
	ck(v._move_unit(left,reserve), "Marco can withdraw")
	await pause_move(v)
	ready(v,reserve)
	ck(v._move_unit(reserve,center) and v._combat_board[center].power == 5, "first move into center grants 4 Power")
	await pause_move(v)
	await v.end_turn()
	await v.end_turn()
	ck(v._combat_board[center].power == 5 and v._combat_board[center].live.move_once_spent, "bonus and used flag survive round cleanup")
	ready(v,center)
	ck(v._move_unit(center,reserve) and v._combat_board[reserve].power == 5, "retreat keeps the bonus")
	await pause_move(v)
	ready(v,reserve)
	ck(v._move_unit(reserve,center) and v._combat_board[center].power == 5, "second visit in the same life does not stack")
	await pause_move(v)
	ck(v._return_local_unit(center,"hand") and MARCO in v._local_hand(0), "return to hand actually takes Marco out of play")
	v._filled[0] = 10
	var marco_index: int = v._local_hand(0).find(MARCO)
	v._hand_view.show_hand(v._local_hand(0),v._carried_move_power[0])
	ck(v._hand_view._cards[marco_index].card_power == 5, "hand preview shows the carried Power bonus")
	ck(v._play_local_card(0,marco_index,reserve) and v._combat_board[reserve].power == 5 and not v._combat_board[reserve].live.has("move_once_spent"), "Marco carries permanent bonus but not used flag on replay")
	await pause_move(v)
	ready(v,reserve)
	ck(v._move_unit(reserve,center) and v._combat_board[center].power == 9, "next life can add another 4")
	v.queue_free()
	await process_frame

	var w := fresh([DAVID])
	var body := "sineiro_sem_pressa"
	var a := Vector3i(1,0,0)
	var b := Vector3i(1,0,1)
	var c := Vector3i(1,0,2)
	var too_small := Vector3i(1,0,3)
	var elsewhere := Vector3i(1,Rules.MIDDLE_FIELD,0)
	place(w,a,body,8,{"shield":true})
	place(w,b,body,7)
	place(w,c,body,6)
	place(w,too_small,body,5)
	place(w,elsewhere,body,9)
	ck(w._play_local_card(0,0,reserve),"David deployed normally")
	await pause_move(w)
	ready(w,reserve)
	ck(w._move_unit(reserve,left) and w._combat_board.has(a) and not w._combat_board[a].live.shield and not w._combat_board.has(b), "David takes the two strongest at destination; shields still block")
	ck(w._combat_board.has(c) and w._combat_board.has(too_small) and w._combat_board.has(elsewhere), "two-target cap, 6 Power gate and local reach")
	await pause_move(w)
	ready(w,left)
	w._move_unit(left,reserve)
	await pause_move(w)
	ready(w,reserve)
	ck(w._move_unit(reserve,center) and w._combat_board.has(elsewhere), "retreat and movement do not reset David")
	await pause_move(w)
	ck(w._return_local_unit(center,"deck_top") and w._opening.draw(0,1) == 1 and DAVID in w._local_hand(0), "David can be returned to deck and drawn again")
	w._filled[0] = 10
	var david_index: int = w._local_hand(0).find(DAVID)
	ck(w._play_local_card(0,david_index,reserve) and not w._combat_board[reserve].live.has("move_once_spent"), "replaying David resets the ability")
	await pause_move(w)
	ready(w,reserve)
	ck(w._move_unit(reserve,center) and not w._combat_board.has(elsewhere), "David can destroy a Titan on the next life")
	quit(failures)
