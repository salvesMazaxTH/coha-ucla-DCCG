extends RefCounted
## UCLA 2 draw_from_deck motion, adapted to UCLA 3 card views.
const CardView := preload("res://scripts/game/field_card_view.gd")
const CardBack := preload("res://scripts/ui/card_back.gd")
const DRAW_FLIGHT_TIME := 0.62
const DRAW_ARC_HEIGHT := 90.0
const DRAW_TILT_DEGREES := -10.0

static func play(host: Control, origin: Vector2, destination: Vector2, card_size: Vector2, final_rotation: float, definition: Dictionary, reveal: bool, delay: float, arrived: Callable) -> Tween:
	var card := Control.new()
	card.size = card_size
	card.pivot_offset = card_size / 2
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 110
	card.visible = false
	host.add_child(card)
	var face := CardView.new()
	face.set_card(String(definition.get("name", "")), int(definition.get("cost", 0)), int(definition.get("power", 0)), true, "", false, "", "", false, true, String(definition.get("art", "")), definition)
	face.size = card_size
	face.custom_minimum_size = card_size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.hide()
	card.add_child(face)
	var back := CardBack.new()
	back.size = card_size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(back)
	var flight := host.create_tween()
	if delay > 0:
		flight.tween_interval(delay)
	flight.tween_callback(func(): card.show())
	flight.tween_method(func(progress: float):
		var eased := 1.0 - pow(1.0 - progress, 3.0)
		var center := origin.lerp(destination, eased)
		center.y -= DRAW_ARC_HEIGHT * 4.0 * eased * (1.0 - eased)
		card.position = center - card_size / 2
		card.rotation = lerp_angle(0.0, final_rotation, eased) + deg_to_rad(DRAW_TILT_DEGREES) * sin(PI * eased)
		var width := lerpf(54.0, card_size.x, eased)
		var turn := clampf((eased - 0.25) / 0.5, 0.0, 1.0) if reveal else 0.0
		face.visible = reveal and turn >= 0.5
		back.visible = not face.visible
		card.scale = Vector2.ONE * (width / card_size.x)
		card.scale.x *= maxf(0.04, absf(cos(PI * turn))),
		0.0, 1.0, DRAW_FLIGHT_TIME)
	flight.tween_callback(func(): arrived.call(); card.queue_free())
	return flight
