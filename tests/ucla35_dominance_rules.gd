extends SceneTree
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failed := 0

func ck(ok: bool, name: String) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failed += 1

func _initialize() -> void:
	var left := Vector3i(0, 0, 0)
	var right := Vector3i(0, 1, 0)
	var reserve := Vector3i(0, 3, 4)
	var enemy := Vector3i(1, 1, 0)
	var position := {left: {"power": 2}, right: {"power": 5}, enemy: {"power": 6, "damage": 2}, reserve: {"power": 30}}
	var center := Vector3i(0, Rules.MIDDLE_FIELD, 0)
	var first := Rules.settle(position, [2, 0], 5)
	ck(not first.checkpoint and first.scorer == -1 and first.stars == [2, 0], "first player finishing round three cannot score yet")
	var outcome := Rules.settle(position, [2, 0], 6)
	ck(outcome.totals == [[2, 0], [5, 4], [0, 0]], "use current Power and exclude reserve")
	ck(outcome.scorer == 0 and outcome.winner == 0 and outcome.stars == [3, 0], "third star wins")
	ck(outcome.board[enemy].damage == 0 and position[enemy].damage == 2, "clean only after scoring without mutating input")
	ck(Rules.settle(outcome.board, [0, 0], 6).scorer == -1 and Rules.settle({}, [0, 0], 6).scorer == -1, "split fields and empty ties do not score")
	var center_break: Dictionary = outcome.board.duplicate()
	center_break[center] = {"power": 1}
	ck(Rules.settle(center_break, [0, 0], 6).scorer == 0, "center breaks a split flank tie")
	ck(Rules.settle({left: {"power": 2}}, [0, 0], 6).scorer == 0, "one field against no others scores")
	var red := {Vector3i(1, 0, 0): {"power": 2}, enemy: {"power": 3}}
	ck(Rules.settle(red, [0, 1], 10).stars == [0, 2], "either seat can score")
	ck(Rules.settle(red, [0, 1], 8).stars == [0, 1], "non-checkpoint round cannot score")
	ck(Rules.settle({}, [2, 1], 22).winner == 0 and Rules.settle({}, [1, 1], 22).winner == 2, "last checkpoint resolves lead or match draw")
	for turn in range(1, 23):
		ck(Rules.settle({}, [0, 0], turn).checkpoint == (turn in [6, 10, 14, 18, 22]), "checkpoint cadence: %d" % turn)
	ck(Rules.move_targets(position, reserve).size() == 10, "reserve can enter any field except occupied slots")
	ck(not Rules.move_unit(position, left, Vector3i(0, 1, 3)) and not Rules.move_unit(position, left, Vector3i(1, 3, 0)), "no front-to-front or enemy reserve move")
	position[left].live = {"summoning_sick": true}
	ck(Rules.move_targets(position, left).is_empty(), "sick creature cannot move")
	position[left].live.clear()
	ck(Rules.move_unit(position, left, Vector3i(0, 3, 3)) and not position.has(left), "move into own reserve")
	ck(position[Vector3i(0, 3, 3)].live.exhausted and Rules.move_targets(position, Vector3i(0, 3, 3)).is_empty(), "movement exhausts")
	for col in 5:
		position[Vector3i(0, 3, col)] = {"power": 1}
	ck(Rules.move_targets(position, right).is_empty(), "full reserve has capacity five")
	var mobile := {left: {"power": 3, "definition": {"keywords": ["mobilidade"]}}, reserve: {"power": 1}}
	ck(Rules.move_targets(mobile, left).has(right) and Rules.move_targets(mobile, left).has(Vector3i(0,3,0)), "Mobilidade adds the other field without losing retreat")
	ck(Rules.move_unit(mobile, left, right) and mobile[right].live.exhausted and Rules.move_targets(mobile,right).is_empty(), "Mobilidade exhausts; no double move")
	ck(not Rules.move_by_effect(mobile, right, Vector3i(0, Rules.MIDDLE_FIELD, 2)), "forced movement cannot create a third center slot")
	quit(failed)
