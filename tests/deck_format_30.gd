extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	var ids := DeckDB.ids()
	_check(ids.size() >= 24, "all prebuilt files are loaded")
	for id in ids:
		var deck := DeckDB.get_deck(id)
		var expected := 34 if id == "rai_emofitir" else 29
		var errors := DeckDB.validate(id)
		var stats := DeckDB.stats(deck.leader, deck.cards, deck.get("incarnation_id", ""), deck.domains)
		_check(DeckDB.domain_selection_error(deck.leader, deck.domains).is_empty(), "%s: declares a legal pair" % id)
		_check(errors.is_empty() and stats.total == expected and stats.incarnation == 1 and DeckDB.card_count(id) == expected,
			"%s: %d cards plus Encarnação and legal: %s" % [id, expected, errors])
		_check(deck.cards.keys() == DeckDB.sorted_cards(deck.cards).keys(), "%s: file follows deck list sort order" % id)
		if DeckDB.is_deck_visible(id) and not DeckDB.is_deck_banned(id):
			_check(DeckDB.check_incoming(deck).errors.is_empty(), "%s: accepted by online validation" % id)
			var game := GameState.new(id, id, 42)
			_check(game.players[0].deck.size() + game.players[0].hand.size() == expected,
				"%s: match deals from %d draw cards" % [id, expected])
	_check(DeckDB.copy_limit("labareda") == 2 and DeckDB.copy_limit("bola_de_neve") == 2, "both normal and Mítica cap at 2")
	_check_fragments()
	_check(DeckDB.copy_limit("lady_vultrixana") == 1 and DeckDB.copy_limit("rusco") == 1, "Champions and explicit Únicas cap at 1")
	_check_boundaries()
	_check_domains()
	_check_builder()
	_check_mono_domain()
	quit(1 if failures else 0)

func _check_fragments() -> void:
	var id := DeckDB.FRAGMENT_CARD_ID
	var deck := DeckDB.get_deck("rai_emofitir").duplicate(true)
	var inc := String(deck.incarnation_id)
	_check(DeckDB.copy_limit(id) == 10 and deck.cards[id] == 10, "Dez Partes runs all ten Fragmentos")
	var code := DeckCode.encode(deck.name, deck.leader, inc, deck.cards, deck.domains)
	var decoded := DeckCode.decode(code)
	_check(decoded.get("payload", {}).get("cards", {}) == deck.cards
		and DeckDB.check_incoming(decoded.get("payload", {})).errors.is_empty(),
		"ten-copy prebuilt exports and imports legally")
	deck.cards[id] = 11
	_check(DeckDB.check_incoming(deck).errors.any(func(e): return "mais de 10" in e), "eleventh copy is illegal")
	deck.cards[id] = 1
	_check(DeckDB.required_deck_size(deck.cards) == 34 and DeckDB.check_incoming(deck).errors.any(func(e): return "precisa de 34" in e),
		"one Fragmento changes the requirement to 34")
	deck.cards = {inc: 1, id: 1}
	var pool: Array = CardDB.data()["cards"].keys().filter(func(card_id):
		return DeckDB.is_deckable(card_id, deck.leader) and DeckDB.is_card_visible(card_id) and not DeckDB.is_card_banned(card_id) and card_id != id)
	var filled := DeckAutofill.complete(deck.leader, inc, deck.cards, pool, "midrange", "", deck.domains)
	deck.cards = filled.cards
	_check(filled.added == 33 and deck.cards[id] == 1 and DeckDB.check_incoming(deck).errors.is_empty(),
		"a single Fragmento yields a valid 34 card deck after autofill")
	var builder = load("res://scripts/ui/deck_builder.gd").new()
	root.add_child(builder)
	deck["id"] = ""
	builder._open_editor(deck)
	_check(builder._meters.total.value.text == "34/34", "builder shows the Fragmento ceiling")
	builder._remove_card(id)
	_check(builder._meters.total.value.text == "33/29", "removing the last Fragmento restores the usual ceiling")
	builder.queue_free()

