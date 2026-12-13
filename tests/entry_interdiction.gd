extends SceneTree

const SPELL := "veto_do_limiar"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func game() -> GameState:
	var g := GameState.new("agua", "fogo", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 1
	g.priority = 1
	g.auto_pass = [false, false]
	for p in 2:
		g.players[p].hand.clear()
		g.players[p].mana_sources = [true, true, true, true, true, true, true, true, true, true]
		g.players[p].battery = 0
		g._sync_mana(p)
	g.flush_events()
	return g

func hand(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "hand")
	g.players[p].hand.append(c)
	return c

func finish(g: GameState) -> Array:
	var events: Array = []
	for i in 14:
		if g.stack.is_empty() or g.phase not in ["main", "combat"]:
			break
		events.append_array(g.pass_priority(g.decider()))
	return events

func spent(events: Array, kind: String) -> bool:
	return events.any(func(e): return e.type == "entry_interdiction_spent" and e.kind == kind)

func _run() -> void:
	var db := CardDB.card(SPELL)
	check(db.cost == 5 and db.set == 3 and db.speed == "instantaneo" and db.essence == "fluxo" and not db.has("element"), "card metadata reflects request")
	check(CardDB.errors().filter(func(e): return SPELL in e).is_empty(), "card data is valid")
	var g := game()
	var creature := hand(g, 1, "eryon")
	var ward := hand(g, 0, SPELL)
	g.priority = 0 # an existing legal priority window before the next summon
	var made := g.play_card(0, ward.uid)
	check(g.stack.size() == 1 and g.stack.back().card_id == SPELL and g.players[0].entry_interdictions.is_empty()
		and made.any(func(e): return e.type == "stack_push" and e.item.card_id == SPELL),
		"Veto itself remains answerable before it arms")
	finish(g)
	check(g.players[0].entry_interdictions == [6] and g.priority == 1, "Veto resolves and is public before the next summon")
	var before: int = g.players[1].hand.size()
	var events := g.play_card(1, creature.uid)
	check(spent(events, "summon") and g.find_unit(creature.uid) == null and g.players[1].graveyard.has(creature)
		and g.players[1].hand.size() == before - 1 and g.players[0].entry_interdictions.is_empty(),
		"opponent's paid creature goes directly to graveyard without entering or drawing")
	check(not events.any(func(e): return e.type == "summon" or e.type == "stack_push" or e.type == "death"),
		"blocked invocation emits no entry, stack item or death")

	g = game()
	g.priority = 0
	var sudden := hand(g, 0, "aurelia_cabo_solto")
	g.players[0].battery = 2
	var old_orbs: int = g.players[0].momentum
	events = g.play_card(0, sudden.uid)
	check(g.find_unit(sudden.uid) == sudden and g.players[0].battery == 0 and g.players[0].momentum == old_orbs - 2
		and not events.any(func(e): return e.type == "stack_push" and e.item.kind in ["creature", "subito"]),
		"Súbito spends Bateria first and enters directly")

	g = game()
	events = g.cast_incarnation(1)
	check(g.players[1].board.any(func(c): return c.incarnation)
		and not events.any(func(e): return e.type == "stack_push" and e.item.kind == "creature"),
		"Encarnação also enters immediately from the Santuário")

	g = game()
	var entered := hand(g, 1, "eryon")
	g.play_card(1, entered.uid)
	check(g.find_unit(entered.uid) == entered and g.stack.size() == 1 and g.stack.back().kind == "enter_trigger",
		"an already-present creature may have an Ao Entrar waiting")
	ward = hand(g, 0, SPELL)
	g.pass_priority(1)
	g.play_card(0, ward.uid)
	before = g.players[1].hand.size()
	events = finish(g)
	check(spent(events, "enter") and g.find_unit(entered.uid) == entered and g.players[1].hand.size() == before,
		"answering an Ao Entrar keeps the creature on the board but stops its ability")

	g = game()
	g.arm_entry_interdiction(0, 6)
	var big := Card.new(g._uid(), "lorde_alwyn_severyn", 1)
	g._summon(1, big, false, 0, {}, false, -1, false, true)
	var ally := Card.new(g._uid(), "fagulha_bocejante", 0)
	g._summon(0, ally, false, 0)
	check(g.find_unit(big.uid) == big and g.find_unit(ally.uid) == ally and g.players[0].entry_interdictions == [6],
		"expensive and allied creatures do not spend the ward")
	var by_cost := {}
	for id in CardDB.data().cards:
		var cd := CardDB.card(id)
		if cd.type == "unit" and int(cd.cost) in [6, 7] and not cd.get("token", false):
			by_cost[int(cd.cost)] = id
	check(by_cost.has(6) and by_cost.has(7), "fixtures include printed cost 6 and 7")
	var seven := Card.new(g._uid(), by_cost[7], 1)
	g._summon(1, seven, false, 0, {}, false, -1, false, true)
	check(g.find_unit(seven.uid) == seven and g.players[0].entry_interdictions == [6],
		"cost 7 enters without spending the ward")
	var exact := Card.new(g._uid(), by_cost[6], 1)
	g._summon(1, exact, false, 0)
	check(g.players[1].graveyard.has(exact) and g.players[0].entry_interdictions.is_empty(),
		"six is inclusive; effect-based summons qualify by printed cost")
	var after := Card.new(g._uid(), "fagulha_bocejante", 1)
	g._summon(1, after, false, 0)
	check(g.find_unit(after.uid) == after, "one copy wards exactly one event")

	g = game()
	for i in 2:
		ward = hand(g, 1, SPELL)
		g.play_card(1, ward.uid)
		finish(g)
	check(g.players[1].entry_interdictions == [6, 6], "two copies cast during the caster's turn both arm")
	g._finish_turn()
	var remote := RemoteState.new("agua", "fogo")
	remote.apply_snapshot(JSON.parse_string(JSON.stringify(StateView.snapshot(g, 0))))
	check(g.active == 0 and remote.players[1].entry_interdictions == [6, 6], "both copies survive the opponent's turn start and the online snapshot")
	check(g.consume_entry_interdiction(0, "eryon", 999, "summon") and g.players[1].entry_interdictions == [6], "one occurrence spends one armed copy")
	g._finish_turn()
	events = g.flush_events()
	check(g.active == 1 and g.players[1].entry_interdictions.is_empty()
		and events.any(func(e): return e.type == "entry_interdiction_expired" and e.player == 1 and e.count == 1),
		"the remaining copy expires at its caster's turn start")
	remote.apply_snapshot(JSON.parse_string(JSON.stringify(StateView.snapshot(g, 0))))
	check(remote.players[1].entry_interdictions.is_empty(), "online snapshot removes expired wards")

	g = game()
	g.priority = 0
	ward = hand(g, 0, SPELL)
	g.play_card(0, ward.uid)
	finish(g)
	check(g.active == 1 and g.players[0].entry_interdictions == [6], "a copy cast on the opponent's turn remains armed on that turn")
	g._finish_turn()
	check(g.active == 0 and not g.consume_entry_interdiction(1, "eryon", 999, "summon"),
		"off-turn casting expires at the immediately following caster turn start")
	quit(failures)
