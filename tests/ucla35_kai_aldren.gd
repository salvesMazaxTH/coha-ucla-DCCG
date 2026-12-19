extends SceneTree
const Board := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func run() -> void:
	var kai := CardDB.card("kai")
	var aldren := CardDB.card("aldren_bastiao_dos_vivos")
	ck(kai.power == 3 and kai.cost == 3 and kai.ucla35_rush_cost == 2, "Kai data")
	ck(aldren.power == 5 and aldren.cost == 6 and aldren.keywords.has("inabalavel"), "Aldren data")
	for paid: bool in [false, true]:
		var view := Board.instantiate()
		root.add_child(view)
		view.start_match(Decks.data.brasa.cards,Decks.data.brasa.domains,Decks.data.farol.cards,Decks.data.farol.domains,0,12)
		view._opening._players[0].hand = ["kai"]
		view._opening._players[1].hand = []
		view._show_opening(view._opening.snapshot())
		view.enable_local_play()
		var reserve := Vector3i(0,3,0)
		var ally := Vector3i(0,3,1)
		var ally2 := Vector3i(0,3,3)
		var sick := Vector3i(0,3,2)
		var field := Vector3i(0,0,1)
		view.set_card_at(0,3,1,CardDB.card("lobo_de_tapete"),2,{"exhausted":true,"summoning_sick":false})
		view.set_card_at(0,3,2,CardDB.card("cervo_musgoso"),2,{"summoning_sick":true})
		view.set_card_at(0,3,3,CardDB.card("estrondador_igneo"),3,{"exhausted":true,"summoning_sick":false})
		view.set_card_at(0,0,1,CardDB.card("batedor_das_cinzas"),1,{"exhausted":true,"summoning_sick":false})
		view._filled[0] = 5
		view._selection = 0
		ck(view._play_local_card(0,0,reserve,paid), "Kai played")
		while view._animating_entry > 0:
			await process_frame
		ck(view._filled[0] == (0 if paid else 2) and bool(view._combat_board[reserve].live.get("summoning_sick",false)) != paid, "Kai payment/readiness")
		if paid:
			ck(view._effect_candidates(view._pending_enter_target) == [ally,ally2] and not view._choose_enter_target(sick) and not view._choose_enter_target(field), "only other exhausted allies in reserve")
			ck(view._choose_enter_target(ally), "choose ally to ready")
		ck(bool(view._combat_board[ally].live.get("exhausted",false)) != paid and view._combat_board[ally2].live.exhausted and view._combat_board[field].live.exhausted, "exactly one ally readied and only if paid")
		if paid:
			ck(view._move_unit(reserve,Vector3i(0,0,0)), "Kai can advance on the same turn")
			while view._animating_entry > 0:
				await process_frame
			ck(view._move_unit(ally,Vector3i(0,1,0)), "readied ally can advance in the other field on the same turn")
		view.queue_free()
		await process_frame
	var stage := Board.instantiate()
	root.add_child(stage)
	stage.start_match(Decks.data.farol.cards,Decks.data.farol.domains,Decks.data.brasa.cards,Decks.data.brasa.domains,0,12)
	stage.enable_local_play()
	var guard := Vector3i(0,0,0)
	var sheltered := Vector3i(0,0,1)
	var elsewhere := Vector3i(0,1,0)
	stage.set_card_at(0,0,0,aldren,5)
	stage.set_card_at(0,0,1,CardDB.card("sineiro_sem_pressa"),2)
	stage.set_card_at(0,1,0,CardDB.card("vigia_do_primeiro_sino"),3)
	var state: Dictionary = stage._combat_board
	stage._apply_local_card({"id":"bola_de_fogo","seat":1,"target":guard})
	ck(state[guard].damage == 0 and not state[guard].live.get("damage_guard_used",false), "direct hit immune, does not spend guard")
	stage._apply_local_card({"id":"bola_de_fogo","seat":1,"target":elsewhere})
	ck(state[elsewhere].damage == 2 and not state[guard].live.get("damage_guard_used",false), "other field not guarded")
	stage._apply_local_card({"id":"bola_de_fogo","seat":1,"target":sheltered})
	ck(state[sheltered].damage == 0 and state[guard].damage == 0 and state[guard].live.damage_guard_used, "first damage redirected and nullified")
	stage._resolve_move_effect({"move_action":"damage_if_precontrolled","source":Vector3i(1,0,0),"target":sheltered,"id":"ronan","amount":1})
	ck(state[sheltered].damage == 1, "second hit of turn passes, including Ronan route")
	stage._combat_board = Rules.settle(state,[0,0],1).board
	state = stage._combat_board
	stage._apply_local_card({"id":"bola_de_fogo","seat":1,"target":sheltered})
	ck(state[sheltered].damage == 1 and state[guard].live.damage_guard_used, "guard rearmed at end of turn while earlier damage remains")
	stage._apply_local_card({"id":"julgamento_da_era_afogada","seat":1,"target":null})
	ck(not state.has(guard) and not state.has(sheltered), "direct destruction bypasses Inabalavel and guard")
	quit(failures)
