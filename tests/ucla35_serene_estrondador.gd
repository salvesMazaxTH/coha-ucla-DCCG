extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func board(hand: Array) -> Control:
	var view := Board.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,21)
	view._opening._players[0].hand = hand
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	return view
func run() -> void:
	var estr := CardDB.card("estrondador_igneo")
	var serene := CardDB.card("serene")
	var filler := CardDB.card("sineiro_sem_pressa")
	ck(estr.cost==3 and estr.power==2 and serene.cost==4 and serene.power==3, "costs and stats")
	var p := board(["estrondador_igneo"])
	var res := Vector3i(0,3,0)
	var left := Vector3i(1,0,0)
	var left_2 := Vector3i(1,0,1)
	var right := Vector3i(1,1,0)
	p.set_card_at(1,0,0,filler,1)
	p.set_card_at(1,0,1,filler,2)
	p.set_card_at(1,1,0,filler,1)
	p.set_card_at(0,1,0,filler,4)
	p.set_card_at(1,3,0,filler,2)
	p._filled[0]=3
	ck(p._play_local_card(0,0,res) and p._filled[0]==0, "Estrondador deployed from hand")
	ck(not p._pending_enter_target.is_empty() and p._effect_candidates(p._pending_enter_target)==[left,left_2], "targets enemies on enemy-controlled fronts only")
	ck(not p._choose_enter_target(right) and not p._choose_enter_target(Vector3i(1,3,0)), "blocks other front and reserve")
	ck(p._choose_enter_target(left) and not p._combat_board.has(left) and p._combat_board[left_2].damage==0, "one damage destroys Power-one target only")
	p.queue_free()
	await process_frame
	var v := board(["serene"])
	v.set_card_at(1,0,0,filler,4)
	v.set_card_at(1,1,0,filler,4)
	v.set_card_at(1,2,0,filler,2)
	var partner := Vector3i(0,3,1)
	v.set_card_at(0,3,1,filler,2,{"summoning_sick":true})
	v.set_card_at(0,3,2,filler,2,{"summoning_sick":false,"exhausted":true})
	v._filled[0]=6
	ck(v._play_local_card(0,0,res) and not v._pending_enter_target.is_empty(), "Serene offers ally choice when enemy leads both")
	ck(not v._choose_enter_target(res) and v._choose_enter_target(partner), "cannot ready herself and can choose a newly entered ally")
	ck(v._combat_board[res].live.summoning_sick and not v._combat_board[partner].live.get("summoning_sick",false) and v._combat_board[Vector3i(0,3,2)].live.exhausted, "only chosen reserve ally is readied")
	while v._animating_entry>0:
		await process_frame
	v._combat_board[res].live.erase("summoning_sick")
	var ally := Vector3i(0,0,0)
	var ally2 := Vector3i(0,0,1)
	v.set_card_at(0,0,0,filler,1,{"damage":1,"summoning_sick":false})
	v.set_card_at(0,0,1,filler,1)
	v._priority.reset(1)
	ck(v.play_priority_card(1,"rapido",{"id":"bola_de_fogo","seat":1,"target":ally}) and v._priority.offered_seat()==0 and v._activation_button.visible, "incoming spell opens real instant ability response")
	ck(v._activate_local_ability(0) and v._filled[0]==0 and v._combat_board[res].live.exhausted, "activation pays 2 and exhausts")
	ck(v._combat_board.has(ally) and v._combat_board[ally].damage==1 and not v._survival_wards[0], "enemy spell consumes ward and keeps prior damage just below lethal")
	v._deal_local_effect_damage(1,ally,1)
	ck(not v._combat_board.has(ally), "second lethal effect goes through")
	v._survival_wards[0]=true
	v._deal_local_effect_damage(0,ally2,1)
	ck(not v._combat_board.has(ally2) and v._survival_wards[0], "friendly source bypasses protection")
	v.set_card_at(0,0,0,filler,4,{"damage":1})
	v.set_card_at(0,0,1,filler,2)
	v._apply_local_card({"id":"julgamento_da_era_afogada","seat":1,"target":null})
	ck(v._combat_board.has(ally) and v._combat_board[ally].power-v._combat_board[ally].damage==1 and v._combat_board[ally].damage==1 and not v._combat_board.has(ally2), "direct destroy saves one at current Power 1 without faking damage")
	v._survival_wards[0]=true
	await v.end_turn()
	ck(not v._survival_wards[0] and v._combat_board[ally].power==5 and v._combat_board[ally].damage==0, "unused ward expires and Power restores after control check")
	v.queue_free()
	await process_frame
	var normal := board(["serene"])
	normal.set_card_at(1,0,0,filler,4)
	normal.set_card_at(0,3,1,filler,2,{"summoning_sick":true})
	normal._filled[0]=6
	ck(normal._play_local_card(0,0,res) and normal._combat_board[Vector3i(0,3,1)].live.summoning_sick and normal._local_ability_source(0).x==-1,"one enemy field is not enough to ready a reserve ally")
	normal.queue_free()
	await process_frame
	quit(failures)
