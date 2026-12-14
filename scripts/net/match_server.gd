extends SceneTree
## Authoritative match server. GameState lives only here; clients send actions and
## receive events plus a per-seat snapshot (StateView), so the opponent's hand never leaves the server.
## Run: godot --headless --path . -s scripts/net/match_server.gd -- [port]
## Plain ws:// on localhost; tools/serve_web.js proxies wss://<host>:8060/ws to it.
##
## client -> server (JSON):
##   {t:"create", format, deck:<deck>}               -> {t:"room", code, seat, token}
##   {t:"join", code, format, deck:<deck>}           -> {t:"room", code, seat, token}   (mirror matches allowed)
##     <deck> is a prebuilt id (DeckDB.ids()) or the player's own deck {name, description, leader, cards},
##     which is validated with DeckDB.check_incoming and kept per room as "room:<code>:<seat>"
##     format is "standard" (the default if missing) or a Commander variant (requires the corresponding deck payload).
##   {t:"resume", code, token}               -> {t:"start", ...} again (reconnect)
##   {t:"act", a:<action>, ...args}          -> broadcast {t:"events"} or {t:"reject"} to the sender
## create/join/resume also carry version (the app's application/config/version); a different one gets error{msg}.
## actions: mulligan{uids} (none to keep, all to redraw); play{uid,target} prepare{uid} incarnation{target} ability{target}
##          toggle_attacker{uid} select_all_attackers declare_attackers declare_all_attackers
##          assign_blocker{attacker,blocker} unassign_blocker{attacker,blocker} confirm_blockers
##          adjust_damage{attacker,blocker,delta}
##          reset_damage confirm_damage end_combat enter_tapped{tapped} effect_choice{index,target}
##          end_turn pass pass_all{on} auto{on} stop{own,step,on} discard{uids} search{uid}
## server -> client: room, start{seat,decks,deck_data,snap}, events{events,snap}, reject{a},
## opponent{connected}, error{msg}. deck_data holds the contents of the "room:" decks.

const MatchSeries = preload("res://scripts/engine/match_series.gd")
const ROOM_TTL := 1800.0 ## seconds an empty room is kept
const MatchStatsServer = preload("res://scripts/net/match_stats_server.gd")

var server := TCPServer.new()
var pending: Array = [] ## peers that have not identified yet
var rooms: Dictionary = {} ## code -> room
var stats: Node

func _initialize() -> void:
	stats = MatchStatsServer.new()
	root.add_child.call_deferred(stats)
	stats.recorded.connect(_on_stats_recorded)
	stats.recording_failed.connect(_on_stats_recording_failed)
	var port := 8061
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and String(args[0]).is_valid_int():
		port = int(args[0])
	var err := server.listen(port, "127.0.0.1")
	if err != OK:
		printerr("match_server: cannot listen on %d (%s)" % [port, error_string(err)])
		quit(1)
		return
	print("match_server listening on ws://127.0.0.1:%d" % port)

func _process(_delta: float) -> bool:
	while server.is_connection_available():
		var ws := WebSocketPeer.new()
		ws.accept_stream(server.take_connection())
		pending.append({"ws": ws, "t": Time.get_ticks_msec()})
	for p in pending.duplicate():
		var ws: WebSocketPeer = p["ws"]
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			pending.erase(p)
			continue
		_drain_lobby(ws)
		if pending.has(p) and Time.get_ticks_msec() - p["t"] > int(p.get("ttl_ms", 15000)):
			ws.close()
			pending.erase(p)
	for code in rooms.keys():
		var r: Dictionary = rooms[code]
		if r.get("stats_retry", false) and Time.get_ticks_msec() >= int(r.get("stats_retry_at", 0)):
			_record_if_over(r)
		for seat in 2:
			var ws: WebSocketPeer = r["peers"][seat]
			if ws == null:
				continue
			ws.poll()
			if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
				r["peers"][seat] = null
				r["idle"] = Time.get_ticks_msec()
				_send(r["peers"][1 - seat], {"t": "opponent", "connected": false})
				continue
			while r["peers"][seat] == ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
				var msg = JSON.parse_string(ws.get_packet().get_string_from_utf8())
				if typeof(msg) == TYPE_DICTIONARY:
					_handle_room(r, seat, msg)
		_tick_previous_stats(r)
		_tick_stack_hold(r)
		if (
			not bool(r.get("stats_retry", false)) and r.get("previous_stats", []).is_empty() and r["peers"][0] == null and r["peers"][1] == null
			and Time.get_ticks_msec() - r["idle"] > ROOM_TTL * 1000.0
		):
			rooms.erase(code)
			DeckDB.clear_custom("%s%s:" % [DeckDB.ROOM_PREFIX, code])
	return false

