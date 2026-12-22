extends SceneTree
## Uses the catalog card and the real declared-attack/block/damage/stack flow.

const ID := "lucretia"
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1


func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.priority = g.active
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	for player in g.players:
		player["leader_id"] = "mali_magarc"
		player.hand.clear()
	return g


func _unit(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c


func _fixture(g: GameState, p: int, power: int, health: int, tags := []) -> Card:
	var id := "lucretia_test_%d" % g._uid()
	CardDB.data().cards[id] = {"name": id, "type": "unit", "atk": power, "hp": health,
		"keywords": tags, "effects": [], "cost": 1, "rarity": "uncommon", "essence": "neutra"}
	return _unit(g, id, p)


func _engage(g: GameState, attacker: Card, blockers: Array) -> bool:
	var p := g.active
	var q := g.opponent(p)
	var combat := g.combat_system()
	var stack := g.stack_system()
	combat.start_combat(p)
	stack.pass_once()
	stack.pass_once()
	if not combat.toggle_attacker(p, attacker.uid) or not combat.declare_attackers(p):
		return false
	stack.pass_once()
	stack.pass_once()
	for blocker: Card in blockers:
		if not combat.assign_blocker(q, attacker.uid, blocker.uid):
			return false
	if not combat.confirm_blockers(q):
		return false
	stack.pass_once()
	stack.pass_once()
	if g.window == "damage_assignment":
		_check(combat.damage_assignments_are_legal(), "legal default split")
		combat.confirm_damage_assignments(p)
	return g.window == "end_combat"


func _case(kind: String) -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var a := _unit(g, ID, p)
	var b := _fixture(g, q, 2, 3)
	var c := _fixture(g, q, 2, 3)
	var blockers: Array = [b, c]
	if kind == "tall":
		blockers = [_fixture(g, q, 5, 9)]
	elif kind == "eight":
		blockers = [_fixture(g, q, 4, 8)]
	elif kind == "split":
		blockers = [_fixture(g, q, 2, 6), _fixture(g, q, 2, 6)]
	elif kind == "faster":
		blockers = [_fixture(g, q, 4, 5)]
		blockers[0].rapidez = 2
	elif kind == "fast":
		blockers = [_fixture(g, q, 5, 4)]
		blockers[0].rapidez = 3
	elif kind == "open":
		blockers = []
	elif kind == "three":
		blockers.append(_fixture(g, q, 1, 5))
	elif kind == "shield":
		b.shield = true
	elif kind == "same_speed":
		b.rapidez = 3
		c.rapidez = 3
	elif kind == "nullify":
		_check(not a.nullify_constants(), "Lucretia has no Constante to remove")
	elif kind == "silence":
		a.silence()
	var face_before: int = g.players[q]["leader_hp"]
	_check(_engage(g, a, blockers), "combat finishes: " + kind)
	_check(face_before - int(g.players[q]["leader_hp"]) == (4 if kind == "open" else 0), "leader damage: " + kind)
	var events := g.flush_events()
	var spectral := events.filter(func(e): return e.get("type") == "spectral_opening" and e.get("src") == a.uid)
	var expected := 0 if kind in ["open", "silence"] else blockers.size()
	_check(spectral.size() == expected, "visual opening count: " + kind)
	var marked := events.filter(func(e): return e.get("src") == a.uid and e.get("spectral_opening", false))
	_check(marked.size() == expected, "only opening outcomes marked: " + kind)
	if kind == "shield":
		_check(marked.any(func(e): return e.get("type") == "shield_break" and e.get("uid") == b.uid), "opening shield impact marked")

	match kind:
		"three":
			_check(blockers.all(func(unit: Card) -> bool: return unit.zone != "board") and a.damage == 0, "three blockers each take full strike")
		"open":
			_check(a.zone == "board", "unblocked attacker alive")
		"tall":
			_check(a.zone != "board" and blockers[0].zone == "board" and blockers[0].damage == 8, "tall blocker survives both strikes and answers Lucretia")
		"eight":
			_check(blockers[0].zone != "board" and a.zone == "board" and a.damage == 0, "4 opening + 4 normal strike kills an 8 HP blocker")
		"split":
			_check(blockers.all(func(unit: Card) -> bool: return unit.zone != "board") and a.damage == 0, "opening damage against both; normal strike splits 2+2")
		"faster":
			_check(a.zone != "board" and blockers[0].zone == "board" and blockers[0].damage == 4, "Rapidez 2 can kill her before the normal strike")
		"fast":
			_check(a.zone != "board" and blockers[0].zone != "board", "Rapidez 3 blocker retaliates in the opening wave")
		"shield":
			_check(b.zone != "board" and not b.shield and c.zone != "board" and a.damage == 0, "shield absorbs only its own full strike")
		"same_speed":
			_check(b.zone != "board" and c.zone != "board" and a.zone != "board", "simultaneous strikes still retaliate")
		"silence":
			_check(b.zone != "board" and c.zone == "board" and c.damage == 1, "normal split after removing ability")
		_:
			_check(b.zone != "board" and c.zone != "board" and a.zone == "board" and a.damage == 0, "full damage to both before retaliation")


func _run() -> void:
	var cd := CardDB.card(ID)
	_check(cd.get("cost") == 5 and cd.get("atk") == 4 and cd.get("hp") == 4 and cd.get("rapidez") == 1 and cd.get("rarity") == "champion" and not cd.get("unreleased", false), "catalog stats")
	_check(cd.get("keywords").has("rompante") and cd.get("keywords").has("intimidacao"), "keywords")
	_check(not CardDB.errors().any(func(error: String) -> bool: return ID in error), "catalog validates")
	var image := CardView.raw_art_texture(cd["art"])
	_check(image != null and image.get_size() == Vector2(1024, 1536), "CardView loads approved portrait")
	var g := _game()
	var p := g.active
	var a := _unit(g, ID, p)
	var b := _fixture(g, g.opponent(p), 2, 3)
	var c := _fixture(g, g.opponent(p), 2, 3)
	var cache := {}
	var forecast := SimpleAI._block_exchange(SimpleAI._block_body(g, a, cache), SimpleAI._block_body(g, b, cache), SimpleAI._block_body(g, c, cache), false)
	_check(forecast.x == 0 and forecast.y < -10, "AI forecasts both blockers lost")
	for kind in ["open", "tall", "eight", "split", "faster", "fast", "shield", "same_speed", "nullify", "silence", "multi", "three"]:
		_case(kind)
	quit(failures)
