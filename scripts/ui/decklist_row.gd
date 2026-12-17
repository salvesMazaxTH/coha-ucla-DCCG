class_name DecklistRow
extends Control
## One card of a deck list: a wide row whose background is the card's art, darkened from the left so the
## text stays readable. From left to right: the mana cost, the name with a line under it (kind, stats,
## essence), the rarity gem and the "x3" copy count. The deck's Encarnação gets a gold frame and a tag.
## Tapping the row (a press and release that barely moved, so scrolling the list never triggers it)
## emits `tapped`; Main answers with the same card overlay the match uses.

signal tapped(card_id: String)

const ROW_HEIGHT := 84.0
const COST_ORB_CENTER := Vector2(46.0, 42.0)
const COST_ORB_RADIUS := 25.0
const TEXT_LEFT := 90.0
const COUNT_PLAQUE_SIZE := Vector2(76.0, 50.0)
const RIGHT_MARGIN := 14.0
const GEM_RADIUS := 13.0
## How far (in pixels) a press may travel and still count as a tap.
const TAP_SLOP := 14.0

const COST_COLOR := UITheme.MOMENTUM
const ENCARNATION_TAG := "ENCARNAÇÃO"
const KIND_NAMES := {"unit": "Criatura", "spell": "Feitiço", "artifact": "Artefato", "enchantment": "Encantamento", "provision": "Provisão"}

var card_id := ""
var copies := 1
var is_incarnation := false
var accent := Color("#8a8f98") ## the card's first essence color

var _card: Dictionary = {}
var _subtitle := ""
var _press_position := Vector2.ZERO
var _pressing := false
var _hovered := false
var _gem_layer: Control ## champions only: a transparent layer on top that redraws the animated gem every frame
var _gem_time := 0.0

## The lettering color of an essence on the dark list: its color, lightened so it reads on the art.
## Rows and the list header share it, so an essence looks the same everywhere in the list.
static func essence_text_color(essence_color: Color) -> Color:
	return essence_color.lightened(0.45)

func setup(id: String, copy_count: int, incarnation: bool) -> DecklistRow:
	card_id = id
	copies = copy_count
	is_incarnation = incarnation
	_card = CardDB.card(id)
	accent = Color(String(CardDB.essence(CardDB.essences_of(_card)[0]).get("color", "#8a8f98")))
	_subtitle = _build_subtitle()
	custom_minimum_size = Vector2(300.0, ROW_HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# PASS: the list's ScrollContainer still sees the wheel and finger drags
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func():
		_hovered = true
		queue_redraw())
	mouse_exited.connect(func():
		_hovered = false
		_pressing = false
		queue_redraw())
	if String(_card["rarity"]) == "champion":
		_add_champion_gem_layer()
	return self

## The champion gem shimmers, so it lives on its own layer: only that layer redraws each frame,
## not the whole row with its art.
func _add_champion_gem_layer() -> void:
	_gem_layer = Control.new()
	_gem_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gem_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gem_layer.draw.connect(func(): CardView.draw_rarity_gem(_gem_layer, _gem_center(_gem_layer.size), GEM_RADIUS, "champion", UITheme.GOLD, _gem_time))
	add_child(_gem_layer)

func _process(delta: float) -> void:
	if is_instance_valid(_gem_layer) and is_visible_in_tree():
		_gem_time += delta
		_gem_layer.queue_redraw()

## "Criatura · 4/6 · Aquática" or "Feitiço · Ígnea / Glacial".
func _build_subtitle() -> String:
	var type := String(_card["type"])
	var parts: Array = [KIND_NAMES.get(type, type)]
	if type == "unit":
		if _card.has("power"):
			parts.append("Poder %d" % int(_card.power))
		else:
			parts.append("%d/%d" % [int(_card.get("atk", 0)), int(_card.get("hp", 0))])
	parts.append(CardDB.essence_names(_card))
	return " · ".join(parts)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = true
			_press_position = event.position
		elif _pressing:
			_pressing = false
			if event.position.distance_to(_press_position) <= TAP_SLOP:
				Sfx.play("ui_click")
				tapped.emit(card_id)
		queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	ChronicleRow.draw_card_art(self, card_id, rect, accent)
	_draw_readability_gradient(rect)
	if _hovered or _pressing:
		draw_rect(rect, Color(1, 1, 1, 0.10 if _pressing else 0.06))
	# a thick accent bar on the left edge, in the essence color
	draw_rect(Rect2(0.0, 0.0, 6.0, rect.size.y), accent)
	var frame_color := UITheme.GOLD_LIGHT if is_incarnation else Color(UITheme.GOLD, 0.45 if not _hovered else 0.9)
	draw_rect(rect.grow(-1.0), frame_color, false, 3.0 if is_incarnation else 2.0)
	_draw_cost_orb()
	_draw_names(rect)
	_draw_copy_count(rect)

