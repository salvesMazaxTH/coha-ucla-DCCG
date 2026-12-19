extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
var results: Array[int] = []

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, note: String) -> void:
	print(("PASS " if ok else "FAIL ") + note)
	failures += int(not ok)

func start(hotseat: bool, first: int) -> Control:
	var board := Board.instantiate()
	root.add_child(board)
	var d: Dictionary = Decks.data.brasa
	board.start_match(d.cards, d.domains, d.cards, d.domains, first, 71)
	board.combat_finished.connect(func(winner: int): results.append(winner))
	board.enable_local_play(hotseat)
	return board

func run() -> void:
	var versus_ai := start(false, 0)
	var button := versus_ai.find_child("ConcedeMatch",true,false) as Button
	ck(button.visible and not button.disabled, "local match shows Conceder")
	button.pressed.emit()
	var dialog := versus_ai.get_node_or_null("ConfirmConcede") as ConfirmationDialog
	ck(is_instance_valid(dialog) and versus_ai._winner == -1 and button.disabled, "opening the confirmation does not concede")
	if not is_instance_valid(dialog):
		quit(1)
		return
	dialog.canceled.emit()
	await process_frame
	ck(versus_ai._winner == -1 and not button.disabled and results.is_empty(), "cancel keeps the match going")
	button.pressed.emit()
	versus_ai.get_node("ConfirmConcede").confirmed.emit()
	var result: Control = versus_ai._game_over_overlay
	ck(versus_ai._winner == 1 and results == [1] and is_instance_valid(result), "confirmed concession awards a loss and emits the round result")
	ck(is_instance_valid(result) and result.find_child("ResultTitle",true,false).text == "DERROTA" and not button.visible, "normal defeat screen replaces the concede action")
	versus_ai.queue_free()
	await process_frame
	var hotseat := start(true, 1)
	button = hotseat.find_child("ConcedeMatch",true,false) as Button
	ck(button.disabled and is_instance_valid(hotseat._handoff), "no concession during private handoff")
	hotseat._accept_hotseat_handoff()
	button.pressed.emit()
	dialog = hotseat.get_node_or_null("ConfirmConcede") as ConfirmationDialog
	ck(is_instance_valid(dialog) and dialog.dialog_text.begins_with("Jogador 2"), "hotseat names the correct conceding seat")
	if is_instance_valid(dialog):
		dialog.confirmed.emit()
	ck(hotseat._winner == 0 and results == [1,0], "player two conceding awards the win to player one")
	hotseat.queue_free()
	await process_frame
	quit(failures)
