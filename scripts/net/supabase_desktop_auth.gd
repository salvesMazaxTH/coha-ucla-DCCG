class_name SupabaseDesktopAuth
extends Node
## Google login for the desktop executable (Windows/Linux/macOS), where there is no browser page to
## host the Supabase JavaScript client. The flow:
##   1. the game opens the system browser on Supabase's Google login page;
##   2. after login, Supabase sends the browser to http://127.0.0.1:54321/auth/callback?code=...,
##      a tiny web server this script runs only while waiting;
##   3. the game trades that code for a session (PKCE: only the game knows the secret "verifier"),
##      saves it encrypted on this PC and keeps it fresh.
## It produces the same state Dictionary as the web bridge, so SupabaseAuth treats both alike.
## Supabase needs http://127.0.0.1:54321/** in Authentication → URL Configuration → Redirect URLs.

signal state_updated(new_state: Dictionary)

const CALLBACK_PORT := 54321
const CALLBACK_PATH := "/auth/callback"
const SESSION_FILE := "user://supabase_session.dat"
const UCLA35_SESSION_FILE := "user://ucla35_supabase_session.dat"
const UCLA35_CALLBACK_PORT := 54323
const UCLA35_CALLBACK_PATH := "/auth/ucla35/callback"
const UCLA35_ANDROID_REDIRECT := "com.csa.ucla35://auth/callback"
const UCLA35_ANDROID_PKCE_FILE := "user://ucla35_oauth_pending.dat"
## How long the little callback server waits for the browser before giving up (seconds).
const LOGIN_WAIT_LIMIT := 300.0
## Refresh the access token this many seconds before it expires.
const REFRESH_MARGIN := 60
const REFRESH_RETRY_SECONDS := 15
# A loopback-only socket is released by the OS even if the game crashes.
const REFRESH_LOCK_PORT := 54322
const INVALID_REFRESH_CODES := [
	"refresh_token_not_found", "refresh_token_already_used", "session_not_found",
	"session_expired", "user_not_found", "user_banned",
]
const MATCH_HISTORY_BASE_COLUMNS := "deck_key,result,created_at"
const MATCH_HISTORY_COLUMNS := MATCH_HISTORY_BASE_COLUMNS + ",leader_id,deck_cards,deck_domains,card_plays"

var project_url := ""
var publishable_key := ""
var state: Dictionary = {"ready": true, "session_checked": false, "signed_in": false, "user": {}, "profile": {}, "decks": [], "commander_decks": [], "grand_commander_decks": [], "small_grand_commander_decks": [], "deck_stats": [], "stats_status": "guest", "error": "", "action": {}}

var _decks_revision := 0
var _commander_revision := 0
var _grand_commander_revision := 0
var _small_grand_commander_revision := 0
var _session: Dictionary = {} ## access_token, refresh_token, expires_at (unix seconds), user
var _callback_server: TCPServer
var _callback_connection: StreamPeerTCP
var _callback_request_text := ""
var _code_verifier := ""
var _seconds_waiting_for_browser := 0.0
var _android_oauth_deadline := 0.0
var _android_oauth_poll_elapsed := 0.0
var _android_browser_attempt := -1
var _ucla35_account := false
var _refreshing := false
var _refresh_retry_at := 0.0
var _session_generation := 0
var _stats_refreshing := false

func setup(url: String, key: String, ucla35_account := false) -> void:
	project_url = url
	publishable_key = key
	_ucla35_account = ucla35_account

func _session_file() -> String:
	return UCLA35_SESSION_FILE if _ucla35_account else SESSION_FILE

func _callback_port() -> int:
	return UCLA35_CALLBACK_PORT if _ucla35_account else CALLBACK_PORT

func _callback_path() -> String:
	return UCLA35_CALLBACK_PATH if _ucla35_account else CALLBACK_PATH

func _redirect_url(android: bool) -> String:
	if _ucla35_account and android:
		return UCLA35_ANDROID_REDIRECT
	return "http://127.0.0.1:%d%s" % [_callback_port(), _callback_path()]

func _android_oauth() -> bool:
	return _ucla35_account and OS.has_feature("android")

