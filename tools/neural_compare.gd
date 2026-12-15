extends SceneTree
## godot --headless --path . -s tools/neural_compare.gd -- model.json pairs deck_a deck_b seed
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4 or not FileAccess.file_exists(args[0]) or not DeckDB.has(args[2]) or not DeckDB.has(args[3]):
		printerr("Uso: neural_compare.gd -- modelo.json pares deck_a deck_b [semente]")
		quit(1)
		return
	var model = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not model is Dictionary:
		printerr("Modelo inválido")
		quit(1)
		return
	NeuralPosition._model = model
	NeuralPosition._loaded = true
	if not NeuralPosition.available():
		printerr("Modelo incompatível")
		quit(1)
		return
	var wins := 0
	var losses := 0
	var draws := 0
	var unfinished := 0
	var seed_offset := int(args[4]) if args.size() > 4 else 50000
	var started := Time.get_ticks_msec()
	for i in int(args[1]):
		for neural_seat in 2:
			var game := GameState.new(args[2], args[3], seed_offset + i, i % 2)
			game.players[neural_seat]["neural_experimental"] = true
			var steps := 0
			while game.phase != "over" and steps < 5000:
				steps += 1
				if SimpleAI.step(game, game.decider()).is_empty():
					break
			if game.phase != "over":
				unfinished += 1
			elif game.winner == 2:
				draws += 1
			elif game.winner == neural_seat:
				wins += 1
			else:
				losses += 1
			SimpleAI._release_frenzy_preview(game)
	print("Rede: %d vitórias, %d derrotas, %d empates, %d incompletas; %.1f s" % [wins, losses, draws, unfinished, (Time.get_ticks_msec() - started) / 1000.0])
	quit(0 if unfinished == 0 else 1)
