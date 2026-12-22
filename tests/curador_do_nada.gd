extends SceneTree

const CURADOR := "curador_do_nada"
const RECUSA := "recusa_do_abismo"
const RELATIONS = preload("res://scripts/ui/card_relations.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	checks += 1
	failures += int(not ok)

func setup() -> GameState:
	var g := GameState.new("fogo", "agua", 918)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	g.turn = 8
	for p in [0, 1]:
		g.players[p]["leader_id"] = "mali_magarc"
		g.players[p]["incarnation"]["in_zone"] = false
		g.players[p]["own_turns_started"] = 3
		g.players[p]["mana_sources"] = [true,true,true,true,true,true,true,true,true,true,true,true]
		g.players[p]["temporary_mana"] = 0
		g.players[p]["battery"] = 0
		g._sync_mana(p)
		g.players[p]["hand"].clear()
		g.players[p]["deck"].clear()
		for j in 8:
			g.players[p]["deck"].append(Card.new(g._uid(), "lobo_de_tapete", p, "deck"))
	g.flush_events()
	return g

func give(g: GameState, p: int, id: String, zone := "hand") -> Card:
	var c := Card.new(g._uid(), id, p)
	g.players[p][zone].append(c)
	g._move(c, zone)
	return c

func settle(g: GameState) -> Array:
	var events: Array = []
	for i in 24:
		g.stack_system().settle()
		events.append_array(g.flush_events())
		if g.stack.is_empty() or g.phase == "effect_choice":
			break
		events.append_array(g.pass_priority(g.priority))
	return events

func play_curador(g: GameState, p := 0) -> Card:
	g.active = p
	g.priority = p
	var c := give(g, p, CURADOR)
	ck(not g.play_card(p, c.uid).is_empty(), "Curador enters through real play action")
	settle(g)
	ck(c.zone == "board", "Curador on field")
	return c

func get_recusa(g: GameState, p: int) -> Card:
	for c: Card in g.players[p]["hand"]:
		if c.card_id == RECUSA:
			return c
	return null

func enemy_cast(g: GameState, p: int, id := "bola_de_fogo", target := 0) -> int:
	g.active = p
	g.priority = p
	g.phase = "main"
	g.step = "main1"
	var c := give(g, p, id)
	var aimed: int = GameState.LEADER_UID[g.opponent(p)] if target == 0 else target
	g.play_card(p, c.uid, aimed)
	if not g.stack.is_empty():
		var sid := int(g.stack.back()["sid"])
		if g.priority != g.opponent(p):
			g.pass_priority(g.priority)
		return sid
	return -1

func _run() -> void:
	var cur := CardDB.card(CURADOR)
	var spell := CardDB.card(RECUSA)
	var negacao := CardDB.card("negacao_de_neraqa")
	var ours := CardDB.errors().filter(func(error): return String(error).contains(CURADOR) or String(error).contains(RECUSA))
	ck(ours.is_empty(), "new-card catalog validation: " + str(ours))
	ck(cur.rarity == "mythic" and cur.cost == 5 and cur.atk == 3 and cur.hp == 5 and cur.essence == ["trevas", "fluxo"], "Curador printed stats/domain")
	ck(spell.essence == "trevas" and spell.speed == negacao.speed and spell.cost == negacao.cost and spell.effects == negacao.effects, "same counter scope, printed cost and kicker as Negacao")
	ck(not DeckDB.is_deckable(RECUSA, "", "standard") and not DeckDB.is_deckable(RECUSA, "mali_magarc", "commander") and DeckDB.is_deckable(CURADOR), "Recusa is exclusively generated, not deckable")
	ck(RELATIONS.for_card(CURADOR).any(func(entry): return entry["id"] == RECUSA), "Recusa linked in Cartas Associadas")
	ck(ResourceLoader.exists("res://assets/portraits/" + spell.art) and ResourceLoader.exists("res://assets/portrait_thumbs/" + spell.art), "spell portrait and thumbnail imported")
	ck(ResourceLoader.exists("res://assets/portraits/" + cur.art) and ResourceLoader.exists("res://assets/portrait_thumbs/" + cur.art), "Curador portrait and thumbnail imported")
	var g := setup()
	var c := play_curador(g)
	var r := get_recusa(g, 0)
	ck(r != null and r.banish_upkeep_player == 0 and r.banish_upkeep_number == 4 and not r.is_token(), "ETB creates real spell in hand, next own upkeep deadline")
	if r == null:
		quit(1)
		return
	var copy := Card.from_dict(r.to_dict(), "hand", 0)
	ck(copy.banish_upkeep_number == r.banish_upkeep_number and copy.banish_upkeep_player == r.banish_upkeep_player, "lifetime survives public serialization")
	var preview := g.preview_copy()
	ck(preview != null and preview.find_card(r.uid).banish_upkeep_number == 4, "AI preview preserves deadline")
	g._start_turn(1, false)
	settle(g)
	ck(r.zone == "hand", "opposing upkeep does not expire Recusa")
	g._start_turn(0, false)
	settle(g)
	ck(r.zone == "banished" and r in g.players[0]["banished"] and not r in g.players[0]["hand"], "unused Recusa expires at own maintenance")
	ck(r.banish_upkeep_number == -1, "expires only once")

	g = setup()
	c = play_curador(g)
	r = get_recusa(g, 0)
	g.active = 1
	g.priority = 1
	var hp := int(g.players[1]["leader_hp"])
	var our_hp := int(g.players[0]["leader_hp"])
	var hand_before := int(g.players[0]["hand"].size())
	var sid := enemy_cast(g, 1)
	ck(sid > 0 and g.card_targets(0, spell).has(sid), "Recusa can target real enemy spell")
	ck(not g.play_card(0, r.uid, sid).is_empty(), "Recusa actual counter play accepted")
	settle(g)
	ck(g.players[1]["leader_hp"] == hp - 2 and g.players[0]["leader_hp"] == our_hp and g.players[0]["hand"].size() == hand_before, "successful counter draws one, deals two, original fireball never resolves")
	ck(r.zone == "graveyard" and r.banish_upkeep_number == 4, "cast Recusa is real card and keeps deadline in graveyard")
	ck(c.conditional_uses == 1 and c.conditional_uses_turn == g.turn, "one combined conditional use")
	var n := give(g, 0, "negacao_de_neraqa")
	var count := int(g.players[0]["hand"].size())
	sid = enemy_cast(g, 1)
	ck(not g.play_card(0, n.uid, sid).is_empty(), "second real counter same turn")
	settle(g)
	ck(g.players[1]["leader_hp"] == hp - 2 and g.players[0]["hand"].size() == count - 1, "second counter grants no extra payout")
	g._start_turn(0, false)
	settle(g)
	ck(r.zone == "banished" and not r in g.players[0]["graveyard"], "cast Recusa expires too")
	# A new turn permits a new payout even if the Curador did not leave.
	g.players[1]["mana_sources"] = [true,true,true,true,true,true,true,true]
	g._sync_mana(1)
	g.players[0]["mana_sources"] = [true,true,true,true,true,true,true,true]
	g._sync_mana(0)
	n = give(g, 0, "negacao_de_neraqa")
	sid = enemy_cast(g, 1)
	ck(not g.play_card(0, n.uid, sid).is_empty(), "real counter on later turn")
	settle(g)
	ck(g.players[1]["leader_hp"] == hp - 4, "new turn resets conditional")

	g = setup()
	c = play_curador(g)
	r = get_recusa(g, 0)
	hp = int(g.players[1]["leader_hp"])
	# Countering an actual Ao Entrar counts as ability and uses the kicker.
	var ilva := give(g, 1, "ilva_irma_dos_tigres")
	g.active = 1
	g.priority = 1
	g.play_card(1, ilva.uid)
	sid = int(g.stack.back()["sid"]) if not g.stack.is_empty() else -1
	ck(sid > 0 and g.stack_system().item_is_ability(g.stack.back()) and g.counter_extra(spell, sid) == 2, "Ao Entrar counts as ability and requires the usual kicker")
	var mana := g.budget(0, false)
	if g.priority != 0:
		g.pass_priority(g.priority)
	ck(not g.play_card(0, r.uid, sid).is_empty(), "Recusa cancels cost-six Ao Entrar")
	settle(g)
	ck(g.budget(0, false) == mana - 5 and g.players[1]["leader_hp"] == hp - 2 and ilva.zone == "board", "kicker charged, no summon cancellation, payoff fires")
	# Cancel the Recusa itself; no payoff for Curador because the owner did not actually counter anything.
	g = setup()
	c = play_curador(g)
	r = get_recusa(g, 0)
	hp = int(g.players[1]["leader_hp"])
	sid = enemy_cast(g, 1)
	g.play_card(0, r.uid, sid)
	var recusa_sid: int = g.stack.back()["sid"] if not g.stack.is_empty() else -1
	n = give(g, 1, "negacao_de_neraqa")
	if g.priority != 1:
		g.pass_priority(g.priority)
	ck(recusa_sid > 0 and not g.play_card(1, n.uid, recusa_sid).is_empty(), "enemy counter responds to Recusa")
	settle(g)
	ck(c.conditional_uses == 0 and g.players[1]["leader_hp"] == hp and r.zone == "graveyard", "a countered counter never pays Curador")
	g._start_turn(0, false)
	settle(g)
	ck(r.zone == "banished", "countered Recusa expires in graveyard")

	# A broad counter may also annul enchantments, but that is not the Curador's condition.
	g = setup()
	c = play_curador(g)
	r = get_recusa(g, 0)
	var enchant := give(g, 1, "vigilia_dos_sem_tumulo")
	g.active = 1
	g.priority = 1
	hp = int(g.players[1]["leader_hp"])
	g.play_card(1, enchant.uid)
	sid = int(g.stack.back()["sid"]) if not g.stack.is_empty() else -1
	if g.priority != 0:
		g.pass_priority(g.priority)
	ck(sid > 0 and not g.play_card(0, r.uid, sid).is_empty(), "Recusa also annuls enchantments, just like Neraqa")
	settle(g)
	ck(enchant.zone == "graveyard" and c.conditional_uses == 0 and g.players[1]["leader_hp"] == hp, "countering an enchantment is not countering a spell or ability")

	g = setup()
	c = play_curador(g)
	hp = int(g.players[1]["leader_hp"])
	ilva = give(g, 1, "ilva_irma_dos_tigres")
	var veto := give(g, 0, "veto_do_limiar")
	g.active = 1
	g.priority = 1
	g.play_card(1, ilva.uid)
	if g.priority != 0:
		g.pass_priority(g.priority)
	ck(not g.play_card(0, veto.uid).is_empty(), "Veto played in response to actual Ao Entrar")
	settle(g)
	ck(ilva.zone == "board" and c.conditional_uses == 1 and g.players[1]["leader_hp"] == hp - 2, "Veto annulling an actual Ao Entrar pays Curador")

	g = setup()
	c = play_curador(g)
	hp = int(g.players[1]["leader_hp"])
	g.arm_entry_interdiction(0, 6)
	ilva = give(g, 1, "ilva_irma_dos_tigres")
	g.active = 1
	g.priority = 1
	g.play_card(1, ilva.uid)
	settle(g)
	ck(ilva.zone == "graveyard" and c.conditional_uses == 0 and g.players[1]["leader_hp"] == hp, "Veto that annuls the summon, not an ability, does not pay Curador")

	# Owner's upkeep counts even in an extra turn; different copies cannot share the same lifetime.
	g = setup()
	c = play_curador(g)
	r = get_recusa(g, 0)
	var r2 := give(g, 0, RECUSA)
	g.players[0]["hand"].erase(r2)
	g.players[0]["deck"].insert(0,r2)
	g._move(r2,"deck")
	g._start_turn(0, false)
	settle(g)
	ck(r.zone == "banished" and r2.zone == "banished", "extra own turn expires both copies across zones")
	var r3 := give(g, 0, RECUSA)
	ck(r3.banish_upkeep_number == 5 and r3.zone == "hand", "new copy after own upkeep has a new deadline")
	g.players[0]["hand"].erase(r3)
	g.players[0]["exile"].append(r3)
	g._move(r3,"exile")
	g._start_turn(1,false)
	settle(g)
	ck(r3.zone == "exile", "exiled copy survives opposing upkeep")
	g._start_turn(0,false)
	settle(g)
	ck(r3.zone == "banished", "exiled copy expires on own upkeep")
	# AI holds and responds with the associated counter, with no private enemy hand knowledge.
	g = setup()
	c = play_curador(g)
	r = get_recusa(g, 0)
	ck(SimpleAI._held_counter_cost(g, 0, []) == 0, "AI does not reserve with no opposing hand")
	var fire := give(g,1,"bola_de_fogo")
	ck(SimpleAI._held_counter_cost(g,0,[]) >= 3, "AI recognizes generated spell as a usable counter")
	g.active = 1
	g.priority = 1
	g.play_card(1, fire.uid, GameState.LEADER_UID[0])
	if g.priority != 0:
		g.pass_priority(g.priority)
	ck(not SimpleAI._try_play(g,0).is_empty(), "AI answers real enemy spell with Recusa")
	settle(g)
	ck(r.zone == "graveyard" and c.conditional_uses == 1, "AI consumes actual spell and its Curador condition")
	print("Curador checks: ", checks, " failures: ", failures)
	quit(failures)
