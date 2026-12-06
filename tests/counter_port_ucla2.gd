extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _game(mana: int, battery := 0) -> GameState:
	var g := GameState.new("fogo", "agua", 42)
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
		g.players[p]["leader_id"] = "mali_magarc"
		g.players[p]["mana_sources"] = []
		g.players[p]["mana_sources"].resize(mana if p == 0 else 8)
		g.players[p]["mana_sources"].fill(true)
		g.players[p]["temporary_mana"] = 0
		g.players[p]["battery"] = battery if p == 0 else 0
		g._sync_mana(p)
	g.flush_events()
	return g

func _give(g: GameState, player: int, id: String) -> int:
	var c := Card.new(g._uid(), id, player, "hand")
	g.players[player]["hand"].append(c)
	return c.uid

func _advance(g: GameState) -> Array:
	var events: Array = []
	for i in 12:
		if g.stack.is_empty() or g.phase == "effect_choice":
			break
		events.append_array(g.pass_priority(g.decider()))
	return events

func _cast_counter(g: GameState, id: String, target: int) -> Array:
	if g.priority != 1:
		g.pass_priority(g.priority)
	return g.play_card(1, _give(g, 1, id), target)

func _run() -> void:
	_check(CardDB.errors().is_empty(), "catálogo válido")
	for id in ["negacao_de_neraqa", "contracorrente"]:
		var cd := CardDB.card(id)
		_check(cd.element == "agua" and cd.speed == "instantaneo" and ResourceLoader.exists("res://assets/portraits/" + cd.art)
			and ResourceLoader.exists("res://assets/portrait_thumbs/" + cd.art), id + " tem arte, miniatura e tipo corretos")
	var slow: Dictionary = CardDB.card("bola_de_fogo").duplicate(true)
	slow["speed"] = "lento"
	CardDB.data()["cards"]["counter_test_slow"] = slow
	for scenario in ["pay", "decline", "no_orbs"]:
		var g := _game(2 if scenario == "no_orbs" else 5, 2)
		# Keep Battery untouched on the original cast to isolate the payment.
		var hp: int = g.players[1].leader_hp
		g.play_card(0, _give(g, 0, "counter_test_slow"), GameState.LEADER_UID[1])
		var sid := int(g.stack[0]["sid"]) if not g.stack.is_empty() else 0
		_check(sid > 0 and g.card_targets(1, CardDB.card("contracorrente")).has(sid), "Contracorrente mira feitiço: " + scenario)
		_cast_counter(g, "contracorrente", sid)
		var events := _advance(g)
		if scenario == "no_orbs":
			_check(g.phase != "effect_choice" and g.players[1].leader_hp == hp and g.players[0].battery == 2
				and events.any(func(e): return e.get("type") == "countered" and e.get("sid") == sid), "só Bateria não permite pagar; a anulação é automática")
			continue
		_check(g.phase == "effect_choice" and g.decider() == 0, "controlador do alvo é quem escolhe")
		var remote := RemoteState.new()
		remote.apply_snapshot(StateView.snapshot(g, 0))
		_check(remote.decider() == 0 and remote.effect_choice_available(0) and remote.effect_choice_available(1),
			"o cliente remoto recebe as duas opções")
		_check(g.choose_effect_option(1, 0).is_empty() and g.effect_choice_targets(1).is_empty(),
			"oponente não pode responder por ele, e a recusa não pede novo alvo")
		var mana := g.budget(0, false)
		var hand_count: int = g.players[0].hand.size()
		events = g.choose_effect_option(0, 0 if scenario == "pay" else 1)
		events.append_array(_advance(g))
		if scenario == "pay":
			_check(g.budget(0, false) == mana - 2 and g.players[0].battery == 2 and g.players[1].leader_hp < hp,
				"paga 2 orbes sem Bateria e o feitiço resolve")
		else:
			_check(g.budget(0, false) == mana and g.players[1].leader_hp == hp and g.players[0].hand.size() == hand_count
				and events.any(func(e): return e.get("type") == "countered" and e.get("sid") == sid),
				"recusa anula o alvo original, sem pagamento ou compra")
	var abilities := _game(5)
	var s := abilities.stack_system()
	s.push(0, "unit_ability", 0, "serene", 0, "rapido")
	var ability_id: int = abilities.stack.back().sid
	s.push(0, "enter_trigger", 0, "serene", 0, "rapido")
	var trigger_id: int = abilities.stack.back().sid
	var legal := abilities.card_targets(1, CardDB.card("contracorrente"))
	_check(legal.has(ability_id) and not legal.has(trigger_id), "alcança habilidades e respeita itens inanuláveis")

	var limits := _game(8)
	var printed := CardDB.card("negacao_de_neraqa")
	var stack := limits.stack_system()
	stack.push(0, "card", 0, "bola_de_fogo", 0, "lento", 0, false, {"paid_cost": 4})
	var at_four: int = limits.stack.back().sid
	stack.push(0, "card", 0, "bola_de_fogo", 0, "lento", 0, false, {"paid_cost": 5})
	var at_five: int = limits.stack.back().sid
	_check(limits.counter_extra(printed, at_four) == 0 and limits.counter_extra(printed, at_five) == 2,
		"Negação: alcance até 4, mais 2 de mana para custos maiores")
	for cost in [4, 5]:
		var target_card := slow.duplicate(true)
		target_card["cost"] = cost
		CardDB.data()["cards"]["counter_test_large"] = target_card
		var g := _game(8)
		var hp: int = g.players[1].leader_hp
		g.play_card(0, _give(g, 0, "counter_test_large"), GameState.LEADER_UID[1])
		var sid: int = g.stack.back().sid if not g.stack.is_empty() else 0
		_cast_counter(g, "negacao_de_neraqa", sid)
		var events := _advance(g)
		var expected_price := 3 if cost == 4 else 5
		_check(g.budget(1, false) == 8 - expected_price and g.players[1].leader_hp == hp
			and events.any(func(e): return e.get("type") == "countered" and e.get("sid") == sid),
			"Negação de Neraqa cobra %d de mana e anula o feitiço de custo %d" % [expected_price, cost])
	quit(1 if failures else 0)
