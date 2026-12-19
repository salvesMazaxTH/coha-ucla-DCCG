extends RefCounted
## Shared read-only rules for supported reserve artifacts and Ossuário candidates.
const Mods := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const OSSUARY := "ossuario_sem_fundo"
const REANIMATE := "ossuary_reanimate"
const PLAYABLE_ARTIFACTS := [OSSUARY]

static func can_place(board: Dictionary, definition: Dictionary, slot: Vector3i) -> bool:
	return definition.get("type", "") == "artifact" and slot.y == Mods.RESERVE and Mods._valid_slot(slot) and not board.has(slot)

static func is_artifact(unit: Dictionary) -> bool:
	return unit.get("definition", {}).get("type", "") == "artifact"

static func formation_definition(definition: Dictionary, formation: bool) -> Dictionary:
	if not formation or not definition.has("ucla35_text_formation"):
		return definition
	var view := definition.duplicate()
	view.text = definition.ucla35_text_formation
	return view

static func revival_choices(grave: Array, destroyed: Dictionary, formation: bool) -> Array[Dictionary]:
	var eligible: Array[Dictionary] = []
	var highest := -1
	for index in range(grave.size() - 1, -1, -1):
		if not formation and not destroyed.has(index):
			continue
		var id := String(grave[index])
		var card := CardDB.card(id)
		if card.get("type", "") != "unit" or bool(card.get("token", false)):
			continue
		var cost := int(card.get("cost", 0))
		if not formation:
			if cost < highest:
				continue
			if cost > highest:
				highest = cost
				eligible.clear()
		eligible.append({"index": index, "id": id, "name": String(card.get("name", id)), "cost": cost})
	return eligible
