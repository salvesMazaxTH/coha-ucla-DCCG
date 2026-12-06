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
	print("net combat snapshot: ", failures, " failures")
	quit(failures)
