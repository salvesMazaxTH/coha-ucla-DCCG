extends Effect
## Optional counter paid with an ally's ordinary Escudo. The use is spent only when paid.

static func has_protected_target(game: GameState, source: Card, first: int, second: int) -> bool:
	for uid in [first, second]:
		var unit := game.find_unit(uid)
		if unit != null and unit.uid != source.uid and unit.owner == source.owner and game.hp_left(unit) > 0:
			return true
	return false


static func can_offer(game: GameState, source: Card, event: GameEvent) -> bool:
	if event.source == null or event.source.data().get("type", "") != "spell" or event.source.data().get("uncounterable", false):
		return false
	if not has_protected_target(game, source, int(event.data.get("cast_target", 0)), int(event.data.get("cast_target2", 0))):
		return false
	for donor: Card in game.players[source.owner]["board"]:
		if donor.shield and game.hp_left(donor) > 0:
			return true
	return false


func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var source := game.find_unit(context.self_uid)
	if source == null or source.owner != context.controller or source.is_silenced() or context.event == null or context.event.source == null:
		return
	var index := CardDB.def(source.card_id).effects().find(self) if action == "offer_shield_counter" else int(raw.get("use_index", -1))
	if index < 0 or int(source.used_turn.get(index, -1)) == game.turn:
		return
	# Use the original cast's unique card UID; stack priority may since have added other spells.
	var spell: Dictionary = {}
	for item: Dictionary in game.stack:
		if int(item.get("uid", 0)) == context.event.source.uid and item.get("kind", "") == "card":
			spell = item
			break
	if spell.is_empty() or game.stack_system().is_uncounterable(spell) or not can_offer(game, source, context.event):
		return
	var sid := int(spell["sid"])
	if action == "offer_shield_counter":
		game.begin_effect_choice(context, {"skip_if_only_pass": true, "options": [
			{"title": "Gastar um Escudo para anular", "effects": [
				{"action": "pay_shield_counter", "use_index": index, "spell_sid": sid, "target": "ally_unit", "requires_shield": true}
			]},
			{"title": "Guardar o Escudo", "skip": true, "effects": []}
		]})
		return
	var donor := game.find_unit(target_uid)
	if donor == null or donor.owner != source.owner or not donor.shield or game.hp_left(donor) <= 0:
		return
	donor.shield = false
	source.used_turn[index] = game.turn
	game.emit_event({"type": "buff", "uid": donor.uid, "atk": 0, "hp": 0, "shield_visual": {"shield": false}})
	game._counter(source.owner, sid)
