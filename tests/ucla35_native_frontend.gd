extends SceneTree
var failed := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failed += 1
func button_in(node: Node, text: String) -> Button:
	if node is Button and node.text == text and not node.is_queued_for_deletion():
		return node
	for kid in node.get_children():
		var hit := button_in(kid,text)
		if hit != null:
			return hit
	return null
func tap(node: Node,text: String) -> bool:
	var button := button_in(node,text)
	if button == null or button.disabled:
		ck(false,"missing actionable button "+text)
		return false
	button.pressed.emit()
	return true
func run() -> void:
	var scene := load("res://scenes/ucla35_frontend.tscn") as PackedScene
	var host := scene.instantiate()
	root.add_child(host)
	await process_frame
	ck(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/ucla35_frontend.tscn","native home is the project entrypoint")
	ck(button_in(host.layer,"ENTRAR COMO CONVIDADO") != null and host.ucla35_frontend and is_instance_valid(host.net),"native guest entry and multiplayer client available")
	if not tap(host.layer,"ENTRAR COMO CONVIDADO"):
		quit(1); return
	await process_frame
	ck(button_in(host.layer,"HOT-SEAT") != null and button_in(host.layer,"MEUS DECKS") != null and button_in(host.layer,"ONLINE") != null and not button_in(host.layer,"ONLINE").disabled,"native home exposes local and online modes")
	tap(host.layer,"MEUS DECKS")
	await process_frame
	ck(is_instance_valid(host._ucla35_builder) and host._ucla35_builder.ucla35_mode and host._ucla35_builder._view == "list","Meus Decks opens original native builder in 3.5 mode")
	if is_instance_valid(host._ucla35_builder):
		host._ucla35_builder.closed.emit()
		await process_frame
	tap(host.layer,"JOGAR CONTRA A IA")
	await process_frame
	ck(host.menu_screens.sel_deck == "ucla35:prebuilt:farol" and host.menu_screens._hub_tiles.size() >= 2 and host.hub_scroll is ScrollContainer,"original showcase and grid for the 3.5 decks")
	host.menu_screens._open_decklist(host.menu_screens.sel_deck)
	await process_frame
	ck(is_instance_valid(host.decklist_view) and host.decklist_view._counts_line().begins_with("20 "),"original decklist shows 20 actual cards without Leader")
	host.decklist_view.card_chosen.emit("istrava_voz_do_pacto")
	await process_frame
	ck(is_instance_valid(host._ucla35_catalog_overlay),"decklist card opens actual 3.5 inspection")
	host._ucla35_close_catalog_card()
	host.menu_screens.close_decklist()
	host.menu_screens.show_hub(true,"",true)
	await process_frame
	ck(host.menu_screens._hub_tiles.has(""),"opponent step includes random deck")
	tap(host.layer,"Melhor de 3")
	host.menu_screens.first_choice="me"
	tap(host.layer,"JOGAR")
	for i in range(120):
		await process_frame
		if is_instance_valid(host._ucla35_board):
			break
	ck(is_instance_valid(host._ucla35_board) and host._ucla35_board._priority.active == 0 and host.g == null,"original load flow starts actual 3.5 board, respecting first player")
	ck(host._ucla35_series != null and host._ucla35_board._local_play and not host._ucla35_board._hotseat,"native Best of 3 reaches 3.5 series")
	host._ucla35_round_finished(0)
	ck(host._ucla35_series.score == [1,0],"series records win")
	host._ucla35_leave_result()
	ck(is_instance_valid(host._ucla35_board) and host._ucla35_series.game_no == 2 and host._ucla35_board._priority.active == 1,"next native series game alternates who begins")
	host._ucla35_leave_board(true)
	tap(host.layer,"HOT-SEAT")
	await process_frame
	host.menu_screens.show_hub(true,"",true)
	tap(host.layer,"JOGAR")
	for i in range(120):
		await process_frame
		if is_instance_valid(host._ucla35_board):
			break
	ck(is_instance_valid(host._ucla35_board) and host._ucla35_board._hotseat and host._ucla35_series == null,"native hotseat path starts two humans, not AI")
	host.queue_free()
	await process_frame
	quit(failed)
