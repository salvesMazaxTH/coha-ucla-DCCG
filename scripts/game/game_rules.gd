extends RefCounted

const STARTING_LIFE := 30
const LOCATION_ORDER := ["left", "right"]
const SLOTS_PER_LOCATION := 4
const DECK_SIZE := 25
const MAX_COPIES_PER_CARD := 2
const MAX_CHAMPION_COPIES_PER_CARD := 1
const MAX_CHAMPION_COPIES := 12
## Domínios restringem a construção do deck (não substituem o elemento). Um deck tem até dois domínios
## principais e toda carta não neutra precisa ter pelo menos um deles. Cartas neutras (sem domínio) entram em qualquer deck.
const DOMAIN_ORDER := ["furia", "fluxo", "natureza", "tormenta", "trevas", "devocao"]
const DOMAIN_NAMES := {"furia": "Fúria", "fluxo": "Fluxo", "natureza": "Natureza", "tormenta": "Tormenta", "trevas": "Trevas", "devocao": "Devoção"}
const MAX_DECK_DOMAINS := 2
const STARTING_HAND_SIZE := 3
const MAX_HAND_SIZE := 7
const DRAW_PER_TURN := 1
const MULLIGAN_ALLOWED := false
const MAX_MANA := 10
const STARTING_MANA_SOURCES := 2
const NATURAL_MANA_SOURCES_PER_TURN := 1
const SIMULTANEOUS_REVEAL := true
const ALTERNATING_INITIATIVE := true
const ALTERNATE_REVEALED_ACTIONS := false
const RESOLVE_DEATH_TRIGGERS_BEFORE_NEXT_ACTION := true
const CHECK_VICTORY_AFTER_ACTION_QUEUE := true
const SIMULTANEOUS_ZERO_LIFE_IS_DRAW := true
const BLEEDING_DAMAGE_PER_STACK := 1
const POISON_DAMAGE_PER_STACK := 1
const BURNING_STACKABLE := false
const BURNING_TICK_USES_CURRENT_POWER := true
const STATUS_TICKS_AT_START_OF_TURN := true

static func next_initiative_player(player_index: int) -> int:
	return 1 if player_index == 0 else 0

static func canonical_card_type(card_type: Variant) -> String:
	var normalized := String(card_type).strip_edges().to_lower()
	if normalized in ["creature", "unit", "minion", "criatura"]:
		return "creature"
	if normalized in ["spell", "feitico", "feitiço", "sorcery", "instant"]:
		return "spell"
	return normalized

## Ongoing status piles persist until an effect removes them. Burning is one flag,
## and its half-Power damage rounds down to favor the affected card.
static func status_tick_damage(statuses: Dictionary, current_power: int) -> Dictionary:
	var bleeding := maxi(0, int(statuses.get("bleeding", 0))) * BLEEDING_DAMAGE_PER_STACK
	var poison := maxi(0, int(statuses.get("poison", 0))) * POISON_DAMAGE_PER_STACK
	var burning := floori(float(maxi(0, current_power)) / 2.0) if bool(statuses.get("burning", false)) else 0
	return {"bleeding": bleeding, "poison": poison, "burning": burning, "total": bleeding + poison + burning}

static func normalize_status_name(status_name: String) -> String:
	var normalized := status_name.strip_edges().to_lower()
	if normalized in ["bleeding", "bleed", "sangramento"]:
		return "bleeding"
	if normalized in ["poison", "poisoned", "veneno"]:
		return "poison"
	if normalized in ["burning", "burn", "queimadura"]:
		return "burning"
	if normalized in ["frozen", "freeze", "congelado", "congelar", "congelada"]:
		return "frozen"
	return normalized

## Copy limit for one card: Champion rarity allows a single copy, any other rarity allows two.
static func max_copies_for_card(card: Dictionary) -> int:
	if String(card.get("rarity", "")).strip_edges().to_lower() == "champion":
		return MAX_CHAMPION_COPIES_PER_CARD
	return MAX_COPIES_PER_CARD

## Domains of one card, in authored order (the first one drives the frame colour). Accepts "domains" as an
## Array or "domain" as a String; unknown ids are ignored. An empty result means a neutral card.
static func card_domains(card: Dictionary) -> Array[String]:
	var raw: Variant = card.get("domains", card.get("domain", []))
	var values: Array = raw if typeof(raw) == TYPE_ARRAY else [raw]
	var result: Array[String] = []
	for value in values:
		var domain := String(value).strip_edges().to_lower()
		if domain in DOMAIN_ORDER and domain not in result:
			result.append(domain)
	return result

static func domain_name(domain: String) -> String:
	return String(DOMAIN_NAMES.get(domain, domain.capitalize()))

static func domain_names(domains: Array) -> String:
	var names: Array[String] = []
	for domain in domains:
		names.append(domain_name(String(domain)))
	return ", ".join(names)

