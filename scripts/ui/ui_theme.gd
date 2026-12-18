class_name UITheme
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
const MOMENTUM := Color("#f5c518")
const UCLA35_BUTTON_ICE := Color("#a8d7f6")
const UCLA35_BUTTON_INK := Color("#0f2339")

static var _fonts := {}

## kind: "title" (Cinzel, engraved caps), "plate_name" (Alegreya ExtraBold serif, dark lettering on the card name plate), "body", "bold", "heavy" (Alegreya Sans), "shout" (Faster One,
## speed-striped racing caps: only for a card's yelled line, see _shout_fx in fx_library.gd), "shout_wild" (Rye,
## circus-poster slab caps: the yelled line of the "wild" shout style, Elefante Incomodante), "back_logo" (New Rocker,
## rock-poster blackletter: only the UCLA logo on the card back)
static func font(kind := "body") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var f: Font
	match kind:
		"title", "title_bold":
			var v := FontVariation.new()
			v.base_font = load("res://assets/fonts/Cinzel.ttf")
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800 if kind == "title_bold" else 600}
			v.spacing_glyph = 1
			f = v
		"plate_name":
			var v := FontVariation.new()
			v.base_font = load("res://assets/fonts/Alegreya.ttf")
			v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
			f = v
		"bold":
			f = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
		"heavy":
			f = load("res://assets/fonts/AlegreyaSans-ExtraBold.ttf")
		"bold_italic":
			f = load("res://assets/fonts/AlegreyaSans-BoldItalic.ttf")
		"shout":
			f = load("res://assets/fonts/FasterOne-Regular.ttf")
		"shout_wild":
			f = load("res://assets/fonts/Rye-Regular.ttf")
		"back_logo":
			f = load("res://assets/fonts/NewRocker-Regular.ttf")
		_:
			f = load("res://assets/fonts/AlegreyaSans-Regular.ttf")
	_fonts[kind] = f
	return f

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
	t.set_font("font", "PrimaryButton", font("title_bold"))
	t.set_font_size("font_size", "PrimaryButton", 17)
	if is_ucla35_theme():
		apply_ucla35_button_palette(t)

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

static func is_ucla35_theme() -> bool:
	return bool(ProjectSettings.get_setting("ucla35/local_only", false))

## Button chrome for UCLA 3.5; gameplay accents like gold Momentum stay untouched.
static func apply_ucla35_button_palette(t: Theme) -> void:
	_button_styles(t, "Button", Color("#162338"), Color("#50769c"),
		Color("#203b58"), Color("#a1d0f6"), Color("#101c2f"), Color("#e0efff"), Color.WHITE)
	_button_styles(t, "PrimaryButton", UCLA35_BUTTON_ICE, Color("#dcf1ff"),
		Color("#c3e9ff"), Color("#f2faff"), Color("#79aed5"), UCLA35_BUTTON_INK, UCLA35_BUTTON_INK)
	for type in ["Button", "PrimaryButton"]:
		var hover := t.get_stylebox("hover", type) as StyleBoxFlat
		hover.shadow_color = Color("#62b8f0", 0.32)
		t.set_stylebox("hover_pressed", type, t.get_stylebox("pressed", type))
		var off := t.get_stylebox("disabled", type) as StyleBoxFlat
		off.bg_color = Color("#202a38")
		off.border_color = Color("#526276")
		t.set_color("font_disabled_color", type, Color("#9faec0"))
		t.set_color("font_hover_pressed_color", type, t.get_color("font_pressed_color", type))
		t.set_stylebox("focus", type, box(Color.TRANSPARENT, 7, Color("#d8efff"), 2))