## The server owns the pause; both seats receive the held stack before the resolve snapshot.
func _tick_stack_hold(r: Dictionary) -> void:
	var g: GameState = r["g"]
	if g == null:
		return
	var stack := g.stack_system()
	var sid := stack.presentation_hold_sid()
	if sid == 0:
		r.erase("stack_hold_sid")
		return
	var now := Time.get_ticks_msec()
	if int(r.get("stack_hold_sid", 0)) != sid:
		r["stack_hold_sid"] = sid
		r["stack_hold_until"] = now + roundi(stack.presentation_delay(true) * 1000.0)
		return
	if now < int(r["stack_hold_until"]):
		return
	r.erase("stack_hold_sid")
	var events := stack.resume_presentation(sid)
	if events.is_empty():
		return
	_count_plays(r, events)
	_record_if_over(r)
	for s in 2:
		_send(r["peers"][s], {"t": "events", "events": StateView.filter_events(events, s), "snap": StateView.snapshot(g, s), "series": _series_snapshot(r)})


func _drain_lobby(ws: WebSocketPeer) -> void:
	var peer := _pending_peer(ws)
	if peer.is_empty() or bool(peer.get("identifying", false)):
		return
	while ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
		var msg = JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if typeof(msg) != TYPE_DICTIONARY:
			continue
		peer["identifying"] = true
		_handle_lobby(ws, msg)
		if not pending.any(func(p): return p["ws"] == ws):
			return # seated: the room loop owns this peer now
		if bool(peer.get("identifying", false)):
			return

# ---------------------------------------------------------------- lobby

func _code() -> String:
	var letters := "ABCDEFGHJKMNPQRSTUVWXYZ" # no I/L/O
	while true:
		var c := ""
		for i in 4:
			c += letters[randi() % letters.length()]
		if not rooms.has(c):
			return c
	return ""

