extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func put(g: GameState, p: int, card_id: String, over := {}) -> Card:
	var card := Card.new(g._uid(), card_id, p, "board")
	card.enter_board(false, over)
	g.players[p]["board"].append(card)
	return card

func _run() -> void:
	for id in CardDB.data()["cards"]:
		var cd := CardDB.card(id)
		if cd.get("token", false):
			check(int(cd.cost) == 0, "%s has zero base cost" % id)
	check(int(CardDB.card("tesouro").activated.cost) == 1, "Treasure activation cost unchanged")
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.stack.clear()
	g.summon_window = false
	g.players[0]["mana_sources"] = [true, true, true]
	g.players[0]["momentum"] = 3
	var marta := put(g, 0, "dona_marta_a_morte")
	var ordinary := put(g, 0, "inquilino_da_noite")
	var original := put(g, 0, "draco_asa_curta")
	original.cost_mod = -3
	var effect := EffectRegistry.parse({"action": "summon_copy", "target": "ally_unit", "suppress_on_enter": true})
	effect.apply(EffectContext.new(g, 0), original.uid)
	var copy: Card = g.players[0]["board"].back()
	check(copy != original and copy.is_token() and int(copy.data().cost) == 5, "copy of a discounted (5) card has base cost (5)")
	check(int(CardDB.card_for(copy.card_id, {"over": copy.over}).cost) == 5, "UI and engine read the same copied cost")
	var copy_again: Card
	effect.apply(EffectContext.new(g, 0), ordinary.uid)
	copy_again = g.players[0]["board"].back()
	check(copy_again != ordinary and copy_again.is_token() and int(copy_again.data().cost) == 0, "copy of a zero-cost token stays zero")
	var dynamic := put(g, 0, "draco_asa_curta", {"token": true})
	check(int(dynamic.data().cost) == 0, "ordinary dynamic token with a catalog identity costs zero")
	check(CardFilter.matches_instance(dynamic, {"max_cost": 0}), "normal cost filters see the instance value")
	var cheap := put(g, 1, "lobo_de_tapete")
	var expensive := put(g, 1, "lobo_do_ultimo_portao")
	check(g.activation_targets_for_payer(0, marta.uid, ordinary.uid) == [cheap.uid], "Marta can destroy at most (1) with an ordinary token")
	check(g.activation_targets_for_payer(0, marta.uid, copy.uid).has(expensive.uid), "Marta can destroy a (6) enemy with a (5) token copy")
	g.activate(0, marta.uid, cheap.uid, ordinary.uid)
	check(ordinary.zone != "board" and g.stack.size() == 1, "Marta really pays with an ordinary token")
	for i in 20:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	check(cheap.zone != "board", "Marta's removal resolves after token payment")
	g.transform_into(copy, "lobo_de_tapete", false)
	check(copy.is_token() and int(copy.data().cost) == 5, "copied base cost survives in-place transformation")
	g.transform_into(dynamic, "lobo_de_tapete", false)
	check(dynamic.is_token() and int(dynamic.data().cost) == 0, "ordinary token remains zero across transformation")
	quit(1 if failures else 0)
