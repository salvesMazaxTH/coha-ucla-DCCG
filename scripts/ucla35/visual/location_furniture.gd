extends Control
## Adapted from UCLA Card 2 TableView: two bordered lanes and its central medallion.
const UI := preload("res://scripts/ucla35/visual/theme.gd")
var spell_drop_glow := false

func set_spell_drop_glow(active: bool) -> void:
	if spell_drop_glow == active:
		return
	spell_drop_glow = active
	queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var middle := size.y * 0.5
	_lane(Rect2(4, 6, size.x - 8, middle - 18), Color("#d19b80"), spell_drop_glow)
	_lane(Rect2(4, middle + 12, size.x - 8, middle - 18), Color("#83a8d1"), spell_drop_glow)
	var cx := size.x / 2.0
	var half := size.x / 2.0 - 12.0
	for i in range(24):
		var k := float(i) / 24.0
		var opacity := (1.0 - k) * 0.5
		var x0 := cx - half * (k + 1.0 / 24.0)
		var x1 := cx - half * k
		draw_line(Vector2(x0, middle), Vector2(x1, middle), Color(UI.GOLD, opacity), 1.5)
		draw_line(Vector2(2.0 * cx - x0, middle), Vector2(2.0 * cx - x1, middle), Color(UI.GOLD, opacity), 1.5)
	var center := Vector2(cx, middle)
	draw_circle(center, 15, Color("#0d0b12"))
	draw_arc(center, 15, 0, TAU, 40, Color(UI.GOLD, 0.8), 1.5, true)
	var diamond := PackedVector2Array([center + Vector2(0, -9), center + Vector2(9, 0), center + Vector2(0, 9), center + Vector2(-9, 0)])
	draw_colored_polygon(diamond, Color(UI.GOLD, 0.85))
	draw_colored_polygon(PackedVector2Array([diamond[0], diamond[1], center, diamond[3]]), Color(UI.GOLD_LIGHT, 0.6))

func _lane(rect: Rect2, tint: Color, highlighted: bool) -> void:
	var border := Color(UI.GOLD, 0.7) if highlighted else Color(tint, 0.22)
	draw_style_box(UI.box(Color(0, 0, 0, 0.28), 16, border, 2 if highlighted else 1, 9 if highlighted else 0), rect)
	draw_style_box(UI.box(Color.TRANSPARENT, 12, Color(UI.GOLD, 0.15) if highlighted else Color(1, 1, 1, 0.035), 1), rect.grow(-5))
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var sx := 1.0 if corner.x < rect.get_center().x else -1.0
		var sy := 1.0 if corner.y < rect.get_center().y else -1.0
		var point: Vector2 = corner + Vector2(sx * 7, sy * 7)
		draw_polyline(PackedVector2Array([point + Vector2(0, sy * 22), point, point + Vector2(sx * 22, 0)]), Color(UI.GOLD, 0.95 if highlighted else 0.55), 2.0 if highlighted else 1.5, true)
		draw_colored_polygon(PackedVector2Array([point + Vector2(0, -3), point + Vector2(3, 0), point + Vector2(0, 3), point + Vector2(-3, 0)]), Color(UI.GOLD_LIGHT if highlighted else UI.GOLD, 0.95 if highlighted else 0.8))
