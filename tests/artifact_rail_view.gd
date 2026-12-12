extends SceneTree

const Rail = preload("res://scripts/ui/artifact_rail.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	root.size = Vector2i(1600, 1034)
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
	for side in 2:
		var fighter := Card.new(g._uid(), "coveiro_bis", side, "board")
		fighter.enter_board(false)
		g.players[side]["board"].append(fighter)
		var items := ["cristal_do_poder", "engrenagem_solta", "baluarte_santo", "cristal_do_poder", "engrenagem_solta", "baluarte_santo", "cristal_do_poder"]
		for id in (items if side == 0 else items.slice(0, 2)):
			g.players[side]["relics"].append(Card.new(g._uid(), id, side, "relics"))
	g.flush_events()
	main._render_now()
	var my_rect: Rect2 = main.artifact_rail_rect(0)
	var their_rect: Rect2 = main.artifact_rail_rect(1)
	_check(not my_rect.intersects(TableView.MY_LANE) and not their_rect.intersects(TableView.ENEMY_LANE), "artifact trays outside creature lanes")
	var list: Array = g.players[0]["relics"]
	var fighter_view: Control = main.views[g.players[0]["board"][0].uid]
	var creature_position := fighter_view.position
	var groups: Array = main._artifact_groups(0)
	_check(groups.size() == 3 and groups[0].size() == 3 and groups[1].size() == 2 and groups[2].size() == 2,
		"identical artifacts share a stack even when played out of order")
	var left: CardView = main.views.get(list.back().uid)
	var center: CardView = main.views.get(list[4].uid)
	_check(left != null and center != null and left.get_meta("artifact_stack_size", 0) == 3,
		"stack renders the front copy and shows the full count")
	if left != null and center != null:
		_check(left.size.x > CardView.BASE.x * 0.60 and left.position.x < center.position.x
			and left.position.x + left.size.x > center.position.x, "larger distinct cards overlap horizontally")
		_check(left.get_children().filter(func(n): return n is CardView and n.static_stack_edge).size() == 2,
			"two still copies peek behind a stack of three")
	_check(main._artifact_rails[0].get_child_count() == 0, "no frame children, header or navigation when piles fit")
	list[0].durability_used = 0
	var axe := Card.new(g._uid(), "machado_duas_alvoradas", 0, "relics")
	list.append(axe)
	list.append(Card.new(g._uid(), "manto_da_ladainha", 0, "relics"))
	main._render_now()
	_check(main._artifact_groups(0).size() == 5 and main._artifact_rails[0].get_child_count() == 0,
		"five distinct piles fit on the 1600-wide table without an overflow button")
	_check(main.views.has(axe.uid) and main.views.has(list[4].uid), "five-pile compression keeps both ends visible")
	await _capture(0)
	var deck_ids: Dictionary = CardDB.data()["cards"]
	var present := {}
	for c: Card in list:
		present[c.card_id] = true
	for id: String in deck_ids:
		if CardDB.is_relic(CardDB.card(id)) and not present.has(id):
			list.append(Card.new(g._uid(), id, 0, "relics"))
			present[id] = true
		if present.size() == 32:
			break
	g.players[0]["mana_sources"] = [false, false, false, false]
	g.players[0]["temporary_mana"] = 0
	g.players[0]["battery"] = 2
	g._sync_mana(0)
	await process_frame
	main._render_now()
	var open_grid: Button = main._artifact_rails[0].get_child(0)
	var hidden := present.size() - Rail.capacity(my_rect.size.x, true)
	_check(open_grid.text == "+%d" % hidden and main._artifact_rails[0].get_child_count() == 1, "exact hidden count replaces both arrows")
	_check(not main.views.has(axe.uid), "older equipment is accessible through overflow")
	open_grid.pressed.emit()
	await process_frame
	var grid = main.artifact_grid
	_check(is_instance_valid(grid) and grid._entries.size() == present.size(), "one scrollable grid opens all distinct piles")
	var first_mounted := grid._mounted.size() as int
	grid._scroll.scroll_vertical = 99999
	await process_frame
	_check(grid._scroll.scroll_vertical > 0 and grid._mounted.has(present.size() - 1)
		and first_mounted <= present.size(), "scrolling reaches the last row while distant cards are unmounted")
	grid._scroll.scroll_vertical = 0
	await process_frame
	await _capture(1)
	var axe_view := _find_grid_card(grid, axe.uid)
	_check(axe_view != null and axe_view.highlight == main.OK, "Battery-only Equipar uses the same playable glow in the grid")
	if axe_view != null:
		axe_view.left_clicked.emit(axe_view)
		var equip_button := _button(main.overlay, "Equipar 2")
		_check(equip_button != null, "an equipment hidden behind +N can be inspected and equipped")
		if equip_button != null:
			equip_button.pressed.emit()
			var ally: Card = g.players[0]["board"][0]
			var enemy: Card = g.players[1]["board"][0]
			_check(main.artifact_grid == null and main.targeting.get("kind") == "field_equip" and main._is_target(ally.uid)
				and not main._is_target(enemy.uid), "Equipar dismisses the grid and aims at valid allies")
	main.targeting.clear()
	g.players[0]["mana_sources"] = [true, true, true, true]
	g._sync_mana(0)
	main._open_artifact_grid(0)
	var crystal: Card = list[6]
	var crystal_view := _find_grid_card(main.artifact_grid, crystal.uid)
	if crystal_view != null:
		crystal_view.left_clicked.emit(crystal_view)
		var activate_button := _button(main.overlay, "Ativar (1)")
		_check(activate_button != null, "hidden artifact detail exposes its Ativar button")
		if activate_button != null:
			activate_button.pressed.emit()
			_check(main.artifact_grid == null and main.targeting.get("kind") == "unit_ability", "Ativar also returns to the battlefield to choose")
	else:
		_check(false, "crystal pile is available in grid")
	main.targeting.clear()
	# Play a real removal using the same target route with the opponent's artifact gallery.
	for c: Card in list:
		g._place_relic(1, Card.new(g._uid(), c.card_id, 1))
	g.priority = 0
	var removal := Card.new(g._uid(), "iconoclastia", 0, "hand")
	g.players[0]["hand"].append(removal)
	main.targeting = {"kind": "hand", "uid": removal.uid, "card_id": removal.card_id, "spec": "enemy_artifact"}
	main._open_artifact_grid(1)
	var enemy_grid = main.artifact_grid
	var marked: CardView
	for entry: CardView in enemy_grid._mounted.values():
		if main._is_target(entry.uid):
			marked = entry
			break
	_check(marked != null and marked.highlight == main.TARGET, "legal targets are highlighted inside the opponent's grid")
	if marked != null:
		marked.left_clicked.emit(marked)
		_check(main.artifact_grid == null and removal.zone != "hand", "selecting a hidden artifact actually plays the aimed spell")
	_check(fighter_view.position == creature_position, "artifact overflow leaves the creature row in place")

	var test_unit: Card = g.players[0]["board"][0]
	var worn := Card.new(g._uid(), "nucleo_de_geodo", 0, "equipped")
	test_unit.equipped_cards.append(worn)
	main.table_overlays.show_equipment_collection(test_unit, 0)
	await process_frame
	await process_frame
	var inspect: Button = main.overlay.find_child("InspectEquipment", true, false)
	_check(inspect != null and inspect.size.x >= 100 and main.overlay.z_index == 45, "worn-card button covers the equipment and the panel is above board badges")
	if inspect != null:
		var point := inspect.get_global_transform_with_canvas() * (inspect.size / 2.0)
		for is_pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.button_mask = MOUSE_BUTTON_MASK_LEFT if is_pressed else 0
			click.pressed = is_pressed
			click.position = point
			click.global_position = point
			root.push_input(click, true)
		await process_frame
		var found_rules := false
		for label: RichTextLabel in main.overlay.find_children("*", "RichTextLabel", true, false):
			if "Armadura 1" in label.text and "+1 de Vida" in label.text:
				found_rules = true
		_check(found_rules, "a real mouse click opens the full Núcleo de Geodo rules overlay")
		var back := _button(main.overlay, "Voltar aos equipamentos")
		_check(back != null, "equipment detail offers a way back to the collection")
		if back != null:
			back.pressed.emit()
			_check(main.overlay.find_child("InspectEquipment", true, false) != null, "back reopens the same creature's equipment collection")
	main.table_overlays.close_overlay()
	test_unit.equipped_cards.erase(worn)

	main.queue_free()
	await process_frame
	await _desmontador_input(false)
	await _desmontador_input(true)
	await _desmontador_input(false, 1)
	await _desmontador_input(false, 2)
	await _inventariante_input()
	await _check_desktop_enemy_sanctuary_gap()
	await _check_phone_enemy_rail()
	quit(failures)


func _check_desktop_enemy_sanctuary_gap() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.mulligan(0, [])
	game.mulligan(1, [])
	var enemy := game.opponent(main.viewer)
	var artifact := Card.new(game._uid(), "cristal_do_poder", enemy, "relics")
	var charm := Card.new(game._uid(), "cheia_da_primavera", enemy, "enchantments")
	game.players[enemy]["relics"].append(artifact)
	game.players[enemy]["enchantments"].append(charm)
	for w: Vector2i in [Vector2i(1600, 1034), Vector2i(1920, 1080)]:
		root.size = w
		await process_frame
		main._render_now()
		var sanctuary_top: float = main.table.sockets[0].position.y
		var artifact_bounds: Rect2 = main.visual_rect_of(main.views[artifact.uid])
		var charm_bounds: Rect2 = main.visual_rect_of(main.views[charm.uid])
		for bounds: Rect2 in [artifact_bounds, charm_bounds]:
			_check(bounds.position.y >= main._screen_top() and sanctuary_top - bounds.end.y >= 15.0,
				"desktop %s: enemy permanent stays visible with room above the sanctuary" % w)
		var own_rail: Rect2 = main.artifact_rail_rect(main.viewer)
		_check(is_equal_approx(own_rail.position.y, main.SANCTUARY_Y_ME + 309.0),
			"desktop %s: own shelf stays where it was" % w)
	main.queue_free()
	await process_frame


func _check_phone_enemy_rail() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	var phone_script := GDScript.new()
	phone_script.source_code = 'extends "res://scripts/ui/main.gd"\nfunc _is_phone() -> bool:\n\treturn true\n'
	var compiled := phone_script.reload()
	_check(compiled == OK, "can exercise the phone layout on desktop")
	if compiled != OK:
		main.free()
		return
	main.set_script(phone_script)
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.phase = "main"
	game.step = "main1"
	var enemy := game.opponent(main.viewer)
	game.players[enemy]["relics"].append(Card.new(game._uid(), "cristal_do_poder", enemy, "relics"))
	var first: Card = game.players[enemy]["relics"][0]
	var own := Card.new(game._uid(), "cristal_do_poder", main.viewer, "relics")
	game.players[main.viewer]["relics"].append(own)
	for i in range(8):
		game.players[enemy]["hand"].append(Card.new(game._uid(), "bola_de_fogo", enemy, "hand"))
		game.players[main.viewer]["hand"].append(Card.new(game._uid(), "labareda", main.viewer, "hand"))
	for w: Vector2i in [Vector2i(1600, 1034), Vector2i(2048, 922)]:
		root.size = w
		await process_frame
		main._render_now()
		var enemy_rail: Rect2 = main.artifact_rail_rect(enemy)
		var own_rail: Rect2 = main.artifact_rail_rect(main.viewer)
		var hud: Control = main.table_keeper._nodes["mana_orbs%d" % enemy]
		var card: CardView = main.views[first.uid]
		var card_rect: Rect2 = main.visual_rect_of(card)
		var free_of_hand := true
		for back: CardView in main.enemy_hand_backs.values():
			free_of_hand = free_of_hand and not card_rect.intersects(main.visual_rect_of(back))
		_check(free_of_hand and enemy_rail.end.x < hud.position.x and hud.position.x - card.position.x - card.size.x < 40.0
			and enemy_rail.end.y < TableView.ENEMY_LANE.position.y,
			"phone %s: enemy artifact sits just left of the orbs, clear of the whole hand and both lanes" % w)
		var own_hud: Control = main.table_keeper._nodes["mana_orbs%d" % main.viewer]
		var own_card: CardView = main.views[own.uid]
		var own_bounds: Rect2 = main.visual_rect_of(own_card)
		var own_hand_clear := true
		for hand_card: CardView in main._hand_views_in_order:
			own_hand_clear = own_hand_clear and not own_bounds.intersects(main.visual_rect_of(hand_card))
		_check(own_rail.end.x < own_hud.position.x and own_hand_clear and own_rail.position.y > TableView.ENEMY_LANE.end.y,
			"phone %s: own artifact stays to the left, clear of the large hand" % w)
		_check(main._hand_limit_warning.position.x > own_rail.end.x, "phone %s: overdraw warning is opposite the left rail" % w)
	for id: String in CardDB.data()["cards"]:
		if CardDB.is_relic(CardDB.card(id)) and id != first.card_id:
			game.players[enemy]["relics"].append(Card.new(game._uid(), id, enemy, "relics"))
			if game.players[enemy]["relics"].size() >= 16:
				break
	main._render_now()
	var overflow: Button = main._artifact_rails[enemy].get_child(0)
	_check(overflow.text.begins_with("+"), "mobile enemy overflow still has its touch target")
	overflow.pressed.emit()
	_check(is_instance_valid(main.artifact_grid) and main.artifact_grid._entries.size() == 16,
		"mobile enemy overflow opens all public artifacts")
	main._close_artifact_grid()
	await _capture(2)
	main.queue_free()
	await process_frame


func _desmontador_input(use_grid: bool, worn_count := 0) -> void:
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
	g.players[0]["mana_sources"] = [true, true, true]
	g._sync_mana(0)
	var victim := Card.new(g._uid(), "cristal_do_poder", 1, "relics")
	var bearer: Card = null
	var other_equipment: Card = null
	var bearer_atk := 0
	if worn_count == 0:
		g.players[1]["relics"].append(victim)
	else:
		bearer = Card.new(g._uid(), "tyren" if worn_count == 1 else "sacoleiro_tobias_bolso_fundo", 1, "board")
		bearer.enter_board(false)
		g.players[1]["board"].append(bearer)
		var stacker := g.stack_system()
		bearer_atk = bearer.atk
		stacker.attach(bearer, victim, stacker.apply_equipment_bonus(bearer, stacker.equipment_grant_for(bearer, victim)))
		if worn_count > 1:
			other_equipment = Card.new(g._uid(), "nucleo_de_geodo", 1)
			stacker.attach(bearer, other_equipment, stacker.apply_equipment_bonus(bearer, stacker.equipment_grant_for(bearer, other_equipment)))
	var allied := Card.new(g._uid(), "engrenagem_solta", 0, "relics")
	g.players[0]["relics"].append(allied)
	if use_grid:
		for id: String in CardDB.data()["cards"]:
			if id != victim.card_id and CardDB.is_relic(CardDB.card(id)):
				g.players[1]["relics"].append(Card.new(g._uid(), id, 1, "relics"))
			if g.players[1]["relics"].size() == 12:
				break
	var worker := Card.new(g._uid(), "desmontador_de_quinquilharia", 0, "hand")
	g.players[0]["hand"].append(worker)
	g.play_card(0, worker.uid)
	for i in range(12):
		if g.stack.is_empty() or g.phase == "enter_target":
			break
		g.pass_priority(g.priority)
	main._render_now()
	await process_frame
	var path := "equipped x%d" % worn_count if worn_count > 0 else ("grid" if use_grid else "rail")
	_check(g.phase == "enter_target" and main.targeting.get("kind") == "enter"
		and main._is_target(victim.uid) and not main._is_target(allied.uid),
		"Desmontador's real Ao Entrar prompts for enemy artifacts (" + path + ")")
	var target_view: CardView
	var click_view: Control
	if worn_count > 0:
		target_view = main.views.get(bearer.uid)
	elif use_grid:
		var overflow: Button = main._artifact_rails[1].find_children("*", "Button", true, false).front()
		if overflow != null:
			_click_control(overflow)
			await process_frame
		if is_instance_valid(main.artifact_grid):
			target_view = _find_grid_card(main.artifact_grid, victim.uid)
	else:
		target_view = main.views.get(victim.uid)
	_check(target_view != null and target_view.highlight == main.TARGET, "Desmontador highlights the target (" + path + ")")
	if target_view != null:
		click_view = target_view
		if worn_count > 1:
			_click_control(target_view)
			await process_frame
			await process_frame
			click_view = null
			if is_instance_valid(main.overlay):
				for button: Button in main.overlay.find_children("InspectEquipment", "Button", true, false):
					var equipment_view := button.get_parent() as CardView
					if equipment_view.uid == victim.uid:
						_check(equipment_view.highlight == main.TARGET and not button.disabled,
							"equipment picker highlights exact eligible equipment")
						click_view = button
			_check(click_view != null and victim.zone == "equipped", "multiple equipment opens a picker without destroying any")
		if click_view != null:
			_click_control(click_view)
			await process_frame
		for i in range(12):
			if g.stack.is_empty() or g.phase == "enter_target":
				break
			g.pass_priority(g.priority)
		_check(victim.zone == "graveyard" and g.find_relic(allied.uid) == allied,
			"real mouse input makes Desmontador destroy the selected enemy artifact (" + path + ")")
		if bearer != null:
			_check(g.find_unit(bearer.uid) == bearer and bearer.atk == bearer_atk
				and (other_equipment == null or bearer.equipped_cards.has(other_equipment)),
				"only the selected equipment and its attack bonus are removed (" + path + ")")
	main.queue_free()
	await process_frame


func _inventariante_input() -> void:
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
	g.auto_pass = [false, false]
	g.players[0]["mana_sources"] = [true, true, true, true, true, true]
	g._sync_mana(0)
	var bearer := Card.new(g._uid(), "matusalem_tartaruga_relicario", 0, "board")
	bearer.enter_board(false)
	g.players[0]["board"].append(bearer)
	var gear := Card.new(g._uid(), "cristal_do_poder", 0)
	var stacker := g.stack_system()
	stacker.attach(bearer, gear, stacker.apply_equipment_bonus(bearer, stacker.equipment_grant_for(bearer, gear)))
	var worker := Card.new(g._uid(), "o_inventariante", 0, "hand")
	g.players[0]["hand"].append(worker)
	g.play_card(0, worker.uid)
	g.pass_priority(0)
	g.pass_priority(1)
	main._render_now()
	await process_frame
	await process_frame
	_check(g.phase == "search" and is_instance_valid(main.search_overlay), "Inventariante opens the public table picker")
	var first: CardView = _inventory_card(main.search_overlay, bearer.uid)
	_check(first != null and first.highlight == main.OK, "artifact creature is visibly selectable")
	if first != null:
		_click_control(first)
		for i in 90:
			if not main._input_must_wait():
				break
			await process_frame
		main._render_now()
		await process_frame
		await process_frame
		var old: CardView = _inventory_card(main.search_overlay, bearer.uid)
		var second: CardView = _inventory_card(main.search_overlay, gear.uid)
		_check(old != null and old.highlight == main.SEL and second != null and second.highlight == main.OK,
			"second step visibly separates the first pick from eligible equipment")
		if second != null:
			_click_control(second)
			for i in 90:
				if not main._input_must_wait():
					break
				await process_frame
			_check(bearer.zone == "hand" and gear.zone == "hand", "actual panel clicks preserve an artifact creature and its equipment")
	main.queue_free()
	await process_frame


func _inventory_card(panel: Control, uid: int) -> CardView:
	if not is_instance_valid(panel):
		return null
	for node in panel.find_children("*", "Control", true, false):
		if node is CardView and node.uid == uid:
			return node
	return null


func _click_control(control: Control) -> void:
	var point := control.get_global_transform_with_canvas() * (control.size / 2.0)
	for is_pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if is_pressed else 0
		click.pressed = is_pressed
		click.position = point
		click.global_position = point
		root.push_input(click, true)


func _find_grid_card(grid: Control, uid: int) -> CardView:
	for card: CardView in grid._mounted.values():
		if card.uid == uid:
			return card
	return null


func _button(panel: Control, label: String) -> Button:
	if panel == null:
		return null
	for candidate: Button in panel.find_children("*", "Button", true, false):
		if candidate.text == label:
			return candidate
	return null


func _capture(index: int) -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or index >= args.size():
		return
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	_check(shot != null and shot.save_png(args[index]) == OK, "captured live table " + str(index))
