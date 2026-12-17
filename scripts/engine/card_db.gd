class_name CardDB
extends RefCounted
## Static catalog: shared vocabulary (data/cards.json), cards (data/cards/<set>/<domain>/*.json)
## and Leaders (data/leaders/<set>/*.json, also reachable as data()["leaders"][id]).
## A card id is its file name, unique across sets. A set is identified by its number ("set" field).

static var _data: Dictionary = { }
static var _defs: Dictionary = { } ## id -> CardDef
static var _errors: Array[String] = []
static var _set_number_of: Dictionary = { } ## card id -> number of its set folder
static var _set_number_of_leader: Dictionary = { } ## Leader id -> number of its set folder

## The effect vocabulary lives in EffectRegistry, TargetRegistry and ConditionRegistry; a typo is
## checked on load so it is an error, not a silent no-op.
const DECK_ACTIONS := ["summon_self"]
const TYPES := ["unit", "spell", "artifact", "enchantment", "provision"]
const SPEEDS := ["lento", "rapido", "instantaneo"]
const DEFAULT_LEADER_HP := 25
const RETIRED_UCLA35_KEYWORDS := ["voo", "regeneracao", "sobrepujanca", "provocacao", "armadura"]


## Old identifiers are accepted only when reading persisted decks or deck codes.
const LEGACY_CARD_IDS := {
	"sahrya_garra_escarlate": "sahyra_garra_escarlate",
	"naevor_costura_ossadas": "apolinario_costura_ossadas",
}


static func canonical_card_id(id: String) -> String:
	return String(LEGACY_CARD_IDS.get(id, id))


static func data() -> Dictionary:
	if _data.is_empty():
		_load()
	return _data


## Keywords with a value ("armadura:1", "rapidez:2") become internal stats and leave the list:
## - "armadura:N" -> "armor", "rapidez:N" -> "rapidez", "critico:N" -> "critico"
## - "toxico:N" -> "toxico_level", "toxico:atk" -> "toxico_equals_attack"
##   ("toxico" itself stays in the list so grants, silences and has_kw keep working)
static func _apply_valued_keywords(cd: Dictionary) -> void:
	var plain_keywords: Array = []
	for keyword in cd.get("keywords", []):
		if String(keyword).begins_with("armadura:"):
			cd["armor"] = int(String(keyword).trim_prefix("armadura:"))
		elif String(keyword).begins_with("rapidez:"):
			cd["rapidez"] = int(String(keyword).trim_prefix("rapidez:"))
		elif String(keyword).begins_with("critico:"):
			cd["critico"] = int(String(keyword).trim_prefix("critico:"))
		elif String(keyword).begins_with("preparar:"):
			cd["preparar_cost"] = maxi(0, int(String(keyword).trim_prefix("preparar:")))
			plain_keywords.append("preparar")
		elif String(keyword).begins_with("repulsao:"):
			cd["repulsao_level"] = maxi(1, int(String(keyword).trim_prefix("repulsao:")))
			plain_keywords.append("repulsao")
		elif String(keyword).begins_with("toxico:"):
			var toxico_value := String(keyword).trim_prefix("toxico:")
			if toxico_value == "atk":
				cd["toxico_equals_attack"] = true
			else:
				cd["toxico_level"] = int(toxico_value)
			plain_keywords.append("toxico")
		else:
			plain_keywords.append(keyword)
	cd["keywords"] = plain_keywords


static func retired_ucla35_keyword(value: Variant) -> bool:
	return String(value).to_lower().get_slice(":", 0) in RETIRED_UCLA35_KEYWORDS


static func _strip_retired_ucla35_rules(cd: Dictionary, pattern: RegEx) -> void:
	var keywords: Array = cd.get("keywords", [])
	cd["keywords"] = keywords.filter(func(kw): return not retired_ucla35_keyword(kw))
	for key: String in ["text", "rules_text"]:
		if not cd.get(key, null) is String:
			continue
		var clean := PackedStringArray()
		var original := String(cd[key])
		for line in original.split("\n"):
			if pattern.search(line) == null:
				clean.append(line)
		var display := "\n".join(clean).strip_edges()
		cd[key] = "Sem habilidade neste experimento." if display.is_empty() and not original.strip_edges().is_empty() else display


