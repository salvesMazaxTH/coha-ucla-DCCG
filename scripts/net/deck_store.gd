class_name DeckStore
extends Node
## The player's own decks. Signed in with Google: they live in the Supabase `decks` table (through the
## SupabaseAuth autoload). Playing as a guest: they live in this device's local storage (the browser's
## localStorage on the web export, user://decks.json on desktop).
##
## A deck is always handled as the same Dictionary, wherever it is kept:
##   {id, name, description, leader, incarnation_id, cards {card_id: copies}, created_at, updated_at, cloud, problems [String]}
## `problems` lists what had to be repaired while loading (unknown cards dropped, unknown Leader...).
## Rules are NOT enforced here: an unfinished deck is a valid draft. DeckDB.validate_cards judges it.
##
## Cloud writes are queued and sent one at a time, because SupabaseAuth only reports the latest action.

signal changed ## the list of decks changed (saved, deleted, account state changed)
signal saved(deck: Dictionary)
signal deleted(deck_id: String)
signal failed(message: String)
signal import_finished(imported: int, failed_count: int)

const STORAGE_KEY := "csa_user_decks_v1"
## Per format per account (or per device for a guest). The database enforces the same number on its own
## (supabase/migrations/202610250003_deck_limit.sql); keep the two in sync.
const MAX_DECKS := 24
const MAX_COMMANDER_DECKS := 18
const DECK_LIMIT_ERROR := "deck_limit_reached" ## what the database trigger raises
const MAX_NAME := 60
const MAX_CARD_COPIES := 99
const OPERATION_TIMEOUT := 20.0
const LOCAL_PREFIX := "local-"
const COMMANDER_STORAGE_KEY := "csa_commander_decks_v1"
const COMMANDER_LOCAL_PATH := "user://commander_decks.json"
const GRAND_COMMANDER_STORAGE_KEY := "csa_grand_commander_decks_v1"
const GRAND_COMMANDER_LOCAL_PATH := "user://grand_commander_decks.json" # Legacy XG file
const SMALL_GRAND_COMMANDER_LOCAL_PATH := "user://small_grand_commander_decks.json"
const SMALL_GRAND_COMMANDER_STORAGE_KEY := "csa_small_grand_commander_decks_v1"

## Where guest decks are kept outside the web export. Tests point this somewhere disposable.
var local_path := "user://decks.json"
var commander_local_path := COMMANDER_LOCAL_PATH
var grand_commander_local_path := GRAND_COMMANDER_LOCAL_PATH
var small_grand_commander_local_path := SMALL_GRAND_COMMANDER_LOCAL_PATH
var deck_format := "standard"
var use_web_storage := OS.has_feature("web")
## Tests switch this off so they stay on disposable local files even when a Google session is saved on this
## machine; otherwise they would write into the real account.
var allow_cloud := true
var busy := false

var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _operation_serial := 0
var _import_ok := 0
var _import_failed := 0
var _importing := false

func _ready() -> void:
	var auth := _auth()
	if auth != null:
		auth.state_changed.connect(_on_state_changed)
		auth.action_completed.connect(_on_action_completed)

func _exit_tree() -> void:
	var auth := _auth()
	if auth == null:
		return
	if auth.state_changed.is_connected(_on_state_changed):
		auth.state_changed.disconnect(_on_state_changed)
	if auth.action_completed.is_connected(_on_action_completed):
		auth.action_completed.disconnect(_on_action_completed)

func _auth() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("SupabaseAuth") if tree != null else null

func is_cloud() -> bool:
	var auth := _auth()
	return allow_cloud and auth != null and auth.is_signed_in()

## "Conta Google" name for the banner; empty for a guest.
func _is_commander() -> bool:
	return DeckDB.is_commander_format(deck_format)

func deck_limit() -> int:
	return MAX_COMMANDER_DECKS if _is_commander() else MAX_DECKS

func _commander_path() -> String:
	match deck_format:
		DeckDB.XG_COMMANDER_FORMAT: return grand_commander_local_path
		DeckDB.GRAND_COMMANDER_FORMAT: return small_grand_commander_local_path
		_: return commander_local_path

func _commander_storage_key() -> String:
	match deck_format:
		DeckDB.XG_COMMANDER_FORMAT: return GRAND_COMMANDER_STORAGE_KEY
		DeckDB.GRAND_COMMANDER_FORMAT: return SMALL_GRAND_COMMANDER_STORAGE_KEY
		_: return COMMANDER_STORAGE_KEY

