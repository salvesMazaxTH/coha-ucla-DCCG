extends Control
## Only the public hand size is accepted here. No card identity or inspection crosses this boundary.
const CARD_SCALE := 0.82
const STEP := 59.0
const HAND_LIMIT := 6
const FORMATION_BACK_LIMIT := 7
var formation_hand := false
var _overflow_count: Label
var _backs: Array[CardView] = []

func _ready() -> void:
	clip_contents = true

func show_count(count: int) -> void:
	var public_count := maxi(0, count)
	count = mini(public_count, FORMATION_BACK_LIMIT if formation_hand else HAND_LIMIT)
	_update_overflow_count(public_count)
	if count == _backs.size():
		return
	while _backs.size() > count:
		var obsolete: CardView = _backs.pop_back()
		remove_child(obsolete)
		obsolete.queue_free()
	while _backs.size() < count:
		var back := CardView.new().setup("", {}, CARD_SCALE)
		back.face_down = true
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(back)
		_backs.append(back)
	for i in count:
		var back := _backs[i]
		var distance := i - (count - 1) * 0.5
		var spread := STEP * 0.83 if formation_hand else STEP
		back.pivot_offset = back.size * 0.5
		back.position = Vector2(size.x * 0.5 + distance * spread - back.size.x * 0.5, -back.size.y + 49.0 - distance * distance * 1.15)
		back.rotation = PI - deg_to_rad(distance * 4.5)

func _update_overflow_count(count: int) -> void:
	if not formation_hand or count <= FORMATION_BACK_LIMIT:
		if is_instance_valid(_overflow_count):
			_overflow_count.hide()
		return
	if not is_instance_valid(_overflow_count):
		_overflow_count = Label.new()
		_overflow_count.position = Vector2(8, 31)
		_overflow_count.size = Vector2(120, 26)
		_overflow_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overflow_count.add_theme_font_override("font", UITheme.font("heavy"))
		_overflow_count.add_theme_font_size_override("font_size", 19)
		_overflow_count.add_theme_color_override("font_color", Color("#fff0b8"))
		_overflow_count.add_theme_color_override("font_shadow_color", Color("#0a0c12"))
		_overflow_count.add_theme_constant_override("shadow_offset_y", 2)
		add_child(_overflow_count)
		_overflow_count.z_index = 10
	_overflow_count.text = "%d cartas" % count
	_overflow_count.show()
