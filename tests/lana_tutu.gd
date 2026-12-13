extends SceneTree

const Relations = preload("res://scripts/ui/card_relations.gd")
const LANA := "lana"
const TUTU := "tutu"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func table() -> GameState:
	var g := GameState.new("fogo", "agua", 52)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 1
	g.priority = 0
	g.summon_window = false
	g.stack.clear()
	g.turn = 5
	g.players[0]["mana_sources"] = [true, true, true, true]
	g.players[0]["momentum"] = 4
	g.players[0]["battery"] = 0
	g.players[0]["temporary_mana"] = 0
	g.flush_events()
	return g

func put(g: GameState, p: int, card_id: String, enter := false) -> Card:
	var c := Card.new(g._uid(), card_id, p)
	g._summon(p, c, false, 0, {}, false, -1, enter, not enter)
	g.check_state()
	if enter:
		resolve(g)
	return c

func push(g: GameState, p: int, kind: String, card_id: String, target: int, target2 := 0, fields := {}) -> int:
	g.stack_system().push(p, kind, 0, card_id, target, "instantaneo", target2, false, fields)
	g.priority = 0
	return int(g.stack.back()["sid"])

func resolve(g: GameState) -> Array:
	var events := g.flush_events()
	for i in 30:
		if g.stack.is_empty():
			return events
		events.append_array(g.pass_priority(g.priority))
	return events

func _run() -> void:
	var cd := CardDB.card(LANA)
	var td := CardDB.card(TUTU)
	ck(not cd.is_empty() and not td.is_empty() and not str(CardDB.errors()).contains(LANA) and not str(CardDB.errors()).contains(TUTU), "catalog validates")
	ck(cd.rarity == "champion" and cd.cost == 4 and cd.atk == 2 and cd.hp == 3 and cd.essence == "fluxo" and cd.tribe == ["humano"], "Lana attributes")
	ck(td.token and td.atk == 1 and td.hp == 3 and td.keywords == ["provocacao"], "Tutu attributes")
	ck(Relations.for_card(LANA).any(func(link): return link["id"] == TUTU and link["label"] == "Ficha"), "Tutu linked in card overlay")

	var g := table()
	var lana := put(g, 0, LANA, true)
	var tutu: Card = null
	for ally: Card in g.players[0]["board"]:
		if ally.card_id == TUTU:
			tutu = ally
	ck(lana.magic_shield and tutu != null and g.has_kw(tutu, "provocacao"), "Lana enters with Escudo Magico and summons Tutu")
	if tutu == null:
		quit(1)
		return
	var enemy := put(g, 1, "draco_asa_curta")
	var effects: Array = cd.activated.effects
	var leader_sid := push(g, 1, "card", "relampagos_gemeos", GameState.LEADER_UID[0], 0, {"virtual": true})
	var friendly_sid := push(g, 0, "card", "relampagos_gemeos", tutu.uid, 0, {"virtual": true})
	var area_sid := push(g, 1, "card", "relampagos_gemeos", 0, 0, {"virtual": true})
	var protected_sid := push(g, 1, "unit_ability", "baltazar", tutu.uid, 0, {"uncounterable": true})
	var mixed_sid := push(g, 1, "card", "rinha_clandestina", enemy.uid, tutu.uid, {"virtual": true})
	ck(g.valid_targets(0, "enemy_stack", lana.uid, false, effects) == [mixed_sid], "mixed item passes; leader/friendly/untargeted/uncounterable rejected")
	ck(g.can_activate(0, lana.uid), "activation available at Instant speed with enemy stack")
	var mixed_item: Dictionary = g.stack.back()
	g.stack.clear()
	g.stack.append(mixed_item)
	var events := g.activate(0, lana.uid, mixed_sid)
	events.append_array(resolve(g))
	ck(events.any(func(e): return e.get("type") == "countered" and e.get("sid") == mixed_sid) and not events.any(func(e): return e.get("type") == "resolve" and e.get("sid") == mixed_sid), "countered mixed item never resolves")
	ck(lana.activated_turn == g.turn and not lana.exhausted and g.budget(0, false) == 2, "no exhaust; Momentum paid once")
	g.stack.clear()
	push(g, 1, "unit_ability", "baltazar", tutu.uid)
	ck(not g.can_activate(0, lana.uid), "second activation in same turn rejected")

	g = table()
	lana = put(g, 0, LANA)
	var hostile := put(g, 1, "cuspidor_de_brasas")
	g._trigger_enter(1, hostile, hostile.data()["effects"], lana.uid, true)
	var entry_sid := int(g.stack.back()["sid"])
	g.priority = 0
	ck(g.valid_targets(0, "enemy_stack", lana.uid, false, effects).has(entry_sid) and not g.valid_targets(0, "enemy_stack").has(entry_sid), "only Lana can target the declared Ao Entrar")
	events = g.activate(0, lana.uid, entry_sid)
	events.append_array(resolve(g))
	ck(hostile.zone == "board" and lana.magic_shield and events.any(func(e): return e.get("type") == "countered" and e.get("sid") == entry_sid), "Ao Entrar cancelled, creature stays in play")

	g = table()
	lana = put(g, 0, LANA)
	enemy = put(g, 1, "baltazar")
	var ability_sid := push(g, 1, "unit_ability", "baltazar", lana.uid)
	ck(g.valid_targets(0, "enemy_stack", lana.uid, false, effects).has(ability_sid), "enemy targeted Ao Ativar eligible")
	events = SimpleAI.step(g, 0)
	events.append_array(resolve(g))
	ck(events.any(func(e): return e.get("type") == "countered" and e.get("sid") == ability_sid), "AI uses Lana to counter opposing activated ability")

	g = table()
	lana = put(g, 0, LANA)
	enemy = put(g, 1, "baltazar")
	var context := EffectContext.new(g, 1, "on_attack")
	context.chosen_target = lana.uid
	var attack_effects := EffectRegistry.parse_list([{"trigger":"on_attack","action":"damage","target":"enemy_unit","amount":4}])
	g.queue_trigger(PendingTrigger.new(enemy, attack_effects, context, "on_attack"))
	g.flush_pending_to_stack()
	g.priority = 0
	var trigger_sid := int(g.stack.back()["sid"])
	ck(g.valid_targets(0, "enemy_stack", lana.uid, false, effects).has(trigger_sid) and not g.valid_targets(0, "enemy_stack").has(trigger_sid), "declared trigger eligible but not for ordinary counters")
	events = g.activate(0, lana.uid, trigger_sid)
	events.append_array(resolve(g))
	ck(lana.magic_shield and lana.damage == 0 and not g._trigger_items.has(trigger_sid) and events.any(func(e): return e.get("type") == "countered" and e.get("sid") == trigger_sid), "countered trigger cleaned up without resolving")
	quit(failures)
