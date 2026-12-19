extends VBoxContainer
## Authoritative Momentum HUD. Keep the UCLA 3 glass orb artwork at a compact,
## uniform scale so ten orbs fit beside the Sanctuary on both desktop and phone.
const Orb := preload("res://scripts/ui/mana_orb.gd")
const MAX_PIPS_PER_ROW := 10
const MAX_INDIVIDUAL_ORBS := 12
const ORB_SIDE := 22.0
const ORB_GAP := 1
const FRAME_WIDTH := MAX_PIPS_PER_ROW * ORB_SIDE + (MAX_PIPS_PER_ROW - 1) * ORB_GAP
const FRAME_BLEED := Vector2(8, 6)

func setup(sources: Array, temporary: int, battery: int, battery_cap: int, nature_mana := 0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = FRAME_WIDTH
	sort_children.connect(queue_redraw)
	add_theme_constant_override("separation", 1)
	var row := GridContainer.new()
	row.columns = MAX_PIPS_PER_ROW
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", ORB_GAP)
	row.add_theme_constant_override("v_separation", 2)
	add_child(row)
	var filled_count := 0
	for source in sources:
		var filled := bool(source)
		filled_count += int(filled)
		_add_orb(row, filled, false, "Orbe de Momentum cheio" if filled else "Orbe de Momentum vazio: enche no início do próximo turno")
	if temporary > 1 and sources.size() + temporary > MAX_INDIVIDUAL_ORBS:
		_add_orb(row, true, true, "%d orbes de Momentum temporários: desaparecem no fim do turno." % temporary, temporary)
	else:
		for _index in range(temporary):
			_add_orb(row, true, true, "Orbe de Momentum temporário cheio: desaparece no fim do turno")
	var count := Label.new()
	count.text = "%d/%d" % [filled_count, sources.size()]
	if temporary > 0:
		count.text += " +%d" % temporary
	count.add_theme_font_override("font", UITheme.font("heavy"))
	count.add_theme_font_size_override("font_size", 23)
	count.add_theme_color_override("font_color", UITheme.MOMENTUM)
	count.add_theme_color_override("font_shadow_color", Color("#0b0e1a"))
	count.add_theme_constant_override("shadow_offset_y", 1)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	count.mouse_filter = Control.MOUSE_FILTER_PASS
	count.tooltip_text = "Orbes de Momentum disponíveis / total; +N indica orbes de Momentum temporários disponíveis."
	add_child(count)
	if nature_mana > 0:
		var badge := Label.new()
		badge.name = &"NaturezaTemporaria"
		badge.text = "+%d NAT" % nature_mana
		badge.position = Vector2(102, 2)
		badge.size = Vector2(59, 22)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_PASS
		badge.tooltip_text = "%d orbes de Momentum temporários, só para jogar criaturas de Natureza." % nature_mana
		badge.add_theme_font_override("font", UITheme.font("bold"))
		badge.add_theme_font_size_override("font_size", 14)
		badge.add_theme_color_override("font_color", Color("#b5efd0"))
		badge.add_theme_stylebox_override("normal", UITheme.box(Color("#133328"), 5, Color("#4e8c70"), 1))
		count.add_child(badge)
	var battery_meter := BatteryMeter.new()
	battery_meter.setup(battery, battery_cap)
	add_child(battery_meter)


## Framing is cached by the canvas; it only redraws when the container is laid out.
func _draw() -> void:
	if get_child_count() != 3 or size.y < 24.0:
		return
	var counter := get_child(1) as Label
	var battery := get_child(2) as Control
	var bounds := Rect2(-FRAME_BLEED, size + FRAME_BLEED * 2.0)
	var left := bounds.position.x
	var right := bounds.end.x
	var top := bounds.position.y
	var bottom := bounds.end.y
	var split := battery.position.y + 0.5

	# Black gasket, oblique gunmetal bevel and recessed enamel face.
	var shadow := bounds.grow(1.0)
	shadow.position.y += 2.0
	draw_colored_polygon(_shell(shadow), Color("#08090ed9"))
	var shell := _shell(bounds)
	draw_polygon(shell, PackedColorArray([
		Color("#746a51"), Color("#4c4b48"), Color("#38434b"), Color("#212c36"),
		Color("#394a57"), Color("#293039"), Color("#2a2a32"), Color("#524a3a"),
	]))

	var face := _shell(bounds.grow(-1.25))
	draw_polygon(face, PackedColorArray([
		Color("#292821"), Color("#242623"), Color("#242730"), Color("#151a23"),
		Color("#142331"), Color("#101720"), Color("#171a1f"), Color("#1c1d24"),
	]))
	var bay := Rect2(Vector2(left + 2, split + 1), Vector2(bounds.size.x - 4, bottom - split - 3))
	var bay_shape := PackedVector2Array([
		bay.position, Vector2(bay.end.x, bay.position.y), Vector2(bay.end.x, bay.end.y - 6),
		bay.end - Vector2(7, 0), Vector2(bay.position.x + 4, bay.end.y), Vector2(bay.position.x, bay.end.y - 4),
	])
	draw_polygon(bay_shape, PackedColorArray([
		Color("#111b23"), Color("#15252e"), Color("#192a36"),
		Color("#121e29"), Color("#0f171f"), Color("#101923"),
	]))
	draw_line(Vector2(left + 2, split - 0.5), Vector2(right - 2, split - 0.5), Color("#0a0c10"))
	draw_line(Vector2(left + 2, split + 0.5), Vector2(right - 2, split + 0.5), Color("#384650"))

	# Two short inlays denote the two resources; nothing competes with the orb highlights.
	draw_line(Vector2(left + 11, top + 0.5), Vector2(left + 48, top + 0.5), Color("#bba16b"), 1.0, true)
	draw_line(Vector2(left + 11, bottom - 0.5), Vector2(left + 45, bottom - 0.5), Color("#688997"), 1.0, true)
	# Short recessed vents balance the battery bay without posing as charge indicators.
	for vent in 3:
		var notch := Vector2(right - 17.0 - float(vent) * 5.0, bottom - 16.0)
		draw_line(notch, notch + Vector2(-4, 6), Color("#0b141c"), 1.4, true)
		draw_line(notch + Vector2(1, 1), notch + Vector2(-3, 7), Color("#31434f"), 0.8, true)
	var heading_font := UITheme.font("title")
	const HEADING := "MOMENTUM"
	const HEADING_SIZE := 11
	var title_width := heading_font.get_string_size(HEADING, HORIZONTAL_ALIGNMENT_LEFT, -1, HEADING_SIZE).x
	var title_y := floorf(counter.position.y + counter.size.y * 0.5 + (
		heading_font.get_ascent(HEADING_SIZE) - heading_font.get_descent(HEADING_SIZE)) * 0.5)
	draw_string(heading_font, Vector2(size.x - 1 - title_width, title_y), HEADING,
		HORIZONTAL_ALIGNMENT_LEFT, -1, HEADING_SIZE, Color("#c4b48d"))

static func _shell(r: Rect2) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([
		a + Vector2(8, 0), Vector2(b.x - 18, a.y), Vector2(b.x, a.y + 9),
		Vector2(b.x, b.y - 7), b - Vector2(8, 0), Vector2(a.x + 5, b.y),
		Vector2(a.x, b.y - 5), a + Vector2(0, 8),
	])

func _add_orb(row: GridContainer, filled: bool, temporary: bool, tip: String, stack_count := 1) -> void:
	var token := Orb.new()
	token.custom_minimum_size = Vector2.ONE * ORB_SIDE
	token.filled = filled
	token.temporary = temporary
	token.stack_count = stack_count
	token.tooltip_text = tip
	row.add_child(token)


## Independent charge for Rápido and Instantâneo, drawn as the old battery gauge.
class BatteryMeter extends Control:
	const BATTERY_COL := Color("#7fd0ff")
	var current := 0
	var capacity := 0
	var compact := false

	func setup(value: int, maximum: int) -> void:
		current = value
		capacity = maximum
		custom_minimum_size = Vector2(100 if compact else 165, 22)
		mouse_filter = Control.MOUSE_FILTER_PASS
		if compact:
			tooltip_text = "Bateria: %d/%d. Guarda orbes de Momentum que sobraram antes da recarga. Só paga feitiços." % [current, capacity]
		else:
			tooltip_text = "Bateria: %d/%d. Gasta primeiro ao pagar Equipar e feitiços e habilidades Rápidos ou Instantâneos." % [current, capacity]
		queue_redraw()

	func _draw() -> void:
		var font := UITheme.font("heavy")
		if not compact:
			draw_string(font, Vector2(0, 16), "BATERIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, BATTERY_COL)
		draw_string(font, Vector2(56 if compact else 120, 16), "%d / %d" % [current, capacity], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, BATTERY_COL)
		var body := Rect2(1 if compact else 64, 2, 44, 18)
		draw_rect(body, BATTERY_COL, false, 2.0)
		draw_rect(Rect2(body.end.x, body.position.y + body.size.y * 0.3, 4, body.size.y * 0.4), BATTERY_COL)
		if capacity <= 0:
			return
		const PAD := 4.0
		var gap := minf(3.0, (body.size.x - PAD * 2) / (capacity * 2.0))
		var cell_width := (body.size.x - PAD * 2 - gap * (capacity - 1)) / capacity
		for i in capacity:
			var cell := Rect2(body.position + Vector2(PAD + i * (cell_width + gap), PAD), Vector2(cell_width, body.size.y - PAD * 2))
			draw_rect(cell, BATTERY_COL if i < current else Color(BATTERY_COL, 0.15))
