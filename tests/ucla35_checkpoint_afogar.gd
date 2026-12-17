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

func place(table, slot: Vector3i, power: int, live := {}) -> bool:
	return table.set_card_at(slot.x, slot.y, slot.z, CardDB.card("sineiro_sem_pressa"), power, live)

func run() -> void:
	var table := Stage.instantiate()
	root.add_child(table)
	var farol: Dictionary = Decks.data.farol
	var brasa: Dictionary = Decks.data.brasa
	ck(farol.cards.size() == 15 and "afogar" in farol.cards and "julgamento_da_era_afogada" in farol.cards and "sentenca_do_badalo" not in farol.cards and "raia_do_contrafluxo" not in farol.cards, "updated exact 15-card prebuilt")
	ck(table.start_match(farol.cards, farol.domains, brasa.cards, brasa.domains, 0, 17).is_empty(), "new prebuilt loads through the real match entry point")
	table._opening._players[0].hand = ["afogar"]
	table._opening._players[1].hand = []
	table.enable_local_play(true)
	var central := Vector3i(0, Rules.MIDDLE_FIELD, 0)
	var central_enemy := Vector3i(1, Rules.MIDDLE_FIELD, 1)
	var left := Vector3i(1, 0, 0)
	var right := Vector3i(0, 1, 0)
	var reserve := Vector3i(1, Rules.RESERVE, 4)
	ck(place(table, central, 2) and place(table, central_enemy, 3) and not place(table, Vector3i(0, Rules.MIDDLE_FIELD, 2), 8), "center accepts only columns 1 and 2")
	place(table, left, 1)
	place(table, right, 1)
	place(table, reserve, 4, {"shield":true})
	table._filled[0] = 5
	ck(table._legal_targets(0, 0).is_empty(), "Afogar unavailable at 5")
	table._filled[0] = 6
	ck(table._legal_targets(0, 0).has(reserve) and table._legal_targets(0, 0).has(central_enemy), "Afogar targets rear or center")
	table._opening._turn = 6
	table._opening._active = 1
	table._priority.reset(1)
	ck(table.request_combat() and table._priority.offered_seat() == 0 and table._stars == [0, 0], "second player's end turn offers response before the checkpoint")
	ck(table._play_local_card(0, 0, central_enemy) and table._filled[0] == 0, "Afogar is playable for exactly 6 from response window")
	for frame in 180:
		if table._opening.snapshot().turn == 7:
			break
		await process_frame
	ck(not table._combat_board.has(central_enemy) and table._stars == [1, 0], "response flips center and wins checkpoint through real stack")
	ck(table._checkpoint_label.text.contains("PRÓXIMA RODADA"), "HUD warns the next round is a checkpoint")
	table._apply_local_card({"id":"afogar", "seat":0, "target":reserve})
	ck(table._combat_board.has(reserve) and not table._combat_board[reserve].live.shield, "shield cancels resolved Afogar in Retaguarda")
	table._apply_local_card({"id":"afogar", "seat":0, "target":reserve})
	ck(not table._combat_board.has(reserve), "spell destroys unshielded reserve creature")
	quit(failures)
