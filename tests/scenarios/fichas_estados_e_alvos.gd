extends RefCounted
## Teste: mire um Esqueleto específico com Tranco Elétrico ou Labareda.
## Os 12 Esqueletos inimigos começam na mesma pilha, com um só Atordoado.

const PLAYER_DECK := "fogo"
const ENEMY_DECK := "agua"

static func setup(g: GameState) -> void:
	_start(g, ["tranco_eletrico", "labareda", "guerreiro_igneo"])
	_put(g, 0, "guerreiro_igneo")
	_put(g, 0, "tritao_lanceiro")
	for i in 12:
		var skeleton := _put(g, 1, "esqueleto_guerreiro")
		match i:
			0: skeleton.stunned = 1
			1: skeleton.frozen = 1
			2: skeleton.exhausted = true
			3: skeleton.sick = true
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
