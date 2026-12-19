extends Control
## Drawing primitives copied from ucla-card2/scripts/ui/card_view.gd.
## UCLA 3 uses the champion extended-art layout for every card.
const UITheme = preload("res://scripts/ucla35/visual/theme.gd")
const LegacyPalette := preload("res://scripts/ui/ui_theme.gd")
const Rules = preload("res://scripts/ucla35/visual/card_visual_tags.gd")
const AbilityTags := preload("res://scripts/ucla35/visual/card_ability_tags.gd")
const BASE := Vector2(120, 170)
const SIGIL_COLOR := Color("#f4efe6") ## domain sigils are one flat off-white shape, never tinted or shaded
const MAX_SHOWN_DOMAINS := 4
## Badge fill per domain (UCLA Card 2's data/cards.json colours); the badge darkens the light ones.
const DOMAIN_COLORS := {
	"furia": "#e0572b", "fluxo": "#2f8fd6", "natureza": "#58b34a", "tormenta": "#9446f2",
	"trevas": "#44444c", "devocao": "#f6e7b0", "neutra": "#8a8985",
}
const FRAME_CORNER_MIN := 5.0
const FROST_DEEP := Color("#4fc3ff") ## saturated ice blue: what makes a frozen card readable across the table
const FROST_ICICLES := [[0.24, 11.0, 2.6], [0.34, 19.0, 3.2], [0.45, 9.0, 2.2], [0.56, 24.0, 3.6], [0.67, 13.0, 2.6], [0.77, 20.0, 3.2], [0.88, 10.0, 2.4]] ## hang from the top edge
const FROST_CRYSTALS := [[0.08, 16.0, 4.0], [0.21, 28.0, 5.0], [0.34, 13.0, 3.6], [0.5, 34.0, 5.6], [0.64, 17.0, 4.0], [0.78, 26.0, 5.0], [0.92, 15.0, 3.8]] ## stand on the bottom edge of the art
const FROST_GLINTS := [Vector2(0.3, 0.2), Vector2(0.74, 0.3), Vector2(0.52, 0.58), Vector2(0.18, 0.5), Vector2(0.84, 0.12), Vector2(0.62, 0.8)] ## twinkling stars
const FULL_ART_BORDER := 3.0 ## spell frames: tied to the hard-coded inner outline in _draw_spell_frame
const CREATURE_BORDER := 3.3 ## creature frame ring, 10% wider than before so the domain colour reads better
var _face_size := BASE
var _chamfer_frame := false
var _art_window := PackedVector2Array()
var _gem_layer: ChampionGemLayer = null
var _gem_trim := Color.WHITE
var _ability_tag_cache_key := ""
var _ability_tag_cache: Array[Dictionary] = []
## Congelado, ported from UCLA Card 2: frost_grow is how far the ice has crept over the card (0 to 1) and
## frost_burst the one-shot flash and shockwaves of the freezing moment (0 = idle).
var frost_grow := 1.0:
	set(value):
		if frost_grow != value:
			frost_grow = value
			queue_redraw()
## Contact shadow under the card (1 = resting on the table). A flying creature fades it out and casts a
## ground shadow of its own (field_card_view.gd).
var resting_shadow := 1.0:
	set(value):
		if resting_shadow != value:
			resting_shadow = value
			queue_redraw()
var frost_burst := 0.0:
	set(value):
		if frost_burst != value:
			frost_burst = value
			queue_redraw()

const STYLES := {
	"furia": {"top": "#cf4a20", "bot": "#4a120a", "trim": "#e0a862", "glow": "#ff8a3c"},
	"fluxo": {"top": "#2d7cc4", "bot": "#0b2448", "trim": "#c4dcec", "glow": "#5cc8ff"},
	"natureza": {"top": "#4a9a3c", "bot": "#12301a", "trim": "#c9d89a", "glow": "#8cf06a"},
	"tormenta": {"top": "#9446f2", "bot": "#1a0a4d", "trim": "#c9a2f8", "glow": "#c58cff"}, ## saturated storm violet fading into deep indigo, with a lighter tint of the badge violet (#9446f2) as trim so the thin outline reads violet too: the only vivid violet, so it never reads as the blue of Fluxo (periwinkle "vento" and the indigo card back are both paler / duller)
	"trevas": {"top": "#34343a", "bot": "#030304", "trim": "#7c7c85", "glow": "#8a8a96"}, ## near-black gradient, dark-grey trim
	"devocao": {"top": "#fffaee", "bot": "#b8a676", "trim": "#e6c25a", "glow": "#fff6c8"}, ## pearl white over champagne, gold trim: the only frame that stays light all the way down (mythic is saturated gold)
	"neutra": {"top": "#7b7a78", "bot": "#1f1f20", "trim": "#b49b72", "glow": "#dcd8d0"}, ## colourless dark grey with a bronze trim
	# Free hue for a future domain: periwinkle lilac, the only violet frame
	# "vento": {"top": "#c4bdf2", "bot": "#37336a", "trim": "#f2f0ff", "glow": "#cfc8ff"},
	"mythic": {"top": "#f8c565", "bot": "#74400c", "trim": "#ffe8b0", "glow": "#ffb23a"}, ## amber gold leaning toward the orange rarity gem, but only slightly: it must not read as Fúria to new players
	"back": {"top": "#2e2658", "bot": "#100c22", "trim": "#c9a24e", "glow": "#9d86ff"},
	"back_fonte": {"top": "#fdfbf4", "bot": "#c9c3b0", "trim": "#c9a24e", "glow": "#ffffff"}, ## the back of a Fonte: white, so it never gets mixed up with a main-deck card
}

const KEYWORD_BADGES := {
	"mobilidade": Color("#a8e5f3"),
	"provocacao": Color("#ffc66b"), "rompante": Color("#ff9c68"), "voo": Color("#bfe6ff"),
	"furtividade": Color("#cdb6ff"),
	"vigilancia": Color("#ffe39a"), "obsessao": Color("#ff7f6e"),
	"intimidacao": Color("#ffa24d"), "salvaguarda": Color("#9ff0d0"),
	"repulsao": Color("#8fc8ff"), "inerte": Color("#b5c0c8"),
	"roubo_de_vida": Color("#ff6f8f"),
	"toque_letal": Color("#d4e866"),
	"maestria": Color("#ffd76b"),
}

static func art_source_rect(texture_size: Vector2, window_size: Vector2, crop: Dictionary, default_x := 0.5, default_y := 0.0) -> Rect2:
	var fill_scale := maxf(window_size.x / texture_size.x, window_size.y / texture_size.y)
	var zoom := maxf(float(crop.get("zoom", 1.0)), 1.0)
	var region_size := window_size / (fill_scale * zoom)
	var spare_room := (texture_size - region_size).max(Vector2.ZERO)
	var focus := Vector2(clampf(float(crop.get("x", default_x)), 0.0, 1.0), clampf(float(crop.get("y", default_y)), 0.0, 1.0))
	return Rect2(spare_room * focus, region_size)

func _bright_border_style(style: Dictionary) -> Dictionary:
	var top := Color(style["top"])
	return {"top": top, "bot": top.lerp(Color(style["bot"]), 0.4)}

func _draw_full_art_shading(art: Rect2, s: float) -> void:
	var shade := Color(0.02, 0.015, 0.03)
	_window_vgrad(Rect2(art.position, Vector2(art.size.x, 30 * s)), Color(shade, 0.5), Color(shade, 0))
	_window_vgrad(Rect2(Vector2(art.position.x, 62 * s), Vector2(art.size.x, 50 * s)), Color(shade, 0), Color(shade, 0.6))
	_window_vgrad(Rect2(Vector2(art.position.x, 112 * s), Vector2(art.size.x, art.end.y - 112 * s)), Color(shade, 0.6), Color(shade, 0.9))

