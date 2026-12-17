extends Effect
## The bonded ally's noncombat damage goes to the protector instead.

func apply(context: EffectContext, target_uid: int) -> void:
	context.game.link_noncombat_damage(context.game.find_unit(context.self_uid), context.game.find_unit(target_uid))
