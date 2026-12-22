extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1

func _run() -> void:
	var game := GameState.new("fogo", "agua", 42)
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.phase = "main"
	game.step = "main1"
	game.priority = game.active
	game.auto_pass[0] = false
	game.auto_pass[1] = false
	game.flush_events()
	var stacker := game.stack_system()
	var caster := game.active
	var opponent := game.opponent(caster)
	stacker.push(caster, "card", game._uid(), "carga_acumulada", 0, "rapido", 0, false, {"virtual": true})
	var bottom_sid := int(game.stack[-1]["sid"])
	_check(game.priority == caster and not game.stack_passed, "new cast leaves priority with the caster")
	var pass_events: Array = game.pass_priority(caster)
	_check(not pass_events.is_empty() and game.priority == opponent and game.stack_passed, "first pass yields priority without resolving")
	stacker.push(opponent, "card", game._uid(), "carga_acumulada", 0, "instantaneo", 0, false, {"virtual": true})
	var top_sid := int(game.stack[-1]["sid"])
	_check(game.priority == opponent and not game.stack_passed and game.stack.size() == 2, "response resets consecutive passes and keeps its caster's priority")
	game.pass_priority(opponent)
	_check(game.stack.size() == 2 and game.priority == caster, "one consecutive pass cannot resolve the response")
	var events := game.pass_priority(caster)
	var resolve := events.filter(func(e): return e.get("type") == "resolve")
	_check(resolve.size() == 1 and int(resolve[0]["sid"]) == top_sid and game.stack.size() == 1, "two passes resolve only the most recent item")
	_check(game.priority == caster and not game.stack_passed, "active player receives priority again while the lower item waits")
	game.pass_priority(caster)
	events = game.pass_priority(opponent)
	resolve = events.filter(func(e): return e.get("type") == "resolve")
	_check(resolve.size() == 1 and int(resolve[0]["sid"]) == bottom_sid and game.stack.is_empty(), "next consecutive passes resolve the lower item")
	_check(game.priority == caster, "an empty main window returns priority to the active player")
	_test_trigger_order()
	_test_real_cards()
	_test_bob_resumes_turn()
	quit(1 if failures > 0 else 0)


func _test_trigger_order() -> void:
	var game := GameState.new("fogo", "agua", 42)
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.phase = "main"
	game.step = "main1"
	game.priority = game.active
	game.auto_pass[0] = false
	game.auto_pass[1] = false
	var active := game.active
	var other := game.opponent(active)
	var give_mana := EffectRegistry.parse_list([{"action": "gain_momentum", "amount": 1, "target": "none"}])
	game.queue_trigger(PendingTrigger.new(null, give_mana, EffectContext.new(game, other)))
	game.queue_trigger(PendingTrigger.new(null, give_mana, EffectContext.new(game, active)))
	game.flush_pending_to_stack()
	_check(game.stack.size() == 2 and game.stack[0]["player"] == active and game.stack[1]["player"] == other,
		"simultaneous triggers are stacked active player first, so the opponent's trigger resolves first")
	_check(game.priority == active and game.valid_targets(other, "enemy_stack").is_empty(),
		"both triggers can be answered, but normal counters cannot target them")
	game.pass_priority(active)
	game.pass_priority(other)
	_check(game.stack.size() == 1 and int(game.players[other]["temporary_mana"]) == 1 and int(game.players[active]["temporary_mana"]) == 0,
		"the opponent's trigger resolves before the active player's trigger")
	game.pass_priority(active)
	game.pass_priority(other)
	_check(game.stack.is_empty() and int(game.players[active]["temporary_mana"]) == 1, "the active player's trigger resolves after the next pair of passes")


