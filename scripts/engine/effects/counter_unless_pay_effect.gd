extends Effect
## Contracorrente's tax is paid from regular mana, not Battery. Either answer acts on the
## original stack ID; the target's controller does not aim a second time.

var payment := 0

func _read_parameters(data: Dictionary) -> void:
	payment = maxi(0, int(data.get("pay", 0)))

func apply_to(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var sid := target_uid if action == "counter_unless_pay" else context.chosen_target
	var stack := game.stack_system()
	var item := stack.stack_item(sid)
	if item.is_empty() or stack.is_uncounterable(item) or int(item["player"]) != game.opponent(context.controller):
		return
	var payer := int(item["player"])
	if payment <= 0:
		return
	var affordable := game.budget(payer, false) >= payment
	if action == "resolve_counter_payment":
		if raw.get("accept", false) and affordable:
			game.pay_momentum(payer, payment, false)
			game.emit_event({"type": "momentum", "player": payer})
		else:
			game._counter(context.controller, sid)
		return
	if not affordable:
		game._counter(context.controller, sid)
		return
	game.begin_effect_choice(context, {
		"chooser": "opponent",
		"options": [
			{"title": "Pagar %d de Momentum" % payment, "detail": "O item permanece na pilha.",
				"effects": [{"action": "resolve_counter_payment", "target": "none", "pay": payment, "accept": true}]},
			{"title": "Não pagar", "detail": "O item é anulado.",
				"effects": [{"action": "resolve_counter_payment", "target": "none", "pay": payment}]},
		],
	})
