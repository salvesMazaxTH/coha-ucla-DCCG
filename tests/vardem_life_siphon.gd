extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	root.size = Vector2i(1024, 768)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.summon_window = false
	var collector := Card.new(g._uid(), "vardem", 0)
	g._summon(0, collector, false, 0, {}, false, -1, false, true)
	g.flush_events()
	main._render_now()
	main.ai_timer.stop()

	var victim := Card.new(g._uid(), "serpente_marinha", 1)
	g._summon(1, victim, false, 0, {}, false, -1, false, true)
	g.flush_pending_to_stack()
	g.stack_system().resolve_stack()
	var events := g.flush_events()
	var out := events.filter(func(e: Dictionary) -> bool: return e.get("visual") == "vardem_siphon_out")
	var incoming := events.filter(func(e: Dictionary) -> bool: return e.get("visual") == "vardem_siphon_in")
	ck(out.size() == 1 and incoming.size() == 1 and out[0].uid == victim.uid and out[0].visual_source_uid == collector.uid and incoming[0].uid == collector.uid, "engine pairs the exposed target with Vardem")
	ck(victim.hp == 4 and collector.hp == 6 and victim.damage == 0 and collector.damage == 0, "same permanent stat transfer; no damage or healing event")
	var probe_script := GDScript.new()
	probe_script.source_code = """extends "res://scripts/ui/fx_shots.gd"
var launches := 0
func _init(host_node, library):
	super(host_node, library)
func effect_hit(_style: String, _from: Control, _to: Control, _t: float, _color: Color, _first_shot: bool) -> float:
	launches += 1
	return 0.0
"""
	if probe_script.reload() != OK:
		push_error("Could not load projectile probe")
		quit(1)
		return
	var probe = probe_script.new(main, main.fx_library)
	main.table_animator.fx_shots = probe
	main._play_events(events)
	main.ai_timer.stop()
	var ribbon = main.fx.get_node_or_null("VardemLifeSiphon")
	ck(ribbon != null and ribbon.victim == main.views[victim.uid] and ribbon.vardem == main.views[collector.uid], "ribbon starts on the victim and ends at Vardem")
	ck(probe.launches == 0, "Vardem does not launch a generic projectile")
	if ribbon != null:
		var time := 0.0
		var appeared := false
		while is_instance_valid(ribbon) and time < 4.0:
			await create_timer(0.10).timeout
			time += 0.10
			if is_instance_valid(ribbon) and ribbon.visible:
				appeared = true
		ck(appeared and not is_instance_valid(ribbon), "visible replay effect cleans itself up")
	main.queue_free()
	await process_frame
	quit(failures)
