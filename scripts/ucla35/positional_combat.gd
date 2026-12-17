extends RefCounted
## Pure positional resolution. Each emitted event is a post-impact snapshot.
## Vector3i coordinates are (side, location, column), all zero-based.

static func resolve(board: Dictionary, life: Array, initiative := 0) -> Dictionary:
	var units := board.duplicate(true)
	var hp := life.duplicate()
	var events: Array[Dictionary] = []
	var winner := _winner(hp)
	for location in range(3):
		if winner != -1:
			break
		var plan := _plan_clashes(units, location, initiative)
		var clashes: Array = plan["clashes"]
		var direct_at: Dictionary = plan["direct_at"]
		for column in range(4):
			for clash: Dictionary in clashes:
				if clash["column"] != column:
					continue
				var first_beat := events.size()
				_clash(units, hp, location, column, clash["a"], clash["b"], events)
				if bool(clash.get("forced", false)):
					for i in range(first_beat, events.size()):
						# Replay context only: Rapidez can make the provoked creature strike first.
						events[i]["provocation"] = {"source": clash["a"], "target": clash["b"]}
				if _winner(hp) != -1:
					break
			if _winner(hp) == -1:
				var direct: Array[Dictionary] = []
				for slot: Vector3i in direct_at:
					if direct_at[slot] != column or not units.has(slot) or _sick(units[slot]):
						continue
					var opposite := Vector3i(1 - slot.x, location, slot.z)
					if not units.has(opposite):
						direct.append_array(_strikes(units, slot, opposite.x))
				_apply(units, hp, location, column, direct, direct.size() > 1, events)
			winner = _winner(hp)
			if winner != -1:
				break
	# End-of-combat reset is a rules cleanup, not a heal or strike event.
	for slot in units:
		units[slot]["damage"] = 0
	return {"board": units, "life": hp, "winner": winner, "events": events}


## UCLA 3 pairing: only the selected target loses its ordinary clash. A provoker
## can therefore fight more than once without ever changing its actual slot.
static func _plan_clashes(units: Dictionary, location: int, initiative: int) -> Dictionary:
	var clashes: Array[Dictionary] = []
	var direct_at := {}
	for column in range(4):
		var a := Vector3i(0, location, column)
		var b := Vector3i(1, location, column)
		if units.has(a) and units.has(b):
			if not _sick(units[a]) and not _sick(units[b]):
				clashes.append({"a": a, "b": b, "column": column, "forced": false})
		elif units.has(a) or units.has(b):
			direct_at[a if units.has(a) else b] = column
	var reserved := {}
	for side: int in [initiative, 1 - initiative]:
		for column in range(4):
			var provoker := Vector3i(side, location, column)
			if not units.has(provoker) or _sick(units[provoker]):
				continue
			var keywords: Array = _keywords(units[provoker])
			if not keywords.has("provocacao") and not keywords.has("provocation"):
				continue
			var target := Vector3i(-1, -1, -1)
			for enemy_column in range(4):
				var candidate := Vector3i(1 - side, location, enemy_column)
				if not units.has(candidate) or _sick(units[candidate]) or reserved.has(candidate):
					continue
				if _airborne(units[candidate]) != _airborne(units[provoker]):
					continue
				target = candidate
				break
			if target.x < 0:
				continue
			reserved[target] = true
			if clashes.any(func(pair): return (pair.a == provoker and pair.b == target) or (pair.b == provoker and pair.a == target)):
				continue
			for index in range(clashes.size() - 1, -1, -1):
				var pair := clashes[index]
				if not pair.forced and (pair.a == target or pair.b == target):
					var unpaired: Vector3i = pair.b if pair.a == target else pair.a
					direct_at[unpaired] = maxi(int(direct_at.get(unpaired, unpaired.z)), column)
					clashes.remove_at(index)
			clashes.append({"a": provoker, "b": target, "column": column, "forced": true})
			# Original positions, not the forced target, govern who can hit face.
			direct_at[provoker] = maxi(int(direct_at.get(provoker, column)), column)
			direct_at[target] = maxi(int(direct_at.get(target, target.z)), column)
	return {"clashes": clashes, "direct_at": direct_at}


