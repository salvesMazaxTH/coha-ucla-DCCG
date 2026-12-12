extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _unit(g: GameState, p: int, id: String) -> Card:
	var unit := Card.new(g._uid(), id, p, "board")
	unit.enter_board(false)
	unit.sick = false
	g.players[p]["board"].append(unit)
	return unit

func _game() -> GameState:
	var g := GameState.new("drake", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	for p in 2:
		g.players[p]["hand"].clear()
		g.players[p]["mana_sources"] = []
		g.players[p]["battery"] = 0
		g._sync_mana(p)
	g.active = 0
	g.priority = 0
	g.stack.clear()
	g.phase = "combat"
	g.step = "attacks"
	g.window = "attacks"
	return g

func _drake(own_hp: int, enemy_hp: int, strike: int, should_attack: bool, label: String, flying := false) -> GameState:
	var g := _game()
	g.players[0]["leader_hp"] = own_hp
	g.players[1]["leader_hp"] = enemy_hp
	var drake := _unit(g, 0, "drake")
	var rival := _unit(g, 1, "serene")
	rival.atk = strike
	rival.exhausted = true
	if flying:
		rival.keywords.append("voo")
	g.refresh_scaling()
	_check(SimpleAI._guaranteed_face_damage(g, 0, [drake]) == 6, label + ": predicts all 6 unblocked damage")
	SimpleAI.step(g, 0)
	# With no defense window, the engine may already have resolved these hits.
	var attacked := g.combat_system().declared_attackers.has(drake.uid) or int(g.players[1]["leader_hp"]) < enemy_hp
	_check(attacked == should_attack, label + ": declaration or resolved hit")
	return g

func _plain_blocker(g: GameState, p := 1) -> Card:
	const ID := "ai_test_plain_blocker"
	CardDB.data()["cards"][ID] = {"name": ID, "type": "unit", "atk": 2, "hp": 3,
		"keywords": [], "effects": [], "cost": 1, "rarity": "uncommon", "essence": "neutra"}
	return _unit(g, p, ID)


func _rusco_attack(power: int, enemy_shield: bool, should_attack: bool, label: String) -> void:
	var g := _game()
	var rusco := _unit(g, 0, "rusco")
	rusco.shield = false
	rusco.atk = power
	rusco.keywords.append("sobrepujanca")
	var rival := _plain_blocker(g)
	rival.hp = 3
	rival.shield = enemy_shield
	g.players[1]["attack_ban_turns"].append(g.turn + 1)
	g.refresh_scaling()
	_check(SimpleAI._guaranteed_face_damage(g, 0, [rusco]) == power - 3, label + ": predicts spill")
	SimpleAI.step(g, 0)
	_check(g.combat_system().declared_attackers.has(rusco.uid) == should_attack, label + ": declaration")


func _frenzy_setup(enemy_hp: int, own_hp: int, blockers: bool) -> GameState:
	var g := _game()
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.players[0]["leader_hp"] = own_hp
	g.players[1]["leader_hp"] = enemy_hp
	g.players[0]["mana_sources"] = [true, true, true, true]
	g._sync_mana(0)
	var rusco := _unit(g, 0, "rusco")
	rusco.shield = true
	if blockers:
		var rival := _plain_blocker(g)
		rival.atk = 2
		rival.hp = 3
		rival.keywords.erase("ataque_duplo")
		rival.keywords.erase("voo")
	g.players[1]["attack_ban_turns"].append(g.turn + 1)
	for i in 2:
		g.players[0]["hand"].append(Card.new(g._uid(), "frenesi_escarlate", 0, "hand"))
	g.refresh_scaling()
	return g


func _declare_frenzy_attack(g: GameState, blocked: bool) -> void:
	g.phase = "combat"
	var combat := g.combat_system()
	combat.start_attacks()
	SimpleAI.step(g, 0)
	_check(not combat.declared_attackers.is_empty(), "Frenesi: declares the unbuffed attack")
	if blocked and not combat.declared_attackers.is_empty():
		g.stack.clear()
		combat.start_blockers()
		var rival: Card = g.players[1]["board"][0]
		_check(combat.assign_blocker(1, int(combat.declared_attackers[0]), rival.uid), "Frenesi: opponent assigns the 2/3 blocker")
	g.window = "blockers_response"
	g.step = "blockers_response"
	g.priority = 0
	g.stack.clear()


func _test_frenzy() -> void:
	var g := _frenzy_setup(23, 25, true)
	var card: Card = g.players[0]["hand"][0]
	_check(SimpleAI._plan_card_play(g, 0, card).is_empty(), "Frenesi: holds both versus the 2/3 at 23 life")
	_check(g.players[0]["leader_hp"] == 25 and g.players[0]["hand"].size() == 2, "Frenesi: preview leaves live state intact")
	_declare_frenzy_attack(g, true)
	_check(SimpleAI._plan_card_play(g, 0, card).is_empty(), "Frenesi: still holds both after the real block at 23 life")
	g = _frenzy_setup(7, 25, true)
	_declare_frenzy_attack(g, true)
	card = g.players[0]["hand"][0]
	var rusco: Card = g.players[0]["board"][0]
	_check(SimpleAI._plan_card_play(g, 0, card).get("target", 0) == rusco.uid, "Frenesi: buys the pair if only the pair produces lethal")
	_check(not SimpleAI._try_play_card(g, 0, card).is_empty(), "Frenesi: first play is accepted by the engine")
	SimpleAI._resolve_preview_stack(g)
	card = g.players[0]["hand"][0]
	_check(not SimpleAI._try_play_card(g, 0, card).is_empty(), "Frenesi: completes the pair after the first resolves")
	SimpleAI._resolve_preview_stack(g)
	_check(rusco.atk_total() == 10 and g.hp_left(rusco) == 1 and g.players[0]["leader_hp"] == 21, "Frenesi: real pair pays both life costs and leaves Rusco 10/1")
	g = _frenzy_setup(7, 4, true)
	_declare_frenzy_attack(g, true)
	card = g.players[0]["hand"][0]
	_check(SimpleAI._plan_card_play(g, 0, card).is_empty(), "Frenesi: refuses a lethal pair if the second spell kills its caster")
	g = _frenzy_setup(6, 25, false)
	card = g.players[0]["hand"][0]
	_check(SimpleAI._plan_card_play(g, 0, card).is_empty(), "Frenesi: waits if Rusco will attack anyway")
	_declare_frenzy_attack(g, false)
	_check(not SimpleAI._try_play_card(g, 0, card).is_empty(), "Frenesi: uses one copy for lethal after blockers")
	SimpleAI._resolve_preview_stack(g)
	card = g.players[0]["hand"][0]
	_check(SimpleAI._plan_card_play(g, 0, card).is_empty(), "Frenesi: keeps the second copy when one is enough")


func _test_overload(own_hp: int, attack: int, should_swing: bool, label: String, mixed := false) -> void:
	var g := _game()
	g.players[0]["leader_hp"] = own_hp
	g.players[1]["leader_hp"] = 25
	var good_attacker: Card = null
	for i in (3 if attack == 1 else 4):
		var unit := _plain_blocker(g, 0)
		unit.atk = attack
		unit.hp = 2
		if mixed and i == 0:
			unit.keywords.append("voo")
			good_attacker = unit
	var blocker := _plain_blocker(g)
	blocker.atk = 5
	blocker.hp = 8
	g.refresh_scaling()
	var ready: Array = g.players[0]["board"]
	var expected_damage := (ready.size() - 1) * attack
	_check(SimpleAI._guaranteed_face_damage(g, 0, ready) == expected_damage, label + ": group pressure accounts for the shared blocker")
	SimpleAI.step(g, 0)
	var declared := g.combat_system().declared_attackers
	var expected_count := ready.size() if should_swing else (1 if mixed else 0)
	_check(declared.size() == expected_count and (not mixed or declared.has(good_attacker.uid)), label + ": real AI attack declaration")
	if should_swing and declared.size() == expected_count:
		for i in 24:
			if g.phase != "combat":
				break
			SimpleAI.step(g, g.decider())
		_check(int(g.players[1]["leader_hp"]) == 25 - expected_damage, label + ": actual damage matches the coordinated swing")


func _run() -> void:
	_test_overload(25, 3, true, "overload: accepts one bad exchange for nine face damage")
	_test_overload(25, 3, true, "overload: beats just sending the safe flyer", true)
	_test_overload(5, 3, false, "overload: keeps blockers against a lethal return")
	_test_overload(25, 1, false, "overload: only two damage is not worth a creature")
	_rusco_attack(7, false, false, "trade with 4 damage")
	_rusco_attack(8, false, true, "trade with 5 damage")
	_rusco_attack(9, true, false, "lost unit with 6 damage")
	_rusco_attack(10, true, true, "lost unit with 7 damage")
	_test_frenzy()
	var fight := _drake(25, 25, 2, true, "small counterattack")
	for i in 24:
		if fight.phase != "combat":
			break
		SimpleAI.step(fight, fight.decider())
	_check(int(fight.players[1]["leader_hp"]) == 19, "engine resolves 3 + 3 to the Leader")
	_drake(2, 25, 2, false, "Drake can prevent lethal")
	_drake(2, 6, 2, true, "race ends this turn even when the return is lethal")
	_drake(25, 25, 8, false, "Drake would stop more damage than he deals")
	_drake(25, 25, 8, true, "ground Drake cannot block the flying counterattack", true)
	var g := _game()
	var drake := _unit(g, 0, "drake")
	var defender := _unit(g, 1, "serene")
	g.refresh_scaling()
	_check(SimpleAI._guaranteed_face_damage(g, 0, [drake]) == 0, "both strikes are blocked by a legal blocker")
	defender.stunned = 1
	_check(SimpleAI._guaranteed_face_damage(g, 0, [drake]) == 6 and SimpleAI._next_combat_attackers(g, 1).is_empty(), "stunned opponent cannot block or attack next turn")
	g = _game()
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	var myrra := _unit(g, 0, "myrra")
	var vael := _unit(g, 0, "vael")
	var prior_atk := vael.atk
	g.players[0]["mana_sources"] = [true]
	g._sync_mana(0)
	_check(not g.can_activate(0, myrra.uid), "Myrra cannot activate with one orb and no Battery")
	g.players[0]["mana_sources"] = [true, true]
	g._sync_mana(0)
	_check(g.can_activate(0, myrra.uid), "Myrra can activate with two orbs")
	g.activate(0, myrra.uid, vael.uid)
	for i in 12:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	_check(g.budget(0, true) == 0 and vael.shield and vael.atk == prior_atk + 1, "Myrra pays two and keeps the existing Vael effect")
	_check(String(CardDB.card("myrra").get("text", "")).contains("Ao Ativar (2)"), "Myrra inspection says two")
	quit(1 if failures else 0)
