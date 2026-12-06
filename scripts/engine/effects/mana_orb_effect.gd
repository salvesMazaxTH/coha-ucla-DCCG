extends Effect
## Permanent empty mana, targeted refills, and Eletroad's optional native entry.
func apply(context: EffectContext, _target_uid: int) -> void:
	var game := context.game
	var player := context.controller
	var amount := maxi(0, int(raw.get("amount", 1)))
	match action:
		"gain_empty_mana_orbs":
			game.gain_empty_mana_orbs(player, amount)
		"refill_mana_orbs":
			if raw.get("per", "") == "returned_allies":
				amount *= context.returned_ally_count
			game.refill_mana_orbs(player, amount)
		"gain_eletroad_mana":
			var card := game.find_unit(context.self_uid)
			var paid_temporary := int(card.get_meta("eletroad_paid_temporary", 0)) if card != null else 0
			var before := game.budget(player, false)
			game.gain_momentum(player, amount + game.empty_mana_orbs(player) + paid_temporary)
			if game.budget(player, false) > before:
				game.add_play_restriction(player, {"mode": "only", "match": {"card_type": ["unit"]}, "turns": 1})
