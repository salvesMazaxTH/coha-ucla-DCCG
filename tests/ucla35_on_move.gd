extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func board(cards: Array = []) -> Control:
	var view := Stage.instantiate()
	root.add_child(view)
	view.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,222)
	view._opening._players[0].hand = cards
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.enable_local_play()
	return view
func place(view: Control,id: String,slot: Vector3i, power: int = -1, flags: Dictionary = {}) -> void:
	var d := CardDB.card(id)
	var live := {"summoning_sick":false,"owner":slot.x}
	live.merge(flags,true)
	view.set_card_at(slot.x,slot.y,slot.z,d,int(d.get("power",2)) if power < 0 else power,live)
func pause_entry(view: Control) -> void:
	while view._animating_entry > 0 or view._resolving_card_fx:
		await process_frame
func run() -> void:
	for id: String in ["batedor_das_cinzas", "mergulhadora_da_corda_azul", "istrava_voz_do_pacto"]:
		var rule := String(CardDB.card(id).text)
		var formatted := CardView.colorize_rules(rule)
		ck(rule.begins_with("Ao Mover: ") and formatted.begins_with("[b][color=#ff9a4a]Ao Mover:[/color][/b] se moveu"), "only the Ao Mover header is bold orange: " + id)
	var ret := Vector3i(0,3,0)
	var ret2 := Vector3i(0,3,1)
	var left := Vector3i(0,0,0)
	var left2 := Vector3i(0,0,1)
	var left3 := Vector3i(0,0,2)
	var right := Vector3i(0,1,0)
	var rival := Vector3i(1,0,0)
	var scout := board(["batedor_das_cinzas"])
	place(scout,"lucien",right,2)
	place(scout,"lucien",rival,1)
	ck(scout._play_local_card(0,0,ret) and scout._combat_board[ret].power == 1, "deployment does not trigger Ao Mover")
	await pause_entry(scout)
	scout._combat_board[ret].live.summoning_sick = false
	ck(scout._move_unit(ret,left) and scout._combat_board[left].power == 2,"scout advances alone and gains one temporary Power")
	await pause_entry(scout)
	scout._opening._turn = 6
	await scout.end_turn()
	ck(scout._stars == [1,0] and scout._combat_board[left].power == 1,"scout Power counts for check then expires")
	scout.queue_free()
	await process_frame
	var crowded := board()
	place(crowded,"batedor_das_cinzas",ret)
	place(crowded,"lucien",left2)
	ck(crowded._move_unit(ret,left) and crowded._combat_board[left].power == 1,"scout gets nothing if ally already occupies that field")
	crowded.queue_free()
	await process_frame
	var rescue := board()
	place(rescue,"mergulhadora_da_corda_azul",left)
	place(rescue,"lucien",left2,3,{"exhausted":true,"damage":1})
	place(rescue,"lucien",left3)
	place(rescue,"lucien",right)
	ck(rescue._move_unit(left,ret) and not rescue._pending_enter_target.is_empty(),"retreat triggers the mandatory choice from origin field")
	ck(not rescue._choose_enter_target(right),"rescue cannot affect the other field")
	ck(rescue._choose_enter_target(left2) and rescue._combat_board.has(ret2) and not rescue._combat_board.has(left2),"chosen ally moves to the first empty reserve slot")
	ck(rescue._combat_board[ret2].live.exhausted and rescue._combat_board[ret2].damage == 1 and rescue._combat_board.has(left3),"rescue preserves readiness and marked damage and moves only one")
	ck(is_equal_approx(rescue._slots[ret2].rotation_degrees,12.0) and rescue._slots[left2].rotation_degrees == 0.0 and rescue._slots[ret2].self_modulate != Color.WHITE, "exhausted card is tilted and muted, empty slot upright")
	ck(is_equal_approx(float(rescue._slots[ret2].card_definition.board_art_brightness), 1.0), "exhaustion alone keeps the original portrait brightness")
	await pause_entry(rescue)
	rescue.queue_free()
	await process_frame
	var ready_rescue := board()
	place(ready_rescue,"mergulhadora_da_corda_azul",left)
	place(ready_rescue,"lucien",left2,3)
	ck(ready_rescue._move_unit(left,ret) and ready_rescue._combat_board.has(ret2), "moves a ready ally by effect")
	ck(not ready_rescue._combat_board[ret2].live.get("exhausted",false) and ready_rescue._slots[ret2].rotation_degrees == 0.0, "effect leaves a ready ally ready and upright")
	await pause_entry(ready_rescue)
	ck(ready_rescue._move_unit(ret2,right), "ready rescued ally can move normally to the other field that turn")
	await pause_entry(ready_rescue)
	place(ready_rescue,"lucien",left2,3,{"summoning_sick":true})
	ck(ready_rescue._slots[left2].rotation_degrees == 0.0 and ready_rescue._slots[left2].self_modulate != Color.WHITE, "summoning sickness dims without tilt")
	ck(is_equal_approx(float(ready_rescue._slots[left2].card_definition.board_art_brightness), 0.65), "sickness darkens the portrait another 35 percent")
	await ready_rescue.end_turn()
	await ready_rescue.end_turn()
	ck(is_equal_approx(float(ready_rescue._slots[left2].card_definition.board_art_brightness), 1.0), "portrait brightness returns when summoning sickness ends")
	ck(ready_rescue._slots[right].rotation_degrees == 0.0 and ready_rescue._slots[right].self_modulate == Color.WHITE, "next own turn resets tilt and tint")
	ready_rescue.queue_free()
	await process_frame
	var shield := board(["bola_de_fogo"])
	place(shield,"istrava_voz_do_pacto",ret)
	place(shield,"lucien",left2,3)
	place(shield,"lucien",left3)
	place(shield,"lucien",right)
	ck(shield._combat_board[ret].live.shield,"Istrava keeps innate Escudo")
	ck(shield._move_unit(ret,left) and not shield._pending_enter_target.is_empty(),"Istrava advance opens ally choice")
	ck(not shield._choose_enter_target(left) and not shield._choose_enter_target(right),"no self or remote shield")
	ck(shield._choose_enter_target(left2) and shield._combat_board[left2].live.shield and "escudo" in shield._slots[left2]._medals.card_data.keywords,"target receives visible Escudo")
	await pause_entry(shield)
	shield._priority.reset(1)
	shield._opening._players[1].hand = ["bola_de_fogo"]
	shield._filled[1] = 4 # Bola de Fogo (2) plus Lucien Repulsao (2).
	ck(shield._play_local_card(1,0,left2),"enemy spell strikes protected ally")
	await pause_entry(shield)
	ck(not shield._combat_board[left2].live.shield and shield._combat_board[left2].damage == 0, "Escudo absorbs hostile damage")
	shield.queue_free()
	await process_frame
	quit(failures)
