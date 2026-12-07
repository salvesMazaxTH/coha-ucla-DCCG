extends SceneTree

const CORAL := "sentinela_coral"
const ANGEL := "querubina_guarda_chuva"
const ELIEL := "eliel_vigia_da_aurora"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _put(g: GameState, owner: int, id: String) -> Card:
	var unit := Card.new(g._uid(), id, owner, "board")
	unit.enter_board(false, {})
	unit.sick = false
	g.players[owner]["board"].append(unit)
	return unit

func _run() -> void:
	var g := GameState.new("fogo", "agua", 677)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	var p := g.active
	var q := g.opponent(p)
	for side in [p, q]:
		g.players[side]["board"].clear()
	var coral := _put(g, p, CORAL)
	var angel := _put(g, p, ANGEL)
	var eliel := _put(g, p, ELIEL)
	var alexa := _put(g, p, "alexa_neruvya_primordial")
	var iruvael := _put(g, p, "iruvael_o_setimo_clarim")
	var normal := _put(g, p, "rato_de_esgoto")
	var raider := _put(g, q, "rato_de_esgoto")
	var combat := g.combat_system()

	_check(CardDB.errors().is_empty() and g.has_kw(coral, "prontidao")
		and g.has_kw(angel, "prontidao") and g.has_kw(eliel, "prontidao")
		and g.has_kw(eliel, "voo") and not g.has_kw(normal, "prontidao"), "early cards still have the keyword; Eliel still flies")
	_check(g.has_kw(alexa, "prontidao") and g.has_kw(alexa, "voo") and g.has_kw(alexa, "sobrepujanca")
		and alexa.atk == 7 and alexa.hp == 7 and bool(alexa.data().get("transform_only", false)),
		"Alexa Primordial gains Prontidao without changing her existing stats or form restriction")
	_check(g.has_kw(iruvael, "prontidao") and g.has_kw(iruvael, "voo") and iruvael.atk == 4 and iruvael.hp == 7,
		"Iruvael gains Prontidao and starts at 4/7")
	angel.sick = true
	_check(not g.can_attack(angel), "does not override summoning sickness")
	angel.sick = false
	angel.exhausted = true
	_check(not g.can_attack(angel), "does not let an exhausted creature attack")
	angel.exhausted = false

	_check(SimpleAI._projected_counterattack(g, p, [raider], [angel.uid, coral.uid, eliel.uid, alexa.uid, iruvael.uid, normal.uid]) == 0,
		"AI still counts the Prontidao attackers as available defenders")
	combat.start_combat(p)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(combat.declare_all_attackers(p), "declare a mixed group of attackers")
	_check(not coral.exhausted and not angel.exhausted and not eliel.exhausted
		and not alexa.exhausted and not iruvael.exhausted and normal.exhausted, "only the normal attacker exhausts")
	_check(coral.attacks_made == 1 and angel.attacks_made == 1 and eliel.attacks_made == 1
		and alexa.attacks_made == 1 and iruvael.attacks_made == 1 and normal.attacks_made == 1
		and not combat.declare_attackers(p), "each attack is recorded and cannot be immediately redeclared")

	# Open the opponent's real combat/blocker flow with the original post-attack card states.
	g.active = q
	g.stack.clear()
	combat.start_combat(q)
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	_check(combat.declare_all_attackers(q), "opponent declares an attack")
	g.stack_system().pass_once()
	g.stack_system().pass_once()
	var candidates := combat.block_candidates_for(raider.uid, p)
	_check(candidates.has(coral.uid) and candidates.has(angel.uid) and candidates.has(eliel.uid)
		and candidates.has(alexa.uid) and candidates.has(iruvael.uid) and not candidates.has(normal.uid),
		"only the attackers that stayed ready can block")
	angel.exhausted = true
	coral.frozen = 1
	candidates = combat.block_candidates_for(raider.uid, p)
	_check(not candidates.has(angel.uid) and not candidates.has(coral.uid), "exhaustion and freeze still prevent blocks")
	coral.frozen = 0
	raider.keywords.append("furtividade")
	angel.exhausted = false
	candidates = combat.block_candidates_for(raider.uid, p)
	_check(candidates.has(coral.uid) and not candidates.has(angel.uid),
		"only Vigilancia, not Prontidao, reaches Furtividade")
	quit(1 if failures else 0)
