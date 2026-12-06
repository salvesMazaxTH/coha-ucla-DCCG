extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	_check(CardDB.errors().is_empty(), "leader and card definitions validate")
	for id in CardDB.data()["leaders"]:
		var ld := CardDB.leader(id)
		var expected := 40 if id == "tharox" else 25
		_check(CardDB.leader_starting_hp(ld) == expected, "%s: %d initial/max life" % [id, expected])
	_check(CardDB.leader_starting_hp({"hp": 99, "ability": {"starting_hp": 50}}) == 25,
		"legacy stats and active abilities cannot override starting life")
	_check(CardDB.leader_starting_hp({"ability": {"passive": true, "starting_hp": 31}}) == 31,
		"another Leader can explicitly define starting life as a passive")
	var game := GameState.new("rochosa", "naira_big_ramp", 119)
	_check(game.players[0].leader_hp == 40 and game.players[0].leader_max == 40
		and game.players[1].leader_hp == 25 and game.players[1].leader_max == 25,
		"authoritative match has 40/40 and 25/25 before mulligan")
	game.choose_opening_hand(0, false)
	game.choose_opening_hand(1, false)
	_check(not game.can_use_ability(0) and game.use_ability(0).is_empty(), "Tharox cannot use his old activation")
	game.deal_damage(GameState.LEADER_UID[0], 3, null)
	_check(game.players[0].leader_hp == 37 and game.players[0].leader_max == 40,
		"Tharox's passive sets the initial maximum, not recurring healing or a locked maximum")
	quit(1 if failures else 0)
