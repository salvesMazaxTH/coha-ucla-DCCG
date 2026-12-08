extends Control
## Invisible artifact landing area. Distinct piles fan across it, with navigation only on overflow.

signal overflow_requested

const HEIGHT := 135.0
const CARD_SCALE := 0.68
const INSET := 10.0
const TOP := 9.0
const PITCH := 29.5
const MAX_PITCH := 74.0
const OVERFLOW_WIDTH := 56.0
const STACK_EDGES := 4
const STACK_DIRECTION := Vector2(-1.0, -0.55) # same peek direction as UCLA 2's Fontes

var _accent := Color("#cfb887")
var _hot := 0.0
var _highlighted := false
var _enchantments := false
var _overflow := false
var _pulse: Tween


static func capacity(width: float, overflow := false, card_scale := CARD_SCALE) -> int:
	var span := width - 2.0 * INSET - CardView.BASE.x * card_scale
	var physical := maxi(1, 1 + floori((span - (OVERFLOW_WIDTH if overflow else 0.0)) / PITCH))
	var comfortable := 5 + floori(maxf(0.0, width - 290.0) / 54.0)
	return mini(physical, comfortable)


static func card_offset(index: int, count: int, width: float, overflow: bool, card_scale := CARD_SCALE) -> Vector2:
	var span := width - 2.0 * INSET - CardView.BASE.x * card_scale - (OVERFLOW_WIDTH if overflow else 0.0)
	var pitch := minf(MAX_PITCH, span / maxi(1, count - 1))
	return Vector2(roundf(INSET + index * pitch), TOP)


## Actual copies peek out like the Fontes, but draw only the static face, without a glow, shadow or input.
static func dress_stack(card: CardView, count: int) -> void:
	card.set_meta("artifact_stack_size", count)
	if count <= 1:
		return
	var edges := mini(count - 1, STACK_EDGES)
	var scale_factor := card.size.x / CardView.BASE.x
	var step := maxf(maxf(3.0, 7.0 - edges) * scale_factor, 2.0)
	for depth in range(edges, 0, -1):
		var copy := CardView.new().setup(card.card_id, card.inst, scale_factor)
		copy.commander_rules = card.commander_rules
		copy.uid = 0
		copy.static_stack_edge = true
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.show_behind_parent = true
		copy.position = (STACK_DIRECTION * step * depth).round()
		var shade := 1.0 - 0.10 * depth
		copy.modulate = Color(shade, shade, shade)
		card.add_child(copy)
		copy.set_process(false)
	var badge := Label.new()
	badge.text = "×%d" % count
	badge.position = Vector2(3, -6)
	badge.custom_minimum_size = Vector2(28, 19)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", UITheme.font("bold"))
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", Color("#fff0d1"))
	var plate := UITheme.box(Color("#191720"), 5, Color("#b59f73"), 1)
	plate.content_margin_left = 4
	plate.content_margin_right = 4
	badge.add_theme_stylebox_override("normal", plate)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(badge)


func setup(width: float, accent: Color, hidden: int, hidden_targets: bool, enchantments := false, compact := false) -> void:
	size = Vector2(width, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enchantments = enchantments
	_overflow = hidden > 0
	_accent = accent if enchantments else _accent.lerp(accent, 0.28)
	if hidden <= 0:
		return
	var button := Button.new()
	button.text = "+%d" % hidden
	button.position = Vector2(size.x - OVERFLOW_WIDTH + 1.0, (HEIGHT - 45.0) / 2.0)
	button.size = Vector2(OVERFLOW_WIDTH - 8.0, 45)
	button.focus_mode = Control.FOCUS_ALL if enchantments else Control.FOCUS_NONE
	if compact:
		button.position = Vector2(size.x - 44, 104)
		button.size = Vector2(38, 29)
	button.tooltip_text = ("Ver todos os encantamentos" if enchantments else "Ver todos os artefatos") + " (%d pilhas fora da mesa)" % hidden
	button.add_theme_font_override("font", UITheme.font("bold"))
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("#f6e4bb"))
	var edge := Color("#72cccf") if hidden_targets else _accent
	button.add_theme_stylebox_override("normal", UITheme.box(Color("#211c25"), 7, Color(edge, 0.72), 1, 5))
	button.add_theme_stylebox_override("hover", UITheme.box(Color("#3c3033"), 7, edge, 1, 6))
	button.add_theme_stylebox_override("pressed", UITheme.box(Color("#514138"), 7, edge, 1))
	button.pressed.connect(func(): overflow_requested.emit())
	add_child(button)


func set_receptive(value: bool) -> void:
	if _highlighted == value:
		return
	_highlighted = value
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_pulse = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pulse.tween_method(_set_hot, _hot, 1.0 if value else 0.0, 0.18)


func _set_hot(value: float) -> void:
	_hot = value
	queue_redraw()


func _draw() -> void:
	if _enchantments:
		# Inset diamond and ruled caption rather than a panel or a running animation.
		const Y := 110.0
		draw_line(Vector2(15.0, Y), Vector2(size.x - INSET, Y), Color(_accent, 0.45), 1.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(9, Y - 4), Vector2(13, Y), Vector2(9, Y + 4), Vector2(5, Y)]), _accent)
		draw_string(UITheme.font("bold"), Vector2(4.0, Y + 13.0), "ENCANT." if _overflow and size.x < 138.0 else "ENCANTAMENTOS", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _accent)
	if _hot <= 0.0:
		return
	# A brief light on the table only while holding a playable artifact. No resting tray or label.
	var y := HEIGHT - 5.0
	for i in range(4, 0, -1):
		draw_line(Vector2(INSET, y), Vector2(size.x - INSET, y), Color(_accent, _hot * 0.09), 2.0 * i, true)
	draw_line(Vector2(INSET, y), Vector2(size.x - INSET, y), Color(_accent, 0.88 * _hot), 1.0, true)
