extends CanvasLayer
## Atualização dentro do app (autoload "Updater", sempre o PRIMEIRO da lista).
##
## No Android o app confere no PC (http://<IP do PC>:8071/update.json, o mesmo servidor do APK: tools/serve_apk.js)
## se existe uma versão mais nova.
## Se existir, baixa um pacote .pck com os scripts/dados/imagens novos, guarda em user://update/ e mostra
## um aviso para fechar e abrir de novo. Na abertura seguinte este script carrega o pacote por cima do
## que veio no APK (ProjectSettings.load_resource_pack) ANTES dos outros autoloads, então o jogo já sobe novo.
##
## Quando ainda precisa de APK novo (o pacote não carrega sozinho):
##  - class_name novo/removido ou autoload novo: o pacote traz a "assinatura" das classes; se ela difere da
##    do APK instalado, o app baixa o APK sozinho (progresso no aviso), guarda em Downloads e abre direto o
##    instalador do Android (o usuário só toca em "Atualizar"). Depois de instalado, o arquivo é apagado.
##    Se algo falhar nesse caminho (Android antigo, permissão negada), cai no navegador como antes;
##  - mudanças neste arquivo, no export_presets.cfg (ícone, permissões) ou no Godot.
## Sem class_name aqui de propósito: o nome combinaria com o do autoload.

const UPDATE_DIR := "user://update/"
const STATE_PATH := UPDATE_DIR + "state.cfg"
const UPDATE_PUBLIC_KEY := "res://scripts/net/ucla3_updates_public.pem"
const RECHECK_SECONDS := 120.0
## Se o jogo não ficar de pé por tantos segundos depois de carregar um pacote, ele é descartado na próxima abertura.
const BOOT_OK_SECONDS := 8.0

const APK_MIME := "application/vnd.android.package-archive"
const APK_TEMP := UPDATE_DIR + "ucla_new.apk"
## Se o PC não começar a mandar o APK nesse tempo (servidor da porta 8071 fora do ar, firewall), desiste e avisa.
const APK_CONNECT_SECONDS := 15.0
## Se o pacote não receber nem um byte novo nesse tempo, o download é cancelado e o aviso oferece tentar de novo.
const STALL_SECONDS := 25.0
## Folga de espaço livre além do tamanho do pacote (o pacote novo é gravado antes do antigo ser apagado).
const SPACE_MARGIN := 64 * 1024 * 1024

enum Phase { IDLE, CHECKING, DOWNLOADING, VERIFYING, READY, NEEDS_APK, DOWNLOADING_APK }

var phase: Phase = Phase.IDLE
## Versão e assinatura do que veio dentro do APK (lidas antes de carregar qualquer pacote).
var builtin_version := ""
var builtin_code := 0
var builtin_signature := ""
## Versão do pacote em uso agora ("" = só o APK).
var active_version := ""

var _info: Dictionary = { }
var _last_check_ms := -1000000
var _http: HTTPRequest
var _apk_http: HTTPRequest
var _apk_started_ms := 0
## content:// do APK já copiado para Downloads, à espera do instalador.
var _apk_uri := ""
## O app mandou o jogador aos ajustes liberar a instalação: ao voltar, o instalador abre sozinho.
var _waiting_install_permission := false
var _dl_last_bytes := 0
var _dl_last_progress_ms := 0
var _panel: PanelContainer
var _label: Label
var _button: Button

# ---------------------------------------------------------------- lógica pura (testada em tests/run_tests.gd)

## "0.11" -> 11; "1.2" -> 1002. Compara versões como números.
static func version_code(version: String) -> int:
	var parts := version.strip_edges().split(".")
	var major := int(parts[0]) if parts.size() > 0 else 0
	var minor := int(parts[1]) if parts.size() > 1 else 0
	return major * 1000 + minor

