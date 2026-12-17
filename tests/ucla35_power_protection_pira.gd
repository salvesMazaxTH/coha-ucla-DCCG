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
	var v := game([])
	plant(v,A,BA,3)
	plant(v,Vector3i(0,0,1),FILL,2)
	plant(v,B,FILL,8)
	plant(v,OTHER,FILL,1)
	plant(v,CENTER,FILL,1)
	var raw := Rules.totals(v._combat_board,[],false)
	var scored := Rules.settle(v._combat_board,[0,0],6)
	ck(raw[0]==[5,8] and scored.totals[0]==[10,8] and v._current_power(v._combat_board,A)==3, "Basilio doubles the side total, never a creature's individual power")
	ck(scored.stars == [1,0], "doubling wins a real checkpoint that otherwise would be lost")
	ck(v._field_power_trackers[0]._scores == [10,8] and v._field_power_trackers[0]._raw_scores == [5,8], "tracker stores highlighted practical and raw values")
	var excluded := Rules.settle(v._combat_board,[0,0],6,["ignore_lowest",""])
	ck(excluded.raw_totals[0] == [3,0] and excluded.totals[0] == [6,0], "checkpoint exclusions are applied before multiplying")
	v._combat_board[A].live["constant_suppressed"] = true
	ck(Rules.totals(v._combat_board)[0] == [5,8], "suppression also disables the multiplier")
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
	v._selection=0
	v._refresh_local()
	ck(v._counter_panel.visible and v._counter_rows.get_child_count()==5, "Pira exposes mode and zone in real UI")
	v._counter_rows.get_child(0).pressed.emit()
	ck(not v._combat_board.has(A) and v._combat_board[B].damage==3 and v._combat_board[OTHER].damage==0 and v._combat_board[REAR_B].damage==0 and v._filled[0]==3, "selected battlefield takes 3 on both sides at cost seven")
	v.free()
	v=game([PIRA])
	plant(v,REAR_A,FILL,2)
	plant(v,REAR_B,FILL,3)
	plant(v,Vector3i(1,Rules.RESERVE,1),FILL,2,{"shield":true})
	plant(v,B,FILL,4)
	ck(v._play_local_card(0,0,4) and v._combat_board[REAR_B].damage==2 and v._combat_board[REAR_A].damage==0 and v._combat_board[B].damage==0, "Pira targets just the chosen reserve for two")
	ck(not v._combat_board[Vector3i(1,Rules.RESERVE,1)].live.shield and v._combat_board[Vector3i(1,Rules.RESERVE,1)].damage==0, "hostile Escudo still absorbs area damage")
	v.free()
	quit(failures)
