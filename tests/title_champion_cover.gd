extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _run() -> void:
	var menu_script = load("res://scripts/ui/menu_screens.gd")
	var pool: Array[String] = menu_script._cover_pool()
	_check(pool.size() >= 4 and pool.has("furia/vaelor_valkaitor.webp"), "cover uses the current published Champion card art")
	_check(not pool.has("fluxo/alexa_transformed.webp"), "transform-only card excluded")
	var previous: Array = []
	for i in 16:
		var drawn: Array[String] = menu_script._draw_cover_pair(pool, previous)
		_check(drawn.size() == 2 and drawn[0] != drawn[1] and drawn[0] in pool and drawn[1] in pool, "two distinct current portraits")
		_check(drawn.all(func(art): return art not in previous), "both portraits fresh when the catalog permits")
		previous = drawn
	var tiny: Array[String] = ["one"]
	_check(menu_script._draw_cover_pair(tiny, ["one"]) == ["one"], "single portrait catalog cannot duplicate")
	tiny.clear()
	_check(menu_script._draw_cover_pair(tiny, []).is_empty(), "empty catalog uses the background alone")
	var host = load("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	await process_frame
	var cover: Array = host.menu_screens._menu_cover.duplicate()
	_check(cover.size() == 2, "main scene enters with two champion portraits")
	_check(_cover_layers_ok(host.layer), "both portraits are mounted and input-transparent")
	host.menu_screens.show_menu()
	_check(host.menu_screens._menu_cover == cover, "redrawing the visible title does not reroll")
	host.clear_table()
	host.menu_screens.show_menu()
	_check(host.menu_screens._menu_cover.all(func(art): return art not in cover), "reentering the title rerolls both portraits")
	var config := ConfigFile.new()
	_check(config.load(menu_script.COVER_HISTORY_PATH) == OK and config.get_value("cover", "portraits") == host.menu_screens._menu_cover,
		"latest pair is available for next app launch")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		_check(shot != null and shot.save_png(args[0]) == OK, "title frame captured")
	host.queue_free()
	await process_frame
	print("%d cover checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _cover_layers_ok(layer: Control) -> bool:
	var sides := layer.get_children().filter(func(node): return node is TextureRect and node.has_meta("menu_cover_art"))
	if sides.size() != 2:
		return false
	return sides.all(func(node): return node.texture != null and node.mouse_filter == Control.MOUSE_FILTER_IGNORE)
