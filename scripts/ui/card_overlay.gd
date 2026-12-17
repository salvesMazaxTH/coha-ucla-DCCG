class_name CardOverlay
extends RefCounted
## The content of the card detail overlay (the big card plus the full-text panel next to it).
## Main shows it when a card is clicked during a match; tools/view_card.gd shows the very same
## thing, so what you see there is exactly what the players see in game.

const CardRelations = preload("res://scripts/ui/card_relations.gd")
const RELATED_X_OFFSET := 102.0
const CommanderWordingScript = preload("res://scripts/ui/commander_wording.gd")
const BIG_CARD_SCALE := 4.18
const BIG_CARD_Y := 150.0
const TEXT_PANEL_Y := 160.0
const TEXT_PANEL_HEIGHT := 640.0
const PROVISION_REMINDER := "Na primeira vez a cada turno que você joga uma Provisão com este nome, pode Vislumbrar 2 em vez de aplicar seu efeito."
const StatModifiersPanel := preload("res://scripts/ui/stat_modifiers_panel.gd")
## The Modificadores column sits left of the big card, as tall as it. On a narrow stage the card shrinks a
## little so the column fits; its right edge stays put, so the rules text never moves.
const MODIFIERS_GAP := 14.0 ## between the column and the big card
const MODIFIERS_SCREEN_MARGIN := 16.0 ## between the column and the left edge of the screen
const MODIFIERS_MIN_WIDTH := 236.0
const MODIFIERS_MAX_WIDTH := 300.0

## Adds the big card and the text panel to `parent` (a Control as wide as the stage).
## Returns the x where the text panel starts, so Main can put its action buttons below it.
## `instance` is the live card state ({} for a card that is not on the table).
static func build(parent: Control, stage_width: float, card_id: String, instance: Dictionary = {},
		cost_override: int = -1, text_suffix: String = "", snowball_level: int = 0, text_bonuses: Dictionary = {}, commander_rules := false, show_related := true, face_builder := Callable()) -> float:
	var modifier_rows := StatModifiersPanel.rows_for(card_id, instance)
	var card_scale := big_card_scale(stage_width, not modifier_rows.is_empty())
	if instance.has("board_healing_badge"):
		instance = instance.duplicate()
		instance.erase("board_healing_badge")
	var big: Control
	if face_builder.is_valid():
		big = face_builder.call(card_scale)
	else:
		var legacy := CardView.new().setup(card_id, instance, card_scale)
		legacy.show_rapidez_badge_in_overlay = true
		legacy.cost_override = cost_override
		legacy.text_suffix = text_suffix
		legacy.snowball_level = snowball_level
		legacy.text_bonuses = text_bonuses
		legacy.commander_rules = commander_rules
		big = legacy
	big.position = big_card_position(stage_width, card_scale)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(big)
	var panel := RichTextLabel.new()
	panel.bbcode_enabled = true
	panel.text = describe(card_id, instance, cost_override, text_suffix, snowball_level, text_bonuses, commander_rules)
	var panel_x := stage_width / 2.0 - 90.0 # card (4.18 * 120 = ~502 px) ends at stage_width/2 - 118
	var panel_width := stage_width - 40.0 - panel_x
	if not modifier_rows.is_empty():
		# Added before the text panel on purpose: Main finds the text panel as the overlay's last child.
		var column_width := minf(MODIFIERS_MAX_WIDTH, big.position.x - MODIFIERS_GAP - MODIFIERS_SCREEN_MARGIN)
		var column_x := big.position.x - MODIFIERS_GAP - column_width
		StatModifiersPanel.add_to(parent, Vector2(column_x, BIG_CARD_Y), column_width, CardView.BASE.y * card_scale, modifier_rows)
	panel.position = Vector2(panel_x, TEXT_PANEL_Y)
	panel.size = Vector2(panel_width, TEXT_PANEL_HEIGHT)
	panel.add_theme_font_size_override("normal_font_size", 28)
	panel.add_theme_font_size_override("bold_font_size", 28)
	panel.add_theme_font_size_override("italics_font_size", 24)
	panel.add_theme_font_override("bold_italics_font", UITheme.font("bold_italic"))
	panel.add_theme_font_size_override("bold_italics_font_size", 32)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if show_related:
		var links := CardRelations.for_card(card_id)
		if not links.is_empty():
			var related := _overlay_button("Cartas associadas  ·  %d" % links.size())
			related.name = "RelatedCards"
			related.position = Vector2(panel_x + RELATED_X_OFFSET, 50.0)
			related.size = Vector2(minf(360.0, panel_width - RELATED_X_OFFSET), 84.0)
			related.pressed.connect(_open_related.bind(parent, stage_width, card_id, commander_rules))
			parent.add_child(related)
	parent.add_child(panel)
	return panel_x

