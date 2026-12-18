extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const MARTA := "dona_marta_a_morte"
const REAR := Vector3i(1, Rules.RESERVE, 0)
var failures := 0

func _initialize() -> void:
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_MINIMIZED
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func run() -> void:
	for interrupt_flight in [false, true]:
		var v := Stage.instantiate()
		root.add_child(v)
		var d: Dictionary = Decks.data.farol
		var b: Dictionary = Decks.data.brasa
		v.start_match(d.cards,d.domains,b.cards,b.domains,1,22)
		v._opening._players[0].hand = []
		v._opening._players[1].hand = [MARTA]
		v.enable_local_play()
		v._filled = [2,7]
		v._max_orbs = [7,7]
		v._field_rotation.active_effects[0] = "first_damage_reduce"
		v._field_rotation.active_effects[1] = "one_way_bridge"
		v.set_card_at(0,0,0,CardDB.card("sineiro_sem_pressa"),2)
		v.set_card_at(0,0,1,CardDB.card("batedor_das_cinzas"),2)
		v.set_card_at(0,1,0,CardDB.card("basilio_regente_das_bandeiras"),2)
		for frame in 180:
			if v._combat_board.has(REAR):
				break
			await create_timer(0.01).timeout
		check(v._combat_board.has(REAR) and v._combat_board[REAR].definition.get("_ucla35_id","") == MARTA, "AI actually plays Marta")
		check(not v._combat_board.has(Vector3i(0,0,0)) and not v._combat_board.has(Vector3i(0,0,1)) and v._combat_board.has(Vector3i(0,1,0)), "Marta sweeps only cheap creatures in fields")
		if interrupt_flight:
			var ghost: Node = v._canvas.get_node_or_null("HandPlayFlight")
			check(is_instance_valid(ghost) and v._animating_entry == 1, "fixture interrupts an active flight before its landing callback")
			if is_instance_valid(ghost):
				ghost.queue_free()
		for frame in 300:
			if v._opening.snapshot().active == 0:
				break
			await create_timer(0.01).timeout
		check(v._opening.snapshot().active == 0 and v._animating_entry == 0 and v._priority.stack.is_empty() and not v._combat_button.disabled, "turn returns to the player even with interrupted animation: %s" % interrupt_flight)
		v.queue_free()
		await process_frame
	quit(failures)
