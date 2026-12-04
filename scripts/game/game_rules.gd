extends RefCounted

const STARTING_LIFE := 30
const LOCATION_ORDER := ["left", "right"]
const SLOTS_PER_LOCATION := 4
const DECK_SIZE := 25
const MAX_COPIES_PER_CARD := 2
const MAX_CHAMPION_COPIES := 12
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
	return normalized

## Validates deck size and rarity limits. Element and tribe tags have no deckbuilding restriction.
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
		if normalized_type == "creature" and int(card.get("power", card.get("base_power", 0))) <= 0:
			errors.append("Criatura precisa ter Poder inicial acima de zero: %s." % card_id)

	for card_id in copies_by_id:
		if int(copies_by_id[card_id]) > MAX_COPIES_PER_CARD:
			errors.append("Máximo de %d cópias de cada carta: %s." % [MAX_COPIES_PER_CARD, card_id])
	if champion_copies > MAX_CHAMPION_COPIES:
		errors.append("Máximo de %d cópias de raridade Champion no deck." % MAX_CHAMPION_COPIES)
	return {"valid": errors.is_empty(), "errors": errors, "champion_copies": champion_copies}
