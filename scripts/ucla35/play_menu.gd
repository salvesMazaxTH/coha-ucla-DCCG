extends Control
## Local 3.5 launch flow. It never reads or writes the UCLA 1 account or deck store.
const Board := preload("res://scenes/ucla35_board.tscn")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const PREBUILTS := preload("res://data/ucla35/prebuilts.json")
const SIZE := Vector2(1440, 820)
const IDS := ["farol", "brasa"]
const COLORS := [Color("#7caccb"), Color("#e28256")]

var _menu: Control
var _home: Control
var _picker: Control
var _board: Control
var _play: Button
var _back: Button
var _fullscreen_menu: Button
var _fullscreen_board: Button
var _deck_buttons: Array[Button] = []
var _error: Label

func _ready() -> void:
	theme = UI.make()
	_menu = Control.new()
	_menu.size = SIZE
	add_child(_menu)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#10131d")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(bg)
	_home = _page("Home")
	_picker = _page("DeckSelection")
	_build_home()
	_build_picker()
	_fullscreen_menu = _make_fullscreen_button(_menu, Rect2(1160, 36, 238, 52))
	_show_home()
	resized.connect(_fit)
	_fit()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		_toggle_fullscreen()

func _is_fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func _fullscreen_caption() -> String:
	return "SAIR DA TELA CHEIA (F11)" if _is_fullscreen() else "TELA CHEIA (F11)"

func _make_fullscreen_button(parent: Control, rect: Rect2) -> Button:
	var button := _button(parent, _fullscreen_caption(), rect, _toggle_fullscreen)
	button.add_theme_font_size_override("font_size", 19)
	button.focus_mode = Control.FOCUS_NONE
	button.visible = not OS.has_feature("mobile")
	return button

func _toggle_fullscreen() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if _is_fullscreen() else Window.MODE_FULLSCREEN
	_sync_fullscreen_buttons.call_deferred()

func _sync_fullscreen_buttons() -> void:
	for button in [_fullscreen_menu, _fullscreen_board]:
		if is_instance_valid(button):
			button.text = _fullscreen_caption()

func _fit() -> void:
	var zoom := minf(size.x / SIZE.x, size.y / SIZE.y)
	_menu.scale = Vector2.ONE * zoom
	_menu.position = (size - SIZE * zoom) / 2.0
	_sync_fullscreen_buttons()

func _page(page_name: String) -> Control:
	var page := Control.new()
	page.name = page_name
	page.size = SIZE
	_menu.add_child(page)
	return page

func _label(parent: Control, value: String, rect: Rect2, color: Color, pixels: int, face: String = "heavy", center := false) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_override("font", UI.font_for_text(face, value))
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, rect: Rect2, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", 25)
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button

func _build_home() -> void:
	for i in IDS.size():
		var d: Dictionary = PREBUILTS.data[IDS[i]]
		_art(_home, d, Rect2(Vector2(i * SIZE.x / 2.0, 0), Vector2(SIZE.x / 2.0, SIZE.y)))
	var tint := ColorRect.new()
	tint.size = SIZE
	tint.color = Color(0.05, 0.06, 0.095, 0.78)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(tint)
	_label(_home, "UCLA 3.5", Rect2(0, 224, SIZE.x, 100), UI.GOLD_LIGHT, 100, "title_bold", true)
	_label(_home, "Controle mais campos nos checkpoints. Conquiste três estrelas.", Rect2(0, 352, SIZE.x, 52), UI.TEXT, 30, "body", true)
	_play = _button(_home, "JOGAR", Rect2(555, 468, 330, 76), _show_picker)

func _build_picker() -> void:
	_button(_picker, "VOLTAR", Rect2(42, 36, 150, 52), _show_home)
	_label(_picker, "Escolha seu deck", Rect2(0, 48, SIZE.x, 66), UI.GOLD_LIGHT, 52, "title_bold", true)
	_label(_picker, "Partida local • 15 cartas distintas • sem comandante", Rect2(0, 124, SIZE.x, 35), UI.TEXT_DIM, 26, "body", true)
	for i in IDS.size():
		var d: Dictionary = PREBUILTS.data[IDS[i]]
		var panel := Panel.new()
		panel.position = Vector2(150 + i * 594, 190)
		panel.size = Vector2(546, 555)
		panel.add_theme_stylebox_override("panel", UITheme.box(Color("#1a2030"), 12, COLORS[i].darkened(0.32), 2))
		_picker.add_child(panel)
		_art(panel, d, Rect2(8, 8, 530, 277))
		_label(panel, d.domain_label, Rect2(27, 305, 490, 34), COLORS[i], 26)
		_label(panel, d.label, Rect2(27, 346, 490, 42), UI.GOLD_LIGHT, 37, "heavy")
		var desc := _label(panel, d.desc, Rect2(28, 401, 490, 74), UI.TEXT, 25, "body")
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_deck_buttons.append(_button(panel, "JOGAR COM ESTE DECK", Rect2(28, 488, 490, 50), _start_local.bind(i)))
	_error = _label(_picker, "", Rect2(40, 752, 1360, 60), Color("#f59191"), 24, "bold", true)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _art(parent: Control, data: Dictionary, rect: Rect2) -> void:
	var art := TextureRect.new()
	art.position = rect.position
	art.size = rect.size
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	var texture := CardView.art_for_canvas(art, String(CardDB.card(data.featured).get("art", "")), rect.size.x)
	if texture != null:
		var crop := AtlasTexture.new()
		crop.atlas = texture
		crop.region = CardView.art_source_rect(texture.get_size(), rect.size, {}, 0.5, 0.10)
		art.texture = crop

func _show_home() -> void:
	_home.show()
	_picker.hide()
	_play.grab_focus()

func _show_picker() -> void:
	_home.hide()
	_picker.show()
	_error.text = ""
	_deck_buttons[0].grab_focus()

func _start_local(index: int) -> void:
	if is_instance_valid(_board) or index < 0 or index >= IDS.size():
		return
	var own: Dictionary = PREBUILTS.data[IDS[index]]
	var opponent: Dictionary = PREBUILTS.data[IDS[1 - index]]
	var board := Board.instantiate()
	board.name = "LocalMatch"
	add_child(board)
	var errors: Array[String] = board.start_match(own.cards, own.domains, opponent.cards, opponent.domains, randi_range(0, 1), randi())
	if not errors.is_empty():
		board.queue_free()
		_error.text = "\n".join(errors)
		return
	_board = board
	board.leave_after_result.connect(_leave_match_to_menu)
	board.enable_local_play()
	_menu.hide()
	_back = _button(board._canvas, "SAIR DA MESA", Rect2(48, 952, 196, 48), _leave_board)
	_fullscreen_board = _make_fullscreen_button(board._canvas, Rect2(48, 1005, 238, 43))

func _leave_board() -> void:
	if not is_instance_valid(_board):
		return
	remove_child(_board)
	_board.queue_free()
	_board = null
	_fullscreen_board = null
	_menu.show()
	_show_picker()

func _leave_match_to_menu() -> void:
	_leave_board()
	_show_home()
