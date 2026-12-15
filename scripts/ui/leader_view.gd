class_name LeaderView
extends Control
## Leader plate: a card-like frame in the Leader's essence colors with the art
## in a window, a name banner, the HP gem hanging off the bottom-right corner,
## the ability gem (clickable) beside it, the deck as a physical pile of
## card backs and the graveyard counter.
## The control is wider than the plate: the margins hold the ability gem (left)
## and the deck pile + graveyard counter (right), and `_has_point` keeps them from eating clicks
## meant for the hand or the board around it.

signal portrait_clicked
signal ability_clicked
signal grave_clicked

const PLATE := Rect2(52, 0, 140, 128) ## the card itself, in local coordinates
const SIZE := Vector2(258, 146) ## plate + side margins + the HP gem hanging below
const CX := 122.0 ## x of the plate's center: place the control at (center - CX)
const PC := Vector2(122, 50) ## art center, anchor for hit effects and flying text
const AC := Vector2(26, 50) ## ability gem center
const AR := 23.0
const READY_GLOW := Color("#4dff88") ## same as Main.OK, the playable-card glow
const GRAVE_RECT := Rect2(Vector2(203, 94), Vector2(55, 38)) ## graveyard counter + touch padding
const GRAVE_CENTER := Vector2(230, 113) ## where cards leave the graveyard from (Réquiem)
const DECK_CARD_SCALE := 0.42 ## size of each card in the deck pile
const DECK_BASE_TOP_LEFT := Vector2(206, 17) ## bottom card of the pile (the "table"); the pile grows upward from it
## Pile thickness in pixels (one pixel = one visible card edge) by deck size:
## [minimum cards, thickness]. The pile drops to the next step as the deck runs low.
const DECK_THICKNESS_CHECKPOINTS := [[26, 14], [18, 11], [10, 8], [4, 5], [1, 2]]
const HP_C := Vector2(180, 118) ## HP gem center
const COMMANDER_DAMAGE_RECT := Rect2(0, 29, 50, 42)
const RAD := 10.0
const ART := Rect2(58, 7, 128, 84)
## UCLA 2's seat-colored oval avatar, scaled to fit this HUD's art window.
const PLAYER_AVATAR_COLORS := [Color("#3b6fb6"), Color("#b6473b")]
const PLAYER_AVATAR_SCALE := 0.67
const PLAYER_AVATAR_RADII := Vector2(58, 50) * PLAYER_AVATAR_SCALE
static var _player_avatar_shapes: Array[PackedVector2Array] = []
var _player_seat := 0
const BANNER := Rect2(58, 96, 128, 24)
const CUT_SHADER := preload("res://scripts/ui/shaders/leader_top_cut.gdshader")
const SereneWardView := preload("res://scripts/ui/serene_ward_view.gd")
var serene_ward: SereneWardView
const CUT_START_X := 48.0 ## the jagged cut spans the whole plate width
const CUT_END_X := 196.0
const CUT_POINT_COUNT := 9 ## heights of the cut line, evenly spaced between CUT_START_X and CUT_END_X
const CUT_BASE_Y := 64.0 ## the cut wanders around the plate's middle

var leader_id := ""
var hp := 0
var hp_max := 0
var commander_damage := 0
var commander_damage_limit := 0
var _commander_damage_badge: CommanderDamageBadge
var deck := 0
var fatigue := 0 ## damage of the next draw with the deck empty, shown in place of the 0
var grave := 0
var dot_markers: Dictionary = {}
var requiem := 0 ## Réquiem spells castable from the graveyard right now (glow + badge on the counter)
var ability_ready := false
var ability_uses := -1: ## uses of the per-turn-limited ability spent this turn; -1 = the ability has no limit to count
	set(value):
		ability_uses = value
		if _gem != null:
			_gem.uses_spent = value # the hover tooltip reads it live
var ability_life_cost_now := -1: ## Vida the ability would cost right now (Sengoku: grows with every own turn); -1 = no life_cost
	set(value):
		ability_life_cost_now = value
		if _gem != null:
			_gem.life_cost_now = value # the hover tooltip reads it live
var _gem: AbilityGem
var ability_cost := 0
const LIFE_COST_COLOR := Color(0.82, 0.18, 0.2) # Vida paid by an ability (life_cost), as opposed to Momentum
var passive := false # passive ability: fires on its own trigger, no cost, not clickable
var targetable := false
var target_selected := false ## already chosen as the first target of a multi-target effect
var active := false ## whose turn it is
var elem_color := Color.WHITE
var _style: Dictionary
var _tex: Texture2D
var _hover_ability := false
var _hover_grave := false
var _t := 0.0
var _holding := false
var _long := false
var _press_id := 0
var _deck_pile: DeckPile
var shows_deck_pile := true ## false: the deck pile is drawn elsewhere (the viewer's sits in the right HUD column)
var shows_graveyard := true ## false: the graveyard is drawn elsewhere (the viewer's is a pile beside their deck)
var ward_hits := 0: ## Câmara de Êxtase aftermath: how many of the next hits are still reduced to 0 (one shell per hit)
	set(value):
		ward_hits = value
		queue_redraw()
var ward_flash := 0.0: ## brief white-hot flare across the shells (forging and breaking)
	set(value):
		ward_flash = value
		queue_redraw()
var ward_forge := 1.0: ## 0 → 1: the shells condense onto the Leader one after another, inner first
	set(value):
		ward_forge = value
		queue_redraw()
var top_destroyed := false: ## the Leader died: the top half of the plate is gone, with a jagged edge
	set(value):
		if value == top_destroyed:
			return
		top_destroyed = value
		if value:
			var cut_material := ShaderMaterial.new()
			cut_material.shader = CUT_SHADER
			cut_material.set_shader_parameter("cut_start_x", CUT_START_X)
			cut_material.set_shader_parameter("cut_end_x", CUT_END_X)
			cut_material.set_shader_parameter("cut_y", cut_heights(leader_id))
			material = cut_material
		else:
			material = null
		queue_redraw()
var _ward_breaks := {} ## slot → 0..1 progress of a shell that is shattering right now

const WARD_COL := Color("#9fe8ff")
const WARD_SLOTS := 3
const WARD_GAPS := [4.0, 10.5, 17.0] ## distance of each shell from the plate, inner → outer
## One color per shell (inner → outer) so the count reads at a glance: the last shell is amber, the middle one violet,
## the outer one ice blue. The color of the outermost standing shell is also the color of the plate film and the badge.
const WARD_COLS := [Color("#ffb347"), Color("#b79bff"), Color("#5fd8ff")]
const WARD_BADGE_C := Vector2(66, 136) ## center of the shell counter, hanging off the plate's bottom-left corner

## The Chamber's last shell cracks: the outermost remaining shell shatters outward. `left` = shells still standing.
func play_ward_break(delay: float, left: int) -> void:
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		ward_hits = left
		ward_flash = 0.85)
	tw.tween_method(func(v: float):
		_ward_breaks[left] = v
		queue_redraw(), 0.001, 1.0, 0.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "ward_flash", 0.0, 0.45)
	tw.tween_callback(func():
		_ward_breaks.erase(left)
		queue_redraw())

## The Chamber answers: three shells condense around the Leader, one after another.
func play_ward_forge(delay: float, hits: int) -> void:
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		ward_forge = 0.0
		ward_hits = hits
		ward_flash = 0.9)
	tw.tween_property(self, "ward_forge", 1.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "ward_flash", 0.0, 0.9)

func set_commander_damage(points: int, limit: int, flash := false) -> void:
	commander_damage = points
	commander_damage_limit = limit
	if limit <= 0 and not is_instance_valid(_commander_damage_badge):
		return
	if not is_instance_valid(_commander_damage_badge):
		_commander_damage_badge = CommanderDamageBadge.new()
		_commander_damage_badge.name = "CommanderDamageBadge"
		_commander_damage_badge.position = COMMANDER_DAMAGE_RECT.position
		_commander_damage_badge.size = COMMANDER_DAMAGE_RECT.size
		_commander_damage_badge.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(_commander_damage_badge)
	_commander_damage_badge.sync(points, limit, flash)


