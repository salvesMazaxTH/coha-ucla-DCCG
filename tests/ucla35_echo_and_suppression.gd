extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Fields := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const ARAUTO := "arauto_repeteco"
const TERCIO := "tercio_calador_de_ecos"
const SARGA := "sarga_quebra_porticos"
const LOBO := "lobo_de_tapete"
const PLAIN := "acolito_do_canto_baixo"
const REAR := Vector3i(0,Rules.RESERVE,0)
const LEFT := Vector3i(0,0,0)
const RIGHT := Vector3i(0,1,0)
const ONE := Vector3i(1,0,0)
const TWO := Vector3i(1,0,1)
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	failures += int(not ok)
func game(hand: Array) -> Control:
	var v = Board.instantiate()
	root.add_child(v)
	var deck: Dictionary = Decks.data.farol
	v.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,18)
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled[0] = 10
	v._field_rotation.active_effects[0] = ""
	v._field_rotation.active_effects[1] = ""
	return v
func plant(v: Control, slot: Vector3i, id: String, power: int, live := {}) -> void:
	v.set_card_at(slot.x, slot.y, slot.z, CardDB.card(id), power, live)
func settle(v: Control) -> void:
	for i in range(20):
		if v._animating_entry == 0:
			return
		await create_timer(0.05).timeout
func run() -> void:
	var v := game([SARGA])
	plant(v,REAR,ARAUTO,3)
	plant(v,ONE,PLAIN,3)
	plant(v,TWO,PLAIN,3)
	ck(CardDB.card(ARAUTO).rarity == "mythic" and Fields.constant_value(v._combat_board[REAR],"ucla35_double_ally_enter"), "Arauto is a mythic with its live aura in reserve")
	ck(v._play_local_card(0,0,LEFT) and v._affordable_effect_candidates(v._pending_enter_target).size() == 2, "first targeted enter still asks before second resolves")
	await settle(v)
	ck(v._choose_enter_target(TWO) and not v._combat_board.has(TWO) and not v._combat_board.has(ONE), "second enter resolves with another legal target")
	ck(v._graveyards[1].size() == 2, "exactly two casualties are recorded")
	v.free()
	v = game(["ilva_irma_dos_tigres"])
	plant(v,REAR,ARAUTO,3)
	plant(v,Vector3i(0,Rules.RESERVE,1),ARAUTO,3)
	ck(v._play_local_card(0,0,Vector3i(0,Rules.RESERVE,2)), "Ilva casts with two repeat sources active")
	var tiger_count := 0
	for slot: Vector3i in v._battlefield_units():
		if v._catalog_id(v._combat_board[slot].definition) == "tigre_do_capim_alto":
			tiger_count += 1
	ck(tiger_count == 2, "repeats do not stack and create just two tigers")
	v.free()
	v = game([])
	plant(v,REAR,TERCIO,3,{"summoning_sick":false})
	plant(v,LEFT,LOBO,1)
	plant(v,ONE,ARAUTO,3)
	plant(v,TWO,LOBO,1,{"shield":true})
	plant(v,RIGHT,LOBO,1)
	var dest := Vector3i(0,0,1)
	v._opening._turn = 5
	ck(v._move_unit(REAR,dest), "Tercio moves to a field")
	ck(v._combat_board[dest].live.move_once_spent, "suppression is spent once per life")
	ck(not Fields.constant_value(v._combat_board[LEFT],"ucla35_edge_power_bonus") and not Fields.constant_value(v._combat_board[ONE],"ucla35_double_ally_enter"), "both allied and enemy Constants in the field are turned off")
	ck(Fields.constant_value(v._combat_board[TWO],"ucla35_edge_power_bonus") and not v._combat_board[TWO].live.shield and v._current_power(v._combat_board,RIGHT) == 2, "hostile Escudo blocks the debuff and other fields are untouched")
	await settle(v)
	await v.end_turn()
	ck(not Fields.constant_value(v._combat_board[ONE],"ucla35_double_ally_enter"), "suppression persists into the opponent's turn in the same round")
	await v.end_turn()
	ck(Fields.constant_value(v._combat_board[ONE],"ucla35_double_ally_enter") and v._current_power(v._combat_board,LEFT) == 2, "suppression clears after round scoring")
	v._combat_board[dest].live["exhausted"] = false
	ck(v._move_unit(dest,REAR), "Tercio can withdraw")
	await settle(v)
	v._combat_board[REAR].live["exhausted"] = false
	ck(v._move_unit(REAR,dest) and Fields.constant_value(v._combat_board[ONE],"ucla35_double_ally_enter"), "returning to the field does not spend it again")
	v.free()
	quit(failures)
