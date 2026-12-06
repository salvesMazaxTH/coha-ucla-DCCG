extends SceneTree
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(820, 265)
	RenderingServer.set_default_clear_color(Color("#18141d"))
	var a := LeaderView.new().setup("naira")
	var b := LeaderView.new().setup("mali_magarc")
	var small := LeaderView.new().setup("naira")
	for leader in [a, b, small]:
		leader.shows_graveyard = false
		leader.shows_deck_pile = false
		leader.hp = 12
		root.add_child(leader)
	a.position = Vector2(10, 60)
	b.position = Vector2(286, 60)
	small.position = Vector2(622, 92)
	small.scale = Vector2.ONE * 0.66
	_check(not a.serene_ward.visible, "no inactive ward rendering")
	a.serene_ward.arm(14, 13)
	b.serene_ward.sync(14, 14)
	small.serene_ward.sync(14, 13)
	_check(a.serene_ward.visible and a.serene_ward.shown_turns == 2 and b.serene_ward.shown_turns == 1, "two turn states")
	_check(a.serene_ward._plate.scale.x < 0.9, "arming has anticipation")
	await create_timer(0.54).timeout
	_check(a.serene_ward._plate.scale.is_equal_approx(Vector2.ONE), "arming settles at the intended size")
	if not args.is_empty():
		await RenderingServer.frame_post_draw
		var capture := root.get_texture().get_image()
		_check(capture != null and capture.save_png(args[0]) == OK, "render snapshot saved")
	a.serene_ward.advance(14)
	_check(a.serene_ward.shown_turns == 1 and a.serene_ward.visible, "last turn retains the same charge")
	a.serene_ward.dismiss(true)
	b.serene_ward.advance(15)
	_check(a.serene_ward.visible and b.serene_ward.visible, "trigger and expiry each have an exit transition")
	await create_timer(0.44).timeout
	_check(not a.serene_ward.visible and not b.serene_ward.visible, "spent and expired remove both surfaces")
	quit(1 if failed else 0)
