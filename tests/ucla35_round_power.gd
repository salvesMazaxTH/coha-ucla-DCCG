extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Online := preload("res://scripts/ucla35/online_board.gd")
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
		if starting_seat == 0:
			var remote := Online.snapshot(table, 1)
			ck(table._combat_board[left].damage == 1 and remote.board[Vector3i(1,0,0)].damage == 1, "first turn preserves damage locally and in the remote snapshot")
		if starting_seat == 0:
			ck(table._stars == [0, 0] and table._current_power(table._combat_board, enemy) == 1, "first player's Weyne lasts through opposing turn")
			await table.end_turn()
		ck(table._stars == [1, 0] and table._current_power(table._combat_board, enemy) == 3, "checkpoint counts Weyne then resets Power for either turn order")
		ck(table._combat_board[left].damage == 0, "end of either turn order clears damage only after scoring")
		table.queue_free()
		await process_frame
	var slot := Vector3i(0,0,0)
	var piece := {slot: {"power":1, "damage":0, "live":{"temporary_power":-1,"turn_power_adjustment":-3}}}
	var half := Rules.settle(piece, [0, 0], 9)
	ck(half.board[slot].power == 4 and half.board[slot].live.temporary_power == -1 and not half.board[slot].live.has("turn_power_adjustment"), "Serene rescue ends at turn boundary while round modifiers persist")
	var end := Rules.settle(half.board, [0, 0], 10)
	ck(end.board[slot].power == 5 and not end.board[slot].live.has("temporary_power"), "round modifiers reset even without a scoring checkpoint")
	var opposite := Vector3i(1,0,0)
	var center := Vector3i(0,Rules.MIDDLE_FIELD,0)
	var fields := {slot:{"power":5,"damage":2}, opposite:{"power":4}, center:{"power":1}}
	var first_turn := Rules.settle(fields,[0,0],7)
	var check := Rules.settle(first_turn.board,[0,0],8)
	ck(check.totals[0] == [3,4] and check.scorer == -1 and check.board[slot].damage == 0, "damage from the first turn denies the star, then clears")
	var non_star_round := Rules.settle(fields,[0,0],6)
	ck(not non_star_round.checkpoint and non_star_round.board[slot].damage == 0, "damage also clears after both players on a round with no checkpoint")
	quit(failures)
