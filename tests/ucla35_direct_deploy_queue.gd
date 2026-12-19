extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const SARGA := "sarga_quebra_porticos"
const NERIA := "neria_guia_do_vau"
const PLAIN := "acolito_do_canto_baixo"
const REAR := Vector3i(0, Rules.RESERVE, 0)
const LEFT := Vector3i(0, 0, 1)
const RIGHT := Vector3i(0, 1, 0)
const VICTIM := Vector3i(1, 0, 0)
const FRIEND := Vector3i(0, 0, 0)
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)
func fixture(hand: Array, side := 0) -> Control:
	var v = Board.instantiate()
	root.add_child(v)
	var deck: Dictionary = Decks.data.farol
	v.start_match(deck.cards,deck.domains,deck.cards,deck.domains,side,18)
	v._opening._players[side].hand = hand
	v._opening._players[1 - side].hand = []
	v.enable_local_play(true)
	v._filled[side] = 10
	return v
func plant(v: Control, slot: Vector3i, power: int, shield := false) -> void:
	v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(PLAIN),power,{"shield":shield})
func settle(v: Control) -> void:
	for i in range(20):
		if v._animating_entry == 0:
			return
		await create_timer(0.05).timeout
func run() -> void:
	var v := fixture([SARGA])
	plant(v,VICTIM,3)
	plant(v,Vector3i(1,1,0),2)
	ck(v._legal_targets(0,0).has(LEFT), "Sarga can select a field the opponent controls")
	ck(v._play_local_card(0,0,LEFT), "Sarga is played directly from hand")
	ck(not v._combat_board.has(VICTIM) and v._combat_board.has(Vector3i(1,1,0)), "3 damage is restricted to the arrival field")
	ck(v._combat_board[LEFT].live.summoning_sick, "direct play does not grant readiness")
	v.free()
	v = fixture([SARGA])
	plant(v,VICTIM,3)
	ck(v._play_local_card(0,0,REAR) and v._combat_board.has(VICTIM), "regular reserve placement does not trigger Sarga")
	await settle(v)
	v._field_rotation.active_effects[0] = "arrival_echo"
	v._combat_board[REAR].live["summoning_sick"] = false
	ck(v._move_unit(REAR,LEFT) and v._combat_board.has(VICTIM), "moving Sarga into an Ao Entrar echo field cannot trigger direct-play damage")
	v.free()
	v = fixture([NERIA,SARGA,PLAIN])
	plant(v,FRIEND,5)
	plant(v,VICTIM,3,true)
	v._standard_deploy_turn[0] = v._opening._turn
	ck(not v._legal_targets(0,1).has(LEFT), "after the standard entry, Sarga cannot naturally deploy into a field she already controls")
	ck(v._play_local_card(0,0,REAR) and v._has_next_unit_deploy(0), "Neria grants the next unit permission")
	ck(v._legal_targets(0,0).has(LEFT) and not v._legal_targets(0,0).has(RIGHT), "only controlled fields and their free slots light up")
	await settle(v)
	ck(v._play_local_card(0,0,LEFT) and not v._has_next_unit_deploy(0), "Sarga can use Neria's permission exactly once")
	ck(v._combat_board.has(VICTIM) and not v._combat_board[VICTIM].live.shield, "Sarga's direct-play damage respects Escudo")
	ck(not v._legal_targets(0,0).has(Vector3i(0,0,2)), "following creature only has its native options")
	v.free()
	v = fixture([NERIA,OpeningMatch35Crystal(),PLAIN,PLAIN])
	plant(v,FRIEND,5)
	ck(v._play_local_card(0,0,REAR), "Neria can be played before a spell")
	await settle(v)
	ck(v._play_local_card(0,0,-1) and v._has_next_unit_deploy(0), "a spell cannot spend the creature permission")
	await settle(v)
	ck(v._play_local_card(0,0,Vector3i(0,Rules.RESERVE,1)) and not v._has_next_unit_deploy(0), "the next creature spends the permission even if it uses the reserve")
	v.free()
	v = fixture([NERIA,PLAIN],1)
	plant(v,Vector3i(1,0,0),3)
	ck(v._play_local_card(1,0,Vector3i(1,Rules.RESERVE,0)) and v._has_next_unit_deploy(1), "seat 1 gets the same permission")
	v._opening._turn += 2
	ck(not v._has_next_unit_deploy(1), "permission does not survive into the next turn of the same seat")
	v.free()
	quit(failures)
func OpeningMatch35Crystal() -> String:
	return "cristal_de_momentum"
