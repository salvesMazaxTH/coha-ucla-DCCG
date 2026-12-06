extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _table() -> GameState:
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.stack.clear()
	g.summon_window = false
	g.turn = 5
	for p: Dictionary in g.players:
		p["leader_id"] = "mali_magarc"
	g.flush_events()
	return g

func _put(g: GameState, id: String, owner: int) -> Card:
	var unit := Card.new(g._uid(), id, owner, "board")
	unit.enter_board(false)
	g.players[owner]["board"].append(unit)
	return unit

func _kill(g: GameState, card: Card) -> void:
	card.damage = 100
	g.check_state()
	for i in 8:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func _run() -> void:
	var cd := CardDB.card("fenix_menor")
	var token := CardDB.card("fenix_menor_ficha")
	_check(CardDB.errors().is_empty() and cd.cost == 3 and cd.atk == 2 and cd.hp == 2 and cd.keywords == ["voo"],
		"valid catalog, 3 mana 2/2 and only UCLA 1 Voo")
	_check(token.token and token.atk == 1 and token.hp == 1 and token.keywords == ["voo"]
		and token.get("effects", []).is_empty() and not DeckDB.is_deckable("fenix_menor_ficha") and token.art == cd.art,
		"1/1 distinct non-draftable token with shared art, no recursion, no Mobilidade")
	var g := _table()
	_put(g, "rato_de_esgoto", 0)
	var original := _put(g, "fenix_menor", 0)
	original.bonus_atk = 3
	_kill(g, original)
	_check(g.players[0].board.size() == 1 and g.players[0].graveyard.has(original)
		and g.players[0].scheduled_token_summons.size() == 1, "original stays in the graveyard; death schedules instead of reviving")
	g._resolve_scheduled_tokens()
	_check(g.players[0].board.size() == 1, "no rebirth in the current turn")
	g._start_turn(1, false)
	var events := g.flush_events()
	var phoenix_event: Dictionary = {}
	for event: Dictionary in events:
		if event.get("summon_vfx", "") == "phoenix_rebirth":
			phoenix_event = event
	var reborn := g.find_unit(int(phoenix_event.get("uid", 0)))
	_check(g.turn == 6 and reborn != null and reborn.owner == 0 and reborn.atk == 1 and reborn.hp == 1
		and g.has_kw(reborn, "voo") and not g.has_kw(reborn, "mobilidade"),
		"new 1/1 token arrives on the opponent's next upkeep with no inherited buffs")
	_check(phoenix_event.get("source_uid") == original.uid and phoenix_event.get("source_position") == 1,
		"replay anchors to the original death on the correct side")
	if reborn != null:
		_kill(g, reborn)
	_check(g.players[0].graveyard.has(original) and not g.players[0].graveyard.has(reborn)
		and g.players[0].scheduled_token_summons.is_empty(), "token death neither adds to graveyard nor schedules a new token")

	var full := _table()
	var blocked := _put(full, "fenix_menor", 0)
	_kill(full, blocked)
	for i in GameState.BOARD_LIMIT:
		_put(full, "rato_de_esgoto", 0)
	full._start_turn(1, false)
	_check(full.players[0].board.size() == GameState.BOARD_LIMIT and full.players[0].scheduled_token_summons.is_empty(),
		"full board makes the summon fail without retry")
	var j := _table()
	var jeff := _put(j, "jeff", 0)
	var old_uid := jeff.uid
	_kill(j, jeff)
	_check(jeff.pending_self_revive_turn == 6 and not j._resolve_delayed_self_revives(),
		"Jeff's existing end-of-next-turn mechanic is unchanged")
	j.turn += 1
	_check(j._resolve_delayed_self_revives() and jeff.uid != old_uid and j.players[0].board.has(jeff),
		"Jeff himself returns as a new board instance")
	var jeff_event: Dictionary = {}
	for event: Dictionary in j.flush_events():
		if event.get("summon_vfx", "") == "jeff_return":
			jeff_event = event
	_check(jeff_event.get("uid") == jeff.uid and jeff_event.get("type") == "summon", "only the delayed return emits Jeff’s spectral entrance")

	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_match(false, "fogo", "agua")
	main.viewer = 0
	main.pending_pass = false
	var visual := _table()
	main.g = visual
	main._render_now()
	var old: Dictionary = main.fx_library.snapshot_views()
	var phoenix := _put(visual, "fenix_menor_ficha", 0)
	var returning := _put(visual, "jeff", 1)
	phoenix_event["uid"] = phoenix.uid
	jeff_event["uid"] = returning.uid
	jeff_event["player"] = 1
	main._render_now()
	var cv: CardView = main.views[phoenix.uid]
	var jv: CardView = main.views[returning.uid]
	var initial_material := jv.material
	var finish: float = main.table_animator.animate([phoenix_event, jeff_event], old)
	_check(finish > 3.0 and cv.modulate.a == 0.0 and jv.modulate.a == 0.0, "actual table replay hides both cards until their beats")
	await create_timer(1.05).timeout
	_check(cv.modulate.a > 0.3 and jv.modulate.a == 0.0, "phoenix flashes before the spectral return")
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2:
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(args[0]) == OK, "phoenix frame captured")
	await create_timer(1.69).timeout
	_check(jv.modulate.a == 1.0 and jv.material != initial_material, "Jeff uses materialization shader during actual playback")
	if args.size() >= 2:
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(args[1]) == OK, "Jeff frame captured")
	await create_timer(1.1).timeout
	_check(cv.modulate.a == 1.0 and jv.modulate.a == 1.0 and jv.material == initial_material,
		"both return to their normal visual state")
	for fx in main.fx.get_children():
		_check(fx.get_script() != preload("res://scripts/ui/summon_burst.gd")
			and fx.get_script() != preload("res://scripts/ui/summon_effect_shot.gd"), "temporary return VFX nodes clean up")
	quit(1 if failures else 0)