func _draw_full_art_name(card_name: String, card_size: Vector2, trim: Color) -> void:
	var pixel_scale := minf(card_size.x / BASE.x, card_size.y / BASE.y)
	var name_font := UITheme.font_for_text("title_bold", card_name)
	var font_size := _fit(name_font, card_name, 15.0 * pixel_scale, card_size.x - 14 * pixel_scale)
	var center_x := card_size.x / 2
	var name_y := 117.0 * card_size.y / BASE.y
	_text(name_font, card_name, Vector2(center_x, name_y + 1.8 * pixel_scale), font_size, Color(0, 0, 0, 0.6)) # drop shadow
	_text(name_font, card_name, Vector2(center_x, name_y), font_size, Color("#fff4dc"))
	var rule_y := 122.0 * card_size.y / BASE.y
	var half_length := 36.0 * pixel_scale
	var thickness := 0.5 * pixel_scale
	var rule_color := Color(trim.lightened(0.3), 0.9)
	var faded := Color(rule_color, 0.0)
	for direction in [-1.0, 1.0]:
		var outer_x: float = center_x + direction * half_length
		draw_polygon(PackedVector2Array([Vector2(outer_x, rule_y - thickness), Vector2(center_x, rule_y - thickness),
			Vector2(center_x, rule_y + thickness), Vector2(outer_x, rule_y + thickness)]), PackedColorArray([faded, rule_color, rule_color, faded]))
	_diamond(Vector2(center_x, rule_y), 2.2 * pixel_scale, rule_color)

## A cut metal frame and an engraved casting seal give spells their own silhouette.
func _spell_outline(inset: float) -> PackedVector2Array:
	var left := inset
	var right := BASE.x - inset
	var top := inset
	var bottom := BASE.y - inset
	return PackedVector2Array([
		Vector2(left + 14, top), Vector2(right - 14, top),
		Vector2(right, top + 14), Vector2(right, bottom - 18),
		Vector2(right - 13, bottom), Vector2(left + 13, bottom),
		Vector2(left, bottom - 18), Vector2(left, top + 14),
	])

func _draw_spell_frame(trim: Color) -> void:
	var ink := Color("#100e18")
	var steel := trim.lerp(Color("#b6c4d1"), 0.42)
	var outer := _spell_outline(0.0)
	var inner := _spell_outline(3.0)
	draw_colored_polygon(outer, Color("#09090f"))
	draw_colored_polygon(inner, ink)
	draw_polyline(outer + PackedVector2Array([outer[0]]), Color(steel.darkened(0.25), 0.9), 1.5, true)
	# Four narrow facets read as an engraved metal bevel, not a rectangular border.
	for side in [-1.0, 1.0]:
		var x: float = 60.0 + side * 57.0
		draw_line(Vector2(x, 17), Vector2(x, 148), Color(steel, 0.45), 0.7, true)
		draw_line(Vector2(x - side * 1.2, 25), Vector2(x - side * 1.2, 139), Color(0.02, 0.02, 0.04, 0.8), 0.7, true)
		draw_line(Vector2(60 + side * 47, 5), Vector2(60 + side * 54, 12), Color(steel.lightened(0.35), 0.8), 0.8, true)
		draw_line(Vector2(60 + side * 47, 165), Vector2(60 + side * 54, 156), Color(steel, 0.6), 0.8, true)

func _draw_spell_seal(trim: Color) -> void:
	var center := Vector2(60, 143)
	var light := trim.lerp(Color("#c2d8ef"), 0.68)
	# A quiet circular diagram set into the shaded lower art, with a slit of light.
	for radius in [16.0, 13.0]:
		draw_arc(center, radius, 0.18, PI - 0.18, 36, Color(light, 0.46), 0.65, true)
		draw_arc(center, radius, PI + 0.18, TAU - 0.18, 36, Color(light, 0.46), 0.65, true)
	for side in [-1.0, 1.0]:
		draw_line(center + Vector2(side * 19, 0), center + Vector2(side * 10, 0), Color(light, 0.7), 0.7, true)
		draw_line(center + Vector2(side * 23, 0), center + Vector2(side * 21, 0), Color(light, 0.45), 0.7, true)
	var mark := PackedVector2Array([center + Vector2(0, -9), center + Vector2(6, 0), center + Vector2(0, 9), center + Vector2(-6, 0)])
	draw_colored_polygon(mark, Color("#101724"))
	draw_polyline(mark + PackedVector2Array([mark[0]]), Color(light, 0.95), 0.9, true)
	draw_line(center + Vector2(0, -6), center + Vector2(0, 6), Color(light.lightened(0.35), 0.75), 0.65, true)

## Crossed blades identify creature Power; the dark medallion keeps its value legible.
static func draw_power_badge(canvas: CanvasItem, c: Vector2, r: float, value: int, value_color: Color = Color.WHITE) -> void:
	for direction in [-1.0, 1.0]:
		var axis := Vector2(direction, -1).normalized()
		var side := Vector2(-axis.y, axis.x)
		var tip := c + axis * r * 1.30
		var base := c - axis * r * 0.86
		var blade := PackedVector2Array([tip, c + axis * r * 0.83 + side * r * 0.17, base + side * r * 0.17, base - side * r * 0.17, c + axis * r * 0.83 - side * r * 0.17])
		canvas.draw_colored_polygon(blade, Color("#15101b"))
		var steel := PackedVector2Array([tip - axis * r * 0.08, c + axis * r * 0.79 + side * r * 0.10, base + side * r * 0.10, base - side * r * 0.10, c + axis * r * 0.79 - side * r * 0.10])
		canvas.draw_colored_polygon(steel, Color("#b9c4c9"))
		canvas.draw_line(tip - axis * r * 0.12, base, Color("#f5e8c7"), maxf(0.6, r * 0.045), true)
		var guard := c - axis * r * 0.70
		canvas.draw_line(guard - side * r * 0.32, guard + side * r * 0.32, UITheme.GOLD_DARK, r * 0.19, true)
		canvas.draw_line(guard - side * r * 0.27, guard + side * r * 0.27, UITheme.GOLD_LIGHT, r * 0.07, true)
	canvas.draw_circle(c + Vector2(0, r * 0.08), r * 0.84, Color(0, 0, 0, 0.8))
	canvas.draw_circle(c, r * 0.79, UITheme.GOLD_DARK)
	canvas.draw_circle(c, r * 0.69, Color("#391d1c"))
	canvas.draw_circle(c + Vector2(0, -r * 0.13), r * 0.54, Color("#743e2a"))
	canvas.draw_arc(c, r * 0.72, 0, TAU, 32, UITheme.GOLD_LIGHT, maxf(0.8, r * 0.07), true)
	var font := UITheme.font("heavy")
	var text := str(value)
	var font_size := int(r * 1.28)
	while font_size > int(r * 0.65) and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > r * 1.25:
		font_size -= 1
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := c + Vector2(-width / 2.0, font_size * 0.34)
	canvas.draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(2, int(r * 0.18)), Color(0, 0, 0, 0.95))
	canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, value_color)

static func draw_gem(canvas: CanvasItem, kind: String, c: Vector2, r: float, col: Color, t: String, tcol: Color, s: float, outline_width := -1) -> void:
	var pts := _shape(kind, c, r)
	var shadow_pts := _grow(pts, c, 1.18)
	for i in shadow_pts.size():
		shadow_pts[i] += Vector2(0, 2 * s)
	canvas.draw_colored_polygon(shadow_pts, Color(0, 0, 0, 0.55))
	canvas.draw_colored_polygon(_grow(pts, c, 1.16), UITheme.GOLD_DARK.darkened(0.3))
	canvas.draw_colored_polygon(_grow(pts, c, 1.1), UITheme.GOLD)
	canvas.draw_colored_polygon(pts, col.darkened(0.35))
	canvas.draw_colored_polygon(_grow(pts, c - Vector2(0, r * 0.1), 0.86), col)
	canvas.draw_colored_polygon(_grow(pts, c - Vector2(0, r * 0.55), 0.5), Color(col.lightened(0.5), 0.45))
	canvas.draw_circle(c + Vector2(-r * 0.32, -r * 0.42), r * 0.14, Color(1, 1, 1, 0.55))
	var rim := _grow(pts, c, 1.1)
	canvas.draw_polyline(rim + PackedVector2Array([rim[0]]), Color(UITheme.GOLD_LIGHT, 0.7), 0.9 * s, true)
	var f := UITheme.font("heavy")
	var fs := r * 1.3
	var outline: int = outline_width if outline_width >= 0 else maxi(3, int(fs / 4))
	var baseline_y := c.y + fs * 0.34 - (r * 0.1 if kind == "shield" else 0.0)
	if t == "*":
		# The font's asterisk hangs high on the line and is small (a digit is ~0.52 em tall, the star ~0.37 em, its
		# middle ~0.57 em above the baseline versus ~0.255 em for a digit): bigger, and dropped so its middle
		# lands where the middle of a digit would.
		const STAR_SCALE := 1.4
		const STAR_MIDDLE_ABOVE_BASELINE := 0.567 # em, measured on AlegreyaSans-ExtraBold
		const DIGIT_MIDDLE_ABOVE_BASELINE := 0.255
		var star_fs := fs * STAR_SCALE
		var star_w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(star_fs)).x
		var digit_middle_y := baseline_y - fs * DIGIT_MIDDLE_ABOVE_BASELINE
		var star_pos := Vector2(c.x - star_w / 2, digit_middle_y + star_fs * STAR_MIDDLE_ABOVE_BASELINE)
		canvas.draw_string_outline(f, star_pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(star_fs), outline, Color(0, 0, 0, 0.9))
		canvas.draw_string(f, star_pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(star_fs), tcol)
		return
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	var pos := Vector2(c.x - w / 2, baseline_y)
	canvas.draw_string_outline(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), outline, Color(0, 0, 0, 0.9))
	canvas.draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), tcol)

