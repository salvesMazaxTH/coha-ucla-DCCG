extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0

func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func run() -> void:
	var v := Stage.instantiate()
	root.add_child(v)
	v.start_match(Decks.data.farol.cards,Decks.data.farol.domains,Decks.data.brasa.cards,Decks.data.brasa.domains,1,22)
	v._opening._players[0].hand = []
	v._opening._players[1].hand = ["kai"]
	v._show_opening(v._opening.snapshot())
	v.enable_local_play()
	v._filled[1] = 5
	var body := CardDB.card("sineiro_sem_pressa")
	v.set_card_at(0,0,0,CardDB.card("hospitaleira_do_alvorecer"),1)
	v.set_card_at(0,0,1,body,2)
	v.set_card_at(0,0,2,body,2)
	for col in 5:
		v.set_card_at(1,1,col,body,1,{"exhausted":true})
	# Keep the test focused on the Hospitaleira lane after the addition of Center.
	for col in 2:
		v.set_card_at(1,2,col,body,1,{"exhausted":true})
	for i in 700:
		if not v._pending_enter_target.is_empty() and v._animating_entry == 0:
			break
		await process_frame
	var ready: bool = v._pending_enter_target.get("enter_action","") == "grant_field_ally_power"
	ck(ready and v._priority.active == 1 and v._animating_entry == 0, "AI plays Kai, advances and waits for a delayed human choice")
	if ready:
		v._slots[Vector3i(0,0,1)].activated.emit()
		ck(v._combat_board[Vector3i(0,0,1)].power == 3 and v._pending_enter_target.is_empty(), "same board click as a human resolves the target")
		for i in 300:
			if v._opening.snapshot().active == 0:
				break
			await process_frame
		ck(v._opening.snapshot().active == 0, "AI resumes and passes the turn after target selection")
	v.queue_free()
	await process_frame
	quit(failures)
