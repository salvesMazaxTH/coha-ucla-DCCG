extends SceneTree

const CARD := "istrava_voz_do_pacto"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func add_board(g: GameState, id: String, seat: int) -> Card:
	var c := Card.new(g._uid(), id, seat, "board")
	c.enter_board(false)
	g.players[seat]["board"].append(c)
	return c

func add_hand(g: GameState, id: String, seat: int) -> Card:
	var c := Card.new(g._uid(), id, seat, "hand")
	g.players[seat]["hand"].append(c)
	return c

func setup() -> GameState:
	var g := GameState.new("fogo", "agua", 65)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()
	g.gain_momentum(0, 18)
	return g

func settle(g: GameState) -> void:
	for i in 12:
		if g.stack.is_empty() or g.phase not in ["main", "combat"]:
			break
		g.pass_priority(g.priority)

func cast(g: GameState, id: String, target: int, second := 0) -> Card:
	g.priority = 0
	var spell := add_hand(g, id, 0)
	g.play_card(0, spell.uid, target, second)
	settle(g)
	return spell

func run() -> void:
	var g := setup()
	var ally := add_board(g, "rex_farejador", 0)
	var enemy := add_board(g, "rex_farejador", 1)
	var source := add_hand(g, CARD, 0)
	check(source.data().get("rarity") == "champion" and source.data().get("atk") == 4 and source.data().get("hp") == 6 and source.data().get("cost") == 5, "Approved stats, cost, rarity")
	g.play_card(0, source.uid)
	settle(g)
	check(g.phase == "enter_target" and g.decider() == 0, "Real Ao Entrar opens ally choice")
	g.choose_enter_target(0, ally.uid)
	settle(g)
	check(ally.shield and source.shield and not enemy.shield, "Ao Entrar grants ordinary Escudo to chosen ally; source retains innate Escudo")

	g = setup()
	source = add_board(g, CARD, 1)
	ally = add_board(g, "rex_farejador", 1)
	ally.hp = 10
	var other := add_board(g, "rex_farejador", 1)
	other.magic_shield = true
	cast(g, "machadada_em_dobro", source.uid, ally.uid)
	check(g.phase == "effect_choice" and g.decider() == 1, "Enemy spell aiming at Istrava and another ally offers payment")
	check(g.effect_choice_targets(0) == [source.uid], "Only ordinary Escudo payment is offered; Istrava can pay")
	check(g.choose_effect_option(1, 0, other.uid).is_empty() and g.phase == "effect_choice", "Reject invalid payment")
	g.choose_effect_option(1, 1)
	settle(g)
	check(source.used_turn.is_empty(), "Declining does not spend once per turn")
	source.grant_shield()
	ally.damage = 0
	cast(g, "machadada_em_dobro", source.uid, ally.uid)
	check(g.phase == "effect_choice", "A second cast can be answered after declining")
	g.choose_effect_option(1, 0, source.uid)
	settle(g)
	check(not source.shield and not source.used_turn.is_empty() and ally.damage == 0, "Shield consumed; actual targeted spell canceled before damage")
	source.grant_shield()
	ally.damage = 0
	cast(g, "machadada_em_dobro", source.uid, ally.uid)
	check(g.phase != "effect_choice" and ally.damage > 0, "Cannot reuse on the same turn")

	g = setup()
	source = add_board(g, CARD, 1)
	ally = add_board(g, "rex_farejador", 1)
	cast(g, "bola_de_fogo", source.uid)
	check(g.phase != "effect_choice", "A spell aiming only at Istrava does not qualify")
	source.shield = false
	cast(g, "bola_de_fogo", ally.uid)
	check(g.phase != "effect_choice", "No ordinary Escudo means no prompt")
	g = setup()
	source = add_board(g, CARD, 0)
	ally = add_board(g, "rex_farejador", 0)
	other = add_board(g, "rex_farejador", 0)
	enemy = add_board(g, "rex_farejador", 1)
	source.sick = false
	source.shield = false
	g.phase = "combat"
	g.step = "attacks"
	g.window = "attacks"
	g.toggle_attacker(0, source.uid)
	g.declare_attackers(0)
	settle(g)
	check(g.phase == "effect_choice" and g.decider() == 0, "Actual declared attack stops for mandatory ally choice")
	var picks := g.effect_choice_targets(0)
	check(picks.size() == 2 and picks.has(ally.uid) and picks.has(other.uid) and not picks.has(source.uid) and not picks.has(enemy.uid), "Ao Atacar offers both allies, never Istrava or enemy")
	check(g.choose_effect_option(0, 0, source.uid).is_empty() and g.phase == "effect_choice", "Cannot select Istrava")
	g.choose_effect_option(0, 0, other.uid)
	check(other.shield and not ally.shield and not source.shield and not enemy.shield, "Only the deliberately chosen other ally gets Escudo")
	check(g.phase == "combat" and g.combat_system().declared_attackers.has(source.uid), "Attack continues after Escudo choice")
	quit(1 if failures else 0)
