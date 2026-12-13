extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(condition: bool, message: String) -> void:
	print(("PASS " if condition else "FAIL ") + message)
	if not condition:
		failures += 1

func x_step(a: Control, b: Control) -> float:
	return b.position.x - a.position.x

func _run() -> void:
	root.size = Vector2i(1024, 768)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.mulligan(0, [])
	game.mulligan(1, [])
	var p: int = main.viewer
	var hand: Array = game.players[p]["hand"]
	hand.clear()
	var baseline: Array[Card] = []
	for id in ["lobo_de_tapete", "consagracao", "jack", "lucien"]:
		var card := Card.new(game._uid(), id, p, "hand")
		baseline.append(card)
		hand.append(card)
	game.flush_events()
	main.render_table()
	await process_frame
	game._draw(p, 2)
	var events := game.flush_events()
	var first: Card = hand.pop_at(4)
	var second: Card = hand.pop_at(4)
	hand.insert(1, first)
	hand.insert(3, second)
	main._play_events(events)
	var a: CardView = main.views[baseline[0].uid]
	var b: CardView = main.views[baseline[1].uid]
	var c: CardView = main.views[baseline[2].uid]
	var d: CardView = main.views[baseline[3].uid]
	var x: CardView = main.views[first.uid]
	var y: CardView = main.views[second.uid]
	ck(not x.visible and not y.visible, "draws start off the fan")
	ck(absf(x_step(a, b) - x_step(b, c)) < 1.0 and absf(x_step(b, c) - x_step(c, d)) < 1.0, "two mid-hand draws leave no holes before takeoff")
	await create_timer(1.35).timeout
	ck(x.visible and y.visible and x_step(a, x) > 0.0 and x_step(x, b) > 0.0 and x_step(b, y) > 0.0 and x_step(y, c) > 0.0, "draws land in their real hand order")
	ck(main.views[first.uid].position.is_equal_approx(main.views[first.uid].get_meta("rest")["pos"]), "landing restores canonical rest pose")

	var exiled := Card.new(game._uid(), "bard", p, "exile")
	exiled.card_id = "consagracao"
	exiled.prepared_turn = game.turn
	game.players[p]["exile"].append(exiled)
	main.render_table()
	await process_frame
	var shelf: CardView = main.views[exiled.uid]
	var last: CardView = main.views[baseline.back().uid]
	ck(is_zero_approx(shelf.rotation) and x_step(last, shelf) > x_step(main.views[baseline[2].uid], last) + 10.0, "actual Exile retains its distinct gap")
	main.queue_free()
	await process_frame
	quit(failures)
