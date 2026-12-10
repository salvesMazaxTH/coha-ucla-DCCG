extends Effect
## Life-based damage and trample belong to the selected attacker for this combat only.

func apply(context: EffectContext, target_uid: int) -> void:
	var g := context.game
	var combat := g.combat_system()
	var unit := g.find_unit(target_uid)
	if g.phase != "combat" or unit == null or unit.owner != context.controller or not combat.declared_attackers.has(target_uid):
		return
	if not combat.life_charged.has(target_uid):
		combat.life_charged.append(target_uid)
		g.emit_event({"type": "buff", "uid": target_uid, "atk": 0, "hp": 0, "keywords": ["sobrepujanca"], "until_combat_end": true})
