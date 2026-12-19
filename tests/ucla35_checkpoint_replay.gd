extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Wire := preload("res://scripts/ucla35/online_wire.gd")
const Online := preload("res://scripts/ucla35/online_board.gd")
const LEFT := Vector3i(0,0,0)
const CENTER := Vector3i(0,2,0)
const RIGHT := Vector3i(1,1,0)
var failures := 0

func _initialize() -> void: run.call_deferred()
func ck(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)

func run() -> void:
	var host: Control = Stage.instantiate()
	root.add_child(host)
	var deck: Dictionary = Decks.data.farol
	ck(host.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,23).is_empty(), "real match starts")
	host._online_authority = true
	host.enable_local_play(true)
	host._field_rotation.active_effects.assign(["",""])
	var body := CardDB.card("sineiro_sem_pressa")
	host.set_card_at(LEFT.x,LEFT.y,LEFT.z,body,5,{"damage":2})
	host.set_card_at(CENTER.x,CENTER.y,CENTER.z,body,3)
	host.set_card_at(RIGHT.x,RIGHT.y,RIGHT.z,body,4)
	ck(host._field_power_trackers[0]._lead == 0 and host._field_power_trackers[1]._lead == 1 and host._field_power_trackers[2]._lead == 0, "live tracks preserve lead side colors")
	host._opening._turn = 8
	host._stars = [2,0]
	await host.end_turn()
	ck(host._winner == 0 and host._combat_board[LEFT].damage == 0 and host._checkpoint_replay.totals == [[5,0],[0,4],[3,0]], "resolved checkpoint keeps the exact pre-cleanup Power for replay")
	var remote := Wire.decode(Wire.encode(Online.snapshot(host,1)))
	remote.rev = 1
	ck(remote.checkpoint_replay.totals == [[0,5],[4,0],[0,3]] and remote.checkpoint_replay.scorer == 1 and remote.checkpoint_replay.prior == [0,2], "public replay mirrors all field scores, prior stars and scorer")
	var client: Control = Stage.instantiate()
	root.add_child(client)
	client._local_play = true
	client._checkpoint_presenting = true
	var order := []
	client.checkpoint_field_compared.connect(func(field): order.append([field,client._star_board._stars.duplicate(),client._field_power_trackers[field]._lead,not is_instance_valid(client._game_over_overlay)]))
	client.set_online_snapshot(remote)
	await client._present_online_checkpoint(remote.checkpoint_replay)
	ck(order == [[0,[0,2],1,true],[2,[0,2],1,true],[1,[0,2],0,true]], "left then center then right, without revealing the third star or result early")
	ck(client._star_board._stars == [0,3] and is_instance_valid(client._game_over_overlay) and not client._checkpoint_presenting, "star and match result are revealed only after all comparisons")
	var interrupted := []
	client.checkpoint_field_compared.connect(func(field):
		interrupted.append(field)
		client._field_power_trackers[field]._compare.kill())
	await client._compare_checkpoint_fields(remote.checkpoint_replay)
	ck(interrupted == [0, 2, 1], "interrupted tweens cannot stall the checkpoint")
	var tracker: Control = client._field_power_trackers[0]
	tracker.set_scorepoints([4,4],[])
	ck(tracker._lead == -1, "ties do not get a permanent highlight")
	client.free()
	host.free()
	quit(failures)
