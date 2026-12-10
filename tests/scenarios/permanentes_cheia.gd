extends RefCounted
## A faixa esquerda com mão cheia, Cheia visível e outra Cheia dentro do +N.
const PLAYER_DECK := "gryskarchu"
const ENEMY_DECK := "agua"

static func setup(g: GameState) -> void:
	for p in 2:
		g.mulligan(p, [])
		while g.players[p]["hand"].size() < 7:
			g.players[p]["hand"].append(Card.new(g._uid(), "cristal_do_poder", p, "hand"))
		g._place_relic(p, Card.new(g._uid(), "cristal_do_poder", p))
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	var own := Card.new(g._uid(), "cheia_da_primavera", 0)
	g._place_enchantment(0, own)
	own.healing_progress = 18
	var enemy := Card.new(g._uid(), "cheia_da_primavera", 1)
	g._place_enchantment(1, enemy)
	enemy.healing_progress = 22
	for id in ["pele_de_pedra", "nascente_perene", "rito_do_ultimo_repouso", "oficina_de_portas_abertas"]:
		g._place_enchantment(1, Card.new(g._uid(), id, 1))
	g.flush_events()
