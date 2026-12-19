extends SceneTree

const BOARD := preload("res://scenes/ucla35_board.tscn")
const WIRE := preload("res://scripts/ucla35/online_wire.gd")
const PREBUILTS := preload("res://data/ucla35/prebuilts.json")
const ENEMY := Vector3i(0, 0, 2)
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, title: String) -> void:
	print(("PASS " if ok else "FAIL ") + title)
	fails += 0 if ok else 1

func run() -> void:
	var b := BOARD.instantiate()
	root.add_child(b)
	b.size = Vector2(1440, 1130)
	b._layout()
	var hud: Control = b._stack_hud
	ck(is_instance_valid(hud) and hud.get_parent() == b._canvas, "stack HUD mounted in actual board")
	var d: Dictionary = PREBUILTS.data.farol
	b.start_match(d.cards, d.domains, d.cards, d.domains, 1, 5)
	b.set_card_at(ENEMY.x, ENEMY.y, ENEMY.z, CardDB.card("lobo_de_tapete"), 3)
	b._update_combat_button()
	ck(not hud.visible, "no persistent stack panel without a pending response")
	b._priority.request_combat()
	b._update_combat_button()
	ck(hud.visible and hud._header.text.contains("VAZIA") and not hud.has_card_face() and hud._summary.text.contains("Nenhum"), "legitimate empty response does not imply there is a spell")
	b._priority.reset(1)
	var fire := {"id":"bola_de_fogo","seat":1,"target":ENEMY}
	ck(b._priority.play(1, "rapido", fire), "setup real priority window")
	b._update_combat_button()
	ck(hud.visible and hud.has_card_face() and hud._face.card_name == "Bola de Fogo" and hud._title.text.contains("OPONENTE"), "opponent spell has a public source/card name")
	ck(hud._face.card_art_path.ends_with("bola_de_fogo.webp") and hud._face.size.y >= 170.0 and hud.size.y <= 205.0, "stack uses full art card face at the tray scale")
	ck(hud._summary.text.contains("Lobo de Tapete") and hud._summary.text.contains("Esquerda") and hud._aim == [b._slots[ENEMY]], "declared creature and field are called out and outlined")
	for is_pressed in [true, false]:
		var touch_click := InputEventMouseButton.new()
		touch_click.button_index = MOUSE_BUTTON_LEFT
		touch_click.pressed = is_pressed
		touch_click.position = hud._face.get_rect().get_center()
		hud._gui_input(touch_click)
	ck(is_instance_valid(b._card_overlay), "tap on public stack card opens its normal full inspection")
	b.close_card_overlay()
	var counter := {"id":"negacao_de_neraqa","seat":0,"target":b._priority.stack[0].sid}
	ck(b._priority.play(0, "instantaneo", counter), "setup real counter response")
	b._update_combat_button()
	ck(hud._header.text.contains("2") and hud._summary.text == "Alvo na Pilha: Bola de Fogo" and hud._aim.is_empty(), "counter target is a named stack item, not a board slot")
	hud._expanded = true
	hud._refresh_expanded()
	ck(hud._rows.get_child_count() == 1 and hud._rows.get_child(0).get_child(0).card_name == "Bola de Fogo", "underlying pending spell can be expanded")
	b._priority.reset(1)
	b._priority.play(1, "lento", {"id":"pira_mundo","seat":1,"target":3})
	b._update_combat_button()
	ck(hud._summary.text.contains("Retaguarda") and hud._aim == [b._reserve_panels[0]], "area spell highlights a reserve rather than a unit")
	var spell: Dictionary = b._priority.stack[0]
	ck(WIRE.relative_item(spell, 0).target == 3 and WIRE.relative_item(spell, 1).target == 4, "both clients see the reserve on the correct side")
	ck(WIRE.relative_item({"id":"pira_mundo","seat":1,"target":2}, 1).target == 2 and WIRE.relative_item({"id":"contracorrente","seat":1,"target":4}, 1).target == 4, "projection preserves field ids and counter stack ids")
	b._priority.reset(1)
	b._update_combat_button()
	ck(not hud.visible and hud._aim.is_empty(), "all targeting embellishments clear as stack empties")
	b.queue_free()
	await process_frame
	quit(fails)
