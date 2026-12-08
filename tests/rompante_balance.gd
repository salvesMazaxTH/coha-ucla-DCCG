extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, name: String) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failures += 1

func _put(g: GameState, p: int, id: String) -> Card:
	var card := Card.new(g._uid(), id, p, "board")
	card.enter_board(false)
	g.players[p].board.append(card)
	return card

func _flush(g: GameState) -> void:
	for i in range(20):
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)

func _run() -> void:
	for id in ["nerithia", "layla_veyr", "cruzada_pe_de_chumbo", "berengar_voss", "cumulonimbra", "vincent_morvane"]:
		_check(not CardDB.card(id).get("keywords", []).has("rompante"), id + " lost Rompante")
	for id in ["carrasco_da_ceifa", "ronan", "alderion_arauto_da_primavera", "leone_daverio", "trovao_arrependido"]:
		_check(CardDB.card(id).get("keywords", []).has("rompante"), id + " keeps Rompante")
	for row in [["beemote_da_cratera_de_jade", 8, 6, 5], ["cadete_ganha_medalha", 3, 3, 2], ["brasilio_cinzeiro", 5, 5, 4], ["sopra_brasas", 3, 2, 2], ["caca_raios_sem_mira", 4, 3, 3]]:
		var cd := CardDB.card(row[0])
		_check(cd.get("cost") == row[1] and cd.get("atk") == row[2] and cd.get("hp") == row[3]
			and cd.get("keywords", []).has("rompante"), row[0] + " balance and Rompante")
	var g := GameState.new("fogo", "agua", 83)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.auto_pass = [false, false]
	_flush(g)
	var p := g.active
	var victim := _put(g, 1 - p, "rato_de_esgoto")
	var other := _put(g, 1 - p, "rato_de_esgoto")
	var layla := _put(g, p, "layla_veyr")
	layla.sick = true
	g._begin_enter(p, layla, victim.uid, false, false)
	g.check_state()
	_flush(g)
	_check(victim.is_stunned() and g.atk_of(layla) == 7 and not g.can_attack(layla),
		"Layla stuns and gains Power but cannot attack on arrival")
	layla.exhausted = true
	g._apply_effect(p, {"action": "stun", "target": "enemy_unit"}, other.uid)
	g.check_state()
	_flush(g)
	_check(not layla.exhausted and g.atk_of(layla) == 9 and not g.can_attack(layla),
		"second stun still readies Layla but does not remove summoning sickness")
	quit(1 if failures else 0)
