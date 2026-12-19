extends SceneTree

class MobileBoard extends "res://scripts/ucla35/board_stage.gd":
	func _use_mobile_table() -> bool:
		return true

var failures := 0
func _initialize() -> void:
	verify.call_deferred()

func check(condition: bool, message: String) -> void:
	print(("PASS " if condition else "FAIL ") + message)
	if not condition:
		failures += 1

func verify() -> void:
	var board := MobileBoard.new()
	root.add_child(board)
	for viewport_size in [Vector2(2048, 922), Vector2(2400, 1080), Vector2(1600, 900)]:
		board.size = viewport_size
		board._layout()
		var stage: Control = board._canvas
		var bg: Control = board._table_background
		var left_edge: float = stage.position.x + bg.position.x * stage.scale.x
		var right_edge: float = left_edge + bg.size.x * stage.scale.x
		check(absf(left_edge) < 0.1 and absf(right_edge - viewport_size.x) < 0.1, "%s fills the viewport with no bars" % viewport_size)
		check(is_equal_approx(stage.scale.x, stage.scale.y), "uniform card and text scale")
		var previous_end := -INF
		var targets_ok := true
		for field: int in [0, 2, 1]:
			var arena: Control = board._field_arenas[field]
			check(previous_end < arena.position.x, "battlefields do not overlap")
			previous_end = arena.position.x + arena.size.x
			for side in 2:
				for column in (3 if field == 2 else 5):
					var slot: Control = board._slots[Vector3i(side, field, column)]
					var tap: Vector2 = slot.get_global_transform_with_canvas() * (slot.size * 0.5)
					var local: Vector2 = stage.get_global_transform_with_canvas().affine_inverse() * tap
					targets_ok = targets_ok and board._point_in_control(tap, slot) and board._hand_play_area().has_point(local)
		check(targets_ok, "all 26 slots accept taps and drops after relayout")
		var overlay := board._new_inspection_overlay()
		for side in 2:
			var wing: Control = overlay.get_node("SideVeil%d" % side)
			check(wing.visible and wing.mouse_filter == Control.MOUSE_FILTER_STOP and is_equal_approx(wing.size.x, board._landscape_extra / 2.0), "side modal blocks underlying board touches")
		board.close_card_overlay()
	board.size = board.STAGE_SIZE
	board._layout()
	check(board._landscape_extra == 0 and board._field_arenas[0].position.x == 22 and board._table_background.position.x == 0, "resizing restores original coordinates")
	board.queue_free()
	await process_frame
	quit(failures)
