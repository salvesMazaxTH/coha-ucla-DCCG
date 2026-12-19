extends SceneTree

class MobileBoard extends "res://scripts/ucla35/board_stage.gd":
	func _use_mobile_table() -> bool:
		return true

const DESKTOP := preload("res://scenes/ucla35_board.tscn")
const ID := "lobo_de_tapete"
const HOLD_WAIT := 0.52
var fails := 0
var releases: Array = []
var drags := 0
var taps := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func touch(at: Vector2, pressed: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = pressed
	root.push_input(e, true)

func move_touch(from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = to
	e.relative = to - from
	root.push_input(e, true)

func run() -> void:
	var m := MobileBoard.new()
	root.add_child(m)
	m.size = Vector2(2048, 922)
	m._layout()
	ck(m._momentum_titles[0].position.x > m._deck_piles[0].get_rect().end.x and m._momentum_rows[0].position.y < m._momentum_titles[0].position.y, "mobile player orbs are above the Momentum heading beside the deck")
	var hand: Control = m._hand_view
	hand.show_hand([ID])
	hand.set_playable([0], -1)
	hand.card_released.connect(func(index: int, _p: Vector2, dragged: bool): releases.append([index,dragged]))
	hand.card_dragged.connect(func(_index: int, _p: Vector2): drags += 1)
	var key := Vector3i(0,0,0)
	m.set_card_at(0,0,0,CardDB.card(ID),1)
	m.slot_inspected.connect(func(_s: int, _f: int, _c: int): taps += 1)
	var first: Control = m._slots[key]
	var second: Control = m._slots[Vector3i(0,0,1)]
	var reserve: Control = m._slots[Vector3i(0,3,0)]
	ck(is_equal_approx(second.position.x - first.position.x - first.size.x, 20.0), "mobile field gap is bounded")
	ck(first.size.x >= 123 and first.size.y >= 174 and reserve.size.x >= 105, "larger battlefield and reserve faces")
	var card: Control = hand._cards[0]
	ck(card.size.x == 148 and card.position.y + 130 < hand.size.y, "hand face shows more of the card")
	ck(card.position.y > m._reserve_panels[0].position.y + m._reserve_panels[0].size.y, "resting hand and reserve do not overlap")
	for i in m._field_arenas.size():
		var arena: Control = m._field_arenas[i]
		var banner: Control = m._field_location_views[i]
		var upper: Control = m._slots[Vector3i(1,i,0)]
		var lower: Control = m._slots[Vector3i(0,i,0)]
		ck(upper.position.y + upper.size.y < banner.position.y and banner.position.y + banner.size.y < lower.position.y and lower.position.y + lower.size.y < arena.size.y, "proper vertical separation in field %d" % i)
	var point: Vector2 = card.get_global_transform_with_canvas() * Vector2(70, 55)
	ck(hand._index_at(point) == 0, "touch position resolves to visible hand card")
	touch(point, true)
	await create_timer(HOLD_WAIT).timeout
	ck(is_instance_valid(m._card_overlay), "holding a playable hand card opens inspection before release")
	touch(point, false)
	ck(is_instance_valid(m._card_overlay) and releases.is_empty(), "long release neither closes the overlay nor plays the card")
	m.close_card_overlay()
	touch(point, true)
	touch(point, false)
	ck(releases == [[0,false]] and not is_instance_valid(m._card_overlay), "short touch still selects playable card")
	touch(point, true)
	move_touch(point, point - Vector2(0, 55))
	await create_timer(HOLD_WAIT).timeout
	touch(point - Vector2(0, 55), false)
	ck(drags == 1 and releases.back() == [0,true] and not is_instance_valid(m._card_overlay), "a drag cancels hold and still releases once")
	var field_point: Vector2 = first.get_global_transform_with_canvas() * (first.size * 0.5)
	touch(field_point, true)
	await create_timer(HOLD_WAIT).timeout
	ck(is_instance_valid(m._card_overlay), "holding a battlefield creature opens inspection")
	touch(field_point, false)
	ck(taps == 0 and is_instance_valid(m._card_overlay), "holding the battlefield card does not fire a regular board action")
	m.close_card_overlay()
	touch(field_point, true)
	touch(field_point, false)
	ck(taps == 1, "normal board tap is handled once")
	m.queue_free()
	await process_frame
	var d := DESKTOP.instantiate()
	root.add_child(d)
	d.size = Vector2(2048, 922)
	d._layout()
	var desktop_hand: Control = d._hand_view
	desktop_hand.show_hand([ID, ID, ID, ID, ID, ID])
	var reserve_bottom: float = d._reserve_panels[0].position.y + d._reserve_panels[0].size.y
	var all_reachable := true
	var reserve_clear := true
	for i in desktop_hand._cards.size():
		var face: Control = desktop_hand._cards[i]
		var local_point := Vector2(30, 32)
		var viewport_point: Vector2 = face.get_global_transform_with_canvas() * local_point
		all_reachable = all_reachable and desktop_hand._index_at(viewport_point) == i
		for corner in [Vector2.ZERO, Vector2(face.size.x, 0.0)]:
			var at_stage: Vector2 = face.get_transform() * corner
			reserve_clear = reserve_clear and at_stage.y > reserve_bottom
	ck(desktop_hand._cards[0].size == Vector2(144, 204) and d._slots[key].size.x == 92, "desktop hand grows 38 percent without changing battlefield cards")
	ck(reserve_clear and all_reachable, "six desktop cards are all reachable without covering the reserve at rest")
	desktop_hand._set_hover(2, false)
	var hovered: Control = desktop_hand._cards[2]
	ck(is_zero_approx(hovered.rotation) and hovered.z_index == 20 and hovered.scale.x > 1.0, "desktop hover still lifts and straightens the enlarged card")
	for side in 2:
		d.set_momentum(side, [true, true, true, true, true, true, true, true, true, true], 1)
	await process_frame
	var matching_offsets := true
	for controls in [d._momentum_titles, d._momentum_counts, d._momentum_rows]:
		matching_offsets = matching_offsets and is_equal_approx(controls[0].position.x - d._deck_piles[0].position.x, controls[1].position.x - d._deck_piles[1].position.x)
	ck(matching_offsets and d._momentum_titles[0].position.x >= d._deck_piles[0].get_rect().end.x, "desktop Momentum mirrors the opponent beside each deck")
	var row: HBoxContainer = d._momentum_rows[0]
	ck(row.get_child_count() == 11 and row.scale == Vector2.ONE and row.position.y + row.get_combined_minimum_size().y <= d._reserve_panels[0].position.y, "full-size Momentum row including the temporary orb fits above the reserve")
	var hud_bottom: float = row.position.y + row.get_combined_minimum_size().y * row.scale.y
	var hand_clear := true
	for face in desktop_hand._cards:
		for corner in [Vector2.ZERO, Vector2(face.size.x, 0.0)]:
			var top: Vector2 = face.get_transform() * corner
			hand_clear = hand_clear and top.y > hud_bottom
	ck(hand_clear, "desktop Momentum stays clear of the enlarged hand even on hover")
	d.queue_free()
	await process_frame
	quit(fails)
