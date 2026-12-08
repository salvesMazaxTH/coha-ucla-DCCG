extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + detail)
	if not ok:
		failures += 1

func _game() -> GameState:
	var g := GameState.new("fogo", "agua", 42)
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
	g.players[0]["battery"] = 0
	_orbs(g, 10)
	return g

func _orbs(g: GameState, n: int) -> void:
	var sources: Array = []
	sources.resize(n)
	sources.fill(true)
	g.players[0]["mana_sources"] = sources
	g.players[0]["temporary_mana"] = 0
	g._sync_mana(0)

func _unit(g: GameState, id: String) -> Card:
	var card := Card.new(g._uid(), id, 0, "board")
	card.enter_board(false)
	g.players[0]["board"].append(card)
	return card

func _hand(g: GameState, id: String) -> Card:
	var card := Card.new(g._uid(), id, 0, "hand")
	g.players[0]["hand"].append(card)
	return card

func _resolve(g: GameState) -> void:
	for i in range(20):
		if g.stack.is_empty():
			return
		g.pass_priority(g.priority)

func _play(g: GameState, card: Card) -> void:
	g.play_card(0, card.uid)
	_resolve(g)

func _equip(g: GameState, card: Card, target: Card) -> void:
	g.equip_from_field(0, card.uid, target.uid)
	_resolve(g)

func _battery_equip() -> void:
	var g := _game()
	var a := _unit(g, "tyren")
	var b := _unit(g, "matusalem_tartaruga_relicario")
	var axe := _hand(g, "machado_duas_alvoradas")
	_orbs(g, 0)
	g.players[0]["battery"] = 2
	_check(not g.can_play(0, axe.uid), "Bateria does not pay to play a loose artifact")
	g.players[0]["battery"] = 4
	_check(not g.can_play(0, axe.uid), "even enough Bateria does not pay to play the artifact")
	g.players[0]["battery"] = 2
	_orbs(g, 3)
	_check(not g.can_play(0, axe.uid), "three orbs cannot cover a printed cost of four")
	_orbs(g, 4)
	_play(g, axe)
	_check(g.players[0]["momentum"] == 0 and g.players[0]["battery"] == 2, "playing a loose artifact spends only orbs")
	_check(g.can_equip_from_field(0, axe.uid), "Lento Equipar is legal with Bateria and no orbs")
	_equip(g, axe, a)
	_check(a.first_equipment() == axe and g.players[0]["battery"] == 0 and g.players[0]["momentum"] == 0,
		"first Equipar pays from Bateria only")
	g.players[0]["battery"] = 1
	_check(not g.can_equip_from_field(0, axe.uid), "one Bateria alone cannot cover Equipar 2")
	_orbs(g, 1)
	_check(g.can_equip_from_field(0, axe.uid), "Equipar can combine Bateria and orbs")
	_equip(g, axe, b)
	_check(b.first_equipment() == axe and g.players[0]["battery"] == 0 and g.players[0]["momentum"] == 0,
		"re-equipping pays the remaining Bateria and one orb")
	_orbs(g, 3)
	g.players[0]["battery"] = 2
	_equip(g, axe, a)
	_check(a.first_equipment() == axe and g.players[0]["battery"] == 0 and g.players[0]["momentum"] == 3,
		"Equipar prioritizes Bateria even with sufficient regular orbs")
	_check(not g.battery_pays({"speed": "lento"}) and g.battery_pays({"speed": "rapido"}) and g.battery_pays({"speed": "instantaneo"}),
		"regular spell and ability battery rules are unchanged")


