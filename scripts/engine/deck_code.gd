class_name DeckCode
extends RefCounted
## Shareable deck code, "<prefix>.<base64url>". CSA4 carries the two declared domains.
## - "CSA3." (still read): compact binary, as CSA2 plus a group for 4 copies.
## - "CSA2." (still read): compact binary. Every card and Leader is written as a 3-byte number
##   (a hash of its id), so nothing has to be registered or kept up to date when a card is added.
## - "CSA1." (legacy and fallback): the deck as JSON.
##
## Compact layout, in bytes:
##   3        Leader
##   1        flags (bit 0: the deck uses an Encarnação other than the Leader's default)
##   3        that Encarnação, only when bit 0 is set
##   CSA4: 1 byte for domain count followed by 1 byte per declared domain
##   then, for 1, 2, 3 and (CSA3/4) 4 copies in this order: 1 byte N, followed by N cards of 3 bytes each
##   rest     deck name in UTF-8
## The description is never written (a code is for sharing the cards, and a long description made it huge),
## but codes made earlier may carry one after the name (a 0 byte, then the text), and those are still read.
##
## Two ids can, rarely, hash to the same number. That never produces a wrong deck: a deck that
## uses such a card is written as CSA1 instead, and a CSA2 code that names an ambiguous number is
## refused. tests/run_tests.gd lists collisions so one can be fixed by renaming a card.

const PREFIX_V1 := "CSA1."
const PREFIX_V2 := "CSA2."
const PREFIX_V3 := "CSA3."
const PREFIX_V4 := "CSA4."
const PREFIX_COMMANDER := "CSAC1."
const PREFIX_XG_COMMANDER := "CSAG1."
const PREFIX_GRAND_COMMANDER := "CSAG2."
# Protocol order is fixed; do not use the UI sorting order to encode a domain.
const DOMAIN_CODES := ["furia", "fluxo", "tormenta", "devocao", "natureza", "montanha", "trevas"]
const INDEX_BYTES := 3
const INDEX_MASK := 0xFFFFFF
const MAX_COPIES_IN_CODE := 4
## CSA2 codes were written before decks could hold 4 copies, so they only have 3 groups.
const MAX_COPIES_IN_CODE_V2 := 3
const FLAG_CUSTOM_INCARNATION := 1

## number -> id, or "" when two ids share that number. Built on first use.
static var _card_by_index: Dictionary = {}
static var _leader_by_index: Dictionary = {}
static var _collisions: Array[String] = []

## The number a card or Leader id is written as: FNV-1a (32 bit) folded to 24 bits. It is computed here
## by hand, not with String.hash(), because a shared code must give the same number on every Godot version.
static func index_of(id: String) -> int:
	var running_hash := 2166136261
	for byte in id.to_utf8_buffer():
		running_hash = ((running_hash ^ byte) * 16777619) & 0xFFFFFFFF
	return (running_hash ^ (running_hash >> 24)) & INDEX_MASK

## Human-readable list of ids that share a number (empty when all is well).
static func collisions() -> Array[String]:
	_build_maps()
	return _collisions.duplicate()

static func _build_maps() -> void:
	if not _card_by_index.is_empty():
		return
	_collisions.clear()
	_fill_map(_card_by_index, CardDB.data()["cards"], "carta")
	_register_legacy_card_indexes()
	_fill_map(_leader_by_index, CardDB.data()["leaders"], "Líder")

static func _register_legacy_card_indexes() -> void:
	for old_id: String in CardDB.LEGACY_CARD_IDS:
		var number := index_of(old_id)
		var canonical := CardDB.canonical_card_id(old_id)
		if not CardDB.data()["cards"].has(canonical):
			continue
		if _card_by_index.has(number) and _card_by_index[number] != canonical:
			_collisions.append("legacy card hash collision: %s" % old_id)
			_card_by_index[number] = ""
		else:
			_card_by_index[number] = canonical


static func _fill_map(map: Dictionary, ids: Dictionary, kind: String) -> void:
	var first_owner: Dictionary = {}
	for raw_id in ids:
		var id := String(raw_id)
		var number := index_of(id)
		if first_owner.has(number):
			_collisions.append("%s %s e %s têm o mesmo número" % [kind, first_owner[number], id])
			map[number] = ""
		else:
			first_owner[number] = id
			map[number] = id

# ---------------------------------------------------------------- writing

