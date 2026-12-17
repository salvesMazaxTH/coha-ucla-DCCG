extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const OG := "oghrush_vermelha"
const CULT := "cultivador_da_clareira"
const SEED := "semeadora_do_pousio"
const BODY := "sineiro_sem_pressa"
const FIRE := "bola_de_fogo"
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func board(hand: Array, seat := 0) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var result: Array = v.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,seat,22)
	ck(result.is_empty(), "both reviewed prebuilts remain legal")
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v._show_opening(v._opening.snapshot())
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled[0] = 10
	return v
func place(v: Control, slot: Vector3i, power: int, id := BODY, state := {}) -> void:
	var live := {"owner":slot.x, "summoning_sick":false}
	live.merge(state,true)
	v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(id),power,live)
func wait_entry(v: Control) -> void:
	while v._animating_entry > 0 or v._resolving_card_fx:
		await process_frame
func run() -> void:
	ck(CardDB.card(OG).power==2 and CardDB.card(CULT).power==2 and CardDB.card(SEED).power==3, "uses approved Power values")
	var ret := Vector3i(0,3,0)
	var own := Vector3i(0,0,0)
	var second := Vector3i(0,1,0)
	var enemy_ret := Vector3i(1,3,1)
	var enemy2 := Vector3i(1,3,2)
	var enemy_front := Vector3i(1,0,0)
	var a := board([OG])
	place(a,enemy_ret,1)
	place(a,enemy2,2)
	place(a,enemy_front,1)
	ck(a._play_local_card(0,0,ret) and a._slots[enemy_ret].highlighted and a._slots[enemy2].highlighted and not a._slots[enemy_front].highlighted,"Oghrush highlights only the opposing reserve")
	ck(not a._choose_enter_target(enemy_front) and not a._choose_enter_target(ret), "cannot turn the damage on a battlefield or ally")
	a._slots[enemy_ret].activated.emit()
	ck(not a._combat_board.has(enemy_ret) and a._combat_board[enemy2].damage==0 and a._combat_board[enemy_front].damage==0 and a._combat_board.size()==3, "kills only selected reserve unit and creates no tokens")
	a.free()
	var b := board([OG])
	place(b,enemy_ret,1,BODY,{"shield":true})
	ck(b._play_local_card(0,0,ret) and b._combat_board.has(enemy_ret) and not b._combat_board[enemy_ret].live.shield and b._combat_board[enemy_ret].damage==0, "reserve Shield blocks Oghrush")
	b.free()
	var c := board([CULT])
	place(c,own,2)
	place(c,second,3)
	place(c,enemy_front,5)
	ck(c._play_local_card(0,0,ret) and c._slots[own].highlighted and c._slots[second].highlighted and not c._slots[ret].highlighted, "both solo allies are legal even where the opponent has creatures")
	c._slots[own].activated.emit()
	ck(c._combat_board[own].power==4 and c._combat_board[second].power==3, "Cultivador adds exactly two to the chosen ally")
	await wait_entry(c)
	await c.end_turn()
	ck(c._combat_board[own].power==2, "boost expires after scoring")
	c.free()
	var crowd := board([CULT])
	place(crowd,own,2)
	place(crowd,Vector3i(0,0,1),1)
	place(crowd,second,3)
	ck(crowd._play_local_card(0,0,ret) and crowd._combat_board[own].power==2 and crowd._combat_board[second].power==5, "crowded side is ineligible")
	crowd.free()
	var sem := board([])
	place(sem,ret,3,SEED)
	ck(sem._move_unit(ret,own), "Semeadora may move on fallow turn")
	await wait_entry(sem)
	await sem.end_turn()
	ck(sem._local_hand(0).size()==1 and sem._local_hand(1).size()==1, "Semeadora draws only for its controller; opponent gets normal start draw")
	await sem.end_turn()
	ck(sem._local_hand(0).size()==2, "no extra draw at end of opponent turn")
	sem.free()
	var busy := board([SEED])
	ck(busy._play_local_card(0,0,ret), "Semeadora can be played normally")
	await wait_entry(busy)
	await busy.end_turn()
	ck(busy._local_hand(0).is_empty(), "no draw on the turn Semeadora is played")
	busy.free()
	var reaction := board([],0)
	place(reaction,ret,3,SEED)
	place(reaction,own,3)
	reaction._opening._players[1].hand = [FIRE]
	reaction._filled[1]=2
	reaction._priority.request_combat()
	ck(reaction._play_local_card(1,0,own), "opponent plays during response window")
	await wait_entry(reaction)
	await process_frame
	ck(reaction._local_hand(0).size()==1, "opponent response does not break fallow")
	reaction.free()
	await process_frame
	quit(failures)
