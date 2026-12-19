extends DeckStore
## One Supabase identity, a 3.5-only table. Guests keep using their native 3.5 file.
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Local := preload("res://scripts/ucla35/local_deck_builder.gd")
const TABLE := "/rest/v1/decks_ucla35"
const CLOUD_PREFIX := "ucla35:cloud:"
const COLUMNS := "id,name,content,created_at,updated_at"
const MAX_DESCRIPTION := 2000
const DOMAINS := ["furia","fluxo","tormenta","devocao","natureza","montanha","trevas"]

var ucla35_format := Opening.STANDARD_FORMAT
var cloud_status := "guest"
var cloud_error := ""
var _last_fetch := -30001
var _owner := ""
var _generation := 0
var _rows: Array[Dictionary] = []

func _ready() -> void:
	if ucla35_format == Opening.FORMATION_FORMAT and local_path == Local.SAVE_PATH:
		local_path = Local.FORMATION_SAVE_PATH
	var auth := _auth()
	if ucla35_format != Opening.FORMATION_FORMAT and allow_cloud and auth != null:
		auth.state_changed.connect(_on_auth35)
		_on_auth35(auth.state)

func _exit_tree() -> void:
	var auth := _auth()
	if auth != null and auth.state_changed.is_connected(_on_auth35):
		auth.state_changed.disconnect(_on_auth35)

func is_cloud() -> bool:
	var auth := _auth()
	return ucla35_format != Opening.FORMATION_FORMAT and allow_cloud and auth != null and auth.is_signed_in()

func account_name() -> String:
	return super.account_name() if is_cloud() else ""

func list() -> Array[Dictionary]:
	return _rows.duplicate(true) if is_cloud() else local_decks()

func _identity() -> String:
	return String(_auth().state.get("user",{}).get("id","")) if is_cloud() else ""

func _on_auth35(_state: Dictionary) -> void:
	var owner := _identity()
	if owner == _owner:
		return
	_owner = owner
	_generation += 1
	_rows.clear()
	busy = false
	cloud_error = ""
	_last_fetch = -30001
	cloud_status = "guest" if owner.is_empty() else "loading"
	changed.emit()
	if not owner.is_empty():
		refresh_cloud.call_deferred()

func refresh_if_stale() -> void:
	if is_cloud() and not busy and Time.get_ticks_msec() - _last_fetch > 30000:
		_last_fetch = Time.get_ticks_msec()
		refresh_cloud.call_deferred()

func refresh_cloud() -> void:
	if not is_cloud() or busy:
		return
	busy = true
	cloud_error = ""
	cloud_status = "loading"
	_last_fetch = Time.get_ticks_msec()
	changed.emit()
	var generation := _generation
	var response := await _request_35(HTTPClient.METHOD_GET,TABLE+"?select="+COLUMNS+"&order=created_at.desc")
	if generation != _generation:
		return
	busy = false
	if not bool(response.get("ok",false)) or not response.get("data") is Array:
		cloud_status = "error"
		cloud_error = String(response.get("error","Não consegui carregar seus decks do UCLA 3.5."))
		changed.emit()
		return
	_rows.clear()
	for row: Variant in response.data:
		var entry := _cloud_entry(row)
		if not entry.is_empty():
			_rows.append(entry)
	cloud_status = "ready"
	_mark_import_handled(local_decks().filter(_same_imported_payload))
	changed.emit()

