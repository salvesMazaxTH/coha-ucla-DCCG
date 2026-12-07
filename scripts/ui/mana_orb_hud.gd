extends VBoxContainer
## Authoritative Momentum HUD. Keep the UCLA 3 glass orb artwork at a compact,
## uniform scale so ten orbs fit beside the Sanctuary on both desktop and phone.
const Orb := preload("res://scripts/ui/mana_orb.gd")
const MAX_PIPS_PER_ROW := 10
const ORB_SIDE := 19.0

func setup(sources: Array, temporary: int, battery: int, battery_cap: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 1)
	var row := GridContainer.new()
	row.columns = MAX_PIPS_PER_ROW
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", 1)
	row.add_theme_constant_override("v_separation", 2)
	add_child(row)
	var filled_count := 0
	for source in sources:
		var filled := bool(source)
		filled_count += int(filled)
		_add_orb(row, filled, false, "Orbe de Momentum cheio" if filled else "Orbe de Momentum vazio: enche no início do próximo turno")
	for _index in range(temporary):
		_add_orb(row, true, true, "Orbe de Momentum temporário cheio: desaparece no fim do turno")
	var count := Label.new()
	count.text = "%d/%d" % [filled_count, sources.size()]
	if temporary > 0:
		count.text += " +%d" % temporary
	count.add_theme_font_override("font", UITheme.font("heavy"))
	count.add_theme_font_size_override("font_size", 18)
	count.add_theme_color_override("font_color", UITheme.MOMENTUM)
	count.add_theme_color_override("font_shadow_color", Color("#0b0e1a"))
	count.add_theme_constant_override("shadow_offset_y", 1)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.mouse_filter = Control.MOUSE_FILTER_PASS
	count.tooltip_text = "Orbes de Momentum disponíveis / total; +N indica orbes de Momentum temporários disponíveis."
	add_child(count)
	var battery_meter := BatteryMeter.new()
	battery_meter.setup(battery, battery_cap)
	add_child(battery_meter)

func _add_orb(row: GridContainer, filled: bool, temporary: bool, tip: String) -> void:
	var token := Orb.new()
	token.custom_minimum_size = Vector2.ONE * ORB_SIDE
	token.filled = filled
	token.temporary = temporary
	token.tooltip_text = tip
	row.add_child(token)


## Independent charge for Rápido and Instantâneo, drawn as the old battery gauge.
class BatteryMeter extends Control:
	const BATTERY_COL := Color("#7fd0ff")
	var current := 0
	var capacity := 0

	func setup(value: int, maximum: int) -> void:
		current = value
		capacity = maximum
		custom_minimum_size = Vector2(165, 22)
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "Bateria: %d/%d. Gasta primeiro ao pagar feitiços e habilidades Rápidas ou Instantâneas." % [current, capacity]

	func _draw() -> void:
		var font := UITheme.font("heavy")
		draw_string(font, Vector2(0, 16), "BATERIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, BATTERY_COL)
		draw_string(font, Vector2(120, 16), "%d / %d" % [current, capacity], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, BATTERY_COL)
		var body := Rect2(64, 2, 44, 18)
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
