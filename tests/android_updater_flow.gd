extends SceneTree
## Run against tools/serve_apk.js on a fixture (any nonempty file called ucla35.apk),
## with a generated manifest whose version is newer than project.godot.

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	failures += 0 if ok else 1

func until(dialog: Control, states: Array, timeout_ms := 6000) -> void:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while not states.has(dialog._stage) and Time.get_ticks_msec() < deadline:
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Pass the fixture server URL after --.")
		quit(1)
		return
	# A live release can be tested by simulating an older installed version.
	var simulated_install := OS.get_environment("UCLA35_TEST_UPDATE_FROM")
	if not simulated_install.is_empty():
		ProjectSettings.set_setting("application/config/version", simulated_install)
		ProjectSettings.set_setting("application/config/ucla35_android_version_code", 0)
	var updater = load("res://scripts/ui/android_updater.gd")
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth:
		auth.set_process(false)
	var board = load("res://scenes/ucla35_frontend.tscn").instantiate()
	root.add_child(board)
	await process_frame
	updater.prune_cache()
	var dlg: Control = updater.new()
	board.layer.add_child(dlg)
	dlg.open(board, args[0])
	await until(dlg, ["available", "retry", "current"])
	check(dlg._stage == "available", "new release reachable, offered without browser")
	if dlg._stage != "available":
		quit(1)
		return
	var record: Dictionary = dlg._release.duplicate()
	check(updater.validated_manifest(record) == record, "manifest has package, version, bytes and digest")
	for change in [{"package": "com.csa.cardgame"}, {"package": "com.other"}, {"version": "nonsense"}, {"bytes": -1}, {"sha256": 42}, {"version_code": 1.5}]:
		var invalid := record.duplicate()
		invalid.merge(change, true)
		check(updater.validated_manifest(invalid).is_empty(), "rejects " + str(change))
	dlg._primary.pressed.emit()
	await until(dlg, ["ready", "retry", "download_retry"], 120000)
	check(dlg._stage == "ready", "downloads, checks SHA-256, and offers the Android installer")
	check(FileAccess.file_exists(updater.APK) and not FileAccess.file_exists(updater.PART), "single private verified file; no partial remains")
	dlg.queue_free()
	await process_frame
	dlg = updater.new()
	board.layer.add_child(dlg)
	dlg.open(board, args[0])
	await until(dlg, ["ready", "retry", "available"])
	check(dlg._stage == "ready", "reopening UI reuses the already verified download")
	dlg._release.sha256 = "0".repeat(64)
	dlg._download()
	await until(dlg, ["retry", "ready", "download_retry"])
	check(dlg._stage == "retry" and not FileAccess.file_exists(updater.PART), "stale version response cleans up and offers a metadata refresh")
	updater._remove(updater.APK)
	updater._remove(updater.RECORD)
	board.queue_free()
	await process_frame
	quit(1 if failures else 0)