func setup(id: String, player_seat := 0) -> LeaderView:
	leader_id = id
	_player_seat = player_seat
	var ld := CardDB.leader(id)
	var ess: String = CardDB.leader_essences(ld)[0]
	elem_color = Color(CardDB.essence(ess)["color"])
	_style = CardView.STYLES.get(ess, CardView.STYLES["neutra"])
	_tex = CardView.thumbnail(ld["art"]) if not String(ld["art"]).is_empty() else null
	ability_cost = int(ld["ability"]["cost"])
	passive = bool(ld["ability"].get("passive", false))
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func():
		if _hover_grave:
			_hover_grave = false
			queue_redraw())
	var gem := AbilityGem.new() # hover area so the tooltip only covers the ability gem
	gem.ability = ld["ability"]
	gem.elem_color = elem_color
	_gem = gem
	gem.position = AC - Vector2(AR, AR)
	gem.size = Vector2(AR, AR) * 2
	gem.mouse_filter = Control.MOUSE_FILTER_PASS
	gem.tooltip_text = ld["ability"]["name"] # non-empty so Godot asks for the custom tooltip
	gem.mouse_entered.connect(func():
		_hover_ability = true
		queue_redraw())
	gem.mouse_exited.connect(func():
		_hover_ability = false
		queue_redraw())
	gem.visible = id != CardDB.LEADERLESS_ID
	add_child(gem)
	_deck_pile = DeckPile.new()
	_deck_pile.commander_rules = id == CardDB.LEADERLESS_ID
	_deck_pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_deck_pile)
	serene_ward = SereneWardView.new()
	add_child(serene_ward)
	return self

## Heights of the jagged cut, the same for a given Leader every time (it must survive re-renders).
## The line zigzags: each point goes up or down from the middle, alternating, by a random amount.
static func cut_heights(id: String) -> PackedFloat32Array:
	var random := RandomNumberGenerator.new()
	random.seed = id.hash()
	var heights := PackedFloat32Array()
	var direction := -1.0 if random.randf() < 0.5 else 1.0
	for i in CUT_POINT_COUNT:
		heights.append(CUT_BASE_Y + direction * random.randf_range(4.0, 14.0))
		direction = -direction
	return heights

## Height of the cut line at local x (the same straight-segment blend the shader uses).
static func cut_y_at(heights: PackedFloat32Array, x: float) -> float:
	var along := clampf((x - CUT_START_X) / (CUT_END_X - CUT_START_X), 0.0, 1.0) * (CUT_POINT_COUNT - 1)
	var index := mini(int(along), CUT_POINT_COUNT - 2)
	return lerpf(heights[index], heights[index + 1], along - index)

## The part of the plate above the cut, as a polygon in local coordinates: this is what bursts into shards.
func top_piece_outline() -> PackedVector2Array:
	var heights := cut_heights(leader_id)
	var outline := PackedVector2Array()
	var corners := _rrect_pts(PLATE, RAD)
	var corner_count := corners.size() / 4 # the points come as four corner arcs: top-right, bottom-right, bottom-left, top-left
	for i in corner_count: # top-right arc
		outline.append(corners[i])
	var step := (PLATE.end.x - PLATE.position.x) / 16.0
	for i in 17: # cut line from right to left
		var x := PLATE.end.x - step * i
		outline.append(Vector2(x, cut_y_at(heights, x)))
	for i in corner_count: # top-left arc
		outline.append(corners[corner_count * 3 + i])
	return outline

## Everything that makes up the Leader on screen, as outlines in local coordinates: the plate, the HP gem
## and the ability gem with its cost and label. A death that unmakes the whole Leader takes these apart.
func whole_card_outlines() -> Array:
	var hp_gem := PackedVector2Array([HP_C + Vector2(-20, -20), HP_C + Vector2(20, -20), HP_C + Vector2(20, 2), HP_C + Vector2(0, 24), HP_C + Vector2(-20, 2)])
	var ability_gem := PackedVector2Array()
	for corner in 20:
		ability_gem.append(AC + Vector2.from_angle(TAU * corner / 20.0) * (AR + 4.0))
	var cost_gem := PackedVector2Array()
	var cost_center := AC + Vector2(AR * 0.75, -AR * 0.75)
	for corner in 4:
		cost_gem.append(cost_center + Vector2.from_angle(TAU * corner / 4.0) * 12.0)
	var ability_label := PackedVector2Array([AC + Vector2(-42, AR + 3), AC + Vector2(42, AR + 3), AC + Vector2(42, AR + 20), AC + Vector2(-42, AR + 20)])
	return [_rrect_pts(PLATE.grow(1.0), RAD), _grow(hp_gem, HP_C, 1.18), ability_gem, cost_gem, ability_label]

## Center of the pile's top card, in this control's coordinates: drawn cards fly out from here.
static func deck_top_center(count: int) -> Vector2:
	return deck_top_left(count) + CardView.BASE * DECK_CARD_SCALE / 2.0

## Top-left of the pile's top card: the higher the pile, the higher the top card.
static func deck_top_left(count: int) -> Vector2:
	return DECK_BASE_TOP_LEFT - Vector2(0, deck_thickness(count))

## Width of one card in the pile (a drawn card starts the flight at this size).
static func deck_card_width() -> float:
	return CardView.BASE.x * DECK_CARD_SCALE

## How thick (in pixels) the pile is for a deck of `count` cards.
static func deck_thickness(count: int) -> int:
	for checkpoint in DECK_THICKNESS_CHECKPOINTS:
		if count >= checkpoint[0]:
			return checkpoint[1]
	return 0

## Only the plate, the HP gem, the ability gem and the graveyard counter take input.
func _has_point(pt: Vector2) -> bool:
	return PLATE.has_point(pt) or (shows_graveyard and GRAVE_RECT.has_point(pt)) or (leader_id != CardDB.LEADERLESS_ID and pt.distance_to(AC) <= AR + 4) or pt.distance_to(HP_C) <= 22 or (commander_damage_limit > 0 and COMMANDER_DAMAGE_RECT.has_point(pt))

func _process(delta: float) -> void:
	if targetable or target_selected or ability_ready or active or requiem > 0 or ward_hits > 0 or _status_count() > CardView.MAX_STATUS_MEDALLIONS:
		_t += delta
		_redraw_acc += delta
		if _redraw_acc >= GraphicsQuality.leader_redraw_interval:
			_redraw_acc = 0.0
			queue_redraw()

var _redraw_acc := 0.0

func _gui_input(e: InputEvent) -> void:
	# touch: dragging off the gem starts aiming right away (the finger stays down)
	if e is InputEventMouseMotion and _holding and not _long and not passive 			and e.position.distance_to(AC) > AR + 12:
		_long = true
		ability_clicked.emit()
		return
	if e is InputEventMouseMotion:
		var over := shows_graveyard and GRAVE_RECT.has_point(e.position)
		if over != _hover_grave:
			_hover_grave = over
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over else Control.CURSOR_ARROW
			queue_redraw()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and shows_graveyard and GRAVE_RECT.has_point(e.position):
		if e.pressed:
			grave_clicked.emit()
		accept_event()
		return
	# touch has no hover: long-press the gem (or tap a passive one) to read the ability
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and CardView.touch_ui() \
			and e.position.distance_to(AC) <= AR + 2:
		if e.pressed:
			_holding = true
			_long = false
			var id := Time.get_ticks_msec()
			_press_id = id
			get_tree().create_timer(0.4).timeout.connect(func():
				if _holding and _press_id == id and is_instance_valid(self):
					_long = true
					_show_ability_popup())
		else:
			_holding = false
			if not _long:
				if passive:
					_show_ability_popup()
				else:
					ability_clicked.emit()
		accept_event()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if e.position.distance_to(AC) <= AR + 2:
			if not passive:
				ability_clicked.emit()
		else:
			portrait_clicked.emit()
		accept_event()

