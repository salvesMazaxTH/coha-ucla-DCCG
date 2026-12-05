extends RefCounted
## UCLA 3 spell casting frame, drawn in 120×170 design coordinates.
const BASE := Vector2(120, 170)

static func outline(rect: Rect2, inset := 0.0) -> PackedVector2Array:
	var l := inset
	var r := BASE.x - inset
	var t := inset
	var b := BASE.y - inset
	var points := PackedVector2Array([
		Vector2(l + 14, t), Vector2(r - 14, t), Vector2(r, t + 14), Vector2(r, b - 18),
		Vector2(r - 13, b), Vector2(l + 13, b), Vector2(l, b - 18), Vector2(l, t + 14),
	])
	var proportions := rect.size / BASE
	for i in points.size():
		points[i] = rect.position + points[i] * proportions
	return points

static func canvas.draw_frame(canvas: CanvasItem, trim: Color) -> void:
	var ink := Color("#100e18")
	var steel := trim.lerp(Color("#b6c4d1"), 0.42)
	var outer := outline(Rect2(Vector2.ZERO, BASE))
	var inner := outline(Rect2(Vector2.ZERO, BASE), 3.0)
	canvas.draw_colored_polygon(outer, Color("#09090f"))
	canvas.draw_colored_polygon(inner, ink)
	canvas.draw_polyline(outer + PackedVector2Array([outer[0]]), Color(steel.darkened(0.25), 0.9), 1.5, true)
	# Four narrow facets read as an engraved metal bevel, not a rectangular border.
	for side in [-1.0, 1.0]:
		var x: float = 60.0 + side * 57.0
		canvas.draw_line(Vector2(x, 17), Vector2(x, 148), Color(steel, 0.45), 0.7, true)
		canvas.draw_line(Vector2(x - side * 1.2, 25), Vector2(x - side * 1.2, 139), Color(0.02, 0.02, 0.04, 0.8), 0.7, true)
		canvas.draw_line(Vector2(60 + side * 47, 5), Vector2(60 + side * 54, 12), Color(steel.lightened(0.35), 0.8), 0.8, true)
		canvas.draw_line(Vector2(60 + side * 47, 165), Vector2(60 + side * 54, 156), Color(steel, 0.6), 0.8, true)

static func canvas.draw_details(canvas: CanvasItem, trim: Color) -> void:
	var metal := trim.lerp(Color("#b6c4d1"), 0.42)
	for side in [-1.0, 1.0]:
		var x: float = 60.0 + side * 57.0
		canvas.draw_line(Vector2(x, 17), Vector2(x, 148), Color(metal, 0.65), 0.8, true)
		canvas.draw_line(Vector2(60 + side * 47, 5), Vector2(60 + side * 54, 12), Color(metal.lightened(0.35), 0.85), 0.9, true)
		canvas.draw_line(Vector2(60 + side * 47, 165), Vector2(60 + side * 54, 156), Color(metal, 0.7), 0.9, true)

static func canvas.draw_seal(canvas: CanvasItem, trim: Color) -> void:
	var center := Vector2(60, 143)
	var light := trim.lerp(Color("#c2d8ef"), 0.68)
	# A quiet circular diagram set into the shaded lower art, with a slit of light.
	for radius in [16.0, 13.0]:
		canvas.draw_arc(center, radius, 0.18, PI - 0.18, 36, Color(light, 0.46), 0.65, true)
		canvas.draw_arc(center, radius, PI + 0.18, TAU - 0.18, 36, Color(light, 0.46), 0.65, true)
	for side in [-1.0, 1.0]:
		canvas.draw_line(center + Vector2(side * 19, 0), center + Vector2(side * 10, 0), Color(light, 0.7), 0.7, true)
		canvas.draw_line(center + Vector2(side * 23, 0), center + Vector2(side * 21, 0), Color(light, 0.45), 0.7, true)
	var mark := PackedVector2Array([center + Vector2(0, -9), center + Vector2(6, 0), center + Vector2(0, 9), center + Vector2(-6, 0)])
	canvas.draw_colored_polygon(mark, Color("#101724"))
	canvas.draw_polyline(mark + PackedVector2Array([mark[0]]), Color(light, 0.95), 0.9, true)
	canvas.draw_line(center + Vector2(0, -6), center + Vector2(0, 6), Color(light.lightened(0.35), 0.75), 0.65, true)
