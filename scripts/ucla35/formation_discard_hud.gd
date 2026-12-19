extends ColorRect
## Modal Formation cleanup, showing all cards including temporary draw overflow.
signal discard_requested(seat: int, indices: Array)
signal card_inspected(id: String)

const UI := preload("res://scripts/ucla35/visual/theme.gd")
const CardFace := preload("res://scripts/ucla35/board_card_view.gd")

var _seat := -1
var _hand: Array = []
var _excess := 0
var _selected: Array[int] = []
var _picks: Array[Button] = []
var _cards: HBoxContainer
var _status: Label
var _confirm: Button
var _submitting := false

func _ready() -> void:
	size = Vector2(1440, 1130)
	color = Color("#080a14cc")
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 44 # Standard card inspection is drawn at 45.
	theme = UITheme.make()
	var panel := Panel.new()
	panel.position = Vector2(160, 346)
	panel.size = Vector2(1120, 417)
	panel.add_theme_stylebox_override("panel", UI.box(Color("#151b29"), 16, Color("#8e744a"), 2, 18))
	add_child(panel)
	_label(panel, "DESCARTE · FIM DO TURNO", Rect2(20, 15, 1080, 42), 29, UI.GOLD_LIGHT)
	_status = _label(panel, "", Rect2(20, 60, 1080, 41), 23, Color("#f6eee3"))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(36, 112)
	scroll.size = Vector2(1048, 222)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_cards = HBoxContainer.new()
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 14)
	scroll.add_child(_cards)
	_confirm = Button.new()
	_confirm.theme_type_variation = "PrimaryButton"
	_confirm.position = Vector2(380, 351)
	_confirm.size = Vector2(360, 51)
	_confirm.text = "CONFIRMAR DESCARTE"
	_confirm.pressed.connect(_submit)
	panel.add_child(_confirm)
	hide()

func _label(parent: Control, value: String, rect: Rect2, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UI.font("heavy"))
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label

func present(seat: int, hand: Array, excess: int) -> void:
	if excess <= 0:
		dismiss()
		return
	var rebuild := not visible or _seat != seat or _hand != hand or _excess != excess
	_seat = seat
	_excess = excess
	_submitting = false
	if rebuild:
		_hand = hand.duplicate()
		_selected.clear()
		_picks.clear()
		for old in _cards.get_children():
			_cards.remove_child(old)
			old.queue_free()
		for index in _hand.size():
			_add_card(index, String(_hand[index]))
	_sync()
	show()

func dismiss() -> void:
	_seat = -1
	_selected.clear()
	hide()

func _add_card(index: int, id: String) -> void:
	var tile := Control.new()
	tile.custom_minimum_size = Vector2(112, 202)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.add_child(tile)
	var definition := CardDB.card(id)
	var card := CardFace.new()
	card.size = Vector2(112, 159)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(card)
	card.present(definition, int(definition.get("power", 0)), index)
	var button := Button.new()
	button.flat = true
	button.size = card.size
	button.tooltip_text = String(definition.get("name", id))
	button.pressed.connect(_toggle.bind(index))
	tile.add_child(button)
	_picks.append(button)
	var inspect := Button.new()
	inspect.text = "VER"
	inspect.position = Vector2(0, 162)
	inspect.size = Vector2(112, 35)
	inspect.pressed.connect(func(): card_inspected.emit(id))
	tile.add_child(inspect)

func _toggle(index: int) -> void:
	if not visible or _submitting or index < 0 or index >= _hand.size():
		return
	if index in _selected:
		_selected.erase(index)
	elif _selected.size() < _excess:
		_selected.append(index)
	_sync()

func _sync() -> void:
	var selected := _selected.size()
	_status.text = "Escolha %d %s para ficar com 7 na mão.  (%d/%d)" % [_excess, "carta" if _excess == 1 else "cartas", selected, _excess]
	_confirm.disabled = selected != _excess or _submitting
	for index in _picks.size():
		var picked := index in _selected
		var button := _picks[index]
		button.text = "✓" if picked else ""
		button.add_theme_font_override("font", UI.font("heavy"))
		button.add_theme_font_size_override("font_size", 38)
		button.add_theme_color_override("font_color", UI.GOLD_LIGHT)
		button.add_theme_color_override("font_outline_color", Color("#131016"))
		button.add_theme_constant_override("outline_size", 5)
		var outline: StyleBox = UI.box(Color("#94724260"), 8, Color("#ffdc85"), 3) if picked else StyleBoxEmpty.new()
		button.add_theme_stylebox_override("normal", outline)
		button.add_theme_stylebox_override("hover", UI.box(Color("#42628c47"), 8, Color("#9dc6ff"), 2) if not picked else outline)
		button.flat = not picked

func _submit() -> void:
	if not visible or _submitting or _selected.size() != _excess or _seat not in [0, 1]:
		return
	_submitting = true
	_sync()
	discard_requested.emit(_seat, _selected.duplicate())
