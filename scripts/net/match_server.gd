extends SceneTree
## Authoritative UCLA 3 room server. Run with --headless -s scripts/net/match_server.gd.
const EngineScript := preload("res://scripts/game/game_engine.gd")
const Catalog := preload("res://scripts/game/card_catalog.gd")
const Rules := preload("res://scripts/game/game_rules.gd")
const Protocol := preload("res://scripts/net/online_protocol.gd")
const ROOM_TTL_MS := 1800000
var listener := TCPServer.new()
var peers: Array[Dictionary] = []
var rooms := {}
var catalog := {}
var prebuilts := {}

func _initialize() -> void:
	catalog = Catalog.load_cards()
	for file in DirAccess.get_files_at("res://data/decks/prebuilt"):
		if file.ends_with(".json"):
			var deck: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/decks/prebuilt/" + file))
			if deck is Dictionary:
				prebuilts[String(deck.get("id", file.trim_suffix(".json")))] = deck
	var port := 8072
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and String(args[0]).is_valid_int():
		port = int(args[0])
	var error := listener.listen(port, "0.0.0.0")
	if error != OK:
		printerr("Servidor: " + error_string(error))
		quit(1)
		return
	print("UCLA 3 online: ws://0.0.0.0:%d" % port)

func _process(_delta: float) -> bool:
	while listener.is_connection_available():
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = 8388608
		ws.outbound_buffer_size = 8388608
		ws.accept_stream(listener.take_connection())
		peers.append({"ws": ws, "code": "", "seat": -1, "since": Time.get_ticks_msec()})
	for peer in peers.duplicate():
		var ws: WebSocketPeer = peer.ws
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_detach(peer)
			continue
		if String(peer.code).is_empty() and Time.get_ticks_msec() - int(peer.since) > 15000:
			ws.close()
		while ws.get_available_packet_count() > 0:
			var bytes := ws.get_packet()
			if bytes.size() > 65536:
				ws.close(1009, "Mensagem muito grande")
				break
			var packet: Variant = JSON.parse_string(bytes.get_string_from_utf8())
			if packet is Dictionary:
				_handle(peer, packet)
	for code in rooms.keys():
		var room: Dictionary = rooms[code]
		if room.peers[0] == null and room.peers[1] == null and Time.get_ticks_msec() - int(room.idle) > ROOM_TTL_MS:
			rooms.erase(code)
	return false

func _send(peer: Variant, packet: Dictionary) -> void:
	if peer != null and peer.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		peer.ws.send_text(JSON.stringify(packet))

func _error(peer: Dictionary, text: String, fatal: bool = false) -> void:
	_send(peer, {"t": "error", "msg": text, "fatal": fatal})

func _detach(peer: Dictionary) -> void:
	var room: Dictionary = rooms.get(String(peer.code), {})
	if not room.is_empty() and int(peer.seat) >= 0 and room.peers[int(peer.seat)] == peer:
		room.peers[int(peer.seat)] = null
		room.idle = Time.get_ticks_msec()
		_send(room.peers[1 - int(peer.seat)], {"t": "opponent", "connected": false})
	peers.erase(peer)

func _deck(raw: Variant) -> Array[String]:
	var definition: Dictionary = prebuilts.get(String(raw), {}) if raw is String else raw if raw is Dictionary else {}
	var result: Array[String] = []
	var cards: Variant = definition.get("cards", {})
	if not cards is Dictionary or cards.size() > 25:
		return result
	for id in cards:
		var count := int(cards[id])
		if count < 0 or count > 2:
			return []
		for copy in range(count):
			result.append(String(id))
	return result if bool(Rules.validate_deck(result, catalog).get("valid", false)) else []

func _code() -> String:
	var alphabet := "ABCDEFGHJKMNPQRSTUVWXYZ"
	while true:
		var code := ""
		for letter in range(4):
			code += alphabet[randi() % alphabet.length()]
		if not rooms.has(code):
			return code
	return ""

func _seat(peer: Dictionary, room: Dictionary, seat: int) -> void:
	peer.code = room.code
	peer.seat = seat
	room.peers[seat] = peer
	_send(peer, {"t": "room", "code": room.code, "seat": seat, "token": room.tokens[seat], "last_id": room.last_ids[seat]})
	_send(room.peers[1 - seat], {"t": "opponent", "connected": true})