## Resumo das classes globais e dos autoloads: se muda, o pacote não carrega direito por cima deste APK.
static func class_signature() -> String:
	var lines: Array = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		lines.append("class %s=%s" % [entry.get("class", ""), entry.get("path", "")])
	for property: Dictionary in ProjectSettings.get_property_list():
		var name := String(property.get("name", ""))
		if name.begins_with("autoload/"):
			lines.append("%s=%s" % [name, str(ProjectSettings.get_setting(name))])
	lines.sort()
	return "\n".join(lines).sha256_text()

## O que fazer com o update.json do PC: "none" (nada), "download" ou "needs_apk".
static func decide(info: Dictionary, current_code: int, bad_code: int, signature: String) -> String:
	var code := version_code(String(info.get("version", "")))
	if code <= current_code or code == bad_code:
		return "none"
	var remote_signature := String(info.get("classes", ""))
	if remote_signature != "" and remote_signature != signature:
		return "needs_apk"
	if int(info.get("size", 0)) <= 0 or String(info.get("sha256", "")) == "":
		return "none"
	return "download"

# ---------------------------------------------------------------- abertura: carrega o pacote guardado

func _init() -> void:
	builtin_version = str(ProjectSettings.get_setting("application/config/version", "0.0"))
	builtin_code = version_code(builtin_version)
	builtin_signature = class_signature()
	if OS.get_environment("UCLA_UPDATER_DEBUG") != "":
		print("updater: versão ", builtin_version, " assinatura ", builtin_signature)
	if OS.has_feature("android"):
		_load_cached_pack()
		_cleanup_installed_apk()

func _load_cached_pack() -> void:
	var state := ConfigFile.new()
	state.load(STATE_PATH)
	var code := int(state.get_value("update", "code", 0))
	var pack := String(state.get_value("update", "pack", ""))
	if pack == "" or not FileAccess.file_exists(pack):
		return
	if code <= builtin_code:
		_forget_pack(state, false) # um APK novo foi instalado por cima: o pacote velho não vale mais
		return
	if bool(state.get_value("update", "booting", false)):
		# a abertura anterior com este pacote nunca chegou a "tudo certo": ele estraga o jogo, joga fora
		_forget_pack(state, true)
		return
	state.set_value("update", "booting", true)
	state.save(STATE_PATH)
	if ProjectSettings.load_resource_pack(pack, true):
		active_version = str(state.get_value("update", "version", ""))
	else:
		_forget_pack(state, true)

func _forget_pack(state: ConfigFile, bad: bool) -> void:
	var pack := String(state.get_value("update", "pack", ""))
	if bad:
		state.set_value("update", "bad_code", int(state.get_value("update", "code", 0)))
	state.set_value("update", "code", 0)
	state.set_value("update", "version", "")
	state.set_value("update", "pack", "")
	state.set_value("update", "booting", false)
	state.save(STATE_PATH)
	if pack != "":
		DirAccess.remove_absolute(pack)

func _remove_old_packs(keep: String) -> void:
	var dir := DirAccess.open(UPDATE_DIR)
	if dir == null:
		return
	for file in dir.get_files():
		if file.ends_with(".pck") or file.ends_with(".part"):
			if UPDATE_DIR + file != keep:
				dir.remove(file)

# ---------------------------------------------------------------- depois que o jogo subiu

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	_build_banner()
	if not OS.has_feature("android"):
		return
	DirAccess.make_dir_recursive_absolute(UPDATE_DIR)
	_http = HTTPRequest.new()
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)
	_apk_http = HTTPRequest.new()
	_apk_http.request_completed.connect(_on_apk_completed)
	add_child(_apk_http)
	if active_version != "":
		get_tree().create_timer(BOOT_OK_SECONDS).timeout.connect(_boot_ok)
	else:
		_remove_old_packs("")
	get_tree().create_timer(3.0).timeout.connect(check)

func _boot_ok() -> void:
	var state := ConfigFile.new()
	state.load(STATE_PATH)
	state.set_value("update", "booting", false)
	state.save(STATE_PATH)
	_remove_old_packs(String(state.get_value("update", "pack", "")))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		if _waiting_install_permission:
			var activity := _android_activity()
			if activity != null and _has_install_permission(activity):
				_install_apk()
			return
		check()

