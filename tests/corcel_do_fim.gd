extends SceneTree

const ID := "corcel_do_fim"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _put(g: GameState, player: int, zone: String, id: String) -> Card:
	var c := Card.new(g._uid(), id, player, zone)
	if zone == "board":
		c.enter_board(false)
	g.players[player][zone].append(c)
	return c

func _kill_and_resolve(g: GameState, corcel: Card) -> void:
	g.deal_damage(corcel.uid, 9, null)
	g.check_state()
	for i in 20:
		g.stack_system().settle()
		if g.phase == "search" or g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func _run() -> void:
	var card := CardDB.card(ID)
	_check(CardDB.errors().is_empty() and CardDB.set_number_of(card) == 3 and card.get("essence") == "trevas"
		and card.get("rarity") == "epic" and card.get("cost") == 4 and card.get("atk") == 2 and card.get("hp") == 3 and card.get("keywords").has("toque_letal"),
		"catalog loads the 4-cost Trevas Epic 2/3 with Toque Letal")
	var g := GameState.new("fogo", "agua", 831)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	var p := g.active
	var candidate := _put(g, p, "graveyard", "esqueleto_guerreiro")
	var spell := _put(g, p, "graveyard", "labareda")
	var expensive := _put(g, p, "graveyard", "leone_daverio")
	var enemy := _put(g, g.opponent(p), "graveyard", "esqueleto_guerreiro")
	var corcel := _put(g, p, "board", ID)
	_check(g.phase == "main", "placing Corcel does not ask to recover anything")
	_kill_and_resolve(g, corcel)
	var options: Array = g.pending_search.get("cards", [])
	_check(g.phase == "search" and g.pending_search.get("grave_optional", false)
		and options.size() == 1 and int(options.front().uid) == candidate.uid,
		"death offers only the eligible own creature; no spell, enemy card, expensive creature or self")
	g.choose_search(p, candidate.uid)
	_check(g.players[p]["hand"].has(candidate) and not g.players[p]["graveyard"].has(candidate)
		and g.players[p]["graveyard"].has(spell) and g.players[p]["graveyard"].has(expensive)
		and g.players[p]["graveyard"].has(corcel) and g.players[g.opponent(p)]["graveyard"].has(enemy),
		"successful choice moves exactly the selected card from the graveyard to hand")
	var second := _put(g, p, "board", ID)
	_kill_and_resolve(g, second)
	_check(g.phase != "search" and g.players[p]["graveyard"].has(second), "no eligible creature means no choice")
	var striker := _put(g, p, "board", ID)
	var victim := _put(g, g.opponent(p), "board", "leone_daverio")
	_check(g.hp_left(victim) > 2, "victim would survive two ordinary damage")
	g.combat_damage = true
	var dealt := g.deal_combat_damage(victim.uid, striker.atk_total(), striker)
	g.combat_damage = false
	g.check_state()
	_check(dealt > 0 and g.find_unit(victim.uid) == null, "Toque Letal defeats a higher-life creature in combat")
	quit(1 if failures else 0)
