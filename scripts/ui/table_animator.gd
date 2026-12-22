class_name TableAnimator
extends RefCounted
## Plays a batch of game events on the table: cards flying, attacks, hits, deaths, banners.
## Main (`host`) owns the table; the drawing tools come from FxLibrary, FxShots and FxCasts.

const FxLibraryScript = preload("res://scripts/ui/fx_library.gd")
const ICE := FxLibraryScript.ICE
const VardemLifeSiphon := preload("res://scripts/ui/vardem_life_siphon.gd")
const SofiForecastReveal = preload("res://scripts/ui/sofi_forecast_reveal.gd")

var host
var fx_library: FxLibrary
var fx_shots: FxShots
var fx_casts: FxCasts
var handoff_forecasts: Array[Dictionary] = []

## Read-only mirrors of Main's state, so the code below reads as it did inside Main.
var g:
	get:
		return host.g
var viewer: int:
	get:
		return host.viewer
var online: bool:
	get:
		return host.online
var vs_ai: bool:
	get:
		return host.vs_ai
var pending_pass: bool:
	get:
		return host.pending_pass
var fx: Control:
	get:
		return host.fx
var stage_w: float:
	get:
		return host.stage_w
var lane_cx: float:
	get:
		return host.lane_cx
var views: Dictionary:
	get:
		return host.views
var hand_uids: Dictionary:
	get:
		return host.hand_uids


func _init(host_node, library: FxLibrary, shots: FxShots, casts: FxCasts) -> void:
	host = host_node
	fx_library = library
	fx_shots = shots
	fx_casts = casts


## How long a revealed spell/ability stays frozen mid-screen: long enough for the
## opponent to read it, short for your own plays (you already know what you cast).
## Hot-seat shares one screen between both players, so it gets a middle value.
const REVEAL_HOLD := 2.78
const REVEAL_HOLD_OWN := 0.8
const REVEAL_HOLD_HOTSEAT := 1.5
const REVEAL_W := 280.0 ## on-screen width of a revealed spell
const FATIGUE_W := 240.0


func _reveal_hold(p: int) -> float:
	if not online and not vs_ai:
		return REVEAL_HOLD_HOTSEAT
	return REVEAL_HOLD_OWN if p == viewer else REVEAL_HOLD


## A Leader ability has no card to show: a banner with its name and text instead.
func _ability_banner(p: int, t: float, hold: float, passive := false) -> void:
	var ab: Dictionary = CardDB.leader(g.players[p]["leader_id"])["ability"]
	var kicker := "%s · %s do Líder" % [host.player_name(p), "Passiva" if passive else "Habilidade"]
	_action_banner(kicker, String(ab["name"]), String(ab.get("text", "")), t, hold)


func _action_banner(kicker: String, title: String, body: String, t: float, hold: float, node_name := "") -> void:
	var w := 440.0
	var box := PanelContainer.new()
	var sb := UITheme.box(Color(0.03, 0.03, 0.05, 0.94), 18, Color(UITheme.GOLD, 0.85), 2, 16)
	sb.set_content_margin_all(16)
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(w, 0)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)
	if node_name != "":
		box.name = node_name
	col.add_child(host.make_label(kicker, 15, Color(UITheme.TEXT, 0.7), HORIZONTAL_ALIGNMENT_CENTER, "bold"))
	col.add_child(host.make_label(title, 30, UITheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, "bold", 4))
	var tx: Label = host.make_label(body, 18, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, "body")
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size = Vector2(w - 32, 0)
	col.add_child(tx)
	box.z_index = 30
	box.modulate.a = 0.0
	fx.add_child(box)
	box.reset_size()
	box.position = Vector2(lane_cx - w / 2.0, 420 - box.size.y / 2.0)
	var tw := box.create_tween()
	tw.tween_interval(t)
	tw.tween_property(box, "modulate:a", 1.0, 0.2)
	tw.tween_interval(hold)
	tw.tween_property(box, "modulate:a", 0.0, 0.35)
	tw.tween_callback(box.queue_free)


