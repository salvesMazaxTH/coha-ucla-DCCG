class_name GameEngine
extends RefCounted
## UI-free rules engine. Both players submit ordered, hidden plans; the second
## commit reveals them and resolves the full round deterministically.

const Rules := preload("res://scripts/game/game_rules.gd")
const MAX_EVENTS := 5000
const MAX_TRIGGER_RESOLUTIONS_PER_BATCH := 100

var _planning_preview_mode := false
var state: Dictionary = {}
var card_catalog: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _next_card_uid := 1
var _resolving_triggers := false
var _pending_triggers: Array[Dictionary] = []
var _pending_discard_choices: Array[Dictionary] = []

## Decks are arrays of card IDs; the catalog maps each ID to a card definition.
## starting_initiative = -1 chooses randomly; 0/1 fixes the first initiative.
func new_game(deck_a: Array, deck_b: Array, catalog: Dictionary, seed_value: int = 0, starting_initiative: int = -1) -> Dictionary:
	var validation_a := Rules.validate_deck(deck_a, catalog)
	var validation_b := Rules.validate_deck(deck_b, catalog)
	var errors: Array[String] = []
	errors.append_array(validation_a["errors"])
	errors.append_array(validation_b["errors"])
	if not errors.is_empty():
		return {"ok": false, "errors": errors, "events": []}
	if starting_initiative < -1 or starting_initiative > 1:
		return {"ok": false, "errors": ["A iniciativa inicial deve ser -1, 0 ou 1."], "events": []}

	card_catalog = catalog.duplicate(true)
	_next_card_uid = 1
	_pending_triggers.clear()
	_pending_discard_choices.clear()
	_resolving_triggers = false
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	var first_player := starting_initiative if starting_initiative >= 0 else rng.randi_range(0, 1)
	state = {
		"turn": 1,
		"phase": "setup",
		"initiative": first_player,
		"winner": -1, # -1 = none, 0/1 = player index, 2 = draw
		"players": [],
		"events": [],
	}
	_emit("game_started", {"turn": 1, "initiative": first_player, "starting_life": Rules.STARTING_LIFE})
	for player_index in range(2):
		var deck_ids: Array = deck_a if player_index == 0 else deck_b
		state["players"].append(_make_player(player_index, deck_ids))
		var player_state := _player(player_index)
		_shuffle(player_state["deck"])
		_set_player(player_index, player_state)
	for player_index in range(2):
		_draw_cards(player_index, Rules.STARTING_HAND_SIZE)
	state["phase"] = "planning"
	_emit("turn_started", {"turn": 1, "initiative": first_player})
	return {"ok": true, "errors": [], "events": state["events"].duplicate(true)}

func get_snapshot(viewer_index: int = 0) -> Dictionary:
	if state.is_empty():
		return {}
	var snapshot := state.duplicate(true)
	if not _is_player_index(viewer_index):
		return snapshot
	if state.get("phase", "") == "planning" and not _planning_preview_mode:
		snapshot = _private_sacrifice_preview(viewer_index, snapshot)
		for action in _player(viewer_index).get("plan", []):
			if String(action.get("kind", "")) == "mobility":
				var board: Array = snapshot["players"][viewer_index]["board"]
				var moving: Variant = board[int(action.from_location)][int(action.from_slot)]
				if moving != null:
					board[int(action.from_location)][int(action.from_slot)] = null
					moving["mobility_used"] = true
					board[int(action.location)][int(action.slot)] = moving
	# Preparation choices are private even when the historical event log is requested.
	var visible_events: Array = []
	for event in snapshot.get("events", []):
		var private_choice := String(event.get("type", "")) in ["action_sacrifice_chosen", "action_targets_chosen"]
		var still_secret: bool = int(event.get("turn", -1)) == int(state.get("turn", 0)) and state.get("phase", "") == "planning"
		if still_secret and String(event.get("type", "")) == "temporary_mana_gained" and int(event.get("data", {}).get("player", -1)) != viewer_index:
			continue
		if private_choice and still_secret and int(event.get("data", {}).get("player", -1)) != viewer_index:
			continue
		if String(event.get("type", "")) == "card_drawn" and int(event.get("data", {}).get("player", -1)) != viewer_index:
			event = event.duplicate(true)
			event["data"] = {"player": int(event["data"].get("player", -1))}
		visible_events.append(event)
	snapshot["events"] = visible_events
	var all_committed := true
	for player_state in snapshot.get("players", []):
		all_committed = all_committed and bool(player_state.get("committed", false))
	var players: Array = snapshot.get("players", [])
	for player_index in range(2):
		if player_index == viewer_index:
			continue
		var opponent: Dictionary = players[player_index]
		opponent["hand_count"] = opponent.get("hand", []).size()
		var hidden_hand: Array = []
		for _card in opponent.get("hand", []):
			hidden_hand.append({"hidden": true})
		opponent["hand"] = hidden_hand
		opponent["deck_count"] = opponent.get("deck", []).size()
		opponent["deck"] = []
		if not all_committed:
			var hidden_prelude_mana := 0
			for action in opponent.get("plan", []):
				if bool(action.get("creatures_only_prelude", false)):
					hidden_prelude_mana += 1
			opponent["temporary_mana"] = maxi(0, int(opponent.get("temporary_mana", 0)) - hidden_prelude_mana)
			opponent["mana"] = maxi(0, int(opponent.get("mana", 0)) - hidden_prelude_mana)
			opponent["plan"] = []
			opponent["reserved_card_uids"] = []
			opponent["reserved_mana"] = 0
		players[player_index] = opponent
	snapshot["players"] = players
	return snapshot

func mulligan_initial_hand(player_index: int) -> Dictionary:
	var event_start := _event_count()
	if state.is_empty() or state.get("phase", "") != "planning" or int(state.get("turn", 0)) != 1:
		return _operation_result(event_start, false, ["O mulligan só pode ser usado antes de jogar cartas no primeiro turno."])
	if not _is_player_index(player_index):
		return _operation_result(event_start, false, ["Jogador inválido."])
	var player_state := _player(player_index)
	if bool(player_state.get("mulligan_used", false)):
		return _operation_result(event_start, false, ["O mulligan desta partida já foi usado."])
	if bool(player_state.get("committed", false)) or not player_state.get("plan", []).is_empty():
		return _operation_result(event_start, false, ["O mulligan precisa ser usado antes de planejar ações."])
	var hand: Array = player_state.get("hand", []).duplicate()
	var redraw_count := hand.size()
	var deck: Array = player_state.get("deck", []).duplicate()
	for card in hand:
		card["zone"] = "deck"
		deck.append(card)
	player_state["hand"] = []
	player_state["deck"] = deck
	player_state["mulligan_used"] = true
	_set_player(player_index, player_state)
	_shuffle(deck)
	player_state = _player(player_index)
	player_state["deck"] = deck
	_set_player(player_index, player_state)
	_emit("mulligan_taken", {"player": player_index, "hand_size": redraw_count})
	_draw_cards(player_index, redraw_count)
	return _operation_result(event_start, true, [])

func queue_action(player_index: int, action: Dictionary) -> Dictionary:
	var event_start := _event_count()
	var errors: Array[String] = []
	if state.is_empty() or state.get("phase", "") != "planning":
		errors.append("A partida não está numa fase de planejamento.")
		return _operation_result(event_start, false, errors)
	if not _is_player_index(player_index):
		errors.append("Jogador inválido.")
		return _operation_result(event_start, false, errors)
	var player_state := _player(player_index)
	if bool(player_state.get("committed", false)):
		errors.append("O plano deste jogador já foi confirmado.")
		return _operation_result(event_start, false, errors)
	var card_uid := int(action.get("card_uid", -1))
	var hand: Array = player_state.get("hand", [])
	var hand_index := _find_card_index(hand, card_uid)
	if hand_index < 0:
		errors.append("A carta escolhida não está na mão.")
		return _operation_result(event_start, false, errors)
	if player_state.get("reserved_card_uids", []).has(card_uid):
		errors.append("A mesma carta já está em outra ação deste plano.")
		return _operation_result(event_start, false, errors)

	var card: Dictionary = hand[hand_index]
	var definition := _definition(String(card.get("card_id", "")))
	var card_type := _canonical_card_type(definition.get("type", ""))
	if card_type == "spell":
		for planned in player_state.get("plan", []):
			if bool(planned.get("creatures_only_prelude", false)):
				return _operation_result(event_start, false, ["O Prelúdio de Eletroad permite jogar apenas criaturas neste turno."])
	if card_type not in ["creature", "spell"]:
		errors.append("Tipo de carta não suportado pelo motor: %s." % String(definition.get("type", "")))
		return _operation_result(event_start, false, errors)
	var cost := get_card_cost(player_index, definition, card)
	if int(player_state.get("reserved_mana", 0)) + cost > int(player_state.get("mana", 0)):
		errors.append("Mana insuficiente para todas as ações deste plano.")
		return _operation_result(event_start, false, errors)

	var normalized_action: Dictionary = {
		"kind": "play_card",
		"card_uid": card_uid,
		"card_id": String(card.get("card_id", "")),
		"card_type": card_type,
		"cost": cost,
		"targets": [],
		"use_entry_effect": bool(action.get("use_entry_effect", true)),
	}
	if String(card.get("card_id", "")) == "eletroad" and bool(action.get("use_prelude", false)):
		if player_state.get("mana_sources", []).size() <= _player(1 - player_index).get("mana_sources", []).size():
			return _operation_result(event_start, false, ["Eletroad exige mais orbes de mana que o adversário."])
		for planned in player_state.get("plan", []):
			if String(planned.get("card_type", "")) == "spell":
				return _operation_result(event_start, false, ["Desfaça os feitiços planejados antes de usar o Prelúdio de Eletroad."])
		normalized_action["creatures_only_prelude"] = true
	var targets: Variant = action.get("targets", [])
	if typeof(targets) != TYPE_ARRAY:
		errors.append("targets deve ser uma lista de alvos.")
		return _operation_result(event_start, false, errors)
	for target in targets:
		if typeof(target) != TYPE_DICTIONARY or not _target_reference_is_valid(target):
			errors.append("Um dos alvos escolhidos não existe ou não é válido.")
			return _operation_result(event_start, false, errors)
		normalized_action["targets"].append(target.duplicate(true))
	var tax := repulsion_tax(player_index, normalized_action["targets"])
	cost += tax
	if int(player_state.get("reserved_mana", 0)) + cost > int(player_state.get("mana", 0)):
		return _operation_result(event_start, false, ["Mana insuficiente para pagar Repulsão (%d)." % tax])
	normalized_action["cost"] = cost
	normalized_action["repulsion_tax"] = tax
	var requires_missing_target := _action_requires_missing_target(definition, normalized_action)
	# Ao Entrar of a creature never blocks the plan: with no selectable enemy creature it simply fizzles.
	if requires_missing_target and card_type == "creature" and not has_selectable_enemy_unit(player_index):
		requires_missing_target = false
	var defer_target := bool(action.get("defer_target", false))
	if requires_missing_target and not defer_target:
		errors.append("Esta carta exige um alvo escolhido durante o planejamento.")
		return _operation_result(event_start, false, errors)
	if requires_missing_target and defer_target:
		normalized_action["awaiting_target"] = true
	var sacrifice_mode := get_sacrifice_mode(definition)
	var sacrifice_requested := action.has("sacrifice_uid") or bool(action.get("defer_sacrifice", false))
	if sacrifice_mode == "required" or (sacrifice_mode == "optional" and sacrifice_requested):
		var required_sacrifice_location := _sacrifice_location_for_action(action, definition)
		var sacrifice_uid := int(action.get("sacrifice_uid", -1))
		if bool(action.get("defer_sacrifice", false)):
			if not has_available_sacrifice(player_index, required_sacrifice_location):
				errors.append("Não há criatura aliada disponível para sacrificar.")
				return _operation_result(event_start, false, errors)
			normalized_action["awaiting_sacrifice"] = true
			if sacrifice_mode == "optional":
				normalized_action["sacrifice_optional"] = true
		elif not _sacrifice_target_is_available(player_index, sacrifice_uid, -1, required_sacrifice_location):
			errors.append("Escolha outra criatura aliada para sacrificar como custo.")
			return _operation_result(event_start, false, errors)
		else:
			normalized_action["sacrifice_uid"] = sacrifice_uid

	if card_type == "spell" and _requires_chosen_location(definition):
		var chosen_location := int(action.get("location", -1))
		if not _is_location_index(chosen_location):
			return _operation_result(event_start, false, ["Escolha um Local válido para este feitiço."])
		normalized_action["location"] = chosen_location
	if card_type == "creature":
		var location := int(action.get("location", -1))
		var slot := int(action.get("slot", -1))
		if not _is_location_index(location) or not _is_slot_index(slot):
			errors.append("Criaturas precisam de um local e espaço válidos.")
			return _operation_result(event_start, false, errors)
		var preview_board: Array = get_snapshot(player_index)["players"][player_index]["board"]
		if (preview_board[location][slot] != null and not _slot_has_planned_sacrifice(player_index, location, slot, int(normalized_action.get("sacrifice_uid", -1)))) or _planned_slot_is_taken(player_index, location, slot):
			errors.append("Esse espaço já está ocupado ou reservado por outra ação.")
			return _operation_result(event_start, false, errors)
		normalized_action["location"] = location
		normalized_action["slot"] = slot

	var plan: Array = player_state.get("plan", [])
	plan.append(normalized_action)
	player_state["plan"] = plan
	player_state["reserved_mana"] = int(player_state.get("reserved_mana", 0)) + cost
	var reserved_uids: Array = player_state.get("reserved_card_uids", [])
	reserved_uids.append(card_uid)
	player_state["reserved_card_uids"] = reserved_uids
	_set_player(player_index, player_state)
	if bool(normalized_action.get("creatures_only_prelude", false)):
		_gain_temporary_mana(player_index, 1, "eletroad")
	return _operation_result(event_start, true, [])

## Mobility is planned privately; the authoritative board changes at reveal.
func queue_mobility(player_index: int, uid: int, location: int, slot: int) -> Dictionary:
	var start := _event_count()
	if state.get("phase", "") != "planning" or not _is_player_index(player_index):
		return _operation_result(start, false, ["Movimentação indisponível."])
	var player := _player(player_index)
	if bool(player.get("committed", false)):
		return _operation_result(start, false, ["Mobilidade deve ser a primeira ação da preparação."])
	# Take-off/landing toggles resolve alongside Mobilidade before anything else, so they do not count as "other" actions.
	for planned in player.get("plan", []):
		if String(planned.get("kind", "")) != "flight_toggle":
			return _operation_result(start, false, ["Mobilidade deve ser a primeira ação da preparação."])
	var unit := _find_unit(uid)
	var pos := _find_unit_position(uid)
	if unit.is_empty() or pos.is_empty() or int(pos.player) != player_index:
		return _operation_result(start, false, ["Criatura inválida."])
	if not _definition_has_keyword(_definition(String(unit.get("card_id", ""))), "mobilidade") or bool(unit.get("mobility_used", false)):
		return _operation_result(start, false, ["Esta criatura não pode usar Mobilidade."])
	# Any empty slot is valid, in the same Local or in the other one.
	if not _is_location_index(location) or not _is_slot_index(slot) or _get_board_unit(player_index, location, slot) != null:
		return _operation_result(start, false, ["Escolha um espaço vazio."])
	var plan: Array = player.get("plan", [])
	plan.append({"kind": "mobility", "uid": uid, "card_id": unit.get("card_id", ""), "from_location": pos.location, "from_slot": pos.slot, "location": location, "slot": slot})
	player["plan"] = plan
	_set_player(player_index, player)
	return _operation_result(start, true, [])

## Voo: true while the creature is in the air (flag set and the card actually has the keyword).
func is_airborne(unit: Variant) -> bool:
	if typeof(unit) != TYPE_DICTIONARY or not bool(unit.get("flying", false)):
		return false
	return Rules.flight_level(_definition(String(unit.get("card_id", "")))) > 0

## Empty string when the take-off/landing can be planned, otherwise the reason (shown by the UI).
func flight_toggle_error(player_index: int, uid: int) -> String:
	if not _is_player_index(player_index) or state.get("phase", "") != "planning":
		return "Voo só pode ser alternado no planejamento."
	var player_state := _player(player_index)
	var unit := _find_unit(uid)
	if unit.is_empty() or int(unit.get("owner", -1)) != player_index or _find_unit_position(uid).is_empty():
		return "Criatura inválida."
	var level := Rules.flight_level(_definition(String(unit.get("card_id", ""))))
	if level <= 0:
		return "Esta criatura não tem Voo."
	if bool(player_state.get("committed", false)):
		return "Plano já confirmado."
	for action in player_state.get("plan", []):
		if String(action.get("kind", "")) == "flight_toggle" and int(action.get("card_uid", -1)) == uid:
			return "Esta criatura já alterna o Voo neste turno."
	if not is_airborne(unit):
		if _is_frozen(unit):
			return "Criatura Congelada não pode decolar."
		if int(player_state.get("mana", 0)) - int(player_state.get("reserved_mana", 0)) < level:
			return "Mana insuficiente para decolar."
	return ""