static func _avatar_oval(center: Vector2, radii: Vector2, closed := false) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(48):
		var angle := TAU * i / 48.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radii)
	if closed:
		points.append(points[0])
	return points


func _draw_player_avatar(trim: Color) -> void:
	var center := ART.get_center()
	var radii := PLAYER_AVATAR_RADII
	var ring := Vector2.ONE * (6.0 * PLAYER_AVATAR_SCALE)
	if _player_avatar_shapes.is_empty():
		var shoulders := PackedVector2Array()
		var base := center + Vector2(0, radii.y * 0.62)
		for step in range(17):
			var a := PI + PI * step / 16.0
			shoulders.append(base + Vector2(cos(a), sin(a)) * radii * 0.62)
		_player_avatar_shapes = [
			_avatar_oval(center, radii + ring),
			_avatar_oval(center, radii + ring, true),
			_avatar_oval(center, radii + Vector2.ONE * (3.5 * PLAYER_AVATAR_SCALE), true),
			_avatar_oval(center, radii),
			_avatar_oval(center + Vector2(0, -radii.y * 0.25), radii * Vector2(0.8, 0.62)),
			shoulders,
			_avatar_oval(center, radii, true),
		]
	var seat_color: Color = PLAYER_AVATAR_COLORS[posmod(_player_seat, PLAYER_AVATAR_COLORS.size())]
	var ink := seat_color.lightened(0.25)
	draw_colored_polygon(_player_avatar_shapes[0], seat_color.darkened(0.4))
	draw_polyline(_player_avatar_shapes[1], Color("#07060a"), 1.6 * PLAYER_AVATAR_SCALE, true)
	draw_polyline(_player_avatar_shapes[2], Color(trim, 0.9), 1.6 * PLAYER_AVATAR_SCALE, true)
	draw_colored_polygon(_player_avatar_shapes[3], seat_color.darkened(0.55))
	draw_colored_polygon(_player_avatar_shapes[4], Color(1, 1, 1, 0.07))
	draw_circle(center + Vector2(0, -radii.y * 0.22), radii.y * 0.30, ink)
	draw_colored_polygon(_player_avatar_shapes[5], ink)
	draw_polyline(_player_avatar_shapes[6], Color(trim, 0.9), 1.4 * PLAYER_AVATAR_SCALE, true)


