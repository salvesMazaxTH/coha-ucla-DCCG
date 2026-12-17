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
	var partner := Vector3i(0,3,1)
	var ally := Vector3i(0,0,0)
	var enemy := Vector3i(1,0,0)
	v.set_card_at(0,3,1,filler,2,{"summoning_sick":true})
	v.set_card_at(0,0,0,filler,2)
	v._filled[0]=6
	ck(v._play_local_card(0,0,res) and v._pending_enter_target.is_empty() and not serene.has("ucla35_on_enter"), "Serene no longer readies anyone")
	ck(v._combat_board[partner].live.summoning_sick, "reserve ally retains readiness state")
	v._deal_local_effect_damage(1,partner,4)
	ck(v._combat_board.has(partner) and v._current_power(v._combat_board,partner)==0, "Serene keeps an ally at zero in the same reserve")
	v._destroy_from_local_effect(1,ally)
	ck(not v._combat_board.has(ally), "Serene's reserve aura does not protect a field")
	while v._animating_entry>0:
		await process_frame
	v.set_card_at(0,3,1,filler,2)
	v.set_card_at(0,0,0,filler,2)
	v.set_card_at(1,0,0,filler,2)
	v._priority.reset(1)
	ck(v.play_priority_card(1,"rapido",{"id":"afogar","seat":1,"target":ally}) and v._priority.offered_seat()==0 and v._activation_button.visible, "instant sacrifice is offered before hostile destruction")
	ck(v._activate_local_ability(0,"serene_sacrifice") and v._filled[0]==2 and not v._combat_board[res].live.get("exhausted",false), "the Constant is the only activation cost")
	ck(v._combat_board.has(ally) and v._current_power(v._combat_board,ally)==1 and not v._serene_ward[0], "the next ally is saved at one in a different zone")
	v._destroy_from_local_effect(1,partner)
	ck(not v._combat_board.has(partner) and v._combat_board[res].live.sacrificed_constant=="ucla35_ally_indestructible", "Serene has lost her Constant until she resets")
	v._priority.reset(0)
	v._combat_board[res].live["summoning_sick"]=false
	var destination := Vector3i(0,2,1)
	ck(v._move_unit(res,destination) and v._combat_board[destination].live.has("sacrificed_constant"), "movement does not restore the Constant")
	while v._animating_entry>0:
		await process_frame
	ck(v._return_local_unit(destination,"hand") and v._opening._players[0].hand == ["serene"], "return to hand resets the invested ability")
	v._filled[0]=4
	ck(v._play_local_card(0,0,res) and not v._combat_board[res].live.has("sacrificed_constant"), "replayed Serene regains the printed Constant")
	v.free()
	v = board([])
	v.set_card_at(0,0,0,serene,3)
	v.set_card_at(0,0,1,filler,2)
	v.set_card_at(1,0,0,filler,2)
	v._destroy_from_local_effect(0,Vector3i(0,0,1))
	v._destroy_from_local_effect(0,enemy)
	ck(v._combat_board.has(Vector3i(0,0,1)) and not v._combat_board.has(enemy), "field Serene protects allies only, even from friendly destruction")
	v._activate_local_ability(0,"serene_sacrifice")
	ck(v._serene_ward[0], "the ward can be armed without needing a destruction on the stack")
	await v.end_turn()
	ck(not v._serene_ward[0], "unused ward expires at end of turn")
	v.free()
	quit(failures)
