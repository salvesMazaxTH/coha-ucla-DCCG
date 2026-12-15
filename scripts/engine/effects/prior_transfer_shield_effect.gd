extends Effect


func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var combat := game.combat_system()
	var source := game.find_unit(context.self_uid)
	var recipient := game.find_unit(target_uid)
	if not combat.can_transfer_prior_shield(source, recipient):
		return
	recipient.grant_shield(source.shield_until_end_turn)
	source.shield = false
	source.shield_until_end_turn = false
	combat.prior_shield_recipients[target_uid] = int(combat.prior_shield_recipients.get(target_uid, 0)) + 1
	game.emit_event({"type": "buff", "uid": source.uid, "atk": 0, "hp": 0, "shield_visual": {"shield": false}})
	game.emit_event({"type": "buff", "uid": recipient.uid, "atk": 0, "hp": 0, "keywords": ["escudo"], "shield_visual": {"shield": true}})
