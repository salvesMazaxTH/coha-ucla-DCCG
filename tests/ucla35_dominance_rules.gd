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
	var reserve := Vector3i(0, 2, 4)
	var enemy := Vector3i(1, 1, 0)
	var position := {left: {"power": 2}, right: {"power": 5}, enemy: {"power": 6, "damage": 2}, reserve: {"power": 30}}
	var first := Rules.settle(position, [2, 0])
	ck(first.pending == 0 and first.scorer == -1 and first.stars == [2, 0] and first.winner == -1, "first check only creates pending star")
	var outcome := Rules.settle(position, first.stars, first.pending)
	ck(outcome.totals == [[2, 0], [5, 4]], "use current Poder and exclude reserve")
	ck(outcome.scorer == 0 and outcome.winner == 0 and outcome.stars == [3, 0] and outcome.pending == -1, "third star wins")
	ck(outcome.board[enemy].damage == 0 and position[enemy].damage == 2, "clean only after scoring without mutating input")
	ck(Rules.settle(outcome.board, [0, 0]).scorer == -1 and Rules.settle({}, [0, 0]).scorer == -1, "split fields and empty ties do not score")
	ck(Rules.settle({left: {"power": 2}, Vector3i(1, 0, 0): {"power": 2}, right: {"power": 3}}, [0, 0]).scorer == -1, "nonzero tie blocks a star")
	var red := {Vector3i(1, 0, 0): {"power": 2}, enemy: {"power": 3}}
	var switched := Rules.settle(red, [0, 1], 0)
	ck(switched.pending == 1 and switched.stars == [0, 1], "opposite dominance replaces pending star")
	var second_red := Rules.settle(red, switched.stars, switched.pending)
	ck(second_red.stars == [0, 2] and second_red.pending == -1, "either seat can score")
	ck(Rules.settle(red, second_red.stars, second_red.pending).stars == [0, 2], "new point must build from the first check again")
	var split := Rules.settle(outcome.board, [2, 0], 0)
	ck(split.scorer == 0 and split.winner == 0 and split.pending == -1, "split fronts confirm the pending third star")
	ck(Rules.settle(outcome.board, [0, 0]).pending == -1, "one front without a claim cannot open a star")
	var tied_and_lost := Rules.settle({left: {"power": 2}, Vector3i(1,0,0): {"power": 2}, enemy: {"power": 3}}, [0, 0], 0)
	ck(tied_and_lost.pending == -1 and tied_and_lost.scorer == -1, "one tie and one loss cancel the pending star")
	var tied_and_won := Rules.settle({left: {"power": 2}}, [0, 0], 0)
	ck(tied_and_won.scorer == 0 and tied_and_won.stars == [1, 0], "one win and one tie still confirm")
	ck(Rules.settle({}, [0, 1], 1).pending == -1, "two empty ties cancel pending")
	ck(Rules.move_targets(position, reserve).size() == 8, "reserve can enter either front except occupied slots")
	ck(not Rules.move_unit(position, left, Vector3i(0, 1, 3)) and not Rules.move_unit(position, left, Vector3i(1, 2, 0)), "no front-to-front or enemy reserve move")
	position[left].live = {"summoning_sick": true}
	ck(Rules.move_targets(position, left).is_empty(), "sick creature cannot move")
	position[left].live.clear()
	ck(Rules.move_unit(position, left, Vector3i(0, 2, 3)) and not position.has(left), "move into own reserve")
	ck(position[Vector3i(0, 2, 3)].live.exhausted and Rules.move_targets(position, Vector3i(0, 2, 3)).is_empty(), "movement exhausts")
	for col in 5:
		position[Vector3i(0, 2, col)] = {"power": 1}
	ck(Rules.move_targets(position, right).is_empty(), "full reserve has capacity five")
	var mobile := {left: {"power": 3, "definition": {"keywords": ["mobilidade"]}}, reserve: {"power": 1}}
	ck(Rules.move_targets(mobile, left).has(right) and Rules.move_targets(mobile, left).has(Vector3i(0,2,0)), "Mobilidade adds the other field without losing retreat")
	ck(Rules.move_unit(mobile, left, right) and mobile[right].live.exhausted and Rules.move_targets(mobile,right).is_empty(), "Mobilidade exhausts; no double move")
	quit(failed)
