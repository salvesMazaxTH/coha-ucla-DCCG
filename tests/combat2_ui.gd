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


func pile_front(pile: Button) -> CardView:
	if pile == null:
		return null
	for child in pile.get_parent().get_children():
		if child is CardView:
			return child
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
	var ready_token := put("rato_de_esgoto", p, 1, 2)
	var sick_token := put("rato_de_esgoto", p, 1, 2)
	sick_token.sick = true
	seat()
	var attack_front := pile_front(own_combat_pile())
	check(attack_front != null and attack_front.highlight == main.OK, "mixed pile uses the standard glow if any token can attack")
	ready_token.sick = true
	seat()
	attack_front = pile_front(own_combat_pile())
	check(attack_front != null and attack_front.highlight == Color.TRANSPARENT, "a pile of summoning-sick tokens does not glow for attack")
	g.players[p]["board"].erase(ready_token)
	g.players[p]["board"].erase(sick_token)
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
	var block_front := pile_front(pile)
	check(block_front != null and block_front.highlight == main.OK, "pile with a legal blocker uses the standard glow")
	if pile == null:
		quit(1)
		return
	pile.button_down.emit()
	check(main.targeting.get("uid", 0) == c.uid and main.aim_drag, "press pile aims its first eligible member")
	block_front = pile_front(own_combat_pile())
	check(block_front != null and block_front.highlight == Color.TRANSPARENT, "availability glow yields while selecting a block target")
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
	check(g.window == "blockers_response" and g.combat_system().blocker_order_for(a.uid) == [c.uid, d.uid], "block input order goes straight to blocker response")
	seat()
	check(button_prefix("CONFIRMAR ORDEM") == null, "no separate order control")
	check(pass_until("damage_assignment"), "attacker enters damage choice")
	check(button_prefix("REPOR DANO AUTOMÁTICO") == null, "automatic split does not display reset before editing")
	CardView.touched = true
	seat()
	var split: Dictionary = g.combat_system().damage_assignments[a.uid]
	var before: int = split[c.uid]
	check(push("TOQUE: +1 DANO"), "touch can select negative assignment without Shift")
	check(main._unit_click_acted(main.views[c.uid]), "touch adjustment acts on the selected blocker")
	check(int(g.combat_system().damage_assignments[a.uid][c.uid]) == before - 1, "touch subtracts one from that blocker")
	CardView.touched = false
	seat()
	check(push("REPOR DANO AUTOMÁTICO"), "undo an illegal split before confirmation")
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
	_test_sanctuary_provision_preview()
	_test_censo_touch_sacrifice()
	await process_frame
	await _test_match_modal_during_opponent_play()
	await process_frame
	quit(1 if failures else 0)


func _test_match_modal_during_opponent_play() -> void:
	for confirm in [false, true]:
		main.start_match(true, "agua", "fogo")
		main.ai_timer.stop()
		var g: GameState = main.g
		for p in 2:
			g.mulligan(p, [])
		var enemy := g.opponent(main.viewer)
		g.active = enemy
		g.phase = "main"
		g.step = "main1"
		g.priority = enemy
		g.window = ""
		g.players[enemy]["mana_sources"] = [true, true, true]
		g._sync_mana(enemy)
		main._render_now()
		if confirm:
			main.table_overlays.ask_concede()
		else:
			main.table_overlays.open_pause_menu()
		await process_frame
		var modal: Control = main.concede_view
		var canvas := modal.get_parent() as CanvasLayer
		var focused := root.gui_get_focus_owner()
		check(canvas != null and canvas.layer > 0 and modal.is_ancestor_of(focused),
			"match modal opens above table effects and focuses a safe button")
		var spell := Card.new(g._uid(), "bola_de_fogo", enemy, "hand")
		g.players[enemy]["hand"].append(spell)
		var events := g.play_card(enemy, spell.uid, GameState.LEADER_UID[main.viewer])
		check(not events.is_empty(), "opponent play starts a real spell animation with modal open")
		if not events.is_empty():
			main._play_events(events)
		await process_frame
		check(main.concede_view == modal and modal.is_visible_in_tree() and root.gui_get_focus_owner() == focused,
			"opponent animation leaves the current modal visible and focused")
		var hp: int = g.players[main.viewer]["leader_hp"]
		if confirm:
			for pressed: bool in [true, false]:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = pressed
				click.position = focused.get_global_transform_with_canvas() * (focused.size / 2.0)
				click.global_position = click.position
				root.push_input(click, true)
		else:
			var escape := InputEventKey.new()
			escape.keycode = KEY_ESCAPE
			escape.pressed = true
			root.push_input(escape)
		check(main.concede_view == null and g.phase != "over" and g.players[main.viewer]["leader_hp"] == hp,
			"the modal can be dismissed during the animation without conceding or acting on the table")
		main.ai_timer.stop()
		main.reset_animation_state()
		await process_frame


