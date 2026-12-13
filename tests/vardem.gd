extends SceneTree
var failed := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL ", label)
	else:
		print("PASS ", label)

func _init() -> void:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.turn = 4
	g.players[0]["mana_sources"] = [true, true, true, true, true, true]
	g._sync_mana(0)
	var v := Card.new(g._uid(), "vardem", 0, "hand")
	g.players[0]["hand"].append(v)
	g._discard_whole_hand(0)
	check(v.zone == "exile" and g.players[0]["exile"].has(v) and not g.players[0]["graveyard"].has(v), "discard replacement")
	var m := Card.new(g._uid(), "vardem", 0, "deck")
	g.players[0]["deck"].append(m)
	g._run_effect_dicts(0, [{"action":"mill","amount":1,"target":"none"}], "", 0, 0)
	check(m.zone == "exile" and not g.players[0]["graveyard"].has(m), "mill replacement")
	check(g.cost_of(0,v.data(),v) == 3 and g.can_play(0,v.uid), "3 and playable immediately")
	var snap := StateView.snapshot(g, 0)
	var remote := RemoteState.new()
	remote.apply_snapshot(snap)
	var rv := remote.castable_card(0,v.uid)
	check(rv != null and remote.cost_of(0,rv.data(),rv) == 3 and remote.can_play(0,v.uid), "remote viewer plays with discount")
	check(StateView.snapshot(g, 1).players[0].exile.size() == 2 and not g.can_play(1,v.uid), "public zone is not playable by foe")
	g.turn += 1
	check(g.cost_of(0,v.data(),v) == 6 and g.can_play(0,v.uid), "6 in later turn")
	g.active = 1
	g.priority = 1
	check(not g.can_play(0,v.uid), "normal timing")
	g.active = 0
	g.priority = 0
	var enemy := Card.new(g._uid(),"serpente_marinha",1)
	g._summon(1, enemy, false, 0, {}, false, -1, false, true)
	enemy.damage = 1
	var fresh := Card.new(g._uid(),"serpente_marinha",1)
	g._summon(1, fresh, false, 0, {}, false, -1, false, true)
	g.play_card(0,v.uid)
	check(v.zone == "board" and g.has_kw(v, "toque_letal"), "played from Exile with Toque Letal")
	check(g.phase != "enter_target" and g.stack.is_empty() and enemy.zone == "board" and enemy.damage == 1 and fresh.zone == "board", "no Ao Entrar banish or targeting")
	g.combat_damage = true
	g.deal_combat_damage(fresh.uid, 1, v)
	g.combat_damage = false
	g.check_state()
	check(fresh.zone == "graveyard", "one combat damage is lethal")
	g.banish_unit(enemy)
	g.deal_damage(v.uid,20,null)
	g.check_state()
	check(v.zone == "graveyard" and not g.prepared_cards(0).has(v), "ordinary death is not exiled")
	check(not g.can_play(1,enemy.uid) and g.castable_card(1,enemy.uid) == null, "banishment not playable")
	_test_enemy_enter()
	print("Vardem failures=",failed)
	quit(1 if failed > 0 else 0)

func _test_enemy_enter() -> void:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 1
	g.priority = 1
	var v := Card.new(g._uid(), "vardem", 0)
	g._summon(0, v, false, 0, {}, false, -1, false, true)
	_summon_simple(g, 0)
	g.flush_pending_to_stack()
	check(g.stack.is_empty() and v.hp == 5, "ally entry does not trigger or spend the turn use")
	var first := _summon_simple(g, 1)
	var second := _summon_simple(g, 1)
	g.flush_pending_to_stack()
	check(g.stack.size() == 1 and g.stack[0]["trigger_as"] == "enemy_unit_entered", "single named stack item for two enemy entries")
	g.stack_system().resolve_stack()
	check(first.hp == 4 and first.damage == 0 and second.hp == 5 and v.hp == 6 and v.damage == 0, "permanent Life transfer, not damage")
	check(g.flush_events().any(func(e): return e.get("type") == "trigger" and e.get("trigger") == "enemy_unit_entered"), "named announcement")
	g.turn += 1
	g.active = 0
	g.priority = 0
	var refreshed := _summon_simple(g, 1)
	g.flush_pending_to_stack()
	g.stack_system().resolve_stack()
	check(refreshed.hp == 4 and v.hp == 7, "refreshes next turn and works on either player's turn")
	var markup := CardView.colorize_rules(CardDB.card("vardem")["text"])
	check(markup.contains("[b][color=#ff9a4a]Ao Entrar um Inimigo"), "rule title rendered orange and bold")

func _summon_simple(g: GameState, player: int) -> Card:
	var card := Card.new(g._uid(), "serpente_marinha", player)
	g._summon(player, card, false, 0, {}, false, -1, false, true)
	return card
