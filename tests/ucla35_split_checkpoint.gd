extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Rotation := preload("res://scripts/ucla35/battlefield_rotation.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func run() -> void:
	var table := Stage.instantiate()
	root.add_child(table)
	var deck: Dictionary = Decks.data.farol
	ck(table.start_match(deck.cards, deck.domains, deck.cards, deck.domains, 0, 17).is_empty(), "starts a real match")
	table.enable_local_play(true)
	table._opening._turn = 6
	table._opening._active = 1
	table._priority.reset(1)
	var card := CardDB.card("sineiro_sem_pressa")
	table.set_card_at(0,Rules.MIDDLE_FIELD,0,card,1)
	table.set_card_at(1,0,0,card,5)
	table.set_card_at(1,0,1,card,4)
	table.set_card_at(1,Rules.RESERVE,0,card,9)
	var effects: Array = [""] + Array(Rotation.IDS)
	var clean := true
	for left: String in effects:
		for right: String in effects:
			var result := Rules.settle(table._combat_board,[0,0],6,[left,right],1)
			clean = clean and result.stars == [0,0] and result.scorer == -1 and result.totals[1] == [0,0]
	ck(clean, "left vs center and empty right never awards with any pair of rotating effects")
	ck(table.request_combat(), "resolve via the real end-turn priority flow")
	for i in 240:
		if table._opening.snapshot().turn == 7:
			break
		await process_frame
	ck(table._opening.snapshot().turn == 7 and table._stars == [0,0] and table._winner == -1, "round 3 does not award either player")
	var final := Rules.settle(table._combat_board,[0,1],22)
	ck(final.stars == [0,1] and final.scorer == -1 and final.winner == 1, "round 11 can award victory on the existing scoreboard without awarding any new star")
	table.set_card_at(0,Rules.MIDDLE_FIELD,0,card,0,{"poison":1})
	var only_left := Rules.settle(table._combat_board,[0,0],6)
	ck(only_left.scorer == 1 and only_left.totals[2] == [0,0], "occupied center with zero current Power is not controlled")
	quit(failures)
