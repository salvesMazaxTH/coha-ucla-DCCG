extends Control
## Star shape, scale, palette and award timing adapted from coha-card-rpg.
const BLUE := Color("#76b9ff")
const RED := Color("#ff9d8e")
const GOLD := Color("#ffd342")
var _stars := [0, 0]
var _goal := 3
var _scored := -1
var _at_stake := -1
var _stake_count := 0
var _award_count := 0
var _pulse_tween: Tween
var _pulse := 0.0:
	set(value):
		_pulse = value
		queue_redraw()
var _gain: Tween
var _progress := 1.0:
	set(value):
		_progress = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(430, 56)
	resized.connect(queue_redraw)

func set_goal(value: int) -> void:
	_goal = maxi(1, value)
	queue_redraw()

func set_stars(values: Array, scored: int = -1, award_count := 1) -> void:
	for seat in 2:
		_stars[seat] = clampi(int(values[seat]), 0, _goal) if seat < values.size() else 0
	if scored in [0, 1] and _stars[scored] > 0 and is_inside_tree():
		if is_instance_valid(_gain):
			_gain.kill()
		_scored = scored
		_award_count = clampi(award_count, 1, int(_stars[scored]))
		_progress = 0.0
		_gain = create_tween()
		_gain.tween_property(self, "_progress", 1.0, 0.9)
	elif _scored in [0, 1] and _stars[_scored] == 0:
		_scored = -1
	queue_redraw()

func set_at_stake(seat: int, count := 1) -> void:
	var next_count := count if seat >= 0 else 0
	if seat == _at_stake and next_count == _stake_count:
		return
	_at_stake = seat
	_stake_count = next_count
	if is_instance_valid(_pulse_tween):
		_pulse_tween.kill()
	_pulse = 0.0
	if seat >= 0 and is_inside_tree() and DisplayServer.get_name() != "headless":
		_pulse_tween = create_tween().set_loops()
		_pulse_tween.tween_property(self, "_pulse", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse_tween.tween_property(self, "_pulse", 0.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _star(center: Vector2, radius: float, angle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + angle + PI * i / 5.0
		var r := radius if i % 2 == 0 else radius * 0.44
		points.append(center + Vector2(cos(a), sin(a)) * r)
	return points

func _draw() -> void:
	var middle := size * 0.5
	var shell := StyleBoxFlat.new()
	shell.bg_color = Color("#141623eb")
	shell.border_color = Color("#898378")
	shell.set_border_width_all(1)
	shell.set_corner_radius_all(12)
	draw_style_box(shell, Rect2(Vector2.ZERO, size))
	draw_line(middle - Vector2(0, 14), middle + Vector2(0, 14), Color("#6c6765"), 1.0, true)
	for seat: int in [0, 1]:
		var accent := BLUE if seat == 0 else RED
		var team_x := size.x * (0.25 if seat == 0 else 0.75)
		var lane := Rect2(Vector2(team_x - 91, middle.y - 22), Vector2(182, 44))
		draw_rect(lane, Color(accent, 0.065))
		draw_line(lane.end - Vector2(165, 1), lane.end - Vector2(17, 1), Color(accent, 0.65), 2.0, true)
		var pitch := 34.0 if _goal > 3 else 44.0
		var pip_scale := 0.80 if _goal > 3 else 1.0
		for pip in _goal:
			var center := Vector2(team_x + (pip - (_goal - 1) * 0.5) * pitch, middle.y)
			var filled: bool = pip < _stars[seat]
			var stake: bool = seat == _at_stake and pip >= _stars[seat] and pip < _stars[seat] + _stake_count
			var factor := 1.0
			var rotation := 0.0
			if seat == _scored and filled and pip >= _stars[seat] - _award_count:
				if _progress < 0.6:
					factor = lerpf(0.2, 1.5, _progress / 0.6)
					rotation = lerpf(-PI / 2.0, 0.17, _progress / 0.6)
				else:
					factor = lerpf(1.5, 1.0, (_progress - 0.6) / 0.4)
					rotation = lerpf(0.17, 0.0, (_progress - 0.6) / 0.4)
			factor *= pip_scale
			if filled:
				draw_colored_polygon(_star(center, 20.0 * factor, rotation), Color(GOLD, 0.22))
			if stake:
				draw_colored_polygon(_star(center, 20.0, 0.0), Color("#8c8058", 0.12 + 0.15 * _pulse))
			var points := _star(center, 15.5 * factor, rotation)
			draw_colored_polygon(points, GOLD if filled else (Color("#8c8058", lerpf(0.5, 0.85, _pulse)) if stake else Color("#5b6072")))
			var outline := points.duplicate()
			outline.append(points[0])
			draw_polyline(outline, Color("#fff2bb") if filled else (Color(0.75, 0.78, 0.85, 0.55) if stake else Color(accent, 0.58)), 1.1, true)
			if filled:
				draw_colored_polygon(_star(center + Vector2(0, -2.0 * factor), 8.0 * factor, rotation), Color(1.0, 0.94, 0.68, 0.18))
