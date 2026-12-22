extends SceneTree

const BASE := "zophirox_praga_das_comportas"
const NEXT := "zophirox_transcendido"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.priority = g.active
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	for player in g.players:
		player["leader_id"] = "mali_magarc"
		player.hand.clear()
	return g

func _unit(g: GameState, id: String, p: int) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.sick = false
	g.players[p].board.append(c)
	return c

func _fixture(g: GameState, p: int, power: int, health: int, tags := []) -> Card:
	var id := "zophirox_test_%d_%d_%d" % [p, power, health]
	CardDB.data().cards[id] = {"name": id, "type": "unit", "atk": power, "hp": health,
		"keywords": tags, "effects": [], "cost": 1, "rarity": "uncommon", "essence": "neutra"}
	return _unit(g, id, p)

func _declare(g: GameState, units: Array) -> bool:
	var s := g.stack_system()
	var combat := g.combat_system()
	combat.start_combat(g.active)
	s.pass_once()
	s.pass_once()
	for unit: Card in units:
		if not combat.toggle_attacker(g.active, unit.uid):
			return false
	if not combat.declare_attackers(g.active):
		return false
	s.pass_once()
	s.pass_once()
	return g.window == "blockers"

func _strikes(g: GameState) -> bool:
	var combat := g.combat_system()
	var s := g.stack_system()
	if not combat.confirm_blockers(g.opponent(g.active)):
		return false
	s.pass_once()
	s.pass_once()
	if g.window == "damage_assignment":
		combat.confirm_damage_assignments(g.active)
	return g.window == "end_combat"

func _finish(g: GameState) -> void:
	var s := g.stack_system()
	s.pass_once()
	s.pass_once()
	g.flush_pending_to_stack()
	for _i in 16:
		if g.stack.is_empty():
			break
		s.pass_once()
		g.flush_pending_to_stack()

func _molt() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var z := _unit(g, BASE, p)
	var foe := _fixture(g, q, 3, 20, ["ataque_duplo"])
	var untouched := _fixture(g, q, 0, 21)
	var prepoisoned := _fixture(g, q, 0, 22)
	g.add_dot_markers(prepoisoned, "veneno", 3)
	z.armor += 2
	_check(_declare(g, [z]) and g.combat_system().assign_blocker(q, z.uid, foe.uid) and _strikes(g), "real combat with two strike waves")
	_check(not z.trigger_counts.has("muda"), "Muda waits until combat ends")
	_finish(g)
	_check(z.card_id == BASE and z.armor == 3 and z.trigger_counts.get("muda") == 1, "damage on both sides and multiple waves still yields one Muda")
	_check(z.event_counters()[0].count == 1 and z.event_counters()[0].goal == 2, "live Muda counter in card data")
	z.exhausted = false
	_check(_declare(g, [z]) and g.combat_system().assign_blocker(q, z.uid, foe.uid) and _strikes(g), "second combat can trigger the same turn")
	var damage := z.damage
	var old_uid := z.uid
	var prior := int(foe.dot_markers["veneno"])
	g.flush_events()
	_finish(g)
	_check(z.card_id == NEXT and z.uid == old_uid and z.damage == damage, "in-place transformation keeps UID and damage")
	_check(z.atk == 6 and z.hp == 7 and z.armor == 2 and g.toxico_markers(z) == 3, "6/7 Toxic 3 preserves external armor only")
	_check(not z.trigger_counts.has("muda") and z.event_counters().is_empty(), "transformation consumes all Muda")
	_check(int(foe.dot_markers["veneno"]) == prior + 1 and int(prepoisoned.dot_markers["veneno"]) == 4
		and not untouched.dot_markers.has("veneno"), "Ao Transformar adds one existing Veneno each")
	_check(not g.flush_events().any(func(e) -> bool: return e.get("trigger") == "on_enter"), "transformation did not produce Ao Entrar")
	_check(g.return_to_hand(z) and z.card_id == NEXT, "bounce follows the usual form retention rule")
	g.players[p]["mana_sources"].assign([true, true, true, true, true])
	g._sync_mana(p)
	g.priority = p
	var poison_before := int(prepoisoned.dot_markers.get("veneno", 0))
	_check(not g.play_card(p, z.uid).is_empty() and z.zone == "board" and z.card_id == NEXT
		and z.damage == 0 and z.event_counters().is_empty(), "replay resets board damage and markers")
	_check(int(prepoisoned.dot_markers.get("veneno", 0)) == poison_before, "replay does not impersonate Ao Transformar")

