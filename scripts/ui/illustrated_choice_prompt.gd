extends VBoxContainer
## Illustrates different paths, not permission to run one optional effect.
## Presentation only: the caller owns legality, cancellation, and targets.

const ACCENTS := [Color("#cbb2ef"), Color("#94cbd9"), Color("#edc985"), Color("#a1cfb8")]

func setup(card_id: String, title: String, subtitle: String, options: Array, pick: Callable, cancel: Callable = Callable(), commander_rules := false) -> VBoxContainer:
	name = "IllustratedChoicePrompt"
	add_theme_constant_override("separation", 13)
	var source := String(CardDB.card(card_id).get("name", card_id)).to_upper()
	add_child(_label(source, 16, Color("#cbb8e1"), "bold"))
	add_child(_label(title, 35, UITheme.GOLD_LIGHT, "title_bold"))
	add_child(_label(CommanderWording.render(subtitle, commander_rules), 19, UITheme.TEXT_DIM, "body"))
	var rail := ColorRect.new()
	rail.custom_minimum_size = Vector2(144, 1)
	rail.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rail.color = Color(UITheme.GOLD, 0.38)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rail)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	for i in options.size():
		row.add_child(_tile(card_id, options[i], i, options.size(), pick.bind(i), commander_rules))
	if cancel.is_valid():
		var back := Button.new()
		back.text = "CANCELAR"
		back.custom_minimum_size = Vector2(230, 49)
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		back.pressed.connect(cancel)
		add_child(back)
	return self


func _tile(card_id: String, option: Dictionary, index: int, count: int, on_pick: Callable, commander_rules := false) -> Button:
	var accent: Color = ACCENTS[index % ACCENTS.size()]
	var selectable := bool(option.get("enabled", true))
	var note := CommanderWording.render(String(option.get("detail", "")), commander_rules)
	var heading := String(option.get("title", ""))
	var why := String(option.get("reason", "Indisponível."))
	var width := 284.0 if count >= 3 else 338.0
	var tile := Button.new()
	tile.name = "ChoiceTile%d" % index
	tile.custom_minimum_size = Vector2(width, 403)
	tile.disabled = not selectable
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if selectable else Control.CURSOR_ARROW
	tile.accessibility_name = heading
	tile.accessibility_description = note if selectable else why
	tile.tooltip_text = note if selectable else why
	tile.add_theme_stylebox_override("normal", _surface(accent, false, false))
	tile.add_theme_stylebox_override("hover", _surface(accent, true, false))
	tile.add_theme_stylebox_override("pressed", _surface(accent.lightened(0.12), true, false))
	tile.add_theme_stylebox_override("disabled", _surface(accent, false, true))
	var focus_style := _surface(accent.lightened(0.34), true, false)
	focus_style.draw_center = false
	tile.add_theme_stylebox_override("focus", focus_style)
	tile.pressed.connect(on_pick)
	var inset := MarginContainer.new()
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 13)
	tile.add_child(inset)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 7)
	inset.add_child(col)
	col.add_child(_label("◈    %02d    ◈" % (index + 1), 14, Color(accent, 0.8), "bold"))
	var art := Control.new()
	var card := CardView.new().setup(card_id, {}, 1.19)
	card.commander_rules = commander_rules
	card.locked = not selectable
	card.lock_in = 1.0 if card.locked else 0.0
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.custom_minimum_size = card.size
	col.add_child(art)
	art.add_child(card)
	var h := _label(heading, 24, accent if selectable else UITheme.TEXT_DIM, "title_bold")
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.custom_minimum_size = Vector2(width - 32, 52)
	col.add_child(h)
	var body := _label(note if selectable else why, 17, UITheme.TEXT if selectable else UITheme.TEXT_DIM, "body")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(width - 32, 55)
	col.add_child(body)
	_ignore_mouse(inset)
	return tile


func _surface(accent: Color, hovered: bool, locked: bool) -> StyleBoxFlat:
	var color := Color("#201a32") if hovered else Color("#11101c")
	var border := Color(accent, 0.19 if locked else (0.93 if hovered else 0.57))
	var surface := UITheme.box(color, 13, border, 2, 14)
	surface.shadow_color = Color(accent, 0.17) if hovered else Color("#07060da8")
	return surface


func _label(value: String, px: int, color: Color, face: String) -> Label:
	var result := Label.new()
	result.text = value
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.add_theme_font_override("font", UITheme.font(face))
	result.add_theme_font_size_override("font_size", px)
	result.add_theme_color_override("font_color", color)
	return result


func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_mouse(child)
