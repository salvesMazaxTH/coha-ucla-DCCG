extends Panel
## Formation-only counterpart of UCLA 1's two opening-hand side actions.
## The board keeps the opening hand in its usual, inspectable fan.
signal decision_requested(seat: int, redraw: bool)

const UI := preload("res://scripts/ucla35/visual/theme.gd")
const DIMENSIONS := Vector2(244, 208)

var _seat := -1
var _waiting := false
var _exchange: Button
var _keep: Button
var _caption: Label
var _heading: Label

func _ready() -> void:
	size = DIMENSIONS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UITheme.make()
	add_theme_stylebox_override("panel", UI.box(Color("#151b29"), 11, Color("#807150"), 1, 8))
	_heading = _line("MULLIGAN", Rect2(10, 10, 224, 24), 20, UI.GOLD_LIGHT, "heavy")
	_caption = _line("", Rect2(14, 42, 216, 51), 17, Color("#f6eee3"), "bold")
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_exchange = _button("MULLIGAR", Rect2(12, 101, 220, 43), false)
	_keep = _button("MANTER MÃO", Rect2(12, 152, 220, 43), true)
	_exchange.pressed.connect(_choose.bind(true))
	_keep.pressed.connect(_choose.bind(false))
	hide()

func _line(value: String, rect: Rect2, font_size: int, ink: Color, weight: String) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI.font(weight))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	add_child(label)
	return label

func _button(value: String, rect: Rect2, primary: bool) -> Button:
	var button := Button.new()
	button.text = value
	if primary:
		button.theme_type_variation = "PrimaryButton"
	button.position = rect.position
	button.size = rect.size
	add_child(button)
	return button

func present(seat: int, hand_count: int, waiting := false) -> void:
	_seat = seat
	_waiting = waiting
	_heading.text = "AGUARDANDO MÃO" if waiting else "MULLIGAN"
	_caption.text = "Aguardando a decisão do oponente." if waiting else "Mantenha as %d cartas ou troque a mão toda, uma vez e sem penalidade." % hand_count
	_exchange.tooltip_text = "Embaralhe a mão inicial no deck e compre %d cartas. Uma vez, sem penalidade." % hand_count
	_exchange.disabled = waiting
	_keep.disabled = waiting
	show()

func dismiss() -> void:
	_seat = -1
	hide()

func _choose(redraw: bool) -> void:
	if not visible or _waiting or _seat not in [0, 1] or _exchange.disabled or _keep.disabled:
		return
	_exchange.disabled = true
	_keep.disabled = true
	decision_requested.emit(_seat, redraw)
