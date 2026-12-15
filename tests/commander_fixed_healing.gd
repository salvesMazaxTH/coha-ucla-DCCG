extends SceneTree

var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + detail)

func _texts(id: String, commander: bool) -> Array[String]:
	var card := CardDB.card(id)
	var view := CardView.new()
	view.card_id = id
	view.commander_rules = commander
	var result: Array[String] = [view.face_rules_text(card), RegEx.create_from_string("\\[[^\\]]*\\]").sub(CardOverlay.describe(id, {}, -1, "", 0, {}, commander), "", true)]
	view.free()
	return result

func _check_text(id: String, commander: bool, fragments: Array) -> void:
	for shown in _texts(id, commander):
		for fragment: String in fragments:
			_check(shown.containsn(fragment), "%s: %s [%s]" % [id, fragment, shown if not shown.containsn(fragment) else "ok"])

func _run() -> void:
	for format: String in DeckDB.FORMATS:
		var commander := DeckDB.is_commander_format(format)
		var g := GameState.new("fogo", "agua", 42)
		for p in [0, 1]:
			g.players[p]["deck_format"] = format
			g.players[p]["leader_max"] = 35
			g.players[p]["leader_hp"] = 10
		for amount in range(1, 10):
			g.players[0]["leader_hp"] = 10
			var wanted: int = [0,1,2,2,2,3,3,4,4,5][amount] if commander else amount
			g._apply_effect(0, {"action":"heal_leader", "target":"own_leader", "amount":amount}, 0, "")
			var emitted := g.flush_events().filter(func(e): return e.get("type") == "heal")
			_check(g.players[0]["leader_hp"] == 10 + wanted and emitted.size() == 1 and int(emitted[0]["amount"]) == wanted, "%s: %d fixed healing executes/emits %d" % [format,amount,wanted])
		var unit := Card.new(g._uid(), "draco_asa_curta", 0, "board")
		unit.enter_board(false)
		g.players[0]["board"].append(unit)
		unit.damage = 3
		var light: Dictionary = CardDB.card("luz_transbordante").effects[0]
		g._apply_effect(0, light, unit.uid, "luz_transbordante")
		_check(unit.damage == 0, "%s: Luz Transbordante heals creature for full 3" % format)
		g.players[0]["leader_hp"] = 10
		g._apply_effect(0, light, GameState.LEADER_UID[0], "luz_transbordante")
		_check(g.players[0]["leader_hp"] == (12 if commander else 13), "%s: same spell scales only on player target" % format)
		var ctx := EffectContext.new(g, 0)
		ctx.event = GameEvent.new("dot_damage", 1, unit)
		ctx.event.amount = 7
		ctx.self_uid = unit.uid
		var proportional := HealEffect.new()
		proportional.setup({"action":"heal_leader","per":"event_damage"})
		g.players[0]["leader_hp"] = 10
		proportional.apply(ctx, 0)
		_check(g.players[0]["leader_hp"] == 17, "%s: Proportional healing keeps the whole damage value" % format)
		var bleed_game := GameState.new("fogo", "agua", 42)
		for p in [0, 1]:
			bleed_game.players[p]["deck_format"] = format
			bleed_game.players[p]["leader_max"] = 35
			bleed_game.players[p]["leader_hp"] = 10
		var blob := Card.new(bleed_game._uid(), "coagulhao", 0, "board")
		blob.enter_board(false)
		bleed_game.players[0]["board"].append(blob)
		var victim := Card.new(bleed_game._uid(), "draco_asa_curta", 1, "board")
		victim.enter_board(false)
		bleed_game.players[1]["board"].append(victim)
		bleed_game.players[0]["leader_hp"] = 10
		bleed_game.add_dot_markers(victim, "sangramento", 4)
		bleed_game.resolve_dot(victim, "sangramento")
		bleed_game.check_state()
		_check(bleed_game.players[0]["leader_hp"] == 11, "%s: Coagulhao heals 1 for a unit tick with 4 markers" % format)
		bleed_game.add_leader_dot_markers(1, "sangramento", 3)
		bleed_game._resolve_leader_dot(1, "sangramento")
		bleed_game.check_state()
		_check(bleed_game.players[0]["leader_hp"] == 12, "%s: Coagulhao heals another 1 for the enemy Leader tick" % format)
		proportional.setup({"action":"heal_leader","per":"half_event_damage","amount":2,"per_turn_cap":10})
		g.players[0]["leader_hp"] = 10
		proportional.apply(ctx, 0)
		_check(g.players[0]["leader_hp"] == 14 and unit.capped_heal_total == 4, "%s: Tox keeps its rounded value and full budget" % format)
		g._heal_leader(0, 6, "unit", unit, true)
		_check(g.players[0]["leader_hp"] == 20, "%s: Roubo de Vida retains 6" % format)
		var grave := Card.new(g._uid(), "labareda", 1, "graveyard")
		g.players[1]["graveyard"] = [grave]
		g._begin_enemy_grave_banish(0, 0, 2, 3)
		var gain := 2 if commander else 3
		_check(g.pending_search.get("leader_heal", 0) == gain, "%s: Rito's pending choice shows the effective amount" % format)
		g._finish_enemy_grave_banish(0, grave.uid)
		_check(g.players[1]["leader_hp"] == 10 + gain, "%s: Rito heals the opposing player only once, for %d" % [format,gain])
		_check_text("luz_transbordante", commander, ["ganha 2 de Vida", "recupera 3 de Vida"] if commander else ["recupera 3 de Vida"])
		_check_text("maria_helena", commander, ["ganhar 3 de Vida", "recuperar 6 de Vida", "ganha 2 de Vida"] if commander else ["recupera 6 de Vida"])
		_check_text("zadquiel_anjo_da_misericordia", commander, ["ganha 2 de Vida", "criaturas recuperam 3 de Vida"] if commander else ["recuperam 3 de Vida", "recupera 4 de Vida"])
		_check_text("verme_vharzulico", commander, ["comprar 1 carta e ganhar 3 de Vida"] if commander else ["comprar 1 carta e recuperar 5 de Vida"])
		_check_text("drex", commander, ["No 2º disparo, você ganha 3 de Vida"] if commander else ["recupera 5 de Vida"])
		_check_text("rito_do_ultimo_repouso", commander, ["jogador adversário ganha 2 de Vida"] if commander else ["recupera 3 de Vida"])
		_check_text("tox_vipranna", commander, ["metade do dano", "mínimo 2", "até 10 de Vida"])
		_check_text("coagulhao", commander, ["1 de Vida"])
		_check_text("o_arquivista", commander, ["mói 2 cartas" if commander else "mói 1 carta", "6 cartas"])
	_check(CommanderWording.render_fixed_healing("Seu Líder e cada criatura aliada recuperam 7 de Vida.", true) == "Você ganha 4 de Vida e cada criatura aliada recupera 7 de Vida.", "7 is split only for the player in shared effects")
	_check(CommanderWording.render_fixed_healing("Quando você ganha 5 de Vida, compra 1 carta. Você ganha 3 de Vida para cada criatura.", true) == "Quando você ganha 5 de Vida, compra 1 carta. Você ganha 3 de Vida para cada criatura.", "conditions and proportional wording are not scaled")
	var optional_text: String = CardDB.card("verme_vharzulico")["effects"][0]["options"][0]["detail"]
	_check(CommanderWording.render_fixed_healing(optional_text, true).contains("você ganha 3 de Vida"), "Verme optional effect detail displays the actual healing")
	print("FIXED_HEAL_CHECKS ", checks, " FAILED ", failures)
	quit(1 if failures > 0 else 0)
