extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += 0 if ok else 1

func _setup() -> Array:
	var g := GameState.new("fogo", "agua", 62)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.self_response_enabled = false
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.summon_window = false
	g.stack.clear()
	g.players[0]["battery"] = 0
	g.players[1]["battery"] = 0
	g.gain_momentum(0, 12)
	g.players[0]["leader_max"] = 50
	g.players[0]["leader_hp"] = 20
	var ally := _unit(g, 0)
	var foe := _unit(g, 1)
	return [g, ally, foe]

func _unit(g: GameState, p: int) -> Card:
	var unit := Card.new(g._uid(), "rex_farejador", p, "board")
	unit.enter_board(false)
	unit.atk = 2
	unit.hp = 8
	unit.keywords.clear()
	g.players[p]["board"].append(unit)
	return unit

func _cast(g: GameState, spell_id: String, ally: Card, foe: Card) -> void:
	var spell := Card.new(g._uid(), spell_id, 0, "hand")
	g.players[0]["hand"].append(spell)
	g.play_card(0, spell.uid, ally.uid, foe.uid)
	for i in 12:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func _run() -> void:
	for spell: String in ["arena_tectonica", "rinha_clandestina", "pisoteio_autorizado"]:
		var board := _setup()
		var g: GameState = board[0]
		var ally: Card = board[1]
		var foe: Card = board[2]
		ally.keywords.assign(["toque_letal", "roubo_de_vida"])
		foe.tide_mark = true
		var enemy_hand_before: int = g.players[1]["hand"].size()
		_cast(g, spell, ally, foe)
		_check(g.find_unit(foe.uid) == null and ally.damage == 2, spell + ": Toque Letal sem tirar o contra-golpe")
		_check(int(g.players[0]["leader_hp"]) == 22 and g.players[1]["hand"].size() == enemy_hand_before, spell + ": cura pelo dano real e não compra por sobreviver (Vida %d, mão %d/%d)" % [g.players[0]["leader_hp"], g.players[1]["hand"].size(), enemy_hand_before])

	var board := _setup()
	var g: GameState = board[0]
	var ally: Card = board[1]
	var foe: Card = board[2]
	ally.keywords.assign(["toque_letal", "roubo_de_vida"])
	foe.keywords.assign(["inabalavel", "toque_letal"])
	_cast(g, "arena_tectonica", ally, foe)
	_check(g.find_unit(foe.uid) != null and foe.damage == 0, "Inabalável continua sem sofrer dano de Luta")
	_check(g.find_unit(ally.uid) == null and int(g.players[0]["leader_hp"]) == 20, "Inabalável não dá cura ao rival e devolve Toque Letal")

	board = _setup()
	g = board[0]
	ally = board[1]
	foe = board[2]
	ally.keywords.assign(["toque_letal", "roubo_de_vida"])
	foe.shield = true
	_cast(g, "arena_tectonica", ally, foe)
	_check(foe.damage == 0 and not foe.shield and ally.damage == 2 and int(g.players[0]["leader_hp"]) == 20, "Escudo absorve o dano e impede as duas keywords")
	foe.magic_shield = true
	_cast(g, "arena_tectonica", ally, foe)
	_check(not foe.magic_shield and foe.damage == 0 and ally.damage == 2, "Escudo Mágico ainda cancela a Luta")

	board = _setup()
	g = board[0]
	ally = board[1]
	foe = board[2]
	ally.atk = 0
	ally.keywords.assign(["toque_letal", "roubo_de_vida"])
	_cast(g, "arena_tectonica", ally, foe)
	_check(g.find_unit(foe.uid) != null and foe.damage == 0 and int(g.players[0]["leader_hp"]) == 20, "zero dano não mata nem cura")

	board = _setup()
	g = board[0]
	ally = board[1]
	foe = board[2]
	ally.keywords.assign(["toque_letal", "roubo_de_vida"])
	g.deal_damage(foe.uid, 1, ally)
	_check(foe.hp_left() == 7 and int(g.players[0]["leader_hp"]) == 21, "dano comum de criatura não ganha Toque Letal")
	g.deal_damage(foe.uid, 1, null)
	_check(foe.hp_left() == 6 and int(g.players[0]["leader_hp"]) == 21, "dano do feitiço não empresta keyword da criatura")

	board = _setup()
	g = board[0]
	ally = board[1]
	foe = board[2]
	ally.keywords.assign(["toque_letal", "toxico"])
	g.combat_damage = true
	g.combat_reflect_owners.append(1)
	g.deal_fight_damage(foe.uid, 1, ally)
	_check(foe.hp_left() <= 0 and int(g.players[0]["leader_hp"]) == 20 and foe.dot_markers.is_empty(), "Luta não recebe reflexão de combate nem Tóxico")
	g.combat_reflect_owners.clear()

	_check(String(CardDB.keyword("roubo_de_vida").text).contains("Luta") and String(CardDB.keyword("toque_letal").text).contains("Luta não é combate"), "Glossário carrega as duas explicações")
	quit(1 if failures else 0)
