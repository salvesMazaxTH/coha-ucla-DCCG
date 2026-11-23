class_name ReflectCombatDamageEffect
extends Effect
## "reflect_combat_damage" (Parede Falsa): until the end of the turn, the combat damage dealt by the opponent's units is dealt to
## the opponent's own Leader instead (see GameState._reflect_combat_damage). Damage from spells and abilities is not touched.


func apply(context: EffectContext, _target_uid: int) -> void:
	var game := context.game
	var caster: int = context.controller
	if not game.combat_reflect_owners.has(caster):
		game.combat_reflect_owners.append(caster)
	game.emit_event({ "type": "combat_reflect_armed", "player": caster })
