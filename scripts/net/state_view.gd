class_name StateView
extends RefCounted
## What a seat may see: unrevealed hand cards, decks and face-down banished cards hide the card ID.
## Prepared cards and exact copies already revealed in hand are visible.

const HIDDEN := ""

const CARD_ZONES := ["deck", "hand", "board", "relics", "enchantments", "graveyard", "banished", "reservoir"]

## Hides which cards these are: keeps only the uid. Accepts Card objects or card dicts.
static func _mask(cards: Array) -> Array:
	var out: Array = []
	for card in cards:
		var card_uid: int = card.uid if card is Card else card["uid"]
		out.append({"uid": card_uid, "card_id": HIDDEN})
	return out

## Only the revealed identity is shared; unrelated per-copy hand modifiers stay private.
static func _opponent_hand_view(cards: Array) -> Array:
	var out: Array = []
	for card: Dictionary in cards:
		var visible := bool(card.get("revealed_in_hand", false))
		var item := {"uid": int(card["uid"]), "card_id": String(card["card_id"]) if visible else HIDDEN}
		if visible:
			item["revealed_in_hand"] = true
		out.append(item)
	return out


static func _reservoir_view(cards: Array, current_turn: int) -> Array:
	var out: Array = []
	for card in cards:
		var card_data: Dictionary = card.to_dict() if card is Card else card
		var revealed_turn := int(card_data.get("reservoir_revealed_turn", -1))
		out.append({
			"uid": int(card_data["uid"]),
			"card_id": String(card_data.get("card_id", HIDDEN)) if revealed_turn == current_turn else HIDDEN,
			"exhausted": bool(card_data.get("exhausted", false)),
			"reservoir_revealed_turn": revealed_turn,
		})
	return out

## Turns a zone's Card objects into the plain dicts sent over the network.
static func _zone_to_dicts(cards: Array) -> Array:
	var out: Array = []
	for card: Card in cards:
		out.append(card.to_dict())
	return out

## JSON-safe snapshot for `seat`.
static func snapshot(g: GameState, seat: int) -> Dictionary:
	var players: Array = []
	for i in 2:
		var source: Dictionary = g.players[i]
		# copy everything except the card zones (Card objects can't be deep-copied into JSON)
		var player: Dictionary = {}
		for key in source:
			if key not in CARD_ZONES:
				player[key] = source[key].duplicate(true) if source[key] is Dictionary or source[key] is Array else source[key]
		for zone in CARD_ZONES:
			if zone != "deck":
				player[zone] = _zone_to_dicts(source[zone])
		# The deck is count-only. Real UIDs in array order would reveal where a known
		# card went after shuffling it back, and when the opponent drew it.
		player["deck"] = []
		for position in source["deck"].size():
			player["deck"].append({"uid": -1000000 - i * 10000 - position, "card_id": HIDDEN})
		if i == seat:
			var visible_provision_copies := {}
			for candidate: Card in source["hand"]:
				if candidate.data().get("type", "") != "provision":
					continue
				var name_key := DeckDB.card_name_key(candidate.card_id)
				if not visible_provision_copies.has(name_key):
					visible_provision_copies[name_key] = g.provision_has_deck_copy(i, candidate.card_id)
			player["visible_provision_copies"] = visible_provision_copies
		if i != seat:
			player["lasting_growth"] = {} # card IDs in the private ledger may belong to a hidden card
			var banished_view: Array = []
			for card_data: Dictionary in player["banished"]:
				if (int(card_data.get("prepared_turn", -1)) >= 0
					or int(card_data.get("sealed_by_uid", 0)) > 0
					or int(card_data.get("plunder_until", -1)) >= 0):
					banished_view.append(card_data) # Preparar exiles face up.
				else:
					banished_view.append({"uid": int(card_data["uid"]), "card_id": HIDDEN})
			player["banished"] = banished_view
			player["hand"] = _opponent_hand_view(player["hand"])
			player["reservoir"] = _reservoir_view(player["reservoir"], g.turn)
		players.append(player)
	var search: Dictionary = g.pending_search.duplicate(true)
	if search.get("sofi_vision", false) and int(search["player"]) != seat:
		search["cards"] = []
	elif (search.get("look", false) or search.get("discard_hand", false) or search.get("hand_summon", false) or search.get("hand_bottom", false) or search.get("own_hand_bottom", false)) and int(search["player"]) != seat:
		search["cards"] = _mask(search["cards"]) # a look at the deck top, or a pick from a hand, is private
		if search.has("looked_cards"):
			search["looked_cards"] = _mask(search["looked_cards"])
	elif search.get("deck_search", false) and int(search["player"]) != seat:
		search["cards"] = [] # the options of a deck search are private: the opponent doesn't even learn how many there were
		search["looked_cards"] = []
	return {
		"players": players,
		"active": g.active,
		"turn": g.turn,
		"first": g.first,
		"phase": g.phase,
		"step": g.step,
		"pending_end_turn": g.pending_end_turn,
		"pending_combat": g.pending_combat,
		"winner": g.winner,
		"decider": g.decider(),
		"pending_search": search,
		"pending_enter": g.pending_enter.duplicate(true),
		"pending_effect_choice": g.pending_effect_choice.duplicate(true),
		"pending_tap": g.pending_tap.duplicate(),
		"stack": g.stack.duplicate(true),
		"priority": g.priority,
		"window": g.window,
		"summon_window": g.summon_window,
		"stack_passed": g.stack_passed,
		"skip_rest_of_turn": g.skip_rest_of_turn.duplicate(),
		"own_auto_pass": g.auto_pass[seat],
		"own_stops": (g.stops[seat] as Dictionary).duplicate(true),
		"combat": _public_combat(g.combat_system()),
	}

## The declared combat (attackers, blocks, orders and damage split): all of it is public, the client
## draws the arrows and offers the block/order/damage controls from it.
static func _public_combat(combat: CombatSystem) -> Dictionary:
	return {
		"selected": combat.selected_attackers.duplicate(),
		"declared": combat.declared_attackers.duplicate(),
		"life_charged": combat.life_charged.duplicate(),
		"blocks": combat.block_assignments.duplicate(true),
		"blocked_by": combat.blocker_assignments.duplicate(true),
		"forced_interceptions": combat.provocation_attackers.keys(),
		"orders": combat.blocker_orders.duplicate(true),
		"damage": combat.damage_assignments.duplicate(true),
		"damage_dealt": combat.damage_dealt,
	}

## Events are public information (a draw carries only a uid, plays show the card being
## played, graveyard picks are revealed) except a private look at the deck top and the options of a deck
## search, hidden from the other seat; only the card taken from them is shown (search_take).
static func filter_events(events: Array, seat: int) -> Array:
	var out: Array = []
	for e in events:
		if e.get("type", "") == "look_top" and int(e["player"]) != seat:
			var m: Dictionary = e.duplicate(true)
			m["cards"] = _mask(m["cards"])
			out.append(m)
		elif e.get("type", "") == "search_reveal" and e.get("private", false) and int(e["player"]) != seat:
			var hidden_search: Dictionary = e.duplicate(true)
			hidden_search["cards"] = []
			out.append(hidden_search)
		else:
			out.append(e)
	return out