func _request_35(method: HTTPClient.Method, path: String, payload := {}) -> Dictionary:
	var auth := _auth()
	if auth == null or not is_cloud():
		return {"ok":false,"error":"Entre com Google para usar seus decks da conta."}
	var token: String = auth.match_access_token()
	if token.is_empty():
		return {"ok":false,"error":"Sessão indisponível. Entre com Google novamente."}
	var config: Dictionary = auth.get_script().get_script_constant_map()
	var base := String(config.get("PROJECT_URL",""))
	var key := String(config.get("PUBLISHABLE_KEY",""))
	if not base.begins_with("https://") or key.is_empty() or not path.begins_with(TABLE):
		return {"ok":false,"error":"Servidor de decks 3.5 não configurado."}
	var request := HTTPRequest.new()
	request.timeout = OPERATION_TIMEOUT
	request.body_size_limit = 512 * 1024
	add_child(request)
	var headers := PackedStringArray(["apikey: "+key,"Authorization: Bearer "+token,"Accept: application/json"])
	if method in [HTTPClient.METHOD_POST,HTTPClient.METHOD_PATCH]:
		headers.append("Content-Type: application/json")
		headers.append("Prefer: return=representation")
	elif method == HTTPClient.METHOD_DELETE:
		headers.append("Prefer: return=representation")
	if request.request(base+path,headers,method,JSON.stringify(payload) if method in [HTTPClient.METHOD_POST,HTTPClient.METHOD_PATCH] else "") != OK:
		request.queue_free()
		return {"ok":false,"error":"Não foi possível conectar ao servidor de decks 3.5."}
	var answer: Array = await request.request_completed
	request.queue_free()
	var status := int(answer[1])
	var body: PackedByteArray = answer[3]
	var data: Variant = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if int(answer[0]) == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300:
		return {"ok":true,"data":data}
	var error := "Não foi possível acessar seus decks do UCLA 3.5."
	if data is Dictionary:
		var detail := String(data.get("message",""))
		if detail.contains(DECK_LIMIT_ERROR) or detail.contains("decks_ucla35_owner_slot"):
			error = "Limite de %d decks do UCLA 3.5 nesta conta." % deck_limit()
		elif data.get("code") in ["PGRST205","42P01"]:
			error = "A tabela de decks do UCLA 3.5 ainda não foi instalada no Supabase."
	elif status == 401:
		error = "Sua sessão expirou. Entre com Google novamente."
	return {"ok":false,"error":error}

func _cloud_entry(row: Variant) -> Dictionary:
	if not row is Dictionary or not row.get("content") is Dictionary or String(row.get("id","")).is_empty():
		return {}
	var c: Dictionary = row.content
	if not c.get("cards") is Array or not c.get("domains") is Array:
		return {}
	return _entry(CLOUD_PREFIX+String(row.id),{"label":row.name,"description":c.get("description",""),
		"cards":c.cards,"domains":c.domains,"featured":c.get("featured",""),"updated_at":row.get("updated_at",""),
		"created_at":row.get("created_at","")},true)

func local_decks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var records := Local._read_records(local_path)
	for id in records:
		if not String(id).begins_with(Local.ID_PREFIX) or not records[id] is Dictionary:
			continue
		var data: Dictionary = records[id]
		if not data.get("cards", []) is Array or not data.get("domains", []) is Array:
			continue
		result.append(_entry(String(id), data))
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return String(a.updated_at) > String(b.updated_at) if a.updated_at != b.updated_at else String(a.name).naturalnocasecmp_to(String(b.name)) < 0)
	return result

func _entry(id: String, data: Dictionary, cloud := false) -> Dictionary:
	var cards := {}
	# Keep old/out-of-rotation IDs visible so users can repair their draft instead of losing it.
	for raw in data.get("cards", []):
		if raw is String:
			cards[raw] = int(cards.get(raw, 0)) + 1
	var featured := String(data.get("featured", ""))
	if not cards.has(featured):
		featured = String(cards.keys()[0]) if not cards.is_empty() else ""
		for key in cards:
			if CardDB.card(key).get("type") == "unit":
				featured = String(key)
				break
	return {"id":id,"name":String(data.get("label", "Deck sem nome")),"description":String(data.get("description", "")),
		"leader":"","incarnation_id":"","cards":cards,"domains":data.get("domains", []).duplicate(),"featured":featured,
		"updated_at":String(data.get("updated_at", "")),"created_at":String(data.get("created_at","")),"problems":[],"cloud":cloud}

