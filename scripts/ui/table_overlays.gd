class_name TableOverlays
extends RefCounted
## The windows drawn over the table: card overlay, pause and concede menus, graveyard viewer, search reveal
## Main (`host`) owns the table and the match state they read.
const CommanderWordingScript = preload("res://scripts/ui/commander_wording.gd")
const HubGlyphIconScript = preload("res://scripts/ui/hub_glyph_icon.gd")
## Hash of the pending search the player folded away to look at the table (-1 = none). Comparing the
## hash instead of a flag means the next search always opens expanded.
var search_minimized_signature := -1
var search_opened_signature := -1 ## the opponent's choice the player asked to see (those start folded)
var grave_panel: PanelContainer
var grave_scroll: ScrollContainer
var grave_owner := 0
var grave_filter := "all"
var grave_drag_ms := -1000 ## last finger-drag in the viewer: taps right after it are not clicks
var grave_cost_mode := false
var grave_cost_selected: Array[int] = []
var _grave_cost_faces := {}
var _grave_cost_needed := 0
var _grave_cost_count: Label
var _grave_cost_confirm: Button
var search_scroll: ScrollContainer ## the one-row card strip of the open pick window (null when none)
## Vislumbrar / Garimpar answer being built: the card order left to right (first = new top card) and the
## cards marked to leave the deck. Reset whenever the pending search changes.
var scry_signature := -1
var scry_order: Array = []
var scry_away: Dictionary = { }
var search_drag_ms := -1000 ## last scroll of that strip: taps and long-presses right after it are not picks
## A finger always trembles a little during a tap; it only counts as a swipe once it has travelled this far (screen pixels).
const SWIPE_START_DISTANCE := 14.0

var host
var _match_modal_layer: CanvasLayer

func _init(host_node) -> void:
	host = host_node


## " (agora: N)" for cards whose text counts something (Jeff: unit cards in the own graveyard), so the
## player can add it to the base stats; " (N/M)" for the Gigantes. Empty for the rest.
func scale_suffix(p: int, cd: Dictionary, card_id := "") -> String:
	var healing_spell_damage: int = host.g.healing_spell_base_damage(p, cd)
	if healing_spell_damage >= 0:
		return "\n\n[color=#ffd18c][b]Dano agora: %d[/b][/color] (sem modificadores)" % healing_spell_damage
	# a "shared_x" card (Drex): the X grows during the match, so the overlay shows the current value
	if card_id != "" and cd.has("shared_x"):
		return " (X agora: %d)" % host.g.shared_x_of(p, card_id)
	var fragment_progress: Dictionary = host.g.fragment_progress(p, cd, card_id)
	if not fragment_progress.is_empty():
		return "

[b]Fragmentos concedidos: %d/%d · Fragmentos em campo: %d/%d[/b]" % [
			fragment_progress["given"], fragment_progress["given_needed"],
			fragment_progress["markers"], fragment_progress["markers_needed"]]
	var progress: Dictionary = host.g.window_progress(p, cd)
	if not progress.is_empty():
		# cost reductions that ask for an amount over a window (Gigantes): how far along, e.g. "(3/8)"
		return " (%d/%d)" % [progress["have"], progress["need"]]
	var n: int = host.g.scale_count(p, cd)
	return " (agora: %d)" % n if n >= 0 else ""


