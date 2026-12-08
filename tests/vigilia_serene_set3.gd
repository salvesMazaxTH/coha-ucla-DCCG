extends SceneTree
## As novas criaturas da Vigília pelo fluxo real de jogar, atacar, bloquear e iniciar turno.

const DECK := "serene_vigilia"
const VIGIA := "vigia_do_primeiro_sino"
const GUARDIAO := "guardiao_do_piso_encerado"
const REGENTE := "regente_de_asa_engomada"
const FICHA := "sentinela_do_coro"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new(DECK, "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	g.players[0]["mana_sources"] = [true, true, true, true, true, true]
	g.players[0]["temporary_mana"] = 0
	g._sync_mana(0)
	return g

func _put(g: GameState, p: int, id: String, zone := "board") -> Card:
	var c := Card.new(g._uid(), id, p, zone)
	if zone == "board":
		c.enter_board(false)
		c.sick = false
	g.players[p][zone].append(c)
	return c

func _resolve(g: GameState) -> void:
	for i in range(20):
		g.stack_system().settle()
		if g.stack.is_empty():
			return
		g.pass_priority(g.priority)

func _attack(g: GameState, attacker: Card) -> bool:
	var p := attacker.owner
	var combat := g.combat_system()
	combat.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	return combat.toggle_attacker(p, attacker.uid) and combat.declare_attackers(p)

func _deck_contract() -> void:
	var deck := DeckDB.get_deck(DECK)
	var cards: Dictionary = deck.cards
	_check(CardDB.errors().is_empty() and DeckDB.validate(DECK).is_empty(), "catálogo e prebuilt válidos")
	_check(cards.keys() == DeckDB.sorted_cards(cards).keys(), "prebuilt segue a ordem oficial de cartas")
	_check(DeckDB.card_count(DECK) == 29 and cards.get("serene") == 1 and deck.domains == ["devocao"], "29 cartas mais Serene Encarnação; mono-Devoção")
	_check(cards.get(VIGIA) == 2 and cards.get(GUARDIAO) == 2 and cards.get(REGENTE) == 2
		and cards.get("consagracao") == 2 and cards.get("eliel_vigia_da_aurora") == 1 and cards.get("nerithia") == 1,
		"novas cartas em duas cópias; Eliel assume a vaga de Uriel; Consagração e Nerithia ficam")
	_check(cards.get("rito_do_ultimo_repouso") == 1 and cards.get("ultima_badalada") == 1
		and cards.get("manto_da_ladainha") == 1 and cards.get("bencao_de_ferro_batido") == 1
		and not cards.has("uriel") and not cards.has("vidal") and not cards.has("ur_khenaathem")
		and not cards.has("mefi_urdim") and not cards.keys().any(func(id): return CardDB.card(id).cost > 7),
		"cortes aprovados e teto de custo 7")
	_check(not DeckDB.is_deckable(FICHA), "Sentinela é ficha, não entra no deck")

func _test_vigia() -> void:
	var g := _game()
	var attacker := _put(g, 0, "rato_de_esgoto")
	var vigia := _put(g, 1, VIGIA)
	_check(_attack(g, attacker), "oponente declara ataque ao Vigia")
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	var combat := g.combat_system()
	_check(g.atk_of(vigia) == 1 and combat.assign_blocker(1, attacker.uid, vigia.uid) and combat.confirm_blockers(1),
		"Vigia começa 1/3 e declara bloqueio")
	_resolve(g)
	_check(g.atk_of(vigia) == 2 and vigia.temp_atk == 1, "gatilho no bloqueio aumenta ataque antes do dano")
	g._finish_turn()
	_check(g.atk_of(vigia) == 1, "bônus do Vigia expira no fim do turno")

func _test_guardiao() -> void:
	var g := _game()
	var guardiao := _put(g, 0, GUARDIAO)
	g._start_turn(1, false)
	_resolve(g)
	_check(g.atk_of(guardiao) == 2, "Guardião não cresce na manutenção do inimigo")
	g._start_turn(0, false)
	_resolve(g)
	_check(g.atk_of(guardiao) == 3 and guardiao.hp_total() == 3, "Guardião ileso recebe +1/+1 na própria manutenção")
	guardiao.damage = 1
	g._start_turn(0, false)
	_resolve(g)
	_check(g.atk_of(guardiao) == 3 and guardiao.hp_total() == 3, "dano marcado impede novo bônus")
	guardiao.damage = 0
	guardiao.grant_shield()
	var enemy := _put(g, 1, "rato_de_esgoto")
	g.deal_damage(guardiao.uid, 1, enemy)
	g._start_turn(0, false)
	_resolve(g)
	_check(not guardiao.shield and g.atk_of(guardiao) == 4 and guardiao.hp_total() == 4, "Escudo mantém Guardião ileso e recupera a sequência")

func _tokens(g: GameState) -> Array:
	return g.players[0].board.filter(func(c: Card) -> bool: return c.card_id == FICHA)

func _test_regente() -> void:
	var g := _game()
	var regente := _put(g, 0, REGENTE, "hand")
	_check(regente.data().keywords.has("voo") and regente.data().keywords.has("prontidao") and int(regente.data()["atk"]) == 4 and int(regente.data()["hp"]) == 5 and int(regente.data()["cost"]) == 6, "Regente retains 6 orbs, 4/5 and Prontidao, and gains Voo")
	g.play_card(0, regente.uid)
	_resolve(g)
	# A janela de invocação também pode ter prioridade sem item na pilha.
	if g.summon_window:
		g.stack_system().pass_once()
		g.stack_system().pass_once()
		_resolve(g)
	var tokens := _tokens(g)
	_check(tokens.size() == 1 and g.find_unit(regente.uid) != null, "Regente recompõe campo vazio Ao Entrar")
	if tokens.is_empty():
		return
	var token: Card = tokens[0]
	_check(bool(token.data().get("token", false)) and g.atk_of(token) == 2 and token.hp_total() == 2 and not g.can_attack(regente),
		"Sentinela 2/2; Prontidão não contorna enjoo de invocação")
	g._start_turn(0, false)
	_resolve(g)
	_check(_attack(g, regente), "Regente declara ataque no turno seguinte")
	_resolve(g)
	_check(_tokens(g).size() == 2 and not regente.exhausted, "Ao Atacar invoca outra Sentinela e Prontidão não vira a Regente")

func _run() -> void:
	_deck_contract()
	_test_vigia()
	_test_guardiao()
	_test_regente()
	quit(1 if failures else 0)
