extends Control
## Corpo da Crônica: poço escuro com a lista rolável de linhas. É persistente (o main o destaca da tela antes
## de reconstruí-la e o devolve depois), então as linhas já criadas são reaproveitadas e só as novas animam.

signal card_clicked(card_id: String)

const UI := preload("res://scripts/ui/ui_theme.gd")
const Row := preload("res://scripts/ui/chronicle_row.gd")

const VISIBLE_ROWS := 80
const WELL_COLOR := Color(0, 0, 0, 0.35)
const FADE_COLOR := Color(0.022, 0.018, 0.036)
const FADE_HEIGHT := 18
const SCROLL_SECONDS := 0.38

var _scroll: ScrollContainer
var _rows_box: VBoxContainer
var _empty_note: Label
var _rows: Dictionary = {} ## seq -> Row
var _seen_seq := -1
var _scroll_tween: Tween


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	var well := Panel.new()
	well.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_theme_stylebox_override("panel", UI.box(WELL_COLOR, 6))
	add_child(well)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = 3
	_scroll.offset_right = -3
	_scroll.offset_top = 3
	_scroll.offset_bottom = -3
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_style_scrollbar(_scroll.get_v_scroll_bar())
	add_child(_scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", 2)
	_scroll.add_child(_rows_box)
	_empty_note = Label.new()
	_empty_note.text = "Nada aconteceu ainda."
	_empty_note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_empty_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty_note.add_theme_font_override("font", UI.font("body"))
	_empty_note.add_theme_font_size_override("font_size", 14)
	_empty_note.add_theme_color_override("font_color", Color(UI.TEXT, 0.4))
	add_child(_empty_note)
	var fade := Control.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	fade.offset_left = 3
	fade.offset_right = -9
	fade.offset_top = 3
	fade.offset_bottom = 3 + FADE_HEIGHT
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.draw.connect(_draw_top_fade.bind(fade))
	add_child(fade)


func _style_scrollbar(bar: VScrollBar) -> void:
	bar.custom_minimum_size.x = 6
	var track := UI.box(Color(1, 1, 1, 0.04), 3)
	var grabber := UI.box(Color(UI.GOLD, 0.4), 3)
	var grabber_hover := UI.box(Color(UI.GOLD, 0.8), 3)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", grabber)
	bar.add_theme_stylebox_override("grabber_highlight", grabber_hover)
	bar.add_theme_stylebox_override("grabber_pressed", grabber_hover)


func _draw_top_fade(fade: Control) -> void:
	for line in FADE_HEIGHT:
		var alpha := 0.9 * pow(1.0 - float(line) / FADE_HEIGHT, 1.6)
		fade.draw_rect(Rect2(0, line, fade.size.x, 1), Color(FADE_COLOR, alpha))


## Sincroniza com as entradas do log. Linhas já mostradas são reaproveitadas; só as novas são criadas
## (animadas quando acontecem depois da última sincronização).
func show_entries(entries: Array) -> void:
	var start := maxi(0, entries.size() - VISIBLE_ROWS)
	var live: Dictionary = {}
	var added := 0
	for index in range(start, entries.size()):
		var entry: Dictionary = entries[index]
		var seq := int(entry.get("seq", -1))
		live[seq] = true
		if _rows.has(seq):
			continue
		var row := Row.new()
		row.setup(entry, seq > _seen_seq and _seen_seq >= 0)
		row.card_clicked.connect(card_clicked.emit)
		_rows_box.add_child(row)
		_rows[seq] = row
		added += 1
	for seq in _rows.keys():
		if not live.has(seq):
			_rows[seq].queue_free()
			_rows.erase(seq)
	# Ordem por seq (novas entram sempre no fim, mas garante a ordem após podas).
	var ordered := _rows.keys()
	ordered.sort()
	for position in ordered.size():
		_rows_box.move_child(_rows[ordered[position]], position)
	if not entries.is_empty():
		_seen_seq = maxi(_seen_seq, int(entries[entries.size() - 1].get("seq", -1)))
	_empty_note.visible = _rows.is_empty()
	if added > 0:
		_scroll_to_end.call_deferred(_seen_seq < 0 or added == _rows.size())


func clear() -> void:
	for row in _rows.values():
		row.queue_free()
	_rows.clear()
	_seen_seq = -1
	_empty_note.visible = true


## Rola até a última linha. Na primeira carga (ou ao reabrir) pula direto; nas seguintes desliza com ease.
func _scroll_to_end(instant: bool) -> void:
	await get_tree().process_frame
	if not is_instance_valid(_scroll):
		return
	var bar := _scroll.get_v_scroll_bar()
	var target := int(maxf(0.0, bar.max_value - bar.page))
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	if instant or not is_visible_in_tree():
		_scroll.scroll_vertical = target
		return
	_scroll_tween = create_tween()
	_scroll_tween.tween_property(_scroll, "scroll_vertical", target, SCROLL_SECONDS).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Chamado quando a aba é exibida: garante que o fim da lista esteja visível.
func reveal() -> void:
	_scroll_to_end.call_deferred(true)
