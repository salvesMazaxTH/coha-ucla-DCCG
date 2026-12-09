extends Control
## A single visible stack, with an explicit count and a shared picker for the tokens behind it.

signal open_requested
signal target_or_open_requested
signal overflow_requested

const WIDTH := 118.0
const HEIGHT := 198.0
const GOLD := Color("#d7b982")
const INK := Color("#fff0cf")
const TEAL := Color("#a0e4d6")
const BACK := Color("#171c24")

var accent := GOLD
var is_hot := false
var edges := 0
var hover_tween: Tween

func setup(front: CardView, count: int, extra_piles: int, detail: String, all_states: String, hot: bool, tint: Color, combat_shortcut := Callable(), stats := "", overflow_highlight := Color.TRANSPARENT) -> void:
	name = &"TokenShelf"
	size = Vector2(WIDTH, HEIGHT)
	mouse_filter = MOUSE_FILTER_IGNORE
	accent = TEAL if hot else GOLD.lerp(tint, 0.25)
	is_hot = hot
	edges = mini(2, count - 1)
	front.static_stack_edge = true
	front.mouse_filter = MOUSE_FILTER_IGNORE
	front.position = Vector2(16, 16)
	add_child(front)
	front.set_process(false)
	var hit := Button.new()
	hit.name = &"OpenTokenPile"
	var blank := StyleBoxEmpty.new()
	hit.add_theme_stylebox_override("normal", blank)
	hit.add_theme_stylebox_override("hover", UITheme.box(Color(accent, 0.06), 9, Color(accent, 0.45), 1, 5))
	hit.add_theme_stylebox_override("pressed", UITheme.box(Color(accent, 0.16), 9, accent, 1))
	hit.position = Vector2(5, 7)
	hit.size = Vector2(WIDTH - 9, 157)
	hit.tooltip_text = "Fichas não ocupam as 8 vagas de criatura. Abra para inspecionar ou escolher uma ficha." + ("\n" + all_states if not all_states.is_empty() else "")
	hit.mouse_entered.connect(_hover.bind(front, true))
	hit.mouse_exited.connect(_hover.bind(front, false))
	if combat_shortcut.is_valid():
		hit.button_down.connect(combat_shortcut)
		hit.tooltip_text += "\nNo combate, use a primeira ficha apta desta pilha."
	else:
		hit.pressed.connect(func(): target_or_open_requested.emit())
	hit.gui_input.connect(_inspect_on_right_click)
	add_child(hit)
	var counter := _caption("FICHA  ×%d" % count, 15, INK)
	counter.name = &"TokenCount"
	counter.position = Vector2(3, 0)
	counter.size = Vector2(WIDTH - 6, 24)
	add_child(counter)
	if not stats.is_empty():
		var stamp := _caption(stats, 23, Color("#fff4d8"))
		stamp.name = &"TokenStackStats"
		stamp.position = Vector2(26, 107)
		stamp.size = Vector2(66, 31)
		add_child(stamp)
	if not detail.is_empty():
		var state := _caption(detail, 12, Color("#e2c4ff"))
		state.name = &"TokenStateCount"
		state.position = Vector2(3, 145)
		state.size = Vector2(WIDTH - 6, 21)
		add_child(state)
	if extra_piles > 0:
		var overflow := Button.new()
		overflow.name = &"TokenOverflow"
		overflow.text = "+%d %s" % [extra_piles, "pilha" if extra_piles == 1 else "pilhas"]
		overflow.position = Vector2(9, 168)
		overflow.size = Vector2(WIDTH - 18, 29)
		overflow.add_theme_font_override("font", UITheme.font("bold"))
		overflow.add_theme_font_size_override("font_size", 15)
		overflow.add_theme_color_override("font_color", INK)
		var overflow_ink := overflow_highlight if overflow_highlight.a > 0 else GOLD.lerp(tint, 0.25)
		overflow.add_theme_stylebox_override("normal", UITheme.box(BACK, 7, Color(overflow_ink, 0.76), 1))
		overflow.add_theme_stylebox_override("hover", UITheme.box(Color("#32303b"), 7, overflow_ink, 1, 4))
		overflow.tooltip_text = "Ver todas as pilhas de fichas"
		overflow.pressed.connect(func(): overflow_requested.emit())
		add_child(overflow)


func _inspect_on_right_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		get_viewport().set_input_as_handled()
		open_requested.emit()


func _hover(front: CardView, on: bool) -> void:
	if hover_tween and hover_tween.is_valid():
		hover_tween.kill()
	hover_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(front, "position:y", 13.0 if on else 16.0, 0.13)


func _caption(value: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UITheme.font("heavy"))
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	var plate := UITheme.box(Color("#151921"), 6, Color(accent, 0.75), 1, 5)
	label.add_theme_stylebox_override("normal", plate)
	return label


func _draw() -> void:
	var line_x := 1.0
	draw_line(Vector2(line_x, 36), Vector2(line_x, 116), Color(accent, 0.32), 1.5, true)
	draw_circle(Vector2(line_x, 76), 2.4, Color(accent, 0.77))
	for depth in range(edges, 0, -1):
		var r := Rect2(16.0 - 4.6 * depth, 16.0 + 3.5 * depth, 101, 143)
		draw_style_box(UITheme.box(Color("#161d26").lightened(0.07 * depth), 9, Color(accent, 0.51), 1, 5), r)
	if is_hot:
		draw_style_box(UITheme.box(Color(TEAL, 0.09), 9, Color(TEAL, 0.6), 1, 6), Rect2(4, 8, WIDTH - 8, 156))