## Cost of the next toggle of this creature: Voo N to take off, free to land.
func flight_toggle_cost(unit: Variant) -> int:
	if typeof(unit) != TYPE_DICTIONARY or is_airborne(unit):
		return 0
	return Rules.flight_level(_definition(String(unit.get("card_id", ""))))

## Take-off/landing is planned privately and reserves its mana; the creature changes state at the reveal.
func queue_flight_toggle(player_index: int, uid: int) -> Dictionary:
	var event_start := _event_count()
	var error := flight_toggle_error(player_index, uid)
	if not error.is_empty():
		return _operation_result(event_start, false, [error])
	var player_state := _player(player_index)
	var unit := _find_unit(uid)
	var cost := flight_toggle_cost(unit)
	player_state["plan"].append({"kind": "flight_toggle", "card_uid": uid, "card_id": unit.get("card_id", ""), "card_type": "ability", "cost": cost, "takeoff": not is_airborne(unit), "targets": []})
	player_state["reserved_mana"] = int(player_state.get("reserved_mana", 0)) + cost
	_set_player(player_index, player_state)
	return _operation_result(event_start, true, [])

## Resolves the revealed take-off/landing actions of one player, in plan order. The cost is spent even
## when a frozen creature cannot take off; it is only lost to a fizzle when the creature or the mana is gone.
func _resolve_flight_toggles(owner: int, plan: Array) -> void:
	for action in plan:
		if String(action.get("kind", "")) != "flight_toggle":
			continue
		var player_state := _player(owner)
		var cost := maxi(0, int(action.get("cost", 0)))
		player_state["reserved_mana"] = maxi(0, int(player_state.get("reserved_mana", 0)) - cost)
		var uid := int(action.get("card_uid", -1))
		var unit := _find_unit(uid)
		var position := _find_unit_position(uid)
		var takeoff := bool(action.get("takeoff", true))
		if unit.is_empty() or position.is_empty() or int(position.get("player", -1)) != owner or int(player_state.get("mana", 0)) < cost or is_airborne(unit) == takeoff:
			_set_player(owner, player_state)
			_emit("action_fizzled", {"player": owner, "card_uid": uid, "card_id": action.get("card_id", ""), "reason": "flight_unavailable"})
			continue
		if cost > 0:
			_spend_mana_sources(player_state, cost)
		_set_player(owner, player_state)
		if takeoff and _is_frozen(unit):
			_emit("action_fizzled", {"player": owner, "card_uid": uid, "card_id": action.get("card_id", ""), "reason": "flight_frozen"})
			continue
		_set_flying(unit, takeoff, "toggle")

## Flips the flying flag and emits `flight_toggled`. `boards` is the state right before the flip so the replay can animate it.
func _set_flying(unit: Dictionary, flying: bool, cause: String) -> void:
	var boards := [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)]
	var position := _find_unit_position(int(unit.get("uid", -1)))
	unit["flying"] = flying
	_emit("flight_toggled", {"player": int(unit.get("owner", -1)), "uid": unit.get("uid"), "card_id": unit.get("card_id", ""), "flying": flying, "cause": cause, "location": position.get("location", -1), "slot": position.get("slot", -1), "boards": boards})

## Congelado or direct damage from an effect knocks a flyer to the ground (DoT and combat damage do not).
func _ground_unit(unit: Variant, cause: String) -> void:
	if is_airborne(unit):
		_set_flying(unit, false, cause)

func set_action_sacrifice(player_index: int, action_index: int, sacrifice_uid: int) -> Dictionary:
	var event_start := _event_count()
	if state.get("phase", "") != "planning" or not _is_player_index(player_index):
		return _operation_result(event_start, false, ["Não é possível escolher um sacrifício neste momento."])
	var player_state := _player(player_index)
	if bool(player_state.get("committed", false)):
		return _operation_result(event_start, false, ["O plano deste jogador já foi confirmado."])
	var plan: Array = player_state.get("plan", [])
	if action_index < 0 or action_index >= plan.size():
		return _operation_result(event_start, false, ["Índice de ação inválido."])
	var action: Dictionary = plan[action_index].duplicate(true)
	if not bool(action.get("awaiting_sacrifice", false)):
		return _operation_result(event_start, false, ["Esta ação não está aguardando um sacrifício."])
	var action_definition := _definition(String(action.get("card_id", "")))
	var required_location := _sacrifice_location_for_action(action, action_definition)
	if not _sacrifice_target_is_available(player_index, sacrifice_uid, action_index, required_location):
		var error := "Escolha outra criatura aliada que ainda não esteja reservada como custo."
		if required_location >= 0:
			error = "Escolha outra criatura aliada neste Local que ainda não esteja reservada como custo."
		return _operation_result(event_start, false, [error])
	action["sacrifice_uid"] = sacrifice_uid
	action.erase("awaiting_sacrifice")
	action.erase("defer_sacrifice")
	action.erase("sacrifice_optional")
	plan[action_index] = action
	player_state["plan"] = plan
	_set_player(player_index, player_state)
	_emit("action_sacrifice_chosen", {"player": player_index, "card_id": action.get("card_id", ""), "sacrifice_uid": sacrifice_uid, "action_index": action_index})
	return _operation_result(event_start, true, [])

## "required": the card cannot be played without a victim ("cost_sacrifice": true).
## "optional": the player may name a victim or play it without one ("optional_sacrifice": true).
func get_sacrifice_mode(definition: Dictionary) -> String:
	if bool(definition.get("cost_sacrifice", false)):
		return "required"
	if bool(definition.get("optional_sacrifice", false)):
		return "optional"
	return "none"

## Resolves a pending optional sacrifice by playing the card without a victim.
func skip_action_sacrifice(player_index: int, action_index: int) -> Dictionary:
	var event_start := _event_count()
	if state.get("phase", "") != "planning" or not _is_player_index(player_index):
		return _operation_result(event_start, false, ["Não é possível dispensar o sacrifício neste momento."])
	var player_state := _player(player_index)
	if bool(player_state.get("committed", false)):
		return _operation_result(event_start, false, ["O plano deste jogador já foi confirmado."])
	var plan: Array = player_state.get("plan", [])
	if action_index < 0 or action_index >= plan.size():
		return _operation_result(event_start, false, ["Índice de ação inválido."])
	var action: Dictionary = plan[action_index].duplicate(true)
	if not bool(action.get("awaiting_sacrifice", false)) or not bool(action.get("sacrifice_optional", false)):
		return _operation_result(event_start, false, ["Esta ação exige um sacrifício."])
	action.erase("awaiting_sacrifice")
	action.erase("defer_sacrifice")
	action.erase("sacrifice_optional")
	plan[action_index] = action
	player_state["plan"] = plan
	_set_player(player_index, player_state)
	return _operation_result(event_start, true, [])

func _sacrifice_location_for_action(action: Dictionary, definition: Dictionary) -> int:
	return int(action.get("location", -1)) if bool(definition.get("sacrifice_same_location", false)) else -1

func _sacrifice_target_is_available(player_index: int, sacrifice_uid: int, except_action_index: int, required_location: int = -1) -> bool:
	var unit := _find_unit(sacrifice_uid)
	if unit.is_empty() or int(unit.get("owner", -1)) != player_index:
		return false
	if required_location >= 0:
		var position := _find_unit_position(sacrifice_uid)
		if position.is_empty() or int(position.get("location", -1)) != required_location:
			return false
	for index in range(_player(player_index).get("plan", []).size()):
		if index == except_action_index:
			continue
		var queued: Dictionary = _player(player_index)["plan"][index]
		if int(queued.get("sacrifice_uid", -1)) == sacrifice_uid:
			return false
	return true

func can_sacrifice_unit(player_index: int, sacrifice_uid: int, required_location: int = -1) -> bool:
	if not _is_player_index(player_index):
		return false
	return _sacrifice_target_is_available(player_index, sacrifice_uid, -1, required_location)

func has_available_sacrifice(player_index: int, required_location: int = -1) -> bool:
	if not _is_player_index(player_index):
		return false
	var pending_choices := 0
	for action in _player(player_index).get("plan", []):
		if bool(action.get("awaiting_sacrifice", false)):
			pending_choices += 1
	var available_count := 0
	for location in range(Rules.LOCATION_ORDER.size()):
		if required_location >= 0 and location != required_location:
			continue
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var unit: Variant = _get_board_unit(player_index, location, slot)
			if unit != null and can_sacrifice_unit(player_index, int(unit.get("uid", -1)), required_location):
				available_count += 1
	return available_count > pending_choices

func unqueue_action(player_index: int, action_index: int) -> Dictionary:
	var event_start := _event_count()
	if state.get("phase", "") != "planning" or not _is_player_index(player_index):
		return _operation_result(event_start, false, ["Ação de plano inválida neste momento."])
	var player_state := _player(player_index)
	if bool(player_state.get("committed", false)):
		return _operation_result(event_start, false, ["O plano já foi confirmado."])
	var plan: Array = player_state.get("plan", [])
	if action_index < 0 or action_index >= plan.size():
		return _operation_result(event_start, false, ["Índice de ação inválido."])
	var removed: Dictionary = plan[action_index]
	if bool(removed.get("creatures_only_prelude", false)):
		var remaining_cost := int(player_state.get("reserved_mana", 0)) - int(removed.get("cost", 0))
		if remaining_cost > int(player_state.get("mana", 0)) - 1:
			return _operation_result(event_start, false, ["Desfaça primeiro as ações que dependem da mana temporária."])
		player_state["temporary_mana"] = int(player_state.get("temporary_mana", 0)) - 1
		player_state["mana"] = int(player_state.get("mana", 0)) - 1
	plan.remove_at(action_index)
	player_state["plan"] = plan
	_recalculate_reservations(player_state)
	_set_player(player_index, player_state)
	return _operation_result(event_start, true, [])

func repulsion_tax(player_index: int, targets: Array) -> int:
	var counted := {}
	var tax := 0
	for target in targets:
		if String(target.get("kind", "")) != "unit":
			continue
		var uid := int(target.get("uid", -1))
		if counted.has(uid):
			continue
		counted[uid] = true
		var unit := _find_unit(uid)
		if not unit.is_empty() and int(unit.get("owner", -1)) != player_index:
			tax += Rules.repulsion_level(_definition(String(unit.get("card_id", ""))))
	return tax

func set_action_targets(player_index: int, action_index: int, targets: Array) -> Dictionary:
	var event_start := _event_count()
	if state.get("phase", "") != "planning" or not _is_player_index(player_index):
		return _operation_result(event_start, false, ["Não é possível escolher alvos neste momento."])
	var player_state := _player(player_index)
	if bool(player_state.get("committed", false)):
		return _operation_result(event_start, false, ["O plano deste jogador já foi confirmado."])
	var plan: Array = player_state.get("plan", [])
	if action_index < 0 or action_index >= plan.size():
		return _operation_result(event_start, false, ["Índice de ação inválido."])
	var action: Dictionary = plan[action_index].duplicate(true)
	var definition := _definition(String(action.get("card_id", "")))
	var normalized_targets: Array = []
	for target in targets:
		if typeof(target) != TYPE_DICTIONARY or not _target_reference_is_valid(target):
			return _operation_result(event_start, false, ["Um dos alvos escolhidos não existe ou não é válido."])
		normalized_targets.append(target.duplicate(true))
	action["targets"] = normalized_targets
	if _action_requires_missing_target(definition, action):
		return _operation_result(event_start, false, ["A ação ainda precisa de um alvo válido."])
	var tax := repulsion_tax(player_index, normalized_targets)
	var difference := tax - int(action.get("repulsion_tax", 0))
	var reserved := int(player_state.get("reserved_mana", 0)) + difference
	if reserved > int(player_state.get("mana", 0)):
		return _operation_result(event_start, false, ["Mana insuficiente para pagar Repulsão (%d)." % tax])
	action["cost"] = int(action.get("cost", 0)) + difference
	action["repulsion_tax"] = tax
	player_state["reserved_mana"] = reserved
	action.erase("awaiting_target")
	action.erase("defer_target")
	plan[action_index] = action
	player_state["plan"] = plan
	_set_player(player_index, player_state)
	_emit("action_targets_chosen", {"player": player_index, "card_id": action.get("card_id", ""), "action_index": action_index})
	return _operation_result(event_start, true, [])

func commit_plan(player_index: int) -> Dictionary:
	var event_start := _event_count()
	if state.get("phase", "") != "planning" or not _is_player_index(player_index):
		return _operation_result(event_start, false, ["Não é possível confirmar este plano agora."])
	var player_state := _player(player_index)
	if bool(player_state.get("committed", false)):
		return _operation_result(event_start, false, ["Este plano já foi confirmado."])
	for action in player_state.get("plan", []):
		if bool(action.get("awaiting_target", false)):
			return _operation_result(event_start, false, ["Escolha o alvo pendente antes de confirmar o plano."])
		if bool(action.get("awaiting_sacrifice", false)):
			return _operation_result(event_start, false, ["Escolha a criatura aliada a sacrificar antes de confirmar o plano."])
	player_state["committed"] = true
	_set_player(player_index, player_state)
	_emit("plan_committed", {"player": player_index})
	if bool(_player(0).get("committed", false)) and bool(_player(1).get("committed", false)):
		_resolve_revealed_plans()
	return _operation_result(event_start, true, [])

func _resolve_revealed_plans() -> void:
	state["phase"] = "resolving_creatures"
	var revealed_plans: Array = [_player(0).get("plan", []).duplicate(true), _player(1).get("plan", []).duplicate(true)]
	for owner in [int(state.get("initiative", 0)), 1 - int(state.get("initiative", 0))]:
		for action in revealed_plans[owner]:
			if String(action.get("kind", "")) != "mobility":
				continue
			var pos := _find_unit_position(int(action.get("uid", -1)))
			if pos.is_empty():
				continue
			var moving: Dictionary = _get_board_unit(owner, int(pos.location), int(pos.slot))
			var boards := [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)]
			_set_board_unit(owner, int(pos.location), int(pos.slot), null)
			moving["mobility_used"] = true
			_set_board_unit(owner, int(action.location), int(action.slot), moving)
			_emit("mobility_resolved", {"player": owner, "uid": action.uid, "card_id": action.card_id, "from_location": pos.location, "from_slot": pos.slot, "location": action.location, "slot": action.slot, "boards": boards})
	_emit("plans_revealed", {"initiative": int(state.get("initiative", 0)), "plans": revealed_plans})
	# Take-offs and landings settle before sacrifices, entries and combat, initiative first.
	for owner in [int(state.get("initiative", 0)), 1 - int(state.get("initiative", 0))]:
		_resolve_flight_toggles(owner, revealed_plans[owner])
	_pay_revealed_sacrifice_costs(revealed_plans)
	# Put every planned creature from both players onto the board before any effect resolves.
	var plans: Array = _enter_creatures_simultaneously(revealed_plans)
	_flush_pending_deaths()
	state["phase"] = "resolving_actions"
	var initiative := int(state.get("initiative", 0))
	var resolved_count := 0
	for order_index in range(2):
		var selected_player: int = initiative if order_index == 0 else 1 - initiative
		var player_actions: Array = plans[selected_player]
		for queued_action in player_actions:
			if resolved_count >= 128:
				break
			_resolve_action(selected_player, queued_action)
			resolved_count += 1
		if resolved_count >= 128:
			break
	if resolved_count >= 128:
		_emit("resolution_stopped", {"reason": "action_safety_limit"})
	if _check_victory():
		return
	_resolve_combat_and_finish_round()

