extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func _run() -> void:
	GraphicsQuality.use_phone_settings()
	root.size = Vector2i(1366, 615)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(false, "fogo", "agua")
	main.ai_timer.stop()
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "combat"
	g.window = "blockers"
	var combat := g.combat_system()
	for i in range(8):
		var c := Card.new(g._uid(), "lobo_de_tapete", 1, "board")
		c.enter_board(false)
		c.exhausted = true
		g.players[1]["board"].append(c)
		combat.declared_attackers.append(c.uid)
	main.viewer = 0
	main.pending_pass = false
	g.active = 1
	main._render_now()
	await process_frame
	_check_row(main, combat.declared_attackers, "opponent")
	main.viewer = 1
	main.pending_pass = false
	main._render_now()
	await process_frame
	_check_row(main, combat.declared_attackers, "ally")
	main.queue_free()
	quit(1 if failures else 0)

func _check_row(main, attackers: Array, side: String) -> void:
	var found := 0
	for uid in attackers:
		var v := main.views.get(uid) as CardView
		if v == null:
			continue
		var atk := v.get_node_or_null("AttackOrderBadge") as PanelContainer
		var stat := v.get_node_or_null("BattlefieldStatsBadge") as Node2D
		if atk == null or stat == null or not stat.visible:
			continue
		found += 1
		var tf := v.get_global_transform_with_canvas()
		var card := tf * Rect2(Vector2.ZERO, v.size)
		var badge_rect := atk.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, atk.size)
		check(badge_rect.end.y <= card.position.y - 2 and badge_rect.end.y < stat.get_global_transform_with_canvas().origin.y,
			"%s: order stays above card and away from stats" % side)
		check(absf(atk.get_global_transform_with_canvas().get_rotation()) < 0.015 and atk.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"%s: order stays horizontal and does not intercept touches" % side)
	check(found == 8, "%s: all eight attackers have visible order and stats" % side)
