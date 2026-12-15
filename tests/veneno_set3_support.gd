extends SceneTree

const SPELL := "deriva_de_esporos"
const UNIT := "guardiao_da_seiva_amarga"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func game() -> GameState:
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.summon_window = false
	g.stack.clear()
	g.turn = 5
	g.players[0]["mana_sources"] = [true, true, true]
	g.players[0]["momentum"] = 3
	g.flush_events()
	return g

func unit(g: GameState, player: int, id := "lobo_da_serra_muda") -> Card:
	var c := Card.new(g._uid(), id, player, "board")
	c.enter_board(false)
	g.players[player]["board"].append(c)
	return c

func settle(g: GameState) -> void:
	for i in 30:
		if g.stack.is_empty():
			return
		g.pass_priority(g.priority)

func poison(_g: GameState, c: Card) -> int:
	return int(c.dot_markers.get("veneno", 0))

func spell(g: GameState) -> Card:
	var c := Card.new(g._uid(), SPELL, 0, "hand")
	g.players[0]["hand"].append(c)
	return c

func _run() -> void:
	check(not str(CardDB.errors()).contains(SPELL) and not str(CardDB.errors()).contains(UNIT), "new data validates")
	var g := game()
	var first := unit(g, 1)
	var card := spell(g)
	g.play_card(0, card.uid, first.uid)
	settle(g)
	check(poison(g, first) == 1, "legal with only one enemy and no second pick")
	g = game()
	first = unit(g, 1)
	var second := unit(g, 1)
	var ally := unit(g, 0)
	card = spell(g)
	check(g.play_card(0, card.uid, first.uid, first.uid).is_empty(), "same unit cannot be picked twice")
	check(g.play_card(0, card.uid, first.uid, ally.uid).is_empty(), "second pick must be an enemy")
	g.play_card(0, card.uid, first.uid, second.uid)
	settle(g)
	check(poison(g, first) == 1 and poison(g, second) == 1 and poison(g, ally) == 0, "one poison on each distinct enemy")
	g = game()
	first = unit(g, 1)
	second = unit(g, 1)
	card = spell(g)
	g.play_card(0, card.uid, first.uid, second.uid)
	EffectRegistry.parse({"action": "banish", "target": "any_unit"}).apply(EffectContext.new(g, 0), first.uid)
	settle(g)
	check(poison(g, second) == 1, "remaining second target still gets poisoned after first leaves")
	g = game()
	first = unit(g, 1)
	second = unit(g, 1)
	var guard := unit(g, 0, UNIT)
	g.fire_trigger(guard, "on_challenged", first.uid)
	settle(g)
	check(poison(g, first) == 1 and poison(g, second) == 0, "blocking poisons the opposed attacker only")
	quit(1 if failures else 0)
