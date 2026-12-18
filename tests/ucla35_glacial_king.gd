extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Builder := preload("res://scripts/ucla35/local_deck_builder.gd")
const KING := "rei_gelado"
const BLOCK := "bloco_glacial"
const REAR := Vector3i(0,Rules.RESERVE,0)
const LEFT := Vector3i(0,0,0)
const RIGHT := Vector3i(0,1,0)
const CENTER := Vector3i(0,Rules.MIDDLE_FIELD,2)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func game() -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.farol
	v.start_match(d.cards,d.domains,d.cards,d.domains,0,76)
	v._opening._players[0].hand = [KING]
	v._opening._players[1].hand = []
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled[0] = 10
	v._field_rotation.active_effects[0] = ""
	v._field_rotation.active_effects[1] = ""
	return v

func settle(v: Control) -> void:
	for frame in 40:
		if v._animating_entry == 0:
			break
		await create_timer(0.01).timeout

func blocks(v: Control) -> Array:
	return v._combat_board.keys().filter(func(pos): return v._combat_board[pos].definition.get("_ucla35_id","") == BLOCK)

func run() -> void:
	var v := game()
	check(Builder.is_playable(KING) and not Builder.is_playable(BLOCK) and CardDB.card(KING).power == 7 and CardDB.card(BLOCK).cost == 0, "King is draftable with printed Power 7; Block costs zero and is undraftable")
	check(ResourceLoader.exists("res://assets/portraits/" + CardDB.card(BLOCK).art), "original native Block artwork is imported")
	v._play_local_card(0,0,REAR)
	check(blocks(v).is_empty(), "playing the King does not trigger Ao Mover")
	await settle(v)
	v._combat_board[REAR].live["summoning_sick"] = false
	v.set_card_at(1,Rules.MIDDLE_FIELD,0,CardDB.card("sineiro_sem_pressa"),2)
	check(v._move_unit(REAR,CENTER), "King moves into the new third center slot")
	var middle_blocks := blocks(v)
	check(middle_blocks.size() == 1 and middle_blocks.all(func(pos): return pos.x == 1 and pos.y == Rules.MIDDLE_FIELD and pos.z in [1,2]), "center receives exactly one Block in a vacant enemy position")
	await settle(v)
	v._combat_board[CENTER].live["exhausted"] = false
	check(v._move_unit(CENTER,REAR) and blocks(v) == middle_blocks, "retreating does not summon any additional Blocks")
	await settle(v)
	v._combat_board[REAR].live["exhausted"] = false
	v.set_card_at(1,0,0,CardDB.card("sineiro_sem_pressa"),2)
	check(v._move_unit(REAR,LEFT), "King advances into a flank")
	var spawned := blocks(v).filter(func(pos): return pos.y == LEFT.y)
	check(spawned.size() == 2 and spawned.all(func(pos): return pos.x == 1 and pos.y == 0 and pos.z != 0 and v._combat_board[pos].power == 0), "two distinct unoccupied enemy slots of the chosen flank get real zero-Power Blocks")
	if not spawned.is_empty():
		var slot: Vector3i = spawned.front()
		v._combat_board[slot].live.erase("summoning_sick")
		check(Rules.move_targets(v._combat_board, slot).is_empty(), "ready Block cannot clear its space with an ordinary retreat")
	v.free()
	v = game()
	v.set_card_at(0,Rules.RESERVE,0,CardDB.card(KING),7,{"summoning_sick":false})
	for col in 4:
		v.set_card_at(1,1,col,CardDB.card("sineiro_sem_pressa"),2)
	check(v._move_unit(REAR,RIGHT) and blocks(v) == [Vector3i(1,1,4)], "one free opposing space yields one Block and never overwrites a creature")
	v.free()
	v = game()
	v.set_card_at(0,Rules.RESERVE,0,CardDB.card(KING),7,{"summoning_sick":false})
	for col in 3:
		v.set_card_at(1,Rules.MIDDLE_FIELD,col,CardDB.card("sineiro_sem_pressa"),2)
	check(v._move_unit(REAR,CENTER) and blocks(v).is_empty() and v._combat_board.size() == 4, "full enemy center remains unchanged")
	v.free()
	quit(failures)
