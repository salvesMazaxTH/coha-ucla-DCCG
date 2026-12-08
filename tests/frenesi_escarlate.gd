extends SceneTree

const ID := "frenesi_escarlate"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	var cd := CardDB.card(ID)
	_check(CardDB.errors().is_empty() and cd.get("cost") == 2 and cd.get("speed") == "instantaneo" and cd.get("rarity") == "uncommon" and not cd.has("tribute") and not cd.has("extra_cost"), "Incomum instant, costs 2 without Tributo")
	_check(ResourceLoader.exists("res://assets/portraits/" + cd.art) and ResourceLoader.exists("res://assets/portrait_thumbs/" + cd.art), "both original art sizes are imported")
	var g := GameState.new("fogo", "agua", 343)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "combat"
	g.window = "blockers_response"
	g.stack.clear()
	var p := g.opponent(g.active)
	var q := g.active
	g.priority = p
	g.players[p]["mana_sources"] = [true, true, true]
	g.players[p]["temporary_mana"] = 0
	g.players[p]["battery"] = 1
	g._sync_mana(p)
	var spell := Card.new(g._uid(), ID, p, "hand")
	g.players[p]["hand"].append(spell)
	var ally := _put(g, p)
	var other_ally := _put(g, p)
	var enemy := _put(g, q)
	var base_atk := ally.atk
	var caster_hp := int(g.players[p]["leader_hp"])
	var enemy_hp := int(g.players[q]["leader_hp"])
	var targets := g.card_targets(p, cd, spell)
	_check(g.can_play(p, spell.uid) and targets.size() == 2 and targets.has(ally.uid) and targets.has(other_ally.uid) and not targets.has(enemy.uid) and g.second_spec(cd).is_empty(), "legal in opponent combat response, only ally can be chosen")
	g.play_card(p, spell.uid, ally.uid)
	_check(g.players[p]["battery"] == 0 and g.budget(p, false) == 2 and not g.stack.is_empty() and ally.temp_atk == 0 and ally.damage == 0 and g.players[p]["leader_hp"] == caster_hp, "uses 1 Battery and 1 orb, then waits on stack")
	for i in 10:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	_check(ally.temp_atk == 4 and ally.has_kw("sobrepujanca") and ally.damage == 1 and other_ally.temp_atk == 0 and other_ally.damage == 0 and enemy.temp_atk == 0 and enemy.damage == 0, "resolved both buffs and 1 damage on the same ally only")
	_check(g.players[p]["leader_hp"] == caster_hp - 2 and g.players[q]["leader_hp"] == enemy_hp, "deals 2 damage to the caster only on resolution")
	g._finish_turn()
	_check(ally.atk == base_atk and ally.temp_atk == 0 and not ally.has_kw("sobrepujanca") and ally.damage == 1, "both bonuses expire that turn but damage stays")
	quit(1 if failures else 0)

func _put(g: GameState, owner: int) -> Card:
	var c := Card.new(g._uid(), "rato_de_esgoto", owner, "board")
	c.enter_board(false)
	g.players[owner]["board"].append(c)
	return c
