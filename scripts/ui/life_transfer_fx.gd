extends Control
## One canvas item for a transfer. The paths are reused across frames, with no screen
## sampling or particle nodes. All distances are in the table's logical pixels.

const LEADER_ARRIVAL := 0.58
const LEADER_TOTAL := 0.99
const LEADER_PALE := Color("#ffe6fa")
const LEADER_RIM := Color("#d67eff")
const LEADER_INK := Color("#522165")
const SHADOW_PALE := Color("#ddffe8")
const SHADOW_RIM := Color("#87d8b9")
const SHADOW_INK := Color("#322038")

var _source: Control
var _receiver: Control
var _origin := Vector2.ZERO
var _goal := Vector2.ZERO
var _source_size := Vector2.ZERO
var _receiver_size := Vector2.ZERO
var _time := 0.0
var _arrival := 0.0
var _total := 0.0
var _shadow := false
var _samples := 0
var _motes := 0
var _rim: Color
var _pale: Color
var _ink: Color
const LOW_SAMPLES := 14
const FULL_SAMPLES := 22
const CROWN_SEGMENTS := 36
static var _low_indices := _strip_indices(LOW_SAMPLES)
static var _full_indices := _strip_indices(FULL_SAMPLES)
static var _crown_unit := _unit_crown()

var _indices := PackedInt32Array()
var _tint := PackedColorArray([Color.WHITE])
var _crown := PackedVector2Array()
var _ribbon := PackedVector2Array()
var _spine := PackedVector2Array()
var _filament := PackedVector2Array()

static func _strip_indices(samples: int) -> PackedInt32Array:
	# Each pair across the ribbon forms a quad. Its connectivity never changes.
	var indices := PackedInt32Array()
	for i in samples - 1:
		var opposite := 2 * samples - 1 - i
		indices.append_array(PackedInt32Array([i, i + 1, opposite, i + 1, opposite - 1, opposite]))
	return indices


static func _unit_crown() -> PackedVector2Array:
	var arc := PackedVector2Array()
	for i in CROWN_SEGMENTS + 1:
		arc.append(Vector2.from_angle(-0.12 + TAU * float(i) / CROWN_SEGMENTS))
	return arc


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 23
	hide()


func play(source: Control, receiver: Control, delay: float, detail: float, shadow: bool, arrival: float, total: float) -> void:
	_source = source
	_receiver = receiver
	_shadow = shadow
	_arrival = arrival
	_total = total
	_rim = SHADOW_RIM if shadow else LEADER_RIM
	_pale = SHADOW_PALE if shadow else LEADER_PALE
	_ink = SHADOW_INK if shadow else LEADER_INK
	_samples = LOW_SAMPLES if detail < 0.7 else FULL_SAMPLES
	_motes = 4 if detail < 0.7 else 7
	var sequence := create_tween()
	if delay > 0.0:
		sequence.tween_interval(delay)
	sequence.tween_callback(_begin)
	sequence.tween_method(_advance, 0.0, total, total)
	sequence.tween_callback(queue_free)


func _begin() -> void:
	if not is_instance_valid(_source):
		queue_free()
		return
	# Delayed effects allocate geometry only when they are about to become visible.
	if is_instance_valid(_receiver):
		_indices = _low_indices if _samples == LOW_SAMPLES else _full_indices
		_ribbon.resize(2 * _samples)
		_spine.resize(_samples)
		_filament.resize(_samples)
		if not _shadow:
			_crown.resize(CROWN_SEGMENTS + 1)
	show()


func _advance(time: float) -> void:
	_time = time
	var to_local := get_global_transform_with_canvas().affine_inverse()
	# Retain the last pose if a lethal drain or buff removes its actor during the effect.
	if is_instance_valid(_source):
		var transform := to_local * _source.get_global_transform_with_canvas()
		_origin = transform * _focus(_source)
		_source_size = _art_extent(_source, transform)
	if not _indices.is_empty() and is_instance_valid(_receiver):
		var transform := to_local * _receiver.get_global_transform_with_canvas()
		_goal = transform * _focus(_receiver)
		_receiver_size = _art_extent(_receiver, transform)
	queue_redraw()


func _focus(actor: Control) -> Vector2:
	return LeaderView.PC if actor is LeaderView else actor.size * Vector2(0.5, 0.42)


func _art_extent(actor: Control, transform: Transform2D) -> Vector2:
	var extent := Vector2(56, 34) if actor is LeaderView else actor.size * Vector2(0.43, 0.28)
	return extent * Vector2(transform.x.length(), transform.y.length())


func _draw() -> void:
	var span := _goal - _origin
	var linked := _receiver_size.x > 0.0 and span.length_squared() > 36.0
	var heading := span.normalized() if linked else Vector2.UP
	_draw_extraction(heading)
	if linked:
		_draw_flow(heading, span.length())
		_draw_absorption(heading)