## O servidor do APK (tools/serve_apk.js, porta 8071) também entrega update.json e update.pck.
func _base_url() -> String:
	return String(ProjectSettings.get_setting("ucla3/updates/base_url", "")).trim_suffix("/") + "/"

## Pergunta ao PC se tem versão nova (no máximo a cada 2 minutos).
func check() -> void:
	if _http == null or phase != Phase.IDLE:
		return
	if Time.get_ticks_msec() - _last_check_ms < int(RECHECK_SECONDS * 1000.0):
		return
	_last_check_ms = Time.get_ticks_msec()
	_http.download_file = ""
	_http.timeout = 10.0
	if _http.request(_base_url() + "update.json") == OK:
		phase = Phase.CHECKING

func _current_code() -> int:
	var state := ConfigFile.new()
	state.load(STATE_PATH)
	var installed := int(state.get_value("update", "code", 0)) if String(state.get_value("update", "pack", "")) != "" else 0
	return maxi(builtin_code, installed)

func _verified_manifest(body: PackedByteArray) -> Dictionary:
	var envelope: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not envelope is Dictionary:
		return {}
	var payload := Marshalls.base64_to_raw(String(envelope.get("payload", "")))
	var signature := Marshalls.base64_to_raw(String(envelope.get("signature", "")))
	var key := CryptoKey.new()
	if payload.is_empty() or signature.is_empty() or key.load(UPDATE_PUBLIC_KEY, true) != OK:
		return {}
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(payload)
	if not Crypto.new().verify(HashingContext.HASH_SHA256, hash.finish(), signature, key):
		return {}
	var info: Variant = JSON.parse_string(payload.get_string_from_utf8())
	if not info is Dictionary or String(info.get("package", "")) != "com.csa.ucla3":
		return {}
	return info

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if phase == Phase.CHECKING:
		phase = Phase.IDLE
		if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
			return
		_info = _verified_manifest(body)
		if _info.is_empty():
			return
		if version_code(String(_info.get("minimum_apk", ""))) > builtin_code and version_code(String(_info.get("version", ""))) > builtin_code:
			phase = Phase.NEEDS_APK
			_start_apk_download()
			return
		var state := ConfigFile.new()
		state.load(STATE_PATH)
		match decide(_info, _current_code(), int(state.get_value("update", "bad_code", 0)), builtin_signature):
			"download":
				_start_download()
			"needs_apk":
				phase = Phase.NEEDS_APK
				_start_apk_download() # baixa sozinho, sem esperar toque
	elif phase == Phase.DOWNLOADING:
		_finish_download(result, response_code)

func _pack_path_for(version: String) -> String:
	return UPDATE_DIR + "ucla_update_%d.pck" % version_code(version)

## Pacote guardado pela última atualização ("" = nenhum): é o único arquivo que não pode ser apagado antes de baixar.
func _stored_pack() -> String:
	var state := ConfigFile.new()
	state.load(STATE_PATH)
	return String(state.get_value("update", "pack", ""))

func _start_download() -> void:
	if phase == Phase.DOWNLOADING or phase == Phase.VERIFYING:
		return
	var part := UPDATE_DIR + "download.part"
	# pacotes e restos de download antigos ocupam ~180 MB cada: sai tudo, menos o que está guardado
	_remove_old_packs(_stored_pack())
	DirAccess.remove_absolute(part)
	var needed := int(_info.get("size", 0)) + SPACE_MARGIN
	var dir := DirAccess.open(UPDATE_DIR)
	var free := dir.get_space_left() if dir != null else -1
	if free >= 0 and free < needed:
		_download_failed("Sem espaço no celular: libere ~%d MB e tente de novo." % ceili(float(needed - free) / 1048576.0))
		return
	_http.download_file = part
	_http.timeout = 0.0
	var started := _http.request(_base_url() + "update.pck")
	if started != OK:
		_download_failed("Não consegui iniciar o download (erro %d). O PC está ligado e na mesma rede?" % started)
		return
	phase = Phase.DOWNLOADING
	_dl_last_bytes = 0
	_dl_last_progress_ms = Time.get_ticks_msec()
	set_process(true)
	_show_banner("Baixando atualização %s…" % String(_info.get("version", "")), "", Callable())