func _spare_gear() -> void:
	var g := _game()
	var normal := _unit(g, "tyren")
	var robot := _unit(g, "drone_entregador_atrasado")
	var machine := _unit(g, "matusalem_tartaruga_relicario")
	var normal_hp := normal.hp
	var robot_hp := robot.hp
	var machine_hp := machine.hp
	var gear := _hand(g, "engrenagem_solta")
	_play(g, gear)
	_equip(g, gear, normal)
	_check(normal.hp == normal_hp and normal.atk == int(normal.data().atk), "ordinary bearer gets no bonus")
	_equip(g, gear, robot)
	_check(robot.hp == robot_hp + 1 and robot.atk == int(robot.data().atk), "Robô bearer gets +1 Vida only")
	_equip(g, gear, machine)
	_check(robot.hp == robot_hp and machine.hp == machine_hp + 1, "artifact creature gets +1 Vida; previous bearer loses it")
	g.transform_into(machine, "tyren")
	_check(int(gear.worn_grant.get("hp", -1)) == 0, "a transformed non-mechanical bearer loses the bonus")
	g.transform_into(machine, "matusalem_tartaruga_relicario")
	_check(int(gear.worn_grant.get("hp", -1)) == 1, "a transformed artifact bearer gains the bonus")
	var loose := Card.new(g._uid(), "engrenagem_solta", 0)
	g._place_relic(0, loose)
	var enemy_artifact := Card.new(g._uid(), "cristal_do_poder", 1)
	g._place_relic(1, enemy_artifact)
	g.lose_durability(enemy_artifact, enemy_artifact.durability_left())
	_check(enemy_artifact.zone == "graveyard" and loose.zone == "relics", "spare never rescues the opponent's artifact")
	var removed := Card.new(g._uid(), "cristal_do_poder", 0)
	g._place_relic(0, removed)
	g.destroy_relic(removed)
	_check(removed.zone == "graveyard" and loose.zone == "relics", "spare never replaces direct destruction")
	var worn := Card.new(g._uid(), "machado_duas_alvoradas", 0)
	g.stack_system().attach(normal, worn)
	g.lose_durability(worn, 1)
	_check(worn.durability_left() == 1 and loose.zone == "relics", "non-terminal wear does not consume a spare")
	g.lose_durability(worn, 1)
	_check(worn.zone == "equipped" and worn.durability_left() == 1 and loose.zone == "graveyard" and gear.zone == "equipped",
		"one loose spare is destroyed instead of a worn machine")
	g.lose_durability(worn, 2)
	_check(worn.zone == "equipped" and worn.durability_left() == 1 and gear.zone == "graveyard"
		and machine.hp == machine_hp, "equipped spare also works and its Vida bonus is removed")
	g.lose_durability(worn, 1)
	_check(worn.zone == "graveyard", "without another spare the machine breaks normally")


func _inventory_bearer(g: GameState, owner: int, id: String) -> Card:
	var bearer := Card.new(g._uid(), id, owner, "board")
	bearer.enter_board(false)
	g.players[owner]["board"].append(bearer)
	return bearer


func _inventory_equip(g: GameState, bearer: Card, id: String) -> Card:
	var worn := Card.new(g._uid(), id, bearer.owner)
	var stacker := g.stack_system()
	stacker.attach(bearer, worn, stacker.apply_equipment_bonus(bearer, stacker.equipment_grant_for(bearer, worn)))
	return worn


func _test_inventariante() -> void:
	var g := _game()
	var my_artifact := _inventory_bearer(g, 0, "relojoeiro_pino_14")
	var my_other_artifact := _inventory_bearer(g, 0, "matusalem_tartaruga_relicario")
	var my_equipment := _inventory_equip(g, my_artifact, "nucleo_de_geodo")
	var my_other_gear := _inventory_equip(g, my_other_artifact, "mala_sem_alca")
	var my_saved_carrier_gear := _inventory_equip(g, my_other_artifact, "cristal_do_poder")
	var foe_human := _inventory_bearer(g, 1, "sacoleiro_tobias_bolso_fundo")
	var foe_unit := _inventory_bearer(g, 1, "relojoeiro_pino_14")
	var their_equipment := _inventory_equip(g, foe_human, "machado_duas_alvoradas")
	var other_foe_equipment := _inventory_equip(g, foe_human, "mala_sem_alca")
	var spare := Card.new(g._uid(), "engrenagem_solta", 1)
	g._place_relic(1, spare)
	var card := _hand(g, "o_inventariante")
	_play(g, card)
	_check(card.zone == "board" and g.phase == "search" and g.decider() == 0, "Inventariante asks the active seat when its Ao Entrar resolves")
	_check(g.choose_search(1, their_equipment.uid).is_empty(), "the other seat cannot pick out of order")
	g.choose_search(0, my_other_artifact.uid)
	_check(g.choose_search(0, my_artifact.uid).is_empty(), "a second creature cannot complete an inventory pair")
	_check(my_other_artifact.zone == "board", "first choice reserves but does not move a card")
	g.choose_search(0, my_equipment.uid)
	_check(g.phase == "search" and g.decider() == 1 and my_equipment.zone == "equipped",
		"the other seat is offered its own public choices before anything moves")
	var mirrored := RemoteState.new("fogo", "agua")
	mirrored.apply_snapshot(JSON.parse_string(JSON.stringify(StateView.snapshot(g, 1))))
	_check(mirrored.decider() == 1 and mirrored.pending_search.get("inventory_artifacts", false),
		"public inventory choice appears in the other seat's online snapshot")
	g.choose_search(1, their_equipment.uid)
	var events := g.choose_search(1, other_foe_equipment.uid)
	_check(my_other_artifact.zone == "hand" and my_equipment.zone == "hand" and their_equipment.zone == "hand"
		and other_foe_equipment.zone == "hand", "both legal pairs are returned to hand")
	_check(my_artifact.zone == "graveyard" and foe_unit.zone == "graveyard" and spare.zone == "graveyard"
		and my_other_gear.zone == "graveyard" and my_saved_carrier_gear.zone == "graveyard" and foe_human.zone == "board",
		"all remaining artifacts die, including gear on saved creatures, but the ordinary creature survives")
	_check(not events.any(func(e): return e["type"] == "death" and int(e.get("uid", 0)) == my_other_artifact.uid),
		"the creature returned to hand does not die")
	_check(g.phase == "main" and g.decider() == g.active and g.players[0]["relics"].is_empty() and g.players[1]["relics"].is_empty(),
		"inventory closes after the sweep")

	g = _game()
	var only := _inventory_bearer(g, 0, "relojoeiro_pino_14")
	var second := _inventory_bearer(g, 0, "relojoeiro_pino_14")
	var ally := _inventory_bearer(g, 1, "tyren")
	var foe_creature := _inventory_bearer(g, 1, "matusalem_tartaruga_relicario")
	var gear := _inventory_equip(g, ally, "nucleo_de_geodo")
	_play(g, _hand(g, "o_inventariante"))
	_check(g.decider() == 1 and g.phase == "search", "a player with two artifact creatures but no equipment gets no choice")
	SimpleAI.step(g, 1)
	SimpleAI.step(g, 1)
	_check(only.zone == "graveyard" and second.zone == "graveyard" and foe_creature.zone == "hand" and gear.zone == "hand",
		"AI chooses a valid pair without blocking the sweep")

	g = _game()
	var decline_carrier := _inventory_bearer(g, 0, "sacoleiro_tobias_bolso_fundo")
	var a := _inventory_equip(g, decline_carrier, "mala_sem_alca")
	var b := _inventory_equip(g, decline_carrier, "cristal_do_poder")
	_play(g, _hand(g, "o_inventariante"))
	g.choose_search(0, a.uid)
	g.choose_search(0, 0)
	_check(a.zone == "graveyard" and b.zone == "graveyard" and g.phase == "main",
		"declining after the first pick still saves neither card")


