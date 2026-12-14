class_name CompareCondition
extends Condition
## Compares a number of the game against a value:
## {"compare": {"stat": "leader_hp", "who": "enemy", "op": "<", "value": 12}}
## stat: leader_hp | momentum | unspent (Momentum left at the start of the turn) | battery | units | armor_total (sum of the real Armadura of that player's units on the board; Alvará Cassado: >= 8) | tokens (fichas on the board) | reservoir (cards in the Reservoir) | hand | deck | graveyard
##       sacrificed_units: how many units the "sacrifice" effects of this same run have killed so far (Zelador Vinicius Rangel: >= 2).
##       source_hp | source_armor | source_x: a number of the unit that carries the effect (only in a card's own "if",
##       not in a play_condition). source_x is the shared X of that card. Drex: {"stat": "source_x", "op": ">=", "value": 6} = phase 2.
## who: "self" (the effect's controller, default) or "enemy"
## "vs": "enemy" compares against the enemy's same stat (plus "value" as an offset, default 0) instead of a plain number:
## {"stat": "units", "op": ">", "vs": "enemy"} = "you have more units than the opponent" (Magni's play_condition).

const UNIT_STATS := ["source_atk", "source_hp", "source_armor", "source_x"]
const STATS := ["leader_hp", "momentum", "mana_orbs", "unspent", "battery", "units", "armor_total", "tokens", "reservoir", "hand", "deck", "graveyard", "sacrificed_units", "source_atk", "source_hp", "source_armor", "source_x", "milled_this_turn"]
const OPERATORS := ["<", "<=", "==", "!=", ">=", ">"]

var stat := ""
var who := "self"
var operator := ">="
var value := 0
var versus_enemy := false
var unit_filter: Dictionary = {}

func _init(spec: Dictionary) -> void:
	stat = String(spec.get("stat", ""))
	who = String(spec.get("who", "self"))
	operator = String(spec.get("op", ">="))
	value = int(spec.get("value", 0))
	versus_enemy = String(spec.get("vs", "")) == "enemy"
	var filter: Variant = spec.get("filter", {})
	if filter is Dictionary:
		unit_filter = filter

func check(context: EffectContext) -> bool:
	if stat in UNIT_STATS:
		return _compare(_read_source_unit_stat(context))
	if stat == "sacrificed_units":
		return _compare(context.sacrificed_count)
	return check_players(context.game, context.controller)

## The effect's own unit (the card that is reacting) read through "source_hp" (maximum Vida with every buff,
## damage not subtracted), "source_armor" (the Armadura it really has) or "source_x" (the card's shared X).
## 0 when the source is no longer on the board.
func _read_source_unit_stat(context: EffectContext) -> int:
	var unit := context.game.find_unit(context.self_uid)
	if unit == null:
		return 0
	match stat:
		"source_atk": return context.game.atk_of(unit)
		"source_hp": return unit.hp_total()
		"source_x": return context.game.shared_x_of(context.controller, context.source_id())
	return context.game.armor_of(unit)

## The same comparison without an effect context: `controller` is the player the "self" side means.
## Used by a card's play_condition, which is checked before the card is played (GameState.play_condition_met).
func check_players(game: GameState, controller: int) -> bool:
	var player_index := 1 - controller if who == "enemy" else controller
	var current := _read_stat(game, player_index)
	var target_value := value
	if versus_enemy:
		target_value += _read_stat(game, 1 - player_index)
	return _compare(current, target_value)

## `current` against `target_value` with this condition's operator.
func _compare(current: int, target_value := value) -> bool:
	match operator:
		"<": return current < target_value
		"<=": return current <= target_value
		"==": return current == target_value
		"!=": return current != target_value
		">=": return current >= target_value
		">": return current > target_value
	return false

func _read_stat(game: GameState, player_index: int) -> int:
	var player: Dictionary = game.players[player_index]
	match stat:
		"leader_hp": return int(player["leader_hp"])
		"momentum": return int(player["momentum"])
		"mana_orbs": return game.mana_orb_count(player_index)
		"unspent": return int(player["unspent"])
		"battery": return int(player["battery"])
		"units":
			if unit_filter.is_empty():
				return player["board"].size()
			var count := 0
			for unit: Card in player["board"]:
				if unit != null and CardFilter.matches_instance(unit, unit_filter):
					count += 1
			return count
		"armor_total": return _sum_armor(game, player["board"])
		"tokens": return _count_tokens(player["board"])
		"reservoir": return player["reservoir"].size()
		"hand": return player["hand"].size()
		"deck": return player["deck"].size()
		"graveyard": return player["graveyard"].size()
		"milled_this_turn": return game.cards_milled_this_turn(player_index)
	return 0

## The Armadura each unit on the board really has (temporary + permanent, with the cap), added up.
func _sum_armor(game: GameState, board: Array) -> int:
	var armor_sum := 0
	for unit in board:
		if unit != null:
			armor_sum += game.armor_of(unit)
	return armor_sum

func _count_tokens(board: Array) -> int:
	var token_count := 0
	for unit in board:
		if unit != null and bool(unit.data().get("token", false)):
			token_count += 1
	return token_count

## The compare specs of a card's play_condition: {"compare": {...}} is one, {"all": [{"compare": {...}}, ...]} is
## several that must all hold (Magni). Returns [] when the shape is wrong (the catalog check reports it).
static func play_condition_specs(play_condition: Dictionary) -> Array:
	var specs: Array = []
	if play_condition.has("compare"):
		specs.append(play_condition["compare"])
	elif play_condition.has("all") and play_condition["all"] is Array:
		for part in play_condition["all"]:
			if not part is Dictionary or not part.has("compare"):
				return []
			specs.append(part["compare"])
	return specs

## The problem with a compare spec, or "" when it is valid (checked when the catalog loads).
static func error_of(spec: Variant) -> String:
	if not spec is Dictionary:
		return "compare precisa ser um objeto"
	if String(spec.get("stat", "")) not in STATS:
		return "compare.stat desconhecido \"%s\"" % spec.get("stat", "")
	if String(spec.get("who", "self")) not in ["self", "enemy"]:
		return "compare.who desconhecido \"%s\"" % spec.get("who", "")
	if String(spec.get("op", ">=")) not in OPERATORS:
		return "compare.op desconhecido \"%s\"" % spec.get("op", "")
	if spec.has("filter") and (spec["stat"] != "units" or not spec["filter"] is Dictionary):
		return "compare.filter exige stat units e um objeto CardFilter"
	if spec.has("vs") and String(spec["vs"]) != "enemy":
		return "compare.vs desconhecido \"%s\"" % spec["vs"]
	return ""