## Called once at startup: restores the session saved by an earlier login, if any.
func restore_saved_session() -> void:
	if _android_oauth():
		_restore_android_oauth()
	var saved := _load_session_file()
	if not saved.is_empty():
		_session = saved
		if _access_token_is_fresh(saved):
			_store_session(saved, false)
			# Data loading should not hold up the startup menu.
			refresh_account_data()
		elif await _refresh_session():
			refresh_account_data()
	state.session_checked = true
	_publish()

func _process(delta: float) -> void:
	_keep_session_fresh()
	if _android_oauth():
		_android_oauth_poll_elapsed += delta
		if _android_oauth_poll_elapsed >= 0.25:
			_android_oauth_poll_elapsed = 0.0
			_poll_android_oauth()
		return
	if _callback_server == null:
		return
	_seconds_waiting_for_browser += delta
	if _seconds_waiting_for_browser > LOGIN_WAIT_LIMIT:
		_stop_callback_server()
		state.error = "O login pelo navegador demorou demais. Tente de novo."
		_publish()
		return
	if _callback_connection == null and _callback_server.is_connection_available():
		_callback_connection = _callback_server.take_connection()
		_callback_request_text = ""
	if _callback_connection == null:
		return
	_callback_connection.poll()
	var byte_count := _callback_connection.get_available_bytes()
	if byte_count > 0:
		if _callback_request_text.length() + byte_count > 8192:
			_answer_browser(404, "", "")
			return
		_callback_request_text += _callback_connection.get_utf8_string(byte_count)
	if _callback_request_text.contains("\r\n\r\n"):
		_handle_browser_request()
	elif _callback_connection.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_callback_connection = null

# ---------------------------------------------------------------- login / logout

func sign_in_with_google() -> void:
	var android := _android_oauth()
	var bridge: Object = Engine.get_singleton("UclaUpdater") if android and Engine.has_singleton("UclaUpdater") else null
	if android and not _has_android_browser_bridge(bridge):
		state.error = "O componente de login do Android não carregou. Feche e abra o UCLA 3.5 e tente de novo."
		_publish()
		return
	if android and not _code_verifier.is_empty() and _android_oauth_deadline > Time.get_unix_time_from_system():
		# A second tap opens the Android chooser without invalidating the in-flight PKCE request.
		if _android_browser_attempt < 0:
			_request_android_browser(bridge, true)
		return
	_stop_callback_server()
	_session_generation += 1
	_code_verifier = ""
	state.error = ""
	if android:
		_clear_android_oauth()
		bridge.takeOAuthCallback()
	else:
		_callback_server = TCPServer.new()
		if _callback_server.listen(_callback_port(), "127.0.0.1") != OK:
			_callback_server = null
			state.error = "A porta %d está ocupada; feche outra instância do jogo e tente de novo." % _callback_port()
			_publish()
			return
	_seconds_waiting_for_browser = 0.0
	_code_verifier = _base64_url(Crypto.new().generate_random_bytes(48))
	if android:
		if not _save_android_oauth():
			_code_verifier = ""
			_clear_android_oauth()
			state.error = "Não foi possível preparar o login. Tente abrir o jogo novamente."
			_publish()
			return
		_request_android_browser(bridge, false)
		return
	var login_url := _login_url(_redirect_url(false), _code_verifier)
	if OS.shell_open(login_url) != OK:
		_stop_callback_server()
		_code_verifier = ""
		state.error = "Não consegui abrir o navegador para entrar com Google."
		_publish()

func _has_android_browser_bridge(bridge: Object) -> bool:
	return _android_bridge_has_method(bridge, &"takeOAuthCallback") and _android_bridge_has_method(bridge, &"openOAuthBrowser") and _android_bridge_has_method(bridge, &"getOAuthBrowserStatus")

static func _android_bridge_has_method(bridge: Object, method: StringName) -> bool:
	if bridge == null:
		return false
	# Android's JNISingleton keeps Java plugin methods out of Object.has_method().
	if bridge.has_method(&"has_java_method"):
		return bool(bridge.call(&"has_java_method", method))
	return bridge.has_method(method)

