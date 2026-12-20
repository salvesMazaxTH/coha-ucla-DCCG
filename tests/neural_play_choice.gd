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
	var metrics := {"calls": 0, "single_candidate_skips": 0, "previews": 0,
		"multi_candidate_rankings": 0, "top_candidate_changed": 0}
	game.set_meta("neural_benchmark", metrics)
	check(SimpleAI._neural_order_simple_units(game, 0, [small], [], 0)[0].uid == small.uid
		and metrics["single_candidate_skips"] == 1 and metrics["previews"] == 0, "sem segunda opcao, nao copia a partida")
	var ordered := SimpleAI._neural_order_simple_units(game, 0, [small, large], [], 0)
	check(metrics["multi_candidate_rankings"] == 1 and metrics["top_candidate_changed"] == 1,
		"telemetria distingue ranking de mudanca no primeiro candidato")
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
	var heal := {"trigger": "on_enter", "action": "heal_leader", "target": "own_leader", "amount": 4}
	var burn := {"trigger": "on_enter", "action": "damage", "target": "enemy_leader", "amount": 3}
	check(SimpleAI._neural_simple_enter_effects([burn, heal]), "aceita dois Ao Entrar automaticos publicos")
	check(SimpleAI._neural_simple_enter_effects([{"trigger": "on_enter", "action": "summon", "card": "esqueleto_guerreiro", "count": 1}]), "aceita ficha conhecida e sem efeitos")
	check(not SimpleAI._neural_simple_enter_effects([{"trigger": "on_enter", "action": "damage", "target": "enemy_unit", "amount": 2}]), "nao toma decisoes de alvo")
	check(not SimpleAI._neural_simple_enter_effects([{"trigger": "on_enter", "action": "draw", "target": "own_leader", "amount": 1, "optional": true}]), "nao escolhe efeitos opcionais")
	check(not SimpleAI._neural_simple_enter_effects([{"trigger": "on_enter", "action": "search_deck", "amount": 1}]), "nao procura em zona oculta")
	CardDB.data()["cards"]["neural_small"]["effects"] = [heal]
	game.players[0]["leader_hp"] = 10
	weights.fill(0.0)
	weights[0] = 6.0
	check(SimpleAI._neural_order_simple_units(game, 0, [large, small], [], 0)[0].uid == large.uid, "versao antiga nao avalia Ao Entrar")
	game.players[0]["neural_enter_experimental"] = true
	check(SimpleAI._neural_order_simple_units(game, 0, [large, small], [], 0)[0].uid == small.uid, "escolhe cura real do Ao Entrar contra corpo maior")
	check(game.players[0]["leader_hp"] == 10 and game.players[0]["hand"].size() == 2, "Ao Entrar simulado nao vaza para o jogo real")
	CardDB.data()["cards"]["neural_small"]["effects"] = [burn]
	game.players[1]["leader_hp"] = 3
	weights.fill(0.0)
	weights[4] = 10.0
	check(SimpleAI._neural_order_simple_units(game, 0, [large, small], [], 0)[0].uid == small.uid, "letal resolvido vence a estimativa da rede")
	NeuralPosition._model["hidden"][0]["weights"] = [1.0]
	check(not NeuralPosition.available(), "modelo com pesos incompletos é recusado")
	SimpleAI._release_frenzy_preview(second)
	SimpleAI._release_frenzy_preview(game)
	quit(1 if failures else 0)
