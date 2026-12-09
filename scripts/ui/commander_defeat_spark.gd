extends Node2D
## The fatal Commander mark releases a warm, fractured filament into the portrait.
## Coordinates are in the table FX layer; the portrait burst begins at the returned impact time.

const RELEASE := 0.84
const IMPACT := 1.46
const DURATION := 1.78
const PULSE_CENTERS := [0.12, 0.36, 0.60]
static var _halo_mesh: ArrayMesh
var origin := Vector2.ZERO
var destination := Vector2.ZERO
var control := Vector2.ZERO
var elapsed := -1.0


func play(from: Vector2, to: Vector2, delay: float) -> float:
	_ensure_halo_mesh()
	origin = from
	destination = to
	var delta := to - from
	control = from.lerp(to, 0.48) + delta.orthogonal().normalized() * 24.0
	z_index = 58
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_method(_advance, 0.0, DURATION, DURATION)
	tw.tween_callback(queue_free)
	return IMPACT


func _advance(t: float) -> void:
	elapsed = t
	queue_redraw()


func _point(t: float) -> Vector2:
	return origin.lerp(control, t).lerp(control.lerp(destination, t), t)


func _draw() -> void:
	if elapsed < 0.0:
		return
	# Three separate flashes frame the counter while leaving its numbers legible.
	var pulse := counter_pulse(elapsed)
	if pulse > 0.0:
		var frame := Rect2(origin - Vector2(29, 25), Vector2(58, 50))
		draw_rect(frame.grow(4.0), Color(1.0, 0.31, 0.18, 0.15 * pulse), false, 5.0, true)
		draw_rect(frame, Color(1.0, 0.78, 0.52, 0.95 * pulse), false, 2.2, true)
		_draw_flare(origin + Vector2(25, -21), 8.0 + 3.0 * pulse, pulse)
		_draw_flare(origin + Vector2(-25, 21), 5.0 + 2.0 * pulse, pulse * 0.8)
	var travel := clampf((elapsed - RELEASE) / (IMPACT - RELEASE), 0.0, 1.0)
	var head := 1.0 - pow(1.0 - travel, 2.1)
	var fade := 1.0 - smoothstep(IMPACT - 0.03, IMPACT + 0.19, elapsed)
	if travel > 0.0 and fade > 0.0:
		var tail := maxf(0.0, head - 0.43)
		# Layered tapered ribbons: irregular silhouettes and a hot, narrow core.
		_draw_ribbon(tail, head, 13.5, Color(0.72, 0.08, 0.08, 0.26 * fade), 1.5)
		_draw_ribbon(tail, head, 5.8, Color(1.0, 0.32, 0.16, 0.72 * fade), 0.7)
		_draw_ribbon(tail, head, 2.0, Color(1.0, 0.88, 0.68, 0.98 * fade), 0.18)
		_draw_flare(_point(head), 10.5, fade)
		# Small asymmetric slivers peel off the moving filament.
		for i in 7:
			var age := travel * 1.6 - float(i) * 0.16
			if age <= 0.0 or age >= 0.7:
				continue
			var u := clampf(head - age * 0.35, 0.0, 1.0)
			var side := -1.0 if i % 2 == 0 else 1.0
			var dir := (destination - origin).normalized()
			var pos := _point(u) + dir.orthogonal() * side * age * (12.0 + float(i % 3) * 4.0)
			var a := (1.0 - age / 0.7) * fade
			var shard := PackedVector2Array([pos - dir * 5.0, pos + dir.orthogonal() * 1.3, pos + dir * 3.5, pos - dir.orthogonal() * 0.8])
			draw_colored_polygon(shard, Color(1.0, 0.53, 0.30, a))
	# A brief, asymmetric glint at the portrait just before the actual fracture.
	var impact := smoothstep(IMPACT - 0.08, IMPACT, elapsed) * (1.0 - smoothstep(IMPACT, IMPACT + 0.18, elapsed))
	if impact > 0.0:
		_draw_flare(destination, 19.0, impact)


static func counter_pulse(t: float) -> float:
	var strength := 0.0
	for center: float in PULSE_CENTERS:
		var distance := absf(t - center)
		strength = maxf(strength, 1.0 - smoothstep(0.025, 0.105, distance))
	return strength


func _draw_ribbon(tail: float, head: float, width: float, color: Color, ripple: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var normal := (destination - origin).normalized().orthogonal()
	for i in 17:
		var u := float(i) / 16.0
		var t := lerpf(tail, head, u)
		var taper := sin(PI * u) * (0.55 + 0.45 * u)
		var jitter := sin(t * 29.0 + elapsed * 19.0) * ripple * taper
		var p := _point(t) + normal * jitter
		left.append(p + normal * width * taper)
		right.append(p - normal * width * taper)
	for i in range(right.size() - 1, -1, -1):
		left.append(right[i])
	draw_colored_polygon(left, color)


func _draw_flare(center: Vector2, radius: float, alpha: float) -> void:
	# A shared indexed fan produces the same interpolated halo in one canvas command.
	var transform := Transform2D(0.0, Vector2.ONE * radius * 1.8, 0.0, center)
	draw_mesh(_halo_mesh, null, transform, Color(1.0, 1.0, 1.0, alpha))
	var star := PackedVector2Array([center + Vector2(-radius * 1.6, 0), center + Vector2(-1.5, -1.3), center + Vector2(0, -radius), center + Vector2(1.5, -1.2), center + Vector2(radius * 1.3, 0), center + Vector2(1.5, 1.2), center + Vector2(0, radius * 0.8), center + Vector2(-1.5, 1.3)])
	draw_colored_polygon(star, Color(1.0, 0.89, 0.7, alpha))


static func _ensure_halo_mesh() -> void:
	if _halo_mesh != null:
		return
	var vertices := PackedVector3Array([Vector3.ZERO])
	var colors := PackedColorArray([Color(1.0, 0.50, 0.28, 0.35)])
	var indices := PackedInt32Array()
	for i in 16:
		var angle := TAU * float(i) / 16.0
		vertices.append(Vector3(cos(angle), sin(angle), 0.0))
		colors.append(Color(0.95, 0.22, 0.14, 0.0))
		indices.append_array(PackedInt32Array([0, i + 1, (i + 1) % 16 + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	_halo_mesh = ArrayMesh.new()
	_halo_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
