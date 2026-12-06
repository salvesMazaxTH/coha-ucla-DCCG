extends Effect
## +1/+1 counters last only while the unit remains on the board.
func apply(context: EffectContext, target_uid: int) -> void:
	var unit := context.game.find_unit(target_uid)
	var amount := maxi(0, int(raw.get("amount", 1)))
	if unit == null or amount == 0:
		return
	unit.add_counters(amount, context.source_id())
	context.game.emit_event({"type": "buff", "uid": target_uid, "atk": amount, "hp": amount, "keywords": []})