func _pay_revealed_sacrifice_costs(revealed_plans: Array) -> void:
	var victims: Array[Dictionary] = []
	var reserved_victims: Array[int] = []
	for player_index in range(2):
		for action in revealed_plans[player_index]:
			if not action.has("sacrifice_uid"):
				continue
			var victim_uid := int(action.get("sacrifice_uid", -1))
			var victim := _find_unit(victim_uid)
			var position := _find_unit_position(victim_uid)
			var action_definition := _definition(String(action.get("card_id", "")))
			var required_location := _sacrifice_location_for_action(action, action_definition)
			var wrong_location := required_location >= 0 and (position.is_empty() or int(position.get("location", -1)) != required_location)
			if victim.is_empty() or int(victim.get("owner", -1)) != player_index or position.is_empty() or wrong_location or reserved_victims.has(victim_uid):
				action["cost_failed"] = true
				_emit("action_fizzled", {"player": player_index, "card_id": action.get("card_id", ""), "reason": "sacrifice_unavailable"})
				continue
			reserved_victims.append(victim_uid)
			victims.append({"owner": player_index, "unit": victim.duplicate(true), "position": position, "uid": victim_uid})
			action["sacrifice_paid"] = true
			# Snapshot taken before removal so entry effects can scale with the victim (amount "sacrificed_power").
			action["sacrificed_power"] = maxi(0, _current_power(victim))
	if not victims.is_empty() and not _planning_preview_mode:
		_emit("sacrifices_revealed", {"boards": [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)], "life": [int(_player(0)["life"]), int(_player(1)["life"])], "victims": victims})
	# All costs leave the board as one batch before any planned creature enters.
	for record in victims:
		var owner := int(record["owner"])
		var position: Dictionary = record["position"]
		var unit: Dictionary = record["unit"]
		_set_board_unit(owner, int(position["location"]), int(position["slot"]), null)
		unit["zone"] = "discard"
		unit["last_location"] = int(position["location"])
		unit["last_slot"] = int(position["slot"])
		if not bool(unit.get("is_token", false)):
			var player_state := _player(owner)
			var discard: Array = player_state.get("discard", [])
			discard.append(unit)
			player_state["discard"] = discard
			_set_player(owner, player_state)
			_on_card_entered_graveyard(owner)
		else:
			unit["zone"] = "void"
		_emit("unit_died", {"player": owner, "card_id": unit.get("card_id", ""), "uid": unit.get("uid"), "location": position["location"], "slot": position["slot"], "cause": "sacrifice"})
		_queue_death_trigger(owner, unit)
		_queue_ally_death_triggers(owner, unit)

func _find_unit_position(uid: int) -> Dictionary:
	for player_index in range(2):
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(player_index, location, slot)
				if unit != null and int(unit.get("uid", -1)) == uid:
					return {"player": player_index, "location": location, "slot": slot}
	return {}

func _enter_creatures_simultaneously(revealed_plans: Array) -> Array:
	var entered_cards: Array = [{}, {}]
	var entered_events: Array[Dictionary] = []
	for player_index in range(2):
		for action in revealed_plans[player_index]:
			if String(action.get("card_type", "")) != "creature":
				continue
			if bool(action.get("cost_failed", false)):
				continue
			var card := _consume_action_card(player_index, action)
			var card_uid := int(action.get("card_uid", -1))
			if card.is_empty():
				_emit("action_fizzled", {"player": player_index, "card_uid": card_uid, "reason": "card_missing"})
				continue
			var card_id := String(card.get("card_id", ""))
			var location := int(action.get("location", -1))
			var slot := int(action.get("slot", -1))
			if _get_board_unit(player_index, location, slot) != null:
				_discard_card(player_index, card)
				_emit("action_fizzled", {"player": player_index, "card_id": card_id, "reason": "slot_became_occupied"})
				continue
			card["zone"] = "board"
			card.erase("mobility_used")
			card.erase("flying")
			card["entered_turn"] = int(state.get("turn", 1))
			_set_board_unit(player_index, location, slot, card)
			entered_cards[player_index][card_uid] = card.duplicate(true)
			entered_events.append({"player": player_index, "card_id": card_id, "uid": card_uid, "location": location, "slot": slot})
	# The board right after the simultaneous entry, so the replay can show each creature landing.
	var entered_boards := [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)]
	var entered_life := [int(_player(0)["life"]), int(_player(1)["life"])]
	for entry in entered_events:
		entry["boards"] = entered_boards
		entry["life"] = entered_life
		_emit("unit_entered", entry)

	var effect_plans: Array = [[], []]
	for player_index in range(2):
		for action in revealed_plans[player_index]:
			if String(action.get("kind", "")) == "activate" or String(action.get("card_type", "")) == "spell":
				effect_plans[player_index].append(action)
				continue
			var card_uid := int(action.get("card_uid", -1))
			if not entered_cards[player_index].has(card_uid):
				continue
			var definition := _definition(String(action.get("card_id", "")))
			var etb_effects := _card_effects(definition, ["etb", "on_enter"])
			if etb_effects.is_empty():
				continue
			var etb_action: Dictionary = action.duplicate(true)
			etb_action["_resolve_etb"] = true
			etb_action["_entered_card"] = entered_cards[player_index][card_uid].duplicate(true)
			effect_plans[player_index].append(etb_action)
	return effect_plans

func _consume_action_card(player_index: int, action: Dictionary) -> Dictionary:
	var player_state := _player(player_index)
	var card_uid := int(action.get("card_uid", -1))
	var hand: Array = player_state.get("hand", [])
	var hand_index := _find_card_index(hand, card_uid)
	if hand_index < 0:
		return {}
	var cost := int(action.get("cost", 0))
	if int(player_state.get("mana", 0)) < cost:
		return {}
	var card: Dictionary = hand.pop_at(hand_index)
	_spend_mana_sources(player_state, cost)
	player_state["hand"] = hand
	player_state["reserved_mana"] = maxi(0, int(player_state.get("reserved_mana", 0)) - cost)
	var reserved_uids: Array = player_state.get("reserved_card_uids", [])
	reserved_uids.erase(card_uid)
	player_state["reserved_card_uids"] = reserved_uids
	_set_player(player_index, player_state)
	return card

func _spend_mana_sources(player_state: Dictionary, amount: int) -> void:
	var sources: Array = player_state.get("mana_sources", []).duplicate()
	var remaining := maxi(0, amount)
	for index in range(sources.size()):
		if remaining <= 0:
			break
		if bool(sources[index]):
			sources[index] = false
			remaining -= 1
	var temporary_mana := int(player_state.get("temporary_mana", 0))
	var temporary_spent := mini(temporary_mana, remaining)
	temporary_mana -= temporary_spent
	player_state["mana_sources"] = sources
	player_state["max_mana"] = sources.size()
	player_state["temporary_mana"] = temporary_mana
	player_state["mana"] = _count_full_mana_sources(sources) + temporary_mana

func _count_full_mana_sources(sources: Array) -> int:
	var full_count := 0
	for source_is_full in sources:
		if bool(source_is_full):
			full_count += 1
	return full_count

func _resolve_action(player_index: int, action: Dictionary) -> void:
	if String(action.get("kind", "")) == "activate":
		_resolve_activation(player_index, action)
		return
	var card_uid := int(action.get("card_uid", -1))
	var card_id := String(action.get("card_id", ""))
	var definition := _definition(card_id)
	if bool(action.get("_resolve_etb", false)):
		var source_card: Dictionary = action.get("_entered_card", {})
		if source_card.is_empty():
			_emit("action_fizzled", {"player": player_index, "card_uid": card_uid, "reason": "entry_missing"})
			return
		var live_source := _find_unit(card_uid)
		if not live_source.is_empty():
			source_card = live_source
		var context := _make_effect_context(player_index, source_card, action)
		context["source_uid"] = card_uid
		context["source_card"] = source_card.duplicate(true)
		if card_id == "voltexz":
			if not bool(action.get("use_entry_effect", true)) or live_source.is_empty():
				return
		_emit("etb_resolved", {"player": player_index, "card_id": card_id, "uid": card_uid})
		_run_effect_list(_card_effects(definition, ["etb", "on_enter"]), context)
		return
	var card := _consume_action_card(player_index, action)
	if card.is_empty():
		_emit("action_fizzled", {"player": player_index, "card_uid": card_uid, "reason": "card_missing"})
		return
	var context := _make_effect_context(player_index, card, action)
	_emit("spell_resolved", {"player": player_index, "card_id": card_id, "uid": card_uid})
	_run_effect_list(_card_effects(definition, ["effects", "spell_effects"]), context)
	_apply_maestria(player_index, card)
	_discard_card(player_index, card)

func _apply_maestria(owner: int, spell: Dictionary) -> void:
	var boards_before: Array = []
	var targets: Array[Dictionary] = []
	for location in range(Rules.LOCATION_ORDER.size()):
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var unit: Variant = _get_board_unit(owner, location, slot)
			if unit == null or not _unit_has_keyword(unit, "maestria"):
				continue
			if boards_before.is_empty():
				boards_before = [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)]
			unit["temporary_power_bonus"] = int(unit.get("temporary_power_bonus", 0)) + 2
			_set_board_unit(owner, location, slot, unit)
			var power_state := get_power_breakdown(unit)
			targets.append({
				"kind": "unit",
				"uid": int(unit.get("uid", -1)),
				"amount": 2,
				"power": int(power_state["current_power"]),
				"damage_marked": int(power_state["damage_marked"]),
			})
	if targets.is_empty():
		return
	_emit("maestria_triggered", {"player": owner, "spell_card": String(spell.get("card_id", "")), "amount": 2, "targets": targets})
	_emit("effect_visual", {
		"op": "buff_power",
		"keyword": "maestria",
		"source_uid": int(spell.get("uid", -1)),
		"source_card": String(spell.get("card_id", "")),
		"owner": owner,
		"targets": targets,
		"boards": boards_before,
		"life": [int(_player(0)["life"]), int(_player(1)["life"])],
	})

func _make_player(player_index: int, deck_ids: Array) -> Dictionary:
	var deck: Array = []
	for card_id_value in deck_ids:
		deck.append(_make_card_instance(String(card_id_value), player_index))
	var empty_location: Array = [null, null, null, null]
	return {
		"index": player_index,
		"life": Rules.STARTING_LIFE,
		"max_life": Rules.STARTING_LIFE,
		"mana": Rules.STARTING_MANA_SOURCES,
		"max_mana": Rules.STARTING_MANA_SOURCES,
		"mana_sources": [true, true],
		"temporary_mana": 0,
		"pending_temporary_mana": [],
		"hand": [],
		"deck": deck,
		"discard": [],
		"board": [empty_location.duplicate(), empty_location.duplicate()],
		"plan": [],
		"reserved_mana": 0,
		"reserved_card_uids": [],
		"committed": false,
		"mulligan_used": false,
	}

func _make_card_instance(card_id: String, owner: int) -> Dictionary:
	var definition := _definition(card_id)
	var initial_statuses := {"bleeding": 0, "poison": 0, "burning": false, "frozen": false, "magic_shield": _definition_has_keyword(definition, "escudo_magico"), "shield": _definition_has_keyword(definition, "escudo")}
	var card := {
		"uid": _next_card_uid,
		"card_id": card_id,
		"owner": owner,
		"zone": "deck",
		"is_token": bool(definition.get("token", false)),
		"base_power": maxi(0, int(definition.get("power", definition.get("base_power", 0)))),
		"permanent_power_bonus": 0,
		"temporary_power_bonus": 0,
		"damage": 0,
		"damage_check_pending": false,
		"destroyed": false,
		"statuses": initial_statuses,
		"entered_turn": 0,
	}
	_next_card_uid += 1
	return card

func _shuffle(cards: Array) -> void:
	for index in range(cards.size() - 1, 0, -1):
		var other_index := rng.randi_range(0, index)
		var temporary: Variant = cards[index]
		cards[index] = cards[other_index]
		cards[other_index] = temporary

func _draw_cards(player_index: int, amount: int) -> int:
	if not _is_player_index(player_index) or amount <= 0:
		return 0
	var player_state := _player(player_index)
	var deck: Array = player_state.get("deck", [])
	var hand: Array = player_state.get("hand", [])
	var drawn := 0
	for _draw_index in range(amount):
		if deck.is_empty():
			_emit("deck_empty", {"player": player_index})
			break
		var card: Dictionary = deck.pop_back()
		card["zone"] = "hand"
		hand.append(card)
		drawn += 1
		_emit("card_drawn", {"player": player_index, "uid": int(card.get("uid", -1)), "card_id": String(card.get("card_id", "")), "phase": String(state.get("phase", ""))})
	player_state["deck"] = deck
	player_state["hand"] = hand
	_set_player(player_index, player_state)
	return drawn

func _player(player_index: int) -> Dictionary:
	if not _is_player_index(player_index):
		return {}
	var players: Array = state.get("players", [])
	return players[player_index]

func _set_player(player_index: int, player_state: Dictionary) -> void:
	if not _is_player_index(player_index):
		return
	var players: Array = state.get("players", [])
	players[player_index] = player_state
	state["players"] = players

func _find_card_index(cards: Array, card_uid: int) -> int:
	for index in range(cards.size()):
		if int(cards[index].get("uid", -1)) == card_uid:
			return index
	return -1

func _definition(card_id: String) -> Dictionary:
	var value: Variant = card_catalog.get(card_id, {})
	return value if typeof(value) == TYPE_DICTIONARY else {}

func _requires_chosen_location(definition: Dictionary) -> bool:
	for effect in _card_effects(definition, ["effects", "spell_effects"]):
		if typeof(effect) == TYPE_DICTIONARY and String(effect.get("location", "")) == "chosen":
			return true
	return false

func _effect_locations(effect: Dictionary, context: Dictionary) -> Array:
	var scope := String(effect.get("location", "all")).strip_edges().to_lower()
	var source_card: Dictionary = context.get("source_card", {})
	var source_position := _find_unit_position(int(context.get("source_uid", source_card.get("uid", -1))))
	var source_location := int(source_position.get("location", source_card.get("last_location", -1)))
	var locations: Array = []
	match scope:
		"chosen":
			var selected := int(context.get("action", {}).get("location", -1))
			if _is_location_index(selected):
				locations.append(selected)
		"all":
			for location in range(Rules.LOCATION_ORDER.size()):
				locations.append(location)
		"source":
			if _is_location_index(source_location):
				locations.append(source_location)
		"other":
			if _is_location_index(source_location):
				for location in range(Rules.LOCATION_ORDER.size()):
					if location != source_location:
						locations.append(location)
		_:
			_emit("effect_unimplemented", {"op": "effect_location", "location": scope, "source_card": _source_card_id(context)})
	return locations

func _summon_token(owner: int, card_id: String, source_card: Dictionary, effect: Dictionary, context: Dictionary) -> void:
	if not _is_player_index(owner) or card_id.is_empty():
		return
	var definition := _definition(card_id)
	if definition.is_empty() or not bool(definition.get("token", false)):
		_emit("effect_unimplemented", {"op": "summon_token", "card_id": card_id})
		return
	var controller := String(effect.get("controller", "owner")).strip_edges().to_lower()
	var token_owner := 1 - owner if controller == "opponent" else owner
	var locations := _effect_locations(effect, context)
	if locations.is_empty():
		_emit("token_summon_failed", {"player": owner, "card_id": card_id, "reason": "location_unavailable", "source_card": String(source_card.get("card_id", ""))})
		return
	var summoned_count := _place_tokens(owner, token_owner, card_id, source_card, effect, locations, int(context.get("source_uid", source_card.get("uid", -1))))
	if summoned_count == 0 and not bool(effect.get("fill_empty_slots", false)):
		_emit("token_summon_failed", {"player": token_owner, "card_id": card_id, "reason": "locations_full", "locations": locations, "source_card": String(source_card.get("card_id", ""))})

## Coloca fichas nos espaços vazios dos locais dados e devolve quantas entraram.
## Padrão: menor espaço vazio; `"slot": "random"` sorteia (rng da partida) entre todos os vazios dos locais;
## `fill_empty_slots` preenche todos.
func _place_tokens(owner: int, token_owner: int, card_id: String, source_card: Dictionary, effect: Dictionary, locations: Array, source_uid: int) -> int:
	var source_position := _find_unit_position(source_uid)
	var open_positions: Array[Dictionary] = []
	for location_value in locations:
		var location := int(location_value)
		for slot in range(Rules.SLOTS_PER_LOCATION):
			if _get_board_unit(token_owner, location, slot) == null:
				open_positions.append({"location": location, "slot": slot})
	if open_positions.is_empty():
		return 0
	var fill_empty_slots := bool(effect.get("fill_empty_slots", false))
	if not fill_empty_slots:
		var chosen := open_positions[0]
		if String(effect.get("slot", "")).strip_edges().to_lower() == "random":
			chosen = open_positions[rng.randi_range(0, open_positions.size() - 1)]
		open_positions = [chosen]
	for position in open_positions:
		var token := _make_card_instance(card_id, token_owner)
		token["zone"] = "board"
		token["entered_turn"] = int(state.get("turn", 0))
		_set_board_unit(token_owner, int(position["location"]), int(position["slot"]), token)
		_emit("unit_entered", {"player": token_owner, "card_id": card_id, "uid": token.get("uid"), "location": int(position["location"]), "slot": int(position["slot"]), "token": true,
			"source_card": String(source_card.get("card_id", "")), "source_uid": source_uid,
			"source_player": int(source_position.get("player", source_card.get("owner", owner))),
			"source_location": int(source_position.get("location", source_card.get("last_location", -1))),
			"source_slot": int(source_position.get("slot", source_card.get("last_slot", -1)))})
	return open_positions.size()

