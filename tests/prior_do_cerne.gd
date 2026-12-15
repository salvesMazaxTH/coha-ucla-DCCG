extends SceneTree

const Relations = preload("res://scripts/ui/card_relations.gd")
const PRIOR := "prior_do_cerne"
const NOVICE := "novico_do_cerne"
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func unit(g: GameState, player: int, id: String) -> Card:
	var card := Card.new(g._uid(), id, player, "board")
	card.enter_board(false)
	g.players[player]["board"].append(card)
	return card


func settle(g: GameState) -> void:
	g.check_state()
	for i in 30:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)


func _run() -> void:
	var errs := str(CardDB.errors())
	check(not errs.contains(PRIOR) and not errs.contains(NOVICE), "card data validates")
	check(Relations.for_card(PRIOR).any(func(link): return link["id"] == NOVICE and link["label"] == "Ficha"), "Novice is linked as Ficha in the overlay")
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.turn = 5
	g.active = 1
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.summon_window = false
	g.stack.clear()
	g.players[0]["mana_sources"] = [true, true, true]
	g.players[0]["momentum"] = 3
	var prior := unit(g, 0, PRIOR)
	check(prior.shield, "Prior enters with Escudo")
	g.fire_trigger(prior, "on_enter")
	settle(g)
	check(g.players[0]["board"].size() == 2, "Ao Entrar invokes one token")
	var novice: Card = g.players[0]["board"][1] if g.players[0]["board"].size() > 1 else unit(g, 0, NOVICE)
	check(novice.card_id == NOVICE and novice.atk == 1 and novice.hp == 2 and novice.data().get("tribe") == ["planta"], "Noviço is a 1/2 Planta token")
	var nonblocker := unit(g, 0, NOVICE)
	var enemy := unit(g, 1, "lobo_da_serra_muda")
	var combat := g.combat_system()
	check(not g.can_activate(0, prior.uid), "no ability without a declared block")
	combat.blocker_assignments[novice.uid] = [enemy.uid]
	var effects: Array = CardDB.card(PRIOR)["activated"]["effects"]
	check(g.valid_targets(0, "other_ally_unit", prior.uid, false, effects) == [novice.uid],
		"only the declared allied blocker is legal")
	g.priority = 0
	check(not g.activate(0, prior.uid, novice.uid).is_empty(), "instant activation succeeds")
	settle(g)
	check(not prior.shield and novice.shield and not nonblocker.shield, "same Escudo moves, is not copied")
	check(not g.can_activate(0, prior.uid), "activation is unavailable again this turn")
	combat.damage_dealt = true
	combat.finish_combat()
	check(novice.counters == 1 and novice.atk == 2 and novice.hp == 3, "surviving blocker gets a +1/+1 marker")
	check(not prior.shield, "Prior does not regain its shield immediately")
	g.bus().emit(GameEvent.new("turn_ended", 0))
	settle(g)
	check(not prior.shield, "own turn end does not trigger")
	g.bus().emit(GameEvent.new("turn_ended", 1))
	settle(g)
	check(prior.shield, "enemy turn end restores Prior's shield")
	g.flush_events()
	g.bus().emit(GameEvent.new("turn_ended", 1))
	settle(g)
	check(not g.flush_events().any(func(event): return event.get("uid") == prior.uid and event.get("type") in ["trigger", "buff"]), "already shielded Prior stays quiet")
	g.turn += 1
	prior.shield = false
	g.bus().emit(GameEvent.new("turn_ended", 1))
	settle(g)
	check(not prior.shield, "surviving block history does not leak across turns")
	prior.shield = true
	novice.shield = false
	combat.blocker_assignments[novice.uid] = [enemy.uid]
	combat.damage_dealt = true
	check(not g.meets_unit_requirement(novice.uid, "other_ally_unit", effects, prior.uid), "too late after damage")
	combat.damage_dealt = false
	var context := EffectContext.new(g, 0)
	context.self_uid = prior.uid
	EffectRegistry.parse(effects[0]).apply(context, novice.uid)
	g.players[0]["board"].erase(novice)
	g._move(novice, "hand")
	g.players[0]["hand"].erase(novice)
	g._move(novice, "board")
	novice.enter_board(false)
	g.players[0]["board"].append(novice)
	combat.damage_dealt = true
	combat.finish_combat()
	check(novice.counters == 0 and not combat.other_ally_survived_block(prior), "left and returned blocker does not count as surviving")
	quit(1 if failures else 0)
