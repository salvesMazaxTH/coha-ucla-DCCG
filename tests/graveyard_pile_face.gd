extends SceneTree

const ID := "pacto_de_mortalha"
var failed := 0
var clicks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failed += int(not ok)

func run() -> void:
	var source := {"uid": 7, "over": {"name":"Custom Pact", "cost": 2}}
	var pile := GraveyardPile.new().setup(3, ID, source, 0, 0.64)
	root.add_child(pile)
	var top := pile.get_child(0) as CardView
	var displayed := CardDB.card_for(top.card_id, top.inst)
	var reference := CardDB.card_for(ID, source)
	var compare := reference.duplicate()
	compare.name = ""
	ck(displayed == compare and displayed.art != "", "top miniature omits only the name, preserving its art and face")
	ck(source.over.name == "Custom Pact" and CardDB.card(ID).name != "" and top.uid == 7, "real instance, identity and catalog names are unchanged")
	var independent := CardView.new().setup(ID, source, 0.64)
	ck(CardDB.card_for(independent.card_id, independent.inst).name == "Custom Pact", "other CardView instances keep their names")
	independent.free()
	ck(pile.count == 3 and is_instance_valid(pile._badge) and pile._badge.pile == pile and top.mouse_filter == Control.MOUSE_FILTER_IGNORE, "count remains visible and miniature does not block the pile")
	pile.clicked.connect(func(): clicks += 1)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	pile._gui_input(press)
	ck(clicks == 1, "pile remains clickable")
	pile.queue_free()
	await process_frame
	quit(failed)