static func encode(deck_name: String, leader: String, incarnation_id: String, cards: Dictionary, selection: Variant = null) -> String:
	var domains := DeckDB.resolve_deck_domains(leader, cards, selection, incarnation_id)
	var compact := _encode_compact(deck_name, leader, incarnation_id, cards, domains)
	if not compact.is_empty():
		return PREFIX_V4 + _to_base64url(compact)
	var payload := {
		"name": deck_name,
		"leader": leader,
		"incarnation_id": incarnation_id,
		"cards": DeckDB.sorted_cards(cards),
		"domains": domains,
	}
	return PREFIX_V1 + _to_base64url(JSON.stringify(payload).to_utf8_buffer())

## Empty when the deck cannot be written as CSA4 without risk (unknown or ambiguous id, odd copy count).
static func _encode_compact(deck_name: String, leader: String, incarnation_id: String, cards: Dictionary, domains: Array[String]) -> PackedByteArray:
	_build_maps()
	if not _is_unambiguous(_leader_by_index, leader):
		return PackedByteArray()
	var uses_custom_incarnation := incarnation_id != "" and incarnation_id != String(CardDB.leader(leader).get("incarnation", ""))
	if uses_custom_incarnation and not _is_unambiguous(_card_by_index, incarnation_id):
		return PackedByteArray()
	var bytes := PackedByteArray()
	_append_index(bytes, index_of(leader))
	bytes.append(FLAG_CUSTOM_INCARNATION if uses_custom_incarnation else 0)
	if uses_custom_incarnation:
		_append_index(bytes, index_of(incarnation_id))
	bytes.append(domains.size())
	for domain in domains:
		bytes.append(DOMAIN_CODES.find(domain))
	var ids_by_copies := {1: [], 2: [], 3: [], 4: []}
	for raw_id in cards:
		var card_id := String(raw_id)
		var copies := int(cards[raw_id])
		if copies < 1 or copies > MAX_COPIES_IN_CODE or not _is_unambiguous(_card_by_index, card_id):
			return PackedByteArray()
		ids_by_copies[copies].append(index_of(card_id))
	for copies in range(1, MAX_COPIES_IN_CODE + 1):
		var numbers: Array = ids_by_copies[copies]
		if numbers.size() > 255:
			return PackedByteArray()
		numbers.sort() # the same deck always gives the same code
		bytes.append(numbers.size())
		for number in numbers:
			_append_index(bytes, number)
	bytes.append_array(deck_name.to_utf8_buffer())
	return bytes

static func _is_unambiguous(map: Dictionary, id: String) -> bool:
	return id != "" and map.get(index_of(id), "") == id

static func _append_index(bytes: PackedByteArray, number: int) -> void:
	bytes.append((number >> 16) & 0xFF)
	bytes.append((number >> 8) & 0xFF)
	bytes.append(number & 0xFF)

## Separate payload: a creature supplies the Comandante identity, not the Leader code slot.
static func encode_commander(deck_name: String, commander: String, cards: Dictionary, format := DeckDB.COMMANDER_FORMAT) -> String:
	var payload := {"name": deck_name.strip_edges().left(DeckDB.MAX_CUSTOM_NAME),
		"commander": commander, "cards": DeckDB.sorted_cards(cards)}
	var prefix := PREFIX_COMMANDER
	if format == DeckDB.GRAND_COMMANDER_FORMAT:
		prefix = PREFIX_GRAND_COMMANDER
	elif format == DeckDB.XG_COMMANDER_FORMAT:
		prefix = PREFIX_XG_COMMANDER
	return prefix + _to_base64url(JSON.stringify(payload).to_utf8_buffer())


static func _to_base64url(bytes: PackedByteArray) -> String:
	var encoded := Marshalls.raw_to_base64(bytes)
	return encoded.replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")

# ---------------------------------------------------------------- reading

