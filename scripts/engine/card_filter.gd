class_name CardFilter
extends RefCounted
## One shared way to say "which cards qualify" for effects that look through a zone (deck searches,
## "summon_from"...). The filter is a plain dictionary taken from the card's JSON; every key is optional
## and a card must pass all the keys that are present:
##   essence, element        the card has this essence / element
##   max_cost, min_cost       printed cost limits (inclusive)
##   type, types_any          the card type, or one of several types (a unit-artifact passes as "unit" and as "artifact")
##   rarity                   "uncommon" | "epic" | "champion" | "mythic"
##   rarity_any               one of several rarities
##   tribe                  the card has this tribe
##   tribe_any              the card has at least one of these tribe
##   sole_tribe               the card has this tribe and no other
##   exclude_name_of_card     reject every card with the reference card's printed name
##   card_ids                 only these named cards
##   printed_trigger          a printed top-level own trigger, not a listening or activated ability
##   name_contains            the card's printed name contains this text (a family by surname: "Veyr")
##   token                    true = only fichas, false = no fichas
##   any_of                  a list of whole filters; the card must pass at least ONE of them (an "or" between
##                            different kinds of requirement, e.g. element Luz OR tribe Anjo)

static func matches_instance(card: Card, filter: Dictionary) -> bool:
	return matches(card.card_id, filter, int(card.data()["cost"]) if card.is_token() else -1)


static func matches(card_id: String, filter: Dictionary, token_base_cost := -1) -> bool:
	var card_data := CardDB.card(card_id)
	var base_cost := token_base_cost if token_base_cost >= 0 else int(card_data.get("cost", 0))
	if filter.get("essence", "") != "" and not CardDB.has_essence(card_data, filter["essence"]):
		return false
	if filter.get("element", "") != "" and not CardDB.has_element(card_data, filter["element"]):
		return false
	if filter.has("max_cost") and base_cost > int(filter["max_cost"]):
		return false
	if filter.has("min_cost") and base_cost < int(filter["min_cost"]):
		return false
	if filter.has("exact_type") and card_data.get("type", "") != filter["exact_type"]:
		return false
	if filter.has("type") and not CardDB.has_type(card_data, String(filter["type"])):
		return false
	if filter.has("types_any") and not _has_any_type(card_data, filter["types_any"]):
		return false
	if filter.has("rarity") and CardDB.canonical_rarity(String(card_data.get("rarity", ""))) != CardDB.canonical_rarity(String(filter["rarity"])):
		return false
	if filter.has("rarity_any"):
		var rarities: Variant = filter["rarity_any"]
		if not rarities is Array:
			push_error("CardFilter.rarity_any precisa ser uma lista")
			return false
		if not CardDB.rarity_in(String(card_data.get("rarity", "")), rarities):
			return false
	var printed_trigger := String(filter.get("printed_trigger", ""))
	if not printed_trigger.is_empty() and not card_data.get("effects", []).any(
		func(effect: Dictionary) -> bool: return effect.get("trigger", "") == printed_trigger and not (printed_trigger == "on_death" and effect.get("instead_of_death", false))
	):
		return false
	if filter.has("card_ids") and not filter["card_ids"].has(card_id):
		return false
	if filter.has("name_contains") and not String(card_data.get("name", "")).contains(String(filter["name_contains"])):
		return false
	if filter.has("token") and bool(card_data.get("token", false)) != bool(filter["token"]):
		return false
	if filter.has("exclude_name_of_card"):
		var reference := CardDB.card(String(filter["exclude_name_of_card"]))
		var excluded_name := String(reference.get("name", ""))
		if excluded_name.is_empty() or card_data.get("name", "") == excluded_name:
			return false
	var card_tribe: Array = card_data.get("tribe", [])
	if filter.has("sole_tribe") and (card_tribe.size() != 1 or not card_tribe.has(filter["sole_tribe"])):
		return false
	if filter.has("tribe") and not card_tribe.has(filter["tribe"]):
		return false
	if filter.has("tribe_any") and not _shares_any(card_tribe, filter["tribe_any"]):
		return false
	if filter.has("any_of"):
		var passes_one_alternative := false
		for alternative: Dictionary in filter["any_of"]:
			if matches(card_id, alternative, token_base_cost):
				passes_one_alternative = true
				break
		if not passes_one_alternative:
			return false
	return true

static func _has_any_type(card_data: Dictionary, wanted_types: Array) -> bool:
	for wanted_type in wanted_types:
		if CardDB.has_type(card_data, String(wanted_type)):
			return true
	return false

static func _shares_any(own_values: Array, wanted_values: Array) -> bool:
	for wanted in wanted_values:
		if own_values.has(wanted):
			return true
	return false
