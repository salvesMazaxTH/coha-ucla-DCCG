extends SceneTree

const OSVERIAN := "osverian_tesselbuck"
const VE := "velmira_curadora_do_acervo"
const RA := "raveld_principe_da_vigilia"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.auto_pass = [false, false]
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	for player in g.players:
		player["leader_id"] = "mali_magarc"
	return g

func _put(g: GameState, p: int, id: String, zone: String) -> Card:
	var unit := Card.new(g._uid(), id, p, zone)
	if zone == "board":
		unit.enter_board(false)
		unit.sick = false
	g.players[p][zone].append(unit)
	return unit

func _resolve(g: GameState) -> void:
	for i in range(24):
		if g.stack.is_empty() or g.phase == "search":
			return
		g.stack_system().pass_once()

func _osverian() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var spell := _put(g, q, "labareda", "graveyard")
	_put(g, p, "labareda", "graveyard")
	_put(g, q, "cassian", "graveyard")
	var os := _put(g, p, OSVERIAN, "board")
	g._begin_enter(p, os, 0, false, false)
	_resolve(g)
	_check(g.phase == "search" and g.pending_search.get("cards", []) == [{"uid": spell.uid, "card_id": spell.card_id}],
		"Osvérian offers only spells in the rival grave")
	if g.phase != "search":
		return
	g.choose_search(p, 0)
	_check(g.phase == "search", "Osvérian must choose if there is a spell")
	g.choose_search(p, spell.uid)
	var copy: Card = g.players[p]["hand"].back()
	_check(copy.uid != spell.uid and copy.card_id == spell.card_id and copy.owner == p and spell in g.players[q]["graveyard"],
		"fresh copy, rival original stays")
	_check(g.cost_of(p, copy.data(), copy) == int(spell.data()["cost"]) and g.speed_of(copy.data()) == g.speed_of(spell.data()),
		"copy retains printed cost and speed")

func _velmira() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var vel := _put(g, p, VE, "board")
	var vampire := _put(g, p, OSVERIAN, "graveyard")
	_put(g, p, "rato_de_esgoto", "graveyard")
	_put(g, q, RA, "graveyard")
	var spell := Card.new(g._uid(), "labareda", q, "stack")
	g._announce_spell_cast(q, spell, spell.data())
	g.fire_trigger(vel, "on_turn_end")
	g.check_state()
	_resolve(g)
	_check(g.phase != "search", "rival cast does not qualify")
	spell = Card.new(g._uid(), "labareda", p, "stack")
	g._announce_spell_cast(p, spell, spell.data())
	g.fire_trigger(vel, "on_turn_end")
	g.check_state()
	_resolve(g)
	_check(g.phase == "search" and g.pending_search.get("cards", []) == [{"uid": vampire.uid, "card_id": vampire.card_id}],
		"own cast offers only own Vampires")
	if g.phase != "search":
		return
	g.choose_search(p, vampire.uid)
	_check(vampire in g.players[p]["hand"] and vampire not in g.players[p]["graveyard"],
		"Velmira returns original card, not a copy")
	_put(g, p, RA, "graveyard")
	g.turn += 1
	g.fire_trigger(vel, "on_turn_end")
	g.check_state()
	_resolve(g)
	_check(g.phase != "search", "the previous turn's cast does not qualify")

func _raveld() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var rav := _put(g, p, RA, "board")
	var v1 := _put(g, p, OSVERIAN, "board")
	var v2 := _put(g, p, VE, "board")
	var other := _put(g, p, "rato_de_esgoto", "board")
	_put(g, p, "cassian", "board")
	var c := g.combat_system()
	rav.sick = true
	_check(rav.has_kw("prontidao") and not g.can_attack(rav), "Prontidão, not Rompante")
	rav.sick = false
	c.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	for attacker in [rav, v1, v2, other]:
		_check(c.toggle_attacker(p, attacker.uid), "can select attacker")
	var before := int(g.players[q]["leader_hp"])
	_check(c.declare_attackers(p), "declares group")
	_resolve(g)
	_check(int(g.players[q]["leader_hp"]) == before - 4, "Raveld counts only the two other attacking Vampires")
	_check(not rav.exhausted, "Prontidão keeps Raveld ready")

func _run() -> void:
	for id in [OSVERIAN, VE, RA]:
		var cd := CardDB.card(id)
		_check(cd.get("set", -1) == 3 and "vampiro" in cd.get("tribe", [])
			and CardDB.errors().filter(func(e): return id in e).is_empty(), id + ": valid set 3 Vampire")
		var art := String(cd.get("art", ""))
		_check(ResourceLoader.exists("res://assets/portraits/" + art)
			and ResourceLoader.exists("res://assets/portrait_thumbs/" + art), id + ": portrait and mobile thumbnail imported")
	_osverian()
	_velmira()
	_raveld()
	quit(1 if failures else 0)