func _draw() -> void:
	var f_title := UITheme.font("title_bold")
	var f_num := UITheme.font("heavy")
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	var ld := CardDB.leader(leader_id)
	var trim := CardView.GOLD_TRIM
	var P := PLATE

	# drop shadow, turn glow and target glow around the plate
	for i in 5:
		var g := P.grow(i * 2.2 + 1)
		g.position.y += 4
		_rrect_fill(g, RAD + i * 2, Color(0, 0, 0, 0.11))
	if active:
		for i in 6:
			_rrect_line(P.grow(3 + i * 3), RAD + i * 3, Color(UITheme.GOLD, 0.16 * (1.0 - i / 6.0) * (0.6 + 0.4 * pulse)), 3.2)
	if targetable and not target_selected:
		for i in 7:
			_rrect_line(P.grow(3 + i * 3), RAD + i * 3, Color(1, 0.25, 0.2, 0.28 * (1.0 - i / 7.0) * (0.5 + 0.5 * pulse)), 3.2)
	elif target_selected:
		for i in 7:
			_rrect_line(P.grow(3 + i * 3), RAD + i * 3, Color(UITheme.GOLD, 0.28 * (1.0 - i / 7.0) * (0.5 + 0.5 * pulse)), 3.2)

	_draw_ward_shells()

	# frame: essence gradient body, dark outer edge, gold trim with a top highlight
	_rrect_grad(P, RAD, Color(_style["top"]), Color(_style["bot"]))
	_rrect_line(P.grow(-0.5), RAD, Color("#07060a"), 1.6)
	_rrect_line(P.grow(-2.6), RAD - 2, Color(trim, 0.85), 1.1)
	if ward_hits > 0:
		# a thin frost film on the plate's inner edge: the Leader itself reads as sealed
		_rrect_line(P.grow(-1.2), RAD - 1, Color(WARD_COLS[mini(ward_hits, WARD_SLOTS) - 1], (0.4 + 0.15 * pulse) * ward_forge), 1.8)
	draw_line(Vector2(P.position.x + RAD, 1.6), Vector2(P.end.x - RAD, 1.6), Color(1, 1, 1, 0.3), 1.0)

	# art window
	draw_rect(ART.grow(1.5), Color("#07060a"))
	if _tex:
		var ts := _tex.get_size()
		var k: float = max(ART.size.x / ts.x, ART.size.y / ts.y)
		var src := ART.size / k
		# the face sits near the top of the (tall) portrait
		draw_texture_rect_region(_tex, ART, Rect2(Vector2((ts.x - src.x) / 2, clampf(ts.y * 0.02, 0.0, ts.y - src.y)), src))
	else:
		draw_rect(ART, elem_color.darkened(0.6))
		if leader_id == CardDB.LEADERLESS_ID:
			_draw_player_avatar(trim)
	_vgrad(Rect2(ART.position, Vector2(ART.size.x, 12)), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0))
	_vgrad(Rect2(ART.position + Vector2(0, ART.size.y - 20), Vector2(ART.size.x, 20)), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55))
	draw_rect(ART.grow(0.5), Color(trim, 0.9), false, 1.2)
	for c in [ART.position, Vector2(ART.end.x, ART.position.y)]:
		_diamond(c, 5, trim, UITheme.GOLD_LIGHT)
	if targetable and not target_selected:
		_rrect_line(P.grow(1), RAD, Color(1, 0.35, 0.3, 0.6 + 0.4 * pulse), 3)
	elif target_selected:
		_rrect_line(P.grow(1), RAD, Color(UITheme.GOLD_LIGHT, 0.75 + 0.25 * pulse), 3)

	# name banner, kept clear of the HP gem on its right
	_rrect_fill(BANNER, 5, Color("#16131c"))
	_rrect_line(BANNER, 5, Color(UITheme.GOLD, 0.7), 1.5)
	var nm := String(ld["name"]).to_upper()
	var fs := 17
	while fs > 9 and f_title.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 100:
		fs -= 1
	_text(f_title, nm, Vector2(BANNER.position.x + 50, BANNER.position.y + 18), fs, UITheme.GOLD_LIGHT)

	# HP gem (shield shape) hanging off the bottom-right corner
	var hc := HP_C
	var low := hp <= 8
	var sh := PackedVector2Array([hc + Vector2(-20, -20), hc + Vector2(20, -20), hc + Vector2(20, 2), hc + Vector2(0, 24), hc + Vector2(-20, 2)])
	draw_colored_polygon(_grow(sh, hc, 1.18), Color(0, 0, 0, 0.6))
	draw_colored_polygon(sh, UITheme.HP.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([sh[0], sh[1], hc + Vector2(16, -6), hc + Vector2(-16, -6)]), Color(1, 1, 1, 0.12))
	draw_polyline(sh + PackedVector2Array([sh[0]]), UITheme.GOLD if not low else Color(1, 0.5, 0.4, 0.6 + 0.4 * pulse), 2, true)
	var hp_text := str(hp)
	var hp_width := f_num.get_string_size(hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var hp_font_size := clampi(floori(26.0 * 37.0 / maxf(37.0, hp_width)), 5, 26)
	_text(f_num, hp_text, hc + Vector2(0, hp_font_size * 0.34), hp_font_size, Color.WHITE)

	_draw_dot_badges(pulse)

	_draw_ward_badge(f_num)

	if leader_id != CardDB.LEADERLESS_ID:
		# ability gem
		var usable := ability_ready or passive
		var ring := UITheme.GOLD if usable else Color(0.45, 0.42, 0.4)
		if usable:
			for i in 5:
				draw_circle(AC, AR + 4 + i * 2.5, Color(elem_color, 0.07 * (1.0 - i / 5.0) * (0.6 + 0.4 * pulse)))
		if ability_ready and not passive:
			# same "playable" green as the hand cards, ~8% hotter since the gem is small and easy to forget
			for i in 4:
				draw_arc(AC, AR + 2 + i * 2.4, 0, TAU, 48, Color(READY_GLOW, minf(1.0, (0.9 - i * 0.22) * 1.08) * (0.65 + 0.35 * pulse)), 2.4, true)
		draw_circle(AC + Vector2(0, 3), AR + 3, Color(0, 0, 0, 0.5))
		draw_circle(AC, AR, elem_color.darkened(0.55 if usable else 0.8))
		draw_circle(AC + Vector2(0, -AR * 0.3), AR * 0.62, Color(elem_color.lightened(0.3), 0.22 if usable else 0.06))
		draw_arc(AC, AR, 0, TAU, 48, ring.lightened(0.2) if _hover_ability and usable else ring, 2.5, true)
		_text(f_title, String(ld["ability"]["name"]).substr(0, 1), AC + Vector2(0, 8), 22, Color.WHITE if usable else Color(1, 1, 1, 0.35))
		# its cost, a small Momentum gem
		if not passive:
			var cc := AC + Vector2(AR * 0.75, -AR * 0.75)
			# an ability paid only in Vida (Sengoku) shows a red heart instead of a Momentum number
			var pays_life_only: bool = ability_cost == 0 and ld["ability"].has("life_cost")
			if pays_life_only:
				# dark gem so the red heart stands out; the heart is drawn as shapes because the web font may lack ♥
				_diamond(cc, 11, LIFE_COST_COLOR.darkened(0.7) if usable else Color(0.3, 0.3, 0.35), Color(1, 1, 1, 0.8))
				draw_heart(self, cc + Vector2(0, -1), 8.0, LIFE_COST_COLOR.lightened(0.15) if usable else Color(0.5, 0.5, 0.55))
			else:
				_diamond(cc, 11, CardView.COST_COL.darkened(0.2) if usable else Color(0.3, 0.3, 0.35), Color(1, 1, 1, 0.8))
				_text(f_num, str(ability_cost), cc + Vector2(0, 5), 14, Color.WHITE)
		var gem_label := "PASSIVA" if passive else "HABILIDADE"
		if ability_uses >= 0:
			gem_label += " (%d/%d)" % [ability_uses, int(CardDB.leader(leader_id)["ability"]["max_per_turn"])]
		_text(UITheme.font("bold"), gem_label, AC + Vector2(0, AR + 16), 12, Color(UITheme.TEXT, 0.7))

	# deck pile (its own child node, rebuilt here) and graveyard counter
	_deck_pile.visible = shows_deck_pile
	if shows_deck_pile:
		_deck_pile.show_count(deck, fatigue)
	if shows_graveyard:
		_counter(Vector2(230, 98), true, grave, true)

## How many different timed statuses (Veneno, Sangramento...) are on this Leader.
func _status_count() -> int:
	var count := 0
	for dot_id in CardView.STATUS_ORDER:
		if int(dot_markers.get(dot_id, 0)) > 0:
			count += 1
	return count

func _draw_dot_badges(pulse: float) -> void:
	# The column hangs off the right edge of the plate (between the plate and the deck pile), from the top
	# down to just above the HP gem. Past 3 statuses the last medallion takes turns (see CardView.draw_status_column).
	CardView.draw_status_column(self, dot_markers, PLATE.end.x, 6.0, 100.0, [12.0 * 1.4, 12.0 * 1.2, 12.0], 1.0, _t, pulse, 1.2)

## Small plate with a drawn icon (tombstone) and a count.
func _counter(pos: Vector2, tomb: bool, n: int, clickable := false) -> void:
	var r := Rect2(pos - Vector2(25, 0), Vector2(50, 30))
	var hot := clickable and _hover_grave
	var glowing := tomb and requiem > 0
	if glowing:
		# same "playable" green as the hand cards: a Réquiem spell can be cast from in here
		var glow_pulse := 0.5 + 0.5 * sin(_t * 4.0)
		for i in 4:
			draw_style_box(UITheme.box(Color(0, 0, 0, 0), 5 + i * 2, Color(READY_GLOW, (0.85 - i * 0.2) * (0.65 + 0.35 * glow_pulse)), 2), r.grow(1.0 + i * 2.0))
	var rim := Color(UITheme.GOLD, 0.9 if hot else (0.5 if clickable else 0.25))
	draw_style_box(UITheme.box(Color(UITheme.GOLD_DARK, 0.35) if hot else Color(0, 0, 0, 0.45), 5, rim, 2 if clickable else 1), r)
	var ic := r.position + Vector2(10, 15)
	var ink := Color(UITheme.GOLD_LIGHT, 0.95) if hot else Color(UITheme.TEXT, 0.75)
	if tomb:
		draw_tombstone_icon(self, ic, ink)
	var f := UITheme.font("heavy")
	var t := str(n)
	draw_string_outline(f, r.position + Vector2(20, 22), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.8))
	draw_string(f, r.position + Vector2(20, 22), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UITheme.TEXT)
	if glowing:
		# badge on the top-right corner: how many Réquiem spells are castable
		var badge := r.position + Vector2(r.size.x - 2, 2)
		draw_circle(badge, 11, Color(0, 0, 0, 0.85))
		draw_circle(badge, 9, READY_GLOW.darkened(0.35))
		draw_arc(badge, 9, 0, TAU, 24, READY_GLOW.lightened(0.3), 1.5, true)
		draw_string(f, badge + Vector2(-5, 6), str(requiem), HORIZONTAL_ALIGNMENT_LEFT, 10, 15, Color.WHITE)

# Graveyard icon: a rounded-top headstone with an engraved cross, sitting on a little mound of dirt.
# (Not a skull on purpose: the skull is already the Trevas domain symbol.)
static func draw_tombstone_icon(canvas: CanvasItem, center: Vector2, ink: Color) -> void:
	var stone_half_width := 5.5
	var arch_center := center + Vector2(0, -3)
	var stone_bottom := center.y + 6.0
	var stone_outline := PackedVector2Array()
	for step in 11:
		var angle := PI + PI * step / 10.0
		stone_outline.append(arch_center + Vector2(cos(angle), sin(angle)) * stone_half_width)
	stone_outline.append(Vector2(center.x + stone_half_width, stone_bottom))
	stone_outline.append(Vector2(center.x - stone_half_width, stone_bottom))
	canvas.draw_colored_polygon(stone_outline, ink)
	# engraved cross, cut into the stone with a dark color
	var engraving := Color(0, 0, 0, 0.7)
	canvas.draw_rect(Rect2(center + Vector2(-0.8, -5.5), Vector2(1.6, 7.5)), engraving)
	canvas.draw_rect(Rect2(center + Vector2(-2.8, -3.5), Vector2(5.6, 1.6)), engraving)
	# mound of dirt at the base, a bit wider than the stone
	var mound := PackedVector2Array()
	for step in 9:
		var angle := PI + PI * step / 8.0
		mound.append(Vector2(center.x, stone_bottom + 1.5) + Vector2(cos(angle) * 8.5, sin(angle) * 2.5))
	canvas.draw_colored_polygon(mound, ink.darkened(0.45))

func _diamond(c: Vector2, r: float, col: Color, rim: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)])
	draw_colored_polygon(pts, col)
	draw_colored_polygon(PackedVector2Array([pts[0], pts[1], c, pts[3]]), Color(1, 1, 1, 0.18))
	draw_polyline(pts + PackedVector2Array([pts[0]]), rim, 1.2, true)

