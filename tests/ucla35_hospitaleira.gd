extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const HOSP := "hospitaleira_do_alvorecer"
const EL := "eliel_vigia_da_aurora"
const DR := "draco_lanca_aerea"
const BODY := "cervo_musgoso"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func board(seat := 0, hand: Array = []) -> Control:
	var view := Stage.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.farol.cards, Decks.data.farol.domains, Decks.data.brasa.cards, Decks.data.brasa.domains, seat, 22)
	view._opening._players[0].hand = []
	view._opening._players[1].hand = []
	view._opening._players[seat].hand = hand
	view._show_opening(view._opening.snapshot())
	view.enable_local_play(true)
	view._accept_hotseat_handoff()
	view._filled[seat] = 8
	return view

func place(view: Control, id: String, slot: Vector3i, power: int) -> void:
	view.set_card_at(slot.x, slot.y, slot.z, CardDB.card(id), power, {"owner": slot.x, "summoning_sick": false})

func wait_entry(view: Control) -> void:
	while view._animating_entry > 0 or view._resolving_card_fx:
		await process_frame

func run() -> void:
	var data := CardDB.card(HOSP)
	ck(data.cost == 1 and data.power == 1 and CardView.colorize_rules(data.text).begins_with("[b][color=#ff9a4a]Condicional (1x por turno):[/color][/b]") and data.ucla35_on_field_arrival.amount == 1, "catalog uses approved cost, Power, and trigger")
	for id: String in ["raia_do_contrafluxo", "veska_loba_do_subsolo_real"]:
		var formatted := CardView.colorize_rules(CardDB.card(id).text)
		ck(formatted.begins_with("[b][color=#ff9a4a]") and formatted.contains(" (1x por turno):[/color][/b]"), "formatted trigger keeps the limit before the colon: " + id)
	var h := Vector3i(0, 0, 0)
	var a := Vector3i(0, 0, 1)
	var spot := Vector3i(0, 0, 2)
	var other := Vector3i(0, 1, 0)
	var reserve := Vector3i(0, 3, 0)
	var reserve2 := Vector3i(0, 3, 1)
	var v := board()
	place(v, HOSP, reserve, 1)
	place(v, BODY, a, 2)
	place(v, BODY, other, 2)
	ck(v._move_unit(reserve, h) and v._combat_board[a].power == 2, "does not trigger on her own arrival")
	await wait_entry(v)
	place(v, BODY, reserve, 2)
	place(v, BODY, reserve2, 2)
	ck(v._move_unit(reserve, spot) and not v._pending_enter_target.is_empty(), "ally moving in opens target selection")
	ck(not v._choose_enter_target(h) and not v._choose_enter_target(other), "cannot choose herself or the other field")
	ck(v._choose_enter_target(a) and v._combat_board[a].power == 3, "choosing another ally grants one Power")
	await wait_entry(v)
	ck(v._move_unit(reserve2, Vector3i(0,0,3)) and v._combat_board[a].power == 3 and v._pending_enter_target.is_empty(), "the second arrival of the same turn does not trigger")
	await wait_entry(v)
	await v.end_turn()
	v._opening._players[1].hand = []
	ck(v._combat_board[a].power == 3, "the bonus survives scoring and cleanup")
	var enemy_from := Vector3i(1,3,0)
	var enemy_to := Vector3i(1,0,0)
	place(v, BODY, enemy_from, 2)
	ck(v._move_unit(enemy_from, enemy_to) and v._pending_enter_target.source == h, "opposing movement on the next turn triggers for the Hospitaleira owner")
	ck(not v._choose_enter_target(enemy_to) and v._choose_enter_target(a) and v._combat_board[a].power == 4, "cannot buff opponent; can buff the same ally next turn")
	v.free()
	var w := board(0, [EL, BODY])
	place(w, HOSP, h, 1)
	place(w, BODY, a, 2)
	ck(w._play_local_card(0,0,spot) and w._choose_enter_target(spot) and w._combat_board[spot].power == 3, "direct allied play triggers and may buff the arriving ally")
	w.free()
	var z := board(1, [BODY, DR])
	place(z, HOSP, h, 1)
	place(z, BODY, a, 2)
	ck(z._play_local_card(1,0,enemy_from) and z._combat_board[a].power == 2, "playing into reserve does not trigger")
	await wait_entry(z)
	ck(z._play_local_card(1,0,enemy_to) and z._combat_board[a].power == 3 and z._combat_board[h].power == 1, "direct opposing play buffs the only other ally without prompting")
	z.free()
	await process_frame
	quit(failures)