func _request_android_browser(bridge: Object, chooser: bool) -> void:
	_android_browser_attempt = Time.get_ticks_msec()
	state.error = ""
	state["oauth_browser"] = "opening"
	bridge.openOAuthBrowser(_login_url(_redirect_url(true), _code_verifier), chooser)
	_publish()

func _poll_android_browser(bridge: Object) -> void:
	if _android_browser_attempt < 0:
		return
	var result := String(bridge.getOAuthBrowserStatus())
	if result in ["opening", "idle"]:
		if Time.get_ticks_msec() - _android_browser_attempt < 4000:
			return
		result = "timeout"
	_android_browser_attempt = -1
	state["oauth_browser"] = result
	match result:
		"dispatched", "chooser":
			state.error = ""
		"no_browser":
			state.error = "O Android não encontrou um navegador. Ative um e toque em Entrar com Google de novo."
		_:
			state.error = "O Android não abriu o navegador. Toque em Entrar com Google de novo para escolher um navegador."
	_publish()

func _login_url(redirect_url: String, verifier: String) -> String:
	return "%s/auth/v1/authorize?provider=google&redirect_to=%s&code_challenge=%s&code_challenge_method=s256" % [
		project_url, redirect_url.uri_encode(), _base64_url(verifier.sha256_buffer())]

func _save_android_oauth() -> bool:
	_android_oauth_deadline = Time.get_unix_time_from_system() + LOGIN_WAIT_LIMIT
	var file := FileAccess.open_encrypted_with_pass(UCLA35_ANDROID_PKCE_FILE, FileAccess.WRITE, _session_file_password())
	if not file:
		return false
	file.store_string(JSON.stringify({"verifier": _code_verifier, "deadline": _android_oauth_deadline}))
	var ok := file.get_error() == OK
	file.close()
	return ok

func _restore_android_oauth() -> void:
	var file := FileAccess.open_encrypted_with_pass(UCLA35_ANDROID_PKCE_FILE, FileAccess.READ, _session_file_password())
	if not file:
		return
	var pending: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if pending is Dictionary and String(pending.get("verifier", "")).length() == 64:
		var deadline := float(pending.get("deadline", 0))
		if deadline > Time.get_unix_time_from_system() and deadline <= Time.get_unix_time_from_system() + LOGIN_WAIT_LIMIT:
			_code_verifier = String(pending.verifier)
			_android_oauth_deadline = deadline
			return
	_clear_android_oauth()

func _clear_android_oauth() -> void:
	_android_oauth_deadline = 0.0
	_android_browser_attempt = -1
	state.erase("oauth_browser")
	if FileAccess.file_exists(UCLA35_ANDROID_PKCE_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UCLA35_ANDROID_PKCE_FILE))

func _poll_android_oauth() -> void:
	if _android_oauth_deadline <= 0.0 or not Engine.has_singleton("UclaUpdater"):
		return
	var bridge := Engine.get_singleton("UclaUpdater")
	if not _android_bridge_has_method(bridge, &"takeOAuthCallback"):
		return
	if _android_oauth_deadline <= Time.get_unix_time_from_system():
		_code_verifier = ""
		_clear_android_oauth()
		state.error = "O login pelo navegador demorou demais. Tente de novo."
		_publish()
		return
	var data := _android_callback_query(String(bridge.takeOAuthCallback()))
	if not data.is_empty():
		_finish_oauth_query(data)
	elif _android_bridge_has_method(bridge, &"getOAuthBrowserStatus"):
		_poll_android_browser(bridge)

static func _android_callback_query(raw: String) -> Dictionary:
	if raw.length() > 4096 or not raw.begins_with(UCLA35_ANDROID_REDIRECT + "?") or raw.contains("#"):
		return {}
	return _parse_query(raw.substr(UCLA35_ANDROID_REDIRECT.length() + 1))

func sign_out() -> void:
	_stop_callback_server()
	_code_verifier = ""
	if _android_oauth():
		_clear_android_oauth()
	_session_generation += 1
	# Start the request while its token is still available, but clear local state
	# synchronously so a refresh already in flight cannot restore the login.
	if _session.has("access_token"):
		_send(HTTPClient.METHOD_POST, "/auth/v1/logout?scope=local" if _ucla35_account else "/auth/v1/logout")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_session_file()))
	_clear_session_state("")

