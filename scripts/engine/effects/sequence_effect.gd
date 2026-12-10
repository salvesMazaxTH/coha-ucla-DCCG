extends Effect
## Runs a list of subeffects in order as one stack item, without offering a choice.

var then_effects: Array = []

func _read_parameters(data: Dictionary) -> void:
	then_effects = EffectRegistry.parse_list(data.get("then", []))

func apply(context: EffectContext, _target_uid: int) -> void:
	var child := context.for_choice_effects(context.chosen_target)
	context.game._run_effects(child, then_effects)
	context.absorb_choice_results(child)
