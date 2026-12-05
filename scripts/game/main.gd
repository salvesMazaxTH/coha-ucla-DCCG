extends Control

signal discard_choice_completed

const AimArrowScript := preload("res://scripts/ui/aim_arrow.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const ManaOrb := preload("res://scripts/ui/mana_orb.gd")
const Rules := preload("res://scripts/game/game_rules.gd")
const CardOverlay := preload("res://scripts/ui/card_overlay.gd")
const OptionalEffectPrompt := preload("res://scripts/ui/optional_effect_prompt.gd")
const PlannedTargetLink := preload("res://scripts/ui/planned_target_link.gd")
const DecklistView := preload("res://scripts/ui/decklist_view.gd")
const ArtBanner := preload("res://scripts/ui/art_banner.gd")
const DeckBuilder := preload("res://scripts/ui/deck_builder.gd")
const DrawFlight := preload("res://scripts/ui/draw_flight.gd")
const EffectShot := preload("res://scripts/ui/effect_shot.gd")
const SummonBurst := preload("res://scripts/ui/summon_burst.gd")
const CardFace := preload("res://scripts/ui/card_face.gd")
const RapidezSparksOverlay := preload("res://scripts/ui/rapidez_sparks_overlay.gd")
const CardView := preload("res://scripts/game/field_card_view.gd")
const PowerDamageBadge := preload("res://scripts/game/power_damage_badge.gd")
const CombatReadinessBadge := preload("res://scripts/game/combat_readiness_badge.gd")
const FlightToggleButton := preload("res://scripts/game/flight_toggle_button.gd")
const EngineScript := preload("res://scripts/game/game_engine.gd")
const OnlineClient := preload("res://scripts/net/online_client.gd")
const OnlineLobby := preload("res://scripts/ui/online_lobby.gd")
const RemoteEngine := preload("res://scripts/net/remote_engine.gd")
const CardCatalog := preload("res://scripts/game/card_catalog.gd")
const SpellDropZone := preload("res://scripts/game/spell_drop_zone.gd")
const LocationFurniture := preload("res://scripts/game/location_furniture.gd")
const PileView := preload("res://scripts/game/pile_view.gd")
const PlayerHud := preload("res://scripts/game/player_hud.gd")
const InitiativeMarker := preload("res://scripts/game/initiative_marker.gd")
const HandLimitWarning := preload("res://scripts/ui/hand_limit_warning.gd")
const ConfirmDialog := preload("res://scripts/ui/confirm_dialog.gd")
const DeckStoreScript := preload("res://scripts/net/deck_store.gd")
const ArtFadeShader := preload("res://scripts/ui/shaders/art_fade.gdshader")
const TableShader := preload("res://scripts/ui/shaders/table.gdshader")
const FreshUnitShader := preload("res://scripts/ui/shaders/fresh_unit.gdshader")
const DissolveShader := preload("res://scripts/ui/shaders/dissolve.gdshader")
const DamageFlashShader := preload("res://scripts/ui/shaders/damage_flash.gdshader")
const HealSound := preload("res://assets/sfx/heal.wav")
const StackDock := preload("res://scripts/ui/stack_dock.gd")
const ChroniclePanel := preload("res://scripts/ui/chronicle_panel.gd")
const ChronicleLog := preload("res://scripts/ui/chronicle_log.gd")
const ChronicleArt := preload("res://scripts/ui/chronicle_art.gd")

const ROOTS_DECK_PATH := "res://data/decks/prebuilt/raizes_do_trovao.json"
const ASHES_DECK_PATH := "res://data/decks/prebuilt/cinzas_e_sangue.json"

var combat_huds: Dictionary = {}
var opening_hand_pending := false
var combat_animating := false:
	set(value):
		combat_animating = value
		_refresh_confirm_lock()
## True from the confirmed commit until the whole turn replay finishes, so the
## confirm button stays locked even in the gaps between animation steps.
var turn_resolving := false:
	set(value):
		turn_resolving = value
		_refresh_confirm_lock()
var confirm_button: Button
var combat_visual_snapshot: Dictionary = {}
## Voo: last air state drawn for each creature uid, so a rebuilt view eases into a new state.
var _flight_drawn: Dictionary = {}

var game_engine: RefCounted
var online_client: Node
var online_mode := false
var online_in_match := false
var online_deck_selection := false
var online_request_pending := false
var online_packets: Array[Dictionary] = []
var online_draining := false
## The marble shader is intentionally static. Keep one low-resolution render target alive
## for the match instead of evaluating its layered noise across the whole screen every frame.
var table_background_viewport: SubViewport
var table_background_rect: ColorRect
var table_background_material: ShaderMaterial
var table_background_texture: TextureRect
var _table_background_baked_size := Vector2i.ZERO
var _table_background_baked_aspect := -1.0
var _table_background_is_mobile := false
var _table_background_has_baked := false
var card_catalog: Dictionary = {}
var deck_catalog: Dictionary = {}
var deck_store: Node
var supabase_auth: Node
var auth_entry_mode := false
var last_auth_signed_in := false
var deck_hub_visible := false
var account_button: Button
var auth_status_label: Label
var google_logo_texture: Texture2D
var selected_deck_id := ""
var ai_deck_id := ""
var choosing_ai_deck := false
var hub_first_choice := -1
var hub_collapsed := {}
var hub_scroll_position := 0
var target_arrow: Control
var plan_links: Control ## persistent tether from each targeted Pilha card to its target
var plan_stack_views: Dictionary = {} ## plan index -> Pilha card view (rebuilt every render)
var plan_stack_scroll: Control
var plan_links_pending := false
## Dock Pilha/Crônica. A Crônica é persistente (sobrevive às reconstruções da tela); a vista é automática
## (Pilha quando há ações planejadas, Crônica caso contrário) até o jogador escolher uma aba.
var chronicle_log := ChronicleLog.new()
var chronicle_panel: Control
var stack_dock: Control
var dock_view_override := -1 ## -1 = automático; senão StackDock.VIEW_*
var dock_drawn_view := -1 ## vista efetiva da renderização anterior, para animar só quando muda
var dock_plan_count := 0
var plan_link_seen: Dictionary = {} ## link keys already revealed, so re-renders do not replay the draw-in
var deck_views: Dictionary = {}
var graveyard_views: Dictionary = {}
var pending_draw_uids: Dictionary = {}
var target_hand_views: Dictionary = {}
var pending_target_action_index := -1
var pending_sacrifice_action_index := -1
var status_message := ""
var event_log: Array[String] = []
var processed_event_count := 0
var game_over_sound_played := false
var drop_views: Array = []
var field_furniture_views: Array = []
var active_drag_payload: Dictionary = {}
var active_drag_source: Control = null
var active_drag_source_modulate := Color.WHITE
var active_drag_source_mouse_filter := Control.MOUSE_FILTER_STOP
var held_spell_card: Control = null ## lifted copy of a targeted spell while the aim arrow is active
var held_spell_card_lift := 150.0
var graveyard_overlay: Control
var graveyard_panel: PanelContainer
var graveyard_scroll: ScrollContainer
var graveyard_owner := -1
var graveyard_filter := "all"
var hand_limit_warning_open := false

func _ready() -> void:
	DisplayServer.window_set_title("UCLA 3")
	_table_background_is_mobile = _is_mobile_device()
	if _table_background_is_mobile:
		# Avoid rendering decorative frames the display cannot show on most phones.
		Engine.max_fps = 60
	theme = UI.make()
	game_engine = EngineScript.new()
	online_client = OnlineClient.new()
	add_child(online_client)
	online_client.message.connect(_on_online_message)
	online_client.link_changed.connect(_on_online_link)
	deck_store = DeckStoreScript.new()
	deck_store.name = "UCLA3DeckStore"
	add_child(deck_store)
	_setup_table_background_cache()
	deck_store.changed.connect(_on_deck_store_changed)
	supabase_auth = get_node_or_null("/root/SupabaseAuth")
	if supabase_auth != null:
		supabase_auth.state_changed.connect(_on_auth_state_changed)
		last_auth_signed_in = supabase_auth.is_signed_in()
	card_catalog = CardCatalog.load_cards()
	for file_name in DirAccess.get_files_at("res://data/decks/prebuilt"):
		if not file_name.ends_with(".json"):
			continue
		var deck := _load_json("res://data/decks/prebuilt/" + file_name)
		var id := String(deck.get("id", file_name.trim_suffix(".json")))
		deck_catalog[id] = deck
	_load_custom_decks()
	if supabase_auth != null and supabase_auth.is_signed_in():
		_build_menu()
	else:
		auth_entry_mode = true
		_build_account_entry()

func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Arquivo de jogo não encontrado: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON de jogo inválido: %s" % path)
		return {}
	return parsed

func _load_custom_decks() -> void:
	for id in deck_catalog.keys():
		if String(id).begins_with("custom_"):
			deck_catalog.erase(id)
	if deck_store != null:
		for row in deck_store.list():
			var raw_id := String(row.get("id", ""))
			if raw_id.is_empty():
				continue
			var id := raw_id if raw_id.begins_with("custom_") else "custom_" + raw_id
			deck_catalog[id] = {
				"id": id,
				"database_id": String(row.get("database_id", "")),
				"name": String(row.get("name", "Deck sem nome")),
				"cards": row.get("cards", {}).duplicate(true),
				"description": String(row.get("description", "Deck criado por você.")),
			}
		return
	if FileAccess.file_exists(DeckBuilder.SAVE_PATH):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(DeckBuilder.SAVE_PATH))
		if saved is Dictionary:
			for id in saved:
				if String(id).begins_with("custom_") and saved[id] is Dictionary:
					deck_catalog[id] = saved[id]

func _open_deck_builder() -> void:
	var builder := DeckBuilder.new()
	add_child(builder)
	builder.setup(card_catalog, deck_store)

func _open_online() -> void:
	online_deck_selection = true
	_open_deck_hub()

func _show_online_lobby(message: String = "", room_code: String = "", server_settings: bool = false) -> void:
	_clear_screen()
	_add_portrait_background("naira_raiz_do_trovao", "irina_lancachamas", 0.87)
	var lobby := OnlineLobby.new()
	lobby.server_address = online_client.address()
	lobby.can_resume = online_client.load_session()
	lobby.message = message
	lobby.room_code = room_code
	lobby.server_settings = server_settings
	lobby.create_requested.connect(_online_create)
	lobby.join_requested.connect(_online_join)
	lobby.resume_requested.connect(_online_resume)
	lobby.address_changed.connect(online_client.save_address)
	lobby.back_requested.connect(_online_back)
	add_child(lobby)

func _online_create() -> void:
	online_deck_selection = false
	online_client.close(true)
	online_mode = true
	online_client.send({"t": "create", "deck": deck_catalog[selected_deck_id]})
	_show_online_lobby("Criando sala…")

func _online_join(code: String) -> void:
	if code.length() != 4:
		_show_online_lobby("Digite o código de 4 letras da sala.")
		return
	online_client.close(true)
	online_mode = true
	online_client.send({"t": "join", "code": code, "deck": deck_catalog[selected_deck_id]})
	_show_online_lobby("Entrando na sala…")

func _online_join_screen() -> void:
	online_deck_selection = false
	_show_online_lobby()

func _online_server_screen() -> void:
	_show_online_lobby("Endereço do PC que hospeda as partidas UCLA 3.", "", true)

func _online_resume() -> void:
	if not online_client.load_session():
		return
	online_mode = true
	online_client.connect_server()
	_show_online_lobby("Retomando partida…")

func _online_back() -> void:
	online_client.close()
	online_mode = false
	online_in_match = false
	online_deck_selection = true
	_open_deck_hub()

func _on_online_link(connected: bool) -> void:
	if online_in_match:
		status_message = "Conectado ao servidor." if connected else "Conexão perdida. Reconectando à sala…"
		if not combat_animating and not online_request_pending:
			_render_game()

func _game_action(method: String, args: Array) -> Dictionary:
	if not online_mode:
		var local_args := args.duplicate(true)
		local_args.push_front(0)
		return game_engine.callv(method, local_args)
	if turn_resolving and method not in ["commit_plan", "complete_pending_discard"]:
		return {"ok": false, "errors": ["Aguarde a resolução do turno."]}
	if online_request_pending:
		return {"ok": false, "errors": ["Aguarde a confirmação da ação anterior."]}
	online_request_pending = true
	_refresh_confirm_lock()
	var packet: Dictionary = await online_client.request(method, args)
	if packet.has("snap") and int(packet.get("revision", -1)) >= int(online_client.last_revision):
		_apply_online_snapshot(packet.snap, true)
	online_request_pending = false
	_refresh_confirm_lock()
	return packet.get("result", {"ok": false, "errors": ["Resposta inválida do servidor."]})

func _apply_online_snapshot(snapshot: Dictionary, append_events: bool) -> void:
	var history: Array = game_engine.state.get("events", []).duplicate(true) if append_events else []
	history.append_array(snapshot.get("events", []))
	game_engine.state = snapshot.duplicate(true)
	game_engine.state["events"] = history
	game_engine.card_catalog = card_catalog
	# The server already calculated this seat's private sacrifice/movement preview.
	game_engine._planning_preview_mode = true

func _on_online_message(packet: Dictionary) -> void:
	online_packets.append(packet)
	if not online_draining:
		_drain_online_packets()

func _drain_online_packets() -> void:
	online_draining = true
	while not online_packets.is_empty():
		var packet: Dictionary = online_packets.pop_front()
		match String(packet.get("t", "")):
			"room":
				if not online_in_match:
					_show_online_lobby("", String(packet.code))
			"error":
				if online_in_match:
					status_message = String(packet.get("msg", "Erro de conexão."))
					_render_game()
				else:
					online_client.close()
					_show_online_lobby(String(packet.get("msg", "Erro de conexão.")))
			"opponent", "opponent_committed":
				if online_in_match:
					status_message = "O oponente confirmou o plano." if packet.t == "opponent_committed" else "Oponente conectado." if bool(packet.get("connected", false)) else "Oponente desconectado. Aguardando retorno…"
					_render_game()
			"start":
				online_in_match = true
				online_mode = true
				game_engine = RemoteEngine.new()
				_apply_online_snapshot(packet.snap, false)
				online_client.last_revision = int(packet.get("revision", 0))
				pending_target_action_index = -1
				pending_sacrifice_action_index = -1
				var plan: Array = game_engine.state.players[0].get("plan", [])
				for index in range(plan.size()):
					if bool(plan[index].get("awaiting_target", false)):
						pending_target_action_index = index
					if bool(plan[index].get("awaiting_sacrifice", false)):
						pending_sacrifice_action_index = index
				opening_hand_pending = false
				turn_resolving = bool(packet.get("waiting_resolution", false)) or bool(game_engine.state.players[0].get("committed", false))
				combat_animating = false
				combat_visual_snapshot = {}
				event_log.clear()
				processed_event_count = 0
				ChronicleArt.set_catalog(card_catalog)
				chronicle_log.setup(card_catalog)
				status_message = "Sala %s · %s" % [online_client.room_code, "Aguardando o oponente…" if turn_resolving else "Planeje as ações e confirme para revelar junto com o oponente."]
				_mark_pending_draws(0)
				_append_new_events()
				_render_game()
				if not bool(packet.get("resumed", false)):
					await _animate_draw_events(0, "all")
				online_client.send({"t": "ready"})
			"resolved":
				if int(packet.revision) <= int(online_client.last_revision):
					continue
				var event_start := int(game_engine.state.get("events", []).size())
				_apply_online_snapshot(packet.snap, true)
				turn_resolving = true
				status_message = ""
				await _replay_resolved_turn(event_start)
				online_client.last_revision = int(packet.revision)
				online_client.send({"t": "ready"})
				_render_game()
			"discard":
				_show_online_discard(packet)
	online_draining = false