## Câmara de Êxtase aftermath: three concentric ice shells around the plate, one per hit still to be
## negated. The outer shell is the next to break. Each one keeps its own rhythm: the light running along
## it turns the other way on the middle shell, and a node on the top edge marks it.
func _draw_ward_shells() -> void:
	if ward_hits <= 0 and _ward_breaks.is_empty():
		return
	var center := PLATE.get_center()
	var urgent := 0.5 + 0.5 * sin(_t * 9.0) if ward_hits == 1 else 1.0 ## the last shell throbs: one more hit and it is gone
	for slot in WARD_SLOTS:
		var breaking: float = _ward_breaks.get(slot, -1.0)
		var live := slot < ward_hits
		if not live and breaking < 0.0:
			continue
		var rise := clampf(ward_forge * 3.0 - slot, 0.0, 1.0) if live else 1.0
		var gap: float = WARD_GAPS[slot] + (1.0 - rise) * 7.0
		var alpha := rise
		if breaking >= 0.0:
			gap += breaking * 9.0
			alpha = pow(1.0 - breaking, 1.6)
		elif slot == 0 and ward_hits == 1:
			alpha *= 0.65 + 0.35 * urgent
		var base: Color = WARD_COLS[slot]
		var col := base.lerp(Color.WHITE, clampf(ward_flash * 0.8, 0.0, 1.0))
		var rect := PLATE.grow(gap)
		var pts := _rrect_pts(rect, RAD + gap)
		pts.append(pts[0])
		if breaking >= 0.0:
			_draw_ward_shards(pts, center, breaking, col, alpha)
			continue
		draw_polyline(pts, Color(col, 0.20 * alpha), 8.0, true)
		draw_polyline(pts, Color(col, 0.95 * alpha), 3.0, true)
		draw_polyline(pts, Color(Color.WHITE, 0.35 * alpha), 1.0, true)
		_draw_ward_glint(pts, slot, col, alpha)
		_diamond(Vector2(center.x, rect.position.y), 4.6, Color(col, alpha), Color(1, 1, 1, 0.9 * alpha))

## Shell counter on the plate's bottom-left corner: a big number inside a ring of three arcs, one per shell, in
## the shell's own color (dark when already spent). Counting never depends on squinting at the outlines.
func _draw_ward_badge(f_num: Font) -> void:
	if ward_hits <= 0:
		return
	var c := WARD_BADGE_C
	var radius := 14.0
	var left := mini(ward_hits, WARD_SLOTS)
	var top: Color = WARD_COLS[left - 1]
	var shown := clampf(ward_forge * 1.5, 0.0, 1.0)
	var flare := clampf(ward_flash, 0.0, 1.0)
	draw_circle(c + Vector2(0, 2), radius + 4, Color(0, 0, 0, 0.55 * shown))
	draw_circle(c, radius + 3, Color(0.04, 0.05, 0.1, 0.95 * shown))
	draw_circle(c, radius - 3, Color(top.darkened(0.7), shown))
	for slot in WARD_SLOTS:
		var start := -PI / 2 + TAU * slot / WARD_SLOTS + 0.2
		var stop := start + TAU / WARD_SLOTS - 0.4
		var live := slot < left
		var seg: Color = WARD_COLS[slot]
		if live:
			draw_arc(c, radius, start, stop, 12, Color(seg.lerp(Color.WHITE, flare * 0.6), shown), 3.6, true)
		else:
			draw_arc(c, radius, start, stop, 12, Color(0.3, 0.32, 0.4, 0.55 * shown), 3.6, true)
	var glow := 0.75 + 0.25 * sin(_t * 6.0)
	_text(f_num, str(left), c + Vector2(0, 7), 20, Color(top.lerp(Color.WHITE, 0.55 + 0.3 * flare), shown * glow))

## A short comet of light travelling along a shell (the middle shell runs the opposite way).
func _draw_ward_glint(pts: PackedVector2Array, slot: int, _col: Color, alpha: float) -> void:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var sgn := -1.0 if slot == 1 else 1.0
	var head := fposmod(_t * (0.12 + 0.04 * slot) * sgn + slot / 3.0, 1.0) * total
	var steps := 9
	var step_len := total * 0.022
	var prev := _ward_point_at(pts, total, head)
	for k in steps:
		var next := _ward_point_at(pts, total, head - sgn * step_len * (k + 1))
		draw_line(prev, next, Color(1, 1, 1, (1.0 - float(k) / steps) * 0.85 * alpha), 2.4 - 1.2 * k / steps, true)
		prev = next

func _ward_point_at(pts: PackedVector2Array, total: float, dist: float) -> Vector2:
	var d := fposmod(dist, total)
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if d <= seg:
			return pts[i].lerp(pts[i + 1], d / maxf(seg, 0.001))
		d -= seg
	return pts[0]

## A shattering shell: the outline splits into shards that drift outward and fade.
func _draw_ward_shards(pts: PackedVector2Array, center: Vector2, progress: float, col: Color, alpha: float) -> void:
	var chunk := 4
	var index := 0
	var i := 0
	while i < pts.size() - 1:
		var last := mini(i + chunk, pts.size() - 1)
		var piece := pts.slice(i, last + 1)
		var mid: Vector2 = piece[piece.size() >> 1]
		var drift := (mid - center).normalized() * progress * (10.0 + 8.0 * absf(sin(index * 2.3)))
		var moved := PackedVector2Array()
		for p in piece:
			moved.append(p + drift)
		draw_polyline(moved, Color(col, 0.9 * alpha), maxf(0.6, 2.2 * (1.0 - progress)), true)
		i += chunk
		index += 1

func _grow(pts: PackedVector2Array, c: Vector2, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p - c) * k)
	return out

func _rrect_pts(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [[Vector2(r.end.x - rad, r.position.y + rad), -PI / 2], [Vector2(r.end.x - rad, r.end.y - rad), 0.0],
		[Vector2(r.position.x + rad, r.end.y - rad), PI / 2], [Vector2(r.position.x + rad, r.position.y + rad), PI]]
	for c in corners:
		for i in 7:
			var a: float = c[1] + (PI / 2) * i / 6.0
			pts.append(c[0] + Vector2(cos(a), sin(a)) * rad)
	return pts

func _rrect_fill(r: Rect2, rad: float, col: Color) -> void:
	draw_colored_polygon(_rrect_pts(r, rad), col)

func _rrect_line(r: Rect2, rad: float, col: Color, w: float) -> void:
	var pts := _rrect_pts(r, rad)
	pts.append(pts[0])
	draw_polyline(pts, col, w, true)

func _rrect_grad(r: Rect2, rad: float, top: Color, bot: Color) -> void:
	var pts := _rrect_pts(r, rad)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bot, clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
	draw_polygon(pts, cols)

func _vgrad(r: Rect2, top: Color, bot: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bot, bot]))

func _text(font: Font, t: String, center: Vector2, fs: int, col: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(center.x - w / 2, center.y)
	draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

## Touch: the ability panel on a dimmed layer; any tap closes it.
func _show_ability_popup() -> void:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			layer.queue_free())
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.tooltip_box())
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ability_panel(CardDB.leader(leader_id)["ability"], elem_color, ability_uses, ability_life_cost_now))
	layer.add_child(p)
	get_tree().root.add_child(layer)
	await get_tree().process_frame # let the wrapped text settle its height
	if not is_instance_valid(p):
		return
	var vp := layer.size
	var want := global_position + AC + Vector2(AR + 12, -AR)
	p.position = Vector2(clamp(want.x, 8, vp.x - p.size.x - 8), clamp(want.y, 8, vp.y - p.size.y - 8))

