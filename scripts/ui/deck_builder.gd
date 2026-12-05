extends Control

signal closed
signal decks_changed
const UI = preload("res://scripts/ui/ui_theme.gd")
const Rules = preload("res://scripts/game/game_rules.gd")
const CardView = preload("res://scripts/game/field_card_view.gd")
const Face = preload("res://scripts/ui/card_face.gd")
const DomainSeal = preload("res://scripts/ui/domain_seal.gd")
const DomainIconRow = preload("res://scripts/ui/domain_icon_row.gd")
const ArtBanner = preload("res://scripts/ui/art_banner.gd")
const NEUTRAL_DOMAIN := "neutra"
const SAVE_PATH = "user://custom_decks.json"
## Deck status bars and badges, same values as UCLA 2.
const NOTE_FONT_SIZE := 18
const NOTE_TAG_FONT_SIZE := 15
const NOTE_TAG_WIDTH := 100.0
const NOTE_PADDING := Vector2(14, 10)
const NOTE_BACKGROUND_ALPHA := 0.2
const DECK_PANEL_WIDTH := 440.0
const DECK_TILE := Vector2(340, 290)
const GOOD := Color("#5fcf80")
const WARN := Color("#e8a23a")
const BAD := Color("#e8484a")
const INFO := Color("#6aa7e8")
const SIZE_ERROR_PREFIX := "O deck precisa ter exatamente"
var catalog: Dictionary = {}
var decks: Dictionary = {}
var deck_store: Node
var editing := ""
var editing_database_id := ""
var cards: Dictionary = {}
var deck_name := ""
var viewing_list := true
var skip_next_store_change := false
var search := ""
var notice := ""
var type_filter := "all"
var element_filter := "all"
var rarity_filter := "all"
var tribe_filter := "all"
var keyword_filter := "all"
var domain_filter: Dictionary = {} ## selected domain ids (OR within the facet); "neutra" matches cards without domain
var domain_filter_open := false ## the page is rebuilt on every change, so the folded state lives here
var cost_filter := -1
var sort_filter := 0
var legal_only := true ## "Só legais": hides cards one more copy of which would break the deck rules
var catalog_scroll: ScrollContainer
var catalog_scroll_position := 0

func setup(all_cards: Dictionary, persistent_store: Node = null) -> void:
	catalog = all_cards
	deck_store = persistent_store
	if deck_store != null:
		deck_store.changed.connect(_on_store_changed)
		deck_store.saved.connect(_on_store_saved)
		deck_store.failed.connect(_on_store_failed)
		deck_store.import_finished.connect(_on_import_finished)
		_sync_decks_from_store()
	elif FileAccess.file_exists(SAVE_PATH):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if saved is Dictionary:
			decks = saved
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_list()

func _sync_decks_from_store() -> void:
	if deck_store == null:
		return
	decks.clear()
	for row in deck_store.list():
		var raw_id := String(row.get("id", ""))
		if raw_id.is_empty():
			continue
		var id := "custom_" + raw_id if bool(row.get("cloud", false)) else raw_id
		var deck: Dictionary = row.duplicate(true)
		deck["id"] = id
		decks[id] = deck

func _on_store_changed() -> void:
	_sync_decks_from_store()
	if deck_store.is_importing():
		return
	if skip_next_store_change:
		skip_next_store_change = false
		return
	if viewing_list:
		_show_list()

func _on_store_saved(deck: Dictionary) -> void:
	_sync_decks_from_store()
	if deck_store.is_importing() or not bool(deck.get("cloud", false)):
		return
	notice = "Deck salvo na conta Google."
	skip_next_store_change = true
	_show_list()

func _on_store_failed(message: String) -> void:
	notice = message
	if viewing_list:
		_show_list()
	else:
		_show_editor()

func _on_import_finished(imported: int, failed_count: int) -> void:
	_sync_decks_from_store()
	if failed_count == 0:
		notice = "%d deck%s importado%s para a conta Google." % [imported, "" if imported == 1 else "s", "" if imported == 1 else "s"]
	else:
		notice = "%d deck%s importado%s; %d deck%s continua%s neste dispositivo." % [imported, "" if imported == 1 else "s", "" if imported == 1 else "s", failed_count, "" if failed_count == 1 else "s", "" if failed_count == 1 else "m"]
	viewing_list = true
	_show_list()