## Local pre-play choice, intentionally not a GameState search or a target on the table.
func pick_play_sacrifice(card_id: String, payers: Array, callback: Callable, purpose := "") -> void:
	if payers.is_empty():
		host.show_toast("Nenhuma criatura pode pagar o custo adicional.")
		return
	close_overlay()
	var scrim := ColorRect.new()
	scrim.name = "PlaySacrificePicker"
	scrim.color = Color(0.035, 0.025, 0.03, 0.9)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.z_index = 45
	host.overlay = scrim
	host.add_child(scrim)

	var panel := PanelContainer.new()
	var style := UITheme.panel(16)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	scrim.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	content.add_child(host.make_label("CUSTO ADICIONAL  /  SACRIFÍCIO", 26, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold"))
	var title := purpose if not purpose.is_empty() else "jogar %s" % String(CardDB.card(card_id).get("name", card_id))
	content.add_child(host.make_label("Escolha uma criatura para %s." % title, 18, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "body"))

	var columns := mini(5, payers.size())
	var gap := 12.0
	var card_scale := minf(1.0, (host.stage_w - 126.0 - gap * (columns - 1)) / (columns * CardView.BASE.x))
	var width := columns * CardView.BASE.x * card_scale + gap * (columns - 1) + 14.0
	var height := ceili(float(payers.size()) / columns) * (CardView.BASE.y * card_scale + gap)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(width, minf(height, host.STAGE_H - 290.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", int(gap))
	grid.add_theme_constant_override("v_separation", int(gap))
	scroll.add_child(grid)

	var selection := {"uid": 0, "view": null}
	var confirm: Button = host.make_button("CONFIRMAR SACRIFÍCIO", func():
		if host.overlay != scrim or int(selection["uid"]) == 0:
			return
		var payer := int(selection["uid"])
		close_overlay()
		callback.call(payer)
	, true)
	confirm.disabled = true
	for payer: int in payers:
		var unit: Card = host.g.find_unit(payer)
		if unit == null:
			continue
		var face: CardView = host.new_format_card(unit.card_id, host.display_instance_for_card(unit), card_scale)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(face)
		var hit := Button.new()
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.tooltip_text = String(CardDB.card(unit.card_id).get("name", unit.card_id))
		for key in ["normal", "hover", "pressed"]:
			hit.add_theme_stylebox_override(key, StyleBoxEmpty.new())
		hit.mouse_entered.connect(func(): face.hovered = true)
		hit.mouse_exited.connect(func(): face.hovered = false)
		hit.pressed.connect(func():
			if is_instance_valid(selection["view"]):
				selection["view"].highlight = host.OK
			selection["uid"] = payer
			selection["view"] = face
			face.highlight = host.SEL
			confirm.disabled = false
		)
		face.add_child(hit)
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	var cancel: Button = host.make_button("CANCELAR", close_overlay)
	cancel.custom_minimum_size = Vector2(135, 44)
	confirm.custom_minimum_size = Vector2(225, 44)
	actions.add_child(cancel)
	actions.add_child(confirm)
	panel.reset_size()
	panel.position = (Vector2(host.stage_w, host.STAGE_H) - panel.size) / 2.0
	cancel.grab_focus()


func show_equipment_collection(unit: Card, owner: int, selecting := false) -> void:
	if unit.equipped_cards.is_empty():
		return
	close_overlay()
	host.overlay = ColorRect.new()
	host.overlay.color = Color(0, 0, 0, 0.84)
	host.overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.overlay.z_index = 45
	var collection: Control = host.overlay
	var aim: Dictionary = host.targeting.duplicate(true) if selecting else {}
	host.overlay.gui_input.connect(_dismiss_overlay_on_input)
	host.add_child(host.overlay)

	var columns := mini(5, unit.equipped_cards.size())
	var gap := 12.0
	var card_scale := minf(1.0, (host.stage_w - 120.0 - gap * (columns - 1)) / (columns * CardView.BASE.x))
	var grid_width := columns * CardView.BASE.x * card_scale + gap * (columns - 1)
	var rows := ceili(float(unit.equipped_cards.size()) / columns)
	var grid_height := rows * CardView.BASE.y * card_scale + gap * (rows - 1)

	var panel := PanelContainer.new()
	var panel_style := UITheme.panel(14)
	panel_style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", panel_style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size.x = grid_width + 48.0
	host.overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)
	content.add_child(
		host.make_label(
			"EQUIPAMENTOS DE %s" % String(CardDB.card(unit.card_id).get("name", unit.card_id)),
			28,
			UITheme.GOLD_LIGHT,
			HORIZONTAL_ALIGNMENT_CENTER,
			"title_bold",
			5,
		)
	)
	content.add_child(
		host.make_label(
			"%d equipamento(s) · clique em uma carta para inspecionar" % unit.equipped_cards.size() if not selecting else "Escolha o equipamento que será alvo.",
			17,
			UITheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER,
			"body",
		)
	)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(grid_width, minf(grid_height, host.STAGE_H - 280.0))
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", int(gap))
	grid.add_theme_constant_override("v_separation", int(gap))
	scroll.add_child(grid)
	for worn: Card in unit.equipped_cards:
		var equipment_data: Dictionary = host._artifact_view_data(worn)
		var card_view: CardView = host.new_format_card(worn.card_id, equipment_data, card_scale)
		card_view.snowball_level = int(host.g.players[owner]["snowball"])
		card_view.text_suffix = scale_suffix(owner, CardDB.card(worn.card_id), worn.card_id)
		card_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(card_view)
		# A real button owns the hit area (mouse, touch and keyboard), so ScrollContainer
		# gestures and the CardView's game-table drag logic cannot swallow inspection.
		var inspect := Button.new()
		inspect.name = "InspectEquipment"
		inspect.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var valid_pick: bool = selecting and host._is_target(worn.uid)
		if valid_pick:
			card_view.highlight = host.TARGET
		inspect.disabled = selecting and not valid_pick
		inspect.tooltip_text = ("Mirar " if selecting else "Inspecionar ") + String(CardDB.card(worn.card_id).get("name", worn.card_id))
		for style in ["normal", "hover", "pressed"]:
			inspect.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		inspect.mouse_entered.connect(func(): card_view.hovered = true)
		inspect.mouse_exited.connect(func(): card_view.hovered = false)
		if selecting:
			inspect.pressed.connect(_pick_equipment_target.bind(worn.uid, collection, aim), CONNECT_DEFERRED)
		else:
			inspect.pressed.connect(_inspect_worn_artifact.bind(card_view, collection, unit.uid, owner), CONNECT_DEFERRED)
			inspect.gui_input.connect(func(event: InputEvent):
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
					inspect.accept_event()
					_inspect_worn_artifact.call_deferred(card_view, collection, unit.uid, owner)
			)
		card_view.add_child(inspect)
		inspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if selecting and host._is_target(unit.uid):
		content.add_child(host.make_button("MIRAR A CRIATURA", _pick_equipment_target.bind(unit.uid, collection, aim)))
	var close_button: Button = host.make_button("FECHAR", close_overlay)
	close_button.custom_minimum_size = Vector2(grid_width, 44)
	content.add_child(close_button)
	panel.reset_size()
	panel.position = (Vector2(host.stage_w, host.STAGE_H) - panel.size) / 2.0


func _pick_equipment_target(uid: int, collection: Control, aim: Dictionary) -> void:
	if not is_instance_valid(collection) or host.overlay != collection or host.g == null:
		return
	if host.targeting != aim or not host.viewer_can_act() or not host._is_target(uid):
		close_overlay()
		return
	if host._wait_for_table(_pick_equipment_target.bind(uid, collection, aim)):
		return
	close_overlay()
	host._fire_target(uid)


func _inspect_worn_artifact(view: CardView, collection: Control, bearer_uid: int, owner: int) -> void:
	if not is_instance_valid(view) or not is_instance_valid(collection) or host.overlay != collection or host.g == null:
		return
	show_overlay(view)
	if host.overlay == null or host.overlay == collection:
		return
	var back: Button = host.make_button("Voltar aos equipamentos", func():
		var bearer: Card = host.g.find_unit(bearer_uid) if host.g != null else null
		if bearer == null or bearer.equipped_cards.is_empty():
			close_overlay()
		else:
			show_equipment_collection(bearer, owner)
	)
	back.position = Vector2(host.stage_w - 345.0, 28.0)
	back.custom_minimum_size = Vector2(315, 48)
	host.overlay.add_child(back)


func _dismiss_overlay_on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		close_overlay()


func show_overlay(v: CardView) -> void:
	if v.face_down:
		return
	close_overlay()
	var cd := CardDB.card_for(v.card_id, v.inst)
	host.overlay = ColorRect.new()
	host.overlay.color = Color(0, 0, 0, 0.82)
	host.overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	# above board badges (the "N EQ." tag uses z 20) and flying card ghosts (up to 30)
	host.overlay.z_index = 45
	host.overlay.gui_input.connect(
		func(e):
			if e is InputEventMouseButton and e.pressed:
				close_overlay(),
	)
	host.add_child(host.overlay)
	# the big card and the full text are built by CardOverlay (tools/view_card.gd shows the same thing)
	var commander_rules: bool = v.commander_rules or host.commander_rules_enabled()
	var rt_x := CardOverlay.build(
		host.overlay,
		host.stage_w,
		v.card_id,
		v.inst,
		v.cost_override,
		v.text_suffix,
		v.snowball_level,
		v.text_bonuses,
		commander_rules,
	)
	_add_base_card_button(v.card_id, commander_rules)
	_add_full_art_button(String(cd.get("art", "")))
	if cd.get("type") == "provision" and host.g != null and host.viewer_can_act() and not host.g.provision_options(host.viewer, v.uid).is_empty():
		var provision_uid := v.uid
		var provision_id := v.card_id
		var play_button: Button = host.make_button(
			"Jogar Provisão · 1",
			func():
				close_overlay()
				host.run_or_queue_input(host._open_provision_prompt.bind(provision_uid, provision_id)),
			true,
		)
		play_button.position = Vector2(rt_x, 820.0 + host.BOT)
		play_button.custom_minimum_size = Vector2(520, 96)
		host.overlay.add_child(play_button)
	var show_activate: bool = cd.has("activated") and host.g != null and host.viewer_can_act() and host.g.can_activate(
			host.viewer,
			v.uid,
			true,
		)
	var show_field_equip: bool = cd.has("equip_from_field") and host.g != null and host.viewer_can_act() and host.g.can_equip_from_field(
			host.viewer,
			v.uid,
			true,
		)
	var action_count := int(show_activate) + int(show_field_equip)
	var action_width := 520.0 if action_count < 2 else 250.0
	var action_index := 0
	if show_activate:
		var ab: Dictionary = cd["activated"]
		var ab_uid := v.uid
		var ab_btn: Button = host.make_button(
			"Ativar (%d)" % int(ab["cost"]),
			func():
				close_overlay()
				host._close_artifact_grid()
				# during an animation the activation waits for it to end (and checks again that it is still allowed)
				host.run_or_queue_input(
					func():
						if not host.viewer_can_act() or not host.g.can_activate(host.viewer, ab_uid, true):
							return
						if ab.has("extra_cost"):
							# the extra cost (discard a card or sacrifice an ally) is chosen first, in a two-block window
							host.open_activation_cost_prompt(ab_uid)
							return
						var spec: String = host.g.target_spec(ab["effects"])
						if spec == "":
							host.handle_action_result(host.g.activate(host.viewer, ab_uid, 0))
						else:
							host.targeting = { "kind": "unit_ability", "uid": ab_uid, "spec": spec }
							host.begin_aim(host.artifact_aim_origin(ab_uid))
							host.render_table(),
				),
			true,
		)
		ab_btn.position = Vector2(rt_x + action_index * (action_width + 20.0), 820.0 + host.BOT)
		ab_btn.custom_minimum_size = Vector2(action_width, 96)
		host.overlay.add_child(ab_btn)
		action_index += 1
	if show_field_equip:
		var equip_uid := v.uid
		var equip_action: Dictionary = cd["equip_from_field"]
		var equip_btn: Button = host.make_button(
			"Equipar %d" % int(equip_action["cost"]),
			func():
				close_overlay()
				host._close_artifact_grid()
				host.run_or_queue_input(
					func():
						if not host.viewer_can_act() or not host.g.can_equip_from_field(host.viewer, equip_uid, true):
							return
						var spec: String = host.g.target_spec(equip_action["effects"])
						if spec == "":
							return
						host.targeting = { "kind": "field_equip", "uid": equip_uid, "spec": spec }
						var origin := equip_uid
						if not host.views.has(origin):
							var equipment: Card = host.g.find_equip_artifact(equip_uid)
							var bearer: Card = host.g.equipment_carrier(equipment) if equipment != null else null
							if bearer != null:
								origin = bearer.uid
						var source_view: Control = host.views.get(origin)
						host.begin_aim(host.visual_rect_of(source_view).get_center() if is_instance_valid(source_view) else host.artifact_aim_origin(equip_uid))
						host.render_table(),
				),
			true,
		)
		equip_btn.add_theme_color_override("font_color", CardView.ACTION_KEYWORD_COL)
		equip_btn.position = Vector2(rt_x + action_index * (action_width + 20.0), 820.0 + host.BOT)
		equip_btn.custom_minimum_size = Vector2(action_width, 96)
		host.overlay.add_child(equip_btn)
	if host.g != null and host.viewer_can_act() and requiem_uids(host.viewer).has(v.uid):
		# cast a Réquiem card directly from its graveyard viewer
		var requiem_uid := v.uid
		var requiem_card_id := v.card_id
		var requiem_btn: Button = host.make_button(
			("Invocar via Réquiem (%d)" if CardDB.card(v.card_id)["type"] == "unit" else "Lançar Réquiem (%d)") % v.cost_override,
			func():
				close_overlay()
				close_graveyard()
				host.cast_requiem(requiem_uid, requiem_card_id),
			true,
		)
		requiem_btn.position = Vector2(rt_x, 820.0 + host.BOT)
		requiem_btn.custom_minimum_size = Vector2(520, 96)
		host.overlay.add_child(requiem_btn)
	if host.g != null and host.viewer_can_act() and host.g.can_prepare(host.viewer, v.uid):
		var prepare_uid := v.uid
		var prepare_btn: Button = host.make_button(
			"Preparar (%d)" % int(cd.get("preparar_cost", 0)),
			func():
				close_overlay()
				host.run_or_queue_input(func():
					if host.g != null and host.viewer_can_act() and host.g.can_prepare(host.viewer, prepare_uid):
						host.handle_action_result(host.g.prepare_card(host.viewer, prepare_uid))),
			true,
		)
		prepare_btn.add_theme_color_override("font_color", CardView.ACTION_KEYWORD_COL)
		prepare_btn.position = Vector2(rt_x, 820.0 + host.BOT)
		prepare_btn.custom_minimum_size = Vector2(520, 96)
		host.overlay.add_child(prepare_btn)
	if cd.has("transform") and host.g != null and host.viewer_can_act() and host.g.can_transform(host.viewer, v.uid):
		var tb: Button = host.make_button(
			"Transformar (%d)" % int(cd["transform"]["cost"]),
			func():
				close_overlay()
				host.handle_action_result(host.g.transform(host.viewer, v.uid)),
			true,
		)
		tb.position = Vector2(rt_x, 820.0 + host.BOT)
		tb.custom_minimum_size = Vector2(520, 96)
		host.overlay.add_child(tb)


## An eye button above the big card in the overlay: while it is held, the card and its text are shown as
## printed (no buffs, debuffs, markers or resets); letting go brings the live card back.
func _add_base_card_button(card_id: String, commander_rules := false) -> void:
	# call right after CardOverlay.build: the text panel is the overlay's last child at this point
	var text_panel := host.overlay.get_child(host.overlay.get_child_count() - 1) as RichTextLabel
	var live_text := text_panel.text
	var printed_text := CardOverlay.describe(card_id, { }, -1, "", GameState.SNOWBALL_BASE_LEVEL, {}, commander_rules)
	# the printed card has no buffs or debuffs, so the Modificadores column hides while it shows
	var modifiers_panel := host.overlay.get_node_or_null(CardOverlay.StatModifiersPanel.NODE_NAME) as Control
	var card_scale := CardOverlay.big_card_scale(host.stage_w, modifiers_panel != null)
	var base_card := CardOverlay.build_base_card(host.overlay, host.stage_w, card_id, card_scale, commander_rules)
	var button_size := Vector2(CardView.BASE.x * card_scale, 84.0)
	var button := Button.new()
	button.custom_minimum_size = button_size
	button.size = button_size
	button.position = Vector2(CardOverlay.big_card_position(host.stage_w, card_scale).x, CardOverlay.BIG_CARD_Y - button_size.y - 16.0)
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = "Segure para ver a carta como foi impressa."
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(56.0, button_size.y / 2.0)
	icon.draw.connect(
		func():
			# an eye: two lens-shaped lids around a round pupil
			var upper_lid := PackedVector2Array()
			var lower_lid := PackedVector2Array()
			for step in range(-10, 11):
				var across := step / 10.0
				var lid_height := 15.0 * (1.0 - across * across)
				upper_lid.append(Vector2(across * 26.0, -lid_height))
				lower_lid.append(Vector2(across * 26.0, lid_height))
			icon.draw_polyline(upper_lid, UITheme.GOLD_LIGHT, 3.0)
			icon.draw_polyline(lower_lid, UITheme.GOLD_LIGHT, 3.0)
			icon.draw_circle(Vector2.ZERO, 8.0, UITheme.GOLD_LIGHT),
	)
	button.add_child(icon)
	var caption: Label = host.make_label("Segure: ver carta base", 26, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "bold")
	caption.position = Vector2(104.0, 0.0)
	caption.size = Vector2(button_size.x - 120.0, button_size.y)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(caption)
	button.button_down.connect(
		func():
			base_card.visible = true
			text_panel.text = printed_text
			if modifiers_panel != null:
				modifiers_panel.visible = false,
	)
	button.button_up.connect(
		func():
			base_card.visible = false
			text_panel.text = live_text
			if modifiers_panel != null:
				modifiers_panel.visible = true,
	)
	host.overlay.add_child(button)


## A picture-icon button next to the "ver carta base" one: opens the card's art alone, full screen.
func _add_full_art_button(art_file: String) -> void:
	if art_file == "":
		return
	var button_size := Vector2(84.0, 84.0)
	var button := Button.new()
	button.custom_minimum_size = button_size
	button.size = button_size
	button.position = Vector2(
		CardOverlay.big_card_position(host.stage_w).x + CardView.BASE.x * CardOverlay.BIG_CARD_SCALE + 28.0,
		CardOverlay.BIG_CARD_Y - button_size.y - 16.0,
	)
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = "Ver a arte em tela cheia."
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = button_size / 2.0
	icon.draw.connect(
		func():
			# the universal "image" icon: a frame holding a sun and two mountains
			icon.draw_rect(Rect2(-28.0, -22.0, 56.0, 44.0), UITheme.GOLD_LIGHT, false, 3.0)
			icon.draw_circle(Vector2(-12.0, -8.0), 5.0, UITheme.GOLD_LIGHT)
			icon.draw_colored_polygon(
				PackedVector2Array(
					[Vector2(-26.0, 20.0), Vector2(-6.0, -2.0), Vector2(6.0, 10.0), Vector2(14.0, 2.0), Vector2(26.0, 20.0)]
				),
				UITheme.GOLD_LIGHT,
			),
	)
	button.add_child(icon)
	button.pressed.connect(
		func():
			_show_full_art(art_file),
	)
	host.overlay.add_child(button)


## The raw art on a black screen covering the whole window (not just the stage), fitted whole with no crop,
## frame, badges or seals. A click, a tap or Esc closes it and goes back to the card overlay.
func _show_full_art(art_file: String) -> void:
	var viewer := ColorRect.new()
	viewer.color = Color.BLACK
	var window_size: Vector2 = host.get_viewport().get_visible_rect().size
	viewer.position = -host.position # Main sits centered inside the window; this puts the viewer at the window's corner
	viewer.size = window_size
	viewer.focus_mode = Control.FOCUS_ALL
	viewer.gui_input.connect(
		func(e):
			var clicked: bool = e is InputEventMouseButton and e.pressed
			var escaped: bool = e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE
			if clicked or escaped:
				viewer.accept_event()
				viewer.queue_free(),
	)
	var art := TextureRect.new()
	art.texture = CardView.raw_art_texture(art_file)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewer.add_child(art)
	host.overlay.add_child(viewer)
	viewer.grab_focus()


func close_overlay() -> void:
	if host.overlay == null:
		return
	var old_overlay = host.overlay
	host.overlay = null
	# Detach immediately; queue_free alone keeps the modal in the scene tree until the end of the
	# frame, which is exactly the visual glitch seen when a render happens during the overlay.
	if is_instance_valid(old_overlay) and old_overlay.get_parent() != null:
		old_overlay.get_parent().remove_child(old_overlay)
	old_overlay.queue_free()

# ---------------------------------------------------------------- concede


## Confirmation before giving up; a persistent child of Main so re-renders (AI/opponent moves) don't dismiss it.
func ask_concede() -> void:
	ask_confirm("CONCEDER A PARTIDA?", "O oponente vence na hora.", "CONCEDER", "CONTINUAR JOGANDO", _confirm_concede)


## Generic yes/no dialog (same persistent slot as the concede one).
func ask_confirm(title: String, text: String, yes_label: String, no_label: String, on_yes: Callable) -> void:
	if host.g == null or host.g.phase == "over" or host.concede_view:
		return
	var box := _open_modal_box(title)
	box.add_child(host.make_label(text, 18, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var yes: Button = host.make_button(yes_label, on_yes, true)
	yes.custom_minimum_size = Vector2(460, 54)
	box.add_child(yes)
	var no: Button = host.make_button(no_label, close_concede)
	no.custom_minimum_size = Vector2(460, 48)
	box.add_child(no)
	_mount_match_modal(no)


## A separate canvas keeps board animations below dialogs even if an FX node raises its z-index.
func _open_modal_box(title: String) -> VBoxContainer:
	_match_modal_layer = CanvasLayer.new()
	_match_modal_layer.name = &"MatchModalLayer"
	_match_modal_layer.layer = 10
	host.concede_view = Control.new()
	host.concede_view.theme = host.theme
	host.concede_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.concede_view.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.concede_view.add_child(dim)
	var pc := PanelContainer.new()
	var sb := UITheme.panel(14)
	sb.set_content_margin_all(36)
	sb.border_color = Color(UITheme.GOLD, 0.6)
	sb.shadow_size = 40
	pc.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(460, 0)
	box.add_theme_constant_override("separation", 14)
	pc.add_child(box)
	box.add_child(host.make_label(title, 34, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 6))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.concede_view.add_child(center)
	center.add_child(pc)
	_match_modal_layer.add_child(host.concede_view)
	return box


func _mount_match_modal(safe_button: Button) -> void:
	host.add_child(_match_modal_layer)
	safe_button.grab_focus()


## The in-game menu: settings and the ways out, without leaving the match. Same persistent slot as the
## confirmations, so opponent moves and re-renders don't close it.
func open_pause_menu() -> void:
	if host.g == null or host.concede_view:
		return
	var box := _open_modal_box("MENU")
	# the controls are rebuilt after a toggle so the switch is redrawn in its new position
	var reopen := func():
		close_concede()
		open_pause_menu.call_deferred()
	var volume_control: Control = host.make_volume_slider(Vector2(460, 52))
	box.add_child(volume_control)
	var stops_menu_button: Button = host.make_button(
		"Paradas",
		func():
			close_concede()
			open_stops_menu.call_deferred(),
	)
	stops_menu_button.custom_minimum_size = Vector2(460, 48)
	box.add_child(stops_menu_button)
	var sound_toggle: Button = host.make_toggle_button(
		"SOM",
		Sfx.is_enabled(),
		func():
			Sfx.set_enabled(not Sfx.is_enabled())
			reopen.call(),
	)
	sound_toggle.custom_minimum_size = Vector2(460, 52)
	box.add_child(sound_toggle)
	# the music has its own volume and switch, apart from the sound effects
	var music_volume_control: Control = host.make_volume_slider(Vector2(460, 52), true)
	box.add_child(music_volume_control)
	var music_toggle: Button = host.make_toggle_button(
		"MÚSICA",
		Music.is_enabled(),
		func():
			Music.set_enabled(not Music.is_enabled())
			reopen.call(),
	)
	music_toggle.custom_minimum_size = Vector2(460, 52)
	box.add_child(music_toggle)
	var fullscreen_button: Button = host.make_button("Tela cheia (F11)", host.toggle_fullscreen)
	fullscreen_button.custom_minimum_size = Vector2(460, 48)
	box.add_child(fullscreen_button)
	var continue_button: Button = host.make_button("CONTINUAR JOGANDO", close_concede, true)
	continue_button.custom_minimum_size = Vector2(460, 54)
	box.add_child(continue_button)
	var concede_button: Button = host.make_button(
		"Conceder",
		func():
			close_concede()
			ask_concede(),
	)
	concede_button.custom_minimum_size = Vector2(460, 48)
	box.add_child(concede_button)
	var leave_button: Button = host.make_button(
		"Sair para o menu principal",
		func():
			close_concede()
			_ask_leave_match(),
	)
	leave_button.custom_minimum_size = Vector2(460, 48)
	box.add_child(leave_button)
	_mount_match_modal(continue_button)


## Confirmation before leaving the table for the main menu (the only way out that isn't a concede).
func _ask_leave_match() -> void:
	if host.g == null or host.g.phase == "over": # the match ended while the menu was open: nothing left to lose
		host.menu_screens.show_menu()
		return
	var consequence := "A partida online continua salva: você pode retomá-la pelo lobby online." if host.online \
			else "Esta partida será perdida."
	ask_confirm("SAIR PARA O MENU?", consequence, "SAIR PARA O MENU", "VOLTAR AO JOGO", host.menu_screens.show_menu)


func close_concede() -> void:
	if is_instance_valid(_match_modal_layer):
		_match_modal_layer.hide()
		_match_modal_layer.queue_free()
	_match_modal_layer = null
	host.concede_view = null


func _confirm_concede() -> void:
	close_concede()
	if host.g == null or host.g.phase == "over":
		return
	host.handle_action_result(host.g.concede(host.viewer))

# ---------------------------------------------------------------- graveyard viewer

const GRAVE_FILTERS := [["all", "TODAS"], ["unit", "CRIATURAS"], ["spell", "FEITIÇOS"], ["artifact", "ARTEFATOS"], ["enchantment", "ENCANTAMENTOS"]]


## Persistent viewer (survives re-renders) for either player's graveyard, newest card first.
func picking_graveyard_cost() -> bool:
	return grave_cost_mode and is_instance_valid(host.grave_view)


func show_graveyard(p: int, paying_cost := false) -> void:
	if host.grave_view and grave_owner == p and not paying_cost and not grave_cost_mode:
		close_graveyard()
		return
	close_graveyard()
	grave_cost_mode = paying_cost
	grave_owner = p
	grave_filter = "requiem" if requiem_uids(p).size() > 0 else "all" # the glow on the icon promised a castable card in here
	host.grave_view = Control.new()
	host.grave_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.grave_view.mouse_filter = Control.MOUSE_FILTER_STOP
	host.grave_view.gui_input.connect(
		func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				close_graveyard(),
	)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.grave_view.add_child(dim)
	var pc := PanelContainer.new()
	var sb := UITheme.panel(14)
	sb.set_content_margin_all(28)
	sb.set_border_width_all(2)
	sb.border_color = Color(UITheme.GOLD, 0.6)
	sb.shadow_size = 40
	sb.bg_color = Color("#0e0c14", 0.97)
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	pc.custom_minimum_size = Vector2(minf(host.stage_w - 80.0, 1180.0), 800)
	pc.size = pc.custom_minimum_size
	pc.position = (Vector2(host.stage_w, host.STAGE_H) - pc.size) / 2.0
	host.grave_view.add_child(pc)
	grave_panel = pc
	host.add_child(host.grave_view)
	refresh_graveyard()


func close_graveyard() -> void:
	if host.grave_view:
		host.grave_view.hide()
		host.grave_view.queue_free()
		host.grave_view = null
		grave_scroll = null
		grave_panel = null
	grave_cost_mode = false
	grave_cost_selected.clear()
	_grave_cost_faces.clear()
	_grave_cost_needed = 0
	_grave_cost_count = null
	_grave_cost_confirm = null


## Uids of the Réquiem cards the viewer can cast from the own graveyard right now (empty for the opponent's).
func requiem_uids(p: int) -> Array:
	var uids: Array = []
	if p != host.viewer or host.is_ai(p) or host.g.phase not in ["main", "combat"]:
		return uids
	for requiem_card: Card in host.g.requiem_cards(p):
		uids.append(requiem_card.uid)
	return uids


## Rebuilds the panel contents (on open, filter change and after every _render).
func refresh_graveyard() -> void:
	if not host.grave_view or not is_instance_valid(host.grave_view):
		return
	var keep := grave_scroll.scroll_vertical if grave_scroll and is_instance_valid(grave_scroll) else 0
	for c in grave_panel.get_children():
		grave_panel.remove_child(c)
		c.queue_free()
	var entries: Array = host.g.players[grave_owner]["graveyard"].duplicate()
	var castable_uids: Array = []
	var payment_hint := ""
	if grave_cost_mode:
		if grave_owner != host.viewer or not host.viewer_can_act() or not host.g.can_use_ability(grave_owner, true):
			close_graveyard()
			return
		var ability: Dictionary = CardDB.leader(host.g.players[grave_owner]["leader_id"])["ability"]
		_grave_cost_needed = host.g.ability_graveyard_cost_amount(ability)
		if _grave_cost_needed <= 0:
			close_graveyard()
			return
		var kind := String(ability["graveyard_cost"].get("kind", ""))
		var kinds := {"spell": "feitiços", "unit": "criaturas", "artifact": "artefatos", "enchantment": "encantamentos"}
		payment_hint = "Escolha %d %s para banir como custo de %s." % [
			_grave_cost_needed, kinds.get(kind, "cartas"), ability.get("name", "habilidade")]
		entries = host.g.graveyard_cost_cards(grave_owner, ability)
		var allowed := entries.map(func(c: Card): return c.uid)
		grave_cost_selected = grave_cost_selected.filter(func(uid: int): return allowed.has(uid))
		_grave_cost_faces.clear()
	else:
		castable_uids = requiem_uids(grave_owner)
	entries.reverse() # newest first
	var counts := { "all": entries.size(), "unit": 0, "spell": 0, "artifact": 0, "enchantment": 0, "requiem": castable_uids.size() }
	for grave_card: Card in entries:
		var grave_data := CardDB.card(grave_card.card_id)
		counts[grave_data["type"]] += 1
		if CardDB.is_unit_artifact(grave_data):
			counts["artifact"] += 1 # a unit-artifact is listed under both Criaturas and Artefatos
	if grave_filter == "requiem" and castable_uids.is_empty():
		grave_filter = "all" # nothing castable anymore (Momentum spent, priority passed)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	grave_panel.add_child(box)

	# header: title + owner, close button
	var head := HBoxContainer.new()
	box.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	head.add_child(titles)
	titles.add_child(host.make_label("CEMITÉRIO", 34, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "title_bold", 6))
	var whose := "Seu cemitério" if grave_owner == host.viewer and not host.is_ai(grave_owner) else "Cemitério de %s" % host.player_name(
		grave_owner
	)
	var n := entries.size()
	var grave_owner_leader_name: String = CardDB.leader(host.g.players[grave_owner]["leader_id"])["name"]
	titles.add_child(
		host.make_label(
			payment_hint if grave_cost_mode else
				"%s · %s · %d %s" % [whose, grave_owner_leader_name, n, "carta" if n == 1 else "cartas"],
			17,
			UITheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_LEFT,
			"body",
		)
	)
	var close: Button = host.make_button("", close_graveyard)
	close.custom_minimum_size = Vector2(52, 48)
	HubGlyphIconScript.attach_to_button(close, HubGlyphIconScript.Kind.CLOSE, 22.0, UITheme.TEXT, "center")
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(close)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.GOLD, 0.3)
	rule.custom_minimum_size = Vector2(0, 2)
	box.add_child(rule)

	# filter tabs with counts
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	tabs.visible = not grave_cost_mode
	if not grave_cost_mode:
		var filters: Array = GRAVE_FILTERS.duplicate()
		if not castable_uids.is_empty():
			filters.push_front(["requiem", "RÉQUIEM"])
		for f in filters:
			var fid: String = f[0]
			var b: Button = host.make_button(
				"%s  %d" % [f[1], counts[fid]],
				func():
					grave_filter = fid
					refresh_graveyard(),
				grave_filter == fid,
			)
			b.custom_minimum_size = Vector2(0, 44)
			b.disabled = counts[fid] == 0 and fid != "all"
			tabs.add_child(b)

	# card grid
	var shown: Array = entries
	if not grave_cost_mode and grave_filter == "requiem":
		shown = entries.filter(
			func(grave_card: Card):
				return castable_uids.has(grave_card.uid),
		)
	elif not grave_cost_mode and grave_filter != "all":
		shown = entries.filter(
			func(grave_card: Card):
				return CardDB.has_type(CardDB.card(grave_card.card_id), grave_filter),
		)
	if shown.is_empty():
		var empty := VBoxContainer.new()
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.alignment = BoxContainer.ALIGNMENT_CENTER
		empty.add_theme_constant_override("separation", 8)
		empty.add_child(host.make_label("☠", 72, Color(UITheme.TEXT, 0.25), HORIZONTAL_ALIGNMENT_CENTER))
		empty.add_child(
			host.make_label(
				"Nenhuma carta aqui." if entries.is_empty() else "Nenhuma carta deste tipo.",
				24,
				UITheme.TEXT_DIM,
				HORIZONTAL_ALIGNMENT_CENTER,
				"title",
			)
		)
		box.add_child(empty)
		grave_scroll = null
	else:
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box.add_child(sc)
		var grid := GridContainer.new()
		grid.columns = maxi(1, int((grave_panel.custom_minimum_size.x - 72.0) / 146.0))
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(grid)
		for grave_card: Card in shown:
			var cv: CardView = host.new_format_card(grave_card.card_id, host.display_instance_for_card(grave_card), 1.1)
			cv.snowball_level = int(host.g.players[grave_owner]["snowball"])
			cv.text_suffix = scale_suffix(grave_owner, CardDB.card(grave_card.card_id), grave_card.card_id)
			if not grave_cost_mode and grave_owner == host.viewer and host.g.is_requiem(grave_card):
				# Réquiem shows the actual cost from here and glows when it can be cast now
				cv.cost_override = host.g.cost_of(host.viewer, CardDB.card(grave_card.card_id), grave_card)
				if castable_uids.has(grave_card.uid):
					cv.highlight = host.OK
			if grave_cost_mode:
				_grave_cost_faces[grave_card.uid] = cv
				cv.left_clicked.connect(_toggle_grave_cost)
			else:
				cv.left_clicked.connect(_grave_card_click)
				cv.right_clicked.connect(_grave_card_click)
			grid.add_child(cv)
		grave_scroll = sc
		_restore_scroll.call_deferred(sc, keep)
	if grave_cost_mode:
		var actions := HBoxContainer.new()
		actions.alignment = BoxContainer.ALIGNMENT_CENTER
		actions.add_theme_constant_override("separation", 14)
		box.add_child(actions)
		var cancel: Button = host.make_button("CANCELAR", close_graveyard)
		cancel.custom_minimum_size = Vector2(140, 48)
		actions.add_child(cancel)
		_grave_cost_count = host.make_label("", 18, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_grave_cost_count.custom_minimum_size = Vector2(170, 48)
		_grave_cost_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		actions.add_child(_grave_cost_count)
		_grave_cost_confirm = host.make_button("CONFIRMAR BANIMENTO", _confirm_grave_cost, true)
		_grave_cost_confirm.custom_minimum_size = Vector2(260, 48)
		actions.add_child(_grave_cost_confirm)
		_update_grave_cost_selection()
	host.grave_view.move_to_front()
	if host.overlay:
		host.overlay.move_to_front()


func _toggle_grave_cost(v: CardView) -> void:
	if not picking_graveyard_cost() or Time.get_ticks_msec() - grave_drag_ms <= 250 or not _grave_cost_faces.has(v.uid):
		return
	if grave_cost_selected.has(v.uid):
		grave_cost_selected.erase(v.uid)
	elif grave_cost_selected.size() < _grave_cost_needed:
		grave_cost_selected.append(v.uid)
	_update_grave_cost_selection()


func _update_grave_cost_selection() -> void:
	for uid in _grave_cost_faces:
		_grave_cost_faces[uid].highlight = host.SEL if grave_cost_selected.has(uid) else Color.TRANSPARENT
	_grave_cost_count.text = "%d/%d escolhidos" % [grave_cost_selected.size(), _grave_cost_needed]
	_grave_cost_confirm.disabled = grave_cost_selected.size() != _grave_cost_needed


func _confirm_grave_cost() -> void:
	if not picking_graveyard_cost() or grave_cost_selected.size() != _grave_cost_needed:
		return
	var owner := grave_owner
	var uids := grave_cost_selected.duplicate()
	close_graveyard()
	host.choose_leader_grave_cost(owner, uids)


func _grave_card_click(v: CardView) -> void:
	if Time.get_ticks_msec() - grave_drag_ms > 250:
		show_overlay(v)


func _restore_scroll(sc: ScrollContainer, v: int) -> void:
	if is_instance_valid(sc):
		sc.scroll_vertical = v


## Wheel and finger-drag scrolling: the cards swallow those events before the ScrollContainer sees them.
func grave_scroll_input(e: InputEvent) -> bool:
	if not grave_scroll or not is_instance_valid(grave_scroll) or host.overlay:
		return false
	var xf := grave_scroll.get_global_transform_with_canvas()
	var local: Vector2 = xf.affine_inverse() * e.position if "position" in e else Vector2(-1, -1)
	if not Rect2(Vector2.ZERO, grave_scroll.size).has_point(local):
		return false
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		grave_scroll.scroll_vertical += (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1) * 120
		return true
	if e is InputEventScreenDrag:
		if not _finger_is_swiping(e):
			return false # still a tap: the card under the finger must get it
		grave_scroll.scroll_vertical -= int(e.relative.y / xf.get_scale().y)
		grave_drag_ms = Time.get_ticks_msec()
		return true
	return false


const SEARCH_MAX_CARD_SCALE := 1.835 ## few cards: they are shown at most this big (1.0 = a card on the table)
const SEARCH_SIDE_ROOM := 160.0 ## stage width kept free around the cards (panel margins and borders)
const SEARCH_VERTICAL_ROOM := 440.0 ## stage height kept free for title, texts, scrollbar, deck map and buttons
const SEARCH_CARD_GAP := 12.0 ## space between two cards of the strip
const SEARCH_ROW_MARGIN := 10.0 ## space around the strip, so a glowing card is not cut at the edges
const SEARCH_SCROLLBAR_HEIGHT := 16.0
const SCRY_CONTROLS_HEIGHT := 92.0 ## the state label and the two arrow buttons under each card of a Vislumbrar / Garimpar
const SEARCH_DRAG_CLICK_GUARD_MSEC := 250 ## taps this soon after a scroll are not picks


## True right after the strip was scrolled (finger swipe, wheel, arrow): the tap that ends a swipe must not pick a card.
func _search_just_scrolled() -> bool:
	return Time.get_ticks_msec() - search_drag_ms < SEARCH_DRAG_CLICK_GUARD_MSEC


## True once the finger of the current touch has moved far enough to be a swipe, not a trembling tap.
## Without this, the tiny drag of every real tap on a phone was taken as a scroll and the tap was thrown away.
func _finger_is_swiping(drag: InputEventScreenDrag) -> bool:
	if not host.finger_is_swiping and drag.position.distance_to(host.finger_press_position) > SWIPE_START_DISTANCE:
		host.finger_is_swiping = true
	return host.finger_is_swiping


## Wheel and finger-drag scrolling of the pick window's strip: the cards swallow those events before the ScrollContainer sees them.
func search_scroll_input(e: InputEvent) -> bool:
	if not is_instance_valid(search_scroll) or host.overlay:
		return false
	if (
		e is InputEventMouseButton and e.pressed
		and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
	):
		var forward: bool = e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_RIGHT
		search_scroll.scroll_horizontal += int(search_scroll.get_meta("wheel_step", 120)) * (1 if forward else -1)
		search_drag_ms = Time.get_ticks_msec()
		return true
	if e is InputEventScreenDrag:
		var xf := search_scroll.get_global_transform_with_canvas()
		var local: Vector2 = xf.affine_inverse() * e.position
		if not Rect2(Vector2.ZERO, search_scroll.size).has_point(local):
			return false
		if not _finger_is_swiping(e):
			return false # still a tap: the card under the finger must get it (a pick may be mandatory)
		search_scroll.scroll_horizontal -= int(e.relative.x / xf.get_scale().x)
		search_drag_ms = Time.get_ticks_msec()
		return true
	return false


## Gold themed bars for the pick window's strip.
func _style_search_scrollbar(scroll: ScrollContainer) -> void:
	var bar := scroll.get_h_scroll_bar()
	bar.custom_minimum_size.y = SEARCH_SCROLLBAR_HEIGHT
	bar.add_theme_stylebox_override("scroll", UITheme.box(Color(1, 1, 1, 0.10), 8))
	bar.add_theme_stylebox_override("grabber", UITheme.box(Color(UITheme.GOLD, 0.75), 8))
	bar.add_theme_stylebox_override("grabber_highlight", UITheme.box(UITheme.GOLD_LIGHT, 8))
	bar.add_theme_stylebox_override("grabber_pressed", UITheme.box(UITheme.GOLD_LIGHT, 8))


## Tells the player where the cards that glow are when the strip is wider than the screen: pulsing gold arrows
## at both edges (with how many glowing cards hide on that side; a tap jumps to the nearest one) and a map of the
## whole strip below it (gold ticks = glowing cards, outlined box = what is on screen; a tap jumps there).
## `deck_ends` labels the map TOPO / FUNDO (the strip shows the deck in its order, top first).
func _add_search_scroll_guides(
	box: VBoxContainer,
	stage: Control,
	scroll: ScrollContainer,
	eligible_flags: Array[bool],
	card_stride: float,
	card_width: float,
	viewport_width: float,
	deck_ends: bool,
) -> void:
	var strip_width := (viewport_width - 2.0 * SEARCH_ROW_MARGIN) # card_row width + margins is the scrolled content
	var content_width := eligible_flags.size() * card_stride - SEARCH_CARD_GAP + 2.0 * SEARCH_ROW_MARGIN
	var nearest := { "left": -1, "right": -1 } # index of the closest glowing card hidden on each side
	var arrow_size := Vector2(120, 64)
	var arrows := { }
	for side in ["left", "right"]:
		var arrow: Button = host.make_button(
			"",
			func():
				_scroll_search_to_card(scroll, nearest[side], card_stride, card_width, viewport_width),
			true,
		)
		arrow.custom_minimum_size = arrow_size
		arrow.size = arrow_size
		arrow.position = Vector2(
			8.0 if side == "left" else viewport_width - arrow_size.x - 8.0,
			(stage.custom_minimum_size.y - arrow_size.y) / 2.0,
		)
		arrow.add_theme_font_size_override("font_size", 26)
		# the arrow is drawn with shapes (the web font on phones lacks the arrow characters); the button text is only the count
		HubGlyphIconScript.attach_to_button(
			arrow,
			HubGlyphIconScript.Kind.ARROW_LEFT if side == "left" else HubGlyphIconScript.Kind.ARROW_RIGHT,
			22.0,
			UITheme.TEXT,
			side,
			14.0,
		)
		arrow.visible = false
		stage.add_child(arrow)
		var pulse := arrow.create_tween().set_loops()
		pulse.tween_property(arrow, "modulate", Color(1.55, 1.3, 0.75), 0.5)
		pulse.tween_property(arrow, "modulate", Color.WHITE, 0.5)
		arrows[side] = arrow
	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 10)
	map_row.alignment = BoxContainer.ALIGNMENT_CENTER
	if deck_ends:
		map_row.add_child(host.make_label("TOPO", 16, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_RIGHT, "bold"))
	var map := Control.new()
	map.custom_minimum_size = Vector2(maxf(120.0, strip_width - (170.0 if deck_ends else 0.0)), 28)
	map.mouse_filter = Control.MOUSE_FILTER_STOP
	map_row.add_child(map)
	if deck_ends:
		map_row.add_child(host.make_label("FUNDO", 16, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, "bold"))
	box.add_child(map_row)
	map.draw.connect(
		func():
			var width := map.size.x
			map.draw_rect(Rect2(0, 10, width, 8), Color(1, 1, 1, 0.12))
			for index in eligible_flags.size():
				if eligible_flags[index]:
					var tick_x := (SEARCH_ROW_MARGIN + index * card_stride + card_width / 2.0) / content_width * width
					map.draw_rect(Rect2(tick_x - 3.0, 2, 6, 24), UITheme.GOLD_LIGHT)
			var seen_left := scroll.scroll_horizontal / content_width * width
			map.draw_rect(Rect2(seen_left, 4, viewport_width / content_width * width, 20), Color(UITheme.GOLD, 0.9), false, 2.0),
	)
	map.gui_input.connect(
		func(event: InputEvent):
			var pressing: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
			var dragging: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
			if pressing or dragging:
				scroll.scroll_horizontal = int(event.position.x / map.size.x * content_width - viewport_width / 2.0)
				search_drag_ms = Time.get_ticks_msec(),
	)
	var refresh := func():
		var seen_from: float = scroll.scroll_horizontal
		var counts := { "left": 0, "right": 0 }
		nearest["left"] = -1
		nearest["right"] = -1
		for index in eligible_flags.size():
			if not eligible_flags[index]:
				continue
			var card_left := SEARCH_ROW_MARGIN + index * card_stride
			if card_left + card_width <= seen_from + 4.0:
				counts["left"] += 1
				nearest["left"] = index # the last one found is the closest to the screen
			elif card_left >= seen_from + viewport_width - 4.0:
				counts["right"] += 1
				if nearest["right"] == -1:
					nearest["right"] = index
		for side in ["left", "right"]:
			var arrow: Button = arrows[side]
			arrow.visible = counts[side] > 0
			arrow.text = str(counts[side])
		map.queue_redraw()
	scroll.get_h_scroll_bar().value_changed.connect(
		func(_value):
			refresh.call(),
	)
	refresh.call()


## Slides the strip so card number `index` is centered; a short glide, so the player sees what was skipped.
func _scroll_search_to_card(scroll: ScrollContainer, index: int, card_stride: float, card_width: float, viewport_width: float) -> void:
	if index < 0 or not is_instance_valid(scroll):
		return
	search_drag_ms = Time.get_ticks_msec()
	var target := int(SEARCH_ROW_MARGIN + index * card_stride - (viewport_width - card_width) / 2.0)
	scroll.create_tween().tween_property(scroll, "scroll_horizontal", maxi(target, 0), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)


func render_search_reveal() -> void:
	if host.g.pending_search.is_empty():
		return
	var owner: int = host.g.decider()
	var look: bool = host.g.pending_search.get("look", false)
	var vision: bool = host.g.pending_search.get("sofi_vision", false)
	# a private look is face up only for its owner (online, the server already masks the cards)
	var discard_hand: bool = host.g.pending_search.get("discard_hand", false)
	var hand_summon: bool = host.g.pending_search.get("hand_summon", false)
	var hand_bottom: bool = host.g.pending_search.get("hand_bottom", false)
	var own_hand_bottom: bool = host.g.pending_search.get("own_hand_bottom", false)
	var optional_discard: bool = host.g.pending_search.get("own_hand_discard", false)
	var hidden: bool = (look or discard_hand or hand_summon or hand_bottom or own_hand_bottom) and not host.viewer_can_act()
	# the options of a deck search are shown only to the searcher; the opponent just sees that a search is happening
	var deck_search: bool = host.g.pending_search.get("deck_search", false)
	var secret_search: bool = deck_search and not host.viewer_can_act()
	var summoning: bool = host.g.pending_search.get("summon_from", false) # "summon_from": a free summon from the deck, hand or graveyard
	var sacrifice_pick: bool = host.g.pending_search.get("sacrifice_pick", false) # Censo de Baixas: a public pick among units on the board
	var scry: bool = host.g.pending_search.get("scry", false) # Vislumbrar / Garimpar: keep or send away, then order the rest
	var scry_to_graveyard: bool = host.g.pending_search.get("send_to", "bottom") == "graveyard"
	var inventory: bool = host.g.pending_search.get("inventory_artifacts", false)
	var inventory_first: int = int(host.g.pending_search.get("inventory_first_uid", 0))
	var enemy_grave_banish: int = int(host.g.pending_search.get("enemy_grave_banish", 0))
	var either_grave := bool(host.g.pending_search.get("either_grave", false))
	var scry_interactive: bool = scry and host.viewer_can_act()
	var summon_required: bool = host.g.pending_search.get("summon_required", false)
	var title := "BUSCA NO DECK"
	if vision:
		title = "VISÃO DE SOFI"
		if not host.viewer_can_act():
			return # the other seat never opens the private vision or sees its cards
	elif scry:
		title = "GARIMPAR" if scry_to_graveyard else "VISLUMBRAR"
	elif sacrifice_pick:
		title = "SACRIFÍCIO"
	elif summoning:
		title = "VOLTAR DO CEMITÉRIO" if host.g.pending_search.get("grave", false) else "INVOCAÇÃO GRATUITA"
	elif hand_summon:
		title = "CAMPEÃ DA MÃO"
	elif hand_bottom:
		title = "MÃO DO OPONENTE"
	elif own_hand_bottom:
		title = "DESCARTAR DA MÃO" if optional_discard else "FUNDO DO DECK"
	elif discard_hand:
		title = "DESCARTAR DA MÃO"
	elif inventory:
		title = "O INVENTARIANTE"
	elif enemy_grave_banish > 0:
		title = "CEMITÉRIO DO OPONENTE"
	elif host.g.pending_search.get("grave", false):
		title = "CEMITÉRIO"
	elif look:
		title = "FUNDO DO DECK" if host.g.pending_search.get("from_bottom", false) else "TOPO DO DECK"
	var search_signature: int = host.g.pending_search.hash()
	# the opponent's choice starts folded: there is nothing to do in it, and the table is what matters
	var opponent_choice_is_folded: bool = not host.viewer_can_act() and search_opened_signature != search_signature
	if search_minimized_signature == search_signature or opponent_choice_is_folded:
		_render_search_minimized(title, not host.viewer_can_act())
		return
	search_scroll = null
	host.search_overlay = host.make_veil(0.84)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	host.search_overlay.add_child(box)
	box.add_child(host.make_label(title, 30, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "title_bold", 6))
	var grave: bool = host.g.pending_search.get("grave", false)
	var whole_deck: bool = host.g.pending_search.get("whole_deck", false) # a search of the whole deck: it is shown in full, in order
	var sub := "%s está procurando uma carta no deck" % host.player_name(owner)
	if deck_search and host.viewer_can_act():
		sub = "Você procurou no deck e encontrou estas cartas; as que brilham podem ser escolhidas"
		if host.g.pending_search.has("to_bottom"):
			if host.g.pending_search.get("cards", []).is_empty():
				sub = "Você olhou as %d cartas do topo do deck e nenhuma pode ser escolhida" % int(host.g.pending_search["looked"])
			else:
				sub = "Você olhou as %d cartas do topo do deck; escolha uma das que brilham" % int(host.g.pending_search["looked"])
		elif whole_deck:
			if host.g.pending_search.get("cards", []).is_empty():
				sub = "Você olhou o deck inteiro, na ordem em que estava, e nenhuma carta pode ser escolhida"
			else:
				sub = "Você olhou o deck inteiro, na ordem em que estava; escolha uma das que brilham"
	if secret_search and host.g.pending_search.has("to_bottom"):
		sub = "%s está olhando as %d cartas do topo do deck" % [host.player_name(owner), int(host.g.pending_search["looked"])]
	elif secret_search and whole_deck:
		sub = "%s está olhando o deck inteiro" % host.player_name(owner)
	if sacrifice_pick:
		sub = (
			"Você escolhe uma criatura sua para sacrificar"
			if host.viewer_can_act()
			else "%s escolhe uma criatura sua para sacrificar" % host.player_name(owner)
		)
	elif hand_summon:
		sub = "%s escolhe uma carta Campeã da mão para entrar em campo (será banido no fim do turno)" % host.player_name(owner)
	elif discard_hand:
		sub = "%s escolhe uma carta da mão para descartar" % host.player_name(owner)
	elif look and host.g.pending_search.get("from_bottom", false):
		if host.viewer_can_act():
			sub = "Você pode escolher uma destas cartas do fundo do deck; ela vai para a sua mão"
		else:
			sub = "%s está olhando cartas do fundo do deck" % host.player_name(owner)
	elif vision:
		sub = "Só você vê estas cartas. A mão e os decks não mudam."
	elif scry and host.viewer_can_act():
		sub = "Você olhou as %d cartas do topo do deck" % host.g.pending_search["cards"].size()
	elif look:
		sub = "%s está olhando as %d cartas do topo do deck" % [host.player_name(owner), host.g.pending_search["cards"].size()]
	if summoning:
		if host.viewer_can_act():
			sub = "Você pode invocar uma destas cartas de graça"
		else:
			sub = "%s está escolhendo uma carta para invocar de graça" % host.player_name(owner)
		if host.g.pending_search.has("looked_cards") and host.viewer_can_act():
			sub = "Você revelou estas cartas do topo do deck, na ordem; a que brilha pode ser invocada de graça"
		elif host.g.pending_search.has("looked_cards"):
			sub = "%s está revelando as cartas do topo do deck" % host.player_name(owner)
	if enemy_grave_banish > 0:
		if host.viewer_can_act():
			sub = "Escolha %d cartas para banir" % enemy_grave_banish if enemy_grave_banish > 1 else "Escolha uma carta para banir"
		else:
			sub = "%s escolhe uma carta de um cemitério para banir" % host.player_name(owner) if either_grave else "%s escolhe cartas do seu cemitério para banir" % host.player_name(owner)
	if inventory:
		sub = ("Escolha dois artefatos para devolver à mão" if inventory_first == 0 else "Escolha o segundo artefato para devolver à mão") if host.viewer_can_act() else "%s decide o que preservar" % host.player_name(owner)
	box.add_child(host.make_label(sub, 20, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var shown_options: Array = [] if secret_search else host.g.pending_search["cards"]
	# a top-N look and a whole-deck search show every card looked at: the eligible ones glow and can be picked, the others are dimmed
	var looked_cards: Array = host.g.pending_search.get("looked_cards", [])
	var eligible_uids: Dictionary = { }
	for option in shown_options:
		eligible_uids[int(option["uid"])] = true
	if not secret_search and not looked_cards.is_empty():
		shown_options = looked_cards
	if scry_interactive:
		shown_options = _scry_options_in_order(search_signature, shown_options)
	# every pick window is ONE row of cards, big enough to read the card text; a row wider than the screen
	# scrolls sideways instead of wrapping into more lines or shrinking the cards
	var card_scale := minf(SEARCH_MAX_CARD_SCALE, (host.STAGE_H + host.BOT - SEARCH_VERTICAL_ROOM) / CardView.BASE.y)
	var room_for_row: float = host.stage_w - SEARCH_SIDE_ROOM
	card_scale = minf(card_scale, room_for_row / CardView.BASE.x) # at least one whole card is always on screen
	var card_size := (CardView.BASE * card_scale).round()
	var card_stride := card_size.x + SEARCH_CARD_GAP
	var row_width := shown_options.size() * card_stride - SEARCH_CARD_GAP + 2.0 * SEARCH_ROW_MARGIN
	var row_overflows := row_width > room_for_row
	box.custom_minimum_size = Vector2(maxf(1115.0, minf(row_width, room_for_row)), 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var scrollbar_height := SEARCH_SCROLLBAR_HEIGHT if row_overflows else 0.0
	var scry_controls_height := SCRY_CONTROLS_HEIGHT if scry_interactive else (34.0 if vision or inventory else 0.0)
	var window_size := Vector2(
		minf(row_width, room_for_row),
		card_size.y + 2.0 * SEARCH_ROW_MARGIN + scrollbar_height + scry_controls_height,
	)
	scroll.custom_minimum_size = window_size
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_style_search_scrollbar(scroll)
	# the cards swallow wheel and finger events, so search_scroll_input slides the strip (one card per wheel notch)
	scroll.set_meta("wheel_step", int(card_stride))
	search_scroll = scroll
	var row_margin := MarginContainer.new()
	row_margin.add_theme_constant_override("margin_left", int(SEARCH_ROW_MARGIN))
	row_margin.add_theme_constant_override("margin_right", int(SEARCH_ROW_MARGIN))
	row_margin.add_theme_constant_override("margin_top", int(SEARCH_ROW_MARGIN))
	row_margin.add_theme_constant_override("margin_bottom", int(SEARCH_ROW_MARGIN))
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", int(SEARCH_CARD_GAP))
	row_margin.add_child(card_row)
	scroll.add_child(row_margin)
	var scroll_stage := Control.new() # the scroll window plus the arrows that float over its edges
	scroll_stage.custom_minimum_size = window_size
	scroll_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll_stage.add_child(scroll)
	box.add_child(scroll_stage)
	var eligible_flags: Array[bool] = []
	for option in shown_options:
		eligible_flags.append((vision or eligible_uids.has(int(option["uid"]))) and host.viewer_can_act())
	if row_overflows and eligible_flags.has(true):
		_add_search_scroll_guides(
			box,
			scroll_stage,
			scroll,
			eligible_flags,
			card_stride,
			card_size.x,
			window_size.x,
			whole_deck or host.g.pending_search.has("to_bottom"),
		)
	for option in shown_options:
		var card_uid: int = option["uid"]
		var eligible: bool = eligible_uids.has(card_uid)
		var zone := String(option.get("vision_zone", ""))
		var shown_owner := 1 - owner if enemy_grave_banish > 0 or (vision and zone != "own_top") else owner
		if either_grave:
			shown_owner = int(option.get("owner", shown_owner))
		var display: Dictionary = host.display_instance_for_id(String(option["card_id"]), shown_owner, card_uid)
		if inventory:
			if option.get("inventory_kind") == "equipped":
				var gear: Card = host.g.find_equip_artifact(card_uid)
				if gear != null:
					display["durability_left"] = gear.durability_left()
			else:
				display = host.display_instance_for_card(host.g.find_unit(card_uid))
		var cv: CardView = host.new_format_card(option["card_id"], display, card_scale)
		cv.face_down = hidden or String(option["card_id"]) == ""
		if not cv.face_down:
			cv.text_suffix = scale_suffix(shown_owner, CardDB.card(option["card_id"]), option["card_id"])
			cv.snowball_level = int(host.g.players[shown_owner]["snowball"])
		# every card can be inspected (right click / long press), picked or not: some rules texts
		# only make sense in the full-screen view. Only the eligible ones can be chosen.
		var can_pick: bool = eligible and host.viewer_can_act() and not vision
		var card_is_away := scry_interactive and scry_away.has(card_uid)
		if inventory and card_uid == inventory_first:
			cv.highlight = host.SEL
		elif card_is_away:
			cv.modulate = Color(1, 1, 1, 0.4)
		elif can_pick:
			cv.highlight = host.OK # a glow marks what can be clicked, for every kind of choice
		elif not eligible and not vision:
			cv.modulate = Color(1, 1, 1, 0.4)
		# a swipe along the strip is not a tap nor a long-press: a pick can't be undone
		cv.right_clicked.connect(
			func(view):
				if not _search_just_scrolled():
					show_overlay(view),
		)
		if vision:
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", 6)
			var zone_label := {
				"own_top": "TOPO · SEU DECK",
				"enemy_top": "TOPO · DECK RIVAL",
				"enemy_hand": "MÃO DO OPONENTE",
			}
			cell.add_child(host.make_label(String(zone_label.get(zone, "")), 17, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "body"))
			cell.add_child(cv)
			card_row.add_child(cell)
			cv.left_clicked.connect(
				func(view):
					if not _search_just_scrolled():
						show_overlay(view),
			)
			continue
		if scry_interactive:
			cv.left_clicked.connect(
				func(_v):
					if not _search_just_scrolled():
						_toggle_scry_away(card_uid),
			)
			card_row.add_child(_scry_card_cell(cv, card_uid, shown_options, scry_to_graveyard))
			continue
		if can_pick:
			cv.left_clicked.connect(
				func(_v):
					if not _search_just_scrolled():
						host.on_search_choice(card_uid),
			)
		if inventory:
			var cell := VBoxContainer.new()
			var label := "CRIATURA ARTEFATO"
			if option.get("inventory_kind", "") == "equipped":
				var bearer_id := String(option.get("bearer_id", ""))
				label = "EM %s" % String(CardDB.card(bearer_id).get("name", bearer_id))
			if card_uid == inventory_first:
				label = "ESCOLHIDO"
			var caption: Label = host.make_label(label, 14, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "body")
			caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			caption.custom_minimum_size.x = card_size.x
			cell.add_child(caption)
			cell.add_child(cv)
			card_row.add_child(cell)
		else:
			card_row.add_child(cv)
	var summon_hint := "Escolha uma criatura para colocá-la em campo." if summon_required \
		else "Clique na carta que brilha para invocá-la de graça, ou escolha não invocar nenhuma."
	if host.g.pending_search.has("looked_cards") and host.g.pending_search.get("leftover", "bottom") == "bottom":
		summon_hint += " As outras cartas reveladas vão para o fundo do deck."
	var grave_optional: bool = host.g.pending_search.get("grave_optional", false) # "grave_to_hand" (Rebobinar): the pick may be skipped
	var optional_deck_pick := bool(host.g.pending_search.get("deck_search_optional", false))
	var whole_deck_hint := (
		"Nenhuma carta do deck pode ser escolhida; o deck será embaralhado."
		if host.g \
				.pending_search \
				.get("cards", []) \
				.is_empty()
		else "Clique em uma carta que brilha para adicioná-la à sua mão; depois o deck é embaralhado."
	)
	if optional_deck_pick and not host.g.pending_search.get("cards", []).is_empty():
		whole_deck_hint = "Escolha uma carta elegível ou não pegue nenhuma. Depois, o deck é embaralhado."
	if host.g.pending_search.has("rebuild_artifact_cost") and not host.g.pending_search.get("cards", []).is_empty():
		whole_deck_hint = "Escolha um artefato de custo (%d) para colocá-lo em campo. Depois, embaralhe o deck e recarregue 1 de Bateria." % int(host.g.pending_search["rebuild_artifact_cost"])
	if row_overflows and whole_deck:
		whole_deck_hint += " Deslize para o lado para ver o deck todo."
	var hand_tax_amount: int = int(host.g.pending_search.get("cost_increase", 0))
	var hint: String
	if optional_discard:
		var draw_after := int(host.g.pending_search.get("draw_after", 0))
		hint = "Escolha uma carta para descartar e comprar %d, ou não descarte nenhuma." % draw_after if draw_after > 0 else "Escolha uma carta para descartar, ou não descarte nenhuma."
	elif own_hand_bottom:
		hint = (
			"Clique em uma carta da sua mão para colocá-la no fundo do deck e comprar %d; ou escolha nenhuma."
			% int(host.g.pending_search.get("draw_after", 1))
		)
	elif summoning:
		hint = summon_hint
	elif host.g.pending_search.get("destroy_payment", "") == "graveyard":
		hint = "Escolha uma carta do seu cemitério para banir e pagar pela destruição."
	elif either_grave:
		hint = "Escolha uma carta de qualquer cemitério para banir."
	elif enemy_grave_banish > 0:
		hint = CommanderWordingScript.render("Depois do banimento, o Líder inimigo recupera %d de Vida." % int(host.g.pending_search["leader_heal"]), host.commander_rules_enabled())
	elif host.g.pending_search.get("thorson_imprint", false):
		hint = "Escolha um feitiço de Tormenta: o original é banido e a cópia fica jogável de graça no Exílio."
	elif host.g.pending_search.get("grave_copy_to_hand", false) and host.g.pending_search.get("grave_owner", host.g.pending_search["player"]) != host.g.pending_search["player"]:
		hint = "Escolha um feitiço do cemitério do oponente para copiar. A carta original fica no cemitério."
	elif host.g.pending_search.get("grave", false) and not grave_optional:
		hint = "Escolha uma carta do seu cemitério para devolver à sua mão."
	elif grave_optional:
		hint = "Clique em uma carta para levá-la à sua mão, ou escolha não pegar nenhuma; as outras ficam no cemitério."
	elif hand_summon:
		hint = "Clique em uma carta Campeã para colocá-la em campo sem pagar o custo, ou escolha não colocar nenhuma."
	elif hand_bottom and hand_tax_amount == 0:
		if host.g.pending_search.get("destination", "deck_bottom") == "graveyard":
			hint = (
				"Clique em uma carta para descartá-la da mão do oponente. Em troca, você descarta %d da sua; ou escolha nenhuma."
				% int(host.g.pending_search.get("discard_cost", 0))
			)
		elif host.g.pending_search.get("exclude_type", "") == "unit":
			hint = "Clique em uma carta que brilha (não é criatura) para mandá-la ao fundo do deck do dono, ou escolha nenhuma."
		else:
			hint = (
				"Clique em uma carta para mandá-la ao fundo do deck do dono. "
				+ "Se for uma criatura, você descarta %d cartas; ou escolha nenhuma."
				% int(host.g.pending_search.get("discard_if_unit", 0))
			)
	elif hand_bottom:
		if host.g.pending_search.get("only_type", "") == "spell":
			hint = (
				"Clique em um feitiço que brilha para ele custar %d a mais enquanto estiver na mão do dono; ou escolha nenhuma."
				% hand_tax_amount
			)
		else:
			hint = (
				"Clique em uma carta para ela custar %d a mais enquanto estiver na mão do dono; ou escolha nenhuma." % hand_tax_amount
			)
	elif discard_hand:
		hint = "Clique em uma carta para descartá-la (ela vai para o cemitério)."
	elif grave:
		hint = "Clique em uma carta para adicioná-la à sua mão; as outras ficam no cemitério."
	elif vision:
		hint = "Toque numa carta para inspecionar."
	elif scry:
		var scry_place := "o cemitério" if scry_to_graveyard else "o fundo do deck"
		hint = "Toque nas cartas que vão para %s; as outras voltam ao topo, na ordem das setas (a da esquerda fica por cima)." % scry_place
	elif look:
		if host.g.pending_search.get("from_bottom", false):
			hint = "Escolha 1 para a mão; as outras continuam onde estavam no fundo do deck."
		else:
			hint = "Escolha 1 para a mão; as outras vão para o fundo do deck."
	elif host.g.pending_search.has("to_bottom"):
		if host.g.pending_search.get("cards", []).is_empty():
			hint = "Nenhuma carta é elegível; as cartas olhadas vão para o fundo do deck." if host.g.pending_search.get("bottom_on_miss", false) \
				else "Nenhuma das cartas olhadas pode ser escolhida; o deck será embaralhado."
		else:
			hint = "Clique em uma carta que brilha para adicioná-la à sua mão; as outras vão para o fundo do deck."
			if optional_deck_pick:
				hint += " Você também pode não pegar nenhuma."
	elif whole_deck:
		hint = whole_deck_hint
	else:
		hint = "Clique em uma carta que brilha para adicioná-la à sua mão e embaralhar o deck, ou escolha não pegar nenhuma."
	if inventory:
		hint = "Dois equipados, ou um equipado e uma criatura Artefato. Os demais artefatos serão destruídos."
	var footer: Label = host.make_label(
		hint if host.viewer_can_act() else "A escolha pertence ao oponente.",
		18,
		host.SEL if host.viewer_can_act() else UITheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER,
		"body",
	)
	box.add_child(footer)
	if not secret_search:
		box.add_child(
			host.make_label(
				"Botão direito (ou segurar o dedo) em uma carta abre ela em tela cheia.",
				15,
				UITheme.TEXT_DIM,
				HORIZONTAL_ALIGNMENT_CENTER,
				"body",
			)
		)
	# a top-N look and a whole-deck search are mandatory when a card is eligible: their only button is the way out of a whiff
	var mandatory_deck_look: bool = (
		(host.g.pending_search.has("to_bottom") or whole_deck) and not optional_deck_pick and not host.g.pending_search.get("cards", []).is_empty()
	)
	if (
		(hand_summon or deck_search or summoning or grave_optional or hand_bottom or own_hand_bottom)
		and host.viewer_can_act() and not mandatory_deck_look and not summon_required
	):
		# these picks are optional: uid 0 means "take no card" (Dona Gertrudes puts no champion in play)
		# in a deck search that found nothing, the button shuffles the deck
		var skip_text := (
			"NÃO INVOCAR NENHUMA"
			if summoning
			else (
				"NÃO COLOCAR NENHUM"
				if hand_summon
				else (
					"NÃO ESCOLHER NENHUMA"
					if (hand_bottom or own_hand_bottom)
					else "EMBARALHAR O DECK" if (host.g.pending_search.has("to_bottom") or whole_deck) and not grave_optional and not optional_deck_pick else "NÃO PEGAR NENHUMA"
				)
			)
		)
		var skip_button: Button = host.make_button(
			skip_text,
			func():
				host.on_search_choice(0),
		)
		skip_button.custom_minimum_size = Vector2(360, 52)
		skip_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(skip_button)
	if inventory and host.viewer_can_act():
		var inventory_skip: Button = host.make_button("NÃO SALVAR NENHUM", host.on_search_choice.bind(0))
		inventory_skip.custom_minimum_size = Vector2(360, 52)
		inventory_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(inventory_skip)
	if vision:
		var continue_button: Button = host.make_button("CONTINUAR", host.on_search_choice.bind(0), true)
		continue_button.custom_minimum_size = Vector2(360, 52)
		continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(continue_button)
	if scry_interactive:
		var confirm_button: Button = host.make_button(
			"CONFIRMAR",
			func():
				host.on_scry_choice(_scry_away_uids(), _scry_kept_uids()),
			true,
		)
		confirm_button.custom_minimum_size = Vector2(360, 52)
		confirm_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(confirm_button)
	if host.g.pending_search.has("then_activate") and host.viewer_can_act():
		# this discard pays an Ao Ativar: backing out spends nothing
		var cancel_activation_button: Button = host.make_button(
			"CANCELAR",
			func():
				host.on_search_choice(0),
		)
		cancel_activation_button.custom_minimum_size = Vector2(360, 52)
		cancel_activation_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(cancel_activation_button)
	box.add_child(make_view_table_button(func():
		search_minimized_signature = search_signature
		search_opened_signature = -1
		host.render_table()))
	host.center_in_screen.call_deferred(host.search_overlay)


## The looked-at cards in the order the player arranged them. A new pending search starts with every card
## kept, in the order they sit in the deck (first = top).
func _scry_options_in_order(search_signature: int, options: Array) -> Array:
	if scry_signature != search_signature:
		scry_signature = search_signature
		scry_away = { }
		scry_order = []
		for option in options:
			scry_order.append(int(option["uid"]))
	var by_uid: Dictionary = { }
	for option in options:
		by_uid[int(option["uid"])] = option
	var ordered: Array = []
	for uid in scry_order:
		ordered.append(by_uid[uid])
	return ordered


func _scry_away_uids() -> Array:
	return scry_order.filter(func(uid): return scry_away.has(uid))


func _scry_kept_uids() -> Array:
	return scry_order.filter(func(uid): return not scry_away.has(uid))


func _toggle_scry_away(card_uid: int) -> void:
	if scry_away.has(card_uid):
		scry_away.erase(card_uid)
	else:
		scry_away[card_uid] = true
	host.render_table()


func _move_scry_card(card_uid: int, step: int) -> void:
	var index := scry_order.find(card_uid)
	var target := index + step
	if index < 0 or target < 0 or target >= scry_order.size():
		return
	scry_order[index] = scry_order[target]
	scry_order[target] = card_uid
	host.render_table()


## A card of the Vislumbrar / Garimpar strip with its state label and the two arrows that reorder it.
func _scry_card_cell(card_view: CardView, card_uid: int, ordered_options: Array, to_graveyard: bool) -> VBoxContainer:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 6)
	cell.add_child(card_view)
	var state_text: String
	var state_color: Color
	if scry_away.has(card_uid):
		state_text = "CEMITÉRIO" if to_graveyard else "FUNDO DO DECK"
		state_color = UITheme.TEXT_DIM
	else:
		var kept_position := _scry_kept_uids().find(card_uid)
		state_text = "TOPO" if kept_position == 0 else "%dª DO TOPO" % (kept_position + 1)
		state_color = host.OK
	cell.add_child(host.make_label(state_text, 18, state_color, HORIZONTAL_ALIGNMENT_CENTER, "body"))
	var arrows := HBoxContainer.new()
	arrows.alignment = BoxContainer.ALIGNMENT_CENTER
	arrows.add_theme_constant_override("separation", 12)
	var index := scry_order.find(card_uid)
	var arrow_kinds := [HubGlyphIconScript.Kind.ARROW_LEFT, HubGlyphIconScript.Kind.ARROW_RIGHT]
	for side in range(2):
		var step := -1 if side == 0 else 1
		var arrow_button: Button = host.make_button("", _move_scry_card.bind(card_uid, step))
		arrow_button.custom_minimum_size = Vector2(70, 40)
		arrow_button.disabled = index + step < 0 or index + step >= ordered_options.size()
		HubGlyphIconScript.attach_to_button(arrow_button, arrow_kinds[side], 18.0, UITheme.TEXT, "center")
		arrows.add_child(arrow_button)
	cell.add_child(arrows)
	return cell


## The search folded into a small bar at the top of the screen, so the table can be seen (and cards on
## it inspected). The bar brings the full choice back.
func make_view_table_button(callback: Callable) -> Button:
	var button: Button = host.make_button("VER A MESA", callback)
	button.name = "ViewTable"
	button.custom_minimum_size = Vector2(360, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	HubGlyphIconScript.attach_to_button(button, HubGlyphIconScript.Kind.ARROW_DOWN, 20.0, UITheme.TEXT, "left", 18.0)
	return button


func _render_search_minimized(title: String, opponents_choice := false) -> void:
	var button_text := "      VER A ESCOLHA DO OPONENTE %s %s" if opponents_choice else "      VOLTAR %s ESCOLHA %s %s"
	var sep := char(183)
	button_text = button_text % [sep, title] if opponents_choice else button_text % [char(192), sep, title]
	host.search_overlay = render_choice_minimized(button_text, func():
		search_minimized_signature = -1
		search_opened_signature = host.g.pending_search.hash()
		host.render_table())


func render_choice_minimized(button_text: String, restore: Callable) -> PanelContainer:
	var bar := PanelContainer.new()
	var style := UITheme.panel(14)
	style.set_content_margin_all(10)
	style.border_color = Color(UITheme.GOLD, 0.6)
	style.shadow_size = 24
	bar.add_theme_stylebox_override("panel", style)
	host.layer.add_child(bar)
	var restore_button: Button = host.make_button(button_text, restore, true)
	restore_button.name = "RestoreChoice"
	restore_button.custom_minimum_size = Vector2(520, 60)
	HubGlyphIconScript.attach_to_button(restore_button, HubGlyphIconScript.Kind.ARROW_UP, 22.0, UITheme.TEXT, "left", 18.0)
	bar.add_child(restore_button)
	_place_at_top_center.call_deferred(bar)
	return bar


func _place_at_top_center(control: Control) -> void:
	control.reset_size()
	control.position = Vector2((host.size.x - control.size.x) / 2.0, 8.0)


func open_stops_menu() -> void:
	if host.g == null or host.g.phase == "over" or host.concede_view:
		return
	var box := _open_modal_box("PARADAS")
	var reopen := func():
		close_concede()
		open_stops_menu.call_deferred()
	box.add_child(host.make_label(
		"O jogo para nas fases ligadas. As desligadas passam sozinhas,\nmesmo que você tenha algo jogável. O que tiver que acontecer nelas acontece.",
		16,
		UITheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER,
	))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	grid.add_child(Control.new())
	for heading in ["SEU TURNO", "OPONENTE"]:
		var heading_label: Label = host.make_label(heading, 16, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "bold")
		heading_label.custom_minimum_size = Vector2(120, 0)
		grid.add_child(heading_label)
	var names := {
		"upkeep": "Manutenção",
		"draw": "Compra",
		"main1": "Fase Principal 1",
		"combat": "Combate",
		"main2": "Fase Principal 2",
		"end": "Fim do Turno",
	}
	for step_key: String in GameState.STOP_STEPS:
		var name_label: Label = host.make_label(names[step_key], 18, UITheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, "bold")
		name_label.custom_minimum_size = Vector2(190, 44)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(name_label)
		for own in [true, false]:
			var is_on: bool = host.g.stop_on(host.viewer, own, step_key)
			var toggle: Button = host.make_toggle_button(
				"",
				is_on,
				func():
					host.set_stop_setting(own, step_key, not is_on)
					reopen.call(),
			)
			toggle.custom_minimum_size = Vector2(120, 44)
			if own and step_key in ["main1", "main2"]:
				toggle.disabled = true # your own main phases always stop
				toggle.tooltip_text = "Nas suas fases principais o jogo sempre para: é você quem escolhe combate ou fim do turno."
			grid.add_child(toggle)
	var done: Button = host.make_button("PRONTO", close_concede, true)
	done.custom_minimum_size = Vector2(460, 54)
	box.add_child(done)
	_mount_match_modal(done)


