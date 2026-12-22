extends Control
## Board-only, legible at real mobile size. Two exclusive vector emblems:
## ochre stratified stone (Sedimento), fractured violet spiral (Entropia).
var marker := ""
var count := 0
var goal := 0
var compact := false
var _plate: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = StyleBoxFlat.new()
	_plate.set_border_width_all(1)
	_plate.set_corner_radius_all(8)
	_plate.corner_detail = 5

func place_on(card: Control, phone: bool) -> void:
	var face: Rect2 = card.get_transform() * Rect2(Vector2.ZERO, card.size)
	compact = face.size.x < 104.0 or phone
	var desired := Vector2(70, 26) if compact else Vector2(78, 29)
	var rotation_changed := absf(rotation + card.rotation) > 0.001
	if size != desired or rotation_changed:
		size = desired
		queue_redraw()
	var sideways := absf(sin(card.rotation)) > 0.5
	var center := face.position + face.size * (Vector2(0.62, 0.50) if sideways else Vector2(0.50, 0.49))
	rotation = -card.rotation
	scale = Vector2.ONE / card.scale
	position = card.get_transform().affine_inverse() * (center - size * 0.5).round()

func sync_count(kind: String, value: int, limit: int) -> void:
	if marker == kind and count == value and goal == limit:
		return
	marker = kind
	count = value
	goal = limit
	queue_redraw()

func _draw() -> void:
	var sediment := marker == "sedimento"
	var accent := Color("#e2bc78") if sediment else Color("#cf9cff")
	var base := Color("#241a17") if sediment else Color("#21142f")
	var edge := Color("#6c5337") if sediment else Color("#68438a")
	_plate.bg_color = base.lightened(0.08 * float(count > 0))
	_plate.border_color = edge.lerp(accent, 0.5 if count > 0 else 0.12)
	draw_style_box(_plate, Rect2(Vector2.ZERO, size))
	var c := Vector2(15.0, size.y * 0.5)
	draw_circle(c, 10.0, base.darkened(0.25), true, -1.0, true)
	draw_arc(c, 10.0, -PI * 0.85, PI * 0.85, 22, Color(accent, 0.6), 1, true)
	if sediment:
		# Uneven sedimentary plates, not a generic armor shield.
		for i in 3:
			var y := -6.5 + float(i) * 4.6
			var w := 5.0 + float(i)
			var slab := PackedVector2Array([c + Vector2(-w, y+0.6), c + Vector2(-w+3.1,y-1.8),
				c + Vector2(w-1,y-1.1), c + Vector2(w,y+0.8), c + Vector2(w-2.4,y+2.6),
				c + Vector2(-w+0.5,y+2.4)])
			draw_colored_polygon(slab, accent.lerp(Color("#775134"), float(i) * 0.25))
			draw_line(slab[0], slab[3], Color("#f8e3b9"), 0.8, true)
	else:
		# Three convergent, broken arcs around a dark core: a collapsed orbit.
		for i in 3:
			var a := float(i) * TAU / 3.0 - 0.8
			var arc := PackedVector2Array()
			for j in 10:
				var f := float(j) / 9.0
				var angle := a + f * 1.48
				arc.append(c + Vector2(cos(angle), sin(angle)) * lerpf(8.1, 2.9, f))
			draw_polyline(arc, accent.lerp(Color("#7b57c6"), float(i) * 0.22), 2.0, true)
		draw_circle(c, 1.8, Color("#f3d4ff"), true, -1.0, true)
	var font := UITheme.font("bold")
	var font_size := 17 if compact else 19
	var label := "%d/%d" % [count, goal]
	var y_text := roundf(size.y * 0.5 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5) - 1.0
	draw_string(font, Vector2(29, y_text), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#f9edf7"))
