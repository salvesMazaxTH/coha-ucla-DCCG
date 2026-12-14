extends SceneTree
## Integration smoke test against a running match server:
##   godot --headless --path . -s scripts/net/match_server.gd -- 8061   (other terminal)
##   godot --headless --path . -s tests/net_smoke.gd -- 8061 [--commander]

var a := WebSocketPeer.new()
var b := WebSocketPeer.new()
var inbox := [[], []]
var failures := 0
var step := 0
var code := ""
var started := false
var fi := 0 ## seat that goes first (random online)
var t0 := Time.get_ticks_msec()
var url := ""
var standard_code := ""
var commander_payload: Dictionary

func _commander_deck_payload() -> Dictionary:
	var commander_id := "alexa_neruvya"
	var cards: Dictionary = {}
	for id in CardDB.data()["cards"]:
		if DeckDB.commander_card_fits(id, commander_id) \
				and DeckDB.commander_copy_limit(id, commander_id) >= 3 \
				and not DeckDB.counts_as_commander_champion(id):
			cards[id] = 3
			if cards.size() == 13:
				break
	var deck_id := "commander:net_smoke"
	var created := DeckDB.register_commander_deck(deck_id, {"name": "Comandante Smoke", "commander": commander_id, "cards": cards})
	check(created, "valid commander fixture")
	return NetClient.deck_payload(deck_id) as Dictionary if created else {}

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var port := args[0] if args.size() > 0 else "8061"
	url = "ws://127.0.0.1:" + port
	if "--commander" in args:
		commander_payload = _commander_deck_payload()
		if commander_payload.is_empty():
			quit(1)
			return
		step = 100
	a.connect_to_url(url)
	b.connect_to_url(url)

func _pump() -> void:
	for i in 2:
		var ws: WebSocketPeer = [a, b][i]
		ws.poll()
		while ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
			inbox[i].append(JSON.parse_string(ws.get_packet().get_string_from_utf8()))

func _take(i: int, type: String) -> Variant:
	for m in inbox[i]:
		if m["t"] == type:
			inbox[i].erase(m)
			return m
	return null

func _take_pair(type: String) -> Array:
	for messages in inbox:
		if not messages.any(func(m): return m["t"] == type):
			return []
	return [_take(0, type), _take(1, type)]


func _send(ws: WebSocketPeer, m: Dictionary) -> void:
	if m["t"] in ["create", "join", "resume"]:
		m["version"] = NetClient.game_version()
	ws.send_text(JSON.stringify(m))

