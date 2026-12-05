extends SceneTree
## Uses two real WebSocket clients against the separate server. Isolate APPDATA when running.
const Client := preload("res://scripts/net/online_client.gd")
const Protocol := preload("res://scripts/net/online_protocol.gd")
var inbox: Array = [[], []]
var clients: Array = []
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1

func _receive(packet: Dictionary, seat: int) -> void:
	if packet.get("t", "") == "error":
		print("SERVER ERROR seat %d: %s" % [seat, packet.get("msg", "")])
	inbox[seat].append(packet)

func _packet(seat: int, type: String) -> Dictionary:
	var deadline := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < deadline:
		for index in range(inbox[seat].size()):
			if inbox[seat][index].get("t", "") == type:
				return inbox[seat].pop_at(index)
		await process_frame
	_check(false, "timeout: %s seat %d" % [type, seat])
	return {}

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var port := int(args[0]) if not args.is_empty() else 18072
	for seat in range(2):
		var client := Client.new()
		root.add_child(client)
		client.save_address("ws://127.0.0.1:%d" % port)
		client.message.connect(_receive.bind(seat))
		clients.append(client)
	var deck: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/decks/prebuilt/raizes_do_trovao.json"))
	clients[0].send({"t": "create", "deck": deck})
	var room := await _packet(0, "room")
	if room.is_empty():
		quit(1)
		return
	_check(String(room.code).length() == 4, "room code has 4 letters")
	clients[1].send({"t": "join", "code": room.code, "deck": deck})
	await _packet(1, "room")
	var first := await _packet(0, "start")
	var second := await _packet(1, "start")
	if first.is_empty() or second.is_empty():
		quit(1)
		return
	_check(first.snap.players[0].hand.size() == 3 and second.snap.players[0].hand.size() == 3, "both players receive their own initial hand")
	_check(first.snap.players[1].hand[0].get("hidden", false) and second.snap.players[1].hand[0].get("hidden", false), "opponent hands hidden")
	_check(first.snap.players[0].deck.is_empty() and first.snap.players[1].deck.is_empty(), "deck order never sent")
	_check(int(first.snap.initiative) == 1 - int(second.snap.initiative), "initiative follows each seat perspective")
	for seat in range(2):
		clients[seat].send({"t": "ready"})
	var snapshots: Array = [first.snap, second.snap]
	var catalog: Dictionary = load("res://scripts/game/card_catalog.gd").load_cards()
	for turn in range(3):
		for seat in range(2):
			var hand: Array = snapshots[seat].players[0].hand
			var chosen := -1
			for card in hand:
				var definition: Dictionary = catalog[String(card.card_id)]
				if definition.type == "creature" and int(definition.cost) <= int(snapshots[seat].players[0].mana) and not definition.has("sacrifice"):
					chosen = int(card.uid)
					break
			if chosen >= 0:
				var response: Dictionary = await clients[seat].request("queue_action", [{"card_uid": chosen, "location": 0, "slot": turn, "targets": [], "defer_target": true}])
				_check(bool(response.result.ok), "seat %d plans creature turn %d" % [seat, turn])
				if bool(response.result.ok):
					_check(response.snap.players[1].plan.is_empty(), "response does not leak enemy plan")
					var undo: Dictionary = await clients[seat].request("unqueue_action", [0])
					_check(bool(undo.result.ok), "undo is authoritative")
					if turn >= 1:
						response = await clients[seat].request("queue_action", [{"card_uid": chosen, "location": 0, "slot": turn, "targets": [], "defer_target": true}])
						_check(bool(response.result.ok), "creature retained for actual combat replay")
		var commit: Dictionary = await clients[0].request("commit_plan", [])
		_check(bool(commit.result.ok), "first commit waits")
		_check(int(commit.snap.turn) == turn + 1, "round not advanced before both commit")
		commit = await clients[1].request("commit_plan", [])
		_check(bool(commit.result.ok), "second commit resolves")
		for seat in range(2):
			var resolved := await _packet(seat, "resolved")
			if resolved.is_empty():
				quit(1)
				return
			_check(int(resolved.snap.turn) == turn + 2, "both clients advance exactly one turn")
			_check(not resolved.snap.players[1].hand[0].has("card_id"), "new draws remain private")
			snapshots[seat] = resolved.snap
			clients[seat].last_revision = int(resolved.revision)
			clients[seat].send({"t": "ready"})
	var token: String = clients[1].token
	clients[1].close()
	await create_timer(0.15).timeout
	clients[1].room_code = room.code
	clients[1].token = token
	clients[1].connect_server()
	var resumed := await _packet(1, "start")
	_check(not resumed.is_empty() and bool(resumed.get("resumed", false)), "session resumes after disconnect")
	var leave: Dictionary = await clients[0].request("leave_match", [])
	_check(bool(leave.result.ok), "server acknowledges leaving before disconnect")
	var ended := await _packet(1, "resolved")
	_check(ended.get("snap", {}).get("phase", "") == "game_over" and int(ended.get("snap", {}).get("winner", -1)) == 0, "leaving awards opponent victory in their perspective")
	for client in clients:
		client.close()
	print("ONLINE INTEGRATION: %d failures" % failures)
	quit(1 if failures else 0)
