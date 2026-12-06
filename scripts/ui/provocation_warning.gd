class_name ProvocationWarning
extends Control
## An unobtrusive input-transparent warning, anchored to the actual intercepting creature.

const AMBER := Color("#ffb74a")
const PALE := Color("#fff0c0")
var target: Control
var creature_name := ""
var attack_decision := false
var _time := 0.0
var _elapsed := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 4


func configure(card_view: Control, card_name: String, choosing_attackers: bool) -> void:
	target = card_view
	creature_name = card_name
	attack_decision = choosing_attackers
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_elapsed += delta
	if _elapsed >= 0.04:
		_elapsed = 0.0
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion():
		return
	var relative := get_global_transform_with_canvas().affine_inverse() * target.get_global_transform_with_canvas()
	var corners := PackedVector2Array([
		relative * Vector2.ZERO,
		relative * Vector2(target.size.x, 0),
		relative * target.size,
		relative * Vector2(0, target.size.y),
		relative * Vector2.ZERO,
	])
	var pulse := 0.5 + 0.5 * sin(_time * 2.2)
	# The card itself already carries the amber bulwark aura (CardView._place_taunt_aura). The creature that
	# will actually intercept also gets four pale brackets just outside its corners, drawn along the card's
	# own edges so they follow its scale and tilt.
	var outset := 5.0
	var across: Vector2 = (corners[1] - corners[0])
	var down: Vector2 = (corners[3] - corners[0])
	var across_dir := across.normalized()
	var down_dir := down.normalized()
	var arm := minf(across.length(), down.length()) * 0.2
	var bracket_color := Color(PALE, 0.75 + 0.2 * pulse)
	var bracket_corners := [
		[corners[0], -across_dir, -down_dir],
		[corners[1], across_dir, -down_dir],
		[corners[2], across_dir, down_dir],
		[corners[3], -across_dir, down_dir],
	]
	for bracket: Array in bracket_corners:
		var corner: Vector2 = (bracket[0] as Vector2) + (bracket[1] as Vector2) * outset + (bracket[2] as Vector2) * outset
		var horizontal_end: Vector2 = corner - (bracket[1] as Vector2) * arm
		var vertical_end: Vector2 = corner - (bracket[2] as Vector2) * arm
		draw_polyline(PackedVector2Array([horizontal_end, corner, vertical_end]), bracket_color, 2.5, true)
	var center: Vector2 = (corners[0] + corners[2]) / 2.0
	var bottom := maxf(corners[2].y, corners[3].y)
	var marker_y := bottom + 9.0
	var point := Vector2(center.x, marker_y)
	draw_colored_polygon(PackedVector2Array([point + Vector2(0, -8), point + Vector2(8, 0), point + Vector2(0, 8), point + Vector2(-8, 0)]), Color(AMBER, 0.9))
	if not attack_decision:
		return
	# A stable, high-contrast banner at the divider stays visible throughout attacker selection.
	var width := minf(600.0, maxf(360.0, size.x - 80.0))
	var banner := Rect2((size.x - width) / 2.0, 365.0, width, 78.0)
	draw_style_box(UITheme.box(Color(0.10, 0.035, 0.025, 0.96), 8, Color(AMBER, 0.92), 2), banner)
	draw_rect(Rect2(banner.position + Vector2(0, 2), Vector2(5, banner.size.y - 4)), Color(AMBER, 0.9))
	draw_rect(Rect2(banner.end.x - 5, banner.position.y + 2, 5, banner.size.y - 4), Color(AMBER, 0.9))
	var title_font := UITheme.font("bold")
	var body_font := UITheme.font("body")
	draw_string(title_font, banner.position + Vector2(12, 29), "⚠  PROVOCAÇÃO ATIVA", HORIZONTAL_ALIGNMENT_CENTER, banner.size.x - 24, 24, PALE)
	draw_string(body_font, banner.position + Vector2(12, 55), creature_name + " intercepta seus ataques", HORIZONTAL_ALIGNMENT_CENTER, banner.size.x - 24, 19, Color("#ffe0ab"))
