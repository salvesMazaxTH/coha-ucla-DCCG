extends RefCounted
## Priority is tied to a pending action, not a turn phase/step or configurable stop.
var active := 0
var holder := 0
var stack: Array[Dictionary] = []
var combat_requested := false
var combat_running := false
var _passed_on_stack := false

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
		return kind == "instantaneo"
	if combat_running:
		return false
	if combat_requested:
		return seat != active and kind in ["rapido", "instantaneo"]
	return seat == active and kind in ["lento", "rapido", "instantaneo"]

func play(seat: int, speed: String, item: Dictionary) -> bool:
	if not can_cast(seat, speed):
		return false
	stack.append(item.duplicate(true))
	holder = 1 - seat
	_passed_on_stack = false
	return true

func queue_trigger(item: Dictionary) -> void:
	stack.append(item.duplicate(true))
	holder = active
	_passed_on_stack = false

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
