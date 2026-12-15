extends SceneTree

const Tracker := preload("res://scripts/ui/once_turn_tracker.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _summon(g: GameState, id: String, p: int) -> Card:
	var card := Card.new(g._uid(), id, p)
	g._summon(p, card, false, 0, {}, false, -1, false, true)
	return card

func _badge(main: Control, unit: Card) -> Label:
	var v: CardView = main.views.get(unit.uid)
	return v.get_node_or_null("BoardTurnUses") if v != null else null

func _fits_top(badge: Label) -> bool:
	if badge == null:
		return false
	var face := badge.get_parent() as CardView
	var t := face.get_transform()
	var corners := [t * Vector2.ZERO, t * Vector2(face.size.x, 0), t * Vector2(0, face.size.y), t * face.size]
	var top := INF
	for corner: Vector2 in corners:
		top = minf(top, corner.y)
	var badge_pose := t * badge.get_transform()
	var center := badge_pose * Vector2(badge.size.x * 0.5, 0)
	return is_equal_approx(center.x, (t * (face.size * 0.5)).x) \
		and is_equal_approx(center.y, top + 2.0) \
		and badge_pose.x.is_equal_approx(Vector2(1.7, 0)) \
		and badge_pose.y.is_equal_approx(Vector2(0, 1.7))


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
	g.phase = "main"
	g.step = "main1"
	g.active = 1
	g.priority = 1
	var v := _summon(g, "vardem", 0)
	var ally := _summon(g, "serpente_marinha", 0)
	g.flush_pending_to_stack()
	main.viewer = 0
	main.pending_pass = false
	main._render_now()
	var badge := _badge(main, v)
	_check(badge != null and badge.text == "0/1", "an allied entry does not spend Vardem; the battlefield shows 0/1")
	_check(_badge(main, ally) == null, "ordinary unit has no use badge")
	_check(_fits_top(badge), "upright badge is 170% size and centered along the top edge")
	_summon(g, "serpente_marinha", 1)
	g.flush_pending_to_stack()
	v.exhausted = true
	main._render_now()
	badge = _badge(main, v)
	_check(g.stack.size() == 1 and badge != null and badge.text == "1/1", "actual enemy entry spends the use while on stack")
	if badge != null:
		_check(not is_zero_approx(badge.rotation) and is_zero_approx(badge.rotation + badge.get_parent().rotation)
			and badge.z_index == 0 and badge.mouse_filter == Control.MOUSE_FILTER_IGNORE, "badge stays upright, face-local, and does not intercept input")
	_check(_fits_top(badge), "tapped badge is still 170% size and centered along the visible top edge")
	var restored := Card.from_dict(v.to_dict(), "board", 0)
	_check(Tracker.tooltip(Tracker.read(restored, g.turn)).contains("Ao Entrar um Inimigo"), "card state round-trip retains named tracker")
	_check(Tracker.read(restored, g.turn)[0].spent, "opponent snapshot can reproduce 1/1")
	g.stack_system().resolve_stack()
	g.turn += 1
	main._render_now()
	badge = _badge(main, v)
	_check(badge != null and badge.text == "0/1", "turn change resets the UI reading")
	var lana := _summon(g, "lana", 0)
	_check(Tracker.read(lana, g.turn).size() == 1 and not Tracker.read(lana, g.turn)[0].spent, "once-only activated ability has its own reading")
	lana.activated_turn = g.turn
	_check(Tracker.read(lana, g.turn)[0].spent and Tracker.tooltip(Tracker.read(lana, g.turn)).contains("Uso já gasto"), "activated stamp is spent")
	var treasure_keeper := Card.new(g._uid(), "tesoureira_troco_certo", 0, "board")
	_check(Tracker.read(treasure_keeper, g.turn).size() == 1, "two actions on the same trigger appear as a single ready chip")
	var shared := Card.new(g._uid(), "eufrasia_ponto_firme", 0, "board")
	_check(Tracker.read(shared, g.turn).size() == 1 and not Tracker.read(shared, g.turn)[0].spent, "shared conditional has one 0/1 reading")
	shared.conditional_uses_turn = g.turn
	shared.conditional_uses = 1
	_check(Tracker.read(shared, g.turn)[0].spent, "shared conditional count consumes its reading")
	var relic := Card.new(g._uid(), "bateria_de_segunda_mao", 0, "relics")
	g.players[0].relics.append(relic)
	main._render_now()
	var relic_view: CardView = main.views[relic.uid]
	_check(_badge(main, relic) == null and relic_view.get_node_or_null("StoredMomentumCount") != null, "artifact has only stored orb count on its face")
	_check(CardOverlay.describe(relic.card_id, relic_view.inst, -1, "", 0).contains("Ao Ativar: 0/1 usos gastos"), "artifact overlay shows unused activation")
	relic.activated_turn = g.turn
	var ryeskarone := _summon(g, "ryeskarone", 0)
	main._render_now()
	relic_view = main.views[relic.uid]
	_check(_badge(main, relic) == null and CardOverlay.describe(relic.card_id, relic_view.inst, -1, "", 0).contains("Ao Ativar: 1/1 usos gastos"), "artifact overlay tracks spent activation without a board chip")
	badge = _badge(main, ryeskarone)
	_check(badge != null and badge.text == "0/1", "Ryeskarone shows only the conditional chip on the battlefield")
	ryeskarone.activated_turn = g.turn
	main._render_now()
	var ryes_view: CardView = main.views[ryeskarone.uid]
	badge = _badge(main, ryeskarone)
	_check(badge != null and badge.text == "0/1" and CardOverlay.describe(ryeskarone.card_id, ryes_view.inst, -1, "", 0).contains("Ao Ativar: 1/1 usos gastos"), "spending activation does not spend the conditional chip")

	quit(failures)

