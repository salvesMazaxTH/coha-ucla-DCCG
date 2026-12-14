extends SceneTree
## Loopback integration against scripts/net/match_server.gd, with two guest clients.

var peers: Array[WebSocketPeer] = [WebSocketPeer.new(), WebSocketPeer.new()]
var mail := [[], []]
var failures := 0
var url := ""

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _process(_delta: float) -> bool:
	for i in 2:
		var ws := peers[i]
		ws.poll()
		while ws.get_available_packet_count() > 0:
			mail[i].append(JSON.parse_string(ws.get_packet().get_string_from_utf8()))
	return false

func _wait_open(seat: int) -> bool:
	var stop := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < stop:
		if peers[seat].get_ready_state() == WebSocketPeer.STATE_OPEN:
			return true
		await process_frame
	check(false, "socket connects")
	return false

func _read(seat: int, kind: String) -> Dictionary:
	var stop := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < stop:
		for message: Dictionary in mail[seat]:
			if message.get("t") == kind:
				mail[seat].erase(message)
				return message
		await process_frame
	check(false, "received %s for seat %s" % [kind, seat])
	quit(1)
	return {}

func _send(seat: int, payload: Dictionary) -> void:
	payload["version"] = NetClient.game_version()
	peers[seat].send_text(JSON.stringify(payload))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	url = "ws://127.0.0.1:" + (args[0] if args.size() else "8061")
	for seat in 2:
		peers[seat].connect_to_url(url)
		if not await _wait_open(seat):
			quit(1)
			return
	_send(0, {"t": "create", "deck": "fogo", "best_of_three": true})
	var room := await _read(0, "room")
	if room.is_empty(): return
	var code := str(room.code)
	check(room.best_of_three, "room declares Best of 3")
	var join := {"t": "join", "code": code, "deck": "agua", "series_client": true}
	_send(1, join.duplicate())
	var invite := await _read(1, "series_invite")
	if invite.is_empty(): return
	check(not mail[0].any(func(m): return m.t == "start"), "invite does not start or claim the guest seat")
	join["series_accept"] = invite.invite_id
	_send(1, join)
	var guest := await _read(1, "room")
	var one := await _read(0, "start")
	var guest_start := await _read(1, "start")
	if one.is_empty() or guest_start.is_empty() or guest.is_empty(): return
	var first := int(one.snap.first)
	check(one.series.game == 1 and guest_start.series.game == 1, "both clients start game one")
	_send(1, {"t": "act", "a": "concede", "series_game": 1})
	var finished := await _read(0, "events")
	if finished.is_empty(): return
	check(finished.series.score == [1.0, 0.0] and finished.series.next_first == 1 - first, "concession counts and swaps opener")
	_send(0, {"t": "series_ready", "game": 1})
	var ready := await _read(0, "series_state")
	if ready.is_empty(): return
	check(ready.series.ready == [true, false], "first confirmation waits")
	peers[1].close()
	await create_timer(0.18).timeout
	peers[1] = WebSocketPeer.new()
	mail[1].clear()
	peers[1].connect_to_url(url)
	if not await _wait_open(1):
		quit(1)
		return
	_send(1, {"t": "resume", "code": code, "token": guest.token})
	var resumed := await _read(1, "start")
	if resumed.is_empty(): return
	check(resumed.series.score == [1.0, 0.0] and resumed.series.ready == [true, false], "reconnect restores score and readiness")
	_send(1, {"t": "series_ready", "game": 1})
	var two := await _read(0, "start")
	var other_two := await _read(1, "start")
	if two.is_empty() or other_two.is_empty(): return
	check(two.series.game == 2 and two.snap.first == 1 - first and two.snap.phase == "mulligan", "both confirmations start fresh game two")
	_send(0, {"t": "act", "a": "concede", "series_game": 1})
	_send(0, {"t": "act", "a": "concede", "series_game": 2})
	finished = await _read(0, "events")
	if finished.is_empty(): return
	check(finished.series.score == [1.0, 1.0] and int(finished.series.next_first) in [0, 1], "stale action ignored and decider announced")
	_send(1, {"t": "series_retire", "game": 2})
	var retired := await _read(0, "series_state")
	if retired.is_empty(): return
	check(retired.series.winner == 0 and retired.series.retired == 1 and retired.series.score == [1.0, 1.0], "retiring ends the series without adding a game")
	for ws in peers:
		ws.close()
	quit(1 if failures else 0)
