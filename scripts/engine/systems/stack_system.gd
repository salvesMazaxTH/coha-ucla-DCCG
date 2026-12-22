class_name StackSystem
extends RefCounted
## The stack and the priority windows: pushing spells/abilities, resolving them newest-first,
## countering, equipment, and the auto-pass that skips windows nobody can use.

var game: GameState
var _choice_resolution: Dictionary = {}
# Presentation only: real matches opt in; simulation copies rebuild this helper with no timers.
const PRESENTATION_HOLDS_PER_CHAIN := 2
const PRESENTATION_TIMING := [0.7, 1.3]
const PRESENTATION_CROWD_TIMING := [0.25, 0.45]
var show_auto_passed_triggers := false
var _presentation_sid := 0
var _presentation_holds := 0
var _visible_triggers: Dictionary = {}


func presentation_hold_sid() -> int:
	if _presentation_sid == 0 or game.phase not in ["main", "combat"] or game.stack.is_empty():
		return 0
	return _presentation_sid if int(game.stack.back()["sid"]) == _presentation_sid else 0


func presentation_delay(remote: bool) -> float:
	var timing := PRESENTATION_CROWD_TIMING if game.stack.size() >= 3 else PRESENTATION_TIMING
	return timing[int(remote)]


func resume_presentation(sid: int) -> Array:
	if sid == 0 or sid != presentation_hold_sid():
		return []
	_presentation_sid = 0
	settle()
	return game.flush_events()


func _hold_before_auto_resolution() -> bool:
	if not show_auto_passed_triggers or not game.stack_passed or game.stack.is_empty():
		return false
	var item: Dictionary = game.stack.back()
	var sid := int(item["sid"])
	if sid == presentation_hold_sid():
		return true
	if item["kind"] not in ["trigger", "enter_trigger"] or _visible_triggers.has(sid) \
			or _presentation_holds >= PRESENTATION_HOLDS_PER_CHAIN:
		return false
	_presentation_holds += 1
	_visible_triggers[sid] = true
	_presentation_sid = sid
	return true

func _init(game_state: GameState) -> void:
	game = game_state

## Only an actual Ao Entrar, not a differently triggered effect with similar display text.
func item_is_enter_ability(item: Dictionary) -> bool:
	return item["kind"] == "enter_trigger" or (item["kind"] == "trigger" and item.get("enter_ability", false))


## Ao Entrar is counterable unless explicitly protected; other triggers keep their old protection.
## The explicit targeted-trigger exception (Lana) remains available with its original targeting rules.
func is_uncounterable(it: Dictionary, include_targeted_triggers := false) -> bool:
	if it.get("uncounterable", false):
		return true
	match it["kind"]:
		"enter_trigger":
			return effects_of(it).any(func(e): return e.get("uncounterable", false))
		"trigger":
			if not item_is_enter_ability(it) and (not include_targeted_triggers or (int(it.get("target", 0)) == 0 and int(it.get("target2", 0)) == 0)):
				return true
			var pending: PendingTrigger = game._trigger_items.get(int(it["sid"]))
			return pending != null and pending.effects.any(func(e):
				return (e.raw if e is Effect else e).get("uncounterable", false)
			)
		"creature", "subito":
			return true # defensive compatibility; new summons never create these items
		"ability":
			return CardDB.leader(game.players[it["player"]]["leader_id"])["ability"].get("uncounterable", false)
		"unit_ability":
			return CardDB.card(it["card_id"]).get("activated", {}).get("uncounterable", false)
		"artifact_equip":
			return CardDB.card(it["card_id"]).get("equip_from_field", {}).get("uncounterable", false)
		"card":
			var data := CardDB.card(it["card_id"])
			return data.get("uncounterable", false) or CardDB.has_type(data, "artifact")
	return false

func stack_item(sid: int) -> Dictionary:
	for it in game.stack:
		if it["sid"] == sid:
			return it
	return {}

## mana cost of a spell/ability on the stack.
func stack_cost(item: Dictionary) -> int:
	if item_is_enter_ability(item):
		return int(CardDB.card(item["card_id"]).get("cost", 0)) # compare the source's printed cost, not its paid cost
	if item["kind"] == "trigger":
		return 0
	if item.has("paid_cost"):
		return int(item["paid_cost"]) # Súbito / Encarnação may differ from printed cost
	if item["kind"] == "ability":
		return int(CardDB.leader(game.players[item["player"]]["leader_id"])["ability"]["cost"])
	if item["kind"] == "unit_ability":
		return int(CardDB.card(item["card_id"])["activated"]["cost"])
	if item["kind"] == "artifact_equip":
		return int(CardDB.card(item["card_id"])["equip_from_field"]["cost"])
	return int(CardDB.card(item["card_id"]).get("cost", 0)) + (GameState.REQUIEM_EXTRA_COST if item.get("requiem", false) else 0)

