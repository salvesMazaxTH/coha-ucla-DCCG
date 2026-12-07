extends Effect
## One public ward against the next eligible opponent summon or Ao Entrar.
func apply(context: EffectContext, _target_uid: int) -> void:
	context.game.arm_entry_interdiction(context.controller, int(raw.get("max_cost", 7)))
