extends "res://scripts/ucla35/online_server.gd"
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
var inbox := [[], [], []]
var peers: Array[WebSocketPeer] = []

func _initialize() -> void:
	super._initialize()
	run.call_deferred()

func ck(ok: bool, note: String) -> void:
	print(("PASS " if ok else "FAIL ") + note)
	if not ok:
		failures += 1

func _connect(index: int) -> void:
	var p := WebSocketPeer.new()
	p.inbound_buffer_size = 262144
	if index < peers.size():
		peers[index] = p
	else:
		peers.append(p)
	var args := OS.get_cmdline_user_args()
	var port := int(args[0]) if not args.is_empty() else 8063
	p.connect_to_url("ws://127.0.0.1:%d" % port)
	for _i in 100:
		p.poll()
		if p.get_ready_state() == WebSocketPeer.STATE_OPEN:
			break
		await process_frame

func _tx(index: int, m: Dictionary) -> void:
	peers[index].send_text(JSON.stringify(m))

func _rx(index: int, kind: String) -> Dictionary:
	for _i in 150:
		var p := peers[index]
		p.poll()
		while p.get_available_packet_count() > 0:
			var m: Variant = RemoteState.normalize(JSON.parse_string(p.get_packet().get_string_from_utf8()))
			if m is Dictionary:
				inbox[index].append(m)
		for i in inbox[index].size():
			if inbox[index][i].get("t") == kind:
				return inbox[index].pop_at(i)
		await process_frame
	ck(false,"timed out receiving " + kind)
	return {}

