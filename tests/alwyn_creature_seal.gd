extends SceneTree

const ALWYN := "lorde_alwyn_severyn"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	print(("PASS " if value else "FAIL ") + label)
	if not value:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()
	for player in g.players:
		player.leader_id = "mali_magarc"
	return g

func _unit(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c

func _settle_stack(g: GameState) -> void:
	g.check_state()
	for i in 16:
		if g.phase in ["effect_choice", "search"] or g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func _run() -> void:
	var data := CardDB.card(ALWYN)
	_check(CardDB.errors().is_empty(), "catalog: " + str(CardDB.errors()))
	_check(data.get("cost") == 10 and data.get("atk") == 10 and data.get("hp") == 12 and CardDB.flavor_lines(data).size() == 3, "card stats and three flavors")
	var g := _game()
	var alwyn := _unit(g, ALWYN, 0)
	var own := _unit(g, "serene", 0)
	var enemy := _unit(g, "serene", 1)
	var earlier := _unit(g, "serene", 1)
	g.banish_unit(earlier)
	g.flush_events()
	g.fire_trigger(alwyn, "on_enter")
	_settle_stack(g)
	_check(g.sealed_creatures(alwyn.uid).size() == 2 and own.zone == "banished" and enemy.zone == "banished", "entry resolves against both sides")
	_check(earlier.sealed_by_uid == 0 and not g.can_attack(alwyn), "existing exile is untouched and Alwyn cannot attack")
	var shown: Array = StateView.snapshot(g, 1).players[0].banished
	_check(shown.any(func(c): return c.get("sealed_by_uid") == alwyn.uid and c.get("card_id") == own.card_id), "sealed former board cards remain public")
	var damage := g.deal_damage(alwyn.uid, 99, null)
	g.check_state()
	_check(g.find_unit(alwyn.uid) == alwyn and damage == 0, "Indestrutível prevents lethal damage")
	g._start_turn(0, false)
	_settle_stack(g)
	_check(g.phase == "effect_choice" and g.decider() == 0, "own upkeep presents optional release")
	if g.phase == "effect_choice":
		g.choose_effect_option(0, 1)
	_check(g.has_creature_seal(alwyn.uid), "keep preserves seal")
	g._start_turn(0, false)
	_settle_stack(g)
	if g.phase == "effect_choice":
		g.choose_effect_option(0, 0)
	_check(not g.has_creature_seal(alwyn.uid) and own.zone == "board" and enemy.zone == "board" and earlier.zone == "banished", "upkeep release restores only linked units")
	alwyn.sick = false
	alwyn.exhausted = false
	_check(g.can_attack(alwyn), "Alwyn attacks again after release")
	for remove_by_banish in [false, true]:
		g = _game()
		alwyn = _unit(g, ALWYN, 0)
		enemy = _unit(g, "serene", 1)
		g.seal_other_creatures(alwyn)
		if remove_by_banish:
			g.banish_unit(alwyn)
		else:
			g.return_to_hand(alwyn)
		_check(enemy.zone == "board" and not g.has_creature_seal(alwyn.uid), "automatic release on " + ("banish" if remove_by_banish else "bounce"))
	g = _game()
	alwyn = _unit(g, ALWYN, 0)
	enemy = _unit(g, "serene", 1)
	g.seal_other_creatures(alwyn)
	for i in 30:
		if not g.has_free_slot(1):
			break
		_unit(g, "serene", 1)
	g.release_creature_seal(alwyn)
	_check(enemy.zone == "hand" and not g.has_creature_seal(alwyn.uid), "full board sends returning card to owner's hand")
	quit(1 if failures > 0 else 0)