func _start_google_sign_in() -> void:
	var auth := get_node_or_null("/root/SupabaseAuth")
	if auth == null:
		notice = "Autenticação Google indisponível nesta versão."
	else:
		auth.sign_in_with_google()
		notice = "Abrimos o navegador. Entre com o Google e volte ao jogo." if not OS.has_feature("web") else "Conectando com o Google…"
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
	viewing_list = true
	var page := _page("MEUS DECKS", func(): closed.emit(); queue_free())
	page.add_child(_label("Monte, edite e guarde seus decks com as mesmas regras das partidas.", 18, UI.TEXT_DIM))
	var account_row := HBoxContainer.new()
	account_row.add_theme_constant_override("separation", 14)
	var account_text := "Decks da conta Google · %s" % deck_store.account_name() if deck_store != null and deck_store.is_cloud() else "Modo convidado · Decks salvos neste dispositivo."
	var account_label := _label(account_text, 19, UI.GOLD)
	account_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	account_row.add_child(account_label)
	if deck_store != null and deck_store.is_cloud():
		var local_count: int = deck_store.local_deck_count()
		if local_count > 0:
			var import_button := _button("IMPORTAR %d DECK%s LOCAIS" % [local_count, "" if local_count == 1 else "S"], func(): deck_store.import_local_decks(), true)
			import_button.disabled = deck_store.busy or deck_store.is_loading_account()
			account_row.add_child(import_button)
	else:
		account_row.add_child(_button("ENTRAR COM GOOGLE", _start_google_sign_in))
	page.add_child(account_row)
	if deck_store != null and deck_store.is_loading_account():
		page.add_child(_label("Carregando os decks desta conta…", 16, UI.TEXT_DIM))
	if not notice.is_empty():
		var notice_label := _label(notice, 16, UI.TEXT_DIM)
		notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(notice_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := HFlowContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 20)
	list.add_theme_constant_override("v_separation", 20)
	scroll.add_child(list)
	var new_deck := _button("+\n\nNOVO DECK", func():
		editing = "" if deck_store != null and deck_store.is_cloud() else "custom_" + str(Time.get_unix_time_from_system()).replace(".", "_")
		editing_database_id = ""
		cards = {}
		deck_name = "Novo deck"
		notice = ""
		_show_editor(), true)
	new_deck.custom_minimum_size = DECK_TILE
	list.add_child(new_deck)
	for id in decks:
		var deck: Dictionary = decks[id]
		list.add_child(_deck_tile(String(id), deck))

func _edit_deck(id: String, deck: Dictionary) -> void:
	editing = id
	editing_database_id = String(deck.get("database_id", ""))
	cards = deck.get("cards", {}).duplicate(true)
	deck_name = String(deck.get("name", "Deck"))
	notice = ""
	_show_editor()

## Status of a deck as UCLA 1 and 2 show it: legal; draft (INCOMPLETO) when the only problem is too few cards;
## illegal (ILEGAL) for any other broken rule, or for too many cards.
func _classify(deck_ids: Array) -> Dictionary:
	var errors: Array = []
	var shortages: Array = []
	for message in Rules.validate_deck(deck_ids, catalog).get("errors", []):
		var bucket := shortages if _is_size_shortage(String(message), deck_ids) else errors
		if not bucket.has(message): bucket.append(message)
	var status := "legal"
	if not errors.is_empty():
		status = "illegal"
	elif not shortages.is_empty():
		status = "draft"
	return {"status": status, "errors": errors + shortages} ## broken rules first, missing cards last

func _is_size_shortage(message: String, deck_ids: Array) -> bool:
	return message.begins_with(SIZE_ERROR_PREFIX) and deck_ids.size() < Rules.DECK_SIZE

## Turns an engine error into a player-facing sentence: card ids become card names and the size
## rule says how many cards are missing or in excess.
func _humanize(message: String, deck_ids: Array) -> String:
	if message.begins_with(SIZE_ERROR_PREFIX):
		var difference := deck_ids.size() - Rules.DECK_SIZE
		if difference < 0:
			return "Faltam %d carta%s para completar o deck (%d de %d)." % [-difference, "" if difference == -1 else "s", deck_ids.size(), Rules.DECK_SIZE]
		return "Há %d carta%s a mais: o deck precisa ter exatamente %d." % [difference, "" if difference == 1 else "s", Rules.DECK_SIZE]
	var result := message
	for id in deck_ids:
		var card_id := String(id)
		if not catalog.has(card_id) or not result.contains(card_id):
			continue
		var pattern := RegEx.create_from_string("(?<![A-Za-z0-9_])%s(?![A-Za-z0-9_])" % card_id)
		result = pattern.sub(result, String(catalog[card_id].get("name", card_id)), true)
	return result

func _status_color(status: String) -> Color:
	return GOOD if status == "legal" else (WARN if status == "draft" else BAD)

