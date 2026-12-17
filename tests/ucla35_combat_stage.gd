extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1
func run() -> void:
	var table := Stage.instantiate()
	root.add_child(table)
	await process_frame
	var attacks: Array = []
	table.combat_lunge_started.connect(func(source, target): attacks.append([source,target]))
	var finished: Array = []
	table.combat_finished.connect(func(winner): finished.append(winner))
	table._load_combat_example()
	table.set_card_at(0, 2, 1, CardDB.card("hospitaleira_do_alvorecer"), 2, {"summoning_sick": true})
	table.set_card_at(1, 2, 1, CardDB.card("lucien"), 3, {"summoning_sick": false})
	ck(await table.end_turn(), "turn starts the real combat")
	var red = table._life[1]
	var blue = table._life[0]
	ck(blue.life == 18 and red.life == 16, "unopposed units hit both avatars and overflow applies")
	ck(attacks.has([Vector3i(0,0,0), Vector3i(1,0,0)]) and attacks.has([Vector3i(1,0,0), Vector3i(0,0,0)]), "actual card-to-card lunges from both fighters")
	ck(attacks.has([Vector3i(1,2,0), 0]) and attacks.has([Vector3i(0,2,3), 1]), "actual direct lunges strike the correct avatars")
	ck(attacks.all(func(pair): return pair[0].z != 1 or pair[0].y != 2), "no lunge from frozen opposite pair on entry")
	ck(table._slots[Vector3i(0,0,0)].card_power == 5 and not table._combat_board.has(Vector3i(1,0,0)), "only survivor remains and damage is cleared at end of combat")
	ck(not table._combat_board[Vector3i(0,2,1)].live.has("summoning_sick"), "arrival lock ends after combat")
	ck(finished == [-1], "one completion emitted")
	await create_timer(0.55).timeout
	root.remove_child(table)
	table.free()
	await process_frame
	quit(failures)
