extends GridContainer
## Three-column deck projection. One real CardView per card identity, not per copy.
## The same component can be rendered without editor buttons for a shareable full-deck image.

signal inspect_requested(card_id: String)
signal add_requested(card_id: String)
signal remove_requested(card_id: String)

const COLUMNS := 3
const GAP := 10
const BACK_OFFSET := 4
var _scale := 1.0
var _commander_rules := false
var _editable := true
var _ucla35_stat_badges := false
var _tiles := {}

func setup(width: float, commander_rules: bool, editable := true, ucla35_stat_badges := false) -> void:
	name = &"DeckCardGrid"
	columns = COLUMNS
	add_theme_constant_override("h_separation", GAP)
	add_theme_constant_override("v_separation", 14)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_scale = floorf((width - GAP * (COLUMNS - 1)) / COLUMNS - BACK_OFFSET * 2) / CardView.BASE.x
	_commander_rules = commander_rules
	_editable = editable
	_ucla35_stat_badges = ucla35_stat_badges


func show_deck(cards: Dictionary, reserved: String, can_add := Callable(), can_remove := Callable()) -> void:
	var ids := DeckDB.sorted_cards(cards).keys()
	if not reserved.is_empty() and (_commander_rules or cards.has(reserved)):
		ids.erase(reserved)
		ids.push_front(reserved)
	for card_id in _tiles.keys():
		if not ids.has(card_id):
			var stale: Control = _tiles[card_id]["tile"]
			remove_child(stale)
			stale.queue_free()
			_tiles.erase(card_id)
	for index in ids.size():
		var id: String = ids[index]
		var is_reserved := id == reserved
		var count := int(cards.get(id, 0)) if not (is_reserved and _commander_rules) else 1
		if not _tiles.has(id):
			_tiles[id] = _make_tile(id)
		var entry: Dictionary = _tiles[id]
		var tile: Control = entry["tile"]
		if tile.get_index() != index:
			move_child(tile, index)
		(entry["badge"] as Label).text = ("CMD" if _commander_rules else "ENC") if is_reserved else "×%d" % count
		(entry["badge_wrap"] as Control).visible = is_reserved or count > 1
		(entry["badge_wrap"] as Control).tooltip_text = (
			"No Santuário, fora do deck de compra" if is_reserved else "%d no deck de compra" % count
		)
		(entry["back_one"] as Control).visible = count >= 2
		(entry["back_two"] as Control).visible = count >= 3
		if _editable:
			(entry["controls"] as Control).visible = not is_reserved
			(entry["plus"] as Button).disabled = is_reserved or (can_add.is_valid() and not bool(can_add.call(id)))
			(entry["minus"] as Button).disabled = is_reserved or (can_remove.is_valid() and not bool(can_remove.call(id)))


func _make_tile(card_id: String) -> Dictionary:
	var tile := Control.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := CardView.BASE * _scale
	tile.custom_minimum_size = face + Vector2(BACK_OFFSET * 2, BACK_OFFSET * 2 + (40.0 if _editable else 0.0))
	add_child(tile)
	var back_two := _back(tile, face, BACK_OFFSET * 2)
	var back_one := _back(tile, face, BACK_OFFSET)
	var card := CardView.new().setup(card_id, {}, _scale)
	card.ucla35_stat_badges = _ucla35_stat_badges
	card.commander_rules = _commander_rules
	card.set_process(false)
	if _editable:
		card.left_clicked.connect(func(_v: CardView): inspect_requested.emit(card_id))
		card.right_clicked.connect(func(_v: CardView): inspect_requested.emit(card_id))
	else:
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(card)
	var badge_wrap := PanelContainer.new()
	badge_wrap.position = Vector2(roundf((face.x - 44.0) * 0.5), 5)
	badge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_wrap.add_theme_stylebox_override("panel", UITheme.box(Color("#111018", 0.96), 6, Color("#b89a62"), 1, 3))
	tile.add_child(badge_wrap)
	var badge := Label.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(38, 18)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", UITheme.font("heavy"))
	badge.add_theme_font_size_override("font_size", 14)
	badge.add_theme_color_override("font_color", UITheme.GOLD_LIGHT)
	badge_wrap.add_child(badge)
	var entry := {"tile": tile, "card": card, "badge": badge, "badge_wrap": badge_wrap, "back_one": back_one, "back_two": back_two}
	if _editable:
		var bar := HBoxContainer.new()
		bar.position = Vector2(0, face.y + 12.0)
		bar.size.x = face.x
		bar.add_theme_constant_override("separation", 5)
		tile.add_child(bar)
		var minus := _button("−", "Remover uma cópia", func(): remove_requested.emit(card_id))
		var plus := _button("+", "Adicionar uma cópia", func(): add_requested.emit(card_id))
		bar.add_child(minus)
		bar.add_child(plus)
		entry.merge({"controls": bar, "plus": plus, "minus": minus})
	return entry


func _back(tile: Control, face: Vector2, offset: int) -> Panel:
	var back := Panel.new()
	back.position = Vector2(offset, offset)
	back.size = face
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", UITheme.box(Color("#25202a"), 8, Color("#896b40"), 1))
	tile.add_child(back)
	return back


func _button(caption: String, hint: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.tooltip_text = hint
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 32
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	return b