static func _shape(kind: String, c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match kind:
		"diamond":
			for p in [[0, -1.08], [1.0, 0], [0, 1.08], [-1.0, 0]]:
				pts.append(c + Vector2(p[0], p[1]) * r)
		"shield":
			for p in [[-0.9, -0.88], [0.9, -0.88], [0.92, 0.08], [0, 1.02], [-0.92, 0.08]]:
				pts.append(c + Vector2(p[0], p[1]) * r)
		"hexagon": # point up
			for i in 6:
				pts.append(c + Vector2.from_angle(-PI / 2.0 + i * TAU / 6.0) * r)
		_:
			for i in 28:
				var a := i * TAU / 28
				pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

## Domain seal (UCLA Card 2's essence badge): metal bezel, flat body in the domain colour (two domains split on a
## diagonal, three or more in pie slices) and each domain's flat sigil. No domain draws the neutral seal.
static func draw_domain_badge(canvas: CanvasItem, c: Vector2, r: float, domains: Array, s: float) -> void:
	var shown: Array = domains.slice(0, MAX_SHOWN_DOMAINS)
	if shown.is_empty():
		shown = ["neutra"]
	var disc := _shape("circle", c, r)
	var shadow := _grow(disc, c, 1.18)
	for i in shadow.size():
		shadow[i] += Vector2(0, 2 * s)
	canvas.draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
	canvas.draw_colored_polygon(_grow(disc, c, 1.16), UITheme.GOLD_DARK.darkened(0.3))
	canvas.draw_colored_polygon(_grow(disc, c, 1.1), UITheme.GOLD)
	var slices: Array = [PackedVector2Array()] ## one clip area per domain; an empty one means the whole disc
	var slice_centers: Array = [c]
	var slice_sigil_radius := r * 0.62
	if shown.size() == 2:
		slices = [
			PackedVector2Array([c + Vector2(-2, -2) * r, c + Vector2(0.7, -2) * r, c + Vector2(-0.7, 2) * r, c + Vector2(-2, 2) * r]),
			PackedVector2Array([c + Vector2(0.7, -2) * r, c + Vector2(2, -2) * r, c + Vector2(2, 2) * r, c + Vector2(-0.7, 2) * r])]
		slice_centers = [c + Vector2(-0.38, 0) * r, c + Vector2(0.38, 0) * r]
		slice_sigil_radius = r * 0.4
	elif shown.size() > 2:
		slices = []
		slice_centers = []
		slice_sigil_radius = r * (0.3 if shown.size() == 3 else 0.26)
		var slice_angle := TAU / shown.size()
		for k in shown.size():
			var start_angle := -PI / 2.0 + slice_angle * k
			var middle_angle := start_angle + slice_angle / 2.0
			slices.append(PackedVector2Array([c, c + Vector2.from_angle(start_angle) * 2.5 * r,
				c + Vector2.from_angle(middle_angle) * 2.5 * r, c + Vector2.from_angle(start_angle + slice_angle) * 2.5 * r]))
			slice_centers.append(c + Vector2.from_angle(middle_angle) * r * (0.5 if shown.size() == 3 else 0.52))
	for k in shown.size():
		var kind := String(shown[k])
		var col := Color("#232328") if kind == "trevas" else Color(String(DOMAIN_COLORS.get(kind, DOMAIN_COLORS["neutra"])))
		var disc_color := Color("#D0B974") if kind == "devocao" else (col.darkened(0.5) if col.get_luminance() > 0.35 else col) # Devoção keeps its pearl-amber badge fill
		_fill_clipped(canvas, disc, slices[k], disc_color) # flat colour: no gradient, no highlight
		_draw_flat_sigil(canvas, kind, slice_centers[k], slice_sigil_radius)
	var seam_color := Color(UITheme.GOLD_LIGHT, 0.8)
	if shown.size() == 2:
		canvas.draw_line(c + Vector2(0.35, -1) * r, c + Vector2(-0.35, 1) * r, seam_color, 1.0 * s, true)
	elif shown.size() > 2:
		for k in shown.size():
			var seam_angle := -PI / 2.0 + TAU / shown.size() * k
			canvas.draw_line(c, c + Vector2.from_angle(seam_angle) * r, seam_color, 1.0 * s, true)
	var rim := _grow(disc, c, 1.1)
	canvas.draw_polyline(rim + PackedVector2Array([rim[0]]), Color(UITheme.GOLD_LIGHT, 0.7), 0.9 * s, true)

## A domain's symbol as one flat SIGIL_COLOR shape: it only says "this domain" and is not literal
## (Fúria is claw marks, not fire).
static func _draw_flat_sigil(canvas: CanvasItem, kind: String, c: Vector2, r: float) -> void:
	if kind == "trevas":
		_skull(canvas, c, r * 1.15)
	elif kind == "furia":
		# three claw slashes, each a triangle that tapers to a point at the bottom-left
		for i in 3:
			var shift := (i - 1) * 0.42 - 0.11
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(shift + 0.3, -1) * r, c + Vector2(shift + 0.62, -1) * r,
					c + Vector2(shift - 0.4, 0.95) * r]), SIGIL_COLOR)
	else:
		canvas.draw_colored_polygon(_domain_sigil(kind, c, r), SIGIL_COLOR)

## Trevas sigil: a flat skull (cranium, jaw, dark sockets, nose and teeth gaps).
static func _skull(canvas: CanvasItem, c: Vector2, r: float) -> void:
	var hollow := Color("#050506")
	canvas.draw_circle(c + Vector2(0, -r * 0.22), r * 0.62, SIGIL_COLOR)
	canvas.draw_rect(Rect2(c + Vector2(-r * 0.34, r * 0.18), Vector2(r * 0.68, r * 0.52)), SIGIL_COLOR)
	for i in 3: # teeth gaps
		var tx := c.x - r * 0.12 + i * r * 0.12
		canvas.draw_line(Vector2(tx, c.y + r * 0.46), Vector2(tx, c.y + r * 0.7), hollow, maxf(r * 0.05, 1.0))
	for side in [-1.0, 1.0]:
		canvas.draw_circle(c + Vector2(side * r * 0.27, -r * 0.14), r * 0.19, hollow)
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.02), c + Vector2(-r * 0.08, r * 0.2), c + Vector2(r * 0.08, r * 0.2)]), hollow)

static func _domain_sigil(kind: String, c: Vector2, r: float) -> PackedVector2Array:
	var n: Array
	match kind:
		"fluxo": # water drop
			var out := PackedVector2Array([c + Vector2(0, -r)])
			for i in 13:
				var a := deg_to_rad(-30 + i * 20)
				out.append(c + Vector2(0, r * 0.25) + Vector2(cos(a), sin(a)) * r * 0.62)
			return out
		"tormenta": # lightning bolt
			n = [[0.2, -1], [-0.55, 0.12], [-0.05, 0.12], [-0.25, 1], [0.6, -0.2], [0.08, -0.2], [0.5, -1]]
		"natureza": # leaf
			n = [[0, -1], [0.55, -0.45], [0.7, 0.15], [0.3, 0.7], [0.04, 0.58], [0.04, 1], [-0.04, 1], [-0.04, 0.58], [-0.3, 0.7], [-0.7, 0.15], [-0.55, -0.45]]
		"devocao": # four-point radiant star
			n = [[0, -1], [0.18, -0.38], [0.7, -0.7], [0.38, -0.18], [1, 0], [0.38, 0.18], [0.7, 0.7], [0.18, 0.38], [0, 1], [-0.18, 0.38], [-0.7, 0.7], [-0.38, 0.18], [-1, 0], [-0.38, -0.18], [-0.7, -0.7], [-0.18, -0.38]]
		_:
			n = [[0, -1], [0.22, -0.22], [1, 0], [0.22, 0.22], [0, 1], [-0.22, 0.22], [-1, 0], [-0.22, -0.22]]
	var pts := PackedVector2Array()
	for p in n:
		pts.append(c + Vector2(p[0], p[1]) * r)
	return pts

