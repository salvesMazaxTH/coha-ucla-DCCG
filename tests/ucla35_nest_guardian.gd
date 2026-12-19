extends SceneTree
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Stage := preload("res://scenes/ucla35_board.tscn")
const NEST := "guardia_dos_ninhos"
const LEFT := Vector3i(0,0,0)
const RIGHT := Vector3i(0,1,0)
const MID := Vector3i(0,2,0)
const REAR := Vector3i(0,3,0)
const GUARD_FIELD := Vector3i(0,2,1)
const RESERVE_ALLY := Vector3i(0,3,1)
const ENEMY := Vector3i(1,1,0)
const DRACO := Vector3i(0,0,2)
var failures := 0
func _initialize() -> void: run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func run() -> void:
	var deck: Dictionary = Decks.data.brasa
	var ids: Array = deck.cards.duplicate()
	ids[0] = NEST
	var g := CardDB.card(NEST)
	ck(Opening.validate_deck(ids,deck.domains).is_empty() and g.cost == 5 and g.power == 3 and g.rarity == "epic" and g.essence == "natureza", "released Epic Nature guardian uses approved stats")
	var v: Control = Stage.instantiate()
	root.add_child(v)
	v.start_match(ids,deck.domains,deck.cards,deck.domains,0,101)
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._field_rotation.active_effects.assign(["",""])
	var cheap := CardDB.card("sineiro_sem_pressa")
	var draco := CardDB.card("draco_lanca_aerea")
	var rusco := CardDB.card("rusco")
	for entry in [[REAR,g],[LEFT,cheap],[RIGHT,rusco],[MID,cheap],[RESERVE_ALLY,cheap],[ENEMY,cheap],[DRACO,draco]]:
		var p: Vector3i = entry[0]
		v.set_card_at(p.x,p.y,p.z,entry[1],int(entry[1].power),{"summoning_sick":false})
	ck(Rules.totals(v._combat_board) == [[4,0],[2,2],[2,0]], "a Guardian in reserve is inactive")
	ck(v._move_unit(REAR,GUARD_FIELD) and v._combat_board[GUARD_FIELD].live.exhausted, "normal move activates aura even while Guardian is exhausted")
	ck(Rules.totals(v._combat_board) == [[6,0],[4,2],[7,0]] and v._current_power(v._combat_board,RESERVE_ALLY) == 2, "buffs cheap units across all three fields, not cost 3, enemies or reserve")
	while v._animating_entry > 0:
		await process_frame
	var draco_land := Vector3i(0,1,3)
	var rusco_land := Vector3i(0,0,3)
	ck(v._move_unit(DRACO,draco_land) and v._combat_board[draco_land].live.exhausted, "Draco crosses directly and exhausts")
	while v._animating_entry > 0:
		await process_frame
	ck(v._move_unit(RIGHT,rusco_land) and v._combat_board[rusco_land].live.exhausted, "Rusco crosses directly and exhausts")
	ck(v._deal_local_effect_damage(1,LEFT,2).damage == 2 and v._combat_board.has(LEFT), "buff affects how much damage a creature survives")
	var copy := Vector3i(0,1,1)
	v.set_card_at(copy.x,copy.y,copy.z,g,3)
	ck(v._current_power(v._combat_board,MID) == 6, "two active copies stack")
	v._combat_board[copy].live.constant_suppressed = true
	ck(v._current_power(v._combat_board,MID) == 4, "suppressed Constant stops granting its bonus")
	ck(v._return_local_unit(GUARD_FIELD,"hand") and not v._combat_board.has(LEFT) and v._current_power(v._combat_board,MID) == 2, "aura ends when its source leaves and lethal damage is rechecked")
	v.free()
	quit(failures)
