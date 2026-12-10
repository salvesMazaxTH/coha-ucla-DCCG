extends Effect
## Buff the creature that actually healed, then offer the ordinary optional bounce pick.

func apply(context: EffectContext, _target_uid: int) -> void:
	if context.event == null or context.event.source == null:
		return
	var g := context.game
	var healed := g.find_unit(context.event.source.uid)
	if healed == null or healed.owner != context.controller or g.hp_left(healed) <= 0:
		return
	context.source_card_id = context.listening_card_id
	var life_gain := int(raw.get("hp", 1))
	EffectRegistry.parse({"action": "buff", "hp": life_gain, "target": "event_source"}).apply_to(context, healed.uid)
	var limit := g.hp_left(healed) - 1
	if limit < 1:
		return
	g.begin_effect_choice(context, {"skip_if_only_pass": true, "options": [
		{"title": "Devolver uma criatura inimiga", "effects": [
			{"action": "return_to_hand", "target": "enemy_unit", "max_current_hp": limit}
		]},
		{"title": "Não devolver", "skip": true, "effects": []}
	]})
