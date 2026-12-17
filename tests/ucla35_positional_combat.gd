extends SceneTree
const Combat = preload("res://scripts/ucla35/positional_combat.gd")
var failures := 0

func _initialize() -> void:
	var a := Vector3i(0, 0, 0)
	var b := Vector3i(1, 0, 0)
	var later := Vector3i(1, 2, 3)
	var board := {a: unit(3), b: unit(5)}
	var life := [20, 20]
	var result := Combat.resolve(board, life)
	var beat: Dictionary = result.events[0]
	check(beat.simultaneous and beat.strikes.size() == 2, "equal speed lands together")
	check(not beat.board.has(a) and beat.board[b].damage == 3, "weaker still strikes at equal speed")
	check(result.board[b].damage == 0 and beat.board[b].damage == 3, "cleanup does not rewrite replay snapshot")
	check(board[b].damage == 0 and life == [20, 20], "inputs remain untouched")
	result = Combat.resolve({a: unit(2, ["rapidez:2"]), b: unit(5)}, life)
	check(result.events.size() == 2 and not result.events[0].simultaneous, "fast combat separates beats")
	check(result.events[1].strikes[0].damage == 3, "survivor retaliates with remaining power")
	result = Combat.resolve({a: unit(6, ["sobrepujanca", "rapidez:2"]), b: unit(2), later: unit(99)}, [20, 4])
	check(result.winner == 0 and result.life == [20, 0] and result.events.size() == 1, "lethal spill skips retaliation and later positions")
	check(result.events[0].strikes[1].damage == 4 and result.events[0].strikes[1].target == 1, "only excess goes to opponent")
	result = Combat.resolve({Vector3i(0, 1, 0): unit(7), Vector3i(1, 0, 3): unit(6), later: unit(2)}, life)
	check(result.life == [12, 13] and result.events[0].column == 3 and result.events[1].location == 1, "both sides hit through open slots in sweep order")
	result = Combat.resolve({a: unit(2), b: unit(2)}, life)
	check(result.board.is_empty() and result.life == life, "equal strength mutually destroys")
	var sick := unit(8)
	sick["live"]["summoning_sick"] = true
	result = Combat.resolve({a: sick, b: unit(2), later: sick}, life)
	check(result.events.is_empty() and result.life == life and result.board.size() == 3, "sick units cannot hit directly or trade, nor be bypassed")
	result = Combat.resolve({a: unit(2), b: sick}, life)
	check(result.events.is_empty(), "enemy summoning sickness freezes the pair symmetrically")
	var provoker := Vector3i(0, 0, 1)
	var normal := Vector3i(1, 0, 1)
	result = Combat.resolve({a: unit(9), b: unit(2), provoker: unit(7, ["provocacao"]), normal: unit(1)}, life)
	check(result.events.size() >= 2 and result.events[0].strikes[0].source == provoker and result.events[0].strikes[0].target == normal, "provoker retains own clash while replacing target's ordinary clash")
	check(result.events[1].strikes[0].source == provoker and result.events[1].strikes[0].target == b, "provoker redirects the lowest eligible enemy")
	check(result.board.has(a) and result.board[a].damage == 0, "target's original opponent did not take combat damage")
	check(result.life == [20, 7], "the abandoned normal opponent can hit face once its opposite dies")
	result = Combat.resolve({b: unit(2), provoker: unit(5, ["provocacao"])}, life)
	check(result.events[0].strikes[0].target == b and result.life == [20, 17], "open lane hits face with remaining power after the forced duel")
	result = Combat.resolve({a: unit(5, ["provocacao"]), b: unit(2)}, life)
	check(result.events.size() == 1, "provoking the same-column enemy never creates duplicate clash")
	if failures == 0:
		print("UCLA 3.5 positional combat OK")
	quit(failures)

func unit(power: int, keywords: Array = []) -> Dictionary:
	return {"definition": {"keywords": keywords}, "live": {}, "power": power, "damage": 0}

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
