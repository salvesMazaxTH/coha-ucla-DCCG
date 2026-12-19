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
	d._hand_view.show_hand([ID])
	ck(d._hand_view._cards[0].size.x == 104 and d._slots[key].size.x == 92, "desktop geometry unchanged")
	d.queue_free()
	await process_frame
	quit(fails)
