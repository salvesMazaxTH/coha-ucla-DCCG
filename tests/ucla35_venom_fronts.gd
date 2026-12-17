extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const STING := "ferraozinho_contratado"
const DRAGON := "dragaozinho_flamejante"
const WOLF := "lobo_de_tapete"
const BODY := "sineiro_sem_pressa"
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func board(hand: Array) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	v.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,22)
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v._show_opening(v._opening.snapshot())
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled[0] = 10
	return v
func place(v: Control, slot: Vector3i, power: int, id := BODY, live := {}) -> void:
	var state := {"owner":slot.x,"summoning_sick":false}
	state.merge(live,true)
	v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(id),power,state)
func wait_entry(v: Control) -> void:
	while v._animating_entry > 0 or v._resolving_card_fx:
		await process_frame
func run() -> void:
	var ret := Vector3i(0,3,0)
	var opp_ret := Vector3i(1,3,0)
	var col := Vector3i(0,0,1)
	var foe := Vector3i(1,0,1)
	var nearby := Vector3i(1,0,2)
	var v := board([STING])
	place(v,foe,1)
	place(v,nearby,3)
	ck(v._play_local_card(0,0,ret) and not v._combat_board[foe].live.has("poison"), "no sting from hand into reserve")
	await wait_entry(v)
	v._combat_board[ret].live.erase("summoning_sick")
	ck(v._move_unit(ret,col) and v._combat_board[foe].live.poison==1 and not v._combat_board[nearby].live.has("poison"), "advance poisons only the opposite enemy")
	ck(v._combat_board.has(foe) and v._current_power(v._combat_board,foe)==0 and v._combat_board[foe].damage==0, "undamaged Power zero survives")
	ck(Rules.move_targets(v._combat_board,foe).is_empty(), "sting locks ordinary movement")
	var copy: Dictionary = v._combat_board.duplicate(true)
	ck(Rules.move_by_effect(copy,foe,opp_ret), "effects can move the poisoned enemy")
	var check_enemy := Rules.settle(v._combat_board,[0,0],-1,[],1)
	var check_ally := Rules.settle(v._combat_board,[0,0],-1,[],0)
	ck(check_enemy.totals[0][1]==3 and not check_enemy.board[foe].live.has("poison"), "scoring before status decays on controller turn only")
	ck(not Rules.move_targets(check_enemy.board,foe).is_empty() and check_ally.board[foe].live.poison==1, "expiry removes lock; other end turn does not tick")
	await wait_entry(v)
	v._combat_board[col].live.erase("exhausted")
	ck(v._move_unit(col,ret) and v._combat_board[foe].live.poison==1, "retreat does not sting")
	await wait_entry(v)
	v._combat_board[ret].live.erase("exhausted")
	ck(v._move_unit(ret,col) and v._combat_board[foe].live.poison==2, "each new advance stings again")
	v._apply_local_card({"seat":0,"id":"bola_de_fogo","target":foe})
	ck(not v._combat_board.has(foe), "damage kills an otherwise living creature at zero Power")
	v.free()
	var w := board([])
	place(w, ret, 1,STING)
	place(w,foe,1,BODY,{"damage":1,"shield":true})
	ck(w._move_unit(ret,col) and w._combat_board.has(foe) and not w._combat_board[foe].live.shield and not w._combat_board[foe].live.has("poison"), "shield blocks both the poison and the lock")
	await wait_entry(w)
	w._combat_board[col].live.erase("exhausted")
	w._move_unit(col,ret)
	await wait_entry(w)
	w._combat_board[ret].live.erase("exhausted")
	ck(w._move_unit(ret,col) and not w._combat_board.has(foe), "poison bringing an already damaged creature to zero destroys it")
	place(w,ret,3,BODY,{"poison":2,"bleeding":1})
	var statuses := Rules.settle(w._combat_board,[0,0],-1,[],0)
	ck(w._current_power(w._combat_board,ret)==0 and statuses.board[ret].live.poison==1 and not statuses.board[ret].live.has("bleeding"), "both statuses reduce Power and decay independently")
	w.free()
	var d := board([DRAGON])
	var edge := Vector3i(0,1,4)
	var center := Vector3i(0,1,2)
	var lone := Vector3i(1,1,3)
	place(d,edge,1,WOLF)
	place(d,center,1,WOLF)
	place(d,foe,1)
	place(d,nearby,2)
	place(d,lone,1)
	ck(d._current_power(d._combat_board,edge)==2 and d._current_power(d._combat_board,center)==1, "wolf gains Power at edge only")
	ck(d._play_local_card(0,0,ret) and not d._combat_board.has(lone) and d._combat_board.has(foe), "dragon burns the single enemy in a field but not the group")
	d.free()
	await process_frame
	quit(failures)
