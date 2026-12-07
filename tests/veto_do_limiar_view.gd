extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "agua", "fogo")
	main.ai_timer.stop()
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.flush_events()
	main._render_now()
	var initial: Control = main.entry_interdiction_badges.get(0)
	var initial_ok := initial != null and not initial.visible
	g.arm_entry_interdiction(0, 7)
	main._play_events(g.flush_events())
	await create_timer(0.3).timeout
	var armed: Control = main.entry_interdiction_badges.get(0)
	var armed_ok: bool = armed != null and armed.visible and armed.get_child(0).text == "VETO ARMADO · 1"
	var target := Card.new(g._uid(), "eryon", 1)
	g._summon(1, target, false, 0)
	main._play_events(g.flush_events())
	await create_timer(0.3).timeout
	var spent: Control = main.entry_interdiction_badges.get(0)
	var spent_ok := spent != null and not spent.visible
	print("Veto HUD: hidden=", initial_ok, ", armed=", armed_ok, ", spent=", spent_ok)
	main.queue_free()
	await process_frame
	quit(0 if initial_ok and armed_ok and spent_ok else 1)
