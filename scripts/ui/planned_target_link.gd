extends Control
## Persistent "who is this planned spell aimed at" overlay for the Pilha. Each planned action that
## already has a target gets a fine violet tether from its Pilha card to the target, a numbered
## diamond seal at both ends (the number is the Pilha position, i.e. the resolution order) and
## targeting brackets that breathe around the target. It is deliberately the opposite of AimArrow
## (the yellow/red, thick, transient "aim now" arrow): thin, calm, and always there until resolution.
##
## Cost model: geometry is rebuilt only when a tracked rect moves (scroll, resize, re-render);
## the static layer (tether, seals) repaints only on rebuild / hover easing / reveal; the second
## layer (comets, brackets) repaints each frame, but only while at least one link exists.
##
## Usage: add as a child of the screen root, then `setup(links)` with entries
## {number:int, key:String, source:Control, target:Control, clip:Control (optional), fresh:bool}.
const UI := preload("res://scripts/ui/ui_theme.gd")

const INK := Color("#a98bff")
const CORE := Color("#f1ebff")
const VOID := Color("#140f24")
const REVEAL_TIME := 0.42
const SEAL_RADIUS := 11.0

class PulseLayer extends Control:
	var host: Control
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func _draw() -> void:
		if host != null:
			host.call("_draw_pulse", self)

var _links: Array = []
var _geo: Array = []
var _rects: Array = [] ## last seen [source, target, clip] global rects per link, to detect movement
var _pulse: PulseLayer
var _t := 0.0
var _hover := -1
var _active := true
var _base_dirty := true

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 8

func setup(links: Array) -> void:
	_links.clear()
	for entry in links:
		var link: Dictionary = entry.duplicate()
		link["reveal"] = 0.0 if bool(link.get("fresh", true)) else 1.0
		link["emph"] = 0.0
		link["phase"] = fmod(float(link.get("number", 1)) * 0.37, 1.0)
		_links.append(link)
	if _pulse == null:
		_pulse = PulseLayer.new()
		_pulse.host = self
		add_child(_pulse)
	_rects.clear()
	_geo.clear()
	_base_dirty = true
	set_process(not _links.is_empty() and _active)

## Main suppresses the overlay while a modal (graveyard) or the combat replay owns the board.
func set_active(value: bool) -> void:
	if _active == value:
		return
	_active = value
	visible = value
	set_process(value and not _links.is_empty())

func _process(delta: float) -> void:
	_t += delta
	var changed := _sync_geometry()
	_update_hover_and_reveal(delta)
	if changed or _base_dirty:
		_base_dirty = false
		queue_redraw()
	_pulse.queue_redraw()

func _sync_geometry() -> bool:
	var rects: Array = []
	for link in _links:
		rects.append(_rects_of(link))
	if rects == _rects and _geo.size() == _links.size():
		return false
	_rects = rects
	_rebuild()
	return true

func _rects_of(link: Dictionary) -> Array:
	var source: Control = link["source"]
	var target: Control = link["target"]
	var clip: Control = link.get("clip")
	return [
		source.get_global_rect() if is_instance_valid(source) else Rect2(),
		target.get_global_rect() if is_instance_valid(target) else Rect2(),
		clip.get_global_rect() if is_instance_valid(clip) else Rect2(),
	]

func _local_rect(global_rect: Rect2) -> Rect2:
	return Rect2(get_global_transform().affine_inverse() * global_rect.position, global_rect.size)

func _update_hover_and_reveal(delta: float) -> void:
	var pointer := get_global_mouse_position()
	var hovered := -1
	for index in range(_links.size()):
		var rects: Array = _rects[index] if index < _rects.size() else []
		if rects.size() == 3 and ((rects[0] as Rect2).has_point(pointer) or (rects[1] as Rect2).has_point(pointer)):
			hovered = index
			break
	_hover = hovered
	for index in range(_links.size()):
		var link: Dictionary = _links[index]
		var want := 1.0 if index == hovered else 0.0
		var emph := float(link["emph"])
		if absf(emph - want) > 0.002:
			link["emph"] = move_toward(emph, want, delta * 6.0)
			_base_dirty = true
		if float(link["reveal"]) < 1.0:
			link["reveal"] = minf(1.0, float(link["reveal"]) + delta / REVEAL_TIME)
			_base_dirty = true

