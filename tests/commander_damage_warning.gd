extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	var view := LeaderView.new().setup(CardDB.LEADERLESS_ID, 0)
	root.add_child(view)
	view.set_commander_damage(0, 0)
	_check(view.get_node_or_null("CommanderDamageBadge") == null, "non-Commander formats do not create a badge")
	view.set_commander_damage(12, 18)
	var badge = view.get_node_or_null("CommanderDamageBadge")
	_check(badge != null and badge.visible and not badge.warning and not badge.is_processing(), "12/18 is still")
	view.set_commander_damage(13, 18)
	_check(badge.visible and badge.warning and badge.is_processing(), "13/18 enables the warning")
	var parent_home := view.position
	var badge_home: Vector2 = badge.position
	badge._process(0.26)
	_check(view.position == parent_home and badge.position != badge_home and badge.scale.x > 1.15 and badge._beat > 0.8, "strong pulse and shake move only the badge")
	_check(badge.tooltip_text.contains("13/18"), "warning retains the current damage tooltip")
	view.set_commander_damage(18, 18, true)
	_check(badge.warning and badge.points == 18 and badge._flash_left > 0.0, "18/18 retains warning and hit flash")
	view.set_commander_damage(12, 18)
	badge._process(0.5)
	_check(not badge.warning and badge.scale == Vector2.ONE and badge.position == badge_home and not badge.is_processing(), "subthreshold replay resets position and stops animation")
	view.set_commander_damage(0, 0)
	_check(not badge.visible and not badge.is_processing(), "changing format hides and stops the warning")
	view.queue_free()
	await process_frame
	quit(failures)
