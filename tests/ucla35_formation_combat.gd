extends SceneTree

const Formation := preload("res://scripts/ucla35/formation_combat.gd")
const A0 := Vector3i(0, 0, 0)
const A3 := Vector3i(0, 0, 3)
const A4 := Vector3i(0, 0, 4)
const D0 := Vector3i(1, 0, 0)
const D2 := Vector3i(1, 0, 2)
const D4 := Vector3i(1, 0, 4)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	failures += int(not ok)

func unit(power: int, damage := 0, live := {}) -> Dictionary:
	return {"power": power, "damage": damage, "live": live.duplicate(), "definition": {}}

func run() -> void:
	var attackers: Array[Vector3i] = [A3, A0]
	var defenders: Array[Vector3i] = [D4, D0, D2]
	var board := {A0: unit(3), A3: unit(4), A4: unit(12), D0: unit(2, 0, {"exhausted":true}), D2: unit(4), D4: unit(3)}
	var preview := Formation.preview(board, attackers, defenders)
	var acted := Formation.resolve(board, attackers, defenders)
	ck(acted.outgoing == [7, 9] and acted.hits == preview.hits, "both formations snapshot outgoing Power; exhausted defender contributes")
	ck(acted.hits[0].target == D0 and acted.hits[0].assigned == 2 and acted.hits[1].target == D2 and acted.hits[1].assigned == 4 and acted.hits[2].target == D4 and acted.hits[2].assigned == 1, "reversed input and holes still allocate 2/4/1 left to right")
	ck(not acted.board.has(D0) and not acted.board.has(D2) and acted.board[D4].damage == 1 and not acted.board.has(A0) and not acted.board.has(A3), "both sets of casualties land even when most original combatants die")
	ck(acted.board.has(A4) and not acted.board[A4].live.has("exhausted") and not board[A0].live.has("exhausted") and board[D4].damage == 0, "nonparticipants untouched and preview/resolution do not mutate the source board")

	board = {A0: unit(10), D0: unit(4, 2, {"shield": true}), D2: unit(3), D4: unit(2)}
	attackers = [A0]
	acted = Formation.resolve(board, attackers, defenders)
	ck(acted.hits[0].assigned == 2 and acted.hits[0].shielded and acted.board[D0].damage == 2 and not acted.board[D0].live.shield and not acted.board.has(D2), "shield absorbs assigned portion; prior marked damage reduces the assigned portion")

	board = {A0: unit(9), D0: unit(3), D2: unit(3), D4: unit(3)}
	acted = Formation.resolve(board, attackers, defenders, ["first_damage_reduce"], [false, true])
	ck(acted.damage_reduction_spent == [true, true] and acted.wards_spent == [false, true] and acted.board[D0].damage == 2 and acted.board[D2].damage == 2 and not acted.board.has(D4), "field mitigation and activated survival each apply once per side")

	board = {A0: unit(4), D0: unit(4, 0, {"frozen":true}), D2: unit(3)}
	acted = Formation.resolve(board, attackers, defenders)
	ck(acted.outgoing == [4, 3] and not acted.board.has(D0) and acted.board[D2].damage == 0 and acted.board[A0].live.exhausted, "freeze zeroes outgoing Power but retains lethal threshold; surviving attacker is exhausted")

	acted = Formation.resolve({A0:unit(4)}, attackers, defenders)
	ck(acted.hits.is_empty() and not acted.board[A0].live.has("exhausted"), "an empty opponent field does not start a battle")
	quit(failures)
