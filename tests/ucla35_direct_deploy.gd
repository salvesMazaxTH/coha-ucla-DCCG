extends SceneTree
const View := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func view_with(hand: Array, seat := 0) -> Control:
	var stage := View.instantiate()
	root.add_child(stage)
	stage.start_match(Decks.data.farol.cards,Decks.data.farol.domains,Decks.data.brasa.cards,Decks.data.brasa.domains,seat,22)
	stage._opening._players[0].hand = []
	stage._opening._players[1].hand = []
	stage._opening._players[seat].hand = hand
	stage._show_opening(stage._opening.snapshot())
	stage.enable_local_play(seat==1)
	if seat==1:
		stage._accept_hotseat_handoff()
	stage._filled[seat] = 8
	stage._refresh_local()
	return stage
func point(stage: Control, position: Vector3i) -> Vector2:
	var card: Control = stage._slots[position]
	return card.get_global_transform_with_canvas() * (card.size * 0.5)
func run() -> void:
	var eliel := CardDB.card("eliel_vigia_da_aurora")
	var draco := CardDB.card("draco_lanca_aerea")
	var unit := CardDB.card("sineiro_sem_pressa")
	ck(eliel.cost==2 and eliel.power==2 and draco.cost==3 and draco.power==2, "keeps both costs and base Powers")
	var a := view_with(["eliel_vigia_da_aurora"])
	var own_left := Vector3i(0,0,1)
	var own_right := Vector3i(0,1,0)
	var reserve := Vector3i(0,3,0)
	a.set_card_at(0,0,0,unit,3)
	a.set_card_at(1,0,0,unit,2)
	a.set_card_at(1,1,0,unit,5)
	var targets: Array = a._legal_targets(0,0)
	ck(targets.has(own_left) and targets.has(reserve) and not targets.has(own_right) and not targets.has(Vector3i(1,0,1)) and not targets.has(Vector3i(0,0,0)), "Eliel gets own free squares in controlled front and reserve only")
	a._hand_view.card_released.emit(0,Vector2.ZERO,false)
	ck(a._slots[own_left].highlighted and a._slots[reserve].highlighted and not a._slots[own_right].highlighted, "hand selection highlights only legal squares")
	a._slots[own_left].activated.emit()
	ck(a._combat_board.has(own_left) and a._filled[0]==6 and Rules.totals(a._combat_board)[0][0]==5, "click deploys directly and counts Power immediately")
	ck(a._combat_board[own_left].live.summoning_sick and Rules.move_targets(a._combat_board,own_left).is_empty(), "direct play does not ready or exhaust as a move")
	a.queue_free()
	await process_frame
	var b := view_with(["draco_lanca_aerea","sineiro_sem_pressa"])
	b.set_card_at(0,0,0,unit,3)
	b.set_card_at(1,0,0,unit,3)
	b.set_card_at(1,1,0,unit,1)
	b._hand_view.card_dragged.emit(0,point(b,own_right))
	ck(b._slots[own_right].highlighted and not b._slots[own_left].highlighted and is_instance_valid(b._drag_ghost), "drag previews enemy-controlled front and excludes tied front")
	b._hand_view.card_released.emit(0,point(b,own_left),true)
	ck(not b._combat_board.has(own_left) and b._filled[0]==8 and b._selection==0, "dropping on illegal front spends nothing and keeps selection")
	b._hand_view.card_dragged.emit(0,point(b,own_right))
	b._hand_view.card_released.emit(0,point(b,own_right),true)
	ck(b._combat_board.has(own_right) and b._filled[0]==5 and b._combat_board[own_right].live.summoning_sick and Rules.totals(b._combat_board)[1][0]==2, "direct drop lands on own side and can flip control without being ready")
	ck(b._legal_targets(0,0).has(Vector3i(0,1,1)) and b._legal_targets(0,0).has(reserve) and not b._legal_targets(0,0).has(own_left), "Infiltration preserves the standard deployment to the newly controlled field")
	b.queue_free()
	await process_frame
	var c := view_with(["draco_lanca_aerea"],1)
	c.set_card_at(0,0,0,unit,4)
	for col in 5:
		c.set_card_at(1,3,col,unit,2)
	var hot := Vector3i(1,0,0)
	ck(c._visible_seat==1 and c._legal_targets(1,0).has(hot), "seat two can deploy directly with full reserve")
	c._hand_view.card_released.emit(0,Vector2.ZERO,false)
	ck(c._slots[hot].highlighted and not c._slots[Vector3i(0,0,1)].highlighted, "hot-seat highlights correct side")
	c._slots[hot].activated.emit()
	ck(c._combat_board.has(hot) and c._filled[1]==5, "seat two can click to deploy directly")
	c.queue_free()
	await process_frame
	quit(failures)
