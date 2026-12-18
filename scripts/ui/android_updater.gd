extends Control
## Android sideload UI: one app-private APK, no browser and no installation without
## Android's own confirmation. Android also enforces the installed package's signature.

const APK := "user://ucla_update.apk"
const PART := "user://ucla_update.part"
const RECORD := "user://ucla_update.json"
const PACKAGE := "com.csa.ucla35"
const UPDATE_HOST := "192.168.0.200"
const UPDATE_PORT := 8071
const DOWNLOAD_PATH := "/ucla35.apk"
const MAX_APK_BYTES := 805306368
const MIME := "application/vnd.android.package-archive"
const METADATA_TIMEOUT := 10.0
const STALL_SECONDS := 30.0

var _host
var _base := ""
var _stage := ""
var _request: HTTPRequest
var _progress: ProgressBar
var _status: Label
var _primary: Button
var _back: Button
var _ticker: Timer
var _hash_thread := Thread.new()
var _release: Dictionary = {}
var _last_bytes := 0
var _last_byte_ms := 0

static func _running_code() -> int:
	var explicit_code := int(ProjectSettings.get_setting("application/config/ucla35_android_version_code", 0))
	if explicit_code > 0:
		return explicit_code
	var version := String(ProjectSettings.get_setting("application/config/version", ""))
	return _version_code(version)

static func _version_code(version: String) -> int:
	var pieces := version.split(".")
	if pieces.size() != 2 or not pieces[0].is_valid_int() or not pieces[1].is_valid_int():
		return 0
	var major := int(pieces[0])
	var minor := int(pieces[1])
	if major < 0 or major > 1000 or minor < 0 or minor > 99 or version != "%d.%d" % [major, minor]:
		return 0
	return major * 100 + minor

static func _read_record() -> Dictionary:
	if not FileAccess.file_exists(RECORD):
		return {}
	return validated_manifest(JSON.parse_string(FileAccess.get_file_as_string(RECORD)))

static func _length(file_path: String) -> int:
	var file := FileAccess.open(file_path, FileAccess.READ)
	return file.get_length() if file != null else -1

static func _remove(file_path: String) -> void:
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))

static func prune_cache() -> void:
	_remove(PART)
	var record := _read_record()
	if int(record.get("version_code", 0)) <= _running_code() or _length(APK) != int(record.get("bytes", 0)):
		_remove(APK)
		_remove(RECORD)

static func validated_manifest(raw: Variant) -> Dictionary:
	if not raw is Dictionary or raw.get("package") != PACKAGE:
		return {}
	var code: Variant = raw.get("version_code")
	var bytes: Variant = raw.get("bytes")
	if not (code is int or code is float) or not (bytes is int or bytes is float):
		return {}
	if code < 1 or code > 100000 or floorf(code) != code or bytes < 1 or bytes > MAX_APK_BYTES or floorf(bytes) != bytes:
		return {}
	if not raw.get("version") is String or not raw.get("sha256") is String:
		return {}
	var version: String = raw.version
	if _version_code(version) != int(code):
		return {}
	var digest := String(raw.sha256).to_lower()
	if digest.length() != 64:
		return {}
	for digit in digest:
		if not "0123456789abcdef".contains(digit):
			return {}
	var record := {"package": PACKAGE, "version_code": int(code), "version": version, "bytes": int(bytes), "sha256": digest}
	if raw.has("display_version"):
		if not raw.display_version is String:
			return {}
		var label := String(raw.display_version)
		if label.length() > 7 or _version_code(label) <= 0:
			return {}
		record["display_version"] = label
	return record

static func display_version(record: Dictionary) -> String:
	return String(record.get("display_version", record.get("version", "")))

