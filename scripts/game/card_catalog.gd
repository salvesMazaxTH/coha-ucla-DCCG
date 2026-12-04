extends RefCounted
## Cada JSON em data/cards representa uma carta; o id identifica a carta nos decks.

const CARDS_DIR := "res://data/cards"

static func load_cards() -> Dictionary:
	var catalog := {}
	_load_directory(CARDS_DIR, catalog)
	return catalog

static func _load_directory(path: String, catalog: Dictionary) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_error("Pasta de cartas não encontrada: %s" % path)
		return
	var directories := dir.get_directories()
	directories.sort()
	for folder in directories:
		_load_directory(path.path_join(folder), catalog)
	var files := dir.get_files()
	files.sort()
	for file in files:
		if not file.ends_with(".json"):
			continue
		var file_path := path.path_join(file)
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_path))
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("JSON de carta inválido: %s" % file_path)
			continue
		var id := String(parsed.get("id", ""))
		if id.is_empty() or catalog.has(id):
			push_error("ID de carta ausente ou duplicado em: %s" % file_path)
			continue
		catalog[id] = parsed
