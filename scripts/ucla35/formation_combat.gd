extends RefCounted
## Deterministic, side-effect-free combat for the alternate Formation format.
const Dominance := preload("res://scripts/ucla35/dominance_rules.gd")
const Mods := preload("res://scripts/ucla35/battlefield_modifiers.gd")

## Run the exact resolver for previews as well, so prevention, marked damage and
## exhausted-dependent Power never disagree between the overlay and resolution.
static func preview(board: Dictionary, attackers: Array[Vector3i], defenders: Array[Vector3i], effects: Array = [], wards: Array = [false, false], prior_damage_reduction: Array = [false, false]) -> Dictionary:
	return resolve(board, attackers, defenders, effects, wards, prior_damage_reduction)

static func resolve(board: Dictionary, attackers: Array[Vector3i], defenders: Array[Vector3i], effects: Array = [], wards: Array = [false, false], prior_damage_reduction: Array = [false, false]) -> Dictionary:
	var next := board.duplicate(true)
	var result := {
		"board": next,
		"hits": [],
		"outgoing": [0, 0],
		"allocations": [[], []],
		"wards_spent": [false, false],
		"damage_reduction_spent": [false, false],
	}
	if attackers.is_empty() or defenders.is_empty():
		return result
	var attacking_side := attackers[0].x
	var field := attackers[0].y
	if attacking_side not in [0, 1] or field not in range(Mods.FRONT_COUNT):
		return result
	var attack_line := _line(board, attackers, attacking_side, field, true)
	var defense_line := _line(board, defenders, 1 - attacking_side, field)
	if attack_line.is_empty() or defense_line.is_empty():
		return result
	for slot in attack_line:
		next[slot].live["exhausted"] = true
	var attack_power := _sum_power(next, attack_line, effects)
	var defense_power := _sum_power(next, defense_line, effects)
	var to_defenders := _allocate(next, defense_line, attack_power, effects)
	var to_attackers := _allocate(next, attack_line, defense_power, effects)
	result.outgoing = [attack_power, defense_power]
	result.allocations = [to_defenders, to_attackers]
	# Lock bonuses and protection against the untouched, committed formation
	# before any damage, so a casualty cannot invalidate the other side's strike.
	var plan: Array = to_defenders + to_attackers
	for entry: Dictionary in plan:
		var slot: Vector3i = entry.target
		entry.bonus = Mods.power_bonus(next, slot, effects)
		entry.protected = Mods.is_protected(slot, effects, next, true)
	for entry: Dictionary in plan:
		var slot: Vector3i = entry.target
		var amount: int = entry.assigned
		if Mods._effect(slot.y, effects) == "first_damage_reduce" and not bool(prior_damage_reduction[slot.x]) and not bool(result.damage_reduction_spent[slot.x]) and not Mods.is_indestructible_creature(next[slot]):
			result.damage_reduction_spent[slot.x] = true
			amount -= 1
		var hit := Dominance.deal_effect_damage(next, slot, amount, bool(wards[slot.x]) and not bool(result.wards_spent[slot.x]), int(entry.bonus), true, not bool(entry.protected), true)
		if bool(hit.get("saved", false)):
			result.wards_spent[slot.x] = true
		hit["assigned"] = entry.assigned
		hit["destroyed"] = not next.has(slot)
		result.hits.append(hit)
	return result

static func _line(board: Dictionary, slots: Array[Vector3i], seat: int, field: int, require_ready := false) -> Array[Vector3i]:
	var ordered: Array[Vector3i] = []
	for slot in slots:
		if slot.x == seat and slot.y == field and Mods._valid_slot(slot) and board.has(slot) and slot not in ordered:
			var live: Dictionary = board[slot].get("live", {})
			if not require_ready or not (bool(live.get("exhausted", false)) or bool(live.get("summoning_sick", false))):
				ordered.append(slot)
	ordered.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.z < b.z)
	return ordered

static func _sum_power(board: Dictionary, slots: Array[Vector3i], effects: Array) -> int:
	var total := 0
	for slot in slots:
		total += Mods.current_power(board, slot, effects)
	return total

static func _allocate(board: Dictionary, targets: Array[Vector3i], budget: int, effects: Array) -> Array[Dictionary]:
	var assigned: Array[Dictionary] = []
	for slot in targets:
		if budget <= 0:
			break
		var unit: Dictionary = board[slot]
		# Congelamento and the final-toll Power cap affect outgoing Power,
		# not how much damage is needed to destroy the creature.
		var remaining := int(unit.power) + Mods.power_bonus(board, slot, effects) - Mods.status_penalty(unit) - int(unit.get("damage", 0))
		var amount := mini(budget, maxi(1, remaining))
		assigned.append({"target": slot, "assigned": amount})
		budget -= amount
	return assigned