## True when the stack item's chosen target(s) include a unit or the player of the player who
## would counter it (the opponent of whoever cast it). Area effects choose no target, so they never count.
func targets_countering_side(item: Dictionary) -> bool:
	var defender: int = game.opponent(item["player"])
	for chosen in [int(item["target"]), int(item.get("target2", 0))]:
		if chosen == 0:
			continue
		if chosen == GameState.LEADER_UID[defender]:
			return true
		var unit := game.find_unit(chosen)
		if unit == null:
			unit = game.find_equip_artifact(chosen)
		if unit == null:
			unit = game.find_enchantment(chosen)
		if unit != null and unit.owner == defender:
			return true
	return false

## Lana counts only explicitly aimed allied creature slots; Leaders and loose relics do not count.
func targets_countering_creature(it: Dictionary) -> bool:
	for chosen in [int(it.get("target", 0)), int(it.get("target2", 0))]:
		if chosen <= 0:
			continue
		var unit := game.find_unit(chosen)
		if unit != null and unit.owner == game.opponent(int(it["player"])):
			return true
	return false


## True when the stack item has an effect that destroys or banishes units ("only_if_destroys" counters, Intercessão).
func item_destroys_units(item: Dictionary) -> bool:
	var item_effects: Array = []
	if item["kind"] == "card":
		item_effects = CardDB.card(item["card_id"]).get("effects", [])
	elif item["kind"] == "unit_ability":
		item_effects = CardDB.card(item["card_id"])["activated"].get("effects", [])
	elif item["kind"] == "ability":
		item_effects = CardDB.leader(game.players[item["player"]]["leader_id"])["ability"].get("effects", [])
	elif item_is_enter_ability(item):
		item_effects = effects_of(item)
	for item_effect in item_effects:
		if ["destroy", "banish"].has(item_effect.get("action", "")):
			return true
		if item_effect.get("action", "") == "destroy_artifact_or_enchantment":
			var aimed := game.find_unit(int(item.get("target", 0)))
			if aimed != null and CardDB.is_unit_artifact(aimed.data()):
				return true
	return false

## Abilities on the stack: activations and the Ao Entrar trigger, not ordinary triggers or spells.
## ("only_if_ability" counters).
func item_is_ability(item: Dictionary) -> bool:
	return item_is_activated_ability(item) or item_is_enter_ability(item)


func item_is_activated_ability(item: Dictionary) -> bool:
	return item["kind"] in ["ability", "unit_ability", "artifact_equip"]

## True when the stack item is a spell cast from a card ("only_if_spell" counters, Feitiço Indeferido).
func item_is_spell(item: Dictionary) -> bool:
	return item["kind"] == "card" and CardDB.card(item["card_id"]).get("type", "") == "spell"

## True when the stack item has an effect that hits a whole group of units at once instead of a chosen one
## ("only_if_area" counters, Quarentena Sagrada).
func item_is_area_effect(item: Dictionary) -> bool:
	for item_effect in effects_of(item):
		if String(item_effect.get("target", "")) in GroupTarget.NAMES:
			return true
	return false

## Extra mana a counter (action "counter" or "counter_unless_pay") must pay to hit stack item `sid`:
## 0 up to max_cost, kicker_cost up to kicker_max_cost, -1 when out of reach.
func counter_extra(cd: Dictionary, sid: int) -> int:
	var it := stack_item(sid)
	if it.is_empty():
		return -1
	var effects: Array = cd.get("effects", [])
	var include_targeted_triggers := effects.any(func(e): return e.get("include_targeted_triggers", false))
	if is_uncounterable(it, include_targeted_triggers):
		return -1
	for e in effects:
		if e.get("action", "") not in ["counter", "counter_unless_pay"]:
			continue
		if e.get("exclude_enter_ability", false) and item_is_enter_ability(it):
			return -1
		if e.get("only_if_targets_ally", false) and not targets_countering_side(it):
			return -1
		if e.get("only_if_targets_ally_creature", false) and not targets_countering_creature(it):
			return -1
		if e.get("only_if_destroys", false) and not item_destroys_units(it):
			return -1
		if e.get("only_if_ability", false) and not item_is_ability(it):
			return -1
		if e.get("only_if_area", false) and not item_is_area_effect(it):
			return -1
		if e.get("only_if_spell", false) and not item_is_spell(it):
			return -1
		if e.get("only_if_spell_or_activated_ability", false) and not (item_is_spell(it) or item_is_activated_ability(it)):
			return -1
		if e.get("only_if_spell_or_ability", false):
			var qualifying_trigger: bool = e.get("include_targeted_triggers", false) and it["kind"] in ["enter_trigger", "trigger"]
			if not (item_is_spell(it) or item_is_ability(it) or qualifying_trigger):
				return -1
		var c := stack_cost(it)
		if c <= int(e.get("max_cost", 99)):
			return 0
		if e.has("kicker_cost") and c <= int(e.get("kicker_max_cost", 99)):
			return int(e["kicker_cost"])
		return -1
	return 0

