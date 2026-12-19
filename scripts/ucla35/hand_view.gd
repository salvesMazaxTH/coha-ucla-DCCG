extends Control
## One bottom-cropped fan; hovering uses static resting hit regions to avoid jitter.
signal card_inspected(card_id: String, hand_index: int)
signal card_dragged(index: int, position: Vector2)
signal card_released(index: int, position: Vector2, dragged: bool)
var _playable: Array = []
var _pressed := -1
var _press_point := Vector2.ZERO
var _dragging := false
var _preview_power := false
var touch_layout := false
var _touch_id := -1
var _touch_serial := 0
var _touch_inspected := false
const HOLD_SECONDS := 0.40
const TOUCH_SLOP := 14.0
const HandCard := preload("res://scripts/ucla35/board_card_view.gd")
const CARD_WIDTH := 104.0
const CARD_HEIGHT := 147.0
const WIDTH_STEP := CARD_WIDTH * 0.62
const VISIBLE_SHARE := 0.64
const HOVER_SCALE := 1.11
const HAND_LIMIT := 6
var interaction_enabled := true
var _cards: Array[Control] = []
var _ids: Array = []
var _power_bonuses: Dictionary = {}
var _cost_overrides: Dictionary = {}
var _resting: Array[Dictionary] = []
var _hover := -1
var _motion: Tween

func _ready() -> void:
	clip_contents = true

func enable_power_preview() -> void:
	_preview_power = true
	var current := _ids.duplicate()
	_ids.clear()
	show_hand(current, _power_bonuses, _cost_overrides)

func show_hand(card_ids: Array, power_bonuses: Dictionary = {}, cost_overrides: Dictionary = {}) -> void:
	if _ids == card_ids and _power_bonuses == power_bonuses and _cost_overrides == cost_overrides:
		return
	if is_instance_valid(_motion):
		_motion.kill()
	_hover = -1
	_ids = card_ids.duplicate()
	_power_bonuses = power_bonuses.duplicate()
	_cost_overrides = cost_overrides.duplicate()
	var count := mini(HAND_LIMIT, _ids.size())
	while _cards.size() > count:
		var old: Control = _cards.pop_back()
		remove_child(old)
		old.queue_free()
	while _cards.size() < count:
		var card := HandCard.new()
		add_child(card)
		_cards.append(card)
	_resting.clear()
	var face := Vector2(148, 209) if touch_layout else Vector2(CARD_WIDTH, CARD_HEIGHT)
	var step := face.x * 0.78 if touch_layout else WIDTH_STEP
	var shown := 0.75 if touch_layout else VISIBLE_SHARE
	for index in count:
		var card := _cards[index]
		var k := index - (count - 1) * 0.5
		var angle := deg_to_rad(k * (3.0 if touch_layout else 4.5))
		var pos := Vector2(size.x * 0.5 + k * step - face.x * 0.5, size.y - face.y * shown + k * k * 1.2)
		card.custom_minimum_size = face
		card.size = face
		card.pivot_offset = face * Vector2(0.5, 0.78)
		card.position = pos
		card.rotation = angle
		card.scale = Vector2.ONE
		card.z_index = index
		_resting.append({"position": pos, "rotation": angle})
		var id := String(_ids[index])
		var definition: Dictionary = CardDB.data()["cards"].get(id, {}).duplicate()
		if not definition.is_empty() and not definition.has("power"):
			if _preview_power and definition.get("type", "") == "unit":
				definition["power"] = maxi(1, int(definition.get("atk", 1)))
			else:
				definition["hide_unassigned_power"] = true
		var bonus := int(_power_bonuses.get(id, 0))
		var power := int(definition.get("power", 0)) + bonus
		var live := {"maximum_power": power} if bonus > 0 else {}
		if _cost_overrides.has(id):
			live["effective_cost"] = int(_cost_overrides[id])
		card.present(definition, power, index, live)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_playable(indices: Array, selected: int) -> void:
	_playable = indices.duplicate()
	for i in _cards.size():
		var card = _cards[i]
		card.hand_playable = i in _playable
		card.highlighted = i == selected
		card.queue_redraw()

func _begin_pointer(point: Vector2) -> void:
	_pressed = _index_at(point)
	_press_point = point
	_dragging = false
	if _pressed >= 0:
		get_viewport().set_input_as_handled()

func _move_pointer(point: Vector2) -> void:
	if _pressed >= 0 and _pressed in _playable and point.distance_to(_press_point) > 8:
		_dragging = true
	if _dragging:
		card_dragged.emit(_pressed, point)
		get_viewport().set_input_as_handled()
	else:
		_set_hover(_index_at(point))

