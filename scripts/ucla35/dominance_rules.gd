extends RefCounted
## Pure rules for the three-field checkpoint experiment.
const FieldModifiers := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const FRONT_COUNT := FieldModifiers.FRONT_COUNT
const MIDDLE_FIELD := FieldModifiers.MIDDLE_FIELD
const RESERVE := FieldModifiers.RESERVE
const CAPACITY := FieldModifiers.CAPACITY
const CHECKPOINT_ROUNDS := [4, 6, 8, 10, 12]
const STARS_TO_WIN := 3
const SWEEP_EARLIEST_ROUND := 6

static func totals(board: Dictionary, effects: Array = [], multiplied := true) -> Array:
	var result := [[0, 0], [0, 0], [0, 0]]
	for slot: Vector3i in board:
		if slot.y >= FRONT_COUNT or not FieldModifiers._valid_slot(slot):
			continue
		result[slot.y][slot.x] += FieldModifiers.current_power(board, slot, effects)
	if multiplied:
		for zone in FRONT_COUNT:
			for seat in 2:
				result[zone][seat] *= FieldModifiers.total_multiplier(board, zone, seat)
	return result

static func next_checkpoint(turn: int, skipped: Array = []) -> int:
	for checkpoint: int in CHECKPOINT_ROUNDS:
		if turn <= checkpoint * 2 and checkpoint not in skipped:
			return checkpoint
	return 0

static func fields_controlled(front_totals: Array) -> Array[int]:
	var count: Array[int] = [0, 0]
	for field: Array in front_totals:
		if field[0] != field[1]:
			count[0 if field[0] > field[1] else 1] += 1
	return count

static func checkpoint_scorer(board: Dictionary, effects: Array = []) -> int:
	var projected := totals(board, effects)
	FieldModifiers.ignore_lowest(projected, board, effects)
	return _leading_seat(projected)

static func _leading_seat(front_totals: Array) -> int:
	var controlled := fields_controlled(front_totals)
	return -1 if controlled[0] == controlled[1] else (0 if controlled[0] > controlled[1] else 1)

## Called with field scores after checkpoint-only modifiers, not the raw HUD totals.
static func checkpoint_award(stars: Array, round_number: int, scorer: int, front_totals: Array) -> int:
	if scorer < 0:
		return 0
	if round_number >= SWEEP_EARLIEST_ROUND and int(stars[scorer]) == 1 and fields_controlled(front_totals)[scorer] == FRONT_COUNT:
		return 2
	return 1

static func settle(board: Dictionary, stars: Array, turn: int = 0, effects: Array = [], active_seat := -1, skipped: Array = [], star_blocked_seats: Array = [], fixed_stars := true) -> Dictionary:
	var front_totals := totals(board, effects)
	var raw_totals := totals(board, effects, false)
	var counters := stars.duplicate()
	var units := board.duplicate(true)
	var winner := -1
	var scorer := -1
	var awarded := 0
	var round_ends := turn >= 2 and turn % 2 == 0
	var round_number := (turn >> 1) if round_ends else 0
	var checkpoint: bool = fixed_stars and round_number in CHECKPOINT_ROUNDS and round_number not in skipped
	var final_round: bool = fixed_stars and round_number == CHECKPOINT_ROUNDS.back()
	# The tie-break uses the full effective battlefield totals. Control-only
	# rules such as Terra de Ninguem do not exclude a creature from this sum.
	var tiebreak_power: Array = []
	var end_power := [0, 0]
	if final_round:
		for field: Array in front_totals:
			end_power[0] += int(field[0])
			end_power[1] += int(field[1])
	if checkpoint:
		FieldModifiers.ignore_lowest(front_totals, board, effects)
		FieldModifiers.ignore_lowest(raw_totals, board, effects, false)
		var leader := _leading_seat(front_totals)
		if leader >= 0 and leader not in star_blocked_seats:
			scorer = leader
			awarded = checkpoint_award(counters, round_number, scorer, front_totals)
			counters[scorer] += awarded
		if scorer >= 0 and int(counters[scorer]) >= STARS_TO_WIN:
			winner = scorer
	if final_round and winner < 0:
		if counters[0] != counters[1]:
			winner = 0 if counters[0] > counters[1] else 1
		else:
			tiebreak_power = end_power
			winner = 2 if end_power[0] == end_power[1] else (0 if end_power[0] > end_power[1] else 1)
	for slot: Vector3i in units:
		var unit: Dictionary = units[slot]
		if round_ends:
			unit["damage"] = 0
		var live: Dictionary = unit.get("live", {})
		live.erase("damage_guard_used")
		live.erase("ally_enter_trigger_used")
		live.erase("spell_cast_trigger_used")
		if slot.x == active_seat:
			for status: String in ["poison", "bleeding"]:
				var left := int(live.get(status, 0)) - 1
				if left > 0:
					live[status] = left
				else:
					live.erase(status)
			if not live.has("poison"):
				live.erase("poison_move_lock")
		if live.has("turn_power_adjustment"):
			unit["power"] = int(unit.power) - int(live.turn_power_adjustment)
			live.erase("turn_power_adjustment")
		if round_ends:
			live.erase("constant_suppressed")
			live.erase("frozen")
		if round_ends and live.has("temporary_power"):
			unit["power"] = int(unit.power) - int(live.temporary_power)
			live.erase("temporary_power")
	return {"board": units, "stars": counters, "winner": winner, "scorer": scorer, "awarded": awarded, "checkpoint": checkpoint, "totals": front_totals, "raw_totals":raw_totals, "tiebreak_power":tiebreak_power}

