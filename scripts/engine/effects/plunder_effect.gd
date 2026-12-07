extends Effect
## Face-up exile and temporary permission are handled by GameState, not the hand.

var amount := 1

func _read_parameters(data: Dictionary) -> void:
	amount = maxi(1, int(data.get("amount", 1)))

func apply(context: EffectContext, _target_uid: int) -> void:
	context.game.plunder(context.controller, amount)
