extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Net := preload("res://scripts/ucla35/online_board.gd")
const NAIRA := "naira_raiz_do_trovao"
const SOURCE := Vector3i(0,Rules.RESERVE,0)
const FIELD := Vector3i(0,0,0)
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	errors += int(not ok)

func setup(ours: int, theirs: int) -> Control:
	var v := Board.instantiate()
	root.add_child(v)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	v.start_match(a.cards,a.domains,b.cards,b.domains,0,22)
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._opening._players[0].hand = [NAIRA]
	v._opening._players[1].hand = []
	v._filled = [ours,theirs]
	v._max_orbs = [ours,theirs]
	return v

func run() -> void:
	var card: Dictionary = CardDB.card(NAIRA)
	ck(not card.get("unreleased",false) and card.essence == ["natureza","tormenta"] and int(card.cost) == 6 and int(card.power) == 4 and card.rarity == "mythic","released 6-cost 4-Power Natureza/Tormenta mythic")
	var v := setup(6,6)
	ck(Net.apply_action(v,0,{"a":"play","index":0,"target":[0,Rules.RESERVE,0]}),"ordinary played card enters Naira's reserve")
	ck(v._max_orbs[0] == 7 and v._filled[0] == 0 and int(Net.snapshot(v,1).max_orbs[1]) == 7,"new permanent orb is empty and visible to opponent")
	v._opening._players[0].deck = ["fenix_menor","sineiro_sem_pressa"]
	v._max_orbs[0] = 7
	v._begin_local_turn()
	ck(v._max_orbs[0] == 8 and v._opening._players[0].hand.is_empty(),"no bonus draw in Reserve even at eight orbs")
	ck(Rules.move_by_effect(v._combat_board,SOURCE,FIELD,[]),"Naira can move onto a battlefield")
	v._max_orbs[0] = 6
	v._begin_local_turn()
	ck(v._opening._players[0].hand.is_empty(),"no field bonus below eight orbs")
	v._begin_local_turn()
	ck(v._opening._players[0].hand == ["sineiro_sem_pressa"],"own turn grants one extra card at eight after orb growth")
	v._priority.active = 1
	v._begin_local_turn()
	ck(v._opening._players[0].hand == ["sineiro_sem_pressa"],"no extra draw on opponent turn")
	v.free()
	for row in [[7,8,8],[8,8,8],[10,10,10]]:
		v = setup(row[0],row[1])
		ck(v._play_local_card(0,0,SOURCE) and v._max_orbs[0] == row[2] and v._filled[0] == row[0]-6,"orb catch-up condition at %d vs %d" % [row[0],row[1]])
		v.free()
	quit(errors)

