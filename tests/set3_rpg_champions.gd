extends SceneTree

const BERG := "bergrisa"
const NODE := "node_sparckina_07"
const NOYRE := "noyre"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func setup() -> GameState:
	var g := GameState.new("fogo", "agua", 918)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	for p in [0, 1]:
		g.players[p]["leader_id"] = "mali_magarc"
		g.players[p]["mana_sources"] = [true, true, true, true, true, true, true, true, true]
		g.players[p]["battery"] = 0
		g._sync_mana(p)
		g.players[p]["hand"].clear()
	return g

func card(g: GameState, id: String, p: int, zone: String) -> Card:
	var inst := Card.new(g._uid(), id, p, zone)
	if zone == "board":
		inst.enter_board(false)
		inst.sick = false
	g.players[p][zone].append(inst)
	return inst

func settle(g: GameState) -> void:
	for _i in 32:
		g.stack_system().settle()
		if g.stack.is_empty():
			return
		g.pass_priority(g.priority)

func trigger(g: GameState, c: Card, event: String) -> void:
	g.fire_trigger(c, event)
	settle(g)

func _bergrisa() -> void:
	var g := setup()
	var b := card(g, BERG, 0, "hand")
	ck(not g.play_card(0, b.uid).is_empty(), "Bergrisa real cast")
	settle(g)
	ck(b.zone == "board" and b.trigger_counts.get("sedimento", 0) == 1 and g.armor_of(b) == 2, "enter adds one marker and +1 effective armor")
	for i in 4:
		trigger(g, b, "on_turn_end")
	ck(b.trigger_counts.get("sedimento", 0) == 3 and g.armor_of(b) == 4, "end grows to three, never above")
	trigger(g, b, "on_turn_start")
	ck(b.trigger_counts.get("sedimento", 0) == 3, "unwounded doesn't spend")
	b.damage = 5
	trigger(g, b, "on_turn_start")
	ck(b.damage == 2 and b.trigger_counts.get("sedimento", 0) == 2 and g.armor_of(b) == 3, "heal three spends one marker")
	var copied := Card.from_dict(b.to_dict(), "board", b.owner)
	ck(copied.trigger_counts.get("sedimento", 0) == 2, "Sedimento serialized")
	ck(b.nullify_constants() and g.armor_of(b) == 1, "nullify removes only the armor constant")
	trigger(g, b, "on_turn_end")
	ck(b.trigger_counts.get("sedimento", 0) == 3, "marker still grows with constant nullified")
	b.clear_zone_markers()
	ck(not b.trigger_counts.has("sedimento"), "zone transition clears Sedimento")

func _node() -> void:
	var g := setup()
	var node := card(g, NODE, 0, "board")
	var foe := card(g, BERG, 1, "board")
	ck(node.rapidez_total() == 1 and g.armor_of(node) == 1, "Node printed speed and armor")
	ck(not g.activate(0, node.uid, foe.uid).is_empty(), "real activation")
	settle(g)
	ck(foe.damage == 1 and not foe.is_stunned(), "Rapidez 1: deals mitigated two, no stun")
	ck(not g.can_activate(0, node.uid), "once per turn")
	g.turn += 1
	trigger(g, node, "on_turn_start")
	ck(node.rapidez_total() == 2, "upkeep adds one permanence")
	g.turn += 1
	trigger(g, node, "on_turn_start")
	ck(node.rapidez_total() == 3, "second upkeep reaches three")
	trigger(g, node, "on_turn_start")
	ck(node.rapidez == 3, "permanent speed capped")
	g.priority = 0
	ck(not g.activate(0, node.uid, foe.uid).is_empty(), "Rapidez 3 activates")
	settle(g)
	ck(foe.damage == 2 and foe.is_stunned(), "Rapidez 3 stuns surviving target")
	ck(SimpleAI._node_shock_target(g, 0, node) == 0, "AI respects used ability")

