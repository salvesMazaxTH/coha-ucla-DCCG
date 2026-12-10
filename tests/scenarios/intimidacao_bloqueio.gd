extends RefCounted
## Playtest: two ATK 2 blockers versus a single attacker with Intimidation.
## Bicho Papao stays at base ATK so its separate ATK 6+ restriction is off.

const PLAYER_DECK := "fogo"
const ENEMY_DECK := "agua"

static func setup(g: GameState) -> void:
	g.choose_opening_hand(0, false)
	g.choose_opening_hand(1, false)
	g.players[0]["hand"].clear()
	g.players[1]["hand"].clear()
	_put(g, 0, "guerreiro_igneo")
	_put(g, 0, "relojoeiro_pino_14")
	_put(g, 1, "bicho_papao")
	g.active = 1
	g.priority = 1
	g.phase = "combat"
	g.step = "attacks"
	g.window = "attacks"
	var combat := g.combat_system()
	if combat.declare_all_attackers(1):
		# Resolve the real attack trigger and response window before handing over.
		for _i in range(12):
			if combat.in_blockers_window(0):
				break
			g.pass_priority(g.priority)
	g.flush_events()

static func _put(g: GameState, seat: int, id: String) -> void:
	var unit := Card.new(g._uid(), id, seat, "board")
	unit.enter_board(false)
	unit.sick = false
	g.players[seat]["board"].append(unit)
