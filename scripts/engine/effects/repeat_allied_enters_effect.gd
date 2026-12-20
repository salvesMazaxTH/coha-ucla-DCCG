extends Effect
## Repeat existing creatures' own entry effects, without moving them or emitting unit_entered.

var count := 2

func _read_parameters(data: Dictionary) -> void:
	count = maxi(1, int(data.get("count", 2)))

func apply(context: EffectContext, _target: int) -> void:
	if context.repeated_enter_batch_queued:
		return
	context.repeated_enter_batch_queued = true
	var game := context.game
	var own_name := String(CardDB.card(context.source_id()).get("name", ""))
	var candidates: Array[int] = []
	for unit: Card in game.players[context.controller]["board"]:
		if unit == null or unit.uid == context.self_uid or unit.is_silenced() or game.hp_left(unit) <= 0:
			continue
		if String(unit.data().get("name", "")) == own_name:
			continue
		var effects: Array = unit.data().get("effects", [])
		if game._has_enter_effects(effects) and not game._has_action(effects, "repeat_allied_enters"):
			candidates.append(unit.uid)
	game._shuffle(candidates)
	for uid: int in candidates.slice(0, count):
		game.entering_queue.append({"uid": uid, "replay_owner": context.controller})
