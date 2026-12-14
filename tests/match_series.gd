extends SceneTree

const Series = preload("res://scripts/engine/match_series.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, description: String) -> void:
	print(("PASS " if condition else "FAIL ") + description)
	if not condition:
		failures += 1

func _has_text(node: Node, needle: String) -> bool:
	if (node is Button or node is Label) and needle in str(node.get("text")):
		return true
	for child in node.get_children():
		if _has_text(child, needle):
			return true
	return false


func _run() -> void:
	var rolls := [0]
	var toss := func() -> int:
		rolls[0] += 1
		return 1
	var series := Series.new(1)
	check(not series.confirm(0, 1) and not series.retire(0, 1), "cannot act during a live game")
	check(series.finish(0, toss) and series.score == [1, 0] and series.next_first == 0, "game two flips the starting seat")
	check(not series.finish(0, toss) and series.score == [1, 0], "end of game counts only once")
	check(series.confirm(0, 1) and not series.advance(), "one player cannot start the next game")
	check(not series.confirm(0, 1) and series.confirm(1, 1) and series.advance(), "both players start exactly one new game")
	check(series.game_no == 2 and series.first_seat == 0 and not series.confirm(1, 1), "old requests are fenced by game number")
	check(series.finish(2, toss) and series.round_no() == 2 and series.next_first == 0 and series.score == [1, 0], "draw repeats the round without a point")
	series.confirm(0, 2)
	series.confirm(1, 2)
	series.advance()
	check(series.finish(1, toss) and series.score == [1, 1] and series.next_first == 1 and rolls[0] == 1, "decider toss is performed once")
	series.confirm(0, 3)
	series.confirm(1, 3)
	series.advance()
	check(series.finish(1, toss) and series.winner == 1 and not series.advance(), "two points ends the series")
	var stopped := Series.new(0)
	stopped.finish(0, toss)
	check(stopped.retire(0, 1) and stopped.retired == 0 and stopped.winner == 1 and stopped.score == [1, 0], "retirement gives series opponent the win without changing game stats")
	var host = load("res://scenes/main.tscn").instantiate()
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	root.add_child(host)
	await process_frame
	host.menu_screens._add_series_length_selector(Vector2(100, 100), 408)
	check(_has_text(host.layer, "Partida única") and _has_text(host.layer, "Melhor de 3"), "both visible length choices are attached")
	host.start_match(true, "fogo", "agua", 0, true)
	var first: GameState = host.g
	first.concede(1)
	host._render_now()
	check(host._series_result().score == [1, 0], "offline UI credits the AI concession")
	check(_has_text(host.layer, "PLACAR DA SÉRIE") and _has_text(host.layer, "PRÓXIMA PARTIDA") and _has_text(host.layer, "Desistir da série"), "series overlay contains its score and both actions")
	host._series_action("series_ready", 1)
	check(host.g != first and host.g.first == 1 and host.g.phase == "mulligan", "offline confirmation starts a fresh mulligan with swapped starter")
	host.g.players[1]["leader_hp"] = 0
	host.g.check_state()
	host._render_now()
	check(host._series_result().winner == 0 and host._series_result().score == [2, 0], "offline score reaches two wins")
	host.start_match(true, "fogo", "agua", 0)
	host.g.concede(1)
	host._render_now()
	check(host._series_result().is_empty(), "single game still has no series")
	host.queue_free()
	await process_frame
	quit(1 if failures else 0)
