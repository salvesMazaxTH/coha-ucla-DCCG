extends SceneTree

const ReplayStatus := preload("res://scripts/ui/replay_card_status.gd")

class BadgeProbe extends CardView:
	var labels: Array[String] = []
	var badge_center := Vector2.ZERO
	var drew := false

	func _draw() -> void:
		labels.clear()
		badge_center = Vector2.ZERO
		_kw_badges(Rect2(0, 0, 100, 100), {}, 0.84, true)
		drew = true

	func _counters_badge(center: Vector2, radius: float, scale_factor: float, amount: int) -> void:
		badge_center = center
		super._counters_badge(center, radius, scale_factor, amount)

	func _text(_font: Font, label: String, _center: Vector2, _size: float, _color: Color) -> void:
		labels.append(label)


var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failed += 1

func _probe(instance: Dictionary, board_face: bool = true) -> BadgeProbe:
	var view := BadgeProbe.new()
	view.battlefield_stats_only = board_face
	view.inst = instance
	root.add_child(view)
	return view

func _run() -> void:
	var board := _probe({"damage": 0, "counters": 3})
	var stacked := _probe({"damage": 0, "counters": 12, "armor": 1, "keywords": ["rompante"]})
	var empty := _probe({"damage": 0, "counters": 0})
	var outside := _probe({"counters": 3}, false)
	var inspected := _probe({"damage": 0, "counters": 3}, false)
	for i in 4:
		await process_frame
	_check(board.drew and board.labels == ["+3"], "battlefield-only face draws the counter numeral")
	_check(stacked.drew and stacked.labels.has("+12") and stacked.badge_center.y > board.badge_center.y,
		"double-digit numeral shares the badge column with other medallions")
	_check(empty.drew and empty.labels.is_empty() and empty.badge_center == Vector2.ZERO,
		"zero counters reserve no medallion")
	_check(outside.drew and outside.labels.is_empty() and outside.badge_center == Vector2.ZERO,
		"non-field data does not draw a counter medallion")
	_check(inspected.drew and inspected.labels.has("+3"), "full face keeps live battlefield counters")
	var replay := ReplayStatus.new()
	replay.at({"type": "silence"}, board, 0.0)
	for i in 4:
		await process_frame
	_check(not board.labels.has("+3") and not board.inst.has("counters"), "silence removes the marker badge at the replay moment")
	replay.at({"type": "buff", "counters": 1}, board, 0.0)
	for i in 4:
		await process_frame
	_check(board.labels.has("+1"), "a later grant shows its own new marker count")
	for view in [board, stacked, empty, outside, inspected]:
		view.queue_free()
	quit(failed)