# ---------------------------------------------------------------- helpers

func _rrect_pts(r: Rect2, rad: float) -> PackedVector2Array:
	rad = min(rad, min(r.size.x, r.size.y) / 2)
	var pts := PackedVector2Array()
	if _chamfer_frame and rad >= FRAME_CORNER_MIN * _face_size.x / BASE.x:
		# never cut past the middle of a side, or the outline crosses itself
		var cut := minf(rad * 2.0, min(r.size.x, r.size.y) / 2)
		pts.append_array([Vector2(r.position.x + cut, r.position.y), Vector2(r.end.x - cut, r.position.y),
			Vector2(r.end.x, r.position.y + cut), Vector2(r.end.x, r.end.y - cut),
			Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y),
			Vector2(r.position.x, r.end.y - cut), Vector2(r.position.x, r.position.y + cut)])
		return pts
	var corners := [[r.position + Vector2(rad, rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5],
		[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5]]
	for cn in corners:
		for i in 6:
			var a: float = cn[1] + PI / 2 * i / 5.0
			var point: Vector2 = cn[0] + Vector2(cos(a), sin(a)) * rad
			# a fully rounded pill makes neighbouring corners meet at the same point; repeated
			# points make the polygon impossible to fill (triangulation fails), so skip them
			if pts.is_empty() or not point.is_equal_approx(pts[pts.size() - 1]):
				pts.append(point)
	if pts.size() > 1 and pts[0].is_equal_approx(pts[pts.size() - 1]):
		pts.remove_at(pts.size() - 1)
	return pts

func _rrect_fill(r: Rect2, rad: float, col: Color) -> void:
	draw_colored_polygon(_rrect_pts(r, rad), col)

func _rrect_line(r: Rect2, rad: float, col: Color, w: float) -> void:
	var pts := _rrect_pts(r, rad)
	pts.append(pts[0])
	draw_polyline(pts, col, w, true)

func _rrect_grad(r: Rect2, rad: float, top: Color, bot: Color) -> void:
	var pts := _rrect_pts(r, rad)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bot, clamp((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
	draw_polygon(pts, cols)

func _window_vgrad(band: Rect2, top: Color, bot: Color) -> void:
	var band_pts := PackedVector2Array([band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)])
	for poly in Geometry2D.intersect_polygons(band_pts, _art_window):
		var cols := PackedColorArray()
		for p in poly:
			cols.append(top.lerp(bot, clamp((p.y - band.position.y) / band.size.y, 0.0, 1.0)))
		draw_polygon(poly, cols)

func _diamond(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)]), col)

static func _grow(pts: PackedVector2Array, c: Vector2, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p - c) * k)
	return out

func _fit(font: Font, t: String, fs: float, max_w: float) -> float:
	var fit_size := int(fs)
	while fit_size > 7 and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fit_size).x > max_w:
		fit_size -= 1
	return float(fit_size)

func _snap(p: Vector2) -> Vector2:
	return p.round()

func _text(font: Font, t: String, center: Vector2, fs: float, col: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	var pos := _snap(Vector2(center.x - w / 2, center.y))
	draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), max(2, int(fs / 5)), Color(0, 0, 0, 0.85))
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), col)

