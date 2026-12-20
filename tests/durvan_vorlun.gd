extends SceneTree

const DURVAN := "durvan_o_ultimo_abrigo"
const VORLUN := "vorlun_andarilho_de_orbitas"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func _main(g: GameState, seat: int) -> void:
	g.active = seat
	g.priority = seat
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 74)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.self_response_enabled = false
	_main(g, 0)
	for p in 2:
		g.players[p]["hand"].clear()
		g.players[p]["battery"] = 0
	return g

func _unit(g: GameState, p: int, id := "rex_farejador") -> Card:
	var c := Card.new(g._uid(), id, p, "board")
	c.enter_board(false)
	c.keywords.clear()
	c.shield = false
	c.magic_shield = false
	if id != DURVAN:
		c.hp = 5
	g.players[p]["board"].append(c)
	return c

func test_durvan() -> void:
	var d := CardDB.card(DURVAN)
	ck(d.get("essence") == "devocao" and d.get("cost") == 5 and d.get("atk") == 2 and d.get("hp") == 4, "Durvan is a Devoção Epic 2/4")
	var g := _game()
	var durvan := _unit(g, 0, DURVAN)
	var ally := _unit(g, 0)
	var enemy := _unit(g, 1)
	ck(g.ally_life_protector(ally) == durvan and g.ally_life_protector(durvan) == null and g.ally_life_protector(enemy) == null, "only other allied units are protected")
	ck(g.deal_damage(ally.uid, 2, null) == 2 and ally.hp_left() == 3, "ordinary damage still marks the unit")
	var destroy := EffectRegistry.parse({"action":"destroy"})
	destroy.apply(EffectContext.new(g, 1), ally.uid)
	g.check_state()
	ck(g.find_unit(ally.uid) == ally and ally.hp_left() == 3, "destroy effect is prevented without altering current life")
	ck(g.deal_damage(ally.uid, 20, null) == 2 and ally.hp_left() == 1 and g.find_unit(ally.uid) == ally, "lethal damage stops at one instead of being completely prevented")
	ck(g.deal_combat_damage(ally.uid, 9, enemy) == 0 and ally.hp_left() == 1, "combat cannot lower one life to zero")
	ally.damage = 0
	enemy.keywords.append("toque_letal")
	ck(g.deal_fight_damage(ally.uid, 1, enemy) == 1 and ally.hp_left() == 4, "Toque Letal in Luta is blocked but real damage remains")
	ck(g.deal_combat_damage(ally.uid, 1, enemy) == 1 and ally.hp_left() == 3, "Toque Letal in combat is blocked")
	ally.condemned_turn = g.turn
	g._resolve_condemned()
	ck(ally.hp_left() == 3 and g.find_unit(ally.uid) == ally, "Condenação is spent without killing the protected unit")
	ally.damage = ally.hp_total()
	g.check_state()
	ck(g.find_unit(ally.uid) == ally and ally.hp_left() == 1, "life floor applies in state settlement too")
	ck(g.kill_as_sacrifice(ally, ally.hp_total()), "sacrifice remains payable")
	g.check_state()
	ck(g.find_unit(ally.uid) == null, "sacrifice is not destruction")
	ally = _unit(g,0)
	g.banish_unit(ally)
	ck(g.find_unit(ally.uid) == null, "actual banishment still removes the unit")
	ally = _unit(g,0)
	durvan.nullify_constants()
	ck(g.ally_life_protector(ally) == null, "nullifying Durvan's Constante stops his aura immediately")
	var second := _unit(g,0,DURVAN)
	destroy.apply(EffectContext.new(g, 1), second.uid)
	g.check_state()
	ck(g.find_unit(second.uid) == null, "Durvan cannot save himself")
	destroy.apply(EffectContext.new(g, 1), ally.uid)
	g.check_state()
	ck(g.find_unit(ally.uid) == null, "after the aura is gone, a normal destruction resolves")

func test_vorlun() -> void:
	var d := CardDB.card(VORLUN)
	ck(CardDB.essences_of(d) == ["tormenta"] and d.get("rarity") == "champion"
		and int(d.get("cost")) == 9 and int(d.get("atk")) == 12 and int(d.get("hp")) == 12
		and d.get("keywords") == ["sobrepujanca"], "Vórlun is Tormenta, 9 Momentum, 12/12, only Sobrepujança")
	ck(DeckDB.is_deckable(VORLUN) and DeckDB.card_fits_domains(VORLUN, ["tormenta"])
		and not DeckDB.card_fits_domains(VORLUN, ["natureza", "devocao"]), "deck builder admits Vorlun only in Tormenta")
	var g := _game()
	g._note_card_played(0, CardDB.card("rex_farejador"))
	g._start_turn(1,false)
	g._note_card_played(0, CardDB.card("bola_de_fogo"))
	g._start_turn(0,false)
	_main(g,0)
	g.players[0]["mana_sources"] = [true,true,true,true,true,true,true,true,true]
	g._sync_mana(0)
	var in_hand := Card.new(g._uid(),VORLUN,0,"hand")
	g.players[0]["hand"].append(in_hand)
	ck(not g.can_play(0,in_hand.uid) and g.play_card(0,in_hand.uid).is_empty(), "previous own-turn play blocks Vórlun in checks and in actual play")
	g._note_card_played(0, {})
	ck(not g.can_play(0,in_hand.uid), "playing this turn cannot erase the previous own-turn restriction")
	g._start_turn(0,false) # a real extra turn also starts with the player who just acted
	ck(not g.play_condition_met(0,d), "the previous own turn can be a consecutive extra turn")
	g._start_turn(1,false)
	g._note_card_played(0, CardDB.card("bola_de_fogo"))
	g._start_turn(0,false)
	_main(g,0)
	g.players[0]["mana_sources"] = [true,true,true,true,true,true,true,true,true]
	g._sync_mana(0)
	ck(g.can_play(0,in_hand.uid), "playing exclusively on the opponent's turn does not block Vórlun")
	g.play_card(0,in_hand.uid)
	for i in 12:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	ck(g.find_unit(in_hand.uid) != null and g.find_unit(in_hand.uid).hp_left() == 12, "Vórlun resolves and enters at 12 Vida")

func _run() -> void:
	test_durvan()
	test_vorlun()
	quit(failures)
