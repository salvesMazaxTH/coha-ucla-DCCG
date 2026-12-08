extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	var deck_id := "serene_vigilia"
	_check(DeckDB.ids().has(deck_id) and DeckDB.is_deck_visible(deck_id) and DeckDB.validate(deck_id).is_empty(), "Serene prebuilt legal and visible")
	var menu = load("res://scripts/ui/menu_screens.gd").new(null)
	var groups: Array = menu._hub_prebuilt_subsections(DeckDB.ids())
	_check(groups.any(func(group): return group.id == "set_3" and "Atecra Ato II" in group.title and deck_id in group.ids), "Atecra Ato II appears in deck selection")

	var g := GameState.new(deck_id, "kazeminus_vento_de_cauda", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.auto_pass = [false, false]
	var ally := Card.new(g._uid(), "acolito_do_canto_baixo", 0, "board")
	ally.enter_board(false)
	g.players[0].board.append(ally)
	g.phase = "combat"
	g.window = "attackers_response"
	g.active = 1
	g.priority = 0
	g.players[0].mana_sources = [true, true, true, true, true]
	g.players[0].temporary_mana = 0
	g._sync_mana(0)
	g.players[0].battery = 0
	var ab: Dictionary = CardDB.leader("serene").ability
	_check(g.speed_of(ab) == "instantaneo" and int(ab.cost) == 3 and g.players[0].leader_hp == 25, "Serene is Instantânea, costs 3, starts at 25 Vida")
	_check(g.can_use_ability(0), "Serene can respond on the enemy turn")
	g.use_ability(0, ally.uid)
	for i in range(20):
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	_check(ally.shield and not ally.shield_until_end_turn, "Serene grants normal Escudo without expiry")
	_check(g.players[0].momentum == 2 and g.players[0].ability_used and not g.can_use_ability(0), "Serene pays 3 and locks until own turn")
	g._start_turn(1, false)
	_check(g.players[0].ability_used and ally.shield, "opponent turn does not recharge Voto Harmônico or remove Escudo")
	g._start_turn(0, false)
	_check(not g.players[0].ability_used and ally.shield, "own turn recharges Voto Harmônico; Escudo remains")

	var runner := Card.new(g._uid(), "meteorologista_pessimista", 1, "board")
	runner.enter_board(false)
	g.players[1].board.append(runner)
	g.stack.clear()
	g.players[1].mana_sources = [true, true, true, true]
	g.players[1].temporary_mana = 0
	g._sync_mana(1)
	g.players[1].battery = 0
	g.players[1].ability_used = false
	g.active = 0
	g.priority = 1
	g.phase = "combat"
	g.window = "attackers_response"
	_check(not g.can_use_ability(1), "Vento de Cauda unavailable during combat")
	g.phase = "main"
	g.step = "main1"
	g.summon_window = false
	_check(not g.can_use_ability(1), "Vento de Cauda unavailable on the opponent's turn")
	g.active = 1
	_check(g.can_use_ability(1), "Vento de Cauda available on own main phase")
	_check(g.speed_of(CardDB.card("kazeminus").activated) == "rapido", "Kazeminus creature still Rápida")
	quit(1 if failures else 0)
