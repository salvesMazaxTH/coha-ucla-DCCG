extends SceneTree

const Updater = preload("res://scripts/ui/android_updater.gd")

func _initialize() -> void:
	var failed := false
	for test in [[36, "0.36"], [99, "0.99"], [100, "1.0"], [101, "1.1"], [199, "1.99"], [200, "2.0"], [100000, "1000.0"]]:
		var record := {"package": "com.csa.cardgame", "version_code": test[0], "version": test[1], "bytes": 100, "sha256": "a".repeat(64)}
		var ok: bool = Updater._version_code(test[1]) == test[0] and Updater.validated_manifest(record) == record
		print(("PASS " if ok else "FAIL ") + str(test))
		failed = failed or not ok
	for version in ["0.100", "1.00", "1.1", "1", "-1.0", "a.b"]:
		var record := {"package": "com.csa.cardgame", "version_code": 100, "version": version, "bytes": 100, "sha256": "a".repeat(64)}
		var ok: bool = Updater.validated_manifest(record).is_empty()
		print(("PASS rejects " if ok else "FAIL accepts ") + version)
		failed = failed or not ok
	quit(1 if failed else 0)
