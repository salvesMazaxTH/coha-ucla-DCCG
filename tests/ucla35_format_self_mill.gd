extends SceneTree

const Format := preload("res://scripts/ucla35/format_card_text.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const BOARD := preload("res://scenes/ucla35_board.tscn")
const OnlineBoard := preload("res://scripts/ucla35/online_board.gd")
const Wire := preload("res://scripts/ucla35/online_wire.gd")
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
	for setup in [["cova_rasa", 1, "draw_if_creature"], ["tributo_ao_abismo", 2, "recover_chosen"]]:
		var id := String(setup[0])
		var standard := int(setup[1])
		var raw := CardDB.card(id)
		ck(Opening.is_playable(id) and raw.type == "spell" and raw.essence == "trevas", id + " is a released Trevas spell")
		ck("requiem" not in raw.keywords and raw.ucla35_self_mill.reward == setup[2], id + " has no obsolete Réquiem and exposes the proper reward")
		ck(Format.self_mill_amount(raw, "standard") == standard and Format.self_mill_amount(raw, "formation") == 4, id + " uses reduced Standard and exactly four for Formation")
		ck(Format.rules_text(raw, "standard").begins_with("Moa %d carta" % standard) or Format.rules_text(raw, "standard").contains("Moa %d carta" % standard), id + " Standard rules agree with amount")
		var display := Format.definition(raw, "formation")
		ck(String(display.text).contains("Moa 4 cartas") and not String(raw.text).contains("Moa 4 cartas"), id + " Formation rules do not mutate the original card")
	var plain := CardDB.card("lobo_de_tapete")
	ck(Format.self_mill_amount(plain,"formation") == 0 and Format.definition(plain,"formation").text == plain.text, "ordinary card is unaffected")
	for mode in ["standard", "formation"]:
		var b := fixture(mode)
		b._opening._players[0].hand = [COVA]
		b._opening._players[0].deck = [FIRE, LOBO, LOBO, LOBO, LOBO, LOBO, LOBO]
		var expected := 4 if mode == "formation" else 1
		ck(b._play_local_card(0, 0, -1) and b._graveyards[0].count(LOBO) == expected and b._local_hand(0).size() == 1 and b._opening._players[0].deck.size() == 6 - expected, mode + " Cova actual cast mills exact amount then draws once")
		ck(b._destroyed_grave_entries[0].is_empty() and b._allies_destroyed[0] == 0, mode + " self-mill does not create deaths")
		b.queue_free()
		await process_frame
		b = fixture(mode)
		b._opening._players[0].hand = [TRIBUTE]
		b._opening._players[0].deck = [LOBO, FIRE] # Formation requests four, only two exist.
		ck(b._legal_targets(0, 0).is_empty(), mode + " Tributo needs an ally")
		b.set_card_at(RESERVE.x, RESERVE.y, RESERVE.z, CardDB.card(LOBO), 1)
		ck(b._play_local_card(0, 0, RESERVE) and b._opening._players[0].deck.is_empty() and b._local_hand(0).is_empty() and b._tribute_picker.visible, mode + " Tributo opens a mandatory choice among milled cards")
		ck(not b._apply_tribute_recovery(0,0) and not b._apply_tribute_recovery(1,1), mode + " cannot recover a sacrifice or select another player's reward")
		b._tribute_picker._choose(2)
		ck(b._local_hand(0) == [LOBO] and not b._tribute_picker.visible, mode + " retrieves the exact selection from the mill")
		ck(b._graveyards[0] == [LOBO, FIRE, TRIBUTE] and b._destroyed_grave_entries[0].keys() == [0] and b._allies_destroyed[0] == 1, mode + " only the creature sacrificed by Tributo is counted as destroyed")
		b.queue_free()
		await process_frame
	for seat in 2:
		var authority := fixture("formation")
		authority._online_authority = true
		authority._opening._active = seat
		authority._priority.reset(seat)
		authority._opening._players[seat].hand = [TRIBUTE]
		authority._opening._players[seat].deck = [LOBO, FIRE]
		authority._filled[seat] = 10
		var sacrifice := Vector3i(seat, 3, 0)
		authority.set_card_at(sacrifice.x, sacrifice.y, sacrifice.z, CardDB.card(LOBO), 1)
		ck(OnlineBoard.apply_action(authority, seat, {"a":"play","index":0,"target":[0,3,0]}), "online authority accepts caster's Tributo in seat %d" % seat)
		var view := Wire.decode(Wire.encode(OnlineBoard.snapshot(authority, seat)))
		view["rev"] = 1
		ck(view.pending.source == RESERVE and view.pending.get("tribute_recover", []).size() == 2 and not OnlineBoard.snapshot(authority,1-seat).pending.has("tribute_recover"), "online choice projects only toward caster")
		var replica := BOARD.instantiate()
		root.add_child(replica)
		replica._local_play = true
		replica._online_link = true
		replica._online_sender = func(m):
			ck(OnlineBoard.apply_action(authority,seat,m), "server accepts replica selection")
		replica.set_online_snapshot(view)
		ck(replica._tribute_picker.visible, "online replica opens Tributo picker")
		replica._tribute_picker._choose(1)
		ck(authority._local_hand(seat) == [FIRE] and authority._pending_enter_target.is_empty(), "online selection returns the clicked card, not a random one")
		replica.queue_free()
		authority.queue_free()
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
