extends RefCounted
## Printed, catalog-only relationships. Never inspect a player deck, random pool or live instance.

static var _indexed := false
static var _links := {}
static var _catalog := {}

static func for_card(card_id: String) -> Array:
	if not _indexed:
		_indexed = true
		_catalog = CardDB.data()["cards"]
		_index()
	return (_links.get(card_id, []) as Array).duplicate(true)


static func _index() -> void:
	_variant("bola_de_neve", "grande_bola_de_neve", "Evolu\u00e7\u00e3o")
	_variant("rai_emofitir_dissolvido", "fragmento_de_rai_emofitir", "Fragmento", "Rai’Emofitir")
	for id: String in _catalog:
		var cd: Dictionary = _catalog[id]
		_variant(id, str(cd.get("transform", {}).get("into", "")))
		var lunar: Dictionary = cd.get("moon_form", {})
		if lunar.has("full"):
			_variant(id, str(lunar["full"]), "Forma de lobo", "Forma humana")
		var payoff := str(cd.get("fragment_payoff", {}).get("summon", ""))
		_variant(id, payoff, "Invoca", "Fragmento")
		_scan(id, cd)


static func _scan(source: String, value: Variant) -> void:
	if value is Array:
		for entry: Variant in value:
			_scan(source, entry)
	elif value is Dictionary:
		match str(value.get("action", "")):
			"transform_self", "fuse", "shuffle_transformed_into_deck":
				_variant(source, str(value.get("into", "")))
				if value.get("action") == "fuse":
					_link(source, str(value.get("card", "")), "Combina com")
			"summon", "summon_delayed", "put_artifact", "decoy", "add_card":
				_created(source, str(value.get("card", "")), str(value.get("action", "")))
			"grave_to_hand":
				_created(source, str(value.get("fallback_card", "")), "")
			"snowball":
				if source not in ["bola_de_neve", "grande_bola_de_neve"]:
					_link(source, "bola_de_neve", "Lan\u00e7a")
					_link(source, "grande_bola_de_neve", "Lan\u00e7a")
			"search_deck", "grave_retrieve":
				for id: Variant in value.get("card_ids", []):
					_link(source, str(id), "Procura" if value.get("action") == "search_deck" else "Recupera")
		for entry: Variant in value.values():
			if entry is Array or entry is Dictionary:
				_scan(source, entry)


static func _created(source: String, target: String, action: String) -> void:
	if not _catalog.has(target):
		return
	var is_token: bool = _catalog[target].get("token", false)
	_link(source, target, "Ficha" if is_token else ("Invoca" if action in ["summon", "summon_delayed"] else "Cria"))


static func _variant(source: String, target: String, next := "Transforma\u00e7\u00e3o", previous := "Forma original") -> void:
	_link(source, target, next)
	_link(target, source, previous)


static func _link(source: String, target: String, label: String) -> void:
	if source == target or not _catalog.has(source) or not _catalog.has(target):
		return
	var links: Array = _links.get_or_add(source, [])
	for entry: Dictionary in links:
		if entry["id"] == target:
			return
	links.append({"id": target, "label": label})
