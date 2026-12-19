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
var formation_hand := false
var _touch_id := -1
var _touch_serial := 0
var _touch_inspected := false
const HOLD_SECONDS := 0.40
const TOUCH_SLOP := 14.0
const HandCard := preload("res://scripts/ucla35/board_card_view.gd")
const CARD_WIDTH := 144.0
const CARD_HEIGHT := 204.0
const WIDTH_STEP := CARD_WIDTH * 0.79
const VISIBLE_SHARE := 0.72
const HOVER_SCALE := 1.11
const HAND_LIMIT := 6
const FORMATION_PAGE_SIZE := 12
const FORMATION_MAX_SPAN := 862.0
var _page := 0
var _previous_page: Button
var _page_indicator: Label
var _next_page: Button
var _selected := -1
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

func _first_visible() -> int:
	return _page * FORMATION_PAGE_SIZE if formation_hand else 0

func _last_visible() -> int:
	return mini(_first_visible() + FORMATION_PAGE_SIZE, _cards.size()) if formation_hand else _cards.size()

func _page_count() -> int:
	return maxi(1, ceili(float(_cards.size()) / FORMATION_PAGE_SIZE))

func _update_pager() -> void:
	if not formation_hand or _page_count() <= 1:
		if is_instance_valid(_page_indicator):
			for node in [_previous_page, _page_indicator, _next_page]:
				node.hide()
		return
	if not is_instance_valid(_page_indicator):
		_previous_page = Button.new()
		_previous_page.text = "‹"
		_previous_page.tooltip_text = "Ver as cartas anteriores da mão"
		_previous_page.pressed.connect(_change_page.bind(-1))
		_next_page = Button.new()
		_next_page.text = "›"
		_next_page.tooltip_text = "Ver as próximas cartas da mão"
		_next_page.pressed.connect(_change_page.bind(1))
		_page_indicator = Label.new()
		_page_indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_page_indicator.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_page_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page_indicator.add_theme_font_size_override("font_size", 15)
		_page_indicator.add_theme_color_override("font_color", Color("#fff0b8"))
		for node in [_previous_page, _page_indicator, _next_page]:
			node.theme = UITheme.make()
			add_child(node)
			node.z_index = 25
	_previous_page.position = Vector2(size.x - 248, size.y - 69)
	_previous_page.size = Vector2(51, 51)
	_page_indicator.position = _previous_page.position + Vector2(51, 0)
	_page_indicator.size = Vector2(106, 51)
	_next_page.position = _page_indicator.position + Vector2(106, 0)
	_next_page.size = Vector2(51, 51)
	_page_indicator.text = "%d cartas\n%d / %d" % [_cards.size(), _page + 1, _page_count()]
	_previous_page.disabled = _page == 0
	_next_page.disabled = _page + 1 >= _page_count()
	for node in [_previous_page, _page_indicator, _next_page]:
		node.show()

func _change_page(step: int) -> void:
	if _pressed >= 0 or _dragging or not interaction_enabled:
		return
	var next := clampi(_page + step, 0, _page_count() - 1)
	if next == _page:
		return
	_page = next
	_arrange_hand()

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
	var count := _ids.size() if formation_hand else mini(HAND_LIMIT, _ids.size())
	while _cards.size() > count:
		var old: Control = _cards.pop_back()
		remove_child(old)
		old.queue_free()
	while _cards.size() < count:
		var card := HandCard.new()
		add_child(card)
		_cards.append(card)
	_page = clampi(_page, 0, _page_count() - 1) if formation_hand else 0
	_arrange_hand()

func _arrange_hand() -> void:
	if is_instance_valid(_motion):
		_motion.kill()
	_hover = -1
	_resting.clear()
	_resting.resize(_cards.size())
	var first := _first_visible()
	var last := _last_visible()
	var count := last - first
	var face := Vector2(148, 209) if touch_layout else Vector2(CARD_WIDTH, CARD_HEIGHT)
	var step := face.x * 0.78 if touch_layout else WIDTH_STEP
	var shown := 0.75 if touch_layout else VISIBLE_SHARE
	if formation_hand and count > 1:
		step = minf(step, (minf(FORMATION_MAX_SPAN, size.x * 0.63) - face.x) / (count - 1))
	var fan_scale := minf(1.0, 5.0 / maxf(1.0, count - 1)) if formation_hand else 1.0
	for index in _cards.size():
		var card := _cards[index]
		card.visible = index >= first and index < last
		if not card.visible:
			continue
		var page_index := index - first
		var k := page_index - (count - 1) * 0.5
		var angle := deg_to_rad(k * fan_scale * (3.0 if touch_layout else 3.5))
		var pos := Vector2(size.x * 0.5 + k * step - face.x * 0.5, size.y - face.y * shown + k * k * fan_scale * fan_scale * 1.2)
		card.custom_minimum_size = face
		card.size = face
		card.pivot_offset = face * Vector2(0.5, 0.78)
		card.position = pos
		card.rotation = angle
		card.scale = Vector2.ONE
		card.z_index = page_index
		_resting[index] = {"position": pos, "rotation": angle}
		var id := String(_ids[index])
		var definition: Dictionary = preload("res://scripts/ucla35/format_card_text.gd").definition(CardDB.data()["cards"].get(id, {}), "formation" if formation_hand else "standard")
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
		card.hand_playable = index in _playable
		card.highlighted = index == _selected
	_update_pager()

func set_playable(indices: Array, selected: int) -> void:
	_playable = indices.duplicate()
	_selected = selected
	for i in range(_first_visible(), _last_visible()):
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
	for i in range(_last_visible() - 1, _first_visible() - 1, -1):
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
	if index == _hover or (index >= 0 and (index < _first_visible() or index >= _last_visible())):
		return
	_hover = index
	if is_instance_valid(_motion):
		_motion.kill()
	if animate:
		_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in range(_first_visible(), _last_visible()):
		var card := _cards[i]
		var idle: Dictionary = _resting[i]
		var pos: Vector2 = idle.position
		var angle: float = idle.rotation
		var magnification := 1.0
		card.z_index = i - _first_visible()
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
