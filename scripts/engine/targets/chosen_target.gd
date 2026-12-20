class_name ChosenTarget
extends TargetSelector
## Targets the player picks: enemy_unit, enemy_unit_or_leader (an enemy unit or the enemy Leader), enemy_flying_unit (an enemy unit with Voo), enemy_taunt_unit (an enemy unit with Provocação), weak_enemy_unit (an enemy unit with Vida atual <= GameState.WEAK_UNIT_MAX_HP), ally_unit, other_ally_unit, ally_or_own_leader (an ally unit
## or your own Leader), any_leader (either Leader), any_unit, any, enemy_stack, enemy_artifact, ally_artifact, any_artifact (free-standing artifacts on
## the opponent's side, on your own side, or on either side; an effect may narrow them with "subtype").
## The pick is checked again on resolution (it may have died or left meanwhile).

const NAMES := ["enemy_unit", "enemy_unit_or_leader", "enemy_flying_unit", "enemy_taunt_unit", "weak_enemy_unit", "ally_unit", "other_ally_unit", "ally_or_own_leader", "any_leader", "ally_fragment_bearer", "any_unit", "any", "enemy_stack", "enemy_artifact", "ally_artifact", "any_artifact", "enemy_enchantment", "any_enchantment", "any_artifact_or_enchantment"]

func needs_choice() -> bool:
	return true

func resolve(context: EffectContext, effect: Effect) -> Array:
	var pick := context.second_target if effect.uses_second_pick else context.chosen_target
	# a forced target (Bola de Neve of a unit) may be a Leader or an exhausted unit that "enemy_unit" would refuse
	if context.forced_target and pick != 0 and (pick < 0 or context.game.find_unit(pick) != null):
		return [pick]
	var targeted_trigger_counter := name == "enemy_stack" and bool(effect.raw.get("include_targeted_triggers", false))
	var validation_effects := [effect.raw] if name == "ally_artifact" or targeted_trigger_counter or effect.raw.has("unit_state") or effect.action in ["destroy_enchantment", "sacrifice_pledge_pay", "sacrifice_pledge_match"] else []
	if context.game.valid_targets(context.controller, name, context.self_uid, false, validation_effects).has(pick):
		return [pick]
	return []
