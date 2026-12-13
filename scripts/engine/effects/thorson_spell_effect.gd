extends Effect

func apply(context: EffectContext, _target_uid: int) -> void:
	match String(raw.get("mode", "")):
		"imprint":
			context.game.begin_thorson_imprint(context)
		"repeat":
			context.game.offer_thorson_spell(context)
		"pick_second":
			context.game.offer_thorson_spell(context, context.chosen_target, true)
		"cast":
			context.game.cast_thorson_spell(context, raw)
