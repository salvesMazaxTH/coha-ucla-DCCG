extends SceneTree
## Focused port contract: actual UCLA2 declaration, blocker accounting, priority and damage.

var failures := 0

func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1


func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	# Choose a Leader without automatic triggers so these windows start empty.
	for player in g.players:
		player["leader_id"] = "mali_magarc"
	return g


func _unit(g: GameState, id: String, p: int, power: int, health: int, tags: Array) -> Card:
	CardDB.data()["cards"][id] = {"name": id, "type": "unit", "atk": power, "hp": health,
		"keywords": tags, "effects": [], "cost": 1, "rarity": "uncommon", "essence": "neutra"}
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c


func _declare(g: GameState, attack: Array[Card]) -> bool:
	var active := g.active
	var second := g.opponent(active)
	var c := g.combat_system()
	c.start_combat(active)
	var s := g.stack_system()
	_check(g.window == "pre_combat" and g.priority == active, "início de combate dá iniciativa ao ativo")
	s.pass_once()
	_check(g.window == "pre_combat" and g.priority == second, "primeiro passe de pré-combate troca prioridade")
	s.pass_once()
	_check(g.window == "attacks" and g.priority == active, "dois passes chegam à declaração")
	for attacker in attack:
		if not c.toggle_attacker(active, attacker.uid):
			return false
	if not c.declare_attackers(active):
		return false
	_check(c.declared_attackers.size() == attack.size() and g.priority == active and g.window == "attackers_response",
		"declaração simultânea e janela de resposta")
	s.pass_once()
	_check(g.window == "attackers_response" and g.priority == second, "resposta após declarar passa ao defensor")
	s.pass_once()
	return g.window == "blockers" and g.priority == second


func _empty_blocks_autopass() -> void:
	for mode: String in ["empty", "manual", "rapido", "instantaneo", "lento", "one_small", "pair"]:
		var g := _game()
		var p := g.active
		var q := g.opponent(p)
		g.players[p].hand.clear()
		g.players[q].hand.clear()
		g.players[q]["mana_sources"] = [true, true]
		g._sync_mana(q)
		var attacker := _unit(g, "auto_block_attacker", p, 5, 5, ["intimidacao"])
		if mode in ["one_small", "pair"]:
			_unit(g, "auto_block_small", q, 2, 2, [])
		if mode == "pair":
			_unit(g, "auto_block_second", q, 2, 2, [])
		if mode in ["rapido", "instantaneo", "lento"]:
			var id := "auto_block_spell"
			CardDB.data()["cards"][id] = {"name": id, "type": "spell", "speed": mode,
				"cost": 1, "effects": [], "essence": "neutra"}
			g.players[q].hand.append(Card.new(g._uid(), id, q, "hand"))
		_check(_declare(g, [attacker]), "past attack responses: " + mode)
		g.auto_pass[p] = false
		g.auto_pass[q] = mode != "manual"
		g.stack_system().settle()
		var skip := mode in ["empty", "one_small", "lento"]
		_check(g.window == ("blockers_response" if skip else "blockers"), "empty-block auto-pass: " + mode)


