extends Node2D
## One lightweight canvas for the Cheia's final crossing: eight droplets and a still pool.
const ARRIVAL := 1.04
const SINK := 1.29
const GONE := 1.84
const DURATION := 2.10
const DROPS := 8
const WATER := Color("#61bab4")
const PEARL := Color("#def7e5")

var source := Vector2.ZERO
var destination := Vector2.ZERO
var radius := 74.0
var age := -1.0


func seek(time: float) -> void:
	age = time
	queue_redraw()


func _draw() -> void:
	if age < 0.0:
		return
	var flight := destination - source
	var normal := flight.normalized().orthogonal()
	if normal == Vector2.ZERO:
		normal = Vector2.UP
	for i in DROPS:
		var start := 0.048 * i
		var u := (age - start) / (ARRIVAL - start)
		if u <= 0.0 or u >= 1.0:
			continue
		var side := (float(i) / float(DROPS - 1) - 0.5) * 2.0
		var bend := 12.0 + side * minf(85.0, 0.23 * flight.length())
		var body := (3.2 + 0.60 * float(i % 4))
		var pos := _drop_pos(u, normal, bend)
		var fade := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.89, 1.0, u))
		for j in range(1, 5):
			var tail := _drop_pos(maxf(0.0, u - j * 0.026), normal, bend)
			draw_circle(tail, body * (1.0 - j * 0.13), Color(WATER, fade * (0.28 - j * 0.045)), true, -1.0, true)
		draw_circle(pos, body + 3.0, Color(WATER, fade * 0.19), true, -1.0, true)
		draw_circle(pos, body, Color("#489e9b", fade * 0.92), true, -1.0, true)
		draw_arc(pos, body * 0.8, -2.82, -0.94, 14, Color(PEARL, fade * 0.88), 1.2, true)
		draw_circle(pos + Vector2(-0.25, -0.32) * body, body * 0.25, Color(PEARL, fade), true, -1.0, true)
	_draw_pool()


func _drop_pos(u: float, normal: Vector2, bend: float) -> Vector2:
	var path := smoothstep(0.0, 1.0, u)
	return source.lerp(destination, path) + normal * (bend * sin(PI * path))


func _draw_pool() -> void:
	var fade := smoothstep(ARRIVAL - 0.09, SINK, age) * (1.0 - smoothstep(1.73, DURATION, age))
	if fade <= 0.0:
		return
	var settle := smoothstep(ARRIVAL - 0.09, SINK + 0.09, age)
	var r := radius * lerpf(0.12, 1.0, settle)
	draw_set_transform(destination, 0.0, Vector2(1.0, lerpf(0.88, 0.48, smoothstep(SINK, GONE, age))))
	draw_circle(Vector2.ZERO, r, Color("#16434b", fade * 0.82), true, -1.0, true)
	draw_circle(Vector2(0.0, r * 0.05), r * 0.88, Color("#306766", fade * 0.48), true, -1.0, true)
	draw_arc(Vector2.ZERO, r, -PI, PI, 64, Color(WATER, fade * 0.48), 2.0, true)
	draw_arc(Vector2.ZERO, r * 0.97, -2.89, -0.77, 40, Color(PEARL, fade * 0.86), 1.7, true)
	for i in 3:
		var phase := clampf((age - ARRIVAL - i * 0.14) / 0.65, 0.0, 1.0)
		if phase <= 0.0 or phase >= 1.0:
			continue
		var wave := r * lerpf(0.13, 0.93, ease(phase, 0.63))
		draw_arc(Vector2.ZERO, wave, -2.88, 2.6, 40, Color(PEARL, fade * sin(PI * phase) * 0.37), 1.45, true)
	# Thin broken bands read as reflected light, not impact rays.
	for i in 4:
		var y := r * (-0.47 + 0.23 * i)
		var line := PackedVector2Array()
		for j in 13:
			var x := (float(j) / 12.0 - 0.5) * r * (1.08 - 0.12 * i)
			line.append(Vector2(x, y + sin(x * 0.055 + age * 2.2 + i) * (1.8 + i * 0.5)))
		draw_polyline(line, Color(PEARL, fade * (0.24 - i * 0.028)), 1.4, true)
	draw_set_transform(Vector2.ZERO)
