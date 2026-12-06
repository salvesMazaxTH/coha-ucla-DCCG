extends SceneTree

const ID := "bruno"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	var d := CardDB.card(ID)
	_check(CardDB.errors().is_empty(), "catalog validates: %s" % [CardDB.errors()])
	_check(d.cost == 3 and d.atk == 3 and d.hp == 2 and d.art == "fluxo/bruno.webp", "3/2 for 3, original art")
	for take_card in [true, false]:
		var g := GameState.new("fogo", "agua", 193)
		g.mulligan(0, [])
		g.mulligan(1, [])
		g.phase = "main"
		g.step = "main1"
		g.window = ""
		g.summon_window = false
		g.stack.clear()
		var p := g.active
		var q := g.opponent(p)
		g.players[p].deck.clear()
		var ice := Card.new(g._uid(), "estilhaco_gelido", p, "deck")
		var other := Card.new(g._uid(), "frenesi_escarlate", p, "deck")
		var not_spell := Card.new(g._uid(), ID, p, "deck")
		g.players[p].deck.append_array([ice, other, not_spell])
		var level: int = g.players[p].snowball
		var bruno := Card.new(g._uid(), ID, p)
		g._summon(p, bruno, false, 0, {}, true, -1, true)
		_drain(g)
		var found: Array = g.pending_search.get("cards", [])
		_check(g.phase == "search" and found.size() == 1 and found[0].uid == ice.uid and g.players[p].snowball == level,
			"ETB finds only Ice spells and does not raise Snowball")
		g.choose_search(p, ice.uid if take_card else 0)
		_check(g.phase != "search" and (ice in g.players[p].hand) == take_card, "search may be accepted or declined")
		if not take_card:
			continue

		var ally := _place(g, p, "leone_daverio")
		var enemy := _place(g, q, "leone_daverio")
		_freeze(g, p, ally, 1)
		_drain(g)
		_check(g.phase != "effect_choice" and ally.damage == 0, "friendly freeze does not trigger")
		_freeze(g, p, enemy, 3)
		_drain(g)
		_check(enemy.frozen == 3 and g.phase == "effect_choice" and g.decider() == p, "one choice for 3 markers at once")
		_check(g.choose_effect_option(q, 0).is_empty(), "opponent cannot accept Bruno's damage")
		g.choose_effect_option(p, 1)
		_drain(g)
		_check(g.phase != "effect_choice" and enemy.damage == 0, "declining does nothing and gives no duplicate choice")
		_freeze(g, p, enemy, 2)
		_drain(g)
		_check(g.phase == "effect_choice", "another batch on the same enemy triggers again")
		g.choose_effect_option(p, 0)
		_drain(g)
		_check(enemy.damage == 2 and ally.damage == 0 and g.phase != "effect_choice", "acceptance hits that enemy once for 2")
	var mandatory := GameState.new("fogo", "agua", 41)
	mandatory.mulligan(0, [])
	mandatory.mulligan(1, [])
	var owner := mandatory.active
	mandatory.phase = "main"
	var known := Card.new(mandatory._uid(), "estilhaco_gelido", owner, "deck")
	mandatory.players[owner].deck.append(known)
	mandatory._begin_search(owner, {"card_ids": ["estilhaco_gelido"]}, 0)
	mandatory.choose_search(owner, 0)
	_check(mandatory.phase == "search", "ordinary deck searches still cannot decline an eligible card")
	mandatory.choose_search(owner, known.uid)
	quit(1 if failures else 0)

func _place(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	g.players[p].board.append(c)
	return c

func _freeze(g: GameState, p: int, c: Card, amount: int) -> void:
	var e := FreezeEffect.new()
	e.setup({"action": "freeze", "target": "enemy_unit", "amount": amount})
	e.apply(EffectContext.new(g, p), c.uid)
	g.check_state()

func _drain(g: GameState) -> void:
	for i in 32:
		if g.stack.is_empty() or g.phase in ["search", "effect_choice"]:
			break
		g.pass_priority(g.priority)
