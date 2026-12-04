extends Node
## Guarda os decks do UCLA 3 no dispositivo como convidado e na conta Supabase com Google.
## O conteúdo leva um identificador do jogo para não misturar decks de outros UCLA na mesma tabela.

signal changed
signal saved(deck: Dictionary)
signal deleted(deck_id: String)
signal failed(message: String)
signal import_finished(imported: int, failed_count: int)

const SAVE_PATH := "user://custom_decks.json"
const GAME_KEY := "ucla3"
const MAX_DECKS := 24
const MAX_NAME := 60
const ACTION_TIMEOUT := 25.0

var busy := false
var _cloud_rows: Dictionary = {}
var _cloud_user_id := ""
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _operation_serial := 0
var _import_ok := 0
var _import_failed := 0
var _importing := false

func _ready() -> void:
	var auth := _auth()
	if auth == null:
		return
	auth.state_changed.connect(_on_auth_state_changed)
	auth.action_completed.connect(_on_action_completed)
	_sync_cloud_rows(auth.state)

func _auth() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("SupabaseAuth") if tree != null else null

func is_cloud() -> bool:
	var auth := _auth()
	return auth != null and auth.is_signed_in()

func is_loading_account() -> bool:
	var auth := _auth()
	return is_cloud() and String(auth.state.get("stats_status", "")) == "loading"

func account_name() -> String:
	var auth := _auth()
	if auth == null or not auth.is_signed_in():
		return ""
	var profile: Dictionary = auth.state.get("profile", {})
	var user: Dictionary = auth.state.get("user", {})
	for candidate in [profile.get("display_name", ""), profile.get("username", ""), user.get("email", "")]:
		if not String(candidate).is_empty():
			return String(candidate)
	return "Conta Google"

func list() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if is_cloud():
		for row in _cloud_rows.values():
			rows.append(_public_row(row, true))
	else:
		for row in _read_local_rows():
			rows.append(_public_row(row, false))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("id", "")) > String(b.get("id", "")))
	return rows

func local_deck_count() -> int:
	return _read_local_rows().size()

func is_importing() -> bool:
	return _importing

func save_deck(deck_id: String, deck_name: String, cards: Dictionary, description := "Deck criado por você.") -> void:
	var clean_name := deck_name.strip_edges().left(MAX_NAME)
	if clean_name.is_empty():
		failed.emit("Escolha um nome para o deck.")
		return
	var content := {"game": GAME_KEY, "leader": "", "cards": cards.duplicate(true), "description": description}
	if is_cloud():
		if deck_id.is_empty() and _cloud_rows.size() >= MAX_DECKS:
			failed.emit("Limite de %d decks atingido. Exclua algum para criar outro." % MAX_DECKS)
			return
		_enqueue({"kind": "save_deck", "id": deck_id, "name": clean_name, "content": content})
		return
	if deck_id.is_empty() and _read_local_deck_map().size() >= MAX_DECKS:
		failed.emit("Limite de %d decks atingido. Exclua algum para criar outro." % MAX_DECKS)
		return
	var local_id := deck_id if not deck_id.is_empty() else _new_local_id()
	var local := _read_local_deck_map()
	local[local_id] = {"id": local_id, "name": clean_name, "cards": cards.duplicate(true), "description": description}
	if _write_local_deck_map(local):
		var row := {"id": local_id, "name": clean_name, "content": content}
		saved.emit(_public_row(row, false))
		changed.emit()

func delete_deck(deck_id: String) -> void:
	if is_cloud():
		_enqueue({"kind": "delete_deck", "id": deck_id})
		return
	var local := _read_local_deck_map()
	if local.erase(deck_id) and _write_local_deck_map(local):
		deleted.emit(deck_id)
		changed.emit()

func import_local_decks() -> void:
	if not is_cloud() or _importing or busy:
		return
	var local_rows := _read_local_rows()
	if local_rows.is_empty():
		import_finished.emit(0, 0)
		return
	_importing = true
	_import_ok = 0
	_import_failed = 0
	var free_slots := maxi(0, MAX_DECKS - _cloud_rows.size())
	for row in local_rows:
		if free_slots <= 0:
			_import_failed += 1
			continue
		free_slots -= 1
		var content: Dictionary = row.get("content", {}).duplicate(true)
		content["game"] = GAME_KEY
		content["leader"] = ""
		_enqueue({
			"kind": "save_deck",
			"id": "",
			"name": String(row.get("name", "Deck sem nome")).strip_edges().left(MAX_NAME),
			"content": content,
			"import_local_id": String(row.get("local_key", row.get("id", ""))),
		})
	if _queue.is_empty() and _current.is_empty():
		_importing = false
		import_finished.emit(_import_ok, _import_failed)

func _new_local_id() -> String:
	return "custom_%d_%04x" % [Time.get_unix_time_from_system(), randi() % 0x10000]

func _read_local_deck_map() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return parsed if parsed is Dictionary else {}