func _wrap_words(font: Font, t: String, fs: int, max_w: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var cur := ""
	for w in t.split(" ", false):
		var trial: String = w if cur == "" else cur + " " + w
		if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
			lines.append(cur)
			cur = w
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	return lines

## Both upper corners compare the displayed stat against the printed card.
## Marked damage takes precedence over a Power increase.
static func corner_stat_color(current: int, printed: int, has_damage := false, lower_is_better := false) -> Color:
	if has_damage:
		return Color("#ff625b")
	if current == printed:
		return Color.WHITE
	var favorable := current < printed if lower_is_better else current > printed
	return Color("#69ed8a") if favorable else Color("#ff625b")

## Shared by the full face in a match and the native deck builder.
static func draw_full_face_stats(canvas: CanvasItem, face_size: Vector2, cost: int, printed_cost: int, show_power: bool, power: int, printed_power: int, damage_marked := 0) -> void:
	var stretch := face_size / BASE
	var badge_scale := minf(stretch.x, stretch.y)
	draw_gem(canvas, "orb", Vector2(14, 14) * stretch, 13 * badge_scale, LegacyPalette.MOMENTUM, str(cost), corner_stat_color(cost, printed_cost, false, true), badge_scale)
	if show_power:
		draw_power_badge(canvas, Vector2(106, 14) * stretch, 13.65 * badge_scale, power, corner_stat_color(power, printed_power, damage_marked > 0))

func draw_card_face(texture: Texture2D, title: String, cost: int, power: int, _rules: String, definition: Dictionary, _show_name: bool, _status: String, damage_marked: int = 0) -> void:
	# The original renderer uses a 120 x 170 canvas. Scale it to the slot.
	var sx := size.x / BASE.x
	var sy := size.y / BASE.y
	draw_set_transform(Vector2.ZERO, 0, Vector2(sx, sy))
	_face_size = BASE
	var domains := Rules.card_domains(definition)
	var domain: String = domains[0] if not domains.is_empty() else "neutra"
	var style: Dictionary = STYLES.get(domain, STYLES["neutra"])
	var trim := Color(style["trim"])
	var border := _bright_border_style(style)
	var is_spell := String(definition.get("type", "")) == "spell"
	var board_power_only := bool(definition.get("board_power_only", false)) and not is_spell
	var r := Rect2(Vector2.ZERO, BASE)
	for i in 5:
		var shadow := r.grow(i * 2.2 + 1)
		shadow.position.y += 4
		_rrect_fill(shadow, 10 + i * 2, Color(0, 0, 0, 0.11 * resting_shadow))
	if is_spell:
		_draw_spell_frame(trim)
	else:
		_rrect_grad(r, 10, Color(border["top"]), Color(border["bot"]))
		if domains.size() > 1:
			var second_style: Dictionary = _bright_border_style(STYLES.get(domains[1], STYLES["neutra"]))
			var right_half := PackedVector2Array([Vector2(60, 0), Vector2(120, 0), Vector2(120, 170), Vector2(60, 170)])
			for half in Geometry2D.intersect_polygons(_rrect_pts(r, 10), right_half):
				var colors := PackedColorArray()
				for point in half:
					colors.append(Color(second_style["top"]).lerp(Color(second_style["bot"]), point.y / BASE.y))
				draw_polygon(half, colors)
		_rrect_line(r.grow(-0.5), 10, Color("#07060a"), 1.6)
		draw_line(Vector2(10, 1.6), Vector2(110, 1.6), Color(1, 1, 1, 0.3), 1)
	var border_width := FULL_ART_BORDER if is_spell else CREATURE_BORDER
	var art := r.grow(-border_width)
	_art_window = _spell_outline(border_width) if is_spell else _rrect_pts(art, 10.0 - border_width)
	var ts := texture.get_size()
	var source := art_source_rect(ts, art.size, definition.get("art_crop", {}))
	var k := art.size.x / source.size.x
	var uvs := PackedVector2Array()
	for p in _art_window:
		uvs.append((source.position + (p - art.position) / k) / ts)
	# Extra readiness tint only affects the portrait; keep the Power badge readable.
	var art_brightness := float(definition.get("board_art_brightness", 1.0)) if board_power_only else 1.0
	draw_polygon(_art_window, PackedColorArray([Color(art_brightness, art_brightness, art_brightness, 1.0)]), uvs, texture)
	if not board_power_only:
		_draw_full_art_shading(art, 1)
	var outline := Geometry2D.offset_polygon(_art_window, 0.5)[0]
	draw_polyline(outline + PackedVector2Array([outline[0]]), Color(trim, 0.9), 1.2, true)
	if domains.size() > 1 and not is_spell:
		var second_trim := Color(STYLES.get(domains[1], STYLES["neutra"])["trim"], 0.9)
		for index in outline.size():
			var start := outline[index]
			var finish := outline[(index + 1) % outline.size()]
			if start.x < BASE.x * 0.5 and finish.x < BASE.x * 0.5:
				continue
			if start.x < BASE.x * 0.5:
				start = start.lerp(finish, (BASE.x * 0.5 - start.x) / (finish.x - start.x))
			elif finish.x < BASE.x * 0.5:
				finish = start.lerp(finish, (BASE.x * 0.5 - start.x) / (finish.x - start.x))
			draw_line(start, finish, second_trim, 1.2, true)
	var frozen := bool(definition.get("visual_statuses", {}).get("frozen", false))
	if frozen:
		_draw_frost(art)
		if board_power_only:
			_draw_frost_shell(r, 10.0)
	if is_spell:
		_draw_spell_frame_details(trim)
		_draw_spell_seal(trim)
	draw_set_transform(Vector2.ZERO)
	var badge_scale := minf(sx, sy)
	if board_power_only:
		var current_color := corner_stat_color(power, int(definition.get("printed_power", power)), damage_marked > 0)
		var field_scale := float(definition.get("battlefield_power_scale", 1.0))
		var inset := 13.65 * badge_scale * (field_scale - 1.0)
		draw_power_badge(self, Vector2(106 * sx - inset, 14 * sy + inset), 13.65 * badge_scale * field_scale, power, current_color)
		_draw_ucla1_dot_badges(definition.get("visual_statuses", {}), true)
		if is_instance_valid(_gem_layer) and _gem_layer.visible:
			call_deferred("_set_champion_gem_layer", false)
		return
	_draw_full_art_name(title, size, trim)
	var show_power := String(definition.get("type", "creature")) == "creature" and not bool(definition.get("hide_unassigned_power", false))
	draw_full_face_stats(self, size, cost, int(definition.get("cost", cost)), show_power, power, int(definition.get("printed_power", definition.get("power", power))), damage_marked)

	draw_set_transform(Vector2.ZERO, 0, Vector2(sx, sy))
	var rarity := String(definition.get("rarity", "common"))
	if rarity == "champion":
		# The animated champion gem lives on its own small layer so only it redraws every frame.
		_gem_trim = trim
		if not is_instance_valid(_gem_layer) or not _gem_layer.visible:
			call_deferred("_set_champion_gem_layer", true)
	else:
		draw_rarity_gem(self, Vector2(60, 167), 5.5, rarity, trim, 0.4)
		if is_instance_valid(_gem_layer) and _gem_layer.visible:
			call_deferred("_set_champion_gem_layer", false)
	_draw_keyword_badges(definition, sx, sy)
	_draw_status_medallions(definition.get("visual_statuses", {}))
	if frozen:
		_draw_frost_shell(r, 10.0)
	draw_set_transform(Vector2.ZERO)
	_draw_ucla1_dot_badges(definition.get("visual_statuses", {}), false)
	_draw_keyword_tags(definition, sx, sy)
	if is_spell:
		var type_font := UITheme.font("heavy")
		_text(type_font, "FEITIÇO", Vector2(size.x / 2.0, 159.0 * sy), 7.5 * minf(sx, sy), Color("#c7d5df"))

class ChampionGemLayer extends Control:
	var scroll_clip: ScrollContainer

	func _ready() -> void:
		var ancestor := get_parent()
		while ancestor != null:
			if ancestor is ScrollContainer:
				scroll_clip = ancestor
				break
			ancestor = ancestor.get_parent()
		visibility_changed.connect(_sync_processing)
		_sync_processing()

	func _sync_processing() -> void:
		set_process(is_visible_in_tree())

	func _process(_delta: float) -> void:
		if not is_instance_valid(scroll_clip) or scroll_clip.get_global_rect().intersects(get_global_rect()):
			queue_redraw()

## Shows or hides the champion gem layer. It shares the card's material (dissolve, fresh unit),
## so it fades and dissolves together with the card instead of floating over it.
func _set_champion_gem_layer(active: bool) -> void:
	if active and not is_instance_valid(_gem_layer):
		_gem_layer = ChampionGemLayer.new()
		_gem_layer.name = "ChampionGem"
		_gem_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gem_layer.use_parent_material = true
		_gem_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_gem_layer.draw.connect(_draw_champion_gem_layer)
		add_child(_gem_layer)
	if is_instance_valid(_gem_layer):
		_gem_layer.visible = active

func _draw_champion_gem_layer() -> void:
	var sx := size.x / BASE.x
	var sy := size.y / BASE.y
	_gem_layer.draw_set_transform(Vector2.ZERO, 0, Vector2(sx, sy))
	_champion_gem(_gem_layer, Vector2(60, 167), 5.5, _gem_trim, Time.get_ticks_msec() / 1000.0)
	_gem_layer.draw_set_transform(Vector2.ZERO)

func _draw_spell_frame_details(trim: Color) -> void:
	var metal := trim.lerp(Color("#b6c4d1"), 0.42)
	for side in [-1.0, 1.0]:
		var x: float = 60.0 + side * 57.0
		draw_line(Vector2(x, 17), Vector2(x, 148), Color(metal, 0.65), 0.8, true)
		draw_line(Vector2(60 + side * 47, 5), Vector2(60 + side * 54, 12), Color(metal.lightened(0.35), 0.85), 0.9, true)
		draw_line(Vector2(60 + side * 47, 165), Vector2(60 + side * 54, 156), Color(metal, 0.7), 0.9, true)

## Status medallions hanging off the right edge, in UCLA Card 2's order and look: Queimadura (flame),
## Veneno and Sangramento (drops). Queimadura does not stack, so its number is the damage of its next
## tick (`burning_damage`, filled by the arena from the engine rule); 0 still shows the medallion.
## Use the UCLA 1 status-column renderer in actual card pixels, including its numeral ink,
## enlargement, and right-edge overhang. Arena faces and inspect faces use their original sizes.
func _draw_ucla1_dot_badges(statuses: Dictionary, compact: bool) -> void:
	if int(statuses.get("poison", 0)) <= 0 and int(statuses.get("bleeding", 0)) <= 0:
		return
	var metrics := ucla1_dot_metrics(size, compact)
	CardView.draw_status_column(self, {"veneno": int(statuses.get("poison", 0)), "sangramento": int(statuses.get("bleeding", 0))},
		metrics.right_edge, metrics.top, metrics.bottom, metrics.radii, metrics.scale, 0.0, 0.5, 1.0, not compact, compact)

static func ucla1_dot_metrics(card_size: Vector2, compact: bool) -> Dictionary:
	var s := card_size.x / CardView.BASE.x
	var art_border := CardView.FULL_ART_BORDER * s
	var radii := [22.0 * s, 18.0 * s, 14.0 * s] if compact else [10.0 * s * CardView.DOT_BADGE_ENLARGEMENT, 13.5 * s, 10.0 * s]
	return {"right_edge": card_size.x, "top": art_border + 22.0 * s, "bottom": card_size.y - art_border, "radii": radii, "scale": s}

func _draw_status_medallions(statuses: Dictionary) -> void:
	var entries: Array = []
	if bool(statuses.get("frozen", false)):
		entries.append(["frozen", 0, FROST_DEEP, Color("#0c2f4d")])
	if bool(statuses.get("burning", false)):
		entries.append(["burning", maxi(0, int(statuses.get("burning_damage", 0))), Color("#ff7043"), Color("#7d2114")])
	for index in entries.size():
		var status_id: String = entries[index][0]
		var col: Color = entries[index][2]
		var deep: Color = entries[index][3]
		var center := Vector2(116, 36 + index * 25)
		var radius := 10.0
		draw_circle(center + Vector2(0, 1.4), radius * 1.2, Color(0, 0, 0, 0.62))
		draw_circle(center, radius * 1.16, deep)
		draw_circle(center, radius * 1.08, Color("#ffb04d") if status_id == "burning" else col)
		draw_circle(center, radius, col.darkened(0.58))
		draw_arc(center, radius * 1.07, 0, TAU, 28, Color(col.lightened(0.32), 0.9), 1.4, true)
		if status_id == "frozen":
			_draw_snowflake_icon(center, radius, col)
			continue
		if status_id == "burning":
			_draw_flame(center, radius)

func _draw_frost(art: Rect2) -> void:
	var grow := frost_grow
	draw_colored_polygon(_art_window, Color(FROST_DEEP, 0.42 * grow))
	_window_vgrad(Rect2(art.position, Vector2(art.size.x, art.size.y * 0.4)), Color(1, 1, 1, 0.5 * grow), Color(1, 1, 1, 0))
	var pile_top := art.end.y - art.size.y * 0.45
	_window_vgrad(Rect2(Vector2(art.position.x, pile_top), Vector2(art.size.x, art.end.y - pile_top)), Color(0.85, 0.96, 1, 0), Color(0.85, 0.96, 1, 0.6 * grow))
	for crystal in FROST_CRYSTALS:
		var base := Vector2(art.position.x + art.size.x * crystal[0], art.end.y + 1.0)
		var half_width: float = crystal[2]
		var tip := base + Vector2(0, -crystal[1] * grow)
		_window_polygon(PackedVector2Array([base + Vector2(-half_width, 0), tip, base + Vector2(half_width, 0)]), Color(0.7, 0.92, 1.0, 0.92 * grow))
		_window_polygon(PackedVector2Array([base, tip, base + Vector2(half_width, 0)]), Color(1, 1, 1, 0.85 * grow))
	_draw_snowflake(art.get_center(), art.size.x * 0.3 * (0.4 + 0.6 * grow), Color(1, 1, 1, 0.78 * grow))
	draw_polyline(_art_window + PackedVector2Array([_art_window[0]]), Color(1, 1, 1, 0.95 * grow), 2.2, true)

## Ice over the whole card: a cold tint, a white crust on the frame, icicles hanging from the top edge,
## twinkling glints, and the flash and shockwaves of the freezing moment.
func _draw_frost_shell(r: Rect2, rad: float) -> void:
	var grow := frost_grow
	_rrect_fill(r, rad, Color(0.45, 0.8, 1.0, 0.2 * grow))
	_rrect_line(r.grow(-1.0), rad, Color(1, 1, 1, 0.95 * grow), 2.6)
	_rrect_line(r.grow(-3.6), maxf(rad - 2.0, 0.0), Color(FROST_DEEP, 0.7 * grow), 1.6)
	for icicle in FROST_ICICLES:
		var base := Vector2(_face_size.x * icicle[0], 1.0)
		var half_width: float = icicle[2]
		var tip := base + Vector2(0, icicle[1] * grow)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-half_width, 0), tip, base + Vector2(half_width, 0)]), Color(0.72, 0.93, 1.0, 0.95 * grow))
		draw_colored_polygon(PackedVector2Array([base, tip, base + Vector2(-half_width, 0)]), Color(1, 1, 1, 0.9 * grow))
		draw_polyline(PackedVector2Array([base + Vector2(-half_width, 0), tip, base + Vector2(half_width, 0)]), Color(FROST_DEEP.darkened(0.2), 0.8 * grow), 0.8, true)
	for glint_index in FROST_GLINTS.size():
		var twinkle := 0.4 + 0.6 * float(glint_index % 3) / 2.0
		_draw_glint(FROST_GLINTS[glint_index] * _face_size, 3.0 + 6.0 * twinkle, Color(1, 1, 1, twinkle * grow))
	if frost_burst > 0.0 and frost_burst < 1.0:
		var reach := 1.0 - pow(1.0 - frost_burst, 3.0)
		var fade := 1.0 - frost_burst
		_rrect_fill(r, rad, Color(0.85, 0.97, 1.0, 0.75 * fade * fade))
		_rrect_line(r.grow(4.0 + 44.0 * reach), rad + 16.0 * reach, Color(1, 1, 1, 0.95 * pow(fade, 1.4)), 6.0 - 4.0 * reach)
		var late_reach := 1.0 - pow(1.0 - clampf(frost_burst * 1.3 - 0.15, 0.0, 1.0), 3.0)
		_rrect_line(r.grow(4.0 + 30.0 * late_reach), rad + 10.0 * late_reach, Color(FROST_DEEP, 0.8 * pow(fade, 1.4)), 5.0 - 3.0 * late_reach)

