extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	var color := "[b][color=#%s]" % CardView.TRIGGER_COL.to_html(false)
	const END := "[/color][/b]"
	var vaelor := CardOverlay.describe("vaelor_valkaitor", {}, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	_check(vaelor.contains(color + "Ao Entrar" + END + " e " + color + "Ao Atacar:" + END), "Vaelor overlay styles both triggers")
	var grouped := CardView.colorize_rules("Ao Entrar, Ao Atacar e Ao Morrer: faça algo.")
	_check(grouped.begins_with(color + "Ao Entrar" + END + ", " + color + "Ao Atacar" + END + " e " + color + "Ao Morrer:" + END), "commas and conjunction stay plain")
	_check(CardView.colorize_rules("Ao Entrar, e Ao Atacar: algo.").count(color) == 2, "optional comma before conjunction preserves two distinct triggers")
	var qualifiers := CardView.colorize_rules("Ao Ativar (1) {lento} (1x por turno): faça algo.", 32)
	_check(qualifiers.contains(color + "Ao Ativar (1)" + END) and qualifiers.contains("speed_lento.png") and qualifiers.contains(color + " (1x por turno):" + END), "cost, speed icon and limit remain formatted")
	var repeated := CardView.colorize_rules("Ao Entrar e Ao Atacar: primeira.\nAo Entrar e Ao Atacar: segunda.")
	_check(repeated.count(color) == 4 and repeated.count(END) == 4, "repeated headers not double styled")
	var long_name := "Na Manutenção do Oponente"
	_check(CardView.colorize_rules(long_name + " e Ao Morrer: algo.").begins_with(color + long_name + END + " e "), "long names match as a unit")
	for id in ["serene", "lucien"]:
		var own_upkeep := CardOverlay.describe(id, {}, -1, "", GameState.SNOWBALL_BASE_LEVEL)
		_check(own_upkeep.contains(color + "Na Sua Manutenção:" + END), "%s styles the own upkeep header" % id)
	for id in ["sofi_awikgnos"]:
		var enemy_upkeep := CardOverlay.describe(id, {}, -1, "", GameState.SNOWBALL_BASE_LEVEL)
		_check(enemy_upkeep.contains(color + "Na Manutenção do Oponente:" + END), "%s styles the new opponent upkeep header" % id)
	var upkeep_triggers: Dictionary = CardDB.data()["triggers"]
	for id in ["on_turn_start", "on_upkeep", "on_opp_forecast", "on_opp_upkeep"]:
		_check("Dispara quando começa" in String(upkeep_triggers[id]["text"]), "%s still explains that it fires at the start" % id)
	_check(CardView.colorize_rules("Se um efeito Ao Entrar acontecer, compre.").count(color) == 0, "mentions in plain rules text are not headers")
	var action_color := CardView.ACTION_KEYWORD_COL.to_html(false)
	var equipment := CardOverlay.describe("engrenagem_solta", {}, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	_check(equipment.contains("[b][color=#%s]Equipar[/color][/b] (1):" % action_color),
		"Equipar is blue in the actual card's rules")
	_check(equipment.contains("[color=#%s][b]Equipar[/b][/color] —" % action_color),
		"Equipar is explained in blue in the glossary")
	var crystal := CardOverlay.describe("cristal_do_poder", {}, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	_check(crystal.contains("[b][color=#%s]Equipar[/color][/b] (1):" % action_color),
		"Crystal's Equipar stays blue and uses the default speed wording")
	_check(crystal.contains("speed_instantaneo.png") and not crystal.contains("{lento}") and not crystal.contains("speed_lento.png"),
		"Crystal only shows the badge for its Instantaneo Ao Ativar")
	_check(equipment.contains("só na sua fase principal, com a Pilha vazia"),
		"Equipar glossary explains its timing")
	_check(CardDB.card("cristal_do_poder")["equip_from_field"]["speed"] == "lento",
		"Crystal's Equipar still runs at Lento speed")
	quit(1 if failures else 0)