## Direct deployment checks control before paying and before the incoming Power exists.
static func direct_deploy_fields(board: Dictionary, seat: int, deploy_rule: String, effects: Array = []) -> Array[int]:
	var zones: Array[int] = []
	if seat not in [0, 1]:
		return zones
	if deploy_rule == "ally_present":
		for slot: Vector3i in board:
			if slot.x == seat and slot.y in range(FRONT_COUNT) and slot.y not in zones:
				zones.append(slot.y)
		return zones
	if deploy_rule not in ["own_control", "enemy_control"]:
		return zones
	var control_side := seat if deploy_rule == "own_control" else 1 - seat
	var score := totals(board, effects)
	for zone in FRONT_COUNT:
		if score[zone][control_side] > score[zone][1 - control_side]:
			zones.append(zone)
	return zones


static func move_targets(board: Dictionary, source: Vector3i, effects: Array = []) -> Array[Vector3i]:
	var options: Array[Vector3i] = []
	if not FieldModifiers._valid_slot(source) or not board.has(source):
		return options
	var unit: Dictionary = board[source]
	var live: Dictionary = unit.get("live", {})
	if unit.get("definition", {}).get("type", "") == "artifact" or bool(unit.get("definition", {}).get("ucla35_immovable", false)):
		return options
	if bool(live.get("poison_move_lock", false)) and int(live.get("poison", 0)) > 0:
		return options
	if bool(live.get("summoning_sick", false)) or bool(live.get("exhausted", false)):
		return options
	var zones := range(FRONT_COUNT) if source.y == RESERVE else [RESERVE]
	var definition: Dictionary = unit.get("definition", {})
	var keywords: Array = live.get("keywords", definition.get("keywords", []))
	if source.y < FRONT_COUNT and ("mobilidade" in keywords or FieldModifiers.crossing_allowed(source, effects)):
		for other_zone in FRONT_COUNT:
			if other_zone != source.y:
				zones.append(other_zone)
	for zone: int in zones:
		for column in FieldModifiers.zone_capacity(zone):
			var destination := Vector3i(source.x, zone, column)
			if not board.has(destination) and FieldModifiers.relocation_allowed(source, destination, effects):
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

static func can_move_by_effect(board: Dictionary, source: Vector3i, target: Vector3i, effects: Array = [], allow_artifact := false) -> bool:
	return board.has(source) and (allow_artifact or board[source].get("definition", {}).get("type", "") != "artifact") and not board.has(target) and target.x == source.x and target.y != source.y and FieldModifiers._valid_slot(target) and FieldModifiers.relocation_allowed(source, target, effects)

## Card effects relocate a unit without readying it or spending its movement.
static func move_by_effect(board: Dictionary, source: Vector3i, target: Vector3i, effects: Array = [], allow_artifact := false) -> bool:
	if not can_move_by_effect(board, source, target, effects, allow_artifact):
		return false
	board[target] = board[source]
	board.erase(source)
	return true


## Inabalável prevents damage outside duels, including ordinary spell and ability damage.
static func _inabalavel(unit: Dictionary) -> bool:
	var definition: Dictionary = unit.get("definition", {})
	return unit.get("live", {}).get("keywords", definition.get("keywords", [])).has("inabalavel")


static func damage_recipient(board: Dictionary, target: Vector3i, duel := false) -> Vector3i:
	if duel or target.y >= FRONT_COUNT or not board.has(target) or _inabalavel(board[target]) or FieldModifiers.is_indestructible_creature(board[target]):
		return target
	for col in FieldModifiers.zone_capacity(target.y):
		var guard := Vector3i(target.x, target.y, col)
		if guard == target or not board.has(guard):
			continue
		var unit: Dictionary = board[guard]
		if bool(FieldModifiers.constant_value(unit, "ucla35_damage_guard")) and int(unit.get("live", {}).get("damage_guard_used", 0)) < FieldModifiers.constant_multiplier(board, target.x):
			return guard
	return target


## A shield cancels one hostile non-area application, including a duel strike.
static func consume_effect_shield(unit: Dictionary, hostile: bool) -> bool:
	var live: Dictionary = unit.get("live", {})
	if not hostile or not bool(live.get("shield", false)):
		return false
	live["shield"] = false
	return true


static func deal_effect_damage(board: Dictionary, target: Vector3i, amount: int, protect_lethal := false, bonus := 0, hostile := true, permit_destroy := true, duel := false, area := false) -> Dictionary:
	if amount <= 0 or not board.has(target):
		return {"target": target, "damage": 0}
	var recipient := damage_recipient(board, target, duel)
	var unit: Dictionary = board[recipient]
	if recipient != target:
		unit.live["damage_guard_used"] = int(unit.live.get("damage_guard_used", 0)) + 1
	if FieldModifiers.is_indestructible_creature(unit) or (not duel and _inabalavel(unit)):
		return {"target": recipient, "damage": 0}
	if not area and consume_effect_shield(unit, hostile):
		return {"target": recipient, "damage": 0, "shielded": true}
	var marked := amount
	unit["damage"] = int(unit.get("damage", 0)) + marked
	var raw_max := int(unit.power) + bonus - FieldModifiers.status_penalty(unit)
	var maximum := maxi(0, raw_max)
	if permit_destroy and marked > 0 and int(unit.damage) >= maximum:
		if protect_lethal:
			if raw_max < 1:
				var increase := 1 - raw_max
				unit.power += increase
				unit.live["turn_power_adjustment"] = int(unit.live.get("turn_power_adjustment", 0)) + increase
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
