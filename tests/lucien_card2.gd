extends SceneTree
var failed := 0
func _initialize() -> void:
	_run.call_deferred()
func ok(value: bool, detail: String) -> void:
	print(("PASS " if value else "FAIL ") + detail)
	if not value:
		failed += 1
func _start() -> GameState:
	var g := GameState.new("fogo", "agua", 17)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.auto_pass = [false, false]
	while g.step in ["upkeep", "draw"]:
		g.pass_priority(g.priority)
	return g
func _give(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "hand")
	g.players[p].hand.append(c)
	return c
func _put(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	g.players[p].board.append(c)
	return c
func _pass(g: GameState) -> void:
	for i in range(20):
		if g.stack.is_empty() or g.phase not in ["main", "combat"]:
			break
		g.pass_priority(g.priority)
func _run() -> void:
	var g := _start()
	var p := g.active
	var other := 1-p
	var lucien := _give(g, p, "lucien")
	var c1 := _put(g, other, "lucien")
	var c2 := _put(g, other, "lucien")
	var cd := lucien.data()
	ok(cd.cost == 4 and cd.atk == 2 and cd.hp == 3 and cd.tribe.has("humano") and cd.repulsao_level == 2,
		"matches the donor cost, stats, tribe and Repulsão")
	g.gain_momentum(p, 2)
	var cast := g.play_card(p, lucien.uid)
	ok(not cast.is_empty(), "can cast Lucien in Main 1")
	_pass(g)
	ok(g.phase == "effect_choice" and g.decider() == p, "entry damage is optional and can reach Repulsão randomly")
	g.choose_effect_option(p, 0)
	ok(c1.damage == 2 and c2.damage == 2 and g.budget(p, false) == 0, "two different enemies take 2, no extra mana on random damage")
	g._start_turn(other, false)
	_pass(g)
	ok(g.phase == "effect_choice" and g.decider() == p, "opponent's upkeep produces the second optional trigger")
	g.choose_effect_option(p, 0)
	ok(lucien.counters == 0 and g.atk_of(lucien) == 3 and g.hp_left(lucien) == 4, "upkeep grants +1 attack and +1 life as a normal permanent bonus")
	if lucien.zone != "board":
		quit(1)
		return
	ok(Card.from_dict(lucien.to_dict(), "board", p).atk == 3, "boost survives a wire round trip")
	g.return_to_hand(lucien)
	ok(int(lucien.permanent_buffs.get("atk", 0)) == 1 and int(lucien.permanent_buffs.get("hp", 0)) == 1, "normal permanent bonus survives bounce")
	lucien.enter_board(false)
	ok(lucien.atk == 3 and lucien.hp == 4, "returning to the board restores the permanent bonus")
	g = _start()
	p = g.active
	other = 1-p
	lucien = _put(g, other, "lucien")
	c1 = _put(g, p, "lucien")
	var spell := _give(g, p, "labareda")
	g.pay_momentum(p, 2, false) # two Battery and no regular mana: Labareda is legal except against Repulsão
	ok(not g.card_targets(p, spell.data(), spell).has(lucien.uid) and g.play_card(p, spell.uid, lucien.uid).is_empty(),
		"cannot choose an enemy Lucien with only two mana available")
	ok(g.card_targets(p, spell.data(), spell).has(c1.uid), "own Lucien never charges Repulsão")
	g.refill_mana_orbs(p, 1)
	ok(g.card_targets(p, spell.data(), spell).has(lucien.uid), "target becomes affordable with three mana")
	g.play_card(p, spell.uid, lucien.uid)
	_pass(g)
	ok(lucien.damage == 2 and g.budget(p, true) == 0, "real cast pays base +2, then resolves without charging again")
	quit(1 if failed else 0)
