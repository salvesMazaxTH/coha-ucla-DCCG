extends SceneTree

const ID := "mavrena_da_lua_rubra"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func scenario() -> GameState:
	var g := GameState.new("fogo", "agua", 115)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.players[0]["leader_hp"] = 15
	g.players[1]["leader_hp"] = 15
	g.flush_events()
	return g

func put(g: GameState, p: int) -> Card:
	var card := Card.new(g._uid(), ID, p, "board")
	card.enter_board(false)
	g.players[p]["board"].append(card)
	return card

func settle(g: GameState) -> int:
	g.check_state()
	var events := g.flush_events()
	for i in 30:
		if g.stack.is_empty():
			break
		events.append_array(g.pass_priority(g.priority))
	return events.filter(func(e): return e.get("reason", "") == "drain").size()

func _run() -> void:
	var cd := CardDB.card(ID)
	check(cd.rarity == "mythic" and cd.cost == 5 and cd.atk == 4 and cd.hp == 5 and cd.essence == "trevas" and cd.element == "sangue" and cd.tribe == ["demonio"] and cd.keywords == ["toque_letal"], "approved stats and taxonomy")
	check(not str(CardDB.errors()).contains(ID), "catalog accepts all three effects")
	check(ResourceLoader.exists("res://assets/portraits/" + cd.art) and ResourceLoader.exists("res://assets/portrait_thumbs/" + cd.art), "original portrait and thumbnail imported")

	var g := scenario()
	g._summon(0, Card.new(g._uid(), ID, 0), false, 0, {}, false, -1, true)
	check(settle(g) == 1 and g.players[1]["leader_hp"] == 14 and g.players[0]["leader_hp"] == 16, "Ao Entrar drains one")

	g = scenario()
	put(g, 0)
	g._draw(0, 3)
	check(settle(g) == 1 and g.players[1]["leader_hp"] == 14, "three drawn on one instruction drain once")
	g._draw(1, 1, true)
	check(settle(g) == 1 and g.players[1]["leader_hp"] == 13, "normal enemy draw counts")
	g._draw(1, 1)
	g._draw(1, 1)
	check(settle(g) == 2 and g.players[1]["leader_hp"] == 11, "two separate draw instructions drain twice even before the stack settles")

	g = scenario()
	put(g, 0)
	g.players[1]["deck"].clear()
	g._draw(1, 1)
	check(settle(g) == 0, "fatigue is not a draw")

	g = scenario()
	put(g, 0)
	g._heal_leader(1, 4, "spell")
	check(settle(g) == 1 and g.players[1]["leader_hp"] == 17 and g.players[0]["leader_hp"] == 17, "real enemy healing drains two")
	g._heal_leader(0, 1, "spell")
	check(settle(g) == 0, "own healing does not trigger this conditional")
	g.players[1]["leader_heal_blocked_until"] = g.turn + 1
	g._heal_leader(1, 4, "spell")
	check(settle(g) == 0, "blocked healing does not trigger")

	g = scenario()
	put(g, 0)
	put(g, 1)
	g._heal_leader(1, 3, "spell")
	check(settle(g) == 1 and g.stack.is_empty() and g.players[0]["leader_hp"] == 17 and g.players[1]["leader_hp"] == 16, "two Mavrenas do not chase each other's drain healing")
	quit(1 if failures else 0)
