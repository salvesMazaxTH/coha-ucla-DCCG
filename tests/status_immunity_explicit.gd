extends SceneTree

var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failed += 1

func _unit(g: GameState, id: String) -> Card:
	var unit := Card.new(g._uid(), id, 1, "board")
	unit.enter_board(false)
	g.players[1].board.append(unit)
	return unit

func _freeze(g: GameState, unit: Card, bypass := false) -> void:
	var e: Effect = EffectRegistry.parse({"action": "freeze", "target": "enemy_unit", "ignores_immunity": bypass})
	e.apply(EffectContext.new(g, 0), unit.uid)

func _check_face(id: String, label: String) -> void:
	var view := CardView.new().setup(id)
	var rendered := str(view._panel_lines(CardDB.card(id)))
	_check(label in rendered and label in CardOverlay.describe(id, {}, -1, "", 0), id + " shows immunity on the card and in the overlay")
	view.free()

func _run() -> void:
	var g := GameState.new("fogo", "glacial", 42)
	var king := _unit(g, "rei_gelado")
	var ice := _unit(g, "sentinela_coral")
	ice.over["element"] = "gelo"
	_freeze(g, ice)
	_freeze(g, king)
	_check(ice.frozen == 1 and king.frozen == 0, "Gelo is not immune; Rei Gelado is")
	_freeze(g, king, true)
	_check(king.frozen == 1, "Explicit bypass freezes the King")
	var tox := _unit(g, "tox_vipranna")
	var viprax := _unit(g, "viprax")
	var cobra := _unit(g, "cobra_de_sofa")
	var metal := _unit(g, "fresadora_dona_cleide")
	for c: Card in [tox, viprax, cobra, metal]:
		g.add_dot_markers(c, "veneno", 2)
	_check(tox.dot_markers.is_empty() and viprax.dot_markers.is_empty(), "Only printed poison immunity blocks Veneno")
	_check(cobra.dot_markers.get("veneno", 0) == 2 and metal.dot_markers.get("veneno", 0) == 2, "Veneno and Metal elements accept poison")
	g.add_dot_markers(tox, "veneno", 1, true)
	g.add_dot_markers(viprax, "sangramento", 1)
	_check(tox.dot_markers.get("veneno", 0) == 1 and viprax.dot_markers.get("sangramento", 0) == 1, "Bypass works, and statuses are separate")
	var fire := _unit(g, "irina_lancachamas")
	var dlorafya := _unit(g, "dlorafya")
	g.add_dot_markers(fire, "queimadura", 1)
	g.add_dot_markers(dlorafya, "queimadura", 1)
	_check(fire.dot_markers.get("queimadura", 0) == 1 and dlorafya.dot_markers.is_empty(), "Fogo is not immune; D'Lorafya is")
	g.add_dot_markers(dlorafya, "queimadura", 1, true)
	_check(dlorafya.dot_markers.get("queimadura", 0) == 1, "Explicit bypass burns D'Lorafya")
	_check_face("nerithia", "Proteção contra Trevas")
	_check_face("rei_gelado", "Imunidade a Congelamento")
	_check_face("tox_vipranna", "Imunidade a Veneno")
	_check_face("viprax", "Imunidade a Veneno")
	_check_face("dlorafya", "Imunidade a Queimadura")
	_test_poison_sources()
	quit(1 if failed else 0)


func _test_poison_sources() -> void:
	var g := GameState.new("venenosa", "glacial", 8)
	var source := _unit(g, "tox_vipranna")
	g.players[1].board.erase(source)
	source.owner = 0
	g.players[0].board.append(source)
	var foe := _unit(g, "tox_vipranna")
	var viprax := _unit(g, "viprax")
	var ordinary := _unit(g, "carneiro_das_copas")
	var entry: Effect = EffectRegistry.parse(source.data().effects[0])
	entry.apply(EffectContext.new(g, 0, "on_enter"), foe.uid)
	entry.apply(EffectContext.new(g, 0, "on_enter"), viprax.uid)
	entry.apply(EffectContext.new(g, 0, "on_enter"), ordinary.uid)
	_check(foe.dot_markers.is_empty() and viprax.dot_markers.is_empty()
		and ordinary.dot_markers.get("veneno", 0) == 2, "Tox entry respects immunity and still poisons other targets")
	var kiss: Effect = EffectRegistry.parse(CardDB.leader("tox_vipranna").ability.effects[0])
	kiss.apply(EffectContext.new(g, 0), foe.uid)
	_check(foe.dot_markers.is_empty(), "Leader's Beijo de Jardim does not poison an opposing Tox")
	g.combat_damage = true
	g.deal_combat_damage(foe.uid, 1, source)
	g.deal_combat_damage(ordinary.uid, 1, source)
	_check(foe.damage == 1 and foe.dot_markers.is_empty() and ordinary.dot_markers.get("veneno", 0) == 4,
		"Combat damage lands but Tox's Toxico does not poison another Tox")
	viprax.keywords.erase("toque_letal") # isolate the poison rider from the lethal rider
	g.deal_combat_damage(source.uid, 1, viprax)
	_check(source.damage == 1 and source.dot_markers.is_empty(), "Viprax's Toxico cannot poison Tox either")
	g.combat_damage = false