## Ability card body: gold title, cost/speed chips, rules text that wraps.
## The chips already say speed, cost and "1× por turno", so the matching
## lead-in of the text is dropped.
static func ability_panel(ab: Dictionary, col: Color, uses_spent := -1, life_cost_now := -1) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title := Label.new()
	title.text = ab["name"]
	title.add_theme_font_override("font", UITheme.font("title_bold"))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UITheme.GOLD_LIGHT)
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	box.add_child(title)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	var passive := bool(ab.get("passive", false))
	if passive:
		chips.add_child(_chip("PASSIVA", col.lightened(0.25)))
	else:
		if int(ab["cost"]) > 0 or not ab.has("life_cost"):
			chips.add_child(_chip("◆ %d %s" % [int(ab["cost"]), "ORBE" if int(ab["cost"]) == 1 else "ORBES"], CardView.COST_COL))
		if ab.has("life_cost"):
			chips.add_child(_life_cost_chip(ab["life_cost"], life_cost_now))
	if ab.has("graveyard_cost"):
		chips.add_child(_chip(_graveyard_cost_chip_text(ab["graveyard_cost"]), UITheme.TEXT))
	if not passive and ab.has("speed"):
		chips.add_child(_speed_seal(str(ab["speed"])))
	if ab.has("max_per_turn"):
		var limit_text := "%d× POR TURNO" % int(ab["max_per_turn"])
		if uses_spent >= 0:
			limit_text += " (%d/%d)" % [uses_spent, int(ab["max_per_turn"])]
		chips.add_child(_chip(limit_text, UITheme.TEXT))
	elif ab.get("once_per_turn", false):
		chips.add_child(_chip("1× POR TURNO", UITheme.TEXT))
	elif ab.get("once_per_cycle", false):
		chips.add_child(_chip("1× ATÉ SEU PRÓXIMO TURNO", UITheme.TEXT))
	box.add_child(chips)

	var rule := ColorRect.new()
	rule.color = Color(UITheme.GOLD, 0.3)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)

	var body: String = ab["text"]
	for lead in [r"^(Lenta|Rápida|Instantânea|Passiva)\.\s*", r"^\d+ (?:de Momentum|Momentum|orbes?(?: de (?:Momentum|mana))?), uma vez por turno:\s*", r"^\d+ (?:de Momentum|Momentum|orbes?(?: de (?:Momentum|mana))?):\s*", r"^Paga [^:]*, uma vez por turno:\s*", r"^Uma vez por turno:\s*"]:
		body = RegEx.create_from_string(lead).sub(body, "")
	if body != "":
		body = body.substr(0, 1).to_upper() + body.substr(1)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rt.custom_minimum_size = Vector2(420, 0)
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt.add_theme_font_size_override("normal_font_size", 21)
	rt.add_theme_font_size_override("bold_font_size", 21)
	rt.add_theme_constant_override("line_separation", 3)
	rt.text = CardView.colorize_rules(body, 21)
	box.add_child(rt)
	return box

## The same speed seal the spell cards print (assets/ui/speed_<speed>.png), shrunk to chip height.
static func _speed_seal(speed: String) -> Control:
	var seal := TextureRect.new()
	seal.texture = load("res://assets/ui/speed_%s.png" % speed)
	seal.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.custom_minimum_size = Vector2(0, 24)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return seal

## Chip text for an ability's life_cost {start, increase_per_own_turn}: the value it has right now ("4 VIDA"),
## or "X VIDA" when the caller does not know it (no live match). The red heart is drawn beside it by _life_cost_chip.
static func _life_cost_chip_text(life_cost: Dictionary, cost_now := -1) -> String:
	if cost_now >= 0:
		return "%d VIDA" % cost_now
	if int(life_cost.get("increase_per_own_turn", 0)) == 0:
		return "%d VIDA" % int(life_cost.get("start", 0))
	return "X VIDA"

## Chip text for an ability's graveyard_cost {kind, amount}: "BANE 2 FEITIÇOS DO CEMITÉRIO".
static func _graveyard_cost_chip_text(graveyard_cost: Dictionary) -> String:
	var amount := int(graveyard_cost.get("amount", 0))
	var kind_names := {"spell": ["FEITIÇO", "FEITIÇOS"], "unit": ["CRIATURA", "CRIATURAS"], "artifact": ["ARTEFATO", "ARTEFATOS"]}
	var names: Array = kind_names.get(String(graveyard_cost.get("kind", "")), ["CARTA", "CARTAS"])
	return "BANE %d %s DO CEMITÉRIO" % [amount, names[0] if amount == 1 else names[1]]

## The Vida cost chip: a red heart followed by the value ("♥ 4 VIDA").
static func _life_cost_chip(life_cost: Dictionary, cost_now := -1) -> Control:
	var chip := _chip(_life_cost_chip_text(life_cost, cost_now), LIFE_COST_COLOR)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var icon := HeartIcon.new()
	icon.color = LIFE_COST_COLOR.lightened(0.15)
	row.add_child(icon)
	# move the text label (the chip's only child) into the row, after the heart
	var label := chip.get_child(0)
	chip.remove_child(label)
	row.add_child(label)
	chip.add_child(row)
	return chip

## Draws a heart centered on `center`, `size` being its half-width. Built from two circles and a triangle
## (the same shape as the "roubo de vida" marker on the cards), so it never depends on a font glyph.
static func draw_heart(canvas: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	for side in [-1.0, 1.0]:
		canvas.draw_circle(center + Vector2(side * 0.28, -0.2) * size, 0.34 * size, color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-0.6, -0.06) * size,
		center + Vector2(0.6, -0.06) * size,
		center + Vector2(0, 0.7) * size,
	]), color)

