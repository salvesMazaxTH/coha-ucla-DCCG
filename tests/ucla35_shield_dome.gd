extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func has_dome(table, slot: Vector3i) -> bool:
	var dome: ColorRect = table._slots[slot]._shield_dome
	return is_instance_valid(dome) and dome.visible
func run() -> void:
	var table := Stage.instantiate()
	root.add_child(table)
	var deck: Dictionary = Decks.data.farol
	table.start_match(deck.cards, deck.domains, deck.cards, deck.domains, 0, 22)
	table._opening._players[0].hand = ["espirito_da_mare", "bola_de_fogo", "bola_de_fogo"]
	table._opening._players[1].hand = []
	table.enable_local_play(true)
	table._filled[0] = 8
	var reserve := Vector3i(0,Rules.RESERVE,0)
	var ally := Vector3i(0,0,0)
	var enemy := Vector3i(1,0,0)
	ck(table._play_local_card(0,0,reserve) and has_dome(table,reserve), "innate Escudo gets the original dome on real entry into Retaguarda")
	if has_dome(table,reserve):
		var dome: ColorRect = table._slots[reserve]._shield_dome
		var mat := dome.material as ShaderMaterial
		ck(mat.shader.resource_path.ends_with("/shield_dome.gdshader") and mat.get_shader_parameter("plain_on") == 1.0 and mat.get_shader_parameter("spell_on") == 0.0 and mat.get_shader_parameter("supreme_on") == 0.0, "uses exact cyan shield shader, no legacy magic or supreme tint")
		ck(dome.mouse_filter == Control.MOUSE_FILTER_IGNORE and dome.position.x < 0 and dome.position.y < 0, "dome overhangs the face without blocking clicks")
	while table._animating_entry > 0:
		await process_frame
	table._combat_board[reserve].live.erase("summoning_sick")
	ck(table._move_unit(reserve,ally) and not has_dome(table,reserve) and has_dome(table,ally), "dome follows shielded movement into the battlefield")
	while table._animating_entry > 0:
		await process_frame
	table.set_card_at(1,0,0,CardDB.card("sineiro_sem_pressa"),3,{"shield":true})
	ck(has_dome(table,enemy), "granted shield gets a dome on a creature without innate Shield")
	ck(table._play_local_card(0,0,enemy) and not has_dome(table,enemy) and table._combat_board[enemy].damage == 0, "hostile spell spends shield and removes dome immediately")
	while table._animating_entry > 0:
		await process_frame
	ck(table._play_local_card(0,0,ally) and not table._combat_board.has(ally) and not has_dome(table,ally), "vacated slot does not retain dome")
	table.set_card_at(0,0,0,CardDB.card("sineiro_sem_pressa"),2)
	ck(not has_dome(table,ally), "slot reused by unshielded card remains clean")
	quit(failures)
