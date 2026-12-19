extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Net := preload("res://scripts/ucla35/online_board.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const ROOTS := "raizes_profundas"
const ELET := "eletroad"
const SPIRIT := "espirito_carregado"
const ALLY := "kaelma_ponta_da_incursao"
const RES := Vector3i(0, Rules.RESERVE, 0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func setup(hand: Array, ours: int, theirs: int) -> Control:
	var v := Board.instantiate()
	root.add_child(v)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	v.start_match(a.cards,a.domains,b.cards,b.domains,0,33)
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v._filled = [ours,theirs]
	v._max_orbs = [ours,theirs]
	v._field_rotation.active_effects.assign(["",""])
	return v

func run() -> void:
	for id in [ROOTS,ELET,SPIRIT,"ultima_badalada"]:
		ck(Opening.is_playable(id),"deckbuilder accepts %s" % id)
	ck(int(CardDB.card(ROOTS).cost) == 3 and int(CardDB.card(ELET).cost) == 5 and int(CardDB.card(ELET).power) == 3 and int(CardDB.card(SPIRIT).cost) == 4 and int(CardDB.card(SPIRIT).power) == 2,"approved costs and Power")
	var v := setup([ROOTS],3,3)
	v.set_card_at(0,Rules.MIDDLE_FIELD,0,CardDB.card(ALLY),2)
	ck(Net.apply_action(v,0,{"a":"play","index":0,"target":-1}) and v._max_orbs[0] == 4 and v._filled[0] == 0,"Roots costs 3 and grants an empty orb if you control the center")
	v.free()
	v = setup([ROOTS],3,3)
	ck(v._play_local_card(0,0,-1) and v._max_orbs[0] == 3,"Roots grants nothing without a controlled field")
	v.free()
	v = setup([ELET,ROOTS,ALLY],5,4)
	ck(v._play_local_card(0,0,RES) and v._max_orbs[0] == 5 and v._filled[0] == 3,"Eletroad refills 3 when capacities differ")
	ck(v._units_only == [true,false] and Net.snapshot(v,1).units_only == [false,true],"turn restriction is visible to online client in correct seat order")
	ck(v._legal_targets(0,0).is_empty() and not Net.apply_action(v,0,{"a":"play","index":0,"target":-1}) and not v._legal_targets(0,1).is_empty(),"host blocks spells from the hand but still permits creatures")
	await v.end_turn()
	ck(v._units_only == [false,false],"lock expires when the current turn ends")
	v.free()
	v = setup([ELET],5,5)
	ck(v._play_local_card(0,0,RES) and v._filled[0] == 0 and not v._units_only[0],"no refill or lock at equal capacities")
	v.free()
	v = setup([SPIRIT],4,4)
	v.set_card_at(1,0,0,CardDB.card(ALLY),3)
	var invaded := Vector3i(0,0,1)
	ck(v._legal_targets(0,0).has(RES) and v._legal_targets(0,0).has(invaded) and not v._legal_targets(0,0).has(Vector3i(0,1,0)),"Infiltration allows opposing field or reserve, not a tied field")
	ck(v._play_local_card(0,0,invaded) and v._combat_board.has(invaded) and v._max_orbs[0] == 5 and v._filled[0] == 0,"Spirit enters the chosen field and gives one empty orb at equal capacity")
	v.free()
	v = setup([SPIRIT],5,4)
	ck(v._play_local_card(0,0,RES) and v._max_orbs[0] == 5,"Spirit gives no orb when already ahead")
	v.free()
	quit(failures)

