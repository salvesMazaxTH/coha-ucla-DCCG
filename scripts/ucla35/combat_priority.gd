extends RefCounted
## Priority is tied to a pending action, not a turn phase/step or configurable stop.
var active := 0
var holder := 0
var stack: Array[Dictionary] = []
var combat_requested := false
var combat_running := false
var _passed_on_stack := false
var _last_sid := 0

func reset(seat: int) -> void:
	active = seat
	holder = seat
	stack.clear()
	combat_requested = false
	combat_running = false
	_passed_on_stack = false

func can_cast(seat: int, speed: String) -> bool:
	if seat != holder or seat not in [0, 1]:
		return false
	var kind := speed.to_lower().strip_edges().replace("á", "a").replace("â", "a")
	if not stack.is_empty():
		return kind == "instantaneo" and not _automatic_stack_top()
	if combat_running:
		return false
	if combat_requested:
		return seat != active and kind in ["rapido", "instantaneo"]
	return seat == active and kind in ["lento", "rapido", "instantaneo"]

## Only cast spells and activated abilities open stack response priority.
## Automatic entries still resolve in stack order; the board skips both passes.
func _automatic_stack_top() -> bool:
	var item: Dictionary = stack.back()
	return bool(item.get("unit_play", false)) or bool(item.get("automatic_trigger", false))

func play(seat: int, speed: String, item: Dictionary) -> bool:
	if not can_cast(seat, speed):
		return false
	_push_item(item)
	holder = 1 - seat
	_passed_on_stack = false
	return true

func queue_trigger(item: Dictionary) -> void:
	var automatic := item.duplicate()
	automatic["automatic_trigger"] = true
	_push_item(automatic)
	holder = active
	_passed_on_stack = false

func _push_item(item: Dictionary) -> void:
	_last_sid += 1
	var entry := item.duplicate(true)
	entry["sid"] = _last_sid
	stack.append(entry)

func stack_item(sid: int) -> Dictionary:
	for item: Dictionary in stack:
		if int(item.get("sid", -1)) == sid:
			return item
	return {}

func remove_stack_item(sid: int) -> Dictionary:
	for i in stack.size():
		if int(stack[i].get("sid", -1)) != sid:
			continue
		var item: Dictionary = stack.pop_at(i)
		if stack.is_empty():
			holder = -1 if combat_requested or combat_running else active
			_passed_on_stack = false
		return item
	return {}

func request_combat() -> bool:
	if combat_requested or combat_running or not stack.is_empty():
		return false
	combat_requested = true
	holder = 1 - active
	return true

func offered_seat() -> int:
	if not stack.is_empty() or (combat_requested and not combat_running):
		return holder
	return -1

func pass_priority(seat: int) -> Dictionary:
	if seat not in [0, 1] or seat != offered_seat():
		return {"kind": "invalid"}
	if not stack.is_empty():
		if not _passed_on_stack:
			_passed_on_stack = true
			holder = 1 - seat
			return {"kind": "pass"}
		var item: Dictionary = stack.pop_back()
		_passed_on_stack = false
		# After the reply chain resolves, resume combat, without a second empty-stack prompt.
		holder = -1 if stack.is_empty() and (combat_requested or combat_running) else active
		return {"kind": "resolved", "item": item}
	holder = -1
	return {"kind": "pass"}

func begin_combat_if_ready() -> bool:
	if not combat_requested or combat_running or not stack.is_empty() or holder != -1:
		return false
	combat_requested = false
	combat_running = true
	return true

func finish_combat(next_seat: int) -> void:
	reset(next_seat)
