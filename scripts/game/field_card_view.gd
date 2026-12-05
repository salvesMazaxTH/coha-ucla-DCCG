extends "res://scripts/ui/card_face.gd"
## Compact, clickable card view used both on the battlefield and in hand.

signal inspected
signal activated
signal data_dropped(payload: Dictionary, role: String, context: Dictionary)

const GlowShader := preload("res://scripts/ui/shaders/card_glow.gdshader")
const ShieldDomeShader := preload("res://scripts/ui/shaders/shield_dome.gdshader")
const MobilityWindShader := preload("res://scripts/ui/shaders/mobility_wind.gdshader")
const SafeguardVeilShader := preload("res://scripts/ui/shaders/safeguard_veil.gdshader")
var _card_glow: ColorRect
var _shield_dome: ColorRect
var _safeguard_veil: ColorRect
var _safeguard_active := false
var _plain_shield_active := false
var _magic_shield_active := false

const UI := preload("res://scripts/ui/ui_theme.gd")
const ART := preload("res://assets/card_art/forest_sentinel.svg")
static var _art_cache: Dictionary = {}

var card_definition: Dictionary = {}

var _inspect_press := false
var _inspect_origin := Vector2.ZERO

var mana_cost := 0
var card_power := 0
var card_name := ""
var card_text := ""
var card_art_path := ""
var occupied := false
var highlighted := false
var clickable := false
var damage_marked := 0
var card_status := ""
var show_name_on_face := true
var drag_enabled := false
var drag_payload: Dictionary = {}
var drop_enabled := false
var drop_role := ""
var drop_context: Dictionary = {}
const ABILITY_GLOW := Color("#c07bff")
var ability_ready := false

var drag_glowing := false
var _drag_glow_is_mobility := false

const PLAYABLE_GLOW := Color("#4dff88")
const DROP_GLOW := Color("#ffd23f")
const MOBILITY_GLOW := Color("#4daaff")

func show_mobility_wind() -> void:
	var wind := ColorRect.new()
	wind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wind.z_index = 5
	var wind_material := ShaderMaterial.new()
	wind_material.shader = MobilityWindShader
	wind.material = wind_material
	add_child(wind)

func setup(cost: int, power: int, is_occupied: bool = true, label_for_slot: String = "") -> void:
	set_card(label_for_slot if is_occupied else "", cost, power, is_occupied, "", false, label_for_slot)

func set_card(title: String, cost: int, power: int, is_occupied: bool, rules_text: String = "", selected: bool = false, empty_label: String = "LIVRE", status_text: String = "", can_click: bool = true, name_on_face: bool = true, artwork: String = "", definition: Dictionary = {}) -> void:
	card_definition = definition.duplicate(true)
	card_name = title
	mana_cost = cost
	card_power = power
	occupied = is_occupied
	card_text = rules_text
	card_art_path = artwork
	highlighted = selected
	card_status = status_text
	clickable = can_click
	show_name_on_face = name_on_face
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(112, 156)
	_update_mouse_filter()
	tooltip_text = "Clique para inspecionar · botão direito durante a seleção de alvo" if is_occupied else empty_label
	queue_redraw()

func configure_drag(payload: Dictionary, enabled: bool) -> void:
	drag_payload = payload.duplicate(true)
	drag_enabled = enabled
	_update_mouse_filter()
	queue_redraw()

func configure_drop(role: String, context: Dictionary, enabled: bool = true) -> void:
	drop_role = role
	drop_context = context.duplicate(true)
	drop_enabled = enabled
	_update_mouse_filter()

func set_drag_glow(payload: Dictionary, active: bool) -> void:
	drag_glowing = active and _accepts_drag_payload(payload)
	_drag_glow_is_mobility = drag_glowing and String(payload.get("source", "")) == "mobility"
	queue_redraw()

func set_protection_shields(plain_shield: bool, magic_shield: bool) -> void:
	_plain_shield_active = plain_shield
	_magic_shield_active = magic_shield
	_update_shield_dome()

func _update_shield_dome() -> void:
	if not _plain_shield_active and not _magic_shield_active:
		if is_instance_valid(_shield_dome):
			_shield_dome.hide()
		return
	if not is_instance_valid(_shield_dome):
		_shield_dome = ColorRect.new()
		_shield_dome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shield_dome.z_index = 4
		var material := ShaderMaterial.new()
		material.shader = ShieldDomeShader
		material.set_shader_parameter("phase", randf() * 10.0)
		_shield_dome.material = material
		add_child(_shield_dome)
	var face := size
	var side_room := face.x * 0.26
	var top_room := face.x * 0.19
	_shield_dome.position = Vector2(-side_room, -top_room)
	_shield_dome.size = Vector2(face.x + side_room * 2.0, top_room + face.y * 0.76)
	var shader_material := _shield_dome.material as ShaderMaterial
	shader_material.set_shader_parameter("rect_size", _shield_dome.size)
	shader_material.set_shader_parameter("face_rect", Vector4(side_room, top_room, face.x, face.y))
	shader_material.set_shader_parameter("base_pixel", 1.0 / 120.0)
	shader_material.set_shader_parameter("plain_on", 1.0 if _plain_shield_active else 0.0)
	shader_material.set_shader_parameter("spell_on", 1.0 if _magic_shield_active else 0.0)
	shader_material.set_shader_parameter("supreme_on", 0.0)
	shader_material.set_shader_parameter("detail", 1.0)
	_shield_dome.show()