## Finds the smallest set of at most MAX_DECK_DOMAINS domains that shares at least one domain with every
## non-neutral card of the deck. Returns {"legal": bool, "domains": Array[String] (main domains, empty for an
## all-neutral deck), "used": Array[String] (every domain that appears in the deck)}.
static func deck_domain_info(card_ids: Array, catalog: Dictionary) -> Dictionary:
	var card_sets: Array = []
	var used: Array[String] = []
	for value in card_ids:
		var card_value: Variant = catalog.get(String(value), null)
		if typeof(card_value) != TYPE_DICTIONARY:
			continue
		var domains := card_domains(card_value)
		if domains.is_empty():
			continue
		card_sets.append(domains)
		for domain in domains:
			if domain not in used:
				used.append(domain)
	used.sort_custom(func(a: String, b: String) -> bool: return DOMAIN_ORDER.find(a) < DOMAIN_ORDER.find(b))
	if card_sets.is_empty():
		return {"legal": true, "domains": [] as Array[String], "used": used}
	var candidates: Array = []
	for first in used.size():
		candidates.append([used[first]])
	for first in used.size():
		for second in range(first + 1, used.size()):
			candidates.append([used[first], used[second]])
	for candidate in candidates:
		if _domains_cover_cards(candidate, card_sets):
			var main: Array[String] = []
			for domain in candidate:
				main.append(String(domain))
			return {"legal": true, "domains": main, "used": used}
	return {"legal": false, "domains": [] as Array[String], "used": used}

static func _domains_cover_cards(main_domains: Array, card_sets: Array) -> bool:
	for domains in card_sets:
		var covered := false
		for domain in domains:
			if domain in main_domains:
				covered = true
				break
		if not covered:
			return false
	return true

## True when adding the card keeps the deck's domain rule satisfiable (neutral cards always fit).
static func deck_accepts_domains(card_ids: Array, catalog: Dictionary, card: Dictionary) -> bool:
	if card_domains(card).is_empty():
		return true
	var extended := card_ids.duplicate()
	extended.append(String(card.get("id", "")))
	return bool(deck_domain_info(extended, catalog)["legal"])

## Validates deck size, rarity limits and the two-main-domains rule. Element and tribe tags have no deckbuilding restriction.
static func validate_deck(card_ids: Array, catalog: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	if card_ids.size() != DECK_SIZE:
		errors.append("O deck precisa ter exatamente %d cartas." % DECK_SIZE)

	var copies_by_id: Dictionary = {}
	var champion_copies := 0
	for value in card_ids:
		var card_id := String(value)
		copies_by_id[card_id] = int(copies_by_id.get(card_id, 0)) + 1
		if not catalog.has(card_id):
			errors.append("Carta desconhecida: %s." % card_id)
			continue
		var card_value: Variant = catalog[card_id]
		if typeof(card_value) != TYPE_DICTIONARY:
			errors.append("Definição de carta inválida: %s." % card_id)
			continue
		var card: Dictionary = card_value
		var is_token := bool(card.get("token", false))
		if is_token:
			errors.append("Fichas não podem ser incluídas em decks: %s." % card_id)
		var rarity := String(card.get("rarity", "")).strip_edges().to_lower()
		if rarity == "champion":
			champion_copies += 1
		var card_type := String(card.get("type", "")).strip_edges().to_lower()
		if card_type in ["resource", "mana", "mana_source", "energy", "momentum", "fonte"]:
			errors.append("Cartas de recurso não fazem parte deste jogo: %s." % card_id)
		var normalized_type := canonical_card_type(card_type)
		if normalized_type not in ["creature", "spell"]:
			errors.append("Tipo ainda não suportado pelo motor: %s (%s)." % [card_id, card_type])
		if int(card.get("cost", 0)) < 0:
			errors.append("Custo negativo em %s." % card_id)
		if normalized_type == "creature" and not is_token and int(card.get("power", card.get("base_power", 0))) <= 0:
			errors.append("Criatura precisa ter Poder inicial acima de zero: %s." % card_id)

	for card_id in copies_by_id:
		if not catalog.has(card_id) or typeof(catalog[card_id]) != TYPE_DICTIONARY:
			continue
		var max_copies := max_copies_for_card(catalog[card_id])
		if int(copies_by_id[card_id]) > max_copies:
			if max_copies == MAX_CHAMPION_COPIES_PER_CARD:
				errors.append("Máximo de 1 cópia de cada carta Champion: %s." % card_id)
			else:
				errors.append("Máximo de %d cópias de cada carta: %s." % [max_copies, card_id])
	if champion_copies > MAX_CHAMPION_COPIES:
		errors.append("Máximo de %d cópias de raridade Champion no deck." % MAX_CHAMPION_COPIES)
	var domain_info := deck_domain_info(card_ids, catalog)
	if not bool(domain_info["legal"]):
		errors.append("O deck usa domínios demais (%s): dois domínios principais precisam cobrir todas as cartas não neutras." % domain_names(domain_info["used"]))
	return {"valid": errors.is_empty(), "errors": errors, "champion_copies": champion_copies, "domains": domain_info["domains"]}

## Level of a leveled keyword written as "nome:N" (or just "nome" = level 1) in the card's `keywords`; 0 when absent.
static func keyword_level(definition: Dictionary, keyword_name: String) -> int:
	for keyword in definition.get("keywords", []):
		var parts := String(keyword).strip_edges().to_lower().replace("repulsão", "repulsao").split(":", false, 1)
		if not parts.is_empty() and parts[0] == keyword_name:
			return maxi(1, int(parts[1])) if parts.size() > 1 else 1
	return 0

static func repulsion_level(definition: Dictionary) -> int:
	return keyword_level(definition, "repulsao")

## Voo N: N is the mana cost to take off. 0 means the card cannot fly.
static func flight_level(definition: Dictionary) -> int:
	return keyword_level(definition, "voo")