static func _load() -> void:
	_errors.clear()
	_defs.clear()
	_set_number_of.clear()
	_set_number_of_leader.clear()
	_data = _read_json("res://data/cards.json")
	if _data.is_empty():
		_data = {
			"sets": { },
			"essences": { },
			"elements": { },
			"triggers": { },
			"tribe": { },
			"keywords": { },
			"leaders": { },
		}
	_data["cards"] = { }
	var retired_terms := RegEx.new()
	retired_terms.compile("(?i)(?<![\\p{L}])(voo|regeneração|sobrepujança|provocação|armadura)(?![\\p{L}])")
	for set_key in _data["sets"]:
		var set_number := int(set_key)
		for essence_id in _data["essences"]:
			var dir_path: String = "res://data/cards/%s/%s" % [
				set_folder_name(set_number),
				essence_id,
			]
			if not DirAccess.dir_exists_absolute(dir_path):
				continue
			for file_name in DirAccess.get_files_at(dir_path):
				if not file_name.ends_with(".json"):
					continue
				var id := file_name.trim_suffix(".json")
				if _data["cards"].has(id):
					_errors.append(
						"carta %s: id repetido (já existe na pasta %s)"
						% [id, set_folder_name(_set_number_of[id])]
					)
					continue
				var cd := _read_json(dir_path + "/" + file_name)
				if cd.is_empty():
					continue
				if cd.has("rarity"):
					cd["rarity"] = canonical_rarity(String(cd["rarity"]))
				_strip_retired_ucla35_rules(cd, retired_terms)
				_apply_valued_keywords(cd)
				# Catalog tokens never inherit a cost; only instance copies can have one.
				if bool(cd.get("token", false)):
					cd["cost"] = 0
				_data["cards"][id] = cd
				_set_number_of[id] = set_number
				_defs[id] = CardDef.new(id, cd)
	_data["leaders"] = { }
	for set_key in _data["sets"]:
		_load_leaders_of_set(int(set_key))
	for id in _data["cards"]:
		_validate_card(id, _data["cards"][id])
	for lid in _data["leaders"]:
		_validate_leader(lid, _data["leaders"][lid])
	for keyword: String in RETIRED_UCLA35_KEYWORDS:
		_data["keywords"].erase(keyword)


## Reads every Leader file of one set (data/leaders/set<number>/<id>.json); the id is the file name.
static func _load_leaders_of_set(set_number: int) -> void:
	var dir_path: String = "res://data/leaders/%s" % set_folder_name(set_number)
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var file_names := Array(DirAccess.get_files_at(dir_path))
	file_names.sort()
	for file_name in file_names:
		if not String(file_name).ends_with(".json"):
			continue
		var id := String(file_name).trim_suffix(".json")
		if _data["leaders"].has(id):
			_errors.append(
				"líder %s: id repetido (já existe na pasta %s)"
				% [id, set_folder_name(_set_number_of_leader[id])]
			)
			continue
		var ld := _read_json(dir_path + "/" + String(file_name))
		if ld.is_empty():
			continue
		_data["leaders"][id] = ld
		_set_number_of_leader[id] = set_number


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_errors.append("%s: arquivo não encontrado" % path)
		return { }
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		_errors.append("%s: JSON inválido" % path)
		return { }
	return parsed


## Problems found while loading the catalog (empty when every card is well formed).
static func errors() -> Array[String]:
	data()
	return _errors


static func def(id: String) -> CardDef:
	data()
	if _defs.has(id):
		return _defs[id]
	# cards added to the data at runtime (test fixtures) have no cached CardDef: build a fresh one
	# each time, so later edits to their dictionary are always seen
	return CardDef.new(id, _data["cards"][id])


