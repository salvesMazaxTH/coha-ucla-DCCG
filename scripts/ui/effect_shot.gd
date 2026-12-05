extends Control
## Adapted from UCLA Card 2's FxShots: charged boon arc and fast damage comet.
# Cores dos projéteis de marcadores do UCLA Card 2.
const STATUS_COLORS := {
	"bleeding": Color("#e85d75"),
	"poison": Color("#b8e86b"),
	"burning": Color("#ff7043"),
	"frozen": Color("#4fc3ff"),
}

var origin := Vector2.ZERO
var destination := Vector2.ZERO
var boon := false
var tint := Color("#ff5a2e")
var elapsed := 0.0
var duration := 0.0
var charge := 0.0
var flight := 0.0

func setup(from: Vector2, to: Vector2, kind: String, summon_color: Color = Color("#ff6fe0")) -> Control:
	origin = from
	destination = to
	boon = kind in ["heal", "buff", "summon"]
	tint = Color("#5dff8a") if kind == "heal" else Color("#b6ff7a") if kind == "buff" else Color("#ff5a2e")
	tint = summon_color if kind == "summon" else STATUS_COLORS.get(kind, tint)
	charge = 0.16 if boon else 0.12
	flight = 0.32 if boon else 0.15
	duration = charge + flight + (0.08 if kind == "summon" else 0.30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 115
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return self

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()
	if elapsed >= duration:
		queue_free()

func _point(t: float) -> Vector2:
	var direction := destination - origin
	var bend := direction.orthogonal().normalized() * minf(direction.length() * (0.32 if boon else 0.06), 150.0 if boon else 28.0)
	var control := (origin + destination) * 0.5 + bend
	return origin.lerp(control, t).lerp(control.lerp(destination, t), t)

func _flare(at: Vector2, radius: float, strength: float) -> void:
	for layer in range(4, 0, -1):
		draw_circle(at, radius * (1.0 + layer * 0.6), Color(tint, strength * 0.045))
	draw_circle(at, radius, Color(tint, strength * 0.8))
	draw_circle(at, radius * 0.42, Color(tint.lightened(0.78), strength))

func _draw() -> void:
	if elapsed < charge:
		var p := elapsed / charge
		_flare(origin, lerpf(2.0, 8.0, p), p)
		draw_arc(origin, lerpf(30.0, 6.0, p), 0, TAU, 40, Color(tint.lightened(0.5), 0.7 * p), 2.0, true)
		return
	var u := (elapsed - charge) / flight
	if u < 1.0:
		var progress := clampf(u, 0.0, 1.0)
		var head := _point(progress)
		var start := maxf(0.0, progress - (0.22 if boon else 0.38))
		for segment in 10:
			var f := float(segment) / 10.0
			var a := _point(lerpf(start, progress, f))
			var b := _point(lerpf(start, progress, float(segment + 1) / 10.0))
			draw_line(a, b, Color(tint, f * 0.15), lerpf(2.0, 17.0, f), true)
			draw_line(a, b, Color(tint.lightened(0.55), f * 0.8), lerpf(1.0, 5.0, f), true)
		_flare(head, 8.0 if boon else 9.0, 1.0)
		for i in 5:
			var angle := float(i) * TAU / 5.0 + elapsed * 9.0
			var offset := Vector2.from_angle(angle) * (12.0 + sin(elapsed * 15.0 + i) * 3.0)
			draw_line(head + offset * 0.6, head + offset, Color(tint.lightened(0.45), 0.8), 1.5, true)
		return
	var impact := clampf((elapsed - charge - flight) / 0.30, 0.0, 1.0)
	var fade := pow(1.0 - impact, 1.6)
	_flare(destination, lerpf(15.0, 4.0, impact), fade)
	draw_arc(destination, lerpf(8.0, 38.0, impact), 0, TAU, 48, Color(tint.lightened(0.5), fade * 0.8), 2.5, true)
	for i in 8:
		var dir := Vector2.from_angle(TAU * float(i) / 8.0 + 0.25)
		var distance := lerpf(8.0, 42.0 + (i % 3) * 8.0, impact)
		draw_line(destination + dir * distance * 0.65, destination + dir * distance, Color(tint.lightened(0.6), fade), 2.2, true)
