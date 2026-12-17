extends Control
## Compact dual-color Power display for the top lip of a battlefield.
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const TEAM := [Color("#87ccff"), Color("#ff9b88")]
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
var _seal: StyleBoxFlat
var _name_font: Font
var _digit_font: Font
var _seal_font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(300, 32)
	_shell = UI.box(Color("#111320"), 9, Color("#827455"), 1, 3)
	_seal = UI.box(Color("#201d25"), 5, Color("#85734d"), 1)
	_name_font = UI.font("heavy")
	_digit_font = UI.font("heavy")
	_seal_font = UI.font("title_bold")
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
	var px := 25 if content.length() <= 3 else 20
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
	var seal_half := 44.0
	var wing := middle.x - seal_half - 9
	for seat in 2:
		var tint: Color = TEAM[seat]
		var pulse: float = _pulses[seat]
		var leading := _lead == seat
		var inner := middle.x + (-seal_half if seat == 0 else seal_half)
		var outer := 8.0 if seat == 0 else size.x - 8.0
		var left := minf(inner, outer)
		var glass := Rect2(Vector2(left, 3), Vector2(absf(outer - inner), size.y - 6))
		var wash := Color(tint, 0.11 + (0.045 if leading else 0.0) + pulse * 0.11)
		var soft := Color(tint, 0.02)
		_gradient(glass, soft if seat == 0 else wash, wash if seat == 0 else soft)
		var number_x := inner + (-38.0 if seat == 0 else 38.0)
		var text_x := (number_x + outer) * 0.5
		var boosted: bool = _multipliers[seat] > 1
		if boosted:
			_center_text(_name_font, _labels[seat], text_x, middle.y - 7, 11, tint.lerp(PAPER, 0.22))
			_center_text(_name_font, "BASE %d" % _raw_scores[seat], text_x, middle.y + 7, 11, tint.lerp(PAPER, 0.5))
		else:
			_center_text(_name_font, _labels[seat], text_x, middle.y, 13, tint.lerp(PAPER, 0.22))
		_digits(_scores[seat], number_x, middle.y - 1, GOLD.lightened(0.20) if boosted else tint.lerp(PAPER, 0.64 if leading else 0.34))
		var bar_y := size.y - 5.0
		draw_line(Vector2(outer, bar_y), Vector2(inner, bar_y), Color(tint, 0.24), 1.0, true)
		# A short inner segment gives a shape cue for the leader without relying on color.
		if leading:
			var indicator := inner + (-1.0 if seat == 0 else 1.0) * minf(wing, 42.0 + pulse * 56.0)
			draw_line(Vector2(indicator, bar_y), Vector2(inner, bar_y), Color(tint, 0.82), 2.0, true)
			_diamond(Vector2(number_x + (-30.0 if seat == 0 else 30.0), middle.y), 3.2, Color(tint, 0.95))
	draw_style_box(_seal, Rect2(Vector2(middle.x - seal_half, 4), Vector2(seal_half * 2.0, size.y - 8)))
	_center_text(_seal_font, "PODER", middle.x, middle.y, 12, GOLD)
