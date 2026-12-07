extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(false, "fogo", "agua")
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	var p := g.active
	var unit := Card.new(g._uid(), "rato_de_esgoto", p, "board")
	unit.enter_board(false)
	unit.hp = 7
	unit.damage = 2
	unit.dot_markers = {"queimadura": 1, "veneno": 3, "sangramento": 2}
	g.players[p].board.append(unit)
	g.players[p].leader_dots = {"queimadura": 1, "veneno": 3}
	main.viewer = p
	main.pending_pass = false
	main._render_now()
	var view: CardView = main.views[unit.uid]
	var amounts: Dictionary = view._status_amounts()
	check(amounts.get("queimadura", -1) == 1, "5 remaining Vida presents a binary burn badge, not damage forecast 2")
	check(amounts.get("veneno", -1) == 3 and amounts.get("sangramento", -1) == 2, "other badges show marker counts")
	var leader: LeaderView = main.views[GameState.LEADER_UID[p]]
	check(not leader.dot_markers.has("queimadura") and leader.dot_markers.get("veneno", 0) == 3,
		"leader shows poison but never burn")
	unit.damage = 6
	main._render_now()
	view = main.views[unit.uid]
	amounts = view._status_amounts()
	check(amounts.get("queimadura", -1) == 1, "1 remaining Vida presents the same burn badge")
	var overlay = load("res://scripts/ui/card_overlay.gd")
	var keyword := CardDB.keyword("queimadura")
	check(overlay.keyword_text(unit.data(), "queimadura", keyword, view.inst).ends_with("Dano previsto agora: 1."),
		"inspect text exposes the current burn forecast")
	unit.dot_markers.erase("queimadura")
	main._render_now()
	view = main.views[unit.uid]
	check(not view._status_amounts().has("queimadura"), "clearing burn removes the medallion")
	quit(1 if failures else 0)