static func _overlay_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.theme = UITheme.make()
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", UITheme.GOLD_LIGHT)
	return button


static func _open_related(parent: Control, width: float, card_id: String, commander_rules: bool) -> void:
	var links := CardRelations.for_card(card_id)
	if links.is_empty():
		return
	var overlay := ColorRect.new()
	overlay.name = "RelatedBrowser"
	overlay.color = Color("#111318")
	overlay.focus_mode = Control.FOCUS_ALL
	parent.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var close := overlay.queue_free
	if links.size() == 1:
		_show_related_card(overlay, width, String(links[0]["id"]), commander_rules, close)
	else:
		_show_related_grid(overlay, width, card_id, commander_rules)
	overlay.gui_input.connect(func(event: InputEvent):
		if event.is_action_pressed("ui_cancel"):
			overlay.accept_event()
			var back := overlay.get_node_or_null("RelatedBack") as Button
			if back != null:
				back.pressed.emit())
	overlay.grab_focus()


static func _clear_related(overlay: Control) -> void:
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()


static func _related_back(overlay: Control, action: Callable) -> void:
	var back := _overlay_button("< Voltar")
	back.name = "RelatedBack"
	back.position = Vector2(30.0, 50.0)
	back.size = Vector2(170.0, 74.0)
	back.pressed.connect(action)
	overlay.add_child(back)


static func _show_related_card(overlay: ColorRect, width: float, card_id: String, commander_rules: bool, back: Callable) -> void:
	_clear_related(overlay)
	build(overlay, width, card_id, {}, -1, "", 0, {}, commander_rules)
	_related_back(overlay, back)
	overlay.grab_focus()


static func _show_related_grid(overlay: ColorRect, width: float, card_id: String, commander_rules: bool) -> void:
	_clear_related(overlay)
	var links := CardRelations.for_card(card_id)
	var heading := Label.new()
	heading.text = "Cartas associadas"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.size = Vector2(width - 64.0, 48.0)
	heading.position = Vector2(32.0, 68.0)
	heading.add_theme_font_override("font", UITheme.font("bold"))
	heading.add_theme_font_size_override("font_size", 36)
	heading.add_theme_color_override("font_color", UITheme.GOLD_LIGHT)
	overlay.add_child(heading)

	var scroll := ScrollContainer.new()
	scroll.name = "RelatedGrid"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 32.0
	scroll.offset_right = -32.0
	scroll.offset_top = 150.0
	scroll.offset_bottom = -32.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	overlay.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.columns = mini(links.size(), clampi(int((width - 64.0) / 290.0), 1, 4))
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 22)
	center.add_child(grid)
	var scale := minf(2.0, maxf(0.7, (width - 96.0) / CardView.BASE.x))
	for entry: Dictionary in links:
		var related_id := String(entry["id"])
		var label := String(entry["label"])
		var card := CardView.new().setup(related_id, {}, scale)
		card.commander_rules = commander_rules
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tile := _overlay_button("")
		tile.custom_minimum_size = card.size + Vector2(12.0, 46.0)
		tile.tooltip_text = "%s: %s" % [label, CardDB.card(related_id)["name"]]
		card.position = Vector2(6.0, 6.0)
		tile.add_child(card)
		var relation_label := Label.new()
		relation_label.text = label
		relation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		relation_label.add_theme_font_override("font", UITheme.font("bold"))
		relation_label.add_theme_font_size_override("font_size", 20)
		relation_label.add_theme_color_override("font_color", UITheme.GOLD_LIGHT)
		relation_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		relation_label.position = Vector2(6.0, card.size.y + 8.0)
		relation_label.size = Vector2(card.size.x, 32.0)
		tile.add_child(relation_label)
		tile.pressed.connect(_show_related_card.bind(overlay, width, related_id, commander_rules,
			_show_related_grid.bind(overlay, width, card_id, commander_rules)))
		grid.add_child(tile)
	_related_back(overlay, overlay.queue_free)
	overlay.grab_focus()


