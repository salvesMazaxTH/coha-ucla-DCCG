extends "res://tests/ucla35_online_rooms.gd"
const FormationDecks := preload("res://data/ucla35/formation_prebuilts.json")

func state(index: int, message_type := "state35") -> Dictionary:
	return Wire.decode((await _rx(index,message_type)).get("payload",""))

func run() -> void:
	var front: Control = load("res://scenes/ucla35_frontend.tscn").instantiate()
	root.add_child(front)
	front.menu_screens.show_hub(false)
	var picker: Button = front.layer.find_child("FormatPickerButton",true,false)
	picker.pressed.emit()
	var option: Button = front.layer.find_child("ModeOption_formation",true,false)
	option.pressed.emit()
	await process_frame
	await process_frame
	ck(front.menu_screens.hub_format == "formation" and front.menu_screens.sel_deck.begins_with("ucla35:formation:"),"real Online gallery selects Formation and a 50-card deck")
	await _connect(0)
	await _connect(1)
	var base := {"format":"formation","version":NetClient.game_version()}
	var deck: Dictionary = FormationDecks.data.enxame
	var payload := {"cards":deck.cards,"domains":deck.domains}
	var standard: Dictionary = Decks.data.farol
	_tx(0,base.merged({"t":"create","deck":{"cards":standard.cards,"domains":standard.domains}}))
	ck(not (await _rx(0,"error")).is_empty(),"Formation room rejects Standard deck")
	_tx(0,base.merged({"t":"create","deck":payload}))
	var room := await _rx(0,"room")
	if room.is_empty():
		quit(1)
		return
	_tx(1,base.merged({"t":"join","code":room.code,"format":"ucla35","deck":payload},true))
	ck(not (await _rx(1,"error")).is_empty(),"wrong format cannot join a Formation room")
	_tx(1,base.merged({"t":"join","code":room.code,"deck":payload}))
	var guest := await _rx(1,"room")
	var a := await state(0,"start35")
	var b := await state(1,"start35")
	if a.is_empty() or b.is_empty():
		quit(1)
		return
	ck(guest.format == "formation" and a.match_format == "formation" and b.match_format == "formation" and a.players[0].hand.size() == 6 and b.players[0].hand.size() == 6 and a.players[1].hand.all(func(id): return id == null),"mode is authoritative and each peer has a private six-card opening")
	var replica := Board.instantiate()
	root.add_child(replica)
	replica._local_play = true
	replica._online_sender = func(m): _tx(1,m)
	replica._online_link = true
	replica.set_online_snapshot(b)
	ck(replica._is_formation() and replica._formation_mulligan_hud.visible,"guest sees a real Mulligan prompt")
	replica._choose_formation_mulligan(0,true)
	a = await state(0)
	b = await state(1)
	ck(a.turn == 0 and b.mulligan_done == [true,false],"guest may mulligan first without choosing for host")
	_tx(0,{"t":"act35","rev":a.rev,"a":"mulligan35","redraw":false})
	a = await state(0)
	b = await state(1)
	if a.is_empty() or b.is_empty():
		quit(1)
		return
	ck(a.turn == 1 and b.active == 1-a.active and a.mulligan_done == [true,true],"both choices start the same turn")
	var active: int = a.active
	var other := 1-active
	var r: Dictionary = _rooms[room.code]
	var board: Control = r.board
	var def := CardDB.card("lobo_de_tapete")
	board.set_card_at(active,0,0,def,6,{"summoning_sick":false})
	board.set_card_at(other,0,0,def,2,{"summoning_sick":false})
	board.set_card_at(other,0,1,def,2,{"summoning_sick":false})
	_send_state(r,active)
	var att := await state(active)
	_tx(active,{"t":"act35","rev":att.rev,"a":"battle35","attackers":[[0,0,0]]})
	att = await state(active)
	var defending := await state(other)
	if att.is_empty() or defending.is_empty():
		quit(1)
		return
	ck(att.formation_turn == 1 and att.board.has(Vector3i(0,0,0)) and att.board.size() == 1 and defending.grave[0].size() == 2,"battle uses shared damage across columns and publishes deaths to both clients")
	board._opening._players[active].hand.assign(["lobo_de_tapete","lobo_de_tapete","lobo_de_tapete","lobo_de_tapete","lobo_de_tapete","lobo_de_tapete","lobo_de_tapete","lobo_de_tapete"])
	_tx(active,{"t":"act35","rev":att.rev,"a":"continue"})
	att = await state(active)
	defending = await state(other)
	if att.get("pre_end",false):
		_tx(other,{"t":"act35","rev":defending.rev,"a":"continue"})
		att = await state(active)
		defending = await state(other)
	ck(att.get("formation_discard",-1) == 0 and defending.get("formation_discard",-1) == 1,"end-turn hand limit is a private active-seat decision")
	if att.get("formation_discard",-1) == 0:
		_tx(active,{"t":"act35","rev":att.rev,"a":"discard35","indices":[0]})
		att = await state(active)
		defending = await state(other)
		ck(att.turn == 2 and att.players[0].hand.size() == 7 and att.grave[0].size() == 1,"one discard advances turn and goes to the visible cemetery")
	peers[1].close()
	await _rx(0,"opponent")
	await _connect(1)
	_tx(1,base.merged({"t":"resume","code":room.code,"token":guest.token}))
	await _rx(1,"room")
	b = await state(1,"start35")
	ck(b.get("match_format") == "formation" and b.get("turn") == 2,"rejoin restores mode and turn")
	for peer in peers:
		peer.close()
	front.queue_free()
	quit(failures)