func push(p: int, kind: String, uid: int, card_id: String, target: int, speed: String, target2: int = 0, requiem := false, extra_fields: Dictionary = {}) -> void:
	var item := {"sid": game._uid(), "player": p, "kind": kind, "uid": uid, "card_id": card_id, "target": target, "target2": target2, "speed": speed}
	item.merge(extra_fields)
	if requiem:
		item["requiem"] = true # cast from the graveyard: banished when the cast ends
	game.stack.append(item)
	game.summon_window = false
	game._summon_pending = false
	game.stack_passed = false # every new item restarts the round of passes
	# Magic gives priority back to the player who cast or activated the item.
	game.priority = p
	game.emit_event({"type": "stack_push", "item": item.duplicate()})
	# triggers that fired while this was being cast or paid for (a sacrifice, "when you cast") go ABOVE it
	game.flush_pending_to_stack()

## A Bola de Neve cast by a unit (Wanessa Tempesfrost's Ao Atacar): a card item with no real card behind
## it. "virtual" = it never goes to a hand or graveyard; "forced_target" = it keeps its target even when
## a Bola from the hand couldn't aim there (the enemy player, an exhausted unit); "source_uid" = the unit
## that cast it (where the UI draws the ghost from).
func push_unit_snowball(p: int, source_uid: int, card_id: String, target: int) -> void:
	var cast_uid := game._uid()
	# the same "play" event a card from the hand sends: the UI shows the card (flying out of the casting unit)
	game.emit_event({"type": "play", "player": p, "uid": cast_uid, "card_id": card_id, "source_uid": source_uid, "target": target})
	push(p, "card", cast_uid, card_id, target, "lento", 0, false, {"virtual": true, "forced_target": true, "source_uid": source_uid})

func effects_of(item: Dictionary) -> Array:
	if item["kind"] == "ability":
		return CardDB.leader(game.players[item["player"]]["leader_id"])["ability"]["effects"]
	if item["kind"] == "unit_ability":
		return CardDB.card(item["card_id"])["activated"]["effects"]
	if item["kind"] == "artifact_equip":
		return CardDB.card(item["card_id"])["equip_from_field"]["effects"]
	if item["kind"] == "enter_trigger":
		return CardDB.card(item["card_id"]).get("effects", []).filter(func(e): return e.get("trigger", "") == "on_enter")
	if item["kind"] == "trigger" and item_is_enter_ability(item):
		var pending: PendingTrigger = game._trigger_items.get(int(item["sid"]))
		if pending != null:
			return pending.effects.map(func(e): return e.raw if e is Effect else e)
	if item["kind"] in ["subito", "creature", "trigger"]:
		return [] # a summon has no effect of its own; ordinary triggers run their PendingTrigger
	if game.preview_blank_uid != 0 and item["kind"] == "card" and int(item["uid"]) == game.preview_blank_uid:
		return [] # AI preview: this cast is the "nothing happens" version (see GameState.preview_copy)
	return CardDB.card(item["card_id"])["effects"]

