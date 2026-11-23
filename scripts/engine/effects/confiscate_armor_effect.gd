class_name ConfiscateArmorEffect
extends Effect
## "confiscate_armor" (Viktor, Rex): the Ao Ativar took all the Armadura of an ally as its extra cost. This unit gains
## that Armadura and the picked enemy takes damage equal to it. The damage is the whole amount lost, even if the
## Armadura gained is capped at 5 in play.

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var confiscated := context.paid_armor
	if confiscated <= 0:
		return
	var source_unit := game.find_unit(context.self_uid)
	if source_unit != null:
		var gain := EffectRegistry.parse({"action": "buff", "armor": confiscated})
		gain.apply(context, source_unit.uid)
	game.deal_damage(target_uid, confiscated, null)