func _handle_lobby(ws: WebSocketPeer, m: Dictionary) -> void:
	var peer := _pending_peer(ws)
	if peer.is_empty():
		return
	if m.get("t", "") in ["create", "join", "resume"]:
		var version_error := _version_error(String(m.get("version", "")))
		if not version_error.is_empty():
			_send(ws, {"t": "error", "msg": version_error})
			peer["identifying"] = false
			return
	var format: Variant = m.get("format", "standard")
	if m.get("t", "") in ["create", "join"]:
		if format not in DeckDB.FORMATS:
			_send(ws, {"t": "error", "msg": "Formato de partida inválido."})
			peer["identifying"] = false
			return
		if m.get("t") == "join":
			var requested: Variant = rooms.get(str(m.get("code", "")).to_upper())
			if requested != null and requested.get("format", "standard") != format:
				var required := DeckDB.format_label(requested["format"])
				_send(ws, {"t": "error", "msg": "Esta sala é do formato %s. Selecione esse formato para entrar." % required})
				peer["identifying"] = false
				return
	if m.get("t") == "join":
		var room: Dictionary = rooms.get(str(m.get("code", "")).to_upper(), {})
		if not room.is_empty() and bool(room.get("best_of_three", false)):
			if not bool(m.get("series_client", false)):
				_send(ws, {"t": "error", "msg": "Esta sala é Melhor de 3 e requer um cliente compatível."})
				peer["identifying"] = false
				return
			if room["tokens"][1] != "":
				_send(ws, {"t": "error", "msg": "Sala cheia."})
				peer["identifying"] = false
				return
			if str(m.get("series_accept", "")) != room["invite_id"]:
				_send(ws, {"t": "series_invite", "code": str(m.get("code", "")).to_upper(), "invite_id": room["invite_id"]})
				peer["t"] = Time.get_ticks_msec()
				peer["ttl_ms"] = 120000 # give the invite overlay time to be read
				peer["identifying"] = false
				return
	var identity := {"user_id": "", "deck_key": "", "error": ""}
	# Commander decks are local and do not enter the account's standard deck statistics.
	if format == "standard" and m.get("t", "") in ["create", "join"] and bool(m.get("account", false)):
		var access_token := String(m.get("access_token", ""))
		if access_token.is_empty():
			_send(ws, {"t": "error", "msg": "Sessão da conta indisponível. Entre novamente."})
			peer["identifying"] = false
			return
		identity = await stats.identify(access_token, String(m.get("deck_key", "")), m.get("deck"))
		if _pending_peer(ws).is_empty() or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			return
		if not String(identity.get("error", "")).is_empty():
			_send(ws, {"t": "error", "msg": identity.error})
			peer["identifying"] = false
			return
	match m.get("t", ""):
		"create":
			var code := _code()
			var accepted := _accept_deck(code, 0, m.get("deck"), String(format))
			if accepted["error"] != "":
				_send(ws, {"t": "error", "msg": accepted["error"]})
				peer["identifying"] = false
				return
			var deck: String = accepted["id"]
			var token := _token()
			rooms[code] = {"g": null, "best_of_three": bool(m.get("best_of_three", false)), "invite_id": _token(), "format": format, "decks": [deck, ""], "peers": [ws, null],
				"match_id": Crypto.new().generate_random_bytes(16).hex_encode(), "identities": [identity, {}],
				"tokens": [token, ""], "idle": Time.get_ticks_msec()}
			_unpend(ws)
			_send(ws, {"t": "room", "code": code, "seat": 0, "token": token, "deck": deck, "format": format, "best_of_three": rooms[code].get("best_of_three", false)})
		"join":
			var code := String(m.get("code", "")).to_upper()
			var r = rooms.get(code)
			if r == null:
				_send(ws, {"t": "error", "msg": "Sala não encontrada."})
				peer["identifying"] = false
				return
			if r["tokens"][1] != "":
				_send(ws, {"t": "error", "msg": "Sala cheia."})
				peer["identifying"] = false
				return
			if bool(r.get("best_of_three", false)) and str(m.get("series_accept", "")) != r["invite_id"]:
				_send(ws, {"t": "error", "msg": "O convite da série expirou. Digite o código novamente."})
				peer["identifying"] = false
				return
			var accepted := _accept_deck(code, 1, m.get("deck"), String(format))
			if accepted["error"] != "":
				_send(ws, {"t": "error", "msg": accepted["error"]})
				peer["identifying"] = false
				return
			var join_deck: String = accepted["id"]
			var token := _token()
			r["decks"][1] = join_deck
			r["identities"][1] = identity
			r["tokens"][1] = token
			r["peers"][1] = ws
			_unpend(ws)
			_send(ws, {"t": "room", "code": code, "seat": 1, "token": token, "deck": r["decks"][1], "format": format, "best_of_three": rooms[code].get("best_of_three", false)})
			var opener := randi_range(0, 1)
			if bool(r.get("best_of_three", false)):
				r["series"] = MatchSeries.new(opener)
			_start_room_game(r, opener)
		"resume":
			var code := String(m.get("code", "")).to_upper()
			var r = rooms.get(code)
			var token := String(m.get("token", ""))
			var seat := -1
			if r != null and token != "":
				seat = r["tokens"].find(token)
			if seat < 0:
				_send(ws, {"t": "error", "msg": "Sala expirada."})
				peer["identifying"] = false
				return
			var old: WebSocketPeer = r["peers"][seat]
			if old != null:
				old.close()
			r["peers"][seat] = ws
			_unpend(ws)
			_send(ws, {"t": "room", "code": code, "seat": seat, "token": token, "deck": r["decks"][seat], "format": r.get("format", "standard"), "best_of_three": r.get("best_of_three", false)})
			if r["g"] != null:
				_send_start(r, seat)
				_send(r["peers"][1 - seat], {"t": "opponent", "connected": true})
				_maybe_advance_series(r)
	peer["identifying"] = false

## Empty when the client runs the same game version as this server, otherwise the warning to show the player.
## Every player is checked against the server, so two players in one room always share a version.
func _version_error(client_version: String) -> String:
	var server_version := NetClient.game_version()
	if client_version == server_version:
		return ""
	var client_label := "v%s" % client_version if not client_version.is_empty() else "muito antiga (sem número)"
	return "Versão diferente: seu app está na %s e o servidor está na v%s. Atualize o app (ou reinicie o servidor, se for ele o desatualizado)." % [client_label, server_version]

func _pending_peer(ws: WebSocketPeer) -> Dictionary:
	for peer in pending:
		if peer["ws"] == ws:
			return peer
	return {}