func set_safeguard_veil(active: bool) -> void:
	_safeguard_active = active
	_update_safeguard_veil()

func _update_safeguard_veil() -> void:
	if not _safeguard_active:
		if is_instance_valid(_safeguard_veil):
			_safeguard_veil.hide()
		return
	if not is_instance_valid(_safeguard_veil):
		_safeguard_veil = ColorRect.new()
		_safeguard_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_safeguard_veil.z_index = 3
		var material := ShaderMaterial.new()
		material.shader = SafeguardVeilShader
		material.set_shader_parameter("phase", randf() * 10.0)
		_safeguard_veil.material = material
		add_child(_safeguard_veil)
	var base_pixel := size.x / 120.0
	var margin := 14.0 * base_pixel
	_safeguard_veil.position = -Vector2.ONE * margin
	_safeguard_veil.size = size + Vector2.ONE * margin * 2.0
	var shader_material := _safeguard_veil.material as ShaderMaterial
	shader_material.set_shader_parameter("rect_size", _safeguard_veil.size)
	shader_material.set_shader_parameter("margin", margin)
	shader_material.set_shader_parameter("corner_radius", 10.0 * base_pixel)
	_safeguard_veil.show()

func _notification(what: int) -> void:
	if what != NOTIFICATION_RESIZED:
		return
	if _plain_shield_active or _magic_shield_active:
		_update_shield_dome()
	if _safeguard_active:
		_update_safeguard_veil()

func _update_mouse_filter() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if occupied or clickable or drag_enabled or drop_enabled or not drag_payload.is_empty() else Control.MOUSE_FILTER_IGNORE

func _get_drag_data(_at_position: Vector2) -> Variant:
	if not drag_enabled:
		return null
	_inspect_press = false
	if String(drag_payload.get("source", "")) == "hand_card" and bool(drag_payload.get("needs_target", false)):
		# Targeted spells aim with an arrow: no card follows the cursor, the arena holds the lifted card.
		var no_preview := Control.new()
		no_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_drag_preview(no_preview)
	else:
		set_drag_preview(make_preview())
	get_viewport().gui_set_drag_description(card_name)
	return drag_payload.duplicate(true)

## Non-interactive copy of this card at the same size, used as drag preview or lifted ghost.
func make_preview() -> Control:
	var preview: Control = get_script().new()
	preview.set_card(card_name, mana_cost, card_power, occupied, card_text, false, "", card_status, false, show_name_on_face, card_art_path, card_definition)
	preview.custom_minimum_size = size
	preview.size = size
	return preview

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return _accepts_drag_payload(data)

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if _accepts_drag_payload(data):
		data_dropped.emit(data.duplicate(true), drop_role, drop_context.duplicate(true))

func _accepts_drag_payload(data: Variant) -> bool:
	if not drop_enabled or typeof(data) != TYPE_DICTIONARY or bool(drop_context.get("blocked", false)):
		return false
	if String(data.get("source", "")) == "mobility":
		# Mobility: any empty own slot, in either Local.
		return drop_role == "unit_slot" and int(drop_context.get("player", -1)) == 0 and bool(drop_context.get("empty", false))
	if String(data.get("source", "")) != "hand_card":
		return false
	if int(data.get("cost", 0)) > int(drop_context.get("available_mana", 0)):
		return false
	if bool(data.get("needs_sacrifice", false)) and not bool(data.get("sacrifice_available", false)):
		return false
	match drop_role:
		"unit_slot":
			var needs_sacrifice := bool(data.get("needs_sacrifice", false))
			var normal_empty_slot := bool(drop_context.get("empty", false)) and (not needs_sacrifice or bool(data.get("sacrifice_available", false)))
			var may_sacrifice := needs_sacrifice or bool(data.get("optional_sacrifice", false))
			var sacrifice_replacement := may_sacrifice and bool(drop_context.get("occupied", false)) and int(drop_context.get("uid", -1)) >= 0 and bool(drop_context.get("sacrifice_available", false))
			# Any-target spells (can_target_any) may also be dropped on an own creature.
			var own_unit_spell_target := String(data.get("card_type", "")) == "spell" and bool(data.get("needs_target", false)) and bool(data.get("can_target_any", false)) and bool(drop_context.get("occupied", false)) and int(drop_context.get("uid", -1)) >= 0
			if own_unit_spell_target and int(drop_context.get("player", -1)) == 0:
				return true
			return String(data.get("card_type", "")) == "creature" and int(drop_context.get("player", -1)) == 0 and (normal_empty_slot or sacrifice_replacement)
		"unit_target":
			return String(data.get("card_type", "")) == "spell" and bool(data.get("needs_target", false)) and int(drop_context.get("player", -1)) == 1 and bool(drop_context.get("occupied", false)) and not bool(drop_context.get("safeguarded", false))
		_:
			return false

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and occupied:
		inspected.emit()
		accept_event()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_inspect_press = occupied or clickable
			_inspect_origin = event.position
		elif _inspect_press and event.position.distance_to(_inspect_origin) < 14:
			_inspect_press = false
			if clickable:
				activated.emit()
			else:
				inspected.emit()
			accept_event()

