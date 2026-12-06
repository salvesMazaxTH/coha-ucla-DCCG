extends SceneTree

const ID := "leviata"
const SPELL := "frenesi_escarlate"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _run() -> void:
	var data := CardDB.card(ID)
	_check(CardDB.errors().is_empty(), "catalog validates: %s" % [CardDB.errors()])
	_check(data.get("rarity") == "mythic" and data.get("cost") == 9 and data.get("atk") == 7 and data.get("hp") == 8 and data.keywords.has("salvaguarda"),
		"nine-orb Mythic, 7/8, Salvaguarda")
	_check(DeckDB.copy_limit(ID) == 2 and CardDB.tribe_names(data) == CardDB.data().tribe.leviatao.name, "Mythic copies and Leviata tribe recognized")
	_check(ResourceLoader.exists("res://assets/portraits/" + data.art) and ResourceLoader.exists("res://assets/portrait_thumbs/" + data.art),
		"original art and thumbnail are imported")

	var g := GameState.new("fogo", "agua", 471)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()
	var p := g.active
	var q := g.opponent(p)
	var leviata := _place(g, p, ID)
	var ally := _place(g, p, "torren")
	var enemy := _place(g, q, "leone_daverio")
	_cast(g, q, enemy.uid)
	_drain(g, false)
	_check(g.phase != "effect_choice" and g.stack.is_empty() and leviata.zone == "board" and enemy.temp_atk == 4, "enemy spell never triggers Leviata")

	var draw_count: int = g.players[p].deck.size()
	_cast(g, p, ally.uid)
	_drain(g, true)
	_check(g.phase == "effect_choice" and g.stack.size() == 1 and ally.temp_atk == 0, "ability resolves above the triggering spell")
	_check(g.effect_choice_targets(1) == [enemy.uid] and g.choose_effect_option(q, 0).is_empty(), "controller chooses; bounce only targets enemies")
	g.choose_effect_option(p, 0)
	_check(g.players[p].deck.size() == draw_count - 1 and enemy.zone == "board", "draw choice draws exactly one")
	_drain(g, false)

	_cast(g, p, ally.uid)
	_drain(g, true)
	_check(g.phase == "effect_choice", "second friendly spell triggers again in the same turn")
	g.choose_effect_option(p, 1, enemy.uid)
	_check(enemy in g.players[q].hand and ally.zone == "board" and g.players[p].deck.size() == draw_count - 1,
		"bounce sends only the chosen enemy to its owner's hand")
	_drain(g, false)
	quit(1 if failures else 0)

func _cast(g: GameState, p: int, target: int) -> void:
	g.priority = p
	g.players[p].mana_sources = [true, true, true]
	g.players[p].battery = 0
	g._sync_mana(p)
	var spell := Card.new(g._uid(), SPELL, p, "hand")
	g.players[p].hand.append(spell)
	g.play_card(p, spell.uid, target)

func _place(g: GameState, p: int, id: String) -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	g.players[p].board.append(c)
	return c

func _drain(g: GameState, stop_at_choice: bool) -> void:
	for i in 32:
		if g.phase == "effect_choice":
			if not stop_at_choice:
				_check(false, "unexpected choice during stack resolution")
			break
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