func _handle(peer: Dictionary, packet: Dictionary) -> void:
	if packet.get("protocol", -1) != Protocol.VERSION or String(packet.get("version", "")) != String(ProjectSettings.get_setting("application/config/version", "")):
		_error(peer, "Versão online incompatível. Atualize os dois jogos e o servidor.", true)
		return
	var type := String(packet.get("t", ""))
	if String(peer.code).is_empty():
		if type == "resume":
			var room: Dictionary = rooms.get(String(packet.get("code", "")).to_upper(), {})
			if room.is_empty() or not room.tokens.has(String(packet.get("token", ""))):
				_error(peer, "Sala expirada ou sessão inválida.", true)
				return
			var seat: int = room.tokens.find(String(packet.token))
			if room.peers[seat] != null:
				room.peers[seat].ws.close()
			_seat(peer, room, seat)
			if room.engine != null:
				if bool(room.resolving):
					_send(peer, {"t": "start", "snap": Protocol.client_state(room.engine, seat), "revision": room.revision, "resumed": true, "waiting_resolution": true})
					_request_discard(room)
				elif int(packet.get("revision", -1)) >= 0 and int(packet.get("revision", -1)) < int(room.revision):
					_send_resolution(room, seat)
				else:
					_send(peer, {"t": "start", "snap": Protocol.client_state(room.engine, seat), "revision": room.revision, "resumed": true})
			return
		if type not in ["create", "join"]:
			_error(peer, "Crie uma sala ou entre por código.")
			return
		var deck := _deck(packet.get("deck", null))
		if deck.is_empty():
			_error(peer, "Deck inválido para as regras do UCLA 3.")
			return
		if type == "create":
			var code := _code()
			var room := {"code": code, "peers": [null, null], "tokens": [Crypto.new().generate_random_bytes(32).hex_encode(), Crypto.new().generate_random_bytes(32).hex_encode()], "decks": [deck, []], "engine": null, "idle": Time.get_ticks_msec(), "last_ids": [0, 0], "responses": [{}, {}], "revision": 0, "events": [], "resolving": false, "ready": [true, true], "round_start": 0}
			rooms[code] = room
			_seat(peer, room, 0)
		else:
			var room: Dictionary = rooms.get(String(packet.get("code", "")).strip_edges().to_upper(), {})
			if room.is_empty():
				_error(peer, "Sala não encontrada. Confira o código.")
				return
			if room.engine != null or room.peers[1] != null:
				_error(peer, "Esta sala já está cheia.")
				return
			room.decks[1] = deck
			_seat(peer, room, 1)
			room.engine = EngineScript.new()
			room.engine.new_game(room.decks[0], room.decks[1], catalog)
			room.round_start = room.engine.state.events.size()
			for seat in range(2):
				_send(room.peers[seat], {"t": "start", "snap": Protocol.client_state(room.engine, seat, room.engine.state.events), "revision": 0})
		return
	var room: Dictionary = rooms.get(String(peer.code), {})
	if room.is_empty() or room.engine == null:
		return
	var seat := int(peer.seat)
	if type == "ready":
		room.ready[seat] = true
		return
	if type != "act":
		return
	var id := int(packet.get("id", -1))
	if room.responses[seat].has(str(id)):
		_send(peer, room.responses[seat][str(id)])
		return
	var method := String(packet.get("method", ""))
	var args: Variant = packet.get("args", [])
	if not Protocol.valid_args(method, args):
		_send(peer, {"t": "response", "id": id, "result": {"ok": false, "errors": ["Ação online inválida."]}})
		return
	if method == "leave_match":
		room.engine.state["phase"] = "game_over"
		room.engine.state["winner"] = 1 - seat
		room.revision += 1
		room.events = []
		_send(peer, {"t": "response", "id": id, "result": {"ok": true, "errors": []}})
		_send_resolution(room, 1 - seat)
		return
	var result: Dictionary = {"ok": false, "errors": ["Aguarde a conclusão do turno."]}
	var before := int(room.engine.state.events.size())
	if id > int(room.last_ids[seat]) and ((not bool(room.resolving) and bool(room.ready[seat])) or method == "complete_pending_discard"):
		var normalized: Array = Protocol.flip(args) if seat == 1 else args.duplicate(true)
		normalized.push_front(seat)
		result = room.engine.callv(method, normalized)
		room.last_ids[seat] = id
	var events: Array = room.engine.state.events.slice(before)
	var resolved := false
	for event in events:
		resolved = resolved or event.get("type", "") == "plans_revealed"
	var response := {"t": "response", "id": id, "revision": room.revision, "result": {"ok": result.get("ok", false), "errors": result.get("errors", [])}}
	if not resolved and method != "complete_pending_discard":
		response["snap"] = Protocol.client_state(room.engine, seat, events)
	room.responses[seat][str(id)] = response
	if room.responses[seat].size() > 128:
		room.responses[seat].erase(room.responses[seat].keys()[0])
	_send(peer, response)
	if resolved:
		room.events = room.engine.state.events.slice(int(room.round_start))
		room.resolving = true
		room.ready = [false, false]
		_finish_resolution(room)
	elif method == "complete_pending_discard" and bool(result.get("ok", false)):
		room.events.append_array(events)
		_finish_resolution(room)
	elif method == "commit_plan" and bool(result.get("ok", false)):
		_send(room.peers[1 - seat], {"t": "opponent_committed"})

func _finish_resolution(room: Dictionary) -> void:
	if not room.engine.pending_discard_choices().is_empty():
		_request_discard(room)
		return
	room.resolving = false
	room.ready = [false, false]
	room.revision += 1
	room.round_start = room.engine.state.events.size()
	for seat in range(2):
		_send_resolution(room, seat)

func _request_discard(room: Dictionary) -> void:
	var choices: Array = room.engine.pending_discard_choices()
	if choices.is_empty():
		return
	var seat := int(choices[0].player)
	_send(room.peers[seat], {"t": "discard", "hand": room.engine.state.players[seat].hand, "source": choices[0].source_card})

func _send_resolution(room: Dictionary, seat: int) -> void:
	_send(room.peers[seat], {"t": "resolved", "snap": Protocol.client_state(room.engine, seat, room.events), "revision": room.revision})
