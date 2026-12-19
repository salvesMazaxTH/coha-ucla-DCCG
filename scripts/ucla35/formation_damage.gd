extends RefCounted
## Combat and marker-based damage are calculated, not flat.
const COMPUTED := false
const FLAT := true
const EXCEPTIONS: Array[String] = []
const ACTIONS := ["damage", "damage_if_precontrolled", "damage_lone_enemy", "damage_enemy_in_controlled_field", "damage_enemy_reserve", "damage_enemy_on_entry_field", "random_damage_in_chosen_field"]

static func amount(format: String, base: int, source: String, flat_damage: bool) -> int:
	return base + 1 if format == "formation" and base > 0 and flat_damage and source not in EXCEPTIONS else base

static func rules_text(raw: Dictionary, printed: String, format: String) -> String:
	var id := String(raw.get("id",raw.get("_ucla35_id","")))
	if format != "formation" or id in EXCEPTIONS:
		return printed
	var flat: Array[int] = []
	for key in ["effects", "ucla35_on_enter", "ucla35_on_move"]:
		var config: Variant = raw.get(key,[])
		for effect in (config if config is Array else [config]):
			if effect is Dictionary and effect.get("action") in ACTIONS and (effect.get("amount") is int or (effect.get("amount") is float and is_equal_approx(effect.amount,int(effect.amount)))):
				flat.append(int(effect.amount))
	if id == "pira_mundo":
		flat.assign([2,3])
		printed = printed.replace("3 a todas", "3 de dano a todas")
	if not flat.is_empty():
		var matches := RegEx.create_from_string("(?<![0-9])([0-9]+)(?= de dano)").search_all(printed)
		matches.reverse()
		for m in matches:
			var value := int(m.get_string())
			if value in flat:
				printed = printed.substr(0,m.get_start()) + str(amount(format,value,id,FLAT)) + printed.substr(m.get_end())
	return printed