## Dark on the left (where the text is), fading to almost clear on the right so the art shows.
func _draw_readability_gradient(rect: Rect2) -> void:
	var dark_left := Color(0.04, 0.035, 0.06, 0.94)
	var dark_middle := Color(0.04, 0.035, 0.06, 0.70)
	var clear_right := Color(0.04, 0.035, 0.06, 0.12)
	var middle_x := rect.size.x * 0.5
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(middle_x, 0), Vector2(middle_x, rect.size.y), Vector2(0, rect.size.y)]),
			PackedColorArray([dark_left, dark_middle, dark_middle, dark_left]))
	draw_polygon(PackedVector2Array([Vector2(middle_x, 0), Vector2(rect.size.x, 0), Vector2(rect.size.x, rect.size.y), Vector2(middle_x, rect.size.y)]),
			PackedColorArray([dark_middle, clear_right, clear_right, dark_middle]))

func _draw_cost_orb() -> void:
	draw_circle(COST_ORB_CENTER, COST_ORB_RADIUS + 3.0, Color(0, 0, 0, 0.85))
	draw_circle(COST_ORB_CENTER, COST_ORB_RADIUS, COST_COLOR.darkened(0.35))
	draw_circle(COST_ORB_CENTER - Vector2(0, 3), COST_ORB_RADIUS - 5.0, COST_COLOR)
	draw_arc(COST_ORB_CENTER, COST_ORB_RADIUS, 0.0, TAU, 32, Color(UITheme.GOLD_LIGHT, 0.8), 2.0, true)
	var cost_text := str(int(_card["cost"]))
	var font := UITheme.font("heavy")
	var text_width := font.get_string_size(cost_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 32).x
	draw_string_outline(font, COST_ORB_CENTER + Vector2(-text_width / 2.0, 11.0), cost_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 5, Color(0, 0, 0, 0.8))
	draw_string(font, COST_ORB_CENTER + Vector2(-text_width / 2.0, 11.0), cost_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)

func _draw_names(rect: Rect2) -> void:
	var text_right := rect.size.x - RIGHT_MARGIN - COUNT_PLAQUE_SIZE.x - 50.0
	var available := text_right - TEXT_LEFT
	var name_font := UITheme.font("heavy")
	var name_text := ChronicleRow.fit_text(String(_card["name"]), name_font, 28, available)
	var name_position := Vector2(TEXT_LEFT, 40.0)
	draw_string_outline(name_font, name_position, name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 6, Color(0, 0, 0, 0.85))
	draw_string(name_font, name_position, name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UITheme.TEXT)
	var detail_font := UITheme.font("bold")
	var detail_text := ChronicleRow.fit_text(_subtitle, detail_font, 18, available)
	var detail_position := Vector2(TEXT_LEFT, 66.0)
	draw_string_outline(detail_font, detail_position, detail_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.85))
	draw_string(detail_font, detail_position, detail_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, essence_text_color(accent))
	if is_incarnation:
		draw_string(detail_font, Vector2(TEXT_LEFT, 20.0), ENCARNATION_TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.GOLD_LIGHT)

func _draw_copy_count(rect: Rect2) -> void:
	if _gem_layer == null: # champions get their animated gem from the layer on top
		CardView.draw_rarity_gem(self, _gem_center(rect.size), GEM_RADIUS, String(_card["rarity"]), UITheme.GOLD_LIGHT)
	var plaque := Rect2(Vector2(rect.size.x - RIGHT_MARGIN - COUNT_PLAQUE_SIZE.x, (rect.size.y - COUNT_PLAQUE_SIZE.y) / 2.0), COUNT_PLAQUE_SIZE)
	draw_style_box(UITheme.box(Color(0.05, 0.04, 0.08, 0.92), 10, UITheme.GOLD, 2), plaque)
	var count_text := "x%d" % copies
	var font := UITheme.font("heavy")
	var text_width := font.get_string_size(count_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 32).x
	draw_string(font, plaque.position + Vector2((plaque.size.x - text_width) / 2.0, 36.0), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UITheme.GOLD_LIGHT)

func _gem_center(row_size: Vector2) -> Vector2:
	return Vector2(row_size.x - RIGHT_MARGIN - COUNT_PLAQUE_SIZE.x - 26.0, row_size.y / 2.0)