func _check_boundaries() -> void:
	var deck := DeckDB.get_deck("fogo").duplicate(true)
	var leader := String(deck.leader)
	var incarnation := DeckDB.resolved_incarnation_id(leader)
	var cards := {incarnation: 1}
	var all_cards: Dictionary = CardDB.data()["cards"]
	for i in range(16):
		all_cards["test_deck_champion_%d" % i] = {"rarity": "champion", "essence": "furia"}
	for i in range(8):
		all_cards["test_deck_regular_%d" % i] = {"rarity": "mythic" if i == 0 else "uncommon", "essence": "furia"}
		if i < 7:
			cards["test_deck_regular_%d" % i] = 2
	for i in range(15):
		cards["test_deck_champion_%d" % i] = 1
	deck.cards = cards
	_check(DeckDB.stats(leader, cards).elite == 16 and DeckDB.check_incoming(deck).errors.is_empty(),
		"16 distinct Champions including Encarnação and 2 copies of a Mítica are legal")
	cards["test_deck_regular_1"] = 1
	cards["test_deck_champion_15"] = 1
	_check(DeckDB.check_incoming(deck).errors.any(func(e): return "máximo 16" in e), "17 Champions at 29 draw cards is illegal")
	cards.erase("test_deck_champion_15")
	cards["test_deck_champion_0"] = 2
	_check(DeckDB.check_incoming(deck).errors.any(func(e): return "test_deck_champion_0: mais de 1" in e),
		"repeating a Champion is illegal")
	cards["test_deck_champion_0"] = 1
	cards["test_deck_regular_0"] = 3
	_check(DeckDB.check_incoming(deck).errors.any(func(e): return "test_deck_regular_0: mais de 2" in e),
		"repeating a Mítica a third time is illegal")
	cards["test_deck_regular_0"] = 2
	_check(DeckDB.check_incoming(deck).errors.any(func(e): return "deck tem 28 cartas" in e),
		"28 draw cards is illegal")
	cards["test_deck_regular_1"] = 2
	cards["test_deck_regular_7"] = 1
	_check(DeckDB.check_incoming(deck).errors.any(func(e): return "deck tem 30 cartas" in e),
		"30 draw cards is illegal")
	for id in all_cards.keys():
		if String(id).begins_with("test_deck_"):
			all_cards.erase(id)

func _check_builder() -> void:
	var deck := DeckDB.get_deck("fogo")
	var leader := String(deck.leader)
	var incarnation := DeckDB.resolved_incarnation_id(leader)
	var pool: Array = CardDB.data()["cards"].keys().filter(func(id):
		return (DeckDB.is_deckable(id, leader) and DeckDB.is_card_visible(id) and not DeckDB.is_card_banned(id)
			and DeckDB.is_in_leader_domain(leader, id)))
	var filled := DeckAutofill.complete(leader, incarnation, {incarnation: 1}, pool, "aggro", "")
	_check(int(filled.added) == 29 and DeckDB.validate_cards(leader, filled.cards, incarnation).is_empty(),
		"builder Completar produces 29 legal draw cards")
	var view = load("res://scripts/ui/decklist_view.gd").new()
	view.deck_id = "fogo"
	_check(view._counts_line().begins_with("29 cartas"), "deck list shows 29, separately from the Encarnação")
	view.free()