func _clear_session_state(error: String, preserve_session := false) -> void:
	if not preserve_session:
		_session = {}
	state.signed_in = false
	state.commander_decks = []
	state.grand_commander_decks = []
	state.small_grand_commander_decks = []
	state.user = {}
	state.profile = {}
	state.decks = []
	state.deck_stats = []
	state.stats_status = "guest"
	state.match_history = []
	state.history_status = "idle"
	state.error = error
	_publish()

## Reads one request from the browser. Only /auth/callback matters; anything else (like the
## favicon the browser asks for) gets a 404 and the server keeps waiting.
func _handle_browser_request() -> void:
	var request_target := _callback_request_text.get_slice("\r\n", 0).get_slice(" ", 1)
	var request_path := request_target.get_slice("?", 0)
	if request_path != _callback_path():
		_answer_browser(404, "", "")
		return
	var query := _parse_query(request_target.get_slice("?", 1) if request_target.contains("?") else "")
	_answer_browser(200, "Resposta recebida", "Pode fechar esta aba e voltar ao jogo para concluir o login.")
	_stop_callback_server()
	DisplayServer.window_move_to_foreground()
	_finish_oauth_query(query)

func _finish_oauth_query(query: Dictionary) -> void:
	if _code_verifier.is_empty():
		return
	var verifier := _code_verifier
	_code_verifier = ""
	if _android_oauth():
		_clear_android_oauth()
	var code := String(query.get("code", ""))
	if code.is_empty() or code.length() > 512 or query.has("error"):
		state.error = "Login Google cancelado ou não autorizado. Tente de novo."
		_publish()
		return
	_exchange_code_for_session(code, verifier)

func _exchange_code_for_session(auth_code: String, verifier: String) -> void:
	_session_generation += 1
	var generation := _session_generation
	var response := await _send(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=pkce",
		{"auth_code": auth_code, "code_verifier": verifier})
	if generation != _session_generation:
		return
	if not response.ok:
		state.error = "Login Google falhou: %s" % response.error
		_publish()
		return
	_store_session(response.data)
	await refresh_account_data()

func _answer_browser(status_code: int, heading: String, message: String) -> void:
	var page := ""
	if status_code == 200:
		page = "<!doctype html><meta charset=\"utf-8\"><title>Duelo de Cartas</title>" \
			+ "<body style=\"font-family:sans-serif;background:#0b0a10;color:#ece6d6;text-align:center;padding-top:20vh\">" \
			+ "<h1 style=\"color:#e8c25a\">%s</h1><p>%s</p></body>" % [heading.xml_escape(), message.xml_escape()]
	var body_bytes := page.to_utf8_buffer()
	var status_text := "OK" if status_code == 200 else "Not Found"
	var header := "HTTP/1.1 %d %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [
		status_code, status_text, body_bytes.size()]
	_callback_connection.put_data(header.to_utf8_buffer())
	_callback_connection.put_data(body_bytes)
	_callback_connection.disconnect_from_host()
	_callback_connection = null

func _stop_callback_server() -> void:
	if _callback_connection:
		_callback_connection.disconnect_from_host()
		_callback_connection = null
	if _callback_server:
		_callback_server.stop()
		_callback_server = null

# ---------------------------------------------------------------- session

func _access_token_is_fresh(session: Dictionary, margin := REFRESH_MARGIN) -> bool:
	return not String(session.get("access_token", "")).is_empty() \
		and Time.get_unix_time_from_system() < float(session.get("expires_at", 0)) - margin

func _refresh_rejected(response: Dictionary) -> bool:
	if int(response.get("status", 0)) not in [400, 401, 403, 404]:
		return false
	var data: Variant = response.get("data")
	if not data is Dictionary:
		return false
	var code := String(data.get("error_code", data.get("code", "")))
	return code in INVALID_REFRESH_CODES

func _keep_session_fresh() -> void:
	if _refreshing or _session.is_empty():
		return
	if Time.get_unix_time_from_system() < _refresh_retry_at or _access_token_is_fresh(_session):
		return
	_refresh_and_reload_if_needed()

