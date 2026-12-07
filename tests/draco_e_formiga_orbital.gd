extends SceneTree

const DRACO := "draco_lanca_aerea"
const ANT := "formiga_orbital"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _put(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	g.players[p].board.append(c)
	return c

func _settle(g: GameState) -> void:
	g.stack_system().settle()
	for i in 20:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func _run() -> void:
	_check(CardDB.errors().is_empty(), "card catalog validates")
	for id in [DRACO, ANT]:
		var cd := CardDB.card(id)
		_check(CardDB.set_number_of(cd) == 2 and DeckDB.is_deckable(id), id + " is deckable in Nuliterra")
		_check(ResourceLoader.exists("res://assets/portraits/" + cd.art)
			and ResourceLoader.exists("res://assets/portrait_thumbs/" + cd.art), id + " has imported portrait and thumbnail")
	_check(CardDB.card(DRACO).name == "Draco Lança-Aérea", "uses the new display name")
	_check(CardDB.card(ANT).essence == "neutra" and CardDB.card(ANT).rarity == "epic", "Formiga is Neutral and Epic")
	_check(not DeckDB.is_outside_leader_domain("vaelor_valkaitor", DRACO), "Draco fits Vaelor's Fúria deck")

	var g := GameState.new("fogo", "agua", 211)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	var p := g.active
	var q := g.opponent(p)
	var draco := _put(g, p, DRACO)
	var ant := _put(g, p, ANT)
	var blocker := _put(g, q, "rato_de_esgoto")
	draco.sick = false
	ant.sick = true
	_check(draco.has_kw("voo") and draco.rapidez_total() == 1 and CardDB.card(DRACO).tribe.has("dragao"),
		"Draco is a fast flying Dragon")
	_check(ant.has_kw("rompante") and ant.rapidez_total() == 1 and ant.has_kw("esquiva") and g.can_attack(ant),
		"Formiga can attack on arrival and has Rapidez 1 and Esquiva")
	var before := int(g.players[p]["temporary_mana"])
	var combat := g.combat_system()
	combat.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(combat.toggle_attacker(p, draco.uid) and combat.toggle_attacker(p, ant.uid)
		and combat.declare_attackers(p), "both creatures can be declared in a real attack")
	_settle(g)
	_check(int(g.players[p]["temporary_mana"]) == before + 1, "Draco generates one temporary Momentum orb on attack")
	g.fire_trigger(draco, "on_attack")
	_settle(g)
	_check(int(g.players[p]["temporary_mana"]) == before + 1, "Draco does not generate a second orb in the same turn")
	g.combat_damage = true
	var dodged := g.deal_combat_damage(ant.uid, 1, blocker)
	_check(dodged == 0 and ant.damage == 0, "Formiga dodges the first strike from a slower creature")
	_check(g.deal_combat_damage(ant.uid, 1, blocker) == 1, "Esquiva does not dodge the second strike on the same turn")
	g.combat_damage = false
	quit(1 if failures else 0)
