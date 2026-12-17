extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const SPIRIT := "espirito_da_mare"
const ANGEL := "querubina_guarda_chuva"
const VEL := "velmira_curadora_do_acervo"
const BODY := "sineiro_sem_pressa"
const BIRD := "fenix_menor"
const FIRE := "bola_de_fogo"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func board(hand: Array = []) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var result: Array = v.start_match(Decks.data.farol.cards,Decks.data.farol.domains,Decks.data.brasa.cards,Decks.data.brasa.domains,0,22)
	ck(result.is_empty(), "prebuilts remain legal")
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v._show_opening(v._opening.snapshot())
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled[0] = 10
	return v

func place(v: Control, slot: Vector3i, power: int, id := BODY, live := {}) -> void:
	var state := {"owner":slot.x, "summoning_sick":false}
	state.merge(live,true)
	v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(id),power,state)

func wait_entry(v: Control) -> void:
	while v._animating_entry > 0 or v._resolving_card_fx:
		await process_frame

func run() -> void:
	ck(CardDB.card(SPIRIT).power == 1 and CardDB.card(ANGEL).power == 2 and CardDB.card(VEL).power == 3, "approved Power values")
	var reserve := Vector3i(0,3,0)
	var reserve2 := Vector3i(0,3,1)
	var a := Vector3i(0,0,0)
	var other := Vector3i(0,1,0)
	var s := board([SPIRIT])
	ck(s._play_local_card(0,0,reserve) and s._combat_board[reserve].live.shield, "Spirit enters with Shield")
	await wait_entry(s)
	s._begin_local_turn()
	ck(s._move_unit(reserve,a), "Spirit can advance")
	await wait_entry(s)
	s._begin_local_turn()
	ck(s._move_unit(a,other) and s._combat_board[other].live.shield, "Mobility crosses directly and keeps Shield")
	s.free()
	var q := board([ANGEL])
	var foe := Vector3i(1,0,0)
	var ready := Vector3i(0,0,1)
	place(q,a,1)
	place(q,ready,2,BODY,{"damage":1})
	place(q,foe,6)
	place(q,other,3)
	ck(q._play_local_card(0,0,reserve) and q._slots[ready].highlighted and not q._slots[other].highlighted, "Querubina highlights only allies in opposing controlled field")
	ck(not q._choose_enter_target(foe) and not q._choose_enter_target(other), "opponent and friendly field are not legal targets")
	q._slots[ready].activated.emit()
	ck(not q._combat_board.has(ready) and q._combat_board.has(reserve2) and q._combat_board[reserve2].damage==1 and not q._combat_board[reserve2].live.get("exhausted",false), "effect retreats to first empty space, with damage and readiness unchanged")
	await wait_entry(q)
	ck(q._move_unit(reserve2,Vector3i(0,1,1)), "ready rescued ally still moves on same turn")
	q.free()
	var w := board()
	var center := Vector3i(0,0,2)
	place(w,center,3,VEL,{"exhausted":true})
	place(w,a,1,BIRD)
	w._apply_local_card({"id":FIRE,"seat":1,"target":a})
	ck(w._pending_rebirth[0].has(BIRD), "destruction records pending Phoenix")
	w._graveyards[0].append(FIRE)
	w._combat_board[center].live.erase("exhausted")
	w._opening._players[0].hand = [BODY,BODY,BODY,BODY,BODY,BODY]
	w._refresh_local()
	ck(not w._recover_button.visible and not w._activate_local_ability(0,"recover_last_destroyed") and w._filled[0]==10, "full hand disables recovery without spending")
	w._opening._players[0].hand = []
	w._refresh_local()
	ck(w._recover_button.visible, "position and valid grave creature enable Velmira button")
	w._recover_button.pressed.emit()
	ck(w._local_hand(0)==[BIRD] and w._graveyards[0]==[FIRE] and w._combat_board[center].live.exhausted and w._filled[0]==8, "recovers creature rather than newest spell, pays and exhausts")
	w._resolve_rebirths(0)
	ck(not w._combat_board.has(reserve) and w._local_hand(0)==[BIRD], "recovering Phoenix cancels pending revival without duplicate")
	w._combat_board[center].live.erase("exhausted")
	ck(not w._activate_local_ability(0,"recover_last_destroyed"), "no more creatures to recover")
	place(w,other,3,VEL)
	w.set_card_at(center.x,center.y,center.z,{},0)
	w._graveyards[0].append(BODY)
	ck(not w._activate_local_ability(0,"recover_last_destroyed"), "cannot activate off center")
	w.free()
	await process_frame
	quit(failures)
