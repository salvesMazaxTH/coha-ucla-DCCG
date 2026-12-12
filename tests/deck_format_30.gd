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
	_check_commander_format()
	_check_grand_commander_provisions(DeckDB.GRAND_COMMANDER_FORMAT, 59, 5, 12, "CSAG2.")
	_check_grand_commander_provisions(DeckDB.XG_COMMANDER_FORMAT, 89, 10, 25, "CSAG1.")
	_check_legacy_xg_draft()
	_check_commander_mill()
	await _check_commander_hub()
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


func _check_commander_format() -> void:
	var commander := "ronan"
	_check(DeckDB.commander_eligible(commander) and DeckDB.commander_eligible("o_inventariante")
		and not DeckDB.commander_eligible("bola_de_fogo"), "Comandante accepts Mythic or Champion creatures only")
	_check(DeckDB.commander_card_fits("bola_de_fogo", commander)
		and not DeckDB.commander_card_fits("tsunami", commander)
		and DeckDB.commander_card_fits("o_inventariante", commander)
		and not DeckDB.commander_card_fits("bola_de_fogo", "o_inventariante"),
		"Comandante requires a shared domain or Neutral; neutral commanders allow only neutrals")
	var cards: Dictionary = {}
	var total := 0
	for raw_id in CardDB.data()["cards"]:
		var id := String(raw_id)
		if id == commander or not DeckDB.commander_card_fits(id, commander):
			continue
		var count := mini(3, 39 - total)
		cards[id] = count
		total += count
		if total == 39:
			break
	var raw := {"name": "Confere Comandante", "commander": commander, "cards": cards}
	var id := "commander:test"
	_check(DeckDB.register_commander_deck(id, raw) and DeckDB.card_count(id) == 39 and DeckDB.validate(id).is_empty(),
		"Comandante registers 39 draw cards and an independent sanctuary copy")
	var g := GameState.new(id, id, 42)
	_check(g.players[0].leader_hp == 25 and g.players[1].leader_max == 25 and not g.can_use_ability(0)
		and g.players[0].leader_id == CardDB.LEADERLESS_ID, "no Leader or passive; both players start with 25 Life")
	var library: Array = g.players[0].deck + g.players[0].hand
	_check(library.size() == 39 and library.filter(func(c): return c.card_id == commander).is_empty()
		and g.players[0].incarnation.card_id == commander, "the commander exists only in the Sanctuary")
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.priority = 0
	g.active = 0
	g.players[0].mana_sources = [true, true, true, true, true, true, true, true, true, true]
	g._sync_mana(0)
	var starting_price := g.incarnation_cost(0)
	g.cast_incarnation(0)
	var field: Array = g.players[0].board.filter(func(c): return c.incarnation and c.card_id == commander)
	_check(field.size() == 1 and g.incarnation_cost(0) > starting_price, "commander uses the real Sanctuary cast and surcharge")
	if not field.is_empty():
		var unit: Card = field[0]
		unit.damage = 99
		g.check_state()
		_check(g.players[0].incarnation.in_zone, "commander death follows the present Incarnation return rule")
	var bad: Dictionary = raw.duplicate(true)
	bad.cards[commander] = 1
	_check(DeckDB.commander_copy_limit(commander, commander) == 0 and not DeckDB.commander_card_fits(commander, commander)
		and not DeckDB.register_commander_deck("commander:duplicate", bad), "even one draw copy of the commander is rejected")
	var catalog: Dictionary = CardDB.data()["cards"]
	var alias_id := "test_second_printing"
	catalog[alias_id] = CardDB.card(commander).duplicate(true)
	bad.cards.erase(commander)
	bad.cards[alias_id] = 1
	_check(DeckDB.commander_name_reserved(alias_id, commander) and not DeckDB.commander_card_fits(alias_id, commander)
		and not DeckDB.register_commander_deck("commander:same_name", bad), "a different id with the same printed creature name is rejected")
	catalog[alias_id]["name"] = String(catalog[alias_id]["name"]) + " de Outro Mundo"
	_check(not DeckDB.commander_name_reserved(alias_id, commander) and DeckDB.commander_card_fits(alias_id, commander)
		and DeckDB.commander_copy_limit(alias_id, commander) == 3, "a different printed name is allowed up to the ordinary limit")
	catalog.erase(alias_id)
	_check(not DeckDB.check_commander_deck({"cards": cards}).errors.is_empty(), "missing commander is rejected")
	_check(DeckDB.copy_limit("ronan") == 1 and DeckDB.required_deck_size({}) == 29, "Standard rule caps are unchanged")
	DeckDB.clear_custom("commander:test")