func _deck_tile(id: String, deck: Dictionary) -> Control:
	var deck_cards: Dictionary = deck.get("cards", {})
	var deck_ids := _expand_cards(deck_cards)
	var verdict := _classify(deck_ids)
	var status := String(verdict["status"])
	var status_color := _status_color(status)
	var bg := Color("#17131e")
	var tile := Panel.new()
	tile.custom_minimum_size = DECK_TILE
	tile.clip_contents = true
	tile.add_theme_stylebox_override("panel", UI.box(bg, 12, Color(UI.GOLD, 0.6), 2, 8))
	var art_h := 150.0
	var card_ids: Array = deck_cards.keys()
	var cover_path := "" if card_ids.is_empty() else String(catalog.get(card_ids[0], {}).get("art", ""))
	var art := ArtBanner.make(cover_path)
	art.position = Vector2(4, 4)
	art.size = Vector2(DECK_TILE.x - 8, art_h)
	tile.add_child(art)
	var fade_gradient := Gradient.new()
	fade_gradient.set_color(0, Color(bg, 0.0))
	fade_gradient.set_color(1, Color(bg, 0.96))
	var fade_texture := GradientTexture2D.new()
	fade_texture.gradient = fade_gradient
	fade_texture.fill_from = Vector2(0, 0)
	fade_texture.fill_to = Vector2(0, 1)
	fade_texture.width = 4
	fade_texture.height = 64
	var fade := TextureRect.new()
	fade.texture = fade_texture
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.position = Vector2(4, art_h - 60)
	fade.size = Vector2(DECK_TILE.x - 8, 64)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(fade)

	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UI.box(Color(status_color.darkened(0.55), 0.95), 8, status_color, 2))
	badge.add_child(_label({"legal": "LEGAL", "draft": "INCOMPLETO", "illegal": "ILEGAL"}[status], 14, status_color.lightened(0.3)))
	badge.position = Vector2(12, 12)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(badge)

	var name_label := _label(String(deck.get("name", "Deck")), 22, UI.GOLD_LIGHT)
	name_label.position = Vector2(12, art_h - 22)
	name_label.size = Vector2(DECK_TILE.x - 24, 32)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(name_label)

	var count_row := HBoxContainer.new()
	count_row.add_theme_constant_override("separation", 4)
	count_row.position = Vector2(12, art_h + 8)
	count_row.size = Vector2(DECK_TILE.x - 24, 28)
	count_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var count := _label("%d/%d cartas" % [deck_ids.size(), Rules.DECK_SIZE], 16, UI.GOLD)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_row.add_child(count)
	var domain_row := DomainIconRow.new().setup(Rules.deck_domain_info(deck_ids, catalog)["domains"], 23.0, 2)
	domain_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	count_row.add_child(domain_row)
	tile.add_child(count_row)

	var note_text := "Pronto para jogar." if status == "legal" else _humanize(String(verdict["errors"][0]), deck_ids)
	var note := _label(note_text, 14, status_color.lightened(0.15))
	note.position = Vector2(12, art_h + 38)
	note.size = Vector2(DECK_TILE.x - 24, 40)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.max_lines_visible = 2
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(note)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	actions.position = Vector2(10, DECK_TILE.y - 56)
	actions.size = Vector2(DECK_TILE.x - 20, 48)
	var edit := _button("EDITAR", _edit_deck.bind(id, deck), true)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(edit)
	var delete := _button("EXCLUIR", _confirm_delete.bind(id))
	delete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(delete)
	tile.add_child(actions)
	return tile

## Colored bar with a tag chip on the left and the message on the right, as in UCLA 2's deck warnings.
func _note(text: String, color: Color, tag: String) -> Control:
	var panel := PanelContainer.new()
	var panel_style := UI.box(Color(color, NOTE_BACKGROUND_ALPHA), 8, Color(color, 0.75), 2)
	panel_style.content_margin_left = NOTE_PADDING.x
	panel_style.content_margin_right = NOTE_PADDING.x
	panel_style.content_margin_top = NOTE_PADDING.y
	panel_style.content_margin_bottom = NOTE_PADDING.y
	panel.add_theme_stylebox_override("panel", panel_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var chip := _label(tag, NOTE_TAG_FONT_SIZE, color.lightened(0.35))
	chip.custom_minimum_size = Vector2(NOTE_TAG_WIDTH, 0)
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(chip)
	var message := _label(text, NOTE_FONT_SIZE, UI.TEXT)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message.custom_minimum_size = Vector2(DECK_PANEL_WIDTH - NOTE_TAG_WIDTH - 2.0 * NOTE_PADDING.x - 70.0, 0)
	row.add_child(message)
	return panel

## Why the deck is (or is not) ready: one bar per broken rule (ILEGAL) and one for missing cards (INCOMPLETO).
func _warnings_box(deck_ids: Array) -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 128
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 5)
	scroll.add_child(box)
	if not notice.is_empty():
		box.add_child(_note(notice, INFO, "AVISO"))
	var errors: Array = _classify(deck_ids)["errors"]
	if errors.is_empty():
		box.add_child(_note("Deck legal: pronto para jogar.", GOOD, "LEGAL"))
		return scroll
	for message in errors:
		var shortage := _is_size_shortage(String(message), deck_ids)
		box.add_child(_note(_humanize(String(message), deck_ids), WARN if shortage else BAD, "INCOMPLETO" if shortage else "ILEGAL"))
	return scroll