func account_name() -> String:
	var auth := _auth()
	if auth == null or not auth.is_signed_in():
		return ""
	var profile: Dictionary = auth.state.get("profile", {})
	var user: Dictionary = auth.state.get("user", {})
	for candidate in [profile.get("display_name", ""), profile.get("username", ""), user.get("email", "")]:
		if String(candidate) != "":
			return String(candidate)
	return "Conta Google"

# ---------------------------------------------------------------- reading

## Every deck of the current destination (the account while signed in, this device otherwise), newest
## CREATED first. Editing a deck never moves it: the order only depends on when the deck was created.
func list() -> Array[Dictionary]:
	var decks: Array[Dictionary] = []
	if is_cloud():
		for row in _auth().state.get((deck_format + "_decks") if _is_commander() else "decks", []):
			if row is Dictionary:
				decks.append(_normalize(row, true))
	else:
		for row in _read_local_with_creation_dates():
			decks.append(_normalize(row, false))
	decks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["created_at"] != b["created_at"]:
			return String(a["created_at"]) > String(b["created_at"])
		return String(a["id"]) > String(b["id"])) # same instant: the id keeps the order stable
	return decks

func find(deck_id: String) -> Dictionary:
	for deck in list():
		if deck["id"] == deck_id:
			return deck
	return {}

## Decks saved on this device (guest mode) that could be moved into the account.
func local_decks() -> Array[Dictionary]:
	var decks: Array[Dictionary] = []
	for row in _read_local():
		decks.append(_normalize(row, false))
	return decks

func is_full() -> bool:
	return list().size() >= deck_limit()

func _normalize(row: Dictionary, cloud: bool) -> Dictionary:
	if not _is_commander():
		return normalize(row, cloud)
	var content: Dictionary = row.get("content", {})
	var clean_cards: Dictionary = {}
	var raw_cards: Dictionary = content.get("cards", {}) if content.get("cards", {}) is Dictionary else {}
	var problems: Array[String] = []
	for raw_id in raw_cards:
		var id := CardDB.canonical_card_id(String(raw_id))
		if not CardDB.data()["cards"].has(id):
			if problems.is_empty():
				problems.append("Cartas que não existem mais foram removidas deste deck.")
			continue
		var count: Variant = raw_cards[raw_id]
		var copies := clampi(int(count), 0, MAX_CARD_COPIES) if count is int or count is float else 0
		if copies > 0:
			clean_cards[id] = mini(int(clean_cards.get(id, 0)) + copies, MAX_CARD_COPIES)
	var commander := CardDB.canonical_card_id(String(content.get("commander", "")))
	if not DeckDB.commander_eligible(commander, true):
		if not commander.is_empty():
			problems.append("O Comandante salvo não está mais disponível.")
		commander = ""
	var id := String(row.get("id", ""))
	if not id.is_empty() and not id.begins_with(DeckDB.commander_prefix(deck_format)):
		id = DeckDB.commander_prefix(deck_format) + id
	return {"id": id, "name": String(row.get("name", "Deck sem nome")), "description": String(content.get("description", "")),
		"format": deck_format, "commander": commander, "incarnation_id": commander, "leader": "",
		"domains": CardDB.essences_of(CardDB.card(commander)) if not commander.is_empty() else [], "cards": DeckDB.sorted_cards(clean_cards), "cloud": cloud,
		"problems": problems, "created_at": String(row.get("created_at", row.get("updated_at", ""))),
		"updated_at": String(row.get("updated_at", row.get("created_at", "")))}