## Agenda `summon_token_delayed`: a ficha entra no início de um turno futuro (`turns`, mínimo 1),
## nos locais resolvidos agora (a fonte pode já ter morrido).
func _schedule_delayed_summon(context: Dictionary, effect: Dictionary) -> void:
	var owner := int(context.get("owner", -1))
	var card_id := String(effect.get("card_id", ""))
	var definition := _definition(card_id)
	if not _is_player_index(owner) or definition.is_empty() or not bool(definition.get("token", false)):
		_emit("effect_unimplemented", {"op": "summon_token_delayed", "card_id": card_id})
		return
	var locations := _effect_locations(effect, context)
	if locations.is_empty():
		_emit("token_summon_failed", {"player": owner, "card_id": card_id, "reason": "location_unavailable", "source_card": _source_card_id(context)})
		return
	var source_card: Dictionary = context.get("source_card", {})
	var due_turn := int(state.get("turn", 1)) + maxi(1, int(effect.get("turns", 1)))
	var player_state := _player(owner)
	var summons: Array = player_state.get("scheduled_summons", [])
	summons.append({
		"card_id": card_id,
		"due_turn": due_turn,
		"locations": locations,
		"effect": effect.duplicate(true),
		"source_card": source_card.duplicate(true),
		"source_uid": int(context.get("source_uid", source_card.get("uid", -1))),
	})
	player_state["scheduled_summons"] = summons
	_set_player(owner, player_state)
	_emit("delayed_summon_scheduled", {"player": owner, "card_id": card_id, "due_turn": due_turn, "locations": locations, "source_card": _source_card_id(context)})

## Resolve as invocações agendadas vencidas; chamado no início do turno, depois de `turn_started`.
func _resolve_scheduled_summons() -> void:
	for player_index in range(2):
		var player_state := _player(player_index)
		var pending: Array = player_state.get("scheduled_summons", [])
		if pending.is_empty():
			continue
		var remaining: Array = []
		var due: Array = []
		for scheduled in pending:
			if int(scheduled.get("due_turn", 999999)) > int(state.get("turn", 1)):
				remaining.append(scheduled)
			else:
				due.append(scheduled)
		player_state["scheduled_summons"] = remaining
		_set_player(player_index, player_state)
		for scheduled in due:
			var effect: Dictionary = scheduled.get("effect", {})
			var controller := String(effect.get("controller", "owner")).strip_edges().to_lower()
			var token_owner := 1 - player_index if controller == "opponent" else player_index
			var card_id := String(scheduled.get("card_id", ""))
			var source_card: Dictionary = scheduled.get("source_card", {})
			var placed := _place_tokens(player_index, token_owner, card_id, source_card, effect, scheduled.get("locations", []), int(scheduled.get("source_uid", -1)))
			if placed == 0:
				_emit("delayed_summon_fizzled", {"player": player_index, "card_id": card_id, "reason": "no_open_slot", "source_card": String(source_card.get("card_id", ""))})

func _canonical_card_type(card_type: Variant) -> String:
	return Rules.canonical_card_type(card_type)

func _is_player_index(player_index: int) -> bool:
	return player_index >= 0 and player_index < 2

func _is_location_index(location: int) -> bool:
	return location >= 0 and location < Rules.LOCATION_ORDER.size()

func _is_slot_index(slot: int) -> bool:
	return slot >= 0 and slot < Rules.SLOTS_PER_LOCATION

func _get_board_unit(player_index: int, location: int, slot: int) -> Variant:
	if not _is_player_index(player_index) or not _is_location_index(location) or not _is_slot_index(slot):
		return null
	var board: Array = _player(player_index).get("board", [])
	var lane: Array = board[location]
	return lane[slot]

func _set_board_unit(player_index: int, location: int, slot: int, unit: Variant) -> void:
	if not _is_player_index(player_index) or not _is_location_index(location) or not _is_slot_index(slot):
		return
	var player_state := _player(player_index)
	var board: Array = player_state.get("board", [])
	var lane: Array = board[location]
	lane[slot] = unit
	board[location] = lane
	player_state["board"] = board
	_set_player(player_index, player_state)

func _find_unit(card_uid: int) -> Dictionary:
	for player_index in range(2):
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(player_index, location, slot)
				if unit != null and int(unit.get("uid", -1)) == card_uid:
					return unit
	return {}

func _target_reference_is_valid(target: Dictionary) -> bool:
	var kind := String(target.get("kind", ""))
	if kind == "unit":
		return not _find_unit(int(target.get("uid", -1))).is_empty()
	if kind == "player":
		return _is_player_index(int(target.get("index", -1)))
	return false

func _planned_slot_is_taken(player_index: int, location: int, slot: int) -> bool:
	for action in _player(player_index).get("plan", []):
		if String(action.get("card_type", "")) == "creature" \
				and int(action.get("location", -1)) == location \
				and int(action.get("slot", -1)) == slot:
			return true
	return false

func _recalculate_reservations(player_state: Dictionary) -> void:
	var mana := 0
	var card_uids: Array = []
	for action in player_state.get("plan", []):
		mana += int(action.get("cost", 0))
		card_uids.append(int(action.get("card_uid", -1)))
	player_state["reserved_mana"] = mana
	player_state["reserved_card_uids"] = card_uids

## True when the opponent of `player_index` controls at least one creature that can be chosen as a
## target (Salvaguarda creatures cannot be chosen).
func has_selectable_enemy_unit(player_index: int) -> bool:
	if not _is_player_index(player_index):
		return false
	var enemy := 1 - player_index
	for location in range(Rules.LOCATION_ORDER.size()):
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var unit: Variant = _get_board_unit(enemy, location, slot)
			if unit != null and not _unit_has_keyword(unit, "salvaguarda"):
				return true
	return false

func _action_requires_missing_target(definition: Dictionary, action: Dictionary) -> bool:
	var target_count: int = action.get("targets", []).size()
	var effect_groups: Array = []
	for key in ["etb", "on_enter", "effects", "spell_effects"]:
		var effects: Variant = definition.get(key, [])
		if typeof(effects) == TYPE_ARRAY:
			effect_groups.append_array(effects)
	for effect in effect_groups:
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		var operation := String(effect.get("op", effect.get("type", ""))).to_lower()
		var target_spec := String(effect.get("target", ""))
		var needs_target := operation in ["damage", "deal_damage", "damage_unit", "heal", "heal_unit", "destroy", "destroy_unit", "add_status", "apply_status", "remove_status", "cleanse_status", "buff_power", "modify_power"]
		if not effect.has("target") and not needs_target:
			continue
		if target_spec not in ["chosen", "selected"] and effect.has("target"):
			continue
		var target_index := int(effect.get("target_index", 0))
		if target_index < 0 or target_index >= target_count:
			return true
	return false

func _card_effects(definition: Dictionary, candidate_keys: Array) -> Array:
	for key in candidate_keys:
		var effects: Variant = definition.get(String(key), null)
		if typeof(effects) == TYPE_ARRAY:
			return effects
	return []

func _make_effect_context(owner: int, source_card: Dictionary, action: Dictionary) -> Dictionary:
	return {
		"owner": owner,
		"opponent": 1 - owner,
		"source_uid": int(source_card.get("uid", -1)),
		"source_card": source_card.duplicate(true),
		"targets": action.get("targets", []).duplicate(true),
		"action": action.duplicate(true),
	}

func _run_effect_list(effects: Array, context: Dictionary) -> void:
	_apply_effect_list_body(effects, context)
	_flush_pending_deaths()

func _apply_effect_list_body(effects: Array, context: Dictionary) -> void:
	for effect in effects:
		if typeof(effect) == TYPE_DICTIONARY:
			_apply_effect(effect, context)

func _apply_effect(effect: Dictionary, context: Dictionary) -> void:
	if not _effect_condition_met(effect, context):
		return
	var operation := String(effect.get("op", effect.get("type", ""))).strip_edges().to_lower()
	var default_target := "chosen"
	if operation in ["draw", "draw_cards", "heal_player"] and not effect.has("target"):
		default_target = "friendly_player"
	elif operation == "damage_player" and not effect.has("target"):
		default_target = "enemy_player"
	if operation == "discard_hand_pick":
		_queue_discard_choice(int(context.get("owner", 0)), _source_card_id(context))
		return
	if operation == "summon_token":
		_summon_token(int(context.get("owner", 0)), String(effect.get("card_id", "")), context.get("source_card", {}), effect, context)
		_emit("effect_resolved", {"op": operation, "source_card": _source_card_id(context)})
		return
	if operation == "summon_token_delayed":
		_schedule_delayed_summon(context, effect)
		_emit("effect_resolved", {"op": operation, "source_card": _source_card_id(context)})
		return
	var targets := _resolve_effect_targets(effect, context, default_target)
	var effect_locations := _effect_locations(effect, context)
	var allowed_targets: Array = []
	for target in targets:
		if typeof(target) != TYPE_DICTIONARY:
			continue
		if String(target.get("kind", "")) == "unit":
			var target_position := _find_unit_position(int(target.get("uid", -1)))
			if not target_position.is_empty() and not effect_locations.has(int(target_position.get("location", -1))):
				continue
		if _targeted_effect_is_blocked(effect, context, target):
			continue
		allowed_targets.append(target)
	var random_count := maxi(0, int(effect.get("random_count", 0)))
	while random_count > 0 and allowed_targets.size() > random_count:
		allowed_targets.remove_at(rng.randi_range(0, allowed_targets.size() - 1))
	targets = allowed_targets
	var visual_status := Rules.normalize_status_name(String(effect.get("status", ""))) if operation in ["add_status", "apply_status"] else ""
	var visual_status_before := {}
	var visual_ops := ["add_status", "apply_status", "damage", "deal_damage", "damage_unit", "damage_player", "heal", "heal_unit", "heal_player", "buff_power", "modify_power"]
	var visual_before: Array = []
	var visual_life: Array = []
	var visual_amounts: Array = []
	if operation in visual_ops and not targets.is_empty() and String(state.get("phase", "")) in ["resolving_actions", "turn_start", "combat"] and not _planning_preview_mode:
		visual_before = [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)]
		visual_life = [int(_player(0)["life"]), int(_player(1)["life"])]
		for target in targets:
			visual_amounts.append(_resolve_effect_amount(effect, context, target) if visual_status.is_empty() else 0)
			if not visual_status.is_empty() and String(target.get("kind", "")) == "unit":
				var uid := int(target.get("uid", -1))
				visual_status_before[uid] = _find_unit(uid).get("statuses", {}).get(visual_status, 0)
	match operation:
		"damage", "deal_damage", "damage_unit":
			for target in targets:
				_damage_target(target, _resolve_effect_amount(effect, context, target), context)
		"damage_player":
			for target in targets:
				if String(target.get("kind", "")) == "player":
					_damage_target(target, _resolve_effect_amount(effect, context, target), context)
		"heal", "heal_unit", "heal_player":
			for target in targets:
				_heal_target(target, _resolve_effect_amount(effect, context, target))
		"destroy", "destroy_unit":
			for target in targets:
				if String(target.get("kind", "")) == "unit":
					var unit := _find_unit(int(target.get("uid", -1)))
					if not unit.is_empty() and not _unit_has_keyword(unit, "indestrutivel"):
						unit["destroyed"] = true
		"banish", "banish_unit", "banish_units":
			for target in targets:
				if String(target.get("kind", "")) != "unit":
					continue
				var uid := int(target.get("uid", -1))
				var unit := _find_unit(uid)
				var position := _find_unit_position(uid)
				if unit.is_empty() or position.is_empty():
					continue
				_set_board_unit(int(position["player"]), int(position["location"]), int(position["slot"]), null)
				unit["zone"] = "banished"
				var owner_state := _player(int(position["player"]))
				var banished: Array = owner_state.get("banished", [])
				banished.append(unit)
				owner_state["banished"] = banished
				_set_player(int(position["player"]), owner_state)
				_emit("unit_banished", {"player": int(position["player"]), "uid": uid, "card_id": unit.get("card_id", ""), "location": position["location"]})
		"add_status", "apply_status":
			for target in targets:
				_add_status(target, String(effect.get("status", "")), maxi(1, int(effect.get("stacks", effect.get("amount", 1)))))
		"remove_status", "cleanse_status":
			for target in targets:
				_remove_status(target, String(effect.get("status", "")), maxi(1, int(effect.get("stacks", effect.get("amount", 999999)))))
		"buff_power", "modify_power":
			for target in targets:
				if String(target.get("kind", "")) == "unit":
					var unit := _find_unit(int(target.get("uid", -1)))
					if not unit.is_empty():
						var amount := _resolve_effect_amount(effect, context, target)
						if String(effect.get("duration", "turn")) == "permanent":
							unit["permanent_power_bonus"] = int(unit.get("permanent_power_bonus", 0)) + amount
						else:
							unit["temporary_power_bonus"] = int(unit.get("temporary_power_bonus", 0)) + amount
		"draw", "draw_cards":
			for target in targets:
				var player_target := int(target.get("index", context.get("owner", 0)))
				_draw_cards(player_target, maxi(0, _resolve_effect_amount(effect, context, target)))
		"gain_empty_mana_source", "gain_empty_mana_sources":
			_gain_empty_mana_sources(int(context.get("owner", 0)), maxi(0, int(effect.get("amount", 1))), _source_card_id(context))
		"gain_temporary_mana":
			_gain_temporary_mana(int(context.get("owner", 0)), maxi(0, int(effect.get("amount", 1))), _source_card_id(context))
		"gain_temporary_mana_next_turn":
			_schedule_temporary_mana(int(context.get("owner", 0)), maxi(0, int(effect.get("amount", 1))), _source_card_id(context))
		"voltexz_charge":
			_resolve_voltexz(int(context.get("owner", 0)), context.get("source_card", {}), effect, context)
		"revive_self_delayed":
			_schedule_delayed_return(context, maxi(1, int(effect.get("turns", 1))), effect)
		_:
			_emit("effect_unimplemented", {"op": operation, "source_card": _source_card_id(context)})
	if not visual_before.is_empty():
		var visual_targets: Array = []
		for index in targets.size():
			var target: Dictionary = targets[index]
			var entry: Dictionary = target.duplicate(true)
			if operation in ["add_status", "apply_status"] and (visual_status.is_empty() or String(entry.get("kind", "")) != "unit"):
				continue
			entry["amount"] = int(visual_amounts[index])
			if String(entry.get("kind", "")) == "unit":
				var affected := _find_unit(int(entry.get("uid", -1)))
				if not visual_status.is_empty():
					var statuses: Dictionary = affected.get("statuses", {})
					if statuses.get(visual_status, 0) == visual_status_before.get(int(entry.get("uid", -1)), 0):
						continue
					entry["statuses"] = statuses.duplicate(true)
				if not affected.is_empty():
					entry["power"] = _current_power(affected)
					entry["damage_marked"] = int(affected.get("damage", 0))
			else:
				var player_index := int(entry.get("index", -1))
				if _is_player_index(player_index):
					entry["life"] = int(_player(player_index).get("life", 0))
			visual_targets.append(entry)
		if not visual_targets.is_empty():
			_emit("effect_visual", {"status": visual_status, "op": operation, "source_uid": int(context.get("source_uid", -1)), "source_card": _source_card_id(context), "owner": int(context.get("owner", 0)), "targets": visual_targets, "boards": visual_before, "life": visual_life})
	if not operation.is_empty():
		_emit("effect_resolved", {"op": operation, "source_card": _source_card_id(context)})

