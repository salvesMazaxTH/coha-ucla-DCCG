extends RefCounted
## The headless host runs the actual board rules. It only sends public state and each player's hand.
const Wire := preload("res://scripts/ucla35/online_wire.gd")
const PIRA := "pira_mundo"

static func snapshot(board: Control, seat: int) -> Dictionary:
	var opening: Dictionary = board._opening.snapshot()
	var players: Array = []
	for i in [seat, 1 - seat]:
		var p: Dictionary = opening.players[i]
		var hidden: Array = []
		hidden.resize(p.hand.size())
		players.append({"hand": p.hand if i == seat else hidden, "deck_count": p.deck.size()})
	var public_board := {}
	for slot: Vector3i in board._combat_board:
		var unit: Dictionary = board._combat_board[slot]
		var live: Dictionary = unit.live.duplicate(true)
		if live.get("owner", -1) in [0, 1]:
			live.owner = int(live.owner) ^ seat
		public_board[Wire.point(slot, seat)] = {"id":board._catalog_id(unit.definition), "power": unit.power, "damage": unit.damage, "live":live}
	var pending: Dictionary = board._pending_enter_target
	if not pending.is_empty() and pending.source.x != seat:
		pending = {"source":pending.source} # the opponent's selection details are not needed
	var stack: Array = []
	for item: Dictionary in board._priority.stack:
		stack.append(Wire.relative_item(item, seat))
	var checkpoint: Dictionary = board._checkpoint_replay.duplicate(true)
	if not checkpoint.is_empty():
		checkpoint.prior = relative_pair(checkpoint.prior, seat)
		for key in ["totals", "raw", "scales"]:
			checkpoint[key] = checkpoint[key].map(func(pair): return relative_pair(pair, seat))
		if int(checkpoint.scorer) >= 0:
			checkpoint.scorer = int(checkpoint.scorer) ^ seat
	var winner: int = board._winner
	var spell_fx: Array = []
	for visual: Dictionary in board._online_public_fx:
		var relative := Wire.relative_item(visual,seat)
		if relative.get("source") is int and relative.source in [0,1]:
			relative.source = int(relative.source) ^ seat
		relative.targets = visual.targets.map(func(target): return Wire.point(target,seat))
		if relative.event.get("reserve_seat",-1) in [0,1]:
			relative.event.reserve_seat = int(relative.event.reserve_seat) ^ seat
		spell_fx.append(relative)
	return {"board":public_board, "players":players, "active":int(opening.active)^seat, "first":int(opening.first)^seat, "turn":opening.turn,
		"match_format":board._match_format,
		"mulligan_done":relative_pair(opening.mulligan_done,seat),
		"formation_discard":int(board._formation_discard_seat)^seat if board._formation_discard_seat >= 0 else -1,
		"formation_turn":board._formation_turn,
		"occupation":[board._formation_stars.pending_fields(seat),board._formation_stars.pending_fields(1-seat)],
		"field_damage_spent":relative_pair(board._field_damage_spent,seat),
		"field_retreat_spent":relative_pair(board._field_retreat_spent,seat),
		"survival_wards":relative_pair(board._survival_wards,seat),
		"destroyed_grave_entries":[board._destroyed_grave_entries[seat],{}],
		"holder":int(board._priority.holder)^seat if board._priority.holder >= 0 else -1, "stack":stack,
		"pre_end":board._priority.combat_requested, "settling":board._priority.combat_running or board._combat_busy,
		"pending":Wire.relative_item(pending, seat), "duel_turn":board._duel_turn, "checkpoint_replay":checkpoint,
		"winner":winner^seat if winner in [0,1] else winner,
		"stars": relative_pair(board._stars,seat), "tiebreak_power":relative_pair(board._tiebreak_power,seat) if board._tiebreak_power.size() == 2 else [], "temp":relative_pair(board._temp_orbs,seat), "battery":relative_pair(board._battery,seat),
		"banked_momentum_turns":relative_pair(board._banked_momentum_turns,seat),"allies_destroyed":relative_pair(board._allies_destroyed,seat), "units_only":relative_pair(board._units_only,seat), "filled":relative_pair(board._filled,seat), "max_orbs":relative_pair(board._max_orbs,seat),
		"effects":board._field_rotation.active_effects, "last_toll":board._last_toll_active, "skipped":board._skipped_star_rounds,
		"star_blocks":relative_pair(board._star_block_through_round,seat),
		"grave":relative_pair(board._graveyards,seat), "serene":relative_pair(board._serene_ward,seat),
		"retreated":relative_pair(board._retreated_this_turn,seat), "veto":relative_pair(board._entry_veto,seat),
		"next_deploy":relative_pair(board._next_unit_deploy_turn,seat), "incursion":relative_pair(board._incursion_deploy,seat),
		"standard_deploy_turn":relative_pair(board._standard_deploy_turn,seat),
		"carried": [board._carried_move_power[seat], {}], "spell_fx":spell_fx}

