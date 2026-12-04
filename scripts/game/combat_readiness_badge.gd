extends Control
## Marks a newly played creature that skips the current combat.

const UI := preload("res://scripts/ui/ui_theme.gd")

func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -36
	offset_right = 36
	offset_top = 26
	offset_bottom = 46
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20
	tooltip_text = "Recém-jogada: não participa do combate deste turno."
	queue_redraw()

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	draw_style_box(UI.box(Color("#111117", 0.96), 4, Color("#e8c25a", 0.95), 1.2), bounds)
	var icon_color := Color("#f2d88a")
	draw_line(Vector2(5, 5), Vector2(14, 5), icon_color, 1.4, true)
	draw_line(Vector2(5, 15), Vector2(14, 15), icon_color, 1.4, true)
	draw_line(Vector2(6, 5), Vector2(13, 15), icon_color, 1.2, true)
	draw_line(Vector2(13, 5), Vector2(6, 15), icon_color, 1.2, true)
	var font := UI.font("heavy")
	draw_string_outline(font, Vector2(18, 14), "NÃO LUTA", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 2, Color("#050509"))
	draw_string(font, Vector2(18, 14), "NÃO LUTA", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#fff1c8"))
