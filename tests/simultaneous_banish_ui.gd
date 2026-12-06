extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func put(g: GameState, p: int, id: String, strength: int, tapped := false) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.atk = strength
	c.hp = strength
	c.sick = false
	c.exhausted = tapped
	g.players[p]["board"].append(c)
	return c

func fixture() -> GameState:
	var g := GameState.new("fogo", "agua", 99)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	for i in 2:
		g.players[i]["leader_id"] = "mali_magarc"
		g.players[i]["mana_sources"] = [true, true, true, true, true, true]
		g._sync_mana(i)
	g.flush_events()
	return g

func find_ghost(main, uid: int) -> CardView:
	for node in main.fx.get_children():
		if node is CardView and node.uid == uid:
			return node
	return null

func _run() -> void:
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(false, "fogo", "agua")
	main.viewer = 0
	main.pending_pass = false
	var g := fixture()
	var caster := put(g, 0, "fulgurvoltz", 7)
	var weak := put(g, 1, "rato_de_esgoto", 2)
	var exhausted := put(g, 1, "rei_gelado", 9, true)
	var safe := put(g, 1, "rato_do_ossuario", 8)
	main.g = g
	main._render_now()
	var old: Dictionary = main.fx_library.snapshot_views()
	var events: Array = g.activate(0, caster.uid)
	for i in 12:
		if g.stack.is_empty():
			break
		events.append_array(g.pass_priority(g.decider()))
	var exits := events.filter(func(e): return e["type"] == "banish")
	check(exits.size() == 2 and g.find_unit(safe.uid) == safe and g.find_unit(weak.uid) == null
		and g.find_unit(exhausted.uid) == null, "ativada real só bane os alvos corretos")
	if exits.size() != 2:
		quit(1)
		return
	var batch := int(exits[0].get("visual_group", 0))
	check(batch > 0 and int(exits[1].get("visual_group", 0)) == batch, "alvos do mesmo efeito compartilham um grupo de replay")
	var mirror := StateView.filter_events(events, 1)
	check(mirror.filter(func(e): return int(e.get("visual_group", 0)) == batch).size() == 2, "agrupamento chega ao cliente remoto")
	main._render_now()
	var duration: float = main.table_animator.animate(events, old)
	var a := find_ghost(main, weak.uid)
	var b := find_ghost(main, exhausted.uid)
	check(a != null and b != null and a.material is ShaderMaterial and b.material is ShaderMaterial, "os dois alvos recebem o shader de banimento")
	if a == null or b == null:
		quit(1)
		return
	var ma := a.material as ShaderMaterial
	var mb := b.material as ShaderMaterial
	if ma == null or mb == null:
		quit(1)
		return
	var both_moving := false
	var matched := true
	var frames := 0
	while frames < 440 and is_instance_valid(a) and is_instance_valid(b):
		await process_frame
		frames += 1
		var va := float(ma.get_shader_parameter("progress"))
		var vb := float(mb.get_shader_parameter("progress"))
		if va > 0.02 and va < 0.98 and vb > 0.02 and vb < 0.98:
			both_moving = true
		matched = matched and absf(va - vb) < 0.001
	check(both_moving and matched and not is_instance_valid(a) and not is_instance_valid(b),
		"banimentos avançam quadro a quadro juntos e ambos os fantasmas somem")
	check(duration > 0.0, "replay continua após o efeito")

	# Two different effect entries must not share a beat, even when both target a group.
	var source := g.find_unit(caster.uid)
	for i in 2:
		put(g, 1, "rato_de_esgoto", 2)
	var context := EffectContext.new(g, 0)
	context.self_uid = source.uid
	var group := {"action": "banish", "target": "all_enemy_units", "unit_state": "weaker_than_source"}
	g._run_effects(context, [group])
	var first := g.flush_events().filter(func(e): return e["type"] == "banish")
	for i in 2:
		put(g, 1, "rato_de_esgoto", 2)
	g._run_effects(context, [group])
	var second := g.flush_events().filter(func(e): return e["type"] == "banish")
	check(first.size() == 2 and second.size() == 2 and first[0].visual_group != second[0].visual_group,
		"outro efeito ganha grupo independente")
	quit(1 if failures else 0)
