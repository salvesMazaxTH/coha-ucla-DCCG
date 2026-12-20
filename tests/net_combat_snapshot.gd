extends SceneTree
## Round-trips the authoritative combat snapshot over JSON, as NetClient does.

var failures := 0
var messages: Array[Dictionary] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := GameState.new("fogo", "agua")
	var combat := host.combat_system()
	host.step = "damage"
	host.players[0]["mana_sources"] = [true, false, true]
	host.players[0]["temporary_mana"] = 2
	host.stops = [{"own": {"draw": false}}, {"opp": {"end": false}}]
	host.auto_pass = [true, false]
	combat.selected_attackers = [11]
	combat.declared_attackers = [11]
	combat.block_assignments = {11: [21, 22]}
	combat.blocker_assignments = {21: [11], 22: [11]}
	combat.blocker_orders = {11: [22, 21]}
	combat.damage_assignments = {11: {22: 3, 21: 1, 0: 2}}
	combat.damage_dealt = true
	var rs := RemoteState.new("fogo", "agua")
	rs.seat = 1
	rs.send = func(msg: Dictionary) -> void: messages.append(msg)
	var wire: Dictionary = JSON.parse_string(JSON.stringify(StateView.snapshot(host, 1)))
	rs.apply_snapshot(wire)
	var seen := rs.combat_system()
	check(rs.step == host.step, "combat step")
	check(seen.selected_attackers == [11] and seen.declared_attackers == [11], "attackers")
	check(seen.block_assignments == combat.block_assignments and seen.blocker_assignments == combat.blocker_assignments, "bidirectional blockers")
	check(seen.blocker_orders == combat.blocker_orders and seen.damage_assignments == combat.damage_assignments and seen.damage_dealt, "ordered blocker and damage routes")
	check(rs.players[0]["mana_sources"] == [true, false, true] and int(rs.players[0]["temporary_mana"]) == 2, "orbs survive transport")
	check(rs.stops[0].is_empty() and rs.stops[1] == host.stops[1] and not rs.auto_pass[1], "reconnect restores only own preferences")
	rs.assign_blocker(1, 11, 21)
	rs.unassign_blocker(1, 21, 11)
	rs.adjust_damage_assignment(1, 11, 0, -1)
	rs.confirm_damage_assignments(1)
	rs.set_stop(1, false, "draw", false)
	check(messages == [
		{"t": "act", "a": "assign_blocker", "attacker": 11, "blocker": 21},
		{"t": "act", "a": "unassign_blocker", "attacker": 11, "blocker": 21},
		{"t": "act", "a": "adjust_damage", "attacker": 11, "blocker": 0, "delta": -1},
		{"t": "act", "a": "confirm_damage"},
		{"t": "act", "a": "stop", "own": false, "step": "draw", "on": false},
	], "packet args including unassign order and trample target")
	_check_forced_interception("scamarlate_violeta", "maria_helena", 0)
	_check_forced_interception("tigre_do_capim_alto", "tutu", 1)
	print("net combat snapshot: ", failures, " failures")
	quit(failures)

## The defender's own UI must see that this was forced by Provocation, even after reconnecting.
func _check_forced_interception(attacker_id: String, forced_id: String, blocker_atk: int) -> void:
	var g := GameState.new("fogo", "agua", 41)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "combat"
	var attacker := Card.new(g._uid(), attacker_id, 0, "board")
	attacker.enter_board(false)
	g.players[0]["board"].append(attacker)
	var saint := Card.new(g._uid(), forced_id, 1, "board")
	saint.enter_board(false)
	g.players[1]["board"].append(saint)
	var c := g.combat_system()
	c.declared_attackers = [attacker.uid]
	c.start_blockers()
	check(c.block_assignments.get(attacker.uid, []) == [saint.uid] and g.atk_of(saint) == blocker_atk, "%s is forced to block %s with low ATK" % [forced_id, attacker_id])
	var rs := RemoteState.new()
	rs.seat = 1
	var outgoing: Array[Dictionary] = []
	rs.send = func(msg: Dictionary): outgoing.append(msg)
	rs.apply_snapshot(JSON.parse_string(JSON.stringify(StateView.snapshot(g, 1))))
	var remote_combat := rs.combat_system()
	check(remote_combat.provocation_attackers.has(attacker.uid) and remote_combat.short_blocked_attackers().is_empty(),
		"online blocker confirmation is enabled for a forced interception")
	rs.confirm_blockers(1)
	check(outgoing == [{"t": "act", "a": "confirm_blockers"}], "confirmation uses the normal remote action")
	check(not g.confirm_blockers(1).is_empty() and g.window != "blockers", "server accepts and advances combat")
	# A later snapshot without the exemption must clear stale markers. Two voluntary ATK
	# still do not satisfy the same attacker, and no older marker may bypass that rule.
	c.provocation_attackers.clear()
	var voluntary_id := "dragaozinho_flamejante" if attacker_id == "tigre_do_capim_alto" else "draco_lanca_aerea"
	var voluntary := Card.new(g._uid(), voluntary_id, 1, "board")
	voluntary.enter_board(false)
	g.players[1]["board"].append(voluntary)
	c.declared_attackers = [attacker.uid]
	c.block_assignments[attacker.uid] = [voluntary.uid]
	rs.apply_snapshot(JSON.parse_string(JSON.stringify(StateView.snapshot(g, 1))))
	check(remote_combat.provocation_attackers.is_empty() and remote_combat.short_blocked_attackers() == [attacker.uid],
		"fresh snapshot removes the exemption from a block not marked forced")
