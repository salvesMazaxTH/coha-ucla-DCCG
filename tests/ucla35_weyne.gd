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
func run() -> void:
	var weyne := CardDB.card("weyne")
	ck(weyne.cost == 3 and weyne.power == 2 and weyne.keywords.is_empty() and weyne.get("effects",[]).is_empty(), "Weyne keeps cost and Power, replaces legacy effects")
	var view := Board.instantiate()
	root.add_child(view)
	ck(view.start_match(Decks.data.farol.cards,Decks.data.farol.domains,Decks.data.brasa.cards,Decks.data.brasa.domains,0,12).is_empty(), "prototype decks are legal")
	view._opening._players[0].hand = ["weyne"]
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	var origin := Vector3i(0,3,0)
	var destination := Vector3i(0,0,0)
	var injured := Vector3i(1,0,4)
	var ally := Vector3i(0,0,1)
	var remote := Vector3i(1,1,0)
	var reserve := Vector3i(1,3,0)
	var fixture := CardDB.card("sineiro_sem_pressa")
	for col in 4:
		view.set_card_at(1,0,col,fixture,col+1)
	view.set_card_at(1,0,4,fixture,3,{"damage":2,"shield":true})
	for coord: Vector3i in [ally,remote,reserve]:
		view.set_card_at(coord.x,coord.y,coord.z,fixture,3)
	view._filled[0] = 3
	ck(view._play_local_card(0,0,origin) and view._pending_enter_target.is_empty() and view._opening._players[0].hand.is_empty(), "deploying Weyne neither draws nor triggers")
	while view._animating_entry > 0:
		await process_frame
	view._combat_board[origin].live.erase("summoning_sick")
	ck(view._move_unit(origin,destination), "Weyne moves from reserve to field")
	var choice: Dictionary = view._pending_enter_target.duplicate()
	var eligible: Array[Vector3i] = view._effect_candidates(choice) if not choice.is_empty() else []
	ck(eligible == [Vector3i(1,0,1),Vector3i(1,0,2),injured], "bounded by current Power and restricted to enemy destination field")
	ck(not view._choose_enter_target(ally) and not view._choose_enter_target(remote) and not view._choose_enter_target(reserve), "reject ally, other field and reserve")
	var initial: int = Rules.totals(view._combat_board)[0][1]
	ck(view._choose_enter_target(injured), "injured printed Power 5 is a legal target")
	var unit: Dictionary = view._combat_board[injured]
	ck(unit.power - unit.damage == 3 and unit.damage == 2 and not unit.live.shield, "Weyne removes shield instead of lowering Power")
	choice.target = injured
	view._resolve_move_effect(choice)
	ck(unit.power - unit.damage == 1 and unit.damage == 2, "without shield, Power becomes one and damage stays marked")
	ck(Rules.totals(view._combat_board)[0][1] == initial - 2, "control totals see reduction before cleanup")
	unit.power += 1
	unit.live.temporary_power += 1
	ck(unit.power - unit.damage == 2, "later Power buffs still apply")
	var result := Rules.settle(view._combat_board,[0,0],6)
	var restored: Dictionary = result.board[injured]
	ck(result.totals[0][1] == initial - 1 and restored.power == 5 and restored.damage == 0 and not restored.live.has("temporary_power"), "check sees updated Power, then restores")
	var out_of_range := Vector3i(1,0,2)
	view._combat_board[out_of_range].power = 4
	choice.target = out_of_range
	view._resolve_move_effect(choice)
	ck(view._combat_board[out_of_range].power == 4, "target becoming ineligible before resolution is untouched")
	view._queue_on_move(destination,origin)
	ck(view._pending_enter_target.is_empty(), "returning to reserve does not trigger")
	view.queue_free()
	await process_frame
	quit(failures)
