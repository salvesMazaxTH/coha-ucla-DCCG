extends Control
## Adapted from UCLA 2's DecklistView: summary, mana curve and two columns of card rows.
signal card_chosen(card_id: String)

const UI := preload("res://scripts/ui/ui_theme.gd")
const Face := preload("res://scripts/ui/card_face.gd")
var deck: Dictionary
var catalog: Dictionary

func setup(deck_data: Dictionary, cards: Dictionary) -> void:
	deck = deck_data
	catalog = cards

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			queue_free())
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var window := PanelContainer.new()
	window.custom_minimum_size = Vector2(minf(get_viewport_rect().size.x - 60, 1360), minf(get_viewport_rect().size.y - 60, 940))
	var box := UI.box(Color("#0e0c14"), 14, Color(UI.GOLD, 0.7), 2, 40)
	box.set_content_margin_all(28)
	window.add_theme_stylebox_override("panel", box)
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(window)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	window.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 30)
	column.add_child(header)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(texts)
	texts.add_child(_text("LISTA DO DECK", 15, UI.GOLD, "title_bold"))
	texts.add_child(_text(String(deck.get("name", "")), 40, UI.GOLD_LIGHT, "title_bold"))
	texts.add_child(_text(_counts_line(), 18, UI.TEXT_DIM, "bold"))
	var curve := Control.new()
	curve.custom_minimum_size = Vector2(290, 140)
	curve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curve.draw.connect(func(): _draw_curve(curve))
	header.add_child(curve)
	var close := Button.new()
	close.text = "✕"
	close.custom_minimum_size = Vector2(60, 60)
	close.tooltip_text = "Fechar a lista."
	close.pressed.connect(queue_free)
	header.add_child(close)
	var divider := ColorRect.new()
	divider.color = Color(UI.GOLD, 0.45)
	divider.custom_minimum_size.y = 2
	column.add_child(divider)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	var cards: Dictionary = deck.get("cards", {})
	var ids: Array = cards.keys()
	ids.sort_custom(func(a, b):
		var ca: Dictionary = catalog.get(a, {})
		var cb: Dictionary = catalog.get(b, {})
		return int(ca.get("cost", 0)) < int(cb.get("cost", 0)) if int(ca.get("cost", 0)) != int(cb.get("cost", 0)) else String(ca.get("name", a)) < String(cb.get("name", b)))
	var rows := ceili(ids.size() / 2.0)
	for row in rows:
		for col in 2:
			var i := col * rows + row
			if i < ids.size():
				grid.add_child(_card_row(String(ids[i]), int(cards[ids[i]])))

func _counts_line() -> String:
	var total := 0
	var creatures := 0
	var spells := 0
	for id in deck.get("cards", {}):
		var copies := int(deck["cards"][id])
		total += copies
		if String(catalog.get(id, {}).get("type", "")) == "creature":
			creatures += copies
		else:
			spells += copies
	return "%d cartas · %d Criaturas · %d Feitiços" % [total, creatures, spells]

func _draw_curve(canvas: Control) -> void:
	var counts := [0, 0, 0, 0, 0, 0, 0, 0]
	for id in deck.get("cards", {}):
		var slot := clampi(int(catalog.get(id, {}).get("cost", 0)), 0, 7)
		counts[slot] += int(deck["cards"][id])
	var tallest := 1
	for count in counts:
		tallest = maxi(tallest, count)
	var font := UI.font("bold")
	for slot in counts.size():
		var left := 15.0 + slot * 34.0
		var height: float = 92.0 * int(counts[slot]) / tallest
		if counts[slot] > 0:
			canvas.draw_rect(Rect2(left + 4, 114 - height, 26, height), Color("#4a9a3c") if String(deck.get("id", "")) == "raizes_do_trovao" else Color("#cf4a20"))
			canvas.draw_string(font, Vector2(left, 110 - height), str(counts[slot]), HORIZONTAL_ALIGNMENT_CENTER, 34, 15, UI.TEXT)
		canvas.draw_string(font, Vector2(left, 134), "7+" if slot == 7 else str(slot), HORIZONTAL_ALIGNMENT_CENTER, 34, 17, UI.TEXT_DIM)
	canvas.draw_line(Vector2(15, 114), Vector2(285, 114), Color(UI.GOLD, 0.5), 2)

func _card_row(id: String, copies: int) -> Control:
	var card: Dictionary = catalog.get(id, {})
	var row := Button.new()
	row.custom_minimum_size = Vector2(300, 84)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.clip_contents = true
	row.tooltip_text = "Ver carta"
	row.pressed.connect(func(): card_chosen.emit(id))
	var art := TextureRect.new()
	var path := String(card.get("art", ""))
	if ResourceLoader.exists(path):
		art.texture = load(path)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(art)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.04, 0.035, 0.06, 0.95), Color(0.04, 0.035, 0.06, 0.4)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(shade)
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 12)
	row.add_child(line)
	var cost := Control.new()
	cost.custom_minimum_size = Vector2(75, 84)
	cost.draw.connect(func(): Face.draw_gem(cost, "orb", Vector2(40, 42), 25, UI.MANA, str(int(card.get("cost", 0))), Color.WHITE, 1.0))
	line.add_child(cost)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(names)
	var name_label := _text(String(card.get("name", id)), 24, UI.TEXT, "heavy")
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(name_label)
	var kind := "Criatura · Poder %d" % int(card.get("power", 0)) if String(card.get("type", "")) == "creature" else "Feitiço"
	names.add_child(_text(kind, 17, UI.GOLD, "bold"))
	var count := _text("x%d" % copies, 28, UI.GOLD_LIGHT, "heavy")
	count.custom_minimum_size.x = 72
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(count)
	return row

func _text(value: String, font_size: int, color: Color, font_kind: String) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", UI.font_for_text(font_kind, value))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		queue_free()
		get_viewport().set_input_as_handled()

