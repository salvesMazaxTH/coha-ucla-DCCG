class_name NullifyConstantsEffect
extends Effect
## "nullify_constants" (Operador Abinésio Ferreira): the target unit permanently loses its Constante effects.
## Keywords, Ao Entrar, Ao Morrer, Ao Ativar and the other triggers stay. It only touches units that are on the board
## when the effect resolves; a unit that arrives later keeps its Constantes. The loss lasts until the unit leaves the
## board (entering again starts clean). See Card.nullify_constants().


func is_already_applied_to(unit: Card) -> bool:
	return unit.has_constants_nullified()


func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var unit := game.find_unit(target_uid)
	if unit == null or not unit.nullify_constants():
		return
	game.refresh_scaling() # scaling, auras and Constante keywords are rebuilt from the effects the units still have
	unit.keep_alive_with_one_hp()
	game.emit_event({"type": "constants_nullified", "uid": target_uid})
