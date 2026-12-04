extends Control
## Iniciativa: an engraved pointer anchored to the active player's portrait.
const UI := preload("res://scripts/ui/ui_theme.gd")
var owner_seat := 0
var reveal := 1.0

func setup(seat: int) -> Control:
	owner_seat = seat
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220, 76)
	size = custom_minimum_size
	position = Vector2(-204, 8)
	z_index = 12
	tooltip_text = "Este jogador resolve primeiro as ações simultâneas deste turno."
	return self

func _draw() -> void:
	var cool := owner_seat == 0
	var accent := Color("#78b9e7") if cool else Color("#ed9a82")
	var dark := Color("#0c1727") if cool else Color("#241417")
	var shape := PackedVector2Array([Vector2(8, 18), Vector2(167, 18), Vector2(194, 38), Vector2(167, 58), Vector2(8, 58), Vector2(20, 38)])
	var inset := PackedVector2Array([Vector2(16, 21), Vector2(165, 21), Vector2(188, 38), Vector2(165, 55), Vector2(16, 55), Vector2(25, 38)])
	var shadow := PackedVector2Array()
	for point in shape: shadow.append(point + Vector2(0, 4))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.46))
	draw_colored_polygon(shape, Color("#0a0b10"))
	draw_colored_polygon(inset, dark)
	var line := shape.duplicate()
	line.append(shape[0])
	draw_polyline(line, Color(accent, 0.65), 1.2, true)
	draw_line(Vector2(27, 22), Vector2(162, 22), Color(1, 1, 1, 0.18), 1.0, true)
	draw_line(Vector2(28, 54), Vector2(162, 54), Color(0, 0, 0, 0.58), 1.0, true)
	# The cut gemstone points at the portrait; its facets share the player's color.
	var c := Vector2(171, 38)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-11, 0), c + Vector2(0, -11), c + Vector2(13, 0), c + Vector2(0, 11)]), accent.darkened(0.55))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(0, -8), c + Vector2(10, 0), c]), accent.lightened(0.25))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0), c, c + Vector2(0, 8)]), accent.darkened(0.12))
	draw_line(c + Vector2(0, -8), c + Vector2(0, 8), Color(1, 1, 1, 0.32), 0.8, true)
	var small := UI.font("heavy")
	var title := "INICIATIVA"
	draw_string(small, Vector2(33, 34), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(accent, 0.9))
	var who := "VOCÊ" if cool else "OPONENTE"
	var face := UI.font_for_text("title_bold", who)
	draw_string_outline(face, Vector2(32, 50), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 2, Color(0, 0, 0, 0.75))
	draw_string(face, Vector2(32, 50), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f6eedb"))
