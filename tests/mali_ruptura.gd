extends SceneTree

const FINISHER := "ruptura_de_magarc"
const MALI := "mali_magarc"
const GUARDA := "quem_guarda_tem"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	for p in 2:
		g.players[p]["leader_id"] = MALI
		g.players[p]["leader_hp"] = 25
		g.players[p]["mana_sources"] = [true, true, true, true, true, true, true, true, true, true]
		g.players[p]["temporary_mana"] = 0
		g.players[p]["battery"] = 0
		g._sync_mana(p)
	return g

func _give(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "hand")
	g.players[p]["hand"].append(c)
	return c

func _drain(g: GameState) -> void:
	for i in 24:
		if g.phase in ["search", "over"] or (g.stack.is_empty() and not g.summon_window):
			break
		g.pass_priority(g.decider())

func _cast(g: GameState, id: String, p := 0) -> void:
	var c := _give(g, p, id)
	g.play_card(p, c.uid)
	_drain(g)
	_check(c.zone != "hand", "cast " + id)

func _cast_mali(g: GameState) -> Card:
	_cast(g, MALI)
	for c: Card in g.players[0]["board"]:
		if c.card_id == MALI:
			return c
	return null

func _finisher(g: GameState) -> Card:
	for c: Card in g.players[0]["hand"]:
		if c.card_id == FINISHER:
			return c
	return null

func _run() -> void:
	_check(CardDB.errors().is_empty(), "catalog validates")
	_check(not DeckDB.is_deckable(FINISHER) and CardDB.card(FINISHER).cost == 1, "finisher costs one and is not deckable")
	_check(CardDB.leader(MALI).incarnation == MALI, "Leader retains his Incarnation")
	for i in 6:
		CardDB.data()["cards"]["test_mali_spell_%d" % i] = {
			"name": "Spell %d" % i, "type": "spell", "cost": 1,
			"speed": "instantaneo", "essence": "neutra", "effects": []
		}
	CardDB.data()["cards"]["test_mali_remove"] = {
		"name": "Remove", "type": "spell", "cost": 1,
		"speed": "instantaneo", "essence": "neutra",
		"effects": [{"trigger": "on_play", "action": "damage", "amount": 20, "target": "enemy_unit"}]
	}
	var g := _game()
	_cast(g, "test_mali_spell_0")
	_cast(g, "test_mali_spell_1")
	var mali := _cast_mali(g)
	var rupture := _finisher(g)
	_check(mali != null and rupture != null, "actual Mali cast creates Ruptura in hand")
	_cast(g, "test_mali_spell_2")
	_cast(g, "test_mali_spell_3")
	_cast(g, "test_mali_spell_4")
	_check(mali.atk == 2 and not mali.magic_shield and mali.event_counters().is_empty(), "Mali does not grow with spells")
	g.play_card(0, rupture.uid)
	_drain(g)
	_check(g.players[1].leader_hp == 0 and g.phase == "over", "five distinct names before and after Mali deal 25")

	g = _game()
	_cast(g, "test_mali_spell_5")
	g.turn += 1
	_cast(g, "test_mali_spell_0")
	_cast(g, "test_mali_spell_0")
	g.priority = 1
	_cast(g, "test_mali_spell_1", 1)
	mali = _cast_mali(g)
	rupture = _finisher(g)
	g.play_card(0, rupture.uid)
	_drain(g)
	_check(g.players[1].leader_hp == 20, "previous turn, opponent, repeated names and Ruptura itself do not count")

	g = _game()
	_cast(g, "test_mali_spell_0")
	mali = _cast_mali(g)
	rupture = _finisher(g)
	g.play_card(0, rupture.uid)
	if g.priority != 1:
		g.pass_priority(g.priority)
	g.play_card(1, _give(g, 1, "test_mali_remove").uid, mali.uid)
	_drain(g)
	_check(g.find_unit(mali.uid) == null and g.players[1].leader_hp == 25, "opponent can kill Mali in response; Leader card alone is insufficient")

	g = _game()
	var spell := Card.new(g._uid(), "test_mali_spell_0", 0, "graveyard")
	var unit := Card.new(g._uid(), MALI, 0, "graveyard")
	var opponent_spell := Card.new(g._uid(), "test_mali_spell_1", 1, "graveyard")
	g.players[0]["graveyard"].append_array([spell, unit])
	g.players[1]["graveyard"].append(opponent_spell)
	_cast(g, GUARDA)
	_check(g.phase == "search" and g.pending_search.get("cards", []).size() == 1 and g.pending_search["cards"][0]["uid"] == spell.uid,
		"Quem Guarda, Tem offers only own spells")
	g.choose_search(0, spell.uid)
	_check(spell.zone == "hand" and g.players[0]["hand"].has(spell) and not g.players[0]["graveyard"].has(spell),
		"recovers the original, without duplicating or casting it")
	_check(g.players[0]["momentum"] == 7 and g.players[1]["leader_hp"] == 25 and g.distinct_spell_names_cast(0) == 1,
		"Quem Guarda, Tem costs 3, deals no damage and counts as one spell")
	g = _game()
	var ritual := Card.new(g._uid(), "ritual_do_degelo", 0, "graveyard")
	g.players[0]["graveyard"].append(ritual)
	_cast(g, GUARDA)
	g.choose_search(0, ritual.uid)
	if g.priority != 0:
		g.pass_priority(g.priority)
	g.play_card(0, ritual.uid)
	_drain(g)
	_cast(g, "carga_acumulada")
	mali = _cast_mali(g)
	if mali == null:
		quit(1)
		return
	for id in ["afiar_a_lamina", "pico_de_corrente"]:
		g.play_card(0, _give(g, 0, id).uid, mali.uid)
		_drain(g)
	rupture = _finisher(g)
	g.play_card(0, rupture.uid)
	_drain(g)
	_check(g.players[1]["leader_hp"] == 0 and g.phase == "over",
		"full OTK with catalog cards, ten starting orbs and Quem Guarda recovering Ritual")
	g = _game()
	mali = _cast_mali(g)
	if mali == null:
		quit(1)
		return
	g.turn += 2
	g.players[0]["mana_sources"] = [true, true, true, true, true, true, true, true, true, true]
	g._sync_mana(0)
	g.players[1]["leader_hp"] = 60
	for i in 4:
		_cast(g, "test_mali_spell_%d" % i)
	g.transform(0, mali.uid)
	_drain(g)
	_check(mali.card_id == "mali_magarc_primordial" and g.players[0]["board"].size() == 1, "only the transformed Mali is on the board")
	g.activate(0, mali.uid)
	_drain(g)
	_check(int(g.players[0]["spell_echo_source"]) == mali.uid, "Primordial arms his real Echo ability")
	rupture = _finisher(g)
	g.play_card(0, rupture.uid)
	_drain(g)
	_check(g.players[1]["leader_hp"] == 20 and int(g.players[0]["spell_echo_source"]) == 0,
		"with Primordial alone, four different spells let Ruptura plus Echo deal 40")
	quit(1 if failures else 0)