func _download_failed(text: String) -> void:
	phase = Phase.IDLE
	set_process(false)
	_show_banner(text, "TENTAR DE NOVO", _start_download)

func _process(_delta: float) -> void:
	if phase == Phase.DOWNLOADING_APK:
		var apk_total := _apk_http.get_body_size()
		if apk_total <= 0 and Time.get_ticks_msec() - _apk_started_ms > int(APK_CONNECT_SECONDS * 1000.0):
			_apk_http.cancel_request()
			DirAccess.remove_absolute(APK_TEMP)
			phase = Phase.NEEDS_APK
			set_process(false)
			_show_banner("O PC não respondeu. Rode gerar_apk.bat ou atualizar_app.bat nele (servidor da porta 8071) e tente de novo.", "TENTAR DE NOVO", _start_apk_download)
			return
		if apk_total > 0:
			var apk_percent := clampi(int(100.0 * float(_apk_http.get_downloaded_bytes()) / float(apk_total)), 0, 99)
			_label.text = "Baixando o app novo… %d%%" % apk_percent
		return
	if phase != Phase.DOWNLOADING:
		set_process(false)
		return
	var total := maxi(int(_info.get("size", 0)), 1)
	var downloaded := _http.get_downloaded_bytes()
	var percent := clampi(int(100.0 * float(downloaded) / float(total)), 0, 99)
	var now := Time.get_ticks_msec()
	if downloaded != _dl_last_bytes:
		_dl_last_bytes = downloaded
		_dl_last_progress_ms = now
	elif now - _dl_last_progress_ms > int(STALL_SECONDS * 1000.0):
		_http.cancel_request()
		DirAccess.remove_absolute(UPDATE_DIR + "download.part")
		_download_failed("A conexão travou em %d%%. Confira o Wi-Fi e tente de novo." % percent)
		return
	_label.text = "Baixando atualização %s… %d%%" % [String(_info.get("version", "")), percent]

func _finish_download(result: int, response_code: int) -> void:
	var part := UPDATE_DIR + "download.part"
	set_process(false)
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not FileAccess.file_exists(part):
		DirAccess.remove_absolute(part)
		var why := "sem espaço no celular?" if result == HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR else "o PC está ligado?"
		_download_failed("O download falhou (%d/%d): %s" % [result, response_code, why])
		return
	# o sha256 de ~180 MB trava a tela por alguns segundos: avisa antes, para não parecer que parou
	phase = Phase.VERIFYING
	_show_banner("Conferindo o arquivo…", "", Callable())
	await get_tree().process_frame
	await get_tree().process_frame
	var file := FileAccess.open(part, FileAccess.READ)
	var got_size := file.get_length() if file != null else -1
	file = null
	var expected_size := int(_info.get("size", 0))
	if got_size != expected_size:
		DirAccess.remove_absolute(part)
		_download_failed("Arquivo incompleto (%d de %d bytes). Tente de novo." % [got_size, expected_size])
		return
	if FileAccess.get_sha256(part) != String(_info.get("sha256", "")):
		DirAccess.remove_absolute(part)
		_download_failed("O arquivo baixado não confere (sha256). Tente de novo.")
		return
	var version := String(_info.get("version", ""))
	var pack := _pack_path_for(version)
	# nome novo por versão: o pacote em uso fica intacto (o jogo lê dele enquanto roda)
	if DirAccess.rename_absolute(part, pack) != OK:
		DirAccess.remove_absolute(part)
		_download_failed("Não consegui guardar o pacote baixado. Tente de novo.")
		return
	var state := ConfigFile.new()
	state.load(STATE_PATH)
	state.set_value("update", "code", version_code(version))
	state.set_value("update", "version", version)
	state.set_value("update", "pack", pack)
	state.set_value("update", "booting", false)
	state.save(STATE_PATH)
	phase = Phase.READY
	_show_banner("Atualização %s pronta. Feche o app e abra de novo." % version, "FECHAR APP", _quit_app)