static func _validate_card(id: String, cd: Dictionary) -> void:
	var err := func(msg: String):
		_errors.append("carta %s: %s" % [id, msg])
	for field in ["name", "set", "type", "cost", "text"]:
		if not cd.has(field):
			err.call("falta \"%s\"" % field)
	if cd.has("set"):
		if not (cd["set"] is float or cd["set"] is int):
			err.call("\"set\" precisa ser o número do set (ex.: 2), não \"%s\"" % cd["set"])
		elif not _data.get("sets", { }).has(str(int(cd["set"]))):
			err.call(
				"set desconhecido %d (cadastre o número e o nome em \"sets\" de data/cards.json)"
				% int(cd["set"])
			)
		elif _set_number_of.has(id) and _set_number_of[id] != int(cd["set"]):
			err.call(
				"o campo \"set\" diz %d mas o arquivo está na pasta do set %d"
				% [int(cd["set"]), _set_number_of[id]]
			)
	var type: String = cd.get("type", "")
	if type not in TYPES:
		err.call("type desconhecido \"%s\"" % type)
	if type == "unit":
		if cd.has("power"):
			var raw_power: Variant = cd["power"]
			if not (raw_power is int or raw_power is float) or float(raw_power) < 1.0 or float(raw_power) != floorf(float(raw_power)):
				err.call("Poder base precisa ser um inteiro positivo")
		else:
			for field in ["atk", "hp"]:
				if not cd.has(field):
					err.call("unidade sem \"%s\"" % field)
	for e in essences_of(cd):
		if not _data["essences"].has(e):
			err.call("essência desconhecida \"%s\"" % e)
	var allowed_elements: Array = []
	var any_element_allowed := false # domain without "elements" (Neutra) accepts any
	for e in essences_of(cd):
		if _data["essences"].has(e) and _data["essences"][e].has("elements"):
			allowed_elements.append_array(_data["essences"][e]["elements"])
		else:
			any_element_allowed = true
	for element_id in elements_of(cd):
		if not _data.get("elements", { }).has(element_id):
			err.call("elemento desconhecido \"%s\"" % element_id)
		elif not any_element_allowed and not allowed_elements.has(element_id):
			err.call(
				"elemento \"%s\" não combina com o domínio da carta (veja \"elements\")"
				% element_id
			)
	for kw in cd.get("keywords", []):
		if not _data["keywords"].has(kw):
			err.call("keyword desconhecida \"%s\"" % kw)
	for s in cd.get("tribe", []):
		if not _data.get("tribe", { }).has(s):
			err.call("tribo desconhecida \"%s\"" % s)
	if cd.has("rapidez") and int(cd["rapidez"]) not in [1, 2, 3]:
		err.call("rapidez precisa ser \"rapidez:1\" a \"rapidez:3\" em keywords")
	if cd.has("critico") and int(cd["critico"]) not in [1, 2, 3, 4]:
		err.call("crítico precisa ser \"critico:1\" a \"critico:4\" em keywords")
	if cd.has("speed") and cd["speed"] not in SPEEDS:
		err.call("speed desconhecida \"%s\"" % cd["speed"])
	# Súbito: "subito" is the full cost of summoning it outside your own idle Main Phase
	# (a "subito_fixed" card pays exactly that value, so it may be below the normal cost)
	if (
		cd.has("subito")
		and (
			type != "unit"
			or (not cd.get("subito_fixed", false) and int(cd["subito"]) <= int(cd.get("cost", 0)))
		)
	):
		err.call("subito precisa ser uma unidade com custo Súbito maior que o custo normal")
	if cd.has("transform") and not _data["cards"].has(cd["transform"].get("into", "")):
		err.call("transform.into inexistente \"%s\"" % cd["transform"].get("into", ""))
	if cd.has("art_crop"):
		var crop = cd["art_crop"]
		if not crop is Dictionary:
			err.call("art_crop precisa ser um objeto {x, y, zoom}")
		else:
			for crop_key in crop:
				if crop_key not in ["x", "y", "zoom"]:
					err.call("art_crop: campo desconhecido \"%s\"" % crop_key)
			for focus_key in ["x", "y"]:
				if (
					crop.has(focus_key)
					and not (float(crop[focus_key]) >= 0.0 and float(crop[focus_key]) <= 1.0)
				):
					err.call("art_crop.%s precisa ficar entre 0 e 1" % focus_key)
			if crop.has("zoom") and float(crop["zoom"]) < 1.0:
				err.call("art_crop.zoom precisa ser pelo menos 1")
	_validate_effects(err, cd.get("effects", []))
	if cd.has("play_condition"):
		var condition = cd["play_condition"]
		var condition_specs: Array = []
		if condition is Dictionary:
			condition_specs = CompareCondition.play_condition_specs(condition)
		if condition_specs.is_empty():
			err.call(
				"play_condition precisa ser {\"compare\": ...} ou {\"all\": [{\"compare\": ...}]}"
			)
		for condition_spec in condition_specs:
			var condition_problem := CompareCondition.error_of(condition_spec)
			if condition_problem != "":
				err.call("play_condition: " + condition_problem)
	if cd.has("activated"):
		var act: Dictionary = cd["activated"]
		if not act.has("cost"):
			err.call("activated sem \"cost\"")
		if act.has("speed") and act["speed"] not in SPEEDS:
			err.call("activated.speed desconhecida \"%s\"" % act["speed"])
		if act.get("sacrifice_self", false) and (type != "artifact" or is_equipment(cd)):
			err.call("activated.sacrifice_self só pode ser usado por artefatos sem Equipar")
		if act.has("unit_life_cost") and (type != "unit" or int(act["unit_life_cost"]) <= 0):
			err.call("activated.unit_life_cost exige uma criatura e um custo positivo")
		if act.get("exhaust", false) and type != "unit":
			err.call(
				"activated.exhaust só pode ser usado por unidades; artefatos usam once_per_turn"
			)
		if act.has("sacrifice_artifacts"):
			var payment: Variant = act["sacrifice_artifacts"]
			if not payment is Dictionary or String(payment.get("card", "")).is_empty() or int(payment.get("amount", 0)) <= 0 \
					or act.has("extra_cost") or act.get("sacrifice_self", false):
				err.call("activated.sacrifice_artifacts: requer card, amount positivo e nenhum outro custo de sacrifício")
		if act.has("extra_cost"):
			var extra: Dictionary = act["extra_cost"]
			if extra.get("kind", "") != "pay_one_of":
				err.call("activated.extra_cost: tipo desconhecido")
			else:
				var options = extra.get("options", null)
				if not options is Array:
					err.call("activated.extra_cost: options precisa ser uma lista")
				else:
					var picks: Array = []
					for option in options:
						if not option is Dictionary:
							err.call(
								"activated.extra_cost: cada opção precisa ser um objeto com pick"
							)
							continue
						picks.append(option.get("pick", ""))
					for pick in picks:
						if pick not in ["hand_card", "other_ally_unit", "other_ally_unit_with_armor"] \
								or picks.count(pick) > 1:
							err.call(
								"activated.extra_cost: hand_card, other_ally_unit ou other_ally_unit_with_armor, sem repetir"
							)
					if picks.is_empty():
						err.call("activated.extra_cost: precisa de pelo menos uma opção")
		_validate_effects(err, act.get("effects", []))
	if cd.has("equip_from_field"):
		var equip_action: Dictionary = cd["equip_from_field"]
		if type != "artifact" or is_local(cd):
			err.call("equip_from_field só pode ser usado por artefatos que não sejam Locais")
		if not equip_action.has("cost"):
			err.call("equip_from_field sem \"cost\"")
		if equip_action.has("speed") and equip_action["speed"] not in SPEEDS:
			err.call("equip_from_field.speed desconhecida \"%s\"" % equip_action["speed"])
		_validate_effects(err, equip_action.get("effects", []))
	for e in cd.get("deck_effects", []):
		if e.get("action", "") not in DECK_ACTIONS:
			err.call("deck_effects: action desconhecida \"%s\"" % e.get("action", ""))
		_check_trigger_if(err, e)


