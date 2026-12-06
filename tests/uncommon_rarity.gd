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
	var cards: Dictionary = CardDB.data()["cards"]
	var count := 0
	for cd: Dictionary in cards.values():
		if cd.get("rarity", "") == "uncommon":
			count += 1
	_check(CardDB.errors().is_empty(), "all catalog definitions still validate: %s" % [CardDB.errors()])
	_check(count >= 200 and cards.values().all(func(cd): return cd.get("rarity", "") != "common"), "all former common cards use uncommon in the catalog (%d)" % count)
	var catalog = load("res://scripts/ui/card_catalog.gd").new()
	_check(catalog.facet_values["rarity"].has("uncommon") and not catalog.facet_values["rarity"].has("common"), "one canonical rarity chip")
	_check(catalog.facet_label("rarity", "uncommon") == "Incomum" and catalog.facet_label("rarity", "common") == "Incomum",
		"the UI keeps displaying Incomum, including for legacy values")
	catalog.selected = {"rarity": {"uncommon": true}}
	_check(catalog.filtered_ids([ID, "vaelor_valkaitor"]) == [ID], "the real catalog filters by uncommon")
	catalog.selected = {"rarity": {"common": true}}
	_check(catalog.filtered_ids([ID, "vaelor_valkaitor"]) == [ID], "an old filter still finds the same cards")
	_check(CardFilter.matches(ID, {"rarity": "common"}) and CardFilter.matches(ID, {"rarity_any": ["common", "epic"]})
		and not CardFilter.matches("vaelor_valkaitor", {"rarity": "common"}), "compatibility for single and multiple gameplay filters")
	var rule := {"mode": "forbid", "match": {"rarity": ["common"]}}
	_check(PlayRestriction.error_of(rule, CardDB.data()["essences"]).is_empty() and PlayRestriction.blocks(rule, CardDB.card(ID))
		and not PlayRestriction.blocks(rule, CardDB.card("vaelor_valkaitor")), "old saved play restrictions keep their behavior")
	var g := GameState.new("rochosa", "fogo", 112)
	var irene := CardDB.card("cartoraria_irene_siqueira")
	var candidates: Array[String] = []
	for raw: Dictionary in irene.effects:
		if raw.get("rarity", "") == "uncommon":
			var effect := SummonRandomEffect.new()
			effect.setup(raw)
			candidates = effect._candidate_ids(g, 0)
	_check(not candidates.is_empty() and candidates.all(func(card): return CardDB.card(card).rarity == "uncommon"),
		"Cartorária Irene can still summon Incomum creatures")
	var source := DeckDB.get_deck("fogo")
	var old_code := DeckCode.encode("Fogo", source.leader, DeckDB.resolved_incarnation_id(source.leader), source.cards)
	var decoded := DeckCode.decode(old_code)
	_check(decoded.has("payload") and DeckDB.check_incoming(decoded.get("payload", {})).errors.is_empty(), "deck codes use unchanged card IDs and validate")
	quit(1 if failures else 0)
