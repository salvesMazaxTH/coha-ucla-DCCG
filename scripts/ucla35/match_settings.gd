extends ColorRect
## One non-pausing, modal options panel for the UCLA 3.5 match.
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const PANE := Vector2(608, 574)
signal dismissed
signal concede_requested
signal return_requested
signal fullscreen_requested

class GearButton extends Button:
	func _draw() -> void:
		var center := size * 0.5
		var ink := Color("#f6e4ad") if is_hovered() else Color("#b5d7ff")
		for tooth in 8:
			var angle := TAU * float(tooth) / 8.0
			var aim := Vector2.RIGHT.rotated(angle)
			draw_line(center + aim * 12, center + aim * 18, ink, 5, true)
		draw_arc(center, 12.5, 0.0, TAU, 40, ink, 3.5, true)
		draw_arc(center, 4.8, 0.0, TAU, 28, ink, 2.0, true)

var concede: Button
var leave: Button
var fullscreen: Button
var _close: Button
var _music_toggle: CheckButton
var _sfx_toggle: CheckButton
var _music_slider: HSlider
var _sfx_slider: HSlider
var _music_value: Label
var _sfx_value: Label

func _ready() -> void:
	size = Vector2(1440, 1130)
	color = Color("#080c17b8")
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 72
	theme = UI.make()
	var panel := Panel.new()
	panel.name = "MatchSettingsPanel"
	panel.position = (size - PANE) * 0.5
	panel.size = PANE
	panel.add_theme_stylebox_override("panel", UI.box(Color("#141f31"), 18, Color("#8eacc9"), 1, 22))
	add_child(panel)
	_label(panel, "PAINEL DA PARTIDA", Vector2(28, 22), 18, Color("#b7d4f0"))
	_label(panel, "Configurações", Vector2(28, 47), 42, UI.GOLD_LIGHT)
	_close = _button(panel, "Fechar", Vector2(465, 29), Vector2(116, 42), dismissed.emit)
	_label(panel, "ÁUDIO", Vector2(28, 120), 17, Color("#b7d4f0"))
	_make_audio_row(panel, true, 150)
	_make_audio_row(panel, false, 219)
	_label(panel, "TELA E PARTIDA", Vector2(28, 310), 17, Color("#b7d4f0"))
	fullscreen = _button(panel, "Tela cheia", Vector2(28, 343), Vector2(552, 49), fullscreen_requested.emit)
	fullscreen.name = "MatchFullscreen"
	leave = _button(panel, "Voltar ao menu principal", Vector2(28, 407), Vector2(552, 49), return_requested.emit)
	leave.name = "MatchReturnWithoutConceding"
	concede = _button(panel, "Conceder partida", Vector2(28, 471), Vector2(552, 49), concede_requested.emit)
	concede.name = "ConcedeMatch"
	concede.add_theme_color_override("font_color", Color("#ffb3aa"))
	var detail := _label(panel, "Conceder dá a vitória ao oponente.", Vector2(32, 527), 18, Color("#c5d2e2"))
	detail.tooltip_text = detail.text
	gui_input.connect(func(event: InputEvent):
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
			accept_event()
			dismissed.emit())
	hide()

func _label(parent: Control, value: String, at: Vector2, pixels: int, ink: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UI.font("heavy"))
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label

func _button(parent: Control, caption: String, at: Vector2, bounds: Vector2, pressed: Callable) -> Button:
	var button := Button.new()
	button.position = at
	button.size = bounds
	button.text = caption
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button

func _make_audio_row(panel: Control, music_channel: bool, y: float) -> void:
	var caption := "Música" if music_channel else "Efeitos sonoros"
	var toggle := CheckButton.new()
	toggle.text = caption
	toggle.name = "MusicEnabled" if music_channel else "EffectsEnabled"
	toggle.position = Vector2(28, y)
	toggle.size = Vector2(221, 56)
	toggle.add_theme_font_size_override("font_size", 23)
	panel.add_child(toggle)
	var slider := HSlider.new()
	slider.name = "MusicVolume" if music_channel else "EffectsVolume"
	slider.position = Vector2(274, y + 8)
	slider.size = Vector2(241, 42)
	slider.max_value = 100.0
	slider.step = 5.0
	slider.tooltip_text = "Volume: " + caption
	panel.add_child(slider)
	var meter := _label(panel, "", Vector2(527, y + 14), 22, Color("#d8e8fa"))
	toggle.toggled.connect(func(en: bool):
		var audio := _audio(music_channel)
		if audio:
			audio.call("set_enabled", en)
		_play_effect("ui_toggle"))
	slider.value_changed.connect(func(value: float):
		var audio := _audio(music_channel)
		if audio:
			audio.call("set_volume", value / 100.0)
		meter.text = "%d%%" % roundi(value))
	slider.drag_ended.connect(func(_changed: bool): _play_effect("ui_click"))
	if music_channel:
		_music_toggle = toggle
		_music_slider = slider
		_music_value = meter
	else:
		_sfx_toggle = toggle
		_sfx_slider = slider
		_sfx_value = meter

func open(can_concede: bool, online: bool, can_leave: bool, can_fullscreen: bool) -> void:
	var music := _audio(true)
	var effects := _audio(false)
	_music_toggle.set_pressed_no_signal(music != null and bool(music.call("is_enabled")))
	_sfx_toggle.set_pressed_no_signal(effects != null and bool(effects.call("is_enabled")))
	_music_slider.set_value_no_signal(float(music.call("get_volume")) * 100.0 if music else 0.0)
	_sfx_slider.set_value_no_signal(float(effects.call("get_volume")) * 100.0 if effects else 0.0)
	_music_value.text = "%d%%" % roundi(_music_slider.value)
	_sfx_value.text = "%d%%" % roundi(_sfx_slider.value)
	concede.disabled = not can_concede
	leave.disabled = not can_leave
	leave.tooltip_text = "Sai da mesa sem conceder. A sala pode ser retomada enquanto estiver disponível." if online else "Encerra a mesa local sem registrar concessão."
	fullscreen.disabled = not can_fullscreen
	refresh_fullscreen()
	show()
	_close.grab_focus()

func refresh_fullscreen() -> void:
	var on := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	fullscreen.text = "Sair da tela cheia (F11)" if on else "Tela cheia (F11)"

func _audio(music_channel: bool) -> Node:
	return get_node_or_null("/root/Music" if music_channel else "/root/Sfx")

func _play_effect(id: String) -> void:
	var sfx := _audio(false)
	if sfx:
		sfx.call("play", id)
