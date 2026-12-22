extends SceneTree

const BAIT := "sineiro_sem_pressa"
const BEST := "seymour"
const SAFE := "lorde_alwyn_severyn"

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func fixture(orbs: int, ids: Array[String], wards: Array[int]) -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.self_response_enabled = false
	g.stack.clear()
	for seat in 2:
		g.players[seat]["hand"].clear()
		g.players[seat]["incarnation"]["in_zone"] = false
	var sources: Array = []
	for i in orbs:
		sources.append(true)
	g.players[0]["mana_sources"] = sources
	g.players[0]["battery"] = 0
	g._sync_mana(0)
	for id: String in ids:
		g.players[0]["hand"].append(Card.new(g._uid(), id, 0, "hand"))
	for ward in wards:
		g.arm_entry_interdiction(1, ward)
	g.flush_events()
	return g

func played(events: Array, id: String) -> bool:
	return events.any(func(e: Dictionary): return e.get("type") == "play" and e.get("card_id") == id)

func run() -> void:
	var g := fixture(6, [BEST], [6])
	var important: Card = g.players[0]["hand"][0]
	check(g.can_play(0, important.uid), "rules would allow the creature into Veto")
	check(not played(SimpleAI.step(g, 0), BEST) and g.players[0]["hand"].has(important) and g.players[1]["entry_interdictions"] == [6], "keeps lone strong creature and waits")
	g._start_turn(1, false)
	check(g.players[1]["entry_interdictions"].is_empty(), "ward expires on its caster's turn")
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	check(played(SimpleAI.step(g, 0), BEST), "plays saved threat after Veto expires")

	g = fixture(10, [BEST, SAFE, BAIT], [6])
	check(played(SimpleAI.step(g, 0), SAFE) and g.players[1]["entry_interdictions"] == [6], "chooses a threat with safe printed cost rather than feeding the ward")

	g = fixture(6, [SAFE], [6])
	var discounted: Card = g.players[0]["hand"][0]
	discounted.cost_mod = -5
	check(g.cost_of(0, CardDB.card(SAFE), discounted) == 5 and played(SimpleAI.step(g, 0), SAFE)
		and g.find_unit(discounted.uid) == discounted and g.players[1]["entry_interdictions"] == [6],
		"discounted high printed cost still bypasses Veto")

	g = fixture(10, [BEST], [6])
	var taxed: Card = g.players[0]["hand"][0]
	taxed.cost_mod = 4
	check(g.cost_of(0, CardDB.card(BEST), taxed) > 6 and g.can_play(0, taxed.uid)
		and not played(SimpleAI.step(g, 0), BEST) and g.players[0]["hand"].has(taxed),
		"taxed low printed cost still gets protected from Veto")

	g = fixture(6, [BEST, BAIT], [6])
	var bait: Card = g.players[0]["hand"][1]
	var events := SimpleAI.step(g, 0)
	check(played(events, BAIT) and g.players[0]["graveyard"].has(bait) and g.players[1]["entry_interdictions"].is_empty(), "uses small bait when the better follow-up fits")
	check(played(SimpleAI.step(g, 0), BEST) and g.players[0]["board"].any(func(c: Card): return c.card_id == BEST), "valuable follow-up reaches the board")

	g = fixture(4, [BEST, BAIT], [6])
	events = SimpleAI.step(g, 0)
	check(not played(events, BAIT) and not played(events, BEST) and g.players[1]["entry_interdictions"] == [6], "does not burn bait without funds for the follow-up")

	g = fixture(6, [BEST, BAIT], [6, 6])
	events = SimpleAI.step(g, 0)
	check(not played(events, BAIT) and not played(events, BEST) and g.players[1]["entry_interdictions"] == [6, 6], "does not burn the sole bait into stacked wards")

	g = fixture(6, [], [6])
	g.players[0]["incarnation"]["card_id"] = BEST
	g.players[0]["incarnation"]["in_zone"] = true
	check(g.can_cast_incarnation(0), "fixture can cast the sanctuary creature")
	check(not played(SimpleAI.step(g, 0), BEST) and g.players[0]["incarnation"]["in_zone"] and g.players[1]["entry_interdictions"] == [6], "protects sanctuary creature too")
	quit(failures)
