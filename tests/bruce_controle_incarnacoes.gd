extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func setup(format: String) -> Array:
	var g := GameState.new("fogo", "agua", 65)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.self_response_enabled = false
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()
	g.players[0]["deck_format"] = format
	g.players[1]["deck_format"] = format
	g.players[0]["battery"] = 0
	g.players[1]["battery"] = 0
	g.players[1]["incarnation"]["card_id"] = "esther"
	g.players[1]["incarnation"]["in_zone"] = false
	g.players[1]["incarnation"]["casts"] = 1
	g.gain_momentum(0, 9)
	var victim := Card.new(g._uid(), "esther", 1, "board")
	victim.enter_board(true)
	g.players[1]["board"].append(victim)
	return [g, victim]

func settle(g: GameState) -> void:
	for i in 12:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func finish_turn(g: GameState) -> void:
	g.end_turn(0)
	for i in 16:
		if g.active != 0:
			return
		if g.phase == "discard":
			var hand: Array = g.players[0]["hand"]
			var excess: Array = []
			for idx in maxi(0, hand.size() - GameState.HAND_LIMIT):
				excess.append(hand[idx].uid)
			g.discard(0, excess)
		elif g.phase in ["main", "combat"]:
			g.pass_priority(g.priority)
		else:
			return


func take(g: GameState, victim: Card) -> void:
	var bruce := Card.new(g._uid(), "bruce", 0, "hand")
	g.players[0]["hand"].append(bruce)
	g.play_card(0, bruce.uid)
	settle(g)
	check(g.phase == "enter_target" and victim.uid in g.valid_targets(0, "enemy_unit", bruce.uid, false, bruce.data().effects), "Bruce Ao Entrar highlights the incarnation")
	g.choose_enter_target(0, victim.uid)
	settle(g)

func run() -> void:
	for format: String in ["standard", DeckDB.COMMANDER_FORMAT, DeckDB.GRAND_COMMANDER_FORMAT]:
		var state := setup(format)
		var g: GameState = state[0]
		var victim: Card = state[1]
		take(g, victim)
		check(victim.owner == 0 and victim.rightful_owner() == 1 and victim.incarnation, format + ": borrow retains actual owner and identity")
		check(not g.players[1]["incarnation"]["in_zone"], format + ": original sanctuary stays empty while borrowed")
		g.add_cost_mod(0, victim, -1)
		check(g.incarnation_cost_mod(1) == -1 and g.incarnation_cost_mod(0) == 0, format + ": cost mod follows the right sanctuary")
		finish_turn(g)
		check(g.players[1]["board"].has(victim) and victim.owner == 1 and victim.home_owner == -1, format + ": same card returns to original side")
	var state := setup(DeckDB.GRAND_COMMANDER_FORMAT)
	var g: GameState = state[0]
	var victim: Card = state[1]
	take(g, victim)
	g.deal_combat_damage(GameState.LEADER_UID[1], 3, victim)
	check(int(g.players[1]["commander_combat_damage"]) == 0, "borrowed enemy Commander dealt no commander damage to their own player")
	g.banish_unit(victim)
	check(g.players[1]["incarnation"]["in_zone"] and victim.owner == 1, "banishment restores original sanctuary")
	state = setup(DeckDB.COMMANDER_FORMAT)
	g = state[0]
	victim = state[1]
	take(g, victim)
	victim.damage = victim.hp_total()
	g.check_state()
	check(g.players[1]["incarnation"]["in_zone"] and victim.owner == 1, "death restores original sanctuary")
	state = setup(DeckDB.COMMANDER_FORMAT)
	g = state[0]
	victim = state[1]
	take(g, victim)
	g.return_to_hand(victim)
	check(g.players[1]["hand"].has(victim) and victim.incarnation, "bounce goes to original owner's hand")
	state = setup(DeckDB.COMMANDER_FORMAT)
	g = state[0]
	victim = state[1]
	var bruce := Card.new(g._uid(), "bruce", 0, "board")
	bruce.enter_board(true)
	bruce.sick = false
	g.players[0]["board"].append(bruce)
	g.activate(0, bruce.uid, victim.uid)
	settle(g)
	check(bruce.owner == 1 and bruce.rightful_owner() == 0 and victim.owner == 0, "activated Bruce can exchange two Commanders")
	finish_turn(g)
	check(bruce.owner == 0 and victim.owner == 1, "both Commanders go back after the exchange")
	quit(1 if failures else 0)