func _check_grand_commander_provisions(format: String, size: int, min_count: int, max_count: int, prefix: String) -> void:
	var provision := "carga_de_emergencia"
	var commander := "maura_chave_de_raio"
	var prebuilts := DeckDB.commander_prebuilt_ids(format)
	_check(DeckDB.commander_deck_size(format) == size and prebuilts.size() == 2,
		"%s has %d draw cards plus the Commander and two valid starters" % [format, size])
	for id in prebuilts:
		var deck := DeckDB.get_deck(id)
		var game := GameState.new(id, id, 42)
		_check(DeckDB.validate(id).is_empty() and DeckDB.provision_count(deck.cards) in range(min_count, max_count + 1)
			and (game.players[0].deck.size() + game.players[0].hand.size()) == size
			and game.players[0].incarnation.card_id == deck.commander
			and DeckDB.check_commander_deck(NetClient.deck_payload(id)).errors.is_empty(),
			"%s starts an actual match with its full draw pile and round-trips via online payload" % id)
	var check_deck := prebuilts[0]
	var rules := GameState.new(check_deck, check_deck, 1337)
	_check(rules.players[0].deck_format == format and rules.opening_hand_size(0) == 7
		and rules.players[0].leader_hp == 35 and rules.commander_damage_limit(0) == 18,
		"%s keeps seven starting cards, 35 Life and the 18 damage rule" % format)
	rules.players[0].deck.clear()
	rules.suffer_fatigue(0)
	_check(rules.phase == "over" and rules.winner == 1 and rules.players[0].leader_hp == 0,
		"%s deck-out remains immediately lethal" % format)
	_check(DeckDB.commander_card_fits(provision, commander, format)
		and not DeckDB.commander_card_fits(provision, commander)
		and not DeckDB.commander_card_fits(provision, "apolinario_costura_ossadas", format)
		and not DeckDB.is_deckable(provision, "drake")
		and not DeckDB.commander_eligible(provision),
		"Provisões are limited to the two large Commander formats, respect domains and are never commanders")
	var pool: Array[String] = []
	var names := {}
	for raw_id in CardDB.data()["cards"]:
		var card_id := String(raw_id)
		if DeckDB.is_provision(card_id) or not DeckDB.commander_card_fits(card_id, commander, format):
			continue
		var name_key := DeckDB.card_name_key(card_id)
		if not names.has(name_key):
			names[name_key] = true
			pool.append(card_id)
		if pool.size() == size:
			break
	for count: int in [min_count - 1, min_count, max_count, max_count + 1]:
		var cards := {provision: count}
		for i in range(DeckDB.commander_deck_size(format) - count):
			cards[pool[i]] = 1
		var code := DeckCode.encode_commander("Provisões", commander, cards, format)
		var payload := DeckCode.decode(code).get("payload", {}) as Dictionary
		var errors: Array = DeckDB.check_commander_deck(payload).errors
		var imported_cards: Dictionary = payload.get("cards", {})
		var same_counts: bool = imported_cards.size() == cards.size() and cards.keys().all(
			func(card_id): return int(imported_cards.get(card_id, 0)) == int(cards[card_id]))
		_check(errors.is_empty() == (count in [min_count, max_count]) and same_counts and code.begins_with(prefix) and payload.get("format") == format,
			"%s deckCode preserves %d copies and validates its range (%s)" % [format, count, str(errors)])
	var mixed := DeckDB.get_deck(DeckDB.commander_prefix(format) + "prebuilt:rito_das_ossadas").duplicate(true)
	mixed.cards["despojos_do_velorio"] = max_count
	_check(DeckDB.check_commander_deck(mixed).errors.any(func(error): return ("até %d Provisões" % max_count) in error),
		"the combined cap applies across different Provisões")
	var deck := DeckDB.get_deck(DeckDB.commander_prefix(format) + "prebuilt:oficina_das_engrenagens").duplicate(true)
	deck.cards[pool[0]] = 2
	_check(DeckDB.commander_copy_limit(pool[0], commander, format) == 1
		and not DeckDB.check_commander_deck(deck).errors.is_empty(), "non-Provisões are still singleton")
	var builder = load("res://scripts/ui/deck_builder.gd").new()
	builder.deck_format = format
	builder.local_deck_path = "user://test_grand_commander_provisions.json"
	root.add_child(builder)
	builder._open_editor({"id": "", "name": "Provisões", "commander": commander, "cards": {}})
	_check(builder._pool.has(provision) and builder.catalog.facet_values.type.has("provision"),
		"Grande Comandante builder lists Provisões and the Provisão filter")
	for _i in range(max_count + 1):
		builder._add_card(provision)
	_check(builder._cards.get(provision, 0) == max_count and builder._meters.provisions.value.text == ("%d / %d–%d" % [max_count, min_count, max_count]),
		"builder enforces the maximum and updates the meter")
	var imported: Dictionary = builder._decode_commander_deck_code(DeckCode.decode(
		DeckCode.encode_commander("Provisões", commander, builder._cards, format)).payload)
	_check(imported.get("deck", {}).get("cards", {}).get(provision, 0) == max_count, "builder imports a draft with the permitted maximum")
	builder.queue_free()