## Resolves only the top item. If lower items remain, priority reopens before the next one resolves.
func resolve_stack() -> void:
	_presentation_sid = 0
	game.stack_passed = false
	var lower_stack_sids: Dictionary = {}
	if not game.stack.is_empty() and game.phase in ["main", "combat"]:
		var item: Dictionary = game.stack.pop_back()
		for pending_item in game.stack:
			lower_stack_sids[int(pending_item["sid"])] = true
		if item["kind"] == "trigger":
			_resolve_trigger_item(item, lower_stack_sids)
			return
		var p: int = item["player"]
		var effects := effects_of(item)
		var is_enter: bool = item["kind"] == "enter_trigger"
		if is_enter and game.consume_entry_interdiction(p, String(item["card_id"]), int(item["uid"]), "enter"):
			game.check_state()
			_finish_resolution_priority(lower_stack_sids)
			return
		# an Ao Entrar never fizzles: a target that left is simply skipped by the effect itself
		var spec := "" if is_enter else game.target_spec(effects)
		var targeted_trigger_counter := spec == "enemy_stack" and effects.any(func(e): return e.get("include_targeted_triggers", false))
		var validation_effects := effects if spec == "ally_artifact" or targeted_trigger_counter or game._has_action(effects, "destroy_enchantment") else []
		var gone := spec != "" and not game.valid_targets(p, spec, int(item["uid"]), false, validation_effects).has(int(item["target"]))
		if item.has("destroy_ceiling"):
			var victim := game.find_unit(int(item["target"]))
			gone = gone or victim == null or int(victim.data()["cost"]) > int(item["destroy_ceiling"])
		if item["kind"] == "artifact_equip":
			gone = not game.equip_targets_from_field(p, int(item["uid"])).has(int(item["target"]))
		if item.get("forced_target", false):
			gone = int(item["target"]) > 0 and game.find_unit(int(item["target"])) == null # only a unit that left the board is lost
		if gone and item["kind"] == "card" and (CardDB.card(item["card_id"]).get("same_target_ok", false) or CardDB.card(item["card_id"]).get("optional_second_target", false) or CardDB.card(item["card_id"]).get("resolve_remaining_targets", false)) and game.valid_targets(p, spec).has(int(item.get("target2", 0))):
			gone = false # the other target is still there; each effect rechecks its own target
		if gone:
			game.emit_event({"type": "fizzle", "sid": item["sid"], "player": p, "card_id": item["card_id"], "kind": item["kind"], "target": item.get("target", 0), "target2": item.get("target2", 0)})
		else:
			game.emit_event({"type": "resolve", "sid": item["sid"], "player": p, "card_id": item["card_id"], "kind": item["kind"], "uid": int(item.get("uid", 0)), "target": item.get("target", 0), "target2": item.get("target2", 0)})
			if is_enter:
				var entering := game.find_unit(int(item["uid"]))
				if entering != null:
					game._announce(entering, effects, "on_enter")
				var enter_context := game._enter_context(p, int(item["uid"]), int(item["target"]), int(item.get("target2", 0)))
				if game._has_action(effects, "pay_to_destroy"):
					enter_context.source_card_id = String(item["card_id"])
				game.run_enter_effects(enter_context, effects)
			else:
				var resolve_context := EffectContext.new(game, p, "on_play" if item["kind"] == "card" else "")
				resolve_context.source_card_id = String(item.get("card_id", "")) if item["kind"] == "card" else ""
				resolve_context.is_leader_ability = item["kind"] == "ability"
				resolve_context.source_speed = String(item.get("speed", "lento"))
				resolve_context.chosen_target = int(item["target"])
				resolve_context.forced_target = item.get("forced_target", false)
				resolve_context.second_target = int(item.get("target2", 0))
				resolve_context.paid_armor = int(item.get("armor_paid", 0))
				resolve_context.thorson_first_copy = bool(item.get("thorson_first_copy", false))
				resolve_context.self_uid =int(item["uid"]) if item["kind"] in ["unit_ability", "artifact_equip"] else 0
				game._spell_resolving = item["kind"] == "card" and CardDB.card(item["card_id"]).get("type", "") == "spell"
				game._run_effects(resolve_context, effects)
				game._spell_resolving = false
		if game.phase == "effect_choice":
			_choice_resolution = {"item": item, "gone": gone, "lower": lower_stack_sids}
			return
		_complete_resolved_item(item, gone)
	_finish_resolution_priority(lower_stack_sids)

## A triggered ability (Ao Morrer, "quando você conjura", Ao Atacar...) resolves from the stack: its PendingTrigger
## announces itself and runs its effects. A trigger whose source or targets are gone is simply skipped by the effects.
func _resolve_trigger_item(item: Dictionary, lower_stack_sids: Dictionary) -> void:
	game.emit_event({"type": "resolve", "sid": item["sid"], "player": item["player"], "card_id": item["card_id"], "kind": "trigger", "uid": int(item.get("uid", 0)), "target": 0, "target2": 0})
	var trigger := game.take_trigger_item(int(item["sid"]))
	if trigger != null and not game._chain_stopped():
		trigger.resolve(game)
	if game.phase == "effect_choice":
		_choice_resolution = {"item": item, "gone": false, "lower": lower_stack_sids}
		return
	_complete_resolved_item(item, false)
	_finish_resolution_priority(lower_stack_sids)

func resume_choice_resolution() -> void:
	if _choice_resolution.is_empty():
		return
	var waiting := _choice_resolution
	_choice_resolution = {}
	_complete_resolved_item(waiting["item"], waiting["gone"])
	_finish_resolution_priority(waiting["lower"])

func _complete_resolved_item(item: Dictionary, gone: bool) -> void:
	var p: int = item["player"]
	if item.get("virtual", false):
		if item.get("thorson_repeat", false) and not gone:
			game._announce_spell_resolved(p, take_stack_card(item), CardDB.card(item["card_id"]))
		# Virtual casts have no card to send anywhere.
	elif item["kind"] == "card":
		var played := take_stack_card(item)
		if CardDB.is_relic(CardDB.card(item["card_id"])) and not gone:
			game._place_relic(p, played)
		elif CardDB.is_enchantment(CardDB.card(item["card_id"])) and not gone:
			game._place_enchantment(p, played)
		elif item.get("requiem", false) or played.banish_after_cast:
			game._banish_requiem(played)
		else:
			game.players[p]["graveyard"].append(played)
			game._move(played, "graveyard")
		var resolved_data := CardDB.card(item["card_id"])
		if not gone and resolved_data.get("type", "") == "spell":
			game._announce_spell_resolved(p, played, resolved_data)
	_queue_spell_echo(item, gone)
	game.check_state()

