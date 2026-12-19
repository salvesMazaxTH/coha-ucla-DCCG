extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Standard := preload("res://data/ucla35/prebuilts.json")
const Formation := preload("res://data/ucla35/formation_prebuilts.json")
const Damage := preload("res://scripts/ucla35/formation_damage.gd")
const Text := preload("res://scripts/ucla35/format_card_text.gd")
const FIRE := "bola_de_fogo"
const RESERVE := Vector3i(0,3,0)
const ENEMY_RESERVE := Vector3i(1,3,0)
const FIELD := Vector3i(0,0,0)
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func drag(board: Control, source: Vector3i, target: Vector3i, valid := true) -> void:
	var begin: Control = board._slots[source]
	var end: Control = board._slots[target]
	var from: Vector2 = begin.get_global_transform_with_canvas() * (begin.size * 0.5)
	var to: Vector2 = end.get_global_transform_with_canvas() * (end.size * 0.5)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = from
	board._input(press)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = to
	board._input(motion)
	ck(is_instance_valid(board._board_move_ghost),"mouse drag shows the moving card")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = to
	board._input(release)
	ck(not is_instance_valid(board._board_move_ghost) and board._combat_board.has(target if valid else source),"drop obeys existing legal movement and clears preview")

func run() -> void:
	ck(Damage.amount("formation",25,"fight",Damage.COMPUTED) == 25 and Damage.amount("formation",3,"pira_mundo",Damage.FLAT) == 4 and Damage.amount("standard",3,"pira_mundo",Damage.FLAT) == 3,"Formation increases only fixed numbers")
	ck("3 de dano" in Text.rules_text(CardDB.card(FIRE).merged({"id":FIRE},true),"formation"),"Formation rules show the actual 3 damage")
	ck("4 de dano" in Text.rules_text(CardDB.card("pira_mundo").merged({"id":"pira_mundo"},true),"formation"),"Pira-Mundo rules show increased field damage")
	for mode in ["standard","formation"]:
		var b := Board.instantiate()
		root.add_child(b)
		var deck: Dictionary = Formation.data.enxame if mode == "formation" else Standard.data.brasa
		b.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,25,mode)
		b.enable_local_play()
		if mode == "formation":
			b._apply_formation_mulligan(0,false)
		b._field_rotation.active_effects.assign(["","",""])
		b._opening._players[0].hand.assign([FIRE])
		b._filled[0] = 10
		var unit := CardDB.card("lobo_de_tapete")
		b.set_card_at(1,3,0,unit,6,{"summoning_sick":false})
		ck(b._legal_targets(0,0).has(ENEMY_RESERVE),mode + " Fireball can legally aim at the Reserve")
		b._resolve_local_card({"id":FIRE,"seat":0,"target":ENEMY_RESERVE})
		ck(b._combat_board[ENEMY_RESERVE].damage == (3 if mode == "formation" else 2),mode + " actual spell applies the exact expected damage")
		if mode == "standard":
			b._opening._players[0].hand.clear()
			b.set_card_at(0,3,0,unit,2,{"summoning_sick":false})
			drag(b,RESERVE,FIELD)
			await create_timer(0.22).timeout
			b._combat_board[FIELD].live.erase("exhausted")
			drag(b,FIELD,RESERVE)
		var jeff := CardDB.card("jeff")
		var reserve := Vector3i(0,3,1)
		var field := Vector3i(0,1,0)
		b.set_card_at(0,3,1,jeff,6,{"summoning_sick":false})
		ck(not b._local_move_targets(reserve).is_empty(),mode + " Jeff can leave the reserve for his first field")
		b.set_card_at(0,1,0,jeff,6,{"summoning_sick":false})
		ck(b._local_move_targets(field).is_empty() == (mode == "formation"),mode + " anchoring is formation-only")
		var mods := preload("res://scripts/ucla35/dominance_rules.gd")
		var retreat := Vector3i(0,3,4)
		ck(mods.move_by_effect(b._combat_board,field,retreat),mode + " Jeff can still be moved by an effect")
		ck(b._local_move_targets(retreat).is_empty() == (mode == "formation"),mode + " movement lock persists after forced retreat")
		ck(preload("res://scripts/ucla35/opening_match.gd").copy_limit("jeff",mode) == 1,mode + " exact Jeff deck copy limit")
		b._combat_board.erase(reserve)
		b._combat_board.erase(retreat)
		b.set_card_at(0,1,0,jeff,1,{"summoning_sick":false})
		b._opening._players[0].deck.assign(["lobo_de_tapete"])
		b._mill_local_deck(0,1)
		ck(b._combat_board[field].power == (1 if mode == "formation" else 0),mode + " Jeff's Power counts own milled creature only in Formation")
		b._opening._players[1].deck.assign(["lobo_de_tapete"])
		b._mill_local_deck(1,1)
		ck(b._combat_board[field].power == (1 if mode == "formation" else 0),mode + " Jeff ignores enemy mill")
		if mode == "formation":
			b._opening._players[0].hand.assign(["lobo_de_tapete",FIRE,FIRE,FIRE,FIRE,FIRE,FIRE,FIRE])
			ck(b._record_formation_discard(0,[0]) and b._combat_board[field].power == 2,"Jeff grows from own actual discard")
			b._remove_grave_entry(0,b._graveyards[0].find("lobo_de_tapete"))
			b._refresh_graveyard(0)
			ck(b._combat_board[field].power == 1,"Jeff shrinks when a creature leaves the cemetery")
		b.queue_free()
		await process_frame
	quit(fails)
