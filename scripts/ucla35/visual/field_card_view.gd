extends "res://scripts/ucla35/visual/card_face.gd"
## Compact, clickable card view used both on the battlefield and in hand.

signal inspected
signal activated
signal data_dropped(payload: Dictionary, role: String, context: Dictionary)

const GlowShader := preload("res://scripts/ucla35/visual/card_glow.gdshader")
const ShieldDomeShader := preload("res://scripts/ucla35/visual/shield_dome.gdshader")
const MobilityWindShader := preload("res://scripts/ucla35/visual/mobility_wind.gdshader")
const SafeguardVeilShader := preload("res://scripts/ucla35/visual/safeguard_veil.gdshader")
var _card_glow: ColorRect
var _shield_dome: ColorRect
var _safeguard_veil: ColorRect
var _safeguard_active := false
var _plain_shield_active := false
var _magic_shield_active := false

const UI := preload("res://scripts/ucla35/visual/theme.gd")
const ART := preload("res://assets/ucla35_visual/forest_sentinel.svg")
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

var hand_playable := false
var drag_glowing := false
var _drag_glow_is_mobility := false

const PLAYABLE_GLOW := Color("#4dff88")
const DROP_GLOW := Color("#ffd23f")
const MOBILITY_GLOW := Color("#4daaff")

## Voo, after the UCLA Card 2 float: an airborne creature hovers above its slot with a slow breathing
## bob and sway, while its shadow stays on the table. Fractions of the card size.
const FLOAT_LIFT := 0.065
const FLOAT_BOB := 0.032
const FLOAT_SWAY := 0.05
const FLOAT_GROW := 0.035
const FLOAT_BLEND_TIME := 0.9
var floating := false:
	get:
		return _floating
	set(value):
		_set_floating(value)
var _floating := false
var _float_strength := 0.0
var _float_tween: Tween
var _float_offset := Vector2.ZERO
var _float_scale := 1.0
var _layout_position := Vector2.ZERO
var _layout_known := false
var _flight_shadow: FlightShadow

## Ground shadow of a flying card, drawn behind it at the slot it hovers over.
class FlightShadow extends Control:
	var height := 0.0
	var strength := 0.0
	var sideways := 0.0

	func _draw() -> void:
		if strength <= 0.001:
			return
		var face := size
		var s := face.x / 120.0
		var fall := Vector2(0.06, 0.16) * face * height
		fall.x += sideways * 0.85
		var shadow_size := face * (1.0 - 0.05 * height)
		var origin := (face - shadow_size) / 2.0 + fall
		var blur := (4.0 + 10.0 * height) * s
		for layer in 5:
			var spread := blur * (layer / 4.0 - 0.4)
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0, 0, 0, 0.14 * (1.0 - 0.3 * height) * strength)
			box.set_corner_radius_all(int(maxf(2.0, 10.0 * s + spread)))
			draw_style_box(box, Rect2(origin, shadow_size).grow(spread))
		var center := face / 2.0 + fall * 0.5
		for factor in [0.37, 0.57]:
			var r: float = face.x * factor
			_draw_ellipse(center, Vector2(r, r * 0.45), Color(Color("#bfe6ff"), 0.06 * height * strength))

	func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
		var points := PackedVector2Array()
		for i in 28:
			var angle := TAU * i / 28.0
			points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
		draw_colored_polygon(points, color)

## One-shot Voo transition: a ring of wind under a take-off, a puff of dust at a landing.
class FlightBurst extends Control:
	var takeoff := true
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()
	var seed_value := 0

	func _draw() -> void:
		var face := size
		var s := face.x / 120.0
		var ground := Vector2(face.x / 2.0, face.y * 0.96)
		var fade := 1.0 - progress
		if takeoff:
			# Down-draft rings spreading on the table and streaks rising past the card sides.
			for ring in 3:
				var t := clampf(progress * 1.25 - ring * 0.16, 0.0, 1.0)
				if t <= 0.0:
					continue
				var r := face.x * (0.25 + 0.55 * t)
				_ring(ground, Vector2(r, r * 0.3), Color(Color("#d8f1ff"), 0.5 * (1.0 - t)), maxf(1.0, 2.4 * s * (1.0 - t)))
			for i in 6:
				var side := -1.0 if i % 2 == 0 else 1.0
				var pair := floorf(i / 2.0)
				var x := face.x / 2.0 + side * face.x * (0.32 + 0.06 * pair)
				var y := face.y * (0.95 - 0.75 * progress - 0.1 * pair)
				var length := face.y * 0.16 * fade
				draw_line(Vector2(x, y), Vector2(x, y + length), Color(Color("#e8f7ff"), 0.55 * fade), maxf(1.0, 1.6 * s), true)
		else:
			# Dust kicked sideways from the touchdown point.
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			for i in 10:
				var side := -1.0 if i % 2 == 0 else 1.0
				var reach := face.x * rng.randf_range(0.28, 0.62)
				var rise := face.y * rng.randf_range(0.02, 0.1)
				var eased := 1.0 - pow(1.0 - progress, 3.0)
				var point := ground + Vector2(side * reach * eased, -rise * eased)
				var radius := s * rng.randf_range(5.0, 10.0) * (0.6 + 0.8 * progress)
				draw_circle(point, radius, Color(Color("#c9b79a"), 0.42 * fade))
			_ring(ground, Vector2(face.x * (0.3 + 0.35 * progress), face.x * 0.08), Color(Color("#e9dcc4"), 0.4 * fade), maxf(1.0, 2.0 * s))

	func _ring(center: Vector2, radius: Vector2, color: Color, width: float) -> void:
		var points := PackedVector2Array()
		for i in 33:
			var angle := TAU * i / 32.0
			points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
		draw_polyline(points, color, width, true)

