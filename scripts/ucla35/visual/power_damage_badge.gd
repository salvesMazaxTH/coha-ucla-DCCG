extends Control
## Three-part live stat badge: marked damage, current maximum Power, current Power.

const UI := preload("res://scripts/ucla35/visual/theme.gd")
const CardFace := preload("res://scripts/ucla35/visual/card_face.gd")

var marked_damage := 0
var maximum_power := 0
var current_power := 0
var printed_power := 0


func setup(damage_value: int, maximum_value: int, current_value: int, printed_value: int = -1) -> Control:
	marked_damage = damage_value
	maximum_power = maximum_value
	current_power = current_value
	printed_power = maximum_value if printed_value < 0 else printed_value
	anchor_left = 0.04
	anchor_right = 0.96
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_right = 0.0
	offset_top = -46.0
	offset_bottom = -2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10
	tooltip_text = "Dano marcado: %d\nPoder máximo atual: %d\nPoder atual: %d" % [marked_damage, maximum_power, current_power]
	queue_redraw()
	return self


func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	var border := Color(UI.HP, 0.95) if marked_damage > 0 and current_power <= 0 else Color(UI.GOLD, 0.92)
	draw_style_box(UI.box(Color("#09080d", 0.96), 4, border, 1.3, 2), bounds)
	var cell_width := bounds.size.x / 3.0
	var values := [str(marked_damage), str(maximum_power), str(current_power)]
	var power_color := CardFace.corner_stat_color(current_power, printed_power, marked_damage > 0)
	if power_color == Color.WHITE:
		power_color = Color("#79e5ff")
	var accents := [Color("#ff625b"), Color("#f5cf75"), power_color]
	var font := UI.font("heavy")
	for index in 3:
		var accent: Color = accents[index]
		var cell := Rect2(Vector2(cell_width * index + 1, 1), Vector2(cell_width - 2, bounds.size.y - 2))
		draw_rect(cell, Color(accent, 0.12))
		if index > 0:
			draw_line(Vector2(cell_width * index, 4), Vector2(cell_width * index, bounds.size.y - 4), Color(UI.GOLD, 0.3), 1)
		_draw_symbol(index, Vector2(cell.get_center().x, 10), accent)
		var font_size := 24
		while font_size > 12 and font.get_string_size(values[index], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > cell_width - 6:
			font_size -= 1
		var width := font.get_string_size(values[index], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var baseline := Vector2(roundf(cell.get_center().x - width / 2), bounds.size.y - 4)
		draw_string_outline(font, baseline, values[index], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color("#08080d"))
		draw_string(font, baseline, values[index], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, accent)

func _draw_symbol(index: int, center: Vector2, color: Color) -> void:
	match index:
		0: # Drop: marked damage.
			var points := PackedVector2Array([center + Vector2(0, -6), center + Vector2(4.2, 0)])
			for step in range(9):
				var angle := float(step) * PI / 8
				points.append(center + Vector2(cos(angle) * 4.2, sin(angle) * 4.2))
			draw_colored_polygon(points, color)
		1: # Shield: maximum Power capacity.
			var points := PackedVector2Array([center + Vector2(-5, -5), center + Vector2(5, -5), center + Vector2(4.5, 1), center + Vector2(0, 6), center + Vector2(-4.5, 1)])
			draw_polyline(points + PackedVector2Array([points[0]]), color, 1.7, true)
		2: # Lightning: remaining Power.
			draw_colored_polygon(PackedVector2Array([center + Vector2(1, -6), center + Vector2(-5, 1), center + Vector2(-1, 1), center + Vector2(-2, 6), center + Vector2(5, -2), center + Vector2(1, -2)]), color)