static func _clash(units: Dictionary, hp: Array, location: int, column: int, a: Vector3i, b: Vector3i, events: Array[Dictionary]) -> void:
	if not units.has(a) or not units.has(b):
		return
	var speed_a := _rapidez(units[a])
	var speed_b := _rapidez(units[b])
	if speed_a == speed_b:
		var strikes := _strikes(units, a, b)
		strikes.append_array(_strikes(units, b, a))
		_apply(units, hp, location, column, strikes, true, events)
	else:
		var first := a if speed_a > speed_b else b
		var second := b if speed_a > speed_b else a
		_apply(units, hp, location, column, _strikes(units, first, second), false, events)
		if _winner(hp) == -1 and units.has(second):
			_apply(units, hp, location, column, _strikes(units, second, first), false, events)


static func _keywords(unit: Dictionary) -> Array:
	return unit.get("live", {}).get("keywords", unit.get("definition", {}).get("keywords", []))


static func _airborne(unit: Dictionary) -> bool:
	return bool(unit.get("live", {}).get("flying", false))


static func _sick(unit: Dictionary) -> bool:
	return bool(unit.get("live", {}).get("summoning_sick", false)) and not _keywords(unit).has("rompante")


static func _winner(life: Array) -> int:
	if int(life[0]) <= 0:
		return 2 if int(life[1]) <= 0 else 1
	return 0 if int(life[1]) <= 0 else -1


static func _power(unit: Dictionary) -> int:
	return maxi(0, int(unit["power"]) - int(unit.get("damage", 0)))


static func _rapidez(unit: Dictionary) -> int:
	var live: Dictionary = unit.get("live", {})
	var definition: Dictionary = unit.get("definition", {})
	if live.has("rapidez"):
		return int(live["rapidez"])
	var speed := int(definition.get("rapidez", 0))
	for item in live.get("keywords", definition.get("keywords", [])):
		var id := String(item)
		if id.begins_with("rapidez:"):
			speed = maxi(speed, int(id.get_slice(":", 1)))
	return speed


static func _strikes(units: Dictionary, source: Vector3i, target: Variant) -> Array[Dictionary]:
	var strikes: Array[Dictionary] = []
	var unit: Dictionary = units[source]
	var damage := _power(unit)
	if damage <= 0:
		return strikes
	var excess := 0
	if target is Vector3i:
		var live: Dictionary = unit.get("live", {})
		var definition: Dictionary = unit.get("definition", {})
		if live.get("keywords", definition.get("keywords", [])).has("sobrepujanca"):
			excess = maxi(0, damage - _power(units[target]) - armor_of(units[target]))
	if damage > excess:
		strikes.append({"source": source, "target": target, "damage": damage - excess})
	if excess > 0:
		strikes.append({"source": source, "target": 1 - source.x, "damage": excess})
	return strikes


static func _apply(units: Dictionary, hp: Array, location: int, column: int, strikes: Array[Dictionary], simultaneous: bool, events: Array[Dictionary]) -> void:
	if strikes.is_empty():
		return
	for strike in strikes:
		var target = strike["target"]
		if target is Vector3i:
			var unit: Dictionary = units[target]
			strike["damage"] = deal_unit_damage(unit, int(strike["damage"]))
		else:
			hp[target] = maxi(0, int(hp[target]) - int(strike["damage"]))
	for strike in strikes:
		var target = strike["target"]
		if target is Vector3i and units.has(target) and _power(units[target]) <= 0:
			units.erase(target)
	events.append({"location": location, "column": column, "strikes": strikes, "simultaneous": simultaneous, "board": units.duplicate(true), "life": hp.duplicate()})


static func armor_of(unit: Dictionary) -> int:
	return int(unit.get("live", {}).get("armor_total", 0))


## Armadura absorbs damage before Poder is marked. Spent points do not reset after combat.
static func deal_unit_damage(unit: Dictionary, incoming: int, shield_applies := true) -> int:
	if shield_applies and incoming > 0 and bool(unit.get("live", {}).get("shield", false)):
		unit.live["shield"] = false
		return 0
	var absorbed := mini(armor_of(unit), incoming)
	if absorbed > 0:
		unit.live["armor_total"] = armor_of(unit) - absorbed
	var marked := incoming - absorbed
	unit["damage"] = int(unit.get("damage", 0)) + marked
	return marked
