extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Builder := preload("res://scripts/ucla35/local_deck_builder.gd")
const GUARD := "guardiao_do_piso_encerado"
const CRUSADER := "cruzada_pe_de_chumbo"
const SISTER := "irma_gaze_limpa"
const NERITHIA := "nerithia"
var errors := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	errors += int(not ok)
func board(hand: Array) -> Control:
	var v := Board.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.farol
	v.start_match(d.cards,d.domains,d.cards,d.domains,0,4)
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._field_rotation.active_effects.assign(["",""])
	v._filled[0] = 10
	return v
func run() -> void:
	for id in [GUARD,CRUSADER,SISTER,NERITHIA]:
		var d := CardDB.card(id)
		ck(Builder.is_playable(id) and CardDB.essences_of(d) == ["devocao"] and ResourceLoader.exists("res://assets/portraits/"+d.art), id+" is draftable in Devoção with imported art")
	var tags := preload("res://scripts/ucla35/visual/card_ability_tags.gd").printed_triggers(CardDB.card(GUARD))
	ck(tags == ["No Início do Seu Turno"], "native card face recognizes the new opening trigger")
	var v := board([])
	v.set_card_at(0,0,0,CardDB.card(GUARD),2)
	v.set_card_at(0,1,0,CardDB.card(GUARD),2,{"poison":1})
	v.set_card_at(0,3,0,CardDB.card(GUARD),2)
	v._begin_local_turn()
	ck(v._combat_board[Vector3i(0,0,0)].power == 3 and v._combat_board[Vector3i(0,1,0)].power == 2 and v._combat_board[Vector3i(0,3,0)].power == 2,"Guardião grows only in a field without damage or status")
	ck(not v._combat_board[Vector3i(0,0,0)].live.has("temporary_power"),"Guardião keeps the gained Power permanently")
	v.free()
	v = board([SISTER])
	var local_ally := Vector3i(0,3,1)
	var distant := Vector3i(0,0,0)
	v.set_card_at(0,3,1,CardDB.card(GUARD),5,{"poison":2,"bleeding":1,"poison_move_lock":true})
	v.set_card_at(0,0,0,CardDB.card(GUARD),5,{"poison":1})
	ck(v._play_local_card(0,0,Vector3i(0,3,0)),"Irmã Gaze-Limpa's real entry resolves")
	ck(not v._combat_board[local_ally].live.has("poison") and not v._combat_board[local_ally].live.has("bleeding") and not v._combat_board[local_ally].live.has("poison_move_lock") and v._combat_board[distant].live.has("poison"),"cleansing removes both markers and movement lock only in her zone")
	v.free()
	v = board([])
	var start := Vector3i(0,3,0)
	var destination := Vector3i(0,0,1)
	v.set_card_at(0,3,0,CardDB.card(NERITHIA),4,{"summoning_sick":false})
	v.set_card_at(0,0,0,CardDB.card(CRUSADER),7)
	v.set_card_at(0,1,0,CardDB.card(CRUSADER),10)
	v.set_card_at(1,0,0,CardDB.card(CRUSADER),11)
	ck(v._move_unit(start,destination),"Nerithia moves through the actual battlefield action")
	ck(v._combat_board[destination].power == 7 and v._combat_board[destination].live.temporary_power == 3,"she copies only the strongest local ally until the check")
	var before: Dictionary = v._combat_board.duplicate()
	v._destroy_from_local_effect(1,destination)
	v._record_combat_deaths(before,v._combat_board)
	ck(NERITHIA in v._local_hand(0) and NERITHIA not in v._graveyards[0],"destroyed Nerithia returns from Cemetery to her owner's hand")
	v.free()
	quit(errors)
