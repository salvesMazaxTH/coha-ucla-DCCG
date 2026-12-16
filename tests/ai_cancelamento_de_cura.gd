extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func _target(g: GameState, spell: Card) -> int:
	return int(SimpleAI._plan_card_play(g, 0, spell).get("target", 0))

func run() -> void:
	var g := GameState.new("fogo", "agua", 67)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()
	g.pay_momentum(0, g.budget(0, false), false)
	g.gain_momentum(0, 2)
	var spell := Card.new(g._uid(), "cancelamento_do_plano_de_saude", 0, "hand")
	g.players[0]["hand"].append(spell)
	var enemy := Card.new(g._uid(), "rex_farejador", 1, "board")
	enemy.enter_board(false)
	enemy.keywords.clear()
	enemy.atk = 8
	enemy.hp = 8
	g.players[1]["board"].append(enemy)
	var face: int = GameState.LEADER_UID[1]
	check(_target(g, spell) == face, "large ordinary unit is not the target")
	enemy.keywords.append("regeneracao")
	check(_target(g, spell) == face, "undamaged regenerator is not the target")
	enemy.hp = 3
	enemy.damage = 2
	check(_target(g, spell) == face, "regenerator with maximum life under four does not qualify")
	enemy.hp = 4
	check(_target(g, spell) == enemy.uid, "injured regenerator with four maximum life qualifies")
	enemy.magic_shield = true
	check(_target(g, spell) == face, "skip magical shield")
	enemy.magic_shield = false
	enemy.supreme_shield = true
	check(_target(g, spell) == face, "skip supreme shield")
	enemy.supreme_shield = false
	enemy.keywords.append("repulsao")
	check(_target(g, spell) == face, "cannot afford repulsion, so target the player")
	enemy.keywords.erase("repulsao")
	enemy.heal_blocked_until = g.turn + 2
	check(_target(g, spell) == face, "do not spend it on a regenerator already blocked")
	g.players[1]["leader_heal_blocked_until"] = g.turn + 2
	check(_target(g, spell) == 0, "hold if both useful targets already have the status")
	enemy.heal_blocked_until = -1
	enemy.damage = enemy.hp
	check(_target(g, spell) == 0, "dying unit will not regenerate")
	quit(1 if failures else 0)
