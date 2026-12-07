extends Control
## Sofi's public prediction result. One procedural plate, one bounded tween;
## no persistent processing and the same silhouette on the reduced profile.

const PLATE := preload("res://scripts/ui/shaders/sofi_forecast_reveal.gdshader")
const SIZE := Vector2(540, 112)
const HIT_LEAD := 0.52
const MISS_LEAD := 0.37
const HIT_LIFETIME := 1.38
const MISS_LIFETIME := 1.82

func present(parent: Control, center: Vector2, entry: Dictionary, delay: float) -> void:
	name = "SofiForecastReveal"
	set_meta(&"sofi_result_plate", true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	position = center - SIZE * 0.5
	z_index = 42
	visible = false
	var hit := bool(entry.get("hit", false))
	var mat := ShaderMaterial.new()
	mat.shader = PLATE
	mat.set_shader_parameter("accent", Color("#d3b1ff") if hit else Color("#aaa5ba"))
	var surface := ColorRect.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.size = SIZE
	surface.material = mat
	add_child(surface)
	var choices := ["Morte de criatura", "Dano a um Líder", "Nenhum dos dois"]
	var pick := clampi(int(entry.get("option", 2)), 0, choices.size() - 1)
	var lettering := Control.new()
	lettering.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lettering.modulate.a = 0.0
	lettering.position.y = 4.0
	add_child(lettering)
	_label(lettering, "SOFI’AWIKGNOS", Vector2(122, 19), Vector2(260, 20), 15, Color("#d2b9ee"), "bold")
	_label(lettering, "Previsão certa" if hit else "Previsão errada", Vector2(120, 38), Vector2(260, 35), 30, Color("#fff1dc") if hit else Color("#e8e0f1"), "title_bold")
	_label(lettering, choices[pick], Vector2(122, 76), Vector2(260, 20), 16, Color("#c9bedb"), "body")
	_label(lettering, "+2" if hit else "—", Vector2(406, 24), Vector2(106, 48), 38, Color("#ffe1a1") if hit else Color("#aaa5ba"), "title_bold", HORIZONTAL_ALIGNMENT_CENTER)
	_label(lettering, "COMPRAS" if hit else "SEM COMPRA", Vector2(402, 71), Vector2(114, 22), 14, Color("#d7c2e5"), "bold", HORIZONTAL_ALIGNMENT_CENTER)
	parent.add_child(self)
	var life := create_tween()
	life.tween_interval(maxf(0.0, delay))
	life.tween_callback(func():
		# A duplicated forecast replaces the older visible plate, never stacks quads.
		for sibling in parent.get_children():
			if sibling != self and sibling.has_meta(&"sofi_result_plate") and sibling.visible:
				sibling.hide()
				sibling.queue_free()
		show())
	life.tween_method(func(value: float): mat.set_shader_parameter("reveal", value), 0.0, 1.0, 0.53)
	life.parallel().tween_property(lettering, "modulate:a", 1.0, 0.22).set_delay(0.11)
	life.parallel().tween_property(lettering, "position:y", 0.0, 0.25).set_delay(0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	life.tween_interval(lifetime(hit) - 0.53 - 0.26)
	life.tween_property(self, "modulate:a", 0.0, 0.26)
	life.tween_callback(queue_free)


static func lifetime(hit: bool) -> float:
	return HIT_LIFETIME if hit else MISS_LIFETIME


func _label(layer: Control, value: String, at: Vector2, bounds: Vector2, px: int, color: Color, face: String, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var line := Label.new()
	line.text = value
	line.position = at
	line.size = bounds
	line.horizontal_alignment = align
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_override("font", UITheme.font(face))
	line.add_theme_font_size_override("font_size", px)
	line.add_theme_color_override("font_color", color)
	layer.add_child(line)
