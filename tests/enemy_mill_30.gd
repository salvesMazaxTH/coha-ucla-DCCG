extends SceneTree

const ENEMY_MILL := {
	"brontharax": 1, "fresadora_dona_cleide": 1, "fundicao_de_emergencia": 1,
	"karuun": 2, "moenda_do_seu_belmiro": 1, "moedor_de_sucata": 1,
	"morakhan": 1, "prensa_hidraulica": 1, "rakhana": 1, "trituracao_em_massa": 1,
	"vorn_omega": 2, "zeladorbot_3000": 1,
}

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _mill_defs(value: Variant) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if value is Dictionary:
		if value.get("action", "") in ["mill", "mill_pick"] and value.get("who", "") == "enemy":
			results.append(value)
		for child in value.values():
			results.append_array(_mill_defs(child))
	elif value is Array:
		for child in value:
			results.append_array(_mill_defs(child))
	return results

func _run() -> void:
	var seen := {}
	for collection in ["cards", "leaders"]:
		for id in CardDB.data()[collection]:
			var card: Dictionary = CardDB.data()[collection][id]
			for def in _mill_defs(card):
				var expected: int = ENEMY_MILL.get(id, -1)
				seen[id] = true
				_check(int(def.get("amount", -1)) == expected, "%s data mills %d" % [id, expected])
				var wording := "%d %s do deck do oponente" % [expected, "carta" if expected == 1 else "cartas"]
				_check(wording in String(card.get("text", "")), "%s wording matches" % id)
				var game := GameState.new("metalica", "fogo", 7)
				game.mulligan(0, [])
				game.mulligan(1, [])
				var own_before: int = game.players[0].deck.size()
				var enemy_before: int = game.players[1].deck.size()
				var effect: Effect = EffectRegistry.parse_list([def])[0]
				effect.apply(EffectContext.new(game, 0), 0)
				_check(game.players[1].deck.size() == enemy_before - expected
					and game.players[1].graveyard.size() == expected
					and game.players[0].deck.size() == own_before, "%s mills only the enemy and puts cards in their graveyard" % id)
	_check(seen.size() == ENEMY_MILL.size(), "all authored enemy mills covered")
	var fatigue_game := GameState.new("metalica", "fogo", 42)
	var trit: Effect = EffectRegistry.parse_list([_mill_defs(CardDB.card("trituracao_em_massa"))[0]])[0]
	var enemy: Dictionary = fatigue_game.players[1]
	enemy.deck.resize(1)
	var hp := int(enemy.leader_hp)
	trit.apply(EffectContext.new(fatigue_game, 0), 0)
	_check(enemy.deck.is_empty() and enemy.leader_hp == hp, "removing the last card exactly causes no fatigue")
	trit.apply(EffectContext.new(fatigue_game, 0), 0)
	_check(enemy.leader_hp == hp - 2, "attempting to mill an empty enemy deck still causes one fatigue")
	var own_mill: Effect = EffectRegistry.parse_list(CardDB.card("cova_rasa").effects)[0]
	var own_before: int = fatigue_game.players[0].deck.size()
	own_mill.apply(EffectContext.new(fatigue_game, 0), 0)
	_check(fatigue_game.players[0].deck.size() == own_before - 3, "Cova Rasa still mills 3 from its own deck")
	quit(1 if failures else 0)
