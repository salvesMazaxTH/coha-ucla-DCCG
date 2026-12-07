extends Effect
## A reversible, source-bound exile. If the source left before its entrance trigger resolved, it seals nothing.

func apply(context: EffectContext, _target_uid: int) -> void:
	var source := context.game.find_unit(context.self_uid)
	if source == null:
		return
	if action == "seal_other_creatures":
		context.game.seal_other_creatures(source)
	else:
		context.game.release_creature_seal(source)
