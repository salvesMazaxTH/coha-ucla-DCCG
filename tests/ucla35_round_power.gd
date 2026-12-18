extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func place(table, coord: Vector3i, id: String, power: int, live := {}) -> bool:
	return table.set_card_at(coord.x, coord.y, coord.z, CardDB.card(id), power, live)
func run() -> void:
	for starting_seat in [0, 1]:
		var table := Stage.instantiate()
		root.add_child(table)
		var deck: Dictionary = Decks.data.farol
		ck(table.start_match(deck.cards, deck.domains, deck.cards, deck.domains, starting_seat, 29).is_empty(), "prebuilt is playable")
		table.enable_local_play(true)
		table._opening._active = 0
		table._opening._turn = 7 if starting_seat == 0 else 8
		table._priority.reset(0)
		table._field_rotation.active_effects.assign(["", ""])
		var reserve := Vector3i(0, Rules.RESERVE, 0)
		var middle := Vector3i(0, Rules.MIDDLE_FIELD, 0)
		var enemy := Vector3i(1, Rules.MIDDLE_FIELD, 0)
		var left := Vector3i(0, 0, 0)
		var right := Vector3i(1, 1, 0)
		place(table, reserve, "weyne", 2, {"summoning_sick":false})
		place(table, enemy, "sineiro_sem_pressa", 3)
		place(table, left, "sineiro_sem_pressa", 2, {"damage":1})
		place(table, right, "sineiro_sem_pressa", 2)
		ck(table._move_unit(reserve, middle) and table._current_power(table._combat_board, enemy) == 1, "Weyne flips center on movement")
		await table.end_turn()
		ck(table._combat_board[left].damage == 0, "marked damage clears each turn")
		if starting_seat == 0:
			ck(table._stars == [0, 0] and table._current_power(table._combat_board, enemy) == 1, "first player's Weyne lasts through opposing turn")
			await table.end_turn()
		ck(table._stars == [1, 0] and table._current_power(table._combat_board, enemy) == 3, "checkpoint counts Weyne then resets Power for either turn order")
		table.queue_free()
		await process_frame
	var slot := Vector3i(0,0,0)
	var piece := {slot: {"power":1, "damage":0, "live":{"temporary_power":-1,"turn_power_adjustment":-3}}}
	var half := Rules.settle(piece, [0, 0], 9)
	ck(half.board[slot].power == 4 and half.board[slot].live.temporary_power == -1 and not half.board[slot].live.has("turn_power_adjustment"), "Serene rescue ends at turn boundary while round modifiers persist")
	var end := Rules.settle(half.board, [0, 0], 10)
	ck(end.board[slot].power == 5 and not end.board[slot].live.has("temporary_power"), "round modifiers reset even without a scoring checkpoint")
	quit(failures)