func _check_domains() -> void:
	var deck := DeckDB.get_deck("fogo").duplicate(true)
	var leader := String(deck.leader)
	var inc := DeckDB.resolved_incarnation_id(leader)
	var neutral_pool: Array = CardDB.data()["cards"].keys().filter(func(id):
		return CardDB.has_essence(CardDB.card(id), "neutra") and DeckDB.is_card_visible(id) \
			and DeckDB.is_deckable(id, leader) and not DeckDB.is_card_banned(id))
	var pair: Array[String] = ["furia", "tormenta"]
	deck.domains = pair
	var bridge := "giripoca" # Fúria/Fluxo; matches by Fúria, does not unlock Fluxo.
	var outside := "azkharon" # Natureza/Fluxo.
	var filled := DeckAutofill.complete(leader, inc, {inc: 1}, neutral_pool + [outside], "aggro", "", pair)
	deck.cards = filled.cards
	_check(filled.added == 29 and DeckDB.check_incoming(deck).errors.is_empty() and not deck.cards.has(outside),
		"a declared domain does not require any cards from it")
	var neutral_id: String = deck.cards.keys().filter(func(id): return id != inc)[0]
	deck.cards[neutral_id] -= 1
	if deck.cards[neutral_id] == 0:
		deck.cards.erase(neutral_id)
	deck.cards[bridge] = 1
	_check(DeckDB.check_incoming(deck).errors.is_empty(), "a dual card needs only one matching domain")
	deck.cards.erase(bridge)
	deck.cards[outside] = 1
	_check(DeckDB.check_incoming(deck).errors.any(func(e): return "não compartilha domínio" in e),
		"server rejects outsiders even at legal deck size")
	deck.cards.erase(outside)
	deck.cards[bridge] = 1
	for invalid in [[], ["furia", "furia"], ["furia", "neutra"], ["furia", "unknown"],
			["furia", 3], ["tormenta", "fluxo"], ["furia", "fluxo", "tormenta"], null]:
		deck.domains = invalid
		_check(not DeckDB.check_incoming(deck).errors.is_empty(), "rejects invalid declared pair %s" % [invalid])
	deck.domains = pair
	_check(DeckDB.domain_selection_error("drake", ["tormenta", "trevas"]).is_empty() and
		not DeckDB.domain_selection_error("drake", pair).is_empty(), "dual Leader's two domains are locked")
	_check(DeckDB.card_fits_domains("liam_tornagron", ["furia", "trevas"], "vaelor_valkaitor") and
		not DeckDB.card_fits_domains("liam_tornagron", ["furia", "trevas"], leader), "Vaelor exemption remains explicit")

	var builder = load("res://scripts/ui/deck_builder.gd").new()
	builder.local_deck_path = "user://deck_domains_test.json"
	root.add_child(builder)
	builder._open_editor({"id": "", "name": "Domínios", "leader": leader, "domains": ["furia"], "cards": {}})
	_check(builder._deck_domains == ["furia"] and builder._meters.domains.value.text == "1" and
		builder._domain_picker_row.get_child(0).disabled and not builder._domain_picker_row.get_child(1).disabled,
		"mono deck builder exposes exactly one selector")
	builder._select_deck_domain(1, "tormenta")
	builder._add_card(outside)
	builder._add_card(bridge)
	_check(builder._deck_domains == pair and builder._cards.has(bridge) and not builder._cards.has(outside),
		"choosing a second domain filters catalog and validates additions")
	builder._select_deck_domain(1, "fluxo")
	builder._add_card(outside)
	builder._select_deck_domain(1, "tormenta")
	_check(builder._cards.has(outside) and builder._meters.domains.value.text == "1 fora",
		"changing domains flags existing cards without deleting them")
	builder._remove_card(outside)
	_check(builder._meters.domains.value.text == "2", "removing last incompatible card restores the domain meter")

	builder._open_editor({"id": "", "name": "Vael", "leader": "vael", "domains": [], "cards": {}})
	builder._add_card(bridge)
	builder._add_card(neutral_id)
	_check(builder._deck_domains.is_empty() and builder._cards.has(neutral_id) and not builder._cards.has(bridge),
		"neutral cards do not decide the two choices")
	builder._select_deck_domain(0, "furia")
	builder._select_deck_domain(1, "tormenta")
	builder._add_card(bridge)
	builder._remove_card(bridge)
	_check(builder._deck_domains == pair and outside not in builder._legally_addable([outside]), "removing cards never changes the explicit pair")
	builder._set_leader("drake")
	_check(builder._deck_domains.has("tormenta") and builder._deck_domains.has("trevas") and
		builder._domain_picker_row.get_child(0).disabled and builder._domain_picker_row.get_child(1).disabled,
		"switching to a dual Leader locks both selectors")
	builder.queue_free()
	_check_roundtrip(neutral_pool)

func _check_roundtrip(neutral_pool: Array) -> void:
	var leader := "vael"
	var inc := DeckDB.resolved_incarnation_id(leader)
	var pair: Array[String] = ["tormenta", "furia"] # preserve the chosen order through sorted JSON.
	var partial := DeckAutofill.complete(leader, inc, {inc: 1}, neutral_pool, "aggro", "", [])
	_check(partial.added == 0 and partial.domains.is_empty(), "autofill never decides missing domains")
	var filled := DeckAutofill.complete(leader, inc, {inc: 1, "ysolde_estocada": 1}, neutral_pool, "aggro", "", pair)
	var content := DeckStore.to_content(leader, filled.cards, "", inc, pair)
	var saved := DeckStore.normalize({"content": JSON.parse_string(JSON.stringify(content))}, false)
	_check(saved.domains == pair and DeckDB.validate_cards(leader, saved.cards, inc, saved.domains).is_empty(), "local/account save preserves the explicit pair")
	var code := DeckCode.encode("Vael", leader, inc, filled.cards, pair)
	var decoded := DeckCode.decode(code)
	_check(code.begins_with(DeckCode.PREFIX_V4) and decoded.get("payload", {}).get("domains", []) == pair, "CSA4 round-trips the explicit pair")
	var raw := {"name": "Old", "leader": leader, "cards": filled.cards, "incarnation_id": inc, "domain_anchor_id": "ysolde_estocada"}
	var legacy := DeckCode.PREFIX_V1 + DeckCode._to_base64url(JSON.stringify(raw).to_utf8_buffer())
	var migrated := DeckStore.normalize({"content": DeckCode.decode(legacy).payload}, false)
	_check(migrated.domains.has("furia") and migrated.domains.has("tormenta") and migrated.cards == saved.cards, "legacy anchored JSON migrates without losing cards")
	var bytes := DeckCode._encode_compact("Old", leader, inc, filled.cards, pair)
	var old_compact := DeckCode.PREFIX_V3 + DeckCode._to_base64url(bytes.slice(0, 4) + bytes.slice(7))
	_check(DeckCode.decode(old_compact).get("payload", {}).get("cards", {}) == saved.cards, "legacy CSA3 still decodes")
	bytes[6] = bytes[5]
	var malformed := DeckCode.PREFIX_V4 + DeckCode._to_base64url(bytes)
	_check(DeckCode.decode(malformed).has("error"), "deckCode refuses duplicate domains")

	var key := DeckDB.PLAYER_PREFIX + "declared_domains_test"
	DeckDB.register_custom(key, "Vael", "", leader, filled.cards, inc, pair)
	var wire: Dictionary = JSON.parse_string(JSON.stringify(NetClient.deck_payload(key)))
	var checked := DeckDB.check_incoming(wire)
	_check(wire.domains == pair and checked.errors.is_empty() and checked.deck.domains == pair, "online payload and server validation preserve the same declared pair")
	DeckDB.clear_custom(key)