func _run() -> void:
	_test_inventariante()
	_check(CardDB.errors().is_empty(), "artifact data has no validation errors")
	_battery_equip()
	_spare_gear()
	var gear_game := _game()
	_orbs(gear_game, 1)
	var gear_bearer := _unit(gear_game, "tyren")
	var loose_gear := _hand(gear_game, "engrenagem_solta")
	_play(gear_game, loose_gear)
	_check(gear_game.find_relic(loose_gear.uid) == loose_gear and not gear_game.can_equip_from_field(0, loose_gear.uid),
		"Engrenagem costs 1 to play and no longer equips for free")
	gear_game.players[0]["battery"] = 1
	_equip(gear_game, loose_gear, gear_bearer)
	_check(gear_bearer.first_equipment() == loose_gear and gear_game.players[0]["battery"] == 0,
		"Engrenagem equips for exactly 1 Bateria")
	for id in ["manto_da_ladainha", "placa_espelhada_de_adamantina"]:
		var game := _game()
		_orbs(game, 3)
		var bearer := _unit(game, "tyren")
		var gear := _hand(game, id)
		_play(game, gear)
		_check(game.find_relic(gear.uid) == gear and game.players[0]["momentum"] == 1, id + " costs 2 orbs to play")
		_equip(game, gear, bearer)
		_check(bearer.first_equipment() == gear and game.players[0]["momentum"] == 0, id + " costs 1 orb to equip")
	var heart_game := _game()
	_orbs(heart_game, 3)
	var heart_bearer := _unit(heart_game, "tyren")
	var heart := _hand(heart_game, "coracao_da_montanha")
	_play(heart_game, heart)
	_check(heart_game.find_relic(heart.uid) == heart and heart_game.players[0]["momentum"] == 1,
		"Coracao da Montanha costs 2 orbs to play")
	_check(not heart_game.can_equip_from_field(0, heart.uid), "Coracao da Montanha cannot equip with only 1 orb")
	heart_game.players[0]["battery"] = 1
	_equip(heart_game, heart, heart_bearer)
	_check(heart_bearer.first_equipment() == heart and heart_game.players[0]["momentum"] == 0 and heart_game.players[0]["battery"] == 0,
		"Coracao da Montanha costs 2 to equip, allowing split payment")
	var empty := _game()
	var early := _hand(empty, "manoplas_incandescentes")
	_check(empty.card_spec(early.data()) == "" and empty.can_play(0, early.uid), "equipment cast has no target on an empty board")
	_play(empty, early)
	_check(empty.find_relic(early.uid) == early and not empty.can_equip_from_field(0, early.uid), "equipment remains loose without an ally")

	var g := _game()
	var a := _unit(g, "tyren")
	var b := _unit(g, "matusalem_tartaruga_relicario")
	var atk_a := a.atk
	var atk_b := b.atk
	for i in range(GameState.BOARD_LIMIT - 2):
		_unit(g, "tyren")
	for i in range(GameState.BOARD_LIMIT + 6):
		g._place_relic(0, Card.new(g._uid(), "engrenagem_solta", 0))
	_check(not g.has_free_slot(0) and g.slots_used(0) == GameState.BOARD_LIMIT and g.players[0]["relics"].size() == GameState.BOARD_LIMIT + 6, "artifact lane is unbounded and entirely separate from full creature slots")
	_check(g.room_banish_options(0).size() == GameState.BOARD_LIMIT, "artifacts cannot free a creature slot")
	var axe := _hand(g, "machado_duas_alvoradas")
	_play(g, axe)
	_check(g.players[0]["momentum"] == 6 and g.find_relic(axe.uid) == axe and a.atk == atk_a, "Axe costs 4 to play loose without granting stats")
	_equip(g, axe, a)
	_check(g.players[0]["momentum"] == 4 and a.first_equipment() == axe and a.atk == atk_a + 4, "Axe costs 2 to equip and grants +4")
	_check(not g.equip_targets_from_field(0, axe.uid).has(a.uid), "cannot pay to equip a card to its existing bearer")
	axe.durability_used = 1
	_equip(g, axe, b)
	_check(g.players[0]["momentum"] == 2 and a.equipped_cards.is_empty() and a.atk == atk_a and b.atk == atk_b + 4 and axe.durability_left() == 1,
		"re-equip moves same object and stat grant, preserving damage to gear")
	b.damage = 50
	g.check_state()
	_check(g.find_relic(axe.uid) == axe and axe.durability_left() == 1 and not g.players[0]["graveyard"].has(axe), "gear detaches on death without being destroyed")
	var coleira := _hand(g, "coleira_de_bronze_gigante")
	_play(g, coleira)
	_check(g.find_relic(coleira.uid) == coleira and not g.equip_targets_from_field(0, coleira.uid).has(a.uid), "equipment can be played with no suitable bearer but Equipar still filters tribes")
	var bag_game := _game()
	var first := _unit(bag_game, "tyren")
	var next := _unit(bag_game, "matusalem_tartaruga_relicario")
	var dying_ally := _unit(bag_game, "tyren")
	var next_atk := next.atk
	var next_hp := next.hp
	var mala := _hand(bag_game, "mala_sem_alca")
	_play(bag_game, mala)
	_equip(bag_game, mala, first)
	_check(first.first_equipment() == mala, "normal equipment play into Equipar works")
	_orbs(bag_game, 0)
	dying_ally.damage = 50
	first.damage = 50
	bag_game.check_state()
	_resolve(bag_game)
	_check(next.first_equipment() == mala and next.atk == next_atk + 1 and next.hp == next_hp + 1
		and bag_game.players[0]["momentum"] == 0 and bag_game.players[0]["battery"] == 0,
		"Mala passes to a surviving ally for free, with +1/+1")
	next.damage = 50
	bag_game.check_state()
	_resolve(bag_game)
	_check(bag_game.find_relic(mala.uid) == mala and not bag_game.players[0]["graveyard"].has(mala)
		and not bag_game.players[0]["hand"].has(mala), "Mala stays loose without another living ally")
	var host := _game()
	var carrier := _unit(host, "tyren")
	var other := _unit(host, "matusalem_tartaruga_relicario")
	var amulet := _hand(host, "amuleto_do_primeiro_floco")
	_play(host, amulet)
	_equip(host, amulet, carrier)
	var own := RemoteState.new("fogo", "agua")
	own.apply_snapshot(JSON.parse_string(JSON.stringify(StateView.snapshot(host, 0))))
	var foe := RemoteState.new("fogo", "agua")
	foe.seat = 1
	foe.apply_snapshot(JSON.parse_string(JSON.stringify(StateView.snapshot(host, 1))))
	var packets: Array[Dictionary] = []
	own.send = func(msg: Dictionary) -> void: packets.append(msg)
	own.equip_from_field(0, amulet.uid, other.uid)
	_check(own.find_equip_artifact(amulet.uid).zone == "equipped" and foe.find_equip_artifact(amulet.uid).zone == "equipped",
		"both network snapshots expose public attached equipment")
	_check(own.can_equip_from_field(0, amulet.uid) and not foe.can_equip_from_field(1, amulet.uid)
		and packets == [{"t": "act", "a": "equip_from_field", "uid": amulet.uid, "target": other.uid}],
		"online Equipar targets by UID and routes to authoritative server")
	quit(failures)
