extends Control
## Uma linha da Crônica: cromo da carta de origem, selo de ação, texto e (quando existe) a carta alvo
## com o valor do efeito e o medidor de Poder/Vida. Desenhada toda em `_draw`, sem nós filhos.

signal card_clicked(card_id: String)

const UI := preload("res://scripts/ui/ui_theme.gd")
const Art := preload("res://scripts/ui/chronicle_art.gd")
const Glyphs := preload("res://scripts/ui/chronicle_glyphs.gd")
const CardFace := preload("res://scripts/ui/card_face.gd")

const ROW_HEIGHT := 58.0
const TURN_DIVIDER_HEIGHT := 28.0
const SOURCE_CHIP := Rect2(8, 9, 40, 40)
const TARGET_CHIP_SIZE := Vector2(30, 38)
const TEXT_LEFT := 56.0
const FRESH_SECONDS := 1.1
const REVEAL_SECONDS := 0.42
const BODY_SIZE := 12
const BODY_LEADING := 14.0
const BODY_LINES := 2

const ALLY := Color("#e8c25a")
const ENEMY := Color("#e0566b")
const NEUTRAL := Color("#8d849c")
const DAMAGE := Color("#e8484a")
const HEAL := Color("#3fcf74")

var entry: Dictionary = {}
var _fresh_glow := 0.0
var _reveal := 1.0
var _hover := false
var _fitted_width := -1.0
var _fitted_lines: PackedStringArray = PackedStringArray()


