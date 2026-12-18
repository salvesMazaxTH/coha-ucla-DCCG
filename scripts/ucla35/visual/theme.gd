extends RefCounted
## Shared look: fonts, palette and the Theme applied to the whole table.

const GOLD := Color("#e8c25a")
const GOLD_LIGHT := Color("#fff0b8")
const GOLD_DARK := Color("#8a6a24")
const INK := Color("#0b0a10")
const PANEL := Color(0.06, 0.055, 0.085, 0.86)
const TEXT := Color("#ece6d6")
const TEXT_DIM := Color(0.93, 0.9, 0.84, 0.55)
const HP := Color("#e8484a")
const MANA := Color("#55aaff")

static var _fonts := {}
static var _accented_serif_fonts := {}

## kind: "title" (Cinzel, engraved caps), "plate_name" (Alegreya ExtraBold serif, dark lettering on the card name plate), "body", "bold", "heavy" (Alegreya Sans), "shout" (Faster One,
## speed-striped racing caps: only for a card's yelled line, see _shout_fx in fx_library.gd), "shout_wild" (Rye,
## circus-poster slab caps: the yelled line of the "wild" shout style, Elefante Incomodante), "back_logo" (Cinzel, engraved capitals for the COHA card back)
static func font(kind := "body") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var f: Font
	match kind:
		"title", "title_bold":
			var v := FontVariation.new()
			v.base_font = load("res://assets/ucla35_visual/fonts/Cinzel.ttf")
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800 if kind == "title_bold" else 600}
			v.spacing_glyph = 1
			f = v
		"plate_name":
			var v := FontVariation.new()
			v.base_font = load("res://assets/ucla35_visual/fonts/Alegreya.ttf")
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
			f = v
		"bold":
			f = load("res://assets/ucla35_visual/fonts/AlegreyaSans-Bold.ttf")
		"heavy":
			f = load("res://assets/ucla35_visual/fonts/AlegreyaSans-ExtraBold.ttf")
		"shout":
			f = load("res://assets/ucla35_visual/fonts/FasterOne-Regular.ttf")
		"shout_wild":
			f = load("res://assets/ucla35_visual/fonts/Rye-Regular.ttf")
		"back_logo":
			var v := FontVariation.new()
			v.base_font = load("res://assets/ucla35_visual/fonts/Cinzel.ttf")
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
			v.spacing_glyph = 2
			f = v
		_:
			f = load("res://assets/ucla35_visual/fonts/AlegreyaSans-Regular.ttf")
	# This fallback handles genuinely absent glyphs. For mapped Latin accents that render poorly in
	# a decorative face (notably Cinzel's displaced capital tilde), callers use font_for_text().
	var fallback_path := ""
	if kind in ["title", "plate_name", "shout", "shout_wild"]:
		fallback_path = "res://assets/ucla35_visual/fonts/AlegreyaSans-Bold.ttf"
	elif kind in ["title_bold", "back_logo"]:
		fallback_path = "res://assets/ucla35_visual/fonts/AlegreyaSans-ExtraBold.ttf"
	if not fallback_path.is_empty():
		f.fallbacks = [load(fallback_path)]
	_fonts[kind] = f
	return f

## Decorative fonts can contain accented glyphs whose outlines/metrics are poor (Cinzel's Ã is
## mapped, so a missing-glyph fallback never runs). Select a complete matching face for the whole
## string whenever it contains a Latin diacritic; this keeps the accent attached and the word uniform.
static func font_for_text(kind: String, text: String) -> Font:
	if not _has_latin_diacritic(text):
		return font(kind)
	match kind:
		"title":
			return _accented_serif_font(600)
		"title_bold", "plate_name":
			return _accented_serif_font(800)
		"shout":
			return font("bold")
		"shout_wild", "back_logo":
			return font("heavy")
		_:
			return font(kind)

static func _has_latin_diacritic(text: String) -> bool:
	for index in range(text.length()):
		var codepoint := text.unicode_at(index)
		if (codepoint >= 0x00C0 and codepoint <= 0x024F) \
				or (codepoint >= 0x0300 and codepoint <= 0x036F) \
				or (codepoint >= 0x1E00 and codepoint <= 0x1EFF):
			return true
	return false

static func _accented_serif_font(weight: int) -> Font:
	if _accented_serif_fonts.has(weight):
		return _accented_serif_fonts[weight]
	var variation := FontVariation.new()
	variation.base_font = load("res://assets/ucla35_visual/fonts/Alegreya.ttf")
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	variation.spacing_glyph = 1
	variation.fallbacks = [load("res://assets/ucla35_visual/fonts/AlegreyaSans-ExtraBold.ttf")]
	_accented_serif_fonts[weight] = variation
	return variation

