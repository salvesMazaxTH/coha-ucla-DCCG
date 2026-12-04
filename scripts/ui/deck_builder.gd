extends Control

signal closed
signal decks_changed
const UI = preload("res://scripts/ui/ui_theme.gd")
const Rules = preload("res://scripts/game/game_rules.gd")
const CardView = preload("res://scripts/game/field_card_view.gd")
const SAVE_PATH = "user://custom_decks.json"
var catalog: Dictionary = {}
var decks: Dictionary = {}
var editing := ""
var cards: Dictionary = {}
var deck_name := ""
var search := ""
var notice := ""

func setup(all_cards: Dictionary) -> void:
	catalog = all_cards
	if FileAccess.file_exists(SAVE_PATH):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if saved is Dictionary:
			decks = saved
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_list()

func _label(value: String, size: int, color: Color = UI.TEXT) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", UI.font("title_bold" if size >= 30 else "bold"))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(value: String, callback: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = value
	b.theme_type_variation = &"PrimaryButton" if primary else &"Button"
	b.custom_minimum_size = Vector2(130, 48)
	b.pressed.connect(callback)
	return b

func _page(title: String, back: Callable) -> VBoxContainer:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var bg := ColorRect.new()
	bg.color = Color("#0e0c14")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(_button("‹ MENU", back))
	var heading := _label(title, 40, UI.GOLD_LIGHT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(heading)
	page.add_child(head)
	return page

func _show_list() -> void:
	var page := _page("MEUS DECKS", func(): closed.emit(); queue_free())
	page.add_child(_label("Monte, edite e guarde seus decks com as mesmas regras das partidas.", 18, UI.TEXT_DIM))
	page.add_child(_label("Modo convidado · Seus decks ficam salvos neste dispositivo.", 20, UI.GOLD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	list.add_child(_button("+ NOVO DECK", func():
		editing = "custom_" + str(Time.get_unix_time_from_system()).replace(".", "_")
		cards = {}
		deck_name = "Novo deck"
		notice = ""
		_show_editor(), true))
	for id in decks:
		var deck: Dictionary = decks[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var title := _label(String(deck.get("name", "Deck")), 24, UI.GOLD_LIGHT)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		row.add_child(_button("EDITAR", func():
			editing = String(id)
			cards = deck.get("cards", {}).duplicate(true)
			deck_name = String(deck.get("name", "Deck"))
			notice = ""
			_show_editor()))
		row.add_child(_button("EXCLUIR", func(): _confirm_delete(String(id))))
		list.add_child(row)

func _confirm_delete(id: String) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Excluir deck"
	dialog.dialog_text = "Excluir este deck salvo?"
	dialog.confirmed.connect(func():
		decks.erase(id)
		_save_all()
		_show_list())
	dialog.close_requested.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()

func _save_all() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(decks, "  "))
		decks_changed.emit()

func _show_editor() -> void:
	var page := _page("EDITAR DECK", _show_list)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	var name_edit := LineEdit.new()
	name_edit.text = deck_name
	name_edit.placeholder_text = "Nome do deck"
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect(func(value: String): deck_name = value)
	bar.add_child(name_edit)
	var total := 0
	for amount in cards.values(): total += int(amount)
	bar.add_child(_label("%d / %d cartas" % [total, Rules.DECK_SIZE], 22, UI.GOLD))
	bar.add_child(_button("SALVAR DECK", _save, true))
	page.add_child(bar)
	if not notice.is_empty(): page.add_child(_label(notice, 17, UI.GOLD_LIGHT))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	page.add_child(body)
	var collection := VBoxContainer.new()
	collection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collection.add_child(_label("COLEÇÃO", 28, UI.GOLD_LIGHT))
	var query := LineEdit.new()
	query.placeholder_text = "Buscar carta"
	query.text = search
	query.text_submitted.connect(func(value: String): search = value; _show_editor())
	collection.add_child(query)
	collection.add_child(_button("BUSCAR", func(): search = query.text; _show_editor()))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	collection.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	var ids := catalog.keys()
	ids.sort_custom(func(a, b): return String(catalog[a].get("name", a)).naturalnocasecmp_to(String(catalog[b].get("name", b))) < 0)
	for id in ids:
		var card: Dictionary = catalog[id]
		if bool(card.get("token", false)) or not String(card.get("name", "")).to_lower().contains(search.to_lower()): continue
		var cell := VBoxContainer.new()
		var view := CardView.new()
		view.custom_minimum_size = Vector2(120, 170)
		view.set_card(String(card.get("name", id)), int(card.get("cost", 0)), int(card.get("power", 0)), true, String(card.get("rules_text", "")), false, "", "", false, true, String(card.get("art", "")), card)
		cell.add_child(view)
		cell.add_child(_button("+ ADICIONAR", func(): _add_card(String(id))))
		grid.add_child(cell)
	body.add_child(collection)
	var selected := VBoxContainer.new()
	selected.custom_minimum_size.x = 390
	selected.add_child(_label("CARTAS DO DECK", 28, UI.GOLD_LIGHT))
	var deck_scroll := ScrollContainer.new()
	deck_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	selected.add_child(deck_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_scroll.add_child(list)
	for id in cards:
		var row := HBoxContainer.new()
		var label := _label("%dx  %s" % [int(cards[id]), catalog.get(id, {}).get("name", id)], 18)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(_button("−", func(): _remove_card(String(id))))
		list.add_child(row)
	body.add_child(selected)

func _add_card(id: String) -> void:
	if int(cards.get(id, 0)) < Rules.MAX_COPIES_PER_CARD:
		cards[id] = int(cards.get(id, 0)) + 1
	notice = ""
	_show_editor()

func _remove_card(id: String) -> void:
	cards[id] = int(cards.get(id, 0)) - 1
	if int(cards[id]) <= 0: cards.erase(id)
	notice = ""
	_show_editor()

func _save() -> void:
	if deck_name.strip_edges().is_empty():
		notice = "Escolha um nome para o deck."
		_show_editor()
		return
	decks[editing] = {"id": editing, "name": deck_name.strip_edges(), "cards": cards.duplicate(true), "description": "Deck criado por você."}
	_save_all()
	_show_list()
