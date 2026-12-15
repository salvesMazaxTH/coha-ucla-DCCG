extends Effect
## Optional Drenar with the amount of the triggering event's actual heal.
## Uses are paid by the acceptance, not by opening or skipping the choice.

func apply(context: EffectContext, _target_uid: int) -> void:
	var game := context.game
	var source := game.find_card(context.self_uid)
	if source == null or source.owner != context.controller:
		return
	if action == "offer_event_drain":
		if context.event == null or context.event.amount <= 0 or bool(context.event.data.get("via_drain", false)):
			return
		var index := CardDB.def(source.card_id).effects().find(self)
		if index < 0 or int(source.used_turn.get(index, -1)) == game.turn:
			return
		var amount := context.event.amount
		game.begin_effect_choice(context, {"options": [
			{"title": "Drenar %d" % amount, "effects": [
				{"action": "accept_event_drain", "amount": amount, "use_index": index, "target": "none"}
			]},
			{"title": "Guardar para outra cura", "skip": true, "effects": []}
		]})
	elif action == "accept_event_drain":
		var index := int(raw.get("use_index", -1))
		var amount := int(raw.get("amount", 0))
		if index < 0 or amount <= 0 or int(source.used_turn.get(index, -1)) == game.turn:
			return
		source.used_turn[index] = game.turn
		game.drain_enemy_leader(context.controller, amount, context.heal_origin(), source)
