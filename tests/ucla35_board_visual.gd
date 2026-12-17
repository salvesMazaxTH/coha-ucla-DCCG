extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func run() -> void:
	var output := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	var view := Board.instantiate()
	root.add_child(view)
	await process_frame
	ck(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/ucla35_board.tscn", "actual app boots into new board")
	ck(view._slots.size() == 24, "four opposite slots per side in three locations")
	ck(view.ORIGINS[1] == Vector2(389, 518) and view.ORIGINS[2].x - view.ORIGINS[0].x - view.WIDTHS[0] == 124.0, "approved gap and centre")
	ck(view._life[0].life == 20 and view._life[1].life == 20, "20 life per player")
	for screen in [Vector2(1280,720), Vector2(1920,1080), Vector2(800,360)]:
		view.size = screen
		view._layout()
		var scene_rect: Rect2 = view._canvas.get_global_rect()
		var left = view._life[0]
		var right = view._life[1]
		var stage_scale: float = view._canvas.scale.x
		var middle := Rect2(scene_rect.position + view.ORIGINS[1] * stage_scale, Vector2(view.WIDTHS[1],401) * stage_scale)
		ck(not left.get_global_rect().intersects(middle) and not right.get_global_rect().intersects(middle), "avatars do not cover middle location at %s" % screen)
		ck(scene_rect.encloses(left.get_global_rect()) and scene_rect.encloses(right.get_global_rect()), "both life shields fit at %s" % screen)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ck(view._life[0].accent == Color("#3b6fb6") and view._life[1].accent == Color("#b6473b"), "local blue, opponent red")
	var own_target: Vector2 = view.player_target_global(0)
	var opposing_target: Vector2 = view.player_target_global(1)
	ck(is_equal_approx(own_target.x, opposing_target.x) and own_target.y > opposing_target.y, "lunge targets share centre axis and correct end")
	var sample := ["vael", "voltexz", "gabluro_dragao_vigario", "lucien", "isarelis", "uriel", "nerithia", "aldren_bastiao_dos_vivos", "istrava_voz_do_pacto"]
	var coords := [[1,0,0],[1,0,2],[0,0,0],[0,0,1],[1,1,0],[1,1,2],[0,1,1],[0,1,2],[1,2,1],[1,2,3],[0,2,0],[0,2,3]]
	for i in coords.size():
		var pos: Array = coords[i]
		var definition := CardDB.card(sample[i % sample.size()])
		if definition.is_empty():
			definition = CardDB.card("vael")
		ck(view.set_card_at(pos[0], pos[1], pos[2], definition, 2 + i % 5), "write to slot %s" % [pos])
	var v = view._slots[Vector3i(1,0,0)]
	ck(v.card_power == 2 and v.card_definition.type == "creature" and ResourceLoader.exists(v.card_art_path), "single power plus real catalog portrait")
	ck(v._medals.inst.rapidez == 1 and v._medals.battlefield_stats_only, "real enlarged UCLA1 keyword drawer")
	ck(not view.set_card_at(0, 1, 4, {}, 0), "refuse out of range slot")
	var selected := []
	view.slot_inspected.connect(func(s, l, c): selected.append(Vector3i(s,l,c)))
	v.inspected.emit()
	ck(selected == [Vector3i(1,0,0)], "slot inspection retains correct logical index")
	view.set_life(0, 16)
	ck(view._life[0].life == 16, "life renders runtime state")
	view.set_life(0, 20)
	view.set_momentum(0, [true, true, false], 1)
	view.set_momentum(1, [true, false, false])
	ck(view._momentum_rows[0].get_child_count() == 4 and view._momentum_rows[0].get_child(0).filled, "UCLA1 Momentum orbs render with real fill state")
	if not output.is_empty():
		for frame in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		ck(root.get_texture().get_image().save_png(output) == OK, "capture integrated project")
	root.remove_child(view)
	view.free()
	await process_frame
	quit(failures)
