extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const IVRAN := "ivran_memoria_dos_caminhos"
const HERE := Vector3i(0,0,0)
const AWAY := Vector3i(0,1,0)
const REAR := Vector3i(0,Rules.RESERVE,0)
const ENEMY_REAR := Vector3i(1,Rules.RESERVE,0)
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func fixture() -> Control:
	var v = Stage.instantiate()
	root.add_child(v)
	var deck: Dictionary = Decks.data.farol
	v.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,18)
	(v._opening._players[0] as Dictionary).hand = []
	(v._opening._players[1] as Dictionary).hand = []
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._field_rotation.active_effects[0] = ""
	v._field_rotation.active_effects[1] = ""
	v._filled[0] = 10
	return v
func plant(v: Control, key: Vector3i, id: String, power: int, live := {}) -> void:
	v.set_card_at(key.x,key.y,key.z,CardDB.card(id),power,live)
func wait_entry(v: Control) -> void:
	for i in range(20):
		if v._animating_entry == 0:
			return
		await create_timer(0.05).timeout
func run() -> void:
	var v := fixture()
	var data := CardDB.card(IVRAN)
	ck(data.rarity=="mythic" and data.essence=="neutra" and data.cost==6 and data.power==4, "released as neutral mythic with printed Power four")
	plant(v,REAR,IVRAN,4,{"summoning_sick":false})
	plant(v,Vector3i(0,0,1),"oghrush_vermelha",2)
	plant(v,Vector3i(0,0,2),"sarga_quebra_porticos",3)
	plant(v,Vector3i(1,0,2),"oghrush_vermelha",2)
	plant(v,AWAY,"oghrush_vermelha",2)
	plant(v,Vector3i(0,Rules.RESERVE,1),"ilva_irma_dos_tigres",1)
	plant(v,ENEMY_REAR,"sineiro_sem_pressa",4)
	ck(v._move_unit(REAR,HERE), "Ívran can advance from reserve to battlefield")
	ck(v._combat_board[ENEMY_REAR].damage==1, "only one local allied Oghrush repeats")
	ck(v._combat_board[Vector3i(1,0,2)].damage==0 and v._combat_board[Vector3i(0,Rules.RESERVE,1)].damage==0, "enemy and away allies are ignored; Sarga's direct-play condition is not faked")
	await wait_entry(v)
	v._combat_board[HERE].live["exhausted"] = false
	ck(v._move_unit(HERE,REAR), "Ívran can retreat normally")
	var tigers := 0
	for slot: Vector3i in v._battlefield_units():
		if v._catalog_id(v._combat_board[slot].definition) == "tigre_do_capim_alto":
			tigers += 1
	ck(tigers==1 and v._combat_board[ENEMY_REAR].damage==1, "retreat echoes Ilva in own reserve, not the former battlefield")
	v.free()
	v=fixture()
	plant(v,REAR,IVRAN,4,{"summoning_sick":false})
	plant(v,Vector3i(0,0,1),"oghrush_vermelha",2)
	plant(v,Vector3i(0,Rules.RESERVE,1),"arauto_repeteco",3)
	plant(v,ENEMY_REAR,"sineiro_sem_pressa",5)
	ck(v._move_unit(REAR,HERE) and v._combat_board[ENEMY_REAR].damage==2, "Arauto doubles the replayed Ao Entrar without duplicating Ívran's movement")
	v.free()
	v=fixture()
	plant(v,REAR,IVRAN,4,{"summoning_sick":false})
	plant(v,Vector3i(0,0,1),"oghrush_vermelha",2)
	plant(v,ENEMY_REAR,"sineiro_sem_pressa",5)
	plant(v,Vector3i(1,Rules.RESERVE,1),"acolito_do_canto_baixo",2)
	ck(v._move_unit(REAR,HERE) and v._pending_enter_target.has("enter_action") and v._slots[ENEMY_REAR].highlighted, "replayed ETB highlights the fresh human targeting choice")
	ck(v._choose_enter_target(ENEMY_REAR) and v._combat_board[ENEMY_REAR].damage==1, "selected replay resolves through the stack")
	v.free()
	quit(failures)