static func box(bg: Color, radius := 8, border := Color.TRANSPARENT, border_w := 1, shadow := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	if border.a > 0:
		sb.set_border_width_all(border_w)
		sb.border_color = border
	if shadow > 0:
		sb.shadow_size = shadow
		sb.shadow_color = Color(0, 0, 0, 0.55)
		sb.shadow_offset = Vector2(0, shadow * 0.4)
	return sb

## Glassy dark panel with a thin gold rim, used by every HUD block.
static func panel(radius := 10) -> StyleBoxFlat:
	var sb := box(PANEL, radius, Color(GOLD, 0.35), 1, 10)
	sb.set_content_margin_all(12)
	return sb

## Tooltip / info popover: near-opaque ink, gold rim, soft drop shadow.
static func tooltip_box() -> StyleBoxFlat:
	var sb := box(Color("#15121c", 0.97), 10, Color(GOLD, 0.6), 2, 14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 16
	return sb

static func make() -> Theme:
	var t := Theme.new()
	t.default_font = font("bold")
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)

	# Button: dark lacquer with a gold rim
	_button_styles(t, "Button",
		Color("#1d1a26"), Color(GOLD, 0.55), Color("#2a2536"), GOLD, Color("#141219"), TEXT, GOLD_LIGHT)
	# PrimaryButton: polished gold, dark ink text (end turn, confirm, menu choices)
	t.set_type_variation("PrimaryButton", "Button")
	_button_styles(t, "PrimaryButton",
		Color("#c99a3a"), GOLD_LIGHT, Color("#e2b453"), Color.WHITE, Color("#9c7428"), Color("#1a1206"), Color("#1a1206"))
	# A safe default for direct PrimaryButton users; UI helpers select Cinzel for unaccented text.
	t.set_font("font", "PrimaryButton", font("plate_name"))
	t.set_font_size("font_size", "PrimaryButton", 17)
	UITheme.apply_ucla35_button_palette(t)
	# BlueButton / BlueSkipButton: the big "ATIVAR EFEITO" / "PULAR EFEITO" pair of the optional-effect prompt.
	_raised_button_styles(t, "BlueButton", Color("#2f7fe0"), Color("#8cc4ff"), Color("#164a96"))
	_raised_button_styles(t, "BlueSkipButton", Color("#1e3a66"), Color("#5f86bf"), Color("#0f2140"))

	t.set_stylebox("panel", "Panel", panel())
	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "TooltipPanel", tooltip_box())
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font("font", "TooltipLabel", font("body"))
	t.set_font_size("font_size", "TooltipLabel", 20)
	t.set_font("normal_font", "RichTextLabel", font("body"))
	t.set_font("bold_font", "RichTextLabel", font("heavy"))
	t.set_color("default_color", "RichTextLabel", TEXT)
	return t

## A chunky raised button: a coloured face sitting on a darker "lip" (the thick bottom border). Pressing it
## drops the face onto the lip; hovering lightens it and adds a glow in the rim colour.
static func _raised_button_styles(t: Theme, type: String, bg: Color, rim: Color, lip: Color) -> void:
	t.set_type_variation(type, "Button")
	t.set_stylebox("normal", type, _raised_face(bg, lip, 7, Color(0, 0, 0, 0.55)))
	t.set_stylebox("hover", type, _raised_face(bg.lightened(0.15), lip.lightened(0.08), 7, Color(rim, 0.6)))
	t.set_stylebox("pressed", type, _raised_face(bg.darkened(0.15), lip, 2, Color(0, 0, 0, 0.4)))
	t.set_stylebox("disabled", type, _raised_face(Color(bg.darkened(0.55), 0.8), Color(lip.darkened(0.4), 0.8), 7, Color(0, 0, 0, 0.3)))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	t.set_font("font", type, font("title_bold"))
	t.set_font_size("font_size", type, 30)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(key, type, Color.WHITE)
	t.set_color("font_disabled_color", type, Color(0.7, 0.7, 0.7, 0.5))
	t.set_color("font_outline_color", type, Color(0, 0, 0, 0.5))
	t.set_constant("outline_size", type, 4)

static func _raised_face(face: Color, lip: Color, lip_height: int, glow: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.set_corner_radius_all(14)
	sb.anti_aliasing = true
	sb.border_color = lip
	sb.border_width_bottom = lip_height
	sb.shadow_color = glow
	sb.shadow_size = 14 if glow.a > 0.0 else 0
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	# a lower lip means the face sank: push the text down by the same amount
	sb.content_margin_top = 14 + (7 - lip_height)
	sb.content_margin_bottom = 14
	return sb

static func _button_styles(t: Theme, type: String, bg: Color, rim: Color, bg_hover: Color, rim_hover: Color, bg_press: Color, fg: Color, fg_hover: Color) -> void:
	var normal := box(bg, 7, rim, 2, 6)
	var hover := box(bg_hover, 7, rim_hover, 2, 10)
	hover.shadow_color = Color(GOLD, 0.35)
	var press := box(bg_press, 7, rim, 2, 2)
	var off := box(Color(bg.darkened(0.5), 0.75), 7, Color(0.5, 0.5, 0.5, 0.25), 2, 0)
	for sb in [normal, hover, press, off]:
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
	t.set_stylebox("normal", type, normal)
	t.set_stylebox("hover", type, hover)
	t.set_stylebox("pressed", type, press)
	t.set_stylebox("disabled", type, off)
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	t.set_color("font_color", type, fg)
	t.set_color("font_hover_color", type, fg_hover)
	t.set_color("font_pressed_color", type, fg)
	t.set_color("font_focus_color", type, fg)
	t.set_color("font_disabled_color", type, Color(0.6, 0.6, 0.6, 0.45))
