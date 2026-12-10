class_name ShuffleDeathFormEffect
extends Effect
## The same physical card changes printed form as it goes from graveyard to the hidden deck.

func apply(context: EffectContext, _target_uid: int) -> void:
	context.game.shuffle_death_form(context.dying_card, String(raw.get("into", "")), int(raw.get("top_count", 1)))