func _quit_app() -> void:
	get_tree().quit()

func _apk_url() -> String:
	return _base_url() + "ucla3.apk"

func _open_apk_page() -> void:
	OS.shell_open(_apk_url())

# ---------------------------------------------------------------- APK novo: baixa e abre o instalador do Android

func _android_activity() -> Object:
	if not Engine.has_singleton("AndroidRuntime"):
		return null
	return Engine.get_singleton("AndroidRuntime").getActivity()

## Começa sozinho quando o PC avisa que precisa de APK novo. A permissão de instalar só é pedida no fim,
## com o arquivo já baixado.
func _start_apk_download() -> void:
	if phase == Phase.DOWNLOADING_APK or _apk_http == null:
		return
	_waiting_install_permission = false
	DirAccess.remove_absolute(APK_TEMP)
	_apk_http.download_file = APK_TEMP
	_apk_http.timeout = 0.0
	var started := _apk_http.request(_apk_url())
	if started != OK:
		phase = Phase.NEEDS_APK
		_show_banner("Não consegui iniciar o download do app novo (erro %d). O PC está ligado e na mesma rede?" % started, "TENTAR DE NOVO", _start_apk_download)
		return
	phase = Phase.DOWNLOADING_APK
	_apk_started_ms = Time.get_ticks_msec()
	set_process(true)
	_show_banner("Baixando o app novo %s…" % String(_info.get("version", "")), "", Callable())

func _on_apk_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if phase != Phase.DOWNLOADING_APK:
		return
	phase = Phase.NEEDS_APK
	set_process(false)
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not FileAccess.file_exists(APK_TEMP):
		DirAccess.remove_absolute(APK_TEMP)
		_show_banner("O download do app novo falhou (%d/%d). O PC está ligado e na mesma rede?" % [result, response_code], "TENTAR DE NOVO", _start_apk_download)
		return
	# aviso de reserva antes das chamadas ao Android: se alguma delas quebrar no meio, o aviso não fica parado
	var expected_hash := String(_info.get("apk_sha256", ""))
	if expected_hash.is_empty() or FileAccess.get_sha256(APK_TEMP) != expected_hash:
		DirAccess.remove_absolute(APK_TEMP)
		_show_banner("O APK baixado não corresponde à atualização assinada.", "TENTAR DE NOVO", _start_apk_download)
		return
	_show_banner("Não deu para instalar por dentro. Baixe pelo navegador.", "ABRIR NAVEGADOR", _open_apk_page)
	var apk_uri := _copy_apk_to_downloads()
	DirAccess.remove_absolute(APK_TEMP)
	if apk_uri == "":
		return
	_apk_uri = apk_uri
	var state := ConfigFile.new()
	state.load(STATE_PATH)
	state.set_value("apk", "uri", apk_uri)
	state.set_value("apk", "code", version_code(String(_info.get("version", ""))))
	state.save(STATE_PATH)
	_install_apk()

## Abre o instalador do Android. Sem a permissão "instalar apps desconhecidos" (só na primeira vez), abre a
## tela dos ajustes; quando o jogador volta ao app, o instalador abre sozinho.
func _install_apk() -> void:
	var activity := _android_activity()
	if activity == null or _apk_uri == "":
		_show_banner("Não deu para instalar por dentro. Baixe pelo navegador.", "ABRIR NAVEGADOR", _open_apk_page)
		return
	if not _has_install_permission(activity):
		_waiting_install_permission = true
		_show_banner("Permita instalar apps do UCLA 3 nos ajustes e volte: a instalação abre sozinha.", "INSTALAR", _install_apk)
		_open_install_settings(activity)
		return
	_waiting_install_permission = false
	if not _launch_installer(_apk_uri):
		_show_banner("Não deu para instalar por dentro. Baixe pelo navegador.", "ABRIR NAVEGADOR", _open_apk_page)
		return
	_show_banner("Toque em \"Atualizar\" na tela do Android.", "ABRIR DE NOVO", _install_apk)

