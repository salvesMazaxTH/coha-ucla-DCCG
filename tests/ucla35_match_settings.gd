extends SceneTree

const DECK := preload("res://data/ucla35/prebuilts.json")
var failures := 0
var exits := 0
var fullscreen_requests := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	failures += int(not ok)

func run() -> void:
	var b: Control = load("res://scenes/ucla35_board.tscn").instantiate()
	root.add_child(b)
	var d: Dictionary = DECK.data.farol
	b.start_match(d.cards, d.domains, d.cards, d.domains, 0, 19)
	b.enable_local_play()
	b.configure_match_settings(func(): exits += 1, func(): fullscreen_requests += 1)
	var menu: Control = b.get_node("Control/MatchSettings") if b.has_node("Control/MatchSettings") else b._match_settings
	ck(b._settings_gear.visible and not menu.visible and not menu.concede.is_visible_in_tree(), "one visible gear with actions hidden before opening")
	b._settings_gear.pressed.emit()
	ck(b.match_settings_open() and not b._hand_view.interaction_enabled and b._table_touch_is_blocked(), "gear opens modal without click-through")
	ck(menu.find_child("MusicEnabled",true,false) is CheckButton and menu.find_child("EffectsEnabled",true,false) is CheckButton and menu.find_child("MusicVolume",true,false) is HSlider and menu.find_child("EffectsVolume",true,false) is HSlider, "separate persisted music and effects controls")
	var turn: int = b._opening._turn
	b._combat_button_pressed()
	ck(b._opening._turn == turn, "game shortcuts cannot end turn through open panel")
	menu.fullscreen.pressed.emit()
	ck(fullscreen_requests == 1 and b.match_settings_open(), "fullscreen control calls platform action and keeps panel")
	menu.leave.pressed.emit()
	await process_frame
	ck(exits == 1 and b._winner < 0 and not b.match_settings_open(), "menu return never concedes and unlocks input")
	b._settings_gear.pressed.emit()
	menu.concede.pressed.emit()
	ck(is_instance_valid(b._concede_dialog) and b._winner < 0 and not b.match_settings_open(), "concede still asks before ending match")
	b._close_concede_dialog()
	ck(b._winner < 0, "cancelled concession leaves the match alive")
	b.queue_free()
	await process_frame
	quit(failures)