func _check_legacy_xg_draft() -> void:
	var legacy := DeckDB.get_deck("grand_commander:prebuilt:oficina_das_engrenagens").duplicate(true)
	legacy.cards["carga_de_emergencia"] -= 7
	for id: String in ["craca_de_basalta", "seu_genivaldo_da_balsa", "contador_exagerado"]:
		legacy.cards.erase(id)
	var code := DeckCode.encode_commander("Legacy", legacy.commander, legacy.cards, DeckDB.XG_COMMANDER_FORMAT)
	var payload: Dictionary = DeckCode.decode(code).get("payload", {})
	var draft = load("res://scripts/ui/deck_builder.gd").new()
	draft.deck_format = DeckDB.XG_COMMANDER_FORMAT
	draft.local_deck_path = "user://test_xg_legacy_draft.json"
	root.add_child(draft)
	var imported: Dictionary = draft._decode_deck_code(code)
	_check(code.begins_with("CSAG1.") and payload.get("format") == DeckDB.XG_COMMANDER_FORMAT
		and imported.get("deck", {}).get("cards", {}).size() == legacy.cards.size()
		and not DeckDB.check_commander_deck(payload).errors.is_empty(),
		"79-card legacy CSAG1 imports unchanged to XG builder as a draft, not a legal battle deck")
	draft.deck_format = DeckDB.GRAND_COMMANDER_FORMAT
	_check(String(draft._decode_deck_code(code).get("error", "")).contains("XG Comandante"),
		"legacy code is rejected by the 59-card builder with a format name")
	_check(DeckStore.GRAND_COMMANDER_LOCAL_PATH != DeckStore.SMALL_GRAND_COMMANDER_LOCAL_PATH,
		"Grand and XG local stores are separate")
	draft.queue_free()


