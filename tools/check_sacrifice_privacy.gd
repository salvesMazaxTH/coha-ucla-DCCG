extends SceneTree
const EngineScript = preload("res://scripts/game/game_engine.gd")
const CardCatalog = preload("res://scripts/game/card_catalog.gd")
func _init() -> void:
	var engine = EngineScript.new()
	engine.card_catalog = CardCatalog.load_cards()
	engine.state = {"phase":"planning", "turn":1, "initiative":0, "winner":-1, "events":[], "players":[engine._make_player(0, []), engine._make_player(1, [])]}
	var victim: Dictionary = engine._make_card_instance("rato_do_ossuario", 0)
	victim["zone"] = "board"
	engine.state["players"][0]["board"][0][0] = victim
	var ghoul: Dictionary = engine._make_card_instance("necrofago_espectral", 0)
	engine.state["players"][0]["hand"].append(ghoul)
	var queued: Dictionary = engine.queue_action(0, {"card_uid":ghoul["uid"], "location":0, "slot":0, "sacrifice_uid":victim["uid"]})
	assert(queued["ok"], str(queued))
	engine._emit("action_sacrifice_chosen", {"player":0, "card_id":"necrofago_espectral", "sacrifice_uid":victim["uid"]})
	var before := JSON.stringify(engine.state)
	var own: Dictionary = engine.get_snapshot(0)
	var enemy: Dictionary = engine.get_snapshot(1)
	assert(own["players"][0]["board"][0][0] == null)
	assert(own["players"][0]["discard"].size() == 1)
	assert(enemy["players"][0]["board"][0][0] != null)
	assert(enemy["players"][0]["discard"].is_empty())
	assert(enemy["players"][0]["plan"].is_empty())
	assert(enemy["players"][1]["life"] == 30)
	for event in enemy["events"]:
		assert(event["type"] != "action_sacrifice_chosen")
	assert(JSON.stringify(engine.state) == before)
	assert(engine.unqueue_action(0, 0)["ok"])
	assert(engine.get_snapshot(0)["players"][0]["board"][0][0] != null)
	assert(engine.queue_action(0, {"card_uid":ghoul["uid"], "location":0, "slot":0, "sacrifice_uid":victim["uid"]})["ok"])
	assert(engine.commit_plan(0)["ok"])
	assert(engine.get_snapshot(1)["players"][0]["board"][0][0] != null)
	assert(engine.commit_plan(1)["ok"])
	var deaths := 0
	var replays := 0
	for event in engine.state["events"]:
		if event["type"] == "unit_died" and int(event["data"].get("uid", -1)) == int(victim["uid"]):
			deaths += 1
		if event["type"] == "sacrifices_revealed":
			replays += 1
	assert(deaths == 1)
	assert(replays == 1)
	print("PASS: reveal applies once and records exactly one sacrifice replay")
	print("PASS: private sacrifice, death-trigger concealment, event masking, unchanged public state, undo")
	quit()
