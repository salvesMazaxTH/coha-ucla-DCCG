extends SceneTree

const AVESSO := "rosacea_do_avesso"
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(CardDB.errors().is_empty(), "catalog validates: " + str(CardDB.errors()))
	var data := CardDB.card(AVESSO)
	_check(CardDB.set_number_of(data) == 3 and data.rarity == "epic" and data.essence == "fluxo",
		"Avesso is a Set 3 Fluxo epic")
	var g := GameState.new("fogo", "agua", 91)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	var p := g.active
	var q := g.opponent(p)
	var ally := _put(g, p, "vaelor_valkaitor")
	var enemy := _put(g, q, "kazeminus")
	var small := _put(g, q, "dragao_filhote")
	ally.discount = 2
	var avesso := Card.new(g._uid(), AVESSO, p)
	g.flush_events()
	g._summon(p, avesso, false, 0, {}, true, -1, true)
	for i in 40:
		g.stack_system().settle()
		if g.stack.is_empty() and not g.summon_window:
			break
		g.pass_priority(g.priority)
	_check(g.find_unit(avesso.uid) == avesso and avesso.atk_total() == 4 and avesso.hp_total() == 6,
		"4/6 source is not bounced by its own trigger")
	_check(ally.zone == "hand" and (g.players[p]["hand"] as Array).has(ally),
		"allied unit of printed cost exactly 5 returns to its owner even with a discount")
	_check(enemy.zone == "hand" and (g.players[q]["hand"] as Array).has(enemy),
		"enemy unit above the threshold returns to its own owner")
	_check(g.find_unit(small.uid) == small and small.zone == "board",
		"small units stay in play")
	_check(not g.flush_events().any(func(e: Dictionary) -> bool: return e.get("type") == "death"),
		"bounce does not kill")
	quit(1 if _failed else 0)


func _put(g: GameState, p: int, id: String) -> Card:
	var card := Card.new(g._uid(), id, p, "board")
	card.enter_board(false)
	g.players[p]["board"].append(card)
	return card


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failed += 1
