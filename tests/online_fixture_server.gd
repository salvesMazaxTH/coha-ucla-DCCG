extends "res://scripts/net/match_server.gd"
## Isolated server fixture for private sacrifice/choice and movement integration.
var prepared := false

func _send(peer: Variant, packet: Dictionary) -> void:
	if packet.get("t", "") == "start" and peer != null:
		var room: Dictionary = rooms[String(peer.code)]
		if not prepared:
			prepared = true
			var engine: RefCounted = room.engine
			engine.state.turn = 2
			engine.state.events = []
			room.round_start = 0
			for owner in range(2):
				engine.state.players[owner].mana_sources = [true, true, true, true, true, true, true, true, true, true]
				engine.state.players[owner].mana = 10
				engine.state.players[owner].max_mana = 10
				engine.state.players[owner].hand = []
			for spec in [[0, "diabrete_sombrio", 0, 0], [0, "rato_do_ossuario", 0, 1], [1, "fenix_menor", 0, 3]]:
				var unit: Dictionary = engine._make_card_instance(String(spec[1]), int(spec[0]))
				unit.zone = "board"
				unit.entered_turn = 0
				engine.state.players[int(spec[0])].board[int(spec[2])][int(spec[3])] = unit
			for spec in [[0, "esther"], [1, "labareda"]]:
				var card: Dictionary = engine._make_card_instance(String(spec[1]), int(spec[0]))
				card.zone = "hand"
				engine.state.players[int(spec[0])].hand.append(card)
		packet["snap"] = Protocol.client_state(room.engine, int(peer.seat))
	super._send(peer, packet)
