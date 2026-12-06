extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		failures += 1

func _unit(g: GameState, id: String, owner: int) -> Card:
	var c := Card.new(g._uid(), id, owner, "board")
	c.enter_board(false)
	c.sick = false
	g.players[owner].board.append(c)
	return c

func _run() -> void:
	var cd := CardDB.card("torren")
	_check(CardDB.errors().is_empty() and cd.set == 3 and cd.essence == "neutra"
		and cd.rarity == "champion" and cd.cost == 5 and cd.atk == 2 and cd.hp == 6,
		"Torren is a neutral 5 mana 2/6 Champion from set 3")
	_check(CardDB.tribe_names(cd) == "Humano / Gigante", "original tribes are preserved")
	_check(ResourceLoader.exists("res://assets/portraits/neutra/torren.webp")
		and ResourceLoader.exists("res://assets/portrait_thumbs/neutra/torren.webp"), "portrait and thumbnail import")
	var view := CardView.new().setup("torren")
	_check("Inabalável" in str(view._panel_lines(cd))
		and "Esta criatura só sofre dano de combate." in CardOverlay.describe("torren", {}, -1, "", 0),
		"keyword is printed on the face and explained in the overlay")
	view.free()

	var g := GameState.new("fogo", "agua", 99)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	for player in g.players:
		player.leader_id = "mali_magarc"
	var p := g.active
	var q := g.opponent(p)
	CardDB.data()["cards"]["torren_test_foe"] = {"name": "Torren test striker", "type": "unit",
		"atk": 5, "hp": 6, "keywords": ["reflexao"], "effects": [], "cost": 1, "rarity": "uncommon", "essence": "neutra"}
	var foe := _unit(g, "torren_test_foe", p)
	var torren := _unit(g, "torren", q)
	var hit: Effect = EffectRegistry.parse({"action": "damage", "target": "enemy_unit", "amount": 9})
	torren.shield = true
	hit.apply(EffectContext.new(g, p), torren.uid)
	_check(torren.damage == 0 and torren.shield, "direct effect deals no damage and doesn't spend Escudo")
	torren.shield = false
	for status in ["veneno", "sangramento", "queimadura"]:
		g.add_dot_markers(torren, status, 2)
		_check(torren.dot_markers.get(status, 0) > 0 and g.dot_damage(status, torren, 2) == 0,
			status + " can be applied but forecasts zero damage")
		g.resolve_dot(torren, status)
		_check(torren.damage == 0, status + " tick deals no damage")

	var combat := g.combat_system()
	var stack := g.stack_system()
	combat.start_combat(p)
	stack.pass_once()
	stack.pass_once()
	_check(combat.toggle_attacker(p, foe.uid) and combat.declare_attackers(p), "enemy declares attack normally")
	stack.pass_once()
	stack.pass_once()
	_check(combat.block_assignments.get(foe.uid) == [torren.uid], "Torren intercepts via Provocação")
	_check(combat.confirm_blockers(q), "defender can confirm this block")
	combat.confirm_blocker_order(p)
	stack.pass_once()
	stack.pass_once()
	if g.window == "damage_assignment":
		combat.confirm_damage_assignments(p)
	var resolved := combat.damage_dealt
	var effects := g.flush_events()
	_check(resolved and torren.damage == 5 and foe.damage == 2,
		"actual strikes land but reflected damage does not (%s, %d, %d)" % [resolved, torren.damage, foe.damage])
	_check(effects.any(func(e: Dictionary) -> bool: return e.type == "reflect" and e.target == torren.uid),
		"Reflexão attempted to send damage back to Torren")
	g.combat_damage = true
	hit.apply(EffectContext.new(g, p), torren.uid)
	_check(torren.damage == 5, "effects in the combat damage step are not strikes")
	g.combat_damage = false
	var destroy: Effect = EffectRegistry.parse({"action": "destroy", "target": "enemy_unit"})
	destroy.apply(EffectContext.new(g, p), torren.uid)
	g.check_state()
	_check(g.find_unit(torren.uid) == null, "destroy still works: it is not damage")
	var other := _unit(g, "torren", q)
	_check(g.return_to_hand(other) and g.find_unit(other.uid) == null, "bounce still works")
	var muted := _unit(g, "torren", q)
	muted.silence()
	_check(g.deal_damage(muted.uid, 1, null) == 1, "Silêncio removes Inabalável")
	quit(0 if failures == 0 else 1)