func _refresh_and_reload_if_needed() -> void:
	var was_signed_in := bool(state.signed_in)
	if await _refresh_session() and not was_signed_in:
		await refresh_account_data()

## Serialize refresh across local processes, then pick up any newer saved token.
func _refresh_session() -> bool:
	if _refreshing or _session.is_empty():
		return false
	_refreshing = true
	var lock := TCPServer.new()
	if lock.listen(REFRESH_LOCK_PORT + (2 if _ucla35_account else 0), "127.0.0.1") != OK:
		_refreshing = false
		_refresh_retry_at = Time.get_unix_time_from_system() + 2.0
		return false
	var saved := _load_session_file()
	if saved.is_empty() and not FileAccess.file_exists(_session_file()):
		lock.stop()
		_refreshing = false
		_clear_session_state("")
		return false
	if not saved.is_empty():
		var current_user: Dictionary = _session.get("user", {})
		var saved_user: Dictionary = saved.get("user", {})
		if saved_user.get("id") != current_user.get("id"):
			lock.stop()
			_refreshing = false
			_clear_session_state("")
			return false
		_session = saved
		if _access_token_is_fresh(saved):
			lock.stop()
			_refreshing = false
			_store_session(saved, false)
			return true

	var generation := _session_generation
	var refresh_token := String(_session.get("refresh_token", ""))
	var token_before := String(saved.get("refresh_token", ""))
	var access_before := String(saved.get("access_token", ""))
	var response := await _send(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token",
		{"refresh_token": refresh_token})
	_refreshing = false
	if generation != _session_generation:
		lock.stop()
		return false
	var latest := _load_session_file()
	var latest_user: Dictionary = latest.get("user", {})
	var active_user: Dictionary = _session.get("user", {})
	if latest.is_empty() and not FileAccess.file_exists(_session_file()):
		lock.stop()
		_clear_session_state("")
		return false
	if not latest.is_empty() and latest_user.get("id") != active_user.get("id"):
		lock.stop()
		_clear_session_state("")
		return false
	if not latest.is_empty() and (String(latest.get("refresh_token", "")) != token_before \
		or String(latest.get("access_token", "")) != access_before):
		lock.stop()
		_session = latest
		if _access_token_is_fresh(latest, 0):
			_store_session(latest, false)
			return true
		_refresh_retry_at = Time.get_unix_time_from_system() + 2.0
		return false
	if response.ok and response.data is Dictionary:
		var renewed: Dictionary = response.data
		var renewed_user: Variant = renewed.get("user")
		if renewed_user is Dictionary and renewed_user.get("id") == active_user.get("id") \
			and not String(renewed.get("access_token", "")).is_empty() \
			and not String(renewed.get("refresh_token", "")).is_empty():
			_store_session(renewed)
			lock.stop()
			return true
	if _refresh_rejected(response) and not latest.is_empty() and String(latest.get("refresh_token", "")) == refresh_token:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_session_file()))
		lock.stop()
		_clear_session_state("Sua sessão expirou. Entre com Google novamente.")
		return false
	lock.stop()
	_refresh_retry_at = Time.get_unix_time_from_system() + REFRESH_RETRY_SECONDS
	if _access_token_is_fresh(_session, 0):
		_store_session(_session, false)
		return true
	_clear_session_state("Não foi possível renovar a sessão agora. Tentando novamente em instantes.", true)
	return false

## Keeps a token response (from login or refresh) in memory and on disk, and marks us signed in.
func _store_session(token_response: Dictionary, persist := true) -> void:
	var user_data: Dictionary = token_response.get("user", {})
	if String(state.user.get("id", "")) != String(user_data.get("id", "")):
		state.decks = []
		state.commander_decks = []
		state.grand_commander_decks = []
		state.small_grand_commander_decks = []
		state.deck_stats = []
		state.stats_status = "loading"
	var expires_at := float(token_response.get("expires_at", 0))
	if expires_at <= 0:
		expires_at = Time.get_unix_time_from_system() + float(token_response.get("expires_in", 3600))
	_session = {
		"access_token": String(token_response.get("access_token", "")),
		"refresh_token": String(token_response.get("refresh_token", "")),
		"expires_at": expires_at,
		"user": user_data,
	}
	state.signed_in = true
	state.user = {
		"id": String(user_data.get("id", "")),
		"email": String(user_data.get("email", "")),
		"metadata": user_data.get("user_metadata", {}),
	}
	state.error = ""
	if persist:
		_refresh_retry_at = 0.0
		_save_session_file()
	_publish()