func _draw_extraction(heading: Vector2) -> void:
	var release := 0.39 if _shadow else 0.33
	if _time >= release:
		return
	var progress := _time / release
	var alpha := smoothstep(0.0, 0.18, progress) * (1.0 - smoothstep(0.58, 1.0, progress))
	# Local shading over the portrait lets the bright edges show the life being stripped.
	draw_set_transform(_origin, 0.0, _source_size / maxf(1.0, _source_size.x))
	draw_circle(Vector2.ZERO, _source_size.x * lerpf(1.0, 0.44, progress), Color(0.078, 0.028, 0.105, alpha * 0.58), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		var angle := heading.angle() + TAU * i / 3.0 + progress * (1.1 if _shadow else 0.47)
		var direction := Vector2.from_angle(angle)
		var tangent := direction.orthogonal()
		var outer := _origin + direction * _source_size * lerpf(1.11, 0.55, progress)
		var inner := _origin + direction * _source_size * lerpf(0.67, 0.06, progress)
		var elbow := outer.lerp(inner, 0.48) + tangent * (9.0 if _shadow else 5.0)
		draw_line(outer, elbow, Color(_rim, alpha * 0.76), 3.0, true)
		draw_line(elbow, inner, Color(_pale, alpha * 0.90), 3.2, true)


func _draw_flow(heading: Vector2, distance: float) -> void:
	var lift := 0.18 if _shadow else 0.11
	var head := smoothstep(lift, _arrival, _time)
	var tail := smoothstep(lift + 0.17, _arrival + 0.18, _time)
	var strength := smoothstep(lift, lift + 0.11, _time) * (1.0 - smoothstep(_arrival + 0.02, _arrival + 0.18, _time))
	if head - tail < 0.012 or strength < 0.015:
		return
	var normal := heading.orthogonal()
	# Keep the Leader ribbon on the same side of the table in either direction.
	var bend := minf(distance * 0.19, 59.0 if _shadow else 74.0)
	if not _shadow and normal.x < 0.0:
		bend = -bend
	var spread := minf(1.0, distance / 145.0)
	for i in _samples:
		var fraction := float(i) / float(_samples - 1)
		var u := lerpf(tail, head, fraction)
		var point := _flow_point(u, normal, bend)
		var taper := pow(maxf(0.0, sin(PI * fraction)), 0.72) * (0.54 + fraction * 0.46)
		var waist := taper * spread * (13.0 if _shadow else 16.0)
		_spine[i] = point
		_ribbon[i] = point + normal * (waist + 0.6)
		_ribbon[_samples * 2 - 1 - i] = point - normal * (waist + 0.6)
		var curl := sin(u * TAU * (2.3 if _shadow else 1.08) - _time * 8.0)
		_filament[i] = point + normal * (curl * taper * (20.0 if _shadow else 24.0) * spread)
	_tint[0] = Color(_ink, strength * (0.83 if _shadow else 0.69))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _ribbon, _tint)
	draw_polyline(_filament, Color(_rim, strength * 0.88), 3.0, true)
	draw_polyline(_spine, Color(_rim, strength * 0.60), 8.0 if _shadow else 11.0, true)
	draw_polyline(_spine, Color(_pale, strength * (0.70 if _shadow else 0.88)), 3.0 if _shadow else 4.0, true)
	for i in _motes:
		var u := (_time - lift - 0.028 * i) / (_arrival - lift)
		if u <= tail or u >= head:
			continue
		var offset := sin(i * 2.4 + u * TAU) * sin(PI * u) * 23.0 * spread
		var point := _flow_point(u, normal, bend) + normal * offset
		var behind := _flow_point(maxf(0.0, u - 0.035), normal, bend) + normal * offset
		draw_line(behind, point, Color(_pale if i % 3 == 0 else _rim, strength * sin(PI * u)), 3.1, true)


func _flow_point(u: float, normal: Vector2, bend: float) -> Vector2:
	return _origin.lerp(_goal, u) + normal * sin(PI * u) * bend


func _draw_absorption(heading: Vector2) -> void:
	if _time < _arrival - 0.04:
		return
	var progress := clampf(inverse_lerp(_arrival - 0.04, _total, _time), 0.0, 1.0)
	var alpha := smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.44, 1.0, progress))
	var bloom := smoothstep(0.0, 0.57, progress)
	if _shadow:
		# Three hooked shapes close into the portrait after the shadow swells.
		var reach := lerpf(0.36, 1.11, bloom) * lerpf(1.0, 0.52, smoothstep(0.58, 1.0, progress))
		var radius := _receiver_size * reach
		for i in 3:
			var angle := heading.angle() + TAU * i / 3.0 + progress * 0.72
			var root := _goal + Vector2.from_angle(angle) * radius * 0.35
			var edge := _goal + Vector2.from_angle(angle + 0.68) * radius
			var tip := _goal + Vector2.from_angle(angle + 1.33) * radius * 0.65
			draw_line(root, edge, Color(_ink, alpha * 0.86), 13.0, true)
			draw_line(edge, tip, Color(_ink, alpha * 0.86), 9.0, true)
			draw_line(root, edge, Color(_rim, alpha), 4.0, true)
			draw_line(edge, tip, Color(_pale, alpha * 0.8), 2.6, true)
	else:
		# A broad oval crowns the leader's art window and evaporates at its frame.
		var radius := _receiver_size.x * lerpf(0.21, 1.18, bloom)
		draw_set_transform(_goal, 0.0, Vector2(1.0, _receiver_size.y / maxf(_receiver_size.x, 1.0)))
		for i in _crown.size():
			_crown[i] = _crown_unit[i] * radius
		draw_polyline(_crown, Color(_rim, alpha * 0.48), 12.0, true)
		draw_polyline(_crown, Color(_pale, alpha), 4.0, true)
		draw_set_transform(Vector2.ZERO)
	draw_circle(_goal, lerpf(9.0, 22.0, bloom), Color(_rim, alpha * 0.22), true, -1.0, true)
	draw_circle(_goal, lerpf(7.0, 2.0, bloom), Color(_pale, alpha * 0.92), true, -1.0, true)
