extends Control
## A glass sphere: luminous Momentum when available, a hollow shell when spent.

var filled := false
var temporary := false

func _init() -> void:
	custom_minimum_size = Vector2(24, 24)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _draw() -> void:
	# Draw in the original 24 px coordinate system, scaling the entire glass detail.
	var pixel_size := minf(size.x, size.y) / 24.0
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * pixel_size)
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
	if temporary:
		# A violet dashed rim and a small hourglass distinguish Momentum that expires.
		for segment in 8:
			var angle := TAU * segment / 8.0
			draw_arc(center, radius + 2.0, angle, angle + TAU / 16.0, 4, Color("#dca6ff"), 1.4, true)
		var mark := center + Vector2(5, 5)
		draw_circle(mark, 3.2, Color("#21112f"))
		draw_line(mark + Vector2(-1.4, -1.7), mark + Vector2(1.4, 1.7), Color("#f3d1ff"), 0.8, true)
		draw_line(mark + Vector2(1.4, -1.7), mark + Vector2(-1.4, 1.7), Color("#f3d1ff"), 0.8, true)
