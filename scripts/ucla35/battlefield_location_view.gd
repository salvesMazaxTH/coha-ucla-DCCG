extends Control
## Compact public rules plate. Attach one to each battlefield on the board canvas.
const UI := preload("res://scripts/ucla35/visual/theme.gd")

var _title := ""
var _rules := ""
var _revealed := false
var _name: Label
var _summary: Label
var _animation: Tween
var _flash := 0.0:
	set(value):
		_flash = value
		queue_redraw()
var _plate := StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE
	_name = _make_line(18)
	_name.name = "LocationTitle"
	_summary = _make_line(15)
	_summary.name = "LocationSummary"
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.add_theme_constant_override("line_spacing", 2)
	_plate.set_corner_radius_all(7)
	_plate.set_border_width_all(1)
	resized.connect(_layout)
	_sync()

func _make_line(font_size: int) -> Label:
	var line := Label.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	line.add_theme_font_size_override("font_size", font_size)
	add_child(line)
	return line

## For unrevealed locations, title is the public side label, never the upcoming location name.
## rules may contain a public reveal hint, never the hidden rules.
func set_location(title: String, rules: String, revealed: bool, animate := false) -> void:
	var changed := _title != title or _rules != rules or _revealed != revealed
	_title = title
	_rules = rules
	_revealed = revealed
	_sync()
	if not changed:
		return
	if is_instance_valid(_animation):
		_animation.kill()
	_flash = 0.0
	if animate and revealed and is_inside_tree():
		_flash = 1.0
		_animation = create_tween()
		_animation.tween_property(self, "_flash", 0.0, 0.76).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _sync() -> void:
	if not is_instance_valid(_name):
		return
	var heading := _title if not _title.is_empty() else "Campo oculto"
	var detail := _rules if not _rules.is_empty() else "Ainda não revelado"
	_name.text = heading
	_name.add_theme_font_override("font", UI.font_for_text("title_bold", heading))
	_name.add_theme_color_override("font_color", UI.GOLD_LIGHT if _revealed else Color("#d1c6ae"))
	_summary.text = detail
	_summary.add_theme_font_override("font", UI.font("bold"))
	_summary.add_theme_color_override("font_shadow_color", Color("#02050c"))
	_summary.add_theme_constant_override("shadow_offset_y", 2)
	_summary.add_theme_color_override("font_color", Color("#fffaf0") if _revealed else Color("#aba5b2"))
	tooltip_text = "%s\n%s" % [heading, detail]
	_layout()

func _layout() -> void:
	if not is_instance_valid(_name):
		return
	var width := maxf(1.0, size.x - 32.0)
	var title_height := 23.0 if size.y >= 55.0 else 19.0
	var detail_height := maxf(1.0, size.y - title_height - 5.0)
	_name.position = Vector2(20, 2)
	_name.size = Vector2(maxf(0.0, size.x - 40.0), title_height)
	_name.add_theme_font_size_override("font_size", 19 if size.y >= 55.0 else 16)
	_summary.position = Vector2(16, 2 + title_height)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.max_lines_visible = -1
	# Shape the exact description at each size. Never clip or elide its mechanics.
	var paragraph := TextParagraph.new()
	paragraph.width = width
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var font := UI.font("bold")
	var best := 13
	for font_size in range(29, 12, -1):
		paragraph.clear()
		paragraph.width = width
		paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		paragraph.add_string(_summary.text, font, font_size)
		best = font_size
		if paragraph.get_size().y <= detail_height:
			break
	_summary.add_theme_font_size_override("font_size", best)
	_summary.size = Vector2(width, detail_height)
	queue_redraw()

func _draw() -> void:
	if size.x < 32.0 or size.y < 26.0:
		return
	_plate.bg_color = Color("#131e30").lerp(Color("#2d3f58"), _flash * 0.5) if _revealed else Color("#1b1825eb")
	_plate.border_color = Color(UI.GOLD, 0.48 + _flash * 0.47) if _revealed else Color("#776d677d")
	draw_rect(Rect2(Vector2(3, 4), size - Vector2(6, 2)), Color(0, 0, 0, 0.22))
	draw_style_box(_plate, Rect2(Vector2.ZERO, size))
	# Fine inner hairlines and warm accent light separate the plaque from the table.
	var tint := UI.GOLD if _revealed else Color("#8f848c")
	var seam_y := 27.0 if size.y >= 55.0 else 22.0
	var center_x := size.x * 0.5
	draw_line(Vector2(21, 3), Vector2(size.x - 21, 3), Color(tint, 0.19), 1.0, true)
	draw_line(Vector2(center_x - 77, seam_y), Vector2(center_x + 77, seam_y), Color(tint, 0.16 + _flash * 0.18), 1.0, true)
	draw_line(Vector2(19, size.y - 4), Vector2(size.x - 19, size.y - 4), Color(tint, 0.16), 1.0, true)
	if _flash > 0.0:
		var sweep_x := lerpf(size.x - 20.0, 20.0, _flash)
		draw_line(Vector2(maxf(20.0, sweep_x - 28.0), 3), Vector2(minf(size.x - 20.0, sweep_x + 28.0), 3), Color(UI.GOLD_LIGHT, _flash * 0.78), 2.0, true)
	var rim := UI.GOLD if _revealed else Color("#8f848c")
	for x: float in [9.0, size.x - 9.0]:
		var center := Vector2(x, size.y / 2.0)
		var radius := 3.0 + _flash
		var diamond := PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)])
		draw_colored_polygon(diamond, Color(rim, 0.6 + _flash * 0.35))

func _make_custom_tooltip(for_text: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.tooltip_box())
	var label := Label.new()
	label.text = for_text
	label.custom_minimum_size.x = 310
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UI.font("bold"))
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", UI.TEXT)
	panel.add_child(label)
	return panel
