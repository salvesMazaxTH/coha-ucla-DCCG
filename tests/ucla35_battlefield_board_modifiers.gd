extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func board(effects: Array, hand := []) -> Control:
	var view := Board.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.brasa.cards, Decks.data.brasa.domains, Decks.data.farol.cards, Decks.data.farol.domains, 0, 23)
	view._opening._players[0].hand = hand
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	view._field_rotation.active_effects.assign(effects)
	return view

func put(view: Control, slot: Vector3i, power: int, flags := {}, id := "sineiro_sem_pressa") -> void:
	var live := {"summoning_sick": false, "owner": slot.x}
	live.merge(flags, true)
	view.set_card_at(slot.x, slot.y, slot.z, CardDB.card(id), power, live)

func pause_entry(view: Control) -> void:
	while view._animating_entry > 0 or view._resolving_card_fx:
		await process_frame

func run() -> void:
	var l0 := Vector3i(0,0,0)
	var l1 := Vector3i(0,0,1)
	var l2 := Vector3i(0,0,2)
	var l3 := Vector3i(0,0,3)
	var l4 := Vector3i(0,0,4)
	var r0 := Vector3i(0,1,0)
	var r2 := Vector3i(0,1,2)
	var a0 := Vector3i(1,0,0)
	var a1 := Vector3i(1,0,1)
	var reserve := Vector3i(0,3,0)
	var reserve2 := Vector3i(0,3,1)

	var locked := board(["no_move_in","no_move_out"], ["eliel_vigia_da_aurora"])
	put(locked,l0,3)
	put(locked,reserve,2)
	var locked_effects: Array = locked._field_rotation.active_effects
	ck(not locked._local_move_targets(reserve).has(l1) and locked._local_move_targets(reserve).has(r0), "sealed field blocks entry, trap field allows entry")
	ck(not locked._move_unit(reserve,l1) and not locked._combat_board[reserve].live.get("exhausted",false) and locked._filled[0] == 1, "blocked standard movement leaves the unit and Momentum untouched")
	ck(not Rules.move_by_effect(locked._combat_board,reserve,l1,locked_effects), "forced entry into the sealed field is also blocked")
	ck(locked._local_move_targets(l0).has(reserve2), "creatures can leave the sealed field")
	put(locked,r0,3,{},"rusco")
	ck(locked._local_move_targets(r0).is_empty() and not locked._move_unit(r0,reserve2), "neither retreat nor Mobilidade can leave the trap")
	locked._retreat_ally_by_effect(r0)
	ck(locked._combat_board.has(r0) and not locked._combat_board.has(reserve2), "forced retreat also cannot leave the trap")
	put(locked,Vector3i(0,1,2),4,{},"rinoceronte_quebra_ponte")
	put(locked,Vector3i(1,1,2),3,{"shield":true})
	locked._filled[0] = 3
	ck(not locked._activate_local_ability(0,"push_opposite") and locked._combat_board[Vector3i(1,1,2)].live.shield and locked._filled[0] == 3, "push cannot select a trapped enemy or consume its Shield")
	ck(locked._legal_targets(0,0).has(l1) and locked._play_local_card(0,0,l1), "direct deployment is not movement and can enter the sealed field")
	await pause_entry(locked)
	locked._field_rotation.active_effects[1] = ""
	ck(locked._local_move_targets(r0).has(reserve2) and locked._move_unit(r0,reserve2), "after the field rotates, the trapped creature can leave")
	locked.queue_free()
	await process_frame

	var move := board(["one_way_bridge","edge_toll"])
	put(move,l2,2)
	put(move,r2,2)
	move._filled[0] = 0
	ck(not move._move_unit(l2,r0) and move._combat_board.has(l2), "edge toll rejects an unpaid crossing")
	ck(not move._move_unit(r2,l1) and move._combat_board.has(r2), "bridge does not allow crossing back without Mobilidade")
	move._temp_orbs[0] = 1
	ck(move._move_unit(l2,r0) and move._temp_orbs[0] == 0 and move._filled[0] == 0 and move._combat_board[r0].live.exhausted, "bridge crossing pays toll from temporary Momentum and exhausts")
	await pause_entry(move)
	put(move,l2,2)
	ck(move._move_unit(l2,Vector3i(0,1,1)), "bridge crossing to a non-edge is free")
	move.queue_free()
	await process_frame

	var retreat := board(["free_retreat",""])
	put(retreat,l0,2)
	put(retreat,l1,2)
	ck(retreat._move_unit(l0,reserve) and not retreat._combat_board[reserve].live.get("exhausted",false), "first normal retreat keeps creature ready")
	await pause_entry(retreat)
	ck(retreat._move_unit(l1,reserve2) and retreat._combat_board[reserve2].live.get("exhausted",false), "second retreat in same turn exhausts")
	retreat.queue_free()
	await process_frame

	var display := board(["center_neighbors","ready_edges"])
	put(display,l2,3)
	put(display,l1,2)
	put(display,l3,4)
	put(display,r0,3)
	put(display,Vector3i(0,1,4),3,{"exhausted":true})
	display._render_combat_snapshot(display._combat_board,[])
	ck(display._slots[l2].card_power==5 and display._field_totals[0][0].text.ends_with(" 11"), "center bonus visible on card and totals")
	ck(display._slots[r0].card_power==4 and display._slots[Vector3i(0,1,4)].card_power==3 and display._field_totals[1][0].text.ends_with(" 7"), "only the ready edge has displayed bonus")
	display._field_rotation.active_effects.assign(["exactly_two",""])
	display.set_card_at(l3.x,l3.y,l3.z,{},0)
	display._render_combat_snapshot(display._combat_board,[])
	ck(display._slots[l2].card_power==4 and display._slots[l1].card_power==3 and display._slots[r0].card_power==3, "switch removes previous effects and displays exactly-two bonus")
	put(display,l4,1)
	display._render_combat_snapshot(display._combat_board,[])
	ck(display._slots[l2].card_power==3 and display._slots[l1].card_power==2, "third ally removes the displayed exactly-two bonus")
	display.queue_free()
	await process_frame

	var scoring := board(["ignore_lowest",""])
	put(scoring,l2,5)
	put(scoring,a0,3)
	put(scoring,a1,1)
	put(scoring,r0,3)
	scoring._update_dominance_hud()
	ck(scoring._slots[l2].card_power==5, "scoring omission does not modify the creature")
	scoring._opening._turn = 8
	await scoring.end_turn()
	ck(scoring._stars==[0,0] and scoring._combat_board[l2].power==5, "ignore-lowest prevents a star on the checkpoint without removing any unit")
	scoring.queue_free()
	await process_frame

	var wall := board(["first_damage_reduce",""])
	put(wall,l0,5)
	put(wall,l1,5)
	put(wall,a0,5)
	put(wall,r0,5)
	ck(wall._deal_local_effect_damage(1,l0,1).damage==0 and wall._combat_board[l0].damage==0, "wall reduces first damage by one")
	ck(wall._deal_local_effect_damage(1,l1,1).damage==1, "second ally hit on same side is not reduced")
	ck(wall._deal_local_effect_damage(0,a0,2).damage==1, "other side has its own damage reduction")
	ck(wall._deal_local_effect_damage(1,r0,1).damage==1, "wall does not protect the other field")
	await wall.end_turn()
	ck(wall._deal_local_effect_damage(1,l0,1).damage==0, "wall protection resets each turn")
	wall.queue_free()
	await process_frame

	var spells := board(["spell_discount",""],["bola_de_fogo"])
	put(spells,a0,5,{},"veska_loba_do_subsolo_real")
	put(spells,l0,5,{},"veska_loba_do_subsolo_real")
	spells._filled[0] = 3
	ck(not spells._legal_targets(0,0).has(a0), "spell discount does not remove Repulsao surcharge")
	spells._filled[0] = 4
	ck(spells._legal_targets(0,0).has(a0) and spells._play_local_card(0,0,a0) and spells._filled[0]==0 and spells._combat_board[a0].damage==2, "enemy spell pays discounted base plus full Repulsao")
	spells.queue_free()
	await process_frame
	quit(failures)