func _show_online_discard(packet: Dictionary) -> void:
	var popup := PopupPanel.new()
	popup.theme = UI.make()
	popup.exclusive = true
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 420
	body.add_child(_label("ESCOLHA 1 CARTA PARA DESCARTAR", 20, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	for card in packet.get("hand", []):
		var button := _button(String(card_catalog.get(String(card.card_id), {}).get("name", card.card_id)), false)
		button.pressed.connect(_online_discard.bind(popup, int(card.uid)))
		body.add_child(button)
	popup.add_child(body)
	add_child(popup)
	popup.popup_centered()

func _online_discard(popup: PopupPanel, uid: int) -> void:
	var result := await _game_action("complete_pending_discard", [uid])
	if bool(result.get("ok", false)) and is_instance_valid(popup):
		popup.queue_free()

func _clear_screen() -> void:
	_close_graveyard()
	account_button = null
	auth_status_label = null
	if is_instance_valid(table_background_texture):
		table_background_texture.hide()
	for child in get_children():
		if child == deck_store or child == online_client or child == table_background_viewport or child == table_background_texture:
			continue
		remove_child(child)
		child.queue_free()
	deck_hub_visible = false

func _on_deck_store_changed() -> void:
	_load_custom_decks()
	if auth_entry_mode:
		return
	if deck_hub_visible:
		_build_deck_hub()

func _on_auth_state_changed(state: Dictionary) -> void:
	var signed_in := bool(state.get("signed_in", false))
	if auth_entry_mode:
		if signed_in:
			auth_entry_mode = false
			_build_menu()
		elif bool(state.get("session_checked", false)):
			_build_account_entry()
		else:
			_sync_auth_controls(state)
	elif not auth_entry_mode and last_auth_signed_in and not signed_in:
		auth_entry_mode = true
		_build_account_entry()
	else:
		_sync_auth_controls(state)
	last_auth_signed_in = signed_in

func _sync_auth_controls(state: Dictionary = {}) -> void:
	if state.is_empty() and supabase_auth != null:
		state = supabase_auth.state
	if is_instance_valid(account_button):
		if bool(state.get("signed_in", false)):
			var profile: Dictionary = state.get("profile", {})
			var user: Dictionary = state.get("user", {})
			var account := String(profile.get("username", ""))
			if account.is_empty():
				account = String(profile.get("display_name", ""))
			if account.is_empty():
				account = String(user.get("email", "Conta Google"))
			if account.is_empty():
				account = "Conta Google"
			account = account.left(25)
			account_button.text = "SAIR DA CONTA · %s" % account.to_upper()
			account_button.tooltip_text = "Sessão Google ativa. Clique para sair."
		else:
			account_button.text = "ENTRAR COM GOOGLE"
			account_button.tooltip_text = "Vincule sua conta para salvar decks na nuvem."
	if is_instance_valid(auth_status_label):
		var message := String(state.get("error", ""))
		if message.is_empty() and bool(state.get("signed_in", false)):
			message = "Decks salvos na conta Google de %s." % deck_store.account_name()
		auth_status_label.text = message
		auth_status_label.visible = not message.is_empty()

func _on_account_button_pressed() -> void:
	if supabase_auth == null:
		return
	if supabase_auth.is_signed_in():
		supabase_auth.sign_out()
	else:
		_start_google_sign_in()

func _start_google_sign_in() -> void:
	if supabase_auth == null:
		if is_instance_valid(auth_status_label):
			auth_status_label.text = "Autenticação Google indisponível nesta versão."
			auth_status_label.visible = true
		return
	supabase_auth.sign_in_with_google()
	if is_instance_valid(auth_status_label):
		auth_status_label.text = "Conectando com o Google…" if OS.has_feature("web") else "Abrimos o navegador. Entre com o Google e volte ao jogo."
		auth_status_label.visible = true

func _build_account_entry() -> void:
	_clear_screen()
	_add_portrait_background("naira_raiz_do_trovao", "irina_lancachamas", 0.72)
	var title := _label("UCLA", 120, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold")
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-800, 140)
	title.size = Vector2(1600, 140)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_child(title)
	var full_name := _label("ULTIMATE CLASH OF LEGENDS OF ATECRA", 24, Color(UI.GOLD, 0.85), HORIZONTAL_ALIGNMENT_CENTER, "title")
	full_name.set_anchors_preset(Control.PRESET_CENTER_TOP)
	full_name.position = Vector2(-800, 284)
	full_name.size = Vector2(1600, 34)
	add_child(full_name)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.position = Vector2(-290, 360)
	panel.size = Vector2(580, 310)
	panel.custom_minimum_size = Vector2(580, 310)
	panel.add_theme_stylebox_override("panel", UI.panel(14))
	add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(content)
	content.add_child(_label("SALVE SEUS DECKS", 32, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	var explanation := _label("Entre com o Google para guardar seus decks na nuvem. Você também pode continuar como convidado.", 17, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body")
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(explanation)
	auth_status_label = _label("", 16, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body")
	auth_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(auth_status_label)
	if supabase_auth != null and not bool(supabase_auth.state.get("session_checked", false)):
		var checking := _label("Verificando sua conta Google…", 17, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body")
		content.add_child(checking)
	else:
		var google := _google_sign_in_button()
		google.pressed.connect(_start_google_sign_in)
		content.add_child(google)
		var guest := _button("CONTINUAR COMO CONVIDADO", true)
		guest.custom_minimum_size = Vector2(420, 54)
		guest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		guest.pressed.connect(func():
			auth_entry_mode = false
			_build_menu())
		content.add_child(guest)
		content.add_child(_label("Seus decks de convidado ficam salvos neste dispositivo.", 15, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	_sync_auth_controls()

func _google_sign_in_button() -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(420, 58)
	button.tooltip_text = "Entrar com a sua conta Google."
	button.add_theme_stylebox_override("normal", UI.box(Color.WHITE, 6, Color("#747775"), 1))
	button.add_theme_stylebox_override("hover", UI.box(Color("#f2f2f2"), 6, Color("#747775"), 1))
	button.add_theme_stylebox_override("pressed", UI.box(Color("#e3e3e3"), 6, Color("#747775"), 1))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var logo := TextureRect.new()
	logo.texture = _google_logo()
	logo.custom_minimum_size = Vector2(26, 26)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(logo)
	var text_label := Label.new()
	text_label.text = "Entrar com o Google"
	text_label.add_theme_font_size_override("font_size", 19)
	text_label.add_theme_color_override("font_color", Color("#1f1f1f"))
	text_label.add_theme_font_override("font", UI.font("bold"))
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_label)
	return button

func _google_logo() -> Texture2D:
	if google_logo_texture != null:
		return google_logo_texture
	var svg_source := """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>
<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
</svg>"""
	var image := Image.new()
	if image.load_svg_from_string(svg_source, 2.0) == OK:
		google_logo_texture = ImageTexture.create_from_image(image)
	return google_logo_texture

func _add_account_control() -> void:
	account_button = _button("ENTRAR COM GOOGLE", false)
	account_button.pressed.connect(_on_account_button_pressed)
	account_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	account_button.position = Vector2(-366, 24)
	account_button.size = Vector2(340, 48)
	add_child(account_button)
	auth_status_label = _label("", 14, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, "body")
	auth_status_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	auth_status_label.position = Vector2(-366, 76)
	auth_status_label.size = Vector2(340, 42)
	auth_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(auth_status_label)
	_sync_auth_controls()

func _add_background(match_table: bool = false) -> void:
	if match_table:
		_update_table_background_cache()
		table_background_texture.show()
		return
	var background := ColorRect.new()
	background.color = Color("#09090d")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

func _is_mobile_device() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("web_android") or OS.has_feature("web_ios")

func _setup_table_background_cache() -> void:
	table_background_viewport = SubViewport.new()
	table_background_viewport.name = "CachedMarbleViewport"
	table_background_viewport.disable_3d = true
	table_background_viewport.transparent_bg = false
	table_background_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(table_background_viewport)

	table_background_rect = ColorRect.new()
	table_background_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	table_background_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_background_material = ShaderMaterial.new()
	table_background_material.shader = TableShader
	table_background_material.set_shader_parameter("marble_floor", true)
	table_background_material.set_shader_parameter("top_tint", Color("#355b7e"))
	table_background_material.set_shader_parameter("bottom_tint", Color("#803b2c"))
	table_background_material.set_shader_parameter("divider_y", 0.48)
	table_background_material.set_shader_parameter("intensity", 0.68)
	table_background_rect.material = table_background_material
	table_background_viewport.add_child(table_background_rect)

	table_background_texture = TextureRect.new()
	table_background_texture.name = "CachedMarbleTexture"
	table_background_texture.texture = table_background_viewport.get_texture()
	table_background_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	table_background_texture.stretch_mode = TextureRect.STRETCH_SCALE
	table_background_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	table_background_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_background_texture.hide()
	add_child(table_background_texture)
	get_viewport().size_changed.connect(_update_table_background_cache)

func _update_table_background_cache() -> void:
	if not is_instance_valid(table_background_viewport) or not is_instance_valid(table_background_material):
		return
	var viewport_size := get_viewport_rect().size
	var aspect := viewport_size.x / maxf(1.0, viewport_size.y)
	var bake_height := 720 if _table_background_is_mobile else 1080
	var bake_size := Vector2i(maxi(1, roundi(float(bake_height) * aspect)), bake_height)
	var size_changed := bake_size != _table_background_baked_size
	var aspect_changed := not is_equal_approx(aspect, _table_background_baked_aspect)
	if size_changed or aspect_changed:
		table_background_viewport.size = bake_size
		table_background_rect.size = Vector2(bake_size)
		table_background_material.set_shader_parameter("aspect", aspect)
		_table_background_baked_size = bake_size
		_table_background_baked_aspect = aspect
		_table_background_has_baked = false
	if size_changed or aspect_changed or not _table_background_has_baked:
		# UPDATE_ONCE automatically returns to UPDATE_DISABLED after baking the static shader.
		table_background_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		_table_background_has_baked = true

func _build_menu() -> void:
	if online_in_match and String(game_engine.state.get("phase", "")) == "game_over":
		online_client.close(true)
		online_mode = false
		online_in_match = false
	_clear_screen()
	_add_portrait_background("naira_raiz_do_trovao", "irina_lancachamas", 0.72)
	_add_account_control()
	var title := _label("UCLA", 120, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold")
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-800, 140)
	title.size = Vector2(1600, 140)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	title.add_theme_color_override("font_shadow_color", Color(UI.GOLD, 0.35))
	title.add_theme_constant_override("shadow_outline_size", 22)
	add_child(title)
	var full_name := _label("ULTIMATE CLASH OF LEGENDS OF ATECRA", 24, Color(UI.GOLD, 0.85), HORIZONTAL_ALIGNMENT_CENTER, "title")
	full_name.set_anchors_preset(Control.PRESET_CENTER_TOP)
	full_name.position = Vector2(-800, 284)
	full_name.size = Vector2(1600, 34)
	full_name.add_theme_constant_override("outline_size", 6)
	add_child(full_name)
	var ornament := _ornament()
	ornament.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ornament.position = Vector2(-130, 330)
	ornament.size = Vector2(260, 20)
	add_child(ornament)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.set_anchors_preset(Control.PRESET_CENTER_TOP)
	content.position = Vector2(-210, 390)
	content.custom_minimum_size = Vector2(420, 0)
	add_child(content)
	var play := _button("JOGAR CONTRA A IA", true)
	play.custom_minimum_size = Vector2(420, 58)
	play.pressed.connect(_open_deck_hub)
	content.add_child(play)
	content.add_child(_label("Escolha o seu deck e o da IA", 18, Color(0.93, 0.9, 0.84, 0.85), HORIZONTAL_ALIGNMENT_CENTER, "body"))
	for option in [["HOT-SEAT", "Dois jogadores no mesmo aparelho"], ["ONLINE", "Jogar contra outra pessoa por código de sala"], ["MEUS DECKS", "Crie, edite e guarde seus próprios decks"]]:
		var mode := _button(String(option[0]), false)
		mode.custom_minimum_size = Vector2(420, 58)
		if String(option[0]) == "MEUS DECKS":
			mode.pressed.connect(_open_deck_builder)
		elif String(option[0]) == "ONLINE":
			mode.pressed.connect(_open_online)
		else:
			mode.disabled = true
			mode.tooltip_text = "Ainda não disponível no UCLA 3."
		content.add_child(mode)
		content.add_child(_label(String(option[1]), 18, Color(0.93, 0.9, 0.84, 0.85), HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var sound := _button("SOM: %s" % ("DESLIGADO" if AudioServer.is_bus_mute(0) else "LIGADO"), false)
	sound.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sound.position = Vector2(-300, -238)
	sound.size = Vector2(280, 52)
	sound.pressed.connect(func():
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
		sound.text = "SOM: %s" % ("DESLIGADO" if AudioServer.is_bus_mute(0) else "LIGADO")
	)
	add_child(sound)
	var volume := HSlider.new()
	volume.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	volume.position = Vector2(-300, -302)
	volume.size = Vector2(280, 52)
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.01
	volume.value = AudioServer.get_bus_volume_linear(0)
	volume.tooltip_text = "Volume geral"
	volume.value_changed.connect(func(value: float): AudioServer.set_bus_volume_linear(0, value))
	add_child(volume)
	var fullscreen := _button("Tela cheia (F11)", false)
	fullscreen.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fullscreen.position = Vector2(-300, -174)
	fullscreen.size = Vector2(280, 52)
	fullscreen.pressed.connect(_toggle_fullscreen)
	add_child(fullscreen)
	var version := _label("Alpha %s" % ProjectSettings.get_setting("application/config/version"), 18, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, "body")
	version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version.position = Vector2(-480, -44)
	version.size = Vector2(460, 28)
	add_child(version)

func _add_portrait_background(left_card_id: String, right_card_id: String, darkness: float) -> void:
	_add_background()
	for entry in [[left_card_id, false], [right_card_id, true]]:
		var card_id := String(entry[0])
		var definition: Dictionary = card_catalog.get(card_id, {})
		var art_path := String(definition.get("art", ""))
		if art_path.is_empty() or not ResourceLoader.exists(art_path):
			continue
		var image := TextureRect.new()
		image.texture = load(art_path)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.anchor_top = 0
		image.anchor_bottom = 1
		image.anchor_left = 0 if not bool(entry[1]) else 0.5
		image.anchor_right = 0.54 if not bool(entry[1]) else 1
		image.flip_h = bool(entry[1])
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fade_material := ShaderMaterial.new()
		fade_material.shader = ArtFadeShader
		fade_material.set_shader_parameter("fade_from_right", 0.0 if bool(entry[1]) else 1.0)
		fade_material.set_shader_parameter("strength", 0.82)
		image.material = fade_material
		add_child(image)
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.027, 0.045, darkness)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _open_deck_hub() -> void:
	_load_custom_decks()
	choosing_ai_deck = false
	ai_deck_id = ""
	hub_scroll_position = 0
	_build_deck_hub()

func _hub_playable_ids(custom: bool) -> Array[String]:
	var ids: Array[String] = []
	for key in deck_catalog:
		var id := String(key)
		if id.begins_with("custom_") != custom:
			continue
		if bool(Rules.validate_deck(_expand_deck(deck_catalog[id]), card_catalog).get("valid", false)):
			ids.append(id)
	ids.sort()
	return ids

func _build_deck_hub() -> void:
	_clear_screen()
	deck_hub_visible = true
	var prebuilt := _hub_playable_ids(false)
	var custom := _hub_playable_ids(true)
	var incomplete_count := 0
	for key in deck_catalog:
		if String(key).begins_with("custom_") and not custom.has(String(key)):
			incomplete_count += 1
	var playable := prebuilt + custom
	if not playable.has(selected_deck_id):
		selected_deck_id = String(playable[0]) if not playable.is_empty() else ""
	if not ai_deck_id.is_empty() and not playable.has(ai_deck_id):
		ai_deck_id = ""
	_add_portrait_background("naira_raiz_do_trovao", "irina_lancachamas", 0.87)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, 40)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 22)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)
	page.add_child(_label("ONLINE" if online_deck_selection else "CONTRA A IA", 48, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	page.add_child(_ornament())
	page.add_child(_label("Escolha o deck da IA (ou deixe no aleatório)" if choosing_ai_deck else "Escolha o seu deck", 22, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 32)
	page.add_child(body)
	var current := ai_deck_id if choosing_ai_deck else selected_deck_id
	body.add_child(_deck_showcase(current))
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var gallery := VBoxContainer.new()
	gallery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gallery.add_theme_constant_override("separation", 12)
	scroll.add_child(gallery)
	gallery.add_child(_hub_section_button("DECKS PRÉ-PRONTOS", "prebuilt", scroll, true))
	if not bool(hub_collapsed.get("prebuilt", false)):
		gallery.add_child(_hub_section_button("ESSENCIAIS CLÁSSICOS", "classic", scroll, false))
		if not bool(hub_collapsed.get("classic", false)):
			var ids: Array = prebuilt.duplicate()
			if choosing_ai_deck:
				ids.push_front("")
			gallery.add_child(_hub_deck_grid(ids, current, scroll))
	var custom_title := "MEUS DECKS"
	if incomplete_count > 0:
		custom_title += " · %d incompleto%s em MEUS DECKS" % [incomplete_count, "" if incomplete_count == 1 else "s"]
	gallery.add_child(_hub_section_button(custom_title, "custom", scroll, true))
	if not bool(hub_collapsed.get("custom", false)):
		if custom.is_empty():
			var hint := _label("Você ainda não tem nenhum deck pronto. Monte um em MEUS DECKS no menu inicial.", 18, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "body")
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gallery.add_child(hint)
		else:
			gallery.add_child(_hub_deck_grid(custom, current, scroll))
	_set_hub_scroll.call_deferred(scroll, hub_scroll_position)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 24)
	page.add_child(actions)
	var back := _button("‹ VOLTAR", false)
	back.custom_minimum_size = Vector2(210, 60)
	back.pressed.connect(_hub_back)
	actions.add_child(back)
	if online_deck_selection:
		var create := _button("CRIAR SALA", true)
		create.disabled = selected_deck_id.is_empty()
		create.custom_minimum_size = Vector2(220, 60)
		create.pressed.connect(_online_create)
		actions.add_child(create)
		var join := _button("ENTRAR COM CÓDIGO", false)
		join.disabled = selected_deck_id.is_empty()
		join.custom_minimum_size = Vector2(240, 60)
		join.pressed.connect(_online_join_screen)
		actions.add_child(join)
		var server := _button("SERVIDOR", false)
		server.custom_minimum_size = Vector2(160, 60)
		server.pressed.connect(_online_server_screen)
		actions.add_child(server)
		if online_client.load_session():
			var resume := _button("RETOMAR PARTIDA (%s)" % online_client.room_code, false)
			resume.custom_minimum_size = Vector2(240, 60)
			resume.pressed.connect(_online_resume)
			actions.add_child(resume)
		return
	if choosing_ai_deck:
		var first := _button(_hub_first_label(), false)
		first.custom_minimum_size = Vector2(300, 60)
		first.pressed.connect(func():
			hub_first_choice = 0 if hub_first_choice == -1 else 1 if hub_first_choice == 0 else -1
			first.text = _hub_first_label())
		actions.add_child(first)
	var next := _button("PRÓXIMO: SALA ONLINE" if online_deck_selection else "JOGAR" if choosing_ai_deck else "PRÓXIMO: DECK DA IA", true)
	next.custom_minimum_size = Vector2(350, 60)
	next.disabled = selected_deck_id.is_empty()
	next.pressed.connect(_hub_next)
	actions.add_child(next)

func _hub_first_label() -> String:
	return "QUEM COMEÇA: " + ("ALEATÓRIO" if hub_first_choice == -1 else "VOCÊ" if hub_first_choice == 0 else "A IA")

func _hub_back() -> void:
	if choosing_ai_deck:
		choosing_ai_deck = false
		hub_scroll_position = 0
		_build_deck_hub()
	else:
		online_deck_selection = false
		_build_menu()

func _hub_next() -> void:
	if online_deck_selection:
		online_deck_selection = false
		_show_online_lobby()
		return
	if not choosing_ai_deck:
		choosing_ai_deck = true
		hub_scroll_position = 0
		_build_deck_hub()
		return
	var opponent := ai_deck_id
	if opponent.is_empty():
		var choices: Array = _hub_playable_ids(false) + _hub_playable_ids(true)
		choices.erase(selected_deck_id)
		opponent = String(choices.pick_random()) if not choices.is_empty() else selected_deck_id
	_start_game(selected_deck_id, opponent, hub_first_choice)

func _set_hub_scroll(scroll: ScrollContainer, value: int) -> void:
	if is_instance_valid(scroll):
		scroll.scroll_vertical = value

func _hub_section_button(title: String, key: String, scroll: ScrollContainer, major: bool) -> Button:
	var button := _button(("▸  " if bool(hub_collapsed.get(key, false)) else "▾  ") + title, false)
	button.custom_minimum_size.y = 48 if major else 40
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 20 if major else 16)
	button.pressed.connect(func():
		hub_scroll_position = scroll.scroll_vertical
		hub_collapsed[key] = not bool(hub_collapsed.get(key, false))
		_build_deck_hub.call_deferred())
	return button

func _hub_deck_grid(ids: Array, current: String, scroll: ScrollContainer) -> Control:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 20)
	flow.add_theme_constant_override("v_separation", 20)
	for value in ids:
		var id := String(value)
		var tile := _build_deck_tile(id, id == current)
		tile.pressed.connect(func():
			hub_scroll_position = scroll.scroll_vertical
			if choosing_ai_deck:
				ai_deck_id = id
			else:
				selected_deck_id = id
			_build_deck_hub.call_deferred())
		flow.add_child(tile)
	return flow

func _deck_showcase(deck_id: String) -> Control:
	if deck_id.is_empty():
		var random_frame := PanelContainer.new()
		random_frame.custom_minimum_size.x = 560
		random_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
		random_frame.add_theme_stylebox_override("panel", UI.box(Color("#100e16"), 16, UI.GOLD, 3, 20))
		var random_content := VBoxContainer.new()
		random_content.alignment = BoxContainer.ALIGNMENT_CENTER
		random_content.add_theme_constant_override("separation", 16)
		random_frame.add_child(random_content)
		random_content.add_child(_label("?", 180, Color(UI.GOLD_LIGHT, 0.5), HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
		random_content.add_child(_label("DECK DA IA" if choosing_ai_deck else "SEU DECK", 15, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
		random_content.add_child(_label("Deck Aleatório" if choosing_ai_deck else "Nenhum deck pronto", 40, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
		var hint := _label("A IA joga com um dos outros decks, sorteado ao começar." if choosing_ai_deck else "Monte um deck válido em MEUS DECKS.", 23, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "body")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		random_content.add_child(hint)
		return random_frame
	var deck: Dictionary = deck_catalog.get(deck_id, {})
	var cover_id := _hub_cover_id(deck_id)
	var cover: Dictionary = card_catalog.get(cover_id, {})
	var accent := Color("#4a9a3c") if deck_id == "raizes_do_trovao" else Color("#cf4a20")
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 560
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", UI.box(Color("#100e16"), 16, Color(accent, 0.85), 3, 0))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	frame.add_child(content)
	var art_area := Control.new()
	art_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_area.size_flags_stretch_ratio = 1.0
	art_area.clip_contents = true
	content.add_child(art_area)
	var art := ArtBanner.make(String(cover.get("art", "")))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art_area.add_child(art)
	var fade := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.06, 0.055, 0.085, 0), Color(0.06, 0.055, 0.085, 1)])
	fade.gradient = gradient
	fade.fill_from = Vector2(0, 0)
	fade.fill_to = Vector2(0, 1)
	var veil := TextureRect.new()
	veil.texture = fade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.anchor_top = 0.45
	veil.anchor_right = 1
	veil.anchor_bottom = 1
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_area.add_child(veil)
	var list_button := _button("☷  LISTA", false)
	list_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	list_button.offset_left = -194
	list_button.offset_right = -18
	list_button.offset_top = 18
	list_button.offset_bottom = 82
	list_button.tooltip_text = "Ver a lista de cartas do deck."
	list_button.pressed.connect(_open_decklist.bind(deck_id))
	art_area.add_child(list_button)
	var details := VBoxContainer.new()
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.size_flags_stretch_ratio = 1.0
	details.add_theme_constant_override("separation", 10)
	content.add_child(details)
	details.add_child(_label("DECK DA IA" if choosing_ai_deck else "SEU DECK", 15, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	details.add_child(_label(String(deck.get("name", deck_id)), 40, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	var profile := "DECK PERSONALIZADO" if deck_id.begins_with("custom_") else "DECK PRÉ-PRONTO"
	details.add_child(_label(profile, 19, accent.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	details.add_child(_ornament())
	var description := _label(String(deck.get("description", "")), 23, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "bold")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(description)
	details.add_child(_label("%d cartas" % _expand_deck(deck).size(), 17, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	return frame

func _open_decklist(deck_id: String) -> void:
	var view := DecklistView.new()
	view.setup(deck_catalog.get(deck_id, {}), card_catalog)
	view.card_chosen.connect(func(card_id: String):
		var card: Dictionary = card_catalog.get(card_id, {})
		_open_card_overlay(card, int(card.get("cost", 0)), int(card.get("power", 0)), ""))
	add_child(view)

func _hub_cover_id(deck_id: String) -> String:
	if deck_id == "raizes_do_trovao":
		return "naira_raiz_do_trovao"
	if deck_id == "cinzas_e_sangue":
		return "irina_lancachamas"
	var cards: Dictionary = deck_catalog.get(deck_id, {}).get("cards", {})
	for id in cards:
		if card_catalog.has(id):
			return String(id)
	return ""

func _build_deck_tile(deck_id: String, selected: bool) -> Button:
	var deck: Dictionary = deck_catalog.get(deck_id, {})
	var cover_card_id := _hub_cover_id(deck_id)
	var tile := Button.new()
	tile.text = ""
	tile.custom_minimum_size = Vector2(210, 236)
	tile.clip_contents = true
	tile.focus_mode = Control.FOCUS_NONE
	tile.pivot_offset = Vector2(105, 118)
	tile.add_theme_stylebox_override("normal", UI.box(Color("#15131b", 0.94), 8, UI.GOLD if selected else Color(UI.GOLD, 0.34), 2 if selected else 1, 8))
	tile.add_theme_stylebox_override("hover", UI.box(Color("#25202b", 0.98), 8, UI.GOLD_LIGHT, 2, 10))
	tile.add_theme_stylebox_override("pressed", UI.box(Color("#0c0a10", 0.98), 8, UI.GOLD_LIGHT, 2, 2))
	var art_path := "" if deck_id.is_empty() else String(card_catalog.get(cover_card_id, {}).get("art", ""))
	var art := ArtBanner.make(art_path)
	art.anchor_right = 1.0
	art.anchor_bottom = 0.64
	tile.add_child(art)
	if deck_id.is_empty():
		var question := _label("?", 100, Color(UI.GOLD_LIGHT, 0.55), HORIZONTAL_ALIGNMENT_CENTER, "title_bold")
		question.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		question.offset_bottom = -80
		question.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(question)
	var tint := ColorRect.new()
	tint.color = Color(0.04, 0.035, 0.05, 0.28)
	tint.anchor_right = 1.0
	tint.anchor_bottom = 0.64
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(tint)
	if not deck_id.is_empty():
		var fade_gradient := Gradient.new()
		fade_gradient.colors = PackedColorArray([Color(0.06, 0.055, 0.085, 0.0), Color(0.06, 0.055, 0.085, 1.0)])
		var fade_texture := GradientTexture2D.new()
		fade_texture.gradient = fade_gradient
		fade_texture.fill_from = Vector2(0, 0)
		fade_texture.fill_to = Vector2(0, 1)
		var fade := TextureRect.new()
		fade.texture = fade_texture
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.anchor_right = 1.0
		fade.anchor_top = 0.31
		fade.anchor_bottom = 0.68
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(fade)
	var text := VBoxContainer.new()
	text.anchor_left = 0.04
	text.anchor_right = 0.96
	text.anchor_top = 0.60
	text.anchor_bottom = 0.97
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 4)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(text)
	var name_label := _label("Aleatório" if deck_id.is_empty() else String(deck.get("name", deck_id)), 21, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold")
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(name_label)
	text.add_child(_label("sorteado ao jogar" if deck_id.is_empty() else "%d cartas" % _expand_deck(deck).size(), 14, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	if not deck_id.is_empty():
		var elements := []
		for id in deck.get("cards", {}):
			var element := String(card_catalog.get(id, {}).get("element", ""))
			if not element.is_empty() and not elements.has(element):
				elements.append(element)
		var element_paths := {"fogo": "fire", "raio": "lightning", "vegetal": "plant", "veneno": "poison", "agua": "water", "luz": "light", "terra": "earth", "gelo": "ice", "vento": "air"}
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 3)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for element in elements:
			if not element_paths.has(element):
				continue
			var icon_path := "res://assets/elements/%s_element_icon.svg" % element_paths[element]
			if not ResourceLoader.exists(icon_path):
				continue
			var icon := TextureRect.new()
			icon.texture = load(icon_path)
			icon.custom_minimum_size = Vector2(21, 21)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
		text.add_child(row)
	if selected:
		var check := _label("✓", 24, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "heavy")
		check.position = Vector2(174, 6)
		check.size = Vector2(28, 28)
		check.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(check)
	tile.mouse_entered.connect(func(): tile.create_tween().tween_property(tile, "scale", Vector2.ONE * 1.04, 0.12))
	tile.mouse_exited.connect(func(): tile.create_tween().tween_property(tile, "scale", Vector2.ONE, 0.12))
	return tile

func _select_deck(deck_id: String) -> void:
	selected_deck_id = deck_id
	_build_deck_hub()

func _ornament() -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 18
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var left := ColorRect.new()
	left.color = Color(UI.GOLD, 0.58)
	left.custom_minimum_size = Vector2(190, 1)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	row.add_child(_label("◆  ◇  ◆", 13, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, "heavy"))
	var right := ColorRect.new()
	right.color = Color(UI.GOLD, 0.58)
	right.custom_minimum_size = Vector2(190, 1)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	return row

func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	var is_fullscreen := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)

## F11 toggles fullscreen on every screen (menu, deck builder and match), even with a
## focused control, so it is read in _input before the GUI can consume it.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		_toggle_fullscreen()

## Leaving mid-match abandons it, so ask first; the engine state is replaced by the next game.
func _confirm_leave_match() -> void:
	if combat_animating:
		return
	var dialog := ConfirmDialog.new()
	dialog.heading_text = "VOLTAR AO MENU?"
	dialog.message_text = "A partida atual será abandonada e não poderá ser retomada."
	dialog.cancel_text = "CONTINUAR JOGANDO"
	dialog.confirm_text = "SAIR DA PARTIDA"
	dialog.confirmed.connect(_leave_match)
	add_child(dialog)

func _leave_match() -> void:
	if online_mode:
		if online_client.connected:
			await online_client.request("leave_match", [])
		online_client.close(true)
		online_mode = false
		online_in_match = false
	game_engine = EngineScript.new()
	turn_resolving = false
	combat_visual_snapshot = {}
	_build_menu()

func _start_game(deck_id: String, opponent_deck_id: String, first_player: int = -1) -> void:
	online_mode = false
	online_deck_selection = false
	game_engine = EngineScript.new()
	if not deck_catalog.has(deck_id) or not deck_catalog.has(opponent_deck_id) or card_catalog.is_empty():
		status_message = "Não foi possível carregar os dados desta partida."
		return
	selected_deck_id = deck_id
	game_over_sound_played = false
	var own_deck := _expand_deck(deck_catalog[deck_id])
	var ai_deck := _expand_deck(deck_catalog[opponent_deck_id])
	var result: Dictionary = game_engine.new_game(own_deck, ai_deck, card_catalog, 0, first_player)
	if not bool(result.get("ok", false)):
		push_error("Deck inválido: %s" % " ".join(result.get("errors", [])))
		status_message = "Não foi possível iniciar: %s" % " ".join(result.get("errors", []))
		_build_deck_hub()
		return
	pending_target_action_index = -1
	pending_sacrifice_action_index = -1
	turn_resolving = false
	opening_hand_pending = true
	status_message = ""
	event_log.clear()
	processed_event_count = 0
	ChronicleArt.set_catalog(card_catalog)
	chronicle_log.setup(card_catalog)
	if is_instance_valid(chronicle_panel):
		chronicle_panel.clear()
	dock_view_override = -1
	dock_drawn_view = -1
	dock_plan_count = 0
	_mark_pending_draws(0)
	_append_new_events()
	_render_game()
	await _animate_draw_events(0, "all")

func _expand_deck(deck: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var card_counts: Dictionary = deck.get("cards", {})
	for card_id_value in card_counts.keys():
		var card_id := String(card_id_value)
		for _copy_index in range(int(card_counts[card_id_value])):
			result.append(card_id)
	return result

func _render_game() -> void:
	target_hand_views.clear()
	plan_stack_views.clear()
	plan_stack_scroll = null
	plan_links = null
	stack_dock = null
	if is_instance_valid(chronicle_panel) and chronicle_panel.get_parent() != null:
		chronicle_panel.get_parent().remove_child(chronicle_panel)
	_clear_screen()
	drop_views.clear()
	field_furniture_views.clear()
	_add_background(true)
	var snapshot: Dictionary = combat_visual_snapshot if not combat_visual_snapshot.is_empty() else game_engine.get_snapshot(0)
	if snapshot.is_empty():
		_build_menu()
		return
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, 16)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 12)
	add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	margin.add_child(content)
	var players: Array = snapshot.get("players", [])
	content.add_child(_build_player_row(1, players[1], int(snapshot.get("initiative", 0)) == 1))
	var turn_info := HBoxContainer.new()
	turn_info.alignment = BoxContainer.ALIGNMENT_CENTER
	turn_info.add_child(_label("TURNO %d" % int(snapshot.get("turn", 1)), 16, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	turn_info.add_child(_label("  ·  REVELAÇÃO SIMULTÂNEA", 11, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "heavy"))
	content.add_child(turn_info)
	var board := HBoxContainer.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.add_theme_constant_override("separation", 12)
	content.add_child(board)
	board.add_child(_build_location(snapshot, 0))
	board.add_child(_build_location(snapshot, 1))
	board.add_child(_build_stack_dock(players[0]))
	content.add_child(_build_player_row(0, players[0], int(snapshot.get("initiative", 0)) == 0))
	content.add_child(_build_hand(snapshot))
	content.add_child(_build_planning_controls(snapshot))
	content.add_child(_build_event_log())
	if opening_hand_pending:
		_add_opening_hand_controls()
	if String(snapshot.get("phase", "")) == "game_over" and combat_visual_snapshot.is_empty() and not combat_animating:
		_show_game_over(int(snapshot.get("winner", -1)))
	if not plan_links_pending:
		plan_links_pending = true
		call_deferred("_build_plan_links")

## UCLA Card 2's end-of-match veil, shown after the combat replay finishes.
func _show_game_over(winner: int) -> void:
	if winner not in [0, 1, 2]:
		return
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.z_index = 200
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.z_index = 201
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	var style := UI.panel(14)
	style.set_content_margin_all(36)
	style.border_color = Color(UI.GOLD, 0.6)
	style.shadow_size = 40
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title_text := "EMPATE" if winner == 2 else "VITÓRIA" if winner == 0 else "DERROTA"
	var title_color := Color("#dfe3ec") if winner == 2 else UI.GOLD_LIGHT if winner == 0 else Color("#e0a8a0")
	var glow_color := Color("#9aa3b8") if winner == 2 else UI.GOLD if winner == 0 else UI.HP
	var title := _label(title_text, 64, title_color, HORIZONTAL_ALIGNMENT_CENTER, "title_bold")
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	title.add_theme_color_override("font_shadow_color", Color(glow_color, 0.35))
	title.add_theme_constant_override("shadow_outline_size", 24)
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	box.add_child(title)
	var subtitle := "Os dois jogadores caíram juntos" if winner == 2 else ("J1 triunfa na arena" if winner == 0 else "Oponente triunfa na arena" if online_mode else "IA triunfa na arena")
	box.add_child(_label(subtitle, 18, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var back := Button.new()
	back.text = "VOLTAR AO MENU"
	back.theme_type_variation = &"PrimaryButton"
	back.custom_minimum_size = Vector2(520, 54)
	back.pressed.connect(_build_menu)
	box.add_child(back)
	if not game_over_sound_played:
		game_over_sound_played = true
		var sound_path := "res://assets/sfx/confirmation_001.ogg" if winner == 2 else "res://assets/sfx/victorySound.wav" if winner == 0 else "res://assets/sfx/defeatSound.wav"
		var sound := AudioStreamPlayer.new()
		sound.stream = load(sound_path)
		sound.volume_db = -4.0 if winner == 2 else -6.0
		sound.finished.connect(sound.queue_free)
		add_child(sound)
		sound.play()

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var drag_data: Variant = get_viewport().gui_get_drag_data()
		if typeof(drag_data) == TYPE_DICTIONARY and String(drag_data.get("source", "")) == "mobility":
			active_drag_payload = drag_data.duplicate(true)
			var moving_uid := int(active_drag_payload.get("uid", -1))
			for target in drop_views:
				if int(target.get_meta("unit_uid", -1)) == moving_uid:
					# The dragged preview stands in for the unit while it is being moved.
					active_drag_source = target
					active_drag_source_modulate = target.modulate
					active_drag_source_mouse_filter = target.mouse_filter
					var faded: Color = target.modulate
					faded.a = 0.0
					target.modulate = faded
				target.set_drag_glow(active_drag_payload, true)
				target.mouse_filter = Control.MOUSE_FILTER_PASS
		elif typeof(drag_data) == TYPE_DICTIONARY and String(drag_data.get("source", "")) == "hand_card":
			active_drag_payload = drag_data.duplicate(true)
			var source_uid := int(active_drag_payload.get("uid", -1))
			if target_hand_views.has(source_uid) and is_instance_valid(target_hand_views[source_uid]):
				active_drag_source = target_hand_views[source_uid]
				active_drag_source_modulate = active_drag_source.modulate
				active_drag_source_mouse_filter = active_drag_source.mouse_filter
				var hidden_modulate := active_drag_source_modulate
				hidden_modulate.a = 0.0
				active_drag_source.modulate = hidden_modulate
				active_drag_source.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if bool(active_drag_payload.get("needs_target", false)):
					_lift_held_spell(active_drag_source)
			var direct_spell := String(active_drag_payload.get("card_type", "")) == "spell" and not bool(active_drag_payload.get("needs_target", false))
			for target in drop_views:
				target.set_drag_glow(active_drag_payload, true)
				# Valid card slots still receive the drop; invalid areas can bubble to the neutral root target.
				target.mouse_filter = Control.MOUSE_FILTER_PASS
			for furniture in field_furniture_views:
				furniture.set_spell_drop_glow(direct_spell)
	elif what == NOTIFICATION_DRAG_END:
		for target in drop_views:
			target.set_drag_glow({}, false)
			target.mouse_filter = Control.MOUSE_FILTER_STOP
		for furniture in field_furniture_views:
			furniture.set_spell_drop_glow(false)
		var dragged_uid := int(active_drag_payload.get("uid", -1))
		var queued_uids: Array = []
		if game_engine != null:
			var players: Array = game_engine.get_snapshot(0).get("players", [])
			if not players.is_empty():
				queued_uids = players[0].get("reserved_card_uids", [])
		_release_held_spell(queued_uids.has(dragged_uid))
		if not queued_uids.has(dragged_uid) and is_instance_valid(active_drag_source):
			active_drag_source.modulate = active_drag_source_modulate
			active_drag_source.mouse_filter = active_drag_source_mouse_filter
		active_drag_source = null
		active_drag_payload.clear()

## Targeted spells leave the hand and hover above it; the aim arrow starts from this copy.
func _lift_held_spell(source: Control) -> void:
	if is_instance_valid(held_spell_card):
		held_spell_card.queue_free()
	var card: Control = source.make_preview()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in card.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 50
	card.pivot_offset = source.size / 2.0
	add_child(card)
	var start_center: Vector2 = source.get_global_transform() * (source.size / 2.0)
	var view_height := get_viewport_rect().size.y
	var end_center := Vector2(start_center.x, clampf(start_center.y - held_spell_card_lift, source.size.y / 2.0 + 8.0, view_height))
	card.global_position = start_center - source.size / 2.0
	card.rotation = source.get_global_transform().get_rotation()
	held_spell_card = card
	var tween := card.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "global_position", end_center - source.size / 2.0, 0.16)
	tween.tween_property(card, "rotation", 0.0, 0.16)

## Played: the card bursts outward and fades. Canceled: it drops back toward the hand slot.
func _release_held_spell(played: bool) -> void:
	if not is_instance_valid(held_spell_card):
		held_spell_card = null
		return
	var card := held_spell_card
	held_spell_card = null
	var tween := card.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if played:
		tween.tween_property(card, "scale", card.scale * 1.3, 0.2)
		tween.tween_property(card, "modulate:a", 0.0, 0.2)
	else:
		if is_instance_valid(active_drag_source):
			var home: Vector2 = active_drag_source.get_global_transform() * (active_drag_source.size / 2.0) - card.size / 2.0
			tween.tween_property(card, "global_position", home, 0.14)
			tween.tween_property(card, "scale", Vector2.ONE, 0.14)
		tween.tween_property(card, "modulate:a", 0.0, 0.14).set_delay(0.04)
	tween.chain().tween_callback(card.queue_free)

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	# Neutral fallback for card drags: invalid drops do nothing instead of showing a blocked cursor.
	return typeof(data) == TYPE_DICTIONARY and String(data.get("source", "")) in ["hand_card", "mobility"]

func _drop_data(_at_position: Vector2, _data: Variant) -> void:
	pass

func _build_player_row(player_index: int, player_state: Dictionary, has_initiative: bool = false) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 137
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mana_area := Control.new()
	mana_area.custom_minimum_size = Vector2(210, 137)
	var mana_display := _build_mana_orbs(player_state, player_index == 0)
	mana_display.size = mana_display.get_combined_minimum_size()
	mana_display.position = Vector2(10, (137.0 - mana_display.size.y) / 2.0)
	mana_area.add_child(mana_display)
	row.add_child(mana_area)
	var avatar_center := CenterContainer.new()
	avatar_center.custom_minimum_size.y = 137
	avatar_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hud := PlayerHud.new().setup(player_index, int(player_state.get("life", 0)))
	hud.configure_drop(true)
	hud.data_dropped.connect(_on_player_hud_drop)
	combat_huds[player_index] = hud
	avatar_center.add_child(hud)
	if has_initiative:
		hud.add_child(InitiativeMarker.new().setup(player_index))
	row.add_child(avatar_center)
	var pile_area := CenterContainer.new()
	pile_area.custom_minimum_size = Vector2(236, 137)
	pile_area.add_child(_build_piles(player_index, player_state))
	row.add_child(pile_area)
	return row

func _build_piles(player_index: int, player_state: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var deck := PileView.new()
	deck_views[player_index] = deck
	deck.count = int(player_state.get("deck_count", player_state.get("deck", []).size()))
	deck.tooltip_text = "Deck: %d cartas" % deck.count
	deck.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(deck)
	var discarded: Array = player_state.get("discard", [])
	var grave := PileView.new()
	graveyard_views[player_index] = grave
	grave.graveyard = true
	grave.count = discarded.size()
	if not discarded.is_empty():
		var card_id := String(discarded.back().get("card_id", ""))
		var art_path := String(card_catalog.get(card_id, {}).get("art", ""))
		if ResourceLoader.exists(art_path):
			grave.top_art = load(art_path)
	grave.tooltip_text = "Cemitério: %d cartas · clique para consultar" % grave.count
	grave.pressed.connect(_show_graveyard.bind(player_index))
	row.add_child(grave)
	return row

## Dock compartilhado entre a Pilha (ações planejadas) e a Crônica (histórico). Vazia, a Pilha some e
## só a Crônica é exibida; com ações, a Pilha abre sozinha e o seletor permite alternar.
func _build_stack_dock(player_state: Dictionary) -> Control:
	var plan: Array = player_state.get("plan", [])
	if plan.size() > dock_plan_count or plan.is_empty():
		dock_view_override = -1 # nova ação planejada (ou Pilha vazia): volta ao automático
	dock_plan_count = plan.size()
	var view := StackDock.VIEW_PILHA if not plan.is_empty() and dock_view_override != StackDock.VIEW_CRONICA else StackDock.VIEW_CRONICA
	var animate := dock_drawn_view != -1 and dock_drawn_view != view
	dock_drawn_view = view
	if not is_instance_valid(chronicle_panel):
		chronicle_panel = ChroniclePanel.new()
		chronicle_panel.card_clicked.connect(_inspect_card_id)
	chronicle_panel.show_entries(chronicle_log.entries)
	var dock := StackDock.new()
	dock.view_changed.connect(_on_dock_view_changed)
	dock.setup(_build_pilha_page(plan) if not plan.is_empty() else null, chronicle_panel, plan.size(), view, animate)
	stack_dock = dock
	return dock

func _on_dock_view_changed(view: int) -> void:
	dock_view_override = StackDock.VIEW_CRONICA if view == StackDock.VIEW_CRONICA else -1
	dock_drawn_view = view
	if is_instance_valid(plan_links):
		plan_links.set_active(view == StackDock.VIEW_PILHA and not combat_animating and not is_instance_valid(graveyard_overlay))
	elif view == StackDock.VIEW_PILHA and not plan_links_pending:
		plan_links_pending = true
		call_deferred("_build_plan_links")

func _build_pilha_page(plan: Array) -> Control:
	var page := Control.new()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	plan_stack_scroll = scroll
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	for index in range(plan.size()):
		var action: Dictionary = plan[index]
		var definition: Dictionary = card_catalog.get(String(action.get("card_id", "")), {})
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if String(action.get("kind", "")) == "flight_toggle":
			var flight_text := ("DECOLAR (%d)" % int(action.get("cost", 0))) if bool(action.get("takeoff", false)) else "POUSAR"
			cell.add_child(_label(flight_text, 11, Color("#7cc8ff"), HORIZONTAL_ALIGNMENT_CENTER, "heavy"))
		var view := CardView.new()
		view.inspected.connect(_inspect_card.bind(view))
		view.custom_minimum_size = Vector2(102, 138)
		view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		view.set_card(String(definition.get("name", "")), int(definition.get("cost", 0)), int(definition.get("power", 0)), true, String(definition.get("rules_text", "")), false, "", "", false, true, String(definition.get("art", "")), definition)
		cell.add_child(view)
		grid.add_child(cell)
		plan_stack_views[index] = view
	return page

## Abre a carta citada numa linha da Crônica (custo e Poder base da definição).
func _inspect_card_id(card_id: String) -> void:
	var definition: Dictionary = card_catalog.get(card_id, {})
	if definition.is_empty():
		return
	_open_card_overlay(definition, int(definition.get("cost", 0)), int(definition.get("power", 0)), "")

## Persistent links from each targeted Pilha entry to its target. Deferred so the containers have laid
## out; the node itself tracks rect changes (scroll, resize). Skipped during the combat replay.
func _build_plan_links() -> void:
	plan_links_pending = false
	if not combat_visual_snapshot.is_empty() or combat_animating or plan_stack_views.is_empty() or is_instance_valid(plan_links):
		return
	if not is_instance_valid(stack_dock) or not stack_dock.pilha_visible():
		return
	var plan: Array = game_engine.get_snapshot(0).get("players", [])[0].get("plan", [])
	var links: Array = []
	var live_keys: Dictionary = {}
	for index in range(plan.size()):
		var source: Control = plan_stack_views.get(index)
		if not is_instance_valid(source):
			continue
		for target_ref in plan[index].get("targets", []):
			var target := _plan_target_view(target_ref)
			if target == null:
				continue
			var key := "%d:%s:%d" % [int(plan[index].get("card_uid", -1)), String(target_ref.get("kind", "")), int(target_ref.get("uid", target_ref.get("index", -1)))]
			live_keys[key] = true
			links.append({"number": index + 1, "key": key, "source": source, "target": target, "clip": plan_stack_scroll, "fresh": not plan_link_seen.has(key)})
	plan_link_seen = live_keys
	if links.is_empty():
		return
	plan_links = PlannedTargetLink.new()
	add_child(plan_links)
	plan_links.setup(links)

func _plan_target_view(target_ref: Dictionary) -> Control:
	if String(target_ref.get("kind", "")) == "player":
		var hud: Control = combat_huds.get(int(target_ref.get("index", -1)))
		return hud if is_instance_valid(hud) else null
	var uid := int(target_ref.get("uid", -1))
	for view in drop_views:
		if is_instance_valid(view) and int(view.get_meta("unit_uid", -1)) == uid:
			return view
	return null

func _show_graveyard(player_index: int) -> void:
	if graveyard_overlay and graveyard_owner == player_index:
		_close_graveyard()
		return
	_close_graveyard()
	graveyard_owner = player_index
	graveyard_filter = "all"
	graveyard_overlay = Control.new()
	graveyard_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	graveyard_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_close_graveyard()
	)
	graveyard_overlay.add_child(dim)
	graveyard_panel = PanelContainer.new()
	var viewport_size := get_viewport_rect().size
	graveyard_panel.custom_minimum_size = Vector2(minf(viewport_size.x - 80.0, 1180.0), minf(viewport_size.y - 80.0, 800.0))
	graveyard_panel.size = graveyard_panel.custom_minimum_size
	graveyard_panel.position = (viewport_size - graveyard_panel.size) / 2.0
	var style := UI.panel(14)
	style.set_content_margin_all(28)
	style.set_border_width_all(2)
	style.border_color = Color(UI.GOLD, 0.6)
	style.shadow_size = 40
	style.bg_color = Color("#0e0c14", 0.97)
	graveyard_panel.add_theme_stylebox_override("panel", style)
	graveyard_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	graveyard_overlay.add_child(graveyard_panel)
	add_child(graveyard_overlay)
	_refresh_graveyard()


func _close_graveyard() -> void:
	if is_instance_valid(graveyard_overlay):
		if graveyard_overlay.get_parent() == self:
			remove_child(graveyard_overlay)
		graveyard_overlay.queue_free()
	graveyard_overlay = null
	graveyard_panel = null
	graveyard_scroll = null
	graveyard_owner = -1


func _refresh_graveyard() -> void:
	if not is_instance_valid(graveyard_panel):
		return
	var previous_scroll := graveyard_scroll.scroll_vertical if is_instance_valid(graveyard_scroll) else 0
	for child in graveyard_panel.get_children():
		graveyard_panel.remove_child(child)
		child.queue_free()
	var entries: Array = game_engine.get_snapshot(0).get("players", [])[graveyard_owner].get("discard", []).duplicate()
	entries.reverse()
	var counts := {"all": entries.size(), "creature": 0, "spell": 0, "artifact": 0}
	for card in entries:
		var definition: Dictionary = card_catalog.get(String(card.get("card_id", "")), {})
		var type := String(definition.get("type", ""))
		if type in ["creature", "spell"]:
			counts[type] += 1
		if type == "artifact" or bool(definition.get("artifact", false)):
			counts["artifact"] += 1
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	graveyard_panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	head.add_child(titles)
	var title := _label("CEMITÉRIO", 34, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "title_bold")
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	titles.add_child(title)
	var whose := "Seu cemitério" if graveyard_owner == 0 else "Cemitério do oponente" if online_mode else "Cemitério da IA"
	titles.add_child(_label("%s · %d %s" % [whose, entries.size(), "carta" if entries.size() == 1 else "cartas"], 17, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "body"))
	var close := _button("", false)
	close.custom_minimum_size = Vector2(52, 48)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.tooltip_text = "Fechar cemitério"
	var close_icon := Control.new()
	close_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_icon.draw.connect(func():
		var center := close_icon.size / 2.0
		close_icon.draw_line(center + Vector2(-8, -8), center + Vector2(8, 8), UI.TEXT, 2.5, true)
		close_icon.draw_line(center + Vector2(8, -8), center + Vector2(-8, 8), UI.TEXT, 2.5, true))
	close.add_child(close_icon)
	close.pressed.connect(_close_graveyard)
	head.add_child(close)
	var rule := ColorRect.new()
	rule.color = Color(UI.GOLD, 0.3)
	rule.custom_minimum_size = Vector2(0, 2)
	box.add_child(rule)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	for entry in [["all", "TODAS"], ["creature", "CRIATURAS"], ["spell", "FEITIÇOS"], ["artifact", "ARTEFATOS"]]:
		var filter_id := String(entry[0])
		var button := _button("%s  %d" % [entry[1], int(counts[filter_id])], filter_id == graveyard_filter)
		button.custom_minimum_size = Vector2(0, 44)
		button.disabled = int(counts[filter_id]) == 0 and filter_id != "all"
		button.pressed.connect(func():
			graveyard_filter = filter_id
			_refresh_graveyard()
		)
		tabs.add_child(button)
	var shown: Array = entries.filter(func(card: Dictionary):
		return graveyard_filter == "all" or String(card_catalog.get(String(card.get("card_id", "")), {}).get("type", "")) == graveyard_filter or (graveyard_filter == "artifact" and bool(card_catalog.get(String(card.get("card_id", "")), {}).get("artifact", false)))
	)
	if shown.is_empty():
		var empty := VBoxContainer.new()
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.alignment = BoxContainer.ALIGNMENT_CENTER
		empty.add_theme_constant_override("separation", 8)
		empty.add_child(_label("☠", 72, Color(UI.TEXT, 0.25), HORIZONTAL_ALIGNMENT_CENTER, "title"))
		empty.add_child(_label("Nenhuma carta aqui." if entries.is_empty() else "Nenhuma carta deste tipo.", 24, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "title"))
		box.add_child(empty)
		graveyard_scroll = null
		return
	graveyard_scroll = ScrollContainer.new()
	graveyard_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graveyard_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(graveyard_scroll)
	var grid := GridContainer.new()
	grid.columns = maxi(1, int((graveyard_panel.size.x - 72.0) / 146.0))
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graveyard_scroll.add_child(grid)
	for card in shown:
		var definition: Dictionary = card_catalog.get(String(card.get("card_id", "")), {})
		var view := CardView.new()
		view.custom_minimum_size = Vector2(132, 187)
		view.inspected.connect(_inspect_card.bind(view))
		view.set_card(String(definition.get("name", card.get("card_id", ""))), int(definition.get("cost", 0)), int(definition.get("power", 0)), true, String(definition.get("rules_text", "")), false, "", "", false, true, String(definition.get("art", "")), definition)
		view.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and is_instance_valid(graveyard_scroll):
				graveyard_scroll.scroll_vertical += -120 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 120
				view.accept_event())
		grid.add_child(view)
	_restore_graveyard_scroll.call_deferred(graveyard_scroll, previous_scroll)

func _restore_graveyard_scroll(scroll: ScrollContainer, value: int) -> void:
	if is_instance_valid(scroll):
		scroll.scroll_vertical = value

func _available_mana(player_state: Dictionary) -> int:
	return int(player_state.get("mana", 0)) - int(player_state.get("reserved_mana", 0))

func _build_mana_orbs(player_state: Dictionary, show_reserved: bool) -> Control:
	var display := VBoxContainer.new()
	display.add_theme_constant_override("separation", 1)
	display.tooltip_text = "Orbes com borda violeta são temporários e desaparecem ao fim do turno."
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var sources: Array = player_state.get("mana_sources", [])
	var temporary_mana := int(player_state.get("temporary_mana", 0))
	var reserved := int(player_state.get("reserved_mana", 0)) if show_reserved else 0
	var used_reservations := 0
	var full_count := 0
	for source_index in range(mini(sources.size(), 10)):
		var full := bool(sources[source_index])
		if full:
			full_count += 1
		var is_available := full and used_reservations >= reserved
		if full and not is_available:
			used_reservations += 1
		var token := ManaOrb.new()
		token.filled = is_available
		token.tooltip_text = "Orbe cheio" if is_available else ("Mana reservada para as ações planejadas" if full else "Orbe vazio: enche no próximo turno")
		row.add_child(token)
	for _index in range(temporary_mana):
		var token := ManaOrb.new()
		token.temporary = true
		token.filled = used_reservations >= reserved
		if not token.filled:
			used_reservations += 1
		token.tooltip_text = "Orbe temporário cheio: desaparece ao fim do turno" if token.filled else "Orbe temporário reservado para ações planejadas"
		row.add_child(token)
	display.add_child(row)
	var count_text := "%d/%d" % [full_count, sources.size()]
	if temporary_mana > 0:
		count_text += " +%d" % temporary_mana
	var count_label := _label(count_text, 14, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	count_label.tooltip_text = "Fontes cheias / total de fontes; +N indica mana temporária neste turno."
	count_label.custom_minimum_size.x = row.get_combined_minimum_size().x
	display.add_child(count_label)
	return display

func _build_location(snapshot: Dictionary, location: int) -> PanelContainer:
	var location_names := ["LOCAL 1 · ESQUERDA", "LOCAL 2 · DIREITA"]
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var field_style := UI.box(Color.TRANSPARENT, 0)
	field_style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", field_style)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	panel.add_child(body)
	var title_row := HBoxContainer.new()
	var title := _label(location_names[location], 18, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "title_bold")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	title_row.add_child(_label("%s A RESOLVER" % ("1º" if location == 0 else "2º"), 12, UI.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, "heavy"))
	body.add_child(title_row)
	var arena := SpellDropZone.new()
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.custom_minimum_size.y = 354
	var players: Array = snapshot.get("players", [])
	var own_state: Dictionary = players[0]
	arena.configure({
		"enabled": String(snapshot.get("phase", "")) == "planning" and pending_target_action_index < 0 and pending_sacrifice_action_index < 0,
		"available_mana": _available_mana(own_state),
	})
	arena.data_dropped.connect(_on_spell_zone_drop)
	body.add_child(arena)
	var furniture := LocationFurniture.new()
	furniture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_furniture_views.append(furniture)
	arena.add_child(furniture)
	var lanes := VBoxContainer.new()
	lanes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lanes.mouse_filter = Control.MOUSE_FILTER_PASS
	lanes.add_theme_constant_override("separation", 26)
	arena.add_child(lanes)
	lanes.add_child(_build_board_lane(snapshot, 1, location, players[1]))
	lanes.add_child(_build_board_lane(snapshot, 0, location, players[0]))
	return panel

func _build_board_lane(snapshot: Dictionary, player_index: int, location: int, player_state: Dictionary) -> VBoxContainer:
	var accent := Color("#e8484a") if player_index == 0 else Color("#68a9ff")
	var players: Array = snapshot.get("players", [])
	var own_state: Dictionary = players[0]
	var available_mana := _available_mana(own_state)
	var drop_blocked := String(snapshot.get("phase", "")) != "planning" or pending_target_action_index >= 0 or pending_sacrifice_action_index >= 0
	var pending_sacrifice_location := _pending_sacrifice_location()
	var lane := VBoxContainer.new()
	lane.mouse_filter = Control.MOUSE_FILTER_PASS
	lane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lane.alignment = BoxContainer.ALIGNMENT_CENTER
	lane.add_theme_constant_override("separation", 3)
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.custom_minimum_size.y = 170
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var board: Array = player_state.get("board", [])
	var units: Array = board[location]
	for slot in range(Rules.SLOTS_PER_LOCATION):
		var unit: Variant = units[slot]
		var planned: Dictionary = {}
		if player_index == 0 and unit == null:
			for action in own_state.get("plan", []):
				if String(action.get("card_type", "")) == "creature" and int(action.get("location", -1)) == location and int(action.get("slot", -1)) == slot:
					planned = action
					break
		var view := CardView.new()
		view.inspected.connect(_inspect_card.bind(view))
		view.custom_minimum_size = Vector2(80, 113)
		view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		view.set_meta("unit_uid", int(unit.get("uid", -1)) if unit != null else -1)
		view.set_meta("board_slot", Vector3i(player_index, location, slot))
		var sacrifice_target_ready: bool = (
			unit != null and player_index == 0 and pending_sacrifice_action_index >= 0 and not combat_animating
			and game_engine.can_sacrifice_unit(0, int(unit.get("uid", -1)), pending_sacrifice_location)
		)
		view.ability_ready = sacrifice_target_ready or (
			unit != null and player_index == 0 and not combat_animating
			and pending_target_action_index < 0 and pending_sacrifice_action_index < 0
			and game_engine.activation_error(0, int(unit.get("uid", -1))) == ""
		)
		view.activated.connect(_on_field_card_activated.bind(player_index, location, slot))
		view.data_dropped.connect(_on_card_drop)
		var caption_text := "ESPAÇO %d" % (slot + 1)
		if unit == null and not planned.is_empty():
			var planned_definition: Dictionary = card_catalog.get(String(planned.get("card_id", "")), {})
			view.set_card(String(planned_definition.get("name", "")), int(planned.get("cost", planned_definition.get("cost", 0))), int(planned_definition.get("power", 0)), true, String(planned_definition.get("rules_text", "")), false, "", "PLANEJADA", false, true, String(planned_definition.get("art", "")), planned_definition)
			view.modulate = Color(1, 1, 1, 0.7)
		elif unit == null:
			view.set_card("", 0, 0, false, "", false, caption_text, "", true, false)
		else:
			var definition: Dictionary = card_catalog.get(String(unit.get("card_id", "")), {})
			var power_state: Dictionary = game_engine.get_power_breakdown(unit)
			var power := int(power_state["current_power"])
			var card_status := _status_summary(unit.get("statuses", {}))
			if _definition_has_keyword(definition, "salvaguarda"):
				card_status = "SALV" if card_status.is_empty() else card_status + " · SALV"
			if bool(unit.get("statuses", {}).get("shield", false)):
				card_status = "ESCUDO" if card_status.is_empty() else card_status + " · ESCUDO"
			if bool(unit.get("statuses", {}).get("magic_shield", false)):
				card_status = "ESC. MÁG" if card_status.is_empty() else card_status + " · ESC. MÁG"
			caption_text = String(definition.get("name", unit.get("card_id", "")))
			var is_pending_target := pending_target_action_index >= 0 and player_index == 1
			var visual_definition := definition.duplicate(true)
			var visual_statuses: Dictionary = unit.get("statuses", {}).duplicate(true)
			visual_statuses["burning_damage"] = int(Rules.status_tick_damage(visual_statuses, power)["burning"])
			visual_definition["visual_statuses"] = visual_statuses
			view.set_card(caption_text, game_engine.get_card_cost(player_index, definition, unit), power, true, String(definition.get("rules_text", "")), is_pending_target, "", card_status, true, true, String(definition.get("art", "")), visual_definition)
			if _definition_has_keyword(definition, "mobilidade") and not bool(unit.get("mobility_used", false)):
				view.show_mobility_wind()
				if player_index == 0:
					var can_move: bool = not drop_blocked and _plan_only_flight(own_state.get("plan", [])) and not bool(own_state.get("committed", false))
					view.configure_drag({"source": "mobility", "uid": int(unit.get("uid", -1))}, can_move)
			view.set_protection_shields(bool(unit.get("statuses", {}).get("shield", false)), bool(unit.get("statuses", {}).get("magic_shield", false)))
			view.set_safeguard_veil(_definition_has_keyword(definition, "salvaguarda"))
			var unit_uid := int(unit.get("uid", -1))
			if Rules.flight_level(definition) > 0:
				# Start from the state last drawn; the real state is set once in the tree so a change eases in.
				view.floating = bool(_flight_drawn.get(unit_uid, game_engine.is_airborne(unit)))
				view.set_meta("flight_target", game_engine.is_airborne(unit))
				if player_index == 0 and String(snapshot.get("phase", "")) == "planning" and not combat_animating:
					var planned_index := _planned_flight_index(unit_uid)
					var toggle := FlightToggleButton.new().setup(game_engine.is_airborne(unit), game_engine.flight_toggle_cost(unit), planned_index >= 0, game_engine.flight_toggle_error(0, unit_uid) if planned_index < 0 else "")
					toggle.pressed.connect(_on_flight_toggle_pressed.bind(unit_uid))
					view.add_child(toggle)
			if not game_engine.can_fight_in_current_combat(unit, int(snapshot.get("turn", 1))):
				var fresh_material := ShaderMaterial.new()
				fresh_material.shader = FreshUnitShader
				view.material = fresh_material
				view.add_child(CombatReadinessBadge.new())
			var base_power := int(unit.get("base_power", definition.get("power", 0)))
			var damage_marked := int(power_state["damage_marked"])
			view.damage_marked = damage_marked
			var maximum_power := int(power_state["maximum_power"])
			if damage_marked > 0 or maximum_power != base_power or power != maximum_power:
				view.add_child(PowerDamageBadge.new().setup(damage_marked, maximum_power, power, base_power))
		var drop_role := "unit_slot" if player_index == 0 else "unit_target"
		view.configure_drop(drop_role, {
			"player": player_index,
			"empty": unit == null and planned.is_empty(),
			"occupied": unit != null,
			"uid": int(unit.get("uid", -1)) if unit != null else -1,
			"location": location,
			"slot": slot,
			"available_mana": available_mana,
			"blocked": drop_blocked,
			"sacrifice_available": unit != null and game_engine.can_sacrifice_unit(0, int(unit.get("uid", -1)), pending_sacrifice_location),
			"safeguarded": unit != null and player_index == 1 and _definition_has_keyword(card_catalog.get(String(unit.get("card_id", "")), {}), "salvaguarda"),
		})
		drop_views.append(view)
		row.add_child(view)
		if view.has_meta("flight_target"):
			view.floating = bool(view.get_meta("flight_target"))
			_flight_drawn[int(view.get_meta("unit_uid", -1))] = view.floating
	row.resized.connect(_layout_board_slots.bind(row))
	_layout_board_slots.call_deferred(row)
	lane.add_child(row)
	return lane

func _build_hand(snapshot: Dictionary) -> Control:
	var panel := Control.new()
	panel.custom_minimum_size.y = 260
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var players: Array = snapshot.get("players", [])
	var own: Dictionary = players[0]
	var reserved_uids: Array = own.get("reserved_card_uids", [])
	var visible_cards: Array = []
	for card in own.get("hand", []):
		if not reserved_uids.has(int(card.get("uid", -1))):
			visible_cards.append(card)
	var available_mana := _available_mana(own)
	var sacrifice_available: bool = game_engine.has_available_sacrifice(0)
	var planning_open := not opening_hand_pending and String(snapshot.get("phase", "")) == "planning" and pending_target_action_index < 0 and pending_sacrifice_action_index < 0
	var creatures_only := false
	for planned in own.get("plan", []):
		creatures_only = creatures_only or bool(planned.get("creatures_only_prelude", false))
	for card in visible_cards:
		var card_uid := int(card.get("uid", -1))
		if reserved_uids.has(card_uid):
			continue
		var definition: Dictionary = card_catalog.get(String(card.get("card_id", "")), {})
		var cost: int = game_engine.get_card_cost(0, definition, card)
		var blocked_spell := creatures_only and Rules.canonical_card_type(definition.get("type", "")) == "spell"
		var no_target := Rules.canonical_card_type(definition.get("type", "")) == "spell" and _definition_needs_chosen_unit(definition) and not _definition_can_target_player(definition) and not _has_enemy_spell_target(snapshot, available_mana - cost)
		var sacrifice_mode: String = game_engine.get_sacrifice_mode(definition)
		var needs_sacrifice := sacrifice_mode == "required"
		var no_sacrifice: bool = needs_sacrifice and not sacrifice_available
		var can_drag: bool = planning_open and cost <= available_mana and not blocked_spell and not no_target and not no_sacrifice
		var unavailable_note := ""
		if no_sacrifice:
			unavailable_note = "SEM CRIATURA PARA SACRIFICAR"
		elif blocked_spell:
			unavailable_note = "SÓ CRIATURAS NESTE TURNO"
		elif no_target and cost <= available_mana:
			unavailable_note = "SEM ALVO VÁLIDO"
		elif pending_target_action_index >= 0:
			unavailable_note = "ALVO PENDENTE"
		elif pending_sacrifice_action_index >= 0:
			unavailable_note = "SACRIFÍCIO PENDENTE"
		elif cost > available_mana:
			unavailable_note = "MANA INSUFICIENTE"
		var view := CardView.new()
		target_hand_views[card_uid] = view
		view.inspected.connect(_inspect_card.bind(view))
		view.visible = not pending_draw_uids.has(card_uid)
		view.custom_minimum_size = Vector2(112, 150)
		view.set_card(String(definition.get("name", card.get("card_id", ""))), cost, int(definition.get("power", 0)), true, String(definition.get("rules_text", "")), false, "", unavailable_note, false, true, String(definition.get("art", "")), definition)
		view.configure_drag({
			"source": "hand_card",
			"uid": card_uid,
			"card_id": String(card.get("card_id", "")),
			"card_type": Rules.canonical_card_type(definition.get("type", "")),
			"cost": cost,
			"needs_target": _definition_needs_chosen_unit(definition),
			"can_target_player": _definition_can_target_player(definition),
			"can_target_any": bool(definition.get("can_target_any", false)),
			"needs_sacrifice": needs_sacrifice,
			"optional_sacrifice": sacrifice_mode == "optional",
			"sacrifice_same_location": bool(definition.get("sacrifice_same_location", false)),
			"sacrifice_available": sacrifice_available,
		}, can_drag)
		view.size = Vector2(112, 150)
		view.pivot_offset = Vector2(56, 150)
		panel.add_child(view)
		view.mouse_entered.connect(_hand_hover.bind(view, true))
		view.mouse_exited.connect(_hand_hover.bind(view, false))
	panel.resized.connect(_layout_hand.bind(panel))
	panel.set_meta("fan_cards", panel.get_children())
	_layout_hand.call_deferred(panel)
	return panel

## A spell that can be dropped on a player portrait: the enemy's (can_target_player) or any (can_target_any).
func _definition_can_target_player(definition: Dictionary) -> bool:
	return bool(definition.get("can_target_player", false)) or bool(definition.get("can_target_any", false))

func _has_enemy_spell_target(snapshot: Dictionary, remaining_mana: int) -> bool:
	for location in range(2):
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var unit: Variant = _board_unit(snapshot, 1, location, slot)
			if unit != null:
				var definition: Dictionary = card_catalog.get(String(unit.get("card_id", "")), {})
				if _definition_has_keyword(definition, "salvaguarda") or Rules.repulsion_level(definition) > remaining_mana:
					continue
				return true
	return false

func _layout_hand(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	var cards: Array = panel.get_meta("fan_cards", [])
	var count := cards.size()
	if count == 0:
		return
	# UCLA 2 hand scale reduced by 12%: 1.309 through seven cards, down to 1.144 at ten.
	var hand_scale := 0.88 * lerpf(1.4875, 1.3, clampf(float(count - 7) / 3.0, 0.0, 1.0))
	var card_size := Vector2(120, 170) * hand_scale
	var step := minf(card_size.x * 0.85, maxf(20.0, (panel.size.x - card_size.x - 28.0) / maxi(1, count - 1)))
	var angle := minf(5.0, 36.0 / maxi(1, count))
	for index in range(count):
		var item: Variant = cards[index]
		if not is_instance_valid(item):
			continue
		var view: Control = item
		view.custom_minimum_size = card_size
		view.size = card_size
		view.pivot_offset = Vector2(card_size.x / 2, card_size.y)
		var k := float(index) - float(count - 1) / 2.0
		var resting := Vector2(panel.size.x / 2.0 + k * step - card_size.x / 2, 8.0 + k * k * 1.4)
		view.set_meta("fan_pos", resting)
		view.set_meta("fan_rotation", deg_to_rad(k * angle))
		if not bool(view.get_meta("fan_hover", false)):
			view.position = resting
			view.rotation = deg_to_rad(k * angle)

func _hand_hover(view: Control, active: bool) -> void:
	if not is_instance_valid(view) or not view.has_meta("fan_pos"):
		return
	view.set_meta("fan_hover", active)
	view.z_index = 10 if active else 0
	var tween := view.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(view, "position", view.get_meta("fan_pos") + Vector2(0, -35 if active else 0), 0.14)
	tween.tween_property(view, "rotation", 0.0 if active else view.get_meta("fan_rotation"), 0.14)
	tween.tween_property(view, "scale", Vector2(1.15, 1.15) if active else Vector2.ONE, 0.14)

func _build_planning_controls(snapshot: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 66
	row.add_theme_constant_override("separation", 9)
	var snapshot_players: Array = snapshot.get("players", [])
	var plan: Array = snapshot_players[0].get("plan", [])
	if not opening_hand_pending and String(snapshot.get("phase", "")) != "game_over":
		var leave := _button("MENU", false)
		leave.tooltip_text = "Abandonar a partida e voltar ao menu principal."
		leave.pressed.connect(_confirm_leave_match)
		row.add_child(leave)
	var prompt := _current_prompt(snapshot, plan)
	if opening_hand_pending:
		prompt = status_message if not status_message.is_empty() else "Mão inicial: escolha se quer manter ou trocar as três cartas."
	var status := _label(prompt, 14, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, "bold")
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(status)
	if opening_hand_pending:
		return row
	if _pending_sacrifice_is_optional():
		var skip_sacrifice := _button("SEM SACRIFÍCIO", false)
		skip_sacrifice.tooltip_text = "Jogar a carta sem sacrificar nenhuma criatura."
		skip_sacrifice.pressed.connect(_skip_pending_sacrifice)
		row.add_child(skip_sacrifice)
	var undo := _button("DESFAZER ÚLTIMA", false)
	undo.disabled = String(snapshot.get("phase", "")) != "planning" or plan.is_empty()
	undo.pressed.connect(_undo_last_action)
	row.add_child(undo)
	var is_game_over := String(snapshot.get("phase", "")) == "game_over"
	var confirm_text := "VOLTAR AO MENU" if is_game_over else "CONFIRMAR AÇÕES E RESOLVER"
	var confirm := _button(confirm_text, true)
	var target_pending := pending_target_action_index >= 0
	target_pending = target_pending or pending_sacrifice_action_index >= 0
	for action in plan:
		target_pending = target_pending or bool(action.get("awaiting_target", false))
		target_pending = target_pending or bool(action.get("awaiting_sacrifice", false))
	confirm.disabled = (String(snapshot.get("phase", "")) != "planning" or target_pending) and not is_game_over
	confirm.set_meta("rule_disabled", confirm.disabled)
	confirm.pressed.connect(_build_menu if is_game_over else _on_confirm_turn)
	row.add_child(confirm)
	confirm_button = confirm
	_refresh_confirm_lock()
	return row

## Keeps the confirm button disabled while any resolution animation is playing.
func _refresh_confirm_lock() -> void:
	if not is_instance_valid(confirm_button):
		return
	confirm_button.disabled = bool(confirm_button.get_meta("rule_disabled", false)) or combat_animating or turn_resolving or online_request_pending

func _pending_sacrifice_is_optional() -> bool:
	if pending_sacrifice_action_index < 0:
		return false
	var plan: Array = game_engine.get_snapshot(0).get("players", [])[0].get("plan", [])
	if pending_sacrifice_action_index >= plan.size():
		return false
	return bool(plan[pending_sacrifice_action_index].get("sacrifice_optional", false))

func _pending_sacrifice_location() -> int:
	if pending_sacrifice_action_index < 0:
		return -1
	var plan: Array = game_engine.get_snapshot(0).get("players", [])[0].get("plan", [])
	if pending_sacrifice_action_index >= plan.size():
		return -1
	var action: Dictionary = plan[pending_sacrifice_action_index]
	var definition: Dictionary = card_catalog.get(String(action.get("card_id", "")), {})
	return int(action.get("location", -1)) if bool(definition.get("sacrifice_same_location", false)) else -1

func _skip_pending_sacrifice() -> void:
	var result: Dictionary = await _game_action("skip_action_sacrifice", [pending_sacrifice_action_index])
	if bool(result.get("ok", false)):
		pending_sacrifice_action_index = -1
		status_message = "Jogada sem sacrifício."
	else:
		status_message = "Não foi possível dispensar o sacrifício: %s" % " ".join(result.get("errors", []))
	_render_game()

func _add_opening_hand_controls() -> void:
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 50
	add_child(blocker)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 9)
	blocker.add_child(buttons)
	var exchange := _button("MULLIGAR", false)
	exchange.focus_mode = Control.FOCUS_NONE
	exchange.tooltip_text = "Troque as três cartas da mão inicial, uma vez e sem penalidade."
	exchange.pressed.connect(_on_mulligan)
	buttons.add_child(exchange)
	var keep := _button("MANTER MÃO", true)
	keep.focus_mode = Control.FOCUS_NONE
	keep.pressed.connect(_keep_opening_hand)
	buttons.add_child(keep)
	buttons.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	buttons.offset_right = -16
	buttons.offset_left = -16 - buttons.get_combined_minimum_size().x
	buttons.offset_bottom = -43
	buttons.offset_top = -109

func _keep_opening_hand() -> void:
	if combat_animating or not opening_hand_pending:
		return
	opening_hand_pending = false
	status_message = "Mão inicial mantida."
	_render_game()

func _on_mulligan() -> void:
	if combat_animating or not opening_hand_pending:
		return
	var event_start: int = game_engine.state.get("events", []).size()
	var result: Dictionary = game_engine.mulligan_initial_hand(0)
	if not bool(result.get("ok", false)):
		status_message = "Não foi possível trocar a mão: %s" % " ".join(result.get("errors", []))
		_render_game()
		return
	status_message = "Mão trocada: 3 cartas sorteadas novamente, sem penalidade."
	_mark_pending_draws(event_start)
	_append_new_events()
	_render_game()
	await _animate_draw_events(event_start, "mulligan")
	opening_hand_pending = false
	_render_game()

func _build_event_log() -> Control:
	var label := _label(" · ".join(event_log.slice(maxi(0, event_log.size() - 4))), 12, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, "bold")
	label.custom_minimum_size.y = 22
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

func _current_prompt(snapshot: Dictionary, plan: Array) -> String:
	if String(snapshot.get("phase", "")) == "game_over":
		var winner := int(snapshot.get("winner", -1))
		return "EMPATE" if winner == 2 else ("VOCÊ VENCEU!" if winner == 0 else "O OPONENTE VENCEU" if online_mode else "A IA VENCEU")
	if pending_target_action_index >= 0:
		return "A criatura está no espaço escolhido. Agora selecione o alvo do Ao Entrar antes de continuar."
	if pending_sacrifice_action_index >= 0:
		if _pending_sacrifice_is_optional():
			var location_note := " neste Local" if _pending_sacrifice_location() >= 0 else ""
			return "Clique em outra criatura sua%s para sacrificá-la, ou em SEM SACRIFÍCIO para jogar sem sacrificar. O sacrifício é mostrado agora só para você; o adversário vê na resolução." % location_note
		return "Clique em outra criatura sua no campo para sacrificá-la como custo. O sacrifício é mostrado agora só para você; o adversário vê na resolução."
	if not status_message.is_empty():
		return status_message
	if plan.is_empty():
		return "Arraste criaturas para espaços, feitiços sem alvo para o campo e feitiços com alvo para uma criatura inimiga. Sua mão fica privada até ambos confirmarem."
	var queued_names: Array[String] = []
	for action in plan:
		queued_names.append(String(card_catalog.get(String(action.get("card_id", "")), {}).get("name", action.get("card_id", ""))))
	return "No plano (%d): %s · continue arrastando ou confirme para revelar junto com %s." % [plan.size(), ", ".join(queued_names), "o oponente" if online_mode else "a IA"]

func _on_field_card_activated(player_index: int, location: int, slot: int) -> void:
	var snapshot: Dictionary = game_engine.get_snapshot(0)
	if String(snapshot.get("phase", "")) == "planning" and pending_sacrifice_action_index >= 0:
		if player_index != 0:
			return
		var own_target: Variant = _board_unit(snapshot, player_index, location, slot)
		if own_target == null:
			return
		var own_plan: Array = snapshot.get("players", [])[0].get("plan", [])
		if pending_sacrifice_action_index >= own_plan.size() or int(own_target.get("uid", -1)) == int(own_plan[pending_sacrifice_action_index].get("card_uid", -2)):
			return
		var sacrifice_result: Dictionary = await _game_action("set_action_sacrifice", [pending_sacrifice_action_index, int(own_target.get("uid", -1))])
		if bool(sacrifice_result.get("ok", false)):
			pending_sacrifice_action_index = -1
			status_message = "%s reservado como sacrifício. O custo será pago ao revelar os planos." % String(card_catalog.get(String(own_target.get("card_id", "")), {}).get("name", "A criatura"))
		else:
			status_message = "Sacrifício inválido: %s" % " ".join(sacrifice_result.get("errors", []))
		_render_game()
		return
	if String(snapshot.get("phase", "")) != "planning" or pending_target_action_index < 0 or player_index != 1:
		var unit: Variant = _board_unit(snapshot, player_index, location, slot)
		if unit != null:
			var definition: Dictionary = card_catalog.get(String(unit.get("card_id", "")), {})
			var power := int(game_engine.get_power_breakdown(unit)["current_power"])
			_open_card_overlay(definition, game_engine.get_card_cost(player_index, definition, unit), power, _status_summary(unit.get("statuses", {})), int(unit.get("uid", -1)) if player_index == 0 else -1)
		return
	var target: Variant = _board_unit(snapshot, player_index, location, slot)
	if target == null:
		return
	var target_definition: Dictionary = card_catalog.get(String(target.get("card_id", "")), {})
	if _definition_has_keyword(target_definition, "salvaguarda"):
		status_message = "Salvaguarda impede escolher essa criatura como alvo."
		_render_game()
		return
	var result: Dictionary = await _game_action("set_action_targets", [pending_target_action_index, [{"kind":"unit","uid":int(target.get("uid", -1))}]])
	if bool(result.get("ok", false)):
		pending_target_action_index = -1
		status_message = "Alvo do Ao Entrar escolhido. A criatura já está reservada no plano."
	else:
		status_message = "Alvo inválido: %s" % " ".join(result.get("errors", []))
	_render_game()

func _on_card_drop(payload: Dictionary, role: String, context: Dictionary) -> void:
	if String(game_engine.get_snapshot(0).get("phase", "")) != "planning" or pending_target_action_index >= 0 or pending_sacrifice_action_index >= 0:
		return
	if String(payload.get("source", "")) == "mobility":
		if role == "unit_slot":
			_queue_mobility_drop(int(payload.get("uid", -1)), int(context.get("location", -1)), int(context.get("slot", -1)))
		return
	var action: Dictionary = {"card_uid":int(payload.get("uid", -1)),"targets":[]}
	match role:
		"unit_slot":
			if String(payload.get("card_type", "")) == "spell" and bool(payload.get("can_target_any", false)) and bool(payload.get("needs_target", false)):
				if not bool(context.get("occupied", false)):
					return
				action["targets"] = [{"kind":"unit","uid":int(context.get("uid", -1))}]
				_queue_dropped_card(payload, action)
				return
			if String(payload.get("card_type", "")) != "creature":
				return
			action["location"] = int(context.get("location", -1))
			action["slot"] = int(context.get("slot", -1))
			if bool(payload.get("needs_target", false)) and game_engine.has_selectable_enemy_unit(0):
				action["defer_target"] = true
			if bool(payload.get("needs_sacrifice", false)):
				if bool(context.get("occupied", false)):
					action["sacrifice_uid"] = int(context.get("uid", -1))
				else:
					action["defer_sacrifice"] = true
			elif bool(payload.get("optional_sacrifice", false)):
				# Dropping on an ally sacrifices it; an empty slot asks, with the option to skip.
				if bool(context.get("occupied", false)):
					action["sacrifice_uid"] = int(context.get("uid", -1))
				elif game_engine.has_available_sacrifice(0, int(context.get("location", -1)) if bool(payload.get("sacrifice_same_location", false)) else -1):
					action["defer_sacrifice"] = true
		"unit_target":
			if String(payload.get("card_type", "")) != "spell" or not bool(payload.get("needs_target", false)):
				return
			action["targets"] = [{"kind":"unit","uid":int(context.get("uid", -1))}]
		_:
			return
	_queue_dropped_card(payload, action)

func _queue_mobility_drop(uid: int, location: int, slot: int) -> void:
	var movement: Dictionary = await _game_action("queue_mobility", [uid, location, slot])
	status_message = "Mobilidade planejada." if movement.get("ok", false) else " ".join(movement.get("errors", []))
	_render_game()

func _on_spell_zone_drop(payload: Dictionary) -> void:
	if String(game_engine.get_snapshot(0).get("phase", "")) != "planning" or pending_target_action_index >= 0 or pending_sacrifice_action_index >= 0:
		return
	if String(payload.get("card_type", "")) != "spell" or bool(payload.get("needs_target", false)):
		return
	var definition: Dictionary = card_catalog.get(String(payload.get("card_id", "")), {})
	if game_engine._requires_chosen_location(definition):
		var prompt := preload("res://scripts/ui/location_choice.gd").new()
		prompt.definition = definition
		prompt.snapshot = game_engine.get_snapshot(0)
		prompt.chosen.connect(func(location: int):
			_queue_dropped_card(payload, {"card_uid":int(payload.get("uid", -1)), "targets":[], "location":location})
		)
		add_child(prompt)
		return
	_queue_dropped_card(payload, {"card_uid":int(payload.get("uid", -1)),"targets":[]})

func _on_player_hud_drop(payload: Dictionary, player_index: int) -> void:
	if not bool(payload.get("can_target_player", false)) or String(payload.get("card_type", "")) != "spell":
		return
	if player_index != 1 and not bool(payload.get("can_target_any", false)):
		return
	var action := {"card_uid":int(payload.get("uid", -1)), "targets":[{"kind":"player", "index":player_index}]}
	_queue_dropped_card(payload, action)

## Optional-effect overlay (big card + ATIVAR / PULAR EFEITO). Records the answer under `key` and re-enters the queueing flow.
func _ask_optional_effect(payload: Dictionary, detail: String, key: String, action: Dictionary) -> void:
	var definition: Dictionary = card_catalog.get(String(payload.get("card_id", "")), {})
	var prompt := OptionalEffectPrompt.new()
	prompt.definition = definition.duplicate(true)
	prompt.cost = int(definition.get("cost", 0))
	prompt.power = int(definition.get("power", 0))
	prompt.detail_text = detail
	prompt.answered = func(activate: bool):
		action[key] = activate
		_queue_dropped_card(payload, action)
	add_child(prompt)

func _queue_dropped_card(payload: Dictionary, action: Dictionary) -> void:
	if String(payload.get("card_id", "")) == "eletroad" and not action.has("use_prelude"):
		var players: Array = game_engine.get_snapshot(0).get("players", [])
		if players.size() == 2 and players[0].get("mana_sources", []).size() > players[1].get("mana_sources", []).size():
			_ask_optional_effect(payload, "Ganhe 1 orbe de mana temporário. Neste turno só poderá jogar criaturas.", "use_prelude", action)
			return
	if String(payload.get("card_id", "")) == "voltexz" and not action.has("use_entry_effect"):
		_ask_optional_effect(payload, "Gaste toda a mana restante para fortalecer as outras criaturas aliadas neste Local em 2 por mana gasta (mín. 2).", "use_entry_effect", action)
		return
	var result: Dictionary = await _game_action("queue_action", [action])
	if bool(result.get("ok", false)):
		var card_id := String(payload.get("card_id", ""))
		var card_name := String(card_catalog.get(card_id, {}).get("name", card_id))
		if bool(action.get("defer_target", false)):
			var players: Array = game_engine.get_snapshot(0).get("players", [])
			pending_target_action_index = players[0].get("plan", []).size() - 1
			status_message = "%s está reservado no espaço escolhido. Agora escolha o alvo do Ao Entrar." % card_name
		elif bool(action.get("defer_sacrifice", false)):
			var sacrifice_players: Array = game_engine.get_snapshot(0).get("players", [])
			pending_sacrifice_action_index = sacrifice_players[0].get("plan", []).size() - 1
			if _pending_sacrifice_is_optional():
				var location_note := " neste Local" if _pending_sacrifice_location() >= 0 else ""
				status_message = "%s entrou no plano. Clique numa criatura aliada%s para sacrificá-la ou em SEM SACRIFÍCIO." % [card_name, location_note]
			else:
				status_message = "%s saiu da mão e entrou no plano. Escolha outra criatura aliada para sacrificar." % card_name
		elif action.has("sacrifice_uid"):
			status_message = "%s foi planejado no espaço da criatura sacrificada." % card_name
		else:
			status_message = "%s saiu da mão e foi adicionada ao plano." % card_name
	else:
		status_message = "Não foi possível jogar: %s" % " ".join(result.get("errors", []))
	call_deferred("_render_game")

func _undo_last_action() -> void:
	var snapshot: Dictionary = game_engine.get_snapshot(0)
	var plan: Array = snapshot.get("players", [])[0].get("plan", [])
	if plan.is_empty():
		return
	var result: Dictionary = await _game_action("unqueue_action", [plan.size() - 1])
	status_message = "Última ação removida." if bool(result.get("ok", false)) else "Não foi possível desfazer essa ação."
	if pending_target_action_index == plan.size() - 1:
		pending_target_action_index = -1
	if pending_sacrifice_action_index == plan.size() - 1:
		pending_sacrifice_action_index = -1
	_render_game()

func _on_confirm_turn(skip_hand_limit_warning: bool = false) -> void:
	if String(game_engine.get_snapshot(0).get("phase", "")) != "planning":
		return
	if pending_target_action_index >= 0 or pending_sacrifice_action_index >= 0:
		status_message = "Complete a seleção pendente antes de confirmar o turno."
		_render_game()
		return
	if combat_animating or turn_resolving:
		return
	if not skip_hand_limit_warning and not hand_limit_warning_open:
		var own_state: Dictionary = game_engine.get_snapshot(0).get("players", [])[0]
		var hand: Array = own_state.get("hand", [])
		if hand.size() >= Rules.MAX_HAND_SIZE:
			var warning := HandLimitWarning.new()
			warning.hand_size = hand.size()
			warning.hand_limit = Rules.MAX_HAND_SIZE
			warning.confirmed.connect(func():
				hand_limit_warning_open = false
				_on_confirm_turn(true)
			)
			warning.cancelled.connect(func(): hand_limit_warning_open = false)
			hand_limit_warning_open = true
			add_child(warning)
			return
	var combat_event_start: int = game_engine.state.get("events", []).size()
	if online_mode:
		turn_resolving = true
		var committed := await _game_action("commit_plan", [])
		if not bool(committed.get("ok", false)):
			turn_resolving = false
			status_message = " ".join(committed.get("errors", []))
		else:
			status_message = "Plano confirmado. Aguardando o oponente…"
		_render_game()
		return
	_plan_ai()
	var ai_commit: Dictionary = game_engine.commit_plan(1)
	if not bool(ai_commit.get("ok", false)):
		status_message = "A IA não conseguiu confirmar o plano."
		_render_game()
		return
	var player_commit: Dictionary = game_engine.commit_plan(0)
	if not bool(player_commit.get("ok", false)):
		status_message = "Não foi possível confirmar: %s" % " ".join(player_commit.get("errors", []))
		_render_game()
		return
	status_message = ""
	turn_resolving = true
	await _replay_resolved_turn(combat_event_start)

func _replay_resolved_turn(combat_event_start: int) -> void:
	await _resolve_pending_discards_ui()
	_mark_pending_draws(combat_event_start)
	var preparation_start := combat_event_start
	var events: Array = game_engine.state.get("events", [])
	for index in range(combat_event_start - 1, -1, -1):
		if String(events[index].get("type", "")) == "turn_started":
			preparation_start = index + 1
			break
	await _animate_draw_events(preparation_start, "preparation")
	await _animate_mobility_replay(combat_event_start)
	await _animate_flight_toggles(combat_event_start)
	await _animate_sacrifice_replay(combat_event_start)
	await _animate_creature_entries(combat_event_start)
	await _animate_draw_events(combat_event_start, "effects")
	var turn_start_event_index := int(game_engine.state.get("events", []).size())
	var resolved_events: Array = game_engine.state.get("events", [])
	for index in range(combat_event_start, resolved_events.size()):
		if String(resolved_events[index].get("type", "")) == "turn_started":
			turn_start_event_index = index
			break
	await _animate_effect_events(combat_event_start, turn_start_event_index)
	await _animate_shield_block_events(combat_event_start)
	await _animate_freeze_events(combat_event_start)
	await _animate_combat_events(combat_event_start)
	await _animate_turn_start_effect_events(combat_event_start)
	await _animate_status_ticks(combat_event_start)
	_append_new_events()
	_render_game()
	await _animate_resurrections(combat_event_start)
	await _animate_draw_events(combat_event_start, "turn")
	turn_resolving = false

func _animate_resurrections(event_start: int) -> void:
	var returns: Array[Dictionary] = []
	for event in game_engine.state.get("events", []).slice(event_start):
		if String(event.get("type", "")) == "unit_returned":
			returns.append(event["data"])
	if returns.is_empty():
		return
	var views := {}
	for view in drop_views:
		views[int(view.get_meta("unit_uid", -1))] = view
	for data in returns:
		var view: Control = views.get(int(data.get("uid", -1)))
		if is_instance_valid(view):
			view.modulate.a = 0.0
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 100
	add_child(blocker)
	await get_tree().process_frame
	await get_tree().process_frame
	for data in returns:
		var view: Control = views.get(int(data.get("uid", -1)))
		if not is_instance_valid(view):
			continue
		var spectral := String(data.get("card_id", "")) == "jeff_the_death"
		var tint := Color("#a58aff") if spectral else Color("#76d6ae")
		var destination := get_global_transform().affine_inverse() * (view.get_global_transform() * (view.size / 2.0))
		var grave: Control = graveyard_views.get(int(data.get("player", -1)))
		if is_instance_valid(grave):
			var origin := get_global_transform().affine_inverse() * (grave.get_global_transform() * (grave.size / 2.0))
			var shot := EffectShot.new().setup(origin, destination, "summon", tint)
			add_child(shot)
			await get_tree().create_timer(shot.charge + shot.flight).timeout
		var burst := SummonBurst.new().setup(destination, view.size.x, tint)
		add_child(burst)
		await get_tree().create_timer(burst.impact_time).timeout
		var previous_material := view.material
		var reveal := ShaderMaterial.new()
		reveal.shader = DissolveShader
		reveal.set_shader_parameter("size", view.size)
		reveal.set_shader_parameter("edge_color", tint)
		reveal.set_shader_parameter("resurrection", true)
		reveal.set_shader_parameter("spectral", spectral)
		reveal.set_shader_parameter("progress", 1.0)
		view.material = reveal
		view.modulate.a = 1.0
		var tween := create_tween()
		tween.tween_property(reveal, "shader_parameter/progress", 0.0, 0.52 if spectral else 0.63).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		await tween.finished
		view.material = previous_material
	blocker.queue_free()

func _animate_mobility_replay(event_start: int) -> void:
	for event in game_engine.state.get("events", []).slice(event_start):
		if String(event.get("type", "")) != "mobility_resolved":
			continue
		var data: Dictionary = event.get("data", {})
		if int(data.get("player", -1)) == 0:
			continue
		combat_animating = true
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "resolving_actions"
		for owner in range(2):
			combat_visual_snapshot["players"][owner]["board"] = data.boards[owner].duplicate(true)
			combat_visual_snapshot["players"][owner]["plan"] = []
		_render_game()
		await get_tree().process_frame
		await get_tree().process_frame
		var source: Control = null
		var destination: Control = null
		for view in drop_views:
			var ctx: Dictionary = view.drop_context
			if int(view.get_meta("unit_uid", -1)) == int(data.uid):
				source = view
			if int(ctx.get("player", -1)) == int(data.player) and int(ctx.get("location", -1)) == int(data.location) and int(ctx.get("slot", -1)) == int(data.slot):
				destination = view
		if is_instance_valid(source) and is_instance_valid(destination):
			source.z_index = 50
			var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(source, "global_position", destination.global_position, 0.75)
			await tween.finished
			await get_tree().create_timer(0.25).timeout
	combat_visual_snapshot = {}
	combat_animating = false

## Voo: planned take-offs and landings of both players happen together at the reveal.
## The boards before the first toggle are drawn, then every toggled view eases to its
## new height (FieldCardView spawns the wind/dust bursts).
func _animate_flight_toggles(event_start: int) -> void:
	var toggles: Array[Dictionary] = []
	for event in game_engine.state.get("events", []).slice(event_start):
		if String(event.get("type", "")) != "flight_toggled":
			continue
		var data: Dictionary = event.get("data", {})
		if String(data.get("cause", "")) == "toggle":
			toggles.append(data)
	if toggles.is_empty():
		return
	combat_animating = true
	combat_visual_snapshot = game_engine.get_snapshot(0)
	combat_visual_snapshot["phase"] = "resolving_actions"
	for owner in range(2):
		combat_visual_snapshot["players"][owner]["board"] = toggles[0].boards[owner].duplicate(true)
		combat_visual_snapshot["players"][owner]["plan"] = []
	_render_game()
	await get_tree().process_frame
	await get_tree().process_frame
	for data in toggles:
		var uid := int(data.get("uid", -1))
		_flight_drawn[uid] = bool(data.get("flying", false))
		for view in drop_views:
			if int(view.get_meta("unit_uid", -1)) == uid and "floating" in view:
				view.floating = bool(data.get("flying", false))
	await get_tree().create_timer(1.05).timeout
	combat_visual_snapshot = {}
	combat_animating = false

## UCLA Card 2 "play" motion: each revealed enemy creature leaves the opponent's hand
## face up, arcs to its slot and lands with a small bounce. Our planned creatures are
## already shown in their slots, so they only solidify and bounce in the same order.
const ENTRY_FLIGHT_TIME := 0.42
const ENTRY_ARC_HEIGHT := 70.0
const ENTRY_STAGGER := 0.45

func _animate_creature_entries(event_start: int) -> void:
	var entries: Array = []
	var early_summons: Array = []
	var summons_before_entry: Array = []
	var boards: Array = []
	var life: Array = []
	for event in game_engine.state.get("events", []).slice(event_start):
		var event_type := String(event.get("type", ""))
		if event_type == "location_combat_started":
			break
		var data: Dictionary = event.get("data", {})
		if event_type == "unit_entered" and bool(data.get("token", false)):
			summons_before_entry.append(data)
			continue
		if event_type != "unit_entered" or not data.has("boards"):
			continue
		early_summons.append_array(summons_before_entry)
		summons_before_entry.clear()
		entries.append(data)
		boards = data["boards"]
		life = data.get("life", [])
	if entries.is_empty() or boards.size() != 2:
		return
	combat_animating = true
	combat_visual_snapshot = game_engine.get_snapshot(0)
	combat_visual_snapshot["phase"] = "resolving_creatures"
	for owner in range(2):
		combat_visual_snapshot["players"][owner]["board"] = boards[owner].duplicate(true)
		combat_visual_snapshot["players"][owner]["plan"] = []
		if life.size() == 2:
			combat_visual_snapshot["players"][owner]["life"] = int(life[owner])
	_render_game()
	var views: Dictionary = {}
	for view in drop_views:
		var uid := int(view.get_meta("unit_uid", -1))
		if uid >= 0:
			views[uid] = view
	# Hide the newcomers before the first frame so nothing pops in ahead of its flight.
	for data in entries:
		var view: Control = views.get(int(data.get("uid", -1)))
		if is_instance_valid(view):
			view.modulate.a = 0.0 if int(data.get("player", -1)) == 1 else 0.7
	var visible_summons: Array = []
	for data in early_summons:
		var token: Control = views.get(int(data.get("uid", -1)))
		if is_instance_valid(token):
			token.modulate.a = 0.0
			visible_summons.append(data)
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 100
	add_child(blocker)
	await get_tree().process_frame
	await get_tree().process_frame
	var last: Tween
	var delay := 0.0
	for data in entries:
		var view: Control = views.get(int(data.get("uid", -1)))
		if not is_instance_valid(view):
			continue
		if int(data.get("player", -1)) == 1:
			last = _fly_enemy_entry(view, delay)
		else:
			last = _solidify_own_entry(view, delay)
		delay += ENTRY_STAGGER
	if last != null:
		await last.finished
	if not visible_summons.is_empty():
		await _play_token_summons(visible_summons)
	await get_tree().create_timer(0.2).timeout
	blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

## Tokens summoned by effects (Esqueleto Guerreiro, Espírito Choroso...) never go through the creature-entry replay,
## so each one gets its own beat here: the slot charges, flashes, and the card materialises inside the burst.
## The ghost card stays in place until the next render, which already contains the real token.
## Tokens of the same effect (consecutive summons with the same source) appear together; with
## group_by_source false (simultaneous combat deaths) the whole batch plays at once.
func _play_token_summons(summons: Array, group_by_source: bool = true) -> void:
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 100
	add_child(blocker)
	await get_tree().process_frame
	var groups: Array = []
	var last_source := ""
	for data in summons:
		var source_id := "%d|%s" % [int(data.get("source_uid", -1)), String(data.get("source_card", ""))]
		if groups.is_empty() or (group_by_source and source_id != last_source):
			groups.append([])
		groups.back().append(data)
		last_source = source_id
	for group in groups:
		var tracker := {"pending": group.size()}
		for data in group:
			_play_one_token_summon(data, tracker)
		while int(tracker["pending"]) > 0:
			await get_tree().process_frame
		await get_tree().create_timer(0.15).timeout
	blocker.queue_free()

func _play_one_token_summon(data: Dictionary, tracker: Dictionary) -> void:
	var slot_key := Vector3i(int(data.get("player", -1)), int(data.get("location", -1)), int(data.get("slot", -1)))
	var slot_view: Control = null
	var source_view: Control = null
	var source_slot: Control = null
	var source_uid := int(data.get("source_uid", -1))
	var source_key := Vector3i(int(data.get("source_player", -1)), int(data.get("source_location", -1)), int(data.get("source_slot", -1)))
	for view in drop_views:
		if not is_instance_valid(view):
			continue
		var view_key: Vector3i = view.get_meta("board_slot", Vector3i(-1, -1, -1))
		if view_key == slot_key:
			slot_view = view
		if source_uid >= 0 and int(view.get_meta("unit_uid", -1)) == source_uid:
			source_view = view
		if source_key.x >= 0 and view_key == source_key:
			source_slot = view
	if not is_instance_valid(source_view):
		source_view = source_slot
	var definition: Dictionary = card_catalog.get(String(data.get("card_id", "")), {})
	if slot_view == null or definition.is_empty():
		tracker["pending"] = int(tracker["pending"]) - 1
		return
	var center := get_global_transform().affine_inverse() * (slot_view.get_global_transform() * (slot_view.size / 2.0))
	var ghost := CardView.new()
	ghost.size = slot_view.size
	ghost.custom_minimum_size = slot_view.size
	ghost.position = center - slot_view.size / 2.0
	ghost.pivot_offset = slot_view.size / 2.0
	ghost.z_index = 110
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.modulate.a = 0.0
	ghost.scale = Vector2.ONE * 0.6
	ghost.set_card(String(definition.get("name", "")), int(definition.get("cost", 0)), int(definition.get("power", 0)), true, "", false, "", "", false, true, String(definition.get("art", "")), definition)
	add_child(ghost)
	var tint := _summon_tint(definition)
	if is_instance_valid(source_view):
		var origin := get_global_transform().affine_inverse() * (source_view.get_global_transform() * (source_view.size / 2.0))
		var shot := EffectShot.new().setup(origin, center, "summon", tint)
		add_child(shot)
		await get_tree().create_timer(shot.charge + shot.flight).timeout
	var burst := SummonBurst.new().setup(center, slot_view.size.x, tint)
	add_child(burst)
	var tween := create_tween()
	tween.tween_interval(burst.impact_time)
	tween.tween_property(ghost, "modulate:a", 1.0, 0.14)
	tween.parallel().tween_property(ghost, "scale", Vector2.ONE * 1.12, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(ghost, "scale", Vector2.ONE, 0.12)
	await tween.finished
	await get_tree().create_timer(maxf(0.01, burst.duration - burst.elapsed)).timeout
	tracker["pending"] = int(tracker["pending"]) - 1

func _summon_tint(definition: Dictionary) -> Color:
	var domains := Rules.card_domains(definition)
	var kind := String(domains[0]) if not domains.is_empty() else "neutra"
	if kind == "trevas":
		return Color("#7fe0b8") # the dark grey glow would vanish on the board; necrotic green reads
	return Color(String(CardFace.STYLES.get(kind, CardFace.STYLES["neutra"])["glow"]))

func _fly_enemy_entry(view: Control, delay: float) -> Tween:
	var ghost := CardView.new()
	ghost.size = view.size
	ghost.custom_minimum_size = view.size
	ghost.pivot_offset = view.size / 2.0
	ghost.z_index = 110
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.visible = false
	var definition: Dictionary = view.card_definition
	ghost.set_card(view.card_name, view.mana_cost, view.card_power, true, "", false, "", "", false, true, String(definition.get("art", "")), definition)
	add_child(ghost)
	# The opponent's hand sits where its drawn cards land (see _animate_draw_events).
	var from := Vector2(size.x / 2 + 140, 30)
	var to := get_global_transform().affine_inverse() * (view.get_global_transform() * (view.size / 2.0))
	var from_scale := 96.0 / maxf(1.0, view.size.x)
	_apply_entry_pose(0.0, ghost, from, to, from_scale)
	view.pivot_offset = view.size / 2.0
	var tween := create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_callback(ghost.show)
	tween.tween_method(_apply_entry_pose.bind(ghost, from, to, from_scale), 0.0, 1.0, ENTRY_FLIGHT_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_land_enemy_entry.bind(ghost, view))
	tween.tween_property(view, "scale", Vector2.ONE * 1.1, 0.06)
	tween.tween_property(view, "scale", Vector2.ONE, 0.1)
	return tween

func _apply_entry_pose(t: float, ghost: Control, from: Vector2, to: Vector2, from_scale: float) -> void:
	if not is_instance_valid(ghost):
		return
	var center := from.lerp(to, t)
	center.y -= ENTRY_ARC_HEIGHT * 4.0 * t * (1.0 - t)
	ghost.position = center - ghost.size / 2.0
	ghost.scale = Vector2.ONE * lerpf(from_scale, 1.0, t)

func _land_enemy_entry(ghost: Control, view: Control) -> void:
	if is_instance_valid(ghost):
		ghost.queue_free()
	if is_instance_valid(view):
		view.modulate.a = 1.0

func _solidify_own_entry(view: Control, delay: float) -> Tween:
	view.pivot_offset = view.size / 2.0
	var tween := create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(view, "modulate:a", 1.0, 0.18)
	tween.tween_property(view, "scale", Vector2.ONE * 1.1, 0.06)
	tween.tween_property(view, "scale", Vector2.ONE, 0.1)
	return tween

## Voo for the AI: a grounded flyer facing a stronger ground creature takes off to dodge it
## (both then hit the face); an airborne flyer lands when the ground creature in front is
## weaker, to win the clash. Mobility moves are planned first, so the column is final.
func _plan_ai_flight() -> void:
	var snapshot: Dictionary = game_engine.get_snapshot(1)
	var players: Array = snapshot.get("players", [])
	if players.size() != 2:
		return
	for location in range(2):
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var unit: Variant = players[1]["board"][location][slot]
			if unit == null or Rules.flight_level(card_catalog.get(String(unit.get("card_id", "")), {})) <= 0:
				continue
			if not String(game_engine.flight_toggle_error(1, int(unit.uid))).is_empty():
				continue
			var foe: Variant = players[0]["board"][location][slot]
			if foe == null or game_engine.is_airborne(foe):
				continue
			var own_power := _current_power(unit)
			var foe_power := _current_power(foe)
			var airborne: bool = game_engine.is_airborne(unit)
			if (not airborne and foe_power > own_power) or (airborne and foe_power < own_power):
				game_engine.queue_flight_toggle(1, int(unit.uid))

## Mirrors queue_mobility: Mobilidade must come first, but planned Voo toggles do not count.
func _plan_only_flight(plan: Array) -> bool:
	for action in plan:
		if String(action.get("kind", "")) != "flight_toggle":
			return false
	return true

func _plan_ai() -> void:
	var mobility_snapshot: Dictionary = game_engine.get_snapshot(1)
	var mobility_players: Array = mobility_snapshot.get("players", [])
	if mobility_players.size() == 2:
		var moved := false
		for location in range(2):
			for slot in range(Rules.SLOTS_PER_LOCATION):
				var unit: Variant = mobility_players[1]["board"][location][slot]
				if unit == null or bool(unit.get("mobility_used", false)) or not _definition_has_keyword(card_catalog.get(String(unit.get("card_id", "")), {}), "mobilidade"):
					continue
				if mobility_players[0]["board"][location][slot] == null:
					continue
				for destination in range(Rules.SLOTS_PER_LOCATION):
					if mobility_players[1]["board"][1 - location][destination] == null and mobility_players[0]["board"][1 - location][destination] == null:
						moved = bool(game_engine.queue_mobility(1, int(unit.uid), 1 - location, destination).get("ok", false))
						break
				if moved:
					break
			if moved:
				break
	_plan_ai_flight()
	for _planned_action in range(8):
		var snapshot: Dictionary = game_engine.get_snapshot(1)
		if String(snapshot.get("phase", "")) != "planning":
			return
		var ai: Dictionary = snapshot.get("players", [])[1]
		var available_mana := int(ai.get("mana", 0)) - int(ai.get("reserved_mana", 0))
		var hand: Array = ai.get("hand", [])
		var best_action: Dictionary = {}
		var best_score := -100000.0
		var ai_creatures_only := false
		for planned in ai.get("plan", []):
			ai_creatures_only = ai_creatures_only or bool(planned.get("creatures_only_prelude", false))
		for card in hand:
			var card_id := String(card.get("card_id", ""))
			if ai.get("reserved_card_uids", []).has(int(card.get("uid", -1))):
				continue
			var definition: Dictionary = card_catalog.get(card_id, {})
			var cost: int = game_engine.get_card_cost(1, definition, card)
			if cost > available_mana:
				continue
			var card_type := Rules.canonical_card_type(definition.get("type", ""))
			if ai_creatures_only and card_type == "spell":
				continue
			if card_type == "creature":
				var target := _best_ai_target(snapshot, definition)
				for location in range(2):
					for slot in range(Rules.SLOTS_PER_LOCATION):
						if _board_unit(snapshot, 1, location, slot) != null or _ai_slot_reserved(ai, location, slot):
							continue
						var power := int(definition.get("power", 0))
						var score := float(power) * 1.15 - float(cost) * 0.24
						if _board_unit(snapshot, 0, location, slot) == null:
							score += 1.2
						else:
							var foe_power := _current_power(_board_unit(snapshot, 0, location, slot))
							if power >= foe_power:
								score += 1.0
						if score > best_score:
							best_score = score
							best_action = {"card_uid":int(card.get("uid", -1)),"location":location,"slot":slot,"targets":[target] if not target.is_empty() else []}
			elif card_type == "spell":
				var needs_target := _definition_needs_chosen_unit(definition)
				var target := _best_ai_target(snapshot, definition)
				if needs_target and target.is_empty():
					continue
				var score := _spell_score(definition) - float(cost) * 0.18
				if score > best_score:
					best_score = score
					best_action = {"card_uid":int(card.get("uid", -1)),"targets":[target] if not target.is_empty() else []}
					if game_engine._requires_chosen_location(definition):
						var counts := [0, 0]
						for loc in range(2):
							for unit in snapshot["players"][0]["board"][loc]:
								if unit != null:
									counts[loc] += 1
						best_action["location"] = 0 if counts[0] >= counts[1] else 1
		if best_action.is_empty():
			return
		var chosen_card: Dictionary = {}
		for card in hand:
			if int(card.get("uid", -1)) == int(best_action.get("card_uid", -1)):
				chosen_card = card
				break
		if String(chosen_card.get("card_id", "")) == "eletroad":
			var has_spell := false
			for planned in ai.get("plan", []):
				has_spell = has_spell or String(planned.get("card_type", "")) == "spell"
			best_action["use_prelude"] = not has_spell and ai.get("mana_sources", []).size() > snapshot["players"][0].get("mana_sources", []).size()
		var queued: Dictionary = game_engine.queue_action(1, best_action)
		if not bool(queued.get("ok", false)):
			return

func _spell_score(definition: Dictionary) -> float:
	var score := 2.5
	for effect in definition.get("effects", []):
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		var op := String(effect.get("op", ""))
		if op in ["damage", "destroy"]:
			score += 2.2 + float(effect.get("amount", 0)) * 0.45
		elif op == "damage_player":
			score += float(effect.get("amount", 0)) * 0.7
		elif op in ["draw", "draw_cards"]:
			score += float(effect.get("amount", 0)) * 1.2
	return score

func _best_ai_target(snapshot: Dictionary, definition: Dictionary) -> Dictionary:
	if not _definition_needs_chosen_unit(definition):
		return {}
	var best_target: Dictionary = {}
	var best_value := -100000.0
	var effect_groups: Array = []
	for key in ["etb", "effects", "spell_effects"]:
		if typeof(definition.get(key, [])) == TYPE_ARRAY:
			effect_groups.append_array(definition.get(key, []))
	var damage := 0
	var destroys := false
	for effect in effect_groups:
		if typeof(effect) != TYPE_DICTIONARY or String(effect.get("target", "")) not in ["chosen", "selected"]:
			continue
		var op := String(effect.get("op", ""))
		if op in ["damage", "deal_damage", "damage_unit"]:
			damage = maxi(damage, int(effect.get("amount", 0)))
		if op in ["destroy", "destroy_unit"]:
			destroys = true
	var enemy: Dictionary = snapshot.get("players", [])[0]
	for location in range(2):
		for slot in range(Rules.SLOTS_PER_LOCATION):
			var unit: Variant = _board_unit(snapshot, 0, location, slot)
			if unit == null:
				continue
			var target_definition: Dictionary = card_catalog.get(String(unit.get("card_id", "")), {})
			if _definition_has_keyword(target_definition, "salvaguarda"):
				continue
			var power := _current_power(unit)
			var value := float(power) * 0.35
			if destroys or (damage > 0 and damage >= power):
				value += 5.0
			else:
				value += minf(float(damage), float(power)) * 0.3
			if value > best_value:
				best_value = value
				best_target = {"kind":"unit","uid":int(unit.get("uid", -1))}
	return best_target

func _ai_slot_reserved(ai_state: Dictionary, location: int, slot: int) -> bool:
	for action in ai_state.get("plan", []):
		if String(action.get("card_type", "")) == "creature" and int(action.get("location", -1)) == location and int(action.get("slot", -1)) == slot:
			return true
	return false

func _definition_needs_chosen_unit(definition: Dictionary) -> bool:
	for key in ["etb", "on_enter", "effects", "spell_effects"]:
		var effects: Variant = definition.get(key, [])
		if typeof(effects) != TYPE_ARRAY:
			continue
		for effect in effects:
			if typeof(effect) != TYPE_DICTIONARY:
				continue
			var op := String(effect.get("op", effect.get("type", ""))).to_lower()
			if String(effect.get("target", "")) in ["chosen", "selected"] and op in ["damage", "deal_damage", "damage_unit", "destroy", "destroy_unit", "add_status", "apply_status", "remove_status", "cleanse_status", "buff_power", "modify_power", "heal", "heal_unit"]:
				return true
	return false

func _card_in_hand(snapshot: Dictionary, uid: int) -> Dictionary:
	var players: Array = snapshot.get("players", [])
	if players.is_empty():
		return {}
	for card in players[0].get("hand", []):
		if int(card.get("uid", -1)) == uid:
			return card
	return {}

func _board_unit(snapshot: Dictionary, player_index: int, location: int, slot: int) -> Variant:
	var players: Array = snapshot.get("players", [])
	if player_index < 0 or player_index >= players.size() or location < 0 or location >= 2 or slot < 0 or slot >= Rules.SLOTS_PER_LOCATION:
		return null
	var board: Array = players[player_index].get("board", [])
	if location >= board.size():
		return null
	return board[location][slot]

func _current_power(unit: Dictionary) -> int:
	if game_engine != null:
		return int(game_engine.get_power_breakdown(unit)["current_power"])
	return int(unit.get("base_power", 0)) + int(unit.get("permanent_power_bonus", 0)) + int(unit.get("temporary_power_bonus", 0)) - int(unit.get("damage", 0))

func _status_summary(statuses: Dictionary) -> String:
	var parts: Array[String] = []
	if int(statuses.get("bleeding", 0)) > 0:
		parts.append("SANG %d" % int(statuses.get("bleeding", 0)))
	if int(statuses.get("poison", 0)) > 0:
		parts.append("VEN %d" % int(statuses.get("poison", 0)))
	if bool(statuses.get("burning", false)):
		parts.append("QUEIM")
	return " · ".join(parts)

func _definition_has_keyword(definition: Dictionary, keyword: String) -> bool:
	var keywords: Variant = definition.get("keywords", [])
	if typeof(keywords) != TYPE_ARRAY:
		return false
	for value in keywords:
		var normalized := String(value).strip_edges().to_lower()
		if normalized == keyword.to_lower() or (keyword == "salvaguarda" and normalized == "safeguard"):
			return true
	return false

func _definition_rapidez(definition: Dictionary) -> int:
	var value := int(definition.get("rapidez", 0))
	var keywords: Variant = definition.get("keywords", [])
	if typeof(keywords) == TYPE_ARRAY:
		for keyword in keywords:
			var text := String(keyword).strip_edges().to_lower()
			if not text.begins_with("rapidez"):
				continue
			var amount_text := text.trim_prefix("rapidez").strip_edges().trim_prefix(":").strip_edges()
			if amount_text.is_valid_int():
				value = maxi(value, int(amount_text))
	return clampi(value, 0, 3)

func _enable_location_rapidez_sparks(boards: Array, location: int, actors: Dictionary) -> Array[Control]:
	var overlays: Array[Control] = []
	if location < 0 or location >= Rules.LOCATION_ORDER.size():
		return overlays
	for owner in range(2):
		var board: Array = boards[owner]
		if location >= board.size():
			continue
		for unit in board[location]:
			if unit == null:
				continue
			var uid := int(unit.get("uid", -1))
			if uid < 0 or not actors.has(uid):
				continue
			var definition: Dictionary = card_catalog.get(String(unit.get("card_id", "")), {})
			if _definition_rapidez(definition) <= 0:
				continue
			var actor: Control = actors[uid]
			var sparks := actor.get_node_or_null("RapidezSparksOverlay") as Control
			if sparks == null:
				var new_sparks = RapidezSparksOverlay.new()
				new_sparks.attach_to(actor)
				sparks = new_sparks
			sparks.call("set_active", true)
			overlays.append(sparks)
	return overlays

func _append_new_events() -> void:
	if game_engine == null or game_engine.state.is_empty():
		return
	var events: Array = game_engine.state.get("events", [])
	chronicle_log.ingest(events, processed_event_count)
	for index in range(processed_event_count, events.size()):
		var line := _format_event(events[index])
		if not line.is_empty():
			event_log.append(line)
			if event_log.size() > 12:
				event_log.pop_front()
	processed_event_count = events.size()

func _format_event(event: Dictionary) -> String:
	var data: Dictionary = event.get("data", {})
	var player := int(data.get("player", -1))
	var who := "Você" if player == 0 else "Oponente" if online_mode else "IA"
	var card_id := String(data.get("card_id", data.get("source", "")))
	var card_name := String(card_catalog.get(card_id, {}).get("name", card_id))
	match String(event.get("type", "")):
		"turn_started":
			return "Turno %d começa." % int(data.get("turn", 1))
		"unit_entered":
			return "%s colocou %s." % [who, card_name]
		"mulligan_taken":
			return "%s trocou a mão inicial inteira e comprou %d cartas, sem penalidade." % [who, int(data.get("hand_size", 0))]
		"unit_returned":
			return "%s retornou ao Local %d, espaço %d: %s." % [who, int(data.get("location", 0)) + 1, int(data.get("slot", 0)) + 1, card_name]
		"delayed_return_fizzled":
			return "%s não retornou: não havia espaço vazio no campo." % card_name
		"delayed_summon_fizzled":
			return "%s não foi invocada: não havia espaço vazio no Local." % card_name
		"unit_combat_skipped":
			return "%s ainda não luta no turno em que entra." % card_name
		"spell_resolved":
			return "%s resolveu %s." % [who, card_name]
		"card_discarded":
			var discard_reason := "por exceder o limite de 7 cartas" if String(data.get("source_card", "")) == "hand_size_limit" else "por um efeito"
			return "%s descartou %s %s." % [who, card_name, discard_reason]
		"unit_died":
			return "%s morreu: %s." % [who, card_name]
		"provocation_resolved":
			var target_id := String(data.get("target_card_id", ""))
			var target_name := String(card_catalog.get(target_id, {}).get("name", target_id))
			if not bool(data.get("added_clash", false)):
				return "%s: %s já enfrenta %s no espaço oposto." % [who, card_name, target_name]
			return "%s usou Provocação: o confronto de %s no espaço %d foi redirecionado para %s." % [who, target_name, int(data.get("target_slot", -1)) + 1, card_name]
		"mana_sources_gained":
			var amount := int(data.get("amount", 0))
			var orb_label := "orbe de mana vazio" if amount == 1 else "orbes de mana vazios"
			var fill_label := "ele enche" if amount == 1 else "eles enchem"
			return "%s ganhou %d %s; %s no próximo turno." % [who, amount, orb_label, fill_label]
		"temporary_mana_gained":
			var amount := int(data.get("amount", 0))
			var source_id := String(data.get("source_card", ""))
			var source_name := String(card_catalog.get(source_id, {}).get("name", source_id if not source_id.is_empty() else "um efeito"))
			var orb_text := "orbe de mana temporário" if amount == 1 else "orbes de mana temporários"
			return "%s ganhou %d %s com %s." % [who, amount, orb_text, source_name]
		"temporary_mana_scheduled":
			var amount := int(data.get("amount", 0))
			var source_id := String(data.get("source_card", ""))
			var source_name := String(card_catalog.get(source_id, {}).get("name", source_id if not source_id.is_empty() else "um efeito"))
			var orb_text := "orbe de mana temporário" if amount == 1 else "orbes de mana temporários"
			return "%s preparou %d %s para o próximo turno com %s." % [who, amount, orb_text, source_name]
		"lifesteal_healed":
			return "%s recuperou %d de Vida com Roubo de Vida." % [who, int(data.get("amount", 0))]
		"unit_healed":
			if not bool(data.get("regeneration", false)):
				return ""
			return "%s regenerou %d de dano." % [card_name, int(data.get("amount", 0))]
		"safeguard_blocked":
			return "Salvaguarda protegeu %s de um efeito inimigo direcionado." % card_catalog.get(String(data.get("card_id", "")), {}).get("name", "uma criatura")
		"shield_blocked":
			return "Escudo de %s anulou o dano e foi quebrado." % card_catalog.get(String(data.get("card_id", "")), {}).get("name", "uma criatura")
		"magic_shield_blocked":
			return "Escudo Mágico de %s bloqueou o efeito e foi quebrado." % card_catalog.get(String(data.get("card_id", "")), {}).get("name", "uma criatura")
		"player_damaged":
			return "%s perde %d de Vida." % ["Você" if player == 0 else "IA", int(data.get("amount", 0))]
		"status_tick":
			return "Sangramento, Veneno e Queimadura causam dano no começo do turno."
		"game_over":
			var winner := int(data.get("winner", -1))
			return "Partida empatada." if winner == 2 else ("Você venceu a partida!" if winner == 0 else "A IA venceu a partida.")
		_:
			return ""

func _label(text_value: String, font_size: int, color: Color, alignment: int, font_kind: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI.font_for_text(font_kind, text_value))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(text_value: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text_value
	button.theme_type_variation = &"PrimaryButton" if primary else &"Button"
	button.custom_minimum_size = Vector2(160, 44)
	button.add_theme_font_override("font", UI.font_for_text("plate_name" if primary else "bold", text_value))
	button.add_theme_font_size_override("font_size", 15)
	return button

func _planned_flight_index(uid: int) -> int:
	var plan: Array = game_engine.state.get("players", [{}])[0].get("plan", [])
	for index in range(plan.size()):
		if String(plan[index].get("kind", "")) == "flight_toggle" and int(plan[index].get("card_uid", -1)) == uid:
			return index
	return -1

## Voo pill: plans a take-off/landing for the reveal, or cancels the one already planned.
func _on_flight_toggle_pressed(uid: int) -> void:
	if combat_animating:
		return
	var planned_index := _planned_flight_index(uid)
	var result: Dictionary = game_engine.unqueue_action(0, planned_index) if planned_index >= 0 else game_engine.queue_flight_toggle(0, uid)
	if bool(result.get("ok", false)):
		status_message = "Voo cancelado." if planned_index >= 0 else "Voo planejado: a criatura muda de altura na revelação."
	else:
		status_message = " ".join(result.get("errors", []))
	_render_game()

func _inspect_card(view: Control) -> void:
	_open_card_overlay(view.card_definition, view.mana_cost, view.card_power, view.card_status, int(view.get_meta("unit_uid", -1)))

func _open_card_overlay(definition: Dictionary, cost: int, power: int, status: String, source_uid: int = -1) -> void:
	var overlay := CardOverlay.new()
	overlay.definition = definition.duplicate(true)
	overlay.cost = cost
	overlay.power = power
	overlay.status = status
	if source_uid >= 0 and definition.has("activated") and not combat_animating:
		overlay.activate_callback = func():
			var result: Dictionary = await _game_action("queue_activation", [source_uid])
			var activation: Dictionary = definition.get("activated", {})
			status_message = "Prelúdio resolvido agora; seus efeitos já podem ser usados." if bool(result.get("ok", false)) and String(activation.get("resolutionPhase", "")) == "preparation" else ("Ativação planejada." if bool(result.get("ok", false)) else " ".join(result.get("errors", [])))
			_render_game()
	add_child(overlay)

func _layout_board_slots(row: Control) -> void:
	if not is_instance_valid(row):
		return
	var gap := 10.0
	var width := maxf(80, minf((row.size.x - 32 - gap * 3) / 4, (row.size.y - 16) * 120.0 / 170.0))
	var slot_size := Vector2(width, width * 170.0 / 120.0)
	var left := (row.size.x - width * 4 - gap * 3) / 2
	for index in range(row.get_child_count()):
		var slot: Control = row.get_child(index)
		slot.size = slot_size
		var slot_position := Vector2(left + index * (width + gap), (row.size.y - slot_size.y) / 2)
		if slot.has_method("set_layout_position"):
			slot.set_layout_position(slot_position)
		else:
			slot.position = slot_position

func _animate_effect_events(event_start: int, event_end: int = -1) -> void:
	var all_events: Array = game_engine.state.get("events", [])
	var events: Array = all_events.slice(event_start, event_end) if event_end >= event_start else all_events.slice(event_start)
	var shots: Array = []
	# Tokens summoned before the creatures entered (a sacrificed Replicador) are already in the entry snapshot.
	var last_entry_index := -1
	for event_index in range(events.size()):
		if String(events[event_index].get("type", "")) == "unit_entered" and events[event_index].get("data", {}).has("boards"):
			last_entry_index = event_index
	for event_index in range(events.size()):
		var event: Dictionary = events[event_index]
		var event_type := String(event.get("type", ""))
		if event_type == "location_combat_started":
			break
		if event_type == "effect_visual" or (event_type == "spell_resolved" and int(event.get("data", {}).get("player", -1)) == 1):
			shots.append(event)
		elif event_type == "unit_entered" and bool(event.get("data", {}).get("token", false)) and event_index > last_entry_index:
			shots.append(event)
	# A death belongs to the immediately preceding effect, not an earlier hit
	# against the same creature elsewhere in the action queue.
	var deaths_by_effect := {}
	# effect_visual is emitted after its effect resolves, so a lifesteal heal it caused
	# comes just before it and belongs to the next visual.
	var lifesteal_by_effect := {}
	var pending_lifesteal: Array = []
	var preceding_effect := -1
	for event_index in range(events.size()):
		var event: Dictionary = events[event_index]
		var event_type := String(event.get("type", ""))
		if event_type == "location_combat_started":
			break
		if event_type == "lifesteal_healed":
			pending_lifesteal.append(event.get("data", {}))
		elif event_type == "effect_visual":
			preceding_effect = event_index
			lifesteal_by_effect[event_index] = pending_lifesteal
			pending_lifesteal = []
		elif event_type == "unit_died" and preceding_effect >= 0 and String(event.get("data", {}).get("cause", "")) != "sacrifice":
			if not deaths_by_effect.has(preceding_effect):
				deaths_by_effect[preceding_effect] = []
			deaths_by_effect[preceding_effect].append(int(event.get("data", {}).get("uid", -1)))
	if shots.is_empty():
		return
	combat_animating = true
	var shot_index := 0
	while shot_index < shots.size():
		var event: Dictionary = shots[shot_index]
		shot_index += 1
		var data: Dictionary = event.get("data", {})
		if String(event.get("type", "")) == "spell_resolved":
			await _reveal_opponent_spell(String(data.get("card_id", "")))
			continue
		if String(event.get("type", "")) == "unit_entered":
			# Consecutive tokens of the same effect appear together (grouped by source inside).
			var batch: Array = [data]
			while shot_index < shots.size() and String(shots[shot_index].get("type", "")) == "unit_entered":
				batch.append(shots[shot_index].get("data", {}))
				shot_index += 1
			await _play_token_summons(batch)
			continue
		var effect_deaths: Array = deaths_by_effect.get(events.find(event), [])
		var boards: Array = data.get("boards", [])
		if boards.size() != 2:
			continue
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "resolving_actions"
		combat_visual_snapshot["turn"] = int(event.get("turn", 1))
		for owner in range(2):
			combat_visual_snapshot["players"][owner]["board"] = boards[owner].duplicate(true)
			combat_visual_snapshot["players"][owner]["life"] = int(data.get("life", [30, 30])[owner])
			combat_visual_snapshot["players"][owner]["plan"] = []
		_render_game()
		var blocker := Control.new()
		blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		blocker.mouse_filter = Control.MOUSE_FILTER_STOP
		blocker.z_index = 100
		add_child(blocker)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.25).timeout
		var actors: Dictionary = {}
		for view in drop_views:
			var uid := int(view.get_meta("unit_uid", -1))
			if uid >= 0:
				actors[uid] = view
		var source: Control = actors.get(int(data.get("source_uid", -1)))
		if not is_instance_valid(source):
			var definition: Dictionary = card_catalog.get(String(data.get("source_card", "")), {})
			if int(data.get("owner", 0)) == 1 and Rules.canonical_card_type(definition.get("type", "")) == "spell":
				var origin := Control.new()
				origin.position = Vector2(size.x * 0.5, size.y * 0.42)
				origin.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(origin)
				source = origin
			elif not definition.is_empty():
				var ghost := CardView.new()
				ghost.size = Vector2(88, 125)
				ghost.custom_minimum_size = ghost.size
				ghost.position = Vector2(size.x * 0.5 - 44, size.y * (0.18 if int(data.get("owner", 0)) == 1 else 0.68))
				ghost.z_index = 105
				ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ghost.set_card(String(definition.get("name", "")), int(definition.get("cost", 0)), int(definition.get("power", 0)), true, "", false, "", "", false, true, String(definition.get("art", "")), definition)
				add_child(ghost)
				source = ghost
		if is_instance_valid(source):
			# All targets of one effect are hit at the same moment, so their shots fly together.
			var from := get_global_transform().affine_inverse() * (source.get_global_transform() * (source.size / 2.0))
			var op := String(data.get("op", ""))
			var status := String(data.get("status", ""))
			var tracker := {"pending": 0}
			for target_data in data.get("targets", []):
				var target: Control = actors.get(int(target_data.get("uid", -1))) if String(target_data.get("kind", "")) == "unit" else combat_huds.get(int(target_data.get("index", -1)))
				if not is_instance_valid(target):
					continue
				var kind := "heal" if op.begins_with("heal") else "buff" if op in ["buff_power", "modify_power"] and int(target_data.get("amount", 0)) >= 0 else "damage"
				var target_uid := int(target_data.get("uid", -1))
				var dies := effect_deaths.has(target_uid) and String(target_data.get("kind", "")) == "unit"
				if dies:
					effect_deaths.erase(target_uid)
				tracker["pending"] += 1
				_animate_effect_target(from, target, target_data, kind, status, dies, tracker)
			while int(tracker["pending"]) > 0:
				await get_tree().process_frame
		var heal_tween := _animate_player_heals(lifesteal_by_effect.get(events.find(event), []))
		if heal_tween != null:
			await heal_tween.finished
		await get_tree().create_timer(0.25).timeout
		blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

## One target of an effect_visual: shot, state update, reaction and death. Launched without await so
## every target of the same effect plays in parallel; the caller waits for tracker["pending"] to reach 0.
func _animate_effect_target(from: Vector2, target: Control, target_data: Dictionary, kind: String, status: String, dies: bool, tracker: Dictionary) -> void:
	var to := get_global_transform().affine_inverse() * (target.get_global_transform() * (target.size / 2.0))
	var shot := EffectShot.new().setup(from, to, status if not status.is_empty() else kind)
	add_child(shot)
	await get_tree().create_timer(shot.charge + shot.flight).timeout
	if is_instance_valid(target):
		if target_data.has("power"):
			if target_data.has("statuses"):
				target.card_status = _status_summary(target_data["statuses"])
			target.damage_marked = int(target_data.get("damage_marked", target.damage_marked))
			target.card_power = int(target_data["power"])
			target.queue_redraw()
		elif target_data.has("life"):
			var life_before := int(target.life)
			target.life = int(target_data["life"])
			target.queue_redraw()
			if kind == "damage":
				await _player_damage_reaction(target).finished
			elif kind == "heal" and int(target.life) > life_before:
				await _player_heal_float(target, int(target.life) - life_before).finished
	await get_tree().create_timer(0.5).timeout
	if dies and is_instance_valid(target):
		await _dissolve_card(target).finished
	tracker["pending"] = int(tracker["pending"]) - 1

## Heals that happen together (lifesteal of one effect or one combat) play at once.
## Several heals to the same player merge into a single float with the total and the final Life.
func _animate_player_heals(heals: Array) -> Tween:
	var totals := {}
	var final_life := {}
	for heal in heals:
		var player := int(heal.get("player", -1))
		totals[player] = int(totals.get(player, 0)) + int(heal.get("amount", 0))
		final_life[player] = int(heal.get("life", 0))
	var longest: Tween = null
	for player in totals:
		var tween := _animate_player_heal(player, int(totals[player]), int(final_life[player]))
		if tween != null:
			longest = tween
	return longest

## Combat lifesteal is simultaneous in the engine, but each column gets its own float, one after
## another from the lowest slot, so the player can tell where each heal came from.
func _animate_combat_lifesteal(heals: Array) -> void:
	var steps: Array = []
	for heal in heals:
		var player := int(heal.get("player", -1))
		var life := int(heal.get("life", 0)) - int(heal.get("amount", 0))
		var columns: Array = heal.get("columns", [])
		if columns.is_empty():
			columns = [{"slot": 0, "amount": int(heal.get("amount", 0))}]
		for column in columns:
			life += int(column.get("amount", 0))
			steps.append({"slot": int(column.get("slot", 0)), "player": player, "amount": int(column.get("amount", 0)), "life": life})
	steps.sort_custom(_lifesteal_step_before)
	for step in steps:
		var tween := _animate_player_heal(int(step["player"]), int(step["amount"]), int(step["life"]))
		if tween != null:
			await tween.finished

func _lifesteal_step_before(a: Dictionary, b: Dictionary) -> bool:
	if int(a["slot"]) != int(b["slot"]):
		return int(a["slot"]) < int(b["slot"])
	return int(a["player"]) < int(b["player"])

func _animate_turn_start_effect_events(event_start: int) -> void:
	var events: Array = game_engine.state.get("events", [])
	var turn_started_index := -1
	for index in range(events.size() - 1, event_start - 1, -1):
		if String(events[index].get("type", "")) == "turn_started":
			turn_started_index = index
			break
	if turn_started_index >= event_start:
		await _animate_effect_events(turn_started_index + 1)

func _animate_combat_events(event_start: int) -> void:
	var events: Array = game_engine.state.get("events", []).slice(event_start)
	combat_animating = true
	var index := 0
	while index < events.size():
		var event: Dictionary = events[index]
		index += 1
		if String(event.get("type", "")) != "location_combat_started":
			continue
		var boards: Array = event.get("data", {}).get("boards", [])
		var combat_turn := int(event.get("data", {}).get("turn", game_engine.state.get("turn", 1)))
		var combat_location := int(event.get("data", {}).get("location", -1))
		var pairs: Array = []
		var spills: Array = []
		var damage_events: Array = []
		var dead_uids: Array = []
		var lifesteal_heals: Array = []
		var token_summons: Array = []
		var has_fresh_unit := false
		if boards.size() == 2 and combat_location >= 0:
			for owner in range(2):
				var board: Array = boards[owner]
				if combat_location >= board.size():
					continue
				for unit in board[combat_location]:
					if unit != null and int(unit.get("entered_turn", 0)) == combat_turn:
						has_fresh_unit = true
		while index < events.size() and String(events[index].get("type", "")) != "location_combat_ended":
			if String(events[index].get("type", "")) == "clash":
				pairs.append(events[index]["data"])
			if String(events[index].get("type", "")) == "combat_overflow":
				spills.append(events[index]["data"])
			if String(events[index].get("type", "")) == "unit_damaged":
				damage_events.append(events[index]["data"])
			if String(events[index].get("type", "")) == "unit_died":
				dead_uids.append(int(events[index]["data"].get("uid", -1)))
			if String(events[index].get("type", "")) == "lifesteal_healed":
				lifesteal_heals.append(events[index]["data"])
			if String(events[index].get("type", "")) == "unit_entered" and bool(events[index]["data"].get("token", false)):
				token_summons.append(events[index]["data"])
			index += 1
		if (pairs.is_empty() and spills.is_empty() and not has_fresh_unit and token_summons.is_empty()) or boards.size() != 2:
			continue
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "combat"
		combat_visual_snapshot["turn"] = combat_turn
		for owner in range(2):
			combat_visual_snapshot["players"][owner]["board"] = boards[owner].duplicate(true)
			combat_visual_snapshot["players"][owner]["plan"] = []
			combat_visual_snapshot["players"][owner]["life"] = int(event["data"]["life"][owner])
		_render_game()
		var blocker := Control.new()
		blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		blocker.mouse_filter = Control.MOUSE_FILTER_STOP
		blocker.z_index = 100
		add_child(blocker)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.35).timeout
		var actors: Dictionary = {}
		for view in drop_views:
			var uid := int(view.get_meta("unit_uid", -1))
			if uid >= 0:
				actors[uid] = view
		var spark_overlays := _enable_location_rapidez_sparks(boards, combat_location, actors)
			# Stable left-to-right order. Every emitted duel is awaited in full.
		pairs.sort_custom(func(a: Dictionary, b: Dictionary):
			var slot_a := int(a.get("target_slot", a.get("slot", 0))) if bool(a.get("provoked", false)) else int(a.get("slot", 0))
			var slot_b := int(b.get("target_slot", b.get("slot", 0))) if bool(b.get("provoked", false)) else int(b.get("slot", 0))
			return slot_a < slot_b)
		for pair in pairs:
			var first := int(pair.get("first_uid", -1))
			var second := int(pair.get("second_uid", -1))
			if actors.has(first) and actors.has(second):
				var column_slot := int(pair.get("target_slot", pair.get("slot", 0))) if bool(pair.get("provoked", false)) else int(pair.get("slot", 0))
				var column_glow := _combat_column_glow(combat_location, column_slot)
				await get_tree().create_timer(0.5).timeout
				var provoker: Control = actors[first]
				var opponent: Control = actors[second]
				var provoker_origin := provoker.global_position
				var original_z := provoker.z_index
				var redirected := bool(pair.get("provoked", false))
				if redirected:
					provoker.z_index = 20
					var destination := Vector2(opponent.global_position.x + (opponent.size.x - provoker.size.x) / 2.0, provoker_origin.y)
					var approach := create_tween()
					approach.tween_property(provoker, "global_position", destination, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
					await approach.finished
				var first_striker := int(pair.get("first_strike_uid", -1))
				if first_striker >= 0:
					var first_target := second if first_striker == first else first
					var strike := create_tween().set_parallel(true)
					_schedule_clash(strike, actors[first_striker], actors[first_target], true)
					await strike.finished
					var strike_damage := int(pair.get("first_damage", 0)) if first_striker == first else int(pair.get("second_damage", 0))
					var strike_blocked := bool(pair.get("second_blocked", false)) if first_striker == first else bool(pair.get("first_blocked", false))
					if strike_damage > 0:
						await _combat_damage_float(actors[first_target], strike_damage).finished
					elif strike_blocked:
						await _shield_burst(actors[first_target], "BLOQUEADO!", Color("#9fe3ff")).finished
					var retaliation := int(pair.get("retaliation_uid", -1))
					if retaliation >= 0:
						var reply := create_tween().set_parallel(true)
						_schedule_clash(reply, actors[retaliation], actors[first_striker], true)
						await reply.finished
						var reply_damage := int(pair.get("first_damage", 0)) if retaliation == first else int(pair.get("second_damage", 0))
						var reply_blocked := bool(pair.get("first_blocked", false)) if retaliation == second else bool(pair.get("second_blocked", false))
						if reply_damage > 0:
							await _combat_damage_float(actors[first_striker], reply_damage).finished
						elif reply_blocked:
							await _shield_burst(actors[first_striker], "BLOQUEADO!", Color("#9fe3ff")).finished
				else:
					var motion := create_tween().set_parallel(true)
					_schedule_clash(motion, actors[first], actors[second])
					await motion.finished
					var floats: Array[Tween] = []
					if int(pair.get("first_damage", 0)) > 0:
						floats.append(_combat_damage_float(actors[second], int(pair["first_damage"])))
					if int(pair.get("second_damage", 0)) > 0:
						floats.append(_combat_damage_float(actors[first], int(pair["second_damage"])))
					if bool(pair.get("second_blocked", false)):
						floats.append(_shield_burst(actors[second], "BLOQUEADO!", Color("#9fe3ff")))
					if bool(pair.get("first_blocked", false)):
						floats.append(_shield_burst(actors[first], "BLOQUEADO!", Color("#9fe3ff")))
					if not floats.is_empty():
						await floats.back().finished
				if redirected:
					var return_motion := create_tween()
					return_motion.tween_property(provoker, "global_position", provoker_origin, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
					await return_motion.finished
					provoker.z_index = original_z
				await get_tree().create_timer(0.45).timeout
				if is_instance_valid(column_glow):
					column_glow.queue_free()
		# Apply simultaneous combat damage only after all strikes of this Local.
		for damage in damage_events:
			var uid := int(damage.get("uid", -1))
			if actors.has(uid):
				var actor: Control = actors[uid]
				var new_power := int(damage.get("power", 0))
				actor.damage_marked += maxi(0, int(actor.card_power) - new_power)
				actor.card_power = new_power
				actor.queue_redraw()
		if not damage_events.is_empty():
			await get_tree().create_timer(0.55).timeout
		var death_tweens: Array = []
		for uid in dead_uids:
			if actors.has(uid):
				death_tweens.append(_dissolve_card(actors[uid]))
		if not death_tweens.is_empty():
			await death_tweens.back().finished
			await get_tree().create_timer(0.25).timeout
		spills.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.get("slot", 0)) < int(b.get("slot", 0)))
		for spill in spills:
			var uid := int(spill.get("uid", -1))
			var target := int(spill.get("player", -1))
			if actors.has(uid) and combat_huds.has(target):
				var column_glow := _combat_column_glow(combat_location, int(spill.get("slot", 0)))
				await get_tree().create_timer(0.4).timeout
				await _animate_overflow(actors[uid], combat_huds[target], int(spill.get("amount", 0)))
				await get_tree().create_timer(0.35).timeout
				if is_instance_valid(column_glow):
					column_glow.queue_free()
		await _animate_combat_lifesteal(lifesteal_heals)
		if not token_summons.is_empty():
			await _play_token_summons(token_summons, false)
		if has_fresh_unit and pairs.is_empty() and spills.is_empty():
			await get_tree().create_timer(0.65).timeout
		await get_tree().create_timer(0.3).timeout
		for sparks in spark_overlays:
			if is_instance_valid(sparks):
				sparks.call("set_active", false)
		blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

## Start-of-turn Queimadura/Veneno/Sangramento damage. Every creature ticks at once in the engine,
## so all of them float together: one number per status, in its medallion color, a beat apart.
## Then the Poder drops and the creatures the ticks killed dissolve.
func _animate_status_ticks(event_start: int) -> void:
	var events: Array = game_engine.state.get("events", []).slice(event_start)
	var start := -1
	for index in range(events.size()):
		if String(events[index].get("type", "")) == "status_ticks_started":
			start = index
			break
	if start < 0:
		return
	var start_data: Dictionary = events[start].get("data", {})
	var boards: Array = start_data.get("boards", [])
	if boards.size() != 2:
		return
	var ticks: Array = []
	var dead_uids: Array = []
	for index in range(start + 1, events.size()):
		var event_type := String(events[index].get("type", ""))
		if event_type == "turn_started":
			break
		if event_type == "status_tick":
			ticks.append(events[index].get("data", {}))
		elif event_type == "unit_died":
			dead_uids.append(int(events[index].get("data", {}).get("uid", -1)))
	if ticks.is_empty():
		return
	combat_animating = true
	combat_visual_snapshot = game_engine.get_snapshot(0)
	combat_visual_snapshot["phase"] = "resolving_actions"
	combat_visual_snapshot["turn"] = int(start_data.get("turn", combat_visual_snapshot.get("turn", 1)))
	for owner in range(2):
		combat_visual_snapshot["players"][owner]["board"] = boards[owner].duplicate(true)
		combat_visual_snapshot["players"][owner]["life"] = int(start_data.get("life", [30, 30])[owner])
		combat_visual_snapshot["players"][owner]["plan"] = []
	_render_game()
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 100
	add_child(blocker)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	var actors: Dictionary = {}
	for view in drop_views:
		var uid := int(view.get_meta("unit_uid", -1))
		if uid >= 0:
			actors[uid] = view
	var status_colors := [["burning", Color("#ff7043")], ["poison", Color("#86d95b")], ["bleeding", Color("#e8484a")]]
	var last_float: Tween = null
	for step in status_colors.size():
		var any := false
		for tick in ticks:
			var amount := int(tick.get("damage", {}).get(status_colors[step][0], 0))
			var actor: Control = actors.get(int(tick.get("uid", -1)))
			if amount > 0 and is_instance_valid(actor):
				last_float = _combat_damage_float(actor, amount, status_colors[step][1])
				any = true
		if any:
			await get_tree().create_timer(0.35).timeout
	if last_float != null and last_float.is_running():
		await last_float.finished
	for tick in ticks:
		var actor: Control = actors.get(int(tick.get("uid", -1)))
		if is_instance_valid(actor):
			var new_power := int(tick.get("power", actor.card_power))
			actor.damage_marked += maxi(0, int(actor.card_power) - new_power)
			actor.card_power = new_power
			actor.queue_redraw()
	await get_tree().create_timer(0.45).timeout
	var death_tweens: Array = []
	for uid in dead_uids:
		if actors.has(uid) and is_instance_valid(actors[uid]):
			death_tweens.append(_dissolve_card(actors[uid]))
	if not death_tweens.is_empty():
		await death_tweens.back().finished
		await get_tree().create_timer(0.25).timeout
	blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

func _animate_shield_block_events(event_start: int) -> void:
	var events: Array = game_engine.state.get("events", []).slice(event_start)
	var blocks: Array = []
	for event in events:
		var block_type := String(event.get("type", ""))
		if block_type in ["safeguard_blocked", "magic_shield_blocked"] or (block_type == "shield_blocked" and String(event.get("data", {}).get("source_card", "")) != "combat"):
			blocks.append(event)
	if blocks.is_empty():
		return
	combat_animating = true
	combat_visual_snapshot = game_engine.get_snapshot(0)
	combat_visual_snapshot["phase"] = "resolving_actions"
	_render_game()
	await get_tree().process_frame
	var actors: Dictionary = {}
	for view in drop_views:
		var uid := int(view.get_meta("unit_uid", -1))
		if uid >= 0:
			actors[uid] = view
	for event in blocks:
		var data: Dictionary = event.get("data", {})
		var actor: Control = actors.get(int(data.get("uid", -1)))
		if not is_instance_valid(actor):
			continue
		var block_type := String(event.get("type", ""))
		if block_type == "shield_blocked":
			await _shield_burst(actor, "BLOQUEADO!", Color("#9fe3ff")).finished
		elif block_type == "magic_shield_blocked":
			await _shield_burst(actor, "ANULADO!", Color("#c9a8ff")).finished
		else:
			await _shield_burst(actor, "PROTEGIDO!", Color("#9fe3ff")).finished
		await get_tree().create_timer(0.12).timeout
	combat_visual_snapshot.clear()
	combat_animating = false

## Congelado replay. The freeze has thawed in the live state by now, so each application carries the boards
## as they were; the ice is wiped off the target and slams back on (UCLA Card 2 freeze_fx).
func _animate_freeze_events(event_start: int) -> void:
	var freezes: Array = []
	for event in game_engine.state.get("events", []).slice(event_start):
		var event_type := String(event.get("type", ""))
		if event_type == "location_combat_started":
			break
		if event_type == "status_applied" and String(event.get("data", {}).get("status", "")) == "frozen":
			freezes.append(event.get("data", {}))
	if freezes.is_empty():
		return
	combat_animating = true
	for data in freezes:
		var boards: Array = data.get("boards", [])
		if boards.size() != 2:
			continue
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "resolving_actions"
		for owner in range(2):
			combat_visual_snapshot["players"][owner]["board"] = boards[owner].duplicate(true)
		_render_game()
		var actor: Control = null
		for view in drop_views:
			if int(view.get_meta("unit_uid", -1)) == int(data.get("uid", -2)):
				actor = view
		if not is_instance_valid(actor):
			continue
		actor.set("frost_grow", 0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.2).timeout
		if not is_instance_valid(actor):
			continue
		_freeze_fx(actor)
		await get_tree().create_timer(0.75).timeout
	combat_visual_snapshot.clear()
	combat_animating = false

## Flash, two shockwaves, ice growing over the card from nothing, a shiver and a burst of flying shards.
func _freeze_fx(actor: Control) -> void:
	var unit_scale := actor.size.x / 120.0
	var spread := actor.create_tween()
	spread.tween_property(actor, "frost_grow", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var burst := actor.create_tween()
	burst.tween_property(actor, "frost_burst", 1.0, 0.65).from(0.001)
	burst.tween_callback(_reset_frost_burst.bind(actor))
	var rest := actor.position
	var shiver := actor.create_tween()
	shiver.tween_method(_shiver_card.bind(actor, rest, 4.0 * unit_scale), 0.0, 1.0, 0.4)
	shiver.tween_callback(_rest_card.bind(actor, rest))
	_frost_shards(get_global_transform().affine_inverse() * (actor.global_position + actor.size / 2.0), unit_scale)

func _reset_frost_burst(actor: Control) -> void:
	if is_instance_valid(actor):
		actor.set("frost_burst", 0.0)

func _shiver_card(progress: float, actor: Control, rest: Vector2, strength: float) -> void:
	if is_instance_valid(actor):
		actor.position = rest + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * (1.0 - progress)

func _rest_card(actor: Control, rest: Vector2) -> void:
	if is_instance_valid(actor):
		actor.position = rest

## Ice shards thrown outward from a point, falling a little as they fade (UCLA Card 2 frost_shards).
func _frost_shards(center: Vector2, unit_scale: float) -> void:
	var particles := CPUParticles2D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.amount = 30
	particles.lifetime = 0.9
	particles.explosiveness = 0.95
	particles.position = center
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(45, 65) * unit_scale
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 220) * unit_scale
	particles.initial_velocity_min = 90.0 * unit_scale
	particles.initial_velocity_max = 230.0 * unit_scale
	particles.angular_velocity_min = -360.0
	particles.angular_velocity_max = 360.0
	particles.scale_amount_min = 3.0 * unit_scale
	particles.scale_amount_max = 7.0 * unit_scale
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1.0))
	ramp.set_color(ramp.get_point_count() - 1, Color("#bfefff", 0.0))
	particles.color_ramp = ramp
	particles.z_index = 30
	add_child(particles)
	particles.emitting = true
	get_tree().create_timer(1.4).timeout.connect(particles.queue_free)

## Floating protection word over a creature. An Escudo that breaks also drops its dome.
func _shield_burst(actor: Control, text: String, color: Color) -> Tween:
	if text == "BLOQUEADO!" and actor.has_method("set_protection_shields"):
		actor.call("set_protection_shields", false, bool(actor.get("_magic_shield_active")))
	var burst := Label.new()
	burst.text = text
	burst.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	burst.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	burst.add_theme_font_override("font", UI.font("heavy"))
	burst.add_theme_font_size_override("font_size", 22)
	burst.add_theme_color_override("font_color", color)
	burst.add_theme_color_override("font_shadow_color", Color("#09080d"))
	burst.add_theme_constant_override("shadow_offset_x", 2)
	burst.add_theme_constant_override("shadow_offset_y", 3)
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.size = Vector2(230, 44)
	var actor_position := get_global_transform().affine_inverse() * actor.global_position
	burst.position = actor_position + Vector2(actor.size.x / 2 - burst.size.x / 2, actor.size.y / 2 - 22)
	burst.z_index = 110
	add_child(burst)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(burst, "position:y", burst.position.y - 28, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(burst, "modulate:a", 0.0, 0.55).set_delay(0.25)
	tween.chain().tween_callback(burst.queue_free)
	return tween

func _schedule_clash(motion: Tween, first: Control, second: Control, attacker_only: bool = false) -> void:
	var first_center := first.global_position + first.size / 2
	var second_center := second.global_position + second.size / 2
	var delta := second_center - first_center
	if delta.length() < 1:
		return
	var direction := delta.normalized()
	# Both cards cover part of the distance, overlapping at impact without crossing sides.
	var travel := delta.length() * 0.30
	var first_start := first.global_position
	var second_start := second.global_position
	var first_z := first.z_index
	var second_z := second.z_index
	first.z_index = 20
	second.z_index = 20
	# Both creatures use the UCLA 2 wind-up, strike, hold and eased recovery together.
	var animate := func(progress: float) -> void:
		var amount: float
		if progress < 0.22:
			var t := progress / 0.22
			amount = -0.22 * sin(t * PI / 2.0)
		elif progress < 0.48:
			var t := (progress - 0.22) / 0.26
			amount = lerpf(-0.22, 1.0, t * t * (3.0 - 2.0 * t))
		elif progress < 0.59:
			amount = 1.0
		else:
			var t := clampf((progress - 0.59) / 0.41, 0.0, 1.0)
			amount = 1.0 - t * t * (3.0 - 2.0 * t)
		var jolt := 0.0
		if progress >= 0.48 and progress < 0.65:
			jolt = sin((progress - 0.48) * 90.0) * 4.0 * (1.0 - (progress - 0.48) / 0.17)
		first.global_position = first_start + direction * (travel * amount - jolt)
		if not attacker_only:
			second.global_position = second_start - direction * (travel * amount - jolt)
		else:
			second.global_position = second_start + direction * jolt
		var flash := Color("#ffd2ae") if progress >= 0.48 and progress < 0.59 else Color.WHITE
		first.modulate = flash
		second.modulate = flash
	motion.tween_method(animate, 0.0, 1.0, 0.68)
	motion.tween_callback(func():
		var impact_center := get_global_transform().affine_inverse() * ((first_center + second_center) / 2.0)
		var impact := EffectShot.new().setup(impact_center, impact_center, "damage")
		impact.elapsed = impact.charge + impact.flight
		add_child(impact)).set_delay(0.68 * 0.48)
	motion.finished.connect(func():
		if is_instance_valid(first):
			first.z_index = first_z
		if is_instance_valid(second):
			second.z_index = second_z
			second.global_position = second_start
			second.modulate = Color.WHITE
	)

func _combat_damage_float(target: Control, amount: int, color: Color = Color("#ff796c")) -> Tween:
	var number := _label("−%d" % amount, 34, color, HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.z_index = 120
	number.size = Vector2(100, 54)
	number.position = get_global_transform().affine_inverse() * (target.get_global_transform() * (target.size / 2.0)) - number.size / 2.0
	number.add_theme_constant_override("outline_size", 5)
	number.add_theme_color_override("font_outline_color", Color(0.08, 0.01, 0.015, 0.95))
	add_child(number)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(number, "position:y", number.position.y - 40.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tween.finished.connect(number.queue_free)
	return tween

## UCLA Card 2 heal impact (FxLibrary.hit_impact without the hurt shake): a green "+N"
## pops in with a springy scale, floats up over the player and fades, with the heal chime.
func _player_heal_float(target: Control, amount: int) -> Tween:
	var number := _label("+%d" % amount, 46, Color("#5dff8a"), HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.z_index = 120
	number.add_theme_constant_override("outline_size", 10)
	number.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	number.size = Vector2(160, 58)
	number.pivot_offset = number.size / 2.0
	number.position = get_global_transform().affine_inverse() * (target.get_global_transform() * (target.size / 2.0)) - number.size / 2.0 + Vector2(0, -16)
	number.scale = Vector2(0.4, 0.4)
	number.modulate.a = 0.0
	add_child(number)
	var tween := create_tween()
	tween.tween_property(number, "modulate:a", 1.0, 0.06)
	tween.parallel().tween_property(number, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(number, "position:y", number.position.y - 46, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "modulate:a", 0.0, 0.25)
	tween.tween_callback(number.queue_free)
	var sound := AudioStreamPlayer.new()
	sound.stream = HealSound
	sound.volume_db = -6.0
	sound.pitch_scale = 1.0 + randf_range(-0.03, 0.03)
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()
	return tween

## Shows a heal on a player HUD: the life ticks up and the float plays over it.
func _animate_player_heal(player_index: int, amount: int, life_after: int) -> Tween:
	var hud: Control = combat_huds.get(player_index)
	if not is_instance_valid(hud) or amount <= 0:
		return null
	hud.life = life_after
	hud.queue_redraw()
	return _player_heal_float(hud, amount)

func _animate_overflow(source: Control, target: Control, amount: int) -> void:
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.z_index = 120
	var color := Color("#e84f4f") if int(target.seat) == 0 else Color("#55aaff")
	badge.add_theme_stylebox_override("panel", UI.box(color.darkened(0.55), 40, color.lightened(0.35), 3, 12))
	badge.size = Vector2(64, 64)
	badge.position = source.global_position + source.size / 2 - Vector2(32, 32)
	var badge_text := _label(str(amount), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	badge.add_child(badge_text)
	add_child(badge)
	var reveal := create_tween().set_parallel(true)
	reveal.tween_property(badge, "position:y", badge.position.y - 24, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	reveal.tween_property(badge, "modulate:a", 1.0, 0.16).from(0.0)
	await reveal.finished
	await get_tree().create_timer(0.45).timeout
	badge.queue_free()
	var bolt := Panel.new()
	bolt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bolt.z_index = 120
	bolt.size = Vector2(16, 16)
	bolt.add_theme_stylebox_override("panel", UI.box(Color("#ffe8a4"), 8, Color("#ff9a42"), 2, 8))
	bolt.position = source.global_position + source.size / 2 - bolt.size / 2
	add_child(bolt)
	var destination := target.global_position + target.size / 2
	var flight := create_tween()
	flight.tween_property(bolt, "position", destination - bolt.size / 2, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await flight.finished
	bolt.queue_free()
	target.life = int(target.life) - amount
	target.queue_redraw()
	var number := _label("−%d" % amount, 30, Color("#ff7e63"), HORIZONTAL_ALIGNMENT_CENTER, "heavy")
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.z_index = 120
	number.position = destination - Vector2(40, 25)
	number.size = Vector2(80, 50)
	add_child(number)
	var impact := create_tween().set_parallel(true)
	var reaction := _player_damage_reaction(target)
	impact.tween_property(number, "position:y", number.position.y - 36, 0.38)
	impact.tween_property(number, "modulate:a", 0.0, 0.22).set_delay(0.16)
	await impact.finished
	await reaction.finished
	number.queue_free()

func _combat_column_glow(location: int, slot: int) -> Control:
	var rect := Rect2()
	var found := false
	for view in drop_views:
		if int(view.drop_context.get("location", -1)) != location or int(view.drop_context.get("slot", -1)) != slot:
			continue
		var local_pos: Vector2 = get_global_transform().affine_inverse() * view.global_position
		var area := Rect2(local_pos, view.size)
		rect = rect.merge(area) if found else area
		found = true
	if not found:
		return null
	var glow := Panel.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = 15
	glow.position = rect.position - Vector2(5, 5)
	glow.size = rect.size + Vector2(10, 10)
	glow.add_theme_stylebox_override("panel", UI.box(Color(1.0, 0.83, 0.32, 0.06), 10, Color(1.0, 0.83, 0.32, 0.85), 3, 18))
	add_child(glow)
	return glow

func _player_damage_reaction(target: Control) -> Tween:
	var original_material := target.material
	var material := ShaderMaterial.new()
	material.shader = DamageFlashShader
	target.material = material
	var rest := target.position
	var reaction := create_tween().set_parallel(true)
	for blink in range(2):
		var delay := float(blink) * 0.5
		reaction.tween_property(target, "modulate", Color(1.0, 0.55, 0.44, 0.28), 0.14).set_delay(delay)
		reaction.tween_property(target, "modulate", Color.WHITE, 0.14).set_delay(delay + 0.26)
		reaction.tween_method(func(value: float): material.set_shader_parameter("strength", value), 0.0, 0.9, 0.06).set_delay(delay)
		reaction.tween_method(func(value: float): material.set_shader_parameter("strength", value), 0.9, 0.0, 0.18).set_delay(delay + 0.08)
	# The motion runs alongside the blink, using small offsets around the resting position.
	var shake := create_tween()
	for offset in [Vector2(3, 0), Vector2(-3, 1), Vector2(2, -1), Vector2(-1, 0), Vector2.ZERO]:
		shake.tween_property(target, "position", rest + offset, 0.045)
	reaction.finished.connect(func():
		if is_instance_valid(target):
			target.material = original_material
			target.position = rest
			target.modulate = Color.WHITE)
	return reaction

func _process(delta: float) -> void:
	if is_instance_valid(plan_links):
		plan_links.set_active(not combat_animating and not is_instance_valid(graveyard_overlay))
	var dragging_spell_target := not active_drag_payload.is_empty() and String(active_drag_payload.get("card_type", "")) == "spell" and bool(active_drag_payload.get("needs_target", false))
	var pending_target_ready := pending_target_action_index >= 0 and active_drag_payload.is_empty()
	var aiming := not combat_animating and (pending_target_ready or dragging_spell_target)
	if not aiming:
		if is_instance_valid(target_arrow):
			target_arrow.hide()
			target_arrow.set_process(false)
		return
	if not is_instance_valid(target_arrow):
		target_arrow = AimArrowScript.new()
		add_child(target_arrow)
	var origin := Vector2.ZERO
	var found := false
	if dragging_spell_target:
		var uid := int(active_drag_payload.get("uid", -1))
		if is_instance_valid(held_spell_card):
			# The arrow leaves the top edge of the lifted card so it never crosses the artwork.
			origin = held_spell_card.get_global_transform() * Vector2(held_spell_card.size.x / 2.0, 0.0)
			found = true
		elif target_hand_views.has(uid) and is_instance_valid(target_hand_views[uid]):
			var source: Control = target_hand_views[uid]
			origin = source.get_global_transform() * (source.size / 2)
			found = true
	elif pending_target_ready:
		var snapshot: Dictionary = game_engine.get_snapshot(0)
		var plan: Array = snapshot.get("players", [])[0].get("plan", [])
		if pending_target_action_index < plan.size():
			var action: Dictionary = plan[pending_target_action_index]
			for view in drop_views:
				var context: Dictionary = view.drop_context
				if int(context.get("player", -1)) == 0 and int(context.get("location", -1)) == int(action.get("location", -2)) and int(context.get("slot", -1)) == int(action.get("slot", -2)):
					origin = view.get_global_transform() * (view.size / 2)
					found = true
	if not found:
		target_arrow.hide()
		target_arrow.set_process(false)
		return
	var pointer := get_global_mouse_position()
	var locked := false
	for view in drop_views:
		if not view.get_global_rect().has_point(pointer):
			continue
		if dragging_spell_target:
			locked = view._accepts_drag_payload(active_drag_payload)
		else:
			var context: Dictionary = view.drop_context
			locked = int(context.get("player", -1)) == 1 and bool(context.get("occupied", false)) and not bool(context.get("safeguarded", false))
		if locked:
			pointer = view.get_global_transform() * (view.size / 2)
			break
	if is_instance_valid(held_spell_card):
		var wanted := Vector2.ONE * (1.1 if locked else 1.0)
		held_spell_card.scale = held_spell_card.scale.lerp(wanted, 1.0 - exp(-delta * 14.0))
	target_arrow.from = origin
	target_arrow.to = pointer
	target_arrow.locked = locked
	target_arrow.show()
	target_arrow.set_process(true)

func _animate_sacrifice_replay(event_start: int) -> void:
	for event in game_engine.state.get("events", []).slice(event_start):
		if String(event.get("type", "")) != "sacrifices_revealed":
			continue
		combat_animating = true
		var data: Dictionary = event["data"]
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "resolving_creatures"
		for owner in range(2):
			combat_visual_snapshot["players"][owner]["board"] = data["boards"][owner].duplicate(true)
			combat_visual_snapshot["players"][owner]["life"] = int(data["life"][owner])
			combat_visual_snapshot["players"][owner]["plan"] = []
		_render_game()
		var blocker := Control.new()
		blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		blocker.mouse_filter = Control.MOUSE_FILTER_STOP
		blocker.z_index = 100
		add_child(blocker)
		await get_tree().process_frame
		await get_tree().process_frame
		for record in data.get("victims", []):
			for view in drop_views:
				if int(view.get_meta("unit_uid", -1)) != int(record["uid"]):
					continue
				await _dissolve_card(view, Color(0.75, 0.6, 1.0)).finished
		blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

func _dissolve_card(view: Control, edge: Color = Color(1.0, 0.55, 0.15), duration: float = 0.75) -> Tween:
	var material := ShaderMaterial.new()
	material.shader = DissolveShader
	material.set_shader_parameter("size", view.size)
	material.set_shader_parameter("edge_color", edge)
	material.set_shader_parameter("progress", 0.0)
	view.material = material
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_method(func(value: float): material.set_shader_parameter("progress", value), 0.0, 1.0, duration).set_ease(Tween.EASE_IN)
	tween.tween_callback(view.hide)
	return tween

func _reveal_opponent_spell(card_id: String) -> void:
	var definition: Dictionary = card_catalog.get(card_id, {})
	if definition.is_empty():
		return
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 100
	add_child(blocker)
	var ghost := CardView.new()
	ghost.custom_minimum_size = Vector2(280, 280 * 170.0 / 120.0)
	ghost.size = ghost.custom_minimum_size
	ghost.pivot_offset = ghost.size / 2.0
	ghost.z_index = 120
	ghost.set_card(String(definition.get("name", "")), int(definition.get("cost", 0)), int(definition.get("power", 0)), true, String(definition.get("rules_text", "")), false, "", "", false, true, String(definition.get("art", "")), definition)
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost)
	var from := Vector2(size.x * 0.5, 30.0)
	var destination := Vector2(size.x * 0.5, size.y * 420.0 / 900.0)
	var flight := create_tween()
	flight.tween_method(func(t: float):
		var center := from.lerp(destination, t)
		center.y -= 40.0 * 4.0 * t * (1.0 - t)
		ghost.position = center - ghost.size / 2.0
		ghost.scale = Vector2.ONE * lerpf(96.0 / 280.0, 1.0, t), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await flight.finished
	await get_tree().create_timer(2.4).timeout
	var fade := _dissolve_card(ghost, Color(1.0, 0.55, 0.15), 0.6)
	await fade.finished
	ghost.queue_free()
	blocker.queue_free()

func _mark_pending_draws(event_start: int) -> void:
	pending_draw_uids.clear()
	for event in game_engine.state.get("events", []).slice(event_start):
		if String(event.get("type", "")) == "card_drawn" and int(event["data"].get("player", -1)) == 0:
			pending_draw_uids[int(event["data"].get("uid", -1))] = true

func _animate_draw_events(event_start: int, stage: String) -> void:
	var draws: Array = []
	var recent: Array = game_engine.state.get("events", []).slice(event_start)
	for event in recent:
		if String(event.get("type", "")) != "card_drawn":
			continue
		var data: Dictionary = event["data"]
		var preparation_draw := String(data.get("phase", "")) == "planning"
		if stage == "preparation" and (not preparation_draw or int(data.get("player", -1)) != 1):
			continue
		if stage == "mulligan" and (not preparation_draw or int(data.get("player", -1)) != 0):
			continue
		if stage not in ["preparation", "mulligan"] and preparation_draw:
			continue
		var turn_draw := String(data.get("phase", "")) == "turn_start"
		if stage == "effects" and turn_draw or stage == "turn" and not turn_draw:
			continue
		draws.append(data)
	if draws.is_empty():
		return
	combat_animating = true
	if stage == "effects":
		combat_visual_snapshot = game_engine.get_snapshot(0)
		combat_visual_snapshot["phase"] = "resolving_actions"
		for event in recent:
			if String(event.get("type", "")) == "location_combat_started":
				for owner in range(2):
					combat_visual_snapshot["players"][owner]["board"] = event["data"]["boards"][owner].duplicate(true)
					combat_visual_snapshot["players"][owner]["life"] = int(event["data"]["life"][owner])
					combat_visual_snapshot["players"][owner]["plan"] = []
				break
		_render_game()
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 100
	add_child(blocker)
	await get_tree().process_frame
	await get_tree().process_frame
	var last_flight: Tween
	var flight_index := 0
	for data in draws:
		var owner := int(data.get("player", -1))
		var uid := int(data.get("uid", -1))
		if not deck_views.has(owner) or not is_instance_valid(deck_views[owner]):
			continue
		var destination: Control = target_hand_views.get(uid) if owner == 0 else null
		if owner == 0 and not is_instance_valid(destination):
			pending_draw_uids.erase(uid)
			continue
		var deck: Control = deck_views[owner]
		var start_center: Vector2 = deck.get_global_transform() * (PileView.CARD_RECT.get_center())
		var finish_center := Vector2(size.x / 2 + 140, 8)
		var finish_size := Vector2(96, 136)
		var finish_rotation := 0.0
		if owner == 0:
			finish_center = destination.get_global_transform() * (destination.size / 2)
			finish_size = destination.size
			finish_rotation = destination.rotation
		var definition: Dictionary = card_catalog.get(String(data.get("card_id", "")), {}).duplicate(true) if owner == 0 else {}
		if owner == 0:
			definition["cost"] = destination.mana_cost
		last_flight = DrawFlight.play(self, start_center, finish_center, finish_size, finish_rotation, definition, owner == 0, float(flight_index) * 0.18, func():
			pending_draw_uids.erase(uid)
			if is_instance_valid(destination):
				destination.show()
		)
		flight_index += 1
	if last_flight != null:
		await last_flight.finished
	blocker.queue_free()
	combat_visual_snapshot.clear()
	combat_animating = false

func _resolve_pending_discards_ui() -> void:
	var requests: Array = game_engine.pending_discard_choices()
	while not requests.is_empty():
		var request: Dictionary = requests[0]
		var owner := int(request.get("player", -1))
		var players: Array = game_engine.get_snapshot(owner).get("players", [])
		var hand: Array = players[owner].get("hand", []) if owner >= 0 and owner < players.size() else []
		if hand.is_empty():
			break
		if owner != 0:
			game_engine.complete_pending_discard(owner, int(hand.back().get("uid", -1)))
			requests = game_engine.pending_discard_choices()
			continue
		combat_animating = true
		var popup := PopupPanel.new()
		popup.theme = UI.make()
		popup.exclusive = true
		var body := VBoxContainer.new()
		body.custom_minimum_size = Vector2(360, 0)
		body.add_theme_constant_override("separation", 8)
		var heading := _label("DIABRETE SOMBRIO · DESCARTE 1 CARTA", 17, UI.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold")
		body.add_child(heading)
		body.add_child(_label("Escolha uma carta da sua mão para descartar.", 14, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "bold"))
		for card in hand:
			var card_id := String(card.get("card_id", ""))
			var card_name := String(card_catalog.get(card_id, {}).get("name", card_id))
			var button := _button(card_name, false)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var card_uid := int(card.get("uid", -1))
			button.pressed.connect(_complete_diabrete_discard.bind(popup, card_uid))
			body.add_child(button)
		popup.add_child(body)
		add_child(popup)
		popup.popup_centered(Vector2i(420, 160 + hand.size() * 48))
		await discard_choice_completed
		combat_animating = false
		requests = game_engine.pending_discard_choices()

func _complete_diabrete_discard(popup: PopupPanel, card_uid: int) -> void:
	var result: Dictionary = game_engine.complete_pending_discard(0, card_uid)
	if not bool(result.get("ok", false)):
		return
	popup.queue_free()
	discard_choice_completed.emit()
