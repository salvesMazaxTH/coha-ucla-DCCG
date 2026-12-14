extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func put(g: GameState, card_id: String) -> Card:
	var c := Card.new(g._uid(), card_id, 0, "board")
	c.enter_board(false)
	g.players[0]["board"].append(c)
	return c

func _run() -> void:
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.summon_window = false
	g.stack.clear()
	g.turn = 5
	g.players[0]["momentum"] = 3
	var w := put(g, "lobo_de_tapete")
	var m := put(g, "dona_marta_a_morte")
	var cons: Dictionary = CardDB.card("consagracao")["effects"][0]
	var ctx := EffectContext.new(g, 0)
	ctx.source_card_id = "consagracao"
	EffectRegistry.parse(cons).apply(ctx, w.uid)
	EffectRegistry.parse(cons).apply(ctx, m.uid)
	ck(w.counters == 1 and w.atk == 2 and w.hp == 3, "Consagracao places a real marker")
	ck(m.counters == 2 and m.atk == 6 and m.hp == 6, "tribal rider adds the second marker even to Marta")
	m.add_lasting_growth(3, 3)
	g.return_to_hand(m)
	ck(m.counters == 0 and m.lasting_growth_atk == 3, "external markers are cleared; Marta's own growth is not")
	g.players[0]["hand"].erase(m)
	g._summon(0, m, false, 0, {}, false, -1, false, true)
	ck(m.atk == 7 and m.hp == 7, "only Marta's lasting growth rebuilds on reentry")

	EffectRegistry.parse({"action": "buff", "target": "ally_unit", "atk": 1}).apply(ctx, w.uid)
	EffectRegistry.parse({"action": "buff", "target": "ally_unit", "atk": 2, "hp": 2, "temp": true}).apply(ctx, w.uid)
	ck(w.counters == 1 and w.temp_atk == 2 and w.temp_hp == 2, "temporary and one-stat buffs are not markers")
	var mirror := Card.from_dict(w.to_dict(), "board", 0)
	ck(mirror.counters == 1 and mirror.atk == w.atk, "marker count and stats survive snapshot")
	w.fragments = 2
	w.dot_markers = {"sangramento": 2}
	w.unripe_dot_markers = {"sangramento": 1}
	w.frozen = 2
	w.stunned = 1
	w.tide_mark = true
	w.condemned_turn = 6
	g.return_to_hand(w)
	ck(w.zone == "hand" and w.counters == 0 and w.fragments == 0 and w.frozen == 0 and w.stunned == 0 and w.dot_markers.is_empty() and w.unripe_dot_markers.is_empty() and not w.tide_mark and w.condemned_turn == 0, "markers clear immediately on leaving, not only on reentry")
	ck(not str(w.stat_sources).contains("counters"), "no stale +1/+1 provenance")
	g.players[0]["hand"].erase(w)
	g._summon(0, w, false, 0, {}, false, -1, false, true)
	ck(w.atk == 2 and w.hp == 2 and w.temp_atk == 0 and w.counters == 0, "ordinary one-stat bonus survives hand as before")
	w.add_counters(3)
	var uid := w.uid
	g.transform_into(w, "lobo_do_ultimo_pedaco", false)
	ck(w.uid == uid and w.zone == "board" and w.counters == 3 and w.atk == 7 and w.hp == 4, "in-place transform keeps markers and accounts for ordinary bonuses separately")
	g.banish_unit(w)
	ck(w.counters == 0 and w.atk == 4 and w.hp == 1 and w.zone == "banished", "banishment clears markers and their raw stats")

	var volt := put(g, "voltexz")
	var thunk: Dictionary = CardDB.card("voltexz")["effects"][1]
	var volt_ctx := EffectContext.new(g, 0)
	volt_ctx.self_uid = volt.uid
	g._run_effects(volt_ctx, [thunk])
	ck(m.counters == 4 and m.rapidez >= 1 and volt.counters == 0, "scaling effect keeps Rapidez and other-allies filter")

	var summon: Dictionary = CardDB.card("thalvaressa")["activated"]["effects"][0]
	EffectRegistry.parse(summon).apply(ctx, 0)
	var token: Card
	for c in g.players[0]["board"]:
		if c.card_id == "mudinha_do_dossel":
			token = c
	ck(token != null and token.counters == 1 and token.atk == 1 and token.hp == 2, "Thalvaressa token enters with a marker, not changed base stats")

	var bly := put(g, "blyskartri")
	bly.trigger_counts = {"every_1": 1, "internal": 3}
	g.return_to_hand(bly)
	ck(not bly.trigger_counts.has("every_1") and bly.trigger_counts.has("internal"), "Impulso clears on exit without touching internal counters")

	# Explicit copies duplicate markers; a fresh copy does not.
	m.add_counters(2)
	EffectRegistry.parse({"action": "summon_copy", "target": "ally_unit", "suppress_on_enter": true}).apply(ctx, m.uid)
	var exact_copy: Card = g.players[0]["board"].back()
	ck(exact_copy.uid != m.uid and exact_copy.counters == m.counters, "exact copy gets an independent copy of the markers")
	EffectRegistry.parse({"action": "summon_copy", "target": "ally_unit", "suppress_on_enter": true, "clean_copy": true}).apply(ctx, m.uid)
	var clean_copy: Card = g.players[0]["board"].back()
	ck(clean_copy.uid != exact_copy.uid and clean_copy.counters == 0, "clean copy has no markers")

	# Hermes sees the Veneno carried at death even after the dead card was reset.
	put(g, "hermes_pragueiro")
	var dying := Card.new(g._uid(), "lobo_de_tapete", 1, "board")
	var receiver := Card.new(g._uid(), "lobo_do_ultimo_pedaco", 1, "board")
	dying.enter_board(false)
	receiver.enter_board(false)
	g.players[1]["board"].append_array([dying, receiver])
	dying.dot_markers = {"veneno": 3}
	dying.add_counters(2)
	EffectRegistry.parse({"action": "destroy", "target": "enemy_unit"}).apply(ctx, dying.uid)
	g.check_state()
	for i in 20:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	ck(dying.zone == "graveyard" and dying.dot_markers.is_empty() and dying.counters == 0 and int(receiver.dot_markers.get("veneno", 0)) == 3, "death clears the corpse but Hermes's explicit inheritance still works")
	_run_zone_caps()
	_run_silence()
	quit(failures)

