extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func board(hotseat := false) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.farol
	var e: Dictionary = Decks.data.brasa
	v.start_match(d.cards,d.domains,e.cards,e.domains,1,22)
	v._opening._players[0].hand = []
	v._opening._players[1].hand = []
	v.enable_local_play(hotseat)
	v._filled[1] = 8
	return v
func put(v, coord: Vector3i, power: int, id := "sineiro_sem_pressa", live := {"summoning_sick":false}) -> void:
	v.set_card_at(coord.x,coord.y,coord.z,CardDB.card(id),power,live)
func run() -> void:
	var stuck := board()
	var rhino := Vector3i(1,1,2)
	var target := Vector3i(0,1,2)
	put(stuck,rhino,4,"rinoceronte_quebra_ponte")
	put(stuck,target,5,"sineiro_sem_pressa",{"shield":true})
	for frame in 120:
		if stuck._priority.active == 0:
			break
		await process_frame
	ck(stuck._combat_board.has(target) and not stuck._combat_board[target].live.shield, "AI Rhino activation is blocked by Shield without displacement or animation")
	ck(stuck._priority.active == 0, "AI still ends turn after a successful ability with no displacement animation")
	stuck.queue_free()
	await process_frame

	var retreat := board(true)
	for col in 5:
		put(retreat,Vector3i(1,0,col),1 if col == 0 else 2)
	put(retreat,Vector3i(0,0,0),12)
	for col in 2:
		put(retreat,Vector3i(0,2,col),2)
		put(retreat,Vector3i(1,2,col),3)
	for col in 5:
		put(retreat,Vector3i(1,1,col),2)
	put(retreat,Vector3i(1,Rules.RESERVE,0),5)
	ck(retreat._ai_move_ready(), "AI sees the retreat of a weak unit from a full losing field")
	while retreat._animating_entry > 0:
		await process_frame
	ck(not retreat._combat_board.has(Vector3i(1,0,0)) and retreat._combat_board.has(Vector3i(1,Rules.RESERVE,1)), "retreat makes room without breaking rules")
	ck(retreat._ai_move_ready() and retreat._combat_board.get(Vector3i(1,0,0),{}).get("power",0)==5, "stronger creature immediately takes the vacated spot")
	retreat.queue_free()
	await process_frame

	var redeploy := board(true)
	for col in 5:
		put(redeploy,Vector3i(1,0,col),2)
	put(redeploy,Vector3i(0,0,0),11)
	put(redeploy,Vector3i(0,2,0),1)
	ck(redeploy._ai_move_ready() and redeploy._combat_board.has(Vector3i(1,Rules.RESERVE,0)), "AI can retreat to contest a different field next turn")
	redeploy.queue_free()
	await process_frame

	var no_churn := board(true)
	for field in Rules.FRONT_COUNT:
		for col in (2 if field == Rules.MIDDLE_FIELD else 5):
			put(no_churn,Vector3i(1,field,col),2)
	put(no_churn,Vector3i(0,0,0),11)
	ck(not no_churn._ai_move_ready(), "AI keeps its board when a retreat creates no useful next move")
	quit(failures)
