extends SceneTree
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1
func main(g: GameState) -> void:
	for i in range(10):
		if g.step == "main1":
			return
		g.pass_priority(g.priority)
func run() -> void:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.auto_pass = [false, false]
	main(g)
	var p := g.active
	var q := g.opponent(p)
	var c := Card.new(g._uid(), "ysolde_estocada", p, "hand")
	g.players[p].hand.append(c)
	var cd := c.data()
	check(cd.preparar_cost == 2 and cd.repulsao_level == 1 and cd.keywords.has("maestria"), "Ysolde retains all donor mechanics")
	check(g.can_prepare(p, c.uid), "Preparar is available in the main phase")
	var events := g.prepare_card(p, c.uid)
	check(events.any(func(e): return e.type == "prepare") and g.budget(p, false) == 0 and g.players[p].battery == 2 and g.stack.is_empty(),
		"pay with orbs, don't use Battery or stack")
	check(g.prepared_cards(p) == [c] and not g.can_play(p, c.uid), "face-up exile; not playable this turn")
	g._start_turn(q, false)
	main(g)
	check(not g.can_play(p, c.uid) and not g.can_play(q, c.uid), "not playable on enemy turn")
	g._start_turn(p, false)
	main(g)
	g.pay_momentum(p, g.budget(p, false), false)
	check(g.playable_prepared_cards(p) == [c] and g.cost_of(p, cd, c) == 0, "free on later own main phase")
	g.play_card(p, c.uid)
	check(c.zone == "board" and c.prepared_turn == -1 and g.prepared_cards(p).is_empty(), "free creature cast leaves Exile and enters directly")
	for i in range(4):
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	check(c.zone == "board" and g.can_attack(c), "Ysolde enters on resolution and can attack with Rompante")
	quit(1 if failures else 0)
