extends Effect
## Arms one controller-wide charge against lethal damage, death, sacrifice and banish.
var duration := 2

func _read_parameters(data: Dictionary) -> void:
	duration = maxi(1, int(data.get("duration", 2)))

func apply(context: EffectContext, _target_uid: int) -> void:
	context.game.arm_survival_ward(context.controller, context.self_uid, duration)