func _intimidation_and_damage() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var active := _unit(g, "port_intimidation", p, 7, 6, ["intimidacao", "sobrepujanca"])
	var blocker_a := _unit(g, "port_block_a", q, 2, 2, [])
	var blocker_b := _unit(g, "port_block_b", q, 2, 3, [])
	var c := g.combat_system()
	_check(_declare(g, [active]), "declaração abre bloqueio para o dono certo")
	var mana := g.budget(q, true)
	_check(c.assign_blocker(q, active.uid, blocker_b.uid) and not c.confirm_blockers(q),
		"Intimidação rejeita só 2 de Ataque somado, mesmo sendo possível selecionar")
	_check(c.assign_blocker(q, active.uid, blocker_a.uid) and c.confirm_blockers(q),
		"Intimidação permite dois bloqueadores que somam 4")
	_check(not blocker_a.exhausted and not blocker_b.exhausted and mana == g.budget(q, true),
		"bloqueio não vira unidade nem consome mana")
	_check(c.blocker_order_for(active.uid) == [blocker_b.uid, blocker_a.uid],
		"a ordem segue a declaração do defensor, não a posição em campo")
	var s := g.stack_system()
	_check(g.window == "blockers_response" and g.priority == p, "abre resposta após declarar bloqueadores")
	s.pass_once()
	_check(g.window == "blockers_response" and g.priority == q, "defensor recebe prioridade após bloqueio")
	s.pass_once()
	_check(g.window == "damage_assignment" and c.damage_assignments_are_legal(), "abre distribuição confirmável")
	_check(c.adjust_damage_assignment(p, active.uid, blocker_b.uid, -1) and not c.damage_assignments_are_legal(),
		"não deixa atingir o próximo antes de atribuir letal ao primeiro")
	_check(c.reset_damage_assignment(p), "restaura distribuição padrão")
	var life := int(g.players[q].leader_hp)
	_check(c.confirm_damage_assignments(p), "confirma o dano")
	_check(int(g.players[q].leader_hp) == life - 2 and active.damage == 4 and g.window == "end_combat",
		"Sobrepujança fere líder; Intimidação não impede o revide dos bloqueadores válidos")
	s.pass_once()
	_check(g.window == "end_combat" and g.priority == q, "ainda há resposta após o dano")
	s.pass_once()
	_check(g.phase == "main" and g.step == "main2" and g.priority == p and c.declared_attackers.is_empty(),
		"dois passes no fim abrem a segunda fase principal")


func _provocation_and_reach() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var air := _unit(g, "port_air", p, 3, 5, ["voo", "intimidacao"])
	var land := _unit(g, "port_land", p, 3, 5, ["obsessao"])
	var taunt := _unit(g, "port_taunt", q, 2, 5, ["provocacao"])
	var other_taunt := _unit(g, "port_taunt_next", q, 2, 5, ["provocacao"])
	var ordinary := _unit(g, "port_ordinary", q, 2, 5, [])
	var obsessive_defender := _unit(g, "port_obsessive_defender", q, 9, 5, ["obsessao"])
	var wary := _unit(g, "port_wary_blocker", q, 2, 5, ["prudencia", "longo_alcance"])
	var c := g.combat_system()
	_check(_declare(g, [air, land]), "atacantes múltiplos abrem o mesmo bloqueio")
	_check(c.block_assignments.get(air.uid) == [taunt.uid] and c.block_assignments.get(land.uid) == [taunt.uid],
		"Provocação mais antiga intercepta ambos, inclusive Voo")
	_check(c.oldest_ready_provocation(q) != other_taunt, "Provocação mais nova espera")
	_check(c.intimidation_shortfall(air, [taunt]) == 0, "Provocação automática ignora o limiar de Intimidação")
	_check(not c.unassign_blocker(q, taunt.uid, air.uid), "bloqueio obrigatório não pode ser desfeito")
	_check(not c.assign_blocker(q, air.uid, ordinary.uid), "bloqueador terrestre comum não alcança Voo")
	_check(not c.assign_blocker(q, land.uid, obsessive_defender.uid), "Obsessão impede bloquear mesmo desvirada e com Ataque alto")
	_check(c.assign_blocker(q, air.uid, wary.uid) and not c.assign_blocker(q, land.uid, wary.uid),
		"Prudencia com Longo Alcance bloqueia Voo, mas nao um segundo atacante")


func _obsession_only_attacks() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var obsessive := _unit(g, "port_obsessive_attack", p, 3, 4, ["obsessao"])
	var defender := _unit(g, "port_untapped_defender", q, 4, 4, [])
	var c := g.combat_system()
	_check(c.attack_targets(obsessive) == [GameState.LEADER_UID[q]], "Obsessão declara ataque ao Líder, não a unidades")
	_check(_declare(g, [obsessive]), "Obsessão ataca normalmente")
	_check(c.block_candidates_for(obsessive.uid, q).has(defender.uid),
		"Obsessão não impede que o adversário escolha bloqueá-la")
	var lp := int(g.players[q].leader_hp)
	c.confirm_blockers(q)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(c.damage_dealt and int(g.players[q].leader_hp) == lp - 3, "Obsessão sem bloqueio acerta o Líder")