## echo_next_spell (Mali Magarc's Dragão Primordial): a spell cast while the echo was armed (play_card stamps
## "echo_source" on its stack item) is cast again right after it resolves, aimed at the same target(s). The echo is a
## virtual item (no card behind it, so it never reaches the graveyard) and it carries no "echo_source" (no loop).
## It DOES count as a cast for spell_cast listeners (Pipoca Arcana), announced through a throwaway Card. The opponent can respond to it, and it fizzles by itself
## if a target is gone. A countered original never gets here, so it leaves no echo behind.
func _queue_spell_echo(item: Dictionary, gone: bool) -> void:
	var echo_source := int(item.get("echo_source", 0))
	if echo_source == 0 or gone or item.get("virtual", false) or item["kind"] != "card":
		return
	var echo_uid := game._uid()
	var source_uid := echo_source if echo_source > 0 else 0
	game.emit_event({"type": "play", "player": item["player"], "uid": echo_uid, "card_id": item["card_id"], "source_uid": source_uid, "target": item["target"]})
	var spell_data := CardDB.card(item["card_id"])
	game._announce_spell_cast(int(item["player"]), Card.new(echo_uid, item["card_id"], int(item["player"]), "stack"), spell_data, int(item["target"]), 0 if spell_data.has("extra_cost") else int(item.get("target2", 0)))
	push(item["player"], "card", echo_uid, item["card_id"], int(item["target"]), String(item["speed"]), int(item.get("target2", 0)), false, {"virtual": true, "source_uid": source_uid})

func _finish_resolution_priority(lower_stack_sids: Dictionary) -> void:
	if not game.stack.is_empty():
		var new_item_was_pushed := false
		for pending_item in game.stack:
			if not lower_stack_sids.has(int(pending_item["sid"])):
				new_item_was_pushed = true
				break
		game.stack_passed = false
		if not new_item_was_pushed:
			game.priority = game.active
	elif game.phase in ["main", "combat"]:
		if game.phase in ["main", "combat"] and game.stack.is_empty():
			game.summon_window = false
			game.priority = window_owner()

## The Card a "card" stack item stands for (a fresh one if it was never played from a hand).
func take_stack_card(item: Dictionary) -> Card:
	var uid := int(item["uid"])
	if game._stack_cards.has(uid):
		var c: Card = game._stack_cards[uid]
		game._stack_cards.erase(uid)
		return c
	return Card.new(uid, item["card_id"], int(item["player"]), "stack")

## Equipment stays on the board under its unit. A unit normally holds only one (see Card.equipment_capacity):
## equipping a full unit leaves its oldest equipment loose in its owner's artifact area,
## and the unit loses what that equipment had given it. `granted` is what the new one gave.
func attach(holder: Card, eq: Card, granted: Dictionary = {}) -> void:
	while not holder.has_equipment_room():
		detach_equipment(holder, false, holder.equipped_cards[0])
	eq.worn_grant = granted
	holder.equipped_cards.append(eq)
	game._move(eq, "equipped")
	game.emit_event({"type": "attach", "uid": holder.uid, "equip_uid": eq.uid, "card_id": eq.card_id})

## Printed grant for this bearer. Robots and artifact creatures qualify once, even if they are both.
func equipment_grant_for(bearer: Card, equipment: Card) -> Dictionary:
	var data := equipment.data()
	var grant: Dictionary = data.get("equipped_grant", {})
	var mechanical_hp := int(data.get("equipped_mechanical_hp", 0))
	var bearer_data := bearer.data()
	if mechanical_hp > 0 and (CardDB.is_unit_artifact(bearer_data) or "robo" in bearer_data.get("tribe", [])):
		grant = grant.duplicate()
		grant["hp"] = int(grant.get("hp", 0)) + mechanical_hp
	return grant


## Gives the unit what an equipment's `granted` says (the mirror of remove_equipment_bonus), for an equipment that
## changes hands: a Nina taking the equipment of a fallen ally. Returns what the unit really gained, which
## is what must be remembered as the new worn_grant: a keyword or shield the unit already had is not counted,
## so taking the equipment off later never strips something the unit owns by itself.
func apply_equipment_bonus(unit: Card, granted: Dictionary) -> Dictionary:
	var gained_keywords: Array = []
	for keyword in granted.get("keywords", []):
		if not unit.keywords.has(keyword):
			unit.keywords.append(keyword)
			gained_keywords.append(keyword)
	var gained_shield: bool = granted.get("shield", false) and not unit.shield
	var gained_magic_shield: bool = granted.get("magic_shield", false) and not unit.magic_shield
	var gained_supreme_shield: bool = granted.get("supreme_shield", false) and not unit.supreme_shield
	unit.atk += int(granted.get("atk", 0))
	unit.hp += int(granted.get("hp", 0))
	unit.armor += int(granted.get("armor", 0))
	unit.critico += int(granted.get("critico", 0))
	unit.rapidez += int(granted.get("rapidez", 0))
	unit.cap_atk_gain += int(granted.get("cap_atk_gain", 0))
	if gained_shield:
		unit.shield = true
	if gained_magic_shield:
		unit.magic_shield = true
	if gained_supreme_shield:
		unit.grant_supreme_shield()
	return {
		"atk": int(granted.get("atk", 0)), "hp": int(granted.get("hp", 0)), "armor": int(granted.get("armor", 0)),
		"critico": int(granted.get("critico", 0)), "rapidez": int(granted.get("rapidez", 0)),
		"cap_atk_gain": int(granted.get("cap_atk_gain", 0)), "keywords": gained_keywords,
		"shield": gained_shield, "magic_shield": gained_magic_shield, "supreme_shield": gained_supreme_shield,
	}