## A small heart as its own control, so it can sit inside a chip next to a Label.
class HeartIcon extends Control:
	var color := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(16, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		LeaderView.draw_heart(self, size / 2.0 + Vector2(0, 1), 8.0, color)

static func _chip(t: String, col: Color) -> Control:
	var c := PanelContainer.new()
	var sb := UITheme.box(Color(col.darkened(0.75), 0.9), 5, Color(col, 0.55), 1)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	c.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", UITheme.font("heavy"))
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", col)
	c.add_child(l)
	return c

## Hover target over the ability gem; desktop hover shows the ability panel.
class AbilityGem extends Control:
	var ability: Dictionary
	var elem_color := Color.WHITE
	var uses_spent := -1
	var life_cost_now := -1

	func _make_custom_tooltip(_for_text: String) -> Object:
		return LeaderView.ability_panel(ability, elem_color, uses_spent, life_cost_now)

## The deck as a physical pile seen slightly from the front: a soft shadow on the
## table, the side of the stack with every card edge visible (it gets thinner at
## each checkpoint as the deck runs low), a slightly crooked card peeking out under
## the top one, the top card back and a round count badge at the front.
## Empty deck: a faint outline of where the pile was and the next Fadiga damage.
class DeckPile extends Control:
	const EDGE_DARK := Color("#1d1736")
	const EDGE_LIGHT := Color("#3a2f63")
	const CORNER := 4
	var _shown_count := -1
	var _shown_fatigue := -1
	var base_top_left := LeaderView.DECK_BASE_TOP_LEFT ## bottom card of the pile, in this node's coordinates
	var card_scale := LeaderView.DECK_CARD_SCALE ## size of each card of the pile (the viewer's pile in the HUD column is bigger)
	signal watch_tapped(card_id: String) ## the player tapped the watched card's medallion
	var commander_rules := false
	var _watch := {} ## the card waiting in this deck to jump into play (GameState.deck_summon_watches entry), {} when none
	var _glow_time := 0.0
	var _burst := -1.0 ## 0..1 while the "it just became ready" ring expands, -1 when idle

	## A card in this deck is waiting to enter play by itself (Rusco): it hangs a portrait medallion on the pile
	## that says whether it will come in when the turn ends. Call before show_count, which builds the medallion.
	func set_watch(watch: Dictionary) -> void:
		_watch = watch
		_shown_count = -1 # force show_count to rebuild
		set_process(String(watch.get("state", "waiting")) != "waiting")

	## The watched card just became ready: a ring of light spreads out of the pile once.
	func ignite() -> void:
		_burst = 0.0
		set_process(true)

	func _process(delta: float) -> void:
		_glow_time += delta
		if _burst >= 0.0:
			_burst += delta / 0.7
			if _burst > 1.0:
				_burst = -1.0
		queue_redraw()
		for child in get_children():
			if child is WatchMedallion:
				child.queue_redraw()
		if _burst < 0.0 and String(_watch.get("state", "waiting")) == "waiting":
			set_process(false)

	## Center of the top card, in this node's coordinates: drawn cards fly out from here.
	func top_center(count: int) -> Vector2:
		return base_top_left - Vector2(0, LeaderView.deck_thickness(count)) + CardView.BASE * card_scale / 2.0

	## Width of one card of the pile (a drawn card starts its flight at this size).
	func card_width() -> float:
		return CardView.BASE.x * card_scale

	func show_count(count: int, fatigue: int) -> void:
		if count == _shown_count and fatigue == _shown_fatigue:
			return
		_shown_count = count
		_shown_fatigue = fatigue
		for child in get_children():
			child.queue_free()
		var top_left := base_top_left - Vector2(0, LeaderView.deck_thickness(count))
		if count >= 2:
			# a card a bit out of line under the top one, so the pile looks handled, not printed
			var crooked := _card_back(top_left + Vector2(2, 1), deg_to_rad(5.0))
			crooked.modulate = Color(0.7, 0.7, 0.75)
		if count >= 1:
			_card_back(top_left, deg_to_rad(-1.5))
		var badge := CountBadge.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.count = count
		badge.fatigue = fatigue
		var card_size := CardView.BASE * card_scale
		badge.center = base_top_left + Vector2(card_size.x / 2.0, card_size.y - 2)
		add_child(badge)
		if not _watch.is_empty() and count >= 1:
			var medallion := WatchMedallion.new()
			medallion.watch = _watch
			medallion.commander_rules = commander_rules
			medallion.size = Vector2(WatchMedallion.TOUCH_SIZE, WatchMedallion.TOUCH_SIZE)
			# hangs off the top-right corner of the top card, like a seal pinned to the pile
			var top_right := top_left + Vector2(card_size.x - 8.0, 8.0)
			medallion.position = top_right - medallion.size / 2.0
			medallion.tapped.connect(func(): watch_tapped.emit(String(_watch.get("card_id", ""))))
			add_child(medallion)
		queue_redraw()

	func _card_back(top_left: Vector2, tilt: float) -> CardView:
		var back := CardView.new().setup("", {}, card_scale)
		back.face_down = true
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.pivot_offset = back.size / 2.0
		back.position = top_left
		back.rotation = tilt
		add_child(back)
		return back

	func _draw() -> void:
		var card_size := CardView.BASE * card_scale
		var base := Rect2(base_top_left, card_size)
		if _shown_count <= 0:
			draw_style_box(UITheme.box(Color(0, 0, 0, 0.35), CORNER, Color(UITheme.TEXT, 0.22), 1), base)
			return
		_draw_watch_glow(base)
		# soft shadow cast on the table, longer toward the bottom-right
		for i in 6:
			var shadow := base.grow(1.0 + i * 1.6)
			shadow.position += Vector2(2.5, 3.5)
			draw_style_box(UITheme.box(Color(0, 0, 0, 0.09), CORNER + i * 2, Color(0, 0, 0, 0), 0), shadow)
		# side of the stack: one rounded card per pixel of thickness, bottom first,
		# alternating tones with a tiny sideways jitter so the edges read as separate cards
		var thickness := LeaderView.deck_thickness(_shown_count)
		for layer in thickness:
			var jitter := sin(layer * 12.9898) * 0.9
			var card := Rect2(base.position + Vector2(jitter, -layer), card_size)
			var depth := 1.0 - float(layer) / maxf(1.0, thickness) # 1 at the bottom, near 0 at the top
			var tone := EDGE_LIGHT if layer % 2 == 0 else EDGE_DARK
			draw_style_box(UITheme.box(tone.darkened(0.35 * depth), CORNER, Color(0, 0, 0, 0), 0), card)
			if layer % 3 == 1:
				# thin gold line: the trim of the card backs, seen from the side
				var y := card.end.y - 0.5
				draw_line(Vector2(card.position.x + CORNER, y), Vector2(card.end.x - CORNER, y), Color(UITheme.GOLD, 0.35 - 0.2 * depth), 1.0)
		# light catching the front-bottom edge of the whole stack
		draw_line(Vector2(base.position.x + CORNER, base.end.y - 0.5), Vector2(base.end.x - CORNER, base.end.y - 0.5), Color(1, 1, 1, 0.12), 1.0)

	## The whole pile glows in the watch colour: green and pulsing when the watched card will enter play at the
	## end of the turn, a steady amber rim when it is held back (something is missing), nothing while it just waits.
	## When it has just become ready, a ring of light also spreads out of the pile once.
	func _draw_watch_glow(base: Rect2) -> void:
		var state := String(_watch.get("state", "waiting"))
		if state == "waiting":
			return
		var thickness := LeaderView.deck_thickness(_shown_count)
		var pile := Rect2(base.position - Vector2(0, thickness), base.size + Vector2(0, thickness))
		var color := WatchMedallion.ring_color(state)
		var pulse := 0.5 + 0.5 * sin(_glow_time * 4.0) if state == "ready" else 0.0
		var strength := (0.65 + 0.35 * pulse) if state == "ready" else 0.45
		for i in 3:
			draw_style_box(UITheme.box(Color(0, 0, 0, 0), CORNER + 1 + i * 2, Color(color, (0.85 - i * 0.2) * strength), 2), pile.grow(1.0 + i * 2.0))
		if _burst >= 0.0:
			var spread := 4.0 + _burst * 34.0
			draw_style_box(UITheme.box(Color(0, 0, 0, 0), CORNER + int(spread), Color(color, (1.0 - _burst) * 0.9), 3), pile.grow(spread))

	## Round seal pinned to the pile's top-right corner: the watched card's portrait inside a ring that says
	## whether it will jump into play at the end of the turn. Dim gold = waiting for its condition, green =
	## it will come in, amber = the condition is met but something is missing. A pip at the lower right shows
	## the fee (red when it is the Momentum that is missing, "!" when it is the room on the board).
	## Tapping it opens the card; hovering shows its rules and the state in words.
	class WatchMedallion extends Control:
		signal tapped
		const TOUCH_SIZE := 60.0 ## fingertip-sized hit area; the seal itself is a bit smaller
		const RADIUS := 25.0
		const PIP_RADIUS := 11.0
		const WAITING_RING := Color("#c9a64e")
		const BLOCKED_RING := Color("#ffb347")
		const CommanderWording := preload("res://scripts/ui/commander_wording.gd")
		var commander_rules := false
		var watch := {}

		static func ring_color(state: String) -> Color:
			match state:
				"ready": return LeaderView.READY_GLOW
				"blocked": return BLOCKED_RING
			return WAITING_RING

		func _ready() -> void:
			mouse_filter = Control.MOUSE_FILTER_STOP
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			tooltip_text = _tooltip()

		func _gui_input(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				accept_event()
				tapped.emit()

		func _tooltip() -> String:
			var card := CardDB.card(String(watch.get("card_id", "")))
			var fee := int(watch.get("fee", 0))
			var resources := "Bateria primeiro, depois orbes de Momentum" if bool(watch.get("battery_first", false)) else "orbes de Momentum"
			var status := "Esperando: a condição ainda não foi cumprida neste turno."
			match String(watch.get("state", "waiting")):
				"ready": status = "Vai entrar em campo no fim do turno. Custo: %d (%s)." % [fee, resources]
				"blocked":
					if String(watch.get("missing", "")) == "room":
						status = "Condição cumprida, mas não há espaço no campo: libere uma casa."
					else:
						status = "Condição cumprida, mas não há recursos para pagar o custo de %d (%s)." % [fee, resources]
			return "%s\n%s\n\n%s" % [card.get("name", ""), CommanderWording.render_fixed_healing(String(card.get("text", "")), commander_rules), status]

		func _draw() -> void:
			var state := String(watch.get("state", "waiting"))
			var center := size / 2.0
			var ring := ring_color(state)
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 4.0) if state == "ready" else 0.0
			draw_circle(center + Vector2(0, 2), RADIUS + 3, Color(0, 0, 0, 0.55))
			draw_circle(center, RADIUS + 2, Color("#120e22"))
			_draw_portrait(center, Color.WHITE if state != "waiting" else Color(0.72, 0.72, 0.78))
			if state == "ready":
				draw_arc(center, RADIUS + 3.5, 0, TAU, 40, Color(ring, 0.25 + 0.4 * pulse), 3.0, true)
			draw_arc(center, RADIUS + 1.0, 0, TAU, 48, ring, 3.0, true)
			_draw_pip(center + Vector2.ONE * RADIUS * 0.72, state, ring)

		## The card's art cropped to a circle (square crop biased toward the top, where the face usually is).
		func _draw_portrait(center: Vector2, tint: Color) -> void:
			var art := CardView.thumbnail(String(CardDB.card(String(watch.get("card_id", ""))).get("art", "")))
			if art == null:
				draw_circle(center, RADIUS, Color("#2a2147"))
				return
			var texture_size := art.get_size()
			var side := minf(texture_size.x, texture_size.y)
			var crop := Rect2(Vector2((texture_size.x - side) / 2.0, (texture_size.y - side) * 0.25), Vector2(side, side))
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for i in 48:
				var direction := Vector2.from_angle(TAU * i / 48.0)
				points.append(center + direction * RADIUS)
				uvs.append((crop.position + crop.size * (Vector2(0.5, 0.5) + direction * 0.5)) / texture_size)
			draw_colored_polygon(points, tint, uvs, art)

		func _draw_pip(at: Vector2, state: String, ring: Color) -> void:
			var text := str(int(watch.get("fee", 0)))
			var fill := Color("#120e22")
			var text_color := UITheme.TEXT
			if state == "blocked":
				fill = Color("#a32626") if String(watch.get("missing", "")) == "momentum" else BLOCKED_RING.darkened(0.5)
				if String(watch.get("missing", "")) == "room":
					text = "!"
			draw_circle(at, PIP_RADIUS + 1, Color(0, 0, 0, 0.6))
			draw_circle(at, PIP_RADIUS, fill)
			draw_arc(at, PIP_RADIUS, 0, TAU, 24, ring, 2.0, true)
			var font := UITheme.font("heavy")
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(font, at + Vector2(-width / 2.0, 5.8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, text_color)

	## Round count plate at the front of the pile: gold rim, dark face, the number
	## (or the next Fadiga damage in red when the deck is empty).
	class CountBadge extends Control:
		var count := 0
		var fatigue := 0
		var center := Vector2.ZERO

		func _draw() -> void:
			var radius := 13.0
			draw_circle(center + Vector2(0, 2), radius + 2, Color(0, 0, 0, 0.55))
			draw_circle(center, radius + 1.5, UITheme.GOLD_DARK)
			draw_circle(center, radius, Color("#120e22"))
			draw_arc(center, radius + 1, -PI * 0.95, -PI * 0.05, 16, Color(UITheme.GOLD_LIGHT, 0.8), 1.2, true)
			var text := str(count)
			var color := UITheme.TEXT
			var font_size := 15 if count < 100 else 12
			if count == 0 and fatigue > 0:
				text = "-%d" % fatigue
				color = Color(1.0, 0.45, 0.4)
				font_size = 13
			var font := UITheme.font("heavy")
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var at := center + Vector2(-width / 2.0, font_size * 0.36)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0, 0, 0, 0.9))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Self-contained HUD animation: only this small canvas item redraws or moves.
class CommanderDamageBadge extends Control:
	const NORMAL_INK := Color("#f5b299")
	const HOT_INK := Color("#ffd9b9")
	const WARNING_START := 13
	const CYCLE := 1.2
	var points := 0
	var limit := 0
	var warning := false
	var _time := 0.0
	var _acc := 0.0
	var _flash_left := 0.0
	var _beat := 0.0
	var _home := Vector2.ZERO
	var _face := StyleBoxFlat.new()
	var _halo := StyleBoxFlat.new()

	func _ready() -> void:
		_home = position
		pivot_offset = size * 0.5
		_face.set_corner_radius_all(6)
		_face.set_border_width_all(1)
		_halo.set_corner_radius_all(9)
		_halo.draw_center = false
		_halo.set_border_width_all(2)
		set_process(false)

	func sync(new_points: int, new_limit: int, hit: bool) -> void:
		points = new_points
		limit = new_limit
		visible = limit > 0
		var was_warning := warning
		warning = limit == 18 and points >= WARNING_START
		if warning and not was_warning:
			_time = 0.0
			_acc = 0.0
		elif not warning:
			position = _home
			scale = Vector2.ONE
			_beat = 0.0
		if not visible:
			_flash_left = 0.0
		elif hit:
			_flash_left = 0.36
		tooltip_text = "Dano de combate de Comandante: %d/%d. Ao atingir %d, perde a partida mesmo com Vida restante." % [points, limit, limit]
		set_process(visible and (warning or _flash_left > 0.0))
		queue_redraw()

	func _process(delta: float) -> void:
		_time = fmod(_time + delta, CYCLE)
		_flash_left = maxf(0.0, _flash_left - delta)
		_acc += delta
		if _acc < maxf(1.0 / 30.0, GraphicsQuality.leader_redraw_interval) and (warning or _flash_left > 0.0):
			return
		_acc = 0.0
		if warning:
			var t := _time / CYCLE
			# A strong but slow double beat; the numbers never vanish or strobe.
			_beat = maxf(pow(maxf(0.0, 1.0 - absf(t - 0.22) / 0.22), 2.0),
				0.58 * pow(maxf(0.0, 1.0 - absf(t - 0.52) / 0.16), 2.0))
			var intensity := lerpf(0.78, 1.0, clampf(float(points - WARNING_START) / 5.0, 0.0, 1.0))
			scale = Vector2.ONE * (1.0 + intensity * (0.06 + 0.20 * _beat))
			position = _home + Vector2(sin(_time * 34.0), cos(_time * 28.0) * 0.48) * (_beat * 4.2 * intensity)
		elif _flash_left <= 0.0:
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		if limit <= 0:
			return
		var r := Rect2(Vector2.ZERO, size)
		var flash := maxf(_beat, _flash_left / 0.36)
		var ink := HOT_INK if warning else NORMAL_INK
		if warning:
			var heat := Color("#ff7047")
			_halo.border_color = Color(heat, 0.14 + flash * 0.28)
			draw_style_box(_halo, r.grow(7.0 + flash * 3.0))
			_halo.border_color = Color(heat, 0.3 + flash * 0.62)
			draw_style_box(_halo, r.grow(3.0 + flash * 1.5))
		_face.bg_color = Color("#39171e").lerp(Color("#972c21"), flash * 0.64) if warning else Color("#19212d")
		_face.border_color = Color(ink.lerp(Color.WHITE, flash * 0.55), lerpf(0.86 if warning else 0.42, 1.0, flash))
		draw_style_box(_face, r)
		var font := UITheme.font("heavy")
		_draw_value(font, "DANO", r.get_center() + Vector2(0, -7), 9, Color("#f5d5c8") if warning else Color("#d4cbd0"))
		_draw_value(font, "%d/%d" % [points, limit], r.get_center() + Vector2(0, 11), 18, ink.lerp(Color.WHITE, flash * 0.68))
		var filled := clampf(float(points) / limit, 0.0, 1.0)
		draw_line(Vector2(7, 37), Vector2(7 + (r.size.x - 14) * filled, 37), ink, 2.0 if warning else 1.4, true)

	func _draw_value(font: Font, label: String, center: Vector2, px: int, ink: Color) -> void:
		var start := center - Vector2(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, 0)
		draw_string(font, start, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
