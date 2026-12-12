class_name ReviveEffect
extends Effect
## Returning from the graveyard, told apart by `action`:
## "revive": random unit cards (cost <= max_cost) from the controller's graveyard return to the board, `count` of them (default 1; Procissão de Finados).
##   `unit_filter` (any CardFilter key, like tribe_any or any_of) narrows which graveyard units can return.
## "revive_self" (Ao Morrer): the dying unit comes back as a new instance (so it no longer takes
##   part in the combat it died in), with base atk/hp changed by `atk`/`hp` (usually negative)
##   relative to what it had when it died. It does not return if atk or hp would reach 0.
## "revive_pick": the controller chooses a unit card (cost <= max_cost) in their graveyard and a
##   copy of it enters the board; the original stays in the graveyard (Ossuário Sem Fundo).

var max_cost := 99
var revive_count := 1
var unit_filter: Dictionary = { }
var attack_change := 0
var health_change := 0
var keeps_incarnation := false ## revive_self_delayed only: the Encarnação waits in the graveyard and returns as the Encarnação, instead of going straight back to the Santuário

func _read_parameters(data: Dictionary) -> void:
	keeps_incarnation = bool(data.get("keeps_incarnation", false))
	max_cost = int(data.get("max_cost", 99))
	revive_count = maxi(1, int(data.get("count", 1)))
	unit_filter = data.get("unit_filter", { })
	attack_change = int(data.get("atk", 0))
	health_change = int(data.get("hp", 0))

func apply(context: EffectContext, _target_uid: int) -> void:
	if action == "revive_self":
		_revive_self(context)
	elif action == "revive_self_delayed":
		_schedule_self_revive(context)
	elif action == "revive_pick":
		pass # the choice opens in open_choice, once the effect has resolved
	else:
		# each pass stops quietly when the board is full or no candidate is left
		for _revived in revive_count:
			_revive_random(context)

func _revive_random(context: EffectContext) -> void:
	var game := context.game
	var player: Dictionary = game.players[context.controller]
	if not game.has_free_slot(context.controller):
		return
	var candidates: Array = []
	for grave_card: Card in player["graveyard"]:
		var card_data := CardDB.card(grave_card.card_id)
		if card_data["type"] == "unit" and int(card_data["cost"]) <= max_cost and (unit_filter.is_empty() or CardFilter.matches(grave_card.card_id, unit_filter)):
			candidates.append(grave_card)
	if candidates.is_empty():
		return
	var pick: Card = candidates[game.rng.randi_range(0, candidates.size() - 1)]
	player["graveyard"].erase(pick)
	game.emit_event({"type": "revive", "player": context.controller, "card_id": pick.card_id})
	pick.uid = game._uid() # back on the board as a new instance
	game._summon(context.controller, pick, false, 0)

func _revive_self(context: EffectContext) -> void:
	var game := context.game
	var dying := context.dying_card
	if dying == null or dying.incarnation:
		return
	# the lasting growth is added back by enter_board, so it stays out of the overrides
	var new_attack: int = dying.atk - dying.lasting_growth_atk + attack_change
	var new_health: int = dying.hp - dying.lasting_growth_hp + health_change
	var player: Dictionary = game.players[context.controller]
	if new_attack + dying.lasting_growth_atk <= 0 or new_health + dying.lasting_growth_hp <= 0 or not (dying.is_token() or game.has_free_slot(context.controller)):
		return
	# while on the board it is not a graveyard card, so it leaves the graveyard
	player["graveyard"].erase(dying)
	var overrides: Dictionary = dying.over.duplicate()
	overrides["atk"] = new_attack
	overrides["hp"] = new_health
	game.emit_event({"type": "revive", "player": context.controller, "card_id": dying.card_id})
	dying.uid = game._uid() # a new instance: it no longer takes part in the combat it died in
	game._summon(context.controller, dying, false, 0, overrides)

func _schedule_self_revive(context: EffectContext) -> void:
	var game := context.game
	var dying := context.dying_card
	var came_from_board := true
	if context.event != null and context.event.trigger == "card_moved":
		var from_zone := String(context.event.data.get("from", ""))
		if from_zone == "graveyard":
			return # a card already waiting must not postpone its return
		dying = context.event.source
		came_from_board = from_zone == "board"
	if dying == null or dying.zone != "graveyard" or dying.pending_self_revive_half_life or (dying.incarnation and not keeps_incarnation):
		return
	var print_data := dying.data()
	var new_attack: int = (dying.atk - dying.lasting_growth_atk if came_from_board else int(print_data["atk"])) + attack_change
	var new_health: int = (dying.hp - dying.lasting_growth_hp if came_from_board else int(print_data["hp"])) + health_change
	if new_attack + dying.lasting_growth_atk <= 0 or new_health + dying.lasting_growth_hp <= 0:
		return
	dying.pending_self_revive_turn = game.turn + 1
	dying.pending_self_revive_atk = new_attack
	dying.pending_self_revive_hp = new_health

func opens_choice() -> bool:
	return action == "revive_pick"

func open_choice(context: EffectContext) -> void:
	context.game._begin_revive_pick(context.controller, max_cost, context.self_uid)
