extends SceneTree

const BOARD := preload("res://scenes/ucla35_board.tscn")
const DECK := preload("res://data/ucla35/prebuilts.json")
const ONLINE := preload("res://scripts/ucla35/online_board.gd")
const LEFT := Vector3i(0,0,1)
const RIGHT := Vector3i(0,1,1)
const CENTER := Vector3i(0,2,1)
const RES := Vector3i(0,3,0)
const PLAIN := "lobo_de_tapete"
const EL := "eliel_vigia_da_aurora"
const DR := "draco_lanca_aerea"
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func fixture(hand: Array) -> Control:
	var b := BOARD.instantiate()
	root.add_child(b)
	var d: Dictionary = DECK.data.farol
	b.start_match(d.cards,d.domains,d.cards,d.domains,0,18)
	b._opening._players[0].hand = hand
	b._opening._players[1].hand = []
	b.enable_local_play(true)
	b._accept_hotseat_handoff()
	b._filled[0] = 10
	return b
func plant(b: Control, where: Vector3i, power: int) -> void:
	b.set_card_at(where.x,where.y,where.z,CardDB.card("aldeao_desavisado") if CardDB.data().cards.has("aldeao_desavisado") else {"type":"unit","power":power},power)
func settle(b: Control) -> void:
	for i in 40:
		if b._animating_entry == 0:
			return
		await create_timer(0.05).timeout

func run() -> void:
	var b := fixture([PLAIN,PLAIN,PLAIN])
	plant(b,Vector3i(0,0,0),3)
	plant(b,Vector3i(0,1,0),3)
	plant(b,Vector3i(0,2,0),3)
	plant(b,Vector3i(1,2,0),3)
	ck(LEFT in b._legal_targets(0,0) and RIGHT in b._legal_targets(0,0) and CENTER not in b._legal_targets(0,0),"only controlled fields are standard destinations; tied field excluded")
	ck(b._play_local_card(0,0,RES) and b._standard_deploy_available(0) and b._deployment_hud.text.ends_with("1/1"),"reserve does not consume the standard entry")
	await settle(b)
	ck(ONLINE.apply_action(b,0,{"a":"play","index":0,"target":[0,0,1]}) and not b._standard_deploy_available(0) and b._deployment_hud.text.ends_with("0/1"),"authority applies and consumes the single standard entry")
	await settle(b)
	ck(not ONLINE.apply_action(b,0,{"a":"play","index":0,"target":[0,1,1]}),"authority rejects second standard entry even in another field")
	var state: Dictionary = ONLINE.snapshot(b,1)
	ck(state.standard_deploy_turn == [-1,b._opening._turn],"wire snapshot mirrors the spent entry to the opponent's seat")
	b._opening._turn += 2
	ck(b._standard_deploy_available(0) and RIGHT in b._legal_targets(0,0),"fresh entry on the next own turn")
	b.free()
	b = fixture([EL,EL,DR])
	plant(b,Vector3i(0,0,0),3)
	plant(b,Vector3i(0,2,0),0)
	plant(b,Vector3i(1,2,0),5)
	ck(b._play_local_card(0,0,LEFT) and b._standard_deploy_available(0),"Reforço wins over a simultaneous standard entry")
	ck(CENTER in b._legal_targets(0,0) and RIGHT not in b._legal_targets(0,0),"Reforço can enter a lost field with an ally and cannot enter an empty field")
	await settle(b)
	ck(b._play_local_card(0,0,CENTER) and b._standard_deploy_available(0),"second Reforço in the same turn leaves the standard entry intact")
	await settle(b)
	ck(b._play_local_card(0,0,Vector3i(0,2,2)) and b._standard_deploy_available(0),"Infiltração in enemy-controlled field does not spend the standard entry")
	b.free()
	b = fixture([PLAIN,PLAIN])
	plant(b,Vector3i(0,0,0),3)
	b._incursion_deploy[0] = {"turn": b._opening._turn,"zone":0}
	ck(b._play_local_card(0,0,LEFT) and b._combat_board[LEFT].live.has("incursion_sacrifice_round") and b._standard_deploy_available(0),"Kaelma has precedence and keeps her sacrifice, without spending the standard entry")
	await settle(b)
	b._next_unit_deploy_turn[0] = b._opening._turn
	ck(b._play_local_card(0,0,Vector3i(0,0,2)) and b._standard_deploy_available(0),"Néria's permission also takes precedence")
	b.free()
	quit(failures)
