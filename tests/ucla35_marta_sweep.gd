extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const KEY := "dona_marta_a_morte"
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func run() -> void:
	var v := Board.instantiate()
	root.add_child(v)
	var deck: Dictionary = Decks.data.farol
	v.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,18)
	v._opening._players[0].hand = [KEY]
	v._opening._players[1].hand = []
	v.enable_local_play(true)
	v._filled[0] = 5
	var cheap := CardDB.card("sineiro_sem_pressa")
	var one := CardDB.card("batedor_das_cinzas")
	var expensive := CardDB.card("querubina_guarda_chuva")
	var zero := cheap.duplicate()
	zero.cost = 0
	var killed: Array[Vector3i] = [Vector3i(0,0,0),Vector3i(1,0,0),Vector3i(0,1,0),Vector3i(1,1,0),Vector3i(0,2,0),Vector3i(1,2,0)]
	for pos in killed:
		v.set_card_at(pos.x,pos.y,pos.z, cheap if pos.x == 1 else one, 2, {"shield":pos == Vector3i(0,2,0)})
	var ward := Vector3i(1,2,1)
	var high := Vector3i(0,1,1)
	var free := Vector3i(1,1,1)
	var rear := Vector3i(1,Rules.RESERVE,0)
	var landing := Vector3i(0,Rules.RESERVE,0)
	v.set_card_at(ward.x,ward.y,ward.z,cheap,2,{"shield":true})
	v.set_card_at(high.x,high.y,high.z,expensive,2)
	v.set_card_at(free.x,free.y,free.z,zero,2)
	v.set_card_at(rear.x,rear.y,rear.z,cheap,2)
	var marta := CardDB.card(KEY)
	ck(marta.power == 3 and marta.cost == 5 and marta.rarity == "mythic" and LocalDeckBuilder35Check(KEY), "Marta is the adapted legal Mythic")
	ck(v._play_local_card(0,0,landing), "Marta resolves as an actual Ao Entrar")
	ck(killed.all(func(pos): return not v._combat_board.has(pos)), "costs 1 and 2 on both sides removed in every battlefield, including center")
	ck(v._combat_board.has(high) and v._combat_board.has(free) and v._combat_board.has(rear) and v._combat_board.has(landing), "cost 0, cost 3+, and both Retaguardas unaffected")
	ck(v._combat_board.has(ward) and not v._combat_board[ward].live.shield, "hostile Escudo still protects; friendly shield does not")
	ck(v._graveyards[0].size() == 3 and v._graveyards[1].size() == 3, "simultaneous sweep records each death once")
	quit(failures)
func LocalDeckBuilder35Check(id: String) -> bool:
	return load("res://scripts/ucla35/local_deck_builder.gd").is_playable(id)
