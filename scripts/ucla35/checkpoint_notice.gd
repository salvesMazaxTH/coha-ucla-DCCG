extends ColorRect
## Presentation port of coha-card-rpg's CheckpointBanner, using UCLA's round cadence.
const UI := preload("res://scripts/ucla35/visual/theme.gd")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const ACTIVE_TEXT := "★  CHECKPOINT DE ESTRELA  ★"
const SKIPPED_TEXT := "TRÉGUA: CHECKPOINT PULADO"
const UPCOMING_TEXT := "CHECKPOINT DE ESTRELA NA PRÓXIMA RODADA"
const AMBER := Color("#e8a269")

static func notice_kind(turn: int, skipped: Array = []) -> String:
	if turn <= 1 or turn % 2 == 0:
		return ""
	var round_number := (turn + 1) >> 1
	if round_number in skipped:
		return "skipped"
	var next_round := Rules.next_checkpoint(turn, skipped)
	if next_round == round_number:
		return "active"
	if next_round == round_number + 1:
		return "upcoming"
	return ""

func set_notice(stage_size: Vector2, turn: int, kind: String) -> void:
	name = "CheckpointBanner"
	color = Color(0.015, 0.015, 0.025, 0.76)
	size = stage_size
	z_index = 200
	mouse_filter = Control.MOUSE_FILTER_STOP
	var active := kind == "active"
	var panel := Panel.new()
	panel.position = (stage_size - Vector2(660, 180)) * 0.5
	panel.size = Vector2(660, 180)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.box(Color("#17141b"), 15, UI.GOLD if active else Color("#c87e44"), 2, 15))
	add_child(panel)
	var title := _line("RODADA %d" % ((turn + 1) >> 1), 28, 58, 42, UI.GOLD_LIGHT)
	title.name = "Round"
	panel.add_child(title)
	var message := _line(ACTIVE_TEXT if active else (SKIPPED_TEXT if kind == "skipped" else UPCOMING_TEXT), 108, 42, 22, UI.GOLD if active else AMBER)
	message.name = "Message"
	panel.add_child(message)

func _line(value: String, top: float, height: float, pixels: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position.y = top
	label.size = Vector2(660, height)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UI.font_for_text("title_bold", value))
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	return label

func play(kind: String) -> void:
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.26)
	tween.tween_interval(1.4 if kind == "active" else 0.7)
	tween.tween_property(self, "modulate:a", 0.0, 0.24)
	await tween.finished
	queue_free()
