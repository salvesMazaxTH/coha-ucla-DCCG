extends Node

class MockTable:
	extends Control
	var fx := Control.new()

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var table := MockTable.new()
	add_child(table)
	table.add_child(table.fx)
	var source := Control.new()
	var target := Control.new()
	table.add_child(source)
	table.add_child(target)
	source.position = Vector2(100, 400)
	target.position = Vector2(400, 100)
	source.size = Vector2(100, 150)
	target.size = Vector2(100, 150)
	var start := source.position
	var library := FxLibrary.new(table)
	var shots := FxShots.new(table, library)
	for scale in [1.0, 0.5]:
		library.fx_scale = scale
		var flight := shots.spectral_slash(source, target, 0.0)
		if flight <= 0.0 or table.fx.get_child_count() != 1:
			push_error("opening visual did not initialize")
			get_tree().quit(1)
			return
		await get_tree().create_timer(flight + 0.05).timeout
		if source.position != start or table.fx.get_child_count() != 1:
			push_error("source moved or visual ended early")
			get_tree().quit(1)
			return
		await get_tree().create_timer(0.65).timeout
		if table.fx.get_child_count() != 0 or source.position != start:
			push_error("opening visuals leaked or moved the source")
			get_tree().quit(1)
			return
		print("PASS spectral strike remains still, cleans up, quality ", scale)
	table.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)
