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
		var errors := DeckDB.validate(id)
		var stats := DeckDB.stats(deck.leader, deck.cards, deck.get("incarnation_id", ""))
		_check(errors.is_empty() and stats.total == 29 and stats.incarnation == 1 and DeckDB.card_count(id) == 29,
			"%s: 29 cards plus Encarnação and legal: %s" % [id, errors])
		_check(deck.cards.keys() == DeckDB.sorted_cards(deck.cards).keys(), "%s: file follows deck list sort order" % id)
		if DeckDB.is_deck_visible(id) and not DeckDB.is_deck_banned(id):
			_check(DeckDB.check_incoming(deck).errors.is_empty(), "%s: accepted by online validation" % id)
			var game := GameState.new(id, id, 42)
			_check(game.players[0].deck.size() + game.players[0].hand.size() == 29,
				"%s: match deals from 29 draw cards" % id)
	_check(DeckDB.copy_limit("labareda") == 2 and DeckDB.copy_limit("bola_de_neve") == 2, "both normal and Mítica cap at 2")
	_check(DeckDB.copy_limit("fragmento_de_rai_emofitir") == 2, "Fragmento has no exception to 2")
	_check(DeckDB.copy_limit("lady_vultrixana") == 1 and DeckDB.copy_limit("rusco") == 1, "Champions and explicit Únicas cap at 1")
	_check_boundaries()
	_check_domains()
	_check_builder()
	quit(1 if failures else 0)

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
	var incarnation := DeckDB.resolved_incarnation_id(leader)
	var neutral_pool: Array = CardDB.data()["cards"].keys().filter(func(id):
		return (CardDB.has_essence(CardDB.card(id), "neutra") and DeckDB.is_card_visible(id)
			and DeckDB.is_deckable(id, leader) and not DeckDB.is_card_banned(id)))
	var matchable := ["ysolde_estocada", "giripoca"]
	var outside := "azkharon"
	var filled := DeckAutofill.complete(leader, incarnation, {incarnation: 1}, neutral_pool + [outside], "aggro", "")
	deck.cards = filled.cards
	_check(filled.added == 29 and DeckDB.check_incoming(deck).errors.is_empty() and not deck.cards.has(outside),
		"Completar and online validation accept 29 neutrals, but no outside-domain cards")
	var neutral_id: String = deck.cards.keys().filter(func(id): return id != incarnation)[0]
	deck.cards[neutral_id] -= 1
	if deck.cards[neutral_id] == 0:
		deck.cards.erase(neutral_id)
	deck.cards[matchable[0]] = 1
	_check(DeckDB.check_incoming(deck).errors.is_empty(), "a two-domain card only needs one match")
	deck.cards.erase(matchable[0])
	deck.cards[outside] = 1
	_check(DeckDB.check_incoming(deck).errors.any(func(e): return "não compartilha domínio" in e),
		"online rejects a single outside-domain card at legal deck size")
	_check(DeckDB.domain_check("vael", {neutral_id: 1}).mode == "ok" and
		DeckDB.domain_check("vael", {matchable[0]: 1}).mode == "ok", "neutral Leader accepts an initial non-neutral card")
	_check_neutral_builder(neutral_pool, neutral_id)
	var builder = load("res://scripts/ui/deck_builder.gd").new()
	builder.local_deck_path = "user://deck_domains_test.json"
	root.add_child(builder)
	builder._open_editor({"id": "", "name": "Domínios", "description": "", "leader": leader, "cards": {}, "problems": []})
	builder._add_card(outside)
	builder._add_card(matchable[0])
	builder._add_card(neutral_id)
	var allowed: Array = builder._legally_addable([matchable[0], matchable[1], outside, neutral_id])
	_check(allowed == [matchable[0], matchable[1], neutral_id] and not builder._cards.has(outside) and
		builder._cards.has(matchable[0]) and builder._cards.has(neutral_id), "deck builder filter and add buttons agree")
	builder._cards[outside] = 1
	builder._refresh_deck_panel()
	_check(builder._legally_addable([outside]) == [outside] and builder._meters.domains.value.text == "1 fora",
		"an old incompatible card is flagged and can still be removed")
	builder._remove_card(outside)
	_check(builder._meters.domains.value.text == "OK", "removing a stale card restores the compatibility meter")
	builder.queue_free()

