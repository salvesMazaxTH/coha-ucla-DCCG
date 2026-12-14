extends Effect
## Offer an allowed permanent. The opponent can match either card type of a hybrid.
## The normal effect-choice stack continuation owns both decisions (including online).

func apply_to(context: EffectContext, target_uid: int) -> void:
	# Both choices choose their own permanent to sacrifice, never target an enemy card.
	apply(context, target_uid)


func harms_own_target() -> bool:
	return true


func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	match action:
		"sacrifice_pledge":
			var amount := int(raw.get("amount", 0))
			var allowed: Array = raw.get("types", ["unit", "artifact"])
			var offers: Array = []
			if "unit" in allowed:
				offers.append(_option("Sacrificar criatura", "ally_unit", "sacrifice_pledge_pay", amount))
			if "artifact" in allowed:
				offers.append(_option("Sacrificar artefato", "ally_artifact", "sacrifice_pledge_pay", amount))
			if "enchantment" in allowed:
				offers.append(_option("Sacrificar encantamento", "any_enchantment", "sacrifice_pledge_pay", amount))
			offers.append({"title":"Não sacrificar", "skip":true, "effects":[]})
			game.begin_effect_choice(context, {"skip_if_only_pass": true, "options": offers})
		"sacrifice_pledge_pay":
			var payer := _payer(game, target_uid, context.controller)
			if payer == null:
				return
			var is_creature := payer.zone == "board"
			var is_artifact := CardDB.has_type(payer.data(), "artifact")
			var is_enchantment := CardDB.is_enchantment(payer.data())
			var amount := int(raw.get("amount", 0))
			var draw := not payer.is_token()
			if payer.uid == context.self_uid:
				context.dying_card = payer # the source may be its own payment
			if not _sacrifice(context, payer, context.controller):
				return
			var counteroffers: Array = []
			if is_creature and not game.valid_targets(context.opponent(), "ally_unit").is_empty():
				counteroffers.append(_option("Sacrificar criatura", "enemy_unit", "sacrifice_pledge_match", amount, draw))
			if is_artifact and not game.valid_targets(context.opponent(), "ally_artifact", 0, false, [{"action":"sacrifice"}]).is_empty():
				counteroffers.append(_option("Sacrificar artefato", "enemy_artifact", "sacrifice_pledge_match", amount, draw))
			if is_enchantment and not game.valid_targets(context.opponent(), "any_enchantment", 0, false, [{"action":"sacrifice_pledge_pay"}]).is_empty():
				counteroffers.append(_option("Sacrificar encantamento", "enemy_enchantment", "sacrifice_pledge_match", amount, draw))
			var payout := _payout(amount, draw)
			if counteroffers.is_empty():
				game._run_effects(context.for_then_effects(), payout)
				return
			counteroffers.append({
				"title":"Não sacrificar",
				"detail":"O outro jogador drena %d.%s" % [amount, " Ele também compra 1 carta." if draw else ""],
				"skip":true, "effects":payout,
			})
			game.begin_effect_choice(context, {"chooser":"opponent", "options":counteroffers})
		"sacrifice_pledge_match":
			var player := context.opponent()
			var payer := _payer(game, target_uid, player)
			if payer == null or not _sacrifice(context, payer, player):
				game._run_effects(context.for_then_effects(), _payout(int(raw.get("amount", 0)), bool(raw.get("draw", false))))


func _option(title: String, pick_name: String, act: String, amount: int, draw := false) -> Dictionary:
	return {"title":title, "effects":[{"action":act, "target":pick_name, "amount":amount, "draw":draw}]}


func _payout(amount: int, draws: bool) -> Array:
	var effects: Array = [{"action":"drain", "amount":amount}]
	if draws:
		effects.append({"action":"draw", "target":"own_leader", "amount":1})
	return effects


func _payer(game: GameState, uid: int, player: int) -> Card:
	var card := game.find_unit(uid)
	if card == null:
		card = game.find_equip_artifact(uid)
	if card == null:
		card = game.find_enchantment(uid)
	return card if card != null and card.owner == player else null


func _sacrifice(context: EffectContext, payer: Card, player: int) -> bool:
	var game := context.game
	# Escudo Supremo can still absorb an allied sacrifice; this is never enemy targeting.
	var payment := EffectContext.new(game, player)
	payment.self_uid = context.self_uid
	if absorbed_by_supreme_shield(payment, payer):
		return false
	if payer.zone == "board":
		if not game.kill_as_sacrifice(payer, payer.hp_total()):
			return false
		game.emit_event({"type":"sacrifice", "player":player, "uid":payer.uid})
		game._move_dead_units()
		return true
	if CardDB.is_enchantment(payer.data()):
		game.destroy_enchantment(payer)
		if payer in game.players[player]["enchantments"]:
			return false
		game.emit_event({"type":"sacrifice", "player":player, "uid":payer.uid})
		return true
	game.break_artifact(payer)
	if payer.zone in ["relics", "equipped"]:
		return false
	game.record_artifact_sacrifice(payer)
	return true
