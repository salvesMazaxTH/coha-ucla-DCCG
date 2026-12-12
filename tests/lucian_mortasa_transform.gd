extends SceneTree

const BASE := "lucian_mortasa"
const FORM := "lucian_mortasa_primordial"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + detail)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	return g

func _put(g: GameState, p: int, id: String) -> Card:
	var unit := Card.new(g._uid(), id, p, "board")
	unit.enter_board(false)
	g.players[p]["board"].append(unit)
	return unit

func _face_labels(cd: Dictionary) -> Array[String]:
	var view := CardView.new()
	var labels: Array[String] = []
	for line in view._panel_lines(cd):
		for label in line:
			labels.append(String(label[0]))
	view.free()
	return labels


func _check_transform_sickness() -> void:
	for started_sick in [false, true]:
		var g := _game()
		g.gain_momentum(0, 10)
		var mali := _put(g, 0, "mali_magarc")
		mali.sick = started_sick
		g.transform(0, mali.uid)
		_check(mali.card_id == "mali_magarc_primordial" and mali.sick == started_sick,
			"paid Transformar preserves sickness: %s" % started_sick)
		_check(g.can_attack(mali) != started_sick, "transformed Mali attack eligibility matches sickness")
		_check(g.can_activate(0, mali.uid) != started_sick, "transformed Mali exhaust eligibility matches sickness")
		if not started_sick:
			g.activate(0, mali.uid)
			_check(mali.exhausted, "ready Mali can actually activate and exhaust")

		g = _game()
		var lucian := _put(g, 0, BASE)
		lucian.sick = started_sick
		lucian.damage = lucian.hp
		g.check_state()
		_check(lucian.card_id == FORM and lucian.sick == started_sick and g.can_attack(lucian) != started_sick,
			"death-replacement transform preserves sickness and attack eligibility: %s" % started_sick)

	var g := _game()
	var wanessa := _put(g, 0, "princesa_wanessa")
	_check(wanessa.sick and not g.can_attack(wanessa), "fresh Princesa Wanessa cannot attack before transforming")
	g.set_snowball_level(0, GameState.SNOWBALL_GRANDE_AT)
	g.settle_state()
	g.stack_system().settle()
	for _pass in 8:
		if wanessa.card_id == "wanessa_tempesfrost":
			break
		g.pass_priority(g.decider())
	_check(wanessa.card_id == "wanessa_tempesfrost" and wanessa.sick and g.has_kw(wanessa, "rompante") and g.can_attack(wanessa),
		"Snowball-triggered Wanessa can attack thanks to printed Rompante despite still being fresh")
	wanessa.exhausted = true
	_check(not g.can_attack(wanessa), "Rompante does not override exhaustion")
	for id in ["cassian_garras", FORM, "tony_raiturus_primordial"]:
		_check(not CardDB.card(id)["keywords"].has("rompante"), "%s no longer has Rompante in its transformed form" % id)
	_check(CardDB.card("tony_raiturus")["keywords"].has("rompante"), "ordinary Tony keeps printed Rompante")


func _run() -> void:
	_check_transform_sickness()
	var printed: Dictionary = CardDB.card(BASE)
	var tags := _face_labels(printed)
	_check(tags.has("Condicional") and not tags.has("Ao Morrer"), "Lucian face labels the death replacement Condicional")
	var normal_tags := _face_labels(CardDB.card("diabrete_eletrico"))
	_check(normal_tags.has("Ao Morrer") and not normal_tags.has("Condicional"), "normal death trigger retains Ao Morrer")
	var mixed := printed.duplicate(true)
	mixed["effects"].append({"trigger": "on_death", "action": "draw", "count": 1})
	var mixed_tags := _face_labels(mixed)
	_check(mixed_tags.has("Condicional") and mixed_tags.has("Ao Morrer"), "card with both rules shows both distinct face tags")
	var rules: String = printed["text"]
	_check(rules.begins_with("Condicional:") and "[b]" in CardView.colorize_rules(rules), "overlay rules prefix is present and highlighted")
	for filled in [false, true]:
		var g := _game()
		_put(g, 0, "coveiro_bis")
		var lucian := _put(g, 0, BASE)
		var foe := _put(g, 1, "coveiro_bis")
		if filled:
			while g.has_free_slot(0):
				_put(g, 0, "coveiro_bis")
		var uid := lucian.uid
		var before: int = g.players[1]["leader_hp"]
		lucian.atk += 2
		lucian.hp += 3
		lucian.record_stat_change("test", "", {"atk": 2, "hp": 3})
		lucian.atk -= 3
		lucian.record_stat_change("test", "", {"atk": -3})
		lucian.temp_atk = 1
		lucian.record_stat_change("test", "end_turn", {"atk": 3})
		lucian.record_stat_change("test", "end_turn", {"atk": -2})
		lucian.armor = 2
		lucian.shield = true
		lucian.keywords.append("prontidao")
		lucian.keywords.append("pacifista")
		lucian.keywords_until_owner_turn_end.append("pacifista")
		lucian.dot_markers = {"veneno": 2, "queimadura": 1}
		lucian.unripe_dot_markers = {"veneno": 1}
		lucian.frozen = 1
		lucian.stunned = 1
		lucian.condemned_turn = g.turn + 2
		lucian.heal_blocked_until = g.turn + 2
		lucian.exhausted = true
		lucian.keywords.append("voo")
		lucian.temp_keywords.append("voo")
		lucian.damage = 50
		g.check_state()
		_check(g.find_unit(uid) == lucian and lucian.card_id == FORM and g.players[0]["board"][1] == lucian, "transforms in same slot and instance; full board: %s" % filled)
		_check(g.players[0]["board"].filter(func(c: Card): return c.card_id == FORM).size() == 1, "Coveiro cannot make a second form")
		_check(g.players[0]["graveyard"].is_empty(), "Lucian never goes to grave")
		var events := g.flush_events()
		_check(not events.any(func(e): return e.get("type") in ["death", "summon"] and e.get("uid") == uid), "emits no death or summon event for Lucian")
		_check(lucian.keywords.has("voo") and not lucian.temp_keywords.has("voo"), "printed Voo cannot expire with a temporary gift")
		_check(lucian.damage == 0 and lucian.hp_left() == 8 and lucian.atk == 7 and lucian.temp_atk == 3, "full Vida, permanent and temporary buffs, no penalties")
		_check(lucian.dot_markers.is_empty() and lucian.unripe_dot_markers.is_empty() and lucian.frozen == 0 and lucian.stunned == 0
			and lucian.condemned_turn == 0 and lucian.heal_blocked_until == -1 and not lucian.keywords.has("pacifista"), "negative statuses cleansed")
		_check(lucian.shield and lucian.armor == 2 and lucian.keywords.has("prontidao") and lucian.exhausted, "positive modifiers and exhaustion retained")
		_check(g.players[1]["leader_hp"] == before - 4 and foe.damage == 2, "Primordial effect deals 4 to the enemy leader and 2 to the enemy unit, once")
		lucian.damage = 50
		g.check_state()
		_check(g.find_unit(uid) == null and g.players[0]["graveyard"].has(lucian), "Primordial dies normally")
	var g := _game()
	var lucian := _put(g, 0, BASE)
	lucian.silence()
	lucian.damage = 50
	g.check_state()
	_check(lucian.card_id == BASE and g.players[0]["graveyard"].has(lucian), "Silence disables the transformation")
	g = _game()
	lucian = _put(g, 0, BASE)
	g.banish_unit(lucian)
	_check(lucian.card_id == BASE and g.players[0]["banished"].has(lucian), "direct banish is not death")
	quit(failures)
