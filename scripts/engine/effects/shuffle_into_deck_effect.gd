class_name ShuffleIntoDeckEffect
extends Effect
## Moves the targeted card from its owner's graveyard into their deck, then shuffles it.

func apply(context: EffectContext, target_uid: int) -> void:
	var card: Card = context.game.find_card(target_uid)
	if card == null:
		return
	context.game.shuffle_into_deck(card)