func _false_positives() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var z := _unit(g, BASE, p)
	var foe := _fixture(g, q, 2, 20)
	_check(_declare(g, [z]), "leader-only attack declared")
	g.deal_damage(z.uid, 1, foe)
	g.deal_fight_damage(foe.uid, 2, z)
	_check(_strikes(g), "leader-only damage, effect damage and Luta all processed")
	_finish(g)
	_check(not z.trigger_counts.has("muda") and z.armor == 2, "leader-only, effect and Luta do not trigger Muda")

func _blocker_and_loss() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var z := _unit(g, BASE, q)
	var foe := _fixture(g, p, 1, 18)
	z.lose_armor(2)
	z.armor += 2
	foe.shield = true
	_check(_declare(g, [foe]) and g.combat_system().assign_blocker(q, foe.uid, z.uid) and _strikes(g), "Zophirox defends, opposing Escudo negates dealt damage")
	_finish(g)
	_check(z.armor == 2 and z.trigger_counts.get("muda") == 1, "received combat damage counts alone; no grant is lost after innate armor is gone")
	_check(_declare(g, [foe]) == false, "exhausted attacker is not falsely available")
	foe.exhausted = false
	_check(_declare(g, [foe]) and g.combat_system().assign_blocker(q, foe.uid, z.uid) and _strikes(g), "second defense deals real combat damage")
	g.deal_damage(z.uid, 99, null)
	g.check_state()
	_finish(g)
	_check(z.zone != "board" and z.card_id == BASE, "removed before end-of-combat cannot transform")

func _poison_blocks() -> void:
	var g := _game()
	var p := g.active
	var q := g.opponent(p)
	var z := _unit(g, NEXT, p)
	var normal := _fixture(g, p, 5, 15)
	var taunt := _fixture(g, q, 2, 12, ["provocacao"])
	var venom := _fixture(g, q, 2, 13)
	var clean := _fixture(g, q, 2, 14)
	g.add_dot_markers(taunt, "veneno", 1)
	g.add_dot_markers(venom, "veneno", 1)
	var combat := g.combat_system()
	_check(_declare(g, [z, normal]), "mixed attackers reach blockers")
	_check(not combat.block_assignments.has(z.uid) and combat.block_assignments.get(normal.uid, []) == [taunt.uid],
		"poisoned Provocacao skips only Zophirox")
	_check(not combat.assign_blocker(q, z.uid, venom.uid)
		and combat.assign_blocker(q, z.uid, clean.uid), "voluntary block rejects poisoned only")
	g.add_dot_markers(clean, "veneno", 1)
	var before := int(g.players[q]["leader_hp"])
	_check(_strikes(g), "combat resolves after poison is added during blocking")
	_check(before - int(g.players[q]["leader_hp"]) == 6 and z.damage == 0 and taunt.damage == 5,
		"newly poisoned blocker cannot intercept; unrelated Provocacao remains")
	_finish(g)

func _run() -> void:
	var card := CardDB.card(BASE)
	var form := CardDB.card(NEXT)
	_check(not card.get("unreleased", false) and DeckDB.is_deckable(BASE) and DeckDB.commander_eligible(BASE),
		"base is released and selectable")
	_check(not DeckDB.is_deckable(NEXT) and not DeckDB.commander_eligible(NEXT), "new face only through transformation")
	_check(not CardDB.errors().any(func(e: String) -> bool: return "zophirox" in e), "both records validate in catalog")
	_check(card.get("essence") == "natureza" and card.get("element") == "veneno" and card.get("tribe") == ["demihumano"]
		and card.get("rarity") == "champion" and card.get("set") == 3 and card.get("cost") == 5
		and card.get("atk") == 4 and card.get("hp") == 6 and card.get("armor") == 2
		and card.get("toxico_level") == 2, "base fields match approved card")
	for face in [card, form]:
		var image := CardView.raw_art_texture(face["art"])
		_check(image != null and image.get_size() == Vector2(1024, 1536), "CardView loads correct 2:3 portrait")
	_molt()
	_false_positives()
	_blocker_and_loss()
	_poison_blocks()
	quit(failures)
