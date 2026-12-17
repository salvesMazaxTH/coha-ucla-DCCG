extends RefCounted
## Stateless battlefield rules. The caller owns the board and turn-local usage.
const FRONT_COUNT := 3
const MIDDLE_FIELD := 2
const RESERVE := 3
const CAPACITY := 5
const CENTER := 2

static func zone_capacity(zone: int) -> int:
	if zone < 0 or zone > RESERVE:
		return 0
	return 2 if zone == MIDDLE_FIELD else CAPACITY

static func _effect(zone: int, effects: Array) -> String:
	return String(effects[zone]) if zone >= 0 and zone < mini(MIDDLE_FIELD, effects.size()) else ""

static func _valid_slot(slot: Vector3i) -> bool:
	return slot.x in [0, 1] and slot.y >= 0 and slot.y <= RESERVE and slot.z >= 0 and slot.z < zone_capacity(slot.y)

static func _edge(slot: Vector3i) -> bool:
	return slot.z == 0 or slot.z == zone_capacity(slot.y) - 1

static func count_on_side(board: Dictionary, seat: int, zone: int) -> int:
	var count := 0
	for column in zone_capacity(zone):
		count += int(board.has(Vector3i(seat, zone, column)))
	return count

static func is_protected(slot: Vector3i, effects: Array) -> bool:
	return _effect(slot.y, effects) == "sanctuary"

static func move_trigger_blocked(origin: Vector3i, destination: Vector3i, effects: Array) -> bool:
	return _effect(destination.y, effects) == "silence_move" or (destination.y == RESERVE and _effect(origin.y, effects) == "silence_move")

static func _inherent_bonus(unit: Dictionary, slot: Vector3i) -> int:
	return int(unit.get("definition", {}).get("ucla35_edge_power_bonus", 0)) if slot.y < FRONT_COUNT and _edge(slot) else 0

static func _power_before_local_effect(unit: Dictionary, slot: Vector3i) -> int:
	return maxi(0, int(unit.get("power", 0)) + _inherent_bonus(unit, slot) - int(unit.get("damage", 0)) - status_penalty(unit))

static func power_bonus(board: Dictionary, slot: Vector3i, effects: Array) -> int:
	if not _valid_slot(slot) or not board.has(slot):
		return 0
	var unit: Dictionary = board[slot]
	var inherent := _inherent_bonus(unit, slot)
	match _effect(slot.y, effects):
		"center_neighbors":
			if slot.z == CENTER:
				return inherent + int(board.has(slot + Vector3i(0, 0, -1))) + int(board.has(slot + Vector3i(0, 0, 1)))
		"ready_edges":
			var live: Dictionary = board[slot].get("live", {})
			if _edge(slot) and not bool(live.get("summoning_sick", false)) and not bool(live.get("exhausted", false)):
				return inherent + 1
		"exactly_two":
			if count_on_side(board, slot.x, slot.y) == 2:
				return inherent + 1
		"small_company":
			if count_on_side(board, slot.x, slot.y) <= 2:
				return inherent + 3
		"packed_ranks":
			if count_on_side(board, slot.x, slot.y) == zone_capacity(slot.y):
				return inherent + 1
		"double_strongest":
			var current := _power_before_local_effect(unit, slot)
			if current <= 0:
				return inherent
			for column in zone_capacity(slot.y):
				var other := Vector3i(slot.x, slot.y, column)
				if other == slot or not board.has(other):
					continue
				var competing := _power_before_local_effect(board[other], other)
				if competing > current or (competing == current and column < slot.z):
					return inherent
			return inherent + current
	return inherent

static func status_penalty(unit: Dictionary) -> int:
	var live: Dictionary = unit.get("live", {})
	return maxi(0, int(live.get("poison", 0))) + maxi(0, int(live.get("bleeding", 0)))

static func ignore_lowest(totals: Array, board: Dictionary, effects: Array) -> void:
	for zone in FRONT_COUNT:
		if _effect(zone, effects) != "ignore_lowest":
			continue
		for seat in 2:
			var weakest := -1
			for column in zone_capacity(zone):
				var slot := Vector3i(seat, zone, column)
				if not board.has(slot):
					continue
				var unit: Dictionary = board[slot]
				var current := maxi(0, int(unit.get("power", 0)) - int(unit.get("damage", 0)) + power_bonus(board, slot, effects) - status_penalty(unit))
				if weakest == -1 or current < weakest:
					weakest = current
			if weakest >= 0:
				totals[zone][seat] -= weakest

static func crossing_allowed(source: Vector3i, effects: Array) -> bool:
	return _valid_slot(source) and _effect(source.y, effects) == "one_way_bridge"

static func move_cost(target: Vector3i, effects: Array) -> int:
	return 1 if _valid_slot(target) and _edge(target) and _effect(target.y, effects) == "edge_toll" else 0

static func free_retreat(source: Vector3i, target: Vector3i, effects: Array, spent: Array) -> bool:
	return _valid_slot(source) and _valid_slot(target) and target.y == RESERVE and target.x == source.x and _effect(source.y, effects) == "free_retreat" and source.x < spent.size() and not bool(spent[source.x])

static func spell_discount(seat: int, target: Variant, effects: Array) -> int:
	return 1 if seat in [0, 1] and target is Vector3i and _valid_slot(target) and target.x != seat and _effect(target.y, effects) == "spell_discount" else 0
