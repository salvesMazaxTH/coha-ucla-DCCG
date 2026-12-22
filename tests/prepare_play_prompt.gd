extends SceneTree

const SOURCE := "ysolde_estocada"
var failures := 0
var main: Variant


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)


func _fixture(orbs: int, id := SOURCE) -> Card:
	main.start_match(false, "fogo", "agua")
	var state: GameState = main.g
	state.mulligan(0, [])
	state.mulligan(1, [])
	state.active = 0
	state.priority = 0
	state.phase = "main"
	state.step = "main1"
	state.window = ""
	state.self_response_enabled = false
	state.stack.clear()
	state.players[0]["hand"].clear()
	var sources: Array = []
	for i in orbs:
		sources.append(true)
	state.players[0]["mana_sources"] = sources
	state._sync_mana(0)
	var c := Card.new(state._uid(), id, 0, "hand")
	state.players[0]["hand"].append(c)
	state.flush_events()
	main.viewer = 0
	main.pending_pass = false
	main.render_table()
	return c


func _drop(c: Card, above_line := true) -> void:
	var view: CardView = main.views[c.uid]
	view.input_position = main.layer.get_global_transform() * Vector2(520, 550 if above_line else 1400)
	main._hand_drag_end(view)


func _button(name_value: String) -> Button:
	var matches: Array[Node] = main.layer.find_children(name_value, "Button", true, false)
	return matches.back() as Button if not matches.is_empty() else null


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var c := _fixture(2)
	_drop(c, false)
	_check(main.option_prompt.is_empty(), "dropping back over the hand does not ask")
	_drop(c)
	_check(main.option_prompt.get("prepare_choice", false), "the real drop handler opens the Preparar choice")
	var yes := _button("ActivateEffect")
	var no := _button("SkipEffect")
	_check(yes != null and no != null and yes.text == "Preparar (2)" and no.text == "Jogar normalmente", "buttons show the actual choice and cost")
	_check(main.find_child("OptionalSourceCard", true, false) != null, "the same illustrated optional overlay shows the source card")
	_check(c.zone == "hand" and main.g.budget(0, false) == 2, "no move or payment before the choice")
	if yes == null or no == null:
		quit(1)
		return
	main._close_option_prompt()
	_check(c.zone == "hand" and main.g.budget(0, false) == 2 and main.option_prompt.is_empty(), "cancel keeps the card and Momentum")
	_drop(c)
	_button("ActivateEffect").pressed.emit()
	_check(c.zone == "exile" and c.prepared_turn == main.g.turn and main.g.budget(0, false) == 0, "Preparar pays the right cost and exiles the original instance")
	_check(main.option_prompt.is_empty(), "Prepare closes the prompt")

	c = _fixture(2)
	_drop(c)
	_button("SkipEffect").pressed.emit()
	_check(c not in main.g.players[0]["hand"] and c not in main.g.players[0]["exile"] and main.g.budget(0, false) == 0,
		"Jogar normalmente follows the normal play and pays only its cost")
	_check(main.option_prompt.is_empty(), "the normal route does not reopen the prompt")

	c = _fixture(1)
	_drop(c)
	_check(main.option_prompt.is_empty() and c.zone == "hand", "when neither action is affordable the card stays in hand without a choice")
	c = _fixture(2, "sineiro_sem_pressa")
	_drop(c)
	_check(main.option_prompt.is_empty() and c not in main.g.players[0]["hand"], "a card without Preparar is still played directly")
	await process_frame
	main.queue_free()
	await process_frame
	quit(1 if failures > 0 else 0)
