extends SceneTree

const ID := "lidia_do_penhor"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func put(g: GameState, p: int, id: String) -> Card:
	var unit := Card.new(g._uid(), id, p, "board")
	unit.enter_board(false)
	g.players[p]["board"].append(unit)
	return unit

func treasure(g: GameState, p: int) -> Card:
	var relic := Card.new(g._uid(), "tesouro", p, "relics")
	g.players[p]["relics"].append(relic)
	return relic

func scenario() -> GameState:
	var g := GameState.new("fogo", "agua", 482)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "end"
	g.window = ""
	g.end_step_triggers_done = true
	g.players[0]["leader_hp"] = 12
	g.players[1]["leader_hp"] = 12
	g.stack.clear()
	g.flush_events()
	return g

func offer(g: GameState) -> Card:
	var lidia := put(g, 0, ID)
	g.fire_trigger(lidia, "on_turn_end")
	g.check_state()
	for i in 12:
		if g.stack.is_empty() or g.phase == "effect_choice":
			break
		g.pass_priority(g.priority)
	return lidia

func _run() -> void:
	var cd := CardDB.card(ID)
	check(cd.rarity == "epic" and int(cd.cost) == 4 and int(cd.atk) == 3 and int(cd.hp) == 3 and not str(CardDB.errors()).contains(ID), "4-cost 3/3 Epic with valid catalog entry")
	var g := scenario()
	var only_lidia := offer(g)
	check(g.phase != "effect_choice" and only_lidia.zone == "board", "Lidia alone cannot pay her own pledge")
	g = scenario()
	var ally := put(g, 0, "lobo_de_tapete")
	var lidia := offer(g)
	check(g.effect_choice_targets(0) == [ally.uid], "only another creature can pay")
	check(g.choose_effect_option(0, 0, lidia.uid).is_empty() and lidia.zone == "board", "forged self-sacrifice is rejected")
	check(g.phase == "effect_choice" and g.decider() == 0, "optional end-step offer opens for owner")
	var own_board_size: int = g.players[0]["board"].size()
	g.choose_effect_option(0, 3)
	check(g.players[0]["board"].size() == own_board_size and g.players[1]["leader_hp"] == 12, "declining does nothing")

	g = scenario()
	var token := treasure(g, 0)
	var wrong_match := put(g, 1, "lobo_de_tapete")
	var hand_size: int = g.players[0]["hand"].size()
	offer(g)
	check(g.effect_choice_targets(1).has(token.uid), "Treasure can pay as an artifact")
	g.choose_effect_option(0, 1, token.uid)
	check(token.zone != "relics" and wrong_match.zone == "board" and g.players[1]["leader_hp"] == 10 and g.players[0]["leader_hp"] == 14, "no matching artifact: Drenar without opponent choosing")
	check(g.players[0]["hand"].size() == hand_size, "token payment does not draw")

	g = scenario()
	var payer := put(g, 0, "lobo_de_tapete")
	var match_body := put(g, 1, "lobo_do_ultimo_pedaco")
	match_body.keywords.append("salvaguarda")
	hand_size = g.players[0]["hand"].size()
	offer(g)
	g.choose_effect_option(0, 0, payer.uid)
	check(g.phase == "effect_choice" and g.decider() == 1 and g.effect_choice_targets(0).has(match_body.uid), "opponent decides and can match with any tribe, even with Salvaguarda")
	check(g.choose_effect_option(0, 0, match_body.uid).is_empty() and g.decider() == 1, "owner cannot answer for opponent")
	g.choose_effect_option(1, 0, match_body.uid)
	check(match_body.zone != "board" and g.players[1]["leader_hp"] == 12 and g.players[0]["hand"].size() == hand_size, "successful match prevents drain and draw")

	g = scenario()
	var hybrid := put(g, 0, "matusalem_tartaruga_relicario")
	var answer_creature := put(g, 1, "lobo_de_tapete")
	var answer_artifact := treasure(g, 1)
	hand_size = g.players[0]["hand"].size()
	offer(g)
	check(g.effect_choice_targets(0).has(hybrid.uid) and g.effect_choice_targets(1).has(hybrid.uid), "hybrid can be offered under either option")
	g.choose_effect_option(0, 0, hybrid.uid)
	check(g.decider() == 1 and g.effect_choice_targets(0).has(answer_creature.uid) and g.effect_choice_targets(1).has(answer_artifact.uid), "same hybrid can be matched by creature or artifact")
	g.choose_effect_option(1, 2)
	check(g.players[1]["leader_hp"] == 10 and g.players[0]["leader_hp"] == 14 and g.players[0]["hand"].size() == hand_size + 1, "opponent declines a non-token offer: both Drenar and draw")
	g = scenario()
	var own_charm := Card.new(g._uid(), "cheia_da_primavera", 0, "enchantments")
	var enemy_charm := Card.new(g._uid(), "nascente_perene", 1, "enchantments")
	g.players[0]["enchantments"].append(own_charm)
	g.players[1]["enchantments"].append(enemy_charm)
	offer(g)
	check(g.effect_choice_targets(2) == [own_charm.uid], "offer accepts only the owner's enchantment")
	g.choose_effect_option(0, 2, own_charm.uid)
	check(own_charm.zone == "graveyard" and g.decider() == 1 and g.effect_choice_targets(0) == [enemy_charm.uid], "enchantment can be answered only by an opposing enchantment")
	g.choose_effect_option(1, 0, enemy_charm.uid)
	check(enemy_charm.zone == "graveyard" and g.players[1]["leader_hp"] == 12, "matching enchantment prevents drain")
	quit(1 if failures else 0)
