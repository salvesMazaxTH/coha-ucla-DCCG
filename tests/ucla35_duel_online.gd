extends "res://tests/ucla35_online_rooms.gd"

func run() -> void:
	await _connect(0)
	await _connect(1)
	var base := {"format":"ucla35","version":NetClient.game_version()}
	var deck: Dictionary = Decks.data.farol
	var deckarg := {"cards":deck.cards,"domains":deck.domains}
	_tx(0,base.merged({"t":"create","deck":deckarg}))
	var room: Dictionary = await _rx(0,"room")
	if room.is_empty():
		quit(1)
		return
	_tx(1,base.merged({"t":"join","code":room.code,"deck":deckarg}))
	await _rx(1,"room")
	var start := [Wire.decode((await _rx(0,"start35")).get("payload","")), Wire.decode((await _rx(1,"start35")).get("payload",""))]
	if start.any(func(state): return state.is_empty()):
		quit(1)
		return
	var active: int = 0 if start[0].active == 0 else 1
	var defender := 1 - active
	var authority: Control = _rooms[room.code].board
	var body := CardDB.card("sineiro_sem_pressa")
	authority.set_card_at(active,0,0,body,3,{"summoning_sick":false})
	authority.set_card_at(defender,0,0,body,4,{"summoning_sick":false})
	authority.set_card_at(defender,0,1,body,2,{"summoning_sick":false})
	authority.set_card_at(defender,0,4,body,6,{"summoning_sick":false})
	_send_state(_rooms[room.code],active)
	_send_state(_rooms[room.code],defender)
	var state := [Wire.decode((await _rx(0,"state35")).payload), Wire.decode((await _rx(1,"state35")).payload)]
	_tx(active,{"t":"act35","rev":state[active].rev,"a":"duel","source":[0,0,0]})
	state = [Wire.decode((await _rx(0,"state35")).payload), Wire.decode((await _rx(1,"state35")).payload)]
	ck(state[defender].pending.get("duel",false) and state[defender].pending.source == Vector3i(0,0,0) and state[defender].pending.origin == Vector3i(1,0,0) and not state[active].pending.has("duel"),"remote player sees local blocker prompt and opponent sees waiting")
	_tx(defender,{"t":"act35","rev":state[defender].rev,"a":"duel_block","target":[0,0,1]})
	state = [Wire.decode((await _rx(0,"state35")).payload), Wire.decode((await _rx(1,"state35")).payload)]
	var attacker := Vector3i(0,0,0)
	var original := Vector3i(1,0,0)
	var blocker := Vector3i(1,0,1)
	ck(state[active].board[attacker].damage == 2 and state[active].board[attacker].live.exhausted and state[active].board[original].damage == 0 and not state[active].board.has(blocker),"authority resolves simultaneous damage against actual blocker, not original target")
	var visual: Array = state[defender].spell_fx.filter(func(fx): return fx.get("trigger") == "battlefield_duel")
	ck(visual.size() == 1 and visual.front().source == Vector3i(1,0,0) and visual.front().targets == [Vector3i(0,0,0),Vector3i(0,0,1)],"native duel replay payload broadcasts both exact blocker and initial target")
	ck(state[active].duel_turn == state[active].turn and state[active].stack.is_empty() and state[active].pending.is_empty(),"after blocking, no spell window or leftover choice")
	for peer in peers:
		peer.close()
	quit(failures)