static func _validate_leader(lid: String, ld: Dictionary) -> void:
	var err := func(msg: String):
		_errors.append("líder %s: %s" % [lid, msg])
	for field in ["name", "set", "incarnation", "ability"]:
		if not ld.has(field):
			err.call("falta \"%s\"" % field)
	if ld.has("set"):
		if not (ld["set"] is float or ld["set"] is int):
			err.call("\"set\" precisa ser o número do set (ex.: 2), não \"%s\"" % ld["set"])
		elif not _data.get("sets", { }).has(str(int(ld["set"]))):
			err.call(
				"set desconhecido %d (cadastre o número e o nome em \"sets\" de data/cards.json)"
				% int(ld["set"])
			)
		elif _set_number_of_leader.has(lid) and _set_number_of_leader[lid] != int(ld["set"]):
			err.call(
				"o campo \"set\" diz %d mas o arquivo está na pasta do set %d"
				% [int(ld["set"]), _set_number_of_leader[lid]]
			)
	if not _data["cards"].has(ld.get("incarnation", "")):
		err.call("incarnation inexistente \"%s\"" % ld.get("incarnation", ""))
	elif not is_incarnation_option(lid, String(ld["incarnation"])):
		err.call("incarnation precisa ser uma unidade Campeã ou Mítica com o nome do Líder")
	for e in ld.get("essences", []):
		if not _data["essences"].has(e):
			err.call("essência desconhecida \"%s\"" % e)
	var ab: Dictionary = ld.get("ability", { })
	if ab.has("trigger") and not _data["triggers"].has(ab["trigger"]):
		err.call("ability.trigger desconhecido \"%s\"" % ab["trigger"])
	if ab.has("speed") and ab["speed"] not in SPEEDS:
		err.call("ability.speed desconhecida \"%s\"" % ab["speed"])
	if ab.has("extra_cost"):
		var extra: Dictionary = ab["extra_cost"]
		if extra.get("kind", "") != "sacrifice" or extra.get("target", "") != "ally_unit":
			err.call("ability.extra_cost precisa ser um sacrifício de criatura aliada")
	if ab.has("graveyard_cost"):
		var graveyard_cost: Dictionary = ab["graveyard_cost"]
		if String(graveyard_cost.get("kind", "")) not in TYPES:
			err.call(
				"ability.graveyard_cost.kind precisa ser um tipo de carta (%s)" % ", ".join(TYPES)
			)
		if int(graveyard_cost.get("amount", 0)) < 1:
			err.call("ability.graveyard_cost.amount precisa ser >= 1")
	if ab.has("starting_hp") and (not ab.get("passive", false) or not _valid_starting_hp(ab["starting_hp"])):
		err.call("ability.starting_hp exige uma passiva e um número inteiro positivo")
	if ab.has("deckbuilding_exempt_tribes"):
		var tribes: Variant = ab["deckbuilding_exempt_tribes"]
		if not ab.get("passive", false) or not tribes is Array or tribes.is_empty():
			err.call("ability.deckbuilding_exempt_tribes exige uma passiva e uma lista de tribos")
		else:
			for tribe in tribes:
				if not _data.get("tribe", {}).has(tribe):
					err.call("tribo desconhecida na passiva de deck: %s" % str(tribe))
	if ab.has("orb_milestone"):
		var milestone: Variant = ab["orb_milestone"]
		if not ab.get("passive", false) or not milestone is Dictionary:
			err.call("ability.orb_milestone exige uma passiva e um objeto")
		else:
			var count := int(milestone.get("count", 0))
			if count < 1 or count > GameState.MAX_MANA_ORBS:
				err.call("ability.orb_milestone.count fora do limite de orbes")
			var milestone_effects: Variant = milestone.get("effects", [])
			if not milestone_effects is Array or milestone_effects.is_empty():
				err.call("ability.orb_milestone exige effects")
			else:
				_validate_effects(err, milestone_effects)
	_validate_effects(err, ab.get("effects", []))


