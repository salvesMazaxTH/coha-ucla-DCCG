extends SceneTree

var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1

func _run() -> void:
	GraphicsQuality.use_phone_settings()
	root.size = Vector2i(1280, 827)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(true, "fogo", "agua")
	main.ai_timer.stop()
	var game: GameState = main.g
	game.mulligan(0, [])
	game.mulligan(1, [])
	game.phase = "main"
	game.step = "main1"
	var target := Card.new(game._uid(), "serene", 0, "board")
	target.enter_board(false)
	target.shield = true
	game.players[0].board.append(target)
	game.flush_events()
	main.render_table()
	await process_frame
	var context := EffectContext.new(game, 1, "on_play")
	context.source_card_id = "tranco_eletrico"
	context.chosen_target = target.uid
	game._run_effects(context, CardDB.card("tranco_eletrico").effects)
	var events: Array = [{"type":"resolve", "kind":"card", "card_id":"tranco_eletrico", "player":1}]
	events.append_array(game.flush_events())
	_check(target.is_stunned() and events.any(func(e): return e.type == "stun"), "real Tranco Elétrico applies stun in the rules")
	main._play_events(events)
	main.ai_timer.stop()
	var view: CardView = main.views[target.uid]
	_check(not view.inst.has("stunned") and view.inst.get("shield", false), "replay starts before impact and preserves an unchanged shield")
	var style: String = main.fx_shots.spell_hit_style("tranco_eletrico")
	var timing: Dictionary = main.fx_shots.shot_timing(style, true)
	var impact := 0.15 + float(timing.charge) + float(timing.flight)
	await create_timer(impact - 0.08).timeout
	_check(not view.inst.has("stunned"), "stun is still hidden during lightning charge")
	await create_timer(0.15).timeout
	_check(int(view.inst.get("stunned", 0)) == 1, "stun becomes visible at lightning impact")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_check(is_instance_valid(view._card_glow) and view._card_glow.material.get_shader_parameter("stun_stars"), "actual shader shows stars after impact")
	await create_timer(0.96).timeout
	# Two queued online batches may already share the last authoritative table. An unrelated
	# board redraw for the first one must not reveal the frozen / poison marks from the second.
	target.frozen = 1
	target.dot_markers["veneno"] = 2
	var future := [{"type":"freeze", "uid":target.uid, "total":1}, {"type":"dot", "uid":target.uid, "dot":"veneno", "amount":2, "total":2}]
	main._waiting_event_batches.append(future)
	main._play_events([])
	main._waiting_event_batches.clear()
	var queued: CardView = main.views[target.uid]
	_check(not queued.inst.has("frozen") and not queued.inst.get("dot_markers", {}).has("veneno"), "render before queued batch does not reveal future statuses")
	await create_timer(0.18).timeout
	_check(not queued.inst.has("frozen") and not queued.inst.get("dot_markers", {}).has("veneno"), "settle does not apply queued statuses early")
	main._play_events(future)
	await create_timer(0.10).timeout
	var replayed: CardView = main.views[target.uid]
	_check(replayed.inst.has("frozen") and not replayed.inst.get("dot_markers", {}).has("veneno"), "freeze and poison start on their separate cues")
	await create_timer(0.19).timeout
	_check(int(replayed.inst.get("dot_markers", {}).get("veneno", 0)) == 2, "poison appears on its own cue")
	main.queue_free()
	await process_frame
	quit(1 if failed else 0)
