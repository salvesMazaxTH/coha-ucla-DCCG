class_name DiscardHandEffect
extends Effect
## "discard_hand_all" (Queima de Arquivo): the controller discards their ENTIRE hand to the graveyard, no choice involved.
## It is a plain effect (not a choice screen), so effects listed after it in the same card, like a draw, see the empty hand.
## An empty hand does nothing and says nothing.

func apply(context: EffectContext, _target_uid: int) -> void:
	if action == "discard_hand_all":
		context.game._discard_whole_hand(context.controller)
		return
	var game := context.game
	var who := String(raw.get("who", "self"))
	var player_indices: Array = [context.controller, context.opponent()] if who == "both" else [context.opponent() if who == "enemy" else context.controller]
	for p: int in player_indices:
		var hand: Array = game.players[p]["hand"]
		for i in mini(hand.size(), maxi(0, int(raw.get("amount", 1)))):
			var card: Card = hand.pop_at(game.rng.randi_range(0, hand.size() - 1))
			game.players[p]["graveyard"].append(card)
			game._move(card, "graveyard")
			game.emit_event({"type": "discard", "player": p, "uid": card.uid, "card_id": card.card_id})
