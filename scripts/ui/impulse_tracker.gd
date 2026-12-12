extends Control
## Live battlefield-only counter. Draws once at rest; only this small overlay redraws on charge/release.

const INK := Color("#e9fbff")
const TEAL := Color("#8cf0f2")
const VIOLET := Color("#9ea9ff")
const STEEL := Color("#3b566b")
const ABYSS := Color("#091623")
const NIGHT := Color("#102637")
const GOLD := Color("#b3a486")
# Two soft crests, not the angular bolt used for activations.
const WAVE := [Vector2(-7, 2), Vector2(-5.5, 0), Vector2(-4, -2.5), Vector2(-2.8, -2.6),
	Vector2(-1.5, -0.8), Vector2(0, 1.6), Vector2(1.5, -0.8), Vector2(2.8, -2.6),
	Vector2(4, -2.5), Vector2(5.5, 0), Vector2(7, 2)]

var count := 0
var goal := 2
var compact := false
var _burst := false
var _motion := 0.0
var _tween: Tween
var _plate: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = StyleBoxFlat.new()
	_plate.bg_color = ABYSS
	_plate.border_color = STEEL
	_plate.set_border_width_all(1)
	_plate.set_corner_radius_all(8)
	_plate.corner_detail = 5

func place_on(card: Control, phone: bool) -> void:
	var face: Rect2 = card.get_transform() * Rect2(Vector2.ZERO, card.size)
	compact = face.size.x < 104.0 or phone
	size = Vector2(73.0 if compact else 81.0, 25.0 if compact else 28.0)
	var sideways := absf(sin(card.rotation)) > 0.5
	var center := face.position + face.size * (Vector2(0.62, 0.50) if sideways else Vector2(0.50, 0.49))
	rotation = -card.rotation
	scale = Vector2.ONE / card.scale
	position = card.get_transform().affine_inverse() * (center - size * 0.5).round()

func sync_count(value: int, limit: int) -> void:
	if count == value and goal == limit:
		return
	count = value
	goal = limit
	queue_redraw()

func animate_count(value: int, discharge: bool) -> void:
	count = value
	_burst = discharge
	if is_instance_valid(_tween):
		_tween.kill()
	_motion = 1.0
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_motion, 1.0, 0.0, 0.54 if discharge else 0.38)
	queue_redraw()

func _set_motion(value: float) -> void:
	_motion = value
	queue_redraw()

func _draw() -> void:
	var font: Font = UITheme.font("bold")
	var h := size.y
	var w := size.x
	var accent := VIOLET if _burst and _motion > 0.0 else TEAL
	var lit := count > 0
	var trim := STEEL.lerp(GOLD, 0.34).lerp(accent, 0.5 if lit else 0.0)
	_plate.border_color = trim.lerp(accent, _motion * 0.7)
	_plate.bg_color = ABYSS.lerp(NIGHT, 0.55 if lit else 0.0)
	var frame := Rect2(Vector2.ZERO, size)
	draw_style_box(_plate, frame)
	draw_line(Vector2(8, 2), Vector2(w - 8, 2), Color(accent, 0.23 + 0.52 * _motion), 1.0, true)
	var icon := Vector2(14, h * 0.5)
	draw_circle(icon, 9.0, Color("#1c344b"), true, -1.0, true)
	draw_arc(icon, 9.0, -PI * 0.72, PI * 0.72, 12, Color(accent, 0.40 + _motion * 0.42), 1.0, true)
	var wave := PackedVector2Array()
	for point: Vector2 in WAVE:
		wave.append(icon + point)
	draw_polyline(wave, accent.lerp(Color.WHITE, 0.5 * _motion), 2.0, true)
	var x := 29.0
	var font_size := 17 if compact else 19
	var label := "%d/%d" % [count, goal]
	var text_y := roundf(h * 0.50 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5) - 1.0
	draw_string(font, Vector2(x, text_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)
	var number_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pip_x := maxf(x + number_width + 5.0, w - 18.0)
	for index in mini(2, goal):
		var pip_y := h * 0.5 + (float(index) - 0.5) * 8.0
		var pip_center := Vector2(pip_x + 3.0, pip_y)
		var diamond := PackedVector2Array([pip_center + Vector2(0,-3), pip_center + Vector2(3,0), pip_center + Vector2(0,3), pip_center + Vector2(-3,0)])
		var charged := count > index
		draw_colored_polygon(diamond, accent if charged else Color("#243b50"))
		draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color(accent, 0.70 if charged else 0.34), 1.0, true)
	if _motion > 0.0:
		var reach := lerpf(9.0, 0.0, _motion)
		var wave_x := w * (1.0 - _motion)
		draw_line(Vector2(5, h+1), Vector2(w-5, h+1), Color(accent, _motion * 0.55), 1.0, true)
		draw_line(Vector2(maxf(5.0, wave_x-8.0), h - 3.0), Vector2(minf(w-5.0, wave_x+8.0), h - 3.0), Color(INK, _motion * 0.55), 1.0, true)
		if _burst:
			draw_arc(icon, 9.0 + reach, -2.6, 2.6, 16, Color(accent, _motion * 0.65), 1.1, true)
