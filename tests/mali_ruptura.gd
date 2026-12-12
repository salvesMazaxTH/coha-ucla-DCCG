extends SceneTree

const FINISHER := "ruptura_de_magarc"
const MALI := "mali_magarc"
const GUARDA := "quem_guarda_tem"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _game(deck_a := "fogo", deck_b := "agua") -> GameState:
	var g := GameState.new(deck_a, deck_b, 42)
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
	for p in 2:
		g.players[p]["leader_id"] = MALI
		g.players[p]["leader_hp"] = 25
		g.players[p]["mana_sources"] = [true, true, true, true, true, true, true, true, true, true]
		g.players[p]["temporary_mana"] = 0
		g.players[p]["battery"] = 0
		g._sync_mana(p)
	return g

func _give(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "hand")
	g.players[p]["hand"].append(c)
	return c

func _drain(g: GameState) -> void:
	for i in 24:
		if g.phase in ["search", "over"] or (g.stack.is_empty() and not g.summon_window):
			break
		g.pass_priority(g.decider())

func _cast(g: GameState, id: String, p := 0) -> void:
	var c := _give(g, p, id)
	g.play_card(p, c.uid)
	_drain(g)
	_check(c.zone != "hand", "cast " + id)

func _cast_mali(g: GameState) -> Card:
	_cast(g, MALI)
	for c: Card in g.players[0]["board"]:
		if c.card_id == MALI:
			return c
	return null

func _finisher(g: GameState) -> Card:
	for c: Card in g.players[0]["hand"]:
		if c.card_id == FINISHER:
			return c
	return null

func _test_sanctuary_refills_without_stacking(commander: bool) -> void:
	var label := "Comandante" if commander else "Padrão"
	var deck := "mali_magarc"
	var opponent := "agua"
	if commander:
		deck = "mine:mali-ruptura"
		opponent = "commander:prebuilt:mare_de_cerco"
		var pool := {}
		for id: String in ["arco_informe", "afiar_a_lamina", "capa_de_ultima_hora", "cartomante_de_praca",
			"ajudante_de_gambiarra", "cortina_de_fumaca_barata", "desvelar_o_arcano", "feitico_indeferido",
			"peneira_do_sotao", "pipoca_arcana", "quem_guarda_tem", "remendeira_de_esquina", "suspiro_de_alivio"]:
			pool[id] = 3
		_check(DeckDB.register_commander_deck(deck, {"name":"Mali", "commander":MALI, "cards":pool}), "register legal test Commander")
	var g := _game(deck, opponent)
	g.players[0]["hand"].clear()
	_give(g, 1, FINISHER) # Another player's hand never blocks creation.
	for attempt in 3:
		g.players[0]["mana_sources"] = [true, true, true, true, true, true, true, true, true, true]
		g._sync_mana(0)
		_check(not g.cast_incarnation(0).is_empty(), label + ": cast Mali from Sanctuary #" + str(attempt + 1))
		_drain(g)
		var hand: Array = g.players[0]["hand"]
		var ruptures := hand.filter(func(c: Card): return c.card_id == FINISHER)
		_check(ruptures.size() == 1, label + ": exactly one Ruptura in hand")
		if attempt == 2:
			break
		var body: Card = null
		for c: Card in g.players[0]["board"]:
			if c.card_id == MALI and c.incarnation:
				body = c
				break
		if body == null:
			_check(false, label + ": Mali reaches battlefield")
			return
		if attempt == 1 and not ruptures.is_empty():
			_cast(g, "test_mali_spell_0")
			_check(not g.play_card(0, ruptures[0].uid).is_empty(), label + ": spend first Ruptura")
			_drain(g)
			_check(_finisher(g) == null, label + ": hand empty of Ruptura until summoned again")
		g.deal_damage(body.uid, 50, null)
		g.check_state()
		_drain(g)
		_check(g.players[0]["incarnation"]["in_zone"], label + ": death returns Mali to Sanctuary")


