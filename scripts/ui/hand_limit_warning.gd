extends Control
## Private, non-interactive forecast. The plate only draws when created; motion uses the
## canvas transform and label tint, and stops as soon as the new number settles.

const WIDTH := 200.0
const HEIGHT := 113.0
const INK := Color("#ffdbad")
const NUMBER := Color("#ffe6c9")
const SECONDARY := Color("#f0ded0")

var excess_label: Label
var ratio_label: Label
var _motion: Tween
var _excess := 0

func setup() -> void:
	name = &"HandLimitWarning"
	size = Vector2(WIDTH, HEIGHT)
	pivot_offset = Vector2(22.0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_label("LIMITE DA MÃO", Vector2(15, 8), 112.0, 15, INK, "bold")
	ratio_label = _label("", Vector2(122, 8), 62.0, 16, SECONDARY, "heavy")
	ratio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	excess_label = _label("", Vector2(15, 35), 166.0, 29, NUMBER, "heavy")
	_label("a descartar no fim do\nseu turno, se ficar assim.", Vector2(15, 67), 171.0, 16, SECONDARY, "body")

func set_count(count: int, limit: int) -> void:
	var excess := maxi(0, count - limit)
	if excess == 0:
		if _motion != null:
			_motion.kill()
		_excess = 0
		hide()
		return
	if visible and excess == _excess and ratio_label.text == "%d / %d" % [count, limit]:
		return
	var entering := not visible
	_excess = excess
	ratio_label.text = "%d / %d" % [count, limit]
	excess_label.text = "1 carta" if excess == 1 else "%d cartas" % excess
	if _motion != null:
		_motion.kill()
	show()
	modulate.a = 0.0 if entering else 1.0
	scale = Vector2(0.978, 0.94) if entering else Vector2.ONE
	excess_label.modulate = Color(1.13, 1.03, 0.91)
	_motion = create_tween().set_parallel(true)
	_motion.tween_property(self, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_motion.tween_property(self, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion.tween_property(excess_label, "modulate", Color.WHITE, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _label(copy: String, at: Vector2, width: float, font_size: int, tint: Color, role: String) -> Label:
	var label := Label.new()
	label.text = copy
	label.position = at
	label.size.x = width
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UITheme.font(role))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	add_child(label)
	return label

func _draw() -> void:
	var outline := PackedVector2Array([
		Vector2(7, 0), Vector2(177, 0), Vector2(WIDTH, 20), Vector2(WIDTH, HEIGHT - 9),
		Vector2(WIDTH - 9, HEIGHT), Vector2(0, HEIGHT), Vector2(0, 7),
	])
	var shadow := Transform2D(0.0, Vector2(2, 4)) * outline
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.44))
	draw_colored_polygon(outline, Color("#18141c"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(7, 1), Vector2(176, 1), Vector2(199, 21), Vector2(199, 32), Vector2(1, 32), Vector2(1, 7),
	]), Color("#31232a"))
	draw_line(Vector2(15, 32), Vector2(184, 32), Color("#725249"), 1.0, true)
	draw_line(Vector2(1, 41), Vector2(1, HEIGHT - 13), Color("#de9a69"), 2.0, true)
	outline.append(outline[0])
	draw_polyline(outline, Color("#8b6655"), 1.0, true)