## The file is encrypted with this PC's id, so copying it to another computer does not log in there.
func _session_file_password() -> String:
	var machine_id := OS.get_unique_id()
	return machine_id if not machine_id.is_empty() else "csa-duelo-de-cartas"

func _save_session_file() -> void:
	var temporary := "%s.%d.tmp" % [_session_file(), OS.get_process_id()]
	var file := FileAccess.open_encrypted_with_pass(temporary, FileAccess.WRITE, _session_file_password())
	if file:
		file.store_string(JSON.stringify(_session))
		var write_error := file.get_error()
		file.close()
		if write_error == OK and DirAccess.rename_absolute(temporary, _session_file()) == OK:
			return
		DirAccess.remove_absolute(temporary)
	push_warning("Não foi possível salvar a sessão do UCLA neste dispositivo.")

func _load_session_file() -> Dictionary:
	if not FileAccess.file_exists(_session_file()):
		return {}
	var file := FileAccess.open_encrypted_with_pass(_session_file(), FileAccess.READ, _session_file_password())
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY and parsed.has("refresh_token") else {}

# ---------------------------------------------------------------- profile and decks (Supabase REST)

func refresh_account_data() -> void:
	if not state.signed_in:
		return
	var user_id := String(state.user.get("id", ""))
	if _ucla35_account:
		var generation := _session_generation
		var profile := await _send(HTTPClient.METHOD_GET, "/rest/v1/profiles?select=id,username,display_name&id=eq.%s" % user_id.uri_encode(),
			null, ["Accept: application/vnd.pgrst.object+json"])
		if generation == _session_generation and state.signed_in and String(state.user.get("id", "")) == user_id and profile.ok and profile.data is Dictionary:
			state.profile = profile.data
			_publish()
		return
	var decks_revision := _decks_revision
	var commander_revision := _commander_revision
	var grand_commander_revision := _grand_commander_revision
	var small_grand_commander_revision := _small_grand_commander_revision
	state.stats_status = "loading"
	_publish()
	var profile_response := await _send(HTTPClient.METHOD_GET, "/rest/v1/profiles?select=id,username,display_name",
		null, ["Accept: application/vnd.pgrst.object+json"])
	var decks_response := await _send(HTTPClient.METHOD_GET,
		"/rest/v1/decks?select=id,name,content,created_at,updated_at&order=updated_at.desc")
	var commander_response := await _send(HTTPClient.METHOD_GET,
		"/rest/v1/commander_decks?select=id,name,content,created_at,updated_at&order=updated_at.desc")
	var grand_commander_response := await _send(HTTPClient.METHOD_GET,
		"/rest/v1/grand_commander_decks?select=id,name,content,created_at,updated_at&order=updated_at.desc")
	var small_grand_commander_response := await _send(HTTPClient.METHOD_GET,
		"/rest/v1/small_grand_commander_decks?select=id,name,content,created_at,updated_at&order=updated_at.desc")
	var stats_response := await _send(HTTPClient.METHOD_GET,
		"/rest/v1/deck_match_stats?select=deck_key,games,wins,losses,draws&order=deck_key.asc")
	if not state.signed_in or String(state.user.get("id", "")) != user_id:
		return
	if profile_response.ok:
		state.profile = profile_response.data
	else:
		state.error = profile_response.error
	if decks_response.ok:
		if decks_revision == _decks_revision:
			state.decks = decks_response.data
	else:
		state.error = decks_response.error
	if commander_response.ok and commander_revision == _commander_revision and commander_response.data is Array:
		state.commander_decks = commander_response.data
	if grand_commander_response.ok and grand_commander_revision == _grand_commander_revision and grand_commander_response.data is Array:
		state.grand_commander_decks = grand_commander_response.data
	if small_grand_commander_response.ok and small_grand_commander_revision == _small_grand_commander_revision and small_grand_commander_response.data is Array:
		state.small_grand_commander_decks = small_grand_commander_response.data
	if stats_response.ok:
		state.deck_stats = stats_response.data
		state.stats_status = "ready"
		if String(state.error).begins_with("Não foi possível carregar as estatísticas:"):
			state.error = ""
	else:
		state.deck_stats = []
		state.stats_status = "error"
		state.error = "Não foi possível carregar as estatísticas: " + String(stats_response.error)
	_publish()

