extends Control
## Summon VFX at a board slot: motes spiral into a point (preparation), a flash with a
## shockwave and a light column (impact), then embers drift up and fade (dissipation).
## Purely visual: the caller reveals the summoned card at `impact_time`.
const CHARGE := 0.38
const IMPACT := 0.34
const EMBERS := 0.42
const MOTES := 14
const EMBER_COUNT := 9

var center := Vector2.ZERO
var unit := 1.0 ## slot width / 80, so the effect scales with the board
var tint := Color("#7fe0b8")
var elapsed := 0.0
var duration := CHARGE + IMPACT + EMBERS
var impact_time := CHARGE

func setup(at: Vector2, slot_width: float, color: Color) -> Control:
	center = at
	unit = maxf(0.5, slot_width / 80.0)
	tint = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 115
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return self

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()
	if elapsed >= duration:
		queue_free()

func _glow(at: Vector2, radius: float, strength: float) -> void:
	for layer in range(4, 0, -1):
		draw_circle(at, radius * (1.0 + layer * 0.55), Color(tint, strength * 0.05))
	draw_circle(at, radius, Color(tint, strength * 0.75))
	draw_circle(at, radius * 0.45, Color(tint.lightened(0.8), strength))

func _draw() -> void:
	if elapsed < CHARGE:
		_draw_charge(elapsed / CHARGE)
	elif elapsed < CHARGE + IMPACT:
		_draw_impact((elapsed - CHARGE) / IMPACT)
	else:
		_draw_embers((elapsed - CHARGE - IMPACT) / EMBERS)

func _draw_charge(p: float) -> void:
	var ease_p := p * p
	# Rune circle closing in on the slot.
	var ring := lerpf(58.0, 14.0, ease_p) * unit
	draw_arc(center, ring, 0.0, TAU, 48, Color(tint.lightened(0.45), 0.15 + 0.6 * p), 1.5 * unit, true)
	draw_arc(center, ring * 0.72, elapsed * 5.0, elapsed * 5.0 + TAU * 0.6, 24, Color(tint, 0.5 * p), 2.0 * unit, true)
	# Motes spiralling inwards.
	for i in MOTES:
		var base := TAU * float(i) / MOTES
		var angle := base + p * 3.2 * (1.0 if i % 2 == 0 else -1.0)
		var radius := lerpf(70.0 + (i % 3) * 14.0, 4.0, ease_p) * unit
		var at := center + Vector2.from_angle(angle) * radius
		var trail := center + Vector2.from_angle(angle - 0.35 * (1.0 if i % 2 == 0 else -1.0)) * (radius + 9.0 * unit)
		draw_line(trail, at, Color(tint, 0.35 * p), 1.5 * unit, true)
		draw_circle(at, (1.6 + 1.2 * p) * unit, Color(tint.lightened(0.6), 0.35 + 0.65 * p))
	_glow(center, lerpf(2.0, 9.0, p) * unit, p)

func _draw_impact(p: float) -> void:
	var fade := pow(1.0 - p, 1.5)
	var reach := (1.0 - pow(1.0 - p, 3.0))
	# Light column rising from the slot.
	var column_width := lerpf(30.0, 8.0, p) * unit
	var column_top := center + Vector2(0.0, -(80.0 + 40.0 * reach) * unit)
	var column_bottom := center + Vector2(0.0, 22.0 * unit)
	draw_line(column_bottom, column_top, Color(tint, 0.16 * fade), column_width * 1.8, true)
	draw_line(column_bottom, column_top, Color(tint.lightened(0.55), 0.55 * fade), column_width * 0.6, true)
	# Flash and shockwave.
	_glow(center, lerpf(30.0, 8.0, p) * unit, fade)
	draw_arc(center, lerpf(10.0, 64.0, reach) * unit, 0.0, TAU, 56, Color(tint.lightened(0.55), 0.85 * fade), 3.0 * unit, true)
	draw_arc(center, lerpf(4.0, 42.0, reach) * unit, 0.0, TAU, 40, Color(tint, 0.5 * fade), 2.0 * unit, true)
	for i in 10:
		var dir := Vector2.from_angle(TAU * float(i) / 10.0 + 0.2)
		var near := lerpf(10.0, 38.0 + (i % 3) * 8.0, reach) * unit
		draw_line(center + dir * near, center + dir * (near + 14.0 * unit * fade), Color(tint.lightened(0.7), fade), 2.0 * unit, true)

func _draw_embers(p: float) -> void:
	var fade := 1.0 - p
	for i in EMBER_COUNT:
		var side := -1.0 if i % 2 == 0 else 1.0
		var spread := (12.0 + float(i) * 4.5) * side * unit
		var rise := (18.0 + float(i % 4) * 14.0) * p * unit + 10.0 * unit * p
		var at := center + Vector2(spread * (0.4 + 0.6 * p) + sin(elapsed * 9.0 + i) * 3.0 * unit, 14.0 * unit - rise)
		draw_circle(at, (2.2 - 1.2 * p) * unit, Color(tint.lightened(0.5), 0.8 * fade))
		draw_circle(at, 4.0 * unit, Color(tint, 0.16 * fade))