func _test_sanctuary_provision_preview() -> void:
	var deck := "grand_commander:prebuilt:oficina_das_engrenagens"
	main.start_match(false, deck, deck)
	var g: GameState = main.g
	g.mulligan(g.decider(), [])
	if g.phase == "mulligan":
		g.mulligan(g.decider(), [])
	g.phase = "main"
	g.step = "main1"
	g.priority = g.active
	var p := g.active
	var q := g.opponent(p)
	g.players[p]["mana_sources"] = [true, true, true, true, true]
	g._sync_mana(p)
	seat()
	var card := Card.new(g._uid(), "provisao_neutra", p, "hand")
	g.players[p]["hand"].append(card)
	var printed := int(CardDB.card("maura_chave_de_raio")["cost"])
	check(g.incarnation_cost(p) == printed, "without Provision Maura costs the printed amount")
	g.play_card(p, card.uid, GameState.PROVISION_DOMAIN)
	seat()
	for observer: int in [p, q]:
		main.viewer = observer
		main._render_now()
		var sanctuary: CardView = main.views["cmd%d" % p]
		var other: CardView = main.views["cmd%d" % q]
		check(sanctuary.cost_override == printed - 1 and sanctuary.cost_number_color(sanctuary.cost_override, printed) == Color("#a8ffa0")
			and other.cost_override == printed and sanctuary.inst.get("sanctuary_provision_state") == "pending"
			and g.incarnation_cost(p) == printed,
			"seat %d sees Maura in green with no premature discount" % observer)
	g._start_turn(q, false)
	seat()
	check(main.views["cmd%d" % p].cost_override == printed - 1 and g.incarnation_cost(p) == printed,
		"preview stays visible through the opponent turn without discounting payment")
	g._start_turn(p, false)
	g.step = "main1"
	g.players[p]["mana_sources"] = [true, true, true, true]
	g._sync_mana(p)
	seat()
	var active_view: CardView = main.views["cmd%d" % p]
	check(active_view.cost_override == 4 and active_view.inst.get("sanctuary_provision_state") == "active"
		and g.can_cast_incarnation(p), "on the next turn Maura costs four and is playable with four orbs")
	var events := g.cast_incarnation(p)
	check(events.any(func(e): return e.get("type") == "play" and e.get("incarnation", false) and e.get("cost") == 4)
		and g.budget(p, false) == 0, "the real summon charges four")
	g._start_turn(q, false)
	g.players[p]["incarnation"]["in_zone"] = true
	seat()
	var expired: CardView = main.views["cmd%d" % p]
	check(expired.cost_override == printed + 1 and not expired.inst.has("sanctuary_provision_state"),
		"after the discount turn the badge shows the normal taxed cost")


func _test_censo_touch_sacrifice() -> void:
	var deck := "grand_commander:prebuilt:rito_das_ossadas"
	main.start_match(false, deck, deck)
	var g: GameState = main.g
	g.mulligan(g.decider(), [])
	if g.phase == "mulligan":
		g.mulligan(g.decider(), [])
	g.phase = "main"
	g.step = "main1"
	g.priority = g.active
	var p := g.active
	var q := g.opponent(p)
	g.auto_pass = [false, false]
	g.players[p]["mana_sources"] = [true, true, true]
	g._sync_mana(p)
	var card := Card.new(g._uid(), "censo_de_baixas", p, "hand")
	g.players[p]["hand"].append(card)
	var ally := put("brontharax", p, 1, 3)
	var spare := put("brontharax", p, 1, 3)
	var enemy := put("brontharax", q, 1, 3)
	put("brontharax", q, 1, 3)
	seat()
	var view: CardView = main.views[card.uid]
	var empty: Vector2 = main.layer.get_global_transform() * (TableView.MY_LANE.position + Vector2(75, 70))
	view.input_position = empty
	main._hand_drag_start(view)
	check(main.aim_drag and main.targeting.get("cost_only", false)
		and main._is_target(ally.uid) and not main._is_target(enemy.uid),
		"Censo touch drag arms the arrow and accepts only allied sacrifice payers")
	main._aim_release(empty, true)
	check(not main.aim_drag and main.targeting.get("cost_only", false) and g.find_unit(ally.uid) != null
		and g.players[p]["hand"].has(card), "dropping on empty field waits for the player to tap an ally")
	var ally_view: Control = main.views[ally.uid]
	main._unit_click_acted(ally_view as CardView)
	check(not g.players[p]["hand"].has(card) and g.find_unit(ally.uid) == null
		and g.find_unit(spare.uid) != null and g.find_unit(enemy.uid) != null,
		"tapping the chosen ally pays only that sacrifice and plays Censo")
	for i in range(20):
		if g.phase == "search" or g.stack.is_empty():
			break
		g.pass_priority(g.decider())
	check(g.pending_search.get("sacrifice_pick", false) and g.decider() == q,
		"Censo still leaves the opposing sacrifice to the opponent")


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