## Cinematic band announcing who plays first: a dark strip across the board with a gold title.
func first_banner(p: int) -> void:
	var mine: bool = p == viewer if (online or vs_ai) else true
	var title := "VOCÊ COMEÇA" if mine else "OPONENTE COMEÇA"
	if not online and not vs_ai:
		title = "%s COMEÇA" % host.player_name(p).to_upper()
	var tint: Color = UITheme.GOLD_LIGHT if mine else Color("#ff8a80")
	var band := Control.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.z_index = 40
	band.modulate.a = 0.0
	fx.add_child(band)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.04, 0.82)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.size = Vector2(stage_w, 120)
	bg.position = Vector2(0, 360)
	band.add_child(bg)
	for y in [360.0, 478.0]:
		var line := ColorRect.new()
		line.color = Color(tint, 0.85)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.size = Vector2(stage_w, 2)
		line.position = Vector2(0, y)
		band.add_child(line)
	var sub: Label = host.make_label("PRIMEIRO TURNO", 16, Color(UITheme.TEXT, 0.65), HORIZONTAL_ALIGNMENT_CENTER, "body")
	sub.size = Vector2(stage_w, 24)
	sub.position = Vector2(0, 376)
	band.add_child(sub)
	var lb: Label = host.make_label(title, 46, tint, HORIZONTAL_ALIGNMENT_CENTER, "bold", 6)
	lb.size = Vector2(stage_w, 64)
	lb.position = Vector2(0, 404)
	band.add_child(lb)
	band.pivot_offset = Vector2(stage_w / 2.0, 420)
	band.scale = Vector2(1.12, 1.12)
	var tw := band.create_tween()
	tw.set_parallel(true)
	tw.tween_property(band, "modulate:a", 1.0, 0.3)
	tw.tween_property(band, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.3)
	tw.chain().tween_property(band, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(band.queue_free)


func elem_color(card_id: String) -> Color:
	return Color(CardDB.essence(CardDB.essences_of(CardDB.card(card_id))[0]).get("color", "#ffffff"))


func _count_ghosts(old: Dictionary) -> int:
	var n := 0
	for k in old:
		if k is int and k > 0 and not host._token_replay_hordes.has(k) and not views.has(k) and not old[k]["hand"] and old[k]["inst"].has("damage"):
			n += 1
	return n


const LEADER_DEATH_LAG := 0.1 ## the Leader's burst starts this long after the blow that kills it

## The dead Leader bursts at `burst_time`; the result screen waits for the burst to finish.
## Returns the moment (s) when the burst is over.
func play_leader_death(leader_view: LeaderView, burst_time: float) -> float:
	var burst_end: float = burst_time + host.fx_leader_death.play(leader_view, burst_time)
	host.leader_ko_time = maxf(host.leader_ko_time, burst_end - host.KO_OVERLAY_DELAY)
	return burst_end


func _finish_combat_shatters(pending: Dictionary, dying: Dictionary, hp: Dictionary, cursor: float) -> float:
	var after_combat := cursor + LEADER_DEATH_LAG
	var end := cursor
	for uid: int in pending:
		var commander_finish := bool(pending[uid])
		if not dying.has(uid) or (not commander_finish and int(hp.get(uid, 1)) > 0):
			continue
		var leader: LeaderView = views.get(uid)
		if is_instance_valid(leader):
			dying.erase(uid)
			var burst_at := after_combat
			if commander_finish:
				var spark := preload("res://scripts/ui/commander_defeat_spark.gd").new()
				fx.add_child(spark)
				var leader_to_fx: Transform2D = fx.get_global_transform().affine_inverse() * leader.get_global_transform()
				var from: Vector2 = leader_to_fx * LeaderView.COMMANDER_DAMAGE_RECT.get_center()
				var to: Vector2 = leader_to_fx * LeaderView.PC
				burst_at += spark.play(from, to, after_combat)
				var counter_tween := leader.create_tween()
				counter_tween.tween_interval(after_combat + 0.12)
				for i in 3:
					counter_tween.tween_callback(func(): leader.set_commander_damage(leader.commander_damage, leader.commander_damage_limit, true))
					if i < 2:
						counter_tween.tween_interval(0.24)
			end = maxf(end, play_leader_death(leader, burst_at))
	pending.clear()
	return end


## Plays the events out over the freshly rendered table: cards fly from where
## they were, attackers lunge, victims shake, numbers float, the dead dissolve.
# The per-portrait timeline keeps ward events in replay order even when the engine is ahead.
func _ward_at(leader: LeaderView, delay: float, action: Callable) -> void:
	var tw := leader.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(action)


func _ward_ribbon(source: LeaderView, target: Control, at: float) -> void:
	var ribbon := preload("res://scripts/ui/serene_ward_ribbon.gd").new()
	fx.add_child(ribbon)
	ribbon.play(source.position + Vector2(12.5, 109.0), fx_library.center_of(target), at)


## Play the existing elemental leads in parallel, then every member leaves on the same beat.
func _banish_group(group: Array, actors: Dictionary, old: Dictionary, ghosts: Array,
		short_lived: Dictionary, handled_exits: Dictionary, style: String, start: float) -> float:
	var members: Array[CardView] = []
	var styled: Array[CardView] = []
	for e: Dictionary in group:
		var uid := int(e["uid"])
		var card: CardView = actors.get(uid)
		if e.get("relic", false) and old.has(uid):
			card = fx_library.make_ghost(String(e["card_id"]), old[uid]["inst"], old[uid]["pose"])
			card.z_index = 20
		elif card == null or not ghosts.has(card) or handled_exits.has(card):
			continue
		# A never-rendered unit uses its stand-in. Do not schedule the fallback exit again.
		handled_exits[card] = true
		if not short_lived.has(uid):
			styled.append(card)
		members.append(card)
	if members.is_empty():
		return start
	var prelude := 0.0
	if style != "":
		for i in styled.size():
			prelude = maxf(prelude, fx_casts.destroy_cast(style, styled[i], start, i == 0))
	var impact := start + prelude
	for card in members:
		card.banish(impact, FxLibraryScript.BANISH_COL, 0.9)
		fx_library.banish_fx(fx_library.center_of(card), fx_library.pose_of(card)["w"], impact)
	Sfx.play_in("banish", impact)
	return impact + 0.35


func show_forecast_reveal(entry: Dictionary, delay: float = 0.0) -> void:
	if not is_instance_valid(fx):
		return
	var banner := SofiForecastReveal.new()
	banner.present(fx, Vector2(lane_cx, TableView.DIVIDER_Y - 28.0), entry, delay)


# The device handoff hides the replay entirely. Preserve only the public result.
func show_handoff_forecasts() -> void:
	var delay := 0.0
	for entry in handoff_forecasts:
		show_forecast_reveal(entry, delay)
		delay += SofiForecastReveal.lifetime(bool(entry.get("hit", false)))
	handoff_forecasts.clear()


func _is_token_actor(view: CardView) -> bool:
	return bool(view.inst.get("over", {}).get("token", CardDB.card(view.card_id).get("token", false)))


func _summon_is_token(event: Dictionary) -> bool:
	return bool(event.get("token_over", {}).get("token", CardDB.card(event["card_id"]).get("token", false)))


## Resolve a normal hit or token counterattack on the existing shared impact beat.
func _lunge_token_reply(striker: CardView, target: Control, src: int, dst: int, timing: Dictionary, cursor: float) -> Vector2:
	var token_striker := _is_token_actor(striker)
	var reciprocal: bool = src == timing["dst"] and dst == timing["src"]
	if reciprocal and (not token_striker or not timing["token_reply"]):
		if token_striker:
			fx_library.lunge_at_target(striker, target, timing["hit"] - FxLibraryScript.LUNGE_IMPACT_TIME)
			timing["token_reply"] = true
		return Vector2(timing["hit"], cursor)
	if src == timing["src"] and (not token_striker or dst != timing["dst"]):
		return Vector2(timing["hit"], cursor)
	fx_library.lunge_at_target(striker, target, cursor)
	timing["hit"] = cursor + FxLibraryScript.LUNGE_IMPACT_TIME
	timing["src"] = src
	timing["dst"] = dst
	timing["token_reply"] = false
	return Vector2(timing["hit"], cursor + FxLibraryScript.LUNGE_TOTAL_TIME)


## Build presentation-only strike groups. Keep one event per Leader and horde per
## wave, and leave other effects, unit damage, and the original event stream intact.
static func _group_horde_hits(events: Array, hidden: Dictionary) -> Array:
	if hidden.is_empty():
		return events
	var grouped: Array = []
	var pools := {}
	var in_wave := false
	for entry: Dictionary in events:
		var kind := String(entry["type"])
		if kind == "combat_damage" or kind == "combat_strike_wave":
			in_wave = true
			pools.clear()
		elif kind in ["combat_damage_resolved", "combat_end", "start_turn", "end_turn"]:
			in_wave = false
			pools.clear()
		var dst := int(entry.get("uid", 0))
		if not in_wave or dst not in GameState.LEADER_UID:
			grouped.append(entry)
			continue
		var src := int(entry.get("src", 0))
		var combat_hit := kind == "damage" and bool(entry.get("combat_hit", false))
		if combat_hit and hidden.has(src):
			var key := Vector2i(int(hidden[src]), dst)
			if pools.has(key):
				var first: Dictionary = pools[key]
				first["amount"] = int(first["amount"]) + int(entry["amount"])
				first["commander_damage_delta"] = int(first.get("commander_damage_delta", 0)) + int(entry.get("commander_damage_delta", 0))
				first["hp_after"] = entry.get("hp_after", first.get("hp_after", 0))
			else:
				var first := entry.duplicate()
				pools[key] = first
				grouped.append(first)
			continue
		# Individual blows stay individual, even after lethal. A change of life that
		# isn't a combat strike keeps its own chronological beat.
		if (kind == "damage" and not combat_hit) or kind in ["heal", "leader_executed", "healing_goal_won", "leader_life_set", "lethal_ward", "death_prevented"]:
			pools.erase(Vector2i(0, dst))
			pools.erase(Vector2i(1, dst))
		grouped.append(entry)
	return grouped


## Animate the visible horde itself, or a single representative if the row was removed
## by the final snapshot. A later wave cannot start before this one has returned home.
func _horde_strike(row: Control, target: Control, t: float) -> void:
	var tw := row.create_tween()
	tw.tween_interval(t)
	tw.tween_callback(func():
		if not is_instance_valid(target) or not row.visible:
			return
		var rest := row.position
		var resting_z := row.z_index
		row.z_index = 20
		var toward := (fx_library.center_of(target) - fx_library.center_of(row)) * 0.72
		var strike := row.create_tween()
		strike.tween_property(row, "position", rest - toward * 0.18, FxLibraryScript.LUNGE_WINDUP_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		strike.tween_property(row, "position", rest + toward, FxLibraryScript.LUNGE_STRIKE_TIME).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		strike.tween_interval(FxLibraryScript.LUNGE_HOLD_TIME)
		strike.tween_property(row, "position", rest, FxLibraryScript.LUNGE_RETURN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		strike.tween_callback(func(): row.z_index = resting_z))


func _horde_impact(owner: int, row: Control, target: Control, hits: Dictionary, cursor: float, together := -1.0) -> Vector2:
	if not hits.has(owner):
		var launch := cursor if together < 0.0 else maxf(0.0, together - FxLibraryScript.LUNGE_IMPACT_TIME)
		_horde_strike(row, target, launch)
		hits[owner] = launch + FxLibraryScript.LUNGE_IMPACT_TIME
		cursor = maxf(cursor, launch + FxLibraryScript.LUNGE_TOTAL_TIME)
	return Vector2(float(hits[owner]), cursor)


const TOKEN_RETURN_TIME := 0.26


func _pile_departure_view(token: Dictionary) -> CardView:
	var leaving := fx_library.make_ghost(token["card_id"], token["inst"], token["pose"], 0.84)
	leaving.name = &"PileTokenDeparture"
	leaving.z_index = 21
	return leaving


func _finish_pile_replacement(card: CardView, shelf: Control, at: float) -> void:
	var resting_scale := card.scale
	var tw := card.create_tween()
	tw.tween_interval(at)
	tw.tween_callback(card.show)
	tw.tween_property(card, "scale", resting_scale, 0.21).from(resting_scale * 0.78).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_instance_valid(shelf):
		tw.tween_callback(func():
			if is_instance_valid(shelf):
				shelf.show())
	else:
		tw.tween_property(card, "modulate:a", 0.0, 0.14)
	tw.tween_callback(card.queue_free)


func _fly_token_to_stack(card_view: CardView, token: Card, delay: float) -> void:
	var from := fx_library.pose_of(card_view)
	var center: Vector2 = host._token_shelf_center_local(token.owner, token.uid)
	var to := {"c": center, "rot": 0.0, "w": CardView.BASE.x * 0.72}
	card_view.z_index = 20
	var flight := fx_library.fly_card(card_view, from, to, delay, TOKEN_RETURN_TIME, 12.0)
	flight.tween_callback(card_view.queue_free)


## If the replay held survivors on the field until its final redraw, give them the same return.
func return_stacked_tokens(old: Dictionary) -> float:
	var duration := 0.0
	for uid: int in old:
		var token: Card = g.find_unit(uid)
		if token == null or not token.is_token() or views.has(uid):
			continue
		var before: Dictionary = old[uid]
		var card_view := fx_library.make_ghost(before["card_id"], before["inst"], before["pose"])
		_fly_token_to_stack(card_view, token, 0.0)
		duration = TOKEN_RETURN_TIME
	return duration


## Returns the time (s) at which everything has settled.
func animate(events: Array, old: Dictionary, later_batches: Array = [], pile_origins: Dictionary = {},
		pile_replacements: Array = [], departed_tokens: Array = [], pile_targets: Dictionary = {}) -> float:
	if pending_pass:
		for entry in events:
			if entry.get("type") == "sofi_forecast_revealed":
				handoff_forecasts.append(entry)
		return 0.0
	if fx == null:
		return 0.0
	var bursts := 0
	for e in events:
		if e["type"] == "trigger":
			bursts += 1
	fx_library.fx_chain_scale = 1.0 / maxf(1.0, (bursts + _count_ghosts(old)) / 3.0)
	fx_library.fx_scale = fx_library.fx_chain_scale * GraphicsQuality.effect_detail
	var actors := views.duplicate()
	var horde_uids: Dictionary = host._token_replay_hordes
	var horde_views := {}
	var horde_ghosts: Array[CardView] = []
	for owner: int in [0, 1]:
		if not horde_uids.values().has(owner):
			continue
		var pose: Dictionary = host.horde_replay_pose(owner)
		if pose.is_empty():
			continue
		var row: Control = pose.get("view") as Control
		if not is_instance_valid(row) or row.is_queued_for_deletion():
			var card_id := String(pose.get("card_id", ""))
			if card_id.is_empty():
				continue
			var proxy := fx_library.make_ghost(card_id, pose.get("inst", {}), pose)
			horde_ghosts.append(proxy)
			row = proxy
		horde_views[owner] = row
	var ward_timeline := {}
	for uid in GameState.LEADER_UID:
		var visible_leader: LeaderView = actors.get(uid)
		if is_instance_valid(visible_leader) and visible_leader.serene_ward.shown_turns > 0:
			ward_timeline[uid] = visible_leader.serene_ward.until_turn
	var ghosts: Array = []
	var exiled := { } ## uids banished by these events: they get the banish effect, not the death dissolve
	var banish_groups: Dictionary = {}
	var played_banish_groups: Dictionary = {}
	var special_relic_exit_uids := { } ## relics whose dedicated event already animates their exit
	for e in events:
		if e["type"] == "banish":
			exiled[e["uid"]] = true
			var visual_group := int(e.get("visual_group", 0))
			if visual_group > 0:
				if not banish_groups.has(visual_group):
					banish_groups[visual_group] = []
				banish_groups[visual_group].append(e)
		elif e["type"] == "lethal_ward":
			special_relic_exit_uids[int(e["uid"])] = true
		elif e["type"] == "death_prevented":
			special_relic_exit_uids[int(e["ward_uid"])] = true
	var token_returns := {} # visual actors of tokens still on the board
	var ghost_exiled: Array = [] ## parallel to ghosts
	for k in old:
		if k is int and k > 0 and not horde_uids.has(k) and not views.has(k) and not old[k]["hand"] and old[k]["inst"].has("damage"):
			var gh := fx_library.make_ghost(old[k]["card_id"], old[k]["inst"], old[k]["pose"])
			actors[k] = gh
			var token: Card = g.find_unit(k)
			if token != null and token.is_token() and not exiled.has(k):
				token_returns[gh] = token
				continue
			ghosts.append(gh)
			ghost_exiled.append(exiled.has(k))
	# A unit summoned and killed inside the same batch (the Fantoche de Trapos taking a blow in Hikari's
	# place) is neither in `old` nor on the re-rendered table, so nothing would show it. Give it a ghost
	# standing in the next free cell of its owner's lane: it pops in at its "summon" event, takes the
	# hit like any unit, and dissolves at its "death" event.
	var died_uids := { }
	for e in events:
		if e["type"] == "death":
			died_uids[e["uid"]] = true
	var short_lived := { } ## uid -> ghost of a unit that lives and dies inside this batch
	var short_lived_per_player := { }
	var short_lived_token_per_player := { }
	var short_lived_token_counts := { }
	for e in events:
		if e["type"] == "summon" and died_uids.has(e["uid"]) and _summon_is_token(e):
			var owner: int = e["player"]
			short_lived_token_counts[owner] = int(short_lived_token_counts.get(owner, 0)) + 1
	var dissolved_early := { } ## ghosts already dissolved at their death (the settle loop skips them)
	for e in events:
		if (
			e["type"] != "summon" or not died_uids.has(e["uid"])
			or horde_uids.has(e["uid"]) or views.has(e["uid"]) or old.has(e["uid"]) or short_lived.has(e["uid"])
		):
			continue
		var owner_player: int = e["player"]
		var summon_inst := {"owner": owner_player, "uid": e["uid"], "over": e.get("token_over", {})}
		var short_ghost := fx_library.make_ghost(e["card_id"], summon_inst, { "c": Vector2.ZERO, "rot": 0.0, "w": 1.0 })
		var arrival_pose: Dictionary
		if _summon_is_token(e):
			var slot := int(short_lived_token_per_player.get(owner_player, 0))
			short_lived_token_per_player[owner_player] = slot + 1
			arrival_pose = host.token_replay_pose(owner_player, slot, int(short_lived_token_counts[owner_player]))
		else:
			var lane_index: int = host.laid_out_slots(owner_player) + int(short_lived_per_player.get(owner_player, 0))
			short_lived_per_player[owner_player] = int(short_lived_per_player.get(owner_player, 0)) + 1
			var lane_cell: Vector2 = host.board_cell(lane_index + 1, lane_index)
			var lane_y: float = host.board_lane_y(owner_player)
			arrival_pose = {
				"c": Vector2(roundf(lane_cell.x + lane_cell.y / 2.0), roundf(lane_y) + short_ghost.size.y / 2.0),
				"rot": 0.0,
				"w": short_ghost.size.x,
			}
		fx_library.apply_pose(short_ghost, arrival_pose)
		short_ghost.set_meta(&"arrival_scale", short_ghost.scale)
		short_ghost.scale = Vector2.ZERO # hidden until its summon event pops it in
		short_ghost.z_index = 20
		actors[e["uid"]] = short_ghost
		short_lived[e["uid"]] = short_ghost
		ghosts.append(short_ghost)
		ghost_exiled.append(false)
	var statuses := preload("res://scripts/ui/replay_card_status.gd").new()
	statuses.begin(events, later_batches, actors, old, views)
	var cursor := 0.0
	var handled := { }
	var appear := { }
	var plunder_draw_sources := {}
	var enemy_draw_end := 0.0
	# The snapshot can already include later queued draws. Keep those card backs out
	# of the fan until the batch that actually plays them.
	var enemy_backs: Dictionary = host.enemy_hand_backs
	for batch: Array in [events] + later_batches:
		for entry: Dictionary in batch:
			if entry.get("type") != "draw" or int(entry["player"]) == viewer:
				continue
			var back: CardView = enemy_backs.get(int(entry["uid"]))
			if is_instance_valid(back):
				back.hide()
				back.set_meta(&"draw_pending", true)
	host.sync_enemy_hand_count()
	var placed_uids := { } ## units whose "card placed" sound already played with their "play" event
	var in_combat := false
	var pending_combat_shatters := {}
	var strike_timing := {"src": 0, "dst": 0, "hit": 0.0, "token_reply": false}
	var horde_hits := {}
	var combat_token_uids := {}
	# These anchors are not card actors: no extra card, lunge or death ghost is created.
	var pile_anchors := {}
	var pile_trigger_tags := {}
	for center: Vector2 in pile_origins.values() + pile_targets.values():
		if pile_anchors.has(center):
			continue
		var anchor := Control.new()
		anchor.name = "PileProjectileOrigin"
		anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		anchor.position = center
		fx.add_child(anchor)
		pile_anchors[center] = anchor
	var pile_departures := {}
	for token: Dictionary in departed_tokens:
		var leaving := _pile_departure_view(token)
		pile_departures[token["uid"]] = leaving
		actors[token["uid"]] = leaving
	var pile_arrivals := {}
	for pair: Dictionary in pile_replacements:
		var dead: Dictionary = pair["dead"]
		var fresh: Dictionary = pair["fresh"]
		var leaving := _pile_departure_view(dead)
		actors[dead["uid"]] = leaving
		var arriving := fx_library.make_ghost(fresh["card_id"], fresh["inst"], fresh["pose"], 0.84)
		arriving.name = &"PileTokenArrival"
		arriving.z_index = 21
		arriving.hide()
		var shelf: Control = pair["shelf"]
		if is_instance_valid(shelf):
			shelf.hide()
		pile_departures[dead["uid"]] = leaving
		pile_arrivals[fresh["uid"]] = {"view": arriving, "shelf": shelf}
	var trig_card_id := ""
	var trig_src := 0 ## unit whose trigger caused the events that follow (0 = none)
	var trig_style := "" ## how that unit's shots fly: its card's "hit_fx", or the chosen option's own "hit_fx"
	var siphon_returns := {} ## Vardem uid -> scheduled absorption, for paired stat changes
	var trig_shots := 0 ## bolts that trigger already fired (only the first one charges up slowly)
	var volley_land_t := 0.0 ## when the trigger's last shot lands (the next one follows VOLLEY_GAP later)
	var trig_color := Color.TRANSPARENT ## color of the shots of a spell (its element); transparent = each effect's own color
	var area_cast_active := false ## an area cast just played: its hits land without shots and its destroys without the X
	var ritual_active := false ## a Fragmentos ritual just consumed its bearers: their destroys dissolve into Fragments without the X
	var destroy_cast_style := "" ## the spell being resolved burns ("fogo") or drowns ("agua") the unit it destroys instead of the X
	var fatigue_pending := false ## a Fadiga was just announced: the Leader hit that follows is the game's rule, not a card's effect
	# Leader HP: _render drew the final value, so rewind it to what it was before these events
	# and step it down/up at each hit's moment instead of jumping straight to the end.
	var leader_hp := { }
	var commander_damage := {}
	var commander_defeated := {}
	for e in events:
		if e["type"] == "game_over":
			var defeated: Array = e.get("commander_defeats", [])
			for p in mini(2, defeated.size()):
				if defeated[p]:
					commander_defeated[GameState.LEADER_UID[p]] = true
		if int(e.get("commander_damage_delta", 0)) > 0 and views.get(e.get("uid", 0)) is LeaderView:
			var uid: int = int(e["uid"])
			if not commander_damage.has(uid):
				commander_damage[uid] = views[uid].commander_damage
			commander_damage[uid] -= int(e["commander_damage_delta"])
		if e["type"] == "leader_executed" and views.get(e["uid"]) is LeaderView:
			# the execution animation drains the HP itself, so only rewind it to the value before the kill
			if not leader_hp.has(e["uid"]):
				leader_hp[e["uid"]] = views[e["uid"]].hp
			leader_hp[e["uid"]] += int(e["hp_before"])
		elif e["type"] in ["leader_life_set", "healing_goal_won"] and views.get(e["uid"]) is LeaderView:
			if not leader_hp.has(e["uid"]):
				leader_hp[e["uid"]] = views[e["uid"]].hp
			leader_hp[e["uid"]] += int(e["hp_before"]) - int(e["hp_after"])
		elif e["type"] in ["damage", "heal"] and e["uid"] < 0 and views.get(e["uid"]) is LeaderView:
			if not leader_hp.has(e["uid"]):
				leader_hp[e["uid"]] = views[e["uid"]].hp
			leader_hp[e["uid"]] += e["amount"] if e["type"] == "damage" else -e["amount"]
	# a Leader that ends up dead was drawn without its top half: it must be whole until its burst
	var dying_leaders := { }
	for uid in leader_hp:
		if views[uid].top_destroyed: # drawn broken only when the Leader is really down (an undying one never is)
			views[uid].top_destroyed = false
			dying_leaders[uid] = true
		views[uid].hp = leader_hp[uid]
		if commander_defeated.has(uid):
			dying_leaders[uid] = true
	for uid in commander_damage:
		views[uid].set_commander_damage(maxi(0, int(commander_damage[uid])), views[uid].commander_damage_limit)
	# Same for units on the board: rewind the damage counter shown on each card to what it was
	# before these events, then step it at each hit (so an AoE visibly ticks every card).
	var unit_damage := { }
	for e in events:
		if e["type"] in ["damage", "heal"] and e["uid"] > 0 and views.get(e["uid"]) is CardView and views[e["uid"]].inst.has("damage"):
			if not unit_damage.has(e["uid"]):
				unit_damage[e["uid"]] = views[e["uid"]].inst["damage"]
			unit_damage[e["uid"]] += -e["amount"] if e["type"] == "damage" else e["amount"]
	for uid in unit_damage:
		views[uid].inst["damage"] = unit_damage[uid]
		views[uid].queue_redraw()
	var timeline := _group_horde_hits(events, horde_uids)
	var drain_heal_index := -1
	var drain_heal_at := 0.0
	for event_index in timeline.size():
		var e: Dictionary = timeline[event_index]
		var et: String = e["type"]
		var drain_heal := event_index == drain_heal_index
		var protected_exchange := false
		if in_combat and not bool(e.get("spectral_opening", false)) and et in ["dodge", "supreme_shield_break"]:
			var source: CardView = actors.get(e.get("src", 0)) as CardView
			var target: CardView = actors.get(e.get("uid", 0)) as CardView
			protected_exchange = source != null and target != null and (
				_is_token_actor(source) or _is_token_actor(target)
			)
		# a new action or a blow from some other unit ends the trigger's chain of effects
		# (damage the trigger's own unit deals outside combat still belongs to the trigger)
		# (a spell cast from a Leader, trig_src < 0, deals its damage with the spell card as source, so
		# that does not end it; the spell's chain ends at the next action)
		if et in ["play", "ability", "passive", "resolve", "attack", "combat_damage", "start_turn", "end_turn"]:
			trig_src = 0
			trig_color = Color.TRANSPARENT
			area_cast_active = false
			destroy_cast_style = ""
			ritual_active = false
		elif et in ["damage", "shield_break"] and e.get("src", 0) > 0 and trig_src >= 0 and (in_combat or e["src"] != trig_src):
			trig_src = 0
			trig_color = Color.TRANSPARENT
		var pile_source: Control = pile_anchors.get(pile_origins.get(trig_src))
		var shot_source: Control = actors.get(trig_src, pile_source)
		# Fadiga damage has no source card even when a trigger's draw caused it, so no bolt flies for it.
		# Only the hit right after the "fatigue" event counts (a Leader guard may come between them).
		var is_fatigue_hit := fatigue_pending and et == "damage"
		if et == "fatigue":
			fatigue_pending = true
		elif et != "leader_guard":
			fatigue_pending = false
		# effects of a trigger fly out of their source as a bolt and land when it arrives
		# (a unit sent back to the hand only gets a shot from a spell, the ones with an element color,
		# like the wind blade of Rajada de Quintal; a unit's own bounce triggers keep no shot)
		var is_spell_bounce := et == "return_to_hand" and trig_color.a > 0.0
		var shot_origin_uid := int(e.get("shot_origin_uid", 0))
		if shot_origin_uid != 0:
			var origin_pile: Control = pile_anchors.get(pile_targets.get(shot_origin_uid))
			var origin: Control = actors.get(shot_origin_uid, origin_pile)
			if origin != null:
				shot_source = origin
		var hit_uid := int(e.get("uid", 0))
		var pile_target: Control = pile_anchors.get(pile_targets.get(hit_uid))
		var shot_target: Control = actors.get(hit_uid, pile_target)
		if et == "summon" and pile_arrivals.has(e["uid"]):
			shot_target = pile_arrivals[e["uid"]]["view"]
		var visual := String(e.get("visual", "")) if et == "buff" else ""
		var siphon_out := visual == "vardem_siphon_out"
		var siphon_in := visual == "vardem_siphon_in"
		if siphon_out:
			var vardem_uid := int(e.get("visual_source_uid", 0))
			var vardem: Control = actors.get(vardem_uid)
			if is_instance_valid(shot_target) and is_instance_valid(vardem):
				var drain := VardemLifeSiphon.new()
				drain.name = &"VardemLifeSiphon"
				fx.add_child(drain)
				drain.setup(shot_target, vardem, cursor, fx_library.fx_scale)
				siphon_returns[vardem_uid] = cursor + VardemLifeSiphon.ABSORB
				cursor += VardemLifeSiphon.EXTRACT
		elif siphon_in and siphon_returns.has(hit_uid):
			cursor = maxf(cursor, float(siphon_returns[hit_uid]))
			siphon_returns.erase(hit_uid)
			Sfx.play_in("heal", cursor)
		if (
			(
				trig_src != 0 and not area_cast_active and not is_fatigue_hit and not siphon_out and not siphon_in and not drain_heal
				and (
					is_spell_bounce
					or et
					in [
						"damage",
						"heal",
						"shield_break",
						"buff",
						"dot",
						"freeze",
						"exhaust",
						"stun",
						"condemn",
						"tide_mark",
						"magic_shield_break",
						"supreme_shield_break",
						"summon",
					]
				)
			) \
					and e["uid"] != trig_src
			and shot_source != null and shot_target != null
		):
			# good effects are carried over as an orb; everything else is fired in the source's own style
			var hit_style := "boon" if fx_shots.is_boon_event(e) else trig_style
			var first_shot := trig_shots == 0
			var timing := fx_shots.shot_timing(hit_style, first_shot)
			var shot_time: float = timing["charge"] + timing["flight"]
			var land_t := cursor + shot_time
			if hit_style == "boon":
				land_t -= 0.02 # orbs go one after the other, never in a burst like the shots
			elif not first_shot:
				# rapid fire: this shot lands VOLLEY_GAP after the previous one, so it is already in the
				# air while that one hits. Only something slower than a plain hit in between (each hit
				# moves the cursor 0.12 on) holds it back.
				land_t = maxf(volley_land_t + FxShots.VOLLEY_GAP, cursor - 0.12)
			var shot_color := fx_shots.bolt_color(e)
			if trig_color.a > 0.0 and hit_style != "boon":
				shot_color = trig_color # a spell's shot carries the color of its element
			elif hit_style == "" and shot_source is CardView:
				shot_color = fx_shots.spell_shot_color((shot_source as CardView).card_id, shot_color)
			elif hit_style == "" and pile_source != null:
				shot_color = fx_shots.spell_shot_color(trig_card_id, shot_color)
			fx_shots.effect_hit(hit_style, shot_source, shot_target, land_t - shot_time, shot_color, first_shot)
			volley_land_t = land_t
			cursor = land_t
			trig_shots += 1
		# Sound: most events play theirs right here, at the moment their animation starts. The ones
		# below time their own: hits and heals land at `t` (after the lunge), deaths and banishes play
		# with the dissolve at the end, and a played card makes its sound when it lands.
		# The card fan accompanies an actual redraw, not a decision to keep.
		if not et in ["play", "damage", "shield_break", "heal", "death", "banish", "leader_hit_negated"] \
				and not protected_exchange and not siphon_out and not siphon_in \
				and not (et == "summon" and placed_uids.has(e["uid"])) \
				and not (et == "enter_from_deck" and views.get(e["uid"]) is CardView) \
				and not (et == "mulligan" and int(e.get("count", 0)) == 0):
			Sfx.play_event(e, cursor, in_combat)
		if e.has("uid") and not protected_exchange and et not in ["silence", "shield_break"]:
			statuses.at(e, actors.get(e["uid"]), cursor)
		match et:
			"impulse_progress":
				var impulse_view: Control = actors.get(e["uid"])
				if is_instance_valid(impulse_view):
					var tracker := impulse_view.get_node_or_null("ImpulseTracker")
					if tracker != null:
						var pulse := tracker.create_tween()
						if cursor > 0.0:
							pulse.tween_interval(cursor)
						pulse.tween_callback(tracker.animate_count.bind(int(e["count"]), bool(e["discharge"])))
			"trigger":
				var source_view: Control = actors.get(e["uid"])
				var from_pile := source_view == null and pile_origins.has(e["uid"])
				if from_pile:
					source_view = pile_anchors[pile_origins[e["uid"]]]
				if source_view != null:
					# One banner per pile/trigger, but every resolved shot keeps its own impact.
					var tag_key := [source_view, e["trigger"]]
					if not from_pile or not pile_trigger_tags.has(tag_key):
						fx_library.trigger_fx(source_view, e["trigger"], cursor)
						if from_pile:
							pile_trigger_tags[tag_key] = true
						cursor += 0.3
					trig_src = e["uid"]
					trig_card_id = String(e["card_id"])
					trig_style = fx_shots.hit_style_of_card(trig_card_id) if from_pile else fx_shots.hit_style_of(source_view)
					# what it destroys follows the same rule as what it hits: the card's own cast_fx or its
					# element first, the X only when it has neither
					destroy_cast_style = fx_casts.destroy_style_of(String(e["card_id"]))
					trig_shots = 0
					trig_color = Color.TRANSPARENT
					# a trigger that hits a whole group of units (D'Lorafya's fire) plays one area cast
					# from the unit instead of one shot per target
					area_cast_active = fx_casts.is_area(String(e["card_id"]), String(e["trigger"]))
					if area_cast_active:
						cursor += fx_casts.area_cast(String(e["card_id"]), fx_library.center_of(source_view), cursor)
			"effect_choice_chosen":
				# only an option that names its own "hit_fx" flies its effects out of the card (the choice
				# comes in a batch of its own, after the trigger that offered it)
				if (actors.has(e["uid"]) or pile_origins.has(e["uid"])) and String(e.get("hit_fx", "")) != "":
					trig_src = e["uid"]
					trig_card_id = String(e.get("card_id", ""))
					trig_style = String(e["hit_fx"])
					trig_shots = 0
					trig_color = Color.TRANSPARENT
			"trigger_end":
				destroy_cast_style = ""
				trig_src = 0 # the effects that follow have no card to fly out of
				area_cast_active = false
			"shout":
				if actors.has(e["uid"]):
					cursor = fx_library.shout_fx(actors[e["uid"]], String(e["text"]), cursor, String(e.get("style", "")))
			"buff":
				if actors.has(e["uid"]):
					if e.get("keyword", "") == "maestria":
						fx_library.keyword_pulse_fx(actors[e["uid"]], cursor)
					var parts: Array = []
					if int(e["atk"]) != 0 or int(e["hp"]) != 0:
						parts.append("%+d/%+d" % [e["atk"], e["hp"]])
					for kw in e.get("keywords", []):
						parts.append(String(CardDB.data()["keywords"].get(kw, { }).get("name", kw)))
					if not parts.is_empty():
						var tint := Color("#dbaeeb") if siphon_out else Color("#a8ffa0")
						fx_library.hit_impact(actors[e["uid"]], " ".join(parts), tint, cursor, false, siphon_out or siphon_in)
				cursor += 0.15
			"play":
				var uid: int = e["uid"]
				var cd := CardDB.card(e["card_id"])
				var origin: Dictionary = { "c": Vector2(lane_cx + host.EHAND_DX, 30), "rot": 0.0, "w": 96.0 }
				if e.get("incarnation", false) and old.has("cmd%d" % e["player"]):
					origin = old["cmd%d" % e["player"]]["pose"]
				elif e.get("requiem", false):
					# a Réquiem spell rises from its caster's graveyard
					origin = { "c": host.graveyard_pose(int(e["player"]))["c"], "rot": 0.0, "w": 96.0 }
				elif e.has("source_uid") and old.has(e["source_uid"]):
					origin = old[e["source_uid"]]["pose"] # cast by a unit (Bola de Neve of Tempesfrost): it leaves that unit
				elif old.has(uid):
					origin = old[uid]["pose"]
				if cd["type"] == "unit" and views.has(uid):
					var v: CardView = views[uid]
					var to := fx_library.pose_of(v)
					var previous_cost_override := v.cost_override
					var captured_cost := int(e.get("cost", -1))
					if captured_cost >= 0:
						v.cost_override = captured_cost
						v.queue_redraw()
					handled[uid] = true
					# the card is heard when it lands on the board (the Encarnação also gets its bell as it leaves the Santuário)
					placed_uids[uid] = true
					if e.get("incarnation", false):
						Sfx.play_in("incarnation", cursor)
					Sfx.play_in("card_place", cursor + 0.38)
					v.z_index = 20
					var tw := fx_library.fly_card(v, origin, to, cursor, 0.42, 70.0, true)
					tw.tween_callback(
						func():
							v.z_index = 0,
					)
					var fs: Vector2 = Vector2.ONE * (to["w"] / v.size.x)
					tw.tween_property(v, "scale", fs * 1.1, 0.06)
					tw.tween_property(v, "scale", fs, 0.1)
					if captured_cost >= 0:
						tw.tween_interval(0.35)
						tw.tween_callback(
							func():
								if is_instance_valid(v):
									v.cost_override = previous_cost_override
									v.queue_redraw(),
						)
					cursor += 0.45
				else:
					Sfx.play_event(e, cursor, false)
					var gh := fx_library.make_ghost(e["card_id"], { }, origin, REVEAL_W / CardView.BASE.x) # built at its final size: scaling up would blur the text
					if e.has("cost"):
						gh.cost_override = int(e["cost"])
						gh.queue_redraw()
					gh.z_index = 30
					var tw := fx_library.fly_card(
						gh,
						origin,
						{ "c": Vector2(lane_cx, 420), "rot": 0.0, "w": REVEAL_W },
						cursor,
						0.35,
						40.0,
						true,
					)
					tw.tween_callback(
						func():
							gh.z_index = 0,
					)
					var hold := _reveal_hold(e["player"])
					gh.dissolve(cursor + 0.35 + hold, elem_color(e["card_id"]).lightened(0.15), 0.6)
					cursor += 0.35 + hold - 0.15
			"enter_from_deck":
				# any card that enters straight from the deck (a deck_effects "summon_self") flies out of its owner's pile instead of popping in from nowhere
				var uid: int = e["uid"]
				if views.get(uid) is CardView:
					handled[uid] = true
					placed_uids[uid] = true
					cursor += fx_library.enter_from_deck(views[uid], int(e["player"]), cursor)
			"fatigue":
				# shown like a played card, so the hit on the Leader that follows makes sense
				var fv := CardView.new().setup("", { }, FATIGUE_W / CardView.BASE.x)
				fv.fatigue = int(e["amount"])
				fv.mouse_filter = Control.MOUSE_FILTER_IGNORE
				fv.pivot_offset = fv.size / 2.0
				fv.z_index = 30
				fx.add_child(fv)
				var from_y: float = 860.0 + host.BOT if e["player"] == viewer else 30.0
				fx_library.fly_card(
					fv,
					{ "c": Vector2(lane_cx + host.EHAND_DX, from_y), "rot": 0.0, "w": 96.0 },
					{ "c": Vector2(lane_cx, 420), "rot": 0.0, "w": FATIGUE_W },
					cursor,
					0.35,
					40.0,
					true,
				)
				fv.dissolve(cursor + 0.35 + REVEAL_HOLD * 0.7, Color(0.75, 0.6, 1.0), 0.6)
				cursor += 0.35 + REVEAL_HOLD * 0.5
			"ability":
				var hold := _reveal_hold(e["player"])
				_ability_banner(e["player"], cursor, hold)
				cursor += 0.2 + hold - 0.15
			"passive":
				var hold := _reveal_hold(e["player"]) * 0.6
				_ability_banner(e["player"], cursor, hold, true)
				cursor += 0.2 + hold - 0.15
			"resolve":
				cursor += 0.15
				# a spell goes off from its caster's Leader: an area spell plays its cast over the whole
				# arena, a spell with targets fires its shots from the Leader in the color of its element
				var resolved_card_id := String(e.get("card_id", ""))
				# a unit's activated ability announces itself ("trigger") BEFORE it resolves, and the resolve clears
				# the chain above, so link the unit back as the source: its hits, area cast and destroys then work
				# exactly like the ones of an Ao Entrar
				var ability_source_uid := int(e.get("uid", 0))
				if e["kind"] == "unit_ability" and (actors.has(ability_source_uid) or pile_origins.has(ability_source_uid)):
					trig_src = ability_source_uid
					trig_card_id = resolved_card_id
					trig_style = fx_shots.hit_style_of_card(resolved_card_id) if not actors.has(trig_src) else fx_shots.hit_style_of(actors[trig_src])
					trig_shots = 0
					destroy_cast_style = fx_casts.destroy_style_of(resolved_card_id)
					area_cast_active = fx_casts.is_area(resolved_card_id, "on_activate")
				var caster_leader = actors.get(GameState.LEADER_UID[int(e["player"])])
				if (
					e["kind"] == "card" and resolved_card_id != "" and caster_leader != null
					and String(CardDB.card(resolved_card_id).get("type", "")) == "spell"
				):
					if fx_casts.is_area(resolved_card_id, "on_play"):
						cursor += fx_casts.area_cast(resolved_card_id, fx_library.center_of(caster_leader), cursor)
						area_cast_active = true
					else:
						trig_src = GameState.LEADER_UID[int(e["player"])]
						trig_style = fx_shots.spell_hit_style(resolved_card_id)
						trig_shots = 0
						trig_color = fx_shots.spell_shot_color(resolved_card_id, elem_color(resolved_card_id).lightened(0.25))
						destroy_cast_style = fx_casts.destroy_style_of(resolved_card_id)
			"fizzle":
				if e.get("kind", "") == "block":
					host.show_toast("Bloqueio falhou: o golpe segue para o alvo original.")
				else:
					host.show_toast(
						"%s não teve alvo e foi anulado."
						% (host.card_name(e["card_id"]) if e["kind"] in ["card", "subito"] else "A habilidade")
					)
				cursor += 0.3
			"countered":
				host.show_toast("%s foi anulado!" % ("A habilidade do Líder" if e["kind"] == "ability" else host.card_name(e["card_id"])))
				cursor += 0.4
			"magic_shield_break", "supreme_shield_break", "tide_mark", "tide_draw", "dot", "dot_immune", "freeze", "exhaust", "ready", "stun", "stun_end", "shrink", "condemn", "doom", "doom_resisted", "thaw", "dodge", "crit", "crit_negated", "critico_up", "heal_block", "heal_prevented":
				if actors.has(e["uid"]):
					var dot_name: String = { "queimadura": "Queimadura", "veneno": "Veneno", "sangramento": "Sangramento", "fragmento": "Fragmento" }.get(
						String(e.get("dot", "")),
						"Marcador",
					)
					var dot_label := "%s %d" % [dot_name, int(e.get("amount", 0))]
					if e.get("transferred", false):
						dot_label = "%s −%d" % [dot_name, int(e.get("amount", 0))]
					elif e.get("dot", "") == "queimadura":
						dot_label = "Queimadura · %d de dano" % int(e.get("damage", 0)) if e.get("cleared", false) else "Queimadura"
					elif not e.get("cleared", false):
						dot_label = "%s +%d" % [dot_name, int(e.get("amount", 0))]
					var lbl: String = {
						"magic_shield_break": "Anulado!",
						"supreme_shield_break": "Absorvido!",
						"tide_mark": "Maré",
						"tide_draw": "+1 carta",
						"dot": dot_label,
						"dot_immune": "Imune!",
						"freeze": "Congelada!",
						"exhaust": "Exausta!",
						"ready": "Desvirou!",
						"stun": "Atordoada!",
						"stun_end": "Recuperada!",
						"shrink": "Encolhida!",
						"condemn": "Condenada!",
						"doom": "Ceifada!",
						"doom_resisted": "Resistiu!",
						"thaw": "Descongelou",
						"dodge": "Esquivou!",
						"crit": "Crítico!",
						"crit_negated": "Desdém!",
						"critico_up": "Crítico %d!" % int(e.get("level", 0)),
						"heal_block": "Cura bloqueada!",
						"heal_prevented": "Bloqueada!",
					}[e["type"]]
					var col: Color = Color("#6fd0ff")
					if e["type"] == "dodge" and e.get("aimed_effect", false):
						lbl = "Esquiva espiritual!"
						col = Color("#a6d8ff")
					elif e["type"] == "magic_shield_break":
						col = Color("#c9a8ff")
					elif e["type"] == "supreme_shield_break":
						col = Color("#ffd86b")
					elif e["type"] in ["freeze", "thaw"]:
						col = ICE
					elif e["type"] in ["stun", "stun_end"]:
						col = CardView.STUN_COL
					elif e["type"] == "shrink":
						col = Color("#ffb347")
					elif e["type"] in ["condemn", "doom", "doom_resisted"]:
						col = CardView.DOOM_COL
					elif e["type"] in ["dot", "dot_immune"]:
						col = CardView.dot_badge_color(String(e.get("dot", "")))
					elif e["type"] in ["crit", "crit_negated", "critico_up"]:
						col = Color("#ff9d6e") # same warm tone as the Crítico tag
					elif e["type"] in ["heal_block", "heal_prevented"]:
						col = CardView.HEAL_BLOCK_COL
					var feedback_time := cursor
					if protected_exchange:
						var protected_uid: int = e["uid"]
						var prevented_src: int = e["src"]
						var source_view: CardView = actors[prevented_src]
						var target_view: CardView = actors[protected_uid]
						if _is_token_actor(source_view):
							combat_token_uids[prevented_src] = true
						if _is_token_actor(target_view):
							combat_token_uids[protected_uid] = true
						var exchange := _lunge_token_reply(source_view, target_view, prevented_src, protected_uid, strike_timing, cursor)
						feedback_time = exchange.x
						cursor = exchange.y
						statuses.at(e, target_view, feedback_time)
						Sfx.play_event(e, feedback_time, in_combat)
					fx_library.hit_impact(actors[e["uid"]], lbl, col, feedback_time, false)
					if e["type"] == "freeze":
						fx_library.freeze_fx(actors[e["uid"]], cursor)
					elif e["type"] == "thaw":
						fx_library.frost_shards(fx_library.center_of(actors[e["uid"]]), cursor, 16)
					elif e["type"] == "supreme_shield_break":
						fx_library.supreme_shield_fx(actors[e["uid"]], feedback_time)
					elif e["type"] in ["condemn", "doom"]:
						fx_library.doom_fx(actors[e["uid"]], cursor, e["type"] == "doom")
					elif e["type"] in ["heal_block", "heal_prevented"]:
						fx_library.heal_block_fx(actors[e["uid"]], cursor, e["type"] == "heal_prevented")
				cursor += 0.2
			"silence":
				var muted: Control = actors.get(e["uid"])
				if is_instance_valid(muted):
					statuses.at(e, muted, cursor + 0.35)
					fx_library.silence_fx(muted, cursor)
					cursor += 0.64
			"transform":
				# a unit becomes another card in place (Transformar, transform_self)
				if actors.has(e["uid"]):
					if bool(e.get("lunar", false)):
						fx_library.full_moon_fx(cursor)
						cursor += 0.30
					fx_library.transform_fx(e["uid"], e["from"], e["card_id"], actors, old, cursor)
					cursor += FxLibraryScript.TRANSFORM_TIME
			"snowball_evolve":
				# Bola de Neve cards turning into Grande Bola de Neve: the ones in hand are visible
				var evolved_in_view := false
				for evolved_uid in e.get("uids", []):
					if actors.has(evolved_uid) and old.has(evolved_uid):
						fx_library.transform_fx(
							evolved_uid,
							old[evolved_uid]["card_id"],
							actors[evolved_uid].card_id,
							actors,
							old,
							cursor,
						)
						evolved_in_view = true
				if evolved_in_view:
					cursor += FxLibraryScript.TRANSFORM_TIME
			"snowball_devolve":
				# Grande Bola de Neve cards going back to Bola de Neve when the level resets
				var devolved_in_view := false
				for devolved_uid in e.get("uids", []):
					if actors.has(devolved_uid) and old.has(devolved_uid):
						fx_library.transform_fx(
							devolved_uid,
							old[devolved_uid]["card_id"],
							actors[devolved_uid].card_id,
							actors,
							old,
							cursor,
						)
						devolved_in_view = true
				if devolved_in_view:
					cursor += FxLibraryScript.TRANSFORM_TIME
			"slots_frozen":
				if int(e["blocked"]) > 0:
					host.show_toast("%s: %d espaço(s) vazio(s) congelado(s)!" % [host.player_name(e["player"]), e["blocked"]])
				fx_library.freeze_slots_fx(int(e["player"]), cursor)
				cursor += 0.5
			"fragments_consumed":
				ritual_active = true
			"draw":
				if int(e["player"]) == viewer:
					appear[e["uid"]] = cursor
					cursor += 0.1
				else:
					enemy_draw_end = maxf(enemy_draw_end, fx_library.draw_to_enemy_hand(int(e["player"]), enemy_backs.get(int(e["uid"])), cursor))
					cursor += 0.18
			"enchantment_enter":
				var charm: CardView = views.get(e["uid"])
				if is_instance_valid(charm):
					appear[e["uid"]] = cursor
					cursor += 0.12
			"summon", "search_take":
				if et == "summon" and pile_arrivals.has(e["uid"]):
					var arrival: Dictionary = pile_arrivals[e["uid"]]
					_finish_pile_replacement(arrival["view"], arrival["shelf"], cursor)
					cursor += 0.26
				appear[e["uid"]] = cursor
				cursor += 0.1
				var summon_style := String(CardDB.card(String(e.get("card_id", ""))).get("summon_style", "")) if e["type"] == "summon" else ""
				var rebirth := String(e.get("summon_vfx", ""))
				if rebirth in ["phoenix_rebirth", "jeff_return"] and actors.get(e["uid"]) is CardView:
					var returning: CardView = actors[e["uid"]]
					if short_lived.has(e["uid"]):
						returning.scale = returning.get_meta(&"arrival_scale", Vector2.ONE)
					var origin: Vector2 = fx_library.center_of(returning)
					if rebirth == "jeff_return":
						origin = host.graveyard_pose(int(e["player"]))["c"]
					elif old.has(int(e.get("source_uid", 0))):
						origin = old[int(e["source_uid"])]["pose"]["c"]
					elif int(e.get("source_position", -1)) >= 0:
						var source_player := int(e.get("source_player", e["player"]))
						var cell: Vector2 = host.board_cell(int(e["source_row_size"]), int(e["source_position"]))
						origin = Vector2(cell.x + cell.y * 0.5, host.board_lane_y(source_player) + returning.size.y * 0.5)
					cursor = host.fx_summons.play_rebirth(returning, origin, cursor, rebirth == "jeff_return")
					handled[e["uid"]] = true
				elif host.fx_summons.has_style(summon_style) and actors.get(e["uid"]) is CardView:
					var summon_color := Color(String(CardDB.card(String(e["card_id"])).get("summon_color", "#a63cff")))
					var arrival: float = cursor + host.fx_summons.arrival_delay(summon_style)
					appear[e["uid"]] = arrival
					cursor = host.fx_summons.play(summon_style, fx_library.center_of(actors[e["uid"]]), cursor, summon_color)
					ritual_active = false
				if short_lived.has(e["uid"]) and not handled.has(e["uid"]):
					# pops in with a flash and stays a moment, so the player sees it arrive before the blow lands
					var arriving: CardView = short_lived[e["uid"]]
					var pop := arriving.create_tween()
					pop.tween_interval(cursor)
					pop.tween_property(arriving, "scale", arriving.get_meta(&"arrival_scale", Vector2.ONE), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					fx_library.spawn_embers(fx_library.center_of(arriving), cursor, elem_color(arriving.card_id).lightened(0.3), 20)
					cursor += FxLibraryScript.SHORT_LIVED_ARRIVAL_TIME
				if e["type"] == "search_take" and int(e["player"]) != viewer:
					host.show_toast("%s pegou %s do deck" % [host.player_name(e["player"]), host.card_name(e["card_id"])])
					cursor += 0.5
			"prepare":
				var p := int(e["player"])
				var player: String = host.player_name(p)
				var title: String = host.card_name(String(e["card_id"]))
				var body := "Exilada com a face para cima. Pode ser jogada do Exílio sem pagar Momentum na Fase Principal de um turno seu posterior, com a Pilha vazia."
				var hold := 1.10 if p == viewer else 1.65
				_action_banner("PREPARAR · %s" % player, title, body, cursor, hold, "PrepareFeedback")
				cursor += 0.20 + hold
			"plunder":
				if int(e["player"]) == viewer:
					for uid in e.get("uids", []):
						appear[int(uid)] = cursor
						plunder_draw_sources[int(uid)] = int(e["from"])
					cursor += 0.18
				Sfx.play_in("card_draw", cursor)
			"entry_interdiction_expired":
				var p := int(e["player"])
				var portrait: LeaderView = views.get(GameState.LEADER_UID[p])
				if is_instance_valid(portrait):
					_ward_at(portrait, cursor, host.set_entry_interdiction_badge.bind(p, 0))
			"entry_interdiction_armed", "entry_interdiction_spent":
				var p := int(e["player"])
				var portrait: LeaderView = views.get(GameState.LEADER_UID[p])
				var armed: bool = e["type"] == "entry_interdiction_armed"
				if is_instance_valid(portrait):
					_ward_at(portrait, cursor, host.set_entry_interdiction_badge.bind(p, int(e["left"])))
					var who: Control = actors.get(e.get("uid", 0), portrait)
					if not is_instance_valid(who):
						who = portrait
					var msg := "Veto armado" if armed else ("Invocação anulada" if e["kind"] == "summon" else "Ao Entrar anulado")
					fx_library.hit_impact(who, msg, Color("#8bdaf5"), cursor, false)
				if not armed:
					Sfx.play_in("banish", cursor)
				cursor += 0.3
			"search_reveal", "look_top":
				cursor += 0.35
			"sofi_forecast_revealed":
				show_forecast_reveal(e, cursor)
				# The later draw events use this cursor for both flights and sounds.
				cursor += SofiForecastReveal.HIT_LEAD if e.get("hit", false) else SofiForecastReveal.MISS_LEAD
			"mill":
				cursor += fx_library.mill_fx(int(e["player"]), e["cards"], cursor)
			"destroy":
				# a "destroy" effect (from any card): the same X as the Leader's execution forms and crosses
				# over the unit, and only then does it die the usual way (the dissolve)
				var destroyed_view = actors.get(e["uid"])
				if destroyed_view is CardView and ritual_active:
					# a bearer spent by the ritual: it dissolves into violet right away
					if ghosts.has(destroyed_view) and not short_lived.has(e["uid"]) and not dissolved_early.has(destroyed_view):
						destroyed_view.dissolve(cursor, Color("#a63cff").lightened(0.2), 0.6)
						Sfx.play_in("death", cursor)
						dissolved_early[destroyed_view] = true
					cursor += 0.06
				elif destroyed_view is CardView and area_cast_active:
					# destroyed by an area cast (the flood of Julgamento): no X, the unit just goes under
					# right away, a little after the previous one
					if ghosts.has(destroyed_view) and not short_lived.has(e["uid"]) and not dissolved_early.has(destroyed_view):
						destroyed_view.dissolve(cursor, elem_color(destroyed_view.card_id).lightened(0.2), 0.75)
						Sfx.play_in("death", cursor)
						dissolved_early[destroyed_view] = true
					cursor += 0.08
				elif destroyed_view is CardView and destroy_cast_style != "":
					# destroyed by an element spell (Reduzir a Cinzas, Afogar, Desabamento Oportuno): no X, the
					# unit burns / drowns / is crushed and dissolves inside the animation
					cursor += fx_casts.destroy_cast(destroy_cast_style, destroyed_view, cursor)
					if ghosts.has(destroyed_view) and not short_lived.has(e["uid"]) and not dissolved_early.has(destroyed_view):
						destroyed_view.dissolve(cursor, FxCasts.dissolve_color_of(destroy_cast_style), 0.75)
						Sfx.play_in("death", cursor)
						dissolved_early[destroyed_view] = true
					cursor += 0.3
				elif destroyed_view is CardView:
					var cross_half_extent: Vector2 = destroyed_view.size * destroyed_view.scale * 0.55
					fx_library.cross_slash_fx(fx_library.center_of(destroyed_view), cross_half_extent, Color("#ff4040"), cursor)
					cursor += FxLibraryScript.CROSS_SLASH_SECOND_DELAY + FxLibraryScript.CROSS_SLASH_FORM_TIME + 0.12
					# a table ghost does not wait for the end of the batch: it dissolves right after the X.
					# (a stand-in summoned and killed in this batch dissolves at its own "death" event)
					if ghosts.has(destroyed_view) and not short_lived.has(e["uid"]) and not dissolved_early.has(destroyed_view):
						var destroyed_color := elem_color(destroyed_view.card_id)
						destroyed_view.dissolve(cursor, destroyed_color.lightened(0.2), 0.75)
						fx_library.spawn_embers(fx_library.center_of(destroyed_view), cursor + 0.1, destroyed_color)
						Sfx.play_in("death", cursor)
						dissolved_early[destroyed_view] = true
						cursor += 0.2
			"banish":
				var visual_group := int(e.get("visual_group", 0))
				var group: Array = banish_groups.get(visual_group, [])
				if group.size() > 1:
					if not played_banish_groups.has(visual_group):
						played_banish_groups[visual_group] = true
						cursor = _banish_group(group, actors, old, ghosts, short_lived, dissolved_early,
							"" if area_cast_active else destroy_cast_style, cursor)
					continue
				# a unit banished by an element spell (Capina Seletiva, Ponto Final sem Vírgula): the vines /
				# the venom take it first, then it leaves with the usual banish look (not the death dissolve)
				var banished_view = actors.get(e["uid"])
				if banished_view is CardView and destroy_cast_style != "" and not area_cast_active:
					cursor += fx_casts.destroy_cast(destroy_cast_style, banished_view, cursor)
					if ghosts.has(banished_view) and not short_lived.has(e["uid"]) and not dissolved_early.has(banished_view):
						banished_view.banish(cursor, FxLibraryScript.BANISH_COL, 0.9)
						fx_library.banish_fx(fx_library.center_of(banished_view), fx_library.pose_of(banished_view)["w"], cursor)
						Sfx.play_in("banish", cursor)
						dissolved_early[banished_view] = true # the settle loop must not banish it again
					cursor += 0.3
				# a free-standing artifact banished to make room; other banished units go through the ghost path
				var banished_relic_uid: int = int(e["uid"])
				if old.has(banished_relic_uid) and (e.get("relic", false) or (e.get("expired_upkeep", false) and old[banished_relic_uid]["hand"])):
					var banished_relic_ghost := fx_library.make_ghost(
						String(e["card_id"]),
						old[banished_relic_uid]["inst"],
						old[banished_relic_uid]["pose"],
					)
					banished_relic_ghost.z_index = 20
					banished_relic_ghost.banish(cursor, FxLibraryScript.BANISH_COL, 0.9)
					fx_library.banish_fx(
						fx_library.center_of(banished_relic_ghost),
						fx_library.pose_of(banished_relic_ghost)["w"],
						cursor,
					)
					Sfx.play_in("banish", cursor)
			"relic_destroyed", "enchantment_destroyed":
				# Relics do not use the unit ghost path (they have no damage field), so give every
				# ordinary artifact removal a readable dissolve. Dedicated wards keep their own fx_library.ward_fx.
				var relic_uid: int = int(e["uid"])
				if not special_relic_exit_uids.has(relic_uid) and old.has(relic_uid):
					var relic_color := elem_color(String(e["card_id"]))
					var relic_ghost := fx_library.make_ghost(String(e["card_id"]), old[relic_uid]["inst"], old[relic_uid]["pose"])
					relic_ghost.z_index = 20
					relic_ghost.dissolve(cursor, relic_color.lightened(0.2), 0.75)
					fx_library.spawn_embers(fx_library.center_of(relic_ghost), cursor + 0.1, relic_color)
					Sfx.play_in("death", cursor)
			"return_to_hand":
				# an opponent's unit going back to their hand has no card on the table to fly (its hand is
				# face down), so its ghost makes the trip instead of dissolving as if it had died.
				# A token is deleted rather than returned: it keeps the plain dissolve.
				var bounced_ghost = actors.get(e["uid"])
				if (
						bounced_ghost is CardView and ghosts.has(bounced_ghost) and not dissolved_early.has(bounced_ghost) \
							and int(e["player"]) != viewer
					and not CardDB.card(e["card_id"]).get("token", false)
				):
					fx_library.bounce_to_enemy_hand_fx(bounced_ghost, int(e["player"]), cursor)
					dissolved_early[bounced_ghost] = true # the settle loop must not dissolve it too
					cursor += 0.25
			"death":
				if pile_departures.has(e["uid"]):
					var leaving: CardView = pile_departures[e["uid"]]
					var fade_time := 0.4
					var edge := elem_color(leaving.card_id).lightened(0.25)
					leaving.dissolve(cursor, edge, fade_time)
					fx_library.spawn_embers(fx_library.center_of(leaving), cursor + 0.04, edge, 9)
					Sfx.play_in("death", cursor)
					cursor += fade_time
				if short_lived.has(e["uid"]):
					# the stand-in falls right after taking the blow, not at the end of the whole batch
					var fallen: CardView = short_lived[e["uid"]]
					var fall_t := maxf(cursor, float(strike_timing["hit"])) + 0.1
					var fall_col := elem_color(fallen.card_id)
					fallen.dissolve(fall_t, fall_col.lightened(0.2), 0.6)
					fx_library.spawn_embers(fx_library.center_of(fallen), fall_t + 0.1, fall_col)
					dissolved_early[fallen] = true
					Sfx.play_in("death", fall_t)
					cursor = maxf(cursor, fall_t + 0.3)
			"spectral_opening":
				var origin: Control = actors.get(e.get("src", 0))
				var destination: Control = actors.get(e["uid"], horde_views.get(int(horde_uids.get(e["uid"], -1))))
				if is_instance_valid(origin) and is_instance_valid(destination):
					cursor += fx_shots.spectral_slash(origin, destination, cursor)
			"combat_damage", "combat_strike_wave":
				in_combat = true
				horde_hits.clear()
				strike_timing = {"src": 0, "dst": 0, "hit": 0.0, "token_reply": false}
			"start_turn", "end_turn", "combat_end", "combat_damage_resolved":
				cursor = _finish_combat_shatters(pending_combat_shatters, dying_leaders, leader_hp, cursor)
				in_combat = false
				if et == "start_turn":
					var new_turn := int(e["turn"])
					for uid in ward_timeline.keys():
						var active_ward_leader: LeaderView = actors.get(uid)
						if is_instance_valid(active_ward_leader):
							_ward_at(active_ward_leader, cursor, active_ward_leader.serene_ward.advance.bind(new_turn))
						if new_turn > int(ward_timeline[uid]):
							ward_timeline.erase(uid)
			"survival_ward_armed":
				var arm_uid: int = GameState.LEADER_UID[e["player"]]
				var arm_leader: LeaderView = actors.get(arm_uid)
				var expiry := int(e["until_turn"])
				ward_timeline[arm_uid] = expiry
				if is_instance_valid(arm_leader):
					_ward_at(arm_leader, cursor, arm_leader.serene_ward.arm.bind(expiry, expiry - 1))
					cursor += 0.16
			"ally_life_protected":
				var shielded_actor: Control = actors.get(e["uid"])
				var source_actor: Control = actors.get(e["protector_uid"])
				if is_instance_valid(shielded_actor):
					fx_library.hit_impact(shielded_actor, "Protegida!", Color("#fce4a3"), cursor, false)
				if is_instance_valid(source_actor):
					fx_library.spawn_embers(fx_library.center_of(source_actor), cursor, Color("#fce4a3"), 6)
			"survival_ward_saved":
				var ward_uid: int = GameState.LEADER_UID[e["player"]]
				var saved_leader: LeaderView = actors.get(ward_uid)
				var saved_actor: Control = actors.get(e["uid"])
				ward_timeline.erase(ward_uid)
				if is_instance_valid(saved_leader):
					_ward_at(saved_leader, cursor, saved_leader.serene_ward.dismiss.bind(true))
				if is_instance_valid(saved_actor):
					var ward_col := Color("#fce4a3")
					var rescue_beat := cursor
					if is_instance_valid(saved_leader) and saved_leader != saved_actor:
						_ward_ribbon(saved_leader, saved_actor, cursor)
						rescue_beat += 0.21
					fx_library.hit_impact(saved_actor, "Salvo!", ward_col, rescue_beat, false)
					fx_library.spawn_embers(fx_library.center_of(saved_actor), rescue_beat, ward_col, 8)
					cursor = rescue_beat + 0.18
			"lethal_ward":
				# Câmara de Êxtase: the blow lands on the Leader, the Chamber answers and fades away
				var ward_leader: Control = actors.get(GameState.LEADER_UID[e["player"]])
				var ward_src: int = e.get("src", 0)
				var ward_t := cursor + 0.12
				var ward_horde_owner := int(horde_uids.get(ward_src, -1))
				var ward_horde: Control = horde_views.get(ward_horde_owner)
				if in_combat and not bool(e.get("spectral_opening", false)) and is_instance_valid(ward_horde) and is_instance_valid(ward_leader):
					var exchange := _horde_impact(ward_horde_owner, ward_horde, ward_leader, horde_hits, cursor)
					ward_t = exchange.x
					cursor = exchange.y
				elif in_combat and not bool(e.get("spectral_opening", false)) and ward_src > 0 and actors.has(ward_src) and ward_leader != null:
					if ward_src == strike_timing["src"]:
						ward_t = strike_timing["hit"]
					else:
						fx_library.lunge_at_target(actors[ward_src], ward_leader, cursor)
						strike_timing["hit"] = cursor + FxLibraryScript.LUNGE_IMPACT_TIME
						ward_t = strike_timing["hit"]
						strike_timing["src"] = ward_src
						strike_timing["dst"] = GameState.LEADER_UID[e["player"]]
						cursor += FxLibraryScript.LUNGE_TOTAL_TIME
				var ward_ghost: CardView = null
				if old.has(e["uid"]): # the Chamber is already gone from the table: a ghost stands in for it
					ward_ghost = fx_library.make_ghost(old[e["uid"]]["card_id"], old[e["uid"]]["inst"], old[e["uid"]]["pose"])
					ward_ghost.z_index = 20
				fx_library.ward_fx(ward_leader, ward_ghost, ward_t, elem_color(e["card_id"]).lightened(0.3))
				if ward_leader is LeaderView:
					ward_leader.play_ward_forge(ward_t + 0.3, int(e.get("hits", 4)))
				cursor = maxf(cursor, ward_t + FxLibraryScript.WARD_FADE_DELAY + FxLibraryScript.WARD_FADE_TIME)
			"leader_hit_negated":
				# Câmara de Êxtase aftermath: the hit lands, the outermost shell shatters and the Leader takes nothing
				var negated_leader: Control = actors.get(e["uid"])
				var negated_src: int = e.get("src", 0)
				var negated_t := cursor + 0.12
				var negated_horde_owner := int(horde_uids.get(negated_src, -1))
				var negated_horde: Control = horde_views.get(negated_horde_owner)
				if in_combat and not bool(e.get("spectral_opening", false)) and is_instance_valid(negated_horde) and is_instance_valid(negated_leader):
					var exchange := _horde_impact(negated_horde_owner, negated_horde, negated_leader, horde_hits, cursor)
					negated_t = exchange.x
					cursor = exchange.y
				elif in_combat and not bool(e.get("spectral_opening", false)) and negated_src > 0 and actors.has(negated_src) and negated_leader != null:
					if negated_src == strike_timing["src"]:
						negated_t = strike_timing["hit"]
					else:
						fx_library.lunge_at_target(actors[negated_src], negated_leader, cursor)
						strike_timing["hit"] = cursor + FxLibraryScript.LUNGE_IMPACT_TIME
						negated_t = strike_timing["hit"]
						strike_timing["src"] = negated_src
						strike_timing["dst"] = e["uid"]
						cursor += FxLibraryScript.LUNGE_TOTAL_TIME
				else:
					cursor += 0.12
				Sfx.play_event(e, negated_t, in_combat)
				if negated_leader is LeaderView:
					negated_leader.play_ward_break(negated_t, int(e["left"]))
					fx_library.hit_impact(negated_leader, "Anulado!", LeaderView.WARD_COL, negated_t, false)
					fx_library.spawn_embers(fx_library.center_of(negated_leader), negated_t, LeaderView.WARD_COL, 10)
				cursor = maxf(cursor, negated_t + 0.3)
			"death_prevented":
				# Baluarte Santo: same beat as the Câmara — the blow lands on the unit, the Baluarte answers and fades away
				var saved_unit_view: Control = actors.get(e["uid"])
				var saved_src: int = e.get("src", 0)
				var saved_t := cursor + 0.12
				var saved_horde_owner := int(horde_uids.get(saved_src, -1))
				var saved_horde: Control = horde_views.get(saved_horde_owner)
				if in_combat and not bool(e.get("spectral_opening", false)) and is_instance_valid(saved_horde) and is_instance_valid(saved_unit_view):
					var exchange := _horde_impact(saved_horde_owner, saved_horde, saved_unit_view, horde_hits, cursor)
					saved_t = exchange.x
					cursor = exchange.y
				elif in_combat and not bool(e.get("spectral_opening", false)) and saved_src > 0 and actors.has(saved_src) and saved_unit_view != null:
					if saved_src == strike_timing["src"]:
						saved_t = strike_timing["hit"]
					else:
						fx_library.lunge_at_target(actors[saved_src], saved_unit_view, cursor)
						strike_timing["hit"] = cursor + FxLibraryScript.LUNGE_IMPACT_TIME
						saved_t = strike_timing["hit"]
						strike_timing["src"] = saved_src
						strike_timing["dst"] = e["uid"]
						cursor += FxLibraryScript.LUNGE_TOTAL_TIME
				var baluarte_ghost: CardView = null
				if old.has(e["ward_uid"]): # the Baluarte is already gone from the table: a ghost stands in for it
					baluarte_ghost = fx_library.make_ghost(
						old[e["ward_uid"]]["card_id"],
						old[e["ward_uid"]]["inst"],
						old[e["ward_uid"]]["pose"],
					)
					baluarte_ghost.z_index = 20
				fx_library.ward_fx(saved_unit_view, baluarte_ghost, saved_t, elem_color(e["ward_card_id"]).lightened(0.3))
				cursor = maxf(cursor, saved_t + FxLibraryScript.WARD_FADE_DELAY + FxLibraryScript.WARD_FADE_TIME)
			"leader_life_set":
				var uid := int(e["uid"])
				if leader_hp.has(uid):
					var delta := int(e["hp_after"]) - int(e["hp_before"])
					leader_hp[uid] += delta
					var lv: LeaderView = views[uid]
					var life_change := lv.create_tween()
					life_change.tween_interval(cursor)
					life_change.tween_callback(func(): lv.hp += delta; lv.queue_redraw())
					var drained := String(e.get("reason", "")) == "drain"
					var arrival := cursor
					if drained:
						# The engine emits the gain immediately after the loss when healing succeeds.
						var next: Dictionary = timeline[event_index + 1] if event_index + 1 < timeline.size() else {}
						var opposite_uid: int = GameState.LEADER_UID[1 - GameState.LEADER_UID.find(uid)]
						var receiver: LeaderView
						if next.get("type") == "heal" and int(next.get("uid", 0)) == opposite_uid:
							receiver = views.get(opposite_uid) as LeaderView
						arrival = fx_library.life_drain_fx(lv, receiver, cursor)
						if receiver != null:
							drain_heal_index = event_index + 1
							drain_heal_at = arrival
					var label := "%d Vida" % delta if drained else "Vida: %d" % int(e["hp_after"])
					fx_library.hit_impact(lv, label, Color("#cf86cc") if drained else Color("#e8c691"), cursor, false, drained)
					if drained and leader_hp[uid] <= 0 and dying_leaders.has(uid):
						dying_leaders.erase(uid)
						host.leader_ko_time = maxf(host.leader_ko_time, cursor)
						cursor = maxf(cursor, play_leader_death(lv, cursor + LEADER_DEATH_LAG))
					cursor = maxf(cursor + 0.24, arrival)
			"healing_goal_won":
				var doomed_uid := int(e["uid"])
				var target: LeaderView = views.get(doomed_uid)
				if is_instance_valid(target):
					var origin_screen: Vector2 = host.artifact_aim_origin(int(e.get("source_uid", 0)))
					var origin: Vector2 = fx.get_global_transform_with_canvas().affine_inverse() * origin_screen
					var style_end: float = host.fx_executions.play_spring_flood(target, doomed_uid, origin, int(e["hp_after"]), cursor)
					host.leader_ko_time = maxf(host.leader_ko_time, style_end - host.KO_OVERLAY_DELAY)
					dying_leaders.erase(doomed_uid)
					cursor = style_end
			"leader_executed":
				# a card effect killed the Leader outright: not a hit, so it gets its own animation
				var doomed_leader = views.get(e["uid"])
				var style := String(e.get("style", ""))
				if doomed_leader is LeaderView and host.fx_executions.has_style(style):
					# an execution of its own tells the whole death: no default execution and no burst
					var style_color := Color(String(e.get("color", "#ff4040")))
					var style_end: float = host.fx_executions.play(style, doomed_leader, e["uid"], int(e["hp_before"]), cursor, style_color)
					host.leader_ko_time = maxf(host.leader_ko_time, style_end - host.KO_OVERLAY_DELAY)
					dying_leaders.erase(e["uid"])
					cursor = style_end
				elif doomed_leader is LeaderView:
					var execution_color := Color("#ff4040")
					if e.has("color"):
						execution_color = Color(String(e["color"]))
					elif e.has("dot"):
						execution_color = CardView.dot_badge_color(String(e["dot"]))
					var execution_end := fx_library.execution_fx(doomed_leader, int(e["hp_before"]), cursor, execution_color)
					host.leader_ko_time = maxf(host.leader_ko_time, execution_end - 0.5)
					cursor = execution_end
					if dying_leaders.has(e["uid"]):
						dying_leaders.erase(e["uid"])
						cursor = maxf(cursor, play_leader_death(doomed_leader, execution_end - 0.5))
			"damage", "shield_break", "heal":
				var dst: int = e["uid"]
				var t := drain_heal_at if drain_heal else cursor
				var horde_src := int(horde_uids.get(int(e.get("src", 0)), -1))
				var horde_dst := int(horde_uids.get(dst, -1))
				var spectral_hit := bool(e.get("spectral_opening", false))
				var horde_combat_hit := in_combat and not spectral_hit and (et == "shield_break" or bool(e.get("combat_hit", false)))
				var row: Control = horde_views.get(horde_src)
				var defender_row: Control = horde_views.get(horde_dst)
				var visible_target: Control = actors.get(dst, defender_row)
				if horde_combat_hit and is_instance_valid(row) and is_instance_valid(visible_target):
					var reciprocal: bool = dst == strike_timing["src"] and int(horde_uids.get(strike_timing["dst"], -1)) == horde_src
					var exchange := _horde_impact(horde_src, row, visible_target, horde_hits, cursor, float(strike_timing["hit"]) if reciprocal else -1.0)
					t = exchange.x
					cursor = exchange.y
				elif horde_combat_hit and is_instance_valid(defender_row) and actors.get(e.get("src", 0)) is CardView:
					var exchange := _lunge_token_reply(actors[e["src"]], defender_row, int(e["src"]), dst, strike_timing, cursor)
					t = exchange.x
					cursor = exchange.y
				elif (
					e["type"] in ["damage", "shield_break"] and in_combat and not spectral_hit
					and actors.get(e.get("src", 0)) is CardView and actors.has(dst)
				):
					var src: int = e["src"]
					var striker: CardView = actors[src]
					var recipient: Control = actors[dst]
					var token_striker := _is_token_actor(striker)
					if token_striker:
						combat_token_uids[src] = true
					if recipient is CardView and _is_token_actor(recipient):
						combat_token_uids[dst] = true
					var exchange := _lunge_token_reply(striker, recipient, src, dst, strike_timing, cursor)
					t = exchange.x
					cursor = exchange.y
				else:
					cursor += 0.12
				if et == "shield_break":
					statuses.at(e, actors.get(dst), t)
				if horde_dst == -1 or not horde_combat_hit:
					Sfx.play_event(e, t, in_combat)
				if leader_hp.has(dst) and e["type"] in ["damage", "heal"]:
					leader_hp[dst] += -e["amount"] if e["type"] == "damage" else e["amount"]
					var lv: LeaderView = views[dst]
					var hp_change: int = -e["amount"] if e["type"] == "damage" else e["amount"]
					var commander_damage_change := int(e.get("commander_damage_delta", 0))
					if commander_damage_change > 0 and commander_damage.has(dst):
						commander_damage[dst] += commander_damage_change
						if commander_defeated.has(dst) and int(commander_damage[dst]) >= lv.commander_damage_limit:
							pending_combat_shatters[dst] = true
					var stops_at_ko: bool = not in_combat and dying_leaders.has(dst) and leader_hp[dst] <= 0
					var ltw := lv.create_tween()
					ltw.tween_interval(t)
					host.leader_ko_time = maxf(host.leader_ko_time, t)
					if leader_hp[dst] <= 0 and dying_leaders.has(dst):
						if in_combat:
							if not pending_combat_shatters.has(dst):
								pending_combat_shatters[dst] = false
						else:
							dying_leaders.erase(dst)
							cursor = maxf(cursor, play_leader_death(lv, t + LEADER_DEATH_LAG))
					# each hit adds its own change instead of writing a total: the hits are not always
					# shown in event order (a retaliation lands with the blow, a reflection after it),
					# and a total written late would overwrite the hits shown before it
					ltw.tween_callback(
						func():
							lv.hp = maxi(0, lv.hp + hp_change) if stops_at_ko else lv.hp + hp_change
							if commander_damage_change > 0:
								lv.set_commander_damage(lv.commander_damage + commander_damage_change, lv.commander_damage_limit, true)
							lv.queue_redraw(),
					)
				if unit_damage.has(dst) and e["type"] in ["damage", "heal"]:
					unit_damage[dst] += e["amount"] if e["type"] == "damage" else -e["amount"]
					var card_view: CardView = views[dst]
					var damage_change: int = e["amount"] if e["type"] == "damage" else -e["amount"]
					var card_tween := card_view.create_tween()
					card_tween.tween_interval(t)
					card_tween.tween_callback(
						func(): # adds its own change, same reason as the Leader above
							card_view.inst["damage"] += damage_change
							card_view.queue_redraw(),
					)
				var impact_target: Control = visible_target if spectral_hit and is_instance_valid(visible_target) else actors.get(dst, pile_target)
				if is_instance_valid(impact_target):
					match e["type"]:
						"damage":
							fx_library.hit_impact(impact_target, "-%d" % e["amount"], Color("#ff5050"), t, true)
							if in_combat and int(e["amount"]) >= FxLibraryScript.CRUSHING_BLOW_DAMAGE and e.get("src", 0) > 0:
								fx_library.crushing_blow_fx(impact_target, int(e["amount"]), t)
								cursor = maxf(cursor, t + 0.35) # let the blow land before the next event
						"heal":
							fx_library.hit_impact(impact_target, "+%d" % e["amount"], Color("#5dff8a"), t, false, drain_heal)
						"shield_break":
							fx_library.hit_impact(impact_target, "Escudo!", Color("#9fe3ff"), t, false)
	# A terminal combat has no damage-resolved marker; its burst follows the last replayed blow.
	cursor = _finish_combat_shatters(pending_combat_shatters, dying_leaders, leader_hp, cursor)
	var settle := cursor + 0.1
	for proxy: CardView in horde_ghosts:
		var retire := proxy.create_tween()
		retire.tween_interval(settle)
		retire.tween_property(proxy, "modulate:a", 0.0, 0.18)
		retire.tween_callback(proxy.queue_free)
	statuses.finish(actors, settle)
	for card_view: CardView in token_returns:
		_fly_token_to_stack(card_view, token_returns[card_view], settle)
	var board_t := settle + (0.4 if not ghosts.is_empty() else 0.0)
	for i in ghosts.size():
		var gh: CardView = ghosts[i]
		if dissolved_early.has(gh):
			continue
		if ghost_exiled[i]:
			gh.banish(settle + i * 0.06, FxLibraryScript.BANISH_COL, 0.9)
			fx_library.banish_fx(fx_library.center_of(gh), fx_library.pose_of(gh)["w"], settle + i * 0.06)
			Sfx.play_in("banish", settle + i * 0.06)
			continue
		var col := elem_color(gh.card_id)
		gh.dissolve(settle + i * 0.06, col.lightened(0.2), 0.75)
		fx_library.spawn_embers(fx_library.center_of(gh), settle + i * 0.06 + 0.1, col)
		Sfx.play_in("death", settle + i * 0.06)
	var hand_end := _animate_hand_arrivals(old, handled, appear, plunder_draw_sources)
	var board_end := board_t + 0.3 ## when the last card has finished moving into place
	# A lane that gains a unit in this batch (and loses none) slides its cards apart right away, so the
	# newcomer never lands on top of a card still standing in its slot. A lane that lost a unit waits
	# for the dissolve before closing the gap, as before.
	var lanes_with_newcomer := { }
	var lanes_with_ghost := { }
	for k in views:
		var lane_view = views[k]
		if lane_view is CardView and not hand_uids.has(k) and lane_view.inst.has("owner") and (not old.has(k) or old[k]["hand"]):
			lanes_with_newcomer[int(lane_view.inst["owner"])] = true
	for gh: CardView in ghosts:
		if gh.inst.has("owner"):
			lanes_with_ghost[int(gh.inst["owner"])] = true
	for k in views:
		var v = views[k]
		if handled.has(k) or not (v is CardView) or (hand_end > 0.0 and hand_uids.has(k)):
			continue
		var to := fx_library.pose_of(v)
		if old.has(k):
			var from: Dictionary = old[k]["pose"]
			var turns := absf(from["rot"] - to["rot"]) > 0.01 # tapping or untapping
			if turns:
				# lies down (or stands up) slowly, only after the hit is over and the card is back home
				fx_library.fly_card(v, from, to, board_t + FxLibraryScript.TAP_DELAY, FxLibraryScript.TAP_TIME)
				board_end = maxf(board_end, board_t + FxLibraryScript.TAP_DELAY + FxLibraryScript.TAP_TIME)
			elif from["c"].distance_to(to["c"]) > 1.0 or abs(from["w"] - to["w"]) > 1.0:
				var lane_owner := int(v.inst.get("owner", -1))
				var makes_room := lanes_with_newcomer.has(lane_owner) and not lanes_with_ghost.has(lane_owner)
				fx_library.fly_card(v, from, to, 0.0 if hand_uids.has(k) or makes_room else board_t, 0.28)
		elif not combat_token_uids.has(k) or appear.has(k):
			var resting_scale: Vector2 = v.scale # a tapped unit rests smaller (see _render_board)
			v.scale = Vector2.ZERO
			var tw: Tween = v.create_tween()
			tw.tween_interval(appear.get(k, settle))
			tw.tween_property(v, "scale", resting_scale, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var finished_at := maxf(maxf(settle + 0.8, board_end), maxf(enemy_draw_end, hand_end))
	for anchor: Control in pile_anchors.values():
		var cleanup := anchor.create_tween()
		cleanup.tween_interval(finished_at)
		cleanup.tween_callback(anchor.queue_free)
	return finished_at


## Cards that have not touched down don't claim a slot in the visual hand.
func _animate_hand_arrivals(old: Dictionary, handled: Dictionary, appear: Dictionary, sources: Dictionary) -> float:
	var incoming: Array[Dictionary] = []
	var in_flight := {}
	for uid in views:
		if hand_uids.has(uid) and not old.has(uid) and not handled.has(uid) and views[uid] is CardView:
			incoming.append({"uid": uid, "launch": float(appear.get(uid, 0.0)) + 0.18 * incoming.size()})
			in_flight[uid] = true
	if incoming.is_empty():
		return 0.0
	incoming.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["launch"] < b["launch"])
	for uid in in_flight:
		views[uid].hide()
	_apply_hand_arrival_poses(host.hand_arrival_poses(in_flight), handled, 0, 0.0)

	var actual_hand := {}
	for card: Card in g.players[viewer]["hand"]:
		actual_hand[card.uid] = true
	var hand_warning_arrivals := 0
	for arrival: Dictionary in incoming:
		var uid: int = arrival["uid"]
		var card_view: CardView = views[uid]
		var in_hand := actual_hand.has(uid)
		hand_warning_arrivals += int(in_hand)
		in_flight.erase(uid)
		var next_poses: Dictionary = host.hand_arrival_poses(in_flight)
		var on_arrival := func():
			if not is_instance_valid(card_view) or views.get(uid) != card_view:
				return
			_apply_hand_arrival_poses(next_poses, handled, uid, 0.12)
			if in_hand:
				host._hand_limit_card_landed()
		fx_library.draw_from_deck(card_view, next_poses[uid], arrival["launch"], on_arrival, sources.get(uid, viewer))
	host._stage_hand_limit_arrivals(hand_warning_arrivals)
	return float(incoming.back()["launch"]) + FxLibraryScript.DRAW_FLIGHT_TIME + 0.12


func _apply_hand_arrival_poses(poses: Dictionary, handled: Dictionary, landing_uid: int, slide: float) -> void:
	for uid in poses:
		if uid == landing_uid or handled.has(uid):
			continue
		var view: CardView = views.get(uid)
		if not is_instance_valid(view) or view.is_queued_for_deletion():
			continue
		if view.hovered:
			host._stop_hand_tween(view)
			view.zoom = 1.0
			view.hit_pad = 0.0
		if slide > 0.0:
			fx_library.fly_card(view, fx_library.pose_of(view), poses[uid], 0.0, slide)
		else:
			fx_library.apply_pose(view, poses[uid])
