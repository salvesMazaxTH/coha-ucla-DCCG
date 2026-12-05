extends RefCounted
## Miniaturas de arte para a Crônica. Os retratos são importados sem mipmaps; desenhá-los direto em
## 40x40 serrilha. Aqui cada (carta, tamanho) vira uma ImageTexture já reduzida com Lanczos, criada uma
## única vez e reaproveitada por todas as linhas (e entre renderizações da tela).

static var catalog: Dictionary = {}
static var cache: Dictionary = {}
static var missing: Dictionary = {}


static func set_catalog(card_catalog: Dictionary) -> void:
	if catalog.hash() != card_catalog.hash():
		catalog = card_catalog
		cache.clear()
		missing.clear()


static func thumbnail(card_id: String, size: Vector2i) -> Texture2D:
	if card_id.is_empty():
		return null
	var key := "%s@%dx%d" % [card_id, size.x, size.y]
	if cache.has(key):
		return cache[key]
	if missing.has(card_id):
		return null
	var art_path := String(catalog.get(card_id, {}).get("art", ""))
	if art_path.is_empty() or not ResourceLoader.exists(art_path):
		missing[card_id] = true
		return null
	var source := load(art_path) as Texture2D
	if source == null:
		missing[card_id] = true
		return null
	var image := source.get_image()
	if image == null or image.is_empty():
		missing[card_id] = true
		return null
	if image.is_compressed():
		image.decompress()
	# Recorte no formato do alvo, ancorado um pouco acima do centro (rostos e criaturas ficam no alto).
	var source_size := Vector2(image.get_width(), image.get_height())
	var scale := maxf(size.x / source_size.x, size.y / source_size.y)
	var crop_size := Vector2(size) / scale
	var crop_origin := Vector2((source_size.x - crop_size.x) * 0.5, (source_size.y - crop_size.y) * 0.3)
	var crop := Rect2i(Vector2i(crop_origin.round()), Vector2i(crop_size.round()))
	crop = crop.intersection(Rect2i(Vector2i.ZERO, Vector2i(source_size)))
	var piece := image.get_region(crop)
	piece.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var texture := ImageTexture.create_from_image(piece)
	cache[key] = texture
	return texture