func _test_pipoca_thirds() -> void:
	var g := _game()
	g.players[0]["hand"].clear()
	for i in 2:
		var pipoca := Card.new(g._uid(), "pipoca_arcana", 0, "board")
		pipoca.enter_board(false)
		g.players[0]["board"].append(pipoca)
	for count in range(1, 7):
		_cast(g, "test_mali_spell_0")
		var expected := 2 * floori(float(count) / 3.0)
		_check(g.players[0]["hand"].size() == expected,
			"two Pipocas draw per copy on the third and sixth spell only (%d spells)" % count)
		if count == 2:
			g.priority = 1
			_cast(g, "test_mali_spell_0", 1)
			_check(g.players[0]["hand"].is_empty(), "enemy spell advances neither Pipoca")


func _test_ritual_nerf() -> void:
	var g := _game()
	g.players[0]["mana_sources"] = [true, true, true, true, true]
	g._sync_mana(0)
	_cast(g, "ritual_do_degelo")
	_check(g.players[0]["momentum"] == 6 and g.players[0]["temporary_mana"] == 2
		and g.players[0]["next_momentum"] == -2, "one Ritual grants two temporary orbs, nets one, and owes two")
	_cast(g, "ritual_do_degelo")
	_check(g.players[0]["momentum"] == 7 and g.players[0]["temporary_mana"] == 4
		and g.players[0]["next_momentum"] == -4, "two Rituals net two, not four; the debt still stacks")
	g._start_turn(0, false)
	_check(g.players[0]["temporary_mana"] == 0 and g.players[0]["next_momentum"] == 0
		and g.empty_mana_orbs(0) == 4, "next upkeep removes temporaries and applies the full debt")


func _click(control: Control) -> void:
	var point := control.get_global_transform_with_canvas() * (control.size / 2.0)
	for pressed: bool in [true, false]:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		input.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		input.pressed = pressed
		input.position = point
		input.global_position = point
		root.push_input(input, true)


func _test_leader_graveyard_overlay() -> void:
	root.size = Vector2i(1600, 1034)
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "mali_magarc", "agua")
	main.ai_timer.stop()
	main.reset_animation_state()
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.players[0]["mana_sources"] = [true, true, true]
	g.players[0]["battery"] = 0
	g._sync_mana(0)
	var old := Card.new(g._uid(), "ritual_do_degelo", 0, "graveyard")
	var a := Card.new(g._uid(), "carga_acumulada", 0, "graveyard")
	var b := Card.new(g._uid(), "desvelar_o_arcano", 0, "graveyard")
	var unit := Card.new(g._uid(), "pipoca_arcana", 0, "graveyard")
	var enemy := Card.new(g._uid(), "lanca_das_mares", 1, "graveyard")
	g.players[0]["graveyard"] = [old, a, b, unit]
	g.players[1]["graveyard"] = [enemy]
	g.flush_events()
	main._render_now()
	var ui = main.table_overlays
	_check(g.use_ability(0).is_empty() and g.use_ability(0, 0, 0, [a.uid,a.uid]).is_empty()
		and g.use_ability(0, 0, 0, [a.uid,unit.uid]).is_empty() and g.use_ability(0, 0, 0, [a.uid,enemy.uid]).is_empty(),
		"engine rejects absent, duplicate, wrong type and opponent selections without payment")
	main._on_ability(0)
	await process_frame
	_check(ui.picking_graveyard_cost() and ui._grave_cost_faces.size() == 3 and ui._grave_cost_confirm.disabled,
		"real ability opens the graveyard with only the three eligible spells")
	_click(ui._grave_cost_faces[a.uid])
	_check(ui.grave_cost_selected == [a.uid] and ui._grave_cost_confirm.disabled,
		"one click selects a spell without spending anything")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	_check(main.grave_view == null and g.players[0].graveyard.size() == 4 and g.players[0].momentum == 3
		and not g.players[0].ability_used, "Escape cancels selection without charging")
	main._on_ability(0)
	await process_frame
	_click(ui._grave_cost_faces[a.uid])
	_click(ui._grave_cost_faces[b.uid])
	main._render_now()
	await process_frame
	_check(ui.grave_cost_selected == [a.uid, b.uid] and not ui._grave_cost_confirm.disabled,
		"two choices survive redraw and enable confirm")
	_click(ui._grave_cost_confirm)
	_drain(g)
	_check(main.grave_view == null and g.players[0].banished == [a,b] and g.players[0].graveyard == [old,unit],
		"confirmation banishes exactly the selected cards, not the oldest")
	_check(g.players[0].momentum == 2 and g.players[0].battery == 1,
		"the real ability pays one Momentum and restores exactly one Battery orb")
	main.queue_free()
	await process_frame