func _targeted_effect_is_blocked(effect: Dictionary, context: Dictionary, target: Dictionary) -> bool:
	if String(target.get("kind", "")) != "unit" or not _effect_selects_a_specific_unit(effect):
		return false
	var unit := _find_unit(int(target.get("uid", -1)))
	if unit.is_empty() or int(unit.get("owner", -1)) == int(context.get("owner", -2)):
		return false
	var source_id := _source_card_id(context)
	# One cast is blocked as a whole: later effects of the same card on a unit it already failed to
	# target stay blocked, without consuming another Escudo Mágico or repeating the event.
	var blocked_uids: Array = context.get("blocked_uids", [])
	if blocked_uids.has(int(unit.get("uid", -1))):
		return true
	if _unit_has_keyword(unit, "salvaguarda"):
		_emit("safeguard_blocked", {"uid": unit.get("uid"), "card_id": unit.get("card_id"), "source_card": source_id})
		blocked_uids.append(int(unit.get("uid", -1)))
		context["blocked_uids"] = blocked_uids
		return true
	var statuses: Dictionary = unit.get("statuses", {}).duplicate(true)
	if bool(statuses.get("magic_shield", false)):
		statuses["magic_shield"] = false
		unit["statuses"] = statuses
		_emit("magic_shield_blocked", {"uid": unit.get("uid"), "card_id": unit.get("card_id"), "source_card": source_id})
		blocked_uids.append(int(unit.get("uid", -1)))
		context["blocked_uids"] = blocked_uids
		return true
	return false

func _effect_selects_a_specific_unit(effect: Dictionary) -> bool:
	if not effect.has("target"):
		return true
	var target_spec: Variant = effect.get("target")
	if typeof(target_spec) == TYPE_DICTIONARY:
		return String(target_spec.get("kind", "")) == "unit"
	return String(target_spec).strip_edges().to_lower() in ["chosen", "selected"]

func _effect_condition_met(effect: Dictionary, context: Dictionary) -> bool:
	var condition: Variant = effect.get("condition", {})
	if typeof(condition) != TYPE_DICTIONARY or condition.is_empty():
		return true
	var owner := int(context.get("owner", 0))
	var own_sources: Array = _player(owner).get("mana_sources", [])
	var opponent_sources: Array = _player(1 - owner).get("mana_sources", [])
	if condition.has("sacrificed"):
		# Entry effects that only happen when the optional sacrifice was actually paid.
		var action: Variant = context.get("action", {})
		var paid := typeof(action) == TYPE_DICTIONARY and bool(action.get("sacrifice_paid", false))
		if paid != bool(condition.get("sacrificed", true)):
			return false
		if condition.size() == 1:
			return true
	var meets_any_condition := false
	if condition.has("own_sources_at_most"):
		meets_any_condition = own_sources.size() <= int(condition.get("own_sources_at_most", 0))
	if bool(condition.get("own_sources_at_most_opponent", false)):
		meets_any_condition = own_sources.size() <= opponent_sources.size()
	if bool(condition.get("or_if_behind", false)):
		meets_any_condition = meets_any_condition or own_sources.size() < opponent_sources.size()
	if condition.has("own_mana_at_least"):
		meets_any_condition = meets_any_condition or int(_player(owner).get("mana", 0)) >= int(condition.get("own_mana_at_least", 0))
	return meets_any_condition

func _gain_empty_mana_sources(player_index: int, amount: int, source_card_id: String) -> void:
	if not _is_player_index(player_index) or amount <= 0:
		return
	var player_state := _player(player_index)
	var sources: Array = player_state.get("mana_sources", []).duplicate()
	var added := mini(amount, maxi(0, Rules.MAX_MANA - sources.size()))
	for _source_index in range(added):
		sources.append(false)
	player_state["mana_sources"] = sources
	player_state["max_mana"] = sources.size()
	player_state["mana"] = _count_full_mana_sources(sources) + int(player_state.get("temporary_mana", 0))
	_set_player(player_index, player_state)
	if added > 0:
		_emit("mana_sources_gained", {"player": player_index, "amount": added, "source_card": source_card_id, "total": sources.size(), "filled": player_state["mana"]})

func _gain_temporary_mana(player_index: int, amount: int, source_card_id: String) -> void:
	if not _is_player_index(player_index) or amount <= 0:
		return
	var player_state := _player(player_index)
	player_state["temporary_mana"] = int(player_state.get("temporary_mana", 0)) + amount
	player_state["mana"] = int(player_state.get("mana", 0)) + amount
	_set_player(player_index, player_state)
	_emit("temporary_mana_gained", {"player":player_index, "amount":amount, "source_card":source_card_id})

func _schedule_temporary_mana(player_index: int, amount: int, source_card_id: String) -> void:
	if not _is_player_index(player_index) or amount <= 0:
		return
	var player_state := _player(player_index)
	var pending: Array = player_state.get("pending_temporary_mana", []).duplicate(true)
	pending.append({"amount": amount, "source_card": source_card_id})
	player_state["pending_temporary_mana"] = pending
	_set_player(player_index, player_state)
	_emit("temporary_mana_scheduled", {"player": player_index, "amount": amount, "source_card": source_card_id})

func _resolve_effect_targets(effect: Dictionary, context: Dictionary, default_target: String = "chosen") -> Array:
	var resolved: Array = []
	var target_spec: Variant = effect.get("target", default_target)
	if typeof(target_spec) == TYPE_DICTIONARY:
		if _target_reference_is_valid(target_spec):
			resolved.append(target_spec.duplicate(true))
		return resolved
	var target_name := String(target_spec)
	var owner := int(context.get("owner", 0))
	match target_name:
		"chosen", "selected":
			var chosen: Array = context.get("targets", [])
			var target_index := int(effect.get("target_index", 0))
			if target_index >= 0 and target_index < chosen.size() and _target_reference_is_valid(chosen[target_index]):
				resolved.append(chosen[target_index])
		"source", "self":
			var source_uid := int(context.get("source_uid", -1))
			if not _find_unit(source_uid).is_empty():
				resolved.append({"kind": "unit", "uid": source_uid})
		"friendly_player", "owner":
			resolved.append({"kind": "player", "index": owner})
		"enemy_player", "opponent":
			resolved.append({"kind": "player", "index": 1 - owner})
		"all_units", "all_friendly_units", "all_enemy_units", "friendly_units", "enemy_units", "other_friendly_units", "enemy_units_here", "other_friendly_units_here":
			var owner_filter := -1
			if target_name in ["all_friendly_units", "friendly_units", "other_friendly_units", "other_friendly_units_here"]:
				owner_filter = owner
			elif target_name in ["all_enemy_units", "enemy_units"]:
				owner_filter = 1 - owner
			elif target_name == "enemy_units_here":
				owner_filter = 1 - owner
			var source_uid := int(context.get("source_uid", -1))
			var exclude_source := target_name in ["other_friendly_units", "other_friendly_units_here"]
			for location_value in _effect_locations(effect, context):
				var location := int(location_value)
				for player_index in range(2):
					if owner_filter >= 0 and player_index != owner_filter:
						continue
					for slot in range(Rules.SLOTS_PER_LOCATION):
						var unit: Variant = _get_board_unit(player_index, location, slot)
						if unit != null and (not exclude_source or int(unit.get("uid", -1)) != source_uid):
							resolved.append({"kind": "unit", "uid": int(unit.get("uid", -1))})
	return resolved

func _resolve_effect_amount(effect: Dictionary, context: Dictionary, target: Dictionary) -> int:
	var amount: Variant = effect.get("amount", effect.get("value", 0))
	# "amount_if_status": {"status": "frozen", "amount": 4} replaces the amount while the target unit has that status.
	var conditional: Variant = effect.get("amount_if_status", null)
	if typeof(conditional) == TYPE_DICTIONARY and String(target.get("kind", "")) == "unit":
		var conditional_unit := _find_unit(int(target.get("uid", -1)))
		if not conditional_unit.is_empty() and bool(conditional_unit.get("statuses", {}).get(Rules.normalize_status_name(String(conditional.get("status", ""))), false)):
			amount = conditional.get("amount", amount)
	# "amount_if_player": 4 replaces the amount when the chosen target is a player instead of a unit.
	if effect.has("amount_if_player") and String(target.get("kind", "")) == "player":
		amount = effect.get("amount_if_player", amount)
	if typeof(amount) == TYPE_INT or typeof(amount) == TYPE_FLOAT:
		return int(amount)
	var mode := String(amount)
	var source: Dictionary = context.get("source_card", {})
	var source_power := _current_power(source) if not source.is_empty() else 0
	var source_max_power := _maximum_power(source) if not source.is_empty() else 0
	var target_unit := _find_unit(int(target.get("uid", -1))) if String(target.get("kind", "")) == "unit" else {}
	var target_power := _current_power(target_unit) if not target_unit.is_empty() else 0
	match mode:
		"source_power":
			return source_power
		"source_max_power":
			return source_max_power
		"half_source_power":
			return floori(float(source_power) / 2.0)
		"half_source_max_power":
			return floori(float(source_max_power) / 2.0)
		"target_power":
			return target_power
		"half_target_power":
			return floori(float(target_power) / 2.0)
		"source_power_plus_one":
			return source_power + 1
		"sacrificed_power":
			var action: Variant = context.get("action", {})
			return int(action.get("sacrificed_power", 0)) if typeof(action) == TYPE_DICTIONARY else 0
		_:
			return 0

func _source_card_id(context: Dictionary) -> String:
	var source: Variant = context.get("source_card", {})
	if typeof(source) == TYPE_DICTIONARY:
		return String(source.get("card_id", ""))
	return ""

func _damage_target(target: Dictionary, amount: int, context: Dictionary) -> void:
	if amount <= 0:
		return
	var kind := String(target.get("kind", ""))
	if kind == "unit":
		var unit := _find_unit(int(target.get("uid", -1)))
		if unit.is_empty():
			return
		if _damage_taken(unit, amount) > 0 and _consume_shield(unit, _source_card_id(context)):
			return
		var damage_dealt := mini(_damage_taken(unit, amount), maxi(0, _current_power(unit)))
		var applied := _mark_damage(unit, amount)
		if applied <= 0:
			return
		# Voo: direct damage from a spell or effect knocks the creature to the ground (combat does not).
		_ground_unit(unit, "damage")
		var source: Dictionary = context.get("source_card", {})
		if _unit_has_keyword(source, "toque_letal") and not _unit_has_keyword(unit, "indestrutivel"):
			unit["destroyed"] = true
			_emit("deathtouch_applied", {"source_uid": int(source.get("uid", -1)), "source_card": _source_card_id(context), "target_uid": int(unit.get("uid", -1))})
		_emit("unit_damaged", {"uid": unit.get("uid"), "card_id": unit.get("card_id"), "amount": applied, "power": _current_power(unit), "source": _source_card_id(context)})
		_apply_lifesteal(context, damage_dealt)
	elif kind == "player":
		var player_index := int(target.get("index", -1))
		if not _is_player_index(player_index):
			return
		var player_state := _player(player_index)
		var previous_life := int(player_state.get("life", 0))
		var damage_dealt := amount
		player_state["life"] = previous_life - amount
		_set_player(player_index, player_state)
		_emit("player_damaged", {"player": player_index, "amount": amount, "life": player_state["life"], "source": _source_card_id(context)})
		_apply_lifesteal(context, damage_dealt)

## Amount of incoming damage the unit would actually receive (Indestrutível receives none).
func _damage_taken(unit: Dictionary, amount: int) -> int:
	if amount <= 0 or unit.is_empty() or _unit_has_keyword(unit, "indestrutivel"):
		return 0
	return amount

## Escudo: absorbs the next instance of combat or effect damage the unit would take, then breaks.
## Status ticks do not go through here, so they neither hit nor consume it.
func _has_shield(unit: Dictionary) -> bool:
	return not unit.is_empty() and bool(unit.get("statuses", {}).get("shield", false))

func _consume_shield(unit: Dictionary, source: String) -> bool:
	if not _has_shield(unit):
		return false
	var statuses: Dictionary = unit.get("statuses", {}).duplicate(true)
	statuses["shield"] = false
	unit["statuses"] = statuses
	_emit("shield_blocked", {"uid": unit.get("uid"), "card_id": unit.get("card_id"), "source_card": source})
	return true

## Single entry point for marking damage on a creature. Marked damage persists across turns
## until healed or the creature leaves the board. Returns the damage actually marked.
func _mark_damage(unit: Dictionary, amount: int) -> int:
	var applied := _damage_taken(unit, amount)
	if applied > 0:
		unit["damage"] = int(unit.get("damage", 0)) + applied
		unit["damage_check_pending"] = true
	return applied

