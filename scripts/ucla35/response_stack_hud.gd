extends Control
## Public stack, top first. The marked aim is the declared target, not a damage forecast.
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const BoardCard := preload("res://scripts/ucla35/board_card_view.gd")
const FormatCardText := preload("res://scripts/ucla35/format_card_text.gd")
const AREAS := ["Esquerda", "Direita", "Centro"]
const TEAM := [Color("#9dd2ff"), Color("#ffab9c")]
const GOLD := Color("#eed591")
const WIDTH := 350.0
const BASE_HEIGHT := 64.0
const CARD_HEIGHT := 201.0
const CARD_DIMENSIONS := Vector2(124, 176)
const INFO_X := 153.0
const DETAIL_ROW := 76.0

var _header: Label
var _title: Label
var _summary: Label
var _note: Label
var _face: BoardCard
var _board: Control
var _history := ScrollContainer.new()
var _rows := VBoxContainer.new()
var _items: Array = []
var _aim: Array[Control] = []
var _accent := GOLD
var _view_key := []
var _expanded := false
var _armed := false
var _armed_face := false
var _pulse_tween: Tween
var _pulse := 0.0:
	set(value):
		_pulse = value
		queue_redraw()

func _ready() -> void:
	size = Vector2(WIDTH, BASE_HEIGHT)
	z_index = 37
	mouse_filter = Control.MOUSE_FILTER_STOP
	_header = _line(Rect2(13, 3, WIDTH - 26, 17), 15, GOLD)
	_title = _line(Rect2(13, 17, WIDTH - 26, 27), 25, Color("#fff9eb"))
	_summary = _line(Rect2(13, 42, WIDTH - 26, 20), 19, Color("#dbe7f7"))
	_note = _line(Rect2(INFO_X, 165, WIDTH - INFO_X - 11, 23), 16, Color("#acbcd5"))
	_note.text = "Ver carta completa"
	_note.hide()
	_face = _create_face(self, Vector2(12, 12), CARD_DIMENSIONS)
	_face.name = "TopCardFace"
	_face.hide()
	_history.position = Vector2(13, BASE_HEIGHT + 4)
	_history.size.x = WIDTH - 24
	_history.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_history)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 4)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_history.add_child(_rows)
	_history.hide()
	hide()

func _line(box: Rect2, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.position = box.position
	label.size = box.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UI.font("heavy"))
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_shadow_color", Color("#060913"))
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
	return label

func has_card_face() -> bool:
	return visible and is_instance_valid(_face) and _face.visible

func _create_face(parent: Control, at: Vector2, dims: Vector2) -> BoardCard:
	var face := BoardCard.new()
	face.position = at
	face.custom_minimum_size = dims
	face.size = dims
	parent.add_child(face)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return face

func _show_face(face: BoardCard, definition: Dictionary) -> void:
	face.present(definition, int(definition.get("power", 0)), 0)

func _reflow(card_image: bool) -> void:
	var x := INFO_X if card_image else 13.0
	for line in [_header, _title, _summary]:
		line.position.x = x
		line.size.x = WIDTH - x - 12.0
	_header.position.y = 12.0 if card_image else 3.0
	_header.add_theme_font_size_override("font_size", 21 if card_image else 15)
	_title.position.y = 42.0 if card_image else 17.0
	_title.add_theme_font_size_override("font_size", 20 if card_image else 25)
	_summary.position.y = 84.0 if card_image else 42.0
	_summary.size.y = 73.0 if card_image else 20.0
	_summary.add_theme_font_size_override("font_size", 23 if card_image else 19)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if card_image else TextServer.AUTOWRAP_OFF
	_summary.max_lines_visible = 3 if card_image else 1
	_summary.vertical_alignment = VERTICAL_ALIGNMENT_TOP if card_image else VERTICAL_ALIGNMENT_CENTER
	_note.visible = card_image
	_face.visible = card_image
	_history.position.y = _base_height() + 4.0

func _base_height() -> float:
	return CARD_HEIGHT if _face.visible else BASE_HEIGHT