## Turns a stored row ({id, name, content{leader, cards, description}, updated_at}) into a deck, repairing
## whatever the card data no longer knows about instead of failing.
static func normalize(row: Dictionary, cloud: bool) -> Dictionary:
	var content: Dictionary = row.get("content", {}) if row.get("content", {}) is Dictionary else {}
	var problems: Array[String] = []
	var cards: Dictionary = {}
	var dropped := 0
	var raw_cards: Dictionary = content.get("cards", {}) if content.get("cards", {}) is Dictionary else {}
	for card_id in raw_cards:
		var copies := clampi(int(raw_cards[card_id]), 0, MAX_CARD_COPIES)
		if copies <= 0:
			continue
		var id := CardDB.canonical_card_id(String(card_id))
		if not CardDB.data()["cards"].has(id):
			dropped += copies
			continue
		cards[id] = mini(int(cards.get(id, 0)) + copies, MAX_CARD_COPIES)
	if dropped > 0:
		problems.append("%d carta%s que não existe%s mais foi%s removida%s." % [dropped, "" if dropped == 1 else "s", "" if dropped == 1 else "m", "" if dropped == 1 else "ram", "" if dropped == 1 else "s"])
	var leader := String(content.get("leader", ""))
	if not CardDB.data()["leaders"].has(leader):
		if leader != "":
			problems.append("O Líder \"%s\" não existe mais." % leader)
		leader = ""
	var raw_incarnation := String(content.get("incarnation_id", ""))
	var incarnation_id := ""
	if leader != "":
		incarnation_id = DeckDB.resolved_incarnation_id(leader, raw_incarnation)
		if raw_incarnation != "" and raw_incarnation != incarnation_id:
			problems.append("A Encarnação salva não combina com este Líder; a opção padrão foi restaurada.")
	var selection: Variant = DeckDB.domain_selection_in(content)
	if content.has("domains") and not DeckDB.domain_selection_error(leader, selection, true).is_empty():
		problems.append("Os domínios salvos não combinam com este Líder. Revise a seleção.")
		selection = DeckDB.fixed_domains(leader)
	return {
		"id": String(row.get("id", "")),
		"name": String(row.get("name", "Deck sem nome")),
		"description": String(content.get("description", "")),
		"leader": leader,
		"incarnation_id": incarnation_id,
		"cards": DeckDB.sorted_cards(cards),
		"domains": DeckDB.resolve_deck_domains(leader, cards, selection, incarnation_id),
		"created_at": String(row.get("created_at", row.get("updated_at", ""))),
		"updated_at": String(row.get("updated_at", row.get("created_at", ""))),
		"cloud": cloud,
		"problems": problems,
	}

## The JSON that gets stored for a deck.
static func to_content(leader: String, cards: Dictionary, description := "", incarnation_id := "", selection: Variant = null) -> Dictionary:
	var selected := DeckDB.resolved_incarnation_id(leader, incarnation_id)
	var content := {"leader": leader, "incarnation_id": selected, "cards": DeckDB.sorted_cards(cards), "description": description}
	content["domains"] = DeckDB.resolve_deck_domains(leader, cards, selection, selected)
	return content

static func clean_name(deck_name: String) -> String:
	var cleaned := deck_name.strip_edges().left(MAX_NAME)
	return cleaned if cleaned != "" else "Deck sem nome"

# ---------------------------------------------------------------- writing

## Creates (deck_id == "") or updates a deck. Emits `saved` with the stored deck, or `failed`.
func save_deck(deck_id: String, deck_name: String, leader: String, cards: Dictionary, description := "", incarnation_id := "", selection: Variant = null) -> void:
	_save_content(deck_id, deck_name, to_content(leader, cards, description, incarnation_id, selection))

func save_commander_deck(deck_id: String, deck_name: String, commander: String, cards: Dictionary, description := "") -> void:
	if not _is_commander():
		return
	if not DeckDB.commander_eligible(commander):
		failed.emit("Escolha uma criatura Mítica ou Campeã como Comandante antes de salvar.")
		return
	_save_content(deck_id, deck_name, {"format": deck_format, "commander": commander, "cards": DeckDB.sorted_cards(cards), "description": description})

func _save_content(deck_id: String, deck_name: String, content: Dictionary) -> void:
	var clean := clean_name(deck_name)
	if deck_id == "" and is_full():
		failed.emit("Limite de %d decks atingido. Exclua algum para criar outro." % deck_limit())
		return
	if is_cloud():
		_enqueue({"kind": "save_deck", "id": deck_id, "name": clean, "content": content})
	else:
		_save_local(deck_id, clean, content)

func delete_deck(deck_id: String) -> void:
	if is_cloud():
		_enqueue({"kind": "delete_deck", "id": deck_id})
	else:
		var rows := _read_local().filter(func(row: Dictionary) -> bool: return String(row.get("id", "")) != deck_id)
		if _write_local(rows):
			deleted.emit(deck_id)
			changed.emit()

