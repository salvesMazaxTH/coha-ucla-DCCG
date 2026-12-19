extends SceneTree
const Plate := preload("res://scripts/ucla35/battlefield_location_view.gd")
const Rotation := preload("res://scripts/ucla35/battlefield_rotation.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var plate := Plate.new()
	plate.size = Vector2(510, 65)
	plate.set_location("Esquerda", "Revela no segundo turno", false)
	root.add_child(plate)
	assert(plate._name.text == "Esquerda")
	assert(plate._summary.text == "Revela no segundo turno")
	assert(plate._summary.max_lines_visible == -1)
	assert(plate._flash == 0.0)
	var long_rule := "When a creature moves here, repeat its printed on-enter effect. A second sentence confirms that the current rule can overflow safely."
	plate.set_location("Portao da Segunda Chegada", long_rule, true, true)
	assert(is_equal_approx(plate._flash, 1.0))
	assert(plate.tooltip_text.ends_with(long_rule))
	plate.set_location("Portao da Segunda Chegada", long_rule, true, true)
	assert(is_instance_valid(plate._animation))
	plate.size.y = 64
	assert(plate._summary.text == long_rule and plate._summary.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING)
	await create_timer(0.85).timeout
	assert(is_zero_approx(plate._flash))
	assert(plate._summary.get_line_count() > 1 and plate._summary.get_visible_line_count() == plate._summary.get_line_count())
	for dimensions in [Vector2(510, 63), Vector2(626, 59)]:
		plate.size = dimensions
		for id in Rotation.IDS:
			var info: Dictionary = Rotation.info(id)
			plate.set_location(info.name, info.text, true)
			await process_frame
			assert(plate._summary.get_visible_line_count() == plate._summary.get_line_count(), "Rule clipped: %s at %s" % [id, dimensions])
	plate.queue_free()
	await process_frame
	print("PASS battlefield rules plate: hidden, reveal, tooltip, compact and expanded layouts")
	quit()
