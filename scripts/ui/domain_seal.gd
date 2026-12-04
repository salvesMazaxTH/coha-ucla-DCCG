extends Control
## One domain seal: the same badge the cards carry below the cost orb, drawn on its own (filter chips, deck summary).
const Face = preload("res://scripts/ui/card_face.gd")
var domain := "neutra"

func setup(domain_id: String, badge_size: float) -> Control:
	domain = domain_id
	size = Vector2.ONE * badge_size
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self

func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.46
	Face.draw_domain_badge(self, size / 2.0, radius, [domain], radius / 10.5)
