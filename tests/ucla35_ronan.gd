extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func run() -> void:
	var ronan := CardDB.card("ronan")
	ck(not ronan.get("unreleased",false) and ronan.cost == 4 and ronan.power == 3 and ronan.ucla35_rush_cost == 1, "Ronan is legal at cost 4 Power 3 with Rush 1")
	for power in [2,3,4]:
		var view := Board.instantiate()
		root.add_child(view)
		view.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,12)
		view._opening._players[0].hand = ["ronan"]
		view._opening._players[1].hand = []
		view._show_opening(view._opening.snapshot())
		view.enable_local_play()
		var reserve := Vector3i(0,3,0)
		var target := Vector3i(0,0,0)
		var foe := Vector3i(1,0,0)
		var other := Vector3i(1,1,0)
		view.set_card_at(0,0,1,CardDB.card("sineiro_sem_pressa"),power)
		view.set_card_at(1,0,0,CardDB.card("sineiro_sem_pressa"),3)
		view.set_card_at(1,1,0,CardDB.card("sineiro_sem_pressa"),3)
		view._filled[0] = 5
		view._selection = 0
		view._rush_paid = true
		ck(view._play_local_card(0,0,reserve) and view._filled[0] == 0 and not view._combat_board[reserve].live.summoning_sick, "paid Rush deploys ready in reserve")
		while view._animating_entry > 0:
			await process_frame
		ck(view._move_unit(reserve,target), "Ronan advances normally")
		ck(view._combat_board[foe].damage == (2 if power > 3 else 0) and view._combat_board[other].damage == 0, "pre-move lead controls damage; only destination enemy: %d" % power)
		view.queue_free()
		await process_frame
	quit(failures)
