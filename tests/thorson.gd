extends SceneTree

var fails := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		fails += 1

func table() -> GameState:
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.summon_window = false
	g.turn = 5
	g.stack.clear()
	g.players[0]["hand"].clear()
	g.players[0]["graveyard"].clear()
	g.players[0]["mana_sources"] = [true, true, true, true, true, true, true, true]
	g.players[0]["momentum"] = 8
	g.players[0]["battery"] = 0
	g.players[0]["temporary_mana"] = 0
	g.flush_events()
	return g

func card_at(g: GameState, p: int, id: String, zone: String) -> Card:
	var c := Card.new(g._uid(), id, p, zone)
	g.players[p][zone].append(c)
	return c

func unit(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p)
	g._summon(p, c, false, 0, {}, false, -1, false, true)
	return c

func settle(g: GameState, until_blockers := false) -> void:
	for _i in 32:
		if g.phase in ["search", "enter_target", "effect_choice", "over"]:
			return
		if until_blockers and g.window == "blockers":
			return
		if not until_blockers and g.stack.is_empty() and not g.summon_window and g.priority == g.active:
			return
		g.pass_priority(g.priority)

func entry(g: GameState, spell_id: String) -> Card:
	var chosen := card_at(g, 0, spell_id, "graveyard")
	var wrong := card_at(g, 0, "labareda", "graveyard")
	var expensive := card_at(g, 0, "teyran", "graveyard")
	var thorson := card_at(g, 0, "thorson", "hand")
	g.play_card(0, thorson.uid)
	settle(g)
	ck(g.phase == "search" and g.pending_search.get("cards", []).size() == 1, "Real Ao Entrar selects exactly the legal printed spell")
	if g.phase != "search":
		return thorson
	g.choose_search(0, wrong.uid)
	ck(g.phase == "search", "Forged grave choice is rejected")
	g.choose_search(0, chosen.uid)
	settle(g)
	ck(chosen.zone == "banished" and wrong.zone == "graveyard" and expensive.zone == "graveyard", "Only original moves to Banimento")
	ck(thorson.over.get("thorson_remembered_spell", "") == spell_id and g.prepared_cards(0).size() == 1, "Memory and one public Exílio copy")
	return thorson

func attack(g: GameState, thorson: Card) -> void:
	thorson.sick = false # let the turn of entry pass
	g.phase = "combat"
	g.window = "attacks"
	g.step = "attackers"
	g.priority = 0
	g.summon_window = false
	g.toggle_attacker(0, thorson.uid)
	g.declare_attackers(0)
	settle(g)

