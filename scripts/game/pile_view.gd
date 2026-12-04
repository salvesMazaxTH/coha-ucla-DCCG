extends Button
## Small physical card stack adapted from the UCLA Card 2 deck/graveyard piles.

const CardBack := preload("res://scripts/ui/card_back.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const CARD_RECT := Rect2(9, 3, 54, 72)
const EDGE_LIGHT := Color("#b7a777")
const EDGE_DARK := Color("#51452f")
const BACK := Color("#17122e")
const PILE_SCALE := 1.5

var count := 0
var graveyard := false
var top_art: Texture2D
var _hovered := false


func _ready() -> void:
	custom_minimum_size = Vector2(72, 91) * PILE_SCALE
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if graveyard else Control.CURSOR_ARROW
	mouse_entered.connect(func(): _hovered = true; queue_redraw())
	mouse_exited.connect(func(): _hovered = false; queue_redraw())
	if not graveyard and count > 0:
		var back := CardBack.new()
		back.position = CARD_RECT.position * PILE_SCALE
		back.size = CARD_RECT.size * PILE_SCALE
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(back)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(PILE_SCALE, PILE_SCALE))
	var thickness := _stack_thickness(count)
	if count > 0:
		for layer in thickness:
			var jitter := sin(float(layer) * 12.9898) * 0.6
			var side := Rect2(CARD_RECT.position + Vector2(jitter, thickness - layer), CARD_RECT.size)
			var tone := EDGE_LIGHT if layer % 2 == 0 else EDGE_DARK
			draw_style_box(UI.box(tone, 5, Color(UI.GOLD_DARK, 0.5), 1), side)
			if layer % 3 == 1:
				draw_line(Vector2(side.position.x + 5, side.end.y - 0.5), Vector2(side.end.x - 5, side.end.y - 0.5), Color(UI.GOLD, 0.4), 1.0)
	if graveyard:
		_draw_graveyard_card()
	else:
		_draw_deck_back()
	if _hovered:
		draw_style_box(UI.box(Color(0, 0, 0, 0), 6, Color(UI.GOLD, 0.9), 2), CARD_RECT.grow(2))
	_draw_count_badge()
	draw_set_transform(Vector2.ZERO)


func _draw_deck_back() -> void:
	if count <= 0:
		draw_style_box(UI.box(Color(0, 0, 0, 0.3), 5, Color(UI.TEXT, 0.25), 1), CARD_RECT)
		_draw_empty_mark(CARD_RECT.get_center(), 12, Color(UI.TEXT, 0.35))
		return
	# The child draws the complete original UCLA 2 back.


func _draw_graveyard_card() -> void:
	if count <= 0 or top_art == null:
		draw_style_box(UI.box(Color("#100e18"), 5, Color(UI.GOLD, 0.42 if count == 0 else 0.75), 1.2), CARD_RECT)
		_draw_tombstone(CARD_RECT.get_center() + Vector2(0, -2), Color(UI.TEXT, 0.44))
		return
	draw_style_box(UI.box(Color("#08070d"), 5, Color(UI.GOLD, 0.92), 1.5), CARD_RECT)
	var art_rect := CARD_RECT.grow(-4)
	draw_texture_rect(top_art, art_rect, false)
	draw_rect(art_rect, Color(0.12, 0.12, 0.16, 0.32), true)
	draw_rect(art_rect, Color(UI.GOLD, 0.68), false, 1.0)


func _draw_count_badge() -> void:
	if graveyard:
		var badge := Rect2(Vector2(11, 68), Vector2(50, 21))
		draw_style_box(UI.box(Color("#120e22"), 5, Color(UI.GOLD, 0.78), 1.3), badge)
		_draw_tombstone(Vector2(21, 78.5), Color(UI.GOLD_LIGHT, 0.9))
		_draw_count_text(Vector2(31, 84), 15)
		return
	var center := Vector2(36, 69)
	draw_circle(center + Vector2(0, 1.5), 10, Color(0, 0, 0, 0.65))
	draw_circle(center, 9, UI.GOLD_DARK)
	draw_circle(center, 7.5, Color("#120e22"))
	draw_arc(center, 7.5, -PI * 0.95, -PI * 0.05, 16, Color(UI.GOLD_LIGHT, 0.8), 1.0, true)
	_draw_count_text(center + Vector2(0, 4), 12)


func _draw_count_text(baseline: Vector2, font_size: int) -> void:
	var text := str(count)
	var font := UI.font("heavy")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := baseline - Vector2(width * 0.5, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, Color(0, 0, 0, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UI.TEXT)


func _draw_tombstone(center: Vector2, color: Color) -> void:
	var half_width := 4.5
	var arch_center := center + Vector2(0, -2.5)
	var stone := PackedVector2Array()
	for step in 9:
		var angle := PI + PI * step / 8.0
		stone.append(arch_center + Vector2(cos(angle), sin(angle)) * half_width)
	stone.append(Vector2(center.x + half_width, center.y + 4.5))
	stone.append(Vector2(center.x - half_width, center.y + 4.5))
	draw_colored_polygon(stone, color)
	draw_rect(Rect2(center + Vector2(-0.6, -3.5), Vector2(1.2, 5)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(center + Vector2(-2, -2), Vector2(4, 1.2)), Color(0, 0, 0, 0.7))


func _draw_empty_mark(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius, Color(color, 0.12))
	draw_arc(center, radius, 0, TAU, 24, color, 1.0, true)
	_draw_diamond(center, radius * 0.48, color)


func _draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius),
		center + Vector2(radius * 0.72, 0),
		center + Vector2(0, radius),
		center + Vector2(-radius * 0.72, 0),
	]), color)


func _stack_thickness(card_count: int) -> int:
	if card_count >= 26:
		return 14
	if card_count >= 18:
		return 11
	if card_count >= 10:
		return 8
	if card_count >= 4:
		return 5
	return 2 if card_count > 0 else 0
