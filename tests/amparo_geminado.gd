extends SceneTree

var failures := 0
const ID := "amparo_geminado"

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func setup() -> GameState:
	var g := GameState.new("fogo", "agua", 918)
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
	for p in [0, 1]:
		g.players[p]["mana_sources"] = [true, true, true, true, true, true]
		g._sync_mana(p)
		g.players[p]["hand"].clear()
	return g

func card(g: GameState, id: String, p: int, zone: String) -> Card:
	var inst := Card.new(g._uid(), id, p, zone)
	if zone == "board":
		inst.enter_board(false)
		inst.sick = false
	g.players[p][zone].append(inst)
	return inst

func settle(g: GameState) -> void:
	for _i in 16:
		g.stack_system().settle()
		if g.stack.is_empty():
			return
		g.pass_priority(g.priority)

func _run() -> void:
	var d := CardDB.card(ID)
	ck(d.get("set") == 3 and d.get("type") == "spell" and d.get("cost") == 3 and d.get("speed") == "instantaneo" and d.get("essence") == ["devocao", "fluxo"] and d.get("rarity") == "uncommon", "Set 3 data")
	ck(not str(CardDB.errors()).contains(ID), "catalog validates")
	var tex := CardView.raw_art_texture(d["art"])
	ck(tex != null and tex.get_size() == Vector2(1024, 1536), "approved art loaded")
	var g := setup()
	var a := card(g, "sentinela_dorminhoca", 0, "board")
	var foe := card(g, "sentinela_dorminhoca", 1, "board")
	var spell := card(g, ID, 0, "hand")
	ck(not g.can_play(0, spell.uid), "cannot cast with just one ally")
	var b := card(g, "sentinela_dorminhoca", 0, "board")
	var c := card(g, "sentinela_dorminhoca", 0, "board")
	ck(g.can_play(0, spell.uid), "may cast with two or more allies")
	ck(g.second_spec(d) == "ally_unit", "second pick is allied unit")
	var budget := g.budget(0, true)
	ck(g.play_card(0, spell.uid, a.uid, a.uid).is_empty(), "duplicate target rejected")
	ck(g.play_card(0, spell.uid, a.uid, foe.uid).is_empty(), "enemy rejected")
	ck(g.play_card(0, spell.uid, a.uid, 0).is_empty(), "missing second target rejected")
	ck(g.budget(0, true) == budget, "invalid choices cost no Momentum")
	ck(not g.play_card(0, spell.uid, a.uid, b.uid).is_empty(), "two distinct allies accepted")
	settle(g)
	ck(a.shield and b.shield and a.shield_until_end_turn and b.shield_until_end_turn and not c.shield and not foe.shield, "only selected units gain independent temporary shields")
	ck(g.budget(0, true) == budget - 3, "pays exactly three Momentum")
	g.deal_damage(a.uid, 1, foe)
	ck(not a.shield and a.damage == 0 and b.shield, "one shield absorbs a hit independently")
	g._finish_turn()
	ck(not b.shield and not b.shield_until_end_turn, "unused temporary shield expires at current turn end")
	for first_gone in [true, false]:
		g = setup()
		a = card(g, "sentinela_dorminhoca", 0, "board")
		b = card(g, "sentinela_dorminhoca", 0, "board")
		spell = card(g, ID, 0, "hand")
		ck(not g.play_card(0, spell.uid, a.uid, b.uid).is_empty(), "cast before target leaves")
		g.banish_unit(a if first_gone else b)
		settle(g)
		ck((b if first_gone else a).shield, "surviving target protected: first gone " + str(first_gone))
	g = setup()
	a = card(g, "sentinela_dorminhoca", 0, "board")
	b = card(g, "sentinela_dorminhoca", 0, "board")
	a.grant_shield()
	spell = card(g, ID, 0, "hand")
	g.active = 1
	g.priority = 0
	ck(not g.play_card(0, spell.uid, a.uid, b.uid).is_empty(), "instant works on enemy turn")
	settle(g)
	ck(a.shield and not a.shield_until_end_turn and b.shield_until_end_turn, "does not shorten existing permanent shield")
	g._finish_turn()
	ck(a.shield and not b.shield, "permanent shield survives; enemy turn temp shield expires")
	g = setup()
	a = card(g, "sentinela_dorminhoca", 0, "board")
	b = card(g, "sentinela_dorminhoca", 0, "board")
	spell = card(g, ID, 0, "hand")
	ck(SimpleAI._plan_card_play(g, 0, spell).is_empty(), "AI holds shield with no threat")
	g.active = 1
	g.priority = 1
	var fire := card(g, "bola_de_fogo", 1, "hand")
	ck(not g.play_card(1, fire.uid, a.uid).is_empty(), "enemy damaging spell on stack")
	g.priority = 0
	var plan := SimpleAI._plan_card_play(g, 0, spell)
	ck(not plan.is_empty() and int(plan.get("target", 0)) == a.uid and int(plan.get("second_target", 0)) == b.uid, "AI responds with two legal allies, prioritizes threatened target")
	quit(failures)
