extends SceneTree

const ID := "rito_do_ultimo_repouso"
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	var data := CardDB.card(ID)
	_check(CardDB.errors().is_empty(), "catalog validates: %s" % [CardDB.errors()])
	_check(data.get("set") == 3 and data.get("cost") == 1 and data.get("speed") == "lento"
		and data.get("essence") == "devocao" and data.get("rarity") == "uncommon", "card metadata")
	for grave_size: int in [0, 1, 3]:
		var g := GameState.new("fogo", "agua", 193)
		g.mulligan(0, [])
		g.mulligan(1, [])
		g.phase = "main"
		g.step = "main1"
		g.window = ""
		g.summon_window = false
		g.stack.clear()
		var p := g.active
		var q := g.opponent(p)
		g.priority = p
		var spell := Card.new(g._uid(), ID, p, "hand")
		g.players[p]["hand"].append(spell)
		g.players[p]["mana_sources"] = [true]
		var own := Card.new(g._uid(), "estilhaco_gelido", p, "graveyard")
		g.players[p]["graveyard"] = [own]
		g.players[q]["graveyard"] = []
		var enemies: Array[Card] = []
		for i in grave_size:
			var c := Card.new(g._uid(), "estilhaco_gelido", q, "graveyard")
			enemies.append(c)
			g.players[q]["graveyard"].append(c)
		var enemy_before := int(g.players[q]["leader_max"]) - 8
		var caster_before := int(g.players[p]["leader_max"]) - 8
		g.players[q]["leader_hp"] = enemy_before
		g.players[p]["leader_hp"] = caster_before
		_check(g.can_play(p, spell.uid) == (grave_size > 0), "legal play iff opponent grave has a card (%d)" % grave_size)
		if grave_size == 0:
			_check(g.play_card(p, spell.uid).is_empty() and spell.zone == "hand", "cannot cast with only friendly grave cards")
			continue
		g.play_card(p, spell.uid)
		for i in 32:
			if g.phase == "search" or g.stack.is_empty():
				break
			g.pass_priority(g.priority)
		_check(g.phase == "search" and g.decider() == p, "caster picks while resolving")
		_check(g.pending_search.get("cards", []).size() == grave_size, "only cards in opponent grave are eligible")
		_check(g.choose_search(q, enemies[0].uid).is_empty(), "opponent cannot pick")
		_check(g.choose_search(p, own.uid).is_empty() and g.choose_search(p, 0).is_empty(), "friendly or declined picks are rejected")
		var pick_events := g.choose_search(p, enemies[0].uid)
		if grave_size > 1:
			_check(not pick_events.is_empty(), "first pick is broadcast online and refreshes the local UI")
			_check(g.phase == "search" and enemies[0].zone == "graveyard" and g.players[q]["leader_hp"] == enemy_before, "first pick moves nothing and does not heal")
			_check(g.choose_search(p, enemies[0].uid).is_empty(), "cannot pick same instance twice")
			g.choose_search(p, enemies[2].uid)
			_check(enemies[1].zone == "graveyard" and enemies[2].zone == "banished", "second chosen card is banished, unchosen card is untouched")
		_check(enemies[0].zone == "banished" and enemies[0] in g.players[q]["banished"] and own.zone == "graveyard", "banishes only chosen enemy cards")
		_check(g.phase != "search" and g.stack.is_empty() and spell.zone == "graveyard", "resolution continues and spell reaches caster's grave")
		_check(g.players[q]["leader_hp"] == enemy_before + 3 and g.players[p]["leader_hp"] == caster_before, "only the enemy Leader heals, once")
	quit(1 if failures else 0)
