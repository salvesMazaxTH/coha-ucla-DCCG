extends RefCounted
## Shared wire contract. UID/location/slot never change; seat 0 on each client is its owner.
const VERSION := 1
const METHODS := {
	"queue_action": 1, "queue_mobility": 3,
	"set_action_sacrifice": 2, "skip_action_sacrifice": 1,
	"set_action_targets": 2, "unqueue_action": 1, "queue_activation": 1,
	"commit_plan": 0, "complete_pending_discard": 1,
	"leave_match": 0,
}

static func valid_args(method: String, args: Variant) -> bool:
	if not args is Array or not METHODS.has(method) or args.size() != int(METHODS.get(method, -1)):
		return false
	if method == "queue_action":
		if not args[0] is Dictionary:
			return false
		var action: Dictionary = args[0]
		for key in ["card_uid", "location", "slot", "sacrifice_uid"]:
			if action.has(key) and not _number(action[key]):
				return false
		return _valid_targets(action.get("targets", []))
	for index in range(args.size()):
		if method == "set_action_targets" and index == 1:
			if not _valid_targets(args[index]):
				return false
		elif not _number(args[index]):
			return false
	return true

static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value))

static func _valid_targets(targets: Variant) -> bool:
	if not targets is Array or targets.size() > 16:
		return false
	for target in targets:
		if not target is Dictionary:
			return false
		if target.get("kind", "") == "unit":
			if not _number(target.get("uid", null)):
				return false
		elif target.get("kind", "") == "player":
			if not _number(target.get("index", null)) or int(target.index) not in [0, 1]:
				return false
		else:
			return false
	return true

static func flip(value: Variant, key: String = "") -> Variant:
	if value is Dictionary:
		var result := {}
		for field in value:
			var item: Variant = value[field]
			if String(field) in ["player", "owner", "opponent", "initiative", "winner", "starting_initiative", "source_player", "target_player", "first_player"] or (field == "index" and (value.get("kind", "") == "player" or value.has("mana_sources"))):
				result[field] = 1 - int(item) if int(item) in [0, 1] else item
			else:
				result[field] = flip(item, String(field))
		return result
	if value is Array:
		var result: Array = []
		for item in value:
			result.append(flip(item))
		if key in ["players", "boards", "life", "plans"] and result.size() == 2:
			result.reverse()
		return result
	return value

static func client_state(engine: RefCounted, seat: int, events: Array = []) -> Dictionary:
	var snapshot: Dictionary = engine.get_snapshot(seat)
	snapshot["events"] = []
	# A planning snapshot must not reveal the other player's actions through historical events.
	# Replays travel separately, only after both players commit.
	for owner in range(2):
		var player: Dictionary = snapshot.players[owner]
		player["deck_count"] = engine.state.players[owner].deck.size()
		player["deck"] = []
	var public_events: Array = []
	for event in events:
		var visible: Dictionary = event.duplicate(true)
		if visible.get("type", "") == "card_drawn" and int(visible.data.get("player", -1)) != seat:
			visible["data"] = {"player": 1 - seat, "phase": visible.data.get("phase", "")}
		public_events.append(visible)
	snapshot["events"] = public_events
	return flip(snapshot) if seat == 1 else snapshot
