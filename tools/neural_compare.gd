extends SceneTree
## godot --headless --path . -s tools/neural_compare.gd -- model.json pairs deck_a deck_b [seed] [results.jsonl] [plain|enter]
## With a results path, also run unmodified SimpleAI on the same seed and starting seat.
const MAX_STEPS := 5000

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4 or not FileAccess.file_exists(args[0]) or not DeckDB.has(args[2]) or not DeckDB.has(args[3]) or not args[1].is_valid_int() or int(args[1]) < 1:
		printerr("Uso: neural_compare.gd -- modelo.json pares deck_a deck_b [semente] [resultados.jsonl]")
		quit(1)
		return
	var policy := args[6] if args.size() > 6 else "plain"
	if policy not in ["plain", "enter"]:
		printerr("Política experimental inválida; use plain ou enter.")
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
	var out: FileAccess
	if args.size() > 5:
		if FileAccess.file_exists(args[5]):
			printerr("O arquivo de resultados já existe; use um nome novo.")
			quit(1)
			return
		out = FileAccess.open(args[5], FileAccess.WRITE)
		if out == null:
			printerr("Não foi possível criar o arquivo de resultados.")
			quit(1)
			return
	var wins := 0
	var losses := 0
	var draws := 0
	var unfinished := 0
	var baseline_unfinished := 0
	var seed_offset := int(args[4]) if args.size() > 4 else 50000
	var started := Time.get_ticks_msec()
	for i in int(args[1]):
		var seed_value := seed_offset + i
		var first := posmod(seed_value, 2)
		var baseline: Dictionary = {}
		if out != null:
			baseline = _run(args[2], args[3], seed_value, first, -1)
			baseline_unfinished += int(not baseline["complete"])
		var trials: Array[Dictionary] = []
		for neural_seat in 2:
			var result := _run(args[2], args[3], seed_value, first, neural_seat, policy == "enter")
			trials.append(result)
			if not result["complete"]:
				unfinished += 1
			elif result["winner"] == 2:
				draws += 1
			elif result["winner"] == neural_seat:
				wins += 1
			else:
				losses += 1
		if out != null:
			out.store_line(JSON.stringify({"seed": seed_value, "starter": first,
				"decks": [args[2], args[3]], "model": args[0].get_file(), "policy": policy,
				"baseline": baseline, "trials": trials}))
			out.flush()
	if out != null:
		out.close()
		print("Controles incompletos: %d" % baseline_unfinished)
	print("Rede: %d vitórias, %d derrotas, %d empates, %d incompletas; %.1f s" % [wins, losses, draws, unfinished, (Time.get_ticks_msec() - started) / 1000.0])
	quit(0 if unfinished == 0 and baseline_unfinished == 0 else 1)

func _run(deck_a: String, deck_b: String, seed_value: int, first: int, neural_seat: int, allow_enters := false) -> Dictionary:
	var game := GameState.new(deck_a, deck_b, seed_value, first)
	var neural_metrics := {}
	if neural_seat >= 0:
		game.players[neural_seat]["neural_experimental"] = true
		game.players[neural_seat]["neural_enter_experimental"] = allow_enters
		neural_metrics = {"calls": 0, "single_candidate_skips": 0, "previews": 0,
			"multi_candidate_rankings": 0, "top_candidate_changed": 0}
		game.set_meta("neural_benchmark", neural_metrics)
	var steps := 0
	var step_count := [0, 0]
	var step_us := [0, 0]
	var step_max_us := [0, 0]
	while game.phase != "over" and steps < MAX_STEPS:
		var player := game.decider()
		var before := Time.get_ticks_usec()
		var events := SimpleAI.step(game, player)
		var elapsed := Time.get_ticks_usec() - before
		step_count[player] += 1
		step_us[player] += elapsed
		step_max_us[player] = maxi(step_max_us[player], elapsed)
		steps += 1
		if events.is_empty():
			break
	var complete := game.phase == "over"
	var result := {"neural_seat": neural_seat, "complete": complete, "winner": game.winner if complete else -1,
		"steps_by_seat": step_count, "step_us_by_seat": step_us, "max_step_us_by_seat": step_max_us,
		"neural_metrics": neural_metrics}
	SimpleAI._release_frenzy_preview(game)
	return result
