extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	const ID := "dragao_filhote"
	var data := CardDB.card(ID)
	_check(CardDB.errors().is_empty() and CardDB.set_number_of(data) == 2 and DeckDB.is_deckable(ID, "vaelor_valkaitor"), "catalog loads an independent, deckable Nuliterra card")
	_check(not DeckDB.is_outside_leader_domain("vaelor_valkaitor", ID) and int(data.cost) == 2 and data.tribe == ["dragao"], "works with Fúria and Dragon synergies")
	_check(ResourceLoader.exists("res://assets/portraits/" + data.art) and ResourceLoader.exists("res://assets/portrait_thumbs/" + data.art), "portrait and thumbnail are imported")
	var g := GameState.new("fogo", "agua", 887)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.summon_window = false
	g.window = ""
	g.stack.clear()
	var p := g.active
	var q := g.opponent(p)
	var enemy := _put(g, q, "leone_daverio")
	var other_enemy := _put(g, q, "leone_daverio")
	var ally := _put(g, p, "leone_daverio")
	var baby := Card.new(g._uid(), ID, p)
	g._summon(p, baby, false, 0, {}, true, -1, true)
	_check(g.phase == "enter_target" and g.enter_spec(data) == "enemy_unit", "on enter prompts for a single enemy creature")
	g.choose_enter_target(p, enemy.uid)
	for i in 20:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	_check(enemy.damage == 1 and int(enemy.dot_markers.get("queimadura", 0)) == 1, "one damage and Burn on the selected creature")
	_check(ally.damage == 0 and other_enemy.damage == 0 and int(other_enemy.dot_markers.get("queimadura", 0)) == 0 and g.leader_dot_markers(q, "queimadura") == 0,
		"no effect on other creatures or the enemy Leader")
	g.resolve_dot(enemy, "queimadura")
	_check(enemy.damage == 3 and int(enemy.dot_markers.get("queimadura", 0)) == 1, "uses normal persistent half-life Burn")
	quit(1 if failures else 0)

func _put(g: GameState, owner: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, owner)
	g._summon(owner, c, false, 0, {}, false, -1, false, true)
	return c