func sync(board: Control) -> void:
	_board = board
	var stack: Array = board._priority.stack
	var offered: int = board._priority.offered_seat()
	var end_step: bool = stack.is_empty() and board._priority.combat_requested and offered >= 0
	if board._online_authority or board._winner >= 0 or (stack.is_empty() and not end_step):
		hide()
		_aim.clear()
		_items.clear()
		_view_key.clear()
		_expanded = false
		_armed = false
		return
	var hotseat: bool = board._hotseat and not board._online_sender.is_valid()
	var key: Array = [offered, end_step, hotseat, board._pending_enter_target.has("counter_tax")]
	var items: Array = []
	for i in range(stack.size() - 1, -1, -1):
		var item: Dictionary = stack[i]
		var detail := _describe(board, item, hotseat)
		items.append(detail)
		key.append([item.get("sid", -1), detail.title, detail.summary, detail.aim])
	_items = items
	if key == _view_key and visible:
		queue_redraw()
		return
	var changed_top: bool = key.is_empty() or _view_key.is_empty() or (key.size() > 4 and (_view_key.size() <= 4 or key[4] != _view_key[4]))
	_view_key = key
	show()
	if end_step:
		_reflow(false)
		_header.text = "PILHA  ·  VAZIA"
		_title.text = "Fim do turno"
		_summary.text = "Nenhum efeito aguardando resolução."
		_aim.clear()
		_accent = GOLD
	else:
		var top: Dictionary = _items[0]
		var side: int = top.side
		var definition: Dictionary = top.definition
		var card_image := not definition.is_empty()
		_reflow(card_image)
		var source: String = String(top.kind) + (" · " + _owner(side, hotseat).to_upper() if side in [0, 1] else "")
		var suffix := "  ▾" if _items.size() > 1 else ""
		_header.text = "PILHA  ·  %d%s" % [_items.size(), suffix] if card_image else "PILHA  ·  %d  ·  %s%s" % [_items.size(), source, suffix]
		if card_image:
			_show_face(_face, definition)
			_title.text = "DEIXAR ANULAR OU PAGAR" if board._pending_enter_target.has("counter_tax") else source
		else:
			_title.text = top.title
		_summary.text = top.summary
		_aim.assign(top.aim)
		_accent = TEAM[side] if side in [0, 1] else GOLD
	_summary.add_theme_color_override("font_color", _accent.lightened(0.27))
	var transcript := PackedStringArray()
	for item: Dictionary in _items:
		transcript.append("%s · %s
%s" % [item.title, item.kind, item.summary])
	tooltip_text = "

".join(transcript) if not transcript.is_empty() else _summary.text
	_refresh_expanded()
	if changed_top and DisplayServer.get_name() != "headless":
		if is_instance_valid(_pulse_tween):
			_pulse_tween.kill()
		_pulse = 1.0
		_pulse_tween = create_tween()
		_pulse_tween.tween_property(self, "_pulse", 0.0, 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _refresh_expanded() -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	if _items.size() < 2:
		_expanded = false
	var shown := mini(_items.size() - 1, 3) if _expanded else 0
	size.y = _base_height() + shown * DETAIL_ROW + (5.0 if shown > 0 else 0.0)
	_history.visible = shown > 0
	_history.size.y = shown * DETAIL_ROW
	if shown <= 0:
		queue_redraw()
		return
	for i in range(1, _items.size()):
		var item: Dictionary = _items[i]
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = DETAIL_ROW - 4
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rows.add_child(row)
		if not item.definition.is_empty():
			var thumbnail := _create_face(row, Vector2.ZERO, Vector2(45, 64))
			_show_face(thumbnail, item.definition)
		var line := Label.new()
		line.text = "%d · %s
%s" % [i + 1, item.title, item.summary]
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_theme_font_override("font", UI.font("bold"))
		line.add_theme_font_size_override("font_size", 18)
		line.add_theme_color_override("font_color", Color("#dce5f4"))
		row.add_child(line)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or event.position.y > _base_height():
		return
	var on_face := has_card_face() and _face.get_rect().has_point(event.position)
	if event.pressed:
		_armed = on_face or _items.size() > 1
		_armed_face = on_face
	elif _armed:
		_armed = false
		if _armed_face and on_face and is_instance_valid(_board):
			_board.open_card_overlay(_items[0].id)
		elif not _armed_face and not on_face and _items.size() > 1:
			_expanded = not _expanded
			_refresh_expanded()
	accept_event()

func _owner(side: int, hotseat: bool) -> String:
	if side not in [0, 1]:
		return ""
	if hotseat:
		return "Jogador %d" % (side + 1)
	return "Seu lado" if side == 0 else "Oponente"

func _zone_name(zone: int) -> String:
	return AREAS[zone] if zone in [0, 1, 2] else "Retaguarda"

func _card_name(item: Dictionary) -> String:
	var id := String(item.get("id", ""))
	return String(CardDB.card(id).get("name", "Efeito"))

func _unit_aim(board: Control, target: Vector3i) -> Dictionary:
	if target.x not in [0, 1] or not board._slots.has(target):
		return {}
	var data: Dictionary = board._combat_board.get(target, {})
	var name := String(data.get("definition", {}).get("name", ""))
	var zone := _zone_name(target.y)
	return {"label":zone if name.is_empty() else "%s · %s" % [name, zone], "control":board._slots[target]}

func _describe(board: Control, item: Dictionary, hotseat: bool) -> Dictionary:
	var source: Variant = item.get("source")
	var side := int(item.get("seat", source.x if source is Vector3i else -1))
	var title := _card_name(item)
	var id := String(item.get("id", ""))
	var kind := "HABILIDADE" if item.has("activated_action") else ("GATILHO" if bool(item.get("automatic_trigger", false)) else ("CRIATURA" if bool(item.get("unit_play", false)) else "FEITIÇO"))
	var aim: Array[Control] = []
	var summary := ""
	var target: Variant = item.get("target")
	var chosen: Array = item.get("chosen", [])
	if item.has("target_serial") and target == null:
		for slot: Vector3i in board._combat_board:
			if int(board._combat_board[slot].live.get("esther_ready_serial", -1)) == int(item.target_serial):
				target = slot
				break
	if target == null and source is Vector3i and item.get("activated_action") == "push_opposite":
		var opposite: Vector3i = board._opposite_slot(source)
		if board._combat_board.has(opposite):
			target = opposite
	if target is Vector3i:
		var visible_target := _unit_aim(board, target)
		if not visible_target.is_empty():
			var verb := "Entra em" if kind == "CRIATURA" else ("Sacrifício" if id == "pacto_de_mortalha" else "Alvo")
			summary = "%s: %s" % [verb, visible_target.label]
			aim.append(visible_target.control)
	elif id in ["negacao_de_neraqa", "contracorrente", "oferenda_ao_vazio"] and target is int:
		var countered: Dictionary = board._priority.stack_item(target)
		summary = "Alvo na Pilha: %s" % (_card_name(countered) if not countered.is_empty() else "efeito indisponível")
	elif id == "pira_mundo" and target is int and target in [0, 1, 2, 3, 4]:
		if target < 3:
			summary = "Área: campo %s" % _zone_name(target)
			aim.append(board._field_arenas[target])
		else:
			var reserve_seat: int = target - 3
			summary = "Área: Retaguarda · %s" % _owner(reserve_seat, hotseat)
			aim.append(board._reserve_panels[reserve_seat])
	elif id == "julgamento_da_era_afogada":
		summary = "Área: todos os campos de batalha"
		aim.assign(board._field_arenas)
	elif not chosen.is_empty():
		var names := PackedStringArray()
		for slot in chosen:
			if not slot is Vector3i:
				continue
			var hit := _unit_aim(board, slot)
			if not hit.is_empty():
				aim.append(hit.control)
				names.append(hit.label.get_slice(" · ", 0))
		if not names.is_empty():
			summary = "Alvos: " + ", ".join(names)
	elif item.has("field") and int(item.field) in [0, 1, 2]:
		var field := int(item.field)
		summary = "Área: campo %s" % _zone_name(field)
		aim.append(board._field_arenas[field])
	if summary.is_empty():
		summary = "%s · sem alvo declarado" % _owner(side, hotseat)
	return {"id":id, "definition":FormatCardText.definition(CardDB.card(id).merged({"id":id},true), board._match_format), "title":title, "summary":summary, "kind":kind, "side":side, "aim":aim}

func _draw() -> void:
	if not visible:
		return
	var local := get_global_transform_with_canvas().affine_inverse()
	for card: Control in _aim:
		if not is_instance_valid(card) or not card.is_visible_in_tree():
			continue
		var matrix := local * card.get_global_transform_with_canvas()
		var p := PackedVector2Array([matrix * Vector2.ZERO, matrix * Vector2(card.size.x, 0), matrix * card.size, matrix * Vector2(0, card.size.y)])
		var anchor := Vector2(22, _base_height() - 3)
		var endpoint := (p[0] + p[1]) * 0.5
		if _aim.size() == 1:
			draw_line(anchor, endpoint, Color("#060913"), 5.0, true)
			draw_line(anchor, endpoint, Color(_accent, 0.60 + _pulse * 0.23), 2.0, true)
			var back := (anchor - endpoint).normalized() * 11.0
			var perpendicular := back.orthogonal() * 0.44
			draw_colored_polygon(PackedVector2Array([endpoint, endpoint + back + perpendicular, endpoint + back - perpendicular]), _accent)
		draw_colored_polygon(p, Color(_accent, 0.04 + _pulse * 0.03))
		p.append(p[0])
		draw_polyline(p, Color(_accent, 0.85 + 0.13 * _pulse), 2.7, true)
		draw_circle(endpoint, 3.6, _accent, true, -1, true)
	var outer := PackedVector2Array([Vector2(7, 0), Vector2(size.x - 7, 0), Vector2(size.x, 7), Vector2(size.x, size.y - 7), Vector2(size.x - 7, size.y), Vector2(7, size.y), Vector2(0, size.y - 7), Vector2(0, 7)])
	draw_colored_polygon(outer, Color("#101725"))
	var full := has_card_face()
	if full:
		draw_rect(Rect2(INFO_X - 7, 8, size.x - INFO_X, 32), Color("#242d43"))
		draw_line(Vector2(INFO_X - 7, 10), Vector2(INFO_X - 7, CARD_HEIGHT - 11), Color(_accent, 0.26), 1.0, true)
		draw_line(Vector2(INFO_X, 74), Vector2(size.x - 15, 74), Color(_accent, 0.35), 1.0, true)
	else:
		draw_rect(Rect2(2, 2, size.x - 4, 18), Color("#242d43"))
	outer.append(outer[0])
	draw_polyline(outer, Color(_accent, 0.65 + 0.33 * _pulse), 1.6, true)
	if _expanded:
		draw_line(Vector2(10, _base_height()), Vector2(size.x - 10, _base_height()), Color(_accent, 0.40), 1.0, true)
