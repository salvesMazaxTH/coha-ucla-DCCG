extends SceneTree
const Priority := preload("res://scripts/ucla35/combat_priority.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1
func run() -> void:
	for first in 2:
		var p := Priority.new()
		p.reset(first)
		var other := 1 - first
		ck(not p.can_cast(other, "Instantâneo") and p.can_cast(first, "Lento"), "outside window only active acts on empty stack")
		ck(p.request_combat() and p.offered_seat() == other, "one empty response window in front of combat")
		ck(p.can_cast(other, "Rápido") and p.can_cast(other, "Instantâneo") and not p.can_cast(other, "Lento"), "precombat supports only Rápido and Instantâneo")
		ck(p.play(other, "Rápido", {"id": "a"}), "quick can start stack")
		ck(not p.can_cast(first, "Rápido") and p.can_cast(first, "Instantâneo"), "occupied stack permits only instant")
		ck(p.play(first, "Instantâneo", {"id": "b"}) and p.can_cast(other, "Instantâneo"), "other seat can respond in normal order")
		ck(p.pass_priority(other).kind == "pass" and p.pass_priority(first).item.id == "b", "last in first out")
		ck(p.pass_priority(first).kind == "pass" and p.pass_priority(other).item.id == "a", "first action resolves second")
		ck(p.offered_seat() == -1 and p.begin_combat_if_ready(), "combat resumes without second empty prompt")
		ck(p.offered_seat() == -1 and not p.can_cast(other, "Instantâneo"), "no empty window during combat")
		p.queue_trigger({"id": "trigger"})
		ck(p.offered_seat() == first and not p.can_cast(first, "Instantâneo") and not p.can_cast(first, "Rápido"), "automatic triggers offer no cast priority")
		p.pass_priority(first)
		ck(p.pass_priority(other).item.id == "trigger" and p.offered_seat() == -1, "continue combat without another empty pass")
		p.finish_combat(other)
		ck(p.active == other and p.can_cast(other, "Lento") and not p.can_cast(first, "Instantâneo"), "ordinary play resumes next turn")
	var view := preload("res://scenes/ucla35_board.tscn").instantiate()
	root.add_child(view)
	await process_frame
	var offered := []
	view.response_offered.connect(func(side, occupied): offered.append([side, occupied]))
	view._load_combat_example()
	ck(view.request_combat() and offered.is_empty(), "no prompt if there is no legal play")
	await view.combat_finished
	view._load_combat_example()
	view.set_response_provider(func(side): return ["Rápido"] if side == 1 else [])
	ck(view.request_combat() and offered == [[1, false]], "screen shows one pass when a legal quick exists")
	var passed: bool = view.pass_response(1)
	ck(passed and offered.size() == 1, "one click starts the combat")
	if passed:
		await view.combat_finished
	view.queue_free()
	await process_frame
	quit(failures)
