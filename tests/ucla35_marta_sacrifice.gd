extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const MARTA := "dona_marta_a_morte"
const USE := "marta_sacrifice_power"
const SOURCE := Vector3i(0,0,0)
const ALLY := Vector3i(0,0,1)
const REMOTE := Vector3i(0,1,0)
const ENEMY := Vector3i(1,0,1)
var errors := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	errors += int(not ok)
func setup(hand: Array) -> Control:
	var table := Board.instantiate()
	root.add_child(table)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	table.start_match(a.cards,a.domains,b.cards,b.domains,0,22)
	table._opening._players[0].hand = []
	table._opening._players[1].hand = hand
	table.enable_local_play(true)
	table._accept_hotseat_handoff()
	table._filled = [0,5]
	table.set_card_at(0,0,0,CardDB.card(MARTA),3,{"summoning_sick":true})
	table.set_card_at(0,0,1,CardDB.card("sineiro_sem_pressa"),2,{"shield":true})
	table.set_card_at(0,1,0,CardDB.card("sineiro_sem_pressa"),2)
	table.set_card_at(1,0,1,CardDB.card("sineiro_sem_pressa"),2)
	table._refresh_local()
	return table
func run() -> void:
	var v := setup([])
	v.set_card_at(0,2,0,CardDB.card("cientista_da_morte"),2)
	ck(v._slots[SOURCE].ability_glow, "Marta is usable even with no Momentum or when just placed")
	v._inspect_slot(SOURCE)
	v._card_overlay.get_node("ActivateInspectedCreature").pressed.emit()
	ck(v._picking_marta_sacrifice() and v._slots[ALLY].highlighted and not v._slots[REMOTE].highlighted and not v._slots[ENEMY].highlighted and not v._slots[SOURCE].highlighted, "only other allies in Marta's current zone are offered")
	ck(not v._choose_enter_target(REMOTE) and not v._choose_enter_target(ENEMY) and not v._choose_enter_target(SOURCE), "chooser rejects opposing, remote and self targets")
	ck(v._finish_enter_choice() and v._combat_board.has(ALLY) and v._combat_board[SOURCE].power == 3, "cancel spends and changes nothing")
	v._inspect_slot(SOURCE)
	v._card_overlay.get_node("ActivateInspectedCreature").pressed.emit()
	ck(v._choose_enter_target(ALLY), "payment works through the control used by board clicks")
	ck(not v._combat_board.has(ALLY) and "sineiro_sem_pressa" in v._graveyards[0] and v._combat_board[SOURCE].power == 4 and v._filled[0] == 0 and not v._combat_board[SOURCE].live.get("exhausted", false), "sacrifice ignores the ally's Shield; permanent buff costs no Momentum or exhaustion")
	ck(v._local_ability_source(0,USE).x < 0, "Marta cannot use another ally in a neighboring zone")
	ck(v._combat_board.keys().any(func(pos): return pos.x == 0 and pos.y == 2 and v._combat_board[pos].definition.get("_ucla35_id","") == "esqueleto_guerreiro"), "Marta sacrifice triggers Scientist outside her zone")
	v.free()
	v = setup(["negacao_de_neraqa"])
	v._online_authority = true
	ck(not Online.apply_action(v,1,{"a":"activate","ability":USE,"source":[0,0,0]}), "server disallows off-turn opponent activation")
	ck(Online.apply_action(v,0,{"a":"activate","ability":USE,"source":[0,0,0]}), "server accepts Marta's online request")
	ck(not Online.apply_action(v,0,{"a":"choose","target":[0,1,0]}) and Online.apply_action(v,0,{"a":"choose","target":[0,0,1]}), "server validates phase and same-zone sacrifice")
	ck(not v._combat_board.has(ALLY) and v._combat_board[SOURCE].power == 3 and v._priority.offered_seat() == 1, "sacrifice is paid before the opponent can respond")
	var sid: int = v._priority.stack.back().sid
	ck(Online.apply_action(v,1,{"a":"play","index":0,"target":sid}), "opponent can annul the actual activated ability")
	ck(v._combat_board[SOURCE].power == 3 and not v._combat_board.has(ALLY), "annulment prevents growth without refunding the sacrifice")
	v.free()
	quit(errors)
