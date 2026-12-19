extends SceneTree

const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const ID := "engenheiro_louco"
const A := "hospitaleira_do_alvorecer"
const B := "sineiro_sem_pressa"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)

func run() -> void:
	var deck: Dictionary = Decks.data.farol
	var ids: Array = deck.cards.duplicate()
	ids[0] = ID
	ids[1] = ID
	check(Opening.validate_deck(ids,deck.domains).is_empty(), "neutral Engineer is released and can run two copies")
	for i in 3:
		var table: Control = Stage.instantiate()
		root.add_child(table)
		table.start_match(ids,deck.domains,deck.cards,deck.domains,0,21)
		table.enable_local_play(true)
		table._accept_hotseat_handoff()
		table._opening._players[0].hand = [ID]
		table._opening._players[1].hand = [A,A,A,A,A,A] if i == 1 else []
		table._opening._players[0].deck = [B,A]
		table._opening._players[1].deck = [] if i == 2 else [A,B]
		table._filled[0] = 3
		check(table._play_local_card(0,0,Vector3i(0,3,0)) and table._opening._players[0].hand == [A] and table._opening._players[0].deck == [B], "cast spends three and draws the controller one top card")
		if i == 0:
			check(table._opening._players[1].hand == [B] and table._opening._players[1].deck == [A], "opponent also draws one top card")
		elif i == 1:
			check(table._opening._players[1].hand.size() == 6 and table._opening._players[1].deck == [A,B], "opponent with full hand does not draw or mill")
		else:
			check(table._opening._players[1].hand.is_empty() and table._opening._players[1].life == Opening.STARTING_LIFE, "empty deck has no draw or fatigue")
		table.free()
	quit(failures)
