extends RefCounted
## Silhueta de relicário, em coordenadas-base 120 × 170.
const BASE := Vector2(120, 170)
const PROFILE := [
	Vector2(60, 0), Vector2(82, 5), Vector2(104, 16), Vector2(116, 29),
	Vector2(120, 43), Vector2(120, 127), Vector2(114, 142), Vector2(96, 155),
	Vector2(73, 166), Vector2(60, 170), Vector2(47, 166), Vector2(24, 155),
	Vector2(6, 142), Vector2(0, 127), Vector2(0, 43), Vector2(4, 29),
	Vector2(16, 16), Vector2(38, 5),
]

static func outline(rect: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var scale := rect.size / BASE
	for point: Vector2 in PROFILE:
		points.append(rect.position + point * scale)
	return points


static func frame(canvas: CanvasItem, rect: Rect2, trim: Color, s: float) -> void:
	var outer := outline(rect)
	var seam := outline(rect.grow(-1.8 * s))
	var pearl := trim.lerp(Color("#d6e0eb"), 0.63)
	var colors := PackedColorArray()
	for point: Vector2 in outer:
		var height := (point.y - rect.position.y) / rect.size.y
		colors.append(pearl.darkened(lerpf(0.23, 0.82, height)))
	canvas.draw_polygon(outer, colors)
	canvas.draw_polyline(outer + PackedVector2Array([outer[0]]), Color("#080a10"), 1.7 * s, true)
	canvas.draw_polyline(seam + PackedVector2Array([seam[0]]), Color(pearl, 0.79), 0.95 * s, true)


static func engraving(canvas: CanvasItem, trim: Color, s: float) -> void:
	var pearl := trim.lerp(Color("#dce9f7"), 0.7)
	for side in [-1.0, 1.0]:
		var shoulder := PackedVector2Array()
		for p in [Vector2(7, 6), Vector2(20, 9), Vector2(40, 19), Vector2(49, 34)]:
			shoulder.append(Vector2(60.0 + side * p.x, p.y) * s)
		canvas.draw_polyline(shoulder, Color(pearl, 0.63), 0.8 * s, true)
		for n in 3:
			var y := (87.0 + n * 6.0) * s
			var x: float = (60.0 + side * 56.0) * s
			canvas.draw_line(Vector2(x, y), Vector2(x - side * (2.4 - n * 0.45) * s, y - 2 * s), Color(pearl, 0.7 - n * 0.15), 0.8 * s, true)
	var c := Vector2(60, 10.5) * s
	var crest := PackedVector2Array([c + Vector2(0, -5) * s, c + Vector2(5, 0) * s, c + Vector2(0, 5) * s, c + Vector2(-5, 0) * s])
	canvas.draw_colored_polygon(crest, Color("#142333"))
	canvas.draw_polyline(crest + PackedVector2Array([crest[0]]), pearl, 0.8 * s, true)
	canvas.draw_circle(c, 1.45 * s, pearl, true, -1, true)
