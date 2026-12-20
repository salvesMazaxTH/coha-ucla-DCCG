extends SceneTree

var failures := 0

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
	g.players[0]["mana_sources"] = [true, true, true, true, true, true]
	g._sync_mana(0)
	return g

func card(g: GameState, id: String, p: int, zone: String) -> Card:
	var inst := Card.new(g._uid(), id, p, zone)
	if zone == "board":
		inst.enter_board(false)
	g.players[p][zone].append(inst)
	return inst

func settle(g: GameState) -> void:
	for _i in 16:
		g.stack_system().settle()
		if g.phase == "search" or g.stack.is_empty():
			return
		g.pass_priority(g.priority)

func destroy_spell(id: String, state: String, recover: bool) -> void:
	var g := setup()
	var valid := card(g, "sentinela_dorminhoca", 1, "board")
	var wrong := card(g, "sentinela_dorminhoca", 1, "board")
	var ally := card(g, "sentinela_dorminhoca", 0, "board")
	for c in [valid, ally]:
		if state == "stunned":
			c.add_stunned()
		else:
			c.add_frozen()
	if state == "frozen":
		wrong.add_stunned()
	else:
		wrong.add_frozen()
	var spell := card(g, id, 0, "hand")
	ck(g.card_targets(0, spell.data(), spell) == [valid.uid], id + ": only matching enemy selectable")
	ck(g.play_card(0, spell.uid, wrong.uid).is_empty(), id + ": wrong state rejected by play action")
	ck(not g.play_card(0, spell.uid, valid.uid).is_empty(), id + ": matching enemy played onto stack")
	if recover:
		valid.stunned = 0
		valid.frozen = 0
	settle(g)
	ck((g.find_unit(valid.uid) != null) == recover, id + ": condition rechecked at resolution / recover=" + str(recover))
	ck(g.find_unit(wrong.uid) != null and g.find_unit(ally.uid) != null, id + ": no collateral")

func _run() -> void:
	for id in ["talho_furtivo", "eletrocutar", "estilhacar", "segredo_sepultado"]:
		var d := CardDB.card(id)
		ck(d.get("set") == 3 and d.get("type") == "spell" and not d.get("unreleased", false) and not str(CardDB.errors()).contains(id), id + ": valid and released in Set 3")
		for folder in ["portraits", "portrait_thumbs"]:
			ck(ResourceLoader.exists("res://assets/%s/%s" % [folder, d.get("art", "")]), id + ": " + folder + " imported")

	for recover in [false, true]:
		destroy_spell("eletrocutar", "stunned", recover)
		destroy_spell("estilhacar", "frozen", recover)
	var g := setup()
	var foe := card(g, "sentinela_dorminhoca", 1, "board")
	var talho := card(g, "talho_furtivo", 0, "hand")
	ck(not g.play_card(0, talho.uid, foe.uid).is_empty(), "Talho cast")
	settle(g)
	ck(foe.dot_markers.get("sangramento") == 2 and foe.damage == 0, "Talho marks 2 Bleed without upfront damage")

	g = setup()
	g.players[0]["hand"].clear()
	g.players[0]["deck"].clear()
	var before := card(g, "sentinela_dorminhoca", 0, "hand")
	var a := card(g, "sentinela_dorminhoca", 0, "deck")
	var b := card(g, "sentinela_dorminhoca", 0, "deck")
	var draw := card(g, "segredo_sepultado", 0, "hand")
	ck(draw.data().get("cost") == 3 and draw.data().get("speed") == "rapido", "Segredo is Quick and costs 3")
	ck(not g.play_card(0, draw.uid).is_empty(), "Segredo played")
	settle(g)
	var hand: Array = g.players[0]["hand"]
	ck(hand.has(a) and hand.has(b) and hand.has(before) and hand.size() == 3, "draw both before choosing discard")
	ck(g.pending_search.get("discard_hand", false), "mandatory own hand pick opened")
	g.choose_search(0, b.uid)
	ck(g.players[0]["hand"].size() == 2 and g.players[0]["graveyard"].has(b), "player can discard one of the newly drawn cards")
	quit(failures)
