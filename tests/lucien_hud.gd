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
	var enemy := g.opponent(p)
	var base := CardDB.card("lucien")
	check(CardView.repulsao_tag_of_view(base, {}) == "Repulsão 2", "printed face exposes Repulsão 2")
	var lucien := Card.new(g._uid(), "lucien", enemy, "board")
	lucien.enter_board(false)
	g.players[enemy].board.append(lucien)
	var boost: Dictionary = base.effects[1].options[0].effects[0]
	var effect: Effect = EffectRegistry.parse(boost)
	for i in 2:
		effect.apply(EffectContext.new(g, enemy), lucien.uid)
	main.viewer = p
	main.pending_pass = false
	main._render_now()
	var card: CardView = main.views[lucien.uid]
	check(int(card.inst.get("counters", 0)) == 0, "permanent effect does not show a counters medallion")
	check(int(card.inst.atk) == 4 and int(card.inst.hp) == 5, "4/5 live stats include permanent bonuses exactly once")
	check(CardView.repulsao_of_view(base, card.inst) == 2, "live face uses actual Repulsão 2")
	var mods = load("res://scripts/ui/stat_modifiers_panel.gd")
	var changes: Array = mods.collect_changes("lucien", card.inst)
	check(not changes.is_empty() and changes.all(func(change): return change.until == ""), "stat inspector uses the permanent bonus category")
	var overlay = load("res://scripts/ui/card_overlay.gd")
	var description: String = overlay.describe("lucien", card.inst, -1, "", 0)
	check("bônus permanente" in description and not ("Marcadores +1/+1" in description) and "[b]Repulsão 2[/b]" in description,
		"inspect uses the permanent wording and numeric Repulsão")
	var cast := Card.new(g._uid(), "labareda", p, "hand")
	g.players[p].hand.append(cast)
	main.targeting = {"kind":"hand", "card_id":"labareda", "uid":cast.uid, "spec":g.card_spec(cast.data())}
	main._render_now()
	card = main.views[lucien.uid]
	var found := false
	for n in card.find_children("*", "Label", true, false):
		if String(n.text) == "+2 MANA · REPULSÃO":
			found = true
	check(found, "aiming at Lucien quotes +2 mana")
	quit(1 if failures else 0)
