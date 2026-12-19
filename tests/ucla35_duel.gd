extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Remote := preload("res://scripts/ucla35/online_board.gd")
const Decks := preload("res://data/ucla35/prebuilts.json")
const BODY := "sineiro_sem_pressa"
const A := Vector3i(0,0,1)
const D := Vector3i(1,0,1)
const BLOCK := Vector3i(1,0,2)
const FAR_BLOCK := Vector3i(1,0,4)
const OTHER := Vector3i(0,1,0)
const OTHER_ENEMY := Vector3i(1,1,0)
const RESERVE := Vector3i(1,3,0)
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(result: bool, label: String) -> void:
	print(("PASS " if result else "FAIL ") + label)
	failures += int(not result)

func put(v: Control, pos: Vector3i, power: int, live := {}) -> void:
	v.set_card_at(pos.x,pos.y,pos.z,CardDB.card(BODY),power,{"summoning_sick":false}.merged(live,true))

func game(first := 0, hotseat := true, authority := false) -> Control:
	var view: Control = Board.instantiate()
	root.add_child(view)
	var decks: Dictionary = Decks.data
	view.start_match(decks.farol.cards,decks.farol.domains,decks.brasa.cards,decks.brasa.domains,first,18)
	view._online_authority = authority
	view._opening._players[0].hand = []
	view._opening._players[1].hand = []
	view.enable_local_play(hotseat)
	view._accept_hotseat_handoff()
	return view

