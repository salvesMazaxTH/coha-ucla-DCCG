extends DeckStore
## Adapter for the original builder. Reads and writes the existing 3.5 local file, never cloud.
const Local := preload("res://scripts/ucla35/local_deck_builder.gd")
func _ready() -> void:
	pass
func _exit_tree() -> void:
	pass
func is_cloud() -> bool:
	return false
func account_name() -> String:
	return ""
func list() -> Array[Dictionary]:
	return local_decks()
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
func _entry(id: String, data: Dictionary) -> Dictionary:
	var cards := {}
	for raw in data.get("cards", []):
		var key := String(raw)
		if CardDB.data().cards.has(key):
			cards[key] = int(cards.get(key, 0)) + 1
	var featured := String(data.get("featured", ""))
	if not cards.has(featured):
		featured = String(cards.keys()[0]) if not cards.is_empty() else ""
		for key in cards:
			if CardDB.card(key).get("type") == "unit":
				featured = String(key)
				break
	return {"id":id,"name":String(data.get("label", "Deck sem nome")),"description":String(data.get("description", "")),
		"leader":"","incarnation_id":"","cards":cards,"domains":data.get("domains", []).duplicate(),"featured":featured,
		"updated_at":String(data.get("updated_at", "")),"problems":[],"cloud":false}
func save_deck(deck_id: String, deck_name: String, _leader: String, cards: Dictionary, description := "", _incarnation_id := "", selection: Variant = null) -> void:
	var records := Local._read_records(local_path)
	var creates := deck_id.is_empty()
	if creates and records.size() >= deck_limit():
		failed.emit("Limite de decks locais atingido.")
		return
	if not creates and (not deck_id.begins_with(Local.ID_PREFIX) or not records.has(deck_id)):
		failed.emit("Este deck local não existe mais.")
		return
	var name_text := deck_name.strip_edges().left(MAX_NAME)
	var domains: Array = selection if selection is Array else []
	var list_ids: Array[String] = []
	for id in cards:
		if not Local.is_playable(String(id)) or cards[id] != 1:
			failed.emit("O deck só pode conter uma cópia de cada carta jogável.")
			return
		list_ids.append(String(id))
	if name_text.is_empty() or list_ids.size() > 15:
		failed.emit("Dê um nome e use no máximo 15 cartas.")
		return
	var id := Local.ID_PREFIX + Crypto.new().generate_random_bytes(16).hex_encode() if creates else deck_id
	var data := {"label":name_text,"description":description,"cards":list_ids,"domains":domains.duplicate(),"updated_at":Time.get_datetime_string_from_system(true)}
	var previous: Dictionary = records.get(id, {})
	if list_ids.has(previous.get("featured", "")):
		data["featured"] = previous.featured
	records[id] = data
	if not _write_records(records):
		failed.emit("Não foi possível guardar o deck neste dispositivo.")
		return
	saved.emit(_entry(id, data))
	changed.emit()
func delete_deck(id: String) -> void:
	var records := Local._read_records(local_path)
	if not id.begins_with(Local.ID_PREFIX) or not records.erase(id):
		return
	if not _write_records(records):
		failed.emit("Não foi possível excluir o deck.")
		return
	deleted.emit(id)
	changed.emit()
func _write_records(records: Dictionary) -> bool:
	var temp := local_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(records, "\t"))
	file.flush()
	var code := file.get_error()
	file.close()
	return code == OK and DirAccess.rename_absolute(temp, local_path) == OK