## A client names its deck either by prebuilt id or by sending the full contents of one of the player's
## own decks. Contents are never trusted: DeckDB.check_incoming applies every deck rule, and only then is
## the deck registered under a room-specific id ("room:<code>:<seat>"). Returns {id, error}.
func _accept_deck(code: String, seat: int, raw: Variant, format: String) -> Dictionary:
	var room_deck_id := "%s%s:%d" % [DeckDB.ROOM_PREFIX, code, seat]
	var payload_format: Variant = raw.get("format", "standard") if raw is Dictionary else "standard"
	if payload_format != format:
		return {"id": "", "error": "O deck não corresponde ao formato escolhido."}
	if DeckDB.is_commander_format(format):
		var check := DeckDB.check_commander_deck(raw)
		if not check.errors.is_empty():
			return {"id": "", "error": "Deck inválido: %s" % check.errors[0]}
		if not DeckDB.register_commander_deck(room_deck_id, check.deck):
			return {"id": "", "error": "Não foi possível registrar o deck de Comandante."}
		return {"id": room_deck_id, "error": ""}
	if raw is String:
		if DeckDB.ids().has(raw) and DeckDB.validate(raw).is_empty() and not DeckDB.is_deck_banned(raw):
			return {"id": raw, "error": ""}
		return {"id": "", "error": "Deck inválido."}
	var checked := DeckDB.check_incoming(raw)
	var errors: Array = checked["errors"]
	if not errors.is_empty():
		return {"id": "", "error": "Deck inválido: %s." % errors[0]}
	var deck: Dictionary = checked["deck"]
	DeckDB.register_custom(
		room_deck_id, deck["name"], deck["description"], deck["leader"], deck["cards"],
		String(deck.get("incarnation_id", "")), DeckDB.domain_selection_in(deck),
	)
	return {"id": room_deck_id, "error": ""}

## The contents of the room's decks that are not prebuilt, so each client can register them before the match.
func _custom_deck_contents(r: Dictionary) -> Dictionary:
	var contents: Dictionary = {}
	for deck_id in r["decks"]:
		if String(deck_id).begins_with(DeckDB.ROOM_PREFIX):
			contents[deck_id] = DeckDB.get_deck(deck_id)
	return contents

func _unpend(ws: WebSocketPeer) -> void:
	for p in pending.duplicate():
		if p["ws"] == ws:
			pending.erase(p)

func _token() -> String:
	return "%08x%08x" % [randi(), randi()]

# ---------------------------------------------------------------- match

func _series_snapshot(r: Dictionary) -> Dictionary:
	var series: MatchSeries = r.get("series")
	return series.snapshot() if series != null else {}

func _start_room_game(r: Dictionary, opener: int) -> void:
	if bool(r.get("stats_retry", false)):
		if not r.has("previous_stats"):
			r["previous_stats"] = []
		r["previous_stats"].append([r["match_id"], r["identities"].duplicate(true), r["g"].winner, _profile_data(r), r["stats_retry_at"]])
	if r.has("series"):
		if not r.has("series_match_ids"):
			r["series_match_ids"] = []
		r["series_match_ids"].append(r["match_id"])
	r["match_id"] = Crypto.new().generate_random_bytes(16).hex_encode()
	for key in ["stats_queued", "stats_retry", "stats_retry_at", "plays", "stack_hold_sid", "stack_hold_until"]:
		r.erase(key)
	r["g"] = GameState.new(r["decks"][0], r["decks"][1], 0, opener)
	r["g"].stack_system().show_auto_passed_triggers = true
	for seat in 2:
		_send_start(r, seat)

func _tick_previous_stats(r: Dictionary) -> void:
	var remaining: Array = r.get("previous_stats", [])
	for record: Array in remaining.duplicate():
		if Time.get_ticks_msec() < int(record[4]):
			continue
		if stats.enqueue(record[0], record[1], record[2], record[3]):
			remaining.erase(record)
		else:
			record[4] = Time.get_ticks_msec() + 10000

func _maybe_advance_series(r: Dictionary) -> bool:
	var series: MatchSeries = r.get("series")
	if series == null:
		return false
	for ws: WebSocketPeer in r["peers"]:
		if ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			return false
	if not series.advance():
		return false
	_start_room_game(r, series.first_seat)
	return true

func _send_start(r: Dictionary, seat: int) -> void:
	_send(r["peers"][seat], {
		"t": "start", "seat": seat, "decks": r["decks"], "format": r.get("format", "standard"),
		"deck_data": _custom_deck_contents(r), "snap": StateView.snapshot(r["g"], seat), "series": _series_snapshot(r),
	})

