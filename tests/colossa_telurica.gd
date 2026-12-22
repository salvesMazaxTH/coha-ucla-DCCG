extends SceneTree

const COLOSSA := "colossa_telurica"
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
	for p in [0, 1]:
		g.players[p]["leader_id"] = "mali_magarc"
		g.players[p]["incarnation"]["in_zone"] = false
		g.players[p]["mana_sources"] = [true,true,true,true,true,true,true,true,true,true,true,true]
		g.players[p]["temporary_mana"] = 0
		g.players[p]["battery"] = 0
		g._sync_mana(p)
		g.players[p]["hand"].clear()
	g.flush_events()
	return g

func give(g: GameState, p: int, id: String, zone := "hand") -> Card:
	var c := Card.new(g._uid(), id, p, zone)
	if zone == "board":
		c.enter_board(false)
		c.sick = false
	g.players[p][zone].append(c)
	return c

func enemy(g: GameState, hp: int, armor := 0, power := 2) -> Card:
	var c := give(g, 1, "lobo_de_tapete", "board")
	c.hp = hp
	c.atk = power
	c.armor = armor
	c.keywords.clear()
	return c

func settle(g: GameState) -> Array:
	var events: Array = []
	for i in 24:
		g.stack_system().settle()
		events.append_array(g.flush_events())
		if g.stack.is_empty():
			break
		events.append_array(g.pass_priority(g.priority))
	return events

func enter(g: GameState, target: Card, defer_resolve := false) -> Card:
	var c := give(g, 0, COLOSSA)
	ck(not g.play_card(0, c.uid).is_empty(), "real Colossa play accepted")
	if target != null:
		ck(g.phase == "enter_target", "Colossa prompts for a chosen enemy")
		ck(not g.choose_enter_target(0, target.uid).is_empty(), "chosen enemy accepted")
	if not defer_resolve:
		settle(g)
	return c

func _run() -> void:
	var cdata := CardDB.card(COLOSSA)
	ck(CardDB.errors().filter(func(error): return String(error).contains(COLOSSA)).is_empty(), "catalog validation")
	ck(cdata.name == "Colossa Telúrica" and cdata.cost == 5 and cdata.atk == 4 and cdata.hp == 6 and cdata.armor == 1 and cdata.essence == "montanha" and cdata.tribe.has("gigante") and cdata.element == "pedra" and cdata.rarity == "epic", "approved printed stats")
	ck(ResourceLoader.exists("res://assets/portraits/" + cdata.art) and ResourceLoader.exists("res://assets/portrait_thumbs/" + cdata.art), "preserved artwork and thumbnail")
	var g := setup()
	var victim := enemy(g, 12)
	var col := enter(g, victim)
	ck(col.zone == "board" and victim.damage == 1 and g.armor_of(col) == 1, "alone: counts her own one armor")
	g = setup()
	victim = enemy(g, 20, 1)
	var berg := give(g, 0, "bergrisa", "board")
	berg.trigger_counts["sedimento"] = 2
	ck(g.armor_of(berg) == 3, "Bergrisa contributes effective constant armor")
	col = enter(g, victim)
	ck(victim.damage == 3, "1 own + 3 allied - enemy's 1 armor = 3")
	ck(g.armor_of(berg) == 3 and g.armor_of(col) == 1, "armor not consumed")
	g = setup()
	victim = enemy(g, 20)
	var tharox := give(g, 0, "tharox", "board")
	tharox.armor = 9
	col = enter(g, victim)
	ck(victim.damage == 6 and g.armor_of(tharox) == 9, "cap six even with giant allied armor")
	g = setup()
	victim = enemy(g, 20)
	var friend := give(g, 0, "lobo_de_tapete", "board")
	friend.temp_armor = 2
	col = enter(g, victim)
	ck(victim.damage == 3, "temporary armor counts")
	g = setup()
	victim = enemy(g, 20)
	victim.magic_shield = true
	friend = give(g,0,"lobo_de_tapete","board")
	friend.armor = 4
	col = enter(g,victim)
	ck(victim.damage == 0 and not victim.magic_shield, "magic shield protects as usual against targeted Ao Entrar")
	g = setup()
	victim = enemy(g, 20)
	friend = give(g, 0, "lobo_de_tapete", "board")
	friend.armor = 4
	# Hold the real entry on the stack by giving the opposing player a response.
	give(g, 1, "negacao_de_neraqa")
	col = enter(g, victim, true)
	ck(not g.stack.is_empty(), "Ao Entrar on stack with a response available")
	friend.armor = 1
	settle(g)
	ck(victim.damage == 2, "armor evaluated on resolution, not at target selection")
	g = setup()
	col = enter(g,null)
	ck(col.zone == "board", "can play if no enemy unit despite no ETB target")
	g = setup()
	var large := enemy(g, 8, 0, 4)
	var kill := enemy(g, 4, 0, 3)
	friend = give(g, 0, "lobo_de_tapete", "board")
	friend.armor = 4
	col = give(g, 0, COLOSSA)
	# AI target prediction includes prospective armor before entering.
	var target := SimpleAI._pick_target(g, 0, "enemy_unit", cdata)
	ck(target == kill.uid, "AI prefers lethal target using actual armor total")
	g.play_card(0, col.uid)
	if g.phase == "enter_target":
		g.choose_enter_target(0, SimpleAI._pick_target(g, 0, "enemy_unit", cdata, col.uid))
	settle(g)
	ck(kill.zone == "graveyard" and large.damage == 0, "AI chosen enemy actually dies")
	print("Colossa checks: ",checks," failures: ",failures)
	quit(failures)
