extends SceneTree

const Format := preload("res://scripts/ucla35/format_card_text.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const BOARD := preload("res://scenes/ucla35_board.tscn")
const DECK := preload("res://data/ucla35/prebuilts.json")
const LOBO := "lobo_de_tapete"
const FIRE := "bola_de_fogo"
const TRIBUTE := "tributo_ao_abismo"
const COVA := "cova_rasa"
const RESERVE := Vector3i(0, 3, 0)
var _fails := 0

func ck(ok: bool, title: String) -> void:
	print(("PASS " if ok else "FAIL ") + title)
	_fails += int(not ok)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for setup in [["cova_rasa", 1, "draw_if_creature"], ["tributo_ao_abismo", 2, "recover_random"]]:
		var id := String(setup[0])
		var standard := int(setup[1])
		var raw := CardDB.card(id)
		ck(Opening.is_playable(id) and raw.type == "spell" and raw.essence == "trevas", id + " is a released Trevas spell")
		ck("requiem" not in raw.keywords and raw.ucla35_self_mill.reward == setup[2], id + " has no obsolete Réquiem and exposes the proper reward")
		ck(Format.self_mill_amount(raw, "standard") == standard and Format.self_mill_amount(raw, "formation") == 6, id + " uses reduced Standard and exactly six for Formation")
		ck(Format.rules_text(raw, "standard").begins_with("Moa %d carta" % standard) or Format.rules_text(raw, "standard").contains("Moa %d carta" % standard), id + " Standard rules agree with amount")
		var display := Format.definition(raw, "formation")
		ck(String(display.text).contains("Moa 6 cartas") and not String(raw.text).contains("Moa 6 cartas"), id + " Formation rules do not mutate the original card")
	var plain := CardDB.card("lobo_de_tapete")
	ck(Format.self_mill_amount(plain,"formation") == 0 and Format.definition(plain,"formation").text == plain.text, "ordinary card is unaffected")
	for mode in ["standard", "formation"]:
		var b := fixture(mode)
		b._opening._players[0].hand = [COVA]
		b._opening._players[0].deck = [FIRE, LOBO, LOBO, LOBO, LOBO, LOBO, LOBO]
		var expected := 6 if mode == "formation" else 1
		ck(b._play_local_card(0, 0, -1) and b._graveyards[0].count(LOBO) == expected and b._local_hand(0).size() == 1 and b._opening._players[0].deck.size() == 6 - expected, mode + " Cova actual cast mills exact amount then draws once")
		ck(b._destroyed_grave_entries[0].is_empty() and b._allies_destroyed[0] == 0, mode + " self-mill does not create deaths")
		b.queue_free()
		await process_frame
		b = fixture(mode)
		b._opening._players[0].hand = [TRIBUTE]
		b._opening._players[0].deck = [FIRE, FIRE] # Formation requests six, only two exist.
		ck(b._legal_targets(0, 0).is_empty(), mode + " Tributo needs an ally")
		b.set_card_at(RESERVE.x, RESERVE.y, RESERVE.z, CardDB.card(LOBO), 1)
		ck(b._play_local_card(0, 0, RESERVE) and b._opening._players[0].deck.is_empty() and b._local_hand(0) == [FIRE], mode + " Tributo sacrifices and retrieves one card from the actual mills")
		ck(b._graveyards[0] == [LOBO, FIRE, TRIBUTE] and b._destroyed_grave_entries[0].keys() == [0] and b._allies_destroyed[0] == 1, mode + " only the creature sacrificed by Tributo is counted as destroyed")
		b.queue_free()
		await process_frame
	quit(_fails)

func fixture(mode: String) -> Control:
	var b := BOARD.instantiate()
	root.add_child(b)
	var deck: Dictionary = DECK.data.farol
	b.start_match(deck.cards, deck.domains, deck.cards, deck.domains, 0, 18)
	b.enable_local_play(true)
	b._accept_hotseat_handoff()
	b._match_format = mode
	b._opening._format = mode
	b._opening._players[1].hand = []
	b._filled[0] = 10
	return b
