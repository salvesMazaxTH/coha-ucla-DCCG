extends SceneTree
const Face := preload("res://scripts/ucla35/board_card_view.gd")
const Tags := preload("res://scripts/ucla35/visual/card_ability_tags.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var face := Face.new()
	root.add_child(face)
	var failures := 0
	var examples := {
		"eliel_vigia_da_aurora": "Reforço",
		"draco_lanca_aerea": "Infiltração",
		"espirito_carregado": "Infiltração",
	}
	for id: String in examples:
		var data := CardDB.card(id)
		face.present(data, int(data.power), 0)
		var printed := Tags.collect(face.card_definition)
		var wanted: Array[Dictionary] = printed.filter(func(tag): return tag.text == examples[id])
		var ok: bool = wanted.size() == 1 and wanted[0].color == Tags.KEYWORD_COLOR
		print(("PASS " if ok else "FAIL ") + id + ": " + examples[id] + " on the full face in yellow")
		failures += int(not ok)
	face.free()
	quit(failures)
