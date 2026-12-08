extends SceneTree

const Frame := preload("res://scripts/ui/spell_card_frame.gd")
const IDS := ["labareda", "bola_de_neve", "rato_do_ossuario", "lucien", "camara_de_extase", "pombo_de_praca"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	var capture := OS.get_cmdline_user_args()
	RenderingServer.set_default_clear_color(Color("#16121e"))
	root.size = Vector2i(845, 655)
	var views: Array[CardView] = []
	for i in IDS.size():
		var id := String(IDS[i])
		var view := CardView.new().setup(id, {}, 1.68)
		view.position = Vector2(38 + (i % 3) * 266, 26 + (i / 3) * 316)
		root.add_child(view)
		views.append(view)
	for i in 12:
		await process_frame
	for view in views:
		var factor := view._face_size.x / CardView.BASE.x
		var look: Dictionary = view._face_look(factor, 10.0 * factor)
		_check(look["full_art"] and look["art"].size.y > view._face_size.y * 0.89, view.card_id + " spans the face vertically")
		var is_spell: bool = CardDB.card(view.card_id)["type"] == "spell"
		_check((look["window_kind"] == "spell") == is_spell, view.card_id + " uses the proper art mask")
		var art: Rect2 = look["art"]
		var expected_trim := (view._face_size / CardView.BASE) * 3.0 if is_spell else Vector2.ONE * factor * (3.8 if look["is_token"] else 3.3)
		_check(art.position.is_equal_approx(expected_trim) and (view._face_size - art.end).is_equal_approx(expected_trim),
			view.card_id + " matches its frame trim")
		if is_spell:
			_check(view._art_window == Frame.outline(Rect2(Vector2.ZERO, view._face_size), 3.0), "art uses the original spell silhouette")
	var base := Frame.outline(Rect2(Vector2.ZERO, Vector2(120, 170)))
	_check(base[0] == Vector2(14, 0) and base[3] == Vector2(120, 152) and base[4] == Vector2(107, 170), "clipped corners match UCLA 3")
	if not capture.is_empty():
		for i in 32:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		_check(image != null and image.save_png(capture[0]) == OK, "visual reference saved")
	else:
		var spell := views[0]
		spell.face_down = true
		spell.queue_redraw()
		for i in 3:
			await process_frame
		_check(not spell._spell_face and not spell._face_look(1.0, 10.0)["full_art"], "card back does not reveal its type or art")
	for view in views:
		view.queue_free()
	await process_frame
	quit(1 if failures else 0)

