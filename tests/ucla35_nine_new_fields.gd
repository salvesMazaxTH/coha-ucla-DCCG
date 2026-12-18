extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const R := preload("res://scripts/ucla35/dominance_rules.gd")
const Rotation := preload("res://scripts/ucla35/battlefield_rotation.gd")
const Notice := preload("res://scripts/ucla35/checkpoint_notice.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func make(effect: String) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.brasa
	v.start_match(d.cards,d.domains,d.cards,d.domains,0,12)
	v.enable_local_play(true)
	v._field_rotation.active_effects.assign([effect,""])
	v._opening._players[0].hand = []
	v._opening._players[1].hand = []
	return v
func unit(v, slot: Vector3i, power: int, id := "sineiro_sem_pressa", state := {}) -> void:
	v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(id),power,state)
func run() -> void:
	var seen := {}
	for seed_value in 256:
		var rotation := Rotation.new()
		rotation.reset(seed_value,0)
		for round_number in range(2,5):
			var z := rotation.advance(0,round_number)
			seen[rotation.active_effects[z]] = true
	ck(Rotation.IDS.size() == 21 and seen.size() == 21, "all 21 effects can appear in normal rotation")
	var l := Vector3i(0,0,0)
	var l2 := Vector3i(0,0,1)
	var foe := Vector3i(1,0,0)
	var reserve := Vector3i(0,R.RESERVE,0)
	var enemy_reserve := Vector3i(1,R.RESERVE,0)
	var v := make("sanctuary")
	unit(v,l,2)
	v._destroy_from_local_effect(1,l)
	ck(v._combat_board.has(l), "sanctuary blocks direct destruction")
	v._deal_local_effect_damage(1,l,3)
	v._check_field_casualties()
	ck(v._combat_board.has(l) and v._current_power(v._combat_board,l) == 0, "sanctuary keeps a mortally damaged zero-Power card alive")
	v._field_rotation.active_effects[0] = ""
	v._check_field_casualties()
	ck(not v._combat_board.has(l),"damage can become lethal when protection is gone")
	v.free()
	v = make("first_arrival_destroy")
	unit(v,l,3,"sineiro_sem_pressa",{"shield":true})
	v._queue_on_move(reserve,l)
	unit(v,l2,3)
	v._queue_on_move(reserve,l2)
	unit(v,foe,3)
	v._queue_on_move(enemy_reserve,foe)
	ck(not v._combat_board.has(l) and not v._combat_board.has(foe) and v._combat_board.has(l2), "first movement hazard triggers once per seat, and Escudo does not cover a field rule")
	ck(v._graveyards[0].size() == 1 and v._graveyards[1].size() == 1,"both hazard deaths are recorded")
	v.free()
	v = make("silence_move")
	unit(v,l,1,"batedor_das_cinzas")
	v._queue_on_move(reserve,l)
	ck(v._current_power(v._combat_board,l) == 1,"Ao Mover suppressed in the destination field")
	var right := Vector3i(0,1,0)
	unit(v,right,1,"batedor_das_cinzas")
	v._queue_on_move(reserve,right)
	ck(v._current_power(v._combat_board,right) == 2,"other fields still trigger Ao Mover")
	v.free()
	v = make("double_strongest")
	unit(v,l,3)
	unit(v,l2,3)
	unit(v,foe,5)
	ck(v._current_power(v._combat_board,l) == 6 and v._current_power(v._combat_board,l2) == 3 and v._current_power(v._combat_board,foe) == 10,"one doubled creature per side; leftmost wins ties")
	v._combat_board[l].damage = 1
	ck(v._current_power(v._combat_board,l) == 2 and v._current_power(v._combat_board,l2) == 6,"doubling follows the strongest as Power changes")
	v.free()
	v = make("small_company")
	unit(v,l,2); unit(v,l2,2); unit(v,foe,1)
	ck(v._current_power(v._combat_board,l) == 5 and v._current_power(v._combat_board,foe) == 4,"up to two creatures per side get plus three")
	unit(v,Vector3i(0,0,2),2)
	ck(v._current_power(v._combat_board,l) == 2 and v._current_power(v._combat_board,foe) == 4,"third creature turns off that side's bonus only")
	v._field_rotation.active_effects[0] = "packed_ranks"
	unit(v,Vector3i(0,0,3),2)
	ck(v._current_power(v._combat_board,l) == 2,"four units do not get full-lane bonus")
	unit(v,Vector3i(0,0,4),2)
	ck(v._current_power(v._combat_board,l) == 3 and v._current_power(v._combat_board,foe) == 1,"fifth unit activates plus one across the filled side")
	v.free()
	v = make("first_full_draw")
	v._field_revealed(0,3)
	for col in 5:
		unit(v,Vector3i(0,0,col),2)
	v._render_combat_snapshot(v._combat_board,[])
	ck(v._local_hand(0).size() == 2,"first side to fill really draws 2")
	for col in 5:
		unit(v,Vector3i(1,0,col),2)
	v._render_combat_snapshot(v._combat_board,[])
	ck(v._local_hand(1).is_empty(),"second side does not draw")
	v.free()
	v = make("")
	v._field_rotation._effect_order.assign(["star_truce","ready_edges","spell_discount"])
	unit(v,l,3)
	for turn in range(1,9):
		await v.end_turn()
	ck(v._skipped_star_rounds == [4] and v._stars == [0,0] and Notice.notice_kind(7,[4]) == "skipped", "Truce from normal reveal skips round 4 and shows an explicit overlay")
	v._opening._turn = 12
	await v.end_turn()
	ck(v._stars == [1,0],"next checkpoint still scores")
	v._field_rotation.active_effects[0] = "star_truce"
	v._skipped_star_rounds.clear()
	v._field_revealed(0,7)
	ck(v._skipped_star_rounds == [4],"Truce revealed by the round 4 swap still skips the checkpoint at the end of round 4")
	v.free()
	v = make("tiger_grove")
	for col in 4:
		unit(v,Vector3i(0,0,col),2)
	v._opening._turn = 8
	v._opening._active = 1
	v._priority.reset(1)
	await v.end_turn()
	var tigers: Array[Vector3i] = []
	for slot: Vector3i in v._combat_board:
		if v._catalog_id(v._combat_board[slot].definition) == "tigre_do_capim_alto":
			tigers.append(slot)
	ck(tigers.size() == 2 and tigers.has(Vector3i(0,0,4)) and tigers.any(func(slot): return slot.x == 1 and slot.y == 0),"exactly one Tiger for each seat appears in the active grove at round 5")
	ck(tigers.all(func(slot): return v._current_power(v._combat_board,slot) == 6) and v._try_grove_tigers(9).is_empty(),"Tigers share the real Ilva card and do not spawn again")
	await process_frame
	quit(failures)
