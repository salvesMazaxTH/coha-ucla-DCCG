extends SceneTree

const BOARD := preload("res://scenes/ucla35_board.tscn")
const DECK := preload("res://data/ucla35/prebuilts.json")
const ONLINE := preload("res://scripts/ucla35/online_board.gd")
const VICTIM := Vector3i(1, 0, 0)
const RESERVE := Vector3i(0, 3, 0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func run() -> void:
	var b := BOARD.instantiate()
	root.add_child(b)
	var deck: Dictionary = DECK.data.farol
	b.start_match(deck.cards, deck.domains, deck.cards, deck.domains, 0, 18)
	b.enable_local_play(true)
	b._accept_hotseat_handoff()
	ck(b._battery == [0, 0], "new game starts with empty batteries")
	b._filled[0] = 0
	b._temp_orbs[0] = 2
	b._begin_local_turn()
	ck(b._battery[0] == 0, "temporary orbs never charge the battery")
	b._temp_orbs[0] = 0
	b._filled[0] = 1
	b._begin_local_turn()
	ck(b._battery[0] == 1 and b._filled[0] == b._max_orbs[0], "carryover banks unused normal orbs before refill")
	b._filled[0] = 4
	b._begin_local_turn()
	ck(b._battery == [2, 0] and b._banked_momentum_turns[0] == 1, "separate battery capped at two, legacy saved-orb discount retained")
	ck(b._battery_meters[0].current == 2 and b._battery_meters[0].capacity == 2 and b._battery_meters[0].compact, "HUD shows bank separately")
	var state: Dictionary = ONLINE.snapshot(b, 1)
	ck(state.battery == [0, 2], "online state mirrors public battery values by seat")
	b._opening._players[0].hand = ["lobo_de_tapete", "bola_de_fogo"]
	b._opening._players[1].hand = []
	b.set_card_at(VICTIM.x, VICTIM.y, VICTIM.z, CardDB.card("lobo_de_tapete"), 5)
	b._filled[0] = 0
	ck(not ONLINE.apply_action(b, 0, {"a":"play", "index":0, "target":[0, 3, 0]}) and b._battery[0] == 2, "authority cannot pay a creature with the battery")
	ck(VICTIM in b._legal_targets(0, 1), "battery alone lights up a legal spell target")
	ck(ONLINE.apply_action(b, 0, {"a":"play", "index":1, "target":[1, 0, 0]}) and b._battery[0] == 0 and b._filled[0] == 0, "authority spends exactly two battery on a spell")
	ck(int(b._combat_board[VICTIM].damage) == 2, "the cast resolves its unmodified damage")
	b._filled[0] = 1
	b._temp_orbs[0] = 1
	b._battery[0] = 2
	b._spend_local_momentum(0, 2, true)
	ck(b._temp_orbs[0] == 0 and b._battery[0] == 1 and b._filled[0] == 1, "temporary orb spent before battery and permanent orbs")
	b._opening._players[1].hand = ["bola_de_fogo"]
	b._filled[1] = 0
	b._battery[1] = 2
	b.set_card_at(RESERVE.x, 1, RESERVE.z, CardDB.card("lobo_de_tapete"), 5)
	await create_timer(0.25).timeout # Let the first cast animation finish.
	var mirror := Vector3i(0, 1, 0)
	ck(b.request_combat() and b._priority.offered_seat() == 1 and mirror in b._legal_targets(1, 0), "battery enables a fast spell in the enemy end-step window")
	var quote: int = b._spell_or_card_price(1, "bola_de_fogo", mirror)
	var accept: bool = ONLINE.apply_action(b, 1, {"a":"play", "index":0, "target":[1, 1, 0]})
	ck(accept and b._battery[1] == 2 - quote and not b._local_hand(1).has("bola_de_fogo"), "authority accepts that off-turn cast with battery only")

	await process_frame
	b.queue_free()
	await process_frame
	quit(failures)
