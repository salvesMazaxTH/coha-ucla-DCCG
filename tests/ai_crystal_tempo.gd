extends SceneTree

const CRYSTAL := GameState.SECOND_PLAYER_CRYSTAL_ID
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func fixture(orbs: int, cards: Array[String], battery := 2) -> GameState:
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
	g.players[0]["battery"] = battery
	g._sync_mana(0)
	for id: String in cards:
		g.players[0]["hand"].append(Card.new(g._uid(), id, 0, "hand"))
	g.flush_events()
	return g

func played(events: Array, id: String) -> bool:
	return events.any(func(e: Dictionary): return e.get("type") == "play" and e.get("card_id") == id)

func run() -> void:
	var g := fixture(3, [CRYSTAL, "seymour", "sineiro_sem_pressa"])
	check(g.can_play(0, g.players[0]["hand"][2].uid), "a cheaper play is legal before Crystal")
	check(not g.can_play(0, g.players[0]["hand"][1].uid), "Seymour needs the extra orb")
	check(played(SimpleAI.step(g, 0), CRYSTAL), "AI can prefer Crystal to a legal cheaper play")
	SimpleAI._resolve_preview_stack(g)
	check(played(SimpleAI.step(g, 0), "seymour"), "AI finishes the unlocked play")
	check(int(g.players[0]["battery"]) == 2, "the slow line leaves Battery intact")

	g = fixture(4, [CRYSTAL, "seymour"])
	check(played(SimpleAI.step(g, 0), "seymour"), "does not spend Crystal on a play already affordable")
	g = fixture(2, [CRYSTAL, "seymour", "sineiro_sem_pressa"])
	check(played(SimpleAI.step(g, 0), "sineiro_sem_pressa"), "saves Crystal if it cannot unlock a play")
	g = fixture(3, [CRYSTAL, "seymour", "sineiro_sem_pressa"])
	check(played(SimpleAI.step(g, 0, [CRYSTAL]), "sineiro_sem_pressa"), "honors an explicitly held Crystal")

	g = fixture(3, [CRYSTAL, "sineiro_sem_pressa"])
	g.players[0]["incarnation"]["card_id"] = "seymour"
	g.players[0]["incarnation"]["in_zone"] = true
	check(played(SimpleAI.step(g, 0), CRYSTAL), "Crystal can also unlock a Sanctuary play")
	SimpleAI._resolve_preview_stack(g)
	check(played(SimpleAI.step(g, 0), "seymour"), "the Sanctuary follow-up is actually cast")

	var normal := fixture(2, [], 2)
	var sped_up := fixture(0, [], 0)
	var big := Card.new(sped_up._uid(), "seymour", 0, "board")
	big.enter_board(false)
	sped_up.players[0]["board"].append(big)
	check(not SimpleAI._crystal_position_is_better(sped_up, normal, 0, 2), "does not trade a reserved counter for board value")
	check(SimpleAI._crystal_position_is_better(sped_up, normal, 0, 0), "takes the board upgrade when no counter is reserved")
	quit(1 if failures else 0)
