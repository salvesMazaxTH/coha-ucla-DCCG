extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Fields := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const KAELMA := "kaelma_ponta_da_incursao"
const NESRA := "nesra_ladra_de_juramentos"
const PLAIN := "acolito_do_canto_baixo"
const LOBO := "lobo_de_tapete"
const REAR := Vector3i(0, Rules.RESERVE, 0)
const LEFT := Vector3i(0,0,0)
const RIGHT := Vector3i(0,1,0)
const CENTER := Vector3i(0,Rules.MIDDLE_FIELD,0)
const ENEMY := Vector3i(1,0,0)
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func fixture(hand: Array) -> Control:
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
	v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(id),power,live)
func settle(v: Control) -> void:
	for i in range(20):
		if v._animating_entry == 0:
			return
		await create_timer(0.05).timeout
func run() -> void:
	var v := fixture([PLAIN])
	v._opening._turn = 7
	plant(v,REAR,KAELMA,2,{"summoning_sick":false})
	plant(v,ENEMY,PLAIN,4)
	plant(v,RIGHT,PLAIN,3)
	ck(v._slots[REAR].card_definition.battlefield_power_scale == 1.0 and v._slots[ENEMY].card_definition.battlefield_power_scale == 1.25 and v._slots[RIGHT].card_definition.battlefield_power_scale == 1.25, "only battlefield power badge is scaled, both players")
	ck(v._move_unit(REAR,LEFT) and v._incursion_zone(0) == 0, "moving into a field not controlled triggers the permit")
	await settle(v)
	var target := Vector3i(0,0,1)
	ck(v._legal_targets(0,0).has(target) and not v._legal_targets(0,0).has(CENTER), "permit allows only its own lane plus reserve")
	ck(v._play_local_card(0,0,target) and v._incursion_zone(0) == -1 and v._combat_board[target].live.incursion_sacrifice_round == 4, "next unit enters and gets the sacrifice marker")
	# Make the temporary unit the deciding Power in the actual checkpoint.
	v._combat_board[target].power = 4
	v._combat_board[target].live["shield"] = true
	await settle(v)
	await v.end_turn()
	ck(v._combat_board.has(target), "unit is still alive at end of the first player's turn")
	v._field_rotation.active_effects[0] = "sanctuary"
	await v.end_turn()
	ck(v._stars[0] == 1 and not v._combat_board.has(target) and v._graveyards[0].has(PLAIN), "unit scores before sacrifice, even with Escudo and sanctuary")
	v.free()
	v = fixture([PLAIN])
	plant(v,REAR,KAELMA,2,{"summoning_sick":false})
	plant(v,LEFT + Vector3i(0,0,1),PLAIN,2)
	ck(v._move_unit(REAR,LEFT) and v._incursion_zone(0) == -1, "does not trigger if the field was already controlled")
	v.free()
	v = fixture([NESRA])
	plant(v,ENEMY,LOBO,1)
	plant(v,Vector3i(1,1,0),PLAIN,5)
	ck(v._current_power(v._combat_board,ENEMY) == 2, "Lobo starts with the edge bonus")
	ck(v._play_local_card(0,0,REAR), "Nesra really enters from hand")
	ck(v._current_power(v._combat_board,ENEMY) == 1 and v._combat_board[REAR].live.stolen_constant.ucla35_edge_power_bonus == 1, "only the eligible enemy loses the constant and Nesra gains it")
	ck(v._current_power(v._combat_board,REAR) == 2, "the borrowed edge effect is dormant in reserve")
	await settle(v)
	v._combat_board[REAR].live["summoning_sick"] = false
	ck(v._move_unit(REAR,CENTER) and v._current_power(v._combat_board,CENTER) == 3 and v._slots[CENTER].card_definition.battlefield_power_scale == 1.25, "borrowed effect works in its proper position, including central battlefield badge")
	v.free()
	v = fixture([NESRA])
	plant(v,ENEMY,LOBO,1,{"shield":true})
	ck(v._play_local_card(0,0,REAR) and not v._combat_board[ENEMY].live.shield and not v._combat_board[REAR].live.has("stolen_constant") and v._current_power(v._combat_board,ENEMY) == 2, "Escudo blocks the theft but is spent")
	v.free()
	v = fixture([NESRA])
	v._destroyed_printed_power = 6
	plant(v,ENEMY,"jeff",1)
	ck(v._play_local_card(0,0,REAR) and v._current_power(v._combat_board,REAR) == 6 and v._current_power(v._combat_board,ENEMY) == 1, "Jeff falls back to printed Power and Nesra inherits the ongoing tally")
	v._destroyed_printed_power += 3
	v._sync_death_power(v._combat_board)
	ck(v._current_power(v._combat_board,REAR) == 9 and v._current_power(v._combat_board,ENEMY) == 1, "later deaths update only the current bearer")
	v.free()
	v = fixture([NESRA])
	plant(v,ENEMY,"aldren_bastiao_dos_vivos",5)
	ck(v._play_local_card(0,0,REAR) and bool(Fields.constant_value(v._combat_board[REAR],"ucla35_damage_guard")) and not bool(Fields.constant_value(v._combat_board[ENEMY],"ucla35_damage_guard")), "Aldren loses only his continuous redirect, not his keyword")
	ck("inabalavel" in v._combat_board[ENEMY].definition.keywords and "inabalavel" not in v._combat_board[REAR].definition.keywords, "keywords never cross with the stolen effect")
	v.free()
	var offsite_donor := Vector3i(1,1,0)
	var swap_target := Vector3i(1,Rules.MIDDLE_FIELD,0)
	v = fixture([NESRA])
	plant(v,ENEMY,LOBO,1)
	v._destroyed_printed_power = 7
	ck(CardDB.card(NESRA).cost == 4 and v._play_local_card(0,0,REAR), "Nesra costs 4 and still steals on entry")
	plant(v,offsite_donor,"jeff",1)
	await settle(v)
	v._combat_board[REAR].live["summoning_sick"] = false
	ck(v._move_unit(REAR,CENTER) and not v._optional_constant_swap(), "a Constant in another field never opens the swap prompt")
	await settle(v)
	v._combat_board[CENTER].live["exhausted"] = false
	ck(v._move_unit(CENTER,REAR), "Nesra can return to reserve and advance again")
	await settle(v)
	v._combat_board[REAR].live["exhausted"] = false
	plant(v,swap_target,"jeff",1)
	ck(v._move_unit(REAR,CENTER) and v._optional_constant_swap(), "one eligible target still presents a real optional choice")
	ck(v._affordable_effect_candidates(v._pending_enter_target) == [swap_target], "only enemies with a Constant in the destination field are shown")
	ck(not v._choose_enter_target(offsite_donor), "manual selection also rejects an enemy in another field")
	await settle(v)
	ck(not v._combat_button.disabled, "skip button enabled after the move animation")
	v._combat_button_pressed()
	ck(not v._optional_constant_swap() and v._current_power(v._combat_board,CENTER) == 3 and v._current_power(v._combat_board,swap_target) == 7, "decline resumes play and preserves both Constants")
	v._combat_board[CENTER].live["exhausted"] = false
	ck(v._move_unit(CENTER,REAR) and not v._optional_constant_swap(), "retreat cannot offer a swap")
	await settle(v)
	v._combat_board[REAR].live["exhausted"] = false
	ck(v._move_unit(REAR,CENTER) and v._choose_enter_target(swap_target), "choose an eligible enemy to exchange actual Constant effects")
	ck(v._current_power(v._combat_board,CENTER) == 7 and v._current_power(v._combat_board,swap_target) == 2, "death tally and edge effect transfer in opposite directions")
	ck(v._combat_board[swap_target].live.has("lost_constant"), "Jeff keeps the printed effect disabled while he holds a different one")
	v.free()
	var captain := "capita_bone_de_lado"
	v = fixture([captain])
	var a := LEFT
	var b := LEFT + Vector3i(0,0,1)
	var c := LEFT + Vector3i(0,0,2)
	plant(v,a,PLAIN,2)
	plant(v,b,PLAIN,4)
	plant(v,c,PLAIN,3)
	plant(v,RIGHT,PLAIN,7)
	plant(v,ENEMY,PLAIN,3)
	ck(CardDB.card(captain).rarity == "epic" and CardDB.card(captain).power == 2 and v._play_local_card(0,0,REAR), "Captain is a legal 3-cost epic and triggers from reserve")
	await settle(v)
	ck(v._choose_enter_target(a) and not v._choose_enter_target(a) and not v._choose_enter_target(RIGHT) and not v._choose_enter_target(ENEMY), "first choice locks the field and excludes itself and enemies")
	ck(v._choose_enter_target(b) and v._pending_enter_target.is_empty(), "second distinct allied target commits the effect")
	await settle(v)
	ck(v._combat_board[a].power == 3 and v._combat_board[b].power == 5 and v._combat_board[c].power == 3 and not v._combat_board[a].live.has("temporary_power"), "only the two chosen allies gain permanent power")
	ck(Rules.move_by_effect(v._combat_board,a,Vector3i(0,Rules.RESERVE,1)) and v._combat_board[Vector3i(0,Rules.RESERVE,1)].power == 3, "permanent power stays on the ally when it retreats")
	v.free()
	v = fixture([captain])
	plant(v,a,PLAIN,2)
	plant(v,b,PLAIN,4)
	ck(v._play_local_card(0,0,REAR), "Captain can be played a second time in a separate fixture")
	await settle(v)
	ck(v._choose_enter_target(a) and v._finish_enter_choice(), "confirming with only one target is allowed")
	ck(v._combat_board[a].power == 3 and v._combat_board[b].power == 4, "confirmation with one target buffs only that ally")
	v.free()
	var maressa := "maressa_regente_do_brado"
	v = fixture([maressa])
	for col in 5:
		plant(v,Vector3i(0,0,col),PLAIN,2)
	plant(v,RIGHT,PLAIN,3)
	plant(v,ENEMY,PLAIN,5)
	ck(CardDB.card(maressa).cost == 6 and CardDB.card(maressa).power == 3 and v._play_local_card(0,0,REAR), "Maressa enters from hand")
	await settle(v)
	ck(not v._choose_enter_target(ENEMY) and not v._choose_enter_target(REAR) and v._choose_enter_target(a), "clicking an allied creature chooses its battlefield, never reserve or an enemy")
	ck(Rules.totals(v._combat_board)[0] == [20,5] and v._combat_board[RIGHT].power == 3 and v._combat_board[REAR].power == 3, "Maressa grants +10 across five allies and affects no other zone or enemy")
	v.free()
	quit(failures)
