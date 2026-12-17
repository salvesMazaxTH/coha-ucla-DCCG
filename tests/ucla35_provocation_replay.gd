extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Combat := preload("res://scripts/ucla35/positional_combat.gd")
var failures := 0
var first_strikes := []
var sweep := []
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func run() -> void:
	var view := Stage.instantiate()
	root.add_child(view)
	await process_frame
	var wolf := Vector3i(1,0,3)
	var weyne := Vector3i(0,0,0)
	var a := CardDB.card("lobo_de_tapete")
	var b := CardDB.card("weyne")
	view.set_card_at(wolf.x,wolf.y,wolf.z,a,5,{"summoning_sick":false})
	view.set_card_at(weyne.x,weyne.y,weyne.z,b,2,{"summoning_sick":true})
	var result := Combat.resolve(view._combat_board,[20,20])
	ck(result.events.all(func(e): return not e.has("provocation") and e.strikes.all(func(hit): return hit.source != weyne and (not hit.target is Vector3i or hit.target != weyne))), "fresh Weyne cannot be provoked and does not strike")
	view.set_card_at(weyne.x,weyne.y,weyne.z,b,2,{"summoning_sick":false})
	result = Combat.resolve(view._combat_board,[20,20])
	var forced: Array = result.events.filter(func(e): return e.has("provocation"))
	ck(forced.size() == 2 and forced[0].strikes[0].source == weyne and forced[0].provocation == {"source":wolf,"target":weyne}, "Rapidez strikes first but the wolf is correctly marked as provoker")
	var wolf_view: Control = view._slots[wolf]
	var home := wolf_view.position
	var wolf_x: float = view._combat_position(wolf).x
	var weyne_x: float = view._combat_position(weyne).x
	view.combat_column_focus_changed.connect(func(location: int,column: int,started: bool):
		if started: sweep.append(Vector2i(location,column)))
	view.combat_lunge_started.connect(func(from: Vector3i,to: Variant):
		if to is Vector3i:
			first_strikes.append(from)
			ck(absf(view._combat_position(wolf).x - weyne_x) < 1.0, "provoker is aligned before strike or return blow")
			ck(view._combat_board.has(wolf), "provoker never changes logical slot"))
	ck(await view.end_turn(), "play real redirected duel")
	ck(first_strikes == [weyne,wolf], "both beats played in order")
	ck(wolf_view.position == home and is_equal_approx(view._combat_position(wolf).x,wolf_x) and wolf_view.z_index == 0, "surviving wolf returns visually to its slot")
	ck(sweep == [Vector2i(0,3)], "approach, duel and return run within one highlight")
	view.queue_free()
	await process_frame
	quit(failures)