## {"payload": {name, description, leader, cards[, incarnation_id]}} or {"error": text}. Only the shape is
## checked here (known ids, readable code): whether the deck is legal is up to the caller.
static func decode(code: String) -> Dictionary:
	var cleaned := code.strip_edges()
	var grand := cleaned.begins_with(PREFIX_GRAND_COMMANDER)
	var xg := cleaned.begins_with(PREFIX_XG_COMMANDER)
	var commander := grand or xg or cleaned.begins_with(PREFIX_COMMANDER)
	if commander and cleaned.length() > 16384:
		return {"error": "DeckCode de Comandante longo demais."}
	var has_domains := cleaned.begins_with(PREFIX_V4)
	var is_compact := has_domains or cleaned.begins_with(PREFIX_V2) or cleaned.begins_with(PREFIX_V3)
	if not commander and not is_compact and not cleaned.begins_with(PREFIX_V1):
		return {"error": "Código inválido. Esperava um código iniciado por %s." % PREFIX_V4}
	var prefix_size := PREFIX_COMMANDER.length() if commander else PREFIX_V3.length()
	var bytes := _from_base64url(cleaned.substr(prefix_size))
	if bytes.is_empty():
		return {"error": "Não foi possível decodificar este deckCode."}
	if is_compact:
		return _decode_compact(bytes, MAX_COPIES_IN_CODE_V2 if cleaned.begins_with(PREFIX_V2) else MAX_COPIES_IN_CODE, has_domains)
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not parsed is Dictionary:
		return {"error": "Conteúdo do deckCode inválido."}
	var raw_cards: Variant = parsed.get("cards", {})
	if raw_cards is Dictionary:
		for old_id: String in CardDB.LEGACY_CARD_IDS:
			if raw_cards.has(old_id):
				var id := CardDB.canonical_card_id(old_id)
				if raw_cards.has(id):
					return {"error": "DeckCode com a mesma carta em dois identificadores."}
				raw_cards[id] = raw_cards[old_id]
				raw_cards.erase(old_id)
	if commander:
		parsed["format"] = DeckDB.GRAND_COMMANDER_FORMAT if grand else (DeckDB.XG_COMMANDER_FORMAT if xg else DeckDB.COMMANDER_FORMAT)
	else:
		parsed["format"] = "standard"
	return {"payload": parsed}

static func _from_base64url(text: String) -> PackedByteArray:
	var encoded := text.replace("-", "+").replace("_", "/")
	while encoded.length() % 4 != 0:
		encoded += "="
	return Marshalls.base64_to_raw(encoded)

static func _decode_compact(bytes: PackedByteArray, copy_groups: int, has_domains := false) -> Dictionary:
	_build_maps()
	var truncated := {"error": "O deckCode está incompleto ou corrompido."}
	var position := 0
	if bytes.size() < INDEX_BYTES + 1:
		return truncated
	var leader_number := _read_index(bytes, position)
	position += INDEX_BYTES
	var leader := String(_leader_by_index.get(leader_number, ""))
	if leader == "":
		return {"error": "O deckCode contém um Líder desconhecido."}
	var flags := bytes[position]
	position += 1
	var payload := {"leader": leader}
	if flags & FLAG_CUSTOM_INCARNATION:
		if position + INDEX_BYTES > bytes.size():
			return truncated
		var incarnation := String(_card_by_index.get(_read_index(bytes, position), ""))
		position += INDEX_BYTES
		if incarnation == "":
			return {"error": "O deckCode contém uma carta desconhecida (Encarnação)."}
		payload["incarnation_id"] = incarnation
	if has_domains:
		if position >= bytes.size():
			return truncated
		var count := bytes[position]
		position += 1
		if count > DeckDB.DECK_DOMAIN_COUNT or position + count > bytes.size():
			return truncated
		var domains: Array[String] = []
		for _domain in count:
			var domain_index := bytes[position]
			position += 1
			if domain_index >= DOMAIN_CODES.size():
				return {"error": "Domínio desconhecido no deckCode."}
			domains.append(DOMAIN_CODES[domain_index])
		var invalid := DeckDB.domain_selection_error(leader, domains, true)
		if not invalid.is_empty():
			return {"error": invalid}
		payload["domains"] = domains
	var cards: Dictionary = {}
	for copies in range(1, copy_groups + 1):
		if position >= bytes.size():
			return truncated
		var group_size := bytes[position]
		position += 1
		if position + group_size * INDEX_BYTES > bytes.size():
			return truncated
		for _card in group_size:
			var card_id := String(_card_by_index.get(_read_index(bytes, position), ""))
			position += INDEX_BYTES
			if card_id == "":
				return {"error": "O deckCode contém uma carta desconhecida."}
			if cards.has(card_id):
				return {"error": "DeckCode com a mesma carta em dois identificadores."}
			cards[card_id] = copies
	payload["cards"] = cards
	var text := bytes.slice(position)
	var separator := text.find(0)
	payload["name"] = (text if separator < 0 else text.slice(0, separator)).get_string_from_utf8()
	payload["description"] = "" if separator < 0 else text.slice(separator + 1).get_string_from_utf8()
	return {"payload": payload}

static func _read_index(bytes: PackedByteArray, position: int) -> int:
	return (bytes[position] << 16) | (bytes[position + 1] << 8) | bytes[position + 2]