## How big the big card is drawn: the usual size, or a bit smaller when the Modificadores column
## needs room on its left and the stage is too narrow to give it.
static func big_card_scale(stage_width: float, has_modifiers: bool) -> float:
	if not has_modifiers:
		return BIG_CARD_SCALE
	var room_for_card := _big_card_right(stage_width) - MODIFIERS_SCREEN_MARGIN - MODIFIERS_MIN_WIDTH - MODIFIERS_GAP
	return minf(BIG_CARD_SCALE, room_for_card / CardView.BASE.x)

## Where the big card sits (its top-left corner) on a stage `stage_width` wide. A shrunk card keeps
## its right edge where the full-size card ends, so the text panel stays in place.
static func big_card_position(stage_width: float, card_scale: float = BIG_CARD_SCALE) -> Vector2:
	return Vector2(_big_card_right(stage_width) - CardView.BASE.x * card_scale, BIG_CARD_Y)

## The x where the full-size big card ends.
static func _big_card_right(stage_width: float) -> float:
	return stage_width / 2.0 - 620 + CardView.BASE.x * BIG_CARD_SCALE

## The card exactly as it was printed: no live instance, so no buffs, debuffs, markers, overrides or
## resets, and no cost, text or Bola de Neve adjustments. Sits right on top of the big card, hidden;
## the caller shows it while the "ver carta base" button is held. Returns it so the caller can toggle it.
static func build_base_card(parent: Control, stage_width: float, card_id: String,
		card_scale: float = BIG_CARD_SCALE, commander_rules := false) -> CardView:
	var base_card := CardView.new().setup(card_id, {}, card_scale)
	base_card.commander_rules = commander_rules
	base_card.position = big_card_position(stage_width, card_scale)
	base_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_card.visible = false
	parent.add_child(base_card)
	return base_card

## Name of what one "every N events" counter counts, e.g. "Feitiços lançados por você" (Mali). Unknown events
## fall back to the raw event name, so any future card with every_n_events still gets a readable line.
static func _event_counter_label(counter: Dictionary) -> String:
	if counter["event"] == "unit_speed_gained":
		return "Impulso"
	var event_names := {"spell_cast": "Feitiços lançados", "spell_resolved": "Feitiços resolvidos"}
	var scope_names := {"ally": " por você", "enemy": " pelo oponente", "any": " por qualquer jogador"}
	return String(event_names.get(counter["event"], counter["event"])) + String(scope_names.get(counter["scope"], ""))

## Puts the live count ("(agora: 3)") at the end of the Constante paragraph it counts for, so a card
## with other abilities around it (Zulmira's Ao Ativar, Berengar's Ao Entrar) does not look like the
## count belongs to the last line. Cards without a Constante line (the Gigantes) get it at the very end.
static func with_live_count(body: String, text_suffix: String) -> String:
	if text_suffix == "":
		return body
	# a card with a shared X (Drex) uses it in several abilities, so its "(X agora: N)" closes the whole text
	if body.contains("(inicial = "):
		return body + text_suffix
	var lines := body.split("\n")
	for line_index in lines.size():
		if lines[line_index].begins_with("Constante:"):
			lines[line_index] += text_suffix
			return "\n".join(lines)
	return body + text_suffix

