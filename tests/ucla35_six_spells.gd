extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const LocalBuilder := preload("res://scripts/ucla35/local_deck_builder.gd")
const Online := preload("res://scripts/ucla35/online_board.gd")
const Decks := preload("res://data/ucla35/prebuilts.json")
const TAX := "contracorrente"
const FIRE := "bola_de_fogo"
const LAW := "sentenca_do_badalo"
const SPEAR := "lanca_das_mares"
const STING := "picada_surpresa"
const END := "ponto_final_sem_virgula"
const UNIT := "sineiro_sem_pressa"
const ENEMY := Vector3i(1,2,1)
const OWN := Vector3i(0,2,1)
const REAR := Vector3i(1,3,1)
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	errors += int(not ok)

func game(a: Array,b: Array,authority := false) -> Control:
	var v: Control = Board.instantiate()
	root.add_child(v)
	var deck: Dictionary = Decks.data.farol
	v.start_match(deck.cards,deck.domains,deck.cards,deck.domains,0,18)
	v._online_authority = authority
	v._opening._players[0].hand = a
	v._opening._players[1].hand = b
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled = [8,5]
	v.set_card_at(ENEMY.x,ENEMY.y,ENEMY.z,CardDB.card(UNIT),4)
	v.set_card_at(OWN.x,OWN.y,OWN.z,CardDB.card(UNIT),4)
	v.set_card_at(REAR.x,REAR.y,REAR.z,CardDB.card(UNIT),4)
	return v

func run() -> void:
	for id: String in [TAX,FIRE,LAW,SPEAR,STING,END]:
		ck(LocalBuilder.is_playable(id),id + " unlocked in builder")
	for id: String in [FIRE,LAW,SPEAR]:
		var v := game([id],[])
		var valid: Array = v._legal_targets(0,0)
		var amount := 1 if id == SPEAR else 2
		ck(ENEMY in valid and REAR not in valid and (OWN in valid) == (id != LAW), id + " preserves legal targeting")
		ck(v._play_local_card(0,0,ENEMY) and v._combat_board[ENEMY].damage == amount,id + " resolves expected damage through cast")
		v.free()
	var no_pay := game([FIRE],[TAX])
	no_pay._filled[0] = 3
	ck(no_pay._play_local_card(0,0,ENEMY),"Fireball awaiting response")
	var sid := int(no_pay._priority.stack.back().sid)
	ck(no_pay._play_local_card(1,0,sid) and no_pay._pending_enter_target.is_empty() and no_pay._combat_board[ENEMY].damage == 0 and no_pay._graveyards[0] == [FIRE],"can't afford tax: spell cancelled without prompt")
	no_pay.free()
	for pay: bool in [true,false]:
		var v := game([FIRE],[TAX])
		ck(v._play_local_card(0,0,ENEMY),"incoming spell queued")
		sid = int(v._priority.stack.back().sid)
		v._accept_hotseat_handoff()
		v._selection = 0
		v._refresh_local()
		ck(v._counter_panel.visible and v._counter_rows.get_child_count() == 1,"stack targeting via actual hotseat picker")
		v._counter_rows.get_child(0).pressed.emit()
		v._accept_hotseat_handoff()
		ck(v._counter_panel.visible and v._counter_rows.get_child_count() == 2 and v._seat_in_control() == 0,"only target controller gets payment prompt")
		if v._counter_rows.get_child_count() == 2:
			v._counter_rows.get_child(0 if pay else 1).pressed.emit()
		ck(v._pending_enter_target.is_empty() and v._priority.stack.is_empty() and v._combat_board[ENEMY].damage == (2 if pay else 0) and v._filled[0] == (4 if pay else 6),"payment/decline resumes stack and spends correct orbs")
		v.free()
	var host := game([FIRE],[TAX],true)
	ck(Online.apply_action(host,0,{"a":"play","index":0,"target":[1,2,1]}),"authority accepts target-relative cast")
	sid = int(host._priority.stack.back().sid)
	ck(Online.apply_action(host,1,{"a":"play","index":0,"target":sid}),"authority accepts tax counter")
	var sender := Online.snapshot(host,0)
	var opponent := Online.snapshot(host,1)
	ck(sender.pending.get("counter_tax") == 2 and not opponent.pending.has("counter_tax"),"wire snapshot offers tax choice only to payer")
	ck(not Online.apply_action(host,1,{"a":"counter_tax","pay":true}) and not Online.apply_action(host,0,{"a":"counter_tax","pay":1}),"authority rejects other seat and malformed choice")
	ck(Online.apply_action(host,0,{"a":"counter_tax","pay":true}) and host._filled[0] == 4 and host._combat_board[ENEMY].damage == 2,"authority settles paid spell without hanging")
	host.free()
	var venom := game([STING,END],[],true)
	ck(not venom._legal_targets(0,1).has(REAR), "Ponto Final initially needs three markers")
	venom._combat_board[REAR].live.poison = 1
	ck(Online.apply_action(venom,0,{"a":"play","index":0,"target":[1,3,1]}) and venom._combat_board[REAR].live.poison == 3 and venom._combat_board[REAR].damage == 0, "Picada places two real poison markers in enemy Retaguarda")
	ck(Online.apply_action(venom,0,{"a":"play","index":0,"target":[1,3,1]}) and not venom._combat_board.has(REAR) and UNIT in venom._graveyards[1] and venom._destroyed_printed_power == int(CardDB.card(UNIT).power), "Ponto Final checks poison and registers a proper destruction, not banishment")
	venom.free()
	var protected := game([STING,END],[])
	protected._combat_board[ENEMY].live.shield = true
	ck(protected._play_local_card(0,0,ENEMY) and not protected._combat_board[ENEMY].live.shield and not protected._combat_board[ENEMY].live.has("poison"), "Picada spends hostile Shield instead of applying markers")
	while protected._animating_entry > 0:
		await process_frame
	protected._combat_board[ENEMY].live.poison = 3
	protected._combat_board[ENEMY].live.shield = true
	ck(protected._play_local_card(0,0,ENEMY) and protected._combat_board.has(ENEMY) and not protected._combat_board[ENEMY].live.shield, "Ponto Final consumes Shield, keeping target alive")
	protected.free()
	quit(errors)