## Moves every deck saved on this device into the signed-in account, one at a time. Each local copy is
## removed only after the account confirmed it.
func import_local_decks() -> void:
	if not is_cloud() or _importing:
		return
	var rows := _read_local()
	if rows.is_empty():
		import_finished.emit(0, 0)
		return
	_importing = true
	_import_ok = 0
	_import_failed = 0
	var free_slots := maxi(0, deck_limit() - list().size())
	for row in rows:
		if free_slots <= 0:
			_import_failed += 1 # stays on the device; it can be imported after the account frees a slot
			continue
		var deck := _normalize(row, false)
		if _is_commander() and String(deck["commander"]).is_empty():
			_import_failed += 1
			continue
		free_slots -= 1
		var content: Dictionary = row["content"] if _is_commander() else to_content(deck["leader"], deck["cards"], deck["description"], deck["incarnation_id"], deck["domains"])
		_enqueue({"kind": "save_deck", "id": "", "name": clean_name(deck["name"]), "content": content, "import_local_id": deck["id"]})
	if _queue.is_empty() and _current.is_empty(): # nothing could be sent (the account is full)
		_importing = false
		import_finished.emit(_import_ok, _import_failed)

# ---------------------------------------------------------------- local storage

func _read_local() -> Array[Dictionary]:
	if _is_commander():
		return _read_commander_local()
	var text := ""
	if use_web_storage:
		var value: Variant = JavaScriptBridge.eval("(function(){try{return window.localStorage.getItem(%s)||''}catch(e){return ''}})()" % JSON.stringify(STORAGE_KEY))
		text = String(value) if value != null else ""
	elif FileAccess.file_exists(local_path):
		text = FileAccess.get_file_as_string(local_path)
	var rows: Array[Dictionary] = []
	if text == "":
		return rows
	var parsed: Variant = JSON.parse_string(text)
	var raw: Array = parsed.get("decks", []) if parsed is Dictionary else []
	for row in raw:
		if row is Dictionary and String(row.get("id", "")) != "":
			rows.append(row)
	return rows

func _read_commander_local() -> Array[Dictionary]:
	var text := ""
	if use_web_storage:
		var value: Variant = JavaScriptBridge.eval("(function(){try{return window.localStorage.getItem(%s)||''}catch(e){return ''}})()" % JSON.stringify(_commander_storage_key()))
		text = String(value) if value != null else ""
	# Older builds already use this path; keep their decks and never move them implicitly.
	if text.is_empty() and FileAccess.file_exists(_commander_path()):
		text = FileAccess.get_file_as_string(_commander_path())
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else []
	var rows: Array[Dictionary] = []
	if parsed is Array:
		var seen := {}
		for entry in parsed:
			if not entry is Dictionary or not entry.get("id") is String or not entry.get("name") is String \
					or not entry.get("commander") is String or not entry.get("cards") is Dictionary \
					or not String(entry["id"]).begins_with(DeckDB.commander_prefix(deck_format)) or seen.has(entry["id"]):
				continue
			seen[entry["id"]] = true
			rows.append({"id": entry["id"], "name": entry["name"], "created_at": String(entry.get("created_at", "")),
				"updated_at": String(entry.get("updated_at", "")), "content": {"format": deck_format, "commander": entry["commander"],
				"cards": entry["cards"], "description": String(entry.get("description", ""))}})
	return rows

## Decks saved on this device before `created_at` existed have none: the last-changed date is the closest
## thing to a creation date, so it is written once into those rows and from then on never moves.
func _read_local_with_creation_dates() -> Array[Dictionary]:
	var rows := _read_local()
	var missing_any := false
	for row in rows:
		if String(row.get("created_at", "")) == "" and String(row.get("updated_at", "")) != "":
			row["created_at"] = String(row.get("updated_at", ""))
			missing_any = true
	if missing_any:
		_write_local(rows)
	return rows

func _write_local(rows: Array) -> bool:
	var text := JSON.stringify({"version": 1, "decks": rows})
	var path := local_path
	var storage_key := STORAGE_KEY
	if _is_commander():
		var legacy_rows: Array[Dictionary] = []
		for row: Dictionary in rows:
			var entry: Dictionary = row["content"].duplicate(true)
			for key in ["id", "name", "created_at", "updated_at"]:
				entry[key] = row.get(key, "")
			legacy_rows.append(entry)
		text = JSON.stringify(legacy_rows)
		path = _commander_path()
		storage_key = _commander_storage_key()
	if use_web_storage:
		var ok: Variant = JavaScriptBridge.eval("(function(){try{window.localStorage.setItem(%s,%s);return true}catch(e){return false}})()" % [JSON.stringify(storage_key), JSON.stringify(text)])
		if not bool(ok):
			failed.emit("O navegador não deixou salvar os decks neste dispositivo (armazenamento cheio ou bloqueado).")
			return false
		return true
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		failed.emit("Não foi possível salvar os decks neste dispositivo.")
		return false
	file.store_string(text)
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path)) != OK:
		failed.emit("Não foi possível gravar os decks neste dispositivo.")
		return false
	return true

