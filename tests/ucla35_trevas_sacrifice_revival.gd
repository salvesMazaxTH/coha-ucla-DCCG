extends SceneTree
const Stage := preload("res://scenes/ucla35_board.tscn")
const Decks := preload("res://data/ucla35/prebuilts.json")
const Rules := preload("res://scripts/ucla35/dominance_rules.gd")
const Fields := preload("res://scripts/ucla35/battlefield_modifiers.gd")
const Builder := preload("res://scripts/ucla35/local_deck_builder.gd")
const PACT := "pacto_de_mortalha"
const OFFER := "oferenda_ao_vazio"
const REV := "revivente_eterno"
const A := Vector3i(0, Rules.RESERVE, 0)
const B := Vector3i(1, Rules.RESERVE, 0)
const ENEMY := Vector3i(1, 1, 1)
const FILL := "sineiro_sem_pressa"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func game(a: Array, b: Array) -> Control:
	var v := Stage.instantiate()
	root.add_child(v)
	var d: Dictionary = Decks.data.farol
	v.start_match(d.cards, d.domains, d.cards, d.domains, 0, 71)
	v._opening._players[0].hand = a
	v._opening._players[1].hand = b
	v.enable_local_play(true)
	v._accept_hotseat_handoff()
	v._filled = [10,10]
	v._field_rotation.active_effects[0] = ""
	v._field_rotation.active_effects[1] = ""
	return v

func put(v: Control, pos: Vector3i, id := FILL, shield := false) -> void:
	v.set_card_at(pos.x, pos.y, pos.z, CardDB.card(id), 2, {"shield":shield})

func death(v: Control, target: Vector3i) -> void:
	var before: Dictionary = v._combat_board.duplicate()
	v._destroy_from_local_effect(1-target.x,target)
	v._record_combat_deaths(before,v._combat_board)

func fill_owner(v: Control, open: Vector3i) -> void:
	for zone in Rules.FRONT_COUNT + 1:
		for col in Fields.zone_capacity(zone):
			var p := Vector3i(0,zone,col)
			if p != open:
				put(v,p)

