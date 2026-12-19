extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Fields := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const BA := "basilio_regente_das_bandeiras"
const DU := "durvan_o_ultimo_abrigo"
const PIRA := "pira_mundo"
const FILL := "sineiro_sem_pressa"
const A := Vector3i(0,0,0)
const B := Vector3i(1,0,0)
const OTHER := Vector3i(1,1,0)
const CENTER := Vector3i(0,2,0)
const REAR_A := Vector3i(0,Rules.RESERVE,0)
const REAR_B := Vector3i(1,Rules.RESERVE,0)
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func game(hand: Array) -> Control:
	var v = Board.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.farol
	v.start_match(d.cards,d.domains,d.cards,d.domains,0,18)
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
func run() -> void:
	ck(int(CardDB.card(DU).cost) == 3 and int(CardDB.card(DU).power) == 3, "Durvan costs 3 with 3 printed Power")
	var v := game([])
	plant(v,A,BA,int(CardDB.card(BA).power))
	plant(v,Vector3i(0,0,1),FILL,2)
	plant(v,B,FILL,7)
	plant(v,OTHER,FILL,1)
	plant(v,CENTER,FILL,1)
	var raw := Rules.totals(v._combat_board,[],false)
	var scored := Rules.settle(v._combat_board,[0,0],8)
	ck(raw[0]==[4,7] and scored.totals[0]==[8,7] and int(CardDB.card(BA).power)==2 and v._current_power(v._combat_board,A)==2, "Basilio doubles the side total, never a creature's individual power")
	ck(scored.stars == [1,0], "doubling wins a real checkpoint that otherwise would be lost")
	ck(v._field_power_trackers[0]._scores == [8,7] and v._field_power_trackers[0]._raw_scores == [4,7], "tracker stores highlighted practical and raw values")
	var excluded := Rules.settle(v._combat_board,[0,0],8,["ignore_lowest",""])
	ck(excluded.raw_totals[0] == [2,0] and excluded.totals[0] == [4,0], "checkpoint exclusions are applied before multiplying")
	v._combat_board[A].live["constant_suppressed"] = true
	ck(Rules.totals(v._combat_board)[0] == [4,7], "suppression also disables the multiplier")
	v.free()
	v=game([])
	plant(v,A,DU,4)
	plant(v,B,FILL,1)
	plant(v,OTHER,FILL,1)
	v._deal_local_effect_damage(0,B,4)
	v._destroy_from_local_effect(0,OTHER)
	ck(v._combat_board.has(B) and v._current_power(v._combat_board,B)==0 and not v._combat_board.has(OTHER), "Durvan protects both teams only in his battlefield")
	ck(v._return_local_unit(A,"hand") and not v._combat_board.has(B), "marked lethal damage kills on losing the protection")
	plant(v,REAR_A,DU,4)
	plant(v,Vector3i(0,Rules.RESERVE,1),FILL,1)
	plant(v,REAR_B,FILL,1)
	v._destroy_from_local_effect(1,Vector3i(0,Rules.RESERVE,1))
	v._destroy_from_local_effect(0,REAR_B)
	ck(v._combat_board.has(Vector3i(0,Rules.RESERVE,1)) and not v._combat_board.has(REAR_B), "Retaguardas are distinct zones, Durvan does not protect the other reserve")
	v.free()
	v=game([PIRA])
	plant(v,A,FILL,3)
	plant(v,B,FILL,4)
	plant(v,OTHER,FILL,2)
	plant(v,REAR_B,FILL,1)
	ck(v._legal_targets(0,0)==[0,1,2,3,4], "all five zones are selectable")
	v._on_local_release(0,Vector2.ZERO,false)
	ck(v._card_overlay.find_child("IllustratedChoicePrompt",true,false) != null and v._card_overlay.find_child("ChoiceTile0",true,false) != null and v._card_overlay.find_child("ChoiceTile1",true,false) != null and v._filled[0] == 10, "Pira exposes two illustrated modes without spending Momentum")
	v._card_overlay.find_child("ChoiceTile1",true,false).pressed.emit()
	ck(v._pira_picker.get_child_count()==4 and v._pira_picker.find_child("PiraZone3",true,false)==null, "field mode highlights only the three fields plus a back button")
	v._pira_picker.find_child("PiraZone0",true,false).pressed.emit()
	ck(not v._combat_board.has(A) and v._combat_board[B].damage==3 and v._combat_board[OTHER].damage==0 and v._combat_board[REAR_B].damage==0 and v._filled[0]==3, "selected battlefield takes 3 on both sides at cost seven")
	v.free()
	v=game([PIRA])
	plant(v,REAR_A,FILL,2)
	plant(v,REAR_B,FILL,3)
	plant(v,Vector3i(1,Rules.RESERVE,1),FILL,3,{"shield":true})
	plant(v,B,FILL,4)
	v._on_local_release(0,Vector2.ZERO,false)
	v._card_overlay.find_child("ChoiceTile0",true,false).pressed.emit()
	ck(v._pira_picker.get_child_count()==3 and v._pira_picker.find_child("PiraZone0",true,false)==null, "reserve mode only highlights the two reserves")
	v._pira_picker.find_child("PiraZone4",true,false).pressed.emit()
	ck(v._combat_board[REAR_B].damage==2 and v._combat_board[REAR_A].damage==0 and v._combat_board[B].damage==0, "Pira targets just the chosen reserve for two")
	ck(v._combat_board[Vector3i(1,Rules.RESERVE,1)].live.shield and v._combat_board[Vector3i(1,Rules.RESERVE,1)].damage==2, "Pira bypasses Escudo without consuming it")
	v.free()
	quit(failures)
