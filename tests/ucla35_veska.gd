extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func make_view() -> Control:
	var view := Board.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,12)
	view._opening._players[0].hand = []
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	return view
func run() -> void:
	var veska := CardDB.card("veska_loba_do_subsolo_real")
	ck(veska.cost == 6 and veska.power == 5 and veska.keywords == ["repulsao"] and veska.repulsao_level == 3, "Veska keeps cost 6, Power 5, Repulsao 3")
	var view := make_view()
	var watcher := Vector3i(0,0,0)
	var ally := Vector3i(0,0,1)
	var other := Vector3i(0,1,0)
	var reserve := Vector3i(0,3,0)
	view.set_card_at(0,0,0,veska,5,{"summoning_sick":false})
	view.set_card_at(0,0,1,CardDB.card("cervo_musgoso"),2)
	view.set_card_at(0,1,0,CardDB.card("cervo_musgoso"),2)
	ck(view._slots[watcher]._medals.inst.repulsao_total == 3, "battlefield badge displays 3")
	view._apply_local_card({"id":"cervo_musgoso","target":reserve,"seat":0})
	ck(view._combat_board[watcher].power == 5, "nontribal ally does not trigger")
	view._apply_local_card({"id":"lobo_de_tapete","target":Vector3i(1,3,0),"seat":1})
	ck(view._combat_board[watcher].power == 5, "enemy Wolf does not trigger")
	view._opening._players[0].hand = ["lobo_de_tapete"]
	view._filled[0] = 6
	ck(view._play_local_card(0,0,Vector3i(0,3,1)), "Wolf played into Reserve through real stack")
	ck(view._combat_board[watcher].power == 6 and view._combat_board[ally].power == 3 and view._combat_board[other].power == 2 and view._combat_board[Vector3i(0,3,1)].live.get("temporary_power",0)==0, "Veska and allies in her field only gain Power")
	view._apply_local_card({"id":"lobo_de_tapete","target":Vector3i(0,3,2),"seat":0})
	ck(view._combat_board[watcher].power == 6, "second Wolf cannot retrigger that turn")
	var after: Dictionary = Rules.settle(view._combat_board,[0,0],6)
	ck(after.totals[0][0] == 9 and after.board[watcher].power == 5 and not after.board[watcher].live.has("ally_enter_trigger_used"), "buff counts then clears and re-arms")
	view._combat_board = after.board
	view._apply_local_card({"id":"lobo_de_tapete","target":Vector3i(0,3,3),"seat":0})
	ck(view._combat_board[watcher].power == 6, "next turn may trigger again")
	view.queue_free()
	await process_frame
	var fight := make_view()
	var guarded := Vector3i(1,0,0)
	var own := Vector3i(0,0,0)
	fight.set_card_at(1,0,0,veska,5)
	fight.set_card_at(0,0,0,veska,5)
	fight._opening._players[0].hand = ["bola_de_fogo"]
	fight._filled[0] = 4
	ck(fight._repulsion_tax(0,guarded) == 3 and fight._repulsion_tax(0,own) == 0, "only enemy targets incur surcharge")
	ck(fight._legal_targets(0,0).has(own) and not fight._legal_targets(0,0).has(guarded) and not fight._play_local_card(0,0,guarded), "4 Momentum is not enough for Fireball against enemy Veska")
	fight._temp_orbs[0] = 1
	ck(fight._play_local_card(0,0,guarded) and fight._filled[0] == 0 and fight._temp_orbs[0] == 0 and fight._combat_board[guarded].damage == 1, "Fireball pays 2 + 3 and resolves")
	while fight._animating_entry > 0:
		await process_frame
	var ronan := Vector3i(0,0,1)
	fight.set_card_at(0,0,1,CardDB.card("ronan"),3)
	fight._filled[0] = 2
	fight._queue_on_move(Vector3i(0,3,0),ronan,true)
	ck(fight._filled[0] == 2 and fight._combat_board[guarded].damage == 1, "targeted trigger cannot aim at Veska with 2")
	fight._filled[0] = 3
	fight._queue_on_move(Vector3i(0,3,0),ronan,true)
	ck(fight._filled[0] == 0 and fight._combat_board[guarded].damage == 3, "targeted trigger pays 3 once")
	fight._opening._players[0].hand = ["julgamento_da_era_afogada"]
	fight._filled[0] = 8
	ck(fight._play_local_card(0,0,-1) and fight._filled[0] == 0 and not fight._combat_board.has(guarded), "untargeted flood bypasses repulsion")
	quit(failures)
