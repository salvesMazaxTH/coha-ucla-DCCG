extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(false, "fogo", "agua")
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	var p := g.active
	g.step = "main1"
	g.priority = p
	g.refill_mana_orbs(p, 10)
	main.viewer = p
	main.pending_pass = false
	var ysolde := Card.new(g._uid(), "ysolde_estocada", p, "hand")
	g.players[p].hand.append(ysolde)
	main._render_now()
	var view: CardView = main.views[ysolde.uid]
	main.table_overlays.show_overlay(view)
	var prepare_btn: Button
	for n in main.overlay.find_children("*", "Button", true, false):
		if n.text == "Preparar (2)":
			prepare_btn = n
	check(prepare_btn != null, "inspection offers Preparar (2)")
	if prepare_btn == null:
		quit(1)
		return
	prepare_btn.pressed.emit()
	check(g.prepared_cards(p).has(ysolde) and not g.players[p].hand.has(ysolde),
		"pressing the inspection action moves it out of hand")
	var feedback: Control = main.fx.get_node_or_null("PrepareFeedback")
	check(is_instance_valid(feedback), "preparing a card announces it at the table")
	if is_instance_valid(feedback):
		feedback.free()
	main.viewer = g.opponent(p)
	main._render_now()
	var event := {"type": "prepare", "player": p, "uid": ysolde.uid, "card_id": ysolde.card_id, "cost": 2}
	main.table_animator.animate(StateView.filter_events([event], main.viewer), {})
	var saw_public_label := false
	for label in main.fx.find_children("*", "Label", true, false):
		if label.text == "Ysolde Estocada":
			saw_public_label = true
			break
	check(saw_public_label, "opponent replay names the prepared card")
	main.viewer = p
	main._animation_busy_until_ms = 0
	main._render_now()
	view = main.views[ysolde.uid]
	check(view.inst.has("prepared_turn") and not view.draggable, "same-turn prepared card is tagged and cannot drag")
	var other_hand: Card = g.players[p].hand.back()
	var last_hand: CardView = main.views[other_hand.uid]
	check(view.position.x > last_hand.position.x and absf(view.rotation) < 0.001, "prepared card sits flat apart from hand")
	g.turn += 2
	g.step = "main1"
	g.priority = p
	main._render_now()
	view = main.views[ysolde.uid]
	check(view.cost_override == 0 and view.draggable, "later own main shows cost zero and drag affordance")
	main._play_from_hand(view)
	check(not g.prepared_cards(p).has(ysolde), "prepared card uses the normal play interaction")
	for i in range(8):
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	main._animation_busy_until_ms = 0
	main._render_now()
	var sahyra := Card.new(g._uid(), "sahyra_garra_escarlate", p, "board")
	sahyra.enter_board(false)
	g.players[p].board.append(sahyra)
	main._render_now()
	view = CardView.new().setup(sahyra.card_id, sahyra.to_dict()) # independent of table redraws while testing the tween
	root.add_child(view)
	var fx_nodes: int = main.fx.get_child_count()
	main.fx_library.fx_scale = 1.0
	main.fx_library.keyword_pulse_fx(view, 0.0)
	var saw_gold := false
	for frame in 30:
		await process_frame
		if view.proc_color == CardView.KEYWORD_COL and view.proc > 0.05 and view.proc_wave == 0.0:
			saw_gold = true
			break
	check(saw_gold,
		"Maestria colors only the existing proc rim, with no trigger wave [%.2f/%s]" % [view.proc, str(view.proc_color)])
	check(main.fx.get_child_count() <= fx_nodes, "Maestria keyword pulse creates no effect nodes")
	await create_timer(0.42).timeout
	check(view.proc_color == CardView.TRIGGER_COL and is_zero_approx(view.proc), "Maestria restores the regular trigger tint")
	main.fx_library.fx_scale = 0.10
	main.fx_library.keyword_pulse_fx(view, 0.0)
	await create_timer(0.13).timeout
	check(is_zero_approx(view.proc), "dense effect chains skip the keyword pulse")
	quit(1 if failures else 0)