## Curve + trimming + seal anchors for every link, in this node's local space.
func _rebuild() -> void:
	_geo.clear()
	var slot_of_target: Dictionary = {}
	for index in range(_links.size()):
		var link: Dictionary = _links[index]
		var rects: Array = _rects[index]
		var src_rect := _local_rect(rects[0])
		var tgt_rect := _local_rect(rects[1])
		var clip_rect := _local_rect(rects[2])
		var clipped := false
		var src := Vector2(src_rect.position.x, src_rect.position.y + src_rect.size.y / 2.0)
		if clip_rect.size.x > 0.0:
			if src.y < clip_rect.position.y or src.y > clip_rect.end.y:
				clipped = true
			src.y = clampf(src.y, clip_rect.position.y + 6.0, clip_rect.end.y - 6.0)
		var tgt := tgt_rect.get_center()
		var dist := src.distance_to(tgt)
		var samples := clampi(int(dist / 9.0), 24, 72)
		var out_pull := minf(150.0, 40.0 + dist * 0.28)
		var in_dir := (src - tgt).normalized()
		var c1 := src + Vector2(-out_pull, 0.0)
		var c2 := tgt + in_dir * minf(130.0, dist * 0.4)
		var pts := PackedVector2Array()
		for i in range(samples + 1):
			pts.append(_cubic(src, c1, c2, tgt, float(i) / float(samples)))
		var keep := tgt_rect.grow(8.0)
		while pts.size() > 2 and keep.has_point(pts[pts.size() - 1]):
			pts.remove_at(pts.size() - 1)
		var key := tgt_rect.position
		var slot := int(slot_of_target.get(key, 0))
		slot_of_target[key] = slot + 1
		_geo.append({
			"pts": pts,
			"src": src,
			"tgt_rect": tgt_rect,
			"clipped": clipped,
			"seal": Vector2(tgt_rect.end.x + 12.0 - slot * (SEAL_RADIUS * 2.0 + 3.0), maxf(tgt_rect.position.y - 12.0, SEAL_RADIUS + 2.0)),
		})