## Takes back what one of the unit's equipment gave it. The unit never dies from this: if losing the
## Vida would kill it, it stays with 1 Vida left.
func remove_equipment_bonus(unit: Card, worn: Card) -> void:
	var granted := worn.worn_grant
	worn.worn_grant = {}
	if granted.is_empty():
		return
	unit.atk = maxi(0, unit.atk - int(granted.get("atk", 0)))
	unit.hp -= int(granted.get("hp", 0))
	unit.armor = maxi(0, unit.armor - int(granted.get("armor", 0)))
	unit.critico = maxi(0, unit.critico - int(granted.get("critico", 0)))
	unit.rapidez = maxi(0, unit.rapidez - int(granted.get("rapidez", 0)))
	unit.cap_atk_gain = maxi(0, unit.cap_atk_gain - int(granted.get("cap_atk_gain", 0)))
	for keyword in granted.get("keywords", []):
		unit.keywords.erase(keyword)
	if granted.get("shield", false):
		unit.shield = false
	if granted.get("magic_shield", false):
		unit.magic_shield = false
		unit.magic_shield_until_next_turn = false
		unit.magic_shield_until_end_turn = false
		unit.magic_shield_expires_after_turn = 0
	if granted.get("supreme_shield", false):
		unit.supreme_shield = false
		unit.supreme_shield_expires = ""
	if unit.hp_left() < 1:
		unit.damage = unit.hp_total() - 1

## The equipment that is about to leave the unit: all of it when `only` is null, else just `only`.
## Built as a typed list on purpose: a plain `[only]` is an untyped Array, and Godot refuses to store it in an
## Array[Card] variable (that error stopped the whole effect, so a bounced or dying unit kept going wrong).
func _equipment_leaving(c: Card, only: Card) -> Array[Card]:
	var leaving: Array[Card] = []
	if only == null:
		leaving.assign(c.equipped_cards) # a copy: the loops below erase from equipped_cards while they walk this list
	else:
		leaving.append(only)
	return leaving

## Unlinks an artifact from its bearer and withdraws its grants, without leaving play.
func unlink_equipment(c: Card, equipment: Card) -> void:
	c.equipped_cards.erase(equipment)
	remove_equipment_bonus(c, equipment)


## Gear falls loose, maintaining Durability, unless its own rule attaches it to another bearer.
func detach_equipment(c: Card, unit_died := false, only: Card = null) -> void:
	for equipment in _equipment_leaving(c, only):
		if not c.equipped_cards.has(equipment):
			continue
		if unit_died and equipment.data().get("revive_bearer_half_life_on_death", false):
			game.players[equipment.owner]["relic_fall_turns"][equipment.card_id] = game.turn
			release_equipment(c, true, equipment)
			continue
		var next_bearer: Card = null
		if unit_died and equipment.data().get("reequip_random_ally_on_bearer_death", false):
			var eligible: Array[Card] = []
			for ally: Card in game.players[equipment.owner]["board"]:
				if ally != c and game.hp_left(ally) > 0 and ally.equipment_capacity() != 0:
					eligible.append(ally)
			if not eligible.is_empty():
				next_bearer = eligible[game.rng.randi_range(0, eligible.size() - 1)]
		unlink_equipment(c, equipment)
		if next_bearer != null:
			while not next_bearer.has_equipment_room():
				detach_equipment(next_bearer, false, next_bearer.equipped_cards[0])
			attach(next_bearer, equipment, apply_equipment_bonus(next_bearer, equipment_grant_for(next_bearer, equipment)))
			continue
		game.players[equipment.owner]["relics"].append(equipment)
		game._move(equipment, "relics", {"unit_died": unit_died})
		game.emit_event({"type": "equipment_detached", "uid": c.uid, "equip_uid": equipment.uid, "card_id": equipment.card_id, "player": equipment.owner})


## Sends one of the unit's equipment to its owner's graveyard (all of them when `only` is null). `unit_died` is true
## only when the unit died (not on a bounce or a banish): the equipment's card_moved event carries it for listeners.
func release_equipment(c: Card, unit_died := false, only: Card = null) -> void:
	var leaving := _equipment_leaving(c, only)
	for eq in leaving:
		if not c.equipped_cards.has(eq):
			continue
		c.equipped_cards.erase(eq)
		game.players[eq.owner]["graveyard"].append(eq)
		game._move(eq, "graveyard", {"unit_died": unit_died})
		game.emit_event({"type": "equipment_break", "uid": c.uid, "equip_uid": eq.uid, "card_id": eq.card_id})

