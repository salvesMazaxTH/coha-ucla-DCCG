extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const R := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)
func put(v, slot: Vector3i, power: int, id: String, live := {}) -> void:
	v.set_card_at(slot.x,slot.y,slot.z,CardDB.card(id),power,live)
func destroy(v, slots: Array) -> void:
	var previous: Dictionary = v._combat_board.duplicate()
	for slot in slots:
		v._destroy_from_local_effect(1 - slot.x,slot)
	v._record_combat_deaths(previous,v._combat_board)
	v._render_combat_snapshot(v._combat_board,[])
func wait_entry(v) -> void:
	for frame in 200:
		if v._animating_entry == 0:
			return
		await process_frame
func run() -> void:
	var v := Stage.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.farol
	v.start_match(d.cards,d.domains,d.cards,d.domains,0,5)
	v._opening._players[0].hand = ["jeff"]
	v._opening._players[1].hand = []
	v.enable_local_play(true)
	v._filled[0] = 10
	v._field_rotation.active_effects.assign(["",""])
	var reserve := Vector3i(0,R.RESERVE,0)
	var jeff := Vector3i(0,0,0)
	var friendly := Vector3i(0,1,0)
	var enemy := Vector3i(1,1,0)
	var returner := Vector3i(0,1,1)
	var raw := CardDB.card("jeff")
	ck(raw.power == 1 and raw.cost == 6 and not raw.get("unreleased",false),"Jeff keeps printed 1 and is released")
	ck(v._play_local_card(0,0,reserve) and v._current_power(v._combat_board,reserve) == 0,"Jeff starts at actual Power zero when no creature has died")
	await wait_entry(v)
	put(v,friendly,12,"sineiro_sem_pressa")
	put(v,enemy,1,"aldren_bastiao_dos_vivos",{"owner":1})
	put(v,returner,2,"sineiro_sem_pressa")
	ck(v._return_local_unit(returner,"hand") and v._destroyed_printed_power == 0,"bounce is not destruction")
	destroy(v,[friendly,enemy])
	ck(v._destroyed_printed_power == 7 and v._current_power(v._combat_board,reserve) == 7,"counts printed 2+5 for both sides, not actual 12+1")
	v._graveyards[0].clear()
	v._graveyards[1].clear()
	ck(v._current_power(v._combat_board,reserve) == 7,"counter is match history, not current Cemitério contents")
	v._combat_board[reserve].live.erase("summoning_sick")
	ck(v._move_unit(reserve,jeff),"Jeff moves to field")
	await wait_entry(v)
	v._field_rotation.active_effects[0] = "death_echo"
	destroy(v,[jeff])
	ck(v._destroyed_printed_power == 8 and v._local_hand(0).count("jeff") == 1 and "jeff" not in v._graveyards[0],"Jeff counts for printed 1 and returns exactly once even in the echo field")
	var i: int = v._local_hand(0).find("jeff")
	v._filled[0] = 10
	ck(v._play_local_card(0,i,reserve) and v._current_power(v._combat_board,reserve) == 8,"replayed Jeff evaluates the same match history")
	await wait_entry(v)
	v._opening._players[0].hand = ["sineiro_sem_pressa","sineiro_sem_pressa","sineiro_sem_pressa","sineiro_sem_pressa","sineiro_sem_pressa","sineiro_sem_pressa"]
	destroy(v,[reserve])
	ck(v._local_hand(0).size() == 6 and "jeff" in v._graveyards[0],"Jeff's return respects the hand cap")
	v.queue_free()
	await process_frame
	quit(failures)
