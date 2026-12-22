extends Effect
## A successful encounter sheds one point of the original carapace, not granted armor.

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var unit := game.find_unit(target_uid)
	if unit == null or unit.is_silenced() or unit.card_id != context.listening_card_id:
		return
	var progress := int(unit.trigger_counts.get("muda", 0)) + 1
	var threshold := int(raw.get("threshold", 2))
	unit.trigger_counts["muda"] = progress
	var innate_left := unit.innate_armor_remaining()
	if innate_left > 0 and unit.armor > 0:
		unit.armor -= 1
		unit.trigger_counts["innate_armor_lost"] = int(unit.trigger_counts.get("innate_armor_lost", 0)) + 1
	if progress >= threshold:
		game.transform_into(unit, String(raw["into"]), false)