## The BBCode of the text panel: name, kind line, rules text, keyword glossary, Leader note, flavor.
static func describe(card_id: String, instance: Dictionary, cost_override: int, text_suffix: String,
		snowball_level: int, text_bonuses: Dictionary = {}, commander_rules := false) -> String:
	var cd := CardDB.card_for(card_id, instance)
	var txt := "[font_size=48][color=#e8c25a]%s[/color][/font_size]\n" % cd["name"]
	var type_names := {"unit": "Criatura", "spell": "Feitiço", "artifact": "Artefato", "enchantment": "Encantamento", "provision": "Provisão"}
	var kind: String = type_names[cd["type"]]
	if CardDB.is_unit_artifact(cd):
		kind = "Criatura-Artefato"
	if cd.get("token", false):
		kind = "Ficha de Artefato" if cd["type"] == "artifact" else "Ficha"
	else:
		kind += " · " + CardView.rarity_name(String(cd["rarity"]))
	if CardDB.is_equipment(cd):
		kind += " · Equipamento"
	elif CardDB.is_local(cd):
		kind += " · Local"
	if CardDB.tribe_names(cd) != "":
		kind += " — " + CardDB.tribe_names(cd)
	var shown_cost: int = cost_override if cost_override >= 0 else int(cd["cost"])
	var element_label := ""
	if CardDB.element_names(cd) != "":
		element_label = " · Elemento: " + CardDB.element_names(cd) # the tag that card texts refer to ("feitiço de Gelo")
	txt += "[color=#aaaaaa]%s · %s%s · custo %d[/color]\n\n" % [kind, CardDB.essence_names(cd), element_label, shown_cost]
	if instance.get("sanctuary_provision_state", "") == "pending":
		txt += "[color=#a8ffa0]Lugar Guardado: custa %d no próximo turno de quem controla. Custo atual: %d.[/color]\n\n" % [shown_cost, int(instance["sanctuary_cost_now"])]
	elif instance.get("sanctuary_provision_state", "") == "active":
		txt += "[color=#a8ffa0]Lugar Guardado: desconto ativo neste turno.[/color]\n\n"
	for entry: Dictionary in instance.get("once_turn_readings", []):
		if bool(entry.get("activated", false)):
			txt += "[color=#a8d8d0][b]Ao Ativar: %d/1 usos gastos neste turno[/b][/color]\n\n" % int(bool(entry.get("spent", false)))
	var granted_text := CardView.granted_constant_text(instance)
	if cd.get("text", "") != "" or cd.get("type", "") == "provision" or not granted_text.is_empty():
		var printed := (CommanderWordingScript.render_card(String(cd.get("text", "")), card_id, commander_rules) + granted_text).strip_edges()
		var body := with_live_count(CardView.fill_live_numbers(printed, snowball_level, text_bonuses), CommanderWordingScript.render(text_suffix, commander_rules))
		# a Condicional with a per-turn limit (Seymour) shows how many uses are already spent, like the Leader power does
		if instance.has("conditional_uses_now"):
			var per_turn_limit := int(cd.get("conditional_uses_per_turn", 0))
			body = body.replace("(%dx por turno)" % per_turn_limit,
					"(%dx por turno — usadas %d/%d)" % [per_turn_limit, int(instance["conditional_uses_now"]), per_turn_limit])
		# effects that fire every N events (Mali): one live line per count, so the player can track each "N/2"
		if instance.has("event_counters"):
			for counter in instance["event_counters"]:
				body += "\n\n[b]%s: %d/%d[/b]" % [_event_counter_label(counter), int(counter["count"]), int(counter["goal"])]
		# Constantes that depend on the deck (Ottilia): a live line saying whether the bonus is on, with the deck counts
		if instance.has("constant_conditions"):
			for condition in instance["constant_conditions"]:
				var status_color := "#7be08a" if bool(condition["holds"]) else "#ff9d9d"
				var status_word := "ATIVA" if bool(condition["holds"]) else "INATIVA"
				var counts_line := "deck com %d criaturas e %d feitiços" % [int(condition["units"]), int(condition["spells"])]
				if int(condition["needed_spells"]) >= 0 and not bool(condition["holds"]):
					counts_line += " (precisa de %d feitiços ou 0 criaturas)" % int(condition["needed_spells"])
				body += "\n\n[color=%s][b]Condição: %s[/b][/color] — %s" % [status_color, status_word, counts_line]
		# a unit that returns to the hand when it dies for a rising price: the price of its next return
		for effect in cd.get("effects", []):
			if effect.get("trigger", "") == "on_death" and effect.get("action", "") == "return_to_hand" and int(effect.get("cost_increase", 0)) > 0:
				body += "