func _existing_unit(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c


func _resolve_items(g: GameState) -> void:
	for i in range(24):
		if g.stack.is_empty():
			break
		g.stack_system().pass_once()


func _legacy_pair_triggers() -> void:
	for defending in [true, false]:
		var g := _game()
		var p := g.active
		var q := g.opponent(p)
		var hikari := _existing_unit(g, "hikari", q if defending else p)
		var enemy := _unit(g, "port_hikari_enemy", p if defending else q, 2, 6, [])
		var attacker := enemy if defending else hikari
		var blocker := hikari if defending else enemy
		var c := g.combat_system()
		_check(_declare(g, [attacker]), "Hikari fixture ready to block")
		_check(c.assign_blocker(q, attacker.uid, blocker.uid) and c.confirm_blockers(q), "Hikari combat uses an actual block pair")
		_resolve_items(g)
		var holder: Dictionary = g.players[hikari.owner]
		_check(holder.board.any(func(unit): return unit.card_id == "hikari_dummy"), "Hikari created a decoy for the real combat pair")
		_check(g.window == "blockers_response", "Hikari remains in blocker response after her trigger")
		g.stack_system().pass_once()
		g.stack_system().pass_once()
		_check(c.damage_dealt and hikari.damage == 0, "Hikari's decoy intercepts the intended blow")
		_check(holder.graveyard.any(func(unit): return unit.card_id == "hikari_dummy")
			or not holder.board.any(func(unit): return unit.card_id == "hikari_dummy"), "the decoy absorbed lethal damage")


func _baron_extra() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var baron := _existing_unit(g, "barao_estrondoso", p)
	g.gain_momentum(p, 9)
	g.players[q].leader_hp = 200
	var c := g.combat_system()
	c.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	c.toggle_attacker(p, baron.uid)
	c.declare_attackers(p)
	_resolve_items(g)
	_check(c.auto_attack_queue == [baron.uid], "Barão has exactly one authored extra attack, after its trigger resolves")
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	c.confirm_blockers(q)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(c.damage_dealt and int(g.players[q].leader_hp) == 156, "Barão resolves extra and ordinary strike before post-damage priority")
	_resolve_items(g)
	_check(g.budget(p, false) == 0 and int(g.players[p].battery) > 0, "Barão spends orbs after the two hits, not Battery")


func _resolve_basic_combat(g: GameState) -> void:
	var c := g.combat_system()
	c.confirm_blockers(g.opponent(g.active))
	g.stack_system().pass_once()
	g.stack_system().pass_once()


func _strike_timing() -> void:
	for speed in [1, 0]:
		var g := _game()
		var p := g.active
		var q := g.opponent(p)
		var quick := _unit(g, "port_quick", p, 4, 4, [])
		quick.rapidez = speed
		var slow := _unit(g, "port_slow", q, 4, 4, [])
		var c := g.combat_system()
		_check(_declare(g, [quick]), "declaração para testar ordem de Rapidez")
		c.assign_blocker(q, quick.uid, slow.uid)
		_resolve_basic_combat(g)
		_check(g.find_unit(slow.uid) == null and (g.find_unit(quick.uid) != null) == (speed > 0),
			"Rapidez maior evita revide letal; Rapidez igual troca golpes simultâneos")
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var double := _unit(g, "port_double", p, 2, 8, ["ataque_duplo"])
	var blocker := _unit(g, "port_normal", q, 2, 8, [])
	var c := g.combat_system()
	_check(_declare(g, [double]), "declaração para testar Ataque Duplo")
	c.assign_blocker(q, double.uid, blocker.uid)
	_resolve_basic_combat(g)
	_check(double.damage == 4 and blocker.damage == 4, "Ataque Duplo faz uma segunda troca completa")


func _provocation_relay() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var a := _unit(g, "port_relay_attack_a", p, 2, 5, [])
	var b := _unit(g, "port_relay_attack_b", p, 2, 5, [])
	var c := _unit(g, "port_relay_attack_c", p, 2, 5, [])
	var first := _unit(g, "port_relay_taunt_a", q, 1, 1, ["provocacao"])
	var second := _unit(g, "port_relay_taunt_b", q, 1, 1, ["provocacao"])
	_check(_declare(g, [a, b, c]), "declaração para testar interceptação sequencial")
	var hp := int(g.players[q].leader_hp)
	_resolve_basic_combat(g)
	_check(g.find_unit(first.uid) == null and g.find_unit(second.uid) == null
		and a.damage == 1 and b.damage == 1 and c.damage == 0 and int(g.players[q].leader_hp) == hp - 2,
		"Provocação passa à próxima viva após cada golpe letal, sem revide do interceptor abatido")


func _provocation_response_replacements() -> void:
	for removal in ["tapped", "frozen", "stunned", "dead"]:
		var g := _game()
		var p := g.active
		var q := g.opponent(p)
		var attacker := _unit(g, "port_response_atk", p, 5, 8, [])
		var old := _unit(g, "port_response_old", q, 2, 6, ["provocacao"])
		var replacement := _unit(g, "port_response_new", q, 3, 7, ["provocacao"])
		var c := g.combat_system()
		_check(_declare(g, [attacker]) and c.block_assignments.get(attacker.uid) == [old.uid],
			"Provocação: o interceptor mais antigo começa atribuído")
		c.confirm_blockers(q)
		match removal:
			"tapped":
				old.exhausted = true
			"frozen":
				old.frozen = 1
			"stunned":
				old.stunned = 1
			"dead":
				old.damage = old.hp_total()
				g.check_state()
		g.stack_system().pass_once()
		g.stack_system().pass_once()
		var ordered := c.blocker_order_for(attacker.uid)
		var holds: bool = removal == "stunned"
		var expected := old if holds else replacement
		_check(not ordered.is_empty() and ordered[0] == expected.uid, "Provocacao: interceptor correto apos %s" % removal)
		if g.window == "damage_assignment":
			c.confirm_damage_assignments(p)
		_check(c.damage_dealt and expected.damage == 5 and attacker.damage == (2 if holds else 3),
			"Provocacao: apenas o interceptor esperado participa da troca apos %s" % removal)


func _jack_veyr_does_not_chain_provocation() -> void:
	for prestunned in [false, true]:
		var g := _game()
		var p := g.active
		var q := g.opponent(p)
		var jack := _existing_unit(g, "jack_veyr", p)
		var front := _unit(g, "jack_wall_first", q, 2, 7, ["provocacao"])
		var back := _unit(g, "jack_wall_second", q, 3, 7, ["provocacao"])
		if prestunned:
			front.add_stunned()
		var expected := back if prestunned else front
		var unused := front if prestunned else back
		var life := int(g.players[q].leader_hp)
		var c := g.combat_system()
		_check(_declare(g, [jack]) and c.block_assignments.get(jack.uid) == [expected.uid], "Jack: only ready Provocacao is selected at declaration")
		_check(c.confirm_blockers(q), "Jack: defender confirms the forced block")
		for i in range(36):
			if g.window == "end_combat":
				break
			if g.window == "damage_assignment" and g.stack.is_empty():
				c.confirm_damage_assignments(p)
			else:
				g.stack_system().pass_once()
		_check(c.damage_dealt and int(g.players[q].leader_hp) == life, "Jack: confirmed block prevents player damage")
		_check(expected.stunned == 1 and expected.damage == 6 and unused.damage == 0 and unused.stunned == (1 if prestunned else 0),
			"Jack: only the actual blocker takes the stun, 2 trigger damage and 4 combat damage")


func _provocation_additional_blockers() -> void:
	for blocker_count in [1, 2]:
		var g := _game()
		var p := g.active
		var q := g.opponent(p)
		var attacker := _unit(g, "port_overflow_attack", p, 8, 10, ["sobrepujanca"])
		var taunt := _unit(g, "port_overflow_taunt", q, 1, 3, ["provocacao"])
		var extra := _unit(g, "port_overflow_extra", q, 2, 3, [])
		var c := g.combat_system()
		_check(_declare(g, [attacker]), "Combat opens the blockers window")
		_check(taunt.uid in c.block_assignments.get(attacker.uid, []), "Provocation still intercepts automatically")
		_check(c.attack_tramples(attacker), "Provocation does not disable trample")
		var expected := {taunt.uid: 3}
		if blocker_count == 2:
			_check(c.assign_blocker(q, attacker.uid, extra.uid), "Voluntary blockers may join Provocation")
			expected[extra.uid] = 3
		var hp := int(g.players[q].leader_hp)
		_resolve_basic_combat(g)
		_check(c.damage_assignments.get(attacker.uid) == expected, "Assign lethal damage to all blockers first")
		c.confirm_damage_assignments(p)
		_check(int(g.players[q].leader_hp) == hp - (8 - 3 * blocker_count),
			"Leader takes only damage left over after %d blocker(s)" % blocker_count)
		_check(attacker.damage == (1 if blocker_count == 1 else 3) and g.find_unit(taunt.uid) == null,
			"Blocking, retaliation and lethal damage still resolve normally")


func _prudencia_only_blocks() -> void:
	var g := _game()
	var p := g.active
	var c := g.combat_system()
	var ready := _unit(g, "port_ready_attack", p, 2, 4, [])
	for id in ["mefi_urdim", "cryo_hulglack", "tharox", "anciao_do_primeiro_bosque"]:
		var unit := _existing_unit(g, id, p)
		_check(g.has_kw(unit, "prudencia") and not g.can_attack(unit) and c.unit_can_block(unit),
			id + " tem Prudencia: bloqueia, mas nao ataca")
	_check(not CardDB.data()["keywords"].has("guardiao"), "a keyword Guardiao saiu do catalogo")
	c.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(c.select_all_attackers(p) and c.selected_attackers == [ready.uid],
		"Escolher Todos nao inclui criaturas com Prudencia")


func _grand_test_game(format: String) -> GameState:
	var id := "test_port_grand:" + format
	DeckDB._custom_decks[id] = {"name": "Test", "format": format,
		"leader": CardDB.LEADERLESS_ID, "commander": "aren_marevoth", "cards": {"labareda": 20}}
	var g := GameState.new(id, id, 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	return g


func _grand_commander_damage() -> void:
	var regular := _grand_test_game(DeckDB.COMMANDER_FORMAT)
	_check(regular.players[0].leader_hp == 25 and regular.players[0].leader_max == 25,
		"Comandante comum conserva 25 de Vida")
	var regular_commander := _existing_unit(regular, "aren_marevoth", regular.active)
	regular_commander.incarnation = true
	var other := regular.opponent(regular.active)
	regular.deal_combat_damage(GameState.LEADER_UID[other], 18, regular_commander)
	regular.check_leaders()
	_check(regular.phase != "over" and int(regular.players[other].commander_combat_damage) == 0,
		"Comandante comum não perde com 18 de dano de Comandante")
	var grand := _grand_test_game(DeckDB.GRAND_COMMANDER_FORMAT)
	var p := grand.active
	var q := grand.opponent(p)
	var uid: int = GameState.LEADER_UID[q]
	_check(grand.players[q].leader_hp == 35 and grand.players[q].leader_max == 35,
		"Grande Comandante abre com 35 de Vida e limite de 18 de dano de Comandante")
	var original := _unit(grand, "port_renamed_commander", p, 12, 5, [])
	original.incarnation = true
	grand.deal_damage(uid, 1, original)
	var wrong := _unit(grand, "port_off_name", p, 1, 5, [])
	CardDB.card(wrong.card_id)["name"] = String(CardDB.card("aren_marevoth")["name"]) + "."
	grand.deal_combat_damage(uid, 1, wrong)
	_check(int(grand.players[q].commander_combat_damage) == 0,
		"Dano de habilidade e nome quase igual não contam")
	_check(_declare(grand, [original]), "Comandante original transformado declara combate")
	_resolve_basic_combat(grand)
	_check(int(grand.players[q].commander_combat_damage) == 12 and grand.phase != "over",
		"Golpe verdadeiro do original transformado soma 12")
	grand.players[p].board.erase(original)
	var clone := _unit(grand, "port_same_name_clone", p, 6, 5, [])
	CardDB.card(clone.card_id)["name"] = CardDB.card("aren_marevoth")["name"]
	grand.phase = "main"
	grand.step = "main1"
	grand.window = ""
	_check(_declare(grand, [clone]), "Cópia com o mesmo nome impresso declara combate")
	_resolve_basic_combat(grand)
	_check(int(grand.players[q].commander_combat_damage) == 18 and grand.players[q].leader_hp == 15
		and grand.phase == "over" and grand.winner == p, "12 + 6 causam derrota mesmo restando Vida")
	var state := JSON.parse_string(JSON.stringify(StateView.snapshot(grand, q))) as Dictionary
	_check(int(state.players[q].commander_combat_damage) == 18 and state.players[q].deck_format == DeckDB.GRAND_COMMANDER_FORMAT
		and int(state.winner) == p, "Estado online transmite o total e o resultado de Grande Comandante")
	var remote := RemoteState.new()
	remote.apply_snapshot(state)
	_check(remote.commander_damage_defeat(q) and remote.commander_damage_limit(q) == 18,
		"Cliente reconstrói o contador e o motivo de derrota pelo snapshot")


func _artifact_cast_is_uncounterable() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	g.priority = p
	g.players[p]["momentum"] = 9
	g.players[q]["momentum"] = 9
	g.players[p]["hand"].clear()
	g.players[q]["hand"].clear()
	var cast := Card.new(g._uid(), "moedor_de_sucata", p, "hand")
	var negate := Card.new(g._uid(), "negacao_de_neraqa", q, "hand")
	var instant := Card.new(g._uid(), "labareda", q, "hand")
	g.players[p]["hand"].append(cast)
	g.players[q]["hand"].append_array([negate, instant])
	_unit(g, "counter_witness", q, 2, 3, [])
	g.play_card(p, cast.uid, 0)
	_check(not g.stack.is_empty(), "Moedor ainda permite outras respostas")
	if not g.stack.is_empty():
		var sid := int(g.stack[0]["sid"])
		_check(not g.card_targets(q, negate.data()).has(sid) and not g.can_play(q, negate.uid), "Negacao nao pode mirar o Moedor")
		g._counter(q, sid)
		_check(not g.stack_system().stack_item(sid).is_empty(), "Moedor resiste a anulacao direta pelo motor")
		for i in 5:
			if g.stack.is_empty():
				break
			g.pass_priority(g.decider())
	_check(g.find_relic(cast.uid) != null, "Moedor entra na area de artefatos")

	var spell := Card.new(g._uid(), "bola_de_fogo", p, "hand")
	g.players[p]["hand"].append(spell)
	g.play_card(p, spell.uid, GameState.LEADER_UID[q])
	_check(not g.stack.is_empty() and g.can_play(q, negate.uid), "Negacao ainda pode anular Bola de Fogo")
	if not g.stack.is_empty() and g.can_play(q, negate.uid):
		var hp: int = g.players[q]["leader_hp"]
		g.play_card(q, negate.uid, int(g.stack[0]["sid"]))
		for i in 5:
			if g.stack.is_empty():
				break
			g.pass_priority(g.decider())
		_check(g.stack.is_empty() and g.players[q]["leader_hp"] == hp, "Bola de Fogo anulada nao causa dano")


func _run() -> void:
	_artifact_cast_is_uncounterable()
	_prudencia_only_blocks()
	_empty_blocks_autopass()
	_intimidation_and_damage()
	_provocation_and_reach()
	_obsession_only_attacks()
	_legacy_pair_triggers()
	_baron_extra()
	_strike_timing()
	_provocation_relay()
	_provocation_response_replacements()
	_jack_veyr_does_not_chain_provocation()
	_provocation_additional_blockers()
	_grand_commander_damage()
	quit(1 if failures else 0)
