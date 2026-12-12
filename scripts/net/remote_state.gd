class_name RemoteState
extends GameState
## Client-side mirror of the server's GameState. Fields come from StateView snapshots, so every
## query helper the UI uses (can_play, valid_targets, ...) keeps working; actions are not run
## locally but sent to the server through `send`, and return [] (the UI waits for the reply).

var seat := 0
var send: Callable ## func(msg: Dictionary)

func _init(deck_a: String = "fogo", deck_b: String = "agua") -> void:
	super(deck_a, deck_b)

## JSON turns ints into floats and int dict keys into strings; undo both.
static func normalize(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if v == floorf(v) else v
		TYPE_ARRAY:
			var out: Array = []
			for x in v:
				out.append(normalize(x))
			return out
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				var key: Variant = k
				if typeof(k) == TYPE_STRING and (k as String).is_valid_int():
					key = int(k)
				d[key] = normalize(v[k])
			return d
	return v

func apply_snapshot(snap: Dictionary) -> void:
	var s: Dictionary = normalize(snap)
	players = s["players"]
	# the snapshot carries plain card dicts; rebuild Card objects so the engine queries work
	for player_index in players.size():
		var player: Dictionary = players[player_index]
		for zone in StateView.CARD_ZONES:
			var cards: Array = []
			for card_dict: Dictionary in player.get(zone, []):
				cards.append(Card.from_dict(card_dict, zone, player_index))
			player[zone] = cards
	active = s["active"]
	turn = s["turn"]
	first = int(s.get("first", 0))
	phase = s["phase"]
	step = String(s.get("step", "main1"))
	pending_end_turn = bool(s.get("pending_end_turn", false))
	pending_combat = bool(s.get("pending_combat", false))
	winner = s["winner"]
	pending_search = s["pending_search"]
	pending_enter = s.get("pending_enter", {})
	pending_effect_choice = s.get("pending_effect_choice", {})
	pending_tap = s.get("pending_tap", [])
	stack = s.get("stack", [])
	priority = int(s.get("priority", active))
	window = String(s.get("window", ""))
	summon_window = bool(s.get("summon_window", false))
	stack_passed = bool(s.get("stack_passed", false))
	skip_rest_of_turn = s.get("skip_rest_of_turn", [false, false])
	auto_pass[seat] = bool(s.get("own_auto_pass", auto_pass[seat]))
	stops[seat] = s.get("own_stops", stops[seat])
	_load_combat(s.get("combat", {}))

## Rebuilds the combat bookkeeping from the snapshot (JSON turns the uid keys into strings).
func _load_combat(c: Dictionary) -> void:
	var combat := combat_system()
	combat.selected_attackers = _int_list(c.get("selected", []))
	combat.declared_attackers = _int_list(c.get("declared", []))
	combat.life_charged = _int_list(c.get("life_charged", []))
	combat.block_assignments = _uid_lists(c.get("blocks", {}))
	combat.blocker_assignments = _uid_lists(c.get("blocked_by", {}))
	combat.provocation_attackers.clear()
	for uid in _int_list(c.get("forced_interceptions", [])):
		combat.provocation_attackers[uid] = true
	combat.blocker_orders = _uid_lists(c.get("orders", {}))
	combat.damage_assignments = { }
	var damage: Dictionary = c.get("damage", {})
	for attacker_key in damage:
		var split: Dictionary = { }
		for blocker_key in damage[attacker_key]:
			split[int(blocker_key)] = int(damage[attacker_key][blocker_key])
		combat.damage_assignments[int(attacker_key)] = split
	combat.damage_dealt = bool(c.get("damage_dealt", false))

static func _int_list(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value in values:
		out.append(int(value))
	return out

static func _uid_lists(source: Dictionary) -> Dictionary:
	var out: Dictionary = { }
	for key in source:
		out[int(key)] = _int_list(source[key])
	return out

func _act(m: Dictionary) -> Array:
	m["t"] = "act"
	send.call(m)
	return []

func mulligan(_p: int, hand_uids: Array) -> Array:
	return _act({"a": "mulligan", "uids": hand_uids})

func play_card(_p: int, hand_uid: int, target: int = 0, target2: int = 0, slot: int = -1, banish_uid: int = 0) -> Array:
	return _act({"a": "play", "uid": hand_uid, "target": target, "target2": target2, "slot": slot, "banish": banish_uid})

func prepare_card(_p: int, hand_uid: int) -> Array:
	return _act({"a": "prepare", "uid": hand_uid})

func cast_incarnation(_p: int, target: int = 0, slot: int = -1, banish_uid: int = 0) -> Array:
	return _act({"a": "incarnation", "target": target, "slot": slot, "banish": banish_uid})

func use_ability(_p: int, target: int = 0, payer: int = 0, grave_payers: Array = []) -> Array:
	# Older servers must reject the new action rather than silently choosing cards on our behalf.
	if not grave_payers.is_empty():
		return _act({"a": "ability_grave_cost", "target": target, "payer": payer, "grave_payers": grave_payers})
	return _act({"a": "ability", "target": target, "payer": payer})

func equip_from_field(_p: int, uid: int, target: int) -> Array:
	return _act({"a": "equip_from_field", "uid": uid, "target": target})


func activate(_p: int, uid: int, target: int = 0, payer: int = 0) -> Array:
	return _act({"a": "activate", "uid": uid, "target": target, "payer": payer})

func choose_effect_option(_p: int, index: int, target: int = 0) -> Array:
	return _act({"a": "effect_choice", "index": index, "target": target})

func begin_activation_discard(_p: int, uid: int) -> Array:
	return _act({"a": "activate_discard", "uid": uid})

func transform(_p: int, uid: int) -> Array:
	return _act({"a": "transform", "uid": uid})

func go_to_combat(_p: int) -> Array:
	return _act({"a": "go_to_combat"})

func skip_combat(_p: int) -> Array:
	return _act({"a": "skip_combat"})

func toggle_attacker(_p: int, attacker_uid: int) -> Array:
	return _act({"a": "toggle_attacker", "uid": attacker_uid})

func select_all_attackers(_p: int) -> Array:
	return _act({"a": "select_all_attackers"})

func declare_attackers(_p: int) -> Array:
	return _act({"a": "declare_attackers"})

func declare_all_attackers(_p: int) -> Array:
	return _act({"a": "declare_all_attackers"})

func assign_blocker(_p: int, attacker_uid: int, blocker_uid: int) -> Array:
	return _act({"a": "assign_blocker", "attacker": attacker_uid, "blocker": blocker_uid})

func unassign_blocker(_p: int, blocker_uid: int, attacker_uid := 0) -> Array:
	return _act({"a": "unassign_blocker", "attacker": attacker_uid, "blocker": blocker_uid})

func confirm_blockers(_p: int) -> Array:
	return _act({"a": "confirm_blockers"})

func adjust_damage_assignment(_p: int, attacker_uid: int, blocker_uid: int, delta: int) -> Array:
	return _act({"a": "adjust_damage", "attacker": attacker_uid, "blocker": blocker_uid, "delta": delta})

func reset_damage_assignment(_p: int) -> Array:
	return _act({"a": "reset_damage"})

func confirm_damage_assignments(_p: int) -> Array:
	return _act({"a": "confirm_damage"})

func end_combat(_p: int) -> Array:
	return _act({"a": "end_combat"})

func choose_enter_tapped(_p: int, tapped: bool) -> Array:
	return _act({"a": "enter_tapped", "tapped": tapped})

func set_auto_pass(p: int, on: bool) -> Array:
	auto_pass[p] = on
	return _act({"a": "auto", "on": on})

func set_stop(p: int, own: bool, step_key: String, on: bool) -> Array:
	var side: Dictionary = (stops[p] as Dictionary).get("own" if own else "opp", {})
	side[step_key] = on
	(stops[p] as Dictionary)["own" if own else "opp"] = side
	return _act({"a": "stop", "own": own, "step": step_key, "on": on})

func pass_priority(_p: int) -> Array:
	return _act({"a": "pass"})

func pass_rest_of_turn(_p: int) -> Array:
	return _act({"a": "pass_all", "on": true})

## Takes PASSAR TUDO back. The flag only changes when the server's snapshot says so.
func cancel_pass_rest_of_turn(_p: int) -> Array:
	return _act({"a": "pass_all", "on": false})

func concede(_p: int) -> Array:
	return _act({"a": "concede"})

func end_turn(_p: int) -> Array:
	return _act({"a": "end_turn"})

func discard(_p: int, hand_uids: Array) -> Array:
	return _act({"a": "discard", "uids": hand_uids})

func choose_search(_p: int, card_uid: int) -> Array:
	return _act({"a": "search", "uid": card_uid})

func resolve_scry(_p: int, away_uids: Array, top_uids: Array) -> Array:
	return _act({"a": "scry", "away": away_uids, "top": top_uids})

func choose_enter_target(_p: int, target: int) -> Array:
	return _act({"a": "enter", "target": target})
