extends "res://scripts/engine/effects/buff_effect.gd"
## Puts amount +1/+1 counters (default 1). Uses the same per/filters and riders as buffs,
## but the symmetric positive stat changes are board-only markers instead of persistent upgrades.

func _read_parameters(data: Dictionary) -> void:
	var parameters := data.duplicate()
	parameters["atk"] = maxi(0, int(data.get("amount", 1)))
	parameters["hp"] = parameters["atk"]
	super._read_parameters(parameters)
	stat_pairs_are_counters = true
