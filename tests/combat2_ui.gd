extends SceneTree

var main
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func seat() -> void:
	main._waiting_event_batches.clear()
	main._animation_busy_until_ms = 0
	main._queued_inputs.clear()
	main.viewer = main.g.decider()
	main.pending_pass = false
	main.targeting = {}
	main._render_now()

func button_prefix(value: String) -> Button:
	for candidate in get_nodes_in_group("action_buttons"):
		if is_instance_valid(candidate) and not candidate.is_queued_for_deletion() and candidate.visible and candidate.text.begins_with(value):
			return candidate
	return null

func push(value: String) -> bool:
	var candidate := button_prefix(value)
	if candidate == null or candidate.disabled:
		return false
	candidate.pressed.emit()
	return true

func put(card_id: String, owner: int, attack: int, hp: int) -> Card:
	var unit := Card.new(main.g._uid(), card_id, owner, "board")
	unit.enter_board(false)
	unit.sick = false
	unit.atk = attack
	unit.hp = hp
	main.g.players[owner].board.append(unit)
	return unit

func pass_until(window: String) -> bool:
	for n in range(32):
		if main.g.window == window and main.g.stack.is_empty():
			seat()
			return true
		if main.g.phase not in ["main", "combat"] or main.g.pass_priority(main.g.decider()).is_empty():
			break
	return false

func visible_arrows() -> int:
	var count := 0
	for child in main.fx.get_children():
		if child is AttackArrow and child.visible:
			count += 1
	return count


func own_combat_pile() -> Button:
	for node in main.layer.get_children():
		if node.get_meta("token_shelf_owner", -1) == main.viewer and not node.is_queued_for_deletion():
			return node.find_child("OpenTokenPile", true, false) as Button
	return null