func _run_silence() -> void:
	var g := GameState.new("fogo", "agua", 81)
	var unit := put(g, "lobo_da_serra_muda")
	var base_atk := unit.atk
	var base_hp := unit.hp
	unit.add_counters(2, "consagracao")
	unit.damage = 1
	unit.dot_markers = {"veneno": 2, "sangramento": 1}
	unit.frozen = 1
	EffectRegistry.parse({"action": "silence", "target": "any_unit"}).apply(EffectContext.new(g, 1), unit.uid)
	ck(unit.is_silenced() and unit.counters == 0 and unit.atk == base_atk and unit.hp == base_hp and not unit.to_dict().has("counters"), "Silence removes +1/+1 markers, stats, and the serialized badge count")
	ck(unit.dot_markers == {"veneno": 2, "sangramento": 1} and unit.frozen == 1 and unit.damage == 1, "Silence does not erase poison, bleeding, freezing, or damage")
	g.banish_unit(unit)
	ck(unit.zone == "banished" and unit.atk == base_atk and unit.hp == base_hp, "later zone change does not subtract already-removed markers")

	var fresh := put(g, "lobo_da_serra_muda")
	fresh.add_counters(3)
	EffectRegistry.parse({"action": "silence", "target": "any_unit"}).apply(EffectContext.new(g, 1), fresh.uid)
	EffectRegistry.parse({"action": "put_counters", "target": "ally_unit", "amount": 1}).apply(EffectContext.new(g, 0), fresh.uid)
	ck(fresh.is_silenced() and fresh.counters == 1 and fresh.atk == base_atk + 1 and fresh.hp == base_hp + 1, "later effects can still place new markers on an already Silenced card")


func _settle_stack(g: GameState) -> void:
	g.check_state()
	for i in 30:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func _run_zone_caps() -> void:
	var g := GameState.new("fogo", "agua", 71)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.summon_window = false
	g.stack.clear()
	g.turn = 5
	var geodo := put(g, "geodo_vivo")
	var morwenna := put(g, "morwenna_raiz_podre")
	var ctx := EffectContext.new(g, 0)
	ctx.source_card_id = "consagracao"
	var external := EffectRegistry.parse({"action": "put_counters", "amount": 5, "target": "ally_unit"})
	external.apply(ctx, geodo.uid)
	external.apply(ctx, morwenna.uid)
	for i in 3:
		g.turn += 1
		g.deal_damage(geodo.uid, 1, null)
		_settle_stack(g)
	ck(geodo.counters == 7 and geodo.atk == 9 and geodo.hp == 12, "Geodo grants only two real markers across turns, independent of other sources")
	var geodo_snapshot := Card.from_dict(geodo.to_dict(), "board", 0)
	ck(int(geodo_snapshot.zone_capped_uses.get("geodo_vivo:0", 0)) == 2, "Geodo lifetime cap survives a state snapshot")
	for i in 5:
		var ally := put(g, "lobo_de_tapete")
		EffectRegistry.parse({"action": "destroy", "target": "any_unit"}).apply(ctx, ally.uid)
		_settle_stack(g)
	ck(morwenna.counters == 9 and morwenna.atk == 10 and morwenna.hp == 13, "Morwenna grants only four real markers even after five allied deaths")

	for unit: Card in [geodo, morwenna]:
		g.return_to_hand(unit)
		ck(unit.zone == "hand" and unit.counters == 0 and unit.zone_capped_uses.is_empty(), unit.card_id + " clears markers and the cap on exit")
		g.players[0]["hand"].erase(unit)
		g._summon(0, unit, false, 0, {}, false, -1, false, true)

	g.deal_damage(geodo.uid, 1, null)
	_settle_stack(g)
	var another_ally := put(g, "lobo_de_tapete")
	EffectRegistry.parse({"action": "destroy", "target": "any_unit"}).apply(ctx, another_ally.uid)
	_settle_stack(g)
	ck(geodo.counters == 1 and morwenna.counters == 1, "returning to play restores both grants")
	g.deal_damage(geodo.uid, 1, null)
	g.check_state()
	var was_queued: bool = not g.stack.is_empty()
	g.return_to_hand(geodo)
	g.players[0]["hand"].erase(geodo)
	g._summon(0, geodo, false, 0, {}, false, -1, false, true)
	_settle_stack(g)
	ck(was_queued and geodo.counters == 0 and geodo.zone_capped_uses.is_empty(), "a previous stay's queued trigger cannot add a marker to the new stay")
	EffectRegistry.parse({"action": "destroy", "target": "any_unit"}).apply(ctx, morwenna.uid)
	_settle_stack(g)
	ck(g.players[0]["board"].any(func(c: Card) -> bool: return c.card_id == "broto_zumbi"), "Morwenna still summons Broto Zumbi on death")
