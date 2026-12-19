extends "res://scripts/ucla35/visual/field_card_view.gd"
const KeywordMedals := preload("res://scripts/ucla35/keyword_medals.gd")
const PowerDamageBadge := preload("res://scripts/ucla35/visual/power_damage_badge.gd")
var _medals: Control
var _power_damage_badge: Control
var _presented: Array = []
var _artifact_durability := -1

signal context_inspected
var separate_inspection := false
var show_board_readiness := false
var is_battlefield_slot := false
var native_touch := false

var ability_glow := false:
	set(value):
		if ability_glow != value:
			ability_glow = value
			queue_redraw()

func _draw() -> void:
	super._draw()
	if show_board_readiness and _artifact_durability >= 0:
		var point := Vector2(size.x - 17.0, 18.0)
		draw_circle(point, 14, Color("#20152a"), true, -1, true)
		draw_arc(point, 13.5, 0, TAU, 28, Color("#d4a5ff"), 1.5, true)
		var font := UI.font("heavy")
		var text := str(_artifact_durability)
		var px := 20
		var text_width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		draw_string(font, point + Vector2(-0.5 * text_width, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("#f2deff"))
	if not ability_glow:
		return
	# UCLA 1's activation color and four soft graduated edge bands.
	var purple := Color("#c07bff")
	for index in range(4, 0, -1):
		draw_style_box(UI.box(Color.TRANSPARENT, 9, Color(purple, 0.12 + (4 - index) * 0.16), 2), Rect2(Vector2.ZERO, size).grow(index * 2.0))

func _gui_input(event: InputEvent) -> void:
	if native_touch and event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		return
	if separate_inspection and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed and occupied:
			context_inspected.emit()
			accept_event()
		return
	super._gui_input(event)


func _ready() -> void:
	_medals = KeywordMedals.new()
	_medals.below_cost_badge = show_board_readiness
	_medals.visible = not show_board_readiness
	_medals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_medals)
	_medals.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_power_damage_badge = PowerDamageBadge.new()
	_power_damage_badge.name = "PowerDamageBadge"
	add_child(_power_damage_badge)
	_power_damage_badge.hide()

func _draw_keyword_badges(_definition: Dictionary, _sx: float, _sy: float) -> void:
	# Keep the extended UCLA 3 face but do not draw its smaller keyword icons.
	pass

func present(definition: Dictionary, power: int, column: int, live: Dictionary = {}) -> void:
	var key := [definition, power, column, live]
	if _presented == key:
		return
	_presented = key.duplicate(true)
	if show_board_readiness:
		_show_readiness(not definition.is_empty(), live)
	_artifact_durability = int(live.get("durability", -1)) if definition.get("type", "") == "artifact" else -1
	damage_marked = maxi(0, int(live.get("damage", 0)))
	_power_damage_badge.hide()
	if definition.is_empty():
		set_card("", 0, 0, false, "", false, "ESPAÇO %d" % (column + 1), "", true, false)
	else:
		var face := definition.duplicate()
		face["board_power_only"] = show_board_readiness
		face["board_art_brightness"] = 0.65 if show_board_readiness and bool(live.get("summoning_sick", false)) else 1.0
		face["battlefield_power_scale"] = (1.40 if native_touch else 1.25) if is_battlefield_slot else (1.15 if native_touch else 1.0)
		face["visual_statuses"] = {"poison": int(live.get("poison", 0)), "bleeding": int(live.get("bleeding", 0)), "frozen": bool(live.get("frozen", false))}
		var keywords: Array = face.get("keywords", [])
		face["keywords"] = keywords.filter(func(k): return not CardDB.retired_ucla35_keyword(k))
		if face.get("type", "") == "unit":
			face["type"] = "creature"
		if not face.has("domains") and not face.has("domain"):
			face["domain"] = face.get("essence", "")
		var art_path := String(face.get("art", face.get("portrait", "")))
		if not art_path.is_empty() and not art_path.begins_with("res://"):
			art_path = "res://assets/portraits/" + art_path
		face["rules_text"] = String(face.get("rules_text", face.get("text", "")))
		if face.get("type") == "creature":
			var printed := int(face.get("power", maxi(1, int(face.get("atk", power)))))
			var maximum := int(live.get("maximum_power", power + damage_marked))
			face["printed_power"] = printed
			if not show_board_readiness and live.has("maximum_power") and (damage_marked > 0 or maximum != printed or power != maximum):
				_power_damage_badge.setup(damage_marked, maximum, power, printed)
				_power_damage_badge.show()
		set_card(String(face.get("name", "")), int(live.get("effective_cost", face.get("cost", 0))), power, true, face.rules_text,
			false, "", "", true, true, art_path, face)
	# Use the live shield, not the printed keyword: spent shields stay off and granted ones show.
	set_protection_shields(show_board_readiness and not definition.is_empty() and bool(live.get("shield", false)), false)
	_medals.present(definition, live)

func _show_readiness(has_card: bool, live: Dictionary) -> void:
	var exhausted := has_card and bool(live.get("exhausted", false))
	var sick := has_card and bool(live.get("summoning_sick", false))
	pivot_offset = size * 0.5
	rotation_degrees = 12.0 if exhausted else 0.0
	# Keep the tilted silhouette inside its column without shifting its center.
	scale = Vector2.ONE * 0.89 if exhausted else Vector2.ONE
	self_modulate = Color("#a0a4b1") if exhausted or sick else Color.WHITE
