class_name GainBatteryEffect
extends Effect
## "gain_battery": adds `amount` to the controller's Bateria, up to its cap; fill ignores amount.

var amount := 1
var fill := false

func _read_parameters(data: Dictionary) -> void:
	amount = int(data.get("amount", 1))
	fill = bool(data.get("fill", false))

func apply(context: EffectContext, _target_uid: int) -> void:
	var player: Dictionary = context.game.players[context.controller]
	var cap: int = context.game.battery_cap(context.controller)
	player["battery"] = cap if fill else mini(cap, int(player["battery"]) + amount)
	context.game.emit_event({"type": "momentum", "player": context.controller}) # redraws the Momentum bar