func _process(_d: float) -> bool:
	_pump()
	if Time.get_ticks_msec() - t0 > 8000:
		printerr("FAIL: timeout at step ", step)
		quit(1)
		return true
	if a.get_ready_state() != WebSocketPeer.STATE_OPEN or b.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	match step:
		0:
			_send(a, {"t": "create", "deck": "fogo"})
			step = 1
		1:
			var m = _take(0, "room")
			if m:
				code = m["code"]
				check(m["seat"] == 0, "host seat 0")
				_send(b, {"t": "join", "code": code, "deck": "agua"})
				step = 2
		2:
			var starts := _take_pair("start")
			if not starts.is_empty():
				var sa: Dictionary = starts[0]
				var sb: Dictionary = starts[1]
				var snap_a: Dictionary = sa["snap"]
				var snap_b: Dictionary = sb["snap"]
				fi = int(snap_a["first"]) # opening hands may be confirmed in either order
				check(sa["seat"] == 0 and sb["seat"] == 1, "seats")
				check(snap_a["players"][0]["hand"][0]["card_id"] != "", "own hand visible")
				check(snap_a["players"][1]["hand"][0]["card_id"] == "", "opponent hand hidden (a)")
				check(snap_b["players"][0]["hand"][0]["card_id"] == "", "opponent hand hidden (b)")
				check(snap_a["players"][0]["deck"][0]["card_id"] == "", "deck hidden")
				_send(b, {"t": "act", "a": "end_turn"}) # not B's turn: must be rejected
				step = 3
		3:
			var m = _take(1, "reject")
			if m:
				_send(a, {"t": "act", "a": "mulligan", "uids": []}) # seat 0 tries first: rejected if it is not the first player
				step = 4
		4:
			if _take(0, "reject"):
				_send(b, {"t": "act", "a": "mulligan", "uids": []})
				step = 41
			elif not _take_pair("events").is_empty():
				_send(b, {"t": "act", "a": "mulligan", "uids": []})
				step = 5
		41:
			if not _take_pair("events").is_empty():
				_send(a, {"t": "act", "a": "mulligan", "uids": []})
				step = 5
		5:
			var events := _take_pair("events")
			if not events.is_empty():
				check(events[0]["snap"]["phase"] == "main" and events[0]["snap"]["active"] == fi, "main phase, first seat active")
				_send([a, b][1 - fi], {"t": "act", "a": "concede"}) # off-turn concede ends the game at once
				step = 7
		7:
			var events := _take_pair("events")
			if not events.is_empty():
				check(events[0]["snap"]["phase"] == "over" and events[0]["snap"]["winner"] == fi, "concede: opponent wins")
				check(events[1]["events"].any(func(e): return e["type"] == "game_over"), "concede: game_over broadcast")
				print("net smoke done, failures: ", failures)
				quit(failures)
				return true
		100:
			_send(a, {"t": "create", "format": DeckDB.COMMANDER_FORMAT, "deck": "fogo"})
			step = 101
		101:
			if _take(0, "error"):
				check(_take(0, "room") == null, "cannot create a Commander room with a standard deck")
				_send(a, {"t": "create", "format": DeckDB.COMMANDER_FORMAT, "deck": commander_payload})
				_send(b, {"t": "create", "deck": "fogo"})
				step = 102
		102:
			var acks := _take_pair("room")
			if not acks.is_empty():
				var ra: Dictionary = acks[0]
				var rb: Dictionary = acks[1]
				code = ra.code
				check(ra.format == DeckDB.COMMANDER_FORMAT and rb.format == "standard", "room format acknowledged")
				b.close()
				b = WebSocketPeer.new()
				# The standard host has already been seated; the joiner needs a fresh lobby socket.
				b.connect_to_url(url)
				inbox[1].clear()
				standard_code = rb.code
				step = 103
		103:
			_send(b, {"t": "join", "code": code, "deck": "fogo"})
			step = 104
		104:
			var mismatch = _take(1, "error")
			if mismatch:
				check("Comandante" in String(mismatch.msg), "standard cannot join Commander")
				_send(b, {"t": "join", "format": DeckDB.COMMANDER_FORMAT, "code": standard_code, "deck": commander_payload})
				step = 105
		105:
			var mismatch = _take(1, "error")
			if mismatch:
				check("Padrão" in String(mismatch.msg), "Commander cannot join standard")
				_send(b, {"t": "join", "format": DeckDB.COMMANDER_FORMAT, "code": code, "deck": "fogo"})
				step = 106
		106:
			if _take(1, "error"):
				check(_take(0, "start") == null, "rejected decks did not seat a guest")
				_send(b, {"t": "join", "format": DeckDB.COMMANDER_FORMAT, "code": code, "deck": commander_payload})
				step = 107
		107:
			var starts := _take_pair("start")
			if not starts.is_empty():
				var sa: Dictionary = starts[0]
				var sb: Dictionary = starts[1]
				check(sa.format == DeckDB.COMMANDER_FORMAT and sb.format == sa.format, "Commander start on both peers")
				for deck_id in sa.decks:
					var deck: Dictionary = sa.deck_data[deck_id]
					check(deck.format == DeckDB.COMMANDER_FORMAT and deck.commander == commander_payload.commander, "serialized Commander deck")
					check(DeckDB.register_commander_deck(deck_id, deck), "receiving client can register the Commander deck")
				var rs := RemoteState.new(sa.decks[0], sa.decks[1])
				rs.apply_snapshot(sa.snap)
				for player in rs.players:
					check(player.leader_id == CardDB.LEADERLESS_ID, "Commander has no traditional leader")
					check(player.incarnation.card_id == commander_payload.commander, "Commander is in the Encarnação slot")
				print("commander net smoke done, failures: ", failures)
				quit(failures)
				return true
	return false
