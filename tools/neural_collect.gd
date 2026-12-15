extends SceneTree
## godot --headless --path . -s tools/neural_collect.gd -- output.jsonl games deck_a deck_b seed

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		printerr("Uso: neural_collect.gd -- arquivo.jsonl partidas deck_a deck_b [semente]")
		quit(1)
		return
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null or not DeckDB.has(args[2]) or not DeckDB.has(args[3]):
		printerr("Arquivo ou deck inválido")
		quit(1)
		return
	var completed := 0
	var abandoned := 0
	var seed_offset := int(args[4]) if args.size() > 4 else 1
	for match_index in int(args[1]):
		var seed_value := seed_offset + match_index
		var g := GameState.new(args[2], args[3], seed_value, match_index % 2)
		var samples: Array = []
		var steps := 0
		while g.phase != "over" and steps < 5000:
			var p := g.decider()
			if steps % 4 == 0:
				samples.append({"player": p, "features": NeuralPosition.features(g, p)})
			steps += 1
			if SimpleAI.step(g, p).is_empty():
				break
		if g.phase == "over":
			completed += 1
			for sample: Dictionary in samples:
				sample["result"] = 0.5 if g.winner == 2 else (1.0 if g.winner == sample["player"] else 0.0)
				sample["match"] = seed_value
				sample["decks"] = [args[2], args[3]]
				file.store_line(JSON.stringify(sample))
		else:
			abandoned += 1
		g._bus = null
		g._stack_system = null
		g._combat_system = null
	file.close()
	print("Concluídas: %d; incompletas: %d" % [completed, abandoned])
	quit(0 if completed > 0 else 1)
