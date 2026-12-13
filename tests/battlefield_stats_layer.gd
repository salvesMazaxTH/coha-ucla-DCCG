extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var view := CardView.new()
	view.card_id = "lobo_de_tapete"
	view.battlefield_stats_only = true
	var unit := Card.new(1, view.card_id, 0, "board")
	unit.enter_board(false)
	view.inst = unit.to_dict()
	view.size = CardView.BASE
	view.pivot_offset = view.size / 2.0
	root.add_child(view)
	view._sync_battlefield_stats(CardDB.card(view.card_id))
	var badge := view.get_node("BattlefieldStatsBadge") as Node2D
	var failures := 0
	if badge.get_parent() != view or badge.z_index != 0 or not badge.z_as_relative or badge.show_behind_parent or badge.top_level:
		failures += 1
		push_error("Stats must draw over their own card without raising their canvas depth")
	for i in 2:
		await process_frame
	view.rotation = PI / 2.0
	for i in 2:
		await process_frame
	if not badge.visible or absf(badge.get_global_transform_with_canvas().get_rotation()) > 0.01:
		failures += 1
		push_error("Stats must stay upright on a tapped card")
	view.battlefield_stats_only = false
	view._sync_battlefield_stats(CardDB.card(view.card_id))
	if badge.visible:
		failures += 1
		push_error("Non-battlefield views must not display the battlefield stats badge")
	view.queue_free()
	if failures == 0:
		print("PASS: battlefield badge shares card depth, stays upright and hides outside battlefield mode")
	quit(failures)
