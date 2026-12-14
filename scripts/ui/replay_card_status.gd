extends RefCounted
## Only the presentation rewinds. The authoritative snapshot remains available for rules and picks.
## Each event reveals just its own fields, never the state of later events in the same replay.

var _current: Dictionary = {} # uid -> fields scheduled by this batch
var _later: Dictionary = {} # uid -> fields scheduled by a queued batch
var _final: Dictionary = {}


func _patch(e: Dictionary) -> Dictionary:
	match String(e.get("type", "")):
		"stun": return {"stunned": int(e.get("total", 1))}
		"stun_end": return {"stunned": null}
		"freeze": return {"frozen": int(e.get("total", 1))}
		"thaw": return {"frozen": null}
		"marker_lost":
			match String(e.get("kind", "")):
				"atordoamento": return {"stunned": int(e.get("left", 0))}
				"congelamento": return {"frozen": int(e.get("left", 0))}
		"dot":
			var id := String(e.get("dot", ""))
			if id == "fragmento":
				return {"fragments": int(e.get("total", 0))}
			if not id.is_empty():
				return {"dot/" + id: int(e.get("total", 0))}
		"cleanse": return {"dot/*": null}
		"heal_block": return {"heal_block_turns_left": int(e.get("turns", 0))}
		"condemn": return {"condemned_turn": 1}
		"doom", "doom_resisted": return {"condemned_turn": null}
		"tide_mark": return {"tide_mark": true}
		"tide_draw": return {"tide_mark": null}
		"silence": return {"silenced": true, "shield": false, "magic_shield": false, "supreme_shield": false, "counters": null}
		"shield_break": return {"shield": false}
		"magic_shield_break": return {"magic_shield": false}
		"supreme_shield_break": return {"supreme_shield": false}
		"buff":
			var marks := {}
			if e.has("counters"):
				marks["counters"] = int(e["counters"])
			for keyword in e.get("keywords", []):
				match String(keyword):
					"escudo": marks["shield"] = true
					"escudo_magico": marks["magic_shield"] = true
					"escudo_supremo": marks["supreme_shield"] = true
			marks.merge(e.get("shield_visual", {}), true)
			return marks
	return {}


func _collect(events: Array, by_uid: Dictionary) -> void:
	for e: Dictionary in events:
		var uid := int(e.get("uid", 0))
		if uid <= 0:
			continue
		for key in _patch(e):
			if not by_uid.has(uid):
				by_uid[uid] = {}
			by_uid[uid][key] = true


func begin(events: Array, later_batches: Array, actors: Dictionary, old: Dictionary, live_views: Dictionary) -> void:
	_collect(events, _current)
	for batch: Array in later_batches:
		_collect(batch, _later)
	var uids := _current.duplicate()
	uids.merge(_later)
	for uid in uids:
		var actor = actors.get(uid)
		if not actor is CardView:
			continue
		var prior: Dictionary = old.get(uid, {}).get("inst", {})
		var next: Dictionary = actor.inst
		var fields: Dictionary = _current.get(uid, {}).duplicate()
		fields.merge(_later.get(uid, {}))
		var start := {}
		var finish := {}
		for key: String in fields:
			start[key] = _read(prior, key)
			if live_views.get(uid) == actor and not _reserved(uid, key):
				finish[key] = _read(next, key)
		_final[uid] = finish
		_apply(actor, start)


func _reserved(uid: int, key: String) -> bool:
	var later: Dictionary = _later.get(uid, {})
	if later.has(key) or (key.begins_with("dot/") and later.has("dot/*")):
		return true
	if key == "dot/*":
		for field: String in later:
			if field.begins_with("dot/"):
				return true
	return false


func at(e: Dictionary, actor: Variant, time: float) -> void:
	if actor is CardView:
		_schedule(actor, _patch(e), time)


func finish(actors: Dictionary, at_time: float) -> void:
	for uid in _final:
		_schedule(actors[uid], _final[uid], at_time)


static func _schedule(actor: CardView, patch: Dictionary, at_time: float) -> void:
	if patch.is_empty():
		return
	var tick := actor.create_tween()
	if at_time > 0.0:
		tick.tween_interval(at_time)
	tick.tween_callback(_apply.bind(actor, patch))


static func _read(state: Dictionary, key: String) -> Variant:
	if key == "silenced":
		return state.get("over", {}).get("silenced")
	if key == "dot/*":
		return state.get("dot_markers", {}).duplicate()
	if key.begins_with("dot/"):
		return state.get("dot_markers", {}).get(key.trim_prefix("dot/"))
	return state.get(key)


static func _apply(actor: CardView, patch: Dictionary) -> void:
	for key: String in patch:
		var value: Variant = patch[key]
		if key == "silenced":
			var flags: Dictionary = actor.inst.get("over", {}).duplicate()
			_set_field(flags, "silenced", value)
			_set_field(actor.inst, "over", null if flags.is_empty() else flags)
		elif key == "dot/*":
			_set_field(actor.inst, "dot_markers", null if value == null else value.duplicate())
		elif key.begins_with("dot/"):
			var marks: Dictionary = actor.inst.get("dot_markers", {}).duplicate()
			_set_field(marks, key.trim_prefix("dot/"), null if int(value if value != null else 0) <= 0 else value)
			_set_field(actor.inst, "dot_markers", null if marks.is_empty() else marks)
		else:
			# Freezing/stun/condemn read presence; the snapshot omits zero values.
			if key in ["frozen", "stunned", "condemned_turn"] and value != null and int(value) <= 0:
				value = null
			_set_field(actor.inst, key, value)
	actor.queue_redraw()


static func _set_field(target: Dictionary, key: String, value: Variant) -> void:
	if value == null:
		target.erase(key)
	else:
		target[key] = value
