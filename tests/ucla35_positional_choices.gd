extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func board(hand: Array, seat := 0) -> Control:
	var v := Board.instantiate()
	root.add_child(v)
	v.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,seat,29)
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v._show_opening(v._opening.snapshot())
	v.enable_local_play()
	v._filled[0]=8
	return v
func run() -> void:
	var raia := CardDB.card("raia_do_contrafluxo")
	var rhino := CardDB.card("rinoceronte_quebra_ponte")
	var dummy := CardDB.card("sineiro_sem_pressa")
	ck(raia.cost==3 and raia.power==2 and rhino.cost==5 and rhino.power==4, "positional card data")
	var a := board(["bola_de_fogo"],1)
	a.set_card_at(0,0,2,raia,2)
	a.set_card_at(1,0,2,dummy,3)
	a.set_card_at(1,0,1,dummy,2)
	a.set_card_at(1,1,2,dummy,3)
	a._priority.request_combat()
	var opposite := Vector3i(1,0,2)
	var elsewhere := Vector3i(1,1,2)
	ck(a._play_local_card(0,0,elsewhere), "fast spell in opponent end window")
	ck(a._combat_board[opposite].power==2 and a._combat_board[opposite].damage==0 and a._combat_board[Vector3i(1,0,1)].power==2 and a._combat_board[elsewhere].damage==2,"Raia weakens only opposite creature independently of spell target")
	a._queue_reactive_spell_cast(0)
	ck(a._combat_board[opposite].power==2 and a._priority.stack.is_empty(),"second quick cast cannot trigger again")
	var after: Dictionary = Rules.settle(a._combat_board,[0,0],8)
	ck(after.board[opposite].power==3 and not after.board[Vector3i(0,0,2)].live.has("spell_cast_trigger_used"),"Raia modifier and trigger lock clear after checking")
	a.queue_free()
	await process_frame
	var b := board(["bola_de_fogo"])
	b.set_card_at(0,0,2,raia,2)
	b.set_card_at(1,0,2,dummy,3)
	b.set_card_at(1,1,2,dummy,3)
	ck(b._play_local_card(0,0,elsewhere) and b._combat_board[opposite].power==3, "own-turn spell does not trigger Raia")
	b.queue_free()
	await process_frame
	var c := board([])
	var center := Vector3i(0,0,2)
	var retreat := Vector3i(1,3,0)
	c.set_card_at(0,0,0,rhino,4,{"summoning_sick":false})
	c.set_card_at(1,0,0,dummy,3)
	ck(not c._activate_local_ability(0,"push_opposite"),"Rinoceronte is inactive off center")
	c.set_card_at(0,0,0,{},0)
	c.set_card_at(0,0,2,rhino,4,{"summoning_sick":false})
	c.set_card_at(1,0,2,dummy,2,{"summoning_sick":false,"damage":1})
	c._refresh_local()
	c._inspect_slot(center)
	var push: Button = c._card_overlay.find_child("ActivateInspectedCreature",true,false)
	ck(is_instance_valid(push) and push.text=="Ativar (2)" and c._local_ability_source(0,"push_opposite")==center,"center unit with a legal opposite shows action in its overlay")
	if is_instance_valid(push):
		push.pressed.emit()
	ck(c._filled[0]==6 and c._combat_board[center].live.exhausted and not c._combat_board.has(opposite),"button pays 2, exhausts Rinoceronte, and clears enemy square")
	ck(c._combat_board.has(retreat) and not c._combat_board[retreat].live.get("exhausted",false) and c._combat_board[retreat].damage==1 and c._combat_board.has(Vector3i(1,0,0)),"opposite retreats only, keeps damage and readiness")
	while c._animating_entry>0:
		await process_frame
	for col in 5:
		c.set_card_at(1,3,col,dummy,2)
	c._combat_board[center].live.erase("exhausted")
	c.set_card_at(1,0,2,dummy,3)
	ck(not c._activate_local_ability(0,"push_opposite") and c._filled[0]==6, "cannot activate against full enemy Reserve")
	c.queue_free()
	await process_frame
	quit(failures)
