extends SceneTree
## AI vs AI between two decks (default Ronan/fogo vs Naelthos/agua), alternating who goes first.
##   godot --headless --path . -s tests/sim_matchup.gd -- 300 [deck_a] [deck_b] [piloto|auto] [seed_offset]
## A deck can be a prebuilt id, a deck code from the deck builder ("CSA4.…" or older "CSA3.…", "CSA2.…", and "CSA1.…") or the path of a deck .json file
## (same format as data/decks/prebuilt/*.json: leader + cards).
## With "piloto", seat 0 (deck_a, meant to be glacial_combo) is played by the scripted ComboPilot.

const ComboPilot = preload("res://tests/combo_pilot.gd")
const RonanPilot = preload("res://tests/ronan_pilot.gd")

## Turns a command-line deck argument into a deck id DeckDB knows: prebuilt ids pass through,
## a deck code or a .json file is registered as a custom deck under `custom_id`.
func _resolve_deck(argument: String, custom_id: String) -> String:
	var payload: Variant = null
	if argument.begins_with("CSA"):
		payload = DeckCode.decode(argument).get("payload")
	elif argument.ends_with(".json"):
		var file := FileAccess.open(argument, FileAccess.READ)
		if file != null:
			payload = JSON.parse_string(file.get_as_text())
	else:
		return argument
	if not payload is Dictionary:
		push_error("deck inválido: " + argument.left(40))
		quit(1)
		return argument
	if DeckDB.is_commander_format(payload.get("format", "")):
		if not DeckDB.register_commander_deck(custom_id, payload):
			push_error("deck de Comandante inválido: " + str(DeckDB.check_commander_deck(payload).get("errors", [])))
			return ""
		return custom_id
	DeckDB.register_custom(custom_id, String(payload.get("name", custom_id)), "", String(payload["leader"]), payload["cards"], String(payload.get("incarnation_id", "")), DeckDB.domain_selection_in(payload))
	var problems := DeckDB.validate(custom_id)
	if not problems.is_empty():
		print("AVISO: deck ", custom_id, " ilegal: ", ", ".join(problems))
	return custom_id

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 300
	var use_pilot := args.size() > 3 and args[3] == "piloto"
	var seed_offset := int(args[4]) if args.size() > 4 else 0
	var decks: Array = [_resolve_deck(args[1] if args.size() > 1 else "fogo", "mine:sim_a"),
		_resolve_deck(args[2] if args.size() > 2 else "agua", "mine:sim_b")]
	for id in decks:
		if not DeckDB.has(id):
			push_error("deck não encontrado: " + id)
			quit(1)
			return
	# [seat][went first? 1 : 0] -> [wins, games]
	var stats := [[[0, 0], [0, 0]], [[0, 0], [0, 0]]]
	var draws := 0
	var stuck := 0
	var turns := 0
	var seat_zero_win_rounds := {} # the winner's own turn number -> how many of seat 0's wins ended then
	for s in range(1, n + 1):
		var f := s % 2
		var g := GameState.new(decks[0], decks[1], s + seed_offset, f)
		var guard := 0
		while g.phase != "over" and guard < 5000:
			guard += 1
			var decider: int = g.decider()
			var events: Array
			if use_pilot and decider == 0:
				events = RonanPilot.step(g, decider) if g.players[0]["leader_id"] == "ronan" else ComboPilot.step(g, decider)
			else:
				events = SimpleAI.step(g, decider)
			if events.is_empty():
				break
		if g.phase != "over":
			stuck += 1
			continue
		turns += g.turn
		for p in 2:
			var row: Array = stats[p][1 if p == f else 0]
			row[1] += 1
			if g.winner == p:
				row[0] += 1
		if g.winner == 0:
			# g.turn counts both players' turns; the winner's own turn number is half of it, rounded up if they went first
			var own_turn: int = (g.turn + 1) / 2 if f == 0 else g.turn / 2
			seat_zero_win_rounds[own_turn] = int(seat_zero_win_rounds.get(own_turn, 0)) + 1
		if g.winner < 0 or g.winner > 1:
			draws += 1
	var played := n - stuck
	print("partidas: %d (travadas: %d, empates: %d, turnos médios: %.1f)" % [played, stuck, draws, float(turns) / max(1, played)])
	var first_w := 0
	for d in 2:
		var name := "%s (assento %d)" % [DeckDB.get_deck(decks[d]).get("name", decks[d]), d]
		var a: Array = stats[d]
		var w: int = a[0][0] + a[1][0]
		var t: int = a[0][1] + a[1][1]
		first_w += a[1][0]
		print("%s: %d vitórias (%.1f%%) | 1º: %d/%d (%.1f%%) | 2º: %d/%d (%.1f%%)" % [name, w, 100.0 * w / max(1, t),
			a[1][0], a[1][1], 100.0 * a[1][0] / max(1, a[1][1]), a[0][0], a[0][1], 100.0 * a[0][0] / max(1, a[0][1])])
	print("quem joga primeiro: %d/%d (%.1f%%) | segundo: %d/%d (%.1f%%)" % [first_w, played, 100.0 * first_w / max(1, played),
		played - draws - first_w, played, 100.0 * (played - draws - first_w) / max(1, played)])
	var cumulative := 0
	var seat_zero_wins: int = stats[0][0][0] + stats[0][1][0]
	var cumulative_text := ""
	for own_turn in range(1, 31):
		cumulative += int(seat_zero_win_rounds.get(own_turn, 0))
		if own_turn in [5, 6, 7, 8, 9, 10, 12, 15, 20]:
			cumulative_text += " até T%d: %.0f%%" % [own_turn, 100.0 * cumulative / max(1, seat_zero_wins)]
	print("vitórias do assento 0 por turno próprio (acumulado):" + cumulative_text)
	if use_pilot and not RonanPilot.potential_by_turn.is_empty():
		var fired_text := ""
		for own_turn in range(1, 31):
			if RonanPilot.fired_by_turn.has(own_turn):
				fired_text += " T%d:%d" % [own_turn, RonanPilot.fired_by_turn[own_turn]]
		print("combo do Ronan disparado por turno próprio:" + fired_text)
		for own_turn in range(4, 14):
			var damages: Array = RonanPilot.potential_by_turn.get(own_turn, [])
			if damages.is_empty():
				continue
			var total := 0
			var best := 0
			for damage: int in damages:
				total += damage
				best = maxi(best, damage)
			print("dano máximo montável no T%d: média %.1f | máx %d | amostras %d" % [own_turn, float(total) / damages.size(), best, damages.size()])
	elif use_pilot:
		for own_turn in range(5, 13):
			var samples: Array = ComboPilot.potential_by_turn.get(own_turn, [])
			if samples.is_empty():
				continue
			var total := 0
			var best := 0
			var with_combo := 0
			for damage: int in samples:
				total += damage
				best = maxi(best, damage)
				if damage > 0:
					with_combo += 1
			print("dano do melhor combo disponível no T%d: média %.1f | máx %d | com combo montável: %d/%d" % [own_turn, float(total) / samples.size(), best, with_combo, samples.size()])
		print("maior dano previsto ao Líder num combo disparado pelo piloto: %d" % ComboPilot.biggest_fired_prediction)
	quit()
