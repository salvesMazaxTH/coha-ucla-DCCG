extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const SOURCE := Vector3i(0, Rules.RESERVE, 0)
const FOOD := Vector3i(0, Rules.RESERVE, 1)
const SPARE := Vector3i(0, Rules.RESERVE, 2)
const TARGET := Vector3i(0, 0, 0)
const ENEMY := Vector3i(1, 0, 0)
const USE := "esther_sacrifice_ready"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func setup(response: Array) -> Control:
	var table := Board.instantiate()
	root.add_child(table)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	table.start_match(a.cards, a.domains, b.cards, b.domains, 0, 22)
	table._opening._players[0].hand = ["esther"]
	table._opening._players[1].hand = response
	table.enable_local_play(true)
	table._accept_hotseat_handoff()
	table._filled = [4, 4]
	table.set_card_at(0, Rules.RESERVE, 1, CardDB.card("sineiro_sem_pressa"), 2)
	table.set_card_at(0, Rules.RESERVE, 2, CardDB.card("cientista_da_morte"), 2)
	table.set_card_at(0, 0, 0, CardDB.card("kaelma_ponta_da_incursao"), 2, {"exhausted":true, "summoning_sick":false})
	table.set_card_at(1, 0, 0, CardDB.card("kaelma_ponta_da_incursao"), 2, {"exhausted":true, "summoning_sick":false})
	table._refresh_local()
	return table

func run() -> void:
	var v := setup([])
	ck(not CardDB.card("esther").get("unreleased", false) and v._can_choose_rush(0,"esther"), "Esther is released and offers paid Rompante")
	ck(v._play_local_card(0, 0, SOURCE, true), "Esther is playable through the normal hand action")
	ck(v._combat_board.has(SOURCE) and v._combat_board[SOURCE].power == 2 and v._filled[0] == 0 and not v._combat_board[SOURCE].live.get("summoning_sick", false), "paying 4 puts a ready 2-Power Esther in Reserve")
	if not v._combat_board.has(SOURCE):
		quit(1)
		return
	await create_timer(1.5).timeout
	v._refresh_local()
	ck(v._slots[SOURCE].ability_glow, "board glow exposes the activated ability")
	ck(v._inspect_slot(SOURCE) and is_instance_valid(v._card_overlay), "inspect opens overlay")
	if not is_instance_valid(v._card_overlay):
		quit(1)
		return
	var button: Button = v._card_overlay.get_node_or_null("ActivateInspectedCreature")
	ck(button != null, "inspect overlay has activation button")
	if button == null:
		quit(1)
		return
	button.pressed.emit()
	ck(not v._choose_enter_target(TARGET) and not v._choose_enter_target(SOURCE), "cannot sacrifice remote ally or Esther herself")
	ck(v._choose_enter_target(FOOD) and not v._choose_enter_target(ENEMY), "second pick restricts readying to allied battlefield creatures")
	ck(v._finish_enter_choice() and v._combat_board.has(FOOD), "cancel after selecting sacrifice costs nothing")
	ck(v._activate_local_ability(0,USE,SOURCE) and v._choose_enter_target(FOOD) and v._choose_enter_target(TARGET), "two board picks complete activation")
	await create_timer(1.5).timeout
	ck(v._catalog_id(v._combat_board.get(FOOD, {}).get("definition", {})) != "sineiro_sem_pressa" and "sineiro_sem_pressa" in v._graveyards[0] and not v._combat_board[TARGET].live.get("exhausted", false), "sacrifice counts as a death and readies chosen ally")
	ck(v._combat_board.keys().any(func(pos): return pos.x == 0 and pos.y == Rules.RESERVE and v._catalog_id(v._combat_board[pos].definition) == "esqueleto_guerreiro"), "sacrifice triggers Scientist")
	v._combat_board[TARGET].live["exhausted"] = true
	ck(v._local_ability_source(0,USE,SOURCE).x < 0, "cannot activate twice in a round")
	v._opening._turn += 2
	ck(v._local_ability_source(0,USE,SOURCE) == SOURCE, "available again next round")
	v.free()

	v = setup(["negacao_de_neraqa"])
	v.set_card_at(0,Rules.RESERVE,0,CardDB.card("esther"),2)
	v._online_authority = true
	ck(not Online.apply_action(v,1,{"a":"activate","ability":USE,"source":[0,Rules.RESERVE,0]}), "authority rejects opponent using Esther")
	ck(Online.apply_action(v,0,{"a":"activate","ability":USE,"source":[0,Rules.RESERVE,0]}) and Online.apply_action(v,0,{"a":"choose","target":[0,Rules.RESERVE,1]}) and Online.apply_action(v,0,{"a":"choose","target":[0,0,0]}), "authority accepts both legitimate online choices")
	ck(v._catalog_id(v._combat_board.get(FOOD, {}).get("definition", {})) != "sineiro_sem_pressa" and v._priority.offered_seat() == 1 and v._combat_board[TARGET].live.get("exhausted", false), "sacrifice paid before opponents respond")
	if not v._priority.stack.is_empty():
		var sid: int = v._priority.stack.back().sid
		ck(Online.apply_action(v,1,{"a":"play","index":0,"target":sid}), "Negação can counter Esther activation")
		ck(v._catalog_id(v._combat_board.get(FOOD, {}).get("definition", {})) != "sineiro_sem_pressa" and v._combat_board[TARGET].live.get("exhausted", false), "counter stops readying without refunding the sacrifice")
	v.free()
	quit(failures)
