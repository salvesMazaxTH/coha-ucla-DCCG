class_name NetClient
extends Node
## WebSocket link to the match server: create/join/resume a room and relay messages.
## Web: wss://<page host>/ws (proxied by tools/serve_web.js). Android: wss://<saved PC address>/ws,
## the same proxy. Desktop: ws://127.0.0.1:8061.

signal message(m: Dictionary)
signal link_changed(up: bool)

const SESSION_FILE := "user://net_session.cfg"
const DESKTOP_URL := "ws://127.0.0.1:8061"
const SERVER_FILE := "user://net_server.cfg"
## The PC on the home Wi-Fi that runs atualizar_e_servir (IP:port of tools/serve_web.js).
const DEFAULT_SERVER_ADDRESS := "192.168.0.200:8060"
const UCLA35_SERVER_ADDRESS := "192.168.0.200:8062"
const UCLA35_DESKTOP_URL := "ws://127.0.0.1:8063"
const UCLA35_SESSION_FILE := "user://ucla35_net_session.cfg"
const UCLA35_SERVER_FILE := "user://ucla35_net_server.cfg"
var ucla35 := false

var ws: WebSocketPeer
var up := false
var code := ""
var token := ""
var seat := -1
var match_format := "standard"
var requested_series := false
var want_resume := false ## re-send "resume" whenever the link comes back
var _retry_at := 0.0
var _outbox: Array = []

static func default_address(is_35 := false) -> String:
	return UCLA35_SERVER_ADDRESS if is_35 else DEFAULT_SERVER_ADDRESS

static func url(is_35 := false) -> String:
	if OS.has_feature("web"):
		var host = JavaScriptBridge.eval("window.location.host")
		var secure = JavaScriptBridge.eval("window.location.protocol === 'https:'")
		return ("wss://" if secure else "ws://") + String(host) + ("/ws35" if is_35 else "/ws")
	if OS.has_feature("android"):
		return "wss://" + server_address(is_35) + ("/ws35" if is_35 else "/ws")
	return UCLA35_DESKTOP_URL if is_35 else DESKTOP_URL

## Android only: the PC address typed in the SERVIDOR screen.
static func server_address(is_35 := false) -> String:
	var config := ConfigFile.new()
	if config.load(UCLA35_SERVER_FILE if is_35 else SERVER_FILE) != OK:
		return default_address(is_35)
	return String(config.get_value("server", "address", default_address(is_35)))

static func save_server_address(address: String, is_35 := false) -> void:
	var config := ConfigFile.new()
	config.set_value("server", "address", address.strip_edges())
	config.save(UCLA35_SERVER_FILE if is_35 else SERVER_FILE)

func connect_server() -> void:
	ws = WebSocketPeer.new()
	if OS.has_feature("web"):
		ws.connect_to_url(url(ucla35))
	else:
		# the home PC uses a self-made certificate, which no authority signs
		ws.connect_to_url(url(ucla35), TLSOptions.client_unsafe())

func disconnect_server() -> void:
	_outbox.clear()
	want_resume = false
	if ws:
		ws.close()
	ws = null
	_set_up(false)

func send(m: Dictionary) -> void:
	if ws != null and up:
		ws.send_text(JSON.stringify(m))
	else:
		_outbox.append(m)
		if ws == null:
			connect_server()

## What goes over the wire for a deck: prebuilt decks travel as their id (the server has them),
## the player's own decks travel as their full contents (the server validates them before use).
static func deck_payload(deck_id: String) -> Variant:
	if not DeckDB.has(deck_id):
		return deck_id
	var deck: Dictionary = DeckDB.get_deck(deck_id)
	if deck.get("format") == "ucla35":
		return {"cards":deck.draw_cards,"domains":deck.domains}
	if DeckDB.is_commander_format(deck.get("format", "")):
		return {"format": deck["format"], "name": deck["name"], "description": deck.get("description", ""),
			"commander": deck["commander"], "cards": deck["cards"]}
	if not deck_id.begins_with(DeckDB.PLAYER_PREFIX):
		return deck_id
	return {"name": deck.get("name", ""), "description": deck.get("description", ""),
		"leader": deck.get("leader", ""), "incarnation_id": deck.get("incarnation_id", ""), "cards": deck.get("cards", {}),
		"domains": DeckDB.domains_in(String(deck["leader"]), deck["cards"], String(deck.get("incarnation_id", "")), DeckDB.domain_selection_in(deck))}

