extends Control
## Standalone UCLA 3.5 local deck editor. It never uses the online account store.
signal closed

const OpeningMatch := preload("res://scripts/ucla35/opening_match.gd")
const SAVE_PATH := "user://ucla35_decks.json"
const FORMATION_SAVE_PATH := "user://ucla35_formation_decks.json"
const ID_PREFIX := "ucla35:user:"
const PLAYABLE_SPELLS := ["bola_de_fogo", "sentenca_do_badalo", "lanca_das_mares", "geada_relampago", "investida_da_manada", "contracorrente", "picada_surpresa", "ponto_final_sem_virgula", "julgamento_da_era_afogada", "afogar", "negacao_de_neraqa", "veto_do_limiar", "pacto_de_mortalha", "oferenda_ao_vazio"]

var _storage_path := SAVE_PATH
var ucla35_format := OpeningMatch.STANDARD_FORMAT
var _records: Dictionary = {}
var _editing := ""
var _cards: Array[String] = []
var _name: LineEdit
var _domain_a: OptionButton
var _domain_b: OptionButton
var _saved: ItemList
var _pool: ItemList
var _chosen: ItemList
var _count: Label
var _status: Label
var _delete: Button
var _save: Button
var _dirty := false

static func is_playable(id: String) -> bool:
	return OpeningMatch.is_playable(id)

static func _read_records(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var records: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return records if records is Dictionary else {}

static func saved_decks(path: String = SAVE_PATH, format: String = OpeningMatch.STANDARD_FORMAT) -> Dictionary:
	var result := {}
	var records := _read_records(path)
	for key: Variant in records:
		if not str(key).begins_with(ID_PREFIX) or not records[key] is Dictionary:
			continue
		var info: Dictionary = records[key]
		var label := str(info.get("label", "")).strip_edges()
		var cards: Array[String] = []
		var domains: Array[String] = []
		if label.is_empty() or not info.get("cards") is Array or not info.get("domains") is Array:
			continue
		for card: Variant in info.cards:
			cards.append(str(card))
		for domain: Variant in info.domains:
			domains.append(str(domain))
		if not OpeningMatch.validate_deck(cards, domains, format).is_empty() or not cards.all(is_playable):
			continue
		var names := PackedStringArray()
		for domain in domains:
			names.append(str(CardDB.essence(domain).get("name", domain)))
		var featured := str(info.get("featured", ""))
		if not featured in cards:
			featured = cards[0]
			for card in cards:
				if CardDB.card(card).get("type") == "unit":
					featured = card
					break
		result[key] = {"label": label, "domains": domains, "domain_label": " / ".join(names),
			"desc": String(info.get("description", "Deck local do UCLA 3.5.")), "featured": featured, "cards": cards}
	return result

func open(stage_size: Vector2) -> Control:
	size = stage_size
	theme = UITheme.make()
	if ucla35_format == OpeningMatch.FORMATION_FORMAT and _storage_path == SAVE_PATH:
		_storage_path = FORMATION_SAVE_PATH
	_records = _read_records(_storage_path)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#0b0a10")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 18)
	add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 40
	shell.offset_right = -40
	shell.offset_top = 30
	shell.offset_bottom = -30

	var top := HBoxContainer.new()
	shell.add_child(top)
	var header := Label.new()
	header.text = "MEUS DECKS"
	header.add_theme_font_override("font", UITheme.font("title_bold"))
	header.add_theme_font_size_override("font_size", 38)
	header.add_theme_color_override("font_color", UITheme.GOLD)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(header)
	_button(top, "VOLTAR", func(): _guard_changes(func(): closed.emit()))

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	shell.add_child(line)
	_name = LineEdit.new()
	_name.placeholder_text = "Nome do deck"
	_name.max_length = 80
	_name.custom_minimum_size.y = 44
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_name)
	_name.text_changed.connect(func(_value: String): _dirty = true)
	_domain_a = _domain_picker(line, "Domínio principal")
	_domain_b = _domain_picker(line, "Sem segundo domínio")

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(columns)
	var library := _column(columns, "Decks salvos", 0.8)
	_saved = _list(library)
	_saved.item_selected.connect(_select_saved)
	_button(library, "NOVO DECK", func(): _guard_changes(_new_deck))
	_delete = _button(library, "EXCLUIR", _request_delete)

	var collection := _column(columns, "Cartas disponíveis", 1.15)
	_pool = _list(collection)
	_pool.item_activated.connect(_add_card)
	_button(collection, "ADICIONAR", func(): _add_card(_selection(_pool)))

	var current := _column(columns, "Deck em edição", 1.05)
	_count = Label.new()
	current.add_child(_count)
	_chosen = _list(current)
	_chosen.item_activated.connect(_remove_card)
	_button(current, "REMOVER", func(): _remove_card(_selection(_chosen)))
	_save = _button(current, "SALVAR DECK", _save_deck)
	_save.theme_type_variation = &"PrimaryButton"

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 26
	shell.add_child(_status)
	_refresh_saved()
	_new_deck()
	return self

