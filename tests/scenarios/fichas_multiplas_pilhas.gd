extends RefCounted
## Teste: abra o +N. O lado inimigo tem 300 Esqueletos base,
## quatro que ganharam +1/+1 permanente e seis outros tipos de ficha.
## Tranco Elétrico permite mirar uma ficha sem afetar a sua pilha.

const PLAYER_DECK := "fogo"
const ENEMY_DECK := "agua"

static func setup(g: GameState) -> void:
	_start(g, ["tranco_eletrico", "labareda", "cortejo_de_cinzas"])
	_put(g, 0, "guerreiro_igneo")
	_put(g, 0, "pombo_de_praca")
	_put(g, 1, "geodo_vivo")
	_put(g, 1, "elefante_incomodante")
	for i in 300:
		var skeleton := _put(g, 1, "esqueleto_guerreiro")
		if i == 299:
			skeleton.stunned = 1
	for _i in 4:
		_put(g, 1, "esqueleto_guerreiro").add_lasting_growth(1, 1)
	for id: String in ["rato_de_esgoto", "espirito_choroso", "pombo_de_praca", "mudinha_do_dossel", "vulto_da_vigilia", "sentinela_do_coro"]:
		for _i in 3:
			_put(g, 1, id)
	g.check_state()
	g.flush_events()

static func _start(g: GameState, hand: Array) -> void:
	g.choose_opening_hand(0, false)
	g.choose_opening_hand(1, false)
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.window = ""
	g.players[0]["hand"].clear()
	for id: String in hand:
		g.players[0]["hand"].append(Card.new(g._uid(), id, 0, "hand"))
	g.players[0]["mana_sources"] = [true, true, true, true, true, true, true, true]
	g._sync_mana(0)
	g.auto_pass[0] = false

static func _put(g: GameState, seat: int, id: String) -> Card:
	var unit := Card.new(g._uid(), id, seat, "board")
	unit.enter_board(false)
	unit.sick = false
	g.players[seat]["board"].append(unit)
	return unit
