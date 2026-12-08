class_name InheritEquipmentEffect
extends Effect
## "inherit_equipment": after an allied creature dies, automatically attaches its first still-loose
## equipment to the heir. Equipment that already left the artifact area cannot be inherited.
## "only_if_unequipped": true = only works while the heir wears no equipment.

var only_if_unequipped := false

func _read_parameters(data: Dictionary) -> void:
	only_if_unequipped = bool(data.get("only_if_unequipped", false))

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	var heir := game.find_unit(target_uid)
	if heir == null or context.event == null:
		return
	if only_if_unequipped and not heir.equipped_cards.is_empty():
		return
	var relics: Array = game.players[heir.owner]["relics"]
	for fallen_equipment: Card in context.event.data.get("dying_equipment", []):
		if not relics.has(fallen_equipment):
			continue # already taken, or sent somewhere else since the unit died
		relics.erase(fallen_equipment)
		# worn_grant is read before attach(), which overwrites it with the new bonus
		var stack := game.stack_system()
		var granted := stack.apply_equipment_bonus(heir, stack.equipment_grant_for(heir, fallen_equipment))
		game.emit_event({"type": "buff", "uid": heir.uid, "atk": int(granted["atk"]), "hp": int(granted["hp"]), "keywords": granted["keywords"]})
		game.stack_system().attach(heir, fallen_equipment, granted)
		return
