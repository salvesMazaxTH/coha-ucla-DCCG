extends RefCounted
## Teste: jogue Revoada da Marquise. Dois pombos entram mesmo com oito
## criaturas normais e se juntam ao Pombo que já estava no campo.

const PLAYER_DECK := "fogo"
const ENEMY_DECK := "agua"

static func setup(g: GameState) -> void:
	_start(g, ["revoada_da_marquise", "guerreiro_igneo", "labareda"])
	for id: String in ["salamandra", "guerreiro_igneo", "estrondador_igneo", "tritao_lanceiro", "gaivota_da_tempestade", "geodo_vivo", "arquiteto_do_leito", "elefante_incomodante"]:
		_put(g, 0, id)
	_put(g, 0, "pombo_de_praca")
	_put(g, 1, "tritao_lanceiro")
	_put(g, 1, "gaivota_da_tempestade")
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
