extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const ID := "ultima_badalada"
const A := Vector3i(0,0,0)
const B := Vector3i(0,0,1)
const BIG := Vector3i(1,0,0)
const MID := Vector3i(1,Rules.MIDDLE_FIELD,0)
const RESERVE := Vector3i(1,Rules.RESERVE,0)
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func run() -> void:
	var v := Board.instantiate()
	root.add_child(v)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	v.start_match(a.cards,a.domains,b.cards,b.domains,0,22)
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._field_rotation.active_effects.assign(["",""])
	v._filled = [5,5]
	v._opening._players[0].hand = [ID]
	v._opening._players[1].hand = []
	v._online_authority = true
	var def: Dictionary = CardDB.card("kaelma_ponta_da_incursao")
	v.set_card_at(A.x,A.y,A.z,def,7)
	v.set_card_at(B.x,B.y,B.z,def,2)
	v.set_card_at(BIG.x,BIG.y,BIG.z,def,9,{"shield":true})
	v.set_card_at(MID.x,MID.y,MID.z,def,8,{"frozen":true})
	v.set_card_at(RESERVE.x,RESERVE.y,RESERVE.z,def,11)
	ck(Online.apply_action(v,0,{"a":"play","index":0,"target":-1}),"legal untargeted cast at cost 5")
	ck(v._filled[0] == 0 and ID in v._graveyards[0],"paid normally and spell entered discard")
	ck(v._current_power(v._combat_board,A) == 2 and v._current_power(v._combat_board,BIG) == 2 and v._current_power(v._combat_board,RESERVE) == 11,"caps both sides but not Reserve")
	ck(v._combat_board[BIG].power == 9 and v._combat_board[BIG].live.get("shield",false) and v._current_power(v._combat_board,MID) == 0,"preserves maximum, Shield and freeze")
	ck(Online.snapshot(v,1).get("last_toll",false),"opponent snapshot includes active effect")
	v._combat_board[BIG].live.erase("shield")
	v._resolve_local_fight(A,BIG)
	ck(v._combat_board[A].damage == 2 and v._combat_board[BIG].damage == 2,"duel deals capped Power without lowering lethal thresholds")
	v._combat_board[A].damage = 0
	v._combat_board[BIG].damage = 0
	v._opening._turn = 6
	await v.end_turn()
	ck(v._last_toll_active and v._current_power(v._combat_board,BIG) == 2,"ordinary round does not clear next-checkpoint effect")
	v.set_card_at(0,Rules.MIDDLE_FIELD,0,def,3)
	v._opening._turn = 8
	await v.end_turn()
	ck(int(v._stars[0]) == 1 and not v._last_toll_active and v._current_power(v._combat_board,BIG) == 9,"checkpoint scores capped Power before the spell expires")
	v.free()
	quit(fails)