func run() -> void:
	var scientist_overlay := CardOverlay.describe("cientista_da_morte", {}, -1, "", 0)
	ck(scientist_overlay.contains("[b][color=#ff9a4a]Ao Ser Destruído um Aliado:[/color][/b] invoque"), "Scientist overlay highlights only the complete trigger in bold orange")
	ck([PACT, OFFER, REV].all(Builder.is_playable), "all three released and selectable")
	var v := game([PACT], [])
	put(v,Vector3i(0,2,0),"cientista_da_morte")
	put(v,A,FILL,true)
	put(v,B)
	put(v,ENEMY)
	ck(v._legal_targets(0,0).has(A) and v._legal_targets(0,0).size() == 2 and v._legal_targets(0,0).all(func(pos): return pos.x == 0), "Pacto accepts only own creatures as the initial choice, including reserve")
	v._selection = 0
	v._on_board_inspected(A.x,A.y,A.z)
	ck(not v._combat_board.has(A) and v._filled[0] == 6 and v._pending_enter_target.get("enter_action","") == "shroud_destroy", "four Momentum and allied sacrifice resolve, even when ally had Shield")
	v._on_board_inspected(B.x,B.y,B.z)
	ck(not v._combat_board.has(B) and v._combat_board.has(ENEMY) and v._pending_enter_target.is_empty(), "second board click destroys only the chosen enemy, including in reserve")
	ck(skeleton_count(v,0,2) == 1, "Pacto sacrifice triggers Scientist once, the enemy death does not")
	v.free()

	v = game([PACT], ["negacao_de_neraqa"])
	put(v,A)
	put(v,B)
	ck(v._play_local_card(0,0,A) and v._combat_board.has(A), "Pacto's sacrifice is part of resolution and can be countered")
	var sid: int = v._priority.stack.back().sid
	ck(v._play_local_card(1,0,sid) and v._combat_board.has(A) and v._combat_board.has(B), "countered Pacto kills nobody")
	v.free()

	v = game(["bola_de_fogo","negacao_de_neraqa"], [OFFER])
	put(v,Vector3i(1,2,0),"cientista_da_morte")
	put(v,B)
	v.set_card_at(ENEMY.x,ENEMY.y,ENEMY.z,CardDB.card(FILL),4)
	ck(v._play_local_card(0,0,ENEMY) and v._priority.offered_seat() == 1, "Oferenda can respond when there is a valid sacrifice")
	v._accept_hotseat_handoff()
	v._selection = 0
	v._refresh_local()
	ck(v._counter_panel.visible and v._counter_rows.get_child_count() == 1, "Oferenda reuses the stack picker")
	v._counter_rows.get_child(0).pressed.emit()
	ck(not v._offering_pick.is_empty() and not v._counter_panel.visible and v._combat_board.has(B), "choosing a stack item prompts for the ally before paying")
	v._on_board_inspected(B.x,B.y,B.z)
	ck(not v._combat_board.has(B) and v._filled[1] == 9 and v._priority.stack.back().id == OFFER, "the sacrifice is paid before the opponent can respond")
	sid = int(v._priority.stack.back().sid)
	ck(v._play_local_card(0,0,sid) and not v._combat_board.has(B), "countering Oferenda does not refund the ally")
	ck(skeleton_count(v,1,2) == 1 and v._combat_board.has(ENEMY), "Oferenda sacrifice triggers Scientist even if the spell is countered")
	v.free()

	v = game(["bola_de_fogo"], [OFFER])
	put(v,B)
	put(v,ENEMY)
	ck(v._play_local_card(0,0,ENEMY), "a new opposing spell goes on the stack")
	sid = int(v._priority.stack.back().sid)
	ck(v._play_local_card(1,0,sid,false,B) and v._priority.stack.is_empty() and v._combat_board[ENEMY].damage == 0, "Oferenda counters the chosen spell itself")
	ck(v._counter_extra({"id":"pacto_de_mortalha","paid_cost":5},OFFER) == 0 and v._counter_extra({"id":"afogar","paid_cost":6},OFFER) == -1 and v._counter_extra({"id":REV,"destroyed_action":"revive_random_field"},OFFER) == -1, "Oferenda accepts up to five and never an automatic trigger")
	v.free()

	v = game([],[])
	put(v,A,REV)
	death(v,A)
	ck(not v._combat_board.has(A) and REV in v._graveyards[0], "Revivente stays in grave immediately after destruction")
	await v.end_turn()
	ck(not v._combat_board.values().any(func(u): return u.definition.get("_ucla35_id","") == REV), "enemy turn start does not revive it")
	await v.end_turn()
	var revivals: Array = v._combat_board.keys().filter(func(pos): return v._combat_board[pos].definition.get("_ucla35_id","") == REV)
	ck(revivals.size() == 1 and revivals[0].x == 0 and revivals[0].y < Rules.FRONT_COUNT and REV not in v._graveyards[0], "return prefers a random allied battlefield space and never duplicates the card")
	if revivals.size() == 1:
		var pos: Vector3i = revivals[0]
		ck(v._combat_board[pos].power == 2 and v._combat_board[pos].live.summoning_sick, "Revivente returns with printed Power, fresh and enjoado")
		death(v,pos)
		ck(not v._combat_board.has(pos) and REV in v._graveyards[0], "second death also waits")
		await v.end_turn()
		await v.end_turn()
		ck(v._combat_board.values().any(func(u): return u.definition.get("_ucla35_id","") == REV) and REV not in v._graveyards[0], "Revivente can return again at the next owner turn")
	v.free()

	v = game([],[])
	v._field_rotation._first = -1
	fill_owner(v,A)
	put(v,A,REV)
	death(v,A)
	await v.end_turn()
	await v.end_turn()
	ck(v._combat_board.has(A) and v._combat_board[A].definition.get("_ucla35_id","") == REV, "full battlefields force a return to own Reserve")
	death(v,A)
	put(v,A)
	await v.end_turn()
	await v.end_turn()
	ck(REV in v._graveyards[0] and v._combat_board[A].definition.get("_ucla35_id","") != REV, "with all own zones full at the scheduled turn the card stays in the Cemetery")
	v.free()

	v = game([],[])
	var other_copy := Vector3i(0,Rules.RESERVE,1)
	put(v,A,REV)
	put(v,other_copy,REV)
	death(v,A)
	death(v,other_copy)
	v._remove_grave_entry(0,0)
	await v.end_turn()
	await v.end_turn()
	ck(v._combat_board.values().filter(func(u): return u.definition.get("_ucla35_id","") == REV).size() == 1 and REV not in v._graveyards[0], "another revival consumes only its own scheduled copy, preserving the other")
	v.free()
	var scientist := "cientista_da_morte"
	v = game([scientist],[])
	var ally_a := Vector3i(0,0,0)
	var ally_b := Vector3i(0,1,1)
	put(v,ally_a)
	put(v,ally_b)
	put(v,ENEMY)
	ck(Builder.is_playable(scientist) and v._play_local_card(0,0,A) and v._combat_board[A].power == 2, "Cientista enters with printed Power two and is in the builder")
	v._online_authority = true
	var before: Dictionary = v._combat_board.duplicate()
	v._destroy_from_local_effect(1,ally_a)
	v._destroy_from_local_effect(1,ally_b)
	v._destroy_from_local_effect(0,ENEMY)
	v._record_combat_deaths(before,v._combat_board)
	var skeleton := "esqueleto_guerreiro"
	var spawned: Array = v._combat_board.keys().filter(func(pos): return v._combat_board[pos].definition.get("_ucla35_id","") == skeleton)
	ck(v._combat_board[A].power == 2 and spawned.size() == 2 and spawned.all(func(pos): return pos.x == 0 and pos.y == Rules.RESERVE), "two allied deaths summon two Skeletons in Scientist's own zone instead of growing")
	var fx_slots: Array = v._online_public_fx.filter(func(e): return e.trigger == "summon_landing" and e.id == skeleton).map(func(e): return e.targets.front())
	ck(fx_slots.size() == 2 and spawned.all(func(pos): return pos in fx_slots), "each true Scientist death-trigger summon emits a glow at its actual slot")
	ck(not Builder.is_playable(skeleton) and bool(CardDB.card(skeleton).get("undraftable")) and not bool(CardDB.card(skeleton).get("token",false)), "Skeleton is a normal undraftable card")
	if not spawned.is_empty():
		death(v,spawned.front())
		ck(skeleton in v._graveyards[0], "a destroyed Skeleton is a real card in the Cemetery")
	var tags: Array[String] = preload("res://scripts/ucla35/visual/card_ability_tags.gd").printed_triggers(CardDB.card(scientist))
	ck(tags == ["Ao Ser Destruído um Aliado"], "the card face prints the full local trigger label")
	put(v,ally_a)
	before = v._combat_board.duplicate()
	v._destroy_from_local_effect(1,A)
	v._destroy_from_local_effect(1,ally_a)
	v._record_combat_deaths(before,v._combat_board)
	ck(not v._combat_board.has(A) and scientist in v._graveyards[0] and v._priority.stack.is_empty(), "Cientista doesn't summon when destroyed alongside the ally")
	v.free()
	var necro := "necrofago_espectral"
	v = game([necro],[])
	var neck := Vector3i(0,Rules.RESERVE,4)
	put(v,Vector3i(0,2,0),scientist)
	put(v,ENEMY)
	put(v,ally_a)
	ck(Builder.is_playable(necro) and not v._legal_targets(0,0).is_empty() and v._legal_targets(0,0).all(func(slot): return slot.y != Rules.RESERVE), "Necrofago can use Destacamento in a controlled field with an ally, but cannot enter an empty reserve")
	var weakest := Vector3i(0,Rules.RESERVE,1)
	var stronger := Vector3i(0,Rules.RESERVE,2)
	v.set_card_at(0,Rules.RESERVE,1,CardDB.card(FILL),1,{"damage":2,"shield":true})
	v.set_card_at(0,Rules.RESERVE,2,CardDB.card(FILL),2)
	ck(v._legal_targets(0,0).has(neck) and v._play_local_card(0,0,neck), "a populated zone enables the card")
	ck(v._combat_board.has(stronger) and not v._combat_board.has(weakest) and v._combat_board.has(ally_a) and v._combat_board[neck].power == 4 and v._filled[0] == 9, "cost one summons Power four and sacrifices the lowest current Power in the entry zone despite Shield")
	ck(skeleton_count(v,0,2) == 1, "Necrofago sacrifice triggers Scientist in another zone")
	v.free()
	v = game([necro],[])
	put(v,ally_a)
	v._next_unit_deploy_turn[0] = int(v._opening.snapshot().turn)
	var field_slot := Vector3i(0,0,1)
	ck(v._legal_targets(0,0).has(field_slot) and v._legal_targets(0,0).all(func(pos): return pos.y == 0), "a direct deployment permit can play Necrofago only into an eligible occupied battlefield")
	ck(v._play_local_card(0,0,field_slot) and not v._combat_board.has(ally_a), "direct play sacrifices in the battlefield, not the reserve")
	v.free()
	v = game([necro],[])
	put(v,weakest)
	put(v,stronger)
	ck(v._play_local_card(0,0,neck) and (v._combat_board.has(weakest) != v._combat_board.has(stronger)), "a tie sacrifices exactly one of the equal-Power allies")
	v.free()
	v = game([],[])
	var center := Vector3i(0,Rules.MIDDLE_FIELD,0)
	put(v,center,scientist)
	for col in range(1,Fields.zone_capacity(Rules.MIDDLE_FIELD)):
		put(v,Vector3i(0,Rules.MIDDLE_FIELD,col))
	put(v,ally_a)
	death(v,ally_a)
	ck(v._combat_board.size() == Fields.zone_capacity(Rules.MIDDLE_FIELD) and not v._combat_board.has(ally_a), "Scientist does not spill summons into another zone when its own is full")
	v.free()
	v = game([],[])
	put(v,A,scientist)
	v.set_card_at(0,0,0,CardDB.card(FILL),2,{"incursion_sacrifice_round":1})
	v.set_card_at(0,1,0,CardDB.card(FILL),2,{"incursion_sacrifice_round":2})
	v._sacrifice_incursion_units(1)
	ck(skeleton_count(v,0,Rules.RESERVE) == 0 and v._combat_board.has(ally_a), "Kaelma does not sacrifice at the first player's turn end")
	v._sacrifice_incursion_units(2)
	ck(skeleton_count(v,0,Rules.RESERVE) == 1 and not v._combat_board.has(ally_a) and v._combat_board.has(Vector3i(0,1,0)), "Kaelma's round-end sacrifice triggers Scientist from another zone")
	v.free()
	v = game([],[])
	put(v,A,scientist)
	put(v,ally_a,"serene")
	ck(v._activate_local_ability(0,"serene_sacrifice",ally_a) and v._combat_board.has(ally_a) and skeleton_count(v,0,Rules.RESERVE) == 0, "sacrificing Serene's Constant is not sacrificing a creature")
	v.free()
	quit(failures)

func skeleton_count(v: Control, seat: int, zone: int) -> int:
	return v._combat_board.keys().filter(func(pos): return pos.x == seat and pos.y == zone and v._combat_board[pos].definition.get("_ucla35_id","") == "esqueleto_guerreiro").size()
