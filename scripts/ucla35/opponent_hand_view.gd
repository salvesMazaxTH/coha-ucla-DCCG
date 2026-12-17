extends Control
## Only the public hand size is accepted here. No card identity or inspection crosses this boundary.
const CARD_SCALE := 0.82
const STEP := 59.0
const HAND_LIMIT := 6
var _backs: Array[CardView] = []

func _ready() -> void:
	clip_contents = true

func show_count(count: int) -> void:
	count = clampi(count, 0, HAND_LIMIT)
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
		back.pivot_offset = back.size * 0.5
		back.position = Vector2(size.x * 0.5 + distance * STEP - back.size.x * 0.5, -back.size.y + 49.0 - distance * distance * 1.15)
		back.rotation = PI - deg_to_rad(distance * 4.5)