func _apply_lifesteal(context: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var source: Variant = context.get("source_card", {})
	if typeof(source) != TYPE_DICTIONARY or not _unit_has_keyword(source, "roubo_de_vida"):
		return
	var owner := int(source.get("owner", context.get("owner", -1)))
	if not _is_player_index(owner):
		return
	var player_state := _player(owner)
	var previous_life := int(player_state.get("life", 0))
	var restored := mini(amount, maxi(0, _player_max_life(player_state) - previous_life))
	if restored <= 0:
		return
	player_state["life"] = previous_life + restored
	_set_player(owner, player_state)
	_emit("lifesteal_healed", {"player": owner, "amount": restored, "life": player_state["life"], "source": _source_card_id(context)})

func _heal_target(target: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var kind := String(target.get("kind", ""))
	if kind == "unit":
		var unit := _find_unit(int(target.get("uid", -1)))
		if unit.is_empty():
			return
		var old_damage := int(unit.get("damage", 0))
		unit["damage"] = maxi(0, old_damage - amount)
		_emit("unit_healed", {"uid": unit.get("uid"), "amount": old_damage - int(unit["damage"]), "power": _current_power(unit)})
	elif kind == "player":
		var player_index := int(target.get("index", -1))
		if not _is_player_index(player_index):
			return
		var player_state := _player(player_index)
		var previous_life := int(player_state.get("life", 0))
		var restored := mini(amount, maxi(0, _player_max_life(player_state) - previous_life))
		if restored <= 0:
			return
		player_state["life"] = previous_life + restored
		_set_player(player_index, player_state)
		_emit("player_healed", {"player": player_index, "amount": restored, "life": player_state["life"]})

func _player_max_life(player_state: Dictionary) -> int:
	return maxi(0, int(player_state.get("max_life", Rules.STARTING_LIFE)))

func _add_status(target: Dictionary, status_name: String, stacks: int) -> void:
	if String(target.get("kind", "")) != "unit":
		return
	var unit := _find_unit(int(target.get("uid", -1)))
	if unit.is_empty():
		return
	var status := Rules.normalize_status_name(status_name)
	if status.is_empty():
		return
	if status not in ["bleeding", "poison", "burning", "frozen"]:
		_emit("status_unimplemented", {"uid": unit.get("uid"), "status": status})
		return
	if _unit_is_immune(unit, status):
		return
	var statuses: Dictionary = unit.get("statuses", {}).duplicate(true)
	if status == "frozen":
		# Boolean and lasts only until this turn's combat ends; a unit already dying is not frozen.
		if _current_power(unit) <= 0 or _is_frozen(unit):
			return
		statuses["frozen"] = true
	elif status == "burning":
		statuses["burning"] = true
	elif status in ["bleeding", "poison"]:
		statuses[status] = int(statuses.get(status, 0)) + maxi(1, stacks)
	else:
		statuses[status] = int(statuses.get(status, 0)) + maxi(1, stacks)
	unit["statuses"] = statuses
	if status == "frozen":
		_ground_unit(unit, "frozen")
		# The freeze thaws before the replay runs, so the event carries boards that still show it.
		_emit("status_applied", {"uid": unit.get("uid"), "status": status, "stacks": 1, "boards": [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)]})
		return
	_emit("status_applied", {"uid": unit.get("uid"), "status": status, "stacks": statuses.get(status, 1)})

func _remove_status(target: Dictionary, status_name: String, stacks: int) -> void:
	if String(target.get("kind", "")) != "unit":
		return
	var unit := _find_unit(int(target.get("uid", -1)))
	if unit.is_empty():
		return
	var status := Rules.normalize_status_name(status_name)
	if status.is_empty():
		return
	if status not in ["bleeding", "poison", "burning", "frozen"]:
		_emit("status_unimplemented", {"uid": unit.get("uid"), "status": status})
		return
	var statuses: Dictionary = unit.get("statuses", {}).duplicate(true)
	if status in ["burning", "frozen"]:
		statuses[status] = false
	elif statuses.has(status) and typeof(statuses[status]) in [TYPE_INT, TYPE_FLOAT]:
		statuses[status] = maxi(0, int(statuses[status]) - maxi(1, stacks))
	else:
		statuses.erase(status)
	unit["statuses"] = statuses
	_emit("status_removed", {"uid": unit.get("uid"), "status": status})

func _is_frozen(unit: Dictionary) -> bool:
	return bool(unit.get("statuses", {}).get("frozen", false))

func _unit_is_immune(unit: Dictionary, status: String) -> bool:
	var definition := _definition(String(unit.get("card_id", "")))
	var immunities: Variant = definition.get("status_immunities", definition.get("immune_statuses", []))
	if typeof(immunities) != TYPE_ARRAY:
		return false
	for immunity in immunities:
		if Rules.normalize_status_name(String(immunity)) == status:
			return true
	return false

func _current_power(unit: Dictionary) -> int:
	return int(get_power_breakdown(unit)["current_power"])

func _would_die_from_damage(unit: Dictionary, amount: int) -> bool:
	if amount <= 0 or _unit_has_keyword(unit, "indestrutivel"):
		return false
	var breakdown := get_power_breakdown(unit)
	return int(breakdown["current_power"]) - amount <= 0 and int(breakdown["damage_marked"]) + amount > 0

func _combat_hit_is_lethal(attacker: Dictionary, defender: Dictionary, amount: int) -> bool:
	if _would_die_from_damage(defender, amount):
		return true
	return amount > 0 and _unit_has_keyword(attacker, "toque_letal") and not _unit_has_keyword(defender, "indestrutivel")

func _unit_rapidez(unit: Dictionary) -> int:
	var definition := _definition(String(unit.get("card_id", "")))
	var statuses: Dictionary = unit.get("statuses", {})
	if int(unit.get("frozen", statuses.get("frozen", 0))) > 0 or int(unit.get("stunned", statuses.get("stunned", 0))) > 0:
		return 0
	var value := maxi(int(definition.get("rapidez", 0)), int(unit.get("rapidez", 0)))
	var keywords: Variant = definition.get("keywords", [])
	if typeof(keywords) == TYPE_ARRAY:
		for keyword in keywords:
			var text := String(keyword).strip_edges().to_lower()
			if text.begins_with("rapidez"):
				var amount_text := text.trim_prefix("rapidez").strip_edges().trim_prefix(":").strip_edges()
				if amount_text.is_valid_int():
					value = maxi(value, int(amount_text))
	value = maxi(value, int(unit.get("rapidez_until_next_turn", 0)))
	value += int(unit.get("temp_rapidez", 0))
	return clampi(value, 0, 3)

func _maximum_power(unit: Dictionary) -> int:
	return int(get_power_breakdown(unit)["maximum_power"])

func get_power_breakdown(unit: Dictionary) -> Dictionary:
	var breakdown := _power_breakdown_without_conditional_bonus(unit)
	var conditional_bonus := _conditional_power_bonus(unit)
	breakdown["maximum_power"] = int(breakdown["maximum_power"]) + conditional_bonus
	breakdown["current_power"] = int(breakdown["current_power"]) + conditional_bonus
	breakdown["conditional_power_bonus"] = conditional_bonus
	return breakdown

func _power_breakdown_without_conditional_bonus(unit: Dictionary) -> Dictionary:
	var definition := _definition(String(unit.get("card_id", "")))
	var owner := int(unit.get("owner", -1))
	var graveyard_power := _own_graveyard_creature_count(owner) * int(definition.get("power_per_own_graveyard_creature", 0))
	var maximum_power := int(unit.get("base_power", 0)) \
		+ int(unit.get("permanent_power_bonus", 0)) \
		+ int(unit.get("temporary_power_bonus", 0)) \
		+ graveyard_power
	var damage_marked := maxi(0, int(unit.get("damage", 0)))
	return {
		"damage_marked": damage_marked,
		"maximum_power": maximum_power,
		"current_power": maximum_power - damage_marked,
		"graveyard_power": graveyard_power,
	}

func _conditional_power_bonus(unit: Dictionary) -> int:
	var definition := _definition(String(unit.get("card_id", "")))
	var condition: Variant = definition.get("conditional_power_bonus", {})
	if typeof(condition) != TYPE_DICTIONARY or condition.is_empty():
		return 0
	var threshold := int(condition.get("ally_power_at_least", 0))
	var amount := int(condition.get("amount", 0))
	var owner := int(unit.get("owner", -1))
	if threshold <= 0 or amount == 0 or not _is_player_index(owner):
		return 0
	var source_position := _find_unit_position(int(unit.get("uid", -1)))
	if source_position.is_empty():
		return 0
	var locations: Array[int] = []
	var scope := String(condition.get("location", "all"))
	if scope == "source":
		locations.append(int(source_position.get("location", -1)))
	else:
		for location in range(Rules.LOCATION_ORDER.size()):
			if scope != "other" or source_position.is_empty() or location != int(source_position.get("location", -1)):
				locations.append(location)
	for location in locations:
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var ally: Variant = _get_board_unit(owner, location, slot)
			if ally == null or int(ally.get("uid", -1)) == int(unit.get("uid", -1)):
				continue
			var ally_power := int(_power_breakdown_without_conditional_bonus(ally)["current_power"])
			if ally_power >= threshold:
				return amount
	return 0

func _own_graveyard_creature_count(player_index: int) -> int:
	if not _is_player_index(player_index):
		return 0
	var count := 0
	for card in _player(player_index).get("discard", []):
		var definition := _definition(String(card.get("card_id", "")))
		if _canonical_card_type(definition.get("type", "")) == "creature":
			count += 1
	return count

func _discard_card(player_index: int, card: Dictionary) -> void:
	var player_state := _player(player_index)
	var discard: Array = player_state.get("discard", [])
	card["zone"] = "discard"
	discard.append(card)
	player_state["discard"] = discard
	_set_player(player_index, player_state)
	_on_card_entered_graveyard(player_index)

func _on_card_entered_graveyard(owner: int) -> void:
	if not _is_player_index(owner):
		return
	var player_state := _player(owner)
	var zones := ["deck", "hand", "discard"]
	for zone_name in zones:
		var cards: Array = player_state.get(zone_name, [])
		for index in range(cards.size()):
			var card: Dictionary = cards[index]
			var amount := int(_definition(String(card.get("card_id", ""))).get("cost_reduction_per_own_card_to_graveyard", 0))
			if amount <= 0:
				continue
			card["graveyard_cost_reduction"] = int(card.get("graveyard_cost_reduction", 0)) + amount
			cards[index] = card
		player_state[zone_name] = cards
	var board: Array = player_state.get("board", [])
	for location in range(board.size()):
		var lane: Array = board[location]
		for slot in range(lane.size()):
			var unit: Variant = lane[slot]
			if typeof(unit) != TYPE_DICTIONARY:
				continue
			var amount := int(_definition(String(unit.get("card_id", ""))).get("cost_reduction_per_own_card_to_graveyard", 0))
			if amount <= 0:
				continue
			unit["graveyard_cost_reduction"] = int(unit.get("graveyard_cost_reduction", 0)) + amount
			lane[slot] = unit
		board[location] = lane
	player_state["board"] = board
	_set_player(owner, player_state)

func _flush_pending_deaths() -> void:
	_collect_pending_deaths()
	if _resolving_triggers:
		return
	_resolving_triggers = true
	var resolved := 0
	while not _pending_triggers.is_empty() and resolved < MAX_TRIGGER_RESOLUTIONS_PER_BATCH:
		var trigger: Dictionary = _pending_triggers.pop_front()
		_emit("death_trigger_resolving", {"player": trigger.get("owner", -1), "card_id": trigger.get("card_id", "")})
		_apply_effect_list_body(trigger.get("effects", []), trigger.get("context", {}))
		_collect_pending_deaths()
		resolved += 1
	if not _pending_triggers.is_empty():
		_pending_triggers.clear()
		_emit("resolution_stopped", {"reason": "death_trigger_safety_limit"})
	_resolving_triggers = false

func _collect_pending_deaths() -> void:
	var initiative := int(state.get("initiative", 0))
	var deaths: Array[Dictionary] = []
	for player_index in [initiative, 1 - initiative]:
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(player_index, location, slot)
				if unit == null:
					continue
				var power_state := get_power_breakdown(unit)
				var took_damage_since_last_check := bool(unit.get("damage_check_pending", false))
				unit["damage_check_pending"] = false
				_set_board_unit(player_index, location, slot, unit)
				var dead_from_damage := took_damage_since_last_check and int(power_state["damage_marked"]) > 0 and int(power_state["current_power"]) <= 0
				if _unit_has_keyword(unit, "indestrutivel") or (not bool(unit.get("destroyed", false)) and not dead_from_damage):
					continue
				deaths.append({"player": player_index, "location": location, "slot": slot, "unit": unit})
	for record in deaths:
		var player_index := int(record["player"])
		var location := int(record["location"])
		var slot := int(record["slot"])
		var dead_card: Dictionary = record["unit"]
		_set_board_unit(player_index, location, slot, null)
		dead_card["zone"] = "discard"
		dead_card["last_location"] = location
		dead_card["last_slot"] = slot
		if not bool(dead_card.get("is_token", false)):
			var player_state := _player(player_index)
			var discard: Array = player_state.get("discard", [])
			discard.append(dead_card)
			player_state["discard"] = discard
			_set_player(player_index, player_state)
			_on_card_entered_graveyard(player_index)
		else:
			dead_card["zone"] = "void"
		_emit("unit_died", {"player": player_index, "card_id": dead_card.get("card_id", ""), "uid": dead_card.get("uid"), "location": location, "slot": slot})
		_queue_death_trigger(player_index, dead_card)
		_queue_ally_death_triggers(player_index, dead_card)

func _queue_death_trigger(player_index: int, dead_card: Dictionary) -> void:
	var definition := _definition(String(dead_card.get("card_id", "")))
	var death_effects := _card_effects(definition, ["on_death", "death_effects"])
	if death_effects.is_empty():
		return
	var context := _make_effect_context(player_index, dead_card, {"targets": []})
	context["source_card"] = dead_card.duplicate(true)
	_pending_triggers.append({"owner": player_index, "card_id": dead_card.get("card_id", ""), "effects": death_effects, "context": context})

func _schedule_delayed_return(context: Dictionary, turns: int, effect: Dictionary) -> void:
	var source: Dictionary = context.get("source_card", {}).duplicate(true)
	var owner := int(context.get("owner", -1))
	var uid := int(source.get("uid", -1))
	if not _is_player_index(owner) or uid < 0:
		return
	var player_state := _player(owner)
	var returns: Array = player_state.get("scheduled_returns", [])
	for existing in returns:
		if int(existing.get("uid", -2)) == uid:
			return
	returns.append({
		"uid": uid,
		"due_turn": int(state.get("turn", 1)) + turns,
		"location": int(source.get("last_location", 0)),
		"preferred_slot": int(source.get("last_slot", 0)),
		"random_anywhere": bool(effect.get("random_anywhere", false)),
	})
	player_state["scheduled_returns"] = returns
	_set_player(owner, player_state)
	_emit("delayed_return_scheduled", {"player": owner, "uid": uid, "card_id": source.get("card_id", ""), "due_turn": int(state.get("turn", 1)) + turns})

func _resolve_scheduled_returns() -> void:
	for player_index in range(2):
		var player_state := _player(player_index)
		var pending: Array = player_state.get("scheduled_returns", [])
		var remaining: Array = []
		for scheduled in pending:
			if int(scheduled.get("due_turn", 999999)) > int(state.get("turn", 1)):
				remaining.append(scheduled)
				continue
			var discard: Array = player_state.get("discard", [])
			var card_index := _find_card_index(discard, int(scheduled.get("uid", -1)))
			if card_index < 0:
				_emit("delayed_return_fizzled", {"player": player_index, "uid": scheduled.get("uid", -1), "reason": "card_missing"})
				continue
			var return_position: Dictionary = {}
			if bool(scheduled.get("random_anywhere", false)):
				return_position = _pick_random_open_slot(player_index)
			else:
				var return_location := int(scheduled.get("location", 0))
				var return_slot := _find_return_slot(player_index, return_location, int(scheduled.get("preferred_slot", -1)))
				if return_slot >= 0:
					return_position = {"location": return_location, "slot": return_slot}
			if return_position.is_empty():
				_emit("delayed_return_fizzled", {"player": player_index, "uid": scheduled.get("uid", -1), "reason": "no_open_slot"})
				continue
			var location := int(return_position["location"])
			var slot := int(return_position["slot"])
			var card: Dictionary = discard.pop_at(card_index)
			card["zone"] = "board"
			card.erase("mobility_used")
			card["damage"] = 0
			card["damage_check_pending"] = false
			card["destroyed"] = false
			card["permanent_power_bonus"] = 0
			card["temporary_power_bonus"] = 0
			card["activation_used"] = false
			card.erase("flying")
			card["entered_turn"] = int(state.get("turn", 1))
			var definition := _definition(String(card.get("card_id", "")))
			card["statuses"] = {"bleeding": 0, "poison": 0, "burning": false, "frozen": false, "magic_shield": _definition_has_keyword(definition, "escudo_magico"), "shield": _definition_has_keyword(definition, "escudo")}
			player_state["discard"] = discard
			_set_player(player_index, player_state)
			_set_board_unit(player_index, location, slot, card)
			_emit("unit_returned", {"player": player_index, "uid": card.get("uid", -1), "card_id": card.get("card_id", ""), "location": location, "slot": slot})
		player_state = _player(player_index)
		player_state["scheduled_returns"] = remaining
		_set_player(player_index, player_state)

func _find_return_slot(player_index: int, location: int, preferred_slot: int) -> int:
	if not _is_location_index(location):
		return -1
	if _is_slot_index(preferred_slot) and _get_board_unit(player_index, location, preferred_slot) == null:
		return preferred_slot
	for slot in range(Rules.SLOTS_PER_LOCATION):
		if _get_board_unit(player_index, location, slot) == null:
			return slot
	return -1

func _pick_random_open_slot(player_index: int) -> Dictionary:
	var open_slots: Array[Dictionary] = []
	for location in range(Rules.LOCATION_ORDER.size()):
		for slot in range(Rules.SLOTS_PER_LOCATION):
			if _get_board_unit(player_index, location, slot) == null:
				open_slots.append({"location": location, "slot": slot})
	if open_slots.is_empty():
		return {}
	return open_slots[rng.randi_range(0, open_slots.size() - 1)]

func _resolve_combat_and_finish_round() -> void:
	state["phase"] = "combat"
	_emit("combat_started", {"turn": state.get("turn", 1)})
	for location in range(Rules.LOCATION_ORDER.size()):
		_resolve_location_combat(location)
		if _check_victory():
			return
	_resolve_turn_end_triggers()
	_expire_temporary_power_bonuses()
	_thaw_all_units()
	if _check_victory():
		return
	_resolve_scheduled_returns()
	_enforce_hand_size_limit()
	_begin_next_turn()

func _enforce_hand_size_limit() -> void:
	for player_index in range(2):
		var player_state := _player(player_index)
		var hand: Array = player_state.get("hand", [])
		while hand.size() > Rules.MAX_HAND_SIZE:
			var card: Dictionary = hand.pop_back()
			player_state["hand"] = hand
			_set_player(player_index, player_state)
			_discard_card(player_index, card)
			_emit("card_discarded", {"player": player_index, "card_id": card.get("card_id", ""), "uid": card.get("uid", -1), "source_card": "hand_size_limit"})
			player_state = _player(player_index)
			hand = player_state.get("hand", [])

func _resolve_location_combat(location: int) -> void:
	_emit("location_combat_started", {"turn": int(state.get("turn", 1)), "location": location, "name": Rules.LOCATION_ORDER[location], "life": [int(_player(0)["life"]), int(_player(1)["life"])], "boards": [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)]})
	var clashes: Array[Dictionary] = []
	for slot in range(Rules.SLOTS_PER_LOCATION):
		var first_unit: Variant = _get_board_unit(0, location, slot)
		var second_unit: Variant = _get_board_unit(1, location, slot)
		for entry in [[0, first_unit], [1, second_unit]]:
			var recent_unit: Variant = entry[1]
			if recent_unit != null and not can_fight_in_current_combat(recent_unit):
				_emit("unit_combat_skipped", {"player": int(entry[0]), "uid": recent_unit.get("uid", -1), "card_id": recent_unit.get("card_id", ""), "location": location, "slot": slot})
		if first_unit == null or second_unit == null:
			continue
		if not can_fight_in_current_combat(first_unit) or not can_fight_in_current_combat(second_unit):
			continue
		# Voo: air and ground never clash; both columns count as open (see the face-damage loop).
		if is_airborne(first_unit) != is_airborne(second_unit):
			continue
		clashes.append({
			"first_uid": int(first_unit.get("uid", -1)),
			"second_uid": int(second_unit.get("uid", -1)),
			"slot": slot,
			"provoked": false,
		})
	_apply_provocation_to_clashes(location, clashes)

	var incoming_damage: Array[Dictionary] = [{}, {}]
	var deathtouch_targets: Dictionary = {}
	var life_healing: Array[int] = [0, 0]
	# Apresentação apenas: quanto do Roubo de Vida de cada jogador veio de cada coluna (slot -> quantidade).
	var lifesteal_columns: Array[Dictionary] = [{}, {}]
	for clash in clashes:
		var first_unit := _find_unit(int(clash.get("first_uid", -1)))
		var second_unit := _find_unit(int(clash.get("second_uid", -1)))
		if first_unit.is_empty() or second_unit.is_empty():
			continue
		var first_uid := int(first_unit.get("uid", -1))
		var second_uid := int(second_unit.get("uid", -1))
		var first_owner := int(first_unit.get("owner", 0))
		var second_owner := int(second_unit.get("owner", 1))
		var first_power := _current_power(first_unit)
		var second_power := _current_power(second_unit)
		var first_rapidez := _unit_rapidez(first_unit)
		var second_rapidez := _unit_rapidez(second_unit)
		# Damage each unit actually takes: Indestrutível prevents it before it is marked and
		# Escudo absorbs the whole hit. *_hit is the damage that would land without the Escudo.
		var first_shield := _has_shield(first_unit)
		var second_shield := _has_shield(second_unit)
		# Congelado: the unit still takes damage but deals none this combat.
		var first_attack := 0 if _is_frozen(first_unit) else maxi(0, first_power)
		var second_attack := 0 if _is_frozen(second_unit) else maxi(0, second_power)
		var first_hit := _damage_taken(second_unit, first_attack)
		var second_hit := _damage_taken(first_unit, second_attack)
		var first_damage := 0 if second_shield else first_hit
		var second_damage := 0 if first_shield else second_hit
		var first_strike_uid := -1
		var retaliation_uid := -1
		if first_rapidez > second_rapidez:
			first_strike_uid = first_uid
			second_hit = _damage_taken(first_unit, maxi(0, second_attack - first_damage))
			if not _combat_hit_is_lethal(first_unit, second_unit, first_damage):
				retaliation_uid = second_uid
			else:
				second_hit = 0
			second_damage = 0 if first_shield else second_hit
		elif second_rapidez > first_rapidez:
			first_strike_uid = second_uid
			first_hit = _damage_taken(second_unit, maxi(0, first_attack - second_damage))
			if not _combat_hit_is_lethal(second_unit, first_unit, second_damage):
				retaliation_uid = first_uid
			else:
				first_hit = 0
			first_damage = 0 if second_shield else first_hit
		var first_blocked := first_shield and second_hit > 0
		var second_blocked := second_shield and first_hit > 0
		incoming_damage[first_owner][first_uid] = int(incoming_damage[first_owner].get(first_uid, 0)) + second_damage
		incoming_damage[second_owner][second_uid] = int(incoming_damage[second_owner].get(second_uid, 0)) + first_damage
		if second_damage > 0 and _unit_has_keyword(second_unit, "toque_letal"):
			deathtouch_targets[first_uid] = true
		if first_damage > 0 and _unit_has_keyword(first_unit, "toque_letal"):
			deathtouch_targets[second_uid] = true
		if _unit_has_keyword(first_unit, "roubo_de_vida"):
			var first_drain := mini(first_damage, maxi(0, second_power))
			life_healing[first_owner] += first_drain
			_add_lifesteal_column(lifesteal_columns[first_owner], int(clash.get("slot", -1)), first_drain)
		if _unit_has_keyword(second_unit, "roubo_de_vida"):
			var second_drain := mini(second_damage, maxi(0, first_power))
			life_healing[second_owner] += second_drain
			_add_lifesteal_column(lifesteal_columns[second_owner], int(clash.get("target_slot", clash.get("slot", -1))), second_drain)
		var player_0_power := first_power if first_owner == 0 else second_power
		var player_1_power := first_power if first_owner == 1 else second_power
		_emit("clash", {
			"first_uid": first_uid,
			"second_uid": second_uid,
			"location": location,
			"slot": int(clash.get("slot", -1)),
			"target_slot": int(clash.get("target_slot", clash.get("slot", -1))),
			"player_0_power": player_0_power,
			"player_1_power": player_1_power,
			"first_damage": first_damage,
			"second_damage": second_damage,
			"provoked": bool(clash.get("provoked", false)),
			"first_strike_uid": first_strike_uid,
			"retaliation_uid": retaliation_uid,
			"first_rapidez": first_rapidez,
			"second_rapidez": second_rapidez,
			"first_blocked": first_blocked,
			"second_blocked": second_blocked,
		})
		if first_blocked:
			_consume_shield(first_unit, "combat")
		if second_blocked:
			_consume_shield(second_unit, "combat")
	for player_index in range(2):
		for unit_uid in incoming_damage[player_index]:
			var unit := _find_unit(int(unit_uid))
			var applied := _mark_damage(unit, int(incoming_damage[player_index][unit_uid]))
			if applied > 0:
				if deathtouch_targets.has(int(unit_uid)) and not _unit_has_keyword(unit, "indestrutivel"):
					unit["destroyed"] = true
					_emit("deathtouch_applied", {"target_uid": int(unit_uid)})
				_emit("unit_damaged", {"uid": unit_uid, "amount": applied, "power": _current_power(unit), "source": "combat"})
	_flush_pending_deaths()
	# O dano direto do Local continua simultâneo: todas as colunas causam dano e a Vida final reflete tudo.
	# Só a decisão da partida usa a ordem das colunas (do menor espaço para o maior): vale a primeira coluna
	# em que a Vida de algum jogador chega a 0 ou menos, e só há empate se os dois chegarem lá nessa mesma coluna.
	var life_damage: Array[int] = [0, 0]
	var running_life: Array[int] = [
		int(_player(0).get("life", 0)) + life_healing[0],
		int(_player(1).get("life", 0)) + life_healing[1],
	]
	var decisive_slot := -1
	var decisive_dead: Array[int] = []
	for slot in range(Rules.SLOTS_PER_LOCATION):
		for player_index in range(2):
			var unit: Variant = _get_board_unit(player_index, location, slot)
			if unit == null or not can_fight_in_current_combat(unit) or _is_frozen(unit) or _blocks_face_damage(unit, _get_board_unit(1 - player_index, location, slot)):
				continue
			var face_damage := maxi(0, _current_power(unit))
			life_damage[player_index] += face_damage
			running_life[1 - player_index] -= face_damage
			if face_damage > 0:
				_emit("combat_overflow", {"uid": int(unit.get("uid", -1)), "player": 1 - player_index, "amount": face_damage, "slot": slot, "location": location})
				_trigger_hit_player_effects(unit, face_damage, location, slot)
			if _unit_has_keyword(unit, "roubo_de_vida"):
				life_healing[player_index] += face_damage
				running_life[player_index] += face_damage
				_add_lifesteal_column(lifesteal_columns[player_index], slot, face_damage)
		if decisive_slot == -1 and (running_life[0] <= 0 or running_life[1] <= 0):
			decisive_slot = slot
			for player_index in range(2):
				if running_life[player_index] <= 0:
					decisive_dead.append(player_index)
	for player_index in range(2):
		var damage := int(life_damage[1 - player_index])
		if damage <= 0:
			continue
		var player_state := _player(player_index)
		var previous_life := int(player_state.get("life", 0))
		player_state["life"] = previous_life - damage
		_set_player(player_index, player_state)
		_emit("player_damaged", {"player": player_index, "amount": damage, "life": player_state["life"], "source": "combat", "location": location})
	for player_index in range(2):
		var amount := life_healing[player_index]
		if amount <= 0:
			continue
		var player_state := _player(player_index)
		var previous_life := int(player_state.get("life", 0))
		var restored := mini(amount, maxi(0, _player_max_life(player_state) - previous_life))
		if restored <= 0:
			continue
		player_state["life"] = previous_life + restored
		_set_player(player_index, player_state)
		_emit("lifesteal_healed", {"player": player_index, "amount": restored, "life": player_state["life"], "source": "combat", "location": location, "columns": _lifesteal_column_breakdown(lifesteal_columns[player_index], restored)})
	# Veredito da coluna decisiva: só conta quem de fato terminou o Local com Vida 0 ou menos
	# (a cura simultânea de Roubo de Vida ainda pode salvar). Consumido por _check_victory.
	var verdict_dead: Array[int] = []
	for player_index in decisive_dead:
		if int(_player(player_index).get("life", 0)) <= 0:
			verdict_dead.append(player_index)
	if verdict_dead.size() == 2:
		state["combat_verdict"] = 2
	elif verdict_dead.size() == 1:
		state["combat_verdict"] = 1 - verdict_dead[0]
	_emit("location_combat_ended", {"location": location, "life_damage": life_damage, "decisive_slot": decisive_slot})

