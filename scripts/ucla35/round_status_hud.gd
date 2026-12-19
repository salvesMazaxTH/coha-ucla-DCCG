extends Control
## Persistent turn/round plaque. Priority is a sublabel, never a change of turn.
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const DIMENSIONS := Vector2(320, 84)
const TEAM := [Color("#9dd2ff"), Color("#ffab9c")]
const ROUND_CAPTION := Color("#eed591")

var _round: Label
var _turn: Label
var _detail: Label
var _last_round := 0
var _last_active := -1
var _accent := ROUND_CAPTION
var _detail_accent := ROUND_CAPTION
var _pulse_tween: Tween
var _pulse := 0.0:
	set(value):
		_pulse = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = DIMENSIONS
	_line("RODADA", Rect2(8, 7, 70, 19), 18, ROUND_CAPTION, "heavy", true)
	_round = _line("", Rect2(8, 23, 70, 49), 42, Color("#fff4d9"), "heavy", true)
	_turn = _line("", Rect2(108, 15, 198, 33), 28, Color("#fff9eb"), "heavy")
	_detail = _line("", Rect2(108, 48, 198, 22), 20, Color("#c6d2e4"), "bold")
	hide()

func _line(value: String, rect: Rect2, px: int, ink: Color, font_kind: String, centered := false) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI.font(font_kind))
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_shadow_color", Color("#050813"))
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)
	return label

func present(round_number: int, active: int, offered: int, hotseat: bool, phase: String, animate := true) -> void:
	if round_number <= 0 or active not in [0, 1]:
		hide()
		_last_round = 0
		_last_active = -1
		if is_instance_valid(_pulse_tween):
			_pulse_tween.kill()
		_pulse = 0.0
		return
	show()
	_round.text = str(round_number)
	_turn.text = "Fim de jogo" if phase == "Partida encerrada" else ("Vez do jogador %d" % (active + 1) if hotseat else ("Sua vez" if active == 0 else "Vez do oponente"))
	_accent = TEAM[active]
	_detail_accent = _accent
	_detail.text = phase
	if phase.is_empty():
		if offered >= 0:
			_detail.text = "Resposta: jogador %d" % (offered + 1) if hotseat else ("Você pode responder" if offered == 0 else "Resposta do oponente")
			_detail_accent = TEAM[offered]
		else:
			_detail.text = "Turno em andamento"
	_detail.add_theme_color_override("font_color", _detail_accent.lightened(0.23))
	if round_number != _last_round or active != _last_active:
		var new_round := round_number != _last_round
		_last_round = round_number
		_last_active = active
		if is_instance_valid(_pulse_tween):
			_pulse_tween.kill()
		if animate:
			_pulse = 1.0 if new_round else 0.66
			_pulse_tween = create_tween()
			_pulse_tween.tween_property(self, "_pulse", 0.0, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_pulse = 0.0
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var shape := PackedVector2Array([Vector2(11, 1), Vector2(w - 11, 1), Vector2(w - 1, 11), Vector2(w - 1, h - 11), Vector2(w - 11, h - 1), Vector2(11, h - 1), Vector2(1, h - 11), Vector2(1, 11)])
	draw_colored_polygon(shape, Color("#101725"))
	var glass := PackedVector2Array([Vector2(12, 2), Vector2(w - 12, 2), Vector2(w - 2, 12), Vector2(w - 2, 39), Vector2(2, 39), Vector2(2, 12)])
	draw_polygon(glass, PackedColorArray([Color("#29384c"), Color("#25354b"), Color("#223048"), Color("#182233"), Color("#182233"), Color("#223048")]))
	var number_glass := PackedVector2Array([Vector2(12, 2), Vector2(84, 2), Vector2(84, h - 2), Vector2(12, h - 2), Vector2(2, h - 12), Vector2(2, 12)])
	draw_colored_polygon(number_glass, Color("#332b24"))
	shape.append(shape[0])
	draw_polyline(shape, Color(_accent, 0.45 + 0.34 * _pulse), 1.5, true)
	draw_line(Vector2(84, 8), Vector2(84, h - 8), Color(ROUND_CAPTION, 0.45), 1, true)
	draw_line(Vector2(108, h - 13), Vector2(w - 18, h - 13), Color(_accent, 0.23), 1, true)
	draw_line(Vector2(108, h - 13), Vector2(130 + (w - 156) * _pulse, h - 13), Color(_accent, 0.64), 2, true)
	var x := 96.0
	var y := 32.0
	if _pulse > 0.01:
		draw_circle(Vector2(x, y), 7 + 3 * _pulse, Color(_accent, 0.20 * _pulse), true, -1, true)
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-5),Vector2(x+4,y),Vector2(x,y+5),Vector2(x-4,y)]), _accent)
