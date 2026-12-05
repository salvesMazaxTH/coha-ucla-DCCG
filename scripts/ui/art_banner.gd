extends Control
## Card art filling a wide window, like a deck tile cover. Unlike a centred "covered" TextureRect it
## keeps the upper part of the portrait, where the face usually is, using the card face's crop math.

const CardFace := preload("res://scripts/ui/card_face.gd")
## Horizontal and vertical focus (0 = left/top, 1 = right/bottom) of the part kept in view.
const DEFAULT_FOCUS := Vector2(0.5, 0.15)

var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
var focus := DEFAULT_FOCUS:
	set(value):
		focus = value
		queue_redraw()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

static func make(art_path: String, focus_override := DEFAULT_FOCUS) -> Control:
	var banner: Control = load("res://scripts/ui/art_banner.gd").new()
	if not art_path.is_empty() and ResourceLoader.exists(art_path):
		banner.texture = load(art_path)
	banner.focus = focus_override
	return banner

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	if texture == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var source := CardFace.art_source_rect(texture.get_size(), size, {}, focus.x, focus.y)
	draw_texture_rect_region(texture, Rect2(Vector2.ZERO, size), source)