## The game version this app was built with; the server refuses clients whose version differs from its own.
static func game_version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", ""))

func create(deck: String, format := "standard", best_of_three := false) -> void:
	requested_series = best_of_three
	match_format = format
	var credentials := _account_credentials() if format == "standard" else {"account": false, "token": ""}
	send({"t": "create", "format": format, "best_of_three": best_of_three, "deck": deck_payload(deck), "deck_key": deck, "version": game_version(),
		"account": credentials.account, "access_token": credentials.token})

func join(room_code: String, deck: String, format := "standard", series_accept := "") -> void:
	requested_series = false
	match_format = format
	var credentials := _account_credentials() if format == "standard" else {"account": false, "token": ""}
	send({"t": "join", "format": format, "series_client": true, "series_accept": series_accept, "code": room_code, "deck": deck_payload(deck), "deck_key": deck, "version": game_version(),
		"account": credentials.account, "access_token": credentials.token})

func _account_credentials() -> Dictionary:
	var auth := get_tree().root.get_node_or_null("SupabaseAuth")
	if auth == null or not auth.is_signed_in():
		return {"account": false, "token": ""}
	return {"account": true, "token": auth.match_access_token()}

func resume() -> void:
	requested_series = false
	want_resume = true
	send({"t": "resume", "code": code, "token": token, "version": game_version(), "format":match_format})

func remember() -> void:
	var cf := ConfigFile.new()
	cf.set_value("s", "code", code)
	cf.set_value("s", "token", token)
	cf.set_value("s", "format", match_format)
	cf.save(UCLA35_SESSION_FILE if ucla35 else SESSION_FILE)

func forget() -> void:
	code = ""
	token = ""
	want_resume = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UCLA35_SESSION_FILE if ucla35 else SESSION_FILE))

## Loads a stored session; true if there is one.
func load_session() -> bool:
	var cf := ConfigFile.new()
	if cf.load(UCLA35_SESSION_FILE if ucla35 else SESSION_FILE) != OK:
		return false
	code = cf.get_value("s", "code", "")
	token = cf.get_value("s", "token", "")
	match_format = String(cf.get_value("s", "format", "standard"))
	return code != "" and token != ""

func _set_up(v: bool) -> void:
	if up != v:
		up = v
		link_changed.emit(v)

func _process(_d: float) -> void:
	if ws == null:
		return
	ws.poll()
	match ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not up:
				_set_up(true)
				if want_resume and code != "" and not _outbox.any(func(m): return m.get("t") == "resume"):
					ws.send_text(JSON.stringify({"t": "resume", "code": code, "token": token, "version": game_version(), "format":match_format}))
				for m in _outbox:
					ws.send_text(JSON.stringify(m))
				_outbox.clear()
			while ws.get_available_packet_count() > 0:
				var m = JSON.parse_string(ws.get_packet().get_string_from_utf8())
				if typeof(m) == TYPE_DICTIONARY:
					message.emit(RemoteState.normalize(m))
		WebSocketPeer.STATE_CLOSED:
			_set_up(false)
			if want_resume:
				if Time.get_ticks_msec() >= _retry_at:
					_retry_at = Time.get_ticks_msec() + 2000
					connect_server()
			else:
				ws = null
				if ucla35 and not _outbox.is_empty():
					_outbox.clear()
					message.emit({"t":"error","msg":"Não foi possível conectar ao servidor do UCLA 3.5."})
