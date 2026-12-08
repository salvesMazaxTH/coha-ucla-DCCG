class_name EquipSelfEffect
extends Effect
## "equip_self": an artifact equips or re-equips itself onto the chosen allied unit.
## The artifact's equipped_grant is applied and remembered so it can be removed normally later.

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var artifact := game.find_equip_artifact(context.self_uid)
	var holder := game.find_unit(target_uid)
	if artifact == null or holder == null or artifact.owner != context.controller or holder.owner != artifact.owner:
		return
	if not game.equip_targets_from_field(context.controller, artifact.uid).has(target_uid):
		return
	var stack := game.stack_system()
	var previous := game.equipment_carrier(artifact)
	if previous != null:
		stack.unlink_equipment(previous, artifact)
	else:
		game.players[artifact.owner]["relics"].erase(artifact)
	while not holder.has_equipment_room():
		stack.detach_equipment(holder, false, holder.equipped_cards[0])
	var grant: Dictionary = stack.equipment_grant_for(holder, artifact)
	var granted := game.stack_system().apply_equipment_bonus(holder, grant)
	game.stack_system().attach(holder, artifact, granted)