static func _validate_effects(err: Callable, effects: Array, inside_effect_choice := false) -> void:
	# only a choose_effect sharing a trigger with another choice screen is a conflict
	var triggers_with_effect_choice: Array = []
	for entry in effects:
		if entry is Dictionary and entry.get("action", "") == "choose_effect":
			triggers_with_effect_choice.append(
				String(entry.get("trigger", entry.get("listen", "")))
			)
	for e in effects:
		if not e is Dictionary:
			err.call("efeito não é objeto: %s" % str(e))
			continue
		var action: String = e.get("action", "")
		if not EffectRegistry.is_known(action):
			err.call("action desconhecida \"%s\"" % action)
		elif (
			(
				inside_effect_choice
				or triggers_with_effect_choice.has(String(e.get("trigger", e.get("listen", ""))))
			)
			and EffectRegistry.parse(e).opens_choice()
			# This graveyard picker resumes effect_choice continuations after the required return.
			and not (inside_effect_choice and action == "summon_from" and e.get("source") == "graveyard" and e.get("required", false))
		):
			err.call("choose_effect ainda não pode ser combinado com outra tela de escolha")
		if action not in EffectRegistry.STATIC_ACTIONS:
			var target_name := String(e.get("target", EffectRegistry.DEFAULT_TARGETS.get(action, "")))
			if target_name.is_empty() and not e.has("target"):
				err.call("efeito \"%s\" sem target" % action)
			elif not TargetRegistry.is_known(target_name):
				err.call("target desconhecido \"%s\"" % target_name)
			elif action == "drain" and target_name != "enemy_leader":
				err.call("drain só aceita enemy_leader")
		if action == "drain":
			var amount = e.get("amount", 0)
			if not (amount is int or amount is float) or not is_finite(float(amount)) or amount <= 0 or floorf(amount) != amount:
				err.call("drain exige amount inteiro positivo")
		_check_trigger_if(err, e)
		for kw in e.get("keywords", []):
			if not _data["keywords"].has(kw):
				err.call("keyword desconhecida \"%s\" em efeito" % kw)
		if action == "restrict_play" or e.has("restriction"):
			var restriction_problem := PlayRestriction.error_of(
				e.get("restriction", null),
				_data["essences"],
			)
			if restriction_problem != "":
				err.call(restriction_problem)
		if (
			action in ["summon", "summon_delayed"] and e.get("card", "self") != "self"
			and not _data["cards"].has(e["card"])
		):
			err.call("summon de carta inexistente \"%s\"" % e["card"])
		if action == "summon_delayed" and not _data["cards"].get(e.get("card", ""), {}).get("token", false):
			err.call("summon_delayed precisa referenciar uma Ficha")
		if action == "summon_random":
			var domain: Variant = e.get("domain", "all")
			if not domain is String or String(domain) not in ["all", "leader"]:
				err.call("summon_random.domain precisa ser \"all\" ou \"leader\"")
			if e.has("per_graveyard"):
				var graveyard_rule: Variant = e["per_graveyard"]
				if not graveyard_rule is Dictionary:
					err.call("summon_random.per_graveyard precisa ser um objeto de filtro")
				elif graveyard_rule.has("per"):
					var group_size: Variant = graveyard_rule["per"]
					if (
						not (group_size is int or group_size is float)
						or int(group_size) < 1 or float(group_size) != int(group_size)
					):
						err.call("summon_random.per_graveyard.per precisa ser um inteiro >= 1")
			if e.has("sole_tribe") and (not e["sole_tribe"] is String or String(e["sole_tribe"]).is_empty()):
				err.call("summon_random.sole_tribe precisa nomear uma tribo")
			if e.has("exclude_name_of_card") and (not e["exclude_name_of_card"] is String or not _data["cards"].has(e["exclude_name_of_card"])):
				err.call("summon_random.exclude_name_of_card precisa referenciar uma carta existente")
			for field in ["include_tokens", "per_graveyard_spell", "as_token"]:
				if e.has(field) and not e[field] is bool:
					err.call("summon_random.%s precisa ser booleano" % field)
			if e.has("count"):
				var count: Variant = e["count"]
				if (
					not (count is int or count is float)
					or int(count) < 1 or float(count) != int(count)
				):
					err.call("summon_random.count precisa ser um inteiro >= 1")
			var valid_rarities := ["uncommon", "epic", "champion", "mythic"]
			if (
				e.has("rarity")
				and (not e["rarity"] is String or not valid_rarities.has(canonical_rarity(String(e["rarity"]))))
			):
				err.call("summon_random.rarity desconhecida")
			if e.has("rarity_any"):
				var rarities: Variant = e["rarity_any"]
				if not rarities is Array:
					err.call("summon_random.rarity_any precisa ser uma lista")
				else:
					for rarity in rarities:
						if not rarity is String or not valid_rarities.has(canonical_rarity(String(rarity))):
							err.call("summon_random.rarity_any contém uma raridade desconhecida")
							break
			for field in ["min_cost", "max_cost"]:
				if not e.has(field):
					continue
				var cost: Variant = e[field]
				if not (cost is int or cost is float) or int(cost) < 0 or float(cost) != int(cost):
					err.call("summon_random.%s precisa ser um inteiro >= 0" % field)
			if e.has("min_cost") and e.has("max_cost"):
				var min_cost: Variant = e["min_cost"]
				var max_cost: Variant = e["max_cost"]
				if (
					(min_cost is int or min_cost is float)
					and (max_cost is int or max_cost is float) and int(min_cost) > int(max_cost)
				):
					err.call("summon_random.min_cost não pode ser maior que max_cost")
		if action == "choose_effect":
			if e.has("chooser") and e["chooser"] != "opponent":
				err.call("choose_effect.chooser só aceita \"opponent\"")
			var options = e.get("options", null)
			if not options is Array or options.is_empty():
				err.call("choose_effect precisa de uma lista não vazia de opções")
			else:
				for option in options:
					if not option is Dictionary:
						err.call("choose_effect: opção precisa ser um objeto")
						continue
					if (
						not option.get("title", "") is String
						or String(option.get("title", "")).is_empty()
					):
						err.call("choose_effect: opção precisa de title")
					var option_effects = option.get("effects", null)
					if not option_effects is Array or option_effects.is_empty():
						err.call("choose_effect: opção precisa de effects não vazio")
						continue
					var chosen_specs: Array = []
					for child in option_effects:
						if (
							child is Dictionary
							and TargetRegistry.needs_choice(String(child.get("target", "")))
						):
							if not chosen_specs.has(child["target"]):
								chosen_specs.append(child["target"])
					if chosen_specs.size() > 1:
						err.call("choose_effect: opção só pode escolher um tipo de alvo")
					_validate_effects(err, option_effects, true)
		_validate_effects(err, e.get("then", []), inside_effect_choice)