func _run() -> void:
	var relevant_errors := CardDB.errors().filter(func(e: String): return "mali_magarc" in e or FINISHER in e)
	_check(relevant_errors.is_empty(), "Mali and Ruptura catalog entries validate")
	_check(not DeckDB.is_deckable(FINISHER) and CardDB.card(FINISHER).cost == 1, "finisher costs one and is not deckable")
	_check(CardDB.leader(MALI).incarnation == MALI, "Leader retains his Incarnation")
	for i in 7:
		CardDB.data()["cards"]["test_mali_spell_%d" % i] = {
			"name": "Spell %d" % i, "type": "spell", "cost": 1,
			"speed": "instantaneo", "essence": "neutra", "effects": []
		}
	CardDB.data()["cards"]["test_mali_remove"] = {
		"name": "Remove", "type": "spell", "cost": 1,
		"speed": "instantaneo", "essence": "neutra",
		"effects": [{"trigger": "on_play", "action": "damage", "amount": 20, "target": "enemy_unit"}]
	}
	_test_pipoca_thirds()
	_test_ritual_nerf()
	_test_sanctuary_refills_without_stacking(false)
	_test_sanctuary_refills_without_stacking(true)
	for count in [0, 2, 3, 4]:
		var low := _game()
		var low_mali := _cast_mali(low)
		if low_mali == null:
			quit(1)
			return
		for i in count:
			_cast(low, "test_mali_spell_%d" % i)
		var low_rupture := _finisher(low)
		_check(low_rupture != null and not low.play_card(0, low_rupture.uid).is_empty(), "cast Ruptura on lower tier")
		_drain(low)
		_check(low.players[1]["leader_hp"] == 25 - count * 2, "lower tier: %d names deal %d damage" % [count, count * 2])
	var g := _game()
	_cast(g, "test_mali_spell_0")
	_cast(g, "test_mali_spell_1")
	var mali := _cast_mali(g)
	var rupture := _finisher(g)
	_check(mali != null and rupture != null, "actual Mali cast creates Ruptura in hand")
	_check(mali != null and mali.has_kw("escudo_magico"), "base Mali enters with Escudo Magico")
	mali.magic_shield = false
	_cast(g, "test_mali_spell_2")
	_cast(g, "test_mali_spell_3")
	_cast(g, "test_mali_spell_4")
	_check(mali.atk == 2 and not mali.magic_shield and mali.event_counters().is_empty(), "Mali does not grow with spells")
	g.play_card(0, rupture.uid)
	_drain(g)
	_check(g.players[1].leader_hp == 5 and g.phase != "over", "five distinct names before and after Mali deal 20")

	g = _game()
	_cast(g, "test_mali_spell_5")
	g.turn += 1
	_cast(g, "test_mali_spell_0")
	_cast(g, "test_mali_spell_0")
	g.priority = 1
	_cast(g, "test_mali_spell_1", 1)
	mali = _cast_mali(g)
	rupture = _finisher(g)
	g.play_card(0, rupture.uid)
	_drain(g)
	_check(g.players[1].leader_hp == 23, "previous turn, opponent, repeated names and Ruptura itself do not count")

	for shield_intact in [true, false]:
		g = _game()
		_cast(g, "test_mali_spell_0")
		mali = _cast_mali(g)
		mali.magic_shield = shield_intact
		rupture = _finisher(g)
		g.play_card(0, rupture.uid)
		if g.priority != 1:
			g.pass_priority(g.priority)
		g.play_card(1, _give(g, 1, "test_mali_remove").uid, mali.uid)
		_drain(g)
		if shield_intact:
			_check(g.find_unit(mali.uid) == mali and not mali.magic_shield and g.players[1].leader_hp == 23,
				"Escudo Magico stops the first removal and Ruptura still resolves")
		else:
			_check(g.find_unit(mali.uid) == null and g.players[1].leader_hp == 25,
				"with the shield spent, removal in response stops Ruptura")

	g = _game()
	var spell := Card.new(g._uid(), "test_mali_spell_0", 0, "graveyard")
	var unit := Card.new(g._uid(), MALI, 0, "graveyard")
	var opponent_spell := Card.new(g._uid(), "test_mali_spell_1", 1, "graveyard")
	g.players[0]["graveyard"].append_array([spell, unit])
	g.players[1]["graveyard"].append(opponent_spell)
	_cast(g, GUARDA)
	_check(g.phase == "search" and g.pending_search.get("cards", []).size() == 1 and g.pending_search["cards"][0]["uid"] == spell.uid,
		"Quem Guarda, Tem offers only own spells")
	g.choose_search(0, spell.uid)
	_check(spell.zone == "hand" and g.players[0]["hand"].has(spell) and not g.players[0]["graveyard"].has(spell),
		"recovers the original, without duplicating or casting it")
	_check(g.players[0]["momentum"] == 7 and g.players[1]["leader_hp"] == 25 and g.distinct_spell_names_cast(0) == 1,
		"Quem Guarda, Tem costs 3, deals no damage and counts as one spell")
	g = _game()
	var ritual := Card.new(g._uid(), "ritual_do_degelo", 0, "graveyard")
	g.players[0]["graveyard"].append(ritual)
	_cast(g, GUARDA)
	g.choose_search(0, ritual.uid)
	if g.priority != 0:
		g.pass_priority(g.priority)
	g.play_card(0, ritual.uid)
	_drain(g)
	_cast(g, "carga_acumulada")
	_cast(g, "carga_acumulada") # restores the old budget without counting as a second name
	mali = _cast_mali(g)
	if mali == null:
		quit(1)
		return
	for id in ["afiar_a_lamina", "pico_de_corrente", "choque_de_largada"]:
		g.play_card(0, _give(g, 0, id).uid, mali.uid)
		_drain(g)
	rupture = _finisher(g)
	g.play_card(0, rupture.uid)
	_drain(g)
	_check(g.players[1]["leader_hp"] == 1 and g.phase != "over",
		"six catalog spell names deal 24, still shy of 25")
	g = _game()
	mali = _cast_mali(g)
	if mali == null:
		quit(1)
		return
	g.turn += 2
	# This fixture jumps past upkeep, so mirror the ready state from that upkeep.
	mali.sick = false
	g.players[0]["mana_sources"] = [true, true, true, true, true, true, true, true, true, true]
	g._sync_mana(0)
	g.players[1]["leader_hp"] = 60
	for i in 4:
		_cast(g, "test_mali_spell_%d" % i)
	mali.magic_shield = false
	g.transform(0, mali.uid)
	_drain(g)
	_check(mali.card_id == "mali_magarc_primordial" and g.players[0]["board"].size() == 1, "only the transformed Mali is on the board")
	_check(mali.has_kw("escudo_magico"), "Primordial gains printed Escudo Magico when base shield was already spent")
	g.activate(0, mali.uid)
	_drain(g)
	_check(int(g.players[0]["spell_echo_source"]) == mali.uid, "Primordial arms his real Echo ability")
	rupture = _finisher(g)
	g.play_card(0, rupture.uid)
	_drain(g)
	_check(g.players[1]["leader_hp"] == 44 and int(g.players[0]["spell_echo_source"]) == 0,
		"with Primordial alone, four different spells let Ruptura plus Echo deal 16")
	g = _game()
	g.players[0]["mana_sources"] = [true, true, true, true, true, true, true, true, true, true, true, true]
	g._sync_mana(0)
	mali = _cast_mali(g)
	for i in 7:
		_cast(g, "test_mali_spell_%d" % i)
	rupture = _finisher(g)
	_check(rupture != null and not g.play_card(0, rupture.uid).is_empty(), "seventh distinct name powers the finisher")
	_drain(g)
	_check(g.winner == 0 and g.phase == "over", "seven distinct names beat a full 25-Life Leader")
	await _test_leader_graveyard_overlay()
	quit(1 if failures else 0)