func _check_mono_domain() -> void:
	var leader := String(DeckDB.get_deck("fogo").leader)
	var incarnation := DeckDB.resolved_incarnation_id(leader)
	var mono := DeckDB.fixed_domains(leader)
	var pool: Array = CardDB.data()["cards"].keys().filter(func(id):
		return DeckDB.is_deckable(id, leader) and DeckDB.is_card_visible(id) and not DeckDB.is_card_banned(id))
	var filled := DeckAutofill.complete(leader, incarnation, {incarnation: 1}, pool, "aggro", "", mono)
	var cards: Dictionary = filled.cards
	_check(mono == ["furia"] and filled.domains == mono and filled.added == 29 and
		cards.keys().all(func(id): return DeckDB.card_fits_domains(id, mono, leader)),
		"mono autofill adds 29 legal cards and never chooses a second domain")
	var builder = load("res://scripts/ui/deck_builder.gd").new()
	root.add_child(builder)
	builder._open_editor({"id": "", "name": "Mono", "leader": leader, "domains": mono, "cards": cards})
	_check(builder._classify(leader, cards, incarnation, mono).status == "legal", "mono deck is complete in the editor and deck list")
	_check(builder._domain_picker_row.get_child(1).get_item_metadata(0) == "" and
		builder._domain_picker_row.get_child(1).get_item_text(0) == "Sem segundo domínio", "builder makes the optional slot explicit")
	builder._select_deck_domain(1, "tormenta")
	builder._select_deck_domain(1, "")
	_check(builder._deck_domains == mono and builder._classify(leader, cards, incarnation, builder._deck_domains).status == "legal",
		"clearing the second domain leaves a legal mono deck when its cards fit")
	var code := DeckCode.encode("Mono", leader, incarnation, cards, mono)
	var parsed := DeckCode.decode(code)
	var imported: Dictionary = builder._decode_deck_code(code)
	_check(parsed.payload.domains == mono and imported.get("deck", {}).get("domains", []) == mono, "CSA4 import/export preserves only one domain")
	builder.queue_free()
	var content := DeckStore.to_content(leader, cards, "", incarnation, mono)
	var row := {"id": "mono_domain_test", "content": JSON.parse_string(JSON.stringify(content))}
	var local := DeckStore.normalize(row, false)
	var cloud := DeckStore.normalize(row, true)
	_check(local.domains == mono and cloud.domains == mono and local.problems.is_empty() and cloud.problems.is_empty(),
		"local and account saves both preserve the mono selection")
	var key := DeckDB.PLAYER_PREFIX + "mono_domain_test"
	DeckDB.register_custom(key, "Mono", "", leader, local.cards, incarnation, local.domains)
	var match_game := GameState.new(key, "fogo", 42)
	_check(DeckDB.validate(key).is_empty() and match_game.players[0].deck.size() + match_game.players[0].hand.size() == 29,
		"a saved mono deck starts a local match with 29 draw cards")
	var wire: Dictionary = JSON.parse_string(JSON.stringify(NetClient.deck_payload(key)))
	var incoming := DeckDB.check_incoming(wire)
	_check(wire.domains == mono and incoming.deck.domains == mono and incoming.errors.is_empty(), "online gate accepts the same mono deck")
	DeckDB.clear_custom(key)
	_check(DeckDB.domain_selection_error("vael", ["furia"]).is_empty() and
		DeckDB.domain_selection_error("vael", []) == DeckDB.DECK_DOMAIN_REQUIRED and
		not DeckDB.domain_selection_error("drake", ["tormenta"]).is_empty(),
		"neutral leader needs one choice, and a dual leader still requires both fixed domains")
