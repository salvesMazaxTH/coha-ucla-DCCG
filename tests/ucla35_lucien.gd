extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const ID := "lucien"
const RESERVE := Vector3i(0,Rules.RESERVE,0)
const OTHER := Vector3i(1,1,0)
const A := Vector3i(1,0,0)
const B := Vector3i(1,0,1)
const C := Vector3i(1,0,2)
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func run() -> void:
	var v := Board.instantiate()
	root.add_child(v)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	v.start_match(a.cards,a.domains,b.cards,b.domains,0,22)
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._field_rotation.active_effects.assign(["",""])
	v._filled = [4,4]
	v._opening._players[0].hand = [ID]
	v._opening._players[1].hand = []
	v._online_authority = true
	var own: Dictionary = CardDB.card(ID)
	var enemy: Dictionary = CardDB.card("kaelma_ponta_da_incursao")
	for slot: Vector3i in [B,C,OTHER]:
		v.set_card_at(slot.x,slot.y,slot.z,enemy,5)
	v.set_card_at(A.x,A.y,A.z,own,5)
	ck(own.rarity == "champion" and own.essence == "devocao" and int(own.power) == 2 and int(own.cost) == 4 and not own.get("unreleased", false),"catalog releases 4-cost 2-Power Devocao Champion")
	ck(Online.apply_action(v,0,{"a":"play","index":0,"target":[0,Rules.RESERVE,0]}),"play Lucien via official hand action")
	ck(v._combat_board.has(RESERVE) and v._combat_board[RESERVE].power == 2 and v._repulsion_tax(1,RESERVE) == 2,"enters with Power 2 and Repulsion 2")
	ck(Online.snapshot(v,0).pending.get("enter_action") == "random_damage_in_chosen_field","online state carries field choice")
	ck(Online.apply_action(v,0,{"a":"choose","target":[1,0,0]}) and v._filled[0] == 0,"field choice does not pay occupant Repulsion")
	var damage: Array = [v._combat_board[A].damage,v._combat_board[B].damage,v._combat_board[C].damage]
	damage.sort()
	ck(damage == [0,2,2] and v._combat_board[OTHER].damage == 0,"deals 2 to two distinct enemies only in chosen field")
	v._priority.active = 1
	v._begin_local_turn()
	ck(v._combat_board[RESERVE].power == 2,"does not grow in Reserve")
	var field := Vector3i(0,0,0)
	ck(Rules.move_by_effect(v._combat_board,RESERVE,field,[]),"moves to a contested battlefield")
	v._priority.active = 0
	v._begin_local_turn()
	ck(v._combat_board[field].power == 2,"does not grow on own turn")
	v._priority.active = 1
	v._begin_local_turn()
	ck(v._combat_board[field].power == 3,"grows at start of opposing turn in a contested field")
	var vacant := Vector3i(0,Rules.MIDDLE_FIELD,0)
	Rules.move_by_effect(v._combat_board,field,vacant,[])
	v._begin_local_turn()
	ck(v._combat_board[vacant].power == 3,"uncontested field grants nothing and existing growth persists")
	var painter := preload("res://scripts/ui/card_view.gd")
	ck(CardDB.keyword("reforco").get("category") == "deployment" and CardDB.keyword("infiltracao").get("category") == "deployment" and painter.keyword_color("reforco") == painter.KEYWORD_COL and painter.keyword_color("infiltracao") == painter.KEYWORD_COL and painter.keyword_color("moer") == painter.ACTION_KEYWORD_COL, "deployment glossary is yellow; Moer stays blue")
	v.free()
	quit(fails)
