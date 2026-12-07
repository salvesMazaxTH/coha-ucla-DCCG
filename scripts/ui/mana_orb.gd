extends Control
## A glass sphere: luminous Momentum when available, a hollow shell when spent.

var filled := false
var temporary := false
var stack_count := 1

func _init() -> void:
	custom_minimum_size = Vector2(24, 24)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _draw() -> void:
	# Draw in the original 24 px coordinate system, scaling the entire glass detail.
	var pixel_size := minf(size.x, size.y) / 24.0
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * pixel_size)
	if temporary:
		_draw_temporary_orb()
		if stack_count > 1:
			_draw_stack_badge()
		return
	var center := Vector2.ZERO
	var radius := 24.0 * 0.36
	if filled:
		draw_circle(center, radius + 2.5, Color(UITheme.MOMENTUM, 0.12))
		draw_circle(center, radius + 1.2, Color(UITheme.MOMENTUM, 0.25))
	draw_circle(center + Vector2(0, 1), radius + 0.5, Color("#080e1c"))
	draw_circle(center, radius, Color("#815009") if filled else Color("#252d3b"))
	draw_circle(center + Vector2(0, 0.7), radius * 0.79, Color("#d9900b") if filled else Color("#111a29"))
	if filled:
		draw_circle(center + Vector2(-0.6, 1.1), radius * 0.56, Color("#ffd93e"))
		draw_circle(center + Vector2(-0.9, 0.5), radius * 0.3, Color("#fff39b"))
	draw_arc(center, radius, 0, TAU, 48, Color("#ffe796") if filled else Color("#63748b"), 1.0, true)
	# Reflections on the glass remain visible even when the orb is empty.
	draw_arc(center, radius * 0.77, PI * 1.1, PI * 1.65, 16, Color("#fff3c1") if filled else Color(0.85, 0.96, 1.0, 0.4), 1.2, true)
	draw_circle(center + Vector2(-2.3, -2.8), 1.3, Color("#fffbe5") if filled else Color(0.94, 1.0, 1.0, 0.35))


## A violet cut-glass lens with a single silhouette; the hourglass stays legible without color.
func _draw_temporary_orb() -> void:
	const RADIUS := 8.7
	const CENTER := Vector2.ZERO
	draw_circle(CENTER + Vector2(0, 1), 9.7, Color("#100c1a"))
	if filled:
		draw_circle(CENTER, 10.6, Color(0.60, 0.32, 1.0, 0.17))
	draw_circle(CENTER, RADIUS, Color("#4f267d") if filled else Color("#292236"))
	draw_circle(CENTER, 7.45, Color("#8750d1") if filled else Color("#1d1728"))
	if filled:
		var facets := PackedVector2Array([
			Vector2(0, -7), Vector2(5.7, -4.1), Vector2(6.4, 3),
			Vector2(0, 7), Vector2(-5.7, 4.1), Vector2(-6.4, -3.0),
		])
		draw_polygon(facets, PackedColorArray([
			Color("#e5bbff"), Color("#b57cf7"), Color("#7a43ce"),
			Color("#9255ed"), Color("#aa71f4"), Color("#ca9bff"),
		]))
	draw_arc(CENTER, RADIUS, 0, TAU, 36, Color("#cda1ff") if filled else Color("#6b587e"), 1.1, true)
	draw_arc(CENTER, 7, PI * 1.10, PI * 1.54, 8,
		Color("#f2d8ff") if filled else Color("#806e94"), 0.95, true)
	var hourglass := PackedVector2Array([
		Vector2(-3.2, -4.1), Vector2(3.2, -4.1), Vector2(1.15, 0),
		Vector2(3.2, 4.1), Vector2(-3.2, 4.1), Vector2(-1.15, 0),
	])
	draw_colored_polygon(hourglass, Color("#3a195f") if filled else Color("#665177"))
	draw_colored_polygon(PackedVector2Array([Vector2(-1.65, 2.95), Vector2(0, 1.2), Vector2(1.65, 2.95)]),
		Color("#e1b5ff") if filled else Color("#21172d"))


func _draw_stack_badge() -> void:
	var font := UITheme.font("heavy")
	var caption := "×%d" % stack_count
	const FONT_SIZE := 11
	var label_width := ceilf(font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	var box := Rect2(18.0 - (label_width + 7.0), -12.5, label_width + 7.0, 12.0)
	var a := box.position
	var b := box.end
	var tabs := PackedVector2Array([
		a + Vector2(2, 0), Vector2(b.x - 2, a.y), Vector2(b.x, a.y + 2),
		Vector2(b.x, b.y - 2), b - Vector2(2, 0), Vector2(a.x + 2, b.y),
		Vector2(a.x, b.y - 2), a + Vector2(0, 2),
	])
	draw_colored_polygon(tabs, Color("#241632"))
	tabs.append(tabs[0])
	draw_polyline(tabs, Color("#ac80c7"), 1.0, true)
	var base_y := box.get_center().y + (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2(a.x + 3.5, base_y), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color("#fff0ff"))
