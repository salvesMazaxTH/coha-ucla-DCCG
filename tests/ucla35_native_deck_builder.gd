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
	builder._new_deck()
	check(is_instance_valid(builder._modal), "native new deck modal offers templates without requiring a Leader")
	builder._close_modal()
	builder._open_editor({"id":"","name":"Fixture 3.5","cards":{},"domains":["devocao","fluxo"]})
	await process_frame
	check(builder._view == "edit" and is_instance_valid(builder._card_flow) and is_instance_valid(builder._deck_grid), "native catalog, list and grid are in use")
	check(not builder._meters.has("inc") and not builder._meters.has("elite") and builder._meters.has("total"), "only compatible construction meters")
	check(builder.catalog.sort_labels()[3].begins_with("Poder") and not builder.catalog.sort_labels().any(func(v): return v.begins_with("Ataque") or v.begins_with("Vida")), "sort uses Power instead of Attack and Life")
	check(not builder.catalog.facet_values.property.has("Encarnação de Líder") and builder._pool.has("ilva_irma_dos_tigres") and not builder._pool.has("tigre_do_capim_alto"), "only relevant filters and released playable cards")
	for card: String in Decks.data.farol.cards:
		builder._add_card(card)
	var first: String = Decks.data.farol.cards[0]
	builder._add_card(first)
	builder._add_card("sentenca_do_badalo")
	check(builder._cards.size() == 15 and builder._cards[first] == 1 and builder._classify_35(builder._cards,builder._deck_domains).status == "legal", "unique cards, 15 slots and legal deck count")
	builder._set_deck_grid_mode(true)
	await process_frame
	check(builder._deck_grid.visible and not builder._list_box.visible, "native deck grid switches from the original list")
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
