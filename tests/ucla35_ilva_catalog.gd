extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Builder := preload("res://scripts/ucla35/local_deck_builder.gd")
const GIRL := "ilva_irma_dos_tigres"
const TIGER := "tigre_do_capim_alto"
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func setup(seed_value := 17) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.brasa
	var e: Dictionary = Decks.data.farol
	v.start_match(d.cards,d.domains,e.cards,e.domains,0,seed_value)
	v._opening._players[0].hand = [GIRL]
	v._opening._players[1].hand = []
	v.enable_local_play(true)
	v._filled[0] = 8
	return v
func tiger_slot(v) -> Vector3i:
	for slot: Vector3i in v._combat_board:
		if v._catalog_id(v._combat_board[slot].definition) == TIGER:
			return slot
	return Vector3i(-1,-1,-1)
func run() -> void:
	var card := CardDB.card(GIRL)
	var tiger := CardDB.card(TIGER)
	ck(card.cost == 6 and card.power == 1 and card.essence == "natureza" and tiger.power == 6 and tiger.tribe.has("fera"), "original card and Tiger have approved specs")
	ck(ResourceLoader.exists("res://assets/portraits/" + String(card.art)) and ResourceLoader.exists("res://assets/portraits/" + String(tiger.art)), "both original portraits import")
	var allowed: Array = Decks.data.brasa.cards.duplicate()
	allowed[0] = GIRL
	ck(Opening.validate_deck(allowed, Decks.data.brasa.domains).is_empty(), "Ilva is legal in custom decks")
	allowed[0] = TIGER
	ck(not Opening.validate_deck(allowed, Decks.data.brasa.domains).is_empty(), "Tigre is summon-only and cannot be put in decks")
	var existing: Array = CardDB.data().cards.values().filter(func(c): return c.type == "unit" and not c.get("unreleased",false))
	ck(existing.size() >= 32 and existing.all(func(c): return c.has("power") and not c.has("atk") and not c.has("hp")), "all released creatures are Power-only")
	ck(not CardDB.errors().any(func(e): return e.contains("unidade sem") or e.contains(GIRL) or e.contains(TIGER)), "Power-only units pass catalog validation")
	var istrava := CardDB.card("istrava_voz_do_pacto")
	var start := Vector3i(0,0,0)
	var unit := {"power":4,"definition":istrava,"live":{}}
	var moves := Rules.move_targets({start:unit},start)
	ck(istrava.keywords.has("escudo") and istrava.keywords.has("mobilidade") and moves.has(Vector3i(0,2,1)), "Istrava keeps Shield and gains field crossing via Mobilidade")
	var bodies := CardDB.card("sineiro_sem_pressa")
	var v := setup()
	var reserve := Vector3i(0,Rules.RESERVE,0)
	var open_slot := Vector3i(0,Rules.MIDDLE_FIELD,1)
	for pos: Vector3i in v._free_field_slots(0):
		if pos != open_slot:
			v.set_card_at(pos.x,pos.y,pos.z,bodies,2)
	ck(v._play_local_card(0,0,reserve) and v._filled[0] == 2 and v._combat_board[reserve].power == 1, "Ilva enters into the Retaguarda for 6")
	ck(tiger_slot(v) == open_slot and v._current_power(v._combat_board,open_slot) == 6 and v._combat_board[open_slot].live.summoning_sick, "Tigre appears immediately in the only free space and adds Power")
	ck(Rules.move_targets(v._combat_board,open_slot).is_empty(), "new Tiger cannot immediately move")
	v.queue_free()
	await process_frame
	var f := setup()
	for pos: Vector3i in f._free_field_slots(0):
		f.set_card_at(pos.x,pos.y,pos.z,bodies,2)
	ck(f._play_local_card(0,0,reserve) and tiger_slot(f).x < 0 and f._combat_board.size()==13, "full board still plays Ilva but summons no Tiger")
	f.queue_free()
	await process_frame
	var seen := {}
	for seed_value in 15:
		var r := setup(seed_value)
		r._play_local_card(0,0,reserve)
		seen[tiger_slot(r).y] = true
		r.queue_free()
		await process_frame
	ck(seen.size() == 3 and not seen.has(-1), "seeded random summons can hit any of the three fields")
	quit(failures)
