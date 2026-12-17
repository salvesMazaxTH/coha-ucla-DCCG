extends SceneTree
var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var menu := scene.instantiate()
	root.add_child(menu)
	await process_frame
	root.unfocusable = true
	var key := InputEventKey.new()
	key.keycode = KEY_F11
	key.pressed = true
	root.push_input(key)
	await process_frame
	await process_frame
	check(menu._is_fullscreen(), "F11 enters fullscreen")
	key.echo = true
	root.push_input(key)
	await process_frame
	check(menu._is_fullscreen(), "holding F11 does not repeat")
	menu._play.pressed.emit()
	menu._deck_buttons[0].pressed.emit()
	check(is_instance_valid(menu._fullscreen_board), "match has clickable button")
	menu._fullscreen_board.pressed.emit()
	await process_frame
	await process_frame
	check(not menu._is_fullscreen() and root.mode == Window.MODE_WINDOWED, "match button restores window")
	menu._back.pressed.emit()
	menu._fullscreen_menu.pressed.emit()
	await process_frame
	await process_frame
	check(menu._is_fullscreen(), "menu button enters fullscreen")
	root.mode = Window.MODE_WINDOWED
	await process_frame
	menu.queue_free()
	await process_frame
	quit(int(failed))

func check(ok: bool, title: String) -> void:
	print(("PASS " if ok else "FAIL ") + title)
	failed = failed or not ok