static func relative_pair(values: Array, seat: int) -> Array:
	return [values[seat],values[1-seat]]

static func apply_action(board: Control, seat: int, m: Dictionary) -> bool:
	if board._combat_busy or board._winner >= 0:
		return false
	if m.get("a") == "concede":
		board._winner = 1 - seat
		return true
	if board._opening.is_mulligan():
		return m.get("a") == "mulligan35" and m.get("redraw") is bool and board._apply_formation_mulligan(seat,m.redraw)
	if board._formation_discard_seat >= 0:
		return m.get("a") == "discard35" and seat == board._formation_discard_seat and m.get("indices") is Array and board._apply_formation_discard(seat,m.indices)
	if board._priority.combat_running or board._seat_in_control() != seat:
		return false
	var pending: bool = not board._pending_enter_target.is_empty()
	var target: Variant = Wire.decode_target(m.get("target"), seat)
	match m.get("a", ""):
		"tribute_recovery35":
			return pending and m.get("index") is int and board._apply_tribute_recovery(seat,m.index)
		"battle35":
			var requested: Variant = m.get("attackers", [])
			if pending or not requested is Array or requested.is_empty() or requested.size() > 5:
				return false
			var attackers: Array[Vector3i] = []
			for encoded in requested:
				var attacker: Variant = Wire.decode_target(encoded,seat)
				if not attacker is Vector3i or attacker.x != seat:
					return false
				attackers.append(attacker)
			return board._commit_formation_battle(seat,attackers)
		"ossuary35":
			var source: Variant = Wire.decode_target(m.get("source"),seat)
			return not pending and board._is_formation() and source is Vector3i and source.x == seat and m.get("index") is int and board._pay_ossuary_revive(source,m.index)
		"duel":
			var source: Variant = Wire.decode_target(m.get("source"), seat)
			return not pending and source is Vector3i and source.x == seat and board._declare_duel(source)
		"duel_block":
			return pending and (target is Vector3i and target.x == seat and board._finish_duel_block(seat, target) or target is int and target == -1 and board._finish_duel_block(seat))
		"counter_tax":
			return pending and m.get("pay") is bool and board._finish_counter_tax(seat, m.pay)
		"choose":
			return pending and target is Vector3i and board._choose_enter_target(target)
		"continue":
			if pending:
				return board._finish_enter_choice()
			var offered: int = board._priority.offered_seat()
			return board.pass_response(seat) if offered == seat else board.request_combat()
		"play":
			var index: Variant = m.get("index")
			if pending or not index is int or index < 0 or index >= board._local_hand(seat).size():
				return false
			var id: String = board._local_hand(seat)[index]
			if target is int and id == PIRA and seat == 1 and target in [3,4]:
				target = 7 - target
			var rush: bool = m.get("rush", false) == true
			if rush and (not target is Vector3i or not board._can_choose_rush(seat,id)):
				return false
			var sacrifice: Variant = Wire.decode_target(m.get("sacrifice"), seat)
			return board._play_local_card(seat,index,target,rush,sacrifice if sacrifice is Vector3i else Wire.VOID)
		"move":
			var source: Variant = Wire.decode_target(m.get("source"), seat)
			return not pending and source is Vector3i and source.x == seat and target is Vector3i and board._move_unit(source, target)
		"activate":
			var source: Variant = Wire.decode_target(m.get("source"), seat)
			return not pending and source is Vector3i and source.x == seat and not (board._is_formation() and m.get("ability") == "ossuary_revive") and m.get("ability", "") in ["serene_sacrifice","push_opposite","recover_last_destroyed","marta_sacrifice_power","naelthos_renewal","esther_sacrifice_ready","fulgur_execution","ossuary_revive"] and board._activate_local_ability(seat,m.ability,source)
	return false
