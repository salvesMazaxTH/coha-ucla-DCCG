extends SceneTree
const ManaHud := preload("res://scripts/ui/mana_orb_hud.gd")

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var mana_hud := ManaHud.new()
	mana_hud.setup([false, true, false, true, false, true, false, true, false, true], 2, 1, 3)
	root.add_child(mana_hud)
	await process_frame
	var grid := mana_hud.get_child(0) as GridContainer
	var result := mana_hud.get_child(1) as Label
	var battery_meter := mana_hud.get_child(2)
	var ok: bool = (grid.get_child_count() == 12 and grid.columns == 10
			and grid.get_combined_minimum_size() == Vector2(229, 46) and result.text == "5/10 +2"
			and grid.get_child(0).size == Vector2(22, 22) and grid.get_child(11).size == Vector2(22, 22)
			and result.get_theme_font_size("font_size") == 23
			and result.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT
			and is_equal_approx(result.global_position.x, grid.get_child(0).global_position.x)
			and grid.get_child(0).tooltip_text.contains("Orbe de Momentum vazio")
			and grid.get_child(11).tooltip_text.contains("Orbe de Momentum temporário")
			and result.get_theme_color("font_color") == UITheme.MOMENTUM
			and not grid.get_child(0).filled and grid.get_child(1).filled
			and not grid.get_child(9).temporary and grid.get_child(10).filled and grid.get_child(11).temporary
			and battery_meter.current == 1 and battery_meter.capacity == 3 and battery_meter.tooltip_text.contains("habilidades"))
	mana_hud.queue_free()
	print("UCLA 1: orbs, temporary counts battery and sidebar footprint " + ("OK" if ok else "FAILED"))
	quit(0 if ok else 1)

