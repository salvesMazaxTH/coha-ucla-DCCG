extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Fields := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const COUNTER := "contador_exagerado"
const REAR := Vector3i(0,3,0)
const COPY := Vector3i(0,3,1)
const JEFF := Vector3i(0,0,0)
const LOB := Vector3i(0,0,4)
const NEST := Vector3i(0,2,0)
const WRONG_COST := Vector3i(0,2,1)
const BASILIO := Vector3i(0,1,1)
const ALDREN := Vector3i(0,1,2)
const ALLY := Vector3i(0,1,3)
const ARAUTO := Vector3i(0,3,2)
const ENGINEER := Vector3i(0,3,3)
const OPPONENT := Vector3i(1,0,0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func put(v: Control, id: String, slot: Vector3i) -> void:
	var d := CardDB.card(id)
	v.set_card_at(slot.x, slot.y, slot.z, d, int(d.power), {"summoning_sick":false})

func run() -> void:
	var v := Board.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.brasa
	var deck: Array = d.cards.duplicate()
	deck[0] = COUNTER
	ck(v.start_match(deck,d.domains,d.cards,d.domains,0,72).is_empty(), "Contador is legal in standard deck")
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._field_rotation.active_effects.assign(["",""])
	v._destroyed_printed_power = 7
	var board: Dictionary = v._combat_board
	put(v,"jeff",JEFF)
	put(v,"lobo_de_tapete",LOB)
	put(v,"guardia_dos_ninhos",NEST)
	put(v,"draco_lanca_aerea",WRONG_COST)
	put(v,"lobo_de_tapete",OPPONENT)
	ck(Fields.current_power(board,JEFF) == 7 and Fields.current_power(board,LOB) == 4, "base Constants before Contador")
	v._opening._players[0].hand = [COUNTER]
	v._filled[0] = 5
	ck(v._play_local_card(0,0,REAR) and v._filled[0] == 0, "plays the actual Contador for 5")
	ck(Fields.current_power(board,JEFF) == 14 and Fields.current_power(board,LOB) == 7 and Fields.current_power(board,WRONG_COST) == 2 and Fields.current_power(board,OPPONENT) == 2, "Jeff, Lobo and Ninhos double immediately; cost filter and enemy stay unchanged")
	board[JEFF].power += 1
	board[JEFF].damage = 2
	ck(Fields.current_power(board,JEFF) == 13, "does not double permanent boosts or existing damage")
	while v._animating_entry > 0:
		await process_frame
	put(v,COUNTER,COPY)
	ck(Fields.current_power(board,JEFF) == 13, "two Contadores do not stack")
	put(v,"basilio_regente_das_bandeiras",BASILIO)
	ck(Fields.total_multiplier(board,1,0) == 4 and Fields.total_multiplier(board,1,1) == 1, "Basilio goes from x2 to x4 for the owner")
	put(v,"aldren_bastiao_dos_vivos",ALDREN)
	put(v,"sineiro_sem_pressa",ALLY)
	ck(Rules.deal_effect_damage(board,ALLY,1).target == ALDREN and Rules.deal_effect_damage(board,ALLY,1).target == ALDREN and Rules.deal_effect_damage(board,ALLY,1).target == ALLY, "Aldren redirects exactly two valid hits")
	put(v,"arauto_repeteco",ARAUTO)
	put(v,"engenheiro_louco",ENGINEER)
	v._opening._players[0].hand = []
	v._opening._players[1].hand = []
	var engineer := CardDB.card("engenheiro_louco")
	v._queue_on_enter("engenheiro_louco",ENGINEER,engineer.ucla35_on_enter)
	ck(v._local_hand(0).size() == 2 and v._local_hand(1).size() == 2, "Arauto still resolves Ao Entrar exactly twice with active Contador")
	board[COPY].live.constant_suppressed = true
	ck(v._return_local_unit(REAR,"hand") and Fields.current_power(board,JEFF) == 6 and Fields.current_power(board,LOB) == 4 and Fields.total_multiplier(board,1,0) == 2, "losing the last active Contador restores values immediately")
	v.free()
	quit(failures)