func _pack(deck_name: String, cards: Dictionary, description: String, selection: Variant, featured := "") -> Dictionary:
	var name_text := deck_name.strip_edges().left(MAX_NAME)
	var domains: Array = selection if selection is Array else []
	var checked := {}
	if domains.size() > 2:
		return {"error":"Escolha no máximo dois domínios."}
	for domain in domains:
		if domain not in DOMAINS or checked.has(domain):
			return {"error":"Os domínios precisam ser válidos e distintos."}
		checked[domain] = true
	var list_ids: Array[String] = []
	for id in cards:
		var copies: Variant = cards[id]
		if not Local.is_playable(String(id)) or (not copies is int and not copies is float) or copies < 1 or copies > Opening.copy_limit(String(id), ucla35_format) or int(copies) != copies:
			return {"error":"Carta indisponível ou quantidade acima do limite."}
		for i in int(copies):
			list_ids.append(String(id))
	if name_text.is_empty() or list_ids.size() > Opening.deck_size(ucla35_format):
		return {"error":"Dê um nome e use no máximo %d cartas." % Opening.deck_size(ucla35_format)}
	var issues := Opening.validate_quantities(list_ids, ucla35_format)
	if not issues.is_empty():
		return {"error":issues[0]}
	var content := {"cards":list_ids,"domains":domains.duplicate(),"description":description.left(MAX_DESCRIPTION)}
	if list_ids.has(featured):
		content.featured = featured
	return {"name":name_text,"content":content}

func save_deck(deck_id: String, deck_name: String, _leader: String, cards: Dictionary, description := "", _incarnation_id := "", selection: Variant = null) -> void:
	var old := list().filter(func(entry): return entry.id == deck_id)
	var item := _pack(deck_name,cards,description,selection,String(old[0].featured) if not old.is_empty() else "")
	if item.has("error"):
		failed.emit(item.error)
		return
	if is_cloud():
		if not _can_write_cloud():
			return
		var generation := _generation
		busy = true
		var result := await _save_cloud(deck_id,item)
		if generation != _generation:
			failed.emit("A conta mudou; confira o destino antes de salvar novamente.")
			return
		busy = false
		if result.has("error"):
			failed.emit(result.error)
		else:
			saved.emit(result)
		changed.emit()
		return
	var records := Local._read_records(local_path)
	if deck_id.is_empty() and records.size() >= deck_limit():
		failed.emit("Limite de decks locais atingido.")
		return
	if not deck_id.is_empty() and (not deck_id.begins_with(Local.ID_PREFIX) or not records.has(deck_id)):
		failed.emit("Este deck local não existe mais.")
		return
	var id := Local.ID_PREFIX + Crypto.new().generate_random_bytes(16).hex_encode() if deck_id.is_empty() else deck_id
	var data: Dictionary = item.content
	data["label"] = item.name
	data["updated_at"] = Time.get_datetime_string_from_system(true)
	records[id] = data
	if not _write_records(records):
		failed.emit("Não foi possível guardar o deck neste dispositivo.")
		return
	saved.emit(_entry(id, data))
	changed.emit()

func _can_write_cloud() -> bool:
	if busy or cloud_status != "ready":
		failed.emit("A lista do UCLA 3.5 não está sincronizada. Atualize a lista antes de salvar.")
		return false
	return true

func _save_cloud(id: String, item: Dictionary) -> Dictionary:
	if not id.is_empty() and (not id.begins_with(CLOUD_PREFIX) or not _rows.any(func(row): return row.id == id)):
		return {"error":"Este deck não pertence à lista desta conta."}
	if id.is_empty() and _rows.size() >= deck_limit():
		return {"error":"Limite de %d decks do UCLA 3.5 nesta conta." % deck_limit()}
	var generation := _generation
	var path := TABLE+"?select="+COLUMNS
	if not id.is_empty():
		path += "&id=eq."+id.trim_prefix(CLOUD_PREFIX).uri_encode()
	var response := await _request_35(HTTPClient.METHOD_POST if id.is_empty() else HTTPClient.METHOD_PATCH,path,item)
	if generation != _generation:
		return {"error":"A conta mudou durante a gravação."}
	var data: Variant = response.get("data")
	if not response.get("ok",false):
		return {"error":response.error}
	if not data is Array or data.size() != 1:
		return {"error":"O servidor não confirmou a gravação."}
	var entry := _cloud_entry(data[0])
	if entry.is_empty():
		return {"error":"O servidor devolveu um deck inválido."}
	_rows = _rows.filter(func(row): return row.id != entry.id)
	_rows.append(entry)
	_rows.sort_custom(func(a,b): return a.created_at > b.created_at)
	return entry