func _check_neutral_builder(neutral_pool: Array, neutral_id: String) -> void:
	var leader := "vael"
	var inc := DeckDB.resolved_incarnation_id(leader)
	var anchor := "ysolde_estocada" # Fúria / Tormenta
	var bridge := "giripoca" # Fúria / Fluxo, does not grant Fluxo to this deck
	var foreign := "azkharon" # Natureza / Fluxo
	var builder = load("res://scripts/ui/deck_builder.gd").new()
	builder.local_deck_path = "user://neutral_deck_domains_test.json"
	root.add_child(builder)
	builder._open_editor({"id": "", "name": "Vael", "leader": leader, "cards": {}, "problems": []})
	builder._add_card(neutral_id)
	_check(builder._domain_anchor_id == "" and builder._meters.domains.value.text == "A definir",
		"only neutral cards leaves all domains available")
	builder._add_card(anchor)
	builder._add_card(bridge)
	builder._add_card(foreign)
	_check(builder._domain_anchor_id == anchor and builder._cards.has(bridge) and not builder._cards.has(foreign)
		and foreign not in builder._legally_addable([foreign, bridge, neutral_id]), "first dual card locks both domains without chaining")
	_check(DeckDB.domains_in(leader, builder._cards, inc, anchor) == ["furia", "tormenta"],
		"deck summaries display the anchor domains, not the guest domains")
	builder._remove_card(anchor)
	_check(builder._domain_anchor_id == bridge and foreign in builder._legally_addable([foreign, bridge, neutral_id]),
		"removing the anchor promotes a remaining non-neutral card")
	builder._remove_card(bridge)
	_check(builder._domain_anchor_id == "" and foreign in builder._legally_addable([foreign]), "last non-neutral removal reopens the catalog")
	builder.queue_free()

	var filled := DeckAutofill.complete(leader, inc, {inc: 1, bridge: 1, anchor: 1}, neutral_pool + [foreign], "aggro", "", anchor)
	_check(filled.get("domain_anchor_id") == anchor and not filled.cards.has(foreign), "autofill respects an explicit anchor")
	var open_fill := DeckAutofill.complete(leader, inc, {inc: 1}, [anchor, foreign] + neutral_pool, "aggro", "")
	_check(DeckDB.validate_cards(leader, open_fill.cards, inc, open_fill.domain_anchor_id).is_empty(),
		"autofill starting unbound never mixes incompatible domains")
	var content := DeckStore.to_content(leader, filled.cards, "", inc, anchor)
	var saved := DeckStore.normalize({"content": JSON.parse_string(JSON.stringify(content))}, false)
	_check(saved.domain_anchor_id == anchor and DeckDB.validate_cards(leader, saved.cards, inc, saved.domain_anchor_id).is_empty(),
		"save and reload preserve the explicit anchor despite sorted JSON")
	var code := DeckCode.encode("Vael", leader, inc, filled.cards, anchor)
	var decoded := DeckCode.decode(code)
	_check(decoded.get("payload", {}).get("domain_anchor_id", "") == anchor, "deck code roundtrip preserves the chosen anchor")
	var key := DeckDB.PLAYER_PREFIX + "neutral_domains_test"
	DeckDB.register_custom(key, "Vael", "", leader, filled.cards, inc, anchor)
	var wire: Dictionary = JSON.parse_string(JSON.stringify(NetClient.deck_payload(key)))
	_check(wire.domain_anchor_id == anchor and DeckDB.check_incoming(wire).errors.is_empty(), "online validates the same anchor as the editor")
	wire.domain_anchor_id = foreign
	_check(not DeckDB.check_incoming(wire).errors.is_empty(), "server rejects an anchor outside the submitted deck")
	DeckDB.clear_custom(key)
