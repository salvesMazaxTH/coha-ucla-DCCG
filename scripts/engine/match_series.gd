extends RefCounted
## A series survives GameState replacement. Only the room (or the offline host) mutates it.

var game_no := 1 # monotonic, including replayed draws; fences off old requests
var score: Array[int] = [0, 0]
var ready: Array[bool] = [false, false]
var first_seat: int
var next_first := -1
var last_winner := -1
var winner := -1
var retired := -1

func _init(opener: int) -> void:
	first_seat = opener

func round_no() -> int:
	return mini(3, score[0] + score[1] + (0 if winner >= 0 else 1))

func finish(result: int, decide_first: Callable) -> bool:
	if last_winner >= 0 or winner >= 0 or result not in [0, 1, 2]:
		return false
	last_winner = result
	if result == 2: # drawn game replays this round, with the same starter
		next_first = first_seat
	else:
		score[result] += 1
		if score[result] == 2:
			winner = result
		elif score[0] + score[1] == 1:
			next_first = 1 - first_seat
		else: # roll once; reconnects/redraws cannot reroll it
			next_first = int(decide_first.call())
	return true

func confirm(seat: int, for_game: int) -> bool:
	if not waiting(for_game) or seat not in [0, 1] or ready[seat]:
		return false
	ready[seat] = true
	return true

func waiting(for_game: int) -> bool:
	return for_game == game_no and last_winner >= 0 and winner < 0

func advance() -> bool:
	if not waiting(game_no) or not ready[0] or not ready[1]:
		return false
	first_seat = next_first
	next_first = -1
	last_winner = -1
	ready = [false, false]
	game_no += 1
	return true

func retire(seat: int, for_game: int) -> bool:
	if not waiting(for_game) or seat not in [0, 1]:
		return false
	retired = seat
	winner = 1 - seat
	next_first = -1
	return true

func snapshot() -> Dictionary:
	return {"game": game_no, "round": round_no(), "score": score.duplicate(), "ready": ready.duplicate(),
		"next_first": next_first, "last_winner": last_winner, "winner": winner, "retired": retired}
