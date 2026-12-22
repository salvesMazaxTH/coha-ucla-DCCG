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
	var rights := ["negacao_de_neraqa", "contracorrente", "elias_oraculo", "ilva_irma_dos_tigres"]
	var related_errors := CardDB.errors().filter(func(e): return rights.any(func(id): return String(e).contains(id)))
	_check(related_errors.is_empty(), "cartas deste teste válidas: " + str(related_errors))
	if not CardDB.errors().is_empty():
		print("NOTE Validation issues elsewhere in the catalog: ", CardDB.errors())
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
	s.push(0, "trigger", 0, "serene", 0, "rapido", 0, false, {"trigger_as": "on_attack"})
	var attack_id: int = abilities.stack.back().sid
	var legal := abilities.card_targets(1, CardDB.card("contracorrente"))
	_check(legal.has(ability_id) and legal.has(trigger_id) and not legal.has(attack_id), "alcança habilidades e Ao Entrar, mas não Ao Atacar")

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

	for cost in [4, 5, 6]:
		var entry_card: Dictionary = CardDB.card("ilva_irma_dos_tigres").duplicate(true)
		entry_card["cost"] = cost
		var id := "ilva_irma_dos_tigres" if cost == 6 else "counter_test_ilva"
		if cost != 6:
			CardDB.data()["cards"][id] = entry_card
		var g := _game(8)
		var counter := _give(g, 1, "negacao_de_neraqa")
		var ilva := _give(g, 0, id)
		g.play_card(0, ilva)
		var trigger: Dictionary = g.stack.back() if not g.stack.is_empty() else {}
		_check(trigger.get("kind") == "enter_trigger" and g.find_unit(ilva) != null, "Ao Entrar separado da criatura, custo %d" % cost)
		var sid := int(trigger.get("sid", 0))
		_check(g.stack_cost(trigger) == cost and g.stack_system().item_is_ability(trigger), "custo impresso para Ao Entrar: %d" % cost)
		if g.priority != 1:
			g.pass_priority(g.priority)
		var extra := 0 if cost == 4 else 2
		_check(g.counter_extra(printed, sid) == extra, "adicional para Ao Entrar de custo %d" % cost)
		if cost > 4:
			var full_mana: Array = g.players[1]["mana_sources"].duplicate()
			g.players[1]["mana_sources"] = [true, true, true]
			g._sync_mana(1)
			_check(not g.card_targets(1, printed).has(sid) and g.play_card(1, counter, sid).is_empty(), "não permite anular Ao Entrar caro por apenas 3")
			g.players[1]["mana_sources"] = full_mana
			g._sync_mana(1)
		_check(not g.play_card(1, counter, sid).is_empty(), "Negação mira Ao Entrar de custo %d" % cost)
		var end_events := _advance(g)
		var board: Array = g.players[0]["board"]
		_check(g.find_unit(ilva) != null and not board.any(func(c: Card): return c.card_id == "tigre_do_capim_alto") and g.budget(1, false) == 8 - 3 - extra
			and end_events.any(func(e): return e.get("type") == "countered" and e.get("sid") == sid), "Negação anula o efeito, Ilva fica e preço respeitado")
	var protected_game := _game(8)
	var protected_stack := protected_game.stack_system()
	protected_stack.push(0, "enter_trigger", 0, "ilva_irma_dos_tigres", 0, "rapido", 0, false, {"uncounterable": true})
	var protected_sid: int = protected_game.stack.back().sid
	_check(protected_game.counter_extra(printed, protected_sid) == -1, "proteção explícita continua valendo para Ao Entrar")
	protected_stack.push(0, "enter_trigger", 0, "ilva_irma_dos_tigres", 0, "rapido", 0, false, {"paid_cost": 2})
	var discounted_sid: int = protected_game.stack.back().sid
	_check(protected_game.counter_extra(printed, discounted_sid) == 2 and protected_game.stack_cost(protected_game.stack.back()) == 6, "preço pago diferente não altera o Ao Entrar")
	_check(protected_game.counter_extra(CardDB.card("feitico_indeferido"), discounted_sid) == -1, "anulação só de feitiço não pega Ao Entrar")
	protected_stack.push(0, "trigger", 0, "ilva_irma_dos_tigres", 0, "rapido", 0, false, {"trigger_as": "on_enter"})
	var dressed_sid: int = protected_game.stack.back().sid
	_check(protected_game.counter_extra(printed, dressed_sid) == -1, "rótulo visual não converte outro gatilho em Ao Entrar")
	var taxed := _game(6)
	var taxed_ilva := _give(taxed, 0, "ilva_irma_dos_tigres")
	var current := _give(taxed, 1, "contracorrente")
	taxed.play_card(0, taxed_ilva)
	var taxed_sid: int = taxed.stack.back().sid
	if taxed.priority != 1:
		taxed.pass_priority(taxed.priority)
	_check(not taxed.play_card(1, current, taxed_sid).is_empty(), "Contracorrente responde ao Ao Entrar")
	var taxed_events := _advance(taxed)
	_check(taxed.find_unit(taxed_ilva) != null and taxed.players[0]["board"].size() == 1 and taxed_events.any(func(e): return e.get("type") == "countered" and e.get("sid") == taxed_sid),
		"sem recurso para a taxa, só o Ao Entrar é anulado")
	var scope := _game(8)
	var unit := Card.new(scope._uid(), "sentinela_dorminhoca", 1, "board")
	unit.enter_board(false)
	scope.players[1]["board"].append(unit)
	var synthetic: Dictionary = CardDB.card("ilva_irma_dos_tigres").duplicate(true)
	synthetic["effects"] = [
		{"trigger":"on_enter", "action":"destroy", "target":"enemy_unit"},
		{"trigger":"on_attack", "action":"damage", "target":"all_enemy_units", "amount":1},
	]
	CardDB.data()["cards"]["counter_test_scope"] = synthetic
	scope.stack_system().push(0, "enter_trigger", 0, "counter_test_scope", unit.uid, "rapido")
	var scoped_sid: int = scope.stack.back().sid
	_check(scope.counter_extra(CardDB.card("intercessao"), scoped_sid) == 0, "Intercessão alcança Ao Entrar que destrói uma aliada")
	_check(scope.counter_extra(CardDB.card("quarentena_sagrada"), scoped_sid) == -1, "Ao Atacar em área da mesma carta não qualifica seu Ao Entrar")
	_check(scope.counter_extra(CardDB.card("muralha_cara_de_pedra"), scoped_sid) == 0, "Muralha alcança Ao Entrar que mira uma aliada")

	var small: Dictionary = synthetic.duplicate(true)
	small["cost"] = 2
	CardDB.data()["cards"]["counter_test_small_entry"] = small
	scope.stack_system().push(0, "enter_trigger", 0, "counter_test_small_entry", unit.uid, "rapido")
	var small_sid: int = scope.stack.back().sid
	for id in ["oferenda_ao_vazio", "esporos_de_emergencia", "tremor_de_contencao"]:
		var cd := CardDB.card(id)
		_check(scope.counter_extra(cd, small_sid) == -1 and not scope.card_targets(1, cd).has(small_sid), id + ": bloqueia até Ao Entrar barato")
		var effect := EffectRegistry.parse(cd.effects[0])
		effect.apply_to(EffectContext.new(scope, 1, "on_play"), small_sid)
		_check(not scope.stack_system().stack_item(small_sid).is_empty(), id + ": regra vale também durante a resolução")
	_check(scope.counter_extra(CardDB.card("atraso_de_voo"), small_sid) == 0 and scope.counter_extra(CardDB.card("atraso_de_voo"), scoped_sid) == -1,
		"Atraso de Voo aceita Ao Entrar até o custo impresso 2")
	scope.stack_system().push(0, "card", 0, "bola_de_fogo", unit.uid, "rapido", 0, false, {"paid_cost": 2})
	var simple_spell: int = scope.stack.back().sid
	for id in ["oferenda_ao_vazio", "esporos_de_emergencia", "tremor_de_contencao"]:
		_check(scope.counter_extra(CardDB.card(id), simple_spell) == 0, id + ": continua podendo anular feitiço")

	var remetente := CardDB.card("devolucao_ao_remetente")
	var muralha := CardDB.card("muralha_cara_de_pedra")
	_check(scope.counter_extra(remetente, small_sid) == -1 and not scope.card_targets(1, remetente).has(small_sid),
		"Devolução não pode mirar Ao Entrar que mira uma aliada")
	_check(scope.counter_extra(muralha, small_sid) == 0 and scope.card_targets(1, muralha).has(small_sid),
		"Muralha ainda pode mirar o mesmo Ao Entrar")
	_check(scope.counter_extra(remetente, simple_spell) == 0 and scope.card_targets(1, remetente).has(simple_spell),
		"Devolução continua podendo anular um feitiço que mira uma aliada")
	quit(1 if failures else 0)