## A six-armed snowflake with side branches.
func _draw_snowflake(c: Vector2, arm: float, col: Color) -> void:
	for i in 6:
		var direction := Vector2.from_angle(i * TAU / 6.0)
		draw_line(c, c + direction * arm, col, 2.0, true)
		for branch_at in [0.55, 0.8]:
			var branch_base: Vector2 = c + direction * arm * branch_at
			for side in [-1.0, 1.0]:
				draw_line(branch_base, branch_base + direction.rotated(side * 0.9) * arm * 0.28, col, 1.5, true)
	_diamond(c, arm * 0.14, Color(1, 1, 1, col.a))

## A four-pointed star of light.
func _draw_glint(c: Vector2, radius: float, col: Color) -> void:
	var inner := radius * 0.18
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -radius), c + Vector2(inner, -inner), c + Vector2(radius, 0), c + Vector2(inner, inner),
		c + Vector2(0, radius), c + Vector2(-inner, inner), c + Vector2(-radius, 0), c + Vector2(-inner, -inner)]), col)

## Fills a polygon, keeping only the part that falls inside the art window.
func _window_polygon(polygon: PackedVector2Array, col: Color) -> void:
	for piece in Geometry2D.intersect_polygons(polygon, _art_window):
		draw_colored_polygon(piece, col)

## Congelado's medallion icon: a six-armed snowflake, each arm with a pair of little branches. A dark stroke
## goes under the pale one so the thin lines stay readable on the ice-blue medallion.
func _draw_snowflake_icon(center: Vector2, radius: float, ice_color: Color) -> void:
	var arm_length := 0.86 * radius
	var branch_length := 0.3 * radius
	var pale := ice_color.lightened(0.62)
	var outline := Color("#0c2f4d")
	for pass_index in 2:
		var stroke_color := outline if pass_index == 0 else pale
		var arm_width := 3.6 if pass_index == 0 else 1.9
		var branch_width := 3.0 if pass_index == 0 else 1.4
		for arm_index in 6:
			var angle := -PI / 2.0 + arm_index * TAU / 6.0
			var direction := Vector2(cos(angle), sin(angle))
			draw_line(center, center + direction * arm_length, stroke_color, arm_width, true)
			var fork := center + direction * arm_length * 0.52
			for side in [-1.0, 1.0]:
				draw_line(fork, fork + direction.rotated(side * PI / 3.0) * branch_length, stroke_color, branch_width, true)

## Sangramento/Veneno icon from UCLA Card 2: a smooth drop with a dark rim and a glossy shine.
func _draw_drop(center: Vector2, radius: float, fill_color: Color, rim_color: Color) -> void:
	var tip := center + Vector2(0, -0.82 * radius)
	var body_center := center + Vector2(0, 0.2 * radius)
	var body_radius := 0.46 * radius
	var side_angle := acos(body_radius / tip.distance_to(body_center))
	var outline := PackedVector2Array([tip])
	for step in 41:
		var angle := lerpf(-PI / 2.0 + side_angle, 3.0 * PI / 2.0 - side_angle, float(step) / 40.0)
		outline.append(body_center + Vector2(cos(angle), sin(angle)) * body_radius)
	draw_colored_polygon(outline, fill_color)
	draw_polyline(outline + PackedVector2Array([tip]), rim_color, 1.0, true)
	draw_arc(body_center, body_radius * 0.62, PI * 1.05, PI * 1.42, 12, Color(1, 1, 1, 0.75), 1.3, true)

## Queimadura icon from UCLA Card 2: a flame of cubic curves (tall tongue leaning right, a smaller
## tongue on each side, round bottom) with an orange middle layer and a yellow core.
func _draw_flame(center: Vector2, radius: float) -> void:
	var outer_curves := [
		[Vector2(0.06, -0.92), Vector2(0.22, -0.7), Vector2(0.3, -0.46), Vector2(0.24, -0.28)],
		[Vector2(0.24, -0.28), Vector2(0.34, -0.34), Vector2(0.46, -0.42), Vector2(0.5, -0.56)],
		[Vector2(0.5, -0.56), Vector2(0.7, -0.22), Vector2(0.5, 0.76), Vector2(0.0, 0.76)],
		[Vector2(0.0, 0.76), Vector2(-0.48, 0.76), Vector2(-0.7, 0.0), Vector2(-0.5, -0.4)],
		[Vector2(-0.5, -0.4), Vector2(-0.42, -0.3), Vector2(-0.3, -0.22), Vector2(-0.2, -0.22)],
		[Vector2(-0.2, -0.22), Vector2(-0.22, -0.52), Vector2(-0.08, -0.7), Vector2(0.06, -0.92)],
	]
	var core_curves := [
		[Vector2(0.02, -0.2), Vector2(0.16, 0.04), Vector2(0.34, 0.64), Vector2(0.0, 0.64)],
		[Vector2(0.0, 0.64), Vector2(-0.34, 0.64), Vector2(-0.16, 0.04), Vector2(0.02, -0.2)],
	]
	var outer := _curves_to_polygon(outer_curves, center, radius)
	var middle_anchor := center + Vector2(0, 0.62 * radius)
	var middle := PackedVector2Array()
	for point in outer:
		middle.append(middle_anchor + (point - middle_anchor) * 0.7)
	draw_colored_polygon(outer, Color("#ff4a1c"))
	draw_colored_polygon(middle, Color("#ff8f1f"))
	draw_colored_polygon(_curves_to_polygon(core_curves, center, radius), Color("#ffd94a"))
	draw_polyline(outer + PackedVector2Array([outer[0]]), Color("#4a0c04"), 0.9, true)

