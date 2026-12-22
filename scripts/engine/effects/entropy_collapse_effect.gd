extends Effect
## An empty reserve never prevents the fixed Leader damage; Battery is not Momentum.

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var enemy := game.opponent(context.controller)
	if target_uid != GameState.LEADER_UID[enemy]:
		return
	if game.players[enemy]["mana_sources"].has(true):
		game.pay_momentum(enemy, 1, false)
		game.emit_event({"type": "momentum", "player": enemy})
	game.deal_damage(target_uid, int(raw.get("amount", 2)), null, 0, context)
