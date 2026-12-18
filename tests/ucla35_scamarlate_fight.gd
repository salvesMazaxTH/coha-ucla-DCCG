extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const DRAGON := "scamarlate_violeta"
const BODY := "sineiro_sem_pressa"
var failures := 0

func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func board() -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	v.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,22)
	v._opening._players[0].hand = [DRAGON]
	v._opening._players[1].hand = []
	v._show_opening(v._opening.snapshot())
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled[0] = 8
	return v
func place(v: Control, slot: Vector3i, power: int, state := {}, id := BODY) -> void:
	var live := {"owner":slot.x,"summoning_sick":false}
	live.merge(state,true)
	v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(id),power,live)
func run() -> void:
	var ret := Vector3i(0,3,0)
	var enemy_ret := Vector3i(1,3,0)
	var foe := Vector3i(1,1,3)
	var other := Vector3i(1,0,0)
	var ally := Vector3i(0,0,0)
	var v := board()
	place(v,foe,5,{},DRAGON)
	place(v,other,2)
	place(v,ally,2)
	place(v,enemy_ret,2)
	ck(v._play_local_card(0,0,ret) and v._filled[0]==1 and v._combat_board[ret].power==6, "cost seven, printed power six, deploys in reserve")
	ck(v._slots[foe].highlighted and v._slots[other].highlighted and not v._slots[enemy_ret].highlighted and not v._slots[ally].highlighted, "one enemy in either front, even a cost-seven target")
	ck(not v._choose_enter_target(enemy_ret) and not v._choose_enter_target(ally), "reserve enemies and friendly units are not targetable")
	v._slots[foe].activated.emit()
	ck(not v._combat_board.has(foe) and v._combat_board.has(other) and v._combat_board[ret].damage==5 and v._current_power(v._combat_board,ret)==1, "one fight only, both damage amounts applied from snapshot")
	ck(v._combat_board[ret].live.summoning_sick, "fight does not ready or move Scamarlate")
	while v._animating_entry>0:
		await process_frame
	await v.end_turn()
	ck(v._combat_board[ret].damage==0, "fight damage clears after control check")
	v.free()
	var equal := board()
	place(equal,foe,6)
	ck(equal._play_local_card(0,0,ret) and not equal._combat_board.has(ret) and not equal._combat_board.has(foe), "equal Power kills both simultaneously")
	ck(equal._graveyards[0].has(DRAGON) and equal._graveyards[1].has(BODY), "tracks both deaths")
	equal.free()
	var shielded := board()
	place(shielded,foe,3,{"shield":true})
	ck(shielded._play_local_card(0,0,ret) and shielded._combat_board[foe].damage==0 and not shielded._combat_board[foe].live.shield and shielded._combat_board[ret].damage==3, "opponent shield blocks only one direction")
	shielded.free()
	var weakened := board()
	place(weakened,foe,7,{"poison":2})
	ck(weakened._play_local_card(0,0,ret) and not weakened._combat_board.has(foe) and weakened._combat_board[ret].damage==5, "fight uses actual Power after poison")
	weakened.free()
	var aldren := board()
	place(aldren,foe,5,{},"aldren_bastiao_dos_vivos")
	ck(aldren._deal_local_effect_damage(0,foe,3).damage == 0 and aldren._combat_board[foe].damage == 0, "ordinary spell damage still does not hit Inabalavel")
	ck(aldren._play_local_card(0,0,ret) and not aldren._combat_board.has(foe) and aldren._combat_board[ret].damage == 5, "forced Scamarlate fight hits and can destroy Aldren")
	aldren.free()
	var guarded := board()
	place(guarded,foe,4)
	var bodyguard := Vector3i(1,1,0)
	place(guarded,bodyguard,5,{},"aldren_bastiao_dos_vivos")
	ck(guarded._deal_local_effect_damage(0,foe,3).target == bodyguard and guarded._combat_board[bodyguard].damage == 0, "Aldren still intercepts non-duel damage for an ally")
	guarded._combat_board[bodyguard].live.erase("damage_guard_used")
	ck(guarded._play_local_card(0,0,ret), "Scamarlate opens the fight choice with two enemies")
	ck(guarded._choose_enter_target(foe) and not guarded._combat_board.has(foe) and guarded._combat_board[bodyguard].damage == 0 and not guarded._combat_board[bodyguard].live.has("damage_guard_used"), "Aldren does not intercept a separate duel with another creature")
	guarded.free()
	var empty := board()
	ck(empty._play_local_card(0,0,ret) and empty._pending_enter_target.is_empty() and empty._combat_board.has(ret), "without enemies, deploys normally and does not block play")
	empty.free()
	await process_frame
	quit(failures)