static func _check_trigger_if(err: Callable, e: Dictionary) -> void:
	if e.has("trigger") and not _data["triggers"].has(e["trigger"]):
		err.call("trigger desconhecido \"%s\"" % e["trigger"])
	if e.has("listen"):
		_check_listen(err, e)
	if e.has("if"):
		var problem := ConditionRegistry.error_of(e["if"])
		if problem != "":
			err.call(problem)


## The "listen" form: {"listen": event, "scope": ..., "zones": [...] | "any", "when": {...}}.
static func _check_listen(err: Callable, e: Dictionary) -> void:
	if e.has("trigger"):
		err.call("efeito com \"listen\" não pode ter \"trigger\"")
	if e["listen"] not in GameEvent.LISTENABLE:
		err.call("listen desconhecido \"%s\"" % e["listen"])
	if e.get("scope", "any") not in Effect.SCOPES:
		err.call("scope desconhecido \"%s\"" % e["scope"])
	var zones: Variant = e.get("zones", ["board"])
	if zones is String:
		if zones != "any":
			err.call("zones texto só aceita \"any\", não \"%s\"" % zones)
	elif zones is Array:
		for zone in zones:
			if (
				zone not in TriggerBus.ZONES and zone != TriggerBus.SANCTUARY
				and zone != TriggerBus.EQUIPPED
			):
				err.call("zona desconhecida \"%s\"" % zone)
	if not e.get("when", { }) is Dictionary:
		err.call("when precisa ser um objeto")


## Old card data and filters can still be read under the current rarity ID.
static func canonical_rarity(rarity: String) -> String:
	return "uncommon" if rarity == "common" else rarity


static func rarity_in(rarity: String, allowed: Array) -> bool:
	var key := canonical_rarity(rarity)
	for value in allowed:
		if canonical_rarity(String(value)) == key:
			return true
	return false


static func card(id: String) -> Dictionary:
	return data()["cards"][id]


## Card data with a summoned instance's overrides (atk, hp, keywords, effects, text...) applied.
static func card_for(id: String, inst: Dictionary = { }) -> Dictionary:
	var cd: Dictionary = data()["cards"][id]
	var over: Dictionary = inst.get("over", { })
	if over.is_empty():
		return cd
	var m := cd.duplicate()
	m.merge(over, true)
	for field in over:
		if over[field] == null:
			m.erase(field) # a null override removes the field (a silenced unit loses its abilities)
	if bool(m.get("token", false)):
		m["cost"] = int(over.get("copied_base_cost", 0))
	return m


## A neutral targetable player plate for formats without Leaders, never a catalog Leader.
const LEADERLESS_ID := "format:player"
const LEADERLESS_DATA := {"name": "Jogador", "essences": ["neutra"], "art": "", "ability": {
	"name": "", "cost": 0, "passive": false, "effects": [],
}}

static func leader(id: String) -> Dictionary:
	return LEADERLESS_DATA if id == LEADERLESS_ID else data()["leaders"][id]


static func _valid_starting_hp(value: Variant) -> bool:
	return (value is int or value is float) and value >= 1 and value == floorf(float(value))


