extends SceneTree

class MobileBoard extends "res://scripts/ucla35/board_stage.gd":
	func _use_mobile_table() -> bool:
		return true

const DESKTOP := preload("res://scenes/ucla35_board.tscn")
const OLD := "lobo_de_tapete"
const NEW := "bola_de_fogo"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func click(control: Control) -> void:
	var point := control.get_global_transform_with_canvas() * (control.size * 0.5)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)

func tap(control: Control) -> void:
	var point := control.get_global_transform_with_canvas() * (control.size * 0.5)
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = point
		event.index = 0
		event.pressed = down
		root.push_input(event, true)

func run() -> void:
	for mobile in [false, true]:
		var board: Control = MobileBoard.new() if mobile else DESKTOP.instantiate()
		root.add_child(board)
		board.size = Vector2(2048, 922)
		board._layout()
		board._refresh_graveyard(0)
		board._refresh_graveyard(1)
		var device := "mobile" if mobile else "desktop"
		ck(board._graveyard_piles.all(func(pile): return not is_instance_valid(pile) or not pile.visible), device + ": no physical graveyard in Standard")
		board._match_format = "formation"
		board._reset_graveyards()
		board._layout()
		for side in 2:
			board.set_momentum(side, [true, true, true, true, true, true, true, true, true, true], 1)
		await process_frame
		for side in 2:
			var pile: Control = board._graveyard_piles[side]
			if not is_instance_valid(pile):
				ck(false, device + ": no Formation graveyard for seat %d" % side)
				continue
			var deck: Control = board._deck_piles[side]
			var row: HBoxContainer = board._momentum_rows[side]
			var title: Label = board._momentum_titles[side]
			var battery: Control = board._battery_meters[side]
			ck(pile.visible and pile.count == 0 and pile.position.is_equal_approx(deck.position + Vector2(92, 0)), device + ": empty physical graveyard sits just beside deck for seat %d" % side)
			ck(deck.get_rect().end.x + 10 <= pile.position.x and pile.get_rect().end.x + 10 <= title.position.x and not battery.get_rect().intersects(pile.get_rect()), device + ": deck, graveyard and Momentum/Battery fit horizontally for seat %d" % side)
			ck(row.get_child_count() == 11 and row.scale == Vector2.ONE and row.position.y + row.get_combined_minimum_size().y <= board._reserve_panels[side].position.y, device + ": all 11 orb icons clear the reserve for seat %d" % side)
			click(pile)
			ck(board.grave_browser_open() and board._grave_browser.find_children("*", "Label", true, false).any(func(label): return label.text == "Nenhuma carta aqui."), device + ": empty graveyard is clickable for seat %d" % side)
			board._close_grave_browser()
		if mobile and is_instance_valid(board._graveyard_piles[0]):
			tap(board._graveyard_piles[0])
			ck(board.grave_browser_open(), "mobile: native screen touch opens the pile")
			board._close_grave_browser()
		board._graveyards[1] = [OLD, NEW]
		board._refresh_graveyard(1)
		board.size = Vector2(2200, 922)
		board._layout()
		await process_frame
		var filled: Control = board._graveyard_piles[1]
		if is_instance_valid(filled):
			ck(filled.count == 2 and filled.position.is_equal_approx(board._deck_piles[1].position + Vector2(92, 0)), device + ": filled pile remains snapped to deck on resize")
			click(filled)
			var browser: Control = board._grave_browser
			var grid: GridContainer = browser._grid if board.grave_browser_open() else null
			var faces: Array = grid.get_children() if is_instance_valid(grid) else []
			ck(faces.size() == 2 and faces[0] is CardView and faces[0].card_id == NEW and faces[1].card_id == OLD, device + ": graveyard renders actual cards latest first")
			var filter_spell: Button = browser.find_child("Filter_spell",true,false)
			filter_spell.pressed.emit()
			var selected: Array = browser._grid.get_children()
			ck(selected.size() == 1 and selected[0].card_id == NEW, device + ": spell tab filters the visual cards")
			selected[0].left_clicked.emit(selected[0])
			ck(is_instance_valid(board._card_overlay) and not board._card_overlay.find_children("UCLA35InspectFace", "", true, false).is_empty(), device + ": card opens its normal 3.5 inspection")
			board.close_card_overlay()
			ck(board.grave_browser_open() and browser._filter == "spell", device + ": closing inspection returns to the same filtered grid")
			board._close_grave_browser()
		board.queue_free()
		await process_frame
	quit(failures)
