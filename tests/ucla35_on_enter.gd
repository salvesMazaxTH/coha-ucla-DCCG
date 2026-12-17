extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Combat := preload("res://scripts/ucla35/positional_combat.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func board(hand: Array, wounded: int = 16) -> Control:
	var view := Stage.instantiate()
	root.add_child(view)
	var a: Dictionary = Decks.data.farol
	var b: Dictionary = Decks.data.brasa
	view.start_match(a.cards,a.domains,b.cards,b.domains,0,222)
	view._opening._players[0].hand = hand
	view._opening._players[1].hand = []
	view._show_opening(view._opening.snapshot())
	view.set_life(0,wounded)
	view.enable_local_play()
	return view
func add_unit(view: Control, slot: Vector3i, power: int = 2) -> void:
	view.set_card_at(slot.x,slot.y,slot.z,CardDB.card("lucien"),power,{"summoning_sick":false})
func run() -> void:
	var acolyte := "acolito_do_canto_baixo"
	var nurse := "hospitaleira_do_alvorecer"
	var entry := Vector3i(0,1,1)
	var left := Vector3i(0,1,0)
	var right := Vector3i(0,1,2)
	var distant := Vector3i(0,1,3)
	var other := Vector3i(0,2,0)
	var enemy := Vector3i(1,1,0)
	var view := board([acolyte])
	for slot in [left,right,distant,other]:
		add_unit(view,slot)
	ck(view._play_local_card(0,0,entry) and view._combat_board[entry].power == 1, "Acolyte enters through the stack at 1 Power")
	ck(not view._pending_enter_target.is_empty() and view._combat_button.disabled, "two valid neighbors require a choice and pause end turn")
	ck(not view._choose_enter_target(distant) and not view._choose_enter_target(other) and not view._choose_enter_target(entry), "reject distant, other site and source")
	view._on_board_inspected(right.x,right.y,right.z)
	ck(view._pending_enter_target.is_empty() and Combat.armor_of(view._combat_board[right]) == 1 and Combat.armor_of(view._combat_board[left]) == 0, "clicking the highlighted neighbor resolves the mandatory Armadura")
	ck(view._slots[right]._medals.inst.armor_total == 1, "Armadura appears in board medallion data")
	var protected: Dictionary = view._combat_board[right].duplicate(true)
	ck(Combat.deal_unit_damage(protected,1) == 0 and protected.damage == 0 and Combat.armor_of(protected) == 0, "Armadura absorbs the first point without reducing Poder")
	ck(Combat.deal_unit_damage(protected,1) == 1 and protected.damage == 1, "spent Armadura no longer protects")
	add_unit(view, Vector3i(1,1,2), 2)
	var outcome := Combat.resolve(view._combat_board, view._combat_life)
	ck(outcome.board.has(right) and Combat.armor_of(outcome.board[right]) == 0 and outcome.board[right].damage == 0, "Armadura saves a unit from actual combat and stays spent")
	view.queue_free()
	for situation in range(4):
		var heal := board([nurse],19 if situation == 3 else 16)
		add_unit(heal,other)
		if situation >= 1:
			add_unit(heal,left)
		if situation >= 2:
			add_unit(heal,enemy)
		ck(heal._play_local_card(0,0,entry), "Hospitaleira enters through the stack")
		var expected: int = [16,17,18,20][situation]
		ck(heal._combat_life[0] == expected and heal._opening.snapshot().players[0].life == expected and heal._combat_life[1] == 20, "local-only recuperation with ceiling, case %d" % situation)
		heal.queue_free()
	await process_frame
	quit(failures)