## Starting and maximum life before a match begins. Only an explicit Leader passive can override it.
static func leader_starting_hp(leader_data: Dictionary) -> int:
	var ability: Dictionary = leader_data.get("ability", {})
	var custom_hp: Variant = ability.get("starting_hp")
	if ability.get("passive", false) and _valid_starting_hp(custom_hp):
		return int(custom_hp)
	return DEFAULT_LEADER_HP


## True for a Leader's own champion card (cast from the Command Zone).
## Artifacts are a card type of their own; equipment is an artifact subtype.
static func is_artifact(cd: Dictionary) -> bool:
	return cd.get("type", "") == "artifact"


static func is_enchantment(cd: Dictionary) -> bool:
	return cd.get("type", "") == "enchantment"


## A unit that also counts as an artifact ("counts_as_artifact").
static func is_unit_artifact(cd: Dictionary) -> bool:
	return cd.get("type", "") == "unit" and cd.get("counts_as_artifact", false)


## True when the card counts as `wanted_type` (a unit-artifact also counts as "artifact").
static func has_type(cd: Dictionary, wanted_type: String) -> bool:
	return cd.get("type", "") == wanted_type or (wanted_type == "artifact" and is_unit_artifact(cd))


static func is_equipment(cd: Dictionary) -> bool:
	return is_artifact(cd) and cd.get("subtypes", []).has("equipment")


## "Local": an artifact that is a place on the field (Baluarte Santo); only a label.
static func is_local(cd: Dictionary) -> bool:
	return is_artifact(cd) and cd.get("subtypes", []).has("local")


## All noncreature artifacts enter play loose; they never need a creature slot.
static func is_relic(cd: Dictionary) -> bool:
	return is_artifact(cd)


static func is_leader_card(id: String) -> bool:
	for lid in data()["leaders"]:
		if is_incarnation_option(String(lid), id):
			return true
	return false


## A Leader's Encarnação is a Champion or Legendary named like the Leader, optionally followed by
## ", title" ("Voltexz, Raio Obliterador"). Other names (e.g. "Layla Veyr") can declare the
## Leader's name in an "identity" field.
static func is_incarnation_option(leader_id: String, card_id: String) -> bool:
	if not data()["leaders"].has(leader_id) or not data()["cards"].has(card_id):
		return false
	var cd: Dictionary = card(card_id)
	if (
		String(cd.get("type", "")) != "unit"
		or not ["champion", "mythic"].has(String(cd.get("rarity", "")))
	):
		return false
	var leader_name := String(data()["leaders"][leader_id].get("name", "")).strip_edges().to_lower()
	var card_name := String(cd.get("name", "")).strip_edges().to_lower()
	var declared_identity := String(cd.get("identity", "")).strip_edges().to_lower()
	return card_name == leader_name or card_name.begins_with(leader_name + ",") \
			or (declared_identity != "" and declared_identity == leader_name)


## All same-entity Encarnação choices, in display-name order. The configured default should always
## be among these; retain it as a recovery option for older/temporarily incomplete catalogs.
static func incarnation_options(leader_id: String) -> Array[String]:
	var options: Array[String] = []
	if not data()["leaders"].has(leader_id):
		return options
	for card_id in data()["cards"]:
		if is_incarnation_option(leader_id, String(card_id)):
			options.append(String(card_id))
	var default_id := String(data()["leaders"][leader_id].get("incarnation", ""))
	if options.is_empty() and data()["cards"].has(default_id):
		options.append(default_id)
	options.sort_custom(
		func(first: String, second: String) -> bool:
			return String(card(first).get("name", first)).naturalnocasecmp_to(
				String(card(second).get("name", second))
			) < 0,
	)
	return options


## A cataloged listener uses the same ID for rules, card tags and trigger announcements.
static func display_trigger_id(effect: Dictionary) -> String:
	var id := String(effect.get("display_trigger", effect.get("listen", effect.get("trigger", ""))))
	if id == "unit_entered" and effect.get("scope") == "enemy":
		id = "enemy_unit_entered"
	if id == "turn_ended" and effect.get("scope") == "enemy":
		id = "on_opp_turn_end"
	return id if data()["triggers"].has(id) else ""


static func keyword(id: String) -> Dictionary:
	return data()["keywords"][id]


## The folder under data/cards/ that holds a set's cards ("set2" for set number 2).
static func set_folder_name(set_number: int) -> String:
	return "set%d" % set_number


## The number of the set a card belongs to (0 when the card has none).
static func set_number_of(cd: Dictionary) -> int:
	return int(cd.get("set", 0))


## Full set name from the "sets" registry ("Nuliterra (2026)"); missing numbers give "Set <number>".
static func set_full_name(set_number: int) -> String:
	return String(data().get("sets", { }).get(str(set_number), { }).get(
			"name",
			"Set %d" % set_number,
		))


## A short set code made from the first three letters of its registered name.
static func set_abbreviation(set_number: int) -> String:
	return set_full_name(set_number).get_slice(" ", 0).left(3).to_upper()


