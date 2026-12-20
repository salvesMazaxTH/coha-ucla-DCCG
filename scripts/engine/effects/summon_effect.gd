class_name SummonEffect
extends Effect
## "summon": {"card": <id|"self">, "overrides": {atk, hp, keywords, effects, text...}}.
## "self" is the unit whose Ao Morrer is resolving. Overrides stick to the new instance.
## "count" (default 1) summons that many copies, stopping when no slot is available for a non-token (Inácio Pá-de-Cova).
## "side": "enemy" summons them for the opponent instead of the controller.

var card_id := "self"
var overrides: Dictionary = {}
var summon_count := 1
var once_per_player_per_match := false
var starting_counters := 0
var count_from := ""
var attacker_tribe := ""
var summons_for_enemy := false
var delay_turns := 1

func _read_parameters(data: Dictionary) -> void:
	delay_turns = maxi(1, int(data.get("turns", 1)))
	card_id = String(data.get("card", "self"))
	overrides = data.get("overrides", {})
	summon_count = maxi(1, int(data.get("count", 1)))
	once_per_player_per_match = bool(data.get("once_per_player_per_match", false))
	starting_counters = maxi(0, int(data.get("starting_counters", 0)))
	count_from = String(data.get("count_from", ""))
	attacker_tribe = String(data.get("attacker_tribe", ""))
	summons_for_enemy = String(data.get("side", "own")) == "enemy"

func apply(context: EffectContext, _target_uid: int) -> void:
	var game := context.game
	var summoned_id := card_id
	if summoned_id == "self":
		if context.dying_card == null:
			return
		summoned_id = context.dying_card.card_id
	# "side": "enemy" puts the copies under the opponent's control (Cortejo de Cinzas); their board limit applies
	var receiving_player: int = 1 - context.controller if summons_for_enemy else context.controller
	if action == "summon_delayed":
		if CardDB.card(summoned_id).get("token", false):
			game.schedule_token_summon(receiving_player, summoned_id, delay_turns, context)
		return
	var count := summon_count * context.other_allied_attackers(attacker_tribe) if count_from == "other_allied_attackers" else summon_count
	for _copy in count:
		if once_per_player_per_match and game.limited_creature_summons[receiving_player].has(summoned_id):
			return
		if not game.can_summon_card(receiving_player, summoned_id, overrides):
			return
		# Reserve before entry listeners. An interdicted real card still exists in the graveyard.
		if once_per_player_per_match:
			game.limited_creature_summons[receiving_player][summoned_id] = true
		var entrance_data := {}
		if starting_counters > 0:
			entrance_data = {"starting_counters": starting_counters, "counter_source": context.source_id()}
		game._summon(receiving_player, Card.new(game._uid(), summoned_id, receiving_player), false, 0, overrides, false, -1, false, false, entrance_data)
