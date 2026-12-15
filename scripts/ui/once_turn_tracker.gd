extends RefCounted
## Presentation-only readings from the same turn stamps the engine uses.

static func read(card: Card, turn: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if card.is_silenced():
		return result
	var data := card.data()
	var shared := int(data.get("conditional_uses_per_turn", 0))
	var groups := {}
	var effects: Array = data.get("effects", [])
	for index in effects.size():
		var effect: Dictionary = effects[index]
		var listens := effect.has("listen")
		if listens:
			var zones: Variant = effect.get("zones", ["board"])
			if not (zones is String and zones == "any") and not (zones is Array and zones.has(card.zone)):
				continue
		var id := CardDB.display_trigger_id(effect)
		if listens and shared == 1:
			groups["shared"] = {"label": "Condicional", "spent": card.conditional_uses_turn == turn and card.conditional_uses >= 1, "activated": false}
			continue
		var once := bool(effect.get("once_per_turn", false))
		var capped := not listens and int(effect.get("max_per_turn", 0)) == 1
		if not once and not capped:
			continue
		var spent := once and int(_read_index(card.used_turn, index, -1)) == turn
		if capped:
			var use: Array = _read_index(card.capped_uses, index, [-1, 0])
			spent = spent or (int(use[0]) == turn and int(use[1]) >= 1)
		var label := String(CardDB.data().get("triggers", {}).get(id, {}).get("name", "Condicional"))
		var event := String(effect.get("listen", effect.get("trigger", "")))
		# Several actions may share a trigger. Merge equal event/scope/state chips, but do not
		# hide a distinct remaining use when effects on that event have different conditions.
		var key := "%s|%s|%s|%s|%s" % [id, event, effect.get("scope", ""), effect.get("own_turn_only", false), spent]
		groups[key] = {"label": label, "spent": spent, "activated": false}
	for entry: Dictionary in groups.values():
		result.append(entry)
	if bool(data.get("activated", {}).get("once_per_turn", false)):
		result.append({"label": "Ao Ativar", "spent": card.activated_turn == turn, "activated": true})
	return result


static func _read_index(values: Dictionary, index: int, fallback: Variant) -> Variant:
	return values.get(index, values.get(str(index), fallback))


static func battlefield_readings(readings: Array[Dictionary]) -> Array[Dictionary]:
	return readings.filter(func(entry: Dictionary) -> bool: return not bool(entry.get("activated", false)))


static func tooltip(readings: Array[Dictionary]) -> String:
	var descriptions := PackedStringArray()
	for entry: Dictionary in readings:
		var status := "Já acionado neste turno" if entry.spent else "Ainda não acionado neste turno"
		if entry.activated:
			status = "Uso já gasto neste turno" if entry.spent else "Uso ainda não gasto neste turno"
		descriptions.append("%s (1x por turno): %s" % [entry.label, status])
	return "\n".join(descriptions)
