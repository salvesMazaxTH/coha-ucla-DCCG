extends SceneTree
const BOARD := preload("res://scenes/ucla35_board.tscn")
const STANDARD := preload("res://data/ucla35/prebuilts.json")
const FORMATION := preload("res://data/ucla35/formation_prebuilts.json")
const ID := "ossuario_sem_fundo"
const R := Vector3i(0,3,0)
const ALLY := Vector3i(0,0,1)
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	failures += int(not ok)
func fixture(formation: bool) -> Control:
	var b := BOARD.instantiate()
	root.add_child(b)
	var db: Dictionary = FORMATION.data if formation else STANDARD.data
	var d: Dictionary = db.brasa
	b.start_match(d.cards, d.domains, d.cards, d.domains, 0, 943, "formation" if formation else "standard")
	b.enable_local_play(true)
	b._accept_hotseat_handoff()
	if formation:
		b._choose_formation_mulligan(0,false)
		b._accept_hotseat_handoff()
		b._choose_formation_mulligan(1,false)
		b._accept_hotseat_handoff()
	b._opening._players[0].hand = [ID]
	b._opening._players[1].hand = []
	b._filled[0] = 10
	return b
func run() -> void:
	var b := fixture(false)
	ck(R in b._legal_targets(0,0) and ALLY not in b._legal_targets(0,0), "artifact can only be played into a free own reserve slot")
	ck(b._play_local_card(0,0,R) and b._combat_board.has(R) and b._combat_board[R].power == 0 and b._combat_board[R].live.durability == 4, "artifact occupies the actual slot at four durability")
	ck(b._filled[0] == 5 and b._first_reserve_slot(0) != R and b._local_move_targets(R).is_empty(), "artifact occupies real capacity and cannot move")
	ck(R not in b._sacrifice_targets(0) and b._allies_in_zone(0,3,Vector3i(-1,-1,-1)).is_empty() and b._deal_local_effect_damage(1,R,3).damage == 0, "artifact is not a creature for damage, sacrifice, or ally effects")
	await create_timer(0.22).timeout
	b.set_card_at(ALLY.x,ALLY.y,ALLY.z,CardDB.card("lobo_de_tapete"),1,{"summoning_sick":false})
	var old_deck: int = b._opening._players[0].deck.size()
	b._sacrifice_at(0,ALLY)
	b._drain_field_followups()
	ck(b._opening._players[0].deck.size() == old_deck - 1 and b._allies_destroyed[0] == 1, "Ossuário mills one on actual allied destruction")
	b._graveyards[0] = ["lobo_de_tapete","voltexz","scamarlate_violeta"]
	b._destroyed_grave_entries[0] = {0:true, 2:true}
	ck(b._ossuary_choices(0).size() == 1 and b._ossuary_choices(0)[0].id == "scamarlate_violeta", "Standard picks highest actual death, ignores higher milled creature")
	ck(b._activate_local_ability(0,b.OSSUARY_REVIVE,R), "Standard ability commits without picker")
	var landing := Vector3i(0,3,1)
	ck(b._catalog_id(b._combat_board.get(landing,{}).get("definition",{})) == "scamarlate_violeta" and b._filled[0] == 1 and b._combat_board[R].live.durability == 3, "Standard revival paid normally and spends one durability")
	b.queue_free()
	await process_frame
	b = fixture(true)
	b._play_local_card(0,0,R)
	await create_timer(0.22).timeout
	b._graveyards[0] = ["lobo_de_tapete","scamarlate_violeta","bola_de_fogo"]
	b._destroyed_grave_entries[0] = {1:true}
	ck(b._activate_local_ability(0,b.OSSUARY_REVIVE,R) and b._ossuary_picker.visible and b._filled[0] == 5, "Formation opens real grave picker without charging yet")
	b._choose_ossuary_revive(-1)
	ck(not b._ossuary_picker.visible and b._filled[0] == 5 and b._combat_board[R].live.durability == 4, "cancelling the choice is free")
	b._activate_local_ability(0,b.OSSUARY_REVIVE,R)
	b._choose_ossuary_revive(0)
	ck(b._catalog_id(b._combat_board.get(landing,{}).get("definition",{})) == "lobo_de_tapete" and b._filled[0] == 1 and b._graveyards[0] == ["scamarlate_violeta","bola_de_fogo"], "Formation can revive a milled creature by chosen grave position")
	b.queue_free()
	await process_frame
	quit(failures)
