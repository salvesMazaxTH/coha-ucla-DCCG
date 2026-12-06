extends Control
## Serene's one team charge. Two illuminated inlays count turns, not charges.

const MATERIAL := preload("res://scripts/ui/shaders/serene_ward.gdshader")
const INK := Color("#f6dfb4")
var until_turn := -1
var shown_turns := 0
var _plate: ColorRect
var _halo: ColorRect
var _label: Label
var _tween: Tween

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(258, 146)
	_halo = _surface(Rect2(39, -12, 166, 152), true)
	_plate = _surface(Rect2(-6, 87, 67, 44), false)
	_plate.pivot_offset = Vector2(18.5, 22)
	_label = Label.new()
	_label.text = "SERENE"
	_label.position = Vector2(29.5, 12)
	_label.add_theme_font_override("font", UITheme.font("heavy"))
	_label.add_theme_font_size_override("font_size", 9)
	_label.add_theme_color_override("font_color", INK)
	_label.mouse_filter = MOUSE_FILTER_IGNORE
	_plate.add_child(_label)
	_plate.mouse_filter = MOUSE_FILTER_PASS
	hide()

func _surface(rect: Rect2, is_halo: bool) -> ColorRect:
	var surface := ColorRect.new()
	surface.position = rect.position
	surface.size = rect.size
	surface.mouse_filter = MOUSE_FILTER_IGNORE
	var shader := ShaderMaterial.new()
	shader.shader = MATERIAL
	shader.set_shader_parameter("halo_layer", is_halo)
	surface.material = shader
	add_child(surface)
	return surface

func _uniform(key: String, value: float) -> void:
	_plate.material.set_shader_parameter(key, value)
	_halo.material.set_shader_parameter(key, value)

func _set_fade(value: float) -> void:
	_uniform("charge", value)
	_label.modulate.a = value

func _set_impulse(value: float) -> void:
	_uniform("impulse", value)

func _second(value: float) -> void:
	_plate.material.set_shader_parameter("second_turn", value)

func _apply(target_until: int, current_turn: int) -> int:
	until_turn = target_until
	shown_turns = clampi(target_until - current_turn + 1, 0, 2) if target_until >= 0 else 0
	_plate.tooltip_text = (
		"Proteção da Serene · 1 carga\nVale até o fim deste turno." if shown_turns == 1
		else "Proteção da Serene · 1 carga\nVale até o fim do próximo turno." if shown_turns > 1 else ""
	)
	return shown_turns

func sync(target_until: int, current_turn: int) -> void:
	var turns := clampi(target_until - current_turn + 1, 0, 2) if target_until >= 0 else 0
	if until_turn == target_until and shown_turns == turns:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_apply(target_until, current_turn)
	_plate.scale = Vector2.ONE
	_plate.rotation = 0.0
	_set_fade(1.0)
	_set_impulse(0.0)
	_second(1.0 if shown_turns == 2 else 0.0)
	visible = shown_turns > 0

func arm(target_until: int, current_turn: int) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_apply(target_until, current_turn)
	_second(1.0 if shown_turns == 2 else 0.0)
	_set_fade(0.05)
	_set_impulse(0.7)
	_plate.scale = Vector2(0.77, 0.88)
	_plate.rotation = -0.10
	show()
	_tween = create_tween().set_parallel()
	_tween.tween_method(_set_fade, 0.05, 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_impulse, 0.7, 0.0, 0.49).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_plate, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_plate, "rotation", 0.0, 0.31).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func advance(current_turn: int) -> void:
	if shown_turns <= 0:
		return
	if current_turn > until_turn:
		dismiss(false)
	elif shown_turns == 2 and current_turn == until_turn:
		_apply(until_turn, current_turn)
		var pip := create_tween()
		pip.tween_method(_second, 1.0, 0.0, 0.32).set_trans(Tween.TRANS_SINE)

func dismiss(spent: bool) -> void:
	if shown_turns <= 0:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_apply(-1, 0)
	_tween = create_tween().set_parallel()
	if spent:
		_tween.tween_method(_set_impulse, 1.0, 0.32, 0.31).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_plate, "scale", Vector2(1.12, 1.07), 0.29).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	else:
		_set_impulse(0.0)
		_tween.tween_property(_plate, "scale", Vector2(0.95, 0.98), 0.36).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_set_fade, 1.0, 0.0, 0.31 if spent else 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(hide)