## Periodic hub refresh: do not redraw the gallery unless the statistics actually changed.
func refresh_deck_stats() -> void:
	if _ucla35_account or not state.signed_in or _stats_refreshing:
		return
	_stats_refreshing = true
	var user_id := String(state.user.get("id", ""))
	var response := await _send(HTTPClient.METHOD_GET, "/rest/v1/deck_match_stats?select=deck_key,games,wins,losses,draws&order=deck_key.asc")
	_stats_refreshing = false
	if not state.signed_in or String(state.user.get("id", "")) != user_id:
		return
	var before := [state.deck_stats, state.stats_status, state.error]
	if response.ok:
		state.deck_stats = response.data
		state.stats_status = "ready"
		if String(state.error).begins_with("Não foi possível carregar as estatísticas:"):
			state.error = ""
	else:
		state.deck_stats = []
		state.stats_status = "error"
		state.error = "Não foi possível carregar as estatísticas: " + String(response.error)
	if before != [state.deck_stats, state.stats_status, state.error]:
		_publish()

## Every online match of this account, newest first, for the profile screen.
func load_match_history() -> void:
	if not state.signed_in:
		return
	var user_id := String(state.user.get("id", ""))
	state.history_status = "loading"
	_publish()
	var path := "/rest/v1/deck_match_results?select=%s&order=created_at.desc"
	var response := await _send(HTTPClient.METHOD_GET, path % MATCH_HISTORY_COLUMNS)
	if not response.ok: # before the profile migration runs, only the original columns exist
		response = await _send(HTTPClient.METHOD_GET, path % MATCH_HISTORY_BASE_COLUMNS)
	if not state.signed_in or String(state.user.get("id", "")) != user_id:
		return
	state.match_history = response.data if response.ok and response.data is Array else []
	state.history_status = "ready" if response.ok else "error"
	_publish()

func _bump_deck_revision(format: String) -> void:
	if format == DeckDB.XG_COMMANDER_FORMAT:
		_grand_commander_revision += 1
	elif format == DeckDB.GRAND_COMMANDER_FORMAT:
		_small_grand_commander_revision += 1
	elif format == DeckDB.COMMANDER_FORMAT:
		_commander_revision += 1
	else:
		_decks_revision += 1

func _decks_table(format: String) -> String:
	return format + "_decks" if DeckDB.is_commander_format(format) else "decks"

func save_deck(deck_id: String, deck_name: String, content: Dictionary, format := "standard") -> void:
	if not state.signed_in:
		_finish_action("save_deck", {}, "Entre com Google para salvar decks.", format)
		return
	var row := {"name": deck_name, "content": content}
	var user_id := String(state.user.id)
	var table := _decks_table(format)
	var single_row_headers := ["Accept: application/vnd.pgrst.object+json", "Prefer: return=representation"]
	var response: Dictionary
	if deck_id.is_empty():
		row["user_id"] = state.user.id
		response = await _send(HTTPClient.METHOD_POST, "/rest/v1/" + table, row, single_row_headers)
	else:
		response = await _send(HTTPClient.METHOD_PATCH, "/rest/v1/%s?id=eq.%s" % [table, deck_id.uri_encode()], row, single_row_headers)
	if not state.signed_in or String(state.user.get("id", "")) != user_id:
		_finish_action("save_deck", {}, "A conta mudou durante a operação.", format)
		return
	if response.ok and response.data is Dictionary:
		_bump_deck_revision(format)
		var saved_row: Dictionary = response.data
		state[table] = state[table].filter(func(r: Dictionary) -> bool: return r.get("id") != saved_row.get("id"))
		state[table].append(saved_row)
	_finish_action("save_deck", response.data if response.ok else {}, response.error, format)