## Chain of cubic Bézier curves ([start, control 1, control 2, end] in radius units) as one closed polygon.
static func _curves_to_polygon(curves: Array, center: Vector2, radius: float) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for curve in curves:
		for step in 10: # each curve's end is the next one's start, so it is skipped
			var point: Vector2 = curve[0].bezier_interpolate(curve[1], curve[2], curve[3], float(step) / 10.0)
			polygon.append(center + point * radius)
	return polygon

func _draw_keyword_tags(definition: Dictionary, sx: float, sy: float) -> void:
	var cache_key := str([definition.get("keywords", []), definition.get("rapidez", 0), definition.get("rules_text", ""), definition.has("conditional_power_bonus"), definition.has("power_per_own_graveyard_creature")])
	if cache_key != _ability_tag_cache_key:
		_ability_tag_cache_key = cache_key
		_ability_tag_cache = AbilityTags.collect(definition)
	if _ability_tag_cache.is_empty():
		return
	# UCLA 2: keywords in gold, then trigger names in orange, bold and centered over the art.
	# Work in actual screen pixels so enlarging a card never magnifies a low-resolution font.
	var scale_factor := minf(sx, sy)
	var panel := Rect2(7.0 * sx, 127.0 * sy, 106.0 * sx, (27.0 if String(definition.get("type", "")) == "spell" else 32.0) * sy)
	var font := UITheme.font_for_text("bold", String(definition.get("rules_text", "")))
	var font_size := maxi(7, roundi(11.0 * scale_factor))
	var minimum_font := mini(7, maxi(4, floori(7.0 * scale_factor)))
	var rows: Array[Dictionary] = []
	while font_size >= minimum_font:
		rows = _ability_tag_rows(font, _ability_tag_cache, font_size, panel.size.x)
		if rows.size() * font_size * 1.2 <= panel.size.y:
			break
		font_size -= 1
	font_size = maxi(minimum_font, font_size)
	var pitch := minf(font_size * 1.5, panel.size.y / maxf(1.0, rows.size()))
	var baseline := panel.get_center().y + font_size * 0.3 - (rows.size() - 1) * pitch / 2.0
	for row in rows:
		_text(font, String(row.text), Vector2(panel.get_center().x, baseline), font_size, row.color)
		baseline += pitch

func _ability_tag_rows(font: Font, tags: Array[Dictionary], font_size: int, width: float) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for tag in tags:
		var text := String(tag.text)
		if tags.size() > 2 and not rows.is_empty() and rows.back().color == tag.color:
			var joined := String(rows.back().text) + " · " + text
			if font.get_string_size(joined, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
				rows.back()["text"] = joined
				continue
		for line in _wrap_words(font, text, font_size, width):
			rows.append({"text": line, "color": tag.color})
	return rows

## UCLA Card 2's keyword medallions, adapted to UCLA 3's extended-art frame.
func _draw_keyword_badges(definition: Dictionary, sx: float, sy: float) -> void:
	var keywords: Array = definition.get("keywords", [])
	var shown: Array[String] = []
	for keyword in keywords:
		var id := String(keyword).strip_edges().to_lower()
		if id.begins_with("repulsao") or id.begins_with("repulsão"):
			id = "repulsao"
		elif id.begins_with("voo"):
			id = "voo"
		if KEYWORD_BADGES.has(id) and not shown.has(id):
			shown.append(id)
	var repulsion := Rules.repulsion_level(definition)
	if shown.is_empty():
		return
	var shrink := 0.9 if shown.size() >= 3 else 1.0
	var radius := 10.0 * shrink
	var first_y := 44.0 ## just below the cost orb
	var spacing := minf(23.0 * shrink, (BASE.y - first_y - radius) / maxf(1.0, float(shown.size() - 1)))
	for index in shown.size():
		var center := Vector2(radius * 0.4, first_y + spacing * index)
		_draw_keyword_medallion(String(shown[index]), center, radius)
		if shown[index] == "repulsao":
			_text(UITheme.font("heavy"), str(repulsion), center + Vector2(0, radius * 0.36), int(radius), Color("#d5edff"))
		elif shown[index] == "voo":
			_text(UITheme.font("heavy"), str(Rules.flight_level(definition)), center + Vector2(radius * 0.95, radius * 0.9), int(radius * 0.85), Color("#d5edff"))

func _draw_keyword_medallion(id: String, center: Vector2, radius: float) -> void:
	var color: Color = KEYWORD_BADGES[id]
	var g := radius * 0.78
	draw_circle(center + Vector2(0, radius * 0.14), radius * 1.18, Color(0, 0, 0, 0.58))
	draw_circle(center, radius * 1.14, UITheme.GOLD_DARK.darkened(0.3))
	draw_circle(center, radius * 1.07, UITheme.GOLD)
	draw_circle(center, radius, color.darkened(0.82))
	draw_circle(center - Vector2(0, radius * 0.32), radius * 0.62, Color(color, 0.16))
	draw_arc(center, radius * 1.07, 0, TAU, 32, Color(UITheme.GOLD_LIGHT, 0.78), maxf(0.7, radius * 0.08), true)
	var lit := color.lightened(0.18)
	match id:
		"mobilidade":
			draw_colored_polygon(_keyword_poly(center, g, [[-0.8, -0.45], [-0.35, -0.48], [-0.1, 0.0], [0.58, 0.18], [0.82, 0.43], [0.76, 0.65], [-0.8, 0.65]]), lit)
			draw_line(center + Vector2(-g * 0.7, g * 0.43), center + Vector2(g * 0.75, g * 0.43), Color("#22405a"), g * 0.13, true)
			for x in [-0.2, 0.0, 0.2]:
				draw_line(center + Vector2(g * x, g * 0.04), center + Vector2(g * (x + 0.12), g * 0.19), Color("#22405a"), g * 0.08, true)
		"provocacao":
			draw_line(center + Vector2(-g * 0.65, g * 0.65), center + Vector2(-g * 0.65, -g * 0.72), lit, g * 0.16, true)
			draw_line(center + Vector2(g * 0.65, g * 0.65), center + Vector2(g * 0.65, -g * 0.72), lit, g * 0.16, true)
			draw_line(center + Vector2(-g * 0.78, -g * 0.25), center + Vector2(g * 0.78, -g * 0.25), lit, g * 0.14, true)
			draw_line(center + Vector2(-g * 0.65, g * 0.25), center + Vector2(g * 0.65, g * 0.25), lit, g * 0.13, true)
		"rompante":
			for trail in [-0.42, 0.0, 0.42]:
				draw_line(center + Vector2(-g * 0.92, g * trail), center + Vector2(-g * 0.38, g * trail), lit, g * 0.13, true)
			draw_colored_polygon(_keyword_poly(center + Vector2(g * 0.24, 0), g * 0.68, [[0, -0.95], [0.23, -0.25], [0.92, 0], [0.23, 0.25], [0, 0.95], [-0.23, 0.25], [-0.92, 0], [-0.23, -0.25]]), lit)
		"voo":
			draw_colored_polygon(_keyword_poly(center, g, [[-0.75, 0.65], [-0.5, -0.1], [-0.12, -0.52], [0.65, -0.78], [0.32, -0.24], [0.65, -0.08], [0.05, 0.18], [-0.28, 0.58]]), lit)
		"vigilancia":
			draw_arc(center, g * 0.72, PI, TAU, 24, lit, g * 0.17, true)
			draw_arc(center, g * 0.72, 0, PI, 24, lit, g * 0.17, true)
			draw_circle(center, g * 0.22, lit)
		"furtividade":
			draw_colored_polygon(_keyword_poly(center, g, [[0, -0.85], [0.56, -0.38], [0.65, 0.62], [-0.65, 0.62], [-0.56, -0.38]]), lit)
			draw_circle(center + Vector2(-g * 0.2, 0), g * 0.08, Color.WHITE)
			draw_circle(center + Vector2(g * 0.2, 0), g * 0.08, Color.WHITE)
		"obsessao":
			draw_arc(center, g * 0.78, 0, TAU, 32, lit, g * 0.1, true)
			draw_colored_polygon(_keyword_poly(center, g, [[-0.55, 0.35], [-0.6, -0.45], [-0.2, -0.05], [0, -0.7], [0.2, -0.05], [0.6, -0.45], [0.55, 0.35]]), lit)
		"intimidacao":
			for side in [-1.0, 1.0]:
				draw_colored_polygon(_keyword_poly(center, g, [[side * 0.84, -0.38], [side * 0.1, 0.02], [side * 0.22, 0.42], [side * 0.78, 0.24]]), lit)
		"salvaguarda":
			draw_arc(center, g * 0.54, 0, TAU, 24, lit, g * 0.12, true)
			for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(center + direction * g * 0.3, center + direction * g * 0.88, lit, g * 0.12, true)
			draw_line(center + Vector2(-g * 0.68, g * 0.68), center + Vector2(g * 0.68, -g * 0.68), Color("#ff7f6e"), g * 0.16, true)
		"repulsao":
			draw_circle(center, g * 0.2, lit)
			draw_arc(center, g * 0.45, 0, TAU, 24, lit, g * 0.12, true)
			for direction: Vector2 in [Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(), Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()]:
				var tip: Vector2 = center + direction * g * 0.9
				var base: Vector2 = center + direction * g * 0.55
				draw_colored_polygon(PackedVector2Array([tip, base + direction.orthogonal() * g * 0.18, base - direction.orthogonal() * g * 0.18]), lit)
		"inerte":
			draw_arc(center, g * 0.62, 0, TAU, 24, lit, g * 0.12, true)
			draw_line(center + Vector2(-g * 0.65, g * 0.65), center + Vector2(g * 0.65, -g * 0.65), lit, g * 0.16, true)
		"roubo_de_vida":
			for side in [-1.0, 1.0]:
				draw_circle(center + Vector2(side * g * 0.27, -g * 0.2), g * 0.3, lit)
			draw_colored_polygon(_keyword_poly(center, g, [[-0.58, -0.02], [0.58, -0.02], [0, 0.72]]), lit)
		"toque_letal":
			draw_circle(center, g * 0.42, Color("#eee7d4"))
			draw_circle(center + Vector2(-g * 0.15, -g * 0.06), g * 0.07, color.darkened(0.8))
			draw_circle(center + Vector2(g * 0.15, -g * 0.06), g * 0.07, color.darkened(0.8))
			draw_line(center + Vector2(-g * 0.4, g * 0.62), center + Vector2(g * 0.4, g * 0.62), lit, g * 0.16, true)
		"maestria":
			draw_colored_polygon(_keyword_poly(center, g, [[0, -0.9], [0.19, -0.22], [0.83, -0.1], [0.31, 0.25], [0.5, 0.88], [0, 0.49], [-0.5, 0.88], [-0.31, 0.25], [-0.83, -0.1], [-0.19, -0.22]]), lit)

func _keyword_poly(center: Vector2, radius: float, points: Array) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for point in points:
		polygon.append(center + Vector2(point[0], point[1]) * radius)
	return polygon

func _draw_rules(text: String, box: Rect2) -> void:
	if text.is_empty():
		return
	var font := UITheme.font("bold")
	var fs := 11
	var lines := _wrap_words(font, text, fs, box.size.x)
	while fs > 5 and float(lines.size()) * fs * 1.08 > box.size.y:
		fs -= 1
		lines = _wrap_words(font, text, fs, box.size.x)
	var y := box.get_center().y - (lines.size() - 1) * fs * 1.08 / 2 + fs * 0.34
	for line in lines:
		_text(font, line, Vector2(box.get_center().x, y), fs, Color("#f1e8d4"))
		y += fs * 1.08

static func _fill_clipped(canvas: CanvasItem, poly: PackedVector2Array, clip: PackedVector2Array, col: Color) -> void:
	if clip.is_empty():
		canvas.draw_colored_polygon(poly, col)
		return
	for piece in Geometry2D.intersect_polygons(poly, clip):
		# The moving highlight can clip to an edge instead of an area at exact contact.
		if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
			canvas.draw_colored_polygon(piece, col)

static func draw_rarity_gem(canvas: CanvasItem, c: Vector2, r: float, rarity: String, trim: Color, time := 0.0) -> void:
	if rarity == "champion":
		_champion_gem(canvas, c, r, trim, time)
		return
	var col := Color("#2f5fd0") # Incomum: azul-cobalto
	if rarity == "epic":
		col = Color("#9b4fd6")
	elif rarity == "mythic":
		col = Color("#d0103a") # Mítica: vermelho-rubi
	var pts := PackedVector2Array()
	for p in [[0, -1.0], [0.85, -0.3], [0.85, 0.3], [0, 1.0], [-0.85, 0.3], [-0.85, -0.3]]:
		pts.append(c + Vector2(p[0], p[1]) * r)
	canvas.draw_colored_polygon(_grow(pts, c, 1.3), Color("#07060a"))
	canvas.draw_colored_polygon(pts, col.darkened(0.4))
	# facets
	canvas.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], c, pts[5]]), col.lightened(0.25))
	canvas.draw_colored_polygon(PackedVector2Array([pts[1], pts[2], pts[3], c]), col)
	canvas.draw_colored_polygon(PackedVector2Array([pts[5], c, pts[3], pts[4]]), col.darkened(0.2))
	canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), trim, 1.0, true)
	canvas.draw_circle(c + Vector2(-r * 0.3, -r * 0.4), r * 0.16, Color(1, 1, 1, 0.8))

