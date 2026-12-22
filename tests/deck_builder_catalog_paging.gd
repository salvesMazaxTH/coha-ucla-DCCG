extends SceneTree

var _failed := false

func _expect(ok: bool, label: String) -> void:
	if not ok:
		_failed = true
		push_error(label)

func _settle() -> void:
	for i in range(4):
		await process_frame

func _rendered(builder: Variant) -> Array[String]:
	var ids: Array[String] = []
	for tile in builder._card_flow.get_children():
		ids.append(String(tile.get_child(0).card_id))
	return ids

func _init() -> void:
	await process_frame
	var mobile_script := GDScript.new()
	mobile_script.source_code = """extends "res://scripts/ui/deck_builder.gd"

var mobile_paging := true

func _uses_mobile_catalog_pagination() -> bool:
	return mobile_paging

func _wanted_zoom() -> float:
	return 1.0
"""
	if mobile_script.reload() != OK:
		push_error("Could not load mobile builder fixture.")
		quit(1)
		return
	var builder: Variant = mobile_script.new()
	builder.local_deck_path = "user://deck_builder_catalog_paging_test.json"
	builder._assistant_prompted = true
	builder.deck_format = "commander"
	root.add_child(builder)
	builder._open_editor({"id": "", "name": "Pagination", "cards": {}})
	await _settle()
	# Change the real editor layout, then inspect the flow's child positions.
	var five_columns := false
	for width in range(1670, 2451, 70):
		builder._stage.size = Vector2(width, 900)
		await _settle()
		if builder._catalog_columns(builder._catalog_available_width(), builder._card_scale()) == 5:
			five_columns = true
			break
	_expect(five_columns, "Could not exercise the five-column phone layout.")
	if not five_columns:
		quit(1)
		return
	var ids: Array[String] = builder._visible_ids()
	_expect(ids.size() > 50, "Fixture must contain at least two full pages.")
	_expect(builder._catalog_page_size() == 25 and builder._card_flow.get_child_count() == 25, "First page must contain 25 cards.")
	_expect(_rendered(builder) == ids.slice(0, 25), "First page must keep the sorted card order.")
	var last_y: float = builder._card_flow.get_child(24).position.y
	var row_count := 0
	for card_tile in builder._card_flow.get_children():
		if is_equal_approx(card_tile.position.y, last_y):
			row_count += 1
	_expect(row_count == 5, "The last rendered row must actually have five cards.")
	builder._change_page(1)
	await _settle()
	_expect(_rendered(builder) == ids.slice(25, 50), "The second page must start at the 26th card.")
	builder._change_page(1000)
	await _settle()
	var start := floori(float(ids.size() - 1) / 25.0) * 25
	_expect(_rendered(builder) == ids.slice(start) and builder._next_button.disabled, "The final page must contain only the remainder.")
	builder.mobile_paging = false
	builder._restart_pages()
	await _settle()
	_expect(_rendered(builder) == ids.slice(0, 24), "Desktop must keep 24 cards per page.")
	builder.queue_free()
	await process_frame
	if not _failed:
		print("PASS: complete phone rows, ordered page boundaries, final remainder, desktop page unchanged")
	quit(1 if _failed else 0)

