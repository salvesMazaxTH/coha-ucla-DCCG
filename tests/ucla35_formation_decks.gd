extends SceneTree
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Local := preload("res://scripts/ucla35/local_deck_builder.gd")
const Native := preload("res://scripts/ucla35/native_deck_store.gd")
const Old := preload("res://data/ucla35/prebuilts.json")
const New := preload("res://data/ucla35/formation_prebuilts.json")
const F := Opening.FORMATION_FORMAT
var fails := 0
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	for key in New.data:
		var d: Dictionary = New.data[key]
		var issues := Opening.validate_deck(d.cards, d.domains, F)
		ck(issues.is_empty(), "formation prebuilt %s %s" % [key, issues])
		ck(not Opening.validate_deck(d.cards, d.domains).is_empty(), "standard rejects formation %s" % key)
	for key in Old.data:
		var d: Dictionary = Old.data[key]
		ck(Opening.validate_deck(d.cards, d.domains).is_empty(), "standard prebuilt %s unchanged" % key)
	var left: Dictionary = New.data.farol
	var right: Dictionary = New.data.brasa
	var opening := Opening.new()
	ck(opening.start(left.cards,left.domains,right.cards,right.domains,0,123,F).is_empty() and opening._players[0].deck.size() + opening._players[0].hand.size() == 50, "50 cards accepted at match start")
	ck(Opening.validate_quantities(["serene","serene","serene"],F).size() == 1, "champion third copy rejected")
	var regular: Array = []; regular.resize(5); regular.fill("lobo_de_tapete")
	ck(Opening.validate_quantities(regular,F).size() == 1, "ordinary fifth copy rejected")
	var elite: Array = []
	for id in ["maressa_regente_do_brado","veska_loba_do_subsolo_real","scamarlate_violeta","varkhess_o_implacavel","ivran_memoria_dos_caminhos","arauto_repeteco","contador_exagerado"]:
		elite.append_array([id,id,id,id])
	elite.append_array(["kai","kai"])
	ck(Opening.validate_quantities(elite,F).is_empty(), "30 total elites allowed")
	elite.append("rusco")
	ck(Opening.validate_quantities(elite,F).size() == 1, "31 total elites rejected")
	var native := Native.new()
	native.ucla35_format = F
	native.local_path = "user://ucla35_formation_decks_test_%d.json" % OS.get_process_id()
	root.add_child(native)
	var cards := {}
	for id in left.cards:
		cards[id] = cards.get(id,0) + 1
	ck(not native._pack("Formation", cards, "", left.domains).has("error"), "local formation storage accepts the full list")
	native.save_deck("", "Formation", "", cards, "", "", left.domains)
	ck(not Local.saved_decks(native.local_path, F).is_empty() and Local.saved_decks(native.local_path).is_empty(), "formation file loads only as formation")
	var builder: Control = load("res://scripts/ui/deck_builder.gd").new()
	builder.ucla35_mode = true
	builder.ucla35_format = F
	builder._cards = cards
	builder._deck_domains.assign(left.domains)
	var code: String = builder._make_deck_code()
	ck(not builder._decode_deck_code(code).has("error"), "formation export import round-trips")
	builder.ucla35_format = Opening.STANDARD_FORMAT
	ck(builder._decode_deck_code(code).has("error"), "standard excludes formation imports")
	builder.free()
	DirAccess.remove_absolute(native.local_path)
	native.queue_free()
	await process_frame
	quit(fails)
