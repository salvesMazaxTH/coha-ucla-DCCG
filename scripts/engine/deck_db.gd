class_name DeckDB
extends RefCounted
## Prebuilt decks, one file each in data/decks/prebuilt/<id>.json.
## Fields: name, description, order (grid position), leader, domains, cards {card_id: copies}.
## Decks that are not files (the player's own, or the ones a match server received) are registered at
## run time under an id with a prefix; every function below that takes a deck id accepts them too.

## Cards that are drawn: the deck list without the Encarnação, which waits in the Sanctuary instead.
const DECK_SIZE := 29
const COMMANDER_FORMAT := "commander"
## Keep the legacy wire/storage id for XG so old decks and codes stay in their own list.
const XG_COMMANDER_FORMAT := "grand_commander"
const GRAND_COMMANDER_FORMAT := "small_grand_commander"
const COMMANDER_STARTING_HP := 25
const GRAND_COMMANDER_STARTING_HP := 35
const GRAND_COMMANDER_DAMAGE_LIMIT := 18
const UNCHANGED_MILL_CARDS := ["morakhan", "karuun", "moenda_do_seu_belmiro"]
const FORMATS := ["standard", COMMANDER_FORMAT, GRAND_COMMANDER_FORMAT, XG_COMMANDER_FORMAT]
const GRAND_COMMANDER_DECK_SIZE := 59
const GRAND_COMMANDER_MIN_PROVISIONS := 5
const GRAND_COMMANDER_MAX_PROVISIONS := 12
const XG_COMMANDER_DECK_SIZE := 89
const XG_COMMANDER_MIN_PROVISIONS := 10
const XG_COMMANDER_MAX_PROVISIONS := 25
const COMMANDER_DECK_SIZE := 39
const COMMANDER_FRAGMENT_DECK_SIZE := 44
const COMMANDER_FRAGMENT_MAX_COPIES := 8
const COMMANDER_MAX_COPIES := 3
const COMMANDER_MAX_CHAMPION_COPIES := 26
const COMMANDER_PREFIX := "commander:"
const FRAGMENT_DECK_SIZE := 34
const FRAGMENT_CARD_ID := "fragmento_de_rai_emofitir"
const MAX_COPIES := 2
## Champions are singletons and count toward this cap, including the Encarnação.
const MAX_ELITE_CARDS := 16
const PREBUILT_DIR := "res://data/decks/prebuilt"
const COMMANDER_PREBUILT_DIR := "res://data/decks/commander"
const COMMANDER_PREBUILT_PREFIX := "commander:prebuilt:"
const XG_COMMANDER_PREBUILT_DIR := "res://data/decks/grand_commander"
const GRAND_COMMANDER_PREBUILT_DIR := "res://data/decks/small_grand_commander"
const SECTION_LEADERS := "essencia"
## The player's own decks (built in MEUS DECKS) share the hub with the prebuilt ones.
const SECTION_MINE := "meus"
## Id prefixes of decks registered at run time: the player's own decks on this device, and the decks
## the match server received from the players of a room.
const PLAYER_PREFIX := "mine:"
const ROOM_PREFIX := "room:"
const MAX_CUSTOM_NAME := 60
const MAX_CUSTOM_DESCRIPTION := 400
const MAX_CUSTOM_COPIES := 99

static var _decks: Dictionary = {}
static var _ids: Array[String] = []
static var _commander_ids: Array[String] = []
static var _grand_commander_ids: Array[String] = []
static var _xg_commander_ids: Array[String] = []
static var _loaded := false
## Decks added at run time with register_custom, in the order they were registered.
static var _custom_decks: Dictionary = {}
static var _custom_ids: Array[String] = []

