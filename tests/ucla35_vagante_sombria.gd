extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const ID := "a_vagante_sombria"
const ALLY := "kaelma_ponta_da_incursao"
const RES := Vector3i(0,Rules.RESERVE,0)
const A := Vector3i(0,0,0)
const B := Vector3i(1,0,0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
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
	v._opening._players[0].hand = [ID,ALLY]
	v._opening._players[0].deck = [ALLY]
	v._opening._players[1].hand = []
	v._filled = [7,7]
	v._field_rotation.active_effects.assign(["",""])
	var definition := CardDB.card(ID)
	var fighter := CardDB.card(ALLY)
	ck(Opening.is_playable(ID) and int(definition.cost) == 9 and int(definition.power) == 4 and "mobilidade" in definition.keywords and "indestrutivel" in definition.keywords,"released 9-cost 4-Power Vagante with both keywords")
	v._mill_local_deck(0,1)
	v._opening.remove_from_hand(0,1)
	v._graveyards[0].append(ALLY)
	v._graveyards[0].append("bola_de_fogo")
	ck(v._effective_card_cost(0,ID) == 9,"mill, cards discarded from hand, and spells in discard do not discount")
	v.set_card_at(1,0,0,fighter,5)
	ck(v._sacrifice_at(1,B) and v._effective_card_cost(0,ID) == 9 and v._effective_card_cost(1,ID) == 8,"enemy destruction only counts for the enemy")
	v.set_card_at(0,0,0,fighter,2)
	ck(v._return_local_unit(A,"deck_top") and v._effective_card_cost(0,ID) == 9,"bounce to deck does not count")
	v.set_card_at(0,0,0,fighter,2)
	ck(v._sacrifice_at(0,A) and v._effective_card_cost(0,ID) == 8,"allied sacrifice counts")
	v.set_card_at(0,0,0,fighter,2)
	v.set_card_at(1,0,0,fighter,5)
	v._resolve_local_fight(A,B)
	v._refresh_local()
	ck(v._effective_card_cost(0,ID) == 7 and v._hand_view._cost_overrides.get(ID) == 7,"allied lethal fight counts and updates the hand price")
	ck(Online.snapshot(v,1).allies_destroyed == [1,2],"online counters are in viewer-relative order")
	ck(Online.apply_action(v,0,{"a":"play","index":0,"target":[0,Rules.RESERVE,0]}) and v._filled[0] == 0,"authority charges exactly the discounted price")
	if v._combat_board.has(RES):
		var hit: Dictionary = v._deal_local_effect_damage(1,RES,10,false,true)
		ck(hit.damage == 0 and v._combat_board.has(RES),"Indestrutivel prevents even duel damage")
		v._destroy_from_local_effect(1,RES,true)
		ck(v._combat_board.has(RES),"Indestrutivel prevents direct destruction")
		ck(v._sacrifice_at(0,RES) and v._effective_card_cost(0,ID) == 6,"sacrifice is still possible and counts")
	for unused in 10:
		v.set_card_at(0,0,0,fighter,2)
		v._sacrifice_at(0,A)
	ck(v._effective_card_cost(0,ID) == 0,"many allied destructions cannot reduce cost below zero")
	v.free()
	quit(failures)
