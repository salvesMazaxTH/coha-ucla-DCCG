extends SceneTree
var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func run_checks() -> void:
	var game := GameState.new("fogo", "agua", 42, 0)
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.players[0]["hand"].clear()
	game.players[0]["board"].clear()
	game.players[1]["board"].clear()
	game.players[0]["mana_sources"] = [true, true, true, true, true, true]
	game._sync_mana(0)
	game.active = 0
	game.priority = 0
	game.phase = "main"
	game.step = "main1"
	game.stack.clear()
	for id in ["neural_small", "neural_large"]:
		CardDB.data()["cards"][id] = {"name": id, "type": "unit", "atk": 1 if id == "neural_small" else 5,
			"hp": 2, "keywords": [], "effects": [], "cost": 1, "rarity": "common", "essence": "neutra"}
	var small := Card.new(game._uid(), "neural_small", 0, "hand")
	var large := Card.new(game._uid(), "neural_large", 0, "hand")
	game.players[0]["hand"] = [small, large]
	var weights := []
	weights.resize(NeuralPosition.FEATURE_COUNT)
	weights.fill(0.0)
	weights[4] = 10.0
	NeuralPosition._model = {"version": 1, "input_size": 16, "output_bias": 0.0,
		"hidden": [{"weights": weights, "bias": 0.0, "output_weight": 1.0}]}
	NeuralPosition._loaded = true
	var ordered := SimpleAI._neural_order_simple_units(game, 0, [small, large], [], 0)
	check(ordered[0].uid == large.uid, "rede ordena criaturas por resultado previsto")
	check(game.players[0]["hand"].size() == 2 and game.players[0]["board"].is_empty(), "simulações não alteram a partida real")
	var second := game.preview_copy()
	for card: Card in second.players[1]["hand"]:
		card.card_id = "samantha"
	for card: Card in second.players[0]["deck"]:
		card.card_id = "samantha"
	second.rng.seed = 1234567
	var reordered := SimpleAI._neural_order_simple_units(second, 0, [second.players[0]["hand"][0], second.players[0]["hand"][1]], [], 0)
	check(reordered[0].uid == ordered[0].uid, "cartas ocultas e estado aleatório não alteram a escolha")
	check(SimpleAI._neural_order_simple_units(game, 0, [small, large], [large.card_id], 0)[0].uid == small.uid, "respeita cartas reservadas")
	NeuralPosition._model["hidden"][0]["weights"] = [1.0]
	check(not NeuralPosition.available(), "modelo com pesos incompletos é recusado")
	SimpleAI._release_frenzy_preview(second)
	SimpleAI._release_frenzy_preview(game)
	quit(1 if failures else 0)
