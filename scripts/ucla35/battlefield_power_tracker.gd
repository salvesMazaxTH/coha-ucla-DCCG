extends Control
## Compact dual-color Power display for the top lip of a battlefield.
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const TEAM := [Color("#78caff"), Color("#ff858e")]
const GOLD := Color("#eaca86")
const PAPER := Color("#fff4df")
const DEFAULT_LABELS := ["J1", "J2"]

var _scores := [0, 0]
var _raw_scores := [0, 0]
var _multipliers := [1, 1]
var _labels := DEFAULT_LABELS.duplicate()
var _lead := -1
var _initialized := false
var _scored := false
var _pulses := [0.0, 0.0]
var _tweens: Array[Tween] = [null, null]
var _shell: StyleBoxFlat
var _digit_font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(300, 32)
	_shell = UI.box(Color("#111320"), 9, Color("#827455"), 1, 3)
	_digit_font = UI.font("heavy")
	resized.connect(queue_redraw)
	queue_redraw()

func set_scorepoints(scores: Array, labels: Array, scored: bool = false, raw: Array = [], multipliers: Array = []) -> void:
	var next := [0, 0]
	for seat in 2:
		if seat < scores.size():
			next[seat] = maxi(0, int(scores[seat]))
		_labels[seat] = String(labels[seat]).to_upper() if seat < labels.size() else DEFAULT_LABELS[seat]
		_raw_scores[seat] = maxi(0, int(raw[seat])) if seat < raw.size() else next[seat]
		_multipliers[seat] = int(multipliers[seat]) if seat < multipliers.size() else 1
	_lead = -1
	if next[0] != next[1]:
		_lead = 0 if next[0] > next[1] else 1
	for seat in 2:
		var changed: bool = next[seat] != _scores[seat]
		if _initialized and (changed or (scored and not _scored and _lead == seat)) and is_inside_tree():
			_pulse(seat, 1.0 if scored and _lead == seat else 0.7)
	_scores = next
	_scored = scored
	_initialized = true
	queue_redraw()

func _pulse(seat: int, intensity: float) -> void:
	if is_instance_valid(_tweens[seat]):
		_tweens[seat].kill()
	_pulses[seat] = intensity
	var tween := create_tween()
	_tweens[seat] = tween
	tween.tween_method(_set_pulse.bind(seat), intensity, 0.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_pulse(value: float, seat: int) -> void:
	_pulses[seat] = value
	queue_redraw()

func _gradient(rect: Rect2, a: Color, b: Color) -> void:
	var corners := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	draw_polygon(corners, PackedColorArray([a, b, b, a]))

func _diamond(point: Vector2, radius: float, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([point + Vector2(0, -radius), point + Vector2(radius, 0), point + Vector2(0, radius), point + Vector2(-radius, 0)]), tint)

func _center_text(font: Font, content: String, x: float, y: float, font_size: int, tint: Color) -> void:
	var measured := font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(x - 0.5 * measured, baseline), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _digits(score: int, x: float, y: float, tint: Color) -> void:
	var content := str(score)
	var px := 30 if content.length() <= 3 else 22
	var advance := float(px) * 0.5
	for i in content.length():
		var offset := (float(i) - float(content.length() - 1) * 0.5) * advance
		_center_text(_digit_font, content[i], x + offset + 1, y + 1, px, Color("#080910"))
		_center_text(_digit_font, content[i], x + offset, y, px, tint)

func _draw() -> void:
	if _shell == null or size.x < 175 or size.y < 28:
		return
	draw_style_box(_shell, Rect2(Vector2.ZERO, size))
	var middle := size * 0.5
	var seam := 9.0
	var bar_y := size.y - 4.0
	for seat in 2:
		var tint: Color = TEAM[seat]
		var pulse: float = _pulses[seat]
		var leading := _lead == seat
		var direction := -1.0 if seat == 0 else 1.0
		var inner := middle.x + direction * seam
		var outer := 7.0 if seat == 0 else size.x - 7.0
		var span := absf(outer - inner)
		var glass := Rect2(Vector2(minf(inner, outer), 3), Vector2(span, size.y - 6))
		var wash := Color(tint, 0.15 + (0.065 if leading else 0.0) + pulse * 0.12)
		var soft := Color(tint, 0.035)
		_gradient(glass, soft if seat == 0 else wash, wash if seat == 0 else soft)

		var number_x := (inner + outer) * 0.5
		var boosted: bool = _multipliers[seat] > 1
		var ink := tint.lerp(PAPER, 0.28 if leading or boosted else 0.10)
		_digits(_scores[seat], number_x, middle.y - 1.8, ink)
		if boosted:
			# The small number is the unmultiplied total. The large team-colored value still decides control.
			var inset := minf(span * 0.36, 58.0)
			_center_text(_digit_font, "(%d)" % _raw_scores[seat], number_x + direction * inset, middle.y - 0.5, 13, Color(tint, 0.78))

		draw_line(Vector2(outer, bar_y), Vector2(inner, bar_y), Color(tint, 0.22), 1.0, true)
		if leading:
			var indicator := inner + direction * minf(span, 31.0 + pulse * 42.0)
			draw_line(Vector2(indicator, bar_y), Vector2(inner, bar_y), Color(tint, 0.84), 2.0, true)

	# Keep the two color halves visually distinct without a text label or a cramped center badge.
	draw_line(middle + Vector2(0,-11), middle + Vector2(0,11), Color(GOLD,0.28), 1.0, true)
	_diamond(middle, 5.4, Color(GOLD,0.38))
	_diamond(middle, 3.0, GOLD)
