extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Draft := preload("res://scripts/ucla35/local_deck_builder.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const NAELTHOS := "naelthos"
const AREN := "aren_marevoth"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, note: String) -> void:
	print(("PASS " if ok else "FAIL ") + note)
	if not ok:
		failures += 1

func stage(ids: Array) -> Control:
	var b := Stage.instantiate()
	root.add_child(b)
	b._online_authority = true # use authoritative board path without flight animations
	var a: Dictionary = Decks.data.farol
	var z: Dictionary = Decks.data.brasa
	b.start_match(a.cards,a.domains,z.cards,z.domains,0,42)
	b._opening._players[0].hand = ids
	b._opening._players[1].hand = []
	b.enable_local_play(true)
	b._field_rotation._first = -1
	b._visible_seat = 0
	b._filled[0] = 8
	return b

func put(b: Control, at: Vector3i, id: String, p: int, live := {}) -> void:
	b.set_card_at(at.x,at.y,at.z,CardDB.card(id),p,live)

func run() -> void:
	var playable: Array = Decks.data.farol.cards.duplicate()
	playable[0] = NAELTHOS
	playable[1] = AREN
	ck(Opening.validate_deck(playable,Decks.data.farol.domains).is_empty() and Draft.is_playable(NAELTHOS) and Draft.is_playable(AREN),"both champions are released, builder-playable and deck-legal")
	var builder: Control = load("res://scripts/ui/deck_builder.gd").new()
	builder.ucla35_mode = true
	builder.local_deck_path = "user://test_ucla35_fluxo_unused_%d.json" % Time.get_ticks_usec()
	root.add_child(builder)
	ck(builder._pool.has(NAELTHOS) and builder._pool.has(AREN),"the native builder catalog lists both")
	builder.queue_free()

	var b := stage([NAELTHOS])
	var n := Vector3i(0,3,0)
	var reserve := Vector3i(0,3,1)
	var second := Vector3i(0,3,2)
	var elsewhere := Vector3i(0,0,0)
	var foe := Vector3i(1,3,0)
	put(b,reserve,"lobo_de_tapete",8,{"exhausted":true,"summoning_sick":false,"poison":2,"bleeding":1})
	put(b,second,"lobo_de_tapete",4,{"summoning_sick":true,"poison":1,"poison_move_lock":true})
	put(b,elsewhere,"lobo_de_tapete",4,{"poison":1})
	put(b,foe,"lobo_de_tapete",4,{"poison":1})
	b._combat_board[reserve].damage = 2
	b._combat_board[elsewhere].damage = 2
	b._combat_board[foe].damage = 2
	ck(b._play_local_card(0,0,n),"Naelthos resolves through real play/entry")
	ck(b._combat_board[n].power == 5 and not b._combat_board[reserve].live.has("exhausted") and b._combat_board[second].live.summoning_sick,"ETB readies only the exhausted ally, not a sick unit")
	ck(not b._activate_local_ability(0,"naelthos_renewal"),"Naelthos can't activate while summoning sick")
	b._combat_board[n].live.erase("summoning_sick")
	b._refresh_local()
	ck(b._slots[n].ability_glow and b._inspect_slot(n) and b._card_overlay.has_node("ActivateInspectedCreature"),"native activation button is shown for a ready Naelthos")
	var action := b._card_overlay.get_node("ActivateInspectedCreature") as Button
	var rules_panel: RichTextLabel = null
	for child in b._card_overlay.get_children():
		if child is RichTextLabel:
			rules_panel = child
	ck(action.text == "Ativar (2)" and action.position == Vector2(rules_panel.position.x, 954.0) and action.size == Vector2(520,96) and not action.get_rect().intersects(rules_panel.get_rect()), "UCLA 1 position under the rules and exact paid cost")
	action.pressed.emit()
	ck(b._filled[0] == 1 and b._combat_board[n].live.exhausted and b._combat_board[n].power == 6,"instant ability pays 2, exhausts and buffs permanently")
	ck(b._combat_board[reserve].damage == 0 and b._combat_board[reserve].live.poison == 1 and not b._combat_board[reserve].live.has("bleeding"),"ability clears all damage and removes one marker of each kind")
	ck(not b._combat_board[second].live.has("poison") and not b._combat_board[second].live.has("poison_move_lock"),"last Poison marker removal also lifts the movement lock")
	ck(b._combat_board[foe].damage == 2 and b._combat_board[elsewhere].damage == 2,"renewal leaves opponents and other zones unchanged")
	b.queue_free()
	await process_frame

	var a := stage([AREN])
	a._opening._players[0].deck = ["lobo_de_tapete","lobo_de_tapete","lobo_de_tapete"]
	ck(a._play_local_card(0,0,n) and a._combat_board[n].live.shield and a._combat_board[n].power == 4,"Aren enters with Escudo and printed Power 4")
	a._combat_board[n].live.erase("summoning_sick")
	ck(a._move_unit(n,elsewhere),"Aren advances to the field through the normal move")
	var friendly := Vector3i(0,0,1)
	var friendly_reserve := Vector3i(0,3,1)
	put(a,friendly_reserve,"lobo_de_tapete",3,{"summoning_sick":false})
	var initial_draws: int = a._local_hand(0).size()
	ck(a._move_unit(friendly_reserve,friendly) and a._local_hand(0).size() == initial_draws,"friendly arrivals do not draw")
	await a.end_turn()
	var enemy_other := Vector3i(1,1,0)
	var enemy_here := Vector3i(1,0,1)
	var enemy_second := Vector3i(1,0,2)
	for i in 3:
		put(a,Vector3i(1,3,i),"lobo_de_tapete",3,{"summoning_sick":false})
	ck(a._move_unit(Vector3i(1,3,0),enemy_other) and a._local_hand(0).size() == initial_draws,"opponent moving to another field does not draw")
	ck(a._move_unit(Vector3i(1,3,1),enemy_here) and a._local_hand(0).size() == initial_draws + 1,"real opponent move into Aren's field draws one")
	ck(a._move_unit(Vector3i(1,3,2),enemy_second) and a._local_hand(0).size() == initial_draws + 1,"second opponent arrival this turn does not draw")
	await a.end_turn()
	var new_enemy := Vector3i(1,0,3)
	var before: int = a._local_hand(0).size()
	put(a,new_enemy,"lobo_de_tapete",3)
	a._queue_field_arrival(new_enemy)
	a._drain_field_followups()
	ck(a._local_hand(0).size() == before + 1,"Aren can trigger again on the next turn")
	a.queue_free()
	await process_frame
	quit(failures)
