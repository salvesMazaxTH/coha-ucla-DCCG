class_name FreezeEffect
extends Effect
## "freeze": places marcadores de congelamento on the target. They STACK ("amount": N, default 1). A unit with 1 or more
## of them is Congelada: it doesn't attack and can't block. Its ATK stays whole (it strikes back normally)
## and it keeps the position it had (freezing doesn't tap it). It untaps normally; at the END of its owner's turn it
## loses ONE marker, so each marker costs it one full round (a block on the foe's turn + an attack on its own).
## Atordoamento works exactly the same way. See Card.decay_markers and GameState._decay_unit_markers.
## "unfreeze": the target loses ALL its marcadores de congelamento on the spot (Jovahr melts the ice with fire).
## Does nothing to a unit that isn't frozen.

var ignores_immunity := false
var amount := 1

func _read_parameters(data: Dictionary) -> void:
	ignores_immunity = bool(data.get("ignores_immunity", false))
	amount = maxi(1, int(data.get("amount", 1)))

# Markers stack, so a random pick may land on an already frozen unit (Effect.is_already_applied_to stays false).

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var unit := game.find_unit(target_uid)
	if unit == null:
		return
	if action == "unfreeze":
		if unit.is_frozen():
			unit.frozen = 0
			game.emit_event({"type": "thaw", "uid": target_uid})
		return
	# Gelo units are innately immune, including when the freeze comes from an area effect.
	if CardDB.has_element(unit.data(), "gelo") and not ignores_immunity:
		game.emit_event({"type": "dot_immune", "uid": target_uid, "dot": "congelar"})
		return
	unit.add_frozen(amount)
	game.emit_event({"type": "freeze", "uid": target_uid, "amount": amount, "total": unit.frozen})
	var batch_event := GameEvent.new("unit_frozen_batch", unit.owner, unit)
	batch_event.amount = amount
	game.bus().emit(batch_event)
	# Each marker creates its own trigger, including markers added to an already frozen unit.
	for i in amount:
		var event := GameEvent.new("unit_frozen", unit.owner, unit)
		event.amount = 1
		game.bus().emit(event)
