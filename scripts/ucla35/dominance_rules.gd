extends RefCounted
## Pure rules for the two-front dominance experiment.
const DamageRules := preload("res://scripts/ucla35/positional_combat.gd")
const FieldModifiers := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const FRONT_COUNT := 2
const RESERVE := 2
const CAPACITY := 5
const STARS_TO_WIN := 3

static func totals(board: Dictionary, effects: Array = []) -> Array:
	var result := [[0, 0], [0, 0]]
	for slot: Vector3i in board:
		if slot.y < 0 or slot.y >= FRONT_COUNT or slot.x not in [0, 1]:
			continue
		var unit: Dictionary = board[slot]
		result[slot.y][slot.x] += maxi(0, int(unit.get("power", 0)) + FieldModifiers.power_bonus(board, slot, effects) - int(unit.get("damage", 0)))
	return result

static func settle(board: Dictionary, stars: Array, pending: int = -1, effects: Array = []) -> Dictionary:
	var front_totals := totals(board, effects)
	FieldModifiers.ignore_lowest(front_totals, board, effects)
	var counters := stars.duplicate()
	var units := board.duplicate(true)
	var winner := -1
	var scorer := -1
	var next_pending := -1
	for side in 2:
		if int(counters[side]) >= STARS_TO_WIN:
			winner = side
			break
	if winner == -1:
		var fronts_won := [0, 0]
		for totals: Array in front_totals:
			if totals[0] > totals[1]:
				fronts_won[0] += 1
			elif totals[1] > totals[0]:
				fronts_won[1] += 1
		# An existing claim needs just one front. A new claim needs both.
		if pending in [0, 1] and fronts_won[pending] >= 1:
			scorer = pending
			counters[scorer] += 1
			if int(counters[scorer]) >= STARS_TO_WIN:
				winner = scorer
		else:
			for side in 2:
				if fronts_won[side] == FRONT_COUNT:
					next_pending = side
					break
	for unit: Dictionary in units.values():
		unit["damage"] = 0
		var live: Dictionary = unit.get("live", {})
		live.erase("damage_guard_used")
		live.erase("ally_enter_trigger_used")
		live.erase("spell_cast_trigger_used")
		if live.has("temporary_power"):
			unit["power"] = maxi(1, int(unit.power) - int(live.temporary_power))
			live.erase("temporary_power")
	return {"board": units, "stars": counters, "winner": winner, "scorer": scorer, "pending": next_pending, "totals": front_totals}

## Direct deployment checks control before paying and before the incoming Power exists.
static func direct_deploy_fields(board: Dictionary, seat: int, deploy_rule: String, effects: Array = []) -> Array[int]:
	var zones: Array[int] = []
	if seat not in [0, 1] or deploy_rule not in ["own_control", "enemy_control"]:
		return zones
	var control_side := seat if deploy_rule == "own_control" else 1 - seat
	var score := totals(board, effects)
	for zone in FRONT_COUNT:
		if score[zone][control_side] > score[zone][1 - control_side]:
			zones.append(zone)
	return zones


static func move_targets(board: Dictionary, source: Vector3i, effects: Array = []) -> Array[Vector3i]:
	var options: Array[Vector3i] = []
	if source.x not in [0, 1] or source.y < 0 or source.y > RESERVE or source.z < 0 or source.z >= CAPACITY or not board.has(source):
		return options
	var unit: Dictionary = board[source]
	var live: Dictionary = unit.get("live", {})
	if bool(live.get("summoning_sick", false)) or bool(live.get("exhausted", false)):
		return options
	var zones := [0, 1] if source.y == RESERVE else [RESERVE]
	var definition: Dictionary = unit.get("definition", {})
	var keywords: Array = live.get("keywords", definition.get("keywords", []))
	if source.y < FRONT_COUNT and ("mobilidade" in keywords or FieldModifiers.crossing_allowed(source, effects)):
		zones.append(1 - source.y)
	for zone: int in zones:
		for column in CAPACITY:
			var destination := Vector3i(source.x, zone, column)
			if not board.has(destination):
				options.append(destination)
	return options

static func move_unit(board: Dictionary, source: Vector3i, target: Vector3i, effects: Array = []) -> bool:
	if not move_targets(board, source, effects).has(target):
		return false
	var unit: Dictionary = board[source]
	var live: Dictionary = unit.get("live", {})
	live["exhausted"] = true
	unit["live"] = live
	board.erase(source)
	board[target] = unit
	return true

## Card effects relocate a unit without readying it or spending its movement.
static func move_by_effect(board: Dictionary, source: Vector3i, target: Vector3i) -> bool:
	if not board.has(source) or board.has(target) or target.x != source.x or target.y == source.y:
		return false
	if target.y < 0 or target.y > RESERVE or target.z < 0 or target.z >= CAPACITY:
		return false
	board[target] = board[source]
	board.erase(source)
	return true


## Damage here always comes from effects: UCLA 3.5 has no combat damage.
static func _inabalavel(unit: Dictionary) -> bool:
	var definition: Dictionary = unit.get("definition", {})
	return unit.get("live", {}).get("keywords", definition.get("keywords", [])).has("inabalavel")


static func damage_recipient(board: Dictionary, target: Vector3i) -> Vector3i:
	if target.y >= FRONT_COUNT or not board.has(target) or _inabalavel(board[target]):
		return target
	for col in CAPACITY:
		var guard := Vector3i(target.x, target.y, col)
		if guard == target or not board.has(guard):
			continue
		var unit: Dictionary = board[guard]
		if bool(unit.get("definition", {}).get("ucla35_damage_guard", false)) and not bool(unit.get("live", {}).get("damage_guard_used", false)):
			return guard
	return target


static func deal_effect_damage(board: Dictionary, target: Vector3i, amount: int, protect_lethal := false, bonus := 0) -> Dictionary:
	if amount <= 0 or not board.has(target):
		return {"target": target, "damage": 0}
	var recipient := damage_recipient(board, target)
	var unit: Dictionary = board[recipient]
	if recipient != target:
		unit.live["damage_guard_used"] = true
	if _inabalavel(unit):
		return {"target": recipient, "damage": 0}
	var marked := DamageRules.deal_unit_damage(unit, amount)
	var maximum := maxi(1, int(unit.power) + bonus)
	if marked > 0 and int(unit.damage) >= maximum:
		if protect_lethal:
			var capped := maxi(0, maximum - 1)
			marked = maxi(0, marked - (int(unit.damage) - capped))
			unit.damage = capped
			return {"target": recipient, "damage": marked, "saved": true}
		board.erase(recipient)
	return {"target": recipient, "damage": marked}

## Enemy targeted effects and spells pay Repulsao once per aimed creature; global effects do not aim.
static func repulsion_tax(board: Dictionary, seat: int, target: Variant) -> int:
	if not target is Vector3i or target.x == seat or not board.has(target):
		return 0
	var unit: Dictionary = board[target]
	var live: Dictionary = unit.get("live", {})
	var definition: Dictionary = unit.get("definition", {})
	var keywords: Array = live.get("keywords", definition.get("keywords", []))
	var level := 0
	for raw: String in keywords:
		if raw == "repulsao":
			level = maxi(level, int(definition.get("repulsao_level", 1)))
		elif raw.begins_with("repulsao:"):
			level = maxi(level, int(raw.get_slice(":", 1)))
	return maxi(0, int(live.get("repulsao_total", level)))
