extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const VETO := "veto_do_limiar"
const NEG := "negacao_de_neraqa"
const UNIT := "acolito_do_canto_baixo"
const NERIA := "neria_guia_do_vau"
const LEFT := Vector3i(0,0,0)
const REAR := Vector3i(0,Rules.RESERVE,0)
const ENEMY := Vector3i(1,0,0)
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func game(a: Array, b: Array) -> Control:
	var v = Board.instantiate()
	root.add_child(v)
	var deck: Dictionary = Decks.data.farol
	v.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,18)
	v._opening._players[0].hand = a
	v._opening._players[1].hand = b
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled = [10,10]
	return v
func put(v: Control, where: Vector3i, id: String, power: int) -> void:
	v.set_card_at(where.x,where.y,where.z,CardDB.card(id),power)
func run() -> void:
	var v := game([UNIT],[VETO])
	var prompts: Array[int] = []
	v.response_offered.connect(func(seat: int, _occupied: bool): prompts.append(seat))
	ck(v._play_local_card(0,0,REAR) and v._combat_board.has(REAR) and prompts.is_empty(), "opposing Veto cannot respond to the creature cast")
	v.free()
	v=game([NERIA],[VETO])
	put(v,LEFT,"serene",3)
	prompts = []
	v.response_offered.connect(func(seat: int, _occupied: bool): prompts.append(seat))
	ck(v._play_local_card(0,0,REAR) and v._combat_board.has(REAR) and v._has_next_unit_deploy(0) and prompts.is_empty(), "neither Serene nor opposing Veto can respond to an ETB")
	v.free()
	v=game([VETO],[UNIT])
	ck(v._play_local_card(0,0,-1), "Veto can arm during its owner's main turn")
	await v.end_turn()
	while v._animating_entry > 0:
		await process_frame
	var opp_rear := Vector3i(1,Rules.RESERVE,0)
	ck(v._play_local_card(1,0,opp_rear) and not v._combat_board.has(opp_rear), "armed Veto still counters the enemy's next eligible entry")
	ck(v._graveyards[1] == [UNIT] and v._destroyed_printed_power == 0 and v._entry_veto[0] == 0, "cancelled creature goes to grave without being destroyed")
	v.free()
	v=game([],[VETO])
	ck(v.request_combat() and v._priority.offered_seat() == 1 and v._priority.stack.is_empty(), "inactive gets one free empty-stack window before turn ends")
	ck(v._play_local_card(1,0,-1), "Veto arms during the inactive player's free end-window")
	for i in 30:
		if v._priority.active == 1:
			break
		await process_frame
	ck(v._priority.active == 1 and v._entry_veto[1] == 6, "Veto armed from the end-window survives its owner's upcoming turn")
	await v.end_turn()
	while v._animating_entry > 0:
		await process_frame
	v._opening._players[0].hand = [UNIT]
	ck(v._entry_veto[1] == 6 and v._play_local_card(0,0,REAR) and not v._combat_board.has(REAR) and v._entry_veto[1] == 0, "end-window Veto survives to stop the next opposing turn's creature")
	v.free()
	v=game([VETO],[])
	ck(v._play_local_card(0,0,-1) and v._entry_veto[0] == 6, "Veto can arm proactively on an empty stack")
	ck(not v._consume_entry_veto(1,"scamarlate_violeta") and v._entry_veto[0] == 6, "cost 7 passes without spending Veto")
	await v.end_turn()
	ck(v._entry_veto[0] == 6, "Veto stays armed through the opponent turn")
	await v.end_turn()
	ck(v._entry_veto[0] == 0, "Veto expires as its controller's next turn begins")
	v.free()
	v=game(["bola_de_fogo"],[NEG])
	put(v,ENEMY,UNIT,3)
	ck(v._play_local_card(0,0,ENEMY) and v._priority.offered_seat() == 1, "Negacao can respond to a spell")
	var sid := int(v._priority.stack.back().sid)
	v._accept_hotseat_handoff()
	v._selection = 0
	v._refresh_local()
	ck(v._counter_panel.visible and v._counter_rows.get_child_count() == 1, "picker exposes the legal pending spell")
	v._counter_rows.get_child(0).pressed.emit()
	ck(v._graveyards[0] == ["bola_de_fogo"] and v._graveyards[1] == [NEG] and v._current_power(v._combat_board,ENEMY) == 3 and v._filled[1] == 8 and v._priority.stack.is_empty(), "button counters by stable stack id for cost two, resolves no damage")
	ck(v._priority.stack_item(sid).is_empty(), "the chosen old stack id was removed")
	v.free()
	v=game(["afogar"],[NEG])
	put(v,ENEMY,UNIT,3)
	ck(v._play_local_card(0,0,ENEMY), "cost six spell is on the stack")
	sid = int(v._priority.stack.back().sid)
	v._filled[1] = 4
	ck(v._legal_targets(1,0).is_empty(), "cost six needs the additional three Momentum")
	v._filled[1] = 5
	ck(v._play_local_card(1,0,sid) and v._filled[1] == 0 and v._combat_board.has(ENEMY), "additional 3 is paid only for the higher-cost spell")
	v.free()
	v=game([], [NEG])
	ck(v._counter_extra({"id":NERIA,"enter_action":"grant_next_unit_own_field","source":REAR}) == -1 and v._counter_extra({"id":"ronan","move_action":"damage_if_precontrolled","source":LEFT}) == -1, "Negacao does not target automatic triggers")
	ck(v.play_priority_card(0,"instantaneo",{"seat":0,"id":"serene","activated_action":"survival_ward","paid_cost":2,"source":LEFT}), "activated ability goes to stack")
	sid = int(v._priority.stack.back().sid)
	ck(v._play_local_card(1,0,sid) and not v._survival_wards[0] and v._graveyards[0].is_empty(), "counters activated ability, not its source card")
	v.free()
	v=game([NERIA],[])
	put(v,LEFT,"serene",3)
	ck(v._local_ability_source(0,"serene_sacrifice") == LEFT, "Serene is a genuinely legal instant ability before the cast")
	prompts = []
	v.response_offered.connect(func(seat: int, _occupied: bool): prompts.append(seat))
	ck(v._play_local_card(0,0,REAR) and v._combat_board.has(REAR), "own summon lands without a meaningless self-pass")
	ck(prompts.is_empty() and v._priority.stack.is_empty() and v._has_next_unit_deploy(0), "own Ao Entrar resolves with no self-pass even when Serene could respond")
	ck(v._local_ability_source(0,"serene_sacrifice") == LEFT, "Serene remains usable again after own ETB finishes")
	v.free()
	v=game(["bola_de_fogo"],[NEG])
	put(v,LEFT,"serene",3)
	put(v,ENEMY,UNIT,3)
	ck(v._play_local_card(0,0,ENEMY) and v._priority.offered_seat() == 1,"the opposing player keeps a response to a real spell")
	sid = int(v._priority.stack.back().sid)
	ck(v._play_local_card(1,0,sid) and v._priority.offered_seat() == 0 and v._local_ability_source(0,"serene_sacrifice") == LEFT, "summoner may answer an actual opposing reaction with Serene")
	v.free()
	quit(failures)