func _run() -> void:
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(false, "fogo", "agua")
	var g: GameState = main.g
	g.auto_pass = [false, false]
	g.mulligan(0, [])
	g.mulligan(1, [])
	while g.step != "main1":
		if g.pass_priority(g.decider()).is_empty():
			check(false, "reached main 1")
			quit(1)
			return
	var p := g.active
	var q := g.opponent(p)
	var a := put("guerreiro_igneo", p, 6, 8)
	var b := put("guerreiro_igneo", p, 2, 8)
	var c := put("rato_de_esgoto", q, 1, 2)
	var d := put("rato_de_esgoto", q, 1, 2)
	var ghost := put("espirito_choroso", q, 1, 1)
	var pigeon := put("pombo_de_praca", q, 1, 1)
	seat()
	var piles_before: Array = main._token_shelf_plans[q]["keys"].duplicate()
	check(piles_before.size() == 3 and main._token_shelf_plans[q]["hidden"] == 0, "three piles use separate spaces before combat")
	check(push("IR PARA O COMBATE"), "combat button starts priority stage")
	check(pass_until("pre_combat") and g.step == "begin_combat", "entered the real beginning-of-combat step")
	check(main._token_shelf_plans[q]["keys"] == piles_before and main._token_shelf_plans[q]["hidden"] == 0,
		"beginning of combat does not collapse piles that still fit")
	check(pass_until("attacks"), "both players can pass toward selection")
	check(main._token_shelf_plans[q]["keys"] == piles_before, "separate piles stay visible through attack selection")
	g.players[q]["board"].erase(ghost)
	g.players[q]["board"].erase(pigeon)
	seat()
	check(push("ESCOLHER TODOS"), "choose all attacks button")
	seat()
	check(g.combat_system().selected_attackers == [a.uid, b.uid], "both attacks selected without declaring")
	main._sync_combat_arrows()
	check(visible_arrows() == 2, "one visible arrow per selected attacker")
	var initial_arrow = main.combat_arrows[0]
	for redraw in range(4):
		seat()
		main._sync_combat_arrows()
	check(visible_arrows() == 2 and main.combat_arrows[0] == initial_arrow,
		"rebuilding the table reuses arrows instead of leaving ghosts")
	check(push("DECLARAR ATACANTES"), "explicit simultaneous declaration button")
	check(pass_until("blockers"), "attacker and defender pass into blockers")
	check(not main.views.has(c.uid), "unassigned token stays in its pile")
	check(a.exhausted and b.exhausted and is_equal_approx(main.views[a.uid].rotation, PI / 2.0) and is_equal_approx(main.views[b.uid].rotation, PI / 2.0), "regular attackers are already sideways when blockers are chosen")
	var pile := own_combat_pile()
	check(pile != null, "own pile offers the basic blocker gesture")
	if pile == null:
		quit(1)
		return
	pile.button_down.emit()
	check(main.targeting.get("uid", 0) == c.uid and main.aim_drag, "press pile aims its first eligible member")
	main._aim_release(main.visual_rect_of(main.views[a.uid]).get_center(), true)
	seat()
	check(main.views.has(c.uid) and g.combat_system().blocker_assignments.has(c.uid), "drag one token to attacker: assigned token becomes a real table actor")
	check(a.exhausted and b.exhausted and is_equal_approx(main.views[a.uid].rotation, PI / 2.0) and is_equal_approx(main.views[b.uid].rotation, PI / 2.0), "token blocker formation must not straighten exhausted attackers")
	check(is_zero_approx(main.views[c.uid].rotation), "blocking does not turn a ready token sideways")
	pile = own_combat_pile()
	if pile == null:
		check(false, "second distinct pile becomes available")
		quit(1)
		return
	pile.button_down.emit()
	check(main.targeting.get("uid", 0) == d.uid, "second token can be aimed directly")
	main._aim_release(main.visual_rect_of(main.views[a.uid]).get_center(), true)
	seat()
	check(main.views.has(d.uid) and g.combat_system().block_assignments[a.uid].size() == 2, "two token blockers have separate actors")
	check(push("CONFIRMAR BLOQUEIOS"), "defender confirms paid-free blocks")
	check(pass_until("block_order"), "attacker enters order choice")
	var first_order := g.combat_system().blocker_order_for(a.uid).duplicate()
	check(main._unit_click_acted(main.views[d.uid]), "click reorders blockers")
	check(g.combat_system().blocker_order_for(a.uid) != first_order, "new order reached engine")
	seat()
	check(push("CONFIRMAR ORDEM"), "attacker confirms order")
	check(pass_until("damage_assignment"), "attacker enters damage choice")
	check(button_prefix("RESTAURAR DIVISÃO") != null, "damage route displays reset")
	CardView.touched = true
	seat()
	var split: Dictionary = g.combat_system().damage_assignments[a.uid]
	var before: int = split[c.uid]
	check(push("TOQUE: +1 DANO"), "touch can select negative assignment without Shift")
	check(main._unit_click_acted(main.views[c.uid]), "touch adjustment acts on the selected blocker")
	check(int(g.combat_system().damage_assignments[a.uid][c.uid]) == before - 1, "touch subtracts one from that blocker")
	CardView.touched = false
	seat()
	check(push("CONFIRMAR DANO"), "attacker confirms damage")
	seat()
	check(g.combat_system().damage_dealt, "actual simultaneous damage follows")
	main._sync_combat_arrows()
	check(visible_arrows() == 0, "all arrows disappear after damage even after multiple redraws")
	main.table_overlays.open_stops_menu()
	check(is_instance_valid(main.concede_view), "configuration opens the priority stop menu")
	main.table_overlays.close_concede()
	_test_horde_overkill_grouping()
	await _test_dense_combat()
	quit(1 if failures else 0)


