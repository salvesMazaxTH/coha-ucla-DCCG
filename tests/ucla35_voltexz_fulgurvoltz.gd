extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const V := "voltexz"
const F := "fulgurvoltz"
const A := "kaelma_ponta_da_incursao"
const USE := "fulgur_execution"
const SOURCE := Vector3i(0,0,0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func setup() -> Control:
	var v := Board.instantiate()
	root.add_child(v)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	v.start_match(a.cards,a.domains,b.cards,b.domains,0,33)
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._opening._players[0].hand = []
	v._opening._players[1].hand = []
	v._field_rotation.active_effects.assign(["",""])
	return v

func run() -> void:
	var ally: Dictionary = CardDB.card(A)
	var fulgur: Dictionary = CardDB.card(F)
	ck(Opening.is_playable(V) and Opening.is_playable(F) and CardDB.card(V).power == 7 and fulgur.power == 8,"both champions released at approved base Powers")
	ck(CardDB.keyword("inalcancavel").name == "Inalcançável","keyword is in the glossary")
	var v := setup()
	v._filled[0] = 1
	v._temp_orbs[0] = 2
	v._begin_local_turn()
	ck(v._effective_card_cost(0,V) == 12 and v._effective_card_cost(0,F) == 11,"a single permanent orb plus temporary ones does not qualify")
	v._temp_orbs[0] = 0
	v._filled[0] = 5
	v._begin_local_turn()
	ck(v._effective_card_cost(0,V) == 10 and v._effective_card_cost(0,F) == 8,"different discounts accrue before either champion is drawn")
	for unused in 4:
		v._filled[0] = 6
		v._begin_local_turn()
	ck(v._effective_card_cost(0,V) == 5 and v._effective_card_cost(0,F) == 6 and v._effective_card_cost(1,V) == 12,"discount respects both floors and is per player")
	ck(Online.snapshot(v,1).banked_momentum_turns == [0,5],"banked momentum syncs online without revealing the hand")
	v._opening._players[0].hand = [V]
	v._filled[0] = 10
	v.set_card_at(0,0,0,ally,2)
	v.set_card_at(0,Rules.RESERVE,1,ally,2)
	v.set_card_at(0,Rules.RESERVE,2,ally,2)
	var reserve := Vector3i(0,Rules.RESERVE,0)
	var first_ally := Vector3i(0,Rules.RESERVE,1)
	var second_ally := Vector3i(0,Rules.RESERVE,2)
	ck(v._play_local_card(0,0,reserve) and v._filled[0] == 5 and v._combat_board[reserve].live.shield,"Voltexz costs 5 and comes with Escudo")
	ck(not v._choose_enter_target(SOURCE) and not v._choose_enter_target(reserve),"rejects ally outside the zone and self")
	v._temp_orbs[0] = 1
	ck(v._choose_enter_target(first_ally),"choose exactly one other ally in Reserve")
	ck(v._filled[0] == 0 and v._temp_orbs[0] == 1 and v._combat_board[first_ally].power == 7 and v._combat_board[second_ally].power == 2 and v._combat_board[SOURCE].power == 2 and v._combat_board[reserve].power == 7,"spends permanent orbs only; gives full leftover 5 Power to one ally")
	v.free()

	v = setup()
	v._online_authority = true
	v._filled = [3,3]
	v.set_card_at(0,0,0,fulgur,8,{"summoning_sick":false})
	v.set_card_at(0,0,1,ally,5,{"summoning_sick":false})
	v.set_card_at(1,0,0,ally,7,{"summoning_sick":false})
	v.set_card_at(1,0,1,ally,9,{"summoning_sick":false,"exhausted":true})
	v.set_card_at(1,0,2,ally,9,{"summoning_sick":false})
	v.set_card_at(1,1,2,ally,2,{"summoning_sick":false})
	v._priority.reset(1)
	ck(not v._can_duel(Vector3i(1,0,0)),"opponent cannot challenge Fulgurvoltz directly")
	ck(v._duel_blockers(Vector3i(0,0,1)).has(SOURCE),"Fulgurvoltz can still intercept")
	v._priority.reset(0)
	ck(v._can_duel(SOURCE),"Fulgurvoltz can still initiate a duel")
	ck(Online.apply_action(v,0,{"a":"activate","ability":USE,"source":[0,0,0]}),"server opens the activated target picker")
	ck(not Online.apply_action(v,0,{"a":"choose","target":[1,0,2]}) and not Online.apply_action(v,0,{"a":"choose","target":[1,1,2]}),"rejects strong ready enemy and another field")
	ck(Online.apply_action(v,0,{"a":"continue"}) and v._filled[0] == 3 and not v._combat_board[SOURCE].live.get("exhausted",false),"cancel without targets costs nothing")
	ck(Online.apply_action(v,0,{"a":"activate","ability":USE,"source":[0,0,0]}) and Online.apply_action(v,0,{"a":"choose","target":[1,0,0]}) and Online.apply_action(v,0,{"a":"choose","target":[1,0,1]}),"select a weaker enemy and a stronger exhausted enemy")
	ck(v._filled[0] == 0 and v._combat_board[SOURCE].live.exhausted and v._combat_board[SOURCE].live.fulgur_execution_used,"pays 3, exhausts, consumes once-in-play")
	ck(not v._combat_board.has(Vector3i(1,0,0)) and not v._combat_board.has(Vector3i(1,0,1)) and v._combat_board.has(Vector3i(1,0,2)) and v._combat_board.has(Vector3i(1,1,2)),"destroys exactly the two selections")
	v._combat_board[SOURCE].live.erase("exhausted")
	v._filled[0] = 3
	ck(not Online.apply_action(v,0,{"a":"activate","ability":USE,"source":[0,0,0]}),"readying does not reset the once-in-play limit")
	v._resolve_local_fight(SOURCE,Vector3i(1,0,2))
	ck(not v._combat_board.has(SOURCE),"forced fight still hits Fulgurvoltz")
	v.free()
	quit(failures)