func _test_real_cards() -> void:
	var game := GameState.new("fogo", "agua", 42)
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.phase = "main"
	game.step = "main1"
	game.priority = game.active
	game.auto_pass[0] = false
	game.auto_pass[1] = false
	var p := game.active
	var q := game.opponent(p)
	var quick := Card.new(game._uid(), "carga_acumulada", p, "hand")
	var quick_reply := Card.new(game._uid(), "carga_acumulada", q, "hand")
	# Descarga now costs 4; use explicit resources, not the opening-hand defaults.
	game.players[q]["mana_sources"] = [true, true]
	game.players[q]["temporary_mana"] = 0
	game.players[q]["battery"] = 2
	game._sync_mana(q)
	var instant_reply := Card.new(game._uid(), "descarga_de_ideias", q, "hand")
	game.players[p]["hand"].append(quick)
	game.players[q]["hand"].append(quick_reply)
	game.players[q]["hand"].append(instant_reply)
	_check(game.can_play(p, quick.uid), "Rápido is legal as the first item")
	game.play_card(p, quick.uid)
	game.pass_priority(p)
	_check(not game.can_play(q, quick_reply.uid), "Rápido cannot be used in response")
	_check(game.can_play(q, instant_reply.uid), "Instantâneo can respond when its caster has priority")
	game.play_card(q, instant_reply.uid, GameState.LEADER_UID[q])
	_check(game.stack.size() == 2 and game.stack[-1]["uid"] == instant_reply.uid and int(game.players[q]["battery"]) == 0,
		"Instantâneo goes above a real Rápido and spends its Battery first")
	game.pass_priority(q)
	game.pass_priority(p)
	game.pass_priority(p)
	game.pass_priority(q)
	var unit := Card.new(game._uid(), "druida_das_falhas", p, "hand")
	game.players[p]["hand"].append(unit)
	game.play_card(p, unit.uid)
	_check(game.find_unit(unit.uid) == unit and game.stack.size() == 1 and game.stack[-1]["kind"] == "enter_trigger",
		"a played creature enters immediately; only its Ao Entrar goes on the stack")
	game.pass_priority(p)
	_check(game.priority == q and game.can_cast_speed(q, "instantaneo"),
		"opponent can still respond to Ao Entrar after the creature enters")
	game.pass_priority(q)
	var plain_game := GameState.new("fogo", "agua", 42)
	plain_game.mulligan(0, [])
	plain_game.mulligan(1, [])
	plain_game.phase = "main"
	plain_game.step = "main1"
	plain_game.priority = plain_game.active
	plain_game.auto_pass = [false, false]
	var caster := plain_game.active
	plain_game.players[caster]["mana_sources"] = [true, true, true, true]
	plain_game._sync_mana(caster)
	var plain := Card.new(plain_game._uid(), "coveiro_bis", caster, "hand")
	plain_game.players[caster]["hand"].append(plain)
	plain_game.play_card(caster, plain.uid)
	_check(plain_game.find_unit(plain.uid) == plain and plain_game.stack.is_empty() and plain_game.priority == caster
		and not plain_game.summon_window, "a creature without Ao Entrar enters without an empty response window")


func _test_bob_resumes_turn() -> void:
	for step in ["upkeep", "draw"]:
		var g := GameState.new("fogo", "agua", 42)
		g.mulligan(0, [])
		g.mulligan(1, [])
		g.phase = "main"
		g.step = step
		g.active = 1
		g.priority = 1
		g.auto_pass = [false, false]
		var crystal := Card.new(g._uid(), "cristal_do_poder", 0, "hand")
		var oracle := Card.new(g._uid(), "oraculo_de_quartzo", 0, "hand")
		g.players[0]["hand"] = [crystal, oracle]
		var bob := Card.new(g._uid(), "bob_veyr", 1, "board")
		bob.enter_board(false)
		g.players[1]["board"].append(bob)
		bob.damage = 99
		g.check_state()
		g.stack_system().settle()
		_check(not g.stack.is_empty() and g.priority == 1, "Bob's death goes on the stack (" + step + ")")
		g.pass_priority(1)
		g.pass_priority(0)
		_check(g.phase == "search" and g.decider() == 1, "Bob's optional hand choice belongs to the AI (" + step + ")")
		var events := SimpleAI.step(g, 1)
		_check(not events.is_empty() and crystal.zone == "deck" and oracle.zone == "hand", "AI sends the Crystal to deck bottom (" + step + ")")
		_check(g.phase == "main" and g.stack.is_empty() and g.decider() == 1, "empty step returns priority to the turn player (" + step + ")")
		_check(not g.pass_priority(1).is_empty() and g.step != step, "turn continues instead of rejecting Pass (" + step + ")")
