extends RefCounted
## Stateless battlefield rules. The caller owns the board and turn-local usage.
const FRONT_COUNT := 2
const RESERVE := 2
const CAPACITY := 5
const CENTER := 2

static func _effect(zone: int, effects: Array) -> String:
	return String(effects[zone]) if zone >= 0 and zone < mini(FRONT_COUNT, effects.size()) else ""

static func _valid_slot(slot: Vector3i) -> bool:
	return slot.x in [0, 1] and slot.y >= 0 and slot.y <= RESERVE and slot.z >= 0 and slot.z < CAPACITY

static func _edge(slot: Vector3i) -> bool:
	return slot.z == 0 or slot.z == CAPACITY - 1

static func power_bonus(board: Dictionary, slot: Vector3i, effects: Array) -> int:
	if not _valid_slot(slot) or not board.has(slot):
		return 0
	match _effect(slot.y, effects):
		"center_neighbors":
			if slot.z == CENTER:
				return int(board.has(slot + Vector3i(0, 0, -1))) + int(board.has(slot + Vector3i(0, 0, 1)))
		"ready_edges":
			var live: Dictionary = board[slot].get("live", {})
			if _edge(slot) and not bool(live.get("summoning_sick", false)) and not bool(live.get("exhausted", false)):
				return 1
		"exactly_two":
			var allies := 0
			for column in CAPACITY:
				allies += int(board.has(Vector3i(slot.x, slot.y, column)))
			if allies == 2:
				return 1
	return 0

static func ignore_lowest(totals: Array, board: Dictionary, effects: Array) -> void:
	for zone in FRONT_COUNT:
		if _effect(zone, effects) != "ignore_lowest":
			continue
		for seat in 2:
			var weakest := -1
			for column in CAPACITY:
				var slot := Vector3i(seat, zone, column)
				if not board.has(slot):
					continue
				var unit: Dictionary = board[slot]
				var current := maxi(0, int(unit.get("power", 0)) - int(unit.get("damage", 0)) + power_bonus(board, slot, effects))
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
