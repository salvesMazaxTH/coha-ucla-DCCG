extends SceneTree

const Editor := preload("res://scripts/ucla35/local_deck_builder.gd")
const PREBUILTS := preload("res://data/ucla35/prebuilts.json")
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, note: String) -> void:
	if not ok:
		push_error(note)
		failed = true

func _run() -> void:
	var path := "user://ucla35_decks_test_%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	var editor := Editor.new()
	editor._storage_path = path
	root.add_child(editor.open(Vector2(1440, 820)))
	await process_frame
	var original: Dictionary = PREBUILTS.data.farol
	editor._set_domain(editor._domain_a, original.domains[0])
	editor._set_domain(editor._domain_b, original.domains[1])
	editor._refresh_cards()
	_check(editor._pool.item_count >= 15, "Playable filtered pool is incomplete.")
	_check(not Editor.is_playable("cristal_de_momentum"), "Momentum Crystal cannot be drafted.")
	_check(not Editor.is_playable("lucien"), "Unreleased card cannot be drafted.")
	_check(Editor.is_playable("afogar") and Editor.is_playable("ilva_irma_dos_tigres") and not Editor.is_playable("tigre_do_capim_alto"), "Editor includes approved cards, not the summoned Tiger.")
	editor._name.text = "Teste 3.5"
	editor._cards.assign(original.cards)
	editor._save_deck()
	var decks := Editor.saved_decks(path)
	_check(decks.size() == 1, "Valid deck was not saved.")
	if decks.size() == 1:
		var key: String = decks.keys()[0]
		_check(key.begins_with(Editor.ID_PREFIX), "Deck ID has no local namespace.")
		_check(decks[key].cards == original.cards, "Card IDs or ordering changed in storage.")
		_check(decks[key].domain_label == original.domain_label, "Domain label was not rebuilt.")
		editor._load_deck(key)
		editor._cards[14] = editor._cards[0]
		editor._name.text = "Deck invalid"
		editor._save_deck()
		_check(Editor.saved_decks(path)[key].label == "Teste 3.5", "Invalid duplicate overwrote saved deck.")
		editor._load_deck(key)
		editor._name.text = "Edited"
		editor._save_deck()
		_check(Editor.saved_decks(path)[key].label == "Edited", "Editing did not update original record.")
		editor._remove_saved(key)
		_check(Editor.saved_decks(path).is_empty(), "Confirmed deletion did not update records.")
	var status := DirAccess.remove_absolute(path) if FileAccess.file_exists(path) else OK
	_check(status == OK, "Test could not clean up its isolated fixture.")
	if not failed:
		print("PASS: UCLA 3.5 local deck editor")
	quit(1 if failed else 0)
