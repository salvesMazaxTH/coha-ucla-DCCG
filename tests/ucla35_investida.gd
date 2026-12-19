extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Online := preload("res://scripts/ucla35/online_board.gd")
const SPELL := "investida_da_manada"
const BODY := "sineiro_sem_pressa"
const L := Vector3i(0,0,0)
const C := Vector3i(0,2,0)
const R := Vector3i(0,1,0)
const RESERVE := Vector3i(0,3,0)
const ENEMY := Vector3i(1,1,0)
var failures := 0
func _initialize() -> void: run.call_deferred()
func ck(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)
func run() -> void:
	var deck: Dictionary = Decks.data.brasa
	var ids: Array = deck.cards.duplicate()
	ids[0] = SPELL
	var spell := CardDB.card(SPELL)
	ck(Opening.validate_deck(ids,deck.domains).is_empty() and spell.cost == 5 and spell.speed == "rapido", "released Nature five-Momentum Fast spell fits legal deck")
	var v: Control = Stage.instantiate()
	root.add_child(v)
	v.start_match(ids,deck.domains,deck.cards,deck.domains,0,110)
	v._opening._players[0].hand = [SPELL]
	v._opening._players[1].hand = []
	v._online_authority = true
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._field_rotation.active_effects.assign(["",""])
	v._filled[0] = 5
	for p in [L,C,R,RESERVE,ENEMY]:
		v.set_card_at(p.x,p.y,p.z,CardDB.card(BODY),3 if p == ENEMY else 2)
	ck(v._legal_targets(0,0) == [-1] and v._play_local_card(0,0,-1) and v._filled[0] == 0, "normal cast pays five and asks for no target")
	ck(v._current_power(v._combat_board,L) == 4 and v._current_power(v._combat_board,C) == 4 and v._current_power(v._combat_board,R) == 4 and v._current_power(v._combat_board,ENEMY) == 3 and v._current_power(v._combat_board,RESERVE) == 2, "all three allied fronts, not opponents or reserve")
	var fx: Array = Online.snapshot(v,1).spell_fx
	ck(fx.size() == 1 and fx[0].event.type == "buff" and fx[0].targets.size() == 3 and fx[0].targets.all(func(target): return target.x == 1 and target.y < 3), "authority sends only allied affected creatures for the effect visual")
	v._opening._turn = 7
	await v.end_turn()
	ck(v._current_power(v._combat_board,L) == 4, "bonus persists through the first turn of the round")
	await v.end_turn()
	ck(v._stars == [1,0] and v._checkpoint_replay.totals[1] == [4,3] and v._current_power(v._combat_board,R) == 2, "checkpoint counts buff before its expiry")
	v.free()
	quit(failures)
