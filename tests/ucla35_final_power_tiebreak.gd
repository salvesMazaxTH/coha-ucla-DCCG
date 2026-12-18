extends SceneTree

const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Wire := preload("res://scripts/ucla35/online_wire.gd")
const LEFT := Vector3i(0,0,0)
const CENTER := Vector3i(1,Rules.MIDDLE_FIELD,0)
const RESERVE := Vector3i(0,Rules.RESERVE,0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func game(authority := false) -> Control:
	var view: Control = Stage.instantiate()
	root.add_child(view)
	var deck: Dictionary = Decks.data.farol
	ck(view.start_match(deck.cards, deck.domains, deck.cards, deck.domains, 0, 42).is_empty(), "starts a playable match")
	view._online_authority = authority
	view.enable_local_play(true)
	view._accept_hotseat_handoff()
	view._field_rotation.active_effects[0] = ""
	view._field_rotation.active_effects[1] = ""
	return view

func run() -> void:
	var board := {LEFT:{"power":11,"damage":3,"live":{"poison":1}}, CENTER:{"power":8}, RESERVE:{"power":99}}
	var v := Rules.settle(board,[1,1],24)
	ck(v.winner == 1 and v.tiebreak_power == [7,8], "effective Power counts marked damage, poison and central field but not reserves")
	v = Rules.settle(board,[1,1],20)
	ck(v.winner == -1 and v.tiebreak_power.is_empty(), "no Power tie-break at the earlier check")
	v = Rules.settle(board,[2,1],24)
	ck(v.winner == 0 and v.tiebreak_power.is_empty(), "star lead beats total Power")
	var only_left := {LEFT:{"power":4}, RESERVE:{"power":99}}
	v = Rules.settle(only_left,[0,1],24)
	ck(v.scorer == 0 and v.stars == [1,1] and v.winner == 0 and v.tiebreak_power == [4,0], "grant the final star before testing for a tie")
	v = Rules.settle(only_left,[1,1],24,[],-1,[12])
	ck(not v.checkpoint and v.winner == 0, "skipping the final star still ends the match")
	board[LEFT].power = 12
	v = Rules.settle(board,[1,1],24)
	ck(v.winner == 2 and v.tiebreak_power == [8,8], "true tie only with identical Power and stars")
	board[LEFT] = {"definition": {"ucla35_double_field_total":true},"power":5}
	v = Rules.settle(board,[1,1],24)
	ck(v.winner == 0 and v.tiebreak_power == [10,8], "effective field multipliers count for the tie-break")
	v = Rules.settle(board,[1,1],24,["ignore_lowest",""],-1,[],[1])
	ck(v.scorer == -1 and v.tiebreak_power == [10,8], "control-only exclusion does not erase Power from the match tie-break")

	var local := game()
	local._opening._turn = 24
	local._stars = [1,1]
	var body := CardDB.card("sineiro_sem_pressa")
	local.set_card_at(LEFT.x,LEFT.y,LEFT.z,body,3)
	local.set_card_at(CENTER.x,CENTER.y,CENTER.z,body,8)
	local.set_card_at(RESERVE.x,RESERVE.y,RESERVE.z,body,99)
	await local.end_turn()
	var label := local.find_child("TiebreakPower",true,false) as Label
	ck(local._winner == 1 and is_instance_valid(label) and label.text.ends_with("3 × 8"), "real result screen shows the decisive battlefield scores")
	var remote := game(true)
	var packet := Online.snapshot(local,1)
	packet.rev = 1
	packet = Wire.decode(Wire.encode(packet))
	remote.set_online_snapshot(packet)
	ck(remote._winner == 0 and remote._tiebreak_power == [8,3], "authority wire mirrors result and Power for the winning player")
	local.free()
	remote.free()
	quit(failures)
