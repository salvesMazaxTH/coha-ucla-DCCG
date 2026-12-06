extends SceneTree

const VAELOR := "vaelor_valkaitor"
const PRIMORDIAL := "liam_tornagron"
const DRACONIC_ALLY := "drake"
const TRANSFORMATION := "alexa_neruvya_primordial"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	_check(CardDB.errors().is_empty(), "catalog validates: %s" % [CardDB.errors()])
	_check(DeckDB.resolved_incarnation_id(VAELOR) == VAELOR and CardDB.leader_starting_hp(CardDB.leader(VAELOR)) == 25,
		"Vaelor is his own Encarnação and starts at 25")
	_check(not DeckDB.is_outside_leader_domain(VAELOR, PRIMORDIAL) and DeckDB.is_outside_leader_domain("ronan", PRIMORDIAL),
		"the Primordial Dragon exception belongs to Vaelor")
	_check(DeckDB.is_outside_leader_domain(VAELOR, DRACONIC_ALLY), "Black Dragon alone does not qualify for deckbuilding")
	_check(not DeckDB.is_deckable(TRANSFORMATION, VAELOR), "transformation-only Primordials are still not deckable")
	var pool: Array = CardDB.data()["cards"].keys().filter(func(id):
		return DeckDB.is_deckable(id, VAELOR) and DeckDB.is_card_visible(id) and not DeckDB.is_card_banned(id))
	var filled := DeckAutofill.complete(VAELOR, VAELOR, {VAELOR: 1, PRIMORDIAL: 1}, pool, "combo", "tribal")
	_check(filled.added == 28 and DeckDB.validate_cards(VAELOR, filled.cards).is_empty(), "autofill makes a legal Vaelor deck")
	var payload: Dictionary = DeckCode.decode(DeckCode.encode("Valkaitor", VAELOR, VAELOR, filled.cards)).get("payload", {})
	_check(payload.get("leader", "") == VAELOR and DeckDB.check_incoming(payload).errors.is_empty(),
		"deckcode and server allow the same off-domain cards")
	_check_elite_cap()
	_check_attack()
	quit(1 if failures else 0)

func _check_elite_cap() -> void:
	var catalog: Dictionary = CardDB.data()["cards"]
	var at_cap := {VAELOR: 1}
	var limited := ""
	for i in 17:
		var id := "vaelor_test_%02d" % i
		catalog[id] = {"name": id, "rarity": "champion", "essence": "furia", "type": "unit", "atk": 2, "hp": 2}
		if i < 16:
			at_cap[id] = 1
		else:
			limited = id
	var builder = load("res://scripts/ui/deck_builder.gd").new()
	builder._leader = VAELOR
	builder._incarnation_id = VAELOR
	builder._cards = at_cap.duplicate()
	_check(builder._legally_addable([limited, PRIMORDIAL, DRACONIC_ALLY]) == [PRIMORDIAL],
		"legal-editor filter allows an off-domain Primordial at the 16-champion cap")
	builder._add_card(PRIMORDIAL)
	_check(builder._cards.get(PRIMORDIAL, 0) == 1, "the editor adds it")
	builder.free()
	for i in 6:
		var id := "vaelor_common_%02d" % i
		catalog[id] = {"name": id, "rarity": "uncommon", "essence": "furia", "type": "unit", "cost": 2, "atk": 2, "hp": 2}
		at_cap[id] = 2
	var almost := at_cap.duplicate()
	almost["vaelor_common_00"] = 1
	var filled := DeckAutofill.complete(VAELOR, VAELOR, almost, [limited, PRIMORDIAL], "aggro", "")
	_check(filled.cards.has(PRIMORDIAL) and not filled.cards.has(limited), "autofill skips a counted Champion at cap but adds the Primordial")
	var legal := at_cap.duplicate()
	legal[PRIMORDIAL] = 1
	var stats := DeckDB.stats(VAELOR, legal)
	var incoming := {"leader": VAELOR, "cards": legal}
	_check(stats.elite == 16 and stats.elite_exempt == 2 and DeckDB.check_incoming(incoming).errors.is_empty(),
		"18 Champions total are legal when two are exempt")
	legal["vaelor_common_00"] = 1
	legal[limited] = 1
	_check(DeckDB.check_incoming(incoming).errors.any(func(msg): return "máximo 16" in msg),
		"a 17th counted Champion still fails")
	legal.erase(limited)
	legal[PRIMORDIAL] = 2
	_check(DeckDB.check_incoming(incoming).errors.any(func(msg): return "mais de 1" in msg),
		"an exempt Champion still has a one-copy limit")
	for id in catalog.keys():
		if String(id).begins_with("vaelor_test_") or String(id).begins_with("vaelor_common_"):
			catalog.erase(id)

func _check_attack() -> void:
	var game := GameState.new("fogo", "fogo", 121)
	game.choose_opening_hand(0, false)
	game.choose_opening_hand(1, false)
	var source := _place(game, VAELOR, 0)
	var primordial := _place(game, PRIMORDIAL, 0)
	var black_dragon := _place(game, DRACONIC_ALLY, 0)
	var other := _place(game, "torren", 0)
	var enemy := _place(game, PRIMORDIAL, 1)
	game.fire_trigger(source, "on_attack")
	game.stack_system().settle()
	for i in 8:
		if game.stack.is_empty():
			break
		game.pass_priority(game.priority)
	_check(primordial.temp_atk == 1 and black_dragon.temp_atk == 1 and source.temp_atk == 0 and other.temp_atk == 0 and enemy.temp_atk == 0,
		"on attack grants temporary +1 only to other allied dragons, including Black Dragons")

func _place(game: GameState, id: String, player: int) -> Card:
	var card := Card.new(game._uid(), id, player)
	game._summon(player, card, false, 0, {}, false, -1, false, true)
	return card
