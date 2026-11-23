class_name RestrictAttacksEffect
extends Effect
## "restrict_attacks": a player's units cannot attack during one turn (the Leader never attacks).
## "who": "self" (default) or "opponent". "window": "this_turn" (default, the turn in progress)
## or "next_own_turn" (the next turn in which that player is the active one).

var restricts_opponent := false
var window := "this_turn"

func _read_parameters(data: Dictionary) -> void:
	restricts_opponent = String(data.get("who", "self")) == "opponent"
	window = String(data.get("window", "this_turn"))

func apply(context: EffectContext, _target_uid: int) -> void:
	var restricted_player := 1 - context.controller if restricts_opponent else context.controller
	context.game.add_attack_ban(restricted_player, window)
