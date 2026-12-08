extends SceneTree

const PORTS := ["carneiro_das_copas", "primevo_colossal", "despota_da_chacina", "varkhess_o_implacavel", "beemote_da_cratera_de_jade", "verme_vharzulico", "vermiforme_da_espinha_do_mundo", "verme_do_mundo"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func _put(g: GameState, p: int, id: String, zone := "board") -> Card:
	var c := Card.new(g._uid(), id, p, zone)
	if zone == "board":
		c.enter_board(false)
		g.players[p].board.append(c)
	else:
		g.players[p].hand.append(c)
	return c

func _flush(g: GameState) -> void:
	for i in range(20):
		if g.stack.is_empty() or g.phase not in ["main", "combat"]:
			return
		g.pass_priority(g.priority)

func _fresh() -> GameState:
	var g := GameState.new("fogo", "agua", 83)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.auto_pass = [false, false]
	while g.step in ["upkeep", "draw"]:
		g.pass_priority(g.priority)
	return g

func _check_beemote() -> void:
	var g := _fresh()
	var p := g.active
	var a := _put(g, p, "carneiro_das_copas")
	var b := _put(g, p, "varkhess_o_implacavel")
	var enemy := _put(g, 1 - p, "carneiro_das_copas")
	var beemote := _put(g, p, "beemote_da_cratera_de_jade", "hand")
	g.gain_momentum(p, 8)
	_check(not g.play_card(p, beemote.uid).is_empty(), "Beemote casts")
	_flush(g)
	_check(a.temp_atk == 2 and a.temp_hp == 2 and b.temp_atk == 2 and b.temp_hp == 2,
		"Beemote counts exactly its two other allies")
	_check(g.has_kw(b, "sobrepujanca") and g.has_kw(beemote, "rompante")
		and beemote.temp_atk == 0 and enemy.temp_atk == 0, "Beemote grants temporary Sobrepujanca only to other allies")

func _check_verme() -> void:
	var g := _fresh()
	var p := g.active
	var c := _put(g, p, "verme_vharzulico", "hand")
	var life := int(g.players[p].leader_hp) - 6
	g.players[p].leader_hp = life
	g.gain_momentum(p, 5)
	g.play_card(p, c.uid)
	_flush(g)
	_check(g.phase == "effect_choice", "Verme offers the entry choice")
	var cards: int = g.players[p].hand.size()
	g.choose_effect_option(p, 0)
	_check(g.players[p].hand.size() == cards + 1 and g.players[p].leader_hp == life + 5, "Verme draws one and recovers five")
	c.damage = 7
	g.check_state()
	_flush(g)
	_check(c.zone == "graveyard" and g.phase == "effect_choice", "Verme offers the death choice")
	g.choose_effect_option(p, 1)
	_check(g.players[p].hand.size() == cards + 1 and g.players[p].leader_hp == life + 5, "Declining the death choice does nothing")

func _check_vermiforme(accept: bool) -> void:
	var g := _fresh()
	var p := g.active
	var c := _put(g, p, "vermiforme_da_espinha_do_mundo", "hand")
	g.gain_empty_mana_orbs(p, 8)
	g.refill_mana_orbs(p, 8)
	_check(g.play_card(p, c.uid).is_empty(), "Ten full orbs alone cannot pay Vermiforme")
	g.gain_momentum(p, 1)
	_check(not g.play_card(p, c.uid).is_empty(), "Temporary mana pays the eleventh mana without lowering printed cost")
	_flush(g)
	c.damage = 12
	g.check_state()
	_flush(g)
	var tokens: Array = g.players[p].board.filter(func(u: Card): return u.card_id == "verme_do_mundo")
	_check(tokens.size() == 2 and tokens.all(func(u: Card): return u.data().token and g.atk_of(u) == 4 and g.hp_left(u) == 4 and g.has_kw(u, "sobrepujanca")),
		"Vermiforme always leaves two 4/4 Sobrepujanca tokens")
	_check(c.zone == "graveyard" and g.phase == "effect_choice", "Vermiforme offers the shuffle after summoning")
	g.choose_effect_option(p, 0 if accept else 1)
	_check(c.zone == ("deck" if accept else "graveyard") and g.players[p].deck.has(c) == accept,
		"Vermiforme moves the same card only if the player accepts")

func _run() -> void:
	for id: String in PORTS:
		var c := CardDB.card(id)
		_check(not c.is_empty() and CardDB.errors().filter(func(e): return id in e).is_empty(), id + ": catalog")
		var art: String = c.get("art", "")
		var full := CardView.texture(art)
		var small := CardView.thumbnail(art)
		_check(full != null and small != null and small.get_width() == 384, id + ": art and thumbnail")
	var g := GameState.new("fogo", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.auto_pass = [false, false]
	while g.step in ["upkeep", "draw"]:
		g.pass_priority(g.priority)
	var p := g.active
	var primevo := _put(g, p, PORTS[1], "hand")
	g.gain_momentum(p, 4)
	_check(not g.play_card(p, primevo.uid).is_empty(), "Primevo casts for six")
	_flush(g)
	_check(g.phase != "effect_choice" and g.mana_orb_count(p) == 3 and g.empty_mana_orbs(p) == 3, "Primevo ramps with an empty orb on entry without a choice")
	primevo.sick = false
	var combat := g.combat_system()
	combat.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(combat.toggle_attacker(p, primevo.uid) and combat.declare_attackers(p), "Primevo declares a real attack")
	_flush(g)
	_check(g.phase != "effect_choice" and g.mana_orb_count(p) == 4 and g.empty_mana_orbs(p) == 4, "Primevo ramps with an empty orb on attack without a choice")
	var varkhess := _put(g, 1 - p, PORTS[3])
	_check(not g.inert_combat_override_active(varkhess) and not g.combat_system().unit_can_block(varkhess), "Varkhess cannot enable itself, nor use opposing Primevo")
	var ram := _put(g, 1 - p, PORTS[0])
	_check(g.inert_combat_override_active(varkhess) and g.combat_system().unit_can_block(varkhess), "Allied 5 Attack enables Varkhess")
	_check(g.has_kw(ram, "regeneracao") and g.has_kw(ram, "sobrepujanca") and g.hp_left(ram) == 6, "Carneiro retains UCLA 2 body and keywords")
	ram.damage = 6
	_check(not g.inert_combat_override_active(varkhess), "Dead ally does not enable combat")
	_check(g.repulsao_tax(p, [varkhess.uid]) == 1 and g.has_kw(varkhess, "toque_letal"), "Varkhess retains Repulsao 1 and Toque Letal")
	var despota := _put(g, p, PORTS[2])
	_check(g.has_kw(despota, "sobrepujanca") and g.has_kw(despota, "salvaguarda") and g.atk_of(despota) == 7 and g.hp_left(despota) == 5, "Despota retains both keywords and 7/5")
	_check(CardDB.card(PORTS[0]).rarity == "mythic" and CardDB.card(PORTS[3]).rarity == "mythic", "Existing mythical rarities use the new ID")
	_check(CardFilter.matches(PORTS[0], {"rarity": "mythic"}) and not CardFilter.matches(PORTS[1], {"rarity": "mythic"}), "Mythic filter uses the new ID")
	_check(CardView.rarity_name("mythic") == "Mítica" and CardDB.card(PORTS[2]).name == "Déspota da Chacina", "Visible rarity and Despota names are correct")
	_check_beemote()
	_check_verme()
	_check_vermiforme(false)
	_check_vermiforme(true)
	quit(1 if failures > 0 else 0)
