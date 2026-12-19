extends SceneTree
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func run() -> void:
	var builder = load("res://scripts/ui/deck_builder.gd").new()
	builder.ucla35_mode = true
	var path := "user://builder35_%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	builder.local_deck_path = path
	builder.size = Vector2(1440, 940)
	root.add_child(builder)
	await process_frame
	check(builder._view == "list" and not builder.store.is_cloud(), "native builder opens the original local deck gallery")
	var caption: Label
	for item in builder.find_children("*","Label",true,false):
		if item.text == "NOVO DECK":
			caption = item
			break
	check(is_instance_valid(caption),"native Novo Deck tile is available")
	if is_instance_valid(caption):
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		caption.get_parent().gui_input.emit(click)
	check(builder._view == "edit" and not is_instance_valid(builder._modal), "Novo Deck goes straight to the native editor")
	check(builder._cards.is_empty() and builder._deck_domains.is_empty() and builder._deck_id == "" and builder.store.list().is_empty(),"the new deck has no cards, domains or saved copy")

	builder._open_editor({"id":"","name":"Fixture 3.5","cards":{},"domains":["devocao","fluxo"]})
	await process_frame
	check(builder._view == "edit" and is_instance_valid(builder._card_flow) and is_instance_valid(builder._deck_grid), "native catalog, list and grid are in use")
	check(not builder._meters.has("inc") and builder._meters.has("elite") and builder._meters.has("total"), "only compatible construction meters")
	check(builder.catalog.sort_labels()[3].begins_with("Poder") and not builder.catalog.sort_labels().any(func(v): return v.begins_with("Ataque") or v.begins_with("Vida")), "sort uses Power instead of Attack and Life")
	check(not builder.catalog.facet_values.property.has("Encarnação de Líder") and builder._pool.has("ilva_irma_dos_tigres") and not builder._pool.has("tigre_do_capim_alto"), "only relevant filters and released playable cards")
	for id: String in ["negacao_de_neraqa", "veto_do_limiar"]:
		check(builder._pool.has(id) and not builder._outside_deck_domain(id), "released Fluxo instant appears in deck builder: " + id)
	var signature := {
		"card_id": "acolito_do_canto_baixo", "inst": {}, "face_down": false, "face_size": CardView.BASE,
		"cost_override": -1, "snowball_level": 0, "text_bonuses": {}, "ucla35_stat_badges": true,
	}
	var painter := CardView.new()
	painter.prepare_photo_painter(signature, 0.0, CardView.BASE.y)
	check(painter.ucla35_stat_badges, "offscreen catalog painter keeps the same UCLA35 badge renderer")
	signature.erase("ucla35_stat_badges")
	painter.prepare_photo_painter(signature, 0.0, CardView.BASE.y)
	check(not painter.ucla35_stat_badges, "legacy card photos keep legacy badges")
	painter.free()
	var outputs := OS.get_cmdline_user_args()
	if not outputs.is_empty() and DisplayServer.get_name() != "headless":
		var baked := false
		for frame in 240:
			await process_frame
			baked = builder._card_flow.find_children("*","Control",true,false).any(func(card): return card is CardView and card._photo_in_use != null and card._photo_in_use.is_ready())
			if baked:
				break
		await RenderingServer.frame_post_draw
		check(baked, "capture waits for the actual baked catalog portrait")
		check(root.get_texture().get_image().save_png(outputs[0]) == OK, "captured the native catalog after baking")
	for card: String in Decks.data.farol.cards:
		builder._add_card(card)
	var first: String = Decks.data.farol.cards[0]
	builder._add_card(first)
	builder._add_card("sentenca_do_badalo")
	check(builder._count_copies(builder._cards) == 20 and builder._cards[first] == 2 and builder._classify_35(builder._cards,builder._deck_domains).status == "legal", "two copies, 20 slots and legal deck count")
	builder._set_deck_grid_mode(true)
	await process_frame
	check(builder._deck_grid.visible and not builder._list_box.visible, "native deck grid switches from the original list")
	var catalog_face := builder._card_tile(first).get_child(0) as CardView
	check(catalog_face.ucla35_stat_badges and builder._deck_grid._tiles[first].card.ucla35_stat_badges, "catalog and deck grid use in-game Momentum and Power badges")
	catalog_face.get_parent().free()
	builder._inspect(first)
	check(builder._inspect_overlay.get_children().any(func(c): return c is CardView and c.ucla35_stat_badges), "inspection uses the same badge style")
	builder._close_inspect()
	var aldren_id := "aldren_bastiao_dos_vivos"
	var aldren_tile: Control = builder._card_tile(aldren_id)
	var aldren := aldren_tile.get_child(0) as CardView
	var tags: Array = aldren._panel_lines(CardDB.card(aldren_id))
	check(tags.any(func(line): return line.any(func(seg): return seg[0] == "Constante")), "Aldren prints Constante on builder card face")
	var face_tags: Array[Dictionary] = preload("res://scripts/ucla35/visual/card_ability_tags.gd").collect(CardDB.card(aldren_id))
	check(face_tags.any(func(tag): return tag.text == "Constante") and CardOverlay.describe(aldren_id, {}, -1, "", 0).contains("Esta criatura só recebe dano em duelos"), "native in-match face and glossary give Aldren the correct label and definition")
	aldren_tile.free()
	var old_cards: Array = Decks.data.farol.cards.slice(0, 15)
	var legacy := "UCLA35." + Marshalls.utf8_to_base64(JSON.stringify({"name":"Antigo","cards":old_cards,"domains":["devocao","fluxo"]}))
	var imported: Dictionary = builder._decode_deck_code(legacy)
	check(imported.has("deck") and builder._classify_35(imported.deck.cards,imported.deck.domains).status == "draft", "old 15-card codes remain editable drafts")
	var code: String = builder._make_deck_code()
	var roundtrip: Dictionary = builder._decode_deck_code(code)
	check(code.begins_with("UCLA35.") and roundtrip.get("deck",{}).get("cards",{}) == builder._cards and builder._decode_deck_code("CSA4.xxx").has("error"), "isolated format code round-trips and rejects UCLA 1 codes")
	builder._save()
	check(builder.store.list().size() == 1 and not builder._dirty, "native save writes the local 3.5 store")
	builder._show_list()
	builder._duplicate(builder.store.list()[0])
	check(builder.store.list().size() == 2, "duplicate uses the same store")
	builder.store.delete_deck(builder.store.list()[0].id)
	check(builder.store.list().size() == 1, "delete in the same store")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	quit(failures)