func delete_deck(deck_id: String, format := "standard") -> void:
	if not state.signed_in:
		_finish_action("delete_deck", {}, "Entre com Google para gerenciar decks.", format)
		return
	var user_id := String(state.user.id)
	var table := _decks_table(format)
	var response := await _send(HTTPClient.METHOD_DELETE, "/rest/v1/%s?id=eq.%s" % [table, deck_id.uri_encode()])
	if not state.signed_in or String(state.user.get("id", "")) != user_id:
		_finish_action("delete_deck", {}, "A conta mudou durante a operação.", format)
		return
	if response.ok:
		_bump_deck_revision(format)
		state[table] = state[table].filter(func(r: Dictionary) -> bool: return r.get("id") != deck_id)
	_finish_action("delete_deck", {"id": deck_id}, response.error, format)

func update_profile(username: String, display_name: String) -> void:
	if not state.signed_in:
		_finish_action("update_profile", {}, "Entre com Google para editar o perfil.")
		return
	var response := await _send(HTTPClient.METHOD_PATCH, "/rest/v1/profiles?id=eq.%s" % String(state.user.id).uri_encode(),
		{"username": username, "display_name": display_name},
		["Accept: application/vnd.pgrst.object+json", "Prefer: return=representation"])
	_finish_action("update_profile", response.data if response.ok else {}, response.error)
	if response.ok:
		await refresh_account_data()

func _finish_action(kind: String, data, error_message: String, format := "standard") -> void:
	var previous_id := int(state.get("action", {}).get("id", 0))
	state.action = {"id": previous_id + 1, "kind": kind, "data": data if data != null else {}, "error": error_message, "format": format}
	if not error_message.is_empty():
		state.error = error_message
	_publish()

# ---------------------------------------------------------------- helpers

## One HTTP call to Supabase. Returns {ok, status, data, error}; status 0 means no connection.
func _send(method: HTTPClient.Method, path: String, body = null, extra_headers: Array = []) -> Dictionary:
	var request := HTTPRequest.new()
	if _ucla35_account or path.begins_with("/auth/v1/token?grant_type=refresh_token"):
		request.timeout = 12.0
	if _ucla35_account:
		request.max_redirects = 0
	add_child(request)
	var headers := PackedStringArray(["apikey: " + publishable_key, "Content-Type: application/json"])
	if _session.has("access_token") and not path.begins_with("/auth/v1/token"):
		headers.append("Authorization: Bearer " + String(_session.access_token))
	for header in extra_headers:
		headers.append(header)
	var body_text := "" if body == null else JSON.stringify(body)
	if request.request(project_url + path, headers, method, body_text) != OK:
		request.queue_free()
		return {"ok": false, "status": 0, "data": null, "error": "Não foi possível falar com o servidor de contas."}
	var result: Array = await request.request_completed
	request.queue_free()
	var status_code := int(result[1])
	var response_text := (result[3] as PackedByteArray).get_string_from_utf8()
	var data = JSON.parse_string(response_text) if not response_text.is_empty() else null
	if result[0] != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "status": 0, "data": null, "error": "Sem conexão com o servidor de contas."}
	if status_code >= 200 and status_code < 300:
		return {"ok": true, "status": status_code, "data": data, "error": ""}
	return {"ok": false, "status": status_code, "data": data, "error": _error_text(data, status_code)}

func _error_text(data, status_code: int) -> String:
	if typeof(data) == TYPE_DICTIONARY:
		for field in ["error_description", "msg", "message", "error"]:
			if data.has(field):
				return String(data[field])
	return "Erro %d no servidor de contas." % status_code

static func _parse_query(query_text: String) -> Dictionary:
	var values := {}
	for pair in query_text.split("&", false):
		var name := pair.get_slice("=", 0).uri_decode()
		var value := pair.substr(pair.find("=") + 1).uri_decode() if pair.contains("=") else ""
		values[name] = value.replace("+", " ")
	return values

## Base64 with URL-safe letters and no padding, as PKCE requires.
func _base64_url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").replace("=", "")

func _publish() -> void:
	state_updated.emit(state.duplicate(true))
