extends SceneTree
const Tracker := preload("res://scripts/ucla35/battlefield_power_tracker.gd")
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var view := Tracker.new()
	view.size = Vector2(646,34)
	view.set_scorepoints([12,7],["J1","J2"])
	root.add_child(view)
	assert(view._scores == [12,7] and view._lead == 0)
	assert(view.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	view.set_scorepoints([12,15],["J1","J2"],true)
	assert(view._scores == [12,15] and view._lead == 1 and view._pulses[1] > 0.0)
	view.set_scorepoints([15,15],["J1","J2"])
	assert(view._lead == -1)
	await create_timer(0.42).timeout
	assert(is_zero_approx(view._pulses[0]) and is_zero_approx(view._pulses[1]))
	view.set_scorepoints([0],["J1"])
	assert(view._scores == [0,0] and view._labels == ["J1","J2"])
	print("PASS Power tracker updates score, tie, labels and bounded pulses.")
	quit(0)
