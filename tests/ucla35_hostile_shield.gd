extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const BODY := "sineiro_sem_pressa"
const FIRE := "bola_de_fogo"
const FLOOD := "julgamento_da_era_afogada"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func board(seat := 0, hand: Array = []) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	v.start_match(Decks.data.farol.cards, Decks.data.farol.domains, Decks.data.brasa.cards, Decks.data.brasa.domains, seat, 22)
	v._opening._players[0].hand = hand
	v._opening._players[1].hand = []
	v._show_opening(v._opening.snapshot())
	v.enable_local_play()
	v._filled[0] = 8
	return v

func place(v: Control, coord: Vector3i, power: int, shield := false, id := BODY) -> void:
	v.set_card_at(coord.x, coord.y, coord.z, CardDB.card(id), power, {"summoning_sick":false, "shield":shield})

func run() -> void:
	var enemy := Vector3i(1,0,2)
	var ally := Vector3i(0,0,2)
	var reserve := Vector3i(1,3,0)
	var v := board(0,[FIRE,FIRE])
	place(v, enemy, 3, true)
	place(v, ally, 3, true)
	ck(v._legal_targets(0,0).has(enemy), "shield does not prevent being targeted")
	ck(v._play_local_card(0,0,enemy) and not v._combat_board[enemy].live.shield and v._combat_board[enemy].damage == 0, "hostile Fireball spends shield without damage")
	while v._animating_entry > 0:
		await process_frame
	ck(v._play_local_card(0,0,ally) and v._combat_board[ally].live.shield and v._combat_board[ally].damage == 1, "friendly Fireball bypasses shield without spending it")
	v.free()
	var r := board()
	place(r, ally, 4, false, "rinoceronte_quebra_ponte")
	place(r, enemy, 3, true)
	ck(r._activate_local_ability(0,"push_opposite") and r._combat_board.has(enemy) and not r._combat_board[enemy].live.shield and not r._combat_board.has(reserve), "enemy push consumes shield, no move")
	r._combat_board[ally].live.erase("exhausted")
	ck(r._activate_local_ability(0,"push_opposite") and r._combat_board.has(reserve) and not r._combat_board.has(enemy), "following push works")
	r.free()
	var f := board(0,[FLOOD])
	var other := Vector3i(1,1,0)
	place(f, enemy, 3, true)
	place(f, ally, 3, true)
	place(f, other, 2)
	place(f, reserve, 2, true)
	f._survival_wards[1] = true
	ck(f._play_local_card(0,0,-1) and f._combat_board.has(enemy) and f._combat_board[enemy].power == 3 and not f._combat_board[enemy].live.shield, "enemy shield blocks area destruction")
	ck(not f._combat_board.has(ally) and f._combat_board.has(other) and f._current_power(f._combat_board,other)==1 and not f._survival_wards[1], "friendly shield does not save; enemy ward saves the next unit")
	ck(f._combat_board.has(reserve) and f._combat_board[reserve].live.shield, "unaffected reserve keeps shield")
	f.free()
	var a := board(1,[FIRE])
	place(a, ally, 2, false, "raia_do_contrafluxo")
	place(a, enemy, 3, true)
	place(a, other, 3)
	a._priority.request_combat()
	ck(a._play_local_card(0,0,other) and a._combat_board[enemy].power==3 and not a._combat_board[enemy].live.shield and a._combat_board[other].damage==1, "Raia power loss breaks shield only on the opposite unit")
	a.free()
	await process_frame
	quit(failures)
