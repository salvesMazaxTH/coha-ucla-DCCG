extends SceneTree
const Notice := preload("res://scripts/ucla35/checkpoint_notice.gd")
const Score := preload("res://scripts/ucla35/star_scoreboard.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func run() -> void:
	var upcoming: Array[int] = []
	var active: Array[int] = []
	for turn in range(1, 26):
		match Notice.notice_kind(turn):
			"active": active.append(turn)
			"upcoming": upcoming.append(turn)
	ck(upcoming == [5, 9, 13, 17, 21], "one warning per previous round, no duplicates")
	ck(active == [7, 11, 15, 19, 23], "one opening overlay per checkpoint round")
	for turn in [5, 7]:
		var kind := Notice.notice_kind(turn)
		var overlay := Notice.new()
		overlay.set_notice(Vector2(1440, 1130), turn, kind)
		root.add_child(overlay)
		var message: Label = overlay.find_child("Message", true, false)
		var heading: Label = overlay.find_child("Round", true, false)
		ck(message.text == (Notice.UPCOMING_TEXT if turn == 5 else Notice.ACTIVE_TEXT), "shows correct precursor / checkpoint copy")
		ck(heading.text.ends_with("3" if turn == 5 else "4") and overlay.size == Vector2(1440, 1130), "correct round and viewport extent")
		ck(overlay.mouse_filter == Control.MOUSE_FILTER_STOP and overlay.z_index == 200, "modal blocks play while shown")
		await overlay.play(kind)
		await process_frame
		await process_frame
		ck(not is_instance_valid(overlay), "fade completes and overlay releases input")
	var score := Score.new()
	root.add_child(score)
	score.set_stars([2, 1])
	score.set_at_stake(1)
	ck(score._at_stake == 1 and score._stars == [2, 1], "pulse does not award a star")
	score.set_at_stake(-1)
	ck(score._at_stake == -1, "ties and ordinary turns hide pulse")
	quit(failures)
