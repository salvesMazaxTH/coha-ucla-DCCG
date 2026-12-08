extends Effect
## A chosen creature is destroyed only after its controller pays a chosen discard or graveyard banish.

func apply_to(context: EffectContext, target_uid: int) -> void:
	if action == "pay_destroy_from_zone":
		context.game.begin_destroy_payment(context, String(raw["zone"]))
		return
	var game := context.game
	if not game.valid_targets(context.controller, "any_unit", context.self_uid).has(target_uid):
		return
	var player: Dictionary = game.players[context.controller]
	var options: Array = []
	if not player["graveyard"].is_empty():
		options.append({
			"title": "Banir", "detail": "Bane uma carta do seu cemitério.",
			"payment_zone": "graveyard",
			"effects": [{"action": "pay_destroy_from_zone", "target": "none", "zone": "graveyard"}],
		})
	if not player["hand"].is_empty():
		options.append({
			"title": "Descartar", "detail": "Descarta uma carta da sua mão.",
			"payment_zone": "hand",
			"effects": [{"action": "pay_destroy_from_zone", "target": "none", "zone": "hand"}],
		})
	if options.is_empty():
		return
	options.append({"title": "Pular Efeito", "effects": [], "skip": true})
	game.begin_effect_choice(context, {"options": options})