func _read_local_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var local := _read_local_deck_map()
	for key in local:
		var deck: Variant = local.get(key, {})
		if not deck is Dictionary:
			continue
		var deck_id := String(deck.get("id", key))
		var content := {
			"game": GAME_KEY,
			"leader": "",
			"cards": deck.get("cards", {}).duplicate(true) if deck.get("cards", {}) is Dictionary else {},
			"description": String(deck.get("description", "Deck criado por você.")),
		}
		rows.append({"id": deck_id, "local_key": String(key), "name": String(deck.get("name", "Deck sem nome")), "content": content})
	return rows

func _write_local_deck_map(decks: Dictionary) -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		failed.emit("Não foi possível salvar os decks neste dispositivo.")
		return false
	file.store_string(JSON.stringify(decks, "  "))
	return true

func _public_row(row: Dictionary, cloud: bool) -> Dictionary:
	var content: Dictionary = row.get("content", {}) if row.get("content", {}) is Dictionary else {}
	var cards: Dictionary = content.get("cards", {}) if content.get("cards", {}) is Dictionary else {}
	return {
		"id": String(row.get("id", "")),
		"name": String(row.get("name", "Deck sem nome")),
		"cards": cards.duplicate(true),
		"description": String(content.get("description", "Deck criado por você.")),
		"database_id": String(row.get("id", "")) if cloud else "",
		"cloud": cloud,
	}

func _sync_cloud_rows(auth_state: Dictionary) -> void:
	var user: Dictionary = auth_state.get("user", {}) if auth_state.get("user", {}) is Dictionary else {}
	var user_id := String(user.get("id", "")) if bool(auth_state.get("signed_in", false)) else ""
	var same_user := not user_id.is_empty() and user_id == _cloud_user_id
	var next_rows: Dictionary = {}
	for row in auth_state.get("decks", []):
		if not row is Dictionary:
			continue
		var content: Dictionary = row.get("content", {}) if row.get("content", {}) is Dictionary else {}
		if String(content.get("game", "")) != GAME_KEY:
			continue
		next_rows[String(row.get("id", ""))] = row.duplicate(true)
	if same_user and busy:
		for row_id in _cloud_rows:
			if not next_rows.has(row_id):
				next_rows[row_id] = _cloud_rows[row_id]
	_cloud_rows = next_rows
	_cloud_user_id = user_id

func _on_auth_state_changed(auth_state: Dictionary) -> void:
	_sync_cloud_rows(auth_state)
	changed.emit()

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
		_finish_current("Entre com Google para usar os decks da conta.", {})
		return
	_operation_serial += 1
	var serial := _operation_serial
	get_tree().create_timer(ACTION_TIMEOUT).timeout.connect(func():
		if _operation_serial == serial and not _current.is_empty():
			_finish_current("O servidor demorou demais para responder. Tente novamente.", {}))
	if String(_current.get("kind", "")) == "save_deck":
		auth.save_deck(String(_current.get("id", "")), String(_current.get("name", "")), _current.get("content", {}))
	else:
		auth.delete_deck(String(_current.get("id", "")))

func _on_action_completed(action: Dictionary) -> void:
	if _current.is_empty() or String(action.get("kind", "")) != String(_current.get("kind", "")):
		return
	var data: Dictionary = action.get("data", {}) if action.get("data", {}) is Dictionary else {}
	_finish_current(String(action.get("error", "")), data)

func _finish_current(error_message: String, data: Dictionary) -> void:
	var operation := _current
	_current = {}
	_operation_serial += 1
	var import_id := String(operation.get("import_local_id", ""))
	if not error_message.is_empty():
		if not import_id.is_empty():
			_import_failed += 1
		failed.emit(_friendly_error(error_message))
	elif String(operation.get("kind", "")) == "save_deck":
		var row := data
		if row.is_empty():
			row = {"id": operation.get("id", ""), "name": operation.get("name", ""), "content": operation.get("content", {})}
		var row_id := String(row.get("id", ""))
		if not row_id.is_empty():
			_cloud_rows[row_id] = row.duplicate(true)
		if not import_id.is_empty():
			_import_ok += 1
			var local := _read_local_deck_map()
			local.erase(import_id)
			_write_local_deck_map(local)
		saved.emit(_public_row(row, true))
	else:
		var deleted_id := String(operation.get("id", ""))
		_cloud_rows.erase(deleted_id)
		deleted.emit(deleted_id)
	changed.emit()
	var import_complete := _queue.is_empty() and _importing
	_pump()
	if import_complete:
		_importing = false
		import_finished.emit(_import_ok, _import_failed)

static func _friendly_error(message: String) -> String:
	var lowered := message.to_lower()
	if lowered.contains("deck_limit_reached"):
		return "Limite de %d decks atingido. Exclua algum para criar outro." % MAX_DECKS
	if lowered.contains("failed to fetch") or lowered.contains("network") or lowered.contains("conex"):
		return "Sem conexão com a conta. Verifique sua internet e tente de novo."
	return "Não foi possível concluir: %s" % message
