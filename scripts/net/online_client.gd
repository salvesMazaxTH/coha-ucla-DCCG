extends Node
## WebSocket transport, room credentials and request/response pairing.
signal message(packet: Dictionary)
signal response_received
signal link_changed(connected: bool)
const Protocol := preload("res://scripts/net/online_protocol.gd")
const CONFIG := "user://ucla3_online.cfg"
var config_path := CONFIG
var socket: WebSocketPeer
var connected := false
var room_code := ""
var token := ""
var seat := -1
var active := false
var _retry_at := 0
var _opened_at := 0
var _sequence := 0
var _responses := {}
var _pending: Array[Dictionary] = []
var _outbox: Array[Dictionary] = []
var last_revision := -1

func address() -> String:
	var config := ConfigFile.new()
	config.load(config_path)
	if OS.has_feature("web"):
		return String(JavaScriptBridge.eval("(location.protocol === 'https:' ? 'wss://' : 'ws://') + location.host + '/ws'"))
	return String(config.get_value("server", "url", "ws://192.168.0.200:8072" if OS.has_feature("mobile") else "ws://127.0.0.1:8072"))

func save_address(url: String) -> void:
	var config := ConfigFile.new()
	config.load(config_path)
	var normalized := url.strip_edges()
	if normalized.begins_with("https://"):
		normalized = "wss://" + normalized.trim_prefix("https://")
	elif normalized.begins_with("http://"):
		normalized = "ws://" + normalized.trim_prefix("http://")
	elif not normalized.begins_with("ws://") and not normalized.begins_with("wss://"):
		normalized = "ws://" + normalized
	config.set_value("server", "url", normalized)
	config.save(config_path)

func remember() -> void:
	var config := ConfigFile.new()
	config.load(config_path)
	config.set_value("session", "code", room_code)
	config.set_value("session", "token", token)
	config.save(config_path)

func load_session() -> bool:
	var config := ConfigFile.new()
	config.load(config_path)
	room_code = String(config.get_value("session", "code", ""))
	token = String(config.get_value("session", "token", ""))
	return not room_code.is_empty() and not token.is_empty()

func close(forget: bool = false) -> void:
	active = false
	if socket != null:
		socket.close()
	socket = null
	connected = false
	_outbox.clear()
	_pending.clear()
	if forget:
		room_code = ""
		token = ""
		last_revision = -1
		remember()
	response_received.emit()

func connect_server() -> void:
	active = true
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 8388608
	socket.outbound_buffer_size = 8388608
	_opened_at = Time.get_ticks_msec()
	var error := socket.connect_to_url(address())
	if error != OK:
		message.emit({"t": "error", "msg": "Não foi possível conectar: %s" % error_string(error)})

func send(packet: Dictionary) -> void:
	var wire := packet.duplicate(true)
	wire["protocol"] = Protocol.VERSION
	wire["version"] = String(ProjectSettings.get_setting("application/config/version", ""))
	if connected and socket != null:
		socket.send_text(JSON.stringify(wire))
	else:
		_outbox.append(wire)
		if not active:
			connect_server()

func request(method: String, args: Array) -> Dictionary:
	_sequence += 1
	var id := _sequence
	var packet := {"t": "act", "id": id, "method": method, "args": args}
	_pending.append(packet)
	send(packet)
	while active and not _responses.has(id):
		await response_received
	var result: Dictionary = _responses.get(id, {"result": {"ok": false, "errors": ["Conexão encerrada."]}})
	_responses.erase(id)
	_pending.erase(packet)
	return result

func _process(_delta: float) -> void:
	if socket == null or not active:
		return
	socket.poll()
	match socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not connected:
				connected = true
				link_changed.emit(true)
				if not token.is_empty():
					send({"t": "resume", "code": room_code, "token": token, "revision": last_revision})
				else:
					for packet in _outbox:
						send(packet)
				_outbox.clear()
			while socket != null and socket.get_available_packet_count() > 0:
				var packet: Variant = JSON.parse_string(socket.get_packet().get_string_from_utf8())
				if not packet is Dictionary:
					continue
				if packet.get("t", "") == "response":
					_responses[int(packet.id)] = packet
					response_received.emit()
				elif packet.get("t", "") == "room":
					room_code = String(packet.code)
					token = String(packet.token)
					seat = int(packet.seat)
					remember()
					_sequence = maxi(_sequence, int(packet.get("last_id", 0)))
					message.emit(packet)
					for pending in _pending:
						send(pending)
				else:
					if packet.get("t", "") == "error" and bool(packet.get("fatal", false)):
						close()
					message.emit(packet)
		WebSocketPeer.STATE_CONNECTING:
			if Time.get_ticks_msec() - _opened_at > 10000:
				socket.close()
				message.emit({"t": "error", "msg": "O servidor não respondeu. Confira o endereço e se o servidor está ligado."})
		WebSocketPeer.STATE_CLOSED:
			if connected:
				connected = false
				link_changed.emit(false)
			if token.is_empty():
				active = false
				response_received.emit()
				message.emit({"t": "error", "msg": "Não foi possível conectar ao servidor."})
			elif Time.get_ticks_msec() >= _retry_at:
				_retry_at = Time.get_ticks_msec() + 2000
				connect_server()
