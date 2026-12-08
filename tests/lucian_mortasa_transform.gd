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

func _run() -> void:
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
		_check(g.players[1]["leader_hp"] == before - 3 and foe.damage == 1, "Primordial effect runs once")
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