## An occupied opposite slot shields the player from face damage only when both creatures share an air state.
func _blocks_face_damage(unit: Dictionary, opposite: Variant) -> bool:
	return opposite != null and is_airborne(opposite) == is_airborne(unit)

func _add_lifesteal_column(columns: Dictionary, slot: int, amount: int) -> void:
	if amount <= 0:
		return
	columns[slot] = int(columns.get(slot, 0)) + amount


# Divide a cura efetivamente aplicada (já limitada pela Vida máxima) entre as colunas, da menor para a maior.
func _lifesteal_column_breakdown(columns: Dictionary, restored: int) -> Array:
	var slots: Array = columns.keys()
	slots.sort()
	var breakdown: Array = []
	var remaining := restored
	for slot in slots:
		if remaining <= 0:
			break
		var amount := mini(int(columns[slot]), remaining)
		remaining -= amount
		breakdown.append({"slot": int(slot), "amount": amount})
	return breakdown


func _apply_provocation_to_clashes(location: int, clashes: Array[Dictionary]) -> void:
	var provocation_targets: Array[int] = []
	var initiative := int(state.get("initiative", 0))
	for player_index in [initiative, 1 - initiative]:
		for provoker_slot in range(Rules.SLOTS_PER_LOCATION):
			var provoker: Variant = _get_board_unit(player_index, location, provoker_slot)
			if provoker == null or not can_fight_in_current_combat(provoker) or not _unit_has_keyword(provoker, "provocation"):
				continue
			var provoker_uid := int(provoker.get("uid", -1))
			var target: Variant = null
			var target_slot := -1
			for enemy_slot in range(Rules.SLOTS_PER_LOCATION):
				var candidate: Variant = _get_board_unit(1 - player_index, location, enemy_slot)
				if candidate == null or not can_fight_in_current_combat(candidate) or provocation_targets.has(int(candidate.get("uid", -1))) or is_airborne(candidate) != is_airborne(provoker):
					continue
				target = candidate
				target_slot = enemy_slot
				break
			if target == null:
				continue
			var target_uid := int(target.get("uid", -1))
			var already_paired := false
			for candidate_clash in clashes:
				var same_pair := (int(candidate_clash.get("first_uid", -1)) == provoker_uid and int(candidate_clash.get("second_uid", -1)) == target_uid) or (int(candidate_clash.get("first_uid", -1)) == target_uid and int(candidate_clash.get("second_uid", -1)) == provoker_uid)
				already_paired = already_paired or same_pair
			if already_paired:
				# A direct opposing-slot clash already represents the Provocation duel.
				provocation_targets.append(target_uid)
				_emit("provocation_resolved", {"player": player_index, "uid": provoker_uid, "card_id": provoker.get("card_id", ""), "target_uid": target_uid, "target_card_id": target.get("card_id", ""), "slot": provoker_slot, "target_slot": target_slot, "added_clash": false})
				continue
			for clash_index in range(clashes.size() - 1, -1, -1):
				var normal_clash: Dictionary = clashes[clash_index]
				if bool(normal_clash.get("provoked", false)):
					continue
				# Keep the unit in its slot; replace only its default clash pairing.
				if int(normal_clash.get("first_uid", -1)) == target_uid or int(normal_clash.get("second_uid", -1)) == target_uid:
					clashes.remove_at(clash_index)
			provocation_targets.append(target_uid)
			clashes.append({
				"first_uid": provoker_uid,
				"second_uid": target_uid,
				"slot": provoker_slot,
				"target_slot": target_slot,
				"provoked": true,
			})
			_emit("provocation_resolved", {"player": player_index, "uid": provoker_uid, "card_id": provoker.get("card_id", ""), "target_uid": target_uid, "target_card_id": target.get("card_id", ""), "slot": provoker_slot, "target_slot": target_slot, "added_clash": true})

func can_fight_in_current_combat(unit: Dictionary, turn_override: int = -1) -> bool:
	var combat_turn := int(state.get("turn", 1)) if turn_override < 0 else turn_override
	return int(unit.get("entered_turn", 0)) != combat_turn or _unit_has_keyword(unit, "rompante")

func _unit_has_keyword(unit: Variant, keyword: String) -> bool:
	if typeof(unit) != TYPE_DICTIONARY:
		return false
	var unit_data: Dictionary = unit
	var definition := _definition(String(unit_data.get("card_id", "")))
	var normalized_keyword := _normalize_keyword_name(keyword)
	if normalized_keyword == "escudo_magico":
		return bool(unit_data.get("statuses", {}).get("magic_shield", false))
	if normalized_keyword == "escudo":
		return bool(unit_data.get("statuses", {}).get("shield", false))
	if _definition_has_keyword(definition, keyword):
		return true
	return false

func _definition_has_keyword(definition: Dictionary, keyword: String) -> bool:
	var keywords: Variant = definition.get("keywords", [])
	if typeof(keywords) != TYPE_ARRAY:
		return false
	var requested := _normalize_keyword_name(keyword)
	for value in keywords:
		if _normalize_keyword_name(String(value).get_slice(":", 0)) == requested:
			return true
	return false

func _normalize_keyword_name(keyword: String) -> String:
	var normalized := keyword.strip_edges().to_lower()
	match normalized:
		"indestructible", "indestrutível":
			return "indestrutivel"
		"provocation", "provocação":
			return "provocacao"
		"lifesteal", "life_steal", "roubo de vida":
			return "roubo_de_vida"
		"safeguard":
			return "salvaguarda"
		"shield":
			return "escudo"
		"magic_shield", "escudo mágico":
			return "escudo_magico"
		"regeneration", "regeneração":
			return "regeneracao"
		"flight", "flying":
			return "voo"
	return normalized

## End of turn: temporary Poder bonuses expire. A stat reduction alone is not damage, so a
## wounded creature can remain at 0 or less Poder until it takes damage again.
func _expire_temporary_power_bonuses() -> void:
	for player_index in range(2):
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(player_index, location, slot)
				if unit == null or int(unit.get("temporary_power_bonus", 0)) == 0:
					continue
				unit["temporary_power_bonus"] = 0
				_emit("temporary_power_expired", {"uid": unit.get("uid"), "power": _current_power(unit)})
	_flush_pending_deaths()

## Congelado only lasts for the turn it was applied in: it ends after that turn's combat.
func _thaw_all_units() -> void:
	for player_index in range(2):
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(player_index, location, slot)
				if unit == null or not _is_frozen(unit):
					continue
				var statuses: Dictionary = unit.get("statuses", {}).duplicate(true)
				statuses["frozen"] = false
				unit["statuses"] = statuses
				_emit("status_removed", {"uid": unit.get("uid"), "status": "frozen"})

func _begin_next_turn() -> void:
	var next_turn := int(state.get("turn", 1)) + 1
	state["turn"] = next_turn
	state["initiative"] = Rules.next_initiative_player(int(state.get("initiative", 0)))
	state["phase"] = "turn_start"
	var temporary_mana_awards: Array[Dictionary] = []
	for player_index in range(2):
		var player_state := _player(player_index)
		var pending_temporary_mana: Array = player_state.get("pending_temporary_mana", []).duplicate(true)
		var next_turn_temporary_mana := 0
		for award in pending_temporary_mana:
			next_turn_temporary_mana += maxi(0, int(award.get("amount", 0)))
			if int(award.get("amount", 0)) > 0:
				temporary_mana_awards.append({"player": player_index, "amount": int(award.get("amount", 0)), "source_card": String(award.get("source_card", ""))})
		player_state["pending_temporary_mana"] = []
		var sources: Array = player_state.get("mana_sources", []).duplicate()
		var unspent := _count_full_mana_sources(sources)
		if unspent > 0:
			player_state["unspent_mana_turns"] = int(player_state.get("unspent_mana_turns", 0)) + 1
		for source_index in range(sources.size()):
			sources[source_index] = true
		for _natural_source in range(Rules.NATURAL_MANA_SOURCES_PER_TURN):
			if sources.size() >= Rules.MAX_MANA:
				break
			sources.append(true)
		player_state["mana_sources"] = sources
		player_state["max_mana"] = sources.size()
		player_state["temporary_mana"] = next_turn_temporary_mana
		player_state["mana"] = _count_full_mana_sources(sources) + next_turn_temporary_mana
		var board: Array = player_state.get("board", [])
		for location in range(Rules.LOCATION_ORDER.size()):
			var units: Array = board[location]
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = units[slot]
				if unit != null:
					var definition := _definition(String(unit.get("card_id", "")))
					var activated: Dictionary = definition.get("activated", {})
					if not bool(activated.get("once_per_turn", false)):
						continue
					unit["activation_used"] = false
					units[slot] = unit
			board[location] = units
		player_state["board"] = board
		player_state["plan"] = []
		player_state["reserved_mana"] = 0
		player_state["reserved_card_uids"] = []
		player_state["committed"] = false
		_set_player(player_index, player_state)
	_emit("turn_started", {"turn": next_turn, "initiative": state["initiative"]})
	for award in temporary_mana_awards:
		_emit("temporary_mana_gained", award)
	_resolve_scheduled_summons()
	_resolve_turn_start_triggers()
	_regenerate_units()
	_tick_persistent_statuses()
	if _check_victory():
		return
	_draw_cards(0, Rules.DRAW_PER_TURN)
	_draw_cards(1, Rules.DRAW_PER_TURN)
	state["phase"] = "planning"

