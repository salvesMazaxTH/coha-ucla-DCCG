extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func fresh(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	g._summon(p, c, false, 0, {}, false, -1, false, true)
	return c

func _run() -> void:
	var g := GameState.new("fogo", "agua", 71)
	g.mulligan(0, [])
	g.mulligan(1, [])
	for p in 2:
		g.players[p]["leader_id"] = "mali_magarc"
		g.players[p]["mana_sources"] = [true, true, true, true, true]
		g._sync_mana(p)
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	var spark := fresh(g, "fagulha_bocejante", 0)
	var other := fresh(g, "fagulha_bocejante", 0)
	var healer := fresh(g, "naelthos", 0)
	var before := int(g.players[0]["temporary_mana"])
	check(spark.sick and not g.can_activate(0, spark.uid), "fresh unit cannot exhaust itself")
	g.activate(0, spark.uid)
	check(not spark.exhausted and int(g.players[0]["temporary_mana"]) == before, "rejected action pays no cost and gives no mana")
	check(g.combat_system().unit_can_block(spark), "unit with summoning sickness can block")
	check(healer.sick and g.can_activate(0, healer.uid), "ability without exhaust remains legal")
	ExhaustEffect.new().apply(EffectContext.new(g, 1, ""), other.uid)
	check(other.exhausted and other.sick, "external effect can exhaust a fresh unit")
	other.exhausted = false
	check(not g.can_activate(0, other.uid), "readying a unit does not remove summoning sickness")
	other.keywords.append("rompante")
	check(g.can_attack(other) and g.can_activate(0, other.uid), "Rompante bypasses sickness on both attack and activation")
	g.activate(0, other.uid)
	check(other.exhausted and not g.can_activate(0, other.uid) and int(g.players[0]["temporary_mana"]) == before + 1, "legal activation grants one temporary orb and exhausts")
	g._start_turn(1, false)
	check(spark.sick, "other player's turn does not cure sickness")
	g._start_turn(0, false)
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	check(not spark.sick and g.can_activate(0, spark.uid), "next own turn unlocks exhaust cost")
	check(int(g.players[0]["temporary_mana"]) == 0, "temporary orbs expire at start of next own turn")
	quit(1 if failures else 0)
