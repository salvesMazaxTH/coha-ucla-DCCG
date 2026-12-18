extends SceneTree

const Updater = preload("res://scripts/ui/android_updater.gd")

func _initialize() -> void:
	var failed := false
	for test in [[36, "0.36"], [99, "0.99"], [100, "1.0"], [101, "1.1"], [199, "1.99"], [200, "2.0"], [100000, "1000.0"]]:
		var record := {"package": "com.csa.ucla35", "version_code": test[0], "version": test[1], "bytes": 100, "sha256": "a".repeat(64)}
		var ok: bool = Updater._version_code(test[1]) == test[0] and Updater.validated_manifest(record) == record
		print(("PASS " if ok else "FAIL ") + str(test))
		failed = failed or not ok
	for version in ["0.100", "1.00", "1.1", "1", "-1.0", "a.b"]:
		var record := {"package": "com.csa.ucla35", "version_code": 100, "version": version, "bytes": 100, "sha256": "a".repeat(64)}
		var ok: bool = Updater.validated_manifest(record).is_empty()
		print(("PASS rejects " if ok else "FAIL accepts ") + version)
		failed = failed or not ok
	var other_package := {"package": "com.csa.cardgame", "version_code": 101, "version": "1.1", "bytes": 100, "sha256": "a".repeat(64)}
	var isolated := Updater.validated_manifest(other_package).is_empty()
	print("PASS rejects the UCLA 1 update" if isolated else "FAIL accepted the UCLA 1 update")
	var release := {"package":"com.csa.ucla35", "version_code":42, "version":"0.42", "display_version":"0.1", "bytes":100, "sha256":"a".repeat(64)}
	var display_ok := Updater.validated_manifest(release) == release and Updater.display_version(release) == "0.1"
	print("PASS display 0.1 stays independent from install code 42" if display_ok else "FAIL display version coupling")
	ProjectSettings.set_setting("application/config/version","0.1")
	ProjectSettings.set_setting("application/config/ucla35_android_version_code",42)
	var running_ok := Updater._running_code() == 42
	print("PASS updater uses explicit Android code" if running_ok else "FAIL updater used display version as Android code")
	quit(1 if failed or not isolated or not display_ok or not running_ok else 0)