static func _cubic(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
	var ab := a.lerp(b, t)
	var bc := b.lerp(c, t)
	var cd := c.lerp(d, t)
	return ab.lerp(bc, t).lerp(bc.lerp(cd, t), t)

func _link_alpha(index: int) -> float:
	var link: Dictionary = _links[index]
	var dim := 1.0
	if _hover >= 0:
		dim = lerpf(0.38, 1.0, float(link["emph"]))
	if bool(_geo[index]["clipped"]):
		dim *= 0.45
	return dim

func _draw() -> void:
	for index in range(mini(_links.size(), _geo.size())):
		_draw_link(self, index)

func _draw_link(canvas: CanvasItem, index: int) -> void:
	var link: Dictionary = _links[index]
	var geo: Dictionary = _geo[index]
	var pts: PackedVector2Array = geo["pts"]
	if pts.size() < 2:
		return
	var emph := float(link["emph"])
	var reveal := 1.0 - pow(1.0 - float(link["reveal"]), 3.0)
	var alpha := _link_alpha(index)
	var count := clampi(int(ceil(reveal * pts.size())), 2, pts.size())
	var shown := pts.slice(0, count)
	canvas.draw_polyline(shown, Color(0.02, 0.01, 0.05, 0.55 * alpha), 5.6 + emph * 1.6, true)
	canvas.draw_polyline(shown, Color(INK, (0.2 + 0.18 * emph) * alpha), 4.0 + emph * 1.4, true)
	var last := shown.size() - 1
	for i in range(last):
		var f := float(i) / float(maxi(1, pts.size() - 1))
		var col := INK.lerp(CORE, 0.3 + 0.45 * emph)
		canvas.draw_line(shown[i], shown[i + 1], Color(col, alpha), lerpf(1.2, 2.5, f) + emph * 0.8, true)
	if count >= pts.size():
		_draw_terminus(canvas, pts, alpha, emph)
	_draw_seal(canvas, geo["src"], int(link["number"]), alpha * minf(1.0, reveal * 3.0), emph)
	_draw_seal(canvas, geo["seal"], int(link["number"]), alpha * reveal, emph)

func _draw_terminus(canvas: CanvasItem, pts: PackedVector2Array, alpha: float, emph: float) -> void:
	var tip := pts[pts.size() - 1]
	var dir := (tip - pts[pts.size() - 2]).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	var size := 6.5 + emph * 1.5
	var kite := PackedVector2Array([tip + dir * 2.0, tip - dir * size * 0.6 + nrm * size * 0.55, tip - dir * size * 1.5, tip - dir * size * 0.6 - nrm * size * 0.55])
	canvas.draw_colored_polygon(kite, Color(CORE, alpha))
	var outline := kite.duplicate()
	outline.append(kite[0])
	canvas.draw_polyline(outline, Color(INK, 0.9 * alpha), 1.2, true)

func _draw_seal(canvas: CanvasItem, center: Vector2, number: int, alpha: float, emph: float) -> void:
	if alpha <= 0.01:
		return
	var r := SEAL_RADIUS + emph * 1.5
	var diamond := _diamond(center, r)
	canvas.draw_polyline(_diamond(center, r + 3.0), Color(INK, 0.25 * alpha), 3.0, true)
	canvas.draw_colored_polygon(diamond.slice(0, 4), Color(VOID, 0.94 * alpha))
	canvas.draw_polyline(diamond, Color(INK, alpha), 1.7, true)
	canvas.draw_polyline(_diamond(center, r - 3.6), Color(INK, 0.35 * alpha), 1.0, true)
	var font := UI.font("title_bold")
	var size := 13
	var text := str(number)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
	canvas.draw_string_outline(font, center + Vector2(-width / 2.0, size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, 0.8 * alpha))
	canvas.draw_string(font, center + Vector2(-width / 2.0, size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(CORE, alpha))

## Closed outline (5 points); the first four are the polygon.
static func _diamond(center: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([center + Vector2(0, -r), center + Vector2(r, 0), center + Vector2(0, r), center + Vector2(-r, 0), center + Vector2(0, -r)])

## Per-frame layer: breathing brackets with a soft wash on the target, and comets travelling the tether.
func _draw_pulse(canvas: CanvasItem) -> void:
	for index in range(mini(_links.size(), _geo.size())):
		var link: Dictionary = _links[index]
		var geo: Dictionary = _geo[index]
		var emph := float(link["emph"])
		var reveal := 1.0 - pow(1.0 - float(link["reveal"]), 3.0)
		var alpha := _link_alpha(index) * reveal
		var phase := float(link["phase"])
		var rect: Rect2 = geo["tgt_rect"]
		canvas.draw_rect(rect, Color(INK, (0.05 + 0.09 * emph) * alpha), true)
		var gap := 6.0 + 1.6 * sin(_t * 2.4 + phase * TAU) + (1.0 - reveal) * 16.0
		_draw_brackets(canvas, rect.grow(gap), 10.0 + emph * 4.0, alpha, emph)
		if float(link["reveal"]) >= 1.0:
			_draw_comets(canvas, geo["pts"], phase, alpha, emph)

func _draw_brackets(canvas: CanvasItem, box: Rect2, length: float, alpha: float, emph: float) -> void:
	var corners := [
		[box.position, Vector2(1, 0), Vector2(0, 1)],
		[Vector2(box.end.x, box.position.y), Vector2(-1, 0), Vector2(0, 1)],
		[box.end, Vector2(-1, 0), Vector2(0, -1)],
		[Vector2(box.position.x, box.end.y), Vector2(1, 0), Vector2(0, -1)],
	]
	for corner in corners:
		var origin: Vector2 = corner[0]
		var a: Vector2 = origin + (corner[1] as Vector2) * length
		var b: Vector2 = origin + (corner[2] as Vector2) * length
		var elbow := PackedVector2Array([a, origin, b])
		canvas.draw_polyline(elbow, Color(0, 0, 0, 0.5 * alpha), 4.6, true)
		canvas.draw_polyline(elbow, Color(INK.lerp(CORE, 0.25 + 0.4 * emph), alpha), 2.2, true)
		canvas.draw_circle(origin, 1.8 + emph, Color(CORE, alpha))

func _draw_comets(canvas: CanvasItem, pts: PackedVector2Array, phase: float, alpha: float, emph: float) -> void:
	var last := pts.size() - 1
	if last < 2:
		return
	var speed := 0.3 + 0.25 * emph
	for bead in range(2):
		var head := fposmod(_t * speed + phase + bead * 0.5, 1.0)
		for k in range(9):
			var u := head - k * 0.011
			if u < 0.0:
				break
			var fade := 1.0 - float(k) / 9.0
			var at := _sample(pts, u * last)
			if k == 0:
				canvas.draw_circle(at, 7.5, Color(INK, 0.22 * alpha))
			canvas.draw_circle(at, lerpf(0.7, 3.1, fade), Color(CORE.lerp(INK, 1.0 - fade), fade * 0.95 * alpha))

static func _sample(pts: PackedVector2Array, at: float) -> Vector2:
	var i := clampi(int(at), 0, pts.size() - 2)
	return pts[i].lerp(pts[i + 1], clampf(at - i, 0.0, 1.0))
