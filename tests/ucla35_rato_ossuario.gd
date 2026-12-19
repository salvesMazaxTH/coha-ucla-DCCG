extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const RATO := "rato_do_ossuario"
const MATE := "kaelma_ponta_da_incursao"
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	fails += int(not ok)

func setup() -> Control:
	var v := Board.instantiate()
	root.add_child(v)
	var a: Dictionary = Decks.data.brasa
	var b: Dictionary = Decks.data.farol
	v.start_match(a.cards,a.domains,b.cards,b.domains,0,22)
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._opening._players[0].hand = []
	v._opening._players[1].hand = []
	return v

func run() -> void:
	var v := setup()
	var card: Dictionary = CardDB.card(RATO)
	ck(not card.get("unreleased", false) and int(card.cost) == 2 and int(card.power) == 2 and card.essence == "trevas", "released 2-cost 2-Power Trevas")
	var rat := Vector3i(0, Rules.RESERVE, 0)
	var ally := Vector3i(0, Rules.RESERVE, 1)
	var other := Vector3i(0, Rules.RESERVE, 2)
	var remote := Vector3i(0, 0, 0)
	var foe := Vector3i(1, Rules.RESERVE, 1)
	v.set_card_at(rat.x,rat.y,rat.z,card,2)
	for slot in [ally,other,remote,foe]:
		v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(MATE),2)
	ck(v._sacrifice_at(0,rat) and RATO in v._graveyards[0], "sacrifice triggers the death effect")
	ck(v._pending_enter_target.get("destroyed_action") == "buff_ally_in_death_zone", "opens a choice between surviving allies")
	ck(not v._choose_enter_target(rat) and not v._choose_enter_target(remote) and not v._choose_enter_target(foe), "rejects self, another zone and enemy")
	ck(v._choose_enter_target(ally) and v._combat_board[ally].power == 4 and v._combat_board[other].power == 2, "only the selected ally gets +2")
	ck(Rules.move_by_effect(v._combat_board, ally, Vector3i(0,1,0), v._field_rotation.active_effects) and v._combat_board[Vector3i(0,1,0)].power == 4, "permanent +2 follows the creature between zones")
	v.free()

	v = setup()
	v.set_card_at(0, 0, 0, card, 2)
	v.set_card_at(1, 0, 0, CardDB.card(MATE), 5)
	ck(v._sacrifice_at(0, Vector3i(0,0,0)) and v._pending_enter_target.is_empty() and v._combat_board[Vector3i(1,0,0)].power == 5, "no valid ally means no prompt or enemy buff")
	v.free()

	v = setup()
	v._online_authority = true
	v.set_card_at(0,0,0,card,2)
	v.set_card_at(0,0,1,CardDB.card(MATE),2)
	v.set_card_at(1,0,0,CardDB.card(MATE),5)
	v._resolve_local_fight(Vector3i(0,0,0),Vector3i(1,0,0))
	ck(RATO in v._graveyards[0] and v._combat_board[Vector3i(0,0,1)].power == 4 and v._pending_enter_target.is_empty(), "lethal fight buffs the sole eligible ally on the authoritative board")
	ck(v._online_public_fx.any(func(event): return event.id == RATO and event.source == Vector3i(0,0,0)), "server sends buff VFX from the destruction slot")
	v.free()
	quit(fails)
