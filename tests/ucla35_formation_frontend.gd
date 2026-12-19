extends SceneTree

const OPENING := preload("res://scripts/ucla35/opening_match.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption and not node.is_queued_for_deletion():
		return node
	for child in node.get_children():
		var match_button := find_button(child, caption)
		if match_button != null:
			return match_button
	return null

func tap(node: Node, caption: String) -> bool:
	var button := find_button(node, caption)
	if button == null or button.disabled:
		ck(false, "missing actionable button " + caption)
		return false
	button.pressed.emit()
	return true

func launch(host: Control, kind: String) -> bool:
	if not tap(host.layer, kind):
		return false
	var selector := host.layer.find_child("FormatPickerButton",true,false) as Button
	if selector == null:
		ck(false, "missing format selector inside local play")
		return false
	selector.pressed.emit()
	var option := host.layer.find_child("ModeOption_formation",true,false) as Button
	if option == null:
		ck(false, "missing Formation dropdown option")
		return false
	option.pressed.emit()
	return true

func run() -> void:
	var frontend := load("res://scenes/ucla35_frontend.tscn") as PackedScene
	var host := frontend.instantiate()
	root.add_child(host)
	await process_frame
	if find_button(host.layer, "ENTRAR COMO CONVIDADO") != null:
		tap(host.layer, "ENTRAR COMO CONVIDADO")
		await process_frame
	ck(find_button(host.layer, "BATALHA DE FORMAÇÃO") == null and find_button(host.layer, "ONLINE") != null, "title remains clean; Formation is no longer a separate home entry")
	if not launch(host, "JOGAR CONTRA A IA"):
		quit(1)
		return
	await process_frame
	if not tap(host.layer, "MEUS DECKS DE FORMAÇÃO"):
		quit(1)
		return
	await process_frame
	ck(is_instance_valid(host._ucla35_builder) and host._ucla35_builder.ucla35_format == OPENING.FORMATION_FORMAT and not host._ucla35_builder.store.is_cloud(), "Formation has its own local deck builder")
	if is_instance_valid(host._ucla35_builder):
		host._ucla35_builder.closed.emit()
		await process_frame
		await process_frame
	var chooser := host.layer.find_child("FormatPickerButton",true,false) as Button
	ck(is_instance_valid(chooser) and chooser.text == "BATALHA DE FORMAÇÃO", "builder returns to the selected game format inside the local hub")
	var own: String = host.menu_screens.sel_deck
	ck(own.begins_with("ucla35:formation:") and DeckDB.get_deck(own).get("draw_cards", []).size() == 50, "deck hub selects valid Formation decks")
	var all_prebuilts := true
	for key in ["farol", "brasa", "enxame", "mortalha"]:
		var id := "ucla35:formation:prebuilt:" + String(key)
		all_prebuilts = all_prebuilts and host.menu_screens._hub_tiles.has(id) and DeckDB.get_deck(id).get("draw_cards", []).size() == 50
	ck(all_prebuilts, "four distinct legal Formation prebuilts appear in the real hub")
	ck(not host.menu_screens._hub_tiles.has("ucla35:prebuilt:farol"), "standard prebuilt is not in Formation hub")
	if not tap(host.layer, "PRÓXIMO: DECK DA IA"):
		quit(1)
		return
	await process_frame
	if not tap(host.layer, "JOGAR"):
		quit(1)
		return
	for i in range(140):
		await process_frame
		if is_instance_valid(host._ucla35_board):
			break
	ck(is_instance_valid(host._ucla35_board) and host._ucla35_board._is_formation() and not host._ucla35_board._hotseat and not host.online, "Formation starts an actual local match versus AI")
	if is_instance_valid(host._ucla35_board):
		host._ucla35_leave_board(true)
		await process_frame
	if not launch(host, "HOT-SEAT"):
		quit(1)
		return
	await process_frame
	ck(host.menu_screens.sel_deck.begins_with("ucla35:formation:") and host.menu_screens.hub_hotseat, "local two-player branch keeps Formation decks")
	if not tap(host.layer, "PRÓXIMO: DECK DO JOGADOR 2"):
		quit(1)
		return
	await process_frame
	if not tap(host.layer, "JOGAR"):
		quit(1)
		return
	for i in range(140):
		await process_frame
		if is_instance_valid(host._ucla35_board):
			break
	ck(is_instance_valid(host._ucla35_board) and host._ucla35_board._is_formation() and host._ucla35_board._hotseat and not host.online, "both humans launch Formation through Hot-seat")
	if is_instance_valid(host._ucla35_board):
		host._ucla35_leave_board(true)
		await process_frame
	host.menu_screens.show_hub(false)
	await process_frame
	ck(host.menu_screens.sel_deck.begins_with("ucla35:prebuilt:") and not host.menu_screens._hub_tiles.has(own) and host.layer.find_child("FormatPickerButton",true,false) == null, "online hub still shows only standard decks and no Formation selector")
	host.queue_free()
	await process_frame
	quit(failures)
