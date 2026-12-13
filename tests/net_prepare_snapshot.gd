extends SceneTree
## Checks the public Preparar zone, private banished cards, and normal play packet reuse.

var failures := 0
var packets: Array[Dictionary] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", detail)

func _run() -> void:
	var host := GameState.new("fogo", "agua")
	host.turn = 4
	var prepared := Card.new(9001, "eletroad", 0, "exile")
	prepared.prepared_turn = 4
	var secret := Card.new(9002, "espirito_carregado", 0, "banished")
	host.players[0]["exile"] = [prepared]
	host.players[0]["banished"] = [secret]
	var opp_view: Dictionary = JSON.parse_string(JSON.stringify(StateView.snapshot(host, 1)))
	var own_view := StateView.snapshot(host, 0)
	var shown: Array = opp_view["players"][0]["exile"]
	var hidden: Array = opp_view["players"][0]["banished"]
	_check(shown[0]["card_id"] == "eletroad" and int(shown[0]["prepared_turn"]) == 4, "prepared card and turn public")
	_check(hidden[0]["card_id"] == "" and hidden[0].size() == 2, "unrelated banished card identity still private")
	_check(own_view["players"][0]["banished"][0]["card_id"] == "espirito_carregado", "owner still sees private banished card")
	_check(opp_view["players"][0]["hand"][0]["card_id"] == "" and opp_view["players"][0]["deck"][0]["card_id"] == "", "deck and hand privacy unchanged")
	var rs := RemoteState.new("fogo", "agua")
	rs.seat = 1
	rs.send = func(msg: Dictionary) -> void: packets.append(msg)
	rs.apply_snapshot(opp_view)
	var ready_later: Card = rs.players[0]["exile"][0]
	_check(ready_later.prepared_turn == 4 and ready_later.zone == "exile", "reconnect rebuilds prepared Card")
	rs.prepare_card(1, 9010)
	rs.play_card(1, 9010)
	_check(packets.size() == 2 and packets[0] == {"t": "act", "a": "prepare", "uid": 9010}, "prepare requests authoritative server")
	_check(packets.size() == 2 and packets[1]["a"] == "play" and packets[1]["uid"] == 9010, "same normal play route for prepared UID")
	print("net prepare snapshot: ", failures, " failures")
	quit(failures)
