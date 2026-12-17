extends SceneTree
const Rotation := preload("res://scripts/ucla35/battlefield_rotation.gd")

var failures := 0

func check(condition: bool, note: String) -> void:
	if not condition:
		failures += 1
		push_error(note)


func _initialize() -> void:
	var state := Rotation.new()
	var replay := Rotation.new()
	var seen_effects := {}
	var seen_sides := {}
	check(Rotation.IDS.size() == 21, "The rotation pool has 21 effects")
	check(state.advance(0, 2) == -1, "Uninitialized state cannot reveal")
	for seed in range(-8, 56):
		for first: int in [0, 1]:
			state.reset(seed, first)
			replay.reset(seed, first)
			check(state.active_effects == ["", ""], "Both fields start hidden")
			check(state.advance(first, 1) == -1, "No effect is revealed on the first turn")
			check(state.advance(1 - first, 2) == -1, "The other seat cannot reveal a field")
			check(state.advance(first, 2) == 0 and state.active_effects[1] == "", "Left reveals on the first seat's second turn")
			check(replay.advance(first, 2) == 0 and replay.active_effects == state.active_effects, "Initial reveal is repeatable from seed")
			check(state.advance(first, 2) == -1, "Repeated turn callbacks are idempotent")
			check(state.advance(1 - first, 3) == -1, "The other seat cannot reveal the right field")
			check(state.advance(first, 3) == 1, "Right reveals on the first seat's third turn")
			check(replay.advance(first, 3) == 1 and replay.active_effects == state.active_effects, "Second reveal is repeatable from seed")
			var before := state.active_effects.duplicate()
			check(before[0] != before[1], "The two opening effects are distinct")
			check(state.advance(1 - first, 4) == -1, "Only the first seat can cause the middle change")
			var swap := state.advance(first, 4)
			check(swap in [0, 1], "The fourth turn changes one side")
			if swap in [0, 1]:
				seen_sides[swap] = true
				check(state.active_effects[1 - swap] == before[1 - swap], "The unaffected side stays fixed")
				check(not state.active_effects[swap] in before, "Replacement is a third distinct effect")
			check(replay.advance(first, 4) == swap and replay.active_effects == state.active_effects, "Replacement and side are repeatable from seed")
			check(state.advance(first, 4) == -1 and state.advance(first, 5) == -1, "There is only one swap per match")
			for id: String in before + state.active_effects:
				seen_effects[id] = true
	for id: String in Rotation.IDS:
		var effect := Rotation.info(id)
		check(not String(effect.get("name", "")).is_empty() and not String(effect.get("text", "")).is_empty(), "All effects have display data: " + id)
	check(Rotation.info("unknown").is_empty(), "Unknown effects have no display data")
	check(seen_sides.size() == 2 and seen_effects.size() == Rotation.IDS.size(), "Sampled seeds reach both sides and the whole catalog")
	if failures == 0:
		print("PASS: battlefield rotation (21 definitions, 128 matches)")
	quit(1 if failures > 0 else 0)
