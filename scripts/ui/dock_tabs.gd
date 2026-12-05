extends Control
## Cabeçalho do dock Pilha/Crônica. Com `tabs_enabled`, é um seletor segmentado: o indicador desliza entre
## as abas com as duas bordas em tempos diferentes (a da frente chega primeiro e a de trás a alcança,
## dando uma leve elasticidade). Sem abas, mostra só o título "CRÔNICA" com ornamento.

signal selected_changed(index: int)

const UI := preload("res://scripts/ui/ui_theme.gd")

const HEIGHT := 34.0
const PAD := 3.0
const LEAD_SECONDS := 0.2
const TRAIL_SECONDS := 0.34
const LABELS := ["PILHA", "CRÔNICA"]

var tabs_enabled := false
var selected := 0
var badge_count := 0

var _left := 0.0 ## bordas do indicador em fração da largura útil (0..1)
var _right := 0.5
var _hover := -1
var _tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup(enabled: bool, index: int, count: int) -> void:
	tabs_enabled = enabled
	selected = index
	badge_count = count
	_left = 0.5 * selected
	_right = _left + 0.5
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	queue_redraw()


## Move o indicador com animação (a seleção em si é decidida por quem chama).
func select(index: int) -> void:
	if index == selected:
		return
	var forward := index > selected
	selected = index
	var goal_left := 0.5 * index
	var goal_right := goal_left + 0.5
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	var lead_trans := Tween.TRANS_EXPO
	var left_time := TRAIL_SECONDS if forward else LEAD_SECONDS
	var right_time := LEAD_SECONDS if forward else TRAIL_SECONDS
	_tween.tween_method(_set_left, _left, goal_left, left_time).set_trans(lead_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_right, _right, goal_right, right_time).set_trans(lead_trans).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _set_left(value: float) -> void:
	_left = value
	queue_redraw()


func _set_right(value: float) -> void:
	_right = value
	queue_redraw()


func _tab_at(point: Vector2) -> int:
	if not tabs_enabled or point.x < 0.0 or point.x > size.x:
		return -1
	return 0 if point.x < size.x * 0.5 else 1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hovered := _tab_at(event.position)
		if hovered != _hover:
			_hover = hovered
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var index := _tab_at(event.position)
		if index >= 0 and index != selected:
			selected_changed.emit(index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover != -1:
		_hover = -1
		queue_redraw()


func _draw() -> void:
	if tabs_enabled:
		_draw_tabs()
	else:
		_draw_title()


func _draw_title() -> void:
	var font := UI.font_for_text("title_bold", "CRÔNICA")
	var text_size := font.get_string_size("CRÔNICA", HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	var center_y := size.y * 0.5
	var origin := Vector2((size.x - text_size.x) * 0.5, center_y + font.get_ascent(15) * 0.5 - 1.0)
	draw_string(font, origin + Vector2(0, 1), "CRÔNICA", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0, 0, 0, 0.6))
	draw_string(font, origin, "CRÔNICA", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.GOLD_LIGHT)
	_draw_ornament(center_y, origin.x - 10.0, origin.x + text_size.x + 10.0)


func _draw_ornament(center_y: float, left_end: float, right_start: float) -> void:
	var span := minf(42.0, left_end - 8.0)
	if span <= 4.0:
		return
	for side in [-1, 1]:
		var from_x: float = left_end - span if side < 0 else right_start
		var to_x: float = left_end if side < 0 else right_start + span
		for step in 12:
			var t0 := float(step) / 12.0
			var fade: float = t0 if side < 0 else 1.0 - t0
			var x0 := lerpf(from_x, to_x, t0)
			var x1 := lerpf(from_x, to_x, float(step + 1) / 12.0)
			draw_line(Vector2(x0, center_y), Vector2(x1, center_y), Color(UI.GOLD, 0.55 * fade), 1.0)
		var tip_x := left_end if side < 0 else right_start
		draw_circle(Vector2(tip_x, center_y), 1.8, Color(UI.GOLD, 0.8))


func _draw_tabs() -> void:
	var track := Rect2(Vector2.ZERO, size)
	draw_style_box(UI.box(Color(0, 0, 0, 0.42), 9, Color(UI.GOLD, 0.16), 1), track)
	var inner := Rect2(PAD, PAD, size.x - PAD * 2.0, size.y - PAD * 2.0)
	var pill := Rect2(inner.position.x + inner.size.x * _left, inner.position.y, inner.size.x * (_right - _left), inner.size.y)
	var pill_style := UI.box(Color(UI.GOLD, 0.15), 7, Color(UI.GOLD, 0.62), 1)
	draw_style_box(pill_style, pill)
	# Brilho superior fino e linha de base: dá volume sem borrar a leitura.
	draw_line(pill.position + Vector2(8, 1.5), Vector2(pill.end.x - 8, pill.position.y + 1.5), Color(UI.GOLD_LIGHT, 0.5), 1.0)
	draw_line(Vector2(pill.position.x + 12, pill.end.y - 1.5), Vector2(pill.end.x - 12, pill.end.y - 1.5), Color(UI.GOLD, 0.35), 1.0)
	for index in LABELS.size():
		var tab := Rect2(inner.position.x + inner.size.x * 0.5 * index, inner.position.y, inner.size.x * 0.5, inner.size.y)
		var focus := _focus_amount(tab)
		var color := UI.TEXT_DIM.lerp(UI.GOLD_LIGHT, focus)
		if index == _hover and index != selected:
			color = color.lerp(UI.TEXT, 0.55)
		var label: String = LABELS[index]
		var font := UI.font_for_text("title_bold", label)
		var label_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var extra := 16.0 if index == 0 and badge_count > 0 else 0.0
		var x := tab.position.x + (tab.size.x - label_size.x - extra) * 0.5
		var y := tab.position.y + (tab.size.y + font.get_ascent(12) - font.get_descent(12)) * 0.5
		draw_string(font, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
		if index == 0 and badge_count > 0:
			_draw_badge(Vector2(x + label_size.x + 11.0, tab.position.y + tab.size.y * 0.5), focus)


## 1 quando o indicador cobre a aba, 0 quando está longe: as cores acompanham o deslize.
func _focus_amount(tab: Rect2) -> float:
	var inner_width := size.x - PAD * 2.0
	var pill_left := PAD + inner_width * _left
	var pill_right := PAD + inner_width * _right
	var overlap := maxf(0.0, minf(pill_right, tab.end.x) - maxf(pill_left, tab.position.x))
	return clampf(overlap / tab.size.x, 0.0, 1.0)


func _draw_badge(center: Vector2, focus: float) -> void:
	var font := UI.font("heavy")
	var text := str(badge_count)
	draw_circle(center, 8.0, Color(UI.GOLD_DARK, 0.9).lerp(Color(UI.GOLD, 0.95), focus))
	draw_arc(center, 8.0, 0.0, TAU, 20, Color(0, 0, 0, 0.45), 1.0, true)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	draw_string(font, center + Vector2(-text_size.x * 0.5, 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#1a1204"))