## Called by the board layout instead of setting `position`, so the hover can ride on top of it.
func set_layout_position(value: Vector2) -> void:
	_layout_position = value
	_layout_known = true
	position = value + _float_offset

func get_board_slot_center() -> Vector2:
	var parent := get_parent() as CanvasItem
	if _layout_known and parent != null:
		return parent.get_global_transform() * (_layout_position + size / 2.0)
	return get_global_transform() * (size / 2.0)

func _set_floating(value: bool) -> void:
	var changed := _floating != value
	_floating = value
	var target := 1.0 if value else 0.0
	if _float_tween != null and _float_tween.is_valid():
		_float_tween.kill()
	if not is_inside_tree() or not changed:
		_apply_float_strength(target)
		return
	if value:
		_spawn_flight_burst(true)
	_float_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.tween_method(_apply_float_strength, _float_strength, target, FLOAT_BLEND_TIME)
	if not value:
		_float_tween.tween_callback(_spawn_flight_burst.bind(false))

func _apply_float_strength(value: float) -> void:
	_float_strength = value
	resting_shadow = 1.0 - value
	if value > 0.0 and not is_instance_valid(_flight_shadow):
		_flight_shadow = FlightShadow.new()
		_flight_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flight_shadow.show_behind_parent = true
		add_child(_flight_shadow)
	set_process(value > 0.0 or _floating)
	_update_float()

func _spawn_flight_burst(takeoff: bool) -> void:
	if not occupied:
		return
	var burst := FlightBurst.new()
	burst.takeoff = takeoff
	burst.seed_value = int(get_meta("unit_uid", 0)) * 7919 + Time.get_ticks_msec()
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.show_behind_parent = takeoff
	burst.z_index = 0 if takeoff else 6
	burst.size = size
	burst.position = -_float_offset
	add_child(burst)
	var tween := burst.create_tween()
	tween.tween_property(burst, "progress", 1.0, 0.7 if takeoff else 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(burst.queue_free)

func _process(_delta: float) -> void:
	if _float_strength <= 0.0 and not _floating:
		set_process(false)
		return
	_update_float()

func _update_float() -> void:
	if not _layout_known:
		return
	# Another animation (mobility, attack lunge, death) moved the card: hold the hover until it is back.
	if position.distance_to(_layout_position + _float_offset) > 0.5 or not is_equal_approx(scale.x, _float_scale):
		return
	var strength := _float_strength
	var t := Time.get_ticks_msec() / 1000.0
	var phase := float(get_meta("unit_uid", 0)) * 2.399
	var breath := sin(t * TAU / 4.6 + phase) * 0.7 + sin(t * TAU / 8.9 + phase * 1.7) * 0.3
	var sway := sin(t * TAU / 6.1 + phase * 0.6) * 0.7 + sin(t * TAU / 11.3 + phase * 2.3) * 0.3
	var lift := FLOAT_LIFT + breath * FLOAT_BOB
	var height := strength * lift / (FLOAT_LIFT + FLOAT_BOB)
	_float_offset = Vector2(sway * size.x * FLOAT_SWAY * strength, -strength * lift * size.y)
	_float_scale = 1.0 + FLOAT_GROW * height
	pivot_offset = size / 2.0
	scale = Vector2.ONE * _float_scale
	position = _layout_position + _float_offset
	if is_instance_valid(_flight_shadow):
		_flight_shadow.size = size
		_flight_shadow.position = -_float_offset / _float_scale
		_flight_shadow.height = height
		_flight_shadow.strength = strength
		_flight_shadow.sideways = _float_offset.x / _float_scale
		_flight_shadow.queue_redraw()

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
		_shield_dome.name = "ShieldDome"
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
	shader_material.set_shader_parameter("detail", 1.0 if GraphicsQuality.effect_detail >= 0.7 else 0.0)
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
		# Match UCLA 2: the pointer sits inside the card, at 75% of its height.
		# Godot places the preview root at the pointer, so offset its visual child.
		var drag_root := Control.new()
		drag_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var preview := make_preview()
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		drag_root.add_child(preview)
		preview.position = -Vector2(preview.size.x / 2.0, preview.size.y * 0.75)
		set_drag_preview(drag_root)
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
	var playable := hand_playable or (drag_enabled and String(drag_payload.get("source", "")) == "hand_card")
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