## The registered set numbers, lowest first.
static func set_numbers() -> Array:
	var numbers: Array = []
	for set_key in data().get("sets", { }):
		numbers.append(int(set_key))
	numbers.sort()
	return numbers


static func essence(id: String) -> Dictionary:
	return data()["essences"][id]


## The one fixed order domains are shown in. No domain is "primary": the order in a card's JSON never
## matters, so everything that lists or colors by domain reads it through sorted_domains().
const DOMAIN_ORDER := ["furia", "fluxo", "tormenta", "devocao", "natureza", "montanha", "trevas", "neutra"]


## Position of a domain in DOMAIN_ORDER (unknown ids go last).
static func domain_rank(domain_id: String) -> int:
	var rank := DOMAIN_ORDER.find(domain_id)
	return rank if rank >= 0 else DOMAIN_ORDER.size()


## The given domain ids in DOMAIN_ORDER, as a new array.
static func sorted_domains(domain_ids: Array) -> Array:
	var sorted: Array = domain_ids.duplicate()
	sorted.sort_custom(func(first_id, second_id) -> bool:
		return domain_rank(String(first_id)) < domain_rank(String(second_id)))
	return sorted


## A card's essences in display order: "essence" is one id or an Array of ids (dual cards, e.g. natureza + trevas).
static func essences_of(cd: Dictionary) -> Array:
	var e: Variant = cd.get("essence", "neutra")
	return sorted_domains(e as Array) if e is Array else [String(e)]


## A Leader's domains in display order. A Leader keeps them under "essences" (a card uses "essence").
static func leader_essences(leader_data: Dictionary) -> Array:
	return sorted_domains(leader_data.get("essences", ["neutra"]))


static func has_essence(cd: Dictionary, id: String) -> bool:
	return essences_of(cd).has(id)


## Display name of a card's domains ("Natureza / Trevas").
static func essence_names(cd: Dictionary) -> String:
	var names: Array = []
	for id in essences_of(cd):
		names.append(essence(id).get("name", id))
	return " / ".join(names)


## Display name of a Leader's domains. essence_names() would read a Leader as neutral.
static func leader_essence_names(leader_data: Dictionary) -> String:
	var names: Array = []
	for id in leader_essences(leader_data):
		names.append(essence(id).get("name", id))
	return " / ".join(names)


static func element(id: String) -> Dictionary:
	return data()["elements"][id]


## A card's elements: "element" is one id, an Array of ids, or missing (many cards have none).
## The element carries tribal synergies and innate immunities; it does not affect deckbuilding.
static func elements_of(cd: Dictionary) -> Array:
	var e: Variant = cd.get("element", [])
	return (e as Array).duplicate() if e is Array else ([String(e)] if String(e) != "" else [])


static func has_element(cd: Dictionary, id: String) -> bool:
	return elements_of(cd).has(id)


## Display name of a card's elements ("Água / Gelo"); empty when it has none.
static func element_names(cd: Dictionary) -> String:
	var names: Array = []
	for id in elements_of(cd):
		names.append(element(id).get("name", id))
	return " / ".join(names)


## The one-line label written on the card face (tribe strip): tribe and element side by side
## ("HUMANO · GELO"). A spell or artifact has no tribe, so it shows just the element ("Gelo").
## The element is plain lettering on purpose: it must not be confused with the domain badge.
static func tribe_and_element_label(cd: Dictionary) -> String:
	var parts: Array = []
	if tribe_names(cd) != "":
		parts.append(tribe_names(cd))
	if element_names(cd) != "":
		parts.append(element_names(cd))
	return " · ".join(parts)


## Flavor text is cosmetic only, so its roll uses its own RNG and never touches the match RNG.
static var _flavor_rng := RandomNumberGenerator.new()
static var _flavor_salt := 0


## Call at the start of each match: every card then shows one fixed line for the whole match.
static func reroll_flavor() -> void:
	_flavor_salt = _flavor_rng.randi()


## "flavor" is a String or an Array of Strings; the first entry is the card's main line.
static func flavor_lines(cd: Dictionary) -> Array:
	var f: Variant = cd.get("flavor", "")
	var lines: Array = (f as Array).duplicate() if f is Array else [String(f)]
	return lines.filter(
		func(s):
			return String(s) != "",
	)


## The main line outside a match; during a match, the line picked for it ("" if the card has none).
static func flavor_for(cd: Dictionary, in_match := false) -> String:
	var lines := flavor_lines(cd)
	if lines.is_empty():
		return ""
	if not in_match or lines.size() == 1:
		return lines[0]
	return lines[hash("%s|%d" % [cd.get("name", ""), _flavor_salt]) % lines.size()]


## Display name of a card's tribe ("Humano / Dragão"), or its visual-only override.
static func tribe_names(cd: Dictionary) -> String:
	var display_label := String(cd.get("tribe_display", "")).strip_edges()
	if not display_label.is_empty():
		return display_label
	var names: Array = []
	for id in cd.get("tribe", []):
		names.append(data().get("tribe", { }).get(id, { }).get("name", id))
	return " / ".join(names)