[b]Próximo custo: %d[/b]" % (int(cd["cost"]) + int(instance.get("cost_mod", 0)) + int(effect["cost_increase"]))
		if instance.has("durability_left"):
			body += "

[b]Durabilidade: %d/%d[/b]" % [int(instance["durability_left"]), int(cd["durability"])]
		if instance.has("stored_momentum"):
			body += "

[b]Momentum guardado: %d/%d[/b]" % [int(instance["stored_momentum"]), int(cd["momentum_store"])]
		# Constantes wiped by a nullifier (Operador Abinésio Ferreira): the lines come out struck through, under a red notice
		if bool(instance.get("over", {}).get("constants_nullified", false)):
			var shown_lines: Array = []
			for line: String in body.split("\n"):
				shown_lines.append("[s]%s[/s]" % line if line.begins_with("Constante") else line)
			body = "[color=#ff5a5a][b]✖ Constante anulada:[/b] os efeitos Constantes desta criatura foram desligados até ela sair de campo.[/color]\n" + "\n".join(shown_lines)
		if instance.has("stunned"):
			body = "[color=#ffd36b][b]Atordoada:[/b] fica exausta, não ataca e perde a Rapidez até o fim do próximo turno, quando se recupera e desvira na hora. Sua Provocação não obriga ataques. Revida normalmente.[/color]
" + body
		if instance.has("frozen"):
			body = "[color=#9fe8ff][b]Congelada:[/b] não ataca, não desvira e perde a Rapidez (suprimida) até o fim do próximo turno. Revida normalmente.[/color]\n" + body
		var formatted_body := CardView.colorize_rules(body, 32)
		if cd.get("type", "") == "provision":
			formatted_body += "\n\n[b][i](%s)[/i][/b]" % PROVISION_REMINDER
		txt += "[font_size=32]%s[/font_size]\n\n" % formatted_body
	if instance.has("prepared_turn"):
		txt += "[font_size=26][color=#d9b6ff][b]Preparada:[/b] no Exílio. Joga-se sem pagar o custo de Momentum na Fase Principal de um turno seu posterior, com a Pilha vazia.[/color][/font_size]\n\n"
	elif instance.has("plunder_until"):
		txt += "[font_size=26][color=#ffe1b5][b]Pilhada:[/b] no Exílio. Pode ser jogada pelo custo normal enquanto a oferta de Pilhagem estiver aberta.[/color][/font_size]\n\n"
	elif instance.has("exile_discount_turn"):
		txt += "[font_size=26][color=#d9b6ff][b]Exilada:[/b] pode ser jogada do Exílio. O desconto só vale no turno em que foi exilada.[/color][/font_size]\n\n"
	var counters := int(instance.get("counters", 0))
	if counters != 0:
		var sign := "+1/+1" if counters > 0 else "−1/−1"
		txt += "[font_size=26][color=#a8ffa0][b]Marcadores %s: %d[/b][/color][/font_size]\n\n" % [sign, absi(counters)]
	if CardDB.is_equipment(cd):
		txt += "[font_size=32][b]Regra inata:[/b] Uma criatura só pode ter um Equipamento por vez. Se receber outro, o anterior volta à área de artefatos.[/font_size]\n\n"
	# Glossary: the card's own keywords first, then any keyword its text mentions ("conceda Voo").
	var glossary_keywords: Array = cd.get("keywords", []).duplicate()
	if CardView.armor_of_view(cd, instance) > 0 and not glossary_keywords.has("armadura"):
		glossary_keywords.append("armadura") # "armadura:N" leaves the keyword list (it is a stat), but the card shows it as a tag
	if CardView.rapidez_of_view(cd, instance) > 0 and not instance.has("frozen") and not instance.has("stunned"):
		glossary_keywords.append("rapidez") # shown as a tag on the card, so the glossary explains it
	if CardView.critico_of_view(cd, instance) > 0 and not glossary_keywords.has("critico"):
		glossary_keywords.append("critico") # also shown as a tag (it can grow during the match)
	if CardView.attacks_allowed_of_view(cd, instance) >= 2 and not glossary_keywords.has("ataque_duplo"):
		glossary_keywords.append("ataque_duplo") # earned in play (Vael at Crítico 4), shown as a tag too
	for dot_id in ["queimadura", "veneno", "sangramento"]:
		if CardView.dot_marker_count_of_view(instance, dot_id) > 0 and not glossary_keywords.has(dot_id):
			glossary_keywords.append(dot_id) # live status: the enlarged view explains its timing
	if CardView.heal_block_turns_left_of_view(instance) > 0 and not glossary_keywords.has("sem_cura"):
		glossary_keywords.append("sem_cura") # live marker: the enlarged view explains it
	if instance.has("condemned_turn") and not glossary_keywords.has("condenada"):
		glossary_keywords.append("condenada") # live marker: the enlarged view explains it
	if instance.get("shield", false) and not glossary_keywords.has("escudo"):
		glossary_keywords.append("escudo") # live protection: it is visible as a tag, so explain it in the overlay
	if instance.get("magic_shield", false) and not glossary_keywords.has("escudo_magico"):
		glossary_keywords.append("escudo_magico") # live protection: it is visible as a tag, so explain it in the overlay
	if instance.get("supreme_shield", false) and not glossary_keywords.has("escudo_supremo"):
		glossary_keywords.append("escudo_supremo") # live protection (can be granted for a while): explain it in the overlay
	var glossary_text := String(cd.get("text", "")) + text_suffix
	if cd.get("type", "") == "provision":
		glossary_text += " " + PROVISION_REMINDER
	for keyword_id in mentioned_keywords(glossary_text):
		if not glossary_keywords.has(keyword_id):
			glossary_keywords.append(keyword_id)
	for keyword_id in glossary_keywords:
		var keyword := CardDB.keyword(keyword_id)
		var keyword_color := CardView.keyword_color(keyword_id).to_html(false)
		var label: String = CardView.repulsao_tag_of_view(cd, instance) if keyword_id == "repulsao" else keyword["name"]
		if keyword_id == "preparar":
			label = "Preparar %d" % int(cd.get("preparar_cost", 0))
		txt += "[color=#%s][b]%s[/b][/color] — %s\n" % [keyword_color, label, CardView.colorize_rules(CommanderWordingScript.render(keyword_text(cd, keyword_id, keyword, instance), commander_rules))]
	if instance.has("incarnation_casts"):
		var casts := int(instance["incarnation_casts"])
		txt += "
