extends SceneTree

const ID := "odran_confessor_de_sangue"
const TRACKER = preload("res://scripts/ui/once_turn_tracker.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _base() -> GameState:
	var g := GameState.new("fogo", "agua", 123)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.window = ""
	g.priority = 0
	g.active = 0
	for p in [0, 1]:
		g.players[p]["leader_max"] = 35
		g.players[p]["leader_hp"] = 10 if p == 0 else 25
	g.flush_events()
	return g


func _settle(g: GameState) -> void:
	g.check_state()
	for i in 70:
		if g.phase not in ["main", "combat"] or g.stack.is_empty():
			break
		g.pass_priority(g.priority)


func _run() -> void:
	var g := _base()
	var odran := Card.new(g._uid(), ID, 0, "board")
	odran.enter_board(false)
	g.players[0]["board"].append(odran)
	var data := CardDB.card(ID)
	_check(data.get("cost") == 4 and data.get("atk") == 2 and data.get("hp") == 3 and data.get("rarity") == "mythic" and not str(CardDB.errors()).contains(ID), "4-cost 2/3 Mythic validates")
	for i in 3:
		g.bus().emit(GameEvent.new("card_drawn", 0))
	g.bus().emit(GameEvent.new("card_draw_batch", 0))
	g.bus().emit(GameEvent.new("card_drawn", 1))
	_settle(g)
	_check(g.players[1]["leader_hp"] == 22 and g.players[0]["leader_hp"] == 13 and g.phase == "main", "allied draws drain once per card, enemy draws do not, drain never loops")
	g._heal_leader(0, 1, "spell")
	_settle(g)
	_check(g.phase == "effect_choice" and g.decider() == 0, "healing offers a choice")
	g.choose_effect_option(0, 1)
	_check(not TRACKER.read(odran, g.turn)[0].spent and g.players[1]["leader_hp"] == 22, "declining leaves the use available")
	g._heal_leader(0, 7, "spell")
	_settle(g)
	_check(g.phase == "effect_choice" and g.pending_effect_choice["options"][0]["title"] == "Drenar 7", "offer uses the actual heal with no upper cap")
	g.choose_effect_option(0, 0)
	_check(g.players[1]["leader_hp"] == 15 and g.players[0]["leader_hp"] == 28 and TRACKER.read(odran, g.turn)[0].spent, "accepting drains and marks the use")
	g._heal_leader(0, 2)
	_settle(g)
	_check(g.phase == "main" and g.players[1]["leader_hp"] == 15, "second heal cannot offer in same turn")
	g.bus().emit(GameEvent.new("card_drawn", 0))
	_settle(g)
	_check(g.players[1]["leader_hp"] == 14, "the draw trigger is not subject to the healing trigger limit")
	g.turn += 1
	g.active = 1
	g.priority = 1
	g.players[0]["leader_hp"] = 34
	g._heal_leader(0, 8, "spell")
	_settle(g)
	_check(g.phase == "effect_choice" and g.decider() == 0 and g.pending_effect_choice["options"][0]["title"] == "Drenar 1", "works on enemy turn, only actual restored Life is counted")
	g.choose_effect_option(0, 1)
	g._heal_leader(0, 5, "spell")
	g._heal_leader(1, 2, "spell")
	_settle(g)
	_check(g.phase == "main", "overhealing and healing the enemy Leader do not make offers")

	var hosp := CardOverlay.describe("hospitaleira_do_alvorecer", {}, -1, "", 0, {}, true)
	_check(hosp.contains("Ao Entrar um Aliado") and hosp.contains("Ao Entrar um Inimigo") and hosp.contains("ganha 1 de Vida"), "Hospitaleira overlay names and colors both triggers using Commander wording")
	var accum := CardOverlay.describe("acumulador_do_porao", {}, -1, "", 0)
	_check(not accum.contains(char(171)) and not accum.contains(char(187)) and accum.contains("Constante"), "Acumulador overlay has no angle quotes")
	quit(1 if failures else 0)