func _draw() -> void:
	if occupied:
		draw_card_face(_art_texture(), card_name, mana_cost, card_power, card_text, card_definition, show_name_on_face, card_status, damage_marked)
	else:
		draw_style_box(UI.box(Color(0.03, 0.025, 0.04, 0.25), 10, Color(UI.GOLD, 0.16)), Rect2(Vector2.ZERO, size))
		if is_instance_valid(_gem_layer) and _gem_layer.visible:
			call_deferred("_set_champion_gem_layer", false)
	_update_card_glow()

func _art_texture() -> Texture2D:
	if card_art_path.is_empty():
		return ART
	if not _art_cache.has(card_art_path):
		_art_cache[card_art_path] = load(card_art_path) if ResourceLoader.exists(card_art_path) else ART
	var texture: Variant = _art_cache[card_art_path]
	return texture if texture is Texture2D else ART


func _update_card_glow() -> void:
	# Only hand cards show the green "playable" glow; a Mobility unit keeps its wind effect instead.
	var playable := drag_enabled and String(drag_payload.get("source", "")) == "hand_card"
	var frozen := bool(card_definition.get("visual_statuses", {}).get("frozen", false))
	var active := highlighted or drag_glowing or playable or ability_ready or frozen
	if not active:
		if is_instance_valid(_card_glow):
			_card_glow.hide()
		return
	if not is_instance_valid(_card_glow):
		_card_glow = ColorRect.new()
		_card_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shader_material := ShaderMaterial.new()
		shader_material.shader = GlowShader
		shader_material.set_shader_parameter("phase", randf() * 10.0)
		_card_glow.material = shader_material
		add_child(_card_glow)
	var base_pixel := size.x / 120.0
	# Original UCLA 2 highlight: four exterior rings, with its exact fade and pulse.
	var margin := (2.0 + 3.0 * 2.2 + 2.2 / 2.0) * base_pixel + 1.0
	if frozen:
		margin = maxf(margin, (1.5 + 4.0 * 2.6 + 2.8 / 2.0) * base_pixel + 1.0)
	_card_glow.position = -Vector2.ONE * margin
	_card_glow.size = size + Vector2.ONE * margin * 2
	var shader_material := _card_glow.material as ShaderMaterial
	shader_material.set_shader_parameter("rect_size", _card_glow.size)
	shader_material.set_shader_parameter("margin", margin)
	shader_material.set_shader_parameter("corner_radius", 10.0 * base_pixel)
	shader_material.set_shader_parameter("base_pixel", base_pixel)
	var highlight_on := highlighted or drag_glowing or playable or ability_ready
	shader_material.set_shader_parameter("ring0_color", _glow_color(playable) if highlight_on else Color(0, 0, 0, 0))
	shader_material.set_shader_parameter("ring0_shape", Vector4(4, 2.0, 2.2, 2.2))
	shader_material.set_shader_parameter("ring0_fade", Vector2(0.9, 0.22))
	shader_material.set_shader_parameter("ring0_wave", Vector4(0.825, 0.175, 4.0, 0.0))
	# Congelado: the ice-blue rings of UCLA Card 2, growing in with frost_grow.
	shader_material.set_shader_parameter("ring1_color", Color(FROST_DEEP, frost_grow) if frozen else Color(0, 0, 0, 0))
	shader_material.set_shader_parameter("ring1_shape", Vector4(5, 1.5, 2.6, 2.8))
	shader_material.set_shader_parameter("ring1_fade", Vector2(0.95, 0.17))
	shader_material.set_shader_parameter("ring1_wave", Vector4(0.75, 0.25, 2.5, 0.0))
	_card_glow.show()

func _glow_color(playable: bool) -> Color:
	if drag_glowing and _drag_glow_is_mobility:
		return MOBILITY_GLOW
	if playable and not drag_glowing and not highlighted:
		return PLAYABLE_GLOW
	if ability_ready and not drag_glowing and not highlighted:
		return ABILITY_GLOW
	return DROP_GLOW