func _end_pointer(point: Vector2) -> void:
	if _pressed < 0:
		return
	var index := _pressed
	var was_dragging := _dragging
	_pressed = -1
	_dragging = false
	get_viewport().set_input_as_handled()
	if was_dragging:
		card_released.emit(index, point, true)
	elif index in _playable:
		card_released.emit(index, point, false)
	else:
		_on_card_inspected(index)

func _touch_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_id >= 0 or not interaction_enabled or _index_at(event.position) < 0:
				return
			_touch_id = event.index
			_touch_serial += 1
			_touch_inspected = false
			_begin_pointer(event.position)
			var serial := _touch_serial
			var index := _pressed
			var id := String(_ids[index])
			get_tree().create_timer(HOLD_SECONDS).timeout.connect(func():
				if serial != _touch_serial or _touch_id < 0 or _dragging or _pressed != index or not interaction_enabled or not is_visible_in_tree():
					return
				if index >= _ids.size() or String(_ids[index]) != id:
					return
				_touch_inspected = true
				_pressed = -1
				_on_card_inspected(index))
		elif event.index == _touch_id:
			_touch_id = -1
			_touch_serial += 1
			get_viewport().set_input_as_handled()
			if not _touch_inspected and not event.canceled and interaction_enabled:
				_end_pointer(event.position)
			else:
				_pressed = -1
				_dragging = false
	elif event is InputEventScreenDrag and event.index == _touch_id:
		get_viewport().set_input_as_handled()
		if _touch_inspected or not interaction_enabled or _pressed < 0:
			return
		if event.position.distance_to(_press_point) > TOUCH_SLOP:
			_touch_serial += 1
			if _pressed in _playable:
				_dragging = true
			else:
				_pressed = -1
		if _dragging:
			card_dragged.emit(_pressed, event.position)

func _input(event: InputEvent) -> void:
	if touch_layout:
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			if is_visible_in_tree():
				_touch_input(event)
			return
		if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
			return
	if not interaction_enabled or not is_visible_in_tree() or _cards.is_empty():
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		_move_pointer(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_inspect_at(event.position)
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) or event is InputEventScreenTouch:
		if event.pressed:
			_begin_pointer(event.position)
		else:
			_end_pointer(event.position)

func _inspect_at(viewport_point: Vector2) -> void:
	var index := _index_at(viewport_point)
	if index >= 0:
		get_viewport().set_input_as_handled()
		_on_card_inspected(index)

func _index_at(viewport_point: Vector2) -> int:
	var mouse := get_global_transform_with_canvas().affine_inverse() * viewport_point
	if not Rect2(Vector2.ZERO, size).has_point(mouse):
		return -1
	for i in range(_cards.size() - 1, -1, -1):
		var pivot := _cards[i].pivot_offset
		var idle: Dictionary = _resting[i]
		var resting_position: Vector2 = idle.position
		var local := (mouse - resting_position - pivot).rotated(-float(idle.rotation)) + pivot
		if Rect2(Vector2.ZERO, _cards[i].size).has_point(local):
			return i
	if _hover >= 0:
		var raised := _cards[_hover]
		var local_point := raised.get_global_transform_with_canvas().affine_inverse() * viewport_point
		if Rect2(Vector2.ZERO, raised.size).has_point(local_point):
			return _hover
	return -1

func _set_hover(index: int, animate := true) -> void:
	if index == _hover or index >= _cards.size():
		return
	_hover = index
	if is_instance_valid(_motion):
		_motion.kill()
	if animate:
		_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in _cards.size():
		var card := _cards[i]
		var idle: Dictionary = _resting[i]
		var pos: Vector2 = idle.position
		var angle: float = idle.rotation
		var magnification := 1.0
		card.z_index = i
		if i == _hover:
			magnification = HOVER_SCALE
			angle = 0.0
			card.z_index = 20
			# Keep the center of the resting face fixed horizontally while it straightens.
			var pivot := card.pivot_offset
			var rest_center := pos + pivot + (card.size * 0.5 - pivot).rotated(float(idle.rotation))
			var x := rest_center.x - card.size.x * magnification * 0.5
			pos = Vector2(x, size.y - card.size.y * magnification - 5.0) + pivot * (magnification - 1.0)
		if animate:
			_motion.tween_property(card, "position", pos, 0.14)
			_motion.tween_property(card, "rotation", angle, 0.14)
			_motion.tween_property(card, "scale", Vector2.ONE * magnification, 0.14)
		else:
			card.position = pos
			card.rotation = angle
			card.scale = Vector2.ONE * magnification

func _on_card_inspected(index: int) -> void:
	if index >= 0 and index < _ids.size():
		card_inspected.emit(String(_ids[index]), index)