## Removes stack item `sid` without resolving it; a countered card goes to the graveyard.
func counter(p: int, sid: int, include_targeted_triggers := false) -> void:
	var it := stack_item(sid)
	if it.is_empty() or is_uncounterable(it, include_targeted_triggers):
		return
	game.stack.erase(it)
	if it["kind"] == "trigger":
		game.take_trigger_item(sid)
	elif it["kind"] == "enter_trigger":
		pass # only the effect was countered; its source remains a normal creature in play
	elif it.get("virtual", false):
		pass # a countered unit-cast Bola just disappears
	elif it["kind"] in ["card", "subito", "creature"]:
		var countered := take_stack_card(it)
		if it.get("commander", false):
			countered.incarnation = true
			game._move(countered, "sanctuary")
		elif it.get("requiem", false) or countered.banish_after_cast:
			game._banish_requiem(countered)
		else:
			game.players[it["player"]]["graveyard"].append(countered)
			game._move(countered, "graveyard")
	game.emit_event({"type": "countered", "sid": sid, "player": it["player"], "by": p, "card_id": it["card_id"], "kind": it["kind"], "target": it.get("target", 0), "target2": it.get("target2", 0)})
	# Broadcast only after the item really left the stack. The event belongs to the
	# countering player; ordinary automatic triggers and enchantment casts are not spells/abilities.
	game._announce_counter_succeeded(p, int(it["player"]), String(it["kind"]), item_is_spell(it) or item_is_ability(it))

## Who holds priority when a window opens or the stack empties: the active player
## (in the pre-combat window the attacker acts first, then the defender), except while the
## defender is choosing blockers.
func window_owner() -> int:
	if game.phase == "combat" and game.window == "blockers":
		return game.opponent(game.active)
	return game.active

func open_window(w: String) -> void:
	game.window = w
	game.priority = window_owner()
	game.emit_event({"type": "window", "window": w, "player": game.priority})

func pass_once() -> void:
	if not game.stack.is_empty():
		if not game.stack_passed:
			# first pass of the round: the other player may respond (or stack more) before it resolves
			game.stack_passed = true
			game.priority = game.opponent(game.priority)
		else:
			resolve_stack() # both passed in a row: resolve the top item, then reopen priority if needed
		return
	if game.summon_window:
		# This game window opens for the opponent after an immediate summon; one pass
		# closes it and returns priority to the active player, like Magic's summon window.
		game.summon_window = false
		game.stack_passed = false
		game.priority = game.active
		return
	if game.phase == "main" and game.step in ["upkeep", "draw"]:
		# These turn-based steps do not offer empty priority to the opponent. If an
		# action put something on the stack, the stack branch above still gives both
		# players their normal response passes before returning here.
		if game.priority != game.active:
			return
		if game.step == "upkeep":
			game._enter_channel_step() # automatic: goes straight on to the draw step
		else:
			game._advance_turn_step("main1")
		return
	if game.phase == "main":
		if game.priority == game.active:
			game.priority = game.opponent(game.active)
			return
		match game.step:
			"upkeep":
				game._enter_channel_step()
			"draw":
				game._advance_turn_step("main1")
			"main1":
				if game.pending_end_turn:
					game._complete_end_turn_request()
				elif game.pending_combat:
					game.pending_combat = false
					game.combat_system().start_combat(game.active)
				else:
					game.priority = game.active
			"main2":
				game._complete_end_turn_request()
			"end":
				game._complete_end_step()
		return
	if game.window == "pre_combat":
		if game.priority == game.active:
			game.priority = game.opponent(game.active)
		else:
			game.combat_system().start_attacks()
		return
	match game.window:
		"attacks":
			game.combat_system().end_combat() # passing during the attacks = ENCERRAR COMBATE
		"attackers_response":
			if game.priority == game.active:
				game.priority = game.opponent(game.active)
			else:
				game.combat_system().start_blockers() # both passed in a row: the defender chooses blockers
		"blockers_response":
			if game.priority == game.active:
				game.priority = game.opponent(game.active)
			else:
				game.combat_system().start_damage_assignment() # deals the damage at once when nothing is left to choose
		"end_combat":
			if game.priority == game.active:
				game.priority = game.opponent(game.active)
			else:
				game.combat_system().finish_combat()

## After a unit enters from hand/Santuário in Main, the opponent receives the response window.
func open_summon_window(p: int) -> void:
	if game.phase in ["search", "enter_target", "enter_tapped", "effect_choice"] and p == game.active:
		game._summon_pending = true
		return
	if game.phase == "main" and game.stack.is_empty() and p == game.active:
		game.summon_window = true
		game.stack_passed = false
		game.priority = game.opponent(p)

## A summon whose on_play searched (or whose Ao Entrar awaited a target) opens its
## response window once the pick is made.
func after_search() -> void:
	# a choice that was queued behind the one just answered opens now
	# (a queued choice whose condition failed is dropped and the next one gets its turn)
	while game.phase != "search" and not game.queued_choices.is_empty():
		var next_choice: Dictionary = game.queued_choices.pop_front()
		if game.choice_is_due(next_choice["effect"]):
			next_choice["effect"].open_choice(next_choice["context"])
	game.resume_effect_choice_after_search()
	if game._summon_pending and game.phase == "main":
		game._summon_pending = false
		open_summon_window(game.active)

