extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func _view_card(g: GameState, uid: int) -> Dictionary:
	for item: Dictionary in StateView.snapshot(g, 0)["players"][1]["hand"]:
		if int(item["uid"]) == uid:
			return item
	return {}


func _run() -> void:
	root.size = Vector2i(1280, 827)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.flush_events()
	var hidden: Card = game.players[1]["hand"][0]
	check(_view_card(game, hidden.uid).get("card_id", "?") == "", "ordinary hand card is masked")

	game._begin_look(1, 2, 0)
	var picked_uid := int(game.pending_search["cards"][0]["uid"])
	var other_uid := int(game.pending_search["cards"][1]["uid"])
	var private_look: Dictionary = StateView.snapshot(game, 0)["pending_search"]
	check(private_look["cards"].all(func(info): return info["card_id"] == ""), "private look remains masked")
	game.choose_search(1, picked_uid)
	var picked := game._hand_card(1, picked_uid)
	check(picked != null and picked.revealed_in_hand, "revealed search result stays visible in hand")
	check(game._hand_card(1, other_uid) == null, "unpicked option never enters the hand")
	picked.discount = 11
	var known := _view_card(game, picked_uid)
	check(known == {"uid": picked_uid, "card_id": picked.card_id, "revealed_in_hand": true}, "opponent sees identity but not private modifiers")

	var remote := RemoteState.new("fogo", "agua")
	remote.apply_snapshot(JSON.parse_string(JSON.stringify(StateView.snapshot(game, 0))))
	main.g = remote
	main.render_table()
	var visible_view: CardView = main.enemy_hand_backs[picked_uid]
	var hidden_view: CardView = main.enemy_hand_backs[hidden.uid]
	check(not visible_view.face_down and visible_view.rotation == 0.0 and visible_view.card_id == picked.card_id, "online table renders known copy face up and upright")
	check(visible_view.left_clicked.is_connected(main.table_overlays.show_overlay) and not main.views.has(picked_uid), "face-up copy is inspectable, not targetable")
	check(hidden_view.face_down and hidden_view.card_id.is_empty(), "other copies remain face down")
	main.g = game
	main.render_table()
	check(not main.enemy_hand_backs[picked_uid].face_down and main.enemy_hand_backs[hidden.uid].face_down, "offline table follows the same visibility rule")
	game.turn += 2
	check(_view_card(game, picked_uid)["card_id"] == picked.card_id, "reveal survives turn changes")

	game._begin_enemy_hand_bottom(0, 0, 0)
	check(_view_card(game, hidden.uid)["card_id"] == hidden.card_id, "explicit look at opponent hand reveals those exact copies")
	game.choose_search(0, picked_uid)
	check(not picked.revealed_in_hand and _view_card(game, picked_uid).is_empty(), "sending to deck hides the copy")
	game.players[1]["deck"].erase(picked)
	game.players[1]["deck"].push_back(picked)
	game._draw(1, 1)
	check(_view_card(game, picked_uid)["card_id"] == "", "a later normal redraw of the same copy stays hidden")
	check(_view_card(game, hidden.uid)["card_id"] == hidden.card_id, "other revealed cards remain known")
	main.render_table()
	check(main.enemy_hand_backs[picked_uid].face_down and not main.enemy_hand_backs[hidden.uid].face_down, "fan updates without losing other known cards")

	main.queue_free()
	await process_frame
	quit(failures)
