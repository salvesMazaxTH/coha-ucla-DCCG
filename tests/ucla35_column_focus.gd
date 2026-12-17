extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
var failures := 0
var focus := Vector2i(-1,-1)
var seen: Array[Vector2i] = []
var first_column_strikes := 0
var expanded := false

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func run() -> void:
	var view := Stage.instantiate()
	root.add_child(view)
	await process_frame
	view.set_card_at(0,0,0,CardDB.card("vael"),2,{"rapidez": 2, "keywords": []})
	view.set_card_at(1,0,0,CardDB.card("lucien"),5,{"rapidez": 0, "keywords": []})
	view.set_card_at(0,0,2,CardDB.card("cervo_musgoso"),2,{"keywords": []})
	view.set_card_at(1,1,1,CardDB.card("vael"),2,{"keywords": []})
	view.set_card_at(0,2,3,CardDB.card("lucien"),2,{"keywords": []})
	view.combat_column_focus_changed.connect(func(location: int, column: int, focused: bool):
		var identified := Vector2i(location,column)
		var panels: Array[Node] = view._canvas.get_children().filter(func(n): return String(n.name).begins_with("CombatColumnGlow"))
		if focused:
			ck(focus == Vector2i(-1,-1) and panels.size() == 1, "single highlight at %s" % identified)
			ck(view._canvas.get_children().all(func(n): return n.z_index != 40 and not String(n.name).begins_with("FallingCard")), "previous visual effects finished")
			focus = identified
			seen.append(identified)
			var panel: Panel = panels[0]
			var inv: Transform2D = view._canvas.get_global_transform_with_canvas().affine_inverse()
			var combined := Rect2()
			for side in 2:
				var card: Control = view._slots[Vector3i(side, location, column)]
				var rect: Rect2 = inv * card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
				combined = combined.merge(rect) if side == 1 else rect
			ck(Rect2(panel.position, panel.size).encloses(combined) and panel.get_child_count() == 0, "outline covers both slots without a badge")
		else:
			ck(focus == identified and panels.is_empty() and view._combat_column_fx.is_empty(), "highlight ends after its own effects")
			focus = Vector2i(-1,-1))
	view.combat_lunge_started.connect(func(source: Vector3i, _target: Variant):
		var col := Vector2i(source.y,source.z)
		ck(focus == col, "lunge only while its column is active")
		if col == Vector2i(0,0):
			first_column_strikes += 1)
	ck(await view.end_turn(), "actual turn completed")
	ck(seen == [Vector2i(0,0),Vector2i(0,2),Vector2i(1,1),Vector2i(2,3)], "left to right, including location boundaries")
	ck(first_column_strikes == 2 and seen.count(Vector2i(0,0)) == 1, "Rapidez and retaliation share one highlight")
	ck(focus == Vector2i(-1,-1), "no dangling highlight after combat")
	view.queue_free()
	await process_frame
	quit(failures)
