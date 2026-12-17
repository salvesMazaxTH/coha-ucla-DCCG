extends Control
## Leader-free adaptation of UCLA Card 2's oval player avatar and Life shield.

signal data_dropped(payload: Dictionary, player_index: int)

const UI := preload("res://scripts/ucla35/visual/theme.gd")

const AVATAR_COLORS := [Color("#3b6fb6"), Color("#b6473b")]
const ART_SCALE := 0.85
const AVATAR_CENTER := Vector2(64, 48)
const AVATAR_RADIUS := Vector2(58, 50) * ART_SCALE
const LIFE_CENTER := AVATAR_CENTER + Vector2(0, 54 * ART_SCALE)

var seat := 0
var life := 20:
	set(value):
		if life != value:
			life = value
			queue_redraw()
var accent := AVATAR_COLORS[0]
var accepts_spell_drop := false


func setup(player_seat: int, current_life: int) -> Control:
	seat = player_seat
	life = current_life
	accent = AVATAR_COLORS[seat % AVATAR_COLORS.size()]
	custom_minimum_size = Vector2(128, 122)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()
	return self

func configure_drop(enabled: bool) -> void:
	accepts_spell_drop = enabled

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return accepts_spell_drop and typeof(data) == TYPE_DICTIONARY and String(data.get("source", "")) == "hand_card" and bool(data.get("can_target_player", false)) and (seat == 1 or bool(data.get("can_target_any", false))) and String(data.get("card_type", "")) == "spell" and int(data.get("cost", 0)) <= int(data.get("available_mana", 0))

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if _can_drop_data(Vector2.ZERO, data):
		data_dropped.emit(data.duplicate(true), seat)


func _draw() -> void:
	var center := AVATAR_CENTER
	var radius := AVATAR_RADIUS
	var rim_radius := radius + Vector2(6, 6) * ART_SCALE
	for layer in 5:
		_draw_ellipse(center + Vector2(0, 3), rim_radius + Vector2.ONE * (layer * 2.2 + 1), Color(0, 0, 0, 0.11))
	_draw_ellipse(center, rim_radius, accent.darkened(0.4))
	_draw_ellipse_outline(center, rim_radius, Color("#07060a"), 1.6 * ART_SCALE)
	_draw_ellipse_outline(center, radius + Vector2(3.5, 3.5) * ART_SCALE, Color(UI.GOLD, 0.9), 1.6 * ART_SCALE)
	_draw_ellipse(center, radius, accent.darkened(0.55))
	_draw_ellipse(center + Vector2(0, -radius.y * 0.25), radius * Vector2(0.8, 0.62), Color(1, 1, 1, 0.07))

	# UCLA Card 2's generic head-and-shoulders avatar; no card portrait or leader art.
	var avatar_ink := accent.lightened(0.25)
	draw_circle(center + Vector2(0, -radius.y * 0.22), radius.y * 0.30, avatar_ink)
	var shoulders := PackedVector2Array()
	var base := center + Vector2(0, radius.y * 0.62)
	for step in 17:
		var angle := PI + PI * step / 16.0
		shoulders.append(base + Vector2(cos(angle) * radius.x * 0.62, sin(angle) * radius.y * 0.62))
	draw_colored_polygon(shoulders, avatar_ink)
	_draw_ellipse_outline(center, radius, Color(UI.GOLD, 0.9), 1.4 * ART_SCALE)

	_draw_life_shield()


func _draw_life_shield() -> void:
	var c := LIFE_CENTER
	var shield := PackedVector2Array([
		c + Vector2(-20, -20) * ART_SCALE,
		c + Vector2(20, -20) * ART_SCALE,
		c + Vector2(20, 2) * ART_SCALE,
		c + Vector2(0, 24) * ART_SCALE,
		c + Vector2(-20, 2) * ART_SCALE,
	])
	draw_colored_polygon(_scale_polygon(shield, c, 1.18), Color(0, 0, 0, 0.6))
	draw_colored_polygon(shield, accent.darkened(0.20))
	draw_colored_polygon(PackedVector2Array([
		shield[0], shield[1],
		c + Vector2(16, -6) * ART_SCALE,
		c + Vector2(-16, -6) * ART_SCALE,
	]), Color(1, 1, 1, 0.12))
	var outline := shield.duplicate()
	outline.append(outline[0])
	draw_polyline(outline, UI.GOLD, 2.0 * ART_SCALE, true)
	var font := UI.font("heavy")
	var text := str(life)
	var font_size := 22 if absi(life) < 100 else 16
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while font_size > 9 and text_width > 30.0:
		font_size -= 1
		text_width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, Vector2(c.x - text_width / 2.0, c.y + 7 * ART_SCALE), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0, 0, 0, 0.8))
	var life_color := Color("#ffaaa1") if life < 0 else Color.WHITE
	draw_string(font, Vector2(c.x - text_width / 2.0, c.y + 7 * ART_SCALE), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, life_color)


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	draw_colored_polygon(_ellipse_points(center, radius), color)


func _draw_ellipse_outline(center: Vector2, radius: Vector2, color: Color, width: float) -> void:
	var points := _ellipse_points(center, radius)
	points.append(points[0])
	draw_polyline(points, color, width, true)


func _ellipse_points(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step in 48:
		var angle := TAU * step / 48.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return points


func _scale_polygon(points: PackedVector2Array, center: Vector2, factor: float) -> PackedVector2Array:
	var scaled := PackedVector2Array()
	for point in points:
		scaled.append(center + (point - center) * factor)
	return scaled
