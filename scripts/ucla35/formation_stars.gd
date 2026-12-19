extends RefCounted
## Scoring for Formation only. Turns already have one global ordinal in OpeningMatch.
const WIN_STARS := 5
const FRONT_COUNT := 3
# The engine stores the middle field at index 2, not index 1.
const FIELD_DISPLAY_ORDER := [0, 2, 1]

var _pending: Array = [[], []]
var _pending_since: Array[int] = [-1, -1]
var _conquered: Array[int] = [0, 0]
var _last_credit: Array[int] = [-1, -1]
var _last_end: Array[int] = [-1, -1]

func reset() -> void:
	_pending = [[], []]
	_pending_since = [-1, -1]
	_conquered = [0, 0]
	_last_credit = [-1, -1]
	_last_end = [-1, -1]

func pending_fields(seat: int) -> Array:
	return _pending[seat].duplicate() if _valid_seat(seat) else []

func has_conquered(seat: int, field: int) -> bool:
	return _valid_seat(seat) and field >= 0 and field < FRONT_COUNT and (_conquered[seat] & (1 << field)) != 0

## Call only on stable board outcomes, not intermediate states during simultaneous combat.
func observe(totals: Array) -> void:
	for seat in 2:
		var fields: Array = _pending[seat]
		if fields.size() == 2 and (not _controls(totals, fields[0], seat) or not _controls(totals, fields[1], seat)):
			_pending[seat] = []
			_pending_since[seat] = -1

func grant(stars: Array, seat: int, global_turn: int, blocked := false) -> Dictionary:
	var result := _result(stars)
	if _valid_seat(seat) and global_turn >= 1:
		_award(result, seat, global_turn, blocked, "bonus", [])
	return result

func conquest(stars: Array, seat: int, field: int, before_totals: Array, after_totals: Array, global_turn: int, blocked := false) -> Dictionary:
	var result := _result(stars)
	if not _valid_seat(seat) or field < 0 or field >= FRONT_COUNT or global_turn < 1:
		return result
	if has_conquered(seat, field) or not _controls(before_totals, field, 1 - seat) or not _controls(after_totals, field, seat):
		return result
	if _award(result, seat, global_turn, blocked, "conquest", [field]):
		_conquered[seat] |= 1 << field
	return result

func end_turn(stars: Array, active: int, totals: Array, global_turn: int, blocked_next := false) -> Dictionary:
	var result := _result(stars)
	if not _valid_seat(active) or global_turn < 1 or result.winner >= 0 or _last_end[active] >= global_turn:
		return result
	_last_end[active] = global_turn
	var next := 1 - active
	var fields: Array = _pending[next]
	var due := _pending_since[next] == global_turn - 1
	_pending[next] = []
	_pending_since[next] = -1
	if due and fields.size() == 2 and _controls(totals, fields[0], next) and _controls(totals, fields[1], next):
		# Finishing the opponent's turn gives both seats a full opposition turn.
		# It is credited against the recipient's upcoming own-turn allowance.
		_award(result, next, global_turn + 1, blocked_next, "occupation", fields)
	if result.winner < 0:
		_pending[active] = _choose_pair(totals, active)
		_pending_since[active] = global_turn if not _pending[active].is_empty() else -1
	else:
		_pending[active] = []
		_pending_since[active] = -1
	return result

func _valid_seat(seat: int) -> bool:
	return seat == 0 or seat == 1

func _controls(totals: Array, field: int, seat: int) -> bool:
	return field >= 0 and field < FRONT_COUNT and field < totals.size() and totals[field] is Array and totals[field].size() == 2 and int(totals[field][seat]) > int(totals[field][1 - seat])

func _choose_pair(totals: Array, seat: int) -> Array:
	# With three controlled fields, lock the two most secure positions.
	var controlled: Array = []
	for field: int in FIELD_DISPLAY_ORDER:
		if _controls(totals, field, seat):
			controlled.append(field)
	if controlled.size() < 2:
		return []
	controlled.sort_custom(func(a: int, b: int):
		var lead_a := int(totals[a][seat]) - int(totals[a][1 - seat])
		var lead_b := int(totals[b][seat]) - int(totals[b][1 - seat])
		return lead_a > lead_b if lead_a != lead_b else FIELD_DISPLAY_ORDER.find(a) < FIELD_DISPLAY_ORDER.find(b))
	return [controlled[0], controlled[1]]

func _result(stars: Array) -> Dictionary:
	var winner := -1
	if stars.size() == 2:
		if int(stars[0]) >= WIN_STARS:
			winner = 0
		elif int(stars[1]) >= WIN_STARS:
			winner = 1
	return {"stars":stars.duplicate(), "scorer":-1, "awarded":0, "winner":winner, "route":"", "fields":[]}

func _award(result: Dictionary, seat: int, credit_turn: int, blocked: bool, route: String, fields: Array) -> bool:
	if blocked or result.winner >= 0 or result.stars.size() != 2 or _last_credit[seat] >= credit_turn:
		return false
	_last_credit[seat] = credit_turn
	result.stars[seat] = mini(WIN_STARS, int(result.stars[seat]) + 1)
	result.scorer = seat
	result.awarded = 1
	result.route = route
	result.fields = fields.duplicate()
	if int(result.stars[seat]) == WIN_STARS:
		result.winner = seat
	return true
