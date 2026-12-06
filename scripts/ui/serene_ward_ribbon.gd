extends Node2D
## A compact two-strand ribbon in pooled table FX space. Exists only for the rescue beat.
var _start := Vector2.ZERO
var _bend := Vector2.ZERO
var _finish := Vector2.ZERO
var _progress := 0.0

func play(a: Vector2, b: Vector2, delay: float) -> void:
	_start = a
	_finish = b
	var delta := b - a
	_bend = a.lerp(b, 0.52) + delta.normalized().orthogonal() * clampf(delta.length() * 0.19, 18.0, 58.0)
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_method(_render_phase, 0.0, 1.0, 0.35)
	tw.tween_callback(queue_free)

func _render_phase(progress: float) -> void:
	_progress = progress
	queue_redraw()

func _draw() -> void:
	if _progress <= 0.0:
		return
	var head := smoothstep(0.0, 0.63, _progress)
	var tail := smoothstep(0.18, 1.0, _progress)
	var alpha := 1.0 - smoothstep(0.68, 1.0, _progress)
	var points := PackedVector2Array()
	for i in 13:
		var t := lerpf(tail, head, float(i) / 12.0)
		points.append(_start.lerp(_bend, t).lerp(_bend.lerp(_finish, t), t))
	draw_polyline(points, Color(0.91, 0.61, 0.29, 0.19 * alpha), 7.0, true)
	draw_polyline(points, Color(1.0, 0.85, 0.62, 0.82 * alpha), 1.8, true)
	draw_circle(points[12], 2.6, Color(1.0, 0.95, 0.81, 0.92 * alpha), true, -1.0, true)
