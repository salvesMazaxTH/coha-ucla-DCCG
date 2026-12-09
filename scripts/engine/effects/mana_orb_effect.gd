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
		"refill_eletroad_mana":
			if game.refill_mana_orbs(player, game.empty_mana_orbs(player)) > 0:
				game.add_play_restriction(player, {"mode": "only", "match": {"card_type": ["unit"]}, "turns": 1})