func _confirm_delete(id: String) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Excluir deck"
	dialog.dialog_text = "Excluir este deck salvo%s?" % (" da conta Google" if deck_store != null and deck_store.is_cloud() else " deste dispositivo")
	dialog.confirmed.connect(func():
		if deck_store != null:
			var deck: Dictionary = decks.get(id, {})
			var target_id := String(deck.get("database_id", "")) if deck_store.is_cloud() else id
			deck_store.delete_deck(target_id)
			return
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
	viewing_list = false
	if is_instance_valid(catalog_scroll):
		catalog_scroll_position = catalog_scroll.scroll_vertical
	var page := _page("CONSTRUTOR DE DECK", _show_list)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	page.add_child(body)
	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size.x = 240
	sidebar.add_theme_stylebox_override("panel", UI.panel(10))
	body.add_child(sidebar)
	var filter_scroll := ScrollContainer.new()
	filter_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.add_child(filter_scroll)
	var filters := VBoxContainer.new()
	filters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_theme_constant_override("separation", 10)
	filter_scroll.add_child(filters)
	filters.add_child(_label("CATÁLOGO", 26, UI.GOLD_LIGHT))
	var hint := _label("Clique em + para adicionar. Clique com o botão direito na carta para inspecionar.", 15, UI.TEXT_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	filters.add_child(hint)
	var query := LineEdit.new()
	query.placeholder_text = "Buscar carta"
	query.text = search
	query.text_submitted.connect(func(value: String): search = value; _show_editor())
	filters.add_child(query)
	filters.add_child(_button("BUSCAR", func(): search = query.text; _show_editor()))
	filters.add_child(_label("CUSTO", 17, UI.GOLD))
	var costs := HBoxContainer.new()
	costs.add_theme_constant_override("separation", 2)
	for cost in range(7):
		var orb := Button.new()
		orb.text = "6+" if cost == 6 else str(cost)
		orb.custom_minimum_size = Vector2(28, 32)
		orb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		orb.add_theme_stylebox_override("normal", UI.box(Color("#265493") if cost_filter == cost else Color("#14223b"), 18, UI.GOLD, 2))
		orb.add_theme_stylebox_override("hover", UI.box(Color("#4178b8"), 18, UI.GOLD_LIGHT, 2))
		orb.pressed.connect(func(): cost_filter = -1 if cost_filter == cost else cost; _show_editor())
		costs.add_child(orb)
	filters.add_child(costs)
	filters.add_child(_label("ORDENAR", 17, UI.GOLD))
	var sorting := OptionButton.new()
	for text in ["Custo: menor primeiro", "Custo: maior primeiro", "Nome: A–Z", "Raridade"]: sorting.add_item(text)
	sorting.select(sort_filter)
	sorting.item_selected.connect(func(value: int): sort_filter = value; _show_editor())
	filters.add_child(sorting)
	filters.add_child(_label("FILTROS", 17, UI.GOLD))
	filters.add_child(_label("TIPO", 17, UI.GOLD))
	var types := OptionButton.new()
	for entry in [["Todos", "all"], ["Criaturas", "creature"], ["Feitiços", "spell"]]: types.add_item(entry[0]); types.set_item_metadata(types.item_count - 1, entry[1])
	for i in types.item_count:
		if types.get_item_metadata(i) == type_filter: types.select(i)
	types.item_selected.connect(func(index: int): type_filter = String(types.get_item_metadata(index)); _show_editor())
	filters.add_child(types)
	filters.add_child(_label("ELEMENTO", 17, UI.GOLD))
	var elements := OptionButton.new()
	for entry in [["Todos", "all"], ["Fogo", "fogo"], ["Raio", "raio"], ["Vegetal", "vegetal"], ["Sombra", "sombra"], ["Sangue", "sangue"], ["Veneno", "veneno"], ["Água", "agua"], ["Gelo", "gelo"]]: elements.add_item(entry[0]); elements.set_item_metadata(elements.item_count - 1, entry[1])
	for i in elements.item_count:
		if elements.get_item_metadata(i) == element_filter: elements.select(i)
	elements.item_selected.connect(func(index: int): element_filter = String(elements.get_item_metadata(index)); _show_editor())
	filters.add_child(elements)
	filters.add_child(_domain_folding_list())
	_add_catalog_filter(filters, "RARIDADE", "rarity", rarity_filter)
	_add_catalog_filter(filters, "TRIBO", "tribes", tribe_filter)
	_add_catalog_filter(filters, "PALAVRA-CHAVE", "keywords", keyword_filter)
	var clear := _button("LIMPAR FILTROS", func():
		search = ""; type_filter = "all"; element_filter = "all"; rarity_filter = "all"; tribe_filter = "all"; keyword_filter = "all"; cost_filter = -1; sort_filter = 0; domain_filter = {}
		_show_editor())
	clear.custom_minimum_size = Vector2(0, 42)
	filters.add_child(clear)
	var collection_panel := PanelContainer.new()
	collection_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collection_panel.add_theme_stylebox_override("panel", UI.panel(10))
	body.add_child(collection_panel)
	var collection := VBoxContainer.new()
	collection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collection.add_theme_constant_override("separation", 10)
	collection_panel.add_child(collection)
	var ids := catalog.keys()
	ids.sort_custom(func(a, b):
		var first: Dictionary = catalog[a]
		var second: Dictionary = catalog[b]
		if sort_filter in [0, 1] and int(first.get("cost", 0)) != int(second.get("cost", 0)):
			return int(first.get("cost", 0)) < int(second.get("cost", 0)) if sort_filter == 0 else int(first.get("cost", 0)) > int(second.get("cost", 0))
		if sort_filter == 3 and String(first.get("rarity", "")) != String(second.get("rarity", "")):
			return String(first.get("rarity", "")) < String(second.get("rarity", ""))
		return String(first.get("name", a)).naturalnocasecmp_to(String(second.get("name", b))) < 0)
	var visible_ids := []
	for id in ids:
		var card: Dictionary = catalog[id]
		if bool(card.get("token", false)): continue
		var searchable := "%s %s %s" % [card.get("name", ""), card.get("rules_text", ""), id]
		if not search.strip_edges().is_empty() and not searchable.to_lower().contains(search.strip_edges().to_lower()): continue
		if type_filter != "all" and Rules.canonical_card_type(card.get("type", "")) != type_filter: continue
		if element_filter != "all" and String(card.get("element", "")) != element_filter: continue
		if not domain_filter.is_empty() and not _card_matches_domain_filter(card): continue
		if rarity_filter != "all" and String(card.get("rarity", "")) != rarity_filter: continue
		if tribe_filter != "all" and not card.get("tribes", []).has(tribe_filter): continue
		if keyword_filter != "all" and not card.get("keywords", []).has(keyword_filter): continue
		var card_cost := int(card.get("cost", 0))
		if cost_filter >= 0 and not (card_cost >= 6 if cost_filter == 6 else card_cost == cost_filter): continue
		visible_ids.append(id)
	var deck_ids := _expanded_deck_ids()
	if legal_only:
		visible_ids = visible_ids.filter(func(id): return _card_is_addable(deck_ids, String(id)))
	var count_row := HBoxContainer.new()
	count_row.add_theme_constant_override("separation", 8)
	var catalog_count := _label("%d de %d cartas" % [visible_ids.size(), ids.size()], 20, UI.GOLD_LIGHT)
	catalog_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_row.add_child(catalog_count)
	var legal_toggle := CheckButton.new()
	legal_toggle.text = "Só legais"
	legal_toggle.add_theme_font_size_override("font_size", 18)
	legal_toggle.button_pressed = legal_only
	legal_toggle.tooltip_text = "Mostra só as cartas que ainda podem entrar no deck sem quebrar a regra dos dois domínios nem o limite de Champions. As cartas que já estão no deck continuam aparecendo."
	legal_toggle.toggled.connect(func(on: bool): legal_only = on; _show_editor())
	count_row.add_child(legal_toggle)
	collection.add_child(count_row)
	var sc := ScrollContainer.new()
	catalog_scroll = sc
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.get_v_scroll_bar().value_changed.connect(func(value: float): catalog_scroll_position = roundi(value))
	collection.add_child(sc)
	var flow := GridContainer.new()
	flow.columns = 3
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 14)
	sc.add_child(flow)
	for id in visible_ids:
		var card: Dictionary = catalog[id]
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var view := CardView.new()
		view.custom_minimum_size = Vector2(100, 100.0 * 170.0 / 120.0)
		view.set_card(String(card.get("name", id)), int(card.get("cost", 0)), int(card.get("power", 0)), true, String(card.get("rules_text", "")), false, "", "", false, true, String(card.get("art", "")), card)
		view.inspected.connect(func(): _inspect(String(id)))
		cell.add_child(view)
		var controls := HBoxContainer.new()
		controls.add_theme_constant_override("separation", 4)
		var minus := _button("−", func(): _remove_card(String(id)))
		minus.custom_minimum_size = Vector2(36, 36)
		minus.disabled = int(cards.get(id, 0)) <= 0
		controls.add_child(minus)
		var max_copies := Rules.max_copies_for_card(card)
		var count := _label("%d/%d" % [int(cards.get(id, 0)), max_copies], 17)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls.add_child(count)
		var plus := _button("+", func(): _add_card(String(id)))
		plus.custom_minimum_size = Vector2(36, 36)
		plus.disabled = int(cards.get(id, 0)) >= max_copies
		if not plus.disabled and not _deck_accepts_card(deck_ids, String(id)):
			plus.disabled = true
			plus.tooltip_text = "Seus dois domínios principais já estão definidos e esta carta não pertence a nenhum deles."
		controls.add_child(plus)
		cell.add_child(controls)
		flow.add_child(cell)
	sc.resized.connect(_resize_catalog_cards.bind(sc, flow))
	_resize_catalog_cards.call_deferred(sc, flow)
	call_deferred("_restore_catalog_scroll", sc, catalog_scroll_position)
	var deck_panel := PanelContainer.new()
	deck_panel.custom_minimum_size.x = DECK_PANEL_WIDTH
	deck_panel.add_theme_stylebox_override("panel", UI.panel(10))
	body.add_child(deck_panel)
	var selected := VBoxContainer.new()
	selected.add_theme_constant_override("separation", 8)
	deck_panel.add_child(selected)
	selected.add_child(_label("DECK PRINCIPAL", 24, UI.GOLD_LIGHT))
	var name_edit := LineEdit.new()
	name_edit.text = deck_name
	name_edit.placeholder_text = "Nome do deck"
	name_edit.text_changed.connect(func(value: String): deck_name = value)
	selected.add_child(name_edit)
	var expanded := deck_ids
	var total := expanded.size()
	selected.add_child(_label("%d / %d cartas" % [total, Rules.DECK_SIZE], 22, UI.GOLD))
	var domain_row := HBoxContainer.new()
	domain_row.add_theme_constant_override("separation", 8)
	domain_row.add_child(_label("Domínios:", 17, UI.GOLD))
	var deck_domains: Array = Rules.deck_domain_info(expanded, catalog)["domains"]
	if deck_domains.is_empty():
		domain_row.add_child(_label("livres", 17, UI.TEXT_DIM))
	else:
		domain_row.add_child(DomainIconRow.new().setup(deck_domains, 26.0, 6))
		domain_row.add_child(_label(Rules.domain_names(deck_domains), 17, UI.TEXT_DIM))
	selected.add_child(domain_row)
	var progress := ProgressBar.new()
	progress.max_value = Rules.DECK_SIZE
	progress.value = total
	progress.show_percentage = false
	selected.add_child(progress)
	selected.add_child(_warnings_box(expanded))
	var deck_scroll := ScrollContainer.new()
	deck_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	selected.add_child(deck_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_scroll.add_child(list)
	var ordered_ids: Array = cards.keys()
	ordered_ids.sort_custom(_deck_row_before)
	for id in ordered_ids:
		list.add_child(_deck_card_row(String(id)))
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	footer.add_child(_button("‹ VOLTAR", _show_list))
	var save := _button("SALVAR DECK", _save, true)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(save)
	selected.add_child(footer)

## Deck list order: mana cost, then name, instead of the order the cards were added.
func _deck_row_before(a: Variant, b: Variant) -> bool:
	var card_a: Dictionary = catalog.get(String(a), {})
	var card_b: Dictionary = catalog.get(String(b), {})
	var cost_a := int(card_a.get("cost", 0))
	var cost_b := int(card_b.get("cost", 0))
	if cost_a != cost_b:
		return cost_a < cost_b
	return String(card_a.get("name", a)) < String(card_b.get("name", b))

func _restore_catalog_scroll(scroll: ScrollContainer, position: int) -> void:
	await get_tree().process_frame
	if not is_instance_valid(scroll):
		return
	scroll.scroll_vertical = position
	catalog_scroll_position = scroll.scroll_vertical

func _resize_catalog_cards(scroll: ScrollContainer, grid: GridContainer) -> void:
	if not is_instance_valid(scroll) or not is_instance_valid(grid):
		return
	var scrollbar_width := scroll.get_v_scroll_bar().size.x if scroll.get_v_scroll_bar().visible else 0.0
	var width := maxf(100.0, floorf((scroll.size.x - scrollbar_width - 28.0) / 3.0))
	for cell in grid.get_children():
		if cell.get_child_count() == 0:
			continue
		var view := cell.get_child(0) as Control
		var desired := Vector2(width, width * 170.0 / 120.0)
		if view.custom_minimum_size != desired:
			view.custom_minimum_size = desired

func _add_catalog_filter(parent: VBoxContainer, title: String, field: String, current: String) -> void:
	parent.add_child(_label(title, 17, UI.GOLD))
	var options := OptionButton.new()
	options.add_item("Todos")
	options.set_item_metadata(0, "all")
	var values: Array[String] = []
	for card in catalog.values():
		var raw: Variant = card.get(field, [] if field != "rarity" else "")
		var entries: Array = raw if raw is Array else [raw]
		for entry in entries:
			var value := String(entry)
			if not value.is_empty() and not values.has(value): values.append(value)
	values.sort()
	var translations := {"common": "Incomum", "epic": "Épica", "legendary": "Mítica", "champion": "Campeã", "provocacao": "Provocação", "rompante": "Rompante", "roubo_de_vida": "Roubo de Vida", "indestrutivel": "Indestrutível", "regeneracao": "Regeneração", "escudo": "Escudo", "escudo_magico": "Escudo Mágico"}
	for value in values:
		options.add_item(String(translations.get(value, value.replace("_", " ").capitalize())))
		options.set_item_metadata(options.item_count - 1, value)
		if value == current: options.select(options.item_count - 1)
	options.item_selected.connect(func(index: int):
		var value := String(options.get_item_metadata(index))
		match field:
			"rarity": rarity_filter = value
			"tribes": tribe_filter = value
			"keywords": keyword_filter = value
		_show_editor())
	parent.add_child(options)

func _expanded_deck_ids() -> Array:
	return _expand_cards(cards)

func _expand_cards(deck_cards: Dictionary) -> Array:
	var expanded := []
	for id in deck_cards:
		for n in int(deck_cards[id]): expanded.append(id)
	return expanded

## "Só legais": a card stays when it is already in the deck (so its copies can be adjusted) or when one
## more copy keeps both the Champion limit and the two-domain rule intact.
func _card_is_addable(deck_ids: Array, id: String) -> bool:
	if int(cards.get(id, 0)) > 0:
		return true
	if String(catalog[id].get("rarity", "")).to_lower() == "champion" and _champion_copies(deck_ids) >= Rules.MAX_CHAMPION_COPIES:
		return false
	return _deck_accepts_card(deck_ids, id)

func _champion_copies(deck_ids: Array) -> int:
	var total := 0
	for id in deck_ids:
		if String(catalog.get(id, {}).get("rarity", "")).to_lower() == "champion":
			total += 1
	return total

## The domain rule only: copy limits are checked by the callers.
func _deck_accepts_card(deck_ids: Array, id: String) -> bool:
	var probe: Dictionary = catalog.get(id, {}).duplicate()
	probe["id"] = id
	return Rules.deck_accepts_domains(deck_ids, catalog, probe)

func _card_matches_domain_filter(card: Dictionary) -> bool:
	var domains := Rules.card_domains(card)
	if domains.is_empty():
		return domain_filter.has(NEUTRAL_DOMAIN)
	for domain in domains:
		if domain_filter.has(domain):
			return true
	return false

## Domain ids the catalog uses plus "neutra", sorted by their label like the UCLA 2 filter.
func _domain_filter_values() -> Array:
	var values: Array = [NEUTRAL_DOMAIN]
	for card in catalog.values():
		for domain in Rules.card_domains(card):
			if domain not in values: values.append(domain)
	values.sort_custom(func(a, b): return _domain_label(String(a)).naturalnocasecmp_to(_domain_label(String(b))) < 0)
	return values

func _domain_label(domain: String) -> String:
	return "Neutra" if domain == NEUTRAL_DOMAIN else Rules.domain_name(domain)

## UCLA 2's folding facet: a header with an arrow that unfolds toggle chips, each carrying the domain seal.
func _domain_folding_list() -> Control:
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 6)
	var header := FoldingHeader.new()
	header.custom_minimum_size = Vector2(0, 48)
	header.open = domain_filter_open
	header.text = "Domínio (%d)" % domain_filter.size() if not domain_filter.is_empty() else "Domínio"
	holder.add_child(header)
	var chips := HFlowContainer.new()
	chips.visible = domain_filter_open
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	holder.add_child(chips)
	header.pressed.connect(func():
		chips.visible = not chips.visible
		domain_filter_open = chips.visible
		header.open = chips.visible
		header.queue_redraw())
	for value in _domain_filter_values():
		var domain := String(value)
		var chip := _domain_chip(_domain_label(domain))
		chip.set_pressed_no_signal(domain_filter.has(domain))
		chip.toggled.connect(func(on: bool):
			if on: domain_filter[domain] = true
			else: domain_filter.erase(domain)
			_show_editor())
		_add_domain_seal(chip, domain)
		chips.add_child(chip)
	return holder

func _domain_chip(text: String) -> Button:
	var chip := Button.new()
	chip.text = text
	chip.toggle_mode = true
	chip.custom_minimum_size = Vector2(0, 40)
	chip.add_theme_font_size_override("font_size", 17)
	var off := UI.box(Color("#1d1a26"), 16, Color(UI.GOLD, 0.35), 2)
	var on := UI.box(Color("#c99a3a"), 16, UI.GOLD_LIGHT, 2)
	for style in [off, on]:
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 4
		style.content_margin_bottom = 4
	chip.add_theme_stylebox_override("normal", off)
	chip.add_theme_stylebox_override("hover", off)
	chip.add_theme_stylebox_override("pressed", on)
	chip.add_theme_stylebox_override("hover_pressed", on)
	chip.add_theme_color_override("font_pressed_color", Color("#1a1206"))
	chip.add_theme_color_override("font_hover_pressed_color", Color("#1a1206"))
	return chip

## Puts the same seal the cards carry (smaller) at the left of the chip, vertically centered.
func _add_domain_seal(chip: Button, domain: String) -> void:
	var seal_size := 25.0
	chip.add_theme_font_size_override("font_size", 15)
	for style_name in ["normal", "hover", "pressed", "hover_pressed"]:
		var style: StyleBoxFlat = chip.get_theme_stylebox(style_name)
		style.content_margin_left = 10 + seal_size + 6
	var icon := DomainSeal.new().setup(domain, seal_size)
	icon.set_anchor(SIDE_LEFT, 0.0)
	icon.set_anchor(SIDE_RIGHT, 0.0)
	icon.set_anchor(SIDE_TOP, 0.5)
	icon.set_anchor(SIDE_BOTTOM, 0.5)
	icon.offset_left = 10
	icon.offset_right = 10 + seal_size
	icon.offset_top = -seal_size / 2.0
	icon.offset_bottom = seal_size / 2.0
	chip.add_child(icon)

## The header of a folding list: a big left-aligned button with an arrow on the right.
class FoldingHeader extends Button:
	const UITheme = preload("res://scripts/ui/ui_theme.gd")
	var open := false

	func _init() -> void:
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_theme_font_size_override("font_size", 20)

	func _draw() -> void:
		var center := Vector2(size.x - 20, size.y / 2)
		var arrow := PackedVector2Array([center + Vector2(-7, -4), center + Vector2(7, -4), center + Vector2(0, 5)]) if open \
			else PackedVector2Array([center + Vector2(-4, -7), center + Vector2(5, 0), center + Vector2(-4, 7)])
		draw_colored_polygon(arrow, UITheme.GOLD_LIGHT)

func _deck_card_row(id: String) -> Control:
	var card: Dictionary = catalog.get(id, {})
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(0, 62)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.clip_contents = true
	tile.add_theme_stylebox_override("panel", UI.box(Color("#17131d"), 4, Color(UI.GOLD, 0.5), 1))
	tile.mouse_filter = Control.MOUSE_FILTER_PASS # still lets the surrounding ScrollContainer scroll
	tile.gui_input.connect(_on_deck_tile_input.bind(id))
	row.add_child(tile)
	var art := ArtBanner.make(String(card.get("art", "")))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.modulate = Color(0.42, 0.4, 0.42, 0.7)
	tile.add_child(art)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	tile.add_child(content)
	var stats := Control.new()
	stats.custom_minimum_size = Vector2(78, 56)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.draw.connect(func():
		Face.draw_gem(stats, "orb", Vector2(14, 28), 11.5, UI.MANA, str(int(card.get("cost", 0))), Color.WHITE, 0.78)
		if String(card.get("type", "")) == "creature":
			stats.draw_string(UI.font("heavy"), Vector2(34, 32), "|", HORIZONTAL_ALIGNMENT_CENTER, 10, 13, UI.TEXT_DIM)
			Face.draw_power_badge(stats, Vector2(61, 28), 11.5, int(card.get("power", 0)))
	)
	content.add_child(stats)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(text)
	var title := _label(String(card.get("name", id)), 18, UI.GOLD_LIGHT)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(title)
	var card_type := "Criatura" if String(card.get("type", "")) == "creature" else "Feitiço"
	var card_element := String(card.get("element", "")).capitalize()
	var card_details := "%s · %s" % [card_type, card_element] if not card_element.is_empty() else card_type
	text.add_child(_label(card_details, 13, UI.TEXT_DIM))
	var copies := _label("×%d" % int(cards[id]), 21, UI.GOLD_LIGHT)
	copies.custom_minimum_size.x = 45
	content.add_child(copies)
	var buttons := VBoxContainer.new()
	for delta in [1, -1]:
		var button := _button("+" if delta == 1 else "−", func():
			if delta == 1: _add_card(id)
			else: _remove_card(id))
		button.custom_minimum_size = Vector2(38, 29)
		button.disabled = delta == 1 and int(cards[id]) >= Rules.max_copies_for_card(card)
		buttons.add_child(button)
	row.add_child(buttons)
	return row

## Right-clicking a deck list tile opens the same full-screen card overlay as the collection tiles.
func _on_deck_tile_input(event: InputEvent, id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_inspect(id)
		get_viewport().set_input_as_handled()

func _inspect(id: String) -> void:
	var card: Dictionary = catalog.get(id, {})
	if card.is_empty(): return
	var overlay = preload("res://scripts/ui/card_overlay.gd").new()
	overlay.definition = card.duplicate(true)
	overlay.cost = int(card.get("cost", 0))
	overlay.power = int(card.get("power", 0))
	add_child(overlay)

func _add_card(id: String) -> void:
	if int(cards.get(id, 0)) < Rules.max_copies_for_card(catalog.get(id, {})) and _deck_accepts_card(_expanded_deck_ids(), id):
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
	if deck_store != null:
		var target_id := editing_database_id if deck_store.is_cloud() else editing
		deck_store.save_deck(target_id, deck_name.strip_edges(), cards.duplicate(true), "Deck criado por você.")
		if deck_store.is_cloud():
			notice = "Salvando na conta Google…"
			_show_editor()
		else:
			_show_list()
		return
	decks[editing] = {"id": editing, "name": deck_name.strip_edges(), "cards": cards.duplicate(true), "description": "Deck criado por você."}
	_save_all()
	_show_list()
