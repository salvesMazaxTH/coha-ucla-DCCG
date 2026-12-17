extends SceneTree
const Table := preload("res://scenes/ucla35_board.tscn")
const Face := preload("res://scripts/ucla35/visual/card_face.gd")
const Combat := preload("res://scripts/ucla35/positional_combat.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, title: String) -> void:
	print(("PASS " if ok else "FAIL ") + title)
	if not ok:
		failures += 1

func run() -> void:
	var view := Table.instantiate()
	root.add_child(view)
	await process_frame
	var d := CardDB.card("lucien").duplicate()
	d.power = 4
	var a := Vector3i(0,0,0)
	var b := Vector3i(0,0,1)
	var c := Vector3i(0,0,2)
	view.set_card_at(a.x,a.y,a.z,d,4)
	view.set_card_at(b.x,b.y,b.z,d,7)
	view.set_card_at(c.x,c.y,c.z,d,7,{"damage": 2})
	var plain = view._slots[a]
	var boosted = view._slots[b]
	var wounded = view._slots[c]
	check(not plain._power_damage_badge.visible, "unchanged creature has no extra medallion")
	check(boosted._power_damage_badge.visible and boosted._power_damage_badge.maximum_power == 7, "buff shows maximum and current")
	var badge = wounded._power_damage_badge
	check(badge.visible and badge.marked_damage == 2 and badge.maximum_power == 9 and badge.current_power == 7, "marked two, maximum nine, current seven")
	check(Face.corner_stat_color(7,4,true) == Color("#ff625b") and Face.corner_stat_color(7,4,false) == Color("#69ed8a"), "damage red wins over a buff")
	check(Face.corner_stat_color(2,4,false,true) == Color("#69ed8a") and Face.corner_stat_color(5,4,false,true) == Color("#ff625b"), "cost corner uses printed cost, discounts green and surcharges red")
	check(view._canvas.get_children().all(func(n): return not n is Label or n.text != "UCLA 3.5"), "no header on the table")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[0]) == OK, "actual medallions render")
	var foe := Vector3i(1,0,0)
	var e := CardDB.card("vael").duplicate()
	e.power = 2
	view.set_card_at(foe.x,foe.y,foe.z,e,2)
	var result := Combat.resolve(view._combat_board,[20,20])
	var first_beat: Dictionary = result.events[0]
	view._record_combat_deaths(view._combat_board,result.board)
	var falling := view._canvas.get_node_or_null("FallingCard") as Control
	check(is_instance_valid(falling) and falling.material is ShaderMaterial and falling.material.shader.resource_path.ends_with("/dissolve.gdshader"), "death plays original burn shader")
	view._render_combat_snapshot(first_beat.board,first_beat.life)
	check(plain.damage_marked == 2 and plain.card_power == 2 and plain._power_damage_badge.visible, "real impact snapshot feeds the badge")
	view._render_combat_snapshot(result.board,result.life)
	check(plain.damage_marked == 0 and plain.card_power == 4 and not plain._power_damage_badge.visible, "cleanup restores color and hides unchanged medallion")
	await create_timer(0.70).timeout
	check(not is_instance_valid(falling), "dissolve removes the effect node")
	view.queue_free()
	await process_frame
	quit(failures)
