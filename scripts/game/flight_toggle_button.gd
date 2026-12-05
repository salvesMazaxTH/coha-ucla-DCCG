extends Control
## Voo: pill on top of an own flyer during planning. Plans a take-off (pays Voo N) or a landing (free);
## a planned toggle is shown lit and a second click cancels it.

signal pressed

const UI := preload("res://scripts/ui/ui_theme.gd")
const SKY := Color("#7cc8ff")
const SAND := Color("#e0c48a")

var airborne := false
var cost := 0
var planned := false
var enabled := true
var _hover := false

func setup(is_airborne: bool, takeoff_cost: int, is_planned: bool, error: String) -> Control:
	airborne = is_airborne
	cost = takeoff_cost
	planned = is_planned
	enabled = is_planned or error.is_empty()
	if is_planned:
		tooltip_text = "Planejado. Clique para cancelar."
	elif not error.is_empty():
		tooltip_text = error
	else:
		tooltip_text = "Pousar (grátis): volta a lutar contra criaturas no solo." if is_airborne else "Decolar por %d de mana: passa a lutar só contra voadores." % takeoff_cost
	return self

func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -38
	offset_right = 38
	offset_top = -9
	offset_bottom = 9
	z_index = 21
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	queue_redraw()

func _set_hover(value: bool) -> void:
	_hover = value
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		if enabled:
			pressed.emit()

func _label() -> String:
	if planned:
		return "POUSA ✓" if airborne else "DECOLA ✓"
	return "POUSAR" if airborne else "DECOLAR %d" % cost

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	var tone := SAND if airborne else SKY
	var fill := Color(tone, 0.92) if planned else Color("#101622", 0.95)
	if _hover and enabled and not planned:
		fill = Color("#1d2a3d", 0.97)
	var border := Color(tone, 0.95 if enabled else 0.35)
	draw_style_box(UI.box(fill, 9, border, 1.3), bounds)
	var font := UI.font("heavy")
	var text := _label()
	var text_color := Color("#0b0f16") if planned else Color(tone.lightened(0.35), 1.0 if enabled else 0.45)
	# Small wing (take-off) or down chevron (landing) before the text.
	var icon := Vector2(10, size.y / 2.0)
	if airborne:
		draw_polyline(PackedVector2Array([icon + Vector2(-4, -2), icon + Vector2(0, 2), icon + Vector2(4, -2)]), text_color, 1.6, true)
	else:
		draw_polyline(PackedVector2Array([icon + Vector2(-5, 2), icon + Vector2(-1, -2), icon + Vector2(2, -1), icon + Vector2(5, -4)]), text_color, 1.6, true)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var origin := Vector2(maxf(17.0, (size.x - width) / 2.0 + 5.0), size.y / 2.0 + 3.5)
	if not planned:
		draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 2, Color("#050509"))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, text_color)
