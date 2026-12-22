extends Effect
## Sedimento is a board-only marker, independent of the Armadura it supplies.

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var unit := game.find_unit(target_uid)
	if unit == null or unit.is_silenced():
		return
	var previous := int(unit.trigger_counts.get("sedimento", 0))
	if action == "sediment_gain":
		var next := mini(int(raw.get("max", 3)), previous + 1)
		if next == previous:
			return
		unit.trigger_counts["sedimento"] = next
	else:
		if previous <= 0 or unit.damage <= 0:
			return
		unit.trigger_counts["sedimento"] = previous - 1
		var amount := int(raw.get("amount", 3))
		if not game.unit_heal_prevented(unit, amount):
			var healed := mini(amount, unit.damage)
			unit.damage -= healed
			game.emit_event({"type": "heal", "uid": target_uid, "amount": healed})
			game.emit_unit_healed(unit, healed, context.heal_origin(), unit)
	game.emit_event({"type": "resource_marker", "uid": unit.uid, "marker": "sedimento",
		"count": int(unit.trigger_counts.get("sedimento", 0))})
	game.refresh_scaling()
