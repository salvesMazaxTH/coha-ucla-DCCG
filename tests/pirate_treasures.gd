extends SceneTree

const B := "baltazar"
const M := "mestre_do_lastro"
const A := "acumulador_do_porao"
const T := "tesouro"
const P := "marujo_bolso_furado"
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
	g.active = 0
	g.priority = 0
	return g

func _unit(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	g.players[p].board.append(c)
	return c

func _settle(g: GameState) -> void:
	g.check_state()
	for i in 16:
		if g.phase == "effect_choice" or (g.stack.is_empty() and g._pending.is_empty()):
			break
		g.pass_priority(g.priority)

func _treasures(g: GameState, p: int = 0) -> int:
	return g.loose_artifacts_named(p, T).size()

func _give_treasure(g: GameState, p: int = 0) -> void:
	g._place_relic(p, Card.new(g._uid(), T, p))

func _hit(g: GameState, pirate: Card, target: Card, amount: int = 1) -> void:
	g.combat_damage = true
	g.deal_combat_damage(target.uid, amount, pirate)
	g.combat_damage = false

func _run() -> void:
	_check(CardDB.card(B).get("rarity") == "mythic" and not DeckDB.counts_as_commander_champion(B), "Baltazar is Mythic and does not count toward the Champion cap")
	var ouro := JSON.parse_string(FileAccess.get_file_as_string("res://data/decks/commander/ouro_a_proa.json")) as Dictionary
	var checked := DeckDB.check_commander_deck(ouro)
	_check(DeckDB.commander_eligible(B) and checked["errors"].is_empty() and checked["deck"].get("commander") == B, "Ouro a Proa remains legal with Baltazar as Commander: " + str(checked["errors"]))
	var new_errors := CardDB.errors().filter(func(e): return "baltazar" in e or "mestre_do_lastro" in e or "acumulador_do_porao" in e)
	_check(new_errors.is_empty(), "new card validation " + str(new_errors))
	_check(DeckDB.commander_card_fits(M, B) and DeckDB.commander_card_fits(P, B) and DeckDB.commander_card_fits("garimpeira_do_veio_cego", B), "Commander accepts both Pirate cards and Mountain generator")

	var g := _game()
	var captain := _unit(g, B, 0)
	var mate := _unit(g, M, 0)
	var pirate := _unit(g, P, 0)
	var enemy := _unit(g, P, 1)
	g.fire_trigger(captain, "on_enter")
	_settle(g)
	_check(_treasures(g) == 2, "entry creates two separate Treasures")
	_check(captain.temp_atk == 1 and pirate.temp_atk == 1 and mate.temp_atk == 0, "batch of two Treasures triggers one +1 each on two distinct other creatures")
	_give_treasure(g, 1)
	_settle(g)
	_check(pirate.temp_atk == 1, "opponent Treasure does not trigger")
	g.players[0]["momentum"] = 0
	var hand_size: int = g.players[0].hand.size()
	_check(g.can_activate(0, captain.uid), "cannon enabled with two Treasures")
	g.activate(0, captain.uid, pirate.uid)
	_check(_treasures(g) == 2, "illegal target spends nothing")
	var view := RemoteState.new()
	view.apply_snapshot(StateView.snapshot(g, 0))
	_check(view.can_activate(0, captain.uid), "online client can select cannon from snapshot")
	g.activate(0, captain.uid, enemy.uid)
	_check(_treasures(g) == 0 and g.players[0].hand.size() == hand_size, "both artifacts sacrificed as payment, no draw")
	_settle(g)
	_check(g.find_unit(enemy.uid) == null and g.atk_of(pirate) == 3, "cannon kills and does not undo the temporary bonus")
	enemy = _unit(g, B, 1)
	_give_treasure(g)
	_check(not g.can_activate(0, captain.uid), "one Treasure insufficient")
	_give_treasure(g)
	_check(not g.can_activate(0, captain.uid), "cannot activate again this turn even with two Treasures")

	g = _game()
	captain = _unit(g, B, 0)
	mate = _unit(g, M, 0)
	pirate = _unit(g, P, 0)
	var doomed := _unit(g, P, 0)
	var mage := _unit(g, P, 0)
	enemy = _unit(g, B, 1)
	g.fire_trigger(captain, "on_turn_end")
	_settle(g)
	_check(_treasures(g) == 0, "no combat damage: no treasure")
	_hit(g, captain, enemy)
	_hit(g, pirate, enemy)
	_hit(g, pirate, enemy)
	_hit(g, mate, enemy)
	_hit(g, doomed, enemy)
	g.return_to_hand(doomed)
	g.deal_damage(enemy.uid, 1, mage)
	g._begin_end_step()
	_settle(g)
	_check(_treasures(g) == 2, "end step counts distinct surviving other Pirates; spell, self and bounced Pirate excluded")
	g.turn += 1
	g.fire_trigger(captain, "on_turn_end")
	_settle(g)
	_check(_treasures(g) == 2, "previous-turn hits not counted")
	g = _game()
	mate = _unit(g, M, 0)
	pirate = _unit(g, P, 0)
	_give_treasure(g)
	_settle(g)
	_check(pirate.temp_atk == 1 and mate.temp_atk == 0, "with only one other ally there is one buff")
	_give_treasure(g)
	_settle(g)
	_check(pirate.temp_atk == 2, "separate Treasure entry fires again")
	g._finish_turn()
	_check(pirate.temp_atk == 0, "temporary Attack clears at real turn end")

	g = _game()
	pirate = _unit(g, P, 0)
	var goblin := _unit(g, "goblin_das_brasas", 0)
	var unsuitable := _unit(g, "serene", 0)
	var accumulator := Card.new(g._uid(), A, 0, "hand")
	g._summon(0, accumulator, false, 0, {}, true, -1, true)
	_check(g.phase == "enter_target", "Acumulador asks the player which ally")
	g.choose_enter_target(0, unsuitable.uid)
	g.choose_enter_target(0, accumulator.uid)
	_check(g.phase == "enter_target", "rejects nontribal ally and the source itself")
	var choices := g.valid_targets(0, "other_ally_unit", accumulator.uid, false, CardDB.card(A)["effects"])
	_check(choices.has(pirate.uid) and choices.has(goblin.uid), "only other Pirates and Goblins qualify")
	g.choose_enter_target(0, pirate.uid)
	_settle(g)
	_check(g.atk_of(pirate) == 2 and "Constante" in CardView.granted_constant_text(pirate.to_dict()), "grant exists in public card text even with zero Treasures")
	_give_treasure(g)
	_give_treasure(g)
	g.refresh_scaling()
	_check(g.atk_of(pirate) == 4 and g.atk_of(goblin) == 2, "only chosen ally gets live scaling")
	g.return_to_hand(accumulator)
	g.destroy_relic(g.loose_artifacts_named(0, T)[0])
	g.refresh_scaling()
	_check(g.atk_of(pirate) == 3, "bonus tracks gold spent and survives loss of grant source")
	g.return_to_hand(pirate)
	g.players[0].hand.erase(pirate)
	g._summon(0, pirate, false, 0)
	g.refresh_scaling()
	_check(g.atk_of(pirate) == 3, "permanent grant survives return to hand and replay")
	pirate.silence()
	g.refresh_scaling()
	_check(g.atk_of(pirate) == 2 and CardView.granted_constant_text(pirate.to_dict()).is_empty(), "silence removes the granted ability")
	for id in [B, M, A, "gobtur_rei_do_ouro"]:
		var art := String(CardDB.card(id).get("art", ""))
		_check(not art.is_empty() and CardView.texture(art) != null and CardView.thumbnail(art).get_size() == Vector2(256, 384), "installed portrait and thumbnail: " + id)
	var king_id := "gobtur_rei_do_ouro"
	var king_errors := CardDB.errors().filter(func(e): return king_id in e)
	_check(king_errors.is_empty() and DeckDB.commander_card_fits(king_id, B), "Gobtur legal in Baltazar; catalog: " + str(king_errors))
	g = _game()
	var king := _unit(g, king_id, 0)
	pirate = _unit(g, P, 0)
	enemy = _unit(g, P, 1)
	g.fire_trigger(king, "on_enter")
	_settle(g)
	_check(_treasures(g) == 1, "Gobtur entry creates one Treasure")
	g.destroy_relic(g.loose_artifacts_named(0, T)[0])
	_settle(g)
	_check(g.phase != "effect_choice", "destroying Treasure is not sacrificing it")
	_give_treasure(g)
	var treasure := g.loose_artifacts_named(0, T)[0]
	var next_draw: Card = g.players[0]["deck"].back()
	g.players[0]["mana_sources"] = [false]
	g.players[0]["temporary_mana"] = 0
	g.players[0]["battery"] = 3
	g._sync_mana(0)
	_check(not g.can_activate(0, treasure.uid), "Treasure draw cannot be paid with only Battery")
	g.activate(0, treasure.uid)
	_check(_treasures(g) == 1, "rejected activation keeps Treasure")
	g.players[0]["mana_sources"] = [true]
	g._sync_mana(0)
	g.active = 1
	_check(not g.can_activate(0, treasure.uid), "Treasure remains Slow even with priority on the opponent turn")
	g.active = 0
	_check(g.can_activate(0, treasure.uid), "one Momentum enables own main-phase Treasure draw")
	g.activate(0, treasure.uid)
	_check(_treasures(g) == 0 and g.players[0]["momentum"] == 0, "draw costs one Momentum and sacrifices Treasure before resolution")
	_settle(g)
	_check(g.phase == "effect_choice" and g.effect_choice_targets(0).has(pirate.uid) and not g.effect_choice_targets(0).has(enemy.uid), "Treasure activation triggers Gobtur with ally choices")
	g.choose_effect_option(0, 0, pirate.uid)
	_check(g.phase == "effect_choice" and pirate.shield and not g.effect_choice_targets(0).has(pirate.uid), "second choice cannot pick first creature again")
	g.choose_effect_option(0, 0, pirate.uid)
	_check(g.phase == "effect_choice" and not king.shield, "server rejects a duplicate pick")
	g.choose_effect_option(0, 0, king.uid)
	_settle(g)
	_check(g.phase != "effect_choice" and king.shield and pirate.shield, "two distinct allies get Shield")
	_check(g.players[0]["hand"].has(next_draw) and next_draw.cost_mod == -1, "draw keeps the permanent discount")
	g.players[0]["mana_sources"] = [true]
	g._sync_mana(0)
	_give_treasure(g)
	g.activate(0, g.loose_artifacts_named(0, T)[0].uid)
	_settle(g)
	_check(g.phase != "effect_choice", "second Treasury sacrifice in the same turn does not trigger")

	g = _game()
	king = _unit(g, king_id, 0)
	captain = _unit(g, B, 0)
	enemy = _unit(g, B, 1)
	_give_treasure(g)
	_give_treasure(g)
	g.activate(0, captain.uid, enemy.uid)
	_settle(g)
	_check(g.phase == "effect_choice" and _treasures(g) == 0, "cannon payment triggers once after both Treasures leave")
	g.choose_effect_option(0, 0, captain.uid)
	if g.phase == "effect_choice":
		g.choose_effect_option(0, 1)
	_settle(g)
	_check(g.phase != "effect_choice" and captain.shield and not king.shield and g.hp_left(enemy) == 1, "second Shield can be skipped and cannon still resolves")

	g = _game()
	king = _unit(g, king_id, 0)
	g.active = 1
	_give_treasure(g)
	var foreign_cost := g.loose_artifacts_named(0, T)[0]
	g.destroy_relic(foreign_cost)
	g.record_artifact_sacrifice(foreign_cost)
	_settle(g)
	_check(g.phase != "effect_choice" and not king.shield, "no trigger during another player's turn")

	var split_id := "a_parte_de_cada_um"
	var split_errors := CardDB.errors().filter(func(e): return split_id in e)
	_check(split_errors.is_empty(), "A Parte de Cada Um passes catalog validation")
	for has_pirate: bool in [true, false]:
		g = _game()
		g.players[0]["momentum"] = 6
		g.players[0]["deck"].clear()
		var untouched := Card.new(g._uid(), "serene", 0, "deck")
		g.players[0]["deck"].append(untouched)
		for card_id in ["vael", "goblin_das_brasas", "frenesi_escarlate", P if has_pirate else "naelys"]:
			g.players[0]["deck"].append(Card.new(g._uid(), card_id, 0, "deck"))
		var top: Card = g.players[0]["deck"].back()
		var split := Card.new(g._uid(), split_id, 0, "hand")
		g.players[0]["hand"].append(split)
		g.play_card(0, split.uid)
		for i in 16:
			if g.phase == "search" or g.stack.is_empty():
				break
			g.pass_priority(g.priority)
		_check(g.phase == "search" and _treasures(g) == 1 and g.pending_search.get("looked_cards", []).size() == 4, "spell makes one Treasure before checking four cards (pirate: " + str(has_pirate) + ")")
		if g.phase != "search":
			continue
		var choices_in_deck: Array = g.pending_search["cards"]
		_check(choices_in_deck.size() == (1 if has_pirate else 0), "only a Pirate within the four can be taken")
		g.choose_search(0, top.uid if has_pirate else 0)
		_check(g.players[0]["deck"].back() == untouched and g.players[0]["hand"].has(top) == has_pirate, "valid Pirate enters hand; unchosen cards go to bottom even on miss")

	quit(failures)