[color=#e8c25a][b]Conjurações: %d · taxa atual +%d, próxima +%d[/b][/color]
" % [casts, GameState.commander_tax(casts), GameState.commander_tax(casts + 1)]
	if bool(instance.get("incarnation", false)):
		var reserved := "Comandante" if commander_rules else "Encarnação do Líder"
		txt += "\n[color=#e8c25a]%s:[/color] fica no Santuário. Cada nova conjuração custa mais que a anterior: +1, depois +2, +3, +4... Pode voltar para a mão (jogada de lá, custa o custo normal). Ao ir para o cemitério ou ser banida, volta para o Santuário; se a próxima conjuração passaria de %d, vai para o fundo do deck como carta comum, com o custo normal.\n" % [reserved, GameState.MOMENTUM_CAP]
	elif commander_rules and DeckDB.commander_eligible(card_id):
		txt += "\n[color=#e8c25a]Elegível como Comandante:[/color] pode ocupar a vaga do Santuário. Se for seu Comandante, não pode ter criaturas com o mesmo nome no deck de compra.\n"
	elif not commander_rules and CardDB.is_leader_card(card_id):
		txt += "\n[color=#e8c25a]Elegível como Encarnação:[/color] pode ser escolhida no deck de um Líder com o mesmo nome. Se não for a cópia escolhida, é uma Campeã normal e pode ser jogada da mão.\n"
	if cd.get("token", false):
		txt += "\n[color=#9ad0c0]Ficha:[/color] não vai para o cemitério e nunca vai para a mão: se fosse, é apagada do jogo.\n"
	if cd.get("type") == "provision":
		txt += "\n[color=#c6cbd8][b]Provisão · Lenta[/b][/color] · Exclusiva de Grande Comandante e XG Comandante. Não vai à Pilha nem ao cemitério.\n"
		txt += "[color=#e8c25a][b]Ciclo:[/b][/color] depois do efeito, põe na mão a primeira cópia desta carta a partir do topo do seu deck. As demais Provisões com este nome jogadas neste turno só fazem o Ciclo.\n"
		txt += "[color=#e8c25a][b]Troca (1x por turno):[/b][/color] se não houver nenhuma cópia no deck, pode pagar 1 de Momentum e comprar 1 carta em vez de jogar a Provisão.\n"
	var flavor := CardDB.flavor_for(cd, true)
	if flavor != "":
		txt += "\n[i][color=#888888]%s[/color][/i]" % flavor
	var set_number := CardDB.set_number_of(cd)
	txt += "\n\n[right][font_size=20][color=#888888]%03d/%s[/color][/font_size][/right]" % [
		set_number, CardDB.set_abbreviation(set_number)]
	return txt

## Glossary line of a keyword for this card: Esquiva explains the card's own rule (the default one,
## or "esquiva": {"max_rapidez": N}), every other keyword uses the shared text.
static func keyword_text(cd: Dictionary, kw: String, k: Dictionary, instance: Dictionary = {}) -> String:
	var rule: Dictionary = cd.get("esquiva", {})
	if kw == "esquiva" and rule.has("max_rapidez"):
		var level := int(rule["max_rapidez"])
		var speed_limit := "sem Rapidez" if level == 0 else "Rapidez %d ou menos" % level
		return "A primeira vez em cada turno que receberia dano de combate de uma criatura %s, o dano é evitado." % speed_limit
	if kw == "critico":
		# shared rule plus this unit's own live chance (temporary levels included), so nobody has to do the X * 25% math
		var critico_level := CardView.critico_of_view(cd, instance)
		var temporary_note := ""
		if int(instance.get("temp_critico", 0)) > 0:
			temporary_note = " (+%d até o fim do turno)" % int(instance["temp_critico"])
		return "%s Esta criatura: Crítico %d%s = %d%% de chance." % [k["text"], critico_level, temporary_note, CardView.critico_chance_percent(critico_level)]
	if kw == "queimadura" and CardView.dot_marker_count_of_view(instance, kw) > 0:
		if not instance.has("burn_damage"):
			return k["text"]
		var forecast := CardView.burn_damage_of_view(instance)
		return "%s Dano impedido." % k["text"] if forecast == 0 else "%s Dano previsto agora: %d." % [k["text"], forecast]
	if kw == "ataque_duplo" and instance.has("damage"):
		# on the board: how many of the two attacks this turn are already spent
		return "%s Ataques neste turno: %d de 2." % [k["text"], int(instance.get("attacks_made", 0))]
	return k["text"]

## Keyword ids whose names appear in a rules text, in the order they appear (no repeats).
static func mentioned_keywords(text: String) -> Array:
	var mentions: Array[Dictionary] = []
	var keywords: Dictionary = CardDB.data()["keywords"]
	for span in CardView.keyword_ranges(text):
		var mentioned := text.substr(span[0], span[1] - span[0])
		for id in keywords:
			var keyword: Dictionary = keywords[id]
			var name := String(keyword["name"])
			# "Armadura 1" starts with "Armadura"; the others need an exact match
			# (so "Escudo Mágico" doesn't also count as "Escudo").
			var name_matches := mentioned.to_lower() == name.to_lower()
			var with_value: bool = keyword.get("has_value", false) and mentioned.to_lower().begins_with((name + " ").to_lower())
			for alias in keyword.get("aliases", []):
				name_matches = name_matches or mentioned.to_lower() == String(alias).to_lower()
				with_value = with_value or (keyword.get("has_value", false) and mentioned.to_lower().begins_with((String(alias) + " ").to_lower()))
			if name_matches or with_value:
				mentions.append({"id": id, "start": span[0]})
				break
	var freeze_aliases := RegEx.new()
	freeze_aliases.compile(r"(?i)(?<!\p{L})congel(?:ar|a|am|e|em|ado|ada|ados|adas|amento|amentos)(?!\p{L})")
	for match in freeze_aliases.search_all(text):
		mentions.append({"id": "congelar", "start": match.get_start()})
	mentions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["start"]) < int(b["start"]))
	var found: Array = []
	for mention in mentions:
		var id := String(mention["id"])
		if not found.has(id):
			found.append(id)
	return found