func _noyre() -> void:
	var g := setup()
	var noyre := card(g, NOYRE, 1, "board")
	var a := card(g, "sentinela_dorminhoca", 0, "hand")
	var b := card(g, "sentinela_dorminhoca", 0, "hand")
	var life := int(g.players[0]["leader_hp"])
	var start := g.budget(0, false)
	ck(not g.play_card(0, a.uid).is_empty(), "real paid creature")
	settle(g)
	ck(noyre.event_counters()[0]["count"] == 1 and g.players[0]["leader_hp"] == life, "first paid play charges once")
	var paid_first := int(a.data()["cost"])
	ck(g.budget(0, false) == start - paid_first, "first play deducted only its price")
	ck(g.play_card(0, -99).is_empty(), "invalid play rejected")
	ck(noyre.event_counters()[0]["count"] == 1, "invalid play never charges")
	g.priority = 0
	ck(not g.play_card(0, b.uid).is_empty(), "second paid creature")
	settle(g)
	ck(noyre.event_counters()[0]["count"] == 0 and int(g.players[0]["leader_hp"]) == life - 2, "second charge collapses and deals exactly two")
	ck(g.budget(0, false) == start - paid_first - int(b.data()["cost"]) - 1, "collapse drains exactly one orb after payment")
	var c := card(g, "sentinela_dorminhoca", 0, "hand")
	c.cost_zero_turn = g.turn
	g.priority = 0
	ck(not g.play_card(0, c.uid).is_empty(), "free creature successfully played")
	settle(g)
	ck(noyre.event_counters()[0]["count"] == 0, "free play never charges")
	var attack_spell := card(g, "bola_de_fogo", 0, "hand")
	g.players[0]["battery"] = 5
	g.priority = 0
	ck(not g.play_card(0, attack_spell.uid, noyre.uid).is_empty(), "Battery-covered spell accepted")
	ck(noyre.event_counters()[0]["count"] == 0, "Battery-only cast not Entropia")
	# Independent fixture: no orb left after second accepted spend, but damage still happens.
	g = setup()
	noyre = card(g, NOYRE, 1, "board")
	a = card(g, "sentinela_dorminhoca", 0, "hand")
	b = card(g, "sentinela_dorminhoca", 0, "hand")
	g.players[0]["mana_sources"] = []
	for i in int(a.data()["cost"]) + int(b.data()["cost"]):
		g.players[0]["mana_sources"].append(true)
	g._sync_mana(0)
	life = int(g.players[0]["leader_hp"])
	g.play_card(0, a.uid)
	settle(g)
	g.priority = 0
	g.play_card(0, b.uid)
	settle(g)
	ck(g.budget(0, false) == 0 and int(g.players[0]["leader_hp"]) == life - 2, "empty reserve still incurs two damage and never goes negative")
	g = setup()
	noyre = card(g, NOYRE, 1, "board")
	g.players[0]["mana_sources"] = [false, false]
	g.players[0]["temporary_mana"] = 3
	g.players[0]["battery"] = 2
	g._sync_mana(0)
	life = int(g.players[0]["leader_hp"])
	g._note_card_played(0, CardDB.card("sentinela_dorminhoca"), 1)
	g._note_card_played(0, CardDB.card("sentinela_dorminhoca"), 1)
	settle(g)
	ck(g.players[0]["temporary_mana"] == 3 and g.players[0]["battery"] == 2 and int(g.players[0]["leader_hp"]) == life - 2, "no filled permanent orbs: temporary mana and Battery untouched")
	g = setup()
	noyre = card(g, NOYRE, 1, "board")
	g._note_card_played(0, CardDB.card("sentinela_dorminhoca"), 1)
	settle(g)
	ck(noyre.event_counters()[0]["count"] == 1, "one Entropia")
	noyre.clear_zone_markers()
	ck(noyre.event_counters()[0]["count"] == 0, "zone transition clears Entropia")

func _ui(phone := false) -> void:
	var auth := root.get_node_or_null("SupabaseAuth")
	if auth != null:
		auth.set_process(false)
	var main = load("res://scenes/main.tscn").instantiate()
	if phone:
		var phone_script := GDScript.new()
		phone_script.source_code = 'extends "res://scripts/ui/main.gd"\nfunc _is_phone() -> bool:\n\treturn true\n'
		ck(phone_script.reload() == OK, "phone field layout compiled")
		main.set_script(phone_script)
		GraphicsQuality.use_phone_settings()
		root.size = Vector2i(1366,615)
	root.add_child(main)
	await process_frame
	main.start_match(false, "fogo", "agua")
	main.ai_timer.stop()
	var g: GameState = main.g
	g.mulligan(0, [])
	g.mulligan(1, [])
	var p := g.active
	var berg := card(g, BERG, p, "board")
	berg.trigger_counts["sedimento"] = 2
	var noyre := card(g, NOYRE, p, "board")
	noyre.trigger_counts["every_0"] = 1
	main.viewer = p
	main.pending_pass = false
	main._render_now()
	await process_frame
	for u: Card in [berg, noyre]:
		var v: CardView = main.views[u.uid]
		var badge := v.get_node_or_null("ResourceMarkerBadge")
		ck(badge != null and badge.visible and badge.size.x >= 70 and badge.count > 0, "%s real field resource badge" % u.card_id)
		if badge != null:
			ck(badge.marker == ("sedimento" if u == berg else "entropia"), "%s distinct symbol" % u.card_id)
			ck(absf(badge.get_global_transform().get_rotation()) < 0.001 and badge.mouse_filter == Control.MOUSE_FILTER_IGNORE, "badge readable and doesn't consume input")
			ck(v.tooltip_text.contains("Sedimento" if u == berg else "Entropia"), "marker tooltip")
			var marker_bounds: Rect2 = badge.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, badge.size)
			var face_bounds: Rect2 = v.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, v.size)
			ck(face_bounds.encloses(marker_bounds), "marker fits inside the actual field card")
			ck(marker_bounds.size.x >= 65.0 and marker_bounds.size.y >= 23.0, "field count legible at current canvas scale")
			if phone:
				ck(badge.compact, "phone-specific compact marker")
		ck(v.get_node_or_null("BoardProgress") == null, "no redundant generic counter")
	berg.exhausted = true
	main._render_now()
	await process_frame
	var v: CardView = main.views[berg.uid]
	var badge := v.get_node_or_null("ResourceMarkerBadge")
	ck(badge != null and absf(badge.get_global_transform().get_rotation()) < 0.001, "tapped card keeps marker horizontal")
	main.queue_free()
	await process_frame

func _run() -> void:
	for id: String in [BERG,NODE,NOYRE]:
		var cd := CardDB.card(id)
		ck(cd.get("set") == 3 and cd.get("rarity") == "champion" and not cd.get("unreleased", false) and not str(CardDB.errors()).contains(id), id + " catalog valid")
		var tex := CardView.raw_art_texture(cd["art"])
		ck(tex != null and tex.get_size() == Vector2(1024,1536), id + " approved illustration")
	_bergrisa()
	_node()
	_noyre()
	await _ui()
	await _ui(true)
	quit(failures)
