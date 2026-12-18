extends SceneTree

const Stage := preload("res://scenes/ucla35_board.tscn")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const ARCHIVIST := "o_arquivista"
const REAR := Vector3i(0,Rules.RESERVE,0)
const BODY := "hospitaleira_do_alvorecer"
const OTHER := "sineiro_sem_pressa"
var failures := 0

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var farol: Dictionary = Decks.data.farol
	var ids: Array = farol.cards.duplicate()
	ids[0] = ARCHIVIST
	ck(Opening.validate_deck(ids,farol.domains).is_empty() and Opening.is_elite(ARCHIVIST), "neutral Archivist is released and counts as a Champion Elite")
	var table: Control = Stage.instantiate()
	root.add_child(table)
	ck(table.start_match(ids,farol.domains,farol.cards,farol.domains,0,99).is_empty(), "start actual match with the Archivist")
	table._online_authority = true
	table.enable_local_play(true)
	table._accept_hotseat_handoff()
	table._field_rotation.active_effects[0] = ""
	table._field_rotation.active_effects[1] = ""
	table._opening._players[0].hand = [ARCHIVIST]
	table._opening._players[1].hand = [BODY]
	table._opening._players[0].deck = [BODY,OTHER,BODY]
	table._opening._players[1].deck = [OTHER,BODY,OTHER]
	table._filled[0] = 5
	ck(table._play_local_card(0,0,REAR) and table._combat_board.has(REAR), "ordinary deploy in the reserve resolves the no-target ETB")
	ck(table._opening._players[0].deck == [BODY,OTHER] and table._opening._players[1].deck == [OTHER,BODY] and table._graveyards == [[BODY],[OTHER]], "mill sends the correct top card to each owner's grave")
	ck(table._opening._players[0].hand.is_empty() and table._opening._players[1].hand == [BODY], "mill does not discard from hand or draw")
	ck(table._combat_board[REAR].power == 4 and table._combat_board[REAR].live.mill_progress == 2 and table._destroyed_printed_power == 0, "tracks both actual cards without counting them as destroyed")
	var events: Array = Online.snapshot(table,1).spell_fx.filter(func(fx): return fx.get("trigger") == "deck_mill")
	ck(events.size() == 2 and events[0].seat == 1 and events[1].seat == 0 and events[0].event.cards == [BODY] and events[1].event.cards == [OTHER], "send actual milled cards with mirrored sides, not remaining deck order")
	table._combat_board[REAR].live.summoning_sick = false
	var left := Vector3i(0,0,0)
	ck(table._move_unit(REAR,left), "Archivist can move after entering")
	ck(table._mill_local_deck(0,9) == [OTHER,BODY] and table._mill_local_deck(1,9) == [BODY,OTHER], "top order preserved and amount clamped to cards left")
	ck(table._combat_board[left].power == 5 and table._combat_board[left].live.mill_progress == 0, "six cards grow the same Archivist through movement")
	ck(table._mill_local_deck(0,1).is_empty() and table._combat_board[left].power == 5 and table._opening._players[0].life == Opening.STARTING_LIFE, "empty deck emits no fatigue or extra growth")
	ck(table._return_local_unit(left,"hand"), "return it to hand")
	table._filled[0] = 5
	ck(table._play_local_card(0,0,REAR) and table._combat_board[REAR].power == 4 and not table._combat_board[REAR].live.has("mill_progress"), "leaving the board resets the milling tally")
	table.free()
	quit(failures)
