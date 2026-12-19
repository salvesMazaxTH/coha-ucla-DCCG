extends SceneTree

const Scoring := preload("res://scripts/ucla35/formation_stars.gd")

var _fail := 0

func check(ok: bool, text: String) -> void:
	print(("PASS " if ok else "FAIL ") + text)
	if not ok:
		_fail += 1

func _initialize() -> void:
	var s := Scoring.new()
	var a := [[6, 1], [1, 4], [4, 0]]
	var b := [[1, 6], [4, 1], [0, 4]]
	var tie := [[0, 0], [1, 1], [2, 2]]
	var initial := [0, 0]
	var result := s.end_turn(initial, 0, a, 1)
	check(result.awarded == 0 and s.pending_fields(0) == [0, 2], "first seat arms two fields without scoring immediately")
	result = s.end_turn(initial, 1, a, 2)
	check(result.scorer == 0 and result.route == "occupation" and result.stars == [1, 0] and initial == [0, 0], "first seat scores only after full enemy turn")
	var after_takeover := [[4, 1], [4, 0], [4, 2]]
	var attempt := s.conquest(result.stars, 0, 1, a, after_takeover, 3)
	check(attempt.awarded == 0 and not s.has_conquered(0, 1), "occupation consumes next own-turn quota without spending conquest")
	attempt = s.conquest(result.stars, 0, 1, a, after_takeover, 5)
	check(attempt.stars == [2, 0] and attempt.route == "conquest" and s.has_conquered(0, 1), "same field eligible next turn and only marked on real award")
	check(s.conquest(attempt.stars, 0, 1, a, after_takeover, 7).awarded == 0, "no repeated conquest of same field by same seat")

	s.reset()
	check(s.end_turn(initial, 1, b, 1).awarded == 0, "rotated starter gets same opportunity")
	result = s.end_turn(initial, 0, b, 2)
	check(result.stars == [0, 1] and result.fields == [0, 2], "rotated first seat has symmetric timing")

	s.reset()
	s.end_turn(initial, 0, a, 1)
	check(s.end_turn(initial, 1, [[2, 2], [3, 1], [4, 0]], 2).awarded == 0, "cannot substitute a new field for a tied member of the locked pair")
	check(s.pending_fields(0).is_empty(), "failed occupation expires")
	check(s.conquest(initial, 0, 1, tie, after_takeover, 3).awarded == 0, "neutral field is not conquest")
	check(s.conquest(initial, 0, 1, a, tie, 3).awarded == 0, "postbattle tie is not control")
	check(s.conquest(initial, 0, 1, a, after_takeover, 3, true).awarded == 0 and not s.has_conquered(0, 1), "a blocked award does not consume the field")
	check(s.conquest([4, 0], 0, 1, a, after_takeover, 3).winner == 0, "fifth star from conquest wins immediately")

	s.reset()
	s.end_turn([4, 0], 0, a, 1)
	result = s.end_turn([4, 0], 1, a, 2)
	check(result.winner == 0 and result.stars == [5, 0], "fifth star from occupation wins")
	s.reset()
	s.end_turn(initial, 1, [[2, 6], [2, 7], [0, 9]], 2)
	check(s.pending_fields(1) == [2, 1], "with all fields controlled, two greatest leads are locked")
	check(s.end_turn(initial, 0, b, 3, true).awarded == 0, "a blocked occupation does not score")
	s.reset()
	s.end_turn(initial, 0, tie, 1)
	check(s.end_turn(initial, 1, b, 2).awarded == 0, "second seat also waits for opponent even across numbered rounds")
	check(s.end_turn(initial, 0, b, 3).stars == [0, 1], "second seat gets the full response interval across rounds")
	s.reset()
	s.end_turn(initial, 0, a, 1)
	s.observe([[1, 1], [1, 4], [4, 0]])
	s.observe(a)
	check(s.pending_fields(0).is_empty() and s.end_turn(initial, 1, a, 2).awarded == 0, "a temporary tie breaks occupation even after recapture")
	s.reset()
	result = s.grant(initial, 0, 1)
	check(result.stars == [1, 0] and result.route == "bonus", "direct card award uses the common quota")
	check(s.conquest(result.stars, 0, 1, a, after_takeover, 1).awarded == 0, "conquest cannot stack with a card-granted star")
	check(s.grant(result.stars, 0, 1).awarded == 0, "consecutive card-granted stars cannot bypass quota")
	quit(_fail)
