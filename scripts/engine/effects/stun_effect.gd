class_name StunEffect
extends Effect
## "stun": places marcadores de atordoamento on the target. They STACK ("amount": N, default 1). A unit with 1 or more
## of them is Atordoada: it can't attack or block, has no Rapidez, but its ATK stays whole (it
## strikes back normally). The stun does NOT tap the unit. It is the exact twin of the marcadores de congelamento
## (only flavor and UI differ): it untaps normally and loses ONE marker at the END of its owner's turn
## (see Card.decay_markers and GameState._decay_unit_markers).

var amount := 1

func _read_parameters(data: Dictionary) -> void:
	amount = maxi(1, int(data.get("amount", 1)))

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var unit := game.find_unit(target_uid)
	if unit == null:
		return
	unit.add_stunned(amount)
	game.emit_event({"type": "stun", "uid": target_uid, "amount": amount, "total": unit.stunned})
	# cards listening to "unit_stunned" react to it (Layla Veyr); 'player' is the stunned unit's owner
	game.bus().emit(GameEvent.new("unit_stunned", unit.owner, unit))