func setup(data: Dictionary, fresh: bool) -> void:
	entry = data
	var divider := _is_divider()
	custom_minimum_size = Vector2(0, TURN_DIVIDER_HEIGHT if divider else ROW_HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_ARROW if divider else Control.CURSOR_POINTING_HAND
	if fresh:
		_fresh_glow = 1.0
		_reveal = 0.0
		modulate.a = 0.0


func _ready() -> void:
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	if _reveal < 1.0:
		var reveal := create_tween().set_parallel(true)
		reveal.tween_method(_set_reveal, 0.0, 1.0, REVEAL_SECONDS).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		reveal.tween_property(self, "modulate:a", 1.0, REVEAL_SECONDS * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var glow := create_tween()
		glow.tween_method(_set_glow, 1.0, 0.0, FRESH_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_hover(value: bool) -> void:
	if _is_divider():
		return
	_hover = value
	queue_redraw()


func _set_glow(value: float) -> void:
	_fresh_glow = value
	queue_redraw()


func _set_reveal(value: float) -> void:
	_reveal = value
	queue_redraw()


func _is_divider() -> bool:
	return String(entry.get("kind", "")) == "turn"


func _side_color() -> Color:
	var actor := int(entry.get("actor", -1))
	if actor < 0:
		return NEUTRAL
	return ALLY if actor == 0 else ENEMY


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT or _is_divider():
		return
	var card_id := _card_at(button.position)
	if not card_id.is_empty():
		card_clicked.emit(card_id)
		accept_event()


func _card_at(point: Vector2) -> String:
	if SOURCE_CHIP.has_point(point):
		return String(entry.get("source_card_id", ""))
	var targets: Array = entry.get("target_card_ids", [])
	if not targets.is_empty() and _target_rect().grow(3).has_point(point):
		return String(targets[0])
	return ""


func _has_meter() -> bool:
	return entry.has("meter")


func _target_rect() -> Rect2:
	var shift := 5.0 if _has_meter() else 0.0
	return Rect2(size.x - TARGET_CHIP_SIZE.x - 7.0 - shift, (size.y - TARGET_CHIP_SIZE.y) * 0.5, TARGET_CHIP_SIZE.x, TARGET_CHIP_SIZE.y)


func _draw() -> void:
	if entry.is_empty():
		return
	draw_set_transform(Vector2((_reveal - 1.0) * 16.0, 0.0), 0.0, Vector2.ONE)
	if _is_divider():
		_draw_turn_divider()
	else:
		_draw_tile()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_turn_divider() -> void:
	var accent: Color = entry.get("accent", ALLY)
	var title := "TURNO %d" % int(entry.get("turn", 1))
	var font := UI.font("title_bold")
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var mid := size.x * 0.5
	var y := size.y * 0.5
	draw_string(font, Vector2(mid - width * 0.5, y + 4.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(accent, 0.95))
	var gap := width * 0.5 + 16.0
	var lines := Color(accent, 0.42)
	draw_line(Vector2(10, y), Vector2(mid - gap, y), lines, 1.0, true)
	draw_line(Vector2(mid + gap, y), Vector2(size.x - 10, y), lines, 1.0, true)
	for sign in [-1.0, 1.0]:
		var center := Vector2(mid + sign * (width * 0.5 + 8.0), y)
		draw_colored_polygon(PackedVector2Array([center + Vector2(0, -3), center + Vector2(3, 0), center + Vector2(0, 3), center + Vector2(-3, 0)]), Color(accent, 0.9))


func _draw_tile() -> void:
	var accent: Color = entry.get("accent", NEUTRAL)
	var side := _side_color()
	var tile := Rect2(0, 1, size.x, size.y - 2)
	var lit := _hover
	draw_rect(tile, Color("#1c1729") if lit else Color("#110e19", 0.94), true)
	if _fresh_glow > 0.0:
		draw_rect(tile, Color(accent, 0.22 * _fresh_glow), true)
		var sweep_x := size.x * (1.0 - _fresh_glow)
		draw_rect(Rect2(sweep_x - 14.0, tile.position.y, 28.0, tile.size.y), Color(1, 1, 1, 0.07 * _fresh_glow), true)
	draw_rect(Rect2(0, tile.position.y, 3, tile.size.y), side, true)
	if lit:
		draw_rect(tile, Color(accent, 0.85), false, 1.0)
	else:
		draw_line(Vector2(3, size.y - 0.5), Vector2(size.x, size.y - 0.5), Color(1, 1, 1, 0.05), 1.0)

	_draw_source(accent)
	var targets: Array = entry.get("target_card_ids", [])
	var text_right := size.x - 8.0
	var meter_x := size.x - 22.0
	if not targets.is_empty():
		var target_rect := _target_rect()
		_draw_targets(targets, target_rect, accent)
		text_right = target_rect.position.x - (14.0 if targets.size() > 1 else 7.0)
		if _has_meter():
			_draw_meter(target_rect.end + Vector2(0, -7))
	elif _has_meter():
		_draw_meter(Vector2(meter_x, size.y * 0.5))
		text_right = meter_x - 18.0
	_draw_text(accent, text_right)


func _draw_source(accent: Color) -> void:
	var source_id := String(entry.get("source_card_id", ""))
	var texture := Art.thumbnail(source_id, Vector2i(80, 80)) if not source_id.is_empty() else null
	if texture != null:
		_draw_art(texture, SOURCE_CHIP, accent, 1.0)
	else:
		draw_rect(SOURCE_CHIP, Color("#0b0a10"), true)
		draw_rect(SOURCE_CHIP, Color(accent, 0.45), false, 1.0)
		Glyphs.draw_action_icon(self, String(entry.get("icon", "bullet")), SOURCE_CHIP.get_center(), 9.0, Color(accent, 0.9))
	# Selo da ação, no canto inferior direito do cromo.
	var badge := SOURCE_CHIP.end - Vector2(1, 1)
	draw_circle(badge + Vector2(0, 1), 10.0, Color(0, 0, 0, 0.55))
	draw_circle(badge, 9.0, Color("#0b0a10"))
	draw_arc(badge, 8.2, 0.0, TAU, 28, Color(accent, 0.95), 1.5, true)
	Glyphs.draw_action_icon(self, String(entry.get("icon", "bullet")), badge, 5.0, accent)


func _draw_targets(targets: Array, rect: Rect2, accent: Color) -> void:
	if targets.size() > 1:
		var behind := Art.thumbnail(String(targets[1]), Vector2i(60, 76))
		var peek := Rect2(rect.position + Vector2(-7, -2), rect.size)
		if behind != null:
			_draw_art(behind, peek, accent, 0.55)
		else:
			draw_rect(peek, Color(accent, 0.12), true)
	var front := Art.thumbnail(String(targets[0]), Vector2i(60, 76))
	if front != null:
		_draw_art(front, rect, accent, 1.0)
	else:
		draw_rect(rect, Color(accent, 0.16), true)
		draw_rect(rect, Color(accent, 0.6), false, 1.0)
	if targets.size() > 2:
		var pill := rect.position + Vector2(-2, rect.size.y - 3)
		draw_circle(pill, 8.0, Color("#0b0a10"))
		draw_arc(pill, 8.0, 0.0, TAU, 20, Color(accent, 0.9), 1.2, true)
		_draw_centered("+%d" % (targets.size() - 1), pill + Vector2(0, 3.5), "heavy", 9, UI.TEXT, 0)
	var amount := int(entry.get("amount", 0))
	if amount != 0:
		_draw_amount_stamp(rect.position + Vector2(3, 9), amount)


func _draw_art(texture: Texture2D, rect: Rect2, accent: Color, opacity: float) -> void:
	draw_rect(rect.grow(2), Color(0, 0, 0, opacity), true)
	draw_texture_rect(texture, rect, false, Color(1, 1, 1, opacity))
	draw_rect(rect.grow(-0.5), Color(accent, 0.75 * opacity), false, 1.0)


func _draw_amount_stamp(center: Vector2, amount: int) -> void:
	var color := HEAL if amount > 0 else DAMAGE
	draw_circle(center, 10.0, color)
	draw_arc(center, 10.0, 0.0, TAU, 24, Color(0, 0, 0, 0.9), 1.5, true)
	_draw_centered(str(absi(amount)), center + Vector2(0, 4.5), "heavy", 12, Color.WHITE, 3)


func _draw_meter(center: Vector2) -> void:
	var value := int(entry.get("meter_value", 0))
	if String(entry.get("meter", "")) == "life":
		var col := HEAL if value > 0 else DAMAGE
		CardFace.draw_gem(self, "shield", center, 9.0, col, str(value), Color.WHITE, 1.0)
	else:
		CardFace.draw_power_badge(self, center, 8.0, value, Color.WHITE)


func _draw_text(accent: Color, text_right: float) -> void:
	var available := maxf(40.0, text_right - TEXT_LEFT)
	var title := String(entry.get("label", ""))
	var targets: Array = entry.get("target_card_ids", [])
	var amount := int(entry.get("amount", 0))
	if targets.is_empty() and amount != 0:
		title += "  %s" % (("+%d" % amount) if amount > 0 else ("−%d" % absi(amount)))
	draw_string(UI.font_for_text("title_bold", title), Vector2(TEXT_LEFT, 20), title, HORIZONTAL_ALIGNMENT_LEFT, available, 10, accent)
	var body := String(entry.get("text", ""))
	var font := UI.font_for_text("body", body)
	if _fitted_width != available:
		_fitted_width = available
		_fitted_lines = _wrap_text(body, font, BODY_SIZE, available, BODY_LINES)
	var color := Color(UI.TEXT, 0.88)
	for index in _fitted_lines.size():
		draw_string(font, Vector2(TEXT_LEFT, 36.0 + index * BODY_LEADING), _fitted_lines[index], HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_SIZE, color)


func _draw_centered(text: String, baseline_center: Vector2, font_kind: String, font_size: int, color: Color, outline: int) -> void:
	var font := UI.font(font_kind)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := baseline_center - Vector2(width * 0.5, 0)
	if outline > 0:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color(0, 0, 0, 0.95))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Quebra por palavras em até `max_lines` linhas; o que não couber na última termina em "…".
static func _wrap_text(text: String, font: Font, font_size: int, width: float, max_lines: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var words := text.split(" ", false)
	var current := ""
	var index := 0
	while index < words.size():
		var candidate := words[index] if current.is_empty() else current + " " + words[index]
		if current.is_empty() or font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
			current = candidate
			index += 1
			continue
		if lines.size() == max_lines - 1:
			break
		lines.append(current)
		current = ""
	if index < words.size():
		current = _fit_text(current + " " + " ".join(words.slice(index)), font, font_size, width)
	if not current.is_empty():
		lines.append(current)
	return lines


static func _fit_text(text: String, font: Font, font_size: int, width: float) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
		return text
	var low := 0
	var high := text.length()
	while low < high:
		var mid := (low + high + 1) / 2
		if font.get_string_size(text.substr(0, mid) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
			low = mid
		else:
			high = mid - 1
	return text.substr(0, low).strip_edges() + "…"


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fitted_width = -1.0
