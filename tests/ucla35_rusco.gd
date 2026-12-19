extends SceneTree
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)
func run() -> void:
	var rusco := CardDB.card(Opening.RUSCO)
	var tags := preload("res://scripts/ucla35/visual/card_ability_tags.gd").collect(rusco)
	check(tags.any(func(tag): return tag.text == "No Deck" and tag.color == CardView.TRIGGER_COL), "card face recognizes orange No Deck trigger")
	check(CardView.colorize_rules(rusco.text).contains("[b][color=#ff9a4a]No Deck:[/color][/b]"), "overlay highlights only No Deck header in bold orange")
	var cards: Array = Decks.data.farol.cards.duplicate()
	cards[0] = Opening.RUSCO
	var domains: Array = Decks.data.farol.domains
	for first in [0, 1]:
		var game := Opening.new()
		check(game.start(cards, domains, cards, domains, first, 8).is_empty(), "Rusco is legal as a neutral champion")
		for seat in [0, 1]:
			game._players[seat].hand = []
			game._players[seat].deck = ["filler", "regular", Opening.RUSCO]
		# A separate top for the second player's opening draw keeps Rusco underneath.
		game._players[1-first].deck.push_back("opening_draw")
		game.begin_next_turn()
		check(game.snapshot().players[1-first].hand == ["opening_draw"], "no Rusco search in round one")
		game.begin_next_turn()
		check(game.snapshot().players[first].hand == [Opening.RUSCO,"regular"], "starter searches Rusco and still draws regular card on global turn 3")
		game.begin_next_turn()
		check(game.snapshot().players[1-first].hand == ["opening_draw",Opening.RUSCO,"regular"], "second seat searches Rusco and draws regular card on global turn 4")
	for spaces in [0, 1, 2]:
		var game := Opening.new()
		game.start(cards, domains, cards, domains, 0, 8)
		game.begin_next_turn()
		var hand: Array = []
		hand.resize(Opening.HAND_LIMIT-spaces)
		hand.fill("filler")
		game._players[0].hand = hand
		game._players[0].deck = ["regular", Opening.RUSCO]
		game.begin_next_turn()
		var state: Dictionary = game.snapshot().players[0]
		check(state.hand.size() == Opening.HAND_LIMIT and state.hand.has(Opening.RUSCO) == (spaces >= 1) and state.hand.has("regular") == (spaces == 2), "capacity and priority with %d free slots" % spaces)
	var game := Opening.new()
	game.start(cards, domains, cards, domains, 0, 8)
	game._players[0].hand = []
	game._players[0].deck = ["regular",Opening.RUSCO]
	game.draw(0)
	game.remove_from_hand(0,0)
	game.return_to_deck(0,Opening.RUSCO,false)
	game.begin_next_turn()
	game.begin_next_turn()
	check(game.snapshot().players[0].hand == [Opening.RUSCO,"regular"], "Rusco returned to the deck is eligible because he is there on round two")
	var board := preload("res://scenes/ucla35_board.tscn").instantiate()
	root.add_child(board)
	board.start_match(cards, domains, cards, domains, 0, 8)
	board._opening._players[0].hand = [Opening.RUSCO]
	board._opening._players[1].hand = []
	board.enable_local_play(true)
	board._accept_hotseat_handoff()
	board._filled[0] = 2
	var reserve := Vector3i(0, 3, 0)
	check(board._play_local_card(0, 0, reserve), "Rusco can be played normally")
	if board._combat_board.has(reserve):
		check("mobilidade" in rusco.keywords and board._combat_board[reserve].live.get("shield", false), "keeps Mobilidade and enters with live Escudo")
		var hit: Dictionary = board._deal_local_effect_damage(1, reserve, 1)
		check(hit.get("shielded", false) and board._combat_board[reserve].damage == 0 and not board._combat_board[reserve].live.get("shield", false), "first hostile targeted hit spends Escudo")
	board.free()
	quit(failures)

