extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Fields := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const SPELL := "geada_relampago"
const BODY := "sineiro_sem_pressa"
const ENEMY := Vector3i(1,0,0)
const ALLY := Vector3i(0,0,0)
const REAR := Vector3i(1,3,0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func make_game() -> Control:
	var view: Control = Stage.instantiate()
	root.add_child(view)
	var deck: Dictionary = Decks.data.farol
	view.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,99)
	view._opening._players[0].hand = [SPELL]
	view._opening._players[1].hand = []
	view.enable_local_play(true)
	view._accept_hotseat_handoff()
	view._field_rotation.active_effects.assign(["",""])
	view._filled[0] = 6
	return view

func put(v: Control, p: Vector3i, power: int, live := {}) -> void:
	v.set_card_at(p.x,p.y,p.z,CardDB.card(BODY),power,{"summoning_sick":false}.merged(live,true))

func run() -> void:
	var deck: Dictionary = Decks.data.farol
	var cards: Array = deck.cards.duplicate()
	cards[0] = SPELL
	var spell := CardDB.card(SPELL)
	ck(Opening.validate_deck(cards,deck.domains).is_empty() and spell.cost == 2 and spell.speed == "instantaneo", "Geada is draftable as a cost 2 Fluxo instant")
	var v := make_game()
	v._online_authority = true
	put(v,ENEMY,4)
	put(v,ALLY,2)
	put(v,REAR,1)
	put(v,Vector3i(0,2,0),2)
	put(v,Vector3i(1,1,0),1)
	ck(v._legal_targets(0,0).has(ENEMY) and not v._legal_targets(0,0).has(ALLY) and not v._legal_targets(0,0).has(REAR), "only enemies in battlefields are legal targets")
	ck(v._play_local_card(0,0,ENEMY) and v._combat_board.has(ENEMY) and v._combat_board[ENEMY].damage == 1 and v._current_power(v._combat_board,ENEMY) == 0 and v._effective_maximum(v._combat_board,ENEMY) == 4, "freeze and one marked damage are separate; nonlethal target survives at zero Power")
	var visual := Online.snapshot(v,1)
	ck(visual.board[Vector3i(0,0,0)].live.frozen and bool(v._slots[ENEMY].card_definition.visual_statuses.frozen), "online state and compact face carry the frozen effect")
	while v._animating_entry > 0:
		await process_frame
	v._opening._players[0].hand.append(SPELL)
	ck(v._play_local_card(0,0,ENEMY) and typeof(v._combat_board[ENEMY].live.frozen) == TYPE_BOOL and v._combat_board[ENEMY].damage == 2, "a second freeze does not stack; its ordinary damage still marks")
	ck(Rules.move_targets(v._combat_board,ENEMY).has(REAR + Vector3i(0,0,1)) and not bool(v._combat_board[ENEMY].live.get("exhausted",false)), "freeze itself does not prevent a ready creature from moving")
	v._opening._turn = 7
	await v.end_turn()
	ck(v._opening._turn == 8 and Fields.is_frozen(v._combat_board[ENEMY]) and v._combat_board[ENEMY].damage == 2, "status and damage persist through the first end of turn")
	await v.end_turn()
	ck(v._stars == [1,0] and v._current_power(v._combat_board,ENEMY) == 4 and not Fields.is_frozen(v._combat_board[ENEMY]) and v._combat_board[ENEMY].damage == 0, "frozen enemy counts zero at checkpoint then thaws")
	v.free()
	v = make_game()
	put(v,ENEMY,3,{"shield":true})
	ck(v._play_local_card(0,0,ENEMY) and not v._combat_board[ENEMY].live.shield and not Fields.is_frozen(v._combat_board[ENEMY]) and v._combat_board[ENEMY].damage == 0, "Escudo blocks both parts of the same hostile Geada")
	v.free()
	v = make_game()
	put(v,ENEMY,1)
	ck(v._play_local_card(0,0,ENEMY) and not v._combat_board.has(ENEMY) and v._graveyards[1] == [BODY], "one damage still kills a target with one actual lethal capacity")
	v.free()
	var only := {ENEMY:{"power":4,"live":{"frozen":true}}}
	ck(not Fields.is_frozen(Rules.settle(only,[0,0],6).board[ENEMY]), "also thaws after both turns in a round with no star checkpoint")
	quit(failures)