func _save_local(deck_id: String, deck_name: String, content: Dictionary) -> void:
	var rows := _read_local()
	var now := Time.get_datetime_string_from_system(true) + "Z"
	var row: Dictionary = {}
	for existing in rows:
		if String(existing.get("id", "")) == deck_id and deck_id != "":
			row = existing
			break
	if row.is_empty():
		if rows.size() >= deck_limit():
			failed.emit("Limite de %d decks atingido. Exclua algum para criar outro." % deck_limit())
			return
		row = {"id": _new_local_id(), "created_at": now}
		rows.append(row)
	elif String(row.get("created_at", "")) == "":
		row["created_at"] = String(row.get("updated_at", now))
	row["name"] = deck_name
	row["content"] = content
	row["updated_at"] = now
	if not _write_local(rows):
		return
	saved.emit(_normalize(row, false))
	changed.emit()

func _new_local_id() -> String:
	return "%s%s%d-%08x" % [DeckDB.commander_prefix(deck_format) if _is_commander() else "", LOCAL_PREFIX, Time.get_unix_time_from_system(), randi()]

# ---------------------------------------------------------------- cloud queue

func _enqueue(operation: Dictionary) -> void:
	_queue.append(operation)
	busy = true
	_pump()

func _pump() -> void:
	if not _current.is_empty():
		return
	if _queue.is_empty():
		busy = false
		return
	var auth := _auth()
	_current = _queue.pop_front()
	if auth == null or not auth.is_signed_in():
		_finish_current("Entre com Google para usar seus decks da conta.", {})
		return
	_operation_serial += 1
	var serial := _operation_serial
	var tree := get_tree()
	if tree != null:
		tree.create_timer(OPERATION_TIMEOUT).timeout.connect(func():
			if _operation_serial == serial and not _current.is_empty():
				_finish_current("O servidor demorou demais para responder. Tente novamente.", {}))
	if _is_commander():
		var id := String(_current["id"]).trim_prefix(DeckDB.commander_prefix(deck_format))
		if _current["kind"] == "save_deck":
			auth.save_deck(id, _current["name"], _current["content"], deck_format)
		else:
			auth.delete_deck(id, deck_format)
	elif _current["kind"] == "save_deck":
		auth.save_deck(_current["id"], _current["name"], _current["content"])
	else:
		auth.delete_deck(_current["id"])

func _on_action_completed(action: Dictionary) -> void:
	if _current.is_empty() or String(action.get("kind", "")) != String(_current["kind"]):
		return
	if String(action.get("format", "standard")) != deck_format:
		return
	var error := String(action.get("error", ""))
	_finish_current(error, action.get("data", {}) if action.get("data", {}) is Dictionary else {})

func _on_state_changed(_state: Dictionary) -> void:
	changed.emit()

func _finish_current(error: String, data: Dictionary) -> void:
	var operation := _current
	_current = {}
	_operation_serial += 1
	var import_id := String(operation.get("import_local_id", ""))
	if error != "":
		if import_id != "":
			_import_failed += 1
		failed.emit(_friendly_error(error))
	elif operation["kind"] == "save_deck":
		var row: Dictionary = data if not data.is_empty() else {"id": operation["id"], "name": operation["name"], "content": operation["content"]}
		if import_id != "":
			_import_ok += 1
			var rows := _read_local().filter(func(r: Dictionary) -> bool: return String(r.get("id", "")) != import_id)
			_write_local(rows)
		saved.emit(_normalize(row, true))
	else:
		deleted.emit(String(operation["id"]))
	changed.emit()
	if _queue.is_empty() and _importing:
		_importing = false
		import_finished.emit(_import_ok, _import_failed)
	_pump()

func _friendly_error(error: String) -> String:
	var lowered := error.to_lower()
	if lowered.contains(DECK_LIMIT_ERROR):
		return "Limite de %d decks atingido. Exclua algum para criar outro." % deck_limit()
	if lowered.contains("failed to fetch") or lowered.contains("network") or lowered.contains("conex"):
		return "Sem conexão com a conta. Verifique sua internet e tente de novo."
	return "Não foi possível concluir: %s" % error