func _test_dense_combat() -> void:
	main.start_match(false, "fogo", "agua")
	var g: GameState = main.g
	g.auto_pass = [false, false]
	g.mulligan(0, [])
	g.mulligan(1, [])
	for i in 16:
		if g.step == "main1": break
		g.pass_priority(g.decider())
	for i in 7:
		put("guerreiro_igneo", 0, 2, 3)
	var units: Array[Card] = []
	for i in 28:
		units.append(put("esqueleto_guerreiro", 0, 1, 1))
	seat()
	if not push("IR PARA O COMBATE") or not pass_until("attacks"):
		check(false, "dense test entered the attacker window")
		return
	check(push("ESCOLHER TODOS"), "all 35 combatants can be selected")
	seat()
	var normal: Array = g.players[0]["board"].filter(func(c: Card): return not c.is_token())
	var actors: Array = normal + units
	var shown: Array = actors.filter(func(c: Card): return main.views.has(c.uid))
	var wrapped: bool = main._token_multiline[0]
	var horde: Control = main._token_horde_views[0]
	check(shown.size() == 9 and not wrapped and is_instance_valid(horde), "the live horde is nine individual cards plus one stack in a single row")
	check(main._token_horde_cards[0].size() == 26, "the horde represents exactly the unshown UIDs")
	var promoted: Card = units.back()
	main._open_horde_picker(0)
	check(main._token_picker_horde and main._horde_picker_groups(0).size() == 1, "horde picker lists the actual hidden group")
	main._select_token(promoted.uid, true)
	check(main.views.has(promoted.uid) and main._token_horde_cards[0].size() == 26, "inspecting an exact hidden token promotes it without increasing the visible count")
	var prior_views: Array = units.filter(func(c: Card): return main.views.has(c.uid))
	var fallen: Card = units.pop_back()
	g.players[0]["board"].erase(fallen)
	g.phase = "main"
	main._play_events([])
	check(units.all(func(c: Card): return not main.views.has(c.uid)), "surviving token cards collapse back into the stack outside combat")
	var returning := 0
	var traveler: CardView
	var fallen_dissolves := false
	for node in main.fx.get_children():
		if not (node is CardView):
			continue
		if node.uid == fallen.uid:
			fallen_dissolves = node.material is ShaderMaterial and node.material.shader.resource_path.ends_with("/dissolve.gdshader")
		elif units.any(func(c: Card): return c.uid == node.uid) and node.material == null:
			returning += 1
			traveler = node
	check(returning == prior_views.size() - 1, "visible survivors return intact; hidden horde members do not spawn replay actors")
	check(fallen_dissolves, "a token actually removed from the battlefield retains its dissolve")
	if traveler != null:
		var origin_distance: float = main.fx_library.center_of(traveler).distance_to(main._token_shelf_position(0) + Vector2(59.0, 77.0))
		await create_timer(0.23).timeout
		check(is_instance_valid(traveler) and main.fx_library.center_of(traveler).distance_to(main._token_shelf_position(0) + Vector2(59.0, 77.0)) < origin_distance, "the live token actually moves toward its pile")
		await create_timer(0.30).timeout
		check(not is_instance_valid(traveler), "the flight actor is cleaned up on arrival")


func _test_horde_overkill_grouping() -> void:
	var uid: int = GameState.LEADER_UID[0]
	var events := [{"type": "combat_damage"}, {"type": "combat_strike_wave"}]
	events.append({"type": "damage", "src": 10, "uid": uid, "amount": 4, "combat_hit": true})
	for source in range(100, 400):
		events.append({"type": "damage", "src": source, "uid": uid, "amount": 1, "combat_hit": true})
		if source == 201:
			events.append({"type": "damage", "src": 11, "uid": uid, "amount": 5, "combat_hit": true})
	var hidden := {}
	for source in range(100, 400):
		hidden[source] = 1
	var playback: Array = main.table_animator._group_horde_hits(events, hidden)
	var hits := playback.filter(func(e): return e["type"] == "damage")
	check(hits.size() == 3, "horde overkill is one hit without swallowing individual blows")
	if hits.size() == 3:
		check(hits[0]["amount"] == 4 and hits[1]["amount"] == 300 and hits[2]["amount"] == 5,
			"all 300 horde hits are counted, even after lethal")
	check(events[3]["amount"] == 1, "grouping does not mutate any engine event")