func _check_commander_mill() -> void:
	# Test the same effects and card text in the three formats without duplicating cards.
	var expected := {
		"brontharax": [1, 2], "morakhan": [1, 1], "karuun": [2, 2],
		"moenda_do_seu_belmiro": [1, 1], "cova_rasa": [3, 6], "tributo_ao_abismo": [3, 6],
	}
	for format: String in DeckDB.FORMATS:
		var g := GameState.new("fogo", "agua", 42)
		var commander_rules := DeckDB.is_commander_format(format)
		g.players[0]["deck_format"] = format
		for id: String in expected:
			var cd := CardDB.card(id)
			var effects: Array = cd.get("effects", []).filter(func(e): return e.get("action", "") in ["mill", "mill_pick"])
			var effect: Dictionary = cd["effects"][0]["then"][0] if id == "tributo_ao_abismo" else effects[0]
			var owner := 1 if effect.get("who", "") == "enemy" else 0
			var before: int = g.players[owner]["deck"].size()
			var count: int = expected[id][1 if commander_rules else 0]
			g._apply_effect(0, effect, 0, id)
			var card_view := CardView.new()
			card_view.card_id = id
			card_view.commander_rules = commander_rules
			var count_text := "%d carta%s" % [count, "" if count == 1 else "s"]
			var syntax := "mói " + count_text
			var face := card_view.face_rules_text(cd)
			card_view.free()
			var overlay := RegEx.create_from_string("\\[[^\\]]*\\]").sub(CardOverlay.describe(id, {}, -1, "", 0, {}, commander_rules), "", true)
			_check(before - g.players[owner]["deck"].size() == count and face.containsn(syntax) and overlay.containsn(syntax),
				"%s: %s mills %s (engine=%d, face=%s, overlay=%s)" % [format, id, count_text, before - g.players[owner]["deck"].size(), face.containsn(syntax), overlay.containsn(syntax)])
		var archivist := CommanderWording.render_card(CardDB.card("o_arquivista")["text"], "o_arquivista", commander_rules)
		_check(archivist.contains("descarta 1 carta") and archivist.contains("a cada 6 cartas")
			and archivist.contains("mói 2 cartas" if commander_rules else "mói 1 carta"),
			"%s: mill changes independently of discard and thresholds" % format)
	var grand_id := "grand_commander:prebuilt:rito_das_ossadas"
	var grand := GameState.new(grand_id, grand_id, 42)
	grand.phase = "main"
	grand.step = "main2"
	grand.priority = grand.active
	var p := grand.active
	grand.players[p]["mana_sources"] = [true, true, true, true, true]
	grand._sync_mana(p)
	var provision := Card.new(grand._uid(), "despojos_do_velorio", p, "hand")
	grand.players[p]["hand"].append(provision)
	var before: int = grand.players[p]["graveyard"].size()
	var options := grand.provision_options(p, provision.uid)
	grand.play_card(p, provision.uid, GameState.PROVISION_DOMAIN)
	var label := RegEx.create_from_string("\\[[^\\]]*\\]").sub(CardOverlay.describe("despojos_do_velorio", {}, -1, "", 0, {}, true), "", true)
	_check(options.has(GameState.PROVISION_DOMAIN) and grand.players[p]["graveyard"].size() - before == 4
		and label.contains("as 4 cartas") and label.contains("Vislumbrar 2"),
		"Grande Comandante: playing Despojos mills four and its overlay still Vislumbra two")


func _check_commander_hub() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var menus = main.menu_screens
	menus.show_hub(true)
	_check(menus.hub_format == "standard" and menus._hub_tiles.has("fogo"), "deck hub starts in Standard and shows Standard prebuilt")
	menus.hub_format = DeckDB.COMMANDER_FORMAT
	menus.show_hub(true)
	var prebuilts := DeckDB.commander_prebuilt_ids()
	var valid_prebuilts := prebuilts.size() >= 2
	for id in prebuilts:
		var payload: Dictionary = NetClient.deck_payload(id)
		valid_prebuilts = (valid_prebuilts and menus._hub_tiles.has(id) and DeckDB.validate(id).is_empty()
			and DeckDB.card_count(id) == 39 and not DeckDB.ids().has(id)
			and payload.get("format") == DeckDB.COMMANDER_FORMAT)
	_check(valid_prebuilts, "Commander prebuilts load in their own hub and serialize as legal Commander decks")
	if prebuilts.size() >= 2:
		_check(DeckDB.get_deck(prebuilts[0]).domains != DeckDB.get_deck(prebuilts[1]).domains,
			"the two Commander starters use different domain combinations")
		for id in prebuilts:
			var cards: Dictionary = DeckDB.get_deck(id).cards
			var playsets := 0
			for card_id in cards:
				if cards[card_id] == 3 and CardDB.card(card_id).get("rarity") == "champion":
					playsets += 1
			_check(playsets >= 2, "%s uses playsets of at least two Champions" % id)
	_check(not menus._hub_tiles.has("fogo") and menus._hub_tiles.keys().all(
		func(id): return String(id).begins_with(DeckDB.COMMANDER_PREFIX)), "Comandante hub shows only its format")
	menus.show_menu()
	menus.show_hub(true)
	_check(menus.hub_format == "standard" and menus._hub_tiles.has("fogo"), "reopening the selector starts in Standard")
	main.queue_free()
	await process_frame
