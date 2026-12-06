extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _frames() -> void:
	for i in 5:
		await process_frame

func _run() -> void:
	var keywords: Dictionary = CardDB.data()["keywords"]
	_check(keywords.get("salvaguarda", {}).get("name") == "Salvaguarda" and not keywords.has("inalcancavel"), "canonical keyword and display name")
	_check(CardDB.card("viktor_rex").get("text", "").contains("Salvaguarda"), "conditional card text uses the new wording")
	var expected := {"uncommon": "Incomum", "epic": "Épica", "mythic": "Mítica", "champion": "Campeã"}
	for id in expected:
		_check(CardView.rarity_name(id) == expected[id] and CardCatalog.facet_label("rarity", id) == expected[id], "rarity label %s" % id)
	var game := GameState.new("fogo", "agua", 42)
	var lucien := Card.new(game._uid(), "lucien", 1, "board")
	lucien.enter_board(false)
	# Lucien now has Repulsao; use the printed Salvaguarda on Despota for targeting.
	var protected := Card.new(game._uid(), "despota_da_chacina", 1, "board")
	protected.enter_board(false)
	game.players[1]["board"] = [protected]
	_check(protected.has_kw("salvaguarda") and not game.valid_targets(0, "enemy_unit").has(protected.uid), "enemy aimed effects cannot select the protected unit")
	_check(game.valid_targets(0, "enemy_unit", 0, true).has(protected.uid), "unit is still discoverable for the target-refusal explanation")
	var reported := lucien.to_dict()
	reported["keywords"] = []
	reported["aura_keywords"] = ["salvaguarda"]
	var view := CardView.new().setup("lucien", reported, 1.0)
	root.add_child(view)
	await _frames()
	var veil := view.get_node_or_null("SafeguardVeil") as ColorRect
	var gem: Control = view.get_node_or_null("ChampionGem")
	_check(is_instance_valid(veil) and veil.visible and veil.mouse_filter == Control.MOUSE_FILTER_IGNORE, "conditional Salvaguarda mounts a noninteractive veil")
	_check(is_instance_valid(gem) and gem.visible and gem.is_processing(), "Champion gem animates on a separate layer")
	if not is_instance_valid(gem) or not is_instance_valid(veil):
		quit(1)
		return
	var initial_time: float = gem.get("clock")
	await _frames()
	_check(float(gem.get("clock")) > initial_time, "Champion gem clock advances")
	view.inst["aura_keywords"] = []
	view.queue_redraw()
	await _frames()
	_check(not veil.visible, "veil disappears when the keyword is lost")
	view.face_down = true
	view.queue_redraw()
	await _frames()
	_check(not gem.visible and not gem.is_processing(), "face-down card hides and pauses the animated gem")
	var hand := CardView.new().setup("lucien")
	root.add_child(hand)
	await _frames()
	_check(hand.get_node_or_null("SafeguardVeil") == null, "hand cards never show the battlefield veil")
	_check(CardOverlay.describe("lucien", {}, -1, "", 0).contains("Campeã"), "overlay uses shared rarity wording")
	hand.queue_free()
	view.queue_free()
	await process_frame
	quit(1 if failures else 0)

