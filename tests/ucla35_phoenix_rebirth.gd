extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func run() -> void:
	var view := Stage.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.brasa.cards, Decks.data.brasa.domains, Decks.data.farol.cards, Decks.data.farol.domains, 0, 93)
	view._opening._players[0].hand = ["bola_de_fogo"]
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	var phoenix := CardDB.card("fenix_menor")
	var destruction := String(CardDB.data().triggers["on_death"].name)
	ck(destruction.begins_with("Ao Ser Destru") and String(phoenix.text).begins_with(destruction),"card and glossary use the same destruction wording")
	var field := Vector3i(1,1,3)
	var reserve := Vector3i(1,3,0)
	view.set_card_at(field.x,field.y,field.z,phoenix,1,{"damage":1,"owner":1})
	ck(phoenix.cost == 3 and phoenix.power == 2 and phoenix.keywords == ["mobilidade"], "Phoenix printed stats and sole mechanic keyword")
	ck(view._play_local_card(0,0,field), "real lethal Fireball applied to Phoenix")
	ck(not view._combat_board.has(field) and not view._combat_board.has(reserve) and view._pending_rebirth[1] == ["fenix_menor"], "death queues one later return")
	while view._animating_entry > 0:
		await process_frame
	await view.end_turn()
	var reborn: Dictionary = view._combat_board.get(reserve,{})
	ck(not reborn.is_empty() and reborn.power == 2 and reborn.definition._ucla35_id == "fenix_menor" and not reborn.definition.get("token",false) and reborn.definition.keywords == ["mobilidade"], "next owner's turn returns the original Phoenix card in reserve")
	ck(view._pending_rebirth[1].is_empty() and reborn.live.summoning_sick, "one shot; fresh token is not already ready")
	var before: Dictionary = view._combat_board.duplicate()
	view._combat_board.erase(reserve)
	view._record_combat_deaths(before,view._combat_board)
	ck(view._pending_rebirth[1].is_empty(), "second death never queues another rebirth")
	ck(not view.set_card_at(1,3,4,CardDB.card("fenix_menor_ficha"),1), "legacy tokens cannot enter the active 3.5 match")
	view.queue_free()
	await process_frame
	quit(failures)
