extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func board(id: String) -> Control:
	var view := Stage.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.farol.cards,Decks.data.farol.domains,Decks.data.brasa.cards,Decks.data.brasa.domains,0,11)
	view._opening._players[0].hand = [id]
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	return view
func place(view: Control, side: int, zone: int, spot: int, power: int) -> void:
	view.set_card_at(side,zone,spot,CardDB.card("lucien"),power,{"summoning_sick":false})
func run() -> void:
	var watch := "vigia_do_primeiro_sino"
	var bell := "sineiro_sem_pressa"
	var reserve := Vector3i(0,3,0)
	for mode in 3:
		var view := board(watch)
		if mode != 0:
			place(view,1,0,0,2)
		if mode == 2:
			place(view,0,0,0,2)
		var expected := 2 if mode == 1 else 1
		ck(view._play_local_card(0,0,reserve) and view._combat_board[reserve].power == expected and not view._combat_board[reserve].live.has("temporary_power"), "Vigia gets a permanent point only when opponent leads a field: %d" % mode)
		ck(view._field_totals[0][1].text.begins_with("OPONENTE "), "HUD uses oponente")
		view.queue_free()
		await process_frame
	for mode in 4:
		var view := board(bell)
		if mode in [1,3]:
			place(view,0,2,2,1)
		if mode in [2,3]:
			place(view,0,1,4,2)
		var deck_size: int = view._opening.snapshot().players[0].deck.size()
		ck(view._play_local_card(0,0,reserve) and view._combat_board[reserve].power == 2, "Sineiro enters as a cost 2 Power 2 card")
		var expected := 1 if mode == 3 else 0
		ck(view._local_hand(0).size() == expected and view._opening.snapshot().players[0].deck.size() == deck_size - expected, "Sineiro draws only with both reserve ally and field advantage: %d" % mode)
		view.queue_free()
		await process_frame
	quit(failures)