func run() -> void:
	var front: Control = load("res://scenes/ucla35_frontend.tscn").instantiate()
	root.add_child(front)
	front.menu_screens._entered_menu = true
	front.menu_screens.show_menu()
	var online_button: Button
	for button in front.layer.find_children("*","Button",true,false):
		if button.text == "ONLINE":
			online_button = button
	ck(is_instance_valid(online_button) and not online_button.disabled,"native menu has enabled ONLINE")
	if is_instance_valid(online_button):
		online_button.pressed.emit()
	ck(front.menu_screens.hub_format == "ucla35" and front.net.ucla35,"online opens the native 3.5 deck hub")
	front.queue_free()

	await _connect(0)
	await _connect(1)
	await _connect(2)
	var base := {"format":"ucla35","version":NetClient.game_version()}
	var deck_a: Dictionary = Decks.data.brasa
	var deck_b: Dictionary = Decks.data.farol
	var create := base.merged({"t":"create","best_of_three":true,"deck":{"cards":deck_a.cards,"domains":deck_a.domains}})
	_tx(2,create.merged({"format":"standard"},true))
	ck(not (await _rx(2,"error")).is_empty(),"legacy UCLA 1 protocol refused")
	_tx(2,create.merged({"version":"0.0.legacy"},true))
	ck(not (await _rx(2,"error")).is_empty(),"stale app version refused")
	_tx(0,create)
	var room: Dictionary = await _rx(0,"room")
	if room.is_empty():
		quit(1)
		return
	ck(room.best_of_three and room.seat == 0 and room.code.length() == 4,"host receives correct code and series mode")
	var join := base.merged({"t":"join","code":room.code,"deck":{"cards":deck_b.cards,"domains":deck_b.domains}})
	_tx(1,join)
	var invite: Dictionary = await _rx(1,"series_invite")
	_tx(1,join.merged({"series_accept":invite.get("invite_id","")}))
	var guest_room: Dictionary = await _rx(1,"room")
	var starts := [await _rx(0,"start35"), await _rx(1,"start35")]
	if starts.any(func(p): return p.is_empty()):
		quit(1)
		return
	var state := starts.map(func(p): return Wire.decode(p.payload))
	ck(not guest_room.is_empty() and guest_room.token != room.token,"distinct resume tokens per seat")
	ck(state[0].active != state[1].active and state[0].series.game == 1,"own seat at bottom and one first player")
	for view in state:
		ck(view.max_orbs == [1, 1] and view.filled == [1, 1] and view.temp == [0, 0], "authoritative snapshots report one permanent opening orb per seat")
		ck(view.players[0].hand.all(func(card): return card is String) and view.players[1].hand.all(func(card): return card == null) and not view.players[0].has("deck") and not view.players[1].has("deck"),"recipient sees only their own hand, no deck order")
	var active: int = 0 if state[0].active == 0 else 1
	var other := 1-active
	var authority: Control = _rooms[room.code].board
	authority._opening._players[active].hand = ["lobo_de_tapete"]
	_send_state(_rooms[room.code],active)
	state[active] = Wire.decode((await _rx(active,"state35")).payload)
	var replica := Board.instantiate()
	root.add_child(replica)
	replica._local_play = true
	replica._online_sender = func(m): _tx(active,m)
	replica._online_link = true
	replica.set_online_snapshot(state[active])
	ck(replica._legal_targets(0,0).has(Vector3i(0,3,0)) and not replica._combat_button.disabled,"explorable own hand and valid reserve in real board UI")
	_tx(other,{"t":"act35","rev":state[other].rev,"a":"continue"})
	ck(not (await _rx(other,"reject")).is_empty(),"out-of-turn action rejected")
	await _rx(other,"state35")
	ck(replica._play_local_card(0,0,Vector3i(0,3,0)),"real board input transmits a cast to the server")
	state = [Wire.decode((await _rx(0,"state35")).payload),Wire.decode((await _rx(1,"state35")).payload)]
	replica.set_online_snapshot(state[active])
	ck(state[active].board[Vector3i(0,3,0)].id == "lobo_de_tapete" and state[other].board[Vector3i(1,3,0)].id == "lobo_de_tapete","authoritative cast appears in opposite seats consistently")
	_tx(active,{"t":"act35","rev":state[active].rev,"a":"continue"})
	state = [Wire.decode((await _rx(0,"state35")).payload),Wire.decode((await _rx(1,"state35")).payload)]
	if bool(state[other].pre_end):
		_tx(other,{"t":"act35","rev":state[other].rev,"a":"continue"})
		state = [Wire.decode((await _rx(0,"state35")).payload),Wire.decode((await _rx(1,"state35")).payload)]
	ck(state[other].active == 0 and int(state[other].turn) == 2 and not state[other].settling,"end turn publishes only settled next-turn state")
	peers[1].close()
	await _rx(0,"opponent")
	await _connect(1)
	_tx(1,base.merged({"t":"resume","code":room.code,"token":guest_room.token}))
	await _rx(1,"room")
	var resume: Dictionary = Wire.decode((await _rx(1,"start35")).payload)
	ck(resume.turn == 2 and resume.board.size() == 1,"rejoin restores authoritative board and turn")
	replica._online_sender = func(m): _tx(1,m)
	replica.set_online_snapshot(resume)
	replica._settings_gear.pressed.emit()
	var concede: Button = replica._match_settings.find_child("ConcedeMatch",true,false)
	ck(is_instance_valid(concede) and concede.visible and not concede.disabled,"online replica has an enabled concede button")
	concede.pressed.emit()
	var confirmation := replica.get_node_or_null("ConfirmConcede") as ConfirmationDialog
	ck(is_instance_valid(confirmation),"online concede opens confirmation")
	if not is_instance_valid(confirmation):
		quit(1)
		return
	confirmation.confirmed.emit()
	state = [Wire.decode((await _rx(0,"state35")).payload),Wire.decode((await _rx(1,"state35")).payload)]
	ck(state[0].winner == 0 and state[1].winner == 1 and state[0].series.score == [1,0],"concede awards opponent the series round")
	_tx(0,{"t":"series_ready","game":1})
	await _rx(0,"state35")
	await _rx(1,"state35")
	_tx(1,{"t":"series_ready","game":1})
	var round_two: Dictionary = Wire.decode((await _rx(0,"start35")).payload)
	ck(round_two.series.game == 2 and round_two.active != state[0].first,"both confirmations start the second round with starter flipped")
	var visual_host: Control = _rooms[room.code].board
	visual_host.set_card_at(1,2,0,CardDB.card("lobo_de_tapete"),1)
	visual_host._capture_online_spell_fx({"id":"bola_de_fogo","seat":0,"target":Vector3i(1,2,0)})
	var shot: Dictionary = OnlineBoard.snapshot(visual_host,1).spell_fx[0]
	ck(shot.id == "bola_de_fogo" and shot.seat == 1 and shot.targets == [Vector3i(0,2,0)] and not shot.has("item"),"spell VFX snapshot includes only public FX, with mirrored source and target")
	visual_host.play_card_effect_fx("ronan", "on_move",Vector3i(1,2,0),[Vector3i(0,2,1)],{"type":"damage"})
	var triggered: Dictionary = OnlineBoard.snapshot(visual_host,1).spell_fx[1]
	ck(triggered.source == Vector3i(0,2,0) and triggered.targets == [Vector3i(1,2,1)] and triggered.trigger == "on_move","native triggered FX retains card, event and relative public coordinates")
	var seat: int = int(round_two.active)
	visual_host._opening._players[0].hand = []
	visual_host._opening._players[1].hand = []
	visual_host.set_card_at(seat,3,0,CardDB.card("rei_gelado"),7,{"summoning_sick":false})
	# Use the real client action decoder first to verify validity, then move over the live WebSocket.
	ck(Wire.decode_target([0,2,2],seat) == Vector3i(seat,2,2) and Wire.decode_target([0,2,3],seat) == Wire.VOID,"wire admits the third center slot and rejects a fourth")
	_tx(seat,{"t":"act35","rev":round_two.rev,"a":"move","source":[0,3,0],"target":[0,2,2]})
	var moved := [Wire.decode((await _rx(0,"state35")).payload), Wire.decode((await _rx(1,"state35")).payload)]
	var expected_king := Vector3i(0,2,2)
	var own_blocks: Array = moved[seat].board.keys().filter(func(slot): return slot.x == 1 and slot.y == 2 and moved[seat].board[slot].id == "bloco_glacial")
	ck(moved[seat].board.get(expected_king,{}).get("id") == "rei_gelado" and moved[1-seat].board.get(Vector3i(1,2,2),{}).get("id") == "rei_gelado" and own_blocks.size() == 1,"online third-slot move mirrors the King and places exactly one opposing center Block")
	var summon := Vector3i(seat,3,1)
	visual_host.set_card_at(seat,3,0,CardDB.card("serene"),3,{"summoning_sick":false})
	visual_host._filled[seat] = 10
	visual_host._opening._players[seat].hand = ["neria_guia_do_vau"]
	visual_host._opening._players[1-seat].hand = []
	_tx(seat,{"t":"act35","rev":moved[seat].rev,"a":"play","index":0,"target":[0,3,1]})
	var played := [Wire.decode((await _rx(0,"state35")).payload), Wire.decode((await _rx(1,"state35")).payload)]
	ck(played[seat].board.get(Wire.point(summon,seat),{}).get("id") == "neria_guia_do_vau" and played[seat].stack.is_empty() and visual_host._has_next_unit_deploy(seat),"server sends settled summon plus ETB without making owner pass despite Serene")
	quit(failures)
