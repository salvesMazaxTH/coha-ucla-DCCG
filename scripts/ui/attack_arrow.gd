class_name AttackArrow
extends Control
## Short arrow in front of an attacking creature. Unblocked, it leans a little toward the defending player
## (the creature is going for their face); once a blocker is assigned it eases to dead straight and aims at that blocker.
## Main sets the endpoints every frame (the cards may still be sliding); `to` eases toward `target_to`.

var from := Vector2.ZERO
var target_to := Vector2.ZERO
var to := Vector2.ZERO
var color := Color("#ffd23f")
var blocked := false ## straight and aimed at a blocker: a bar closes the tip
var _t := 0.0
var _placed := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 54


func aim(new_from: Vector2, new_to: Vector2) -> void:
	from = new_from
	target_to = new_to
	if not _placed:
		to = new_to
		_placed = true


func _process(delta: float) -> void:
	_t += delta
	to = to.lerp(target_to, minf(1.0, delta * 14.0)) # the lean straightens out smoothly when a block lands
	queue_redraw()


func _draw() -> void:
	var d := to - from
	var length := d.length()
	if length < 10.0:
		return
	var dir := d / length
	var nrm := Vector2(-dir.y, dir.x)
	var head := minf(17.0, length * 0.5)
	var head_half := head * 0.62
	var bob := 0.0 if blocked else sin(_t * 5.0) * 1.5 # a restless nudge only while nothing stands in its way
	var a := from + dir * bob
	var b := to - dir * head + dir * bob
	var tip := to + dir * bob
	draw_line(a, b, Color(0, 0, 0, 0.6), 9.0, true)
	draw_line(a, b, Color(color, 0.28), 11.0, true)
	draw_line(a, b, color, 4.5, true)
	draw_line(a, b, Color(1, 1, 1, 0.5), 1.4, true)
	var shaft := (b - a).length()
	if shaft > 12.0:
		var gap := 12.0
		for i in int(shaft / gap):
			var along := fmod(i * gap + _t * 30.0, shaft)
			var at := a + dir * along
			var arm := 3.2
			draw_polyline(
				PackedVector2Array([at - dir * arm + nrm * arm, at, at - dir * arm - nrm * arm]),
				Color(1, 1, 1, 0.8 * sin(along / shaft * PI)), 1.6, true,
			)
	draw_colored_polygon(
		PackedVector2Array([tip + dir * 2.5, b + nrm * (head_half + 3.0), b - dir * 3.5, b - nrm * (head_half + 3.0)]),
		Color(0, 0, 0, 0.65),
	)
	draw_colored_polygon(PackedVector2Array([tip, b + nrm * head_half, b - dir * 1.5, b - nrm * head_half]), color)
	draw_line(tip, b + nrm * head_half, Color(1, 1, 1, 0.5), 1.2, true)
	if blocked:
		var wall := tip + dir * 5.0
		draw_line(wall + nrm * 11.0, wall - nrm * 11.0, Color(0, 0, 0, 0.7), 6.0, true)
		draw_line(wall + nrm * 10.0, wall - nrm * 10.0, color, 3.0, true)
