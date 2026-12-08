extends SceneTree

const Frame = preload("res://scripts/ui/token_card_frame.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	root.size = Vector2i(1080, 510)
	RenderingServer.set_default_clear_color(Color("#171924"))
	var ids := ["sentinela_do_coro", "regente_de_asa_engomada", "rato_de_esgoto", "labareda"]
	var cards: Array[CardView] = []
	for i in ids.size():
		var v := CardView.new().setup(ids[i], {}, 2.05)
		v.position = Vector2(19 + i * 264, 50)
		root.add_child(v)
		cards.append(v)
	var duplicate := CardView.new().setup("uriel", {"over": {"token": true}}, 1.0)
	duplicate.position = Vector2(12, 500)
	root.add_child(duplicate)
	for frame in 10:
		await process_frame
	for i in [0, 2]:
		var v := cards[i]
		var rc := Rect2(Vector2.ZERO, v._face_size)
		var look := v._face_look(v._face_size.x / CardView.BASE.x, 20.5)
		_check(look["is_token"] and look["window_kind"] == "token", v.card_id + " uses its own full-art mask")
		_check(v._body_outline(rc, 20.5) == Frame.outline(rc), "highlight perimeter shares token frame")
		_check(not Geometry2D.is_point_in_polygon(rc.size * Vector2(0.08, 0.92), Frame.outline(rc)), "corner actually cut out")
	_check(not cards[1]._token_face and cards[3]._spell_face and not cards[3]._token_face, "creature and spell stay visually distinct")
	_check(duplicate._token_face, "dynamic copied token gets the same silhouette")
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty():
		for frame in 32:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		_check(shot != null and shot.save_png(args[0]) == OK, "rendered reference")
	quit(1 if failures else 0)