func _run() -> void:
	var cd := CardDB.card("thorson")
	ck(not str(CardDB.errors()).contains("thorson"), "Catalog validates Thorson")
	ck(cd.get("cost", 0) == 8 and cd.get("atk", 0) == 7 and cd.get("hp", 0) == 8 and cd.get("tribe") == ["semideus"], "Printed attributes")
	ck(ResourceLoader.exists("res://assets/portraits/tormenta/thorson.webp") and ResourceLoader.exists("res://assets/portrait_thumbs/tormenta/thorson.webp"), "Portrait and thumbnail import")
	var g := table()
	var thorson := entry(g, "raio_encadeado")
	if g.prepared_cards(0).is_empty():
		quit(1)
		return
	var first := unit(g, 1, "draco_asa_curta")
	unit(g, 1, "draco_asa_curta") # separate the next target from the first spell
	var second := unit(g, 1, "draco_asa_curta")
	var copy: Card = g.prepared_cards(0)[0]
	var snap := StateView.snapshot(g, 0)
	var remote := RemoteState.new()
	remote.apply_snapshot(snap)
	ck(remote.prepared_cards(0).size() == 1 and remote.cost_of(0, copy.data(), remote.prepared_cards(0)[0]) == 0, "Online snapshot preserves playable, free Exílio copy")
	ck(g.players[0]["momentum"] == 0 and remote.can_play(0, copy.uid) and g.cost_of(0, copy.data(), copy) == 0 and g.can_play(0, copy.uid), "First Exílio copy is actually castable for free")
	g.play_card(0, copy.uid, first.uid)
	settle(g)
	ck(first.damage > 0 and first.stunned == 1 and not g.players[0]["graveyard"].has(copy), "First spell damages, stuns, and does not join grave fuel")
	attack(g, thorson)
	ck(g.phase == "effect_choice" and g.effect_choice_targets(0).has(second.uid), "Real Ao Atacar offers independent targeting")
	remote.apply_snapshot(StateView.snapshot(g, 0))
	ck(remote.effect_choice_targets(0).has(second.uid), "Online Ao Atacar targeting")
	g.choose_effect_option(0, 0, second.uid)
	ck(not g.stack.is_empty() and g.stack.back().get("virtual", false), "Repeat is a real, answerable cast in Pilha")
	settle(g, true)
	ck(second.damage > 0 and second.stunned == 0, "Second spell never receives first-copy stun")
	ck(g.prepared_cards(0).is_empty(), "Attack copies never accumulate in Exílio")
	var blocker := unit(g, 1, "draco_asa_curta")
	g.assign_blocker(1, thorson.uid, blocker.uid)
	var leader_before := int(g.players[1]["leader_hp"])
	g.confirm_blockers(1)
	ck(int(g.players[1]["leader_hp"]) == leader_before, "Blocker hits never damage the Leader")
	ck(blocker.damage == 2, "Confirmed blocker takes 2 before combat")
	g.players[0]["board"].erase(thorson)
	g.players[0]["hand"].append(thorson)
	g._move(thorson, "hand")
	ck(not thorson.over.has("thorson_remembered_spell"), "Leaving board clears remembered spell")
	g = table()
	thorson = entry(g, "relampagos_gemeos")
	first = unit(g, 1, "draco_asa_curta")
	second = unit(g, 1, "draco_asa_curta")
	attack(g, thorson)
	g.choose_effect_option(0, 0, first.uid)
	ck(g.phase == "effect_choice" and g.effect_choice_targets(0).has(second.uid), "Two-target repeat opens second pick")
	g.choose_effect_option(0, 0, second.uid)
	ck(not g.stack.is_empty() and g.stack.back().get("target") == first.uid and g.stack.back().get("target2") == second.uid, "Twin bolts preserve both choices")
	if not g.stack.is_empty():
		g.stack_system().counter(1, int(g.stack.back()["sid"]))
	settle(g, true)
	ck(first.damage == 0 and second.damage == 0, "Countered repeat deals no spell damage")
	g.assign_blocker(1, thorson.uid, first.uid)
	g.assign_blocker(1, thorson.uid, second.uid)
	g.confirm_blockers(1)
	ck(first.damage == 2 and second.damage == 2, "Cast still arms both blocker hits even when countered")
	g = table()
	thorson = entry(g, "raio_encadeado")
	first = unit(g, 1, "draco_asa_curta")
	first.shield = true
	if not g.prepared_cards(0).is_empty():
		copy = g.prepared_cards(0)[0]
		g.play_card(0, copy.uid, first.uid)
		settle(g)
	ck(first.damage == 0 and first.stunned == 0 and not first.shield, "Shielded hit neither damages nor stuns")
	attack(g, thorson)
	g.choose_effect_option(0, 1)
	settle(g, true)
	g.assign_blocker(1, thorson.uid, first.uid)
	g.confirm_blockers(1)
	ck(first.damage == 0, "Declining the repeat does not arm block damage")
	g = table()
	thorson = entry(g, "raio_encadeado")
	unit(g, 0, "raia_do_contrafluxo")
	first = unit(g, 1, "draco_asa_curta")
	g.active = 1
	g.priority = 0
	ck(not g.prepared_cards(0).is_empty() and g.can_play(0, g.prepared_cards(0)[0].uid), "Exílio keeps Rápido timing on opponent turn with zero resources")
	if not g.prepared_cards(0).is_empty():
		g.play_card(0, g.prepared_cards(0)[0].uid, first.uid)
		settle(g)
	ck(g.phase == "effect_choice" and g.pending_effect_choice.get("card_id") == "raia_do_contrafluxo", "Real off-turn cast triggers Raia")
	print("Thorson: %d/%d" % [checks - fails, checks])
	quit(1 if fails else 0)
