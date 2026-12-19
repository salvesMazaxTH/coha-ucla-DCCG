extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const ID := "varkhess_o_implacavel"
const VARK := Vector3i(0,0,0)
const ENEMY := Vector3i(1,0,0)
const FRIEND := Vector3i(0,0,1)
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func run() -> void:
	var stage := Board.instantiate()
	root.add_child(stage)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	stage.start_match(a.cards,a.domains,b.cards,b.domains,0,33)
	stage.enable_local_play(true)
	stage._accept_hotseat_handoff()
	stage._field_rotation.active_effects.assign(["",""])
	var v := CardDB.card(ID)
	var body := CardDB.card("sineiro_sem_pressa")
	ck(Opening.is_playable(ID) and int(v.cost) == 4 and int(v.power) == 6 and v.essence == ["natureza","trevas"],"Varkhess is released with approved cost, Power and domains")
	stage.set_card_at(0,0,0,v,6,{"summoning_sick":false})
	stage.set_card_at(0,0,1,body,2,{"summoning_sick":false})
	stage.set_card_at(1,0,0,body,5,{"summoning_sick":false})
	ck(not stage._can_duel(VARK) and not Online.apply_action(stage,0,{"a":"duel","source":[0,0,0]}),"client and server reject a duel initiated by Varkhess")
	ck(not stage._duel_blockers(FRIEND).has(VARK),"cannot intercept for a neighbor")
	stage._combat_board[VARK].live["constant_suppressed"] = true
	ck(stage._can_duel(VARK) and stage._duel_blockers(FRIEND).has(VARK),"suppression lifts both halves of the Constant")
	stage._combat_board[VARK].live.erase("constant_suppressed")
	stage._priority.reset(1)
	ck(stage._can_duel(ENEMY),"opponent can still challenge Varkhess")
	ck(stage._declare_duel(ENEMY) and stage._finish_duel_block(0),"challenge resolves normally without interception")
	ck(stage._combat_board.has(VARK) and stage._combat_board[VARK].damage == 5 and not stage._combat_board.has(ENEMY),"Varkhess takes damage and retaliates at full pre-hit Power")
	stage.free()
	quit(fails)
