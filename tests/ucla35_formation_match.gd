extends SceneTree
const BOARD := preload("res://scenes/ucla35_board.tscn")
const DECKS := preload("res://data/ucla35/formation_prebuilts.json")
const OWN := Vector3i(0, 0, 2)
const ENEMY := Vector3i(1, 0, 1)
var errors := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	errors += int(not ok)
func run() -> void:
	var b := BOARD.instantiate()
	root.add_child(b)
	var a: Dictionary = DECKS.data.brasa
	var d: Dictionary = DECKS.data.farol
	ck(b.start_match(a.cards,a.domains,d.cards,d.domains,0,28,"formation").is_empty(), "Formation accepts its 50-card decks")
	b.enable_local_play(true)
	b._accept_hotseat_handoff()
	ck(b._opening.is_mulligan() and b._formation_mulligan_hud.visible and b._local_hand(0).size() == 6 and b._hand_view._cards.size() == 6 and b._combat_button.disabled, "first player sees six opening cards and cannot skip mulligan")
	b._choose_formation_mulligan(0, false)
	b._accept_hotseat_handoff()
	ck(b._visible_seat == 1 and b._local_hand(1).size() == 6 and b._formation_mulligan_hud.visible, "hotseat passes securely to second mulligan")
	b._choose_formation_mulligan(1, true)
	b._accept_hotseat_handoff()
	ck(b._opening._turn == 1 and b._priority.active == 0 and b._local_hand(1).size() == 7 and b._star_board._goal == 5, "keeps actual first seat; second gets Crystal; five-star HUD")
	var card := CardDB.card("lobo_de_tapete")
	b.set_card_at(OWN.x,OWN.y,OWN.z,card,5,{"summoning_sick":false})
	b.set_card_at(ENEMY.x,ENEMY.y,ENEMY.z,card,2,{"exhausted":true})
	b._duel_button_pressed()
	b._on_board_inspected(OWN.x,OWN.y,OWN.z)
	var preview: Dictionary = b._formation_preview()
	ck(b._formation_select and preview.get("outgoing", []) == [5, 2] and b._formation_badges.size() == 2, "select cards in live formation UI, showing defense and damage preview")
	var chosen: Array[Vector3i] = [OWN]
	ck(await b._commit_formation_battle(0,chosen), "confirm the first formation battle")
	ck(not b._combat_board.has(ENEMY) and b._combat_board[OWN].live.exhausted and b._graveyards[1].size() == 1, "battle resolves simultaneous strikes and deposits the casualty")
	ck(not await b._commit_formation_battle(0,chosen), "guard against a repeated battle in the same turn")
	b._opening.draw(0,4)
	ck(b._local_hand(0).size() == 10 and b._hand_view._cards.size() == 10, "live hand can overdraw past seven")
	b._opening._players[1].hand.clear()
	b.request_combat()
	await process_frame
	await process_frame
	ck(b._formation_discard_seat == 0 and b._formation_discard_hud.visible and b._opening._turn == 1, "forced discard holds the end of turn before cleanup")
	b._choose_formation_discard(0,[0,0,1])
	ck(b._formation_discard_seat == 0 and b._local_hand(0).size() == 10, "invalid duplicate selections do not let turn advance")
	b._choose_formation_discard(0,[0,1,2])
	for i in 5:
		await process_frame
	ck(b._local_hand(0).size() == 7 and b._formation_discard_seat == -1 and b._opening._turn == 2 and b._graveyards[0].size() == 3 and b._allies_destroyed[0] == 0, "exact discard enters real graveyard without destruction, then advances turn")
	b.queue_free()
	await process_frame
	quit(errors)