func _resolve_turn_start_triggers() -> void:
	var active_player := int(state.get("initiative", 0))
	for owner in [active_player, 1 - active_player]:
		var trigger_key := "on_own_turn_start" if owner == active_player else "on_opponent_turn_start"
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(owner, location, slot)
				if unit == null:
					continue
				var definition := _definition(String(unit.get("card_id", "")))
				var effects := _card_effects(definition, [trigger_key])
				if effects.is_empty():
					continue
				var context := _make_effect_context(owner, unit, {"targets": []})
				context["source_card"] = unit.duplicate(true)
				_emit("unit_turn_start_triggered", {"player": owner, "uid": unit.get("uid", -1), "card_id": unit.get("card_id", ""), "trigger": trigger_key})
				_run_effect_list(effects, context)

func _resolve_turn_end_triggers() -> void:
	var initiative := int(state.get("initiative", 0))
	for owner in [initiative, 1 - initiative]:
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(owner, location, slot)
				if unit == null:
					continue
				var definition := _definition(String(unit.get("card_id", "")))
				var effects := _card_effects(definition, ["on_own_turn_end"])
				if effects.is_empty():
					continue
				var context := _make_effect_context(owner, unit, {"targets": []})
				context["source_card"] = unit.duplicate(true)
				_emit("unit_turn_end_triggered", {"player": owner, "uid": unit.get("uid", -1), "card_id": unit.get("card_id", ""), "trigger": "on_own_turn_end"})
				_run_effect_list(effects, context)

func _trigger_hit_player_effects(source_unit: Dictionary, damage: int, location: int, slot: int) -> void:
	if source_unit.is_empty() or damage <= 0:
		return
	var owner := int(source_unit.get("owner", -1))
	if not _is_player_index(owner):
		return
	var definition := _definition(String(source_unit.get("card_id", "")))
	var effects := _card_effects(definition, ["on_hit_player"])
	if effects.is_empty():
		return
	var context := _make_effect_context(owner, source_unit, {"targets": []})
	context["source_card"] = source_unit.duplicate(true)
	context["hit_player"] = 1 - owner
	_emit("unit_hit_player_triggered", {"player": owner, "uid": source_unit.get("uid", -1), "card_id": source_unit.get("card_id", ""), "amount": damage, "location": location, "slot": slot})
	_run_effect_list(effects, context)

## Regeneração: at the start of every turn, all marked damage of each creature that has it is healed.
## It runs before the status ticks, so damage dealt by this turn's Veneno/Sangramento/Queimadura stays.
func _regenerate_units() -> void:
	for player_index in range(2):
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(player_index, location, slot)
				if unit == null or int(unit.get("damage", 0)) <= 0 or not _unit_has_keyword(unit, "regeneracao"):
					continue
				var healed := int(unit["damage"])
				unit["damage"] = 0
				_emit("unit_healed", {"uid": unit.get("uid"), "amount": healed, "power": _current_power(unit), "player": player_index, "card_id": unit.get("card_id", ""), "regeneration": true})

func _tick_persistent_statuses() -> void:
	var tick_records: Array[Dictionary] = []
	for player_index in range(2):
		for location in range(Rules.LOCATION_ORDER.size()):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = _get_board_unit(player_index, location, slot)
				if unit == null or _unit_has_keyword(unit, "indestrutivel"):
					continue
				var status_damage := Rules.status_tick_damage(unit.get("statuses", {}), _current_power(unit))
				if int(status_damage.get("total", 0)) > 0:
					tick_records.append({"uid": int(unit.get("uid", -1)), "amount": int(status_damage["total"]), "status_damage": status_damage})
	if tick_records.is_empty():
		return
	# Board before any tick, so the arena replay can show the damage landing.
	_emit("status_ticks_started", {"turn": int(state.get("turn", 1)), "life": [int(_player(0)["life"]), int(_player(1)["life"])], "boards": [_player(0)["board"].duplicate(true), _player(1)["board"].duplicate(true)]})
	for tick in tick_records:
		var unit := _find_unit(int(tick["uid"]))
		if unit.is_empty():
			continue
		_mark_damage(unit, int(tick["amount"]))
		_emit("status_tick", {"uid": tick["uid"], "damage": tick["status_damage"], "power": _current_power(unit)})
	_flush_pending_deaths()

func _check_victory() -> bool:
	if state.is_empty() or int(state.get("winner", -1)) != -1:
		return not state.is_empty() and int(state.get("winner", -1)) != -1
	var first_life := int(_player(0).get("life", 0))
	var second_life := int(_player(1).get("life", 0))
	var verdict := int(state.get("combat_verdict", -1))
	state.erase("combat_verdict")
	if first_life > 0 and second_life > 0:
		return false
	if verdict != -1:
		state["winner"] = verdict
	elif first_life <= 0 and second_life <= 0:
		state["winner"] = 2
	else:
		state["winner"] = 1 if first_life <= 0 else 0
	state["phase"] = "game_over"
	_emit("game_over", {"winner": state["winner"], "life": [first_life, second_life]})
	return true

func _emit(event_name: String, data: Dictionary) -> void:
	if state.is_empty():
		return
	var events: Array = state.get("events", [])
	events.append({"turn": int(state.get("turn", 0)), "type": event_name, "data": data.duplicate(true)})
	if events.size() > MAX_EVENTS:
		events.pop_front()
	state["events"] = events

func _event_count() -> int:
	return state.get("events", []).size()

func _operation_result(event_start: int, ok: bool, errors: Array) -> Dictionary:
	var events: Array = state.get("events", []).slice(event_start)
	return {"ok": ok, "errors": errors.duplicate(), "events": events.duplicate(true)}



func get_card_cost(player_index: int, definition: Dictionary, card_instance: Dictionary = {}) -> int:
	var printed := maxi(0, int(definition.get("cost", 0)))
	var reduction: Dictionary = definition.get("cost_reduction", {})
	var total_reduction := maxi(0, int(card_instance.get("graveyard_cost_reduction", 0)))
	var minimum_cost := 0
	if not reduction.is_empty():
		var player_state := _player(player_index)
		var count := int(player_state.get(String(reduction.get("per", "")), 0))
		total_reduction += count * int(reduction.get("amount", 1))
		minimum_cost = maxi(0, int(reduction.get("min_cost", 0)))
	return maxi(minimum_cost, printed - total_reduction)

func activation_error(player_index: int, uid: int) -> String:
	if not _is_player_index(player_index) or state.get("phase", "") != "planning":
		return "Ativação disponível apenas no planejamento."
	var player_state := _player(player_index)
	var unit := _find_unit(uid)
	if unit.is_empty() or int(unit.get("owner", -1)) != player_index or bool(unit.get("activation_used", false)):
		return "Habilidade indisponível."
	var card_id := String(unit.get("card_id", ""))
	var definition := _definition(card_id)
	var activated: Dictionary = definition.get("activated", {})
	if activated.is_empty():
		return "Habilidade indisponível."
	if bool(player_state.get("committed", false)):
		return "Plano já confirmado."
	for action in player_state.get("plan", []):
		if String(action.get("kind", "")) == "activate" and int(action.get("card_uid", -1)) == uid:
			return "Habilidade já planejada."
	if String(activated.get("resolutionPhase", "")) == "preparation":
		if int(unit.get("entered_turn", 0)) >= int(state.get("turn", 1)):
			return "Esta habilidade exige que a criatura esteja em campo desde um turno anterior."
		var position := _find_unit_position(uid)
		if position.is_empty():
			return "Habilidade indisponível."
	elif _card_effects(activated, ["effects"]).is_empty():
		return "Esta habilidade não tem efeitos suportados pelo motor."
	var cost := maxi(0, int(activated.get("cost", 0)))
	if int(player_state.get("mana", 0)) - int(player_state.get("reserved_mana", 0)) < cost:
		return "Mana insuficiente para ativar esta habilidade."
	return ""

func queue_activation(player_index: int, uid: int) -> Dictionary:
	var event_start := _event_count()
	var error := activation_error(player_index, uid)
	if not error.is_empty():
		return _operation_result(event_start, false, [error])
	var player_state := _player(player_index)
	var unit := _find_unit(uid)
	var card_id := String(unit.get("card_id", ""))
	var activated: Dictionary = _definition(card_id).get("activated", {})
	var cost := maxi(0, int(activated.get("cost", 0)))
	if String(activated.get("resolutionPhase", "")) == "preparation":
		var position := _find_unit_position(uid)
		if cost > 0:
			_spend_mana_sources(player_state, cost)
		unit["activation_used"] = true
		_set_board_unit(player_index, int(position["location"]), int(position["slot"]), unit)
		_set_player(player_index, player_state)
		var context := _make_effect_context(player_index, unit, {"targets":[]})
		_run_effect_list(_card_effects(activated, ["effects"]), context)
		return _operation_result(event_start, true, [])
	player_state["plan"].append({"kind":"activate", "card_uid":uid, "card_id":card_id, "card_type":"ability", "cost":cost, "targets":[]})
	player_state["reserved_mana"] = int(player_state.get("reserved_mana", 0)) + cost
	_set_player(player_index, player_state)
	return _operation_result(event_start, true, [])

func _resolve_activation(player_index: int, action: Dictionary) -> void:
	var unit := _find_unit(int(action.get("card_uid", -1)))
	var player_state := _player(player_index)
	var definition := _definition(String(action.get("card_id", "")))
	var activated: Dictionary = definition.get("activated", {})
	var cost := maxi(0, int(activated.get("cost", 0)))
	player_state["reserved_mana"] = maxi(0, int(player_state.get("reserved_mana", 0)) - cost)
	if unit.is_empty() or bool(unit.get("activation_used", false)) or int(player_state.get("mana", 0)) < cost:
		_set_player(player_index, player_state)
		_emit("action_fizzled", {"player":player_index, "reason":"activation_unavailable"})
		return
	var position := _find_unit_position(int(unit.get("uid", -1)))
	if position.is_empty():
		_set_player(player_index, player_state)
		_emit("action_fizzled", {"player":player_index, "reason":"activation_unavailable"})
		return
	if cost > 0:
		_spend_mana_sources(player_state, cost)
	_set_player(player_index, player_state)
	unit["activation_used"] = true
	_set_board_unit(player_index, int(position["location"]), int(position["slot"]), unit)
	var context := _make_effect_context(player_index, unit, action)
	_run_effect_list(_card_effects(activated, ["effects"]), context)

func _resolve_voltexz(owner: int, source: Dictionary, effect: Dictionary, context: Dictionary) -> void:
	var locations := _effect_locations(effect, context)
	if locations.is_empty():
		return
	var player_state := _player(owner)
	var remaining := int(player_state.get("mana", 0))
	var bonus := maxi(2, remaining * 2) # +2 per mana spent, never less than +2
	for location_value in locations:
		var location := int(location_value)
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var ally: Variant = _get_board_unit(owner, location, slot)
			if ally != null and int(ally.get("uid", -1)) != int(source.get("uid", -2)):
				ally["permanent_power_bonus"] = int(ally.get("permanent_power_bonus", 0)) + bonus
	_spend_mana_sources(player_state, remaining)
	_set_player(owner, player_state)

func _private_sacrifice_preview(owner: int, original: Dictionary) -> Dictionary:
	var actions: Array = []
	for action in _player(owner).get("plan", []):
		if action.has("sacrifice_uid") and not bool(action.get("awaiting_sacrifice", false)):
			actions.append(action.duplicate(true))
	if actions.is_empty():
		return original
	# Resolve in an isolated engine. No board, death trigger, RNG or event mutation
	# escapes into the other player's preparation state.
	var preview = get_script().new()
	preview._planning_preview_mode = true
	preview.state = state.duplicate(true)
	preview.state["events"] = []
	preview.card_catalog = card_catalog
	preview._next_card_uid = _next_card_uid
	preview.rng.state = rng.state
	var plans: Array = [[], []]
	plans[owner] = actions
	preview._pay_revealed_sacrifice_costs(plans)
	preview._flush_pending_deaths()
	var result: Dictionary = preview.state.duplicate(true)
	result["events"] = original.get("events", [])
	return result

func _slot_has_planned_sacrifice(owner: int, location: int, slot: int, additional_uid: int) -> bool:
	var unit: Variant = _get_board_unit(owner, location, slot)
	if unit == null:
		return false
	var uid := int(unit.get("uid", -1))
	if uid == additional_uid:
		return true
	for action in _player(owner).get("plan", []):
		if int(action.get("sacrifice_uid", -2)) == uid:
			return true
	return false

func _queue_ally_death_triggers(owner: int, dead_card: Dictionary) -> void:
	var turn := int(state.get("turn", 0))
	for location in range(Rules.LOCATION_ORDER.size()):
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var unit: Variant = _get_board_unit(owner, location, slot)
			if unit == null:
				continue
			var card_id := String(unit.get("card_id", ""))
			var definition := _definition(card_id)
			var effects := _card_effects(definition, ["on_ally_death"])
			if effects.is_empty():
				continue
			if bool(dead_card.get("is_token", false)):
				effects = effects.filter(func(effect: Dictionary): return not bool(effect.get("not_token", false)))
			if effects.is_empty():
				continue
			if bool(definition.get("on_ally_death_once_per_turn", false)):
				if int(unit.get("last_ally_death_trigger_turn", -1)) == turn:
					continue
				unit["last_ally_death_trigger_turn"] = turn
				_set_board_unit(owner, location, slot, unit)
			var context := _make_effect_context(owner, unit, {"targets": []})
			context["source_card"] = unit.duplicate(true)
			_pending_triggers.append({"owner": owner, "card_id": card_id, "effects": effects, "context": context})
			_emit("ally_death_trigger_queued", {"player": owner, "card_id": card_id, "uid": unit.get("uid"), "turn": turn})

func _queue_discard_choice(owner: int, source_card_id: String) -> void:
	if not _is_player_index(owner):
		return
	var hand: Array = _player(owner).get("hand", [])
	if hand.is_empty():
		_emit("discard_skipped", {"player": owner, "source_card": source_card_id, "reason": "hand_empty"})
		return
	_pending_discard_choices.append({"player": owner, "source_card": source_card_id})
	_emit("discard_choice_requested", {"player": owner, "source_card": source_card_id})

func pending_discard_choices() -> Array:
	return _pending_discard_choices.duplicate(true)

func complete_pending_discard(owner: int, card_uid: int) -> Dictionary:
	if _pending_discard_choices.is_empty() or int(_pending_discard_choices[0].get("player", -1)) != owner:
		return {"ok": false, "errors": ["Não há descarte aguardando este jogador."]}
	var player_state := _player(owner)
	var hand: Array = player_state.get("hand", [])
	var index := _find_card_index(hand, card_uid)
	if index < 0:
		return {"ok": false, "errors": ["A carta escolhida não está mais na mão."]}
	var card: Dictionary = hand.pop_at(index)
	card["zone"] = "discard"
	var discard: Array = player_state.get("discard", [])
	discard.append(card)
	player_state["hand"] = hand
	player_state["discard"] = discard
	_set_player(owner, player_state)
	_on_card_entered_graveyard(owner)
	var request: Dictionary = _pending_discard_choices.pop_front()
	_emit("card_discarded", {"player": owner, "card_id": card.get("card_id", ""), "uid": card_uid, "source_card": request.get("source_card", "")})
	return {"ok": true, "errors": []}
