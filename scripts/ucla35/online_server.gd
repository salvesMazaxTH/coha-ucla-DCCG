extends SceneTree
## Authoritative UCLA 3.5 room service. No UCLA 1 GameState, backend tables or account credentials.
const Board := preload("res://scenes/ucla35_board.tscn")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const MatchSeries := preload("res://scripts/engine/match_series.gd")
const Wire := preload("res://scripts/ucla35/online_wire.gd")
const OnlineBoard := preload("res://scripts/ucla35/online_board.gd")
const ROOM_LIMIT := 8
const CLIENT_LIMIT := 32
const ROOM_TTL_MS := 45 * 60 * 1000
const LOBBY_TTL_MS := 120 * 1000
const CODE_LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ"

var _listener := TCPServer.new()
var _clients: Array[Dictionary] = []
var _rooms := {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var port := int(args[0]) if not args.is_empty() else 8063
	if port < 1024 or port > 65535 or _listener.listen(port,"127.0.0.1") != OK:
		printerr("UCLA 3.5: porta de partidas indisponível.")
		quit(1)
		return
	Engine.max_fps = 30
	print("UCLA 3.5 online: ws://127.0.0.1:%d" % port)

func _process(_delta: float) -> bool:
	var now := Time.get_ticks_msec()
	while _listener.is_connection_available():
		var stream := _listener.take_connection()
		if _clients.size() >= CLIENT_LIMIT:
			stream.disconnect_from_host()
			break
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = 32768
		ws.outbound_buffer_size = 262144
		ws.accept_stream(stream)
		_clients.append({"ws":ws,"born":now,"room":"","seat":-1})
	for client in _clients.duplicate():
		var ws: WebSocketPeer = client.ws
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED or (client.room.is_empty() and now - int(client.born) > LOBBY_TTL_MS):
			_disconnect(client)
			continue
		if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			continue
		for _i in mini(12,ws.get_available_packet_count()):
			var packet := ws.get_packet()
			if packet.size() > 8192 or not ws.was_string_packet():
				ws.close(1009)
				break
			var m: Variant = RemoteState.normalize(JSON.parse_string(packet.get_string_from_utf8()))
			if not m is Dictionary:
				continue
			if client.room.is_empty():
				_lobby(client,m)
			else:
				_room_action(client,m)
	for code in _rooms.keys():
		var r: Dictionary = _rooms[code]
		if r.peers == [null,null] and now - int(r.idle) > (ROOM_TTL_MS if is_instance_valid(r.board) else LOBBY_TTL_MS):
			if is_instance_valid(r.board):
				r.board.queue_free()
			_rooms.erase(code)
			continue
		if bool(r.dirty) and _stable(r):
			r.dirty = false
			_finish_series_game(r)
			_broadcast(r)
			r.board._online_public_fx.clear()
	return false

func _stable(r: Dictionary) -> bool:
	return is_instance_valid(r.board) and not r.board._combat_busy and (not r.board._priority.combat_running or r.board._formation_discard_seat >= 0) and not r.board._resolving_card_fx

func _send(client: Variant, m: Dictionary) -> void:
	if client is Dictionary and client.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		client.ws.send_text(JSON.stringify(m))

func _error(client: Dictionary, msg: String) -> void:
	_send(client, {"t":"error", "msg":msg})

func _disconnect(client: Dictionary) -> void:
	_clients.erase(client)
	client.ws.close()
	var r: Dictionary = _rooms.get(client.room, {})
	if not r.is_empty() and r.peers[client.seat] == client:
		r.peers[client.seat] = null
		r.idle = Time.get_ticks_msec()
		_send(r.peers[1-client.seat], {"t":"opponent","connected":false})

func _token() -> String:
	return Crypto.new().generate_random_bytes(24).hex_encode()

func _code() -> String:
	while true:
		var value := ""
		for _i in 4:
			value += CODE_LETTERS[randi_range(0,CODE_LETTERS.length()-1)]
		if not _rooms.has(value):
			return value
	return ""

func _accept_deck(value: Variant, format: String) -> Dictionary:
	if not value is Dictionary or not value.get("cards") is Array or not value.get("domains") is Array:
		return {}
	for items in [value.cards,value.domains]:
		if not items.all(func(item): return item is String and item.length() <= 90):
			return {}
	if not Opening.validate_deck(value.cards,value.domains,format).is_empty():
		return {}
	return {"cards":value.cards,"domains":value.domains}

func _lobby(client: Dictionary, m: Dictionary) -> void:
	var kind: Variant = m.get("t")
	if kind not in ["create","join","resume"] or m.get("format") not in [Wire.FORMAT, Wire.FORMATION]:
		_error(client,"Este servidor é exclusivo do UCLA 3.5.")
		return
	if m.get("version") != NetClient.game_version():
		_error(client,"Versão diferente. Atualize o app ou o servidor do UCLA 3.5.")
		return
	var code: String = str(m.get("code","")).to_upper()
	var r: Dictionary = _rooms.get(code,{})
	var mode: String = m.format
	if not r.is_empty() and kind == "join" and r.mode != mode:
		_error(client,"Formato diferente. Selecione o formato da sala e tente novamente.")
		return
	if kind == "resume":
		var token: String = str(m.get("token",""))
		var seat: int = -1 if r.is_empty() or token.is_empty() else r.tokens.find(token)
		if seat < 0:
			_error(client,"Sala expirada.")
			return
		if r.peers[seat] != null:
			_disconnect(r.peers[seat])
		_seat(client,code,r,seat)
		if is_instance_valid(r.board):
			_send_state(r,seat, true)
		_send(r.peers[1-seat], {"t":"opponent","connected":true})
		return
	if kind == "join":
		if r.is_empty():
			_error(client,"Sala não encontrada.")
			return
		if not r.tokens[1].is_empty():
			_error(client,"Sala cheia.")
			return
		if r.series != null and m.get("series_accept","") != r.invite:
			_send(client,{"t":"series_invite","code":code,"invite_id":r.invite})
			client.born = Time.get_ticks_msec()
			return
	var deck := _accept_deck(m.get("deck"), Opening.FORMATION_FORMAT if mode == Wire.FORMATION else Opening.STANDARD_FORMAT)
	if deck.is_empty():
		_error(client,"O deck não é válido no UCLA 3.5.")
		return
	if kind == "create":
		if _rooms.size() >= ROOM_LIMIT:
			_error(client,"O servidor está cheio. Tente novamente depois.")
			return
		code = _code()
		r = {"mode":mode,"board":null,"decks":[deck,{}],"tokens":[_token(),""],"peers":[null,null], "idle":Time.get_ticks_msec(),
			"invite":_token(),"series":MatchSeries.new(randi_range(0,1)) if m.get("best_of_three",false) == true else null,"rev":0,"dirty":false}
		_rooms[code] = r
		_seat(client,code,r,0)
	else:
		r.decks[1] = deck
		r.tokens[1] = _token()
		_seat(client,code,r,1)
		_start(r,r.series.first_seat if r.series != null else randi_range(0,1))

func _seat(client: Dictionary, code: String, r: Dictionary, seat: int) -> void:
	client.room = code
	client.seat = seat
	r.peers[seat] = client
	_send(client,{"t":"room","format":r.mode,"code":code,"seat":seat,"token":r.tokens[seat],"best_of_three":r.series != null})

func _start(r: Dictionary, first: int) -> void:
	if is_instance_valid(r.board):
		r.board.queue_free()
	var board := Board.instantiate()
	root.add_child(board)
	board._online_authority = true
	var a: Dictionary = r.decks[0]
	var b: Dictionary = r.decks[1]
	var errors: Array = board.start_match(a.cards,a.domains,b.cards,b.domains,first,randi(), Opening.FORMATION_FORMAT if r.mode == Wire.FORMATION else Opening.STANDARD_FORMAT)
	if not errors.is_empty():
		board.queue_free()
		for client in r.peers:
			if client != null:
				_error(client," ".join(errors))
		return
	r.board = board
	board.enable_local_play(true)
	r.rev += 1
	for seat in 2:
		_send_state(r,seat,true)

func _finish_series_game(r: Dictionary) -> void:
	if r.series != null and r.board._winner >= 0:
		r.series.finish(r.board._winner,func(): return randi_range(0,1))

func _send_state(r: Dictionary, seat: int, start := false) -> void:
	var client: Variant = r.peers[seat]
	if client == null:
		return
	var data := OnlineBoard.snapshot(r.board, seat)
	data["rev"] = r.rev
	data["series"] = r.series.snapshot() if r.series != null else {}
	data["rival_connected"] = r.peers[1-seat] != null
	_send(client,{"t":"start35" if start else "state35","payload":Wire.encode(data)})

func _broadcast(r: Dictionary) -> void:
	for seat in 2:
		_send_state(r,seat)

func _room_action(client: Dictionary, m: Dictionary) -> void:
	var r: Dictionary = _rooms.get(client.room,{})
	if r.is_empty():
		return
	if m.get("t") == "leave35":
		if r.board == null:
			_rooms.erase(client.room)
		_disconnect(client)
		return
	if not _stable(r):
		_send(client,{"t":"reject"})
		return
	var seat: int = client.seat
	var kind: Variant = m.get("t")
	if kind == "series_retire" and r.series != null and r.board._winner >= 0:
		if r.series.retire(seat,int(m.get("game",-1))):
			_broadcast(r)
		return
	if kind == "series_ready" and r.series != null and r.board._winner >= 0:
		if r.series.confirm(seat,int(m.get("game",-1))):
			if r.series.advance():
				_start(r,r.series.first_seat)
			else:
				_broadcast(r)
		return
	if kind != "act35" or bool(r.dirty) or m.get("rev", -1) != r.rev:
		if kind == "act35":
			_send(client,{"t":"reject"})
			_send_state(r,seat)
		return
	if not OnlineBoard.apply_action(r.board,seat,m):
		_send(client,{"t":"reject"})
		_send_state(r,seat)
		return
	r.idle = Time.get_ticks_msec()
	r.rev += 1
	r.dirty = true
	# The board schedules end_turn after priority on the deferred queue.
