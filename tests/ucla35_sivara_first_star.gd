extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Builder := preload("res://scripts/ucla35/local_deck_builder.gd")
const STAR := "sivara_arauta_da_primeira_estrela"
const ALLY := Vector3i(0,0,0)
const ENEMY := Vector3i(1,1,0)
const REAR := Vector3i(0,Rules.RESERVE,0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func game(turn: int) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.farol
	v.start_match(d.cards,d.domains,d.cards,d.domains,0,31)
	v._opening._players[0].hand = [STAR]
	v._opening._players[1].hand = []
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._opening._turn = turn
	v._filled[0] = 8
	v._field_rotation.active_effects.assign(["", ""])
	return v

func unit(v: Control, cell: Vector3i, power: int) -> void:
	v.set_card_at(cell.x,cell.y,cell.z,CardDB.card("sineiro_sem_pressa"),power)

func settle(v: Control) -> void:
	for frame in 40:
		if v._animating_entry == 0:
			break
		await create_timer(0.01).timeout

func run() -> void:
	var d := CardDB.card(STAR)
	ck(Builder.is_playable(STAR) and d.cost == 3 and d.power == 2 and d.rarity == "mythic" and CardDB.essences_of(d).has("devocao") and CardDB.essences_of(d).has("furia"), "playable dual-domain Mythic 3/2")
	var v := game(5)
	unit(v,ALLY,2)
	ck(v._play_local_card(0,0,REAR) and v._stars == [1,0] and v._star_block_through_round == [3,0], "immediate star outside checkpoint from ordinary reserve entry")
	ck(v._star_board._stars == [1,0], "immediate gain reaches the real scoreboard")
	v._queue_on_enter(STAR,REAR,d.ucla35_on_enter)
	ck(v._stars == [1,0], "repeated ETB cannot award another star once one exists")
	v.free()

	v = game(7)
	unit(v,ALLY,2)
	ck(v._play_local_card(0,0,REAR) and v._stars == [1,0] and v._star_block_through_round == [4,0], "award tracks the actual round when played")
	await settle(v)
	await v.end_turn()
	ck(v._star_board._at_stake == -1, "HUD never previews a second star for the blocked seat")
	await v.end_turn()
	ck(v._stars == [1,0], "same checkpoint grants no second star and does not hand one to the losing side")
	v._opening._turn = 12
	await v.end_turn()
	ck(v._stars == [2,0], "normal scoring resumes at a later checkpoint")
	v.free()

	v = game(7)
	unit(v,ALLY,2)
	ck(v._play_local_card(0,0,REAR), "Sivara enters before opponent's second half of the round")
	await settle(v)
	await v.end_turn()
	v.set_card_at(ALLY.x,ALLY.y,ALLY.z,{},0)
	unit(v,ENEMY,3)
	await v.end_turn()
	ck(v._stars == [1,1], "opponent still scores if they win the actual checkpoint")
	v.free()

	v = game(7)
	unit(v,ALLY,4)
	unit(v,Vector3i(1,0,0),2)
	unit(v,Vector3i(1,0,1),1)
	v._field_rotation.active_effects[0] = "ignore_lowest"
	ck(v._play_local_card(0,0,REAR) and v._stars == [0,0] and v._star_block_through_round == [0,0], "uses real checkpoint modifiers, does not lock if no star was earned")
	v.free()

	var left := {ALLY:{"power":2}}
	var result := Rules.settle(left,[1,1],24,[],-1,[],[0])
	ck(result.stars == [1,1] and result.winner == 0 and result.tiebreak_power == [2,0], "round 12 uses Power if the leader is star-blocked and stars tie")
	quit(failures)
