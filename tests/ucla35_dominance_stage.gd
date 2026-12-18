extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func board(cards: Array) -> Control:
	var view := Stage.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,42)
	view._opening._players[0].hand = cards
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	return view
func pause_entry(view: Control) -> void:
	while view._animating_entry > 0 or view._resolving_card_fx:
		await process_frame
func click_slot(view: Control, slot: Vector3i) -> void:
	var node: Control = view._slots[slot]
	for pressed: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = node.size * 0.45
		node._gui_input(event)
func run() -> void:
	var view := board(["cervo_musgoso", "cervo_musgoso", "bola_de_fogo"])
	await process_frame
	var front := Vector3i(0,0,0)
	var other := Vector3i(0,1,4)
	var center := Vector3i(0,2,1)
	var reserve := Vector3i(0,3,0)
	var reserve2 := Vector3i(0,3,1)
	var enemy := Vector3i(1,1,3)
	var sheltered := Vector3i(1,3,4)
	ck(view._slots.size() == 36 and view._life.is_empty() and view._canvas.find_child("GraveyardPile*",true,false) == null, "three fronts, two private reserves, 36 slots, no grave or avatar")
	ck(view._legal_targets(0,0).size() == 5 and not view._play_local_card(0,0,front), "creatures only deploy in own reserve")
	view._filled[0] = 8
	view._max_orbs[0] = 8
	view._selection = 0
	view._refresh_local()
	click_slot(view,reserve)
	ck(view._play_prompt == "rush", "the paid Rompante has a decision before committing the reserve slot")
	view._card_overlay.find_child("ActivateEffect",true,false).pressed.emit()
	ck(view._combat_board.has(reserve) and view._filled[0] == 5 and not view._combat_board[reserve].live.summoning_sick, "click deploys and pays 2+1 to enter ready")
	await pause_entry(view)
	click_slot(view,reserve)
	ck(view._slots[front].highlighted and view._slots[other].highlighted and view._slots[center].highlighted and view._slots[Vector3i(0,2,0)].highlighted and view._slots[Vector3i(0,2,2)].highlighted and not view._slots.has(Vector3i(0,2,3)), "reserve creature can move into any of the three center slots")
	click_slot(view,front)
	ck(not view._combat_board.has(reserve) and view._combat_board.has(front) and view._combat_board[front].live.exhausted, "default move preserves creature and exhausts")
	await pause_entry(view)
	ck(not view._move_unit(front,reserve),"exhausted creature cannot withdraw in same turn")
	ck(view._play_local_card(0,0,reserve2),"normal Cervo deployment")
	await pause_entry(view)
	ck(view._filled[0] == 3 and view._combat_board[reserve2].live.summoning_sick and not view._move_unit(reserve2,other),"no extra payment and no same-turn movement")
	view.set_card_at(other.x,other.y,other.z,CardDB.card("sineiro_sem_pressa"),3,{"summoning_sick":false})
	view.set_card_at(enemy.x,enemy.y,enemy.z,CardDB.card("sineiro_sem_pressa"),3,{"summoning_sick":false})
	view.set_card_at(sheltered.x,sheltered.y,sheltered.z,CardDB.card("sineiro_sem_pressa"),12)
	view._refresh_local()
	ck(view._legal_targets(0,0).has(enemy) and not view._legal_targets(0,0).has(sheltered) and not view._legal_targets(0,0).has(1),"spell targets field creatures, not reserve or player")
	ck(view._field_totals[1][0].text.ends_with("3") and view._field_totals[1][1].text.ends_with("3"),"right totals differ before spell")
	ck(view._play_local_card(0,0,enemy),"Fireball cast through the stack")
	await pause_entry(view)
	ck(view._combat_board[enemy].damage == 1 and view._field_totals[1][1].text.ends_with("2"),"score shows current Power after spell")
	view._stars = [2,0]
	view._opening._turn = 7
	await view.end_turn()
	ck(view._stars == [2,0] and view._winner == -1 and view._checkpoint_label.text.contains("CHECKPOINT DE ESTRELA"), "starter cannot score before the end of both turns")
	ck(view._combat_board[enemy].damage == 0, "damage still cleans at the end of non-scoring turns")
	view.set_card_at(enemy.x,enemy.y,enemy.z,CardDB.card("sineiro_sem_pressa"),4,{"summoning_sick":false})
	view.set_card_at(center.x,center.y,center.z,CardDB.card("sineiro_sem_pressa"),1)
	await view.end_turn()
	ck(view._stars == [3,0] and view._winner == 0 and view._field_totals[1][1].text.ends_with("4"), "center breaks a flank tie for the third star")
	ck(is_instance_valid(view._game_over_overlay),"third star opens victory")
	view.queue_free()
	await process_frame
	var sentence := board(["sentenca_do_badalo"])
	sentence.set_card_at(front.x,front.y,front.z,CardDB.card("sineiro_sem_pressa"),1)
	sentence.set_card_at(enemy.x,enemy.y,enemy.z,CardDB.card("sineiro_sem_pressa"),1)
	ck(sentence._card_cost("sentenca_do_badalo") == 2 and sentence._card_speed("sentenca_do_badalo") == "lento" and sentence._card_speed("bola_de_fogo") == "rapido", "speeds and cost retained")
	ck(not sentence._legal_targets(0,0).has(front) and sentence._play_local_card(0,0,enemy), "Sentenca still targets enemy only")
	await pause_entry(sentence)
	ck(not sentence._combat_board.has(enemy) and sentence._combat_board.has(front), "Sentenca deals exactly enough to remove a Power 1 enemy")
	sentence.queue_free()
	await process_frame
	var flood := board(["julgamento_da_era_afogada"])
	flood.set_card_at(front.x,front.y,front.z,CardDB.card("sineiro_sem_pressa"),5,{"armor_total":4})
	flood.set_card_at(other.x,other.y,other.z,CardDB.card("sineiro_sem_pressa"),3)
	flood.set_card_at(enemy.x,enemy.y,enemy.z,CardDB.card("sineiro_sem_pressa"),6)
	flood.set_card_at(reserve.x,reserve.y,reserve.z,CardDB.card("sineiro_sem_pressa"),2)
	flood.set_card_at(sheltered.x,sheltered.y,sheltered.z,CardDB.card("sineiro_sem_pressa"),2)
	flood._filled[0] = 7
	ck(flood._legal_targets(0,0).is_empty(), "Julgamento is unavailable at seven Momentum")
	flood._filled[0] = 8
	flood._max_orbs[0] = 8
	flood.set_card_at(center.x,center.y,center.z,CardDB.card("sineiro_sem_pressa"),3)
	flood._selection = 0
	flood._update_aim_arrow(Vector2(100,100))
	ck(not is_instance_valid(flood._aim_arrow), "Julgamento needs no target arrow")
	ck(flood._card_speed("julgamento_da_era_afogada") == "lento" and flood._legal_targets(0,0) == [-1], "Julgamento is a targetless slow spell")
	ck(flood._play_local_card(0,0,-1), "Julgamento cast through the local stack")
	if DisplayServer.get_name() != "headless":
		ck(flood._resolving_card_fx and flood._combat_board.has(front), "water VFX starts before units are destroyed")
	await pause_entry(flood)
	ck(flood._filled[0] == 0 and flood._combat_board.size() == 2 and flood._combat_board.has(reserve) and flood._combat_board.has(sheltered), "costs eight; both fields destroyed through armor; both reserves intact")
	if DisplayServer.get_name() != "headless":
		ck(flood.fx_casts != null and flood.fx_casts.is_area("julgamento_da_era_afogada","on_play"), "restored original water area cast")
	flood._opening._turn = 8
	await flood.end_turn()
	ck(flood._stars == [0,0],"empty fields do not score at a checkpoint")
	flood.queue_free()
	await process_frame
	var restricted := board(["julgamento_da_era_afogada"])
	restricted._filled[0] = 8
	restricted._max_orbs[0] = 8
	for field_slot in [front, other, center]:
		restricted.set_card_at(field_slot.x,field_slot.y,field_slot.z,CardDB.card("sineiro_sem_pressa"),3,{"summoning_sick":false})
	ck(restricted._move_unit(front,reserve),"first ally can retreat")
	await pause_entry(restricted)
	ck(restricted._move_unit(other,reserve2),"second ally can retreat")
	await pause_entry(restricted)
	ck(restricted._legal_targets(0,0) == [-1],"Julgamento stays playable at exactly two retreats")
	restricted._retreat_ally_by_effect(center)
	await pause_entry(restricted)
	ck(not restricted._combat_board.has(center) and restricted._legal_targets(0,0).is_empty(),"third retreat, even by an effect, blocks Julgamento")
	ck(not restricted._play_local_card(0,0,-1) and restricted._filled[0] == 8 and restricted._local_hand(0).has("julgamento_da_era_afogada"),"blocked cast does not spend Momentum or the card")
	await restricted.end_turn()
	await restricted.end_turn()
	ck(restricted._legal_targets(0,0) == [-1],"previous-turn retreats do not block Julgamento")
	restricted.queue_free()
	await process_frame
	var catalog: Dictionary = CardDB.data()
	var retired := ["voo", "regeneracao", "sobrepujanca"]
	ck(not retired.any(func(k): return catalog.keywords.has(k)), "retired keywords absent from live glossary")
	ck(not catalog.cards.values().any(func(c): return c.get("keywords", []).any(CardDB.retired_ucla35_keyword)), "retired keywords absent across the active catalog")
	var phoenix: Dictionary = catalog.cards["fenix_menor"]
	ck(phoenix.cost == 3 and phoenix.power == 2 and phoenix.keywords == ["mobilidade"] and phoenix.get("effects", []).is_empty(), "Fenix is exactly 3 cost, 2 Power, Mobilidade as its keyword")
	var mobile := board(["fenix_menor"])
	mobile.set_card_at(front.x,front.y,front.z,phoenix,2,{"summoning_sick":false})
	ck(mobile._slots[front]._medals.card_data.keywords == ["mobilidade"], "Fenix field shows the Mobilidade medallion")
	mobile.open_card_overlay("fenix_menor")
	ck(mobile._card_overlay.get_children().any(func(c): return c is RichTextLabel and c.text.contains("Mobilidade")), "inspection displays the Mobilidade glossary")
	mobile.close_card_overlay()
	click_slot(mobile,front)
	ck(mobile._slots[other].highlighted,"Mobilidade highlights the opposite field")
	click_slot(mobile,other)
	ck(not mobile._combat_board.has(front) and mobile._combat_board.has(other) and mobile._combat_board[other].live.exhausted, "Fenix crosses directly and exhausts")
	await pause_entry(mobile)
	ck(not mobile._move_unit(other,front),"Fenix cannot cross a second time while exhausted")
	mobile.queue_free()
	await process_frame
	quit(failures)
