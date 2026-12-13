class_name PendingTrigger
extends RefCounted
## A trigger that already happened but has not resolved yet. The TriggerBus queues these while an
## action is still running; GameState resolves them one at a time once the action is over and the
## board is stable (active player's triggers first).

var source: Card ## the card the triggered effects belong to (null for a Leader passive)
var effects: Array ## Effect objects to run
var context: EffectContext
var source_zone_stay: Dictionary = {} ## identity of the per-zone use map when the trigger fired
## Name shown to the UI through the "trigger" event ("on_death", or a listen effect's own trigger...); "" = no announcement.
var announce_as := ""

func _init(source_card: Card, effect_list: Array, effect_context: EffectContext, announcement := "") -> void:
	source = source_card
	if source != null:
		source_zone_stay = source.zone_capped_uses
	effects = effect_list
	context = effect_context
	announce_as = announcement

func controller() -> int:
	return context.controller

func resolve(game: GameState) -> void:
	var resolving := effects
	if source != null and not is_same(source_zone_stay, source.zone_capped_uses):
		resolving = effects.filter(func(entry: Variant) -> bool: return not (entry is Dictionary and entry.has("max_per_zone")))
	var announced := source != null and announce_as != "" and game._announce(source, resolving, announce_as)
	if not announced:
		# nobody to show as the source (a Leader passive): the UI must not keep crediting the previous trigger's card
		game.emit_event({"type": "trigger_end"})
	game._run_effects(context, resolving)
