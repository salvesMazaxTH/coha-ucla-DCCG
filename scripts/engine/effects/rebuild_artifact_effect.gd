extends Effect
## Replace an allied noncreature artifact, loose or worn, with an artifact of printed cost +1.

func harms_own_target() -> bool:
	return true


func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var victim := game.find_equip_artifact(target_uid)
	if victim == null or victim.owner != context.controller or not CardDB.is_artifact(victim.data()):
		return
	# apply_to tries the shields of loose artifacts. Worn equipment isn't returned by find_relic.
	if victim.zone == "equipped" and cancelled_by_any_shield(context, victim, true):
		return
	if victim.has_kw("indestrutivel"):
		return
	var required_cost := int(CardDB.card(victim.card_id)["cost"]) + 1
	game.break_artifact(victim)
	if victim.zone in ["relics", "equipped"]:
		return
	game.emit_event({"type": "sacrifice", "player": context.controller, "uid": target_uid, "card_id": victim.card_id})
	if game.players[context.controller]["deck"].is_empty():
		game.emit_event({"type": "search_shuffle", "player": context.controller})
		return
	game._begin_search(context.controller, {
		"exact_type": "artifact", "min_cost": required_cost, "max_cost": required_cost,
		"rebuild_artifact_cost": required_cost,
	}, context.self_uid)
