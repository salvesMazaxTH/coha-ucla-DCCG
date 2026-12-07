extends SceneTree

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	await process_frame
	var nodes: Dictionary = main.table_keeper._nodes
	var ok := true
	for p in 2:
		var hud: Control = nodes.get("mana_orbs%d" % p)
		if not is_instance_valid(hud):
			printerr("Missing orbs for player ", p)
			ok = false
			continue
		var battery := hud.get_child(2)
		if not battery.tooltip_text.begins_with("Bateria:"):
			printerr("Missing Bateria for player ", p)
			ok = false
	if not main.table_panels.find_children("*", "ReservoirPanel", true, false).is_empty():
		printerr("Legacy resource panel mounted")
		ok = false
	if main.has_method("_render_reservoir") or main.table_overlays.has_method("maybe_show_reservoir_choice"):
		printerr("Legacy resource UI still reachable")
		ok = false
	if load("res://scripts/ui/card_view.gd").COST_COL != UITheme.MOMENTUM or load("res://scripts/ui/decklist_row.gd").COST_COLOR != UITheme.MOMENTUM:
		printerr("Cost orb or deck list is not Momentum yellow")
		ok = false
	print("UCLA 1: live HUD shows two orb displays, batteries, yellow cost and no reservoir UI " + ("OK" if ok else "FAILED"))
	main.queue_free()
	await process_frame
	quit(0 if ok else 1)