func _handle_room(r: Dictionary, seat: int, m: Dictionary) -> void:
	r["idle"] = Time.get_ticks_msec()
	var series: MatchSeries = r.get("series")
	var kind := str(m.get("t", ""))
	if kind in ["series_ready", "series_retire"]:
		if series == null or r["g"] == null or r["g"].phase != "over":
			return
		var game_no := int(m.get("game", -1))
		var changed := series.confirm(seat, game_no) if kind == "series_ready" else series.retire(seat, game_no)
		if changed and not _maybe_advance_series(r):
			for s in 2:
				_send(r["peers"][s], {"t": "series_state", "series": _series_snapshot(r)})
		return
	if kind != "act" or r["g"] == null:
		return
	var g: GameState = r["g"]
	if series != null and int(m.get("series_game", -1)) != series.game_no:
		return # action sent for an old round
	if m.get("a", "") in ["auto", "stop"]: # a setting, not a move: allowed off-turn, never rejected
		var ev := g.set_auto_pass(seat, bool(m.get("on", true))) if m.get("a", "") == "auto" \
				else g.set_stop(seat, bool(m.get("own", true)), str(m.get("step", "")), bool(m.get("on", true)))
		_count_plays(r, ev)
		_record_if_over(r)
		for s in 2:
			_send(r["peers"][s], {"t": "events", "events": StateView.filter_events(ev, s), "snap": StateView.snapshot(g, s), "series": _series_snapshot(r)})
		return
	# PASSAR TUDO is a setting and can be switched during the opponent's turn.
	if m.get("a", "") == "pass_all":
		var pass_all_events := g.pass_rest_of_turn(seat) if bool(m.get("on", true)) else g.cancel_pass_rest_of_turn(seat)
		_count_plays(r, pass_all_events)
		_record_if_over(r)
		for s in 2:
			_send(r["peers"][s], {"t": "events", "events": StateView.filter_events(pass_all_events, s), "snap": StateView.snapshot(g, s), "series": _series_snapshot(r)})
		return
	var events := g.concede(seat) if m.get("a", "") == "concede" else _apply(g, seat, m) # conceding is allowed off-turn
	if events.is_empty():
		_send(r["peers"][seat], {"t": "reject", "a": m.get("a", "")})
		return
	_count_plays(r, events)
	_record_if_over(r)
	for s in 2:
		_send(r["peers"][s], {"t": "events", "events": StateView.filter_events(events, s), "snap": StateView.snapshot(g, s), "series": _series_snapshot(r)})

## Counts every card each seat played, for the profile's "most played" numbers.
func _count_plays(r: Dictionary, events: Array) -> void:
	if not r.has("plays"):
		r["plays"] = [{}, {}]
	for event in events:
		if event is Dictionary and event.get("type", "") == "play":
			var seat := int(event.get("player", -1))
			var card_id := String(event.get("card_id", ""))
			if seat in [0, 1] and not card_id.is_empty():
				r["plays"][seat][card_id] = int(r["plays"][seat].get(card_id, 0)) + 1

## What each seat's deck looked like in this match, plus what was played from it.
func _profile_data(r: Dictionary) -> Array:
	var data: Array = [{}, {}]
	for seat in 2:
		var deck_id := String(r["decks"][seat])
		if deck_id.is_empty() or not DeckDB.has(deck_id):
			continue
		var deck: Dictionary = DeckDB.get_deck(deck_id)
		var leader_id := String(deck.get("leader", ""))
		var cards: Dictionary = deck.get("cards", {})
		data[seat] = {
			"leader_id": leader_id,
			"deck_cards": cards,
			"deck_domains": DeckDB.domains_in(leader_id, cards, String(deck.get("incarnation_id", "")), DeckDB.domain_selection_in(deck)),
			"card_plays": r.get("plays", [{}, {}])[seat],
		}
	return data

func _record_if_over(r: Dictionary) -> void:
	var g: GameState = r["g"]
	if g == null or g.phase != "over":
		return
	var series: MatchSeries = r.get("series")
	if series != null:
		series.finish(g.winner, func() -> int: return randi_range(0, 1))
	if bool(r.get("stats_queued", false)):
		return
	if DeckDB.is_commander_format(r.get("format", "standard")) or DeckDB.development_mode_enabled():
		r["stats_queued"] = true
		return
	if stats.enqueue(r["match_id"], r["identities"], g.winner, _profile_data(r)):
		r["stats_queued"] = true
		r["stats_retry"] = false
	else:
		if not bool(r.get("stats_retry", false)):
			for seat in 2:
				_send(r["peers"][seat], {"t": "stats_error", "msg": "Não foi possível guardar o resultado; o servidor tentará novamente."})
		r["stats_retry"] = true
		r["stats_retry_at"] = Time.get_ticks_msec() + 10000