func delete_deck(id: String) -> void:
	if is_cloud():
		if not _can_write_cloud() or not id.begins_with(CLOUD_PREFIX) or not _rows.any(func(row): return row.id == id):
			return
		busy = true
		var generation := _generation
		var response := await _request_35(HTTPClient.METHOD_DELETE,TABLE+"?id=eq."+id.trim_prefix(CLOUD_PREFIX).uri_encode()+"&select=id")
		if generation != _generation:
			return
		busy = false
		if not response.get("ok",false) or not response.get("data") is Array or response.data.size() != 1:
			failed.emit(String(response.get("error","O servidor não confirmou a exclusão.")))
			return
		_rows = _rows.filter(func(row): return row.id != id)
		deleted.emit(id)
		changed.emit()
		return
	var records := Local._read_records(local_path)
	if not id.begins_with(Local.ID_PREFIX) or not records.erase(id):
		return
	if not _write_records(records):
		failed.emit("Não foi possível excluir o deck.")
		return
	deleted.emit(id)
	changed.emit()

func _same_imported_payload(deck: Dictionary) -> bool:
	return _rows.any(func(row):
		if row.name != deck.name or row.cards != deck.cards or row.description != deck.description:
			return false
		var actual: Array = row.domains.duplicate()
		var expected: Array = deck.domains.duplicate()
		actual.sort()
		expected.sort()
		return actual == expected)

func _import_receipt_path() -> String:
	return local_path + ".imports.json"

func _mark_import_handled(decks: Array) -> bool:
	if _owner.is_empty() or decks.is_empty():
		return true
	var path := _import_receipt_path()
	var receipts := Local._read_records(path)
	var owner_key := _owner.sha256_text()
	var handled: Dictionary = receipts.get(owner_key, {})
	var added := false
	for deck: Dictionary in decks:
		if not handled.has(deck.id):
			handled[deck.id] = true
			added = true
	receipts[owner_key] = handled
	return not added or _write_records_to(path, receipts)

func pending_local_imports() -> Array[Dictionary]:
	if not is_cloud() or cloud_status != "ready" or _owner.is_empty():
		return []
	var receipts := Local._read_records(_import_receipt_path())
	var handled: Dictionary = receipts.get(_owner.sha256_text(), {})
	return local_decks().filter(func(deck): return not handled.has(deck.id) and not _same_imported_payload(deck))

func dismiss_local_imports() -> void:
	if not is_cloud() or busy or cloud_status != "ready":
		return
	if not _mark_import_handled(pending_local_imports()):
		failed.emit("Não foi possível ocultar o aviso neste dispositivo.")
		return
	changed.emit()

func import_local_decks() -> void:
	if not is_cloud() or not _can_write_cloud():
		return
	busy = true
	var generation := _generation
	var added := 0
	var unsuccessful := 0
	for deck in pending_local_imports():
		if _same_imported_payload(deck):
			_mark_import_handled([deck])
			continue
		var item := _pack(deck.name,deck.cards,deck.description,deck.domains,deck.featured)
		if not item.has("error"):
			item = await _save_cloud("",item)
		if generation != _generation:
			return
		if item.has("error"):
			unsuccessful += 1
		else:
			_mark_import_handled([deck])
			added += 1
	busy = false
	import_finished.emit(added,unsuccessful)
	changed.emit()

func _write_records(records: Dictionary) -> bool:
	return _write_records_to(local_path,records)

func _write_records_to(path: String, records: Dictionary) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(records, "\t"))
	file.flush()
	var code := file.get_error()
	file.close()
	return code == OK and DirAccess.rename_absolute(temp, path) == OK
