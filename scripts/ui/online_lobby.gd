extends Control
signal create_requested
signal join_requested(code: String)
signal resume_requested
signal back_requested
signal address_changed(url: String)
const UI := preload("res://scripts/ui/ui_theme.gd")
var server_address := ""
var room_code := ""
var can_resume := false
var message := ""
var server_settings := false
const ROOM_CODE_LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ"
var code_input: LineEdit

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.panel(14))
	panel.custom_minimum_size = Vector2(660, 0)
	center.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	panel.add_child(body)
	_label(body, "SERVIDOR" if server_settings else "ENTRAR NA SALA" if room_code.is_empty() else "SALA ONLINE", 44)
	_label(body, message if not message.is_empty() else "Crie uma sala ou entre com o código do oponente.", 19)
	if not room_code.is_empty():
		_label(body, "CÓDIGO DA SALA", 18)
		_label(body, room_code, 72)
		_button(body, "COPIAR CÓDIGO", _copy_code)
		_label(body, "Aguardando o oponente…", 20)
	elif not server_settings and not message.ends_with("…"):
		var code := LineEdit.new()
		code_input = code
		code.placeholder_text = "CÓDIGO DA SALA (4 LETRAS)"
		code.max_length = 4
		code.alignment = HORIZONTAL_ALIGNMENT_CENTER
		code.add_theme_font_size_override("font_size", 48)
		code.custom_minimum_size.y = 72
		body.add_child(code)
		var grid := GridContainer.new()
		grid.columns = 8
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		body.add_child(grid)
		for letter in ROOM_CODE_LETTERS:
			var key := Button.new()
			key.text = letter
			key.custom_minimum_size = Vector2(68, 60)
			key.add_theme_font_size_override("font_size", 26)
			key.pressed.connect(_type_letter.bind(letter))
			grid.add_child(key)
		var erase := Button.new()
		erase.text = "⌫"
		erase.custom_minimum_size = Vector2(68, 60)
		erase.pressed.connect(_erase_letter)
		grid.add_child(erase)
		code.text_submitted.connect(_submit)
		_button(body, "ENTRAR NA SALA", _join.bind(code))
		if can_resume:
			_button(body, "RETOMAR PARTIDA", _resume)
	var server := LineEdit.new()
	server.text = server_address
	server.placeholder_text = "ws://endereço-do-servidor:8072"
	server.custom_minimum_size.y = 44
	server.editable = room_code.is_empty()
	server.text_changed.connect(_address)
	body.add_child(server)
	_button(body, "‹ VOLTAR", _back)

func _label(body: Control, text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI.font_for_text("title_bold", text))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", UI.GOLD_LIGHT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(label)

func _button(body: Control, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 52
	button.pressed.connect(callback)
	body.add_child(button)

func _copy_code() -> void:
	DisplayServer.clipboard_set(room_code)

func _create() -> void:
	create_requested.emit()

func _join(code: LineEdit) -> void:
	join_requested.emit(code.text.strip_edges().to_upper())

func _resume() -> void:
	resume_requested.emit()

func _back() -> void:
	back_requested.emit()

func _address(url: String) -> void:
	address_changed.emit(url)

func _type_letter(letter: String) -> void:
	if code_input.text.length() < 4:
		code_input.text += letter

func _erase_letter() -> void:
	code_input.text = code_input.text.substr(0, maxi(0, code_input.text.length() - 1))

func _submit(_text: String) -> void:
	_join(code_input)