## Can p do anything right now besides passing?
func has_play(p: int) -> bool:
	for c in game.players[p]["hand"]:
		if game.can_play(p, c.uid):
			return true
	for c in game.players[p]["board"] + game.players[p]["relics"]:
		if game.can_activate(p, c.uid) or game.can_equip_from_field(p, c.uid):
			return true
		for equipment: Card in c.equipped_cards:
			if game.can_equip_from_field(p, equipment.uid):
				return true
	for c in game.players[p]["graveyard"]:
		if game.is_requiem(c) and game.can_play(p, c.uid):
			return true
	return not game.playable_prepared_cards(p).is_empty() or game.can_use_ability(p)

## Block selection itself forbids casting. Check the defender's real reaction
## options at the following response timing, without creating actions or events.
func _has_play_after_empty_blocks(p: int) -> bool:
	var prior_step: String = game.step
	game.step = "blockers_response"
	game.window = "blockers_response"
	var available := has_play(p)
	game.window = "blockers"
	game.step = prior_step
	return available


## Most passes of priority the lethal-threat check makes while waiting for the stack to resolve.
const LETHAL_CHECK_PASS_LIMIT := 20

## True when letting the whole stack resolve, with nobody answering, would kill p's Leader.
## Played on a throwaway copy of the game; when no safe copy exists (a network client's mirror, triggers
## still waiting) it answers false. Declared attacks are not looked at: only what is on the stack.
func stack_would_kill_leader(p: int) -> bool:
	if game.stack.is_empty():
		return false
	var preview := game.preview_copy()
	if preview == null:
		return false
	# nobody answers inside the copy, and its own settle() must not run this check again
	preview.skip_rest_of_turn = [false, false]
	preview.auto_pass = [false, false]
	var pass_limit := maxi(LETHAL_CHECK_PASS_LIMIT, preview.stack.size() * 2 + 4)
	for pass_number in pass_limit:
		if preview.stack.is_empty() or preview.phase not in ["main", "combat"]:
			break
		if preview.pass_priority(preview.decider()).is_empty():
			break
	return preview.leader_is_down(p)

## Auto-passes for whoever holds priority with no legal play, so windows nobody can use
## cost no clicks. Stops at a real decision.
func settle() -> void:
	if presentation_hold_sid() == 0:
		_presentation_sid = 0
	var settle_limit := maxi(64, game.stack.size() * 2 + 16)
	var guard := 0
	while guard < settle_limit:
		guard += 1
		if game.phase not in ["main", "combat"]:
			return
		game.flush_pending_to_stack() # triggers still waiting go on the stack before anyone is asked to act
		if not game.pending_tap.is_empty() and game.ask_enter_tapped():
			return # a Provocação just entered: its controller chooses tapped or not first
		if game.start_queued_enter():
			continue # a unit that entered by an effect: its Ao Entrar asks a target or goes on the stack
		if game.stack.is_empty():
			_presentation_sid = 0
			_presentation_holds = 0
			_visible_triggers.clear()
			game.stack_passed = false
			# A resolved effect can pause for a choice (e.g. Bob's hand pick), leaving the last
			# responder as priority holder. Upkeep/draw have no off-turn priority without a stack.
			if game.phase == "main" and not game.summon_window and game.step in ["upkeep", "draw"]:
				game.priority = game.active
		if game.stack.is_empty() and game.phase == "main" and not game.summon_window \
				and game.priority == game.active and game.step in ["main1", "main2"] \
				and not game.pending_combat and not game.pending_end_turn:
			game.priority = game.active
			return
		if game.phase == "combat" and game.stack.is_empty():
			if game.window == "blockers":
				var defender: int = game.priority
				var combat := game.combat_system()
				if game.auto_pass[defender] and combat.block_assignments.is_empty() \
						and not combat.has_legal_block(defender) and not _has_play_after_empty_blocks(defender) \
						and combat.confirm_blockers(defender):
					continue
				return
			if game.window in ["attacks", "damage_assignment"]:
				return # real declarations and choices are made directly, never auto-passed
		var holder: int = game.priority
		# a step whose stop the holder turned off is passed with the stack empty, legal play or not
		if game.stack.is_empty() and not game.summon_window and not game.stops_here(holder):
			pass_once()
			continue
		# "PASSAR TUDO" only covers answering the opponent's moves, never the player's own turn,
		# and it still stops to ask when the opponent's move on the stack would kill the holder's Leader
		var passing_everything: bool = game.skip_rest_of_turn[holder] and holder != game.active and not stack_would_kill_leader(holder)
		if not passing_everything and (not game.auto_pass[holder] or has_play(holder)):
			# This top item will be drawn with the real decision; don't delay the later pass.
			if show_auto_passed_triggers and not game.stack.is_empty():
				_visible_triggers[int(game.stack.back()["sid"])] = true
			_presentation_sid = 0
			return
		if _hold_before_auto_resolution():
			return
		pass_once()