func run() -> void:
	var v := game()
	put(v,A,2)
	put(v,D,3)
	put(v,BLOCK,4)
	put(v,FAR_BLOCK,6)
	put(v,OTHER,4)
	put(v,OTHER_ENEMY,2,{"exhausted":true})
	put(v,RESERVE,10)
	v._refresh_local()
	var responses := []
	v.response_offered.connect(func(_seat: int, _occupied: bool): responses.append(true))
	ck(v._duel_button.visible,"Duel button visible with a ready ally and opposite enemy")
	v._duel_button.pressed.emit()
	v._on_board_inspected(A.x,A.y,A.z)
	ck(v._pending_enter_target.get("duel",false) and v._combat_board[A].live.exhausted and v._priority.stack.is_empty(),"declare exhausts attacker and pauses only for block")
	v._accept_hotseat_handoff()
	ck(v._duel_button.text == "BLOQUEAR" and v._combat_button.text == "NÃO BLOQUEAR","defender sees both block controls")
	ck(v._duel_blockers(D) == [BLOCK] and not v._finish_duel_block(1,RESERVE) and not v._finish_duel_block(1,D) and not v._finish_duel_block(1,OTHER_ENEMY) and not v._finish_duel_block(1,FAR_BLOCK),"only the immediately adjacent, ready ally is eligible")
	var orbs: Array = v._filled.duplicate()
	v._on_board_inspected(BLOCK.x,BLOCK.y,BLOCK.z)
	ck(not v._combat_board.has(A) and v._combat_board[BLOCK].damage == 2 and v._combat_board[BLOCK].live.exhausted and v._combat_board[D].damage == 0,"simultaneous damage kills attacker and leaves blocker in original slot")
	ck(responses.is_empty() and v._retreated_this_turn == [0,0] and v._filled == orbs and v._pending_enter_target.is_empty(),"block costs no Momentum and causes neither move nor spell priority")
	v._accept_hotseat_handoff()
	ck(not v._declare_duel(OTHER) and not v._duel_button.visible,"second duel forbidden across all fields")
	await v.end_turn()
	v._accept_hotseat_handoff()
	ck(not v._duel_ready(RESERVE),"Retaguarda cannot attack")
	v.free()
	v = game()
	put(v,A,3)
	put(v,D,3,{"summoning_sick":true})
	put(v,BLOCK,8,{"exhausted":true})
	put(v,FAR_BLOCK,6)
	ck(v._declare_duel(A) and v._pending_enter_target.is_empty() and not v._combat_board.has(A) and not v._combat_board.has(D) and v._combat_board[FAR_BLOCK].damage == 0,"a distant ready ally never pauses the duel or saves the defender")
	v.free()
	v = game()
	put(v,A,5)
	put(v,D,2)
	v.set_card_at(BLOCK.x,BLOCK.y,BLOCK.z,CardDB.card("serene"),3,{"exhausted":true})
	ck(v._declare_duel(A) and not v._combat_board.has(D) and v._combat_board.has(BLOCK), "Serene's Constant cannot prevent lethal duel damage")
	v.free()
	v = game()
	put(v,A,5)
	put(v,D,2,{"shield":true})
	ck(v._declare_duel(A) and v._combat_board.has(D) and not v._combat_board[D].live.shield and v._combat_board[D].damage == 0 and v._combat_board[A].damage == 2, "Escudo stops the entire duel hit but not retaliation")
	v.free()
	v = game()
	put(v,A,5)
	put(v,D,2)
	v._serene_ward[1] = true
	# Both the optional Duel and card-forced Luta use this resolver.
	v._resolve_local_fight(A,D)
	ck(v._combat_board.has(D) and v._current_power(v._combat_board,D) == 1 and not v._serene_ward[1], "Serene's sacrificed Constant saves a lethal clash in a different zone")
	v.free()
	v = game(0,true,true)
	put(v,A,3)
	put(v,D,5)
	put(v,BLOCK,2)
	put(v,FAR_BLOCK,6)
	ck(Remote.apply_action(v,0,{"a":"duel","source":[0,0,1]}),"online host accepts active Duel declaration")
	var view: Dictionary = Remote.snapshot(v,1)
	ck(view.pending.get("origin") == Vector3i(1,0,1) and view.pending.get("source") == Vector3i(0,0,1),"defending online viewer receives mirrored coordinates")
	ck(not Remote.apply_action(v,0,{"a":"duel_block","target":-1}) and not Remote.apply_action(v,1,{"a":"duel_block","target":[1,0,4]}),"authority rejects the wrong player and a blocker on the wrong side")
	ck(not Remote.apply_action(v,1,{"a":"duel_block","target":[0,0,4]}) and not v._pending_enter_target.is_empty(),"authority rejects a distant blocker even when the defense window is open")
	ck(Remote.apply_action(v,1,{"a":"duel_block","target":-1}) and not v._combat_board.has(A) and v._combat_board[D].damage == 3 and not v._combat_board[BLOCK].live.get("exhausted",false),"declining retains intended target and leaves other defender ready")
	view = Remote.snapshot(v,1)
	ck(view.duel_turn == v._opening._turn and view.spell_fx.any(func(fx): return fx.get("trigger") == "battlefield_duel"),"used-turn and public clash replay replicate")
	v.free()
	v = game(1,false)
	put(v,OTHER_ENEMY,5)
	put(v,OTHER,2)
	ck(v._ai_duel() and v._combat_board.has(OTHER_ENEMY) and not v._combat_board.has(OTHER),"AI uses a clearly favorable duel once")
	v.free()
	v = game()
	put(v,A,3)
	put(v,D,3)
	put(v,BLOCK,4)
	var challenge_home: Vector2 = v._slots[D].position
	var guard_home: Vector2 = v._slots[BLOCK].position
	var observed: Array = []
	v.combat_lunge_started.connect(func(source: Vector3i, target: Variant):
		observed.append([source,target,v._slots[BLOCK].position.x == challenge_home.x,v._slots[D].position.x == guard_home.x]))
	await v._animate_duel_native(A,D,BLOCK)
	ck(observed == [[A,BLOCK,true,true],[BLOCK,A,true,true]] and v._slots[D].position == challenge_home and v._slots[BLOCK].position == guard_home,"native visual swap moves both cards, lunges only this clash and returns both views")
	v.free()
	quit(failures)
