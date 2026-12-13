extends SceneTree
## Godot headless regression for the two Fluxo Set 3 creatures.

const DIVER := "mergulhadora_da_corda_azul"
const RAY := "raia_do_contrafluxo"
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, name: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failures += 1

func table(active := 0) -> GameState:
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = active
	g.priority = 0
	g.summon_window = false
	g.turn = 5
	g.stack.clear()
	g.players[0]["hand"].clear()
	g.players[0]["mana_sources"] = [true, true, true, true, true, true]
	g.players[0]["momentum"] = 6
	g.players[0]["battery"] = 0
	g.players[0]["temporary_mana"] = 0
	g.flush_events()
	return g

func unit(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p)
	g._summon(p, c, false, 0, {}, false, -1, false, true)
	return c

func hand(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "hand")
	g.players[p]["hand"].append(c)
	return c

func settle(g: GameState) -> void:
	for i in 30:
		if g.phase in ["effect_choice", "search", "enter_target", "over"] or (g.stack.is_empty() and not g.summon_window):
			return
		g.pass_priority(g.priority)

func _run() -> void:
	ck(not str(CardDB.errors()).contains(DIVER) and not str(CardDB.errors()).contains(RAY), "Catalog validates both cards")
	for spec: Array in [
		[DIVER, 2, 2, 2, "humano"], [RAY, 3, 2, 3, "fera"]
	]:
		var cd := CardDB.card(spec[0])
		ck(cd["set"] == 3 and cd.essence == "fluxo" and cd.rarity == "uncommon"
			and cd.cost == spec[1] and cd.atk == spec[2] and cd.hp == spec[3]
			and cd.tribe == [spec[4]] and cd.keywords.is_empty(), spec[0] + " attributes")
	var g := table()
	var ally := unit(g, 0, DIVER)
	var heavy := unit(g, 0, RAY)
	var foe := unit(g, 1, DIVER)
	var entering := hand(g, 0, DIVER)
	g.play_card(0, entering.uid)
	settle(g)
	ck(g.phase == "effect_choice" and g.decider() == 0, "Diver opens optional Ao Entrar choice")
	ck(g.effect_choice_targets(0) == [ally.uid], "Diver permits other cost-2 ally only; excludes self, enemy and cost-3")
	ck(g.effect_choice_available(1), "Diver permits declining")
	g.choose_effect_option(0, 0, heavy.uid)
	ck(g.phase == "effect_choice" and heavy.zone == "board", "Diver rejects illegal selected target")
	g.choose_effect_option(0, 0, ally.uid)
	ck(ally.zone == "hand" and not g.players[0]["graveyard"].has(ally), "Diver returns chosen ally to hand, not graveyard")
	ck(g.find_unit(entering.uid) != null and g.find_unit(foe.uid) != null, "Diver leaves itself and enemy on board")

	g = table()
	ally = unit(g, 0, DIVER)
	g.play_card(0, hand(g, 0, DIVER).uid)
	settle(g)
	g.choose_effect_option(0, 1)
	ck(ally.zone == "board" and g.phase != "effect_choice", "Diver may skip without bounce")
	g = table()
	g.play_card(0, hand(g, 0, DIVER).uid)
	settle(g)
	ck(g.phase != "effect_choice", "Diver does not prompt with no legal target")

	for spell_id: String in ["labareda", "choque_direto"]:
		g = table(1)
		var ray := unit(g, 0, RAY)
		var first := unit(g, 1, "draco_asa_curta")
		var second := unit(g, 1, "draco_asa_curta")
		var target := first.uid if spell_id == "labareda" else GameState.LEADER_UID[1]
		var spell := hand(g, 0, spell_id)
		g.play_card(0, spell.uid, target)
		ck(g.stack.size() == 2 and g.stack.back().card_id == RAY and spell.zone == "stack", spell_id + " queues Ray on cast, ahead of resolution")
		settle(g)
		ck(g.phase == "effect_choice" and g.decider() == 0 and g.effect_choice_targets(0).size() == 2
			and g.effect_choice_targets(0).has(first.uid) and g.effect_choice_targets(0).has(second.uid),
			spell_id + " asks owner to choose an enemy creature")
		g.choose_effect_option(0, 0, second.uid)
		ck(first.temp_atk == 0 and second.temp_atk == -2, spell_id + " applies -2 only to the selected creature")
		settle(g)
		g.priority = 0
		g.play_card(0, hand(g, 0, "labareda").uid, first.uid)
		ck(g.stack.size() == 1 and g.stack.back().card_id == "labareda" and ray.used_turn.values().has(g.turn),
			spell_id + " Ray does not trigger a second time in the same turn")
		settle(g)
		g.priority = 1
		g.end_turn(1)
		for i in 6:
			if g.active == 0:
				break
			g.pass_priority(g.priority)
		ck(g.active == 0 and second.temp_atk == 0, spell_id + " -2 expires at end of enemy turn")
	g = table()
	unit(g, 0, RAY)
	foe = unit(g, 1, "draco_asa_curta")
	g.play_card(0, hand(g, 0, "labareda").uid, foe.uid)
	ck(g.stack.size() == 1 and g.stack.back().card_id == "labareda", "Ray does not trigger on its own turn")
	g = table(1)
	unit(g, 0, RAY)
	unit(g, 1, "draco_asa_curta")
	var slow := hand(g, 0, "agua_benta_de_garrafinha")
	g._announce_spell_cast(0, slow, slow.data())
	g.flush_pending_to_stack()
	ck(g.stack.is_empty(), "Ray ignores slow spell cast events")
	g._announce_spell_resolved(0, hand(g, 0, "labareda"), CardDB.card("labareda"))
	g.flush_pending_to_stack()
	ck(g.stack.is_empty(), "Ray ignores spell resolution events")
	g.stack_system().push(0, "unit_ability", 0, "lana", 0, "instantaneo")
	g.flush_pending_to_stack()
	ck(g.stack.size() == 1 and g.stack.back().card_id == "lana", "Ray ignores instant-speed abilities")
	g = table(1)
	unit(g, 0, RAY)
	g.play_card(0, hand(g, 0, "choque_direto").uid, GameState.LEADER_UID[1])
	ck(g.stack.size() == 1 and g.stack.back().card_id == "choque_direto", "Ray does not queue against an empty enemy board")
	print("FLUXO CHECKS %d FAILED %d" % [checks, failures])
	quit(1 if failures else 0)