func _column(parent: Control, title: String, weight: float) -> VBoxContainer:
	var container := PanelContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_stretch_ratio = weight
	parent.add_child(container)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	container.add_child(body)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 23)
	body.add_child(heading)
	return body

func _list(parent: Control) -> ItemList:
	var list := ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_font_size_override("font_size", 21)
	list.add_theme_constant_override("v_separation", 10)
	parent.add_child(list)
	return list

func _button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(130, 38)
	parent.add_child(button)
	button.pressed.connect(action)
	return button

func _domain_picker(parent: Control, prompt: String) -> OptionButton:
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(220, 44)
	picker.add_item(prompt)
	picker.set_item_metadata(0, "")
	for domain: String in CardDB.DOMAIN_ORDER:
		if domain == "neutra":
			continue
		picker.add_item(str(CardDB.essence(domain).get("name", domain)))
		picker.set_item_metadata(picker.item_count - 1, domain)
	parent.add_child(picker)
	picker.item_selected.connect(func(_index: int): _dirty = true; _refresh_cards())
	return picker

func _domains() -> Array[String]:
	var result: Array[String] = []
	for picker: OptionButton in [_domain_a, _domain_b]:
		var domain := str(picker.get_selected_metadata())
		if not domain.is_empty():
			result.append(domain)
	return result

func _selection(list: ItemList) -> int:
	var selection := list.get_selected_items()
	return -1 if selection.is_empty() else selection[0]

func _set_domain(picker: OptionButton, value: String) -> void:
	picker.select(0)
	for index in picker.item_count:
		if picker.get_item_metadata(index) == value:
			picker.select(index)
			return

func _new_deck() -> void:
	_editing = ""
	_cards.clear()
	_name.clear()
	_set_domain(_domain_a, "")
	_set_domain(_domain_b, "")
	_saved.deselect_all()
	_status.text = "Escolha um ou dois domínios e adicione 20 cartas; até 2 por carta (1 por Campeã) e até 12 Elites."
	_dirty = false
	_refresh_cards()

func _refresh_saved() -> void:
	_saved.clear()
	var keys := _records.keys()
	keys.sort_custom(func(a, b): return _saved_label(a).nocasecmp_to(_saved_label(b)) < 0)
	for key: Variant in keys:
		if not str(key).begins_with(ID_PREFIX) or not _records[key] is Dictionary:
			continue
		var row := _saved.add_item(_saved_label(key))
		_saved.set_item_metadata(row, key)
		if key == _editing:
			_saved.select(row)

func _saved_label(key: Variant) -> String:
	return str(_records[key].get("label", key)) if _records[key] is Dictionary else str(key)

func _select_saved(row: int) -> void:
	var key := str(_saved.get_item_metadata(row))
	if key == _editing:
		return
	_refresh_saved()
	_guard_changes(func(): _load_deck(key))

func _load_deck(key: String) -> void:
	if not _records.has(key):
		return
	var entry: Dictionary = _records[key]
	_editing = key
	_name.text = str(entry.get("label", ""))
	var domains: Variant = entry.get("domains", [])
	_set_domain(_domain_a, str(domains[0]) if domains is Array and domains.size() > 0 else "")
	_set_domain(_domain_b, str(domains[1]) if domains is Array and domains.size() > 1 else "")
	_cards.clear()
	var cards: Variant = entry.get("cards", [])
	if cards is Array:
		for id: Variant in cards:
			_cards.append(str(id))
	_dirty = false
	_status.text = ""
	_refresh_saved()
	_refresh_cards()

func _matches(id: String, domains: Array[String]) -> bool:
	var card_domains := CardDB.essences_of(CardDB.card(id))
	return card_domains.has("neutra") or card_domains.any(func(domain): return domains.has(domain))

