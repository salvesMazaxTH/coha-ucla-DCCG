extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _roles(cards: Dictionary, incarnation: String) -> Dictionary:
	var counts := {"control_draw": 0, "control_point": 0, "control_area": 0}
	for id in cards:
		var n := int(cards[id]) - (1 if id == incarnation else 0)
		var traits := DeckAutofill.traits_of(CardDB.card(id))
		for role in counts:
			if traits[role]:
				counts[role] += n
	return counts

func _run() -> void:
	check(DeckAutofill.traits_of(CardDB.card("afogar")).control_point, "Afogar is point removal")
	check(DeckAutofill.traits_of(CardDB.card("julgamento_da_era_afogada")).control_area, "all-unit sweeper is area removal")
	check(DeckAutofill.traits_of(CardDB.card("tecnomante")).control_draw, "discounted draw is actual draw")
	for fx in [
		{"action": "scry", "amount": 2},
		{"action": "draw", "target": "enemy_leader", "amount": 2},
		{"action": "damage", "target": "enemy_leader", "amount": 4},
		{"action": "freeze", "target": "all_enemy_units"},
		{"action": "damage", "target": "ally_unit", "amount": 4},
	]:
		var false_positive := DeckAutofill.traits_of({"effects": [fx]})
		check(not false_positive.control_draw and not false_positive.control_point and not false_positive.control_area,
			"does not mistake %s/%s for a Control role" % [fx.action, fx.get("target", "")])
	var choice := {"action": "choose_effect", "options": [
		{"effects": [{"action": "draw", "amount": 2, "target": "own_leader"}]},
		{"effects": [{"action": "damage", "amount": 3, "target": "enemy_unit_or_leader"}]},
	]}
	var modes := DeckAutofill.traits_of({"effects": [choice]})
	check(modes.control_draw and modes.control_point and not modes.control_area, "recognizes controller's modes")
	choice["chooser"] = "opponent"
	check(not DeckAutofill.traits_of({"effects": [choice]}).control_draw, "opponent's choice is not reliable draw")
	var tested := 0
	for deck_id in ["agua", "fogo"]:
		var leader := String(DeckDB.get_deck(deck_id).leader)
		var inc := DeckDB.resolved_incarnation_id(leader)
		var domains := DeckDB.fixed_domains(leader)
		var pool: Array = CardDB.data()["cards"].keys().filter(func(id):
			return DeckDB.is_deckable(id, leader) and DeckDB.is_card_visible(id) and not DeckDB.is_card_banned(id))
		for focus in ["removal", "late", ""]:
			var result := DeckAutofill.complete(leader, inc, {inc: 1}, pool, "control", focus, domains)
			var roles := _roles(result.cards, inc)
			check(result.added == DeckDB.DECK_SIZE and result.domains == domains
				and DeckDB.validate_cards(leader, result.cards, inc, domains).is_empty(), "%s/%s full, legal Control deck" % [leader, focus])
			check(roles.control_draw >= DeckAutofill.CONTROL_DRAW_GOAL and roles.control_point >= DeckAutofill.CONTROL_POINT_GOAL
				and roles.control_area >= DeckAutofill.CONTROL_AREA_GOAL, "%s/%s package %s" % [leader, focus, roles])
			tested += 1
		if deck_id == "agua":
			var no_sweep := pool.filter(func(id): return not DeckAutofill.traits_of(CardDB.card(id)).control_area)
			var limited := DeckAutofill.complete(leader, inc, {inc: 1, "afogar": 1}, no_sweep, "control", "late", domains)
			check(DeckDB.validate_cards(leader, limited.cards, inc, domains).is_empty()
				and limited.cards.has("afogar") and _roles(limited.cards, inc).control_area == 0,
				"no legal sweeper: still completes without changing domains or removing existing cards")
	check(tested == 6, "both mono decks and all Control approaches checked")
	quit(failures)
