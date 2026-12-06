extends SceneTree

var peers := [WebSocketPeer.new(), WebSocketPeer.new()]
var inbox := [[], []]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func _send(seat: int, body: Dictionary) -> void:
	peers[seat].send_text(JSON.stringify(body))

func _take(seat: int, kind: String) -> Dictionary:
	var deadline := Time.get_ticks_msec() + 2200
	while Time.get_ticks_msec() < deadline:
		for i in 2:
			var peer: WebSocketPeer = peers[i]
			peer.poll()
			while peer.get_available_packet_count() > 0:
				inbox[i].append(JSON.parse_string(peer.get_packet().get_string_from_utf8()))
		for message: Dictionary in inbox[seat]:
			if message.get("t", "") == kind:
				inbox[seat].erase(message)
				return message
		await process_frame
	return {}

func _act(seat: int, action: Dictionary) -> Dictionary:
	action["t"] = "act"
	_send(seat, action)
	var a := await _take(0, "events")
	var b := await _take(1, "events")
	_check(not a.is_empty() and not b.is_empty(), "server broadcast " + String(action.a))
	if a.is_empty() or b.is_empty():
		quit(1)
		return {}
	_check(a.snap.step == b.snap.step and a.snap.priority == b.snap.priority and a.snap.combat == b.snap.combat,
		"seats agree about public combat and priority")
	return a.snap

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var port := args[0] if not args.is_empty() else "8061"
	for peer: WebSocketPeer in peers:
		peer.connect_to_url("ws://127.0.0.1:" + port)
	var deadline := Time.get_ticks_msec() + 2200
	while Time.get_ticks_msec() < deadline:
		for peer: WebSocketPeer in peers:
			peer.poll()
		if peers.all(func(peer): return peer.get_ready_state() == WebSocketPeer.STATE_OPEN):
			break
		await process_frame
	var version := String(ProjectSettings.get_setting("application/config/version"))
	_send(0, {"t": "create", "deck": "fogo", "version": version})
	var room := await _take(0, "room")
	_check(not room.is_empty(), "online room created")
	if room.is_empty():
		quit(1)
		return
	_send(1, {"t": "join", "code": room.code, "deck": "agua", "version": version})
	var a := await _take(0, "start")
	var b := await _take(1, "start")
	_check(not a.is_empty() and not b.is_empty(), "both clients seated")
	if a.is_empty() or b.is_empty():
		quit(1)
		return
	var first := int(a.snap.first)
	await _act(0, {"a": "auto", "on": false})
	await _act(1, {"a": "auto", "on": false})
	var second := 1 - first
	var second_start: Dictionary = a.snap if second == 0 else b.snap
	var opening: Array = second_start.players[second].hand
	_check(opening.size() == 4 and second_start.players[first].hand.size() == 4, "four opening cards per seat")
	var ids := opening.map(func(card): return card.uid)
	_send(second, {"t": "act", "a": "mulligan", "uids": [ids[0]]})
	_check(not (await _take(second, "reject")).is_empty(), "server rejects a partial swap")
	var waiting := await _act(second, {"a": "mulligan", "uids": ids})
	if waiting.is_empty():
		return
	_check(waiting.phase == "mulligan" and waiting.players[second].mulligan_done and
		not waiting.players[first].mulligan_done and waiting.players[second].hand.size() == 4,
		"the second-to-play seat can redraw its entire hand before the other seat")
	_send(second, {"t": "act", "a": "mulligan", "uids": []})
	_check(not (await _take(second, "reject")).is_empty(), "server rejects a second decision")
	var snap := await _act(first, {"a": "mulligan", "uids": []})
	if snap.is_empty():
		return
	_check(snap.step == "upkeep" and int(snap.priority) == first, "only active starts upkeep")
	snap = await _act(first, {"a": "pass"})
	_check(snap.get("step") == "draw" and int(snap.get("priority", -1)) == first, "first upkeep pass leads to own draw")
	snap = await _act(first, {"a": "pass"})
	_check(snap.get("step") == "main1", "first draw pass leads to main1")
	snap = await _act(first, {"a": "go_to_combat"})
	_check(bool(snap.get("pending_combat", false)) and int(snap.get("priority", -1)) == 1 - first,
		"defender can respond before leaving main1")
	snap = await _act(1 - first, {"a": "pass"})
	_check(snap.get("window") == "pre_combat" and int(snap.get("priority", -1)) == first, "pre-combat opens at active seat")
	snap = await _act(first, {"a": "pass"})
	_check(snap.get("window") == "pre_combat" and int(snap.get("priority", -1)) == 1 - first, "defender gets the pre-combat pass")
	snap = await _act(1 - first, {"a": "pass"})
	_check(snap.get("window") in ["attacks", "end_combat"], "two empty passes close pre-combat")
	for peer: WebSocketPeer in peers:
		peer.close()
	quit(0 if failures == 0 else 1)
