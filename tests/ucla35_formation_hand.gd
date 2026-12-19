extends SceneTree
const Hand := preload("res://scripts/ucla35/hand_view.gd")
const Opponent := preload("res://scripts/ucla35/opponent_hand_view.gd")
const ID := "lobo_de_tapete"
var fails := 0
var released: Array[int] = []

func ck(ok: bool, caption: String) -> void:
	print(("PASS " if ok else "FAIL ") + caption)
	fails += int(not ok)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for mobile in [false,true]:
		var hand := Hand.new()
		hand.size = Vector2(1440,1130)
		hand.touch_layout = mobile
		hand.formation_hand = true
		root.add_child(hand)
		var cards: Array[String] = []
		cards.resize(26)
		cards.fill(ID)
		hand.show_hand(cards.slice(0,7))
		ck(hand._cards.size() == 7 and hand._last_visible() == 7, "all seven regular Formation cards fit, mobile=%s" % mobile)
		hand.show_hand(cards)
		ck(hand._page_count() == 3 and hand._page_indicator.visible, "temporary overdraw is navigable, mobile=%s" % mobile)
		hand.set_playable(range(26), -1)
		var reachable := true
		var clear := true
		for page in range(3):
			for i in range(hand._first_visible(), hand._last_visible()):
				var face := hand._cards[i]
				var hit := face.get_global_transform_with_canvas() * Vector2(13,55)
				reachable = reachable and hand._index_at(hit) == i
				clear = clear and face.visible and (face.get_transform() * Vector2.ZERO).y >= 940.0
			if page < 2:
				hand._next_page.pressed.emit()
		ck(reachable and clear, "every one of 26 cards has a correct selectable region below the table, mobile=%s" % mobile)
		var last := hand._cards[25]
		var at := last.get_global_transform_with_canvas() * Vector2(18,48)
		hand.card_released.connect(func(index: int, _point: Vector2, _dragged: bool): released.append(index))
		if mobile:
			for pressed in [true,false]:
				var ev := InputEventScreenTouch.new()
				ev.position = at
				ev.pressed = pressed
				hand._touch_input(ev)
		else:
			hand._begin_pointer(at)
			hand._end_pointer(at)
		ck(not released.is_empty() and released.back() == 25, "last page reports the original hand index, mobile=%s" % mobile)
		hand.show_hand(cards.slice(0,7))
		ck(hand._first_visible() == 0 and not hand._page_indicator.visible, "return from overdraw restores the first page")
		hand.queue_free()
		await process_frame
	var ordinary := Hand.new()
	ordinary.size = Vector2(1440,1130)
	root.add_child(ordinary)
	ordinary.show_hand([ID,ID,ID,ID,ID,ID,ID])
	ck(ordinary._cards.size() == 6 and ordinary._cards[0].size == Vector2(144,204), "standard hand still uses six desktop cards and original sizing")
	var opponent := Opponent.new()
	opponent.size = Vector2(465,62)
	root.add_child(opponent)
	opponent.show_count(10)
	ck(opponent._backs.size() == 6, "standard opponent still has six backs")
	opponent.formation_hand = true
	opponent.show_count(13)
	ck(opponent._backs.size() == 7 and opponent._overflow_count.visible and opponent._overflow_count.text.begins_with("13"), "formation opponent shows seven backs and true public overdraw count")
	opponent.show_count(7)
	ck(not opponent._overflow_count.visible, "public overflow label disappears at seven")
	ordinary.queue_free()
	opponent.queue_free()
	await process_frame
	quit(fails)
