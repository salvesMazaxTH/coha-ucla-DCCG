extends ColorRect
## UCLA 2 Rapidez sparks shader, attached independently of the field-card renderer.

const SparksShader := preload("res://scripts/ui/shaders/rapidez_sparks.gdshader")

var card: Control
var sparks_material: ShaderMaterial

func attach_to(card_view: Control) -> void:
	card = card_view
	name = "RapidezSparksOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	material = ShaderMaterial.new()
	sparks_material = material as ShaderMaterial
	sparks_material.shader = SparksShader
	sparks_material.set_shader_parameter("phase", randf() * 10.0)
	card.add_child(self)
	card.resized.connect(_fit_to_card)
	_fit_to_card()

func set_active(active: bool) -> void:
	visible = active
	if active:
		_fit_to_card()

func _fit_to_card() -> void:
	if not is_instance_valid(card) or sparks_material == null:
		return
	var margin := maxf(5.0, card.size.x * 0.075)
	position = Vector2(-margin, -margin)
	size = card.size + Vector2.ONE * margin * 2.0
	sparks_material.set_shader_parameter("rect_size", size)
	sparks_material.set_shader_parameter("margin", margin)
	sparks_material.set_shader_parameter("corner_radius", card.size.x * 0.083)
	sparks_material.set_shader_parameter("base_pixel", card.size.x / 120.0)