func open(host_node, endpoint := "") -> void:
	_host = host_node
	_base = endpoint if endpoint != "" else _server_base()
	size = Vector2(_host.stage_w, _host.STAGE_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100

	var veil := ColorRect.new()
	veil.color = Color(0.025, 0.029, 0.05, 0.84)
	veil.size = size
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	var panel := PanelContainer.new()
	panel.position = size * 0.5 - Vector2(365, 180)
	panel.custom_minimum_size = Vector2(730, 360)
	panel.add_theme_stylebox_override("panel", UITheme.box(Color("#131421"), 20, UITheme.GOLD.darkened(0.2), 2))
	add_child(panel)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 32)
	panel.add_child(pad)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	pad.add_child(column)
	column.add_child(_host.make_label("ATUALIZAÇÃO DO UCLA 3.5", 38, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	_status = _host.make_label("", 23, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "body")
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(0, 72)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(_status)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size = Vector2(0, 20)
	_progress.show_percentage = false
	column.add_child(_progress)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	_back = _host.make_button("FECHAR", _close)
	_back.custom_minimum_size = Vector2(174, 54)
	row.add_child(_back)
	_primary = _host.make_button("", _act, true)
	_primary.custom_minimum_size = Vector2(340, 54)
	row.add_child(_primary)
	_ticker = Timer.new()
	_ticker.wait_time = 0.2
	_ticker.timeout.connect(_tick)
	add_child(_ticker)
	_check.call_deferred()

func _server_base() -> String:
	# Updates come from the dedicated LAN server, regardless of matchmaking settings.
	return "http://%s:%d" % [UPDATE_HOST, UPDATE_PORT]

func _show_state(stage: String, detail: String, primary := "", close := "FECHAR", can_close := true) -> void:
	_stage = stage
	_status.text = detail
	_primary.visible = not primary.is_empty()
	_primary.text = primary
	_back.text = close
	_back.disabled = not can_close
	_progress.visible = stage == "downloading"

func _new_request(timeout: float, limit: int, output := "") -> HTTPRequest:
	_cancel_request()
	_request = HTTPRequest.new()
	_request.use_threads = true
	_request.timeout = timeout
	_request.max_redirects = 0
	_request.accept_gzip = false
	_request.body_size_limit = limit
	_request.download_file = output
	add_child(_request)
	return _request

func _cancel_request() -> void:
	if is_instance_valid(_request):
		_request.cancel_request()
		_request.queue_free()
	_request = null

func _offline(detail: String) -> void:
	var cached := _read_record()
	if int(cached.get("version_code", 0)) > _running_code() and _length(APK) == int(cached.get("bytes", 0)):
		_release = cached
		_show_state("ready", "A versão %s que você já baixou está pronta. O Android vai pedir sua confirmação." % display_version(cached), "ABRIR INSTALADOR")
	else:
		_show_state("retry", detail, "TENTAR DE NOVO")

func _check() -> void:
	_show_state("checking", "Consultando a versão no PC…")
	if _base.is_empty():
		_offline("O endereço do PC é inválido. Confira em Online > Servidor.")
		return
	var req := _new_request(METADATA_TIMEOUT, 4096)
	req.request_completed.connect(_manifest_received)
	if req.request(_base + "/update.json", PackedStringArray(["Cache-Control: no-cache"])) != OK:
		_offline("Não consegui consultar o PC. Confira o Wi-Fi e o servidor de atualização.")

func _manifest_received(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _stage != "checking":
		return
	_cancel_request()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_offline("O PC não respondeu com uma atualização. Confira se os dois estão no mesmo Wi-Fi e se o servidor de APK está ligado.")
		return
	_release = validated_manifest(JSON.parse_string(body.get_string_from_utf8()))
	if _release.is_empty():
		_offline("O PC respondeu, mas não enviou dados de atualização válidos.")
		return
	if int(_release.version_code) <= _running_code():
		_show_state("current", "Você já tem a versão mais recente disponível no PC.")
		return
	if _read_record() == _release and _length(APK) == int(_release.bytes):
		_show_state("ready", "A versão %s está pronta. Seus decks e configurações ficam no aparelho." % display_version(_release), "ABRIR INSTALADOR")
		return
	_show_state("available", "Versão %s disponível · %.0f MB\nO arquivo fica no app, não na sua pasta Downloads." % [display_version(_release), float(_release.bytes) / 1000000.0], "BAIXAR E INSTALAR")

func _act() -> void:
	match _stage:
		"retry": _check()
		"available", "download_retry": _download()
		"ready", "install_open": _install()
		"permission": _open_permission_settings()

func _download() -> void:
	_remove(PART)
	_remove(APK)
	_remove(RECORD)
	var storage := DirAccess.open("user://")
	if storage != null:
		var space := storage.get_space_left()
		if space > 0 and space < int(_release.bytes) + 33554432:
			_show_state("download_retry", "Não há espaço livre para baixar a atualização. Libere espaço e tente novamente.", "TENTAR DE NOVO")
			return
	_last_bytes = 0
	_last_byte_ms = Time.get_ticks_msec()
	_progress.max_value = int(_release.bytes)
	_progress.value = 0
	_show_state("downloading", "Iniciando o download da versão %s…" % display_version(_release), "", "CANCELAR")
	var req := _new_request(1800.0, int(_release.bytes), PART)
	req.request_completed.connect(_apk_received)
	if req.request(_base + DOWNLOAD_PATH + "?sha256=" + String(_release.sha256)) != OK:
		_download_error("Não consegui iniciar o download.")
		return
	_ticker.start()

func _download_error(detail: String) -> void:
	_cancel_request()
	_ticker.stop()
	_remove(PART)
	_show_state("download_retry", detail, "TENTAR DE NOVO")

func _apk_received(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if _stage != "downloading":
		return
	_cancel_request()
	if code == 409:
		_remove(PART)
		_ticker.stop()
		_show_state("retry", "O PC publicou outra versão durante a preparação. Consulte de novo.", "VER NOVA VERSÃO")
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or _length(PART) != int(_release.bytes):
		_download_error("O download não terminou. Confira o Wi-Fi e o espaço livre antes de tentar de novo.")
		return
	_show_state("verifying", "Verificando a integridade do arquivo…", "", "AGUARDE", false)
	if _hash_thread.start(_digest_partial) != OK:
		_download_error("Não consegui verificar o arquivo recebido.")

func _digest_partial() -> String:
	return FileAccess.get_sha256(PART)

func _tick() -> void:
	if _stage in ["permission", "opening"]:
		_poll_android_install()
		return
	if _stage == "downloading" and is_instance_valid(_request):
		var count := _request.get_downloaded_bytes()
		if count != _last_bytes:
			_last_bytes = count
			_last_byte_ms = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - _last_byte_ms > int(STALL_SECONDS * 1000.0):
			_download_error("O download parou de receber dados. Confira se o PC está ligado e tente de novo.")
			return
		_progress.value = count
		_status.text = "Baixando %s · %d%%\n%.1f de %.1f MB" % [display_version(_release), int(100.0 * count / _progress.max_value), count / 1000000.0, _progress.max_value / 1000000.0]
	elif _stage == "verifying" and _hash_thread.is_started() and not _hash_thread.is_alive():
		_ticker.stop()
		if String(_hash_thread.wait_to_finish()).to_lower() != String(_release.sha256):
			_download_error("O arquivo não passou na verificação de integridade. Nada foi instalado.")
			return
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(PART), ProjectSettings.globalize_path(APK)) != OK:
			_download_error("Não consegui salvar a atualização. Confira o espaço livre.")
			return
		var file := FileAccess.open(RECORD, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_release))
			file.close()
		_show_state("ready", "Versão %s pronta. Confirme a instalação na tela do Android." % display_version(_release), "ABRIR INSTALADOR")

		if OS.has_feature("android"):
			_install()

func _android_bridge() -> Object:
	if not Engine.has_singleton("UclaUpdater"):
		return null
	return Engine.get_singleton("UclaUpdater")

func _open_permission_settings() -> void:
	var bridge := _android_bridge()
	if bridge == null:
		_show_state("permission", "Esta versão não tem o instalador nativo do UCLA 3.5.", "TENTAR NOVAMENTE")
		return
	bridge.openInstallSettings()
	_ticker.start()

func _install() -> void:
	var bridge := _android_bridge()
	if bridge == null:
		_show_state("ready", "Esta versão não tem o instalador nativo do UCLA 3.5. O download continua salvo.", "TENTAR NOVAMENTE")
		return
	if _length(APK) != int(_release.bytes) or int(_release.version_code) <= _running_code():
		_show_state("retry", "O arquivo não está mais pronto. Verifique a atualização novamente.", "VERIFICAR")
		return
	if not bridge.hasInstallPermission():
		_show_state("permission", "O Android pede permissão uma vez para o UCLA 3.5 instalar a própria atualização. Abra as Configurações, permita para o UCLA 3.5 e volte.", "ABRIR CONFIGURAÇÕES")
		return
	_show_state("opening", "Validando o pacote com o Android e abrindo o instalador…", "", "AGUARDE", false)
	_last_byte_ms = Time.get_ticks_msec()
	bridge.requestInstall(ProjectSettings.globalize_path(APK), int(_release.version_code))
	_ticker.start()

func _poll_android_install() -> void:
	var bridge := _android_bridge()
	if bridge == null:
		_ticker.stop()
		_show_state("ready", "O instalador nativo não está disponível.", "TENTAR NOVAMENTE")
		return
	var result: String = bridge.getInstallStatus()
	if _stage == "permission":
		if bridge.hasInstallPermission():
			_ticker.stop()
			_show_state("ready", "Permissão liberada. Abra o instalador para concluir a atualização.", "ABRIR INSTALADOR")
		elif result == "settings_failed":
			_ticker.stop()
			_show_state("permission", "Não consegui abrir as Configurações. Em Instalar apps desconhecidos, permita apenas para o UCLA 3.5.", "ABRIR CONFIGURAÇÕES")
		return
	if result == "checking" and Time.get_ticks_msec() - _last_byte_ms <= 30000:
		return
	_ticker.stop()
	match result:
		"launched":
			_show_state("install_open", "Confirme a atualização na tela do Android. Se fechar o instalador, você pode reabri-lo sem baixar.", "REABRIR INSTALADOR")
		"permission":
			_show_state("permission", "O Android ainda não permite que o UCLA 3.5 instale a atualização.", "ABRIR CONFIGURAÇÕES")
		"signature":
			_show_state("ready", "A assinatura não bate com o UCLA 3.5 instalado. Nada foi instalado.", "TENTAR NOVAMENTE")
		"archive":
			_remove(APK)
			_remove(RECORD)
			_show_state("retry", "O arquivo não é a versão esperada do UCLA 3.5. Nada foi instalado.", "VERIFICAR DE NOVO")
		"provider", "private_file":
			_show_state("ready", "O Android não conseguiu abrir o arquivo privado. O download continua salvo.", "TENTAR NOVAMENTE")
		"no_installer":
			_show_state("ready", "O Android não encontrou um instalador de pacotes disponível.", "TENTAR NOVAMENTE")
		_:
			_show_state("ready", "Não consegui abrir o instalador (%s). O download continua salvo." % result, "TENTAR NOVAMENTE")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _stage in ["permission", "opening"]:
		_poll_android_install()

func _close() -> void:
	queue_free()

func _exit_tree() -> void:
	if is_instance_valid(_request):
		_request.cancel_request()
	if _hash_thread.is_started():
		_hash_thread.wait_to_finish()
	_remove(PART)
