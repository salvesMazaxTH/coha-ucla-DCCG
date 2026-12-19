extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const ID := "o_espiritomante"
const ALLY := "kaelma_ponta_da_incursao"
const EXACT := "nesra_ladra_de_juramentos"
const LARGE := "maressa_regente_do_brado"
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func run() -> void:
	var v := Board.instantiate()
	root.add_child(v)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	v.start_match(a.cards,a.domains,b.cards,b.domains,0,33)
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._field_rotation.active_effects.assign(["",""])
	v._opening._players[0].hand = [ID, ID]
	v._opening._players[0].deck = [ALLY]
	v._opening._players[1].hand = []
	v._filled = [10,10]
	v._max_orbs = [10,10]
	var d := CardDB.card(ID)
	check(Opening.is_playable(ID) and int(d.cost) == 4 and int(d.power) == 3,"released 4-cost 3-Power Espiritomante")
	v.set_card_at(0,0,0,CardDB.card(EXACT),2)
	check(int(CardDB.card(EXACT).cost) == 4 and v._sacrifice_at(0,Vector3i(0,0,0)),"actual allied sacrifice creates exact-cost candidate")
	v._mill_local_deck(0,1)
	v._graveyards[0].append(EXACT)
	v._graveyards[0].append("bola_de_fogo")
	v.set_card_at(0,0,0,CardDB.card(LARGE),3)
	v._sacrifice_at(0,Vector3i(0,0,0))
	v.set_card_at(1,0,0,CardDB.card(ALLY),2)
	v._sacrifice_at(1,Vector3i(1,0,0))
	check(Online.apply_action(v,0,{"a":"play","index":0,"target":[0,Rules.RESERVE,0]}),"authoritative play accepts Espiritomante")
	var revived := Vector3i(0,Rules.RESERVE,1)
	check(v._combat_board.has(revived) and v._catalog_id(v._combat_board[revived].definition) == EXACT,"only actual allied destruction at printed cost 4 returns to reserve")
	check(v._graveyards[0] == [ALLY, EXACT, "bola_de_fogo", LARGE] and v._graveyards[1] == [ALLY],"milled and discarded copies, spells, large creatures and enemy dead stay put")
	v._resolve_enter_effect({"enter_action":"revive_random_destroyed_ally", "source":Vector3i(0,Rules.RESERVE,0), "amount":4, "id":ID})
	check(not v._combat_board.has(Vector3i(0,Rules.RESERVE,2)),"already revived creature cannot be revived again from same death")
	v.free()
	quit(failures)