func _on_stats_recorded(match_id: String) -> void:
	for r in rooms.values():
		if r.get("match_id", "") == match_id or match_id in r.get("series_match_ids", []):
			for seat in 2:
				_send(r["peers"][seat], {"t": "stats_saved"})

func _on_stats_recording_failed(match_id: String) -> void:
	for r in rooms.values():
		if r.get("match_id", "") == match_id or match_id in r.get("series_match_ids", []):
			for seat in 2:
				_send(r["peers"][seat], {"t": "stats_error", "msg": "Estatísticas pendentes: o servidor tentará novamente."})

func _ints(a) -> Array:
	var out: Array = []
	if typeof(a) == TYPE_ARRAY:
		for v in a:
			out.append(int(v))
	return out

func _apply(g: GameState, p: int, m: Dictionary) -> Array:
	if m.get("a", "") == "mulligan":
		var uids: Variant = m.get("uids", [])
		return g.mulligan(p, _ints(uids)) if uids is Array else []
	if g.phase == "over" or g.decider() != p:
		return []
	match m.get("a", ""):
		"play":
			return g.play_card(
				p, int(m.get("uid", 0)), int(m.get("target", 0)), int(m.get("target2", 0)),
				int(m.get("slot", -1)), int(m.get("banish", 0)),
			)
		"prepare": return g.prepare_card(p, int(m.get("uid", 0)))
		"incarnation": return g.cast_incarnation(p, int(m.get("target", 0)), int(m.get("slot", -1)), int(m.get("banish", 0)))
		"ability": return g.use_ability(p, int(m.get("target", 0)), int(m.get("payer", 0)))
		"ability_grave_cost":
			var grave_payers: Variant = m.get("grave_payers")
			return g.use_ability(p, int(m.get("target", 0)), int(m.get("payer", 0)), grave_payers) if grave_payers is Array and not grave_payers.is_empty() else []
		"equip_from_field": return g.equip_from_field(p, int(m.get("uid", 0)), int(m.get("target", 0)))
		"activate": return g.activate(p, int(m.get("uid", 0)), int(m.get("target", 0)), int(m.get("payer", 0)))
		"effect_choice": return g.choose_effect_option(p, int(m.get("index", -1)), int(m.get("target", 0)))
		"activate_discard": return g.begin_activation_discard(p, int(m.get("uid", 0)))
		"transform": return g.transform(p, int(m.get("uid", 0)))
		"go_to_combat": return g.go_to_combat(p)
		"skip_combat": return g.skip_combat(p)
		"toggle_attacker": return g.toggle_attacker(p, int(m.get("uid", 0)))
		"select_all_attackers": return g.select_all_attackers(p)
		"declare_attackers": return g.declare_attackers(p)
		"declare_all_attackers": return g.declare_all_attackers(p)
		"assign_blocker": return g.assign_blocker(p, int(m.get("attacker", 0)), int(m.get("blocker", 0)))
		"unassign_blocker": return g.unassign_blocker(p, int(m.get("blocker", 0)), int(m.get("attacker", 0)))
		"confirm_blockers": return g.confirm_blockers(p)
		"adjust_damage": return g.adjust_damage_assignment(p, int(m.get("attacker", 0)), int(m.get("blocker", 0)), int(m.get("delta", 0)))
		"reset_damage": return g.reset_damage_assignment(p)
		"confirm_damage": return g.confirm_damage_assignments(p)
		"end_combat": return g.end_combat(p)
		"enter_tapped": return g.choose_enter_tapped(p, bool(m.get("tapped", false)))
		"end_turn": return g.end_turn(p)
		"pass": return g.pass_priority(p)
		"discard": return g.discard(p, _ints(m.get("uids")))
		"search": return g.choose_search(p, int(m.get("uid", 0)))
		"scry": return g.resolve_scry(p, _ints(m.get("away")), _ints(m.get("top")))
		"enter": return g.choose_enter_target(p, int(m.get("target", 0)))
	return []

func _send(ws, msg: Dictionary) -> void:
	if ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))