static func _champion_gem(canvas: CanvasItem, c: Vector2, r: float, trim: Color, time: float) -> void:
	c.y += r * 0.35 # sits lower on the frame so it stays clear of the card text
	r *= 1.2
	var outline := PackedVector2Array()
	for p in [[0, -1.15], [0.6, -0.7], [1.0, 0], [0.6, 0.7], [0, 1.15], [-0.6, 0.7], [-1.0, 0], [-0.6, -0.7]]:
		outline.append(c + Vector2(p[0], p[1]) * r)
	# soft pulsing aura behind the gem
	var pulse := 0.5 + 0.5 * sin(time * 3.0)
	canvas.draw_circle(c, r * (1.9 + 0.2 * pulse), Color(1, 1, 1, 0.10 + 0.08 * pulse))
	canvas.draw_colored_polygon(_grow(outline, c, 1.25), Color("#07060a"))
	# one triangle per side, each with its own hue that slowly rotates around the colour wheel;
	# the facets facing up-left are lighter, the ones facing down-right darker
	for i in outline.size():
		var hue := fposmod(time * 0.2 + i / float(outline.size()) * 0.6, 1.0)
		var facing_light := 0.5 + 0.5 * cos((float(i) - 6.5) / outline.size() * TAU)
		var facet_color := Color.from_hsv(hue, 0.8, 0.6 + 0.4 * facing_light)
		canvas.draw_colored_polygon(PackedVector2Array([outline[i], outline[(i + 1) % outline.size()], c]), facet_color)
	canvas.draw_polyline(outline + PackedVector2Array([outline[0]]), trim, 1.0, true)
	# white glint sweeping left to right once every 2.8 s (the rest of the cycle it rests)
	var sweep := fposmod(time, 2.8) / 0.9
	if sweep < 1.0:
		var band_x := lerpf(-1.4, 1.4, sweep) * r
		var band := PackedVector2Array([c + Vector2(band_x - 0.35 * r, -1.3 * r), c + Vector2(band_x + 0.1 * r, -1.3 * r),
			c + Vector2(band_x - 0.1 * r, 1.3 * r), c + Vector2(band_x - 0.55 * r, 1.3 * r)])
		_fill_clipped(canvas, band, outline, Color(1, 1, 1, 0.75))
	canvas.draw_circle(c + Vector2(-r * 0.3, -r * 0.45), r * 0.14, Color(1, 1, 1, 0.9))
	# twinkling four-point stars, each on its own rhythm
	for star in [[Vector2(-1.5, -0.8), 0.0], [Vector2(1.5, -1.1), 2.1], [Vector2(0.9, -1.9), 4.2]]:
		var twinkle := maxf(0.0, sin(time * 4.0 + float(star[1])))
		if twinkle > 0.05:
			_sparkle(canvas, c + Vector2(star[0]) * r, r * 0.55 * twinkle, Color(1, 1, 1, 0.5 + 0.5 * twinkle))

static func _sparkle(canvas: CanvasItem, c: Vector2, radius: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var angle := i * TAU / 8.0 - PI / 2.0
		pts.append(c + Vector2(cos(angle), sin(angle)) * (radius if i % 2 == 0 else radius * 0.25))
	canvas.draw_colored_polygon(pts, col)