func _has_install_permission(activity: Object) -> bool:
	var package_manager: Object = activity.getPackageManager()
	return package_manager != null and bool(package_manager.canRequestPackageInstalls())

func _open_install_settings(activity: Object) -> void:
	var intent_class: Object = JavaClassWrapper.wrap("android.content.Intent")
	var uri_class: Object = JavaClassWrapper.wrap("android.net.Uri")
	var intent: Object = intent_class.call("new", "android.settings.MANAGE_UNKNOWN_APP_SOURCES", uri_class.parse("package:" + String(activity.getPackageName())))
	if intent != null:
		intent.addFlags(0x10000000)
		activity.startActivity(intent)

## Copia o APK baixado para a pasta Downloads via MediaStore (o app é o dono do arquivo, sem pedir
## permissão de armazenamento; Android 10+). Devolve o content:// do arquivo, ou "" se falhar.
func _copy_apk_to_downloads() -> String:
	var activity := _android_activity()
	var resolver: Object = activity.getContentResolver() if activity != null else null
	if resolver == null:
		return ""
	var uri_class: Object = JavaClassWrapper.wrap("android.net.Uri")
	var values_class: Object = JavaClassWrapper.wrap("android.content.ContentValues")
	var collection: Object = uri_class.parse("content://media/external/downloads")
	var values: Object = values_class.call("new")
	if values == null or collection == null:
		return ""
	values.put("_display_name", "ucla3-update.apk")
	values.put("mime_type", APK_MIME)
	var target: Object = resolver.insert(collection, values)
	if target == null:
		return ""
	var out: Object = resolver.openOutputStream(target)
	var source := FileAccess.open(APK_TEMP, FileAccess.READ)
	if out == null or source == null:
		return ""
	while not source.eof_reached():
		var chunk := source.get_buffer(1048576)
		if chunk.size() > 0:
			out.write(chunk)
	out.close()
	return String(target.toString())

func _launch_installer(apk_uri: String) -> bool:
	var activity := _android_activity()
	if activity == null:
		return false
	var intent_class: Object = JavaClassWrapper.wrap("android.content.Intent")
	var uri_class: Object = JavaClassWrapper.wrap("android.net.Uri")
	var intent: Object = intent_class.call("new", "android.intent.action.VIEW")
	if intent == null:
		return false
	intent.setDataAndType(uri_class.parse(apk_uri), APK_MIME)
	intent.addFlags(1 | 0x10000000) # ler a URI + nova tarefa
	activity.startActivity(intent)
	return true

## Depois que o APK novo foi instalado (a versão embutida alcançou a baixada), apaga o arquivo de Downloads.
func _cleanup_installed_apk() -> void:
	var state := ConfigFile.new()
	state.load(STATE_PATH)
	var apk_uri := String(state.get_value("apk", "uri", ""))
	if apk_uri == "" or builtin_code < int(state.get_value("apk", "code", 0)):
		return
	var activity := _android_activity()
	var resolver: Object = activity.getContentResolver() if activity != null else null
	if resolver != null:
		resolver.delete(JavaClassWrapper.wrap("android.net.Uri").parse(apk_uri), null, null)
	state.erase_section("apk")
	state.save(STATE_PATH)

# ---------------------------------------------------------------- aviso no topo da tela

func _build_banner() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.12, 0.95)
	style.border_color = Color(0.85, 0.7, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", style)
	column.add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_panel.add_child(row)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 24)
	row.add_child(_label)
	_button = Button.new()
	_button.add_theme_font_size_override("font_size", 24)
	row.add_child(_button)
	var close := Button.new()
	close.text = "X"
	close.add_theme_font_size_override("font_size", 24)
	close.pressed.connect(func() -> void: _panel.visible = false)
	row.add_child(close)

func _show_banner(text: String, button_text: String, action: Callable) -> void:
	_label.text = text
	_button.visible = button_text != ""
	_button.text = button_text
	for connection in _button.pressed.get_connections():
		_button.pressed.disconnect(connection["callable"])
	if action.is_valid():
		_button.pressed.connect(action)
	_panel.visible = true
