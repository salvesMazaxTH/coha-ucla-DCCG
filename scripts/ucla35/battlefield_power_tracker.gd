extends Control
## Compact dual-color Power display for the top lip of a battlefield.
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const TEAM := [Color("#78caff"), Color("#ff858e")]
const GOLD := Color("#eaca86")
const PAPER := Color("#fff4df")
const DEFAULT_LABELS := ["J1", "J2"]
const CHECKPOINT_BEAT_SECONDS := 1.62
const HEADLESS_BEAT_SECONDS := 0.03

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
var _compare: Tween
var _compare_phase := -1.0
var _compare_scores: Array = []

## Sequential checkpoint replay can await the same short cue for either winner or a tie.
func play_checkpoint_compare(scores: Array = []) -> Tween:
	if is_instance_valid(_compare):
		_compare.kill()
	_compare_scores = scores.duplicate() if scores.size() == 2 else []
	_set_compare_phase(0.0)
	_compare = create_tween()
	var duration := (HEADLESS_BEAT_SECONDS if DisplayServer.get_name() == "headless" else CHECKPOINT_BEAT_SECONDS) - 0.007
	_compare.tween_method(_set_compare_phase,0.0,1.0,duration)
	_compare.tween_callback(func():
		_compare_scores.clear()
		_set_compare_phase(-1.0))
	return _compare

func finish_checkpoint_compare() -> void:
	if is_instance_valid(_compare):
		_compare.kill()
	_compare_scores.clear()
	_set_compare_phase(-1.0)

func _set_compare_phase(value: float) -> void:
	_compare_phase = value
	queue_redraw()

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
	var px := (34 if size.y >= 38.0 else 30) if content.length() <= 3 else 23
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
	var shown := _compare_scores if _compare_scores.size() == 2 else _scores
	var leader := -1 if int(shown[0]) == int(shown[1]) else (0 if int(shown[0]) > int(shown[1]) else 1)
	var active := _compare_phase >= 0.0
	var focus := smoothstep(0.0, 0.22, _compare_phase) * (1.0 - smoothstep(0.86, 1.0, _compare_phase)) if active else 0.0
	var verdict := _compare_phase >= 0.38
	var arrival := smoothstep(0.02, 0.27, _compare_phase) if active else 1.0
	var accent: Color = TEAM[leader] if verdict and leader >= 0 else GOLD
	if focus > 0.0:
		var rail := Rect2(1, 1, size.x - 2, size.y - 2)
		draw_rect(rail, Color(accent, focus * 0.33), false, 2.0, true)
		for side in [0, 1]:
			var x := 4.0 if side == 0 else size.x - 4.0
			var dir := 1.0 if side == 0 else -1.0
			for y in [3.0, size.y - 3.0]:
				draw_line(Vector2(x,y), Vector2(x + dir * 22.0 * focus,y), Color(accent,focus),2.0,true)
	for seat in 2:
		var tint: Color = TEAM[seat]
		var pulse: float = _pulses[seat]
		var leading := leader == seat
		var direction := -1.0 if seat == 0 else 1.0
		var inner := middle.x + direction * seam
		var outer := 7.0 if seat == 0 else size.x - 7.0
		var span := absf(outer - inner)
		var glass := Rect2(Vector2(minf(inner, outer), 3), Vector2(span, size.y - 6))
		var wash := Color(tint, 0.09 + (0.245 if leading else 0.0) + pulse * 0.12 + focus * (0.15 if leading else 0.03))
		var soft := Color(tint, 0.09 if leading else 0.02)
		_gradient(glass, soft if seat == 0 else wash, wash if seat == 0 else soft)

		var number_x := (inner + outer) * 0.5
		var boosted: bool = _multipliers[seat] > 1
		var ink := tint.lerp(PAPER, 0.57 if leading else (0.26 if boosted else 0.14))
		if leading:
			# Etched bracket and a small team-colored lozenge make the leader unmistakable without relying on hue.
			var edge_x := outer - direction * 5.0
			draw_line(Vector2(edge_x,6),Vector2(edge_x,size.y-6),Color(tint,0.35+focus*0.45),2,true)
			_diamond(Vector2(inner + direction * 12.0,middle.y),3.6 + focus,Color(tint,0.94))
		draw_set_transform(Vector2(number_x, middle.y - 1.8), 0.0, Vector2.ONE * lerpf(0.82, 1.0, arrival))
		_digits(int(shown[seat]), 0.0, 0.0, ink)
		draw_set_transform(Vector2.ZERO)
		if boosted and _compare_scores.is_empty():
			# The small number is the unmultiplied total. The large team-colored value still decides control.
			var inset := minf(span * 0.36, 58.0)
			_center_text(_digit_font, "(%d)" % _raw_scores[seat], number_x + direction * inset, middle.y - 0.5, 13, Color(tint, 0.78))

		draw_line(Vector2(outer, bar_y), Vector2(inner, bar_y), Color(tint, 0.22), 1.0, true)
		if leading:
			var indicator := inner + direction * minf(span, span * 0.78 + pulse * 18.0 + focus * 18.0)
			draw_line(Vector2(indicator, bar_y),Vector2(inner, bar_y),Color(tint,0.22),5.0,true)
			draw_line(Vector2(indicator, bar_y),Vector2(inner, bar_y),Color(tint,0.93),2.0,true)
	if focus > 0.0:
		if not verdict:
			var travel := smoothstep(0.02, 0.38, _compare_phase)
			for direction: float in [-1.0, 1.0]:
				var sweep_x := middle.x + direction * (middle.x - 8.0) * (1.0 - travel)
				draw_line(Vector2(sweep_x,5), Vector2(sweep_x,size.y-5), Color(PAPER, focus * (1.0 - travel) * 0.85), 2.0, true)

	# Keep the two color halves visually distinct without a text label or a cramped center badge.
	draw_line(middle + Vector2(0,-11), middle + Vector2(0,11), Color(GOLD,0.28), 1.0, true)
	var center_tint: Color = TEAM[leader] if leader >= 0 else GOLD
	_diamond(middle,5.4 + focus * 2.0,Color(center_tint,0.38 + focus * 0.23))
	_diamond(middle,3.0,center_tint)
	if verdict:
		# Give the decision a clear, readable hold rather than a single flash.
		var stamp := smoothstep(0.38, 0.49, _compare_phase)
		var flare := stamp * (1.0 - smoothstep(0.49, 0.68, _compare_phase))
		_diamond(middle, 7.0 + stamp * 5.0 + flare * 5.0, Color(accent, focus * 0.74))
		_diamond(middle, 7.0 + stamp * 3.0, Color("#141c2a"))
		if leader < 0:
			draw_line(middle + Vector2(-4,-2), middle + Vector2(4,-2), PAPER, 2.0, true)
			draw_line(middle + Vector2(-4,2), middle + Vector2(4,2), PAPER, 2.0, true)
		else:
			draw_line(middle + Vector2(-4,0), middle + Vector2(-1,3), PAPER, 2.0, true)
			draw_line(middle + Vector2(-1,3), middle + Vector2(5,-4), PAPER, 2.0, true)
