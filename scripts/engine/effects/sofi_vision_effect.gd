extends Effect
## Vision only displays cards; it never reveals, reorders or moves any card.

func opens_choice() -> bool:
	return true


func open_choice(context: EffectContext) -> void:
	context.game.open_sofi_vision(context.controller, context.self_uid)