static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	for file_name in DirAccess.get_files_at(PREBUILT_DIR):
		if not file_name.ends_with(".json"):
			continue
		var f := FileAccess.open(PREBUILT_DIR + "/" + file_name, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			_decks[file_name.trim_suffix(".json")] = parsed
	for id in _decks:
		_ids.append(String(id))
	_ids.sort_custom(_prebuilt_order)
	_load_commander_prebuilts(COMMANDER_PREBUILT_DIR, COMMANDER_FORMAT, _commander_ids)
	_load_commander_prebuilts(GRAND_COMMANDER_PREBUILT_DIR, GRAND_COMMANDER_FORMAT, _grand_commander_ids)
	_load_commander_prebuilts(XG_COMMANDER_PREBUILT_DIR, XG_COMMANDER_FORMAT, _xg_commander_ids)


static func _load_commander_prebuilts(path: String, format: String, ordered: Array[String]) -> void:
	for file_name in DirAccess.get_files_at(path):
		if not file_name.ends_with(".json"):
			continue
		var f := FileAccess.open(path + "/" + file_name, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if not parsed is Dictionary or parsed.get("format", COMMANDER_FORMAT) != format:
			push_warning("Prebuilt com formato incorreto (%s/%s)" % [path, file_name])
			continue
		var checked := check_commander_deck(parsed, true)
		if not checked.errors.is_empty():
			push_warning("Prebuilt de %s inválido (%s): %s" % [format_label(format), file_name, checked.errors[0]])
			continue
		var id := commander_prefix(format) + "prebuilt:" + file_name.trim_suffix(".json")
		_decks[id] = checked.deck
		_decks[id]["order"] = int(parsed.get("order", 999))
		_decks[id]["ai_profile"] = String(parsed.get("ai_profile", "midrange"))
		ordered.append(id)
	ordered.sort_custom(_prebuilt_order)


static func _prebuilt_order(a: String, b: String) -> bool:
	var oa := int(_decks[a].get("order", 999))
	var ob := int(_decks[b].get("order", 999))
	return oa < ob if oa != ob else a < b

static func commander_prebuilt_ids(format := COMMANDER_FORMAT) -> Array[String]:
	_load()
	match format:
		GRAND_COMMANDER_FORMAT: return _grand_commander_ids.duplicate()
		XG_COMMANDER_FORMAT: return _xg_commander_ids.duplicate()
		_: return _commander_ids.duplicate()


## Standard prebuilt deck ids in display order (decks registered at run time are not included: see custom_ids).
## A copy, so a caller that appends the player's own decks to it cannot corrupt the prebuilt list.
static func ids() -> Array[String]:
	_load()
	return _ids.duplicate()

static func development_mode_enabled() -> bool:
	return OS.get_cmdline_user_args().has("--dev")

static func is_card_visible(card_id: String) -> bool:
	return development_mode_enabled() or not bool(CardDB.card(card_id).get("unreleased", false))

static func is_leader_visible(leader_id: String) -> bool:
	if not CardDB.data()["leaders"].has(leader_id):
		return false
	return development_mode_enabled() or not bool(CardDB.leader(leader_id).get("unreleased", false))

static func visible_leader_ids() -> Array[String]:
	var visible: Array[String] = []
	for leader_id in CardDB.data()["leaders"]:
		if is_leader_visible(String(leader_id)):
			visible.append(String(leader_id))
	return visible

static func is_deck_visible(deck_id: String) -> bool:
	if not has(deck_id):
		return false
	if development_mode_enabled():
		return true
	var deck: Dictionary = get_deck(deck_id)
	if is_commander_format(deck.get("format", "")):
		return commander_eligible(String(deck.get("commander", "")), true)
	return not bool(deck.get("unreleased", false)) and is_leader_visible(String(deck.get("leader", "")))

## A banned Leader ("banned": true in its data/leaders file) is still listed everywhere, marked BANIDO, but cannot be
## picked or played unless the game runs in development mode. This is a rule for the menus and the match
## server only: validate_cards / GameState stay unaware of it so the tests can keep building these decks.
static func is_leader_banned(leader_id: String) -> bool:
	if development_mode_enabled() or not CardDB.data()["leaders"].has(leader_id):
		return false
	return bool(CardDB.leader(leader_id).get("banned", false))

## A banned card ("banned": true in its data/cards file) works like a banned Leader: still listed, marked BANIDO,
## but it cannot go into a deck unless the game runs in development mode. Same scope: menus and match server only.
static func is_card_banned(card_id: String) -> bool:
	if development_mode_enabled() or not CardDB.data()["cards"].has(card_id):
		return false
	return bool(CardDB.card(card_id).get("banned", false))

## True when any card of a {card_id: copies} list is banned.
static func has_banned_card(cards: Dictionary) -> bool:
	for card_id in cards:
		if is_card_banned(String(card_id)):
			return true
	return false

## A deck is banned when its Leader is (the prebuilt deck and any deck the player builds around that Leader)
## or when it holds a banned card.
static func is_deck_banned(deck_id: String) -> bool:
	if not has(deck_id):
		return false
	var deck: Dictionary = get_deck(deck_id)
	if deck.get("format", "") == "ucla35":
		return false # The prototype uses its own release gate.
	return is_leader_banned(String(deck["leader"])) or is_card_banned(String(deck.get("commander", ""))) \
		or is_card_banned(resolved_incarnation_id(String(deck["leader"]), String(deck.get("incarnation_id", "")))) or has_banned_card(deck.get("cards", {}))

static func available_ids() -> Array[String]:
	var available: Array[String] = []
	for deck_id in ids():
		if is_deck_visible(deck_id):
			available.append(deck_id)
	return available

## Which hub section a deck belongs to: "essencia" (the default: ESSENCIAIS, exactly one prebuilt deck
## per Leader) or "meus" (the player's own decks).
static func section_of(id: String) -> String:
	_load()
	if _custom_decks.has(id) and _custom_decks[id].get("format", "") == "ucla35":
		return SECTION_LEADERS if bool(_custom_decks[id].get("prebuilt", false)) else SECTION_MINE
	if _custom_decks.has(id):
		return SECTION_MINE
	return String(_decks[id].get("section", SECTION_LEADERS))

static func has(id: String) -> bool:
	_load()
	return _decks.has(id) or _custom_decks.has(id)

static func get_deck(id: String) -> Dictionary:
	_load()
	return _custom_decks[id] if _custom_decks.has(id) else _decks[id]

# ---------------------------------------------------------------- decks registered at run time

## Adds (or replaces) a deck that is not one of the prebuilt files, so the hub, the match and the deck
## list can use it like any other deck. The caller has already checked it is legal.
static func register_custom(
	id: String,
	deck_name: String,
	description: String,
	leader_id: String,
	cards: Dictionary,
	incarnation_id := "",
	chosen_domains: Variant = null,
) -> void:
	_load()
	if not _custom_decks.has(id):
		_custom_ids.append(id)
	var copies: Dictionary = {}
	for card_id in cards:
		copies[String(card_id)] = int(cards[card_id])
	_custom_decks[id] = {
		"name": deck_name,
		"description": description,
		"leader": leader_id,
		"incarnation_id": resolved_incarnation_id(leader_id, incarnation_id),
		"cards": sorted_cards(copies),
		"domains": resolve_deck_domains(leader_id, copies, chosen_domains, incarnation_id),
	}

## Runtime bridge for the original selector and deck list. No legacy Leader or account data.
static func register_ucla35_deck(id: String, data: Dictionary, prebuilt: bool) -> void:
	_load()
	if not _custom_decks.has(id):
		_custom_ids.append(id)
	var copies := {}
	for card_id in data.get("cards", []):
		copies[card_id] = int(copies.get(card_id, 0)) + 1
	_custom_decks[id] = {"name": data.get("label", ""), "description": data.get("desc", ""),
		"leader": CardDB.LEADERLESS_ID, "incarnation_id": "", "format": "ucla35", "prebuilt": prebuilt,
		"cards": sorted_cards(copies), "draw_cards": data.get("cards", []),
		"domains": data.get("domains", []), "featured": data.get("featured", "")}


## Comandante uses its own format, not a Leader that is listed in the catalog.
## Stored cards are the draw pile; the sanctuary copy is represented separately.
static func is_commander_format(format: Variant) -> bool:
	return format == COMMANDER_FORMAT or is_provision_format(format)


static func is_provision_format(format: Variant) -> bool:
	return format in [GRAND_COMMANDER_FORMAT, XG_COMMANDER_FORMAT]


static func min_provisions(format: Variant) -> int:
	match format:
		GRAND_COMMANDER_FORMAT: return GRAND_COMMANDER_MIN_PROVISIONS
		XG_COMMANDER_FORMAT: return XG_COMMANDER_MIN_PROVISIONS
		_: return 0


static func max_provisions(format: Variant) -> int:
	match format:
		GRAND_COMMANDER_FORMAT: return GRAND_COMMANDER_MAX_PROVISIONS
		XG_COMMANDER_FORMAT: return XG_COMMANDER_MAX_PROVISIONS
		_: return 0


## A format changes the count, not the number of effects or the source card.
static func mill_amount(base: int, card_id: String, commander_rules: bool) -> int:
	return base * 2 if commander_rules and card_id not in UNCHANGED_MILL_CARDS else base


## Only applies to a fixed amount of healing addressed to a player, never a creature.
static func fixed_leader_heal_amount(base: int, commander_rules: bool) -> int:
	return ceili(base / 2.0) if commander_rules and base > 2 else base


static func fixed_heal_format_note(format: Variant) -> String:
	return "Curas fixas de 3 ou mais ao jogador são reduzidas à metade, arredondando para cima. Curas proporcionais e de criaturas não mudam." if is_commander_format(format) else ""


static func mill_format_note(format: Variant) -> String:
	if not is_commander_format(format):
		return ""
	var note := "Efeitos que moem cartas, inclusive do próprio deck, moem o dobro. Morakhan, Karuun e Moenda do Seu Belmiro não mudam."
	if is_provision_format(format):
		note += "\nA primeira Fadiga por deck vazio é letal e não pode ser impedida."
	return note


static func format_label(format: Variant) -> String:
	match format:
		COMMANDER_FORMAT: return "Comandante"
		GRAND_COMMANDER_FORMAT: return "Grande Comandante"
		XG_COMMANDER_FORMAT: return "XG Comandante"
		_: return "Padrão"


static func commander_starting_hp(format: Variant) -> int:
	return GRAND_COMMANDER_STARTING_HP if is_provision_format(format) else COMMANDER_STARTING_HP


static func commander_deck_size(format: Variant, cards: Dictionary = {}) -> int:
	match format:
		GRAND_COMMANDER_FORMAT: return GRAND_COMMANDER_DECK_SIZE
		XG_COMMANDER_FORMAT: return XG_COMMANDER_DECK_SIZE
		_: return COMMANDER_FRAGMENT_DECK_SIZE if format == COMMANDER_FORMAT and int(cards.get(FRAGMENT_CARD_ID, 0)) > 0 else COMMANDER_DECK_SIZE


static func commander_max_copies(format: Variant) -> int:
	return 1 if is_provision_format(format) else COMMANDER_MAX_COPIES


static func commander_prefix(format: Variant) -> String:
	return String(format) + ":" if is_provision_format(format) else COMMANDER_PREFIX


static func card_name_key(card_id: String) -> String:
	var printed := String(CardDB.card(card_id).get("name", "")).strip_edges()
	return printed.to_lower() if not printed.is_empty() else card_id


## `include_banned` is for displaying existing decks, never for granting permission to play.
static func commander_eligible(card_id: String, include_banned := false) -> bool:
	if not CardDB.data()["cards"].has(card_id):
		return false
	var card := CardDB.card(card_id)
	return card.get("type") == "unit" and card.get("rarity") in ["mythic", "champion"] and commander_card_available(card_id, COMMANDER_FORMAT, include_banned)


static func is_provision(card_id: String) -> bool:
	return CardDB.data()["cards"].get(card_id, {}).get("type", "") == "provision"


static func provision_count(cards: Dictionary) -> int:
	var total := 0
	for id in cards:
		if is_provision(String(id)):
			total += int(cards[id])
	return total


static func counts_as_commander_champion(card_id: String) -> bool:
	return CardDB.data()["cards"].get(card_id, {}).get("rarity", "") == "champion"


static func commander_champion_count(cards: Dictionary) -> int:
	var total := 0
	for id in cards:
		if counts_as_commander_champion(String(id)):
			total += int(cards[id])
	return total


static func commander_card_available(card_id: String, format := COMMANDER_FORMAT, include_banned := false) -> bool:
	return CardDB.data()["cards"].has(card_id) and is_card_visible(card_id) and (include_banned or not is_card_banned(card_id)) \
		and is_deckable(card_id, CardDB.LEADERLESS_ID, format)


## The creature's printed name is what matters: an alternate id with the same exact name is still reserved.
static func commander_name_reserved(card_id: String, commander_id: String) -> bool:
	var cards: Dictionary = CardDB.data()["cards"]
	if not cards.has(card_id) or not cards.has(commander_id):
		return false
	var card: Dictionary = cards[card_id]
	var name := String(card.get("name", ""))
	return CardDB.has_type(card, "unit") and not name.is_empty() and name == String(cards[commander_id].get("name", ""))


static func commander_card_fits(card_id: String, commander_id: String, format := COMMANDER_FORMAT, include_banned := false) -> bool:
	if not commander_eligible(commander_id, include_banned) or not commander_card_available(card_id, format, include_banned) or commander_name_reserved(card_id, commander_id):
		return false
	var domains := CardDB.essences_of(CardDB.card(commander_id))
	var card_domains := CardDB.essences_of(CardDB.card(card_id))
	return card_domains.has("neutra") or card_domains.any(func(domain): return domains.has(domain))


static func has_unique_copy_limit(card_id: String) -> bool:
	return int((CardDB.data()["cards"].get(card_id, {}) as Dictionary).get("max_copies", 0)) == 1


static func commander_copy_limit(card_id: String, commander_id: String, format := COMMANDER_FORMAT) -> int:
	if commander_name_reserved(card_id, commander_id):
		return 0
	if is_provision(card_id):
		return max_provisions(format)
	var limit := COMMANDER_FRAGMENT_MAX_COPIES if format == COMMANDER_FORMAT and card_id == FRAGMENT_CARD_ID else commander_max_copies(format)
	return mini(limit, int((CardDB.data()["cards"].get(card_id, {}) as Dictionary).get("max_copies", limit)))


static func check_commander_deck(raw: Variant, include_banned := false) -> Dictionary:
	var errors: Array[String] = []
	if not raw is Dictionary or not raw.get("commander", "") is String or not raw.get("cards") is Dictionary:
		return {"deck": {}, "errors": ["Deck de Comandante malformado."]}
	var format := String(raw.get("format", COMMANDER_FORMAT))
	if not is_commander_format(format):
		return {"deck": {}, "errors": ["Formato de Comandante inválido."]}
	var seen_names := {}
	var commander_id := CardDB.canonical_card_id(String(raw.get("commander", "")))
	if not include_banned and is_card_banned(commander_id):
		return {"deck": {}, "errors": ["Comandante banido."]}
	if not commander_eligible(commander_id, include_banned):
		return {"deck": {}, "errors": ["Escolha uma criatura Mítica ou Campeã válida como Comandante."]}
	var cards: Dictionary = {}
	var total := 0
	for raw_id in raw["cards"]:
		var id := CardDB.canonical_card_id(String(raw_id))
		var count: Variant = raw["cards"][raw_id]
		if commander_name_reserved(id, commander_id) or (is_provision_format(format) and card_name_key(id) == card_name_key(commander_id)):
			errors.append("%s: a criatura tem o mesmo nome do Comandante. Remova do deck de compra; ela já está no Santuário." % id)
			continue
		if is_provision(id) and not is_provision_format(format):
			errors.append("%s: Provisões só podem entrar em Grande Comandante e XG Comandante." % id)
			continue
		if (count is int or count is float) and count > 1 and has_unique_copy_limit(id):
			errors.append("%s: Única. Só pode haver 1 cópia no deck de compra." % id)
			continue
		if cards.has(id) or not (count is int or count is float) or not is_finite(float(count)) \
				or float(count) != floorf(float(count)) or count < 1 or count > commander_copy_limit(id, commander_id, format):
			errors.append("%s: quantidade inválida." % id)
			continue
		if not include_banned and is_card_banned(id):
			errors.append("%s: carta banida." % id)
			continue
		if not commander_card_fits(id, commander_id, format, include_banned):
			errors.append("%s: carta indisponível ou fora dos domínios do Comandante." % id)
			continue
		if is_provision_format(format) and not is_provision(id):
			var name_key := card_name_key(id)
			if seen_names.has(name_key):
				errors.append("%s: só pode haver uma carta de cada nome." % id)
				continue
			seen_names[name_key] = true
		cards[id] = int(count)
		total += int(count)
	var required := commander_deck_size(format, cards)
	if total != required:
		errors.append("O deck precisa ter %d cartas além do Comandante (tem %d)." % [required, total])
	if format == COMMANDER_FORMAT:
		var champions := commander_champion_count(cards)
		if champions > COMMANDER_MAX_CHAMPION_COPIES:
			errors.append("O deck de compra só pode ter até %d cópias de Campeões (tem %d)." % [COMMANDER_MAX_CHAMPION_COPIES, champions])
	if is_provision_format(format):
		var provisions := provision_count(cards)
		if provisions < min_provisions(format):
			errors.append("O deck precisa ter pelo menos %d Provisões (tem %d)." % [min_provisions(format), provisions])
		elif provisions > max_provisions(format):
			errors.append("O deck só pode ter até %d Provisões (tem %d)." % [max_provisions(format), provisions])
	var title := str(raw.get("name", "")).strip_edges().left(MAX_CUSTOM_NAME)
	return {"deck": {
		"format": format,
		"name": title if not title.is_empty() else String(CardDB.card(commander_id)["name"]),
		"description": str(raw.get("description", "")).strip_edges().left(MAX_CUSTOM_DESCRIPTION),
		"leader": CardDB.LEADERLESS_ID,
		"commander": commander_id,
		"incarnation_id": commander_id,
		"domains": CardDB.essences_of(CardDB.card(commander_id)),
		"cards": sorted_cards(cards),
	}, "errors": errors}


static func register_commander_deck(id: String, raw: Dictionary, include_banned := false) -> bool:
	var checked := check_commander_deck(raw, include_banned)
	if not checked.errors.is_empty():
		return false
	if not _custom_decks.has(id):
		_custom_ids.append(id)
	_custom_decks[id] = checked.deck
	return true


## Removes every registered deck whose id starts with `prefix` (PLAYER_PREFIX / ROOM_PREFIX).
static func clear_custom(prefix: String) -> void:
	for id in _custom_ids.duplicate():
		if id.begins_with(prefix):
			_custom_decks.erase(id)
			_custom_ids.erase(id)

## Ids of the registered decks that start with `prefix`, in registration order.
static func custom_ids(prefix: String) -> Array[String]:
	var matching: Array[String] = []
	for id in _custom_ids:
		if id.begins_with(prefix):
			matching.append(id)
	return matching

## Checks a deck that arrived from outside (a client talking to the match server) and cleans it.
## Returns {"deck": {name, description, leader, incarnation_id, cards}, "errors": [String]}; the deck
## may be used only when errors is empty. Nothing in `raw` is trusted: unknown cards, an Encarnação
## that does not share the Leader's name, tokens and odd copy counts are all errors.
static func check_incoming(raw: Variant) -> Dictionary:
	var errors: Array[String] = []
	if not raw is Dictionary:
		return {"deck": {}, "errors": ["deck ausente ou malformado"] as Array[String]}
	var leader_id := String(raw.get("leader", ""))
	if not CardDB.data()["leaders"].has(leader_id):
		return {"deck": {}, "errors": ["Líder desconhecido"] as Array[String]}
	if is_leader_banned(leader_id):
		return {"deck": {}, "errors": ["Líder banido"] as Array[String]}
	var cards: Dictionary = {}
	var raw_cards: Variant = raw.get("cards", {})
	if not raw_cards is Dictionary:
		return {"deck": {}, "errors": ["lista de cartas malformada"] as Array[String]}
	var requested_incarnation := String(raw.get("incarnation_id", ""))
	if requested_incarnation != "" and not CardDB.is_incarnation_option(leader_id, requested_incarnation):
		errors.append("%s não pode ser a Encarnação deste Líder" % requested_incarnation)
	var incarnation_id := resolved_incarnation_id(leader_id, requested_incarnation)
	if is_card_banned(incarnation_id):
		errors.append("Encarnação banida")
	for card_id in raw_cards:
		var id := CardDB.canonical_card_id(String(card_id))
		var copies_value: Variant = raw_cards[card_id]
		if cards.has(id):
			errors.append("%s: carta duplicada" % id)
			continue
		if not (copies_value is int or copies_value is float):
			errors.append("%s: quantidade inválida" % id)
			continue
		var copies := int(copies_value)
		if not CardDB.data()["cards"].has(id):
			errors.append("%s: carta desconhecida" % id)
		elif copies < 1 or copies > MAX_CUSTOM_COPIES:
			errors.append("%s: quantidade inválida" % id)
		elif is_card_banned(id):
			errors.append("%s: carta banida" % id)
		elif id != incarnation_id and not is_deckable(id, leader_id):
			errors.append("%s: não pode entrar no deck" % id)
		else:
			cards[id] = copies
	var choice: Variant = domain_selection_in(raw)
	if raw.has("domains") and not choice is Array:
		return {"deck": {}, "errors": ["Domínios do deck malformados"] as Array[String]}
	if not raw.has("domains") and not choice is String:
		return {"deck": {}, "errors": ["Domínios do deck malformados"] as Array[String]}
	var domains := resolve_deck_domains(leader_id, cards, choice, incarnation_id)
	var deck_name := String(raw.get("name", "")).strip_edges().left(MAX_CUSTOM_NAME)
	var deck := {
		"name": deck_name if deck_name != "" else "Deck sem nome",
		"description": String(raw.get("description", "")).left(MAX_CUSTOM_DESCRIPTION),
		"leader": leader_id,
		"incarnation_id": incarnation_id,
		"domains": domains,
		"cards": cards,
	}
	if errors.is_empty():
		errors.append_array(validate_cards(leader_id, cards, incarnation_id, choice))
	return {"deck": deck, "errors": errors}

## Cards in the draw deck; the Encarnação and Leader are outside it.
static func card_count(id: String) -> int:
	var deck := get_deck(id)
	var incarnation_id := resolved_incarnation_id(String(deck["leader"]), String(deck.get("incarnation_id", "")))
	var cards: Dictionary = deck["cards"]
	var total := 0
	for cid in cards:
		total += int(cards[cid])
	return total if is_commander_format(deck.get("format", "")) else total - mini(1, int(cards.get(incarnation_id, 0)))

## The declared pair, not the incidental domains printed on guest cards.
static func domains_in(leader_id: String, cards: Dictionary, selected_incarnation_id := "", chosen_domains: Variant = null) -> Array[String]:
	return resolve_deck_domains(leader_id, cards, chosen_domains, selected_incarnation_id)

## The deck list in the order the files are kept: printed cost (lowest first), then units before
## spells and other types, then card id. Used by tools/sort_decks.gd and checked by the tests.
static func sorted_cards(cards: Dictionary) -> Dictionary:
	var card_ids: Array = cards.keys()
	card_ids.sort_custom(_comes_before)
	var sorted: Dictionary = {}
	for card_id in card_ids:
		sorted[card_id] = cards[card_id]
	return sorted

static func _comes_before(first_id: String, second_id: String) -> bool:
	var first_card := CardDB.card(first_id)
	var second_card := CardDB.card(second_id)
	var first_cost := int(first_card.get("cost", 0))
	var second_cost := int(second_card.get("cost", 0))
	if first_cost != second_cost:
		return first_cost < second_cost
	var first_type := CardDB.TYPES.find(first_card.get("type", ""))
	var second_type := CardDB.TYPES.find(second_card.get("type", ""))
	if first_type != second_type:
		return first_type < second_type
	return first_id < second_id

## Returns a list of rule violations; empty means the deck is legal.
static func validate(deck_id: String) -> Array[String]:
	var d := get_deck(deck_id)
	if is_commander_format(d.get("format", "")):
		var errors: Array[String] = []
		errors.assign(check_commander_deck(d).errors)
		return errors
	return validate_cards(d["leader"], d["cards"], String(d.get("incarnation_id", "")), domain_selection_in(d))

## Resolve a saved/manual choice while keeping decks written before incarnation selection compatible.
static func resolved_incarnation_id(leader_id: String, selected_id := "") -> String:
	if leader_id == CardDB.LEADERLESS_ID:
		return selected_id
	if selected_id != "" and CardDB.is_incarnation_option(leader_id, selected_id):
		return selected_id
	return String(CardDB.leader(leader_id).get("incarnation", ""))

## A Fragment in the draw deck requires a larger starting library.
static func required_deck_size(cards: Dictionary) -> int:
	return FRAGMENT_DECK_SIZE if int(cards.get(FRAGMENT_CARD_ID, 0)) > 0 else DECK_SIZE


## The Fragment is the sole exception that may exceed the normal copy cap.
static func copy_limit(card_id: String) -> int:
	var c := CardDB.card(card_id)
	var limit := 1 if c.get("rarity", "") == "champion" else (10 if card_id == FRAGMENT_CARD_ID else MAX_COPIES)
	return mini(limit, int(c.get("max_copies", limit)))

## A neutral Leader has no non-neutral domain of its own.
static func is_neutral_leader(leader_id: String) -> bool:
	if not CardDB.data()["leaders"].has(leader_id):
		return false
	return CardDB.leader_essences(CardDB.leader(leader_id)).all(func(domain): return domain == "neutra")

## The chosen card is stored explicitly: JSON and deck codes need not preserve dictionary order.
## For old decks with no choice recorded, prefer a card that makes the existing list legal.
static func neutral_domain_anchor(leader_id: String, cards: Dictionary, requested_id := "", incarnation_id := "") -> String:
	if not is_neutral_leader(leader_id):
		return ""
	var reserved := resolved_incarnation_id(leader_id, incarnation_id)
	if requested_id != "" and int(cards.get(requested_id, 0)) > (1 if requested_id == reserved else 0) \
		and CardDB.data()["cards"].has(requested_id) and not has_tribal_deckbuilding_exemption(leader_id, requested_id) \
		and not CardDB.essences_of(CardDB.card(requested_id)).has("neutra"):
		return requested_id
	var candidates: Array[String] = []
	for raw_id in cards:
		var id := String(raw_id)
		if int(cards[raw_id]) <= (1 if id == reserved else 0) or not CardDB.data()["cards"].has(id):
			continue
		if not has_tribal_deckbuilding_exemption(leader_id, id) and not CardDB.essences_of(CardDB.card(id)).has("neutra"):
			candidates.append(id)
	for id in candidates:
		var domains := CardDB.essences_of(CardDB.card(id))
		if candidates.all(func(other): return card_fits_domains(other, domains)):
			return id
	return candidates[0] if not candidates.is_empty() else ""

const DECK_DOMAIN_COUNT := 2
const DECK_DOMAIN_REQUIRED := "Escolha pelo menos 1 domínio do deck"

static func domain_selection_in(deck: Dictionary) -> Variant:
	return deck.get("domains", deck.get("domain_anchor_id", ""))

static func domain_options() -> Array:
	return CardDB.DOMAIN_ORDER.filter(func(domain): return domain != "neutra")

static func fixed_domains(leader_id: String) -> Array[String]:
	var fixed: Array[String] = []
	if CardDB.data()["leaders"].has(leader_id):
		fixed.assign(CardDB.leader_essences(CardDB.leader(leader_id)).filter(
			func(domain): return domain_options().has(domain)))
	return fixed

## A playable deck declares one or two domains; an empty choice is only a neutral Leader's draft.
static func domain_selection_error(leader_id: String, selection: Variant, allow_partial := false) -> String:
	if not selection is Array or selection.size() > DECK_DOMAIN_COUNT:
		return "O deck pode declarar até 2 domínios distintos"
	var fixed := fixed_domains(leader_id)
	var seen: Array[String] = []
	var options := domain_options()
	for domain in selection:
		if not domain is String or not options.has(domain) or seen.has(domain):
			return "Escolha domínios válidos, distintos e não neutros"
		seen.append(domain)
	if not fixed.all(func(domain): return seen.has(domain)):
		return "Os domínios do Líder são obrigatórios"
	if not allow_partial and seen.is_empty():
		return DECK_DOMAIN_REQUIRED
	return ""

static func resolve_deck_domains(leader_id: String, cards: Dictionary, selection: Variant = null, incarnation_id := "") -> Array[String]:
	var fixed := fixed_domains(leader_id)
	if not CardDB.data()["leaders"].has(leader_id) or fixed.size() == DECK_DOMAIN_COUNT:
		return fixed
	if selection is Array:
		if domain_selection_error(leader_id, selection, true).is_empty():
			var declared := fixed.duplicate()
			for domain in selection:
				if not declared.has(domain):
					declared.append(domain)
			return declared
		return fixed
	# Legacy saves/codes omitted the pair. Make a deterministic migration without dropping cards.
	var anchor := neutral_domain_anchor(leader_id, cards, String(selection) if selection is String else "", incarnation_id) if selection is String and selection != "" else ""
	var anchor_domains := CardDB.essences_of(CardDB.card(anchor)) if anchor != "" else []
	var options := domain_options()
	var weighted: Array[Dictionary] = []
	var reserved := resolved_incarnation_id(leader_id, incarnation_id)
	var migration_cards := cards.duplicate()
	if reserved != "" and not migration_cards.has(reserved):
		migration_cards[reserved] = 1
	for raw_id in migration_cards:
		var id := String(raw_id)
		var copies := int(migration_cards[raw_id])
		if copies <= 0 or not CardDB.data()["cards"].has(id) or has_tribal_deckbuilding_exemption(leader_id, id):
			continue
		var source_domains := CardDB.essences_of(CardDB.card(id))
		if not source_domains.has("neutra"):
			weighted.append({"domains": source_domains, "copies": copies})
	var best := fixed.duplicate()
	var best_score := -1
	for i in options.size():
		for j in range(i + 1, options.size()):
			var pair: Array[String] = [options[i], options[j]]
			if not fixed.all(func(domain): return pair.has(domain)):
				continue
			var score := 0
			for entry in weighted:
				if entry["domains"].any(func(domain): return pair.has(domain)):
					score += int(entry["copies"]) * 4
			for domain in anchor_domains:
				if pair.has(domain):
					score += 1
			if score > best_score:
				best_score = score
				best = fixed.duplicate()
				for domain in pair:
					if not best.has(domain):
						best.append(domain)
	return best

static func allowed_domains(leader_id: String, cards: Dictionary, chosen_domains: Variant = null, incarnation_id := "") -> Array[String]:
	return resolve_deck_domains(leader_id, cards, chosen_domains, incarnation_id)

## A Leader may exempt printed units of specified tribes from both deckbuilding caps.
static func deckbuilding_exempt_tribes(leader_id: String) -> Array:
	if not CardDB.data()["leaders"].has(leader_id):
		return []
	var ability: Dictionary = CardDB.leader(leader_id).get("ability", {})
	var tribes: Variant = ability.get("deckbuilding_exempt_tribes", [])
	return tribes if ability.get("passive", false) and tribes is Array else []

static func has_tribal_deckbuilding_exemption(leader_id: String, card_id: String) -> bool:
	var tribes := deckbuilding_exempt_tribes(leader_id)
	if tribes.is_empty():
		return false
	var card := CardDB.card(card_id)
	var printed_tribes: Array = card.get("tribe", [])
	return card.get("type", "") == "unit" and printed_tribes.any(func(tribe): return tribes.has(tribe))

static func counts_toward_elite_limit(leader_id: String, card_id: String) -> bool:
	return CardDB.card(card_id).get("rarity", "") == "champion" and not has_tribal_deckbuilding_exemption(leader_id, card_id)

static func card_fits_domains(card_id: String, domains: Array, leader_id := "") -> bool:
	if has_tribal_deckbuilding_exemption(leader_id, card_id):
		return true
	var card_domains := CardDB.essences_of(CardDB.card(card_id))
	return card_domains.has("neutra") or card_domains.any(func(domain): return domains.has(domain))

## Used by editors that want to test an addition to a deck, including while it is still empty.
static func is_outside_leader_domain(leader_id: String, card_id: String, cards: Dictionary = {}, chosen_domains: Variant = null, incarnation_id := "") -> bool:
	var domains := fixed_domains(leader_id) if chosen_domains == null and cards.is_empty() else allowed_domains(leader_id, cards, chosen_domains, incarnation_id)
	return not card_fits_domains(card_id, domains, leader_id)

## Neutral cards are always free. Every other card must share a declared domain.
static func domain_check(leader_id: String, cards: Dictionary, chosen_domains: Variant = null, incarnation_id := "") -> Dictionary:
	var incompatible: Array[String] = []
	var count := 0
	var domains := allowed_domains(leader_id, cards, chosen_domains, incarnation_id)
	for card_id in cards:
		var copies := int(cards[card_id])
		if copies > 0 and not card_fits_domains(String(card_id), domains, leader_id):
			incompatible.append(String(CardDB.card(String(card_id)).get("name", card_id)))
			count += copies
	var error := domain_selection_error(leader_id, chosen_domains if chosen_domains is Array else domains)
	if error == "" and not incompatible.is_empty():
		error = "%s não compartilha domínio com o deck" % incompatible[0]
		if incompatible.size() > 1:
			error += " (+%d outras cartas)" % (incompatible.size() - 1)
	return {"mode": "ok" if error == "" else "invalid", "error": error, "incompatible_copies": count}

## Strictly the Leader's own domain: at least one domain of the card is one the Leader has. Unlike a
## non-guest, a neutral card does not pass (unless the Leader itself is neutral), because neutral fits any deck.
static func is_in_leader_domain(leader_id: String, card_id: String) -> bool:
	var leader_domains: Array = CardDB.leader(leader_id)["essences"]
	var card_domains := CardDB.essences_of(CardDB.card(card_id))
	return card_domains.any(func(domain): return leader_domains.has(domain))

## Cards a player may put in a deck by hand. With no Leader context, canonical Encarnações are
## conservatively reserved; when a Leader is supplied, the other Leaders' Champions are draftable.
## Tokens and cards that only enter through effects or transformations are never draftable.
static func is_deckable(card_id: String, leader_id := "", format := "standard") -> bool:
	if is_provision(card_id) and not is_provision_format(format):
		return false
	var c := CardDB.card(card_id)
	var leader_card_blocked := CardDB.is_leader_card(card_id) and leader_id == ""
	return not (leader_card_blocked or c.get("token", false) or c.get("undraftable", false) or c.get("transform_only", false))

## The totals the deck rules are written in, for any {card_id: copies} list under the given Leader:
##   total              cards that are drawn (one selected Encarnação copy is not counted)
##   elite              Champion copies subject to the cap
##   elite_exempt       Champion copies exempt from the cap
##   domain_mode        "ok" or "invalid" (see domain_check)
##   domain_error       why the domains are not allowed ("" when they are)
##   incompatible_copies  copies that do not share a domain and are not neutral
##   incarnation        copies of the Leader's Encarnação in the list
static func stats(leader_id: String, cards: Dictionary, selected_incarnation_id := "", chosen_domains: Variant = null) -> Dictionary:
	var incarnation_id := resolved_incarnation_id(leader_id, selected_incarnation_id)
	var total := 0
	var elite_cards := 0
	var exempt_elite_cards := 0
	for id in cards:
		var n: int = cards[id]
		total += n
		if String(id) == incarnation_id and n > 0:
			total -= 1 # reserve exactly one physical copy; other copies stay in the draw deck
		if counts_toward_elite_limit(leader_id, String(id)):
			elite_cards += n
		elif CardDB.card(id).get("rarity", "") == "champion":
			exempt_elite_cards += n
	var domain_result := domain_check(leader_id, cards, chosen_domains, incarnation_id)
	return {
		"total": total,
		"required_total": required_deck_size(cards),
		"elite": elite_cards,
		"elite_exempt": exempt_elite_cards,
		"domain_mode": domain_result["mode"],
		"domain_error": domain_result["error"],
		"incompatible_copies": domain_result["incompatible_copies"],
		"incarnation": int(cards.get(incarnation_id, 0)),
	}

## Same check for any {card_id: copies} list under the given Leader.
static func validate_cards(leader_id: String, cards: Dictionary, selected_incarnation_id := "", chosen_domains: Variant = null) -> Array[String]:
	var errors: Array[String] = []
	var incarnation_id := resolved_incarnation_id(leader_id, selected_incarnation_id)
	if selected_incarnation_id != "" and not CardDB.is_incarnation_option(leader_id, selected_incarnation_id):
		errors.append("%s não pode ser a Encarnação deste Líder" % selected_incarnation_id)
	for id in cards:
		var n: int = cards[id]
		var c := CardDB.card(id)
		var limit := copy_limit(id)
		if n > limit:
			errors.append("%s: mais de %d cópia%s" % [id, limit, "" if limit == 1 else "s"])
		if is_provision(String(id)):
			errors.append("%s: Provisões só podem entrar em Grande Comandante e XG Comandante." % id)
		if c.get("transform_only", false):
			errors.append("%s: só entra em jogo por transformação" % id)
		if c.get("undraftable", false):
			errors.append("%s: não pode entrar no deck (só é colocada em jogo por um efeito)" % id)
	var incarnation_copies := int(cards.get(incarnation_id, 0))
	if incarnation_copies > 1:
		errors.append("A Encarnação escolhida só pode ter 1 cópia (%d encontradas)" % incarnation_copies)
	var totals := stats(leader_id, cards, incarnation_id, chosen_domains)
	if totals["domain_error"] != "":
		errors.append(totals["domain_error"])
	if totals["elite"] > MAX_ELITE_CARDS:
		errors.append("%d Campeãs (máximo %d)" % [totals["elite"], MAX_ELITE_CARDS])
	if totals["total"] != totals["required_total"]:
		errors.append("deck tem %d cartas fora a Encarnação (precisa de %d)" % [totals["total"], totals["required_total"]])
	if totals["incarnation"] == 0:
		errors.append("o deck precisa de exatamente 1 Encarnação do Líder (%s)" % incarnation_id)
	return errors
