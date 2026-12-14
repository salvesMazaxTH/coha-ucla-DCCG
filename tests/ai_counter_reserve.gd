extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func give(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "hand")
	g.players[p]["hand"].append(c)
	return c

func orbs(g: GameState, p: int, full: int, battery: int, temp := 0) -> void:
	var sources := []
	for i in full:
		sources.append(true)
	g.players[p]["mana_sources"] = sources
	g.players[p]["temporary_mana"] = temp
	g.players[p]["battery"] = battery
	g._sync_mana(p)

func setup(full: int, battery: int, foe_card := true) -> GameState:
	var g := GameState.new("fogo", "agua", 47)
	g.mulligan(0, [])
	g.mulligan(1, [])
	for p in 2:
		g.players[p]["hand"].clear()
		g.players[p]["ability_used"] = true
		g.players[p]["own_turns_started"] = 3
		g.players[p]["incarnation"]["in_zone"] = false
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.summon_window = false
	g.turn = 8
	orbs(g, 0, full, battery)
	orbs(g, 1, 4, 0)
	if foe_card:
		give(g, 1, "bola_de_fogo")
	g.flush_events()
	return g

func settle(g: GameState) -> Array:
	var events: Array = []
	for i in 24:
		if g.stack.is_empty():
			break
		events.append_array(g.pass_priority(g.priority))
	return events

func _run() -> void:
	var g := setup(5, 1)
	var denial := give(g, 0, "negacao_de_neraqa")
	var large := give(g, 0, "draco_asa_curta")
	var small := give(g, 0, "lobo_de_tapete")
	ck(SimpleAI._held_counter_cost(g, 0, []) == 3, "keeps the base cost of Neraqa")
	SimpleAI._try_play(g, 0)
	settle(g)
	ck(small.zone == "board" and large.zone == "hand" and denial.zone == "hand" and g.budget(0, true) >= 3, "plays the small body without tapping out for Draco")
	SimpleAI._try_play(g, 0)
	ck(large.zone == "hand", "next AI action still holds the answer instead of spending remaining orbs")

	g = setup(5, 3)
	orbs(g, 1, 3, 0)
	denial = give(g, 0, "negacao_de_neraqa")
	large = give(g, 0, "draco_asa_curta")
	SimpleAI._try_play(g, 0)
	settle(g)
	ck(large.zone == "board" and int(g.players[0]["battery"]) == 3, "plays the full five-cost unit when Battery alone covers the counter")

	g = setup(2, 1)
	denial = give(g, 0, "negacao_de_neraqa")
	orbs(g, 0, 2, 1, 3)
	ck(not SimpleAI._keeps_counter(g, 0, 3, 1) and g.budget(0, true) == 6, "temporary orbs do not masquerade as a reserve for the opposing turn")
	g.players[0]["hand"].clear()
	give(g, 0, "oferenda_ao_vazio")
	ck(SimpleAI._held_counter_cost(g, 0, []) == 0, "Oferenda without a creature to sacrifice doesn't freeze resources")

	g = setup(5, 0, false)
	denial = give(g, 0, "negacao_de_neraqa")
	large = give(g, 0, "draco_asa_curta")
	ck(SimpleAI._held_counter_cost(g, 0, []) == 0, "no need to hold against an empty opposing hand")
	SimpleAI._try_play(g, 0)
	ck(large.zone != "hand", "normal board development with no reserve")

	g = setup(5, 0)
	denial = give(g, 0, "negacao_de_neraqa")
	large = give(g, 0, "draco_asa_curta")
	var threat := Card.new(g._uid(), "draco_asa_curta", 1, "board")
	threat.enter_board(false)
	threat.sick = false
	g.players[1]["board"].append(threat)
	g.players[0]["leader_hp"] = 4
	SimpleAI._try_play(g, 0)
	settle(g)
	ck(large.zone == "board" and g.budget(0, true) < 3, "breaks reserve to put a blocker in front of board lethal")

	g = setup(5, 0)
	denial = give(g, 0, "negacao_de_neraqa")
	large = give(g, 0, "draco_asa_curta")
	g.players[1]["leader_hp"] = 5
	SimpleAI._try_play(g, 0)
	settle(g)
	ck(large.zone == "board", "breaks reserve to establish an uncontested closing threat")

	g = setup(2, 1)
	denial = give(g, 0, "negacao_de_neraqa")
	var lethal_burn := give(g, 0, "bola_de_fogo")
	g.players[1]["leader_hp"] = 3
	SimpleAI._try_play(g, 0)
	settle(g)
	ck(lethal_burn.zone != "hand" and int(g.players[1]["leader_hp"]) <= 0, "spends the counter reserve on immediate lethal")

	g = setup(6, 2)
	orbs(g, 1, 7, 0)
	denial = give(g, 0, "negacao_de_neraqa")
	ck(SimpleAI._held_counter_cost(g, 0, []) == 5, "keeps Neraqa kicker versus large spells when room remains to develop")
	ck(SimpleAI._held_counter_cost(g, 0, ["negacao_de_neraqa"]) == 0, "script-held cards do not reserve AI resources")

	g = setup(2, 1)
	denial = give(g, 0, "negacao_de_neraqa")
	g.active = 1
	g.priority = 1
	var fireball: Card = g.players[1]["hand"][0]
	var cast := g.play_card(1, fireball.uid, GameState.LEADER_UID[0])
	ck(not cast.is_empty() and not g.stack.is_empty() and g.priority == 0, "real opposing cast offers a response window")
	var reply := SimpleAI._try_play(g, 0)
	var result := settle(g)
	result.append_array(reply)
	ck(not reply.is_empty() and denial.zone != "hand" and result.any(func(e): return e.get("type") == "countered" and e.get("card_id") == "bola_de_fogo"), "spends the saved Battery and orbs on the legal counter")

	quit(failures)
