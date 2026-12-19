extends RefCounted
## Wire coordinates are always relative to the recipient: bottom is their seat.
const Mods := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const FORMAT := "ucla35"
const FORMATION := "formation"
const VOID := Vector3i(-1, -1, -1)

static func point(value: Variant, seat: int) -> Variant:
	if value is Vector3i and value.x in [0, 1]:
		return Vector3i(value.x ^ seat, value.y, value.z)
	return value

static func encode_target(value: Variant) -> Variant:
	return [value.x, value.y, value.z] if value is Vector3i else value

static func decode_target(value: Variant, seat: int) -> Variant:
	if value is int:
		return value
	if value is Array and value.size() == 3 and value.all(func(n): return n is int):
		if value[0] in [0, 1] and value[2] >= 0 and value[2] < Mods.zone_capacity(value[1]):
			return point(Vector3i(value[0], value[1], value[2]), seat)
	return VOID

static func relative_item(item: Dictionary, seat: int) -> Dictionary:
	var relative := item.duplicate(true)
	relative.erase("visual_origin")
	for key in ["source", "target", "paid_sacrifice", "origin"]:
		if relative.has(key):
			relative[key] = point(relative[key], seat)
	# Pira-Mundo encodes reserve choices 3/4 rather than a slot. Mirror them
	# just like Vector3i targets so each client sees the correct Retaguarda.
	if seat == 1 and relative.get("id") == "pira_mundo" and relative.get("target") in [3, 4]:
		relative.target = 7 - int(relative.target)
	if relative.get("seat", -1) in [0, 1]:
		relative.seat = int(relative.seat) ^ seat
	if relative.has("chosen"):
		relative.chosen = relative.chosen.map(func(slot): return point(slot, seat))
	return relative

static func encode(state: Dictionary) -> String:
	return Marshalls.variant_to_base64(state, false)

static func decode(packet: String) -> Dictionary:
	if packet.is_empty() or packet.length() > 262144:
		return {}
	var state: Variant = Marshalls.base64_to_variant(packet, false)
	return state if state is Dictionary else {}
