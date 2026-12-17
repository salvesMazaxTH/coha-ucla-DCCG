extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rotation := preload("res://scripts/ucla35/battlefield_rotation.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func board(hand: Array = [], first := 0, hotseat := false) -> Control:
	var view := Stage.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.brasa.cards, Decks.data.brasa.domains, Decks.data.farol.cards, Decks.data.farol.domains, first, 91)
	view._opening._players[0].hand = hand.duplicate()
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play(hotseat)
	return view

func place(view: Control, id: String, slot: Vector3i, power: int, extra: Dictionary = {}) -> void:
	var data := CardDB.card(id).duplicate(true)
	data.merge(extra, true)
	view.set_card_at(slot.x, slot.y, slot.z, data, power, {"owner": slot.x, "summoning_sick": false})

func slot_live(view: Control, slot: Vector3i) -> Dictionary:
	return view._combat_board.get(slot, {}).get("live", {})

func wait_play(view: Control) -> void:
	while view._animating_entry > 0 or view._resolving_card_fx:
		await process_frame

func run() -> void:
	var schedule := board([], 1, true)
	ck(schedule._opening.snapshot().turn == 1 and schedule._field_rotation.active_effects == ["", ""], "turn 1 starts with both effects hidden")
	ck(schedule._field_location_views.size() == 3 and not schedule._field_location_views[0]._revealed and not schedule._field_location_views[1]._revealed, "both public locations start unrevealed")
	var previously: Array[String] = []
	var swap: Array[String] = []
	for turn in range(2, 9):
		await schedule.end_turn()
		var ids: Array[String] = schedule._field_rotation.active_effects.duplicate()
		ck(schedule._opening.snapshot().turn == turn, "normal end turn reaches global turn %d" % turn)
		ck(schedule._field_effect(2).is_empty() and schedule._field_location_views[2].get_node("LocationTitle").text == "CENTRO", "center remains neutral through global turn %d" % turn)
		match turn:
			2:
				ck(ids == ["", ""], "neither effect is public during the other player's first turn")
			3:
				ck(not ids[0].is_empty() and ids[1].is_empty(), "left reveals on the starting player's second turn")
				ck(schedule._field_location_views[0].get_node("LocationTitle").text == Rotation.info(ids[0]).name and not schedule._field_location_views[1]._revealed, "left HUD shows the public effect only")
			5:
				previously = ids
				ck(not ids[0].is_empty() and not ids[1].is_empty() and ids[0] != ids[1], "right reveals a different effect on the starting player's third turn")
			7:
				swap = ids
				var changed := 0
				for zone in 2:
					if ids[zone] != previously[zone]:
						changed += 1
						ck(not previously.has(ids[zone]), "swap introduces a previously unseen effect")
				ck(changed == 1, "one effect swaps on the starting player's fourth turn")
				for zone in 2:
					ck(schedule._field_location_views[zone].get_node("LocationTitle").text == Rotation.info(ids[zone]).name, "HUD shows current effect after swap, zone %d" % zone)
			8:
				ck(ids == swap, "the following turn keeps the swapped pair")
	schedule.queue_free()
	await process_frame

	var left := Vector3i(0, 0, 0)
	var left2 := Vector3i(0, 0, 1)
	var ret := Vector3i(0, 3, 0)
	var ret2 := Vector3i(0, 3, 1)
	var retreat := board([], 0, true)
	retreat._field_rotation.active_effects.assign(["free_retreat", ""])
	place(retreat, "sineiro_sem_pressa", left, 2)
	place(retreat, "sineiro_sem_pressa", left2, 2)
	ck(retreat._move_unit(left, ret) and not slot_live(retreat, ret).get("exhausted", false), "first ordinary retreat does not exhaust")
	await wait_play(retreat)
	ck(retreat._move_unit(left2, ret2) and slot_live(retreat, ret2).get("exhausted", false), "second retreat this turn exhausts normally")
	await wait_play(retreat)
	var enemy_left := Vector3i(1, 0, 1)
	var enemy_ret := Vector3i(1, 3, 0)
	await retreat.end_turn()
	place(retreat, "sineiro_sem_pressa", enemy_left, 2)
	ck(retreat._move_unit(enemy_left, enemy_ret) and not slot_live(retreat, enemy_ret).get("exhausted", false), "other player can use a fresh free retreat")
	retreat.queue_free()
	await process_frame

	var enemy_right := Vector3i(1, 1, 0)
	var arrival := board(["vigia_do_primeiro_sino"])
	arrival._field_rotation.active_effects.assign(["arrival_echo", ""])
	place(arrival, "sineiro_sem_pressa", enemy_right, 3)
	ck(arrival._play_local_card(0, 0, ret), "Vigia is played into reserve normally")
	ck(arrival._combat_board[ret].power == 2, "initial cast triggers Ao Entrar exactly once")
	await wait_play(arrival)
	arrival._combat_board[ret].live.summoning_sick = false
	ck(arrival._move_unit(ret, left) and arrival._combat_board[left].power == 3, "movement into Portao repeats the actual Ao Entrar effect")
	arrival.queue_free()
	await process_frame

	var moved := board()
	moved._field_rotation.active_effects.assign(["move_echo", ""])
	place(moved, "batedor_das_cinzas", ret, 1)
	ck(moved._move_unit(ret, left) and moved._combat_board[left].power == 3, "Batedor resolves Ao Mover twice in Calcada")
	ck(slot_live(moved, left).get("temporary_power", 0) == 2, "both echoes are temporary rather than permanent power")
	moved.queue_free()
	await process_frame

	var deaths := board(["bola_de_fogo"])
	deaths._field_rotation.active_effects.assign(["death_echo", ""])
	place(deaths, "sineiro_sem_pressa", enemy_left, 1, {"ucla35_on_destroyed": {"action": "draw", "amount": 1}})
	var hand_size: int = deaths._opening.snapshot().players[1].hand.size()
	ck(deaths._play_local_card(0, 0, enemy_left) and not deaths._combat_board.has(enemy_left), "lethal spell destroys the test creature in Velorio")
	ck(deaths._opening.snapshot().players[1].hand.size() == hand_size + 2, "death effect actually resolves two draws")
	await wait_play(deaths)
	deaths._opening._players[0].hand = ["bola_de_fogo"]
	deaths._filled[0] = 2
	place(deaths, "fenix_menor", enemy_left, 1)
	ck(deaths._play_local_card(0, 0, enemy_left) and deaths._pending_rebirth[1] == ["fenix_menor"], "Velorio cannot double Phoenix's printed one-shot rebirth")
	await wait_play(deaths)
	deaths._opening._players[0].hand = ["bola_de_fogo"]
	deaths._filled[0] = 2
	deaths._pending_rebirth[1].clear()
	place(deaths, "fenix_menor", enemy_left, 1)
	ck(deaths._play_local_card(0, 0, enemy_left) and deaths._pending_rebirth[1].is_empty(), "second Phoenix death stays spent even in Velorio")
	deaths.queue_free()
	await process_frame
	quit(failures)