func _refresh_cards() -> void:
	if not is_instance_valid(_pool):
		return
	_pool.clear()
	_chosen.clear()
	var domains := _domains()
	var catalog: Dictionary = CardDB.data()["cards"]
	if not domains.is_empty():
		var keys := catalog.keys()
		keys.sort_custom(func(a, b): return _card_name(a).nocasecmp_to(_card_name(b)) < 0)
		for key: Variant in keys:
			var id := str(key)
			if _cards.count(id) < OpeningMatch.copy_limit(id, ucla35_format) and (not OpeningMatch.is_elite(id) or OpeningMatch.elite_count(_cards) < OpeningMatch.elite_limit(ucla35_format)) and is_playable(id) and _matches(id, domains):
				_add_row(_pool, id)
	for id in _cards:
		_add_row(_chosen, id)
		if not is_playable(id) or not _matches(id, domains):
			_chosen.set_item_custom_fg_color(_chosen.item_count - 1, Color("#ff8686"))
	_count.text = "%d / %d cartas" % [_cards.size(), OpeningMatch.deck_size(ucla35_format)]
	_delete.disabled = _editing.is_empty()
	_save.disabled = _cards.size() != OpeningMatch.deck_size(ucla35_format)

func _card_name(id: String) -> String:
	var catalog: Dictionary = CardDB.data()["cards"]
	return str(catalog.get(id, {}).get("name", id))

func _add_row(list: ItemList, id: String) -> void:
	var catalog: Dictionary = CardDB.data()["cards"]
	var def: Dictionary = catalog.get(id, {})
	var cost := int(def.get("cost", 0))
	var row := list.add_item("(%d)  %s" % [cost, _card_name(id)])
	list.set_item_metadata(row, id)
	var rules := str(def.get("text", def.get("rules_text", "")))
	var power := "Poder %s" % def.get("power", def.get("atk", 1)) if def.get("type") == "unit" else "Feitiço"
	list.set_item_tooltip(row, "%s\n%s" % [power, rules] if not rules.is_empty() else power)

func _add_card(row: int) -> void:
	if row < 0 or _cards.size() >= OpeningMatch.deck_size(ucla35_format):
		return
	_cards.append(str(_pool.get_item_metadata(row)))
	_dirty = true
	_status.text = ""
	_refresh_cards()

func _remove_card(row: int) -> void:
	if row < 0:
		return
	_cards.remove_at(row)
	_dirty = true
	_status.text = ""
	_refresh_cards()

func _guard_changes(action: Callable) -> void:
	if not _dirty:
		action.call()
		return
	_confirm("Descartar alterações?", "As alterações deste deck ainda não foram salvas.", action)

func _request_delete() -> void:
	var key := _editing
	if key.is_empty():
		return
	_confirm("Excluir deck?", 'Excluir "%s" dos seus decks locais?' % _saved_label(key), func(): _remove_saved(key))

func _confirm(title: String, body: String, action: Callable) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = title
	dialog.dialog_text = body
	dialog.cancel_button_text = "Cancelar"
	dialog.ok_button_text = "Confirmar"
	add_child(dialog)
	dialog.confirmed.connect(func(): dialog.queue_free(); action.call())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _remove_saved(key: String) -> void:
	var next := _records.duplicate()
	next.erase(key)
	if not _persist(next):
		return
	_records = next
	_new_deck()
	_refresh_saved()
	_status.text = "Deck excluído."

func _save_deck() -> void:
	var label := _name.text.strip_edges()
	var domains := _domains()
	if label.is_empty():
		_status.text = "Dê um nome ao deck."
		return
	var errors := OpeningMatch.validate_deck(_cards, domains, ucla35_format)
	for id in _cards:
		if not is_playable(id):
			errors.append("Esta carta não está jogável: %s." % _card_name(id))
	if not errors.is_empty():
		_status.text = errors[0]
		return
	var key := _editing
	if key.is_empty():
		key = ID_PREFIX + Crypto.new().generate_random_bytes(16).hex_encode()
	var next := _records.duplicate()
	next[key] = {"label": label, "domains": domains, "cards": _cards.duplicate()}
	if not _persist(next):
		return
	_records = next
	_editing = key
	_dirty = false
	_status.text = "Deck salvo."
	_refresh_saved()
	_refresh_cards()

func _persist(records: Dictionary) -> bool:
	var temp := _storage_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		_status.text = "Não foi possível salvar os decks locais."
		return false
	file.store_string(JSON.stringify(records, "\t"))
	file.flush()
	var status := file.get_error()
	file.close()
	if status == OK:
		status = DirAccess.rename_absolute(temp, _storage_path)
	if status != OK:
		_status.text = "Não foi possível salvar os decks locais."
		return false
	return true
