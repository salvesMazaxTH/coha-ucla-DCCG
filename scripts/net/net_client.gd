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

static func url() -> String:
	if OS.has_feature("web"):
		var host = JavaScriptBridge.eval("window.location.host")
		var secure = JavaScriptBridge.eval("window.location.protocol === 'https:'")
		return ("wss://" if secure else "ws://") + String(host) + "/ws"
	if OS.has_feature("android"):
		return "wss://" + server_address() + "/ws"
	return DESKTOP_URL

## Android only: the PC address typed in the SERVIDOR screen.
static func server_address() -> String:
	var config := ConfigFile.new()
	if config.load(SERVER_FILE) != OK:
		return DEFAULT_SERVER_ADDRESS
	return String(config.get_value("server", "address", DEFAULT_SERVER_ADDRESS))

static func save_server_address(address: String) -> void:
	var config := ConfigFile.new()
	config.set_value("server", "address", address.strip_edges())
	config.save(SERVER_FILE)

func connect_server() -> void:
	ws = WebSocketPeer.new()
	if OS.has_feature("web"):
		ws.connect_to_url(url())
	else:
		# the home PC uses a self-made certificate, which no authority signs
		ws.connect_to_url(url(), TLSOptions.client_unsafe())

func disconnect_server() -> void:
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
	send({"t": "resume", "code": code, "token": token, "version": game_version()})

func remember() -> void:
	var cf := ConfigFile.new()
	cf.set_value("s", "code", code)
	cf.set_value("s", "token", token)
	cf.set_value("s", "format", match_format)
	cf.save(SESSION_FILE)

func forget() -> void:
	code = ""
	token = ""
	want_resume = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION_FILE))

## Loads a stored session; true if there is one.
func load_session() -> bool:
	var cf := ConfigFile.new()
	if cf.load(SESSION_FILE) != OK:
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
				if want_resume and code != "":
					ws.send_text(JSON.stringify({"t": "resume", "code": code, "token": token, "version": game_version()}))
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
