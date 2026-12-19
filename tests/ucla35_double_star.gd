extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Wire := preload("res://scripts/ucla35/online_wire.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func sweep(side: int) -> Dictionary:
	var board := {}
	for field in Rules.FRONT_COUNT:
		board[Vector3i(side,field,0)] = {"power":5,"damage":0,"live":{}}
		board[Vector3i(1-side,field,0)] = {"power":2,"damage":0,"live":{}}
	return board

func run() -> void:
	for side in [0,1]:
		var board := sweep(side)
		var stars := [0,0]
		stars[side] = 1
		var out := Rules.settle(board,stars,12)
		ck(out.checkpoint and out.awarded == 2 and out.stars[side] == 3 and out.winner == side,"round six sweep gives two and wins for seat %d" % side)
		ck(Rules.settle(board,stars,16).awarded == 2,"later checkpoints can also award two")
		var early := Rules.settle(board,stars,8)
		ck(early.awarded == 1 and early.stars[side] == 2 and early.winner == -1,"round four awards one even with an earlier Sivara star")
		ck(Rules.settle(board,[0,0],12).awarded == 1,"sweeping from zero scores only one")
		var already_two := stars.duplicate()
		already_two[side] = 2
		ck(Rules.settle(board,already_two,12).awarded == 1,"two existing stars does not award two more")
		ck(Rules.settle(board,stars,11).awarded == 0 and Rules.settle(board,stars,10).awarded == 0,"odd turn and non-checkpoint round do not award stars")
		ck(Rules.settle(board,stars,12,[],-1,[6]).awarded == 0,"skipped six does not award")
		ck(Rules.settle(board,stars,12,[],-1,[],[side]).awarded == 0,"Sivara lock still blocks all checkpoint awards")
		ck(Rules.settle(board,stars,12,["ignore_lowest",""]).awarded == 1,"checkpoint-only field effect can deny the sweep")
		board[Vector3i(side,Rules.MIDDLE_FIELD,0)].damage = 3
		board[Vector3i(side,Rules.RESERVE,0)] = {"power":99,"live":{}}
		var tied := Rules.settle(board,stars,12)
		ck(tied.awarded == 1 and tied.winner == -1 and tied.totals[Rules.MIDDLE_FIELD] == [2,2],"center tie denies the extra star despite reserve Power; damage clears after scoring")
	var host := Board.instantiate()
	root.add_child(host)
	var deck: Dictionary = Decks.data.farol
	host.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,23)
	host.enable_local_play(true)
	host._online_authority = true
	host._field_rotation.active_effects.assign(["",""])
	var d := CardDB.card("sineiro_sem_pressa")
	for field in Rules.FRONT_COUNT:
		host.set_card_at(0,field,0,d,5)
	host._opening._turn = 11
	host._stars = [1,0]
	host._update_dominance_hud()
	ck(host._star_board._at_stake == 0 and host._star_board._stake_count == 2,"both stars pulse when the current round sweep would win")
	host._opening._turn = 12
	await host.end_turn()
	var remote := Wire.decode(Wire.encode(Online.snapshot(host,1)))
	ck(host._winner == 0 and host._stars == [3,0] and remote.winner == 1 and remote.stars == [0,3],"authoritative match ends and client mirrors the result")
	ck(remote.checkpoint_replay.scorer == 1 and remote.checkpoint_replay.prior == [0,1] and remote.checkpoint_replay.awarded == 2,"online replay carries both stars and the pre-award score")
	var client := Board.instantiate()
	root.add_child(client)
	client._local_play = true
	client._checkpoint_presenting = true
	remote.rev = 1
	var seen := []
	client.checkpoint_field_compared.connect(func(_zone): seen.append(client._star_board._stars.duplicate()))
	client.set_online_snapshot(remote)
	await client._present_online_checkpoint(remote.checkpoint_replay)
	ck(seen == [[0,1],[0,1],[0,1]] and client._star_board._stars == [0,3] and client._star_board._award_count == 2,"replay holds both stars until comparisons finish, then animates both together")
	client.free()
	host.free()
	quit(failures)
