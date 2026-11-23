class_name StackSystem
extends RefCounted
## The stack and the priority windows: pushing spells/abilities, resolving them newest-first,
## countering, equipment, and the auto-pass that skips windows nobody can use.

var game: GameState
var _choice_resolution: Dictionary = {}

func _init(game_state: GameState) -> void:
	game = game_state

## Equipping, an Ao Entrar, a Bloqueio and abilities flagged "uncounterable" can be responded to but never countered.
func is_uncounterable(it: Dictionary) -> bool:
	if it["kind"] == "enter_trigger" or it["kind"] == "block":
		return true
	if it["kind"] == "ability":
		return CardDB.leader(game.players[it["player"]]["leader_id"])["ability"].get("uncounterable", false)
	return it["kind"] == "card" and CardDB.is_equipment(CardDB.card(it["card_id"]))

func stack_item(sid: int) -> Dictionary:
	for it in game.stack:
		if it["sid"] == sid:
			return it
	return {}

## Momentum cost of a spell/ability on the stack.
func stack_cost(item: Dictionary) -> int:
	if item["kind"] == "enter_trigger":
		return 0 # the unit's cost was paid when it was played
	if item["kind"] == "block":
		return int(item["cost"])
	if item["kind"] == "ability":
		return int(CardDB.leader(game.players[item["player"]]["leader_id"])["ability"]["cost"])
	if item["kind"] == "unit_ability":
		return int(CardDB.card(item["card_id"])["activated"]["cost"])
	if item["kind"] == "artifact_equip":
		return int(CardDB.card(item["card_id"])["equip_from_field"]["cost"])
	return int(CardDB.card(item["card_id"]).get("cost", 0)) + (GameState.REQUIEM_EXTRA_COST if item.get("requiem", false) else 0)

## True when the stack item's chosen target(s) include a unit or the Leader of the player who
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
			unit = game.find_relic(chosen)
		if unit != null and unit.owner == defender:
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
	for item_effect in item_effects:
		if ["destroy", "banish"].has(item_effect.get("action", "")):
			return true
	return false

## True when the stack item is an ability (a Leader's, a unit's Ao Ativar or an artifact's), not a spell
## ("only_if_ability" counters, Contracorrente).
func item_is_ability(item: Dictionary) -> bool:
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

## Extra Momentum a counter (action "counter") must pay to hit stack item `sid`:
## 0 up to max_cost, kicker_cost up to kicker_max_cost, -1 when out of reach.
func counter_extra(cd: Dictionary, sid: int) -> int:
	var it := stack_item(sid)
	if it.is_empty():
		return -1
	for e in cd["effects"]:
		if e.get("action", "") != "counter":
			continue
		if e.get("only_if_targets_ally", false) and not targets_countering_side(it):
			return -1
		if e.get("only_if_destroys", false) and not item_destroys_units(it):
			return -1
		if e.get("only_if_ability", false) and not item_is_ability(it):
			return -1
		if e.get("only_if_area", false) and not item_is_area_effect(it):
			return -1
		if e.get("only_if_spell", false) and not item_is_spell(it):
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
	game.priority = game.opponent(p)
	game.emit_event({"type": "stack_push", "item": item.duplicate()})

## A Bola de Neve cast by a unit (Wanessa Tempesfrost's Ao Atacar): a card item with no real card behind
## it. "virtual" = it never goes to a hand or graveyard; "forced_target" = it keeps its target even when
## a Bola from the hand couldn't aim there (the enemy Leader, an exhausted unit); "source_uid" = the unit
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
	if item["kind"] == "subito" or item["kind"] == "block":
		return [] # a Súbito summon / a Bloqueio has no effect of its own (see resolve_stack)
	if game.preview_blank_uid != 0 and item["kind"] == "card" and int(item["uid"]) == game.preview_blank_uid:
		return [] # AI preview: this cast is the "nothing happens" version (see GameState.preview_copy)
	return CardDB.card(item["card_id"])["effects"]

## Resolves only the top item. If lower items remain, priority reopens before the next one resolves.
func resolve_stack() -> void:
	game.stack_passed = false
	var lower_stack_sids: Dictionary = {}
	if not game.stack.is_empty() and game.phase in ["main", "combat"]:
		var item: Dictionary = game.stack.pop_back()
		for pending_item in game.stack:
			lower_stack_sids[int(pending_item["sid"])] = true
		var p: int = item["player"]
		if item["kind"] == "block":
			_resolve_block(item)
			_finish_resolution_priority(lower_stack_sids)
			return
		var effects := effects_of(item)
		# For equipment: the unit's stats before the buff, to work out what the equipment gave it
		var stats_before_equip := {}
		var equip_target := game.find_unit(int(item.get("target", 0)))
		if item["kind"] == "card" and CardDB.is_equipment(CardDB.card(item["card_id"])) and equip_target != null:
			stats_before_equip = unit_stats(equip_target)
		var is_enter: bool = item["kind"] == "enter_trigger"
		# an Ao Entrar never fizzles: a target that left is simply skipped by the effect itself
		var spec := "" if is_enter else game.target_spec(effects)
		var gone := spec != "" and not game.valid_targets(p, spec).has(int(item["target"]))
		if item["kind"] == "artifact_equip" and game.find_relic(int(item["uid"])) == null:
			gone = true # the source artifact must still be free-standing when Equipar resolves
		if item.get("forced_target", false):
			gone = int(item["target"]) > 0 and game.find_unit(int(item["target"])) == null # only a unit that left the board is lost
		if gone and item["kind"] == "card" and CardDB.card(item["card_id"]).get("same_target_ok", false) and game.valid_targets(p, spec).has(int(item.get("target2", 0))):
			gone = false # twin bolts: the other target is still there, only this bolt is lost
		if gone:
			game.emit_event({"type": "fizzle", "sid": item["sid"], "player": p, "card_id": item["card_id"], "kind": item["kind"], "target": item.get("target", 0), "target2": item.get("target2", 0)})
		else:
			game.emit_event({"type": "resolve", "sid": item["sid"], "player": p, "card_id": item["card_id"], "kind": item["kind"], "uid": int(item.get("uid", 0)), "target": item.get("target", 0), "target2": item.get("target2", 0)})
			if is_enter:
				var entering := game.find_unit(int(item["uid"]))
				if entering != null:
					game._announce(entering, effects, "on_enter")
				game.run_enter_effects(game._enter_context(p, int(item["uid"]), int(item["target"]), int(item.get("target2", 0))), effects)
			else:
				var resolve_context := EffectContext.new(game, p, "on_play" if item["kind"] == "card" else "")
				resolve_context.source_card_id = String(item.get("card_id", "")) if item["kind"] == "card" else ""
				resolve_context.is_leader_ability = item["kind"] == "ability"
				resolve_context.chosen_target = int(item["target"])
				resolve_context.forced_target = item.get("forced_target", false)
				resolve_context.second_target = int(item.get("target2", 0))
				resolve_context.paid_armor = int(item.get("armor_paid", 0))
				resolve_context.self_uid =int(item["uid"]) if item["kind"] in ["unit_ability", "artifact_equip"] else 0
				game._spell_resolving = item["kind"] == "card" and CardDB.card(item["card_id"]).get("type", "") == "spell"
				game._run_effects(resolve_context, effects)
				game._spell_resolving = false
		if game.phase == "effect_choice":
			_choice_resolution = {"item": item, "spec": spec, "gone": gone, "stats": stats_before_equip, "lower": lower_stack_sids}
			return
		_complete_resolved_item(item, spec, gone, stats_before_equip)
	_finish_resolution_priority(lower_stack_sids)

## A Bloqueio resolves: the blocker takes the blow instead. If the blocker or the attack is gone, it fizzles.
func _resolve_block(item: Dictionary) -> void:
	var redirected: bool = game.combat_system().redirect_attack_to_blocker(int(item["uid"]), int(item["attacker"]))
	var event_type := "resolve" if redirected else "fizzle"
	game.emit_event({"type": event_type, "sid": item["sid"], "player": item["player"], "card_id": item["card_id"], "kind": "block", "uid": int(item["uid"]), "target": item.get("target", 0), "target2": 0})
	game.check_state()

func resume_choice_resolution() -> void:
	if _choice_resolution.is_empty():
		return
	var waiting := _choice_resolution
	_choice_resolution = {}
	_complete_resolved_item(waiting["item"], waiting["spec"], waiting["gone"], waiting["stats"])
	_finish_resolution_priority(waiting["lower"])

func _complete_resolved_item(item: Dictionary, spec: String, gone: bool, stats_before_equip: Dictionary) -> void:
	var p: int = item["player"]
	if item.get("virtual", false):
		pass # cast by a unit: there is no card to send anywhere
	elif item["kind"] == "card":
		var holder := game.find_unit(int(item["target"]))
		var played := take_stack_card(item)
		if CardDB.is_equipment(CardDB.card(item["card_id"])) and holder != null and spec != "" and game.valid_targets(p, spec).has(int(item["target"])):
			var granted := stat_gain_since(holder, stats_before_equip)
			# The equipment row owns these changes; they must not survive as permanent unit modifiers.
			for source_entry in granted["stat_sources"]:
				holder.stat_sources.erase(source_entry)
			granted.erase("stat_sources")
			attach(holder, played, granted)
		elif CardDB.is_relic(CardDB.card(item["card_id"])) and not gone:
			game._place_relic(p, played)
		elif item.get("requiem", false) or played.banish_after_cast:
			game._banish_requiem(played)
		else:
			game.players[p]["graveyard"].append(played)
			game._move(played, "graveyard")
		var resolved_data := CardDB.card(item["card_id"])
		if not gone and resolved_data.get("type", "") == "spell":
			game._announce_spell_resolved(p, played, resolved_data)
	elif item["kind"] == "subito":
		_resolve_subito(item)
	_queue_spell_echo(item, gone)
	game.check_state()

## echo_next_spell (Mali Magarc's Dragão Primordial): a spell cast while the echo was armed (play_card stamps
## "echo_source" on its stack item) is cast again right after it resolves, aimed at the same target(s). The echo is a
## virtual item (no card behind it, so it never reaches the graveyard) and it carries no "echo_source" (no loop).
## It DOES count as a cast for the spell_cast listeners (Mali Primordial's own +1 Ataque / Escudo Mágico counter, Pipoca
## Arcana), announced through a throwaway Card because the event needs one. The opponent can respond to it, and it fizzles by itself
## if a target is gone. A countered original never gets here, so it leaves no echo behind.
func _queue_spell_echo(item: Dictionary, gone: bool) -> void:
	var echo_source := int(item.get("echo_source", 0))
	if echo_source == 0 or gone or item.get("virtual", false) or item["kind"] != "card":
		return
	var echo_uid := game._uid()
	var source_uid := echo_source if echo_source > 0 else 0
	game.emit_event({"type": "play", "player": item["player"], "uid": echo_uid, "card_id": item["card_id"], "source_uid": source_uid, "target": item["target"]})
	game._announce_spell_cast(int(item["player"]), Card.new(echo_uid, item["card_id"], int(item["player"]), "stack"), CardDB.card(item["card_id"]))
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
		if game.entering_queue.is_empty(): # units that just entered resolve their Ao Entrar before the attack goes on
			game.combat_system().finish_pending_attack() # the attack that cast it deals damage now (or the defender may react again)
		if game.phase in ["main", "combat"] and game.stack.is_empty():
			game.summon_window = false
			if not game.combat_system().is_reacting(game.priority):
				game.priority = window_owner()

## A Súbito summon resolves: the unit enters at the chosen slot (its Ao Entrar fires as usual).
## If the board filled up while it waited on the stack, the card goes to the graveyard instead.
func _resolve_subito(item: Dictionary) -> void:
	var p: int = item["player"]
	var unit := take_stack_card(item)
	if game.has_free_slot(p):
		game._summon(p, unit, false, 0, {}, false, int(item.get("slot", -1)))
	else:
		game.players[p]["graveyard"].append(unit)
		game._move(unit, "graveyard")

## The Card a "card" stack item stands for (a fresh one if it was never played from a hand).
func take_stack_card(item: Dictionary) -> Card:
	var uid := int(item["uid"])
	if game._stack_cards.has(uid):
		var c: Card = game._stack_cards[uid]
		game._stack_cards.erase(uid)
		return c
	return Card.new(uid, item["card_id"], int(item["player"]), "stack")

## Equipment stays on the board under its unit. A unit normally holds only one (see Card.equipment_capacity):
## equipping a full unit sends its oldest equipment back to its owner's hand (not to the graveyard),
## and the unit loses what that equipment had given it. `granted` is what the new one gave.
func attach(holder: Card, eq: Card, granted: Dictionary = {}) -> void:
	while not holder.has_equipment_room():
		return_equipment_to_hand(holder, holder.equipped_cards[0])
	eq.worn_grant = granted
	holder.equipped_cards.append(eq)
	game._move(eq, "equipped")
	game.emit_event({"type": "attach", "uid": holder.uid, "equip_uid": eq.uid, "card_id": eq.card_id})

## The stats an equipment's buff can change, as they are right now.
func unit_stats(unit: Card) -> Dictionary:
	return {
		"atk": unit.atk, "hp": unit.hp, "armor": unit.armor, "critico": unit.critico,
		"rapidez": unit.rapidez, "cap_atk_gain": unit.cap_atk_gain,
		"keywords": unit.keywords.duplicate(), "shield": unit.shield,
		"magic_shield": unit.magic_shield, "supreme_shield": unit.supreme_shield,
		"stat_sources": unit.stat_sources.duplicate(true),
	}

## What the unit gained since `before` (a unit_stats snapshot). Keywords the unit already had are not
## counted. New stat-source notes are returned separately so equipment can own and remove those changes too.
func stat_gain_since(unit: Card, before: Dictionary) -> Dictionary:
	if before.is_empty():
		return {}
	var gained_keywords: Array = []
	for keyword in unit.keywords:
		if not before["keywords"].has(keyword):
			gained_keywords.append(keyword)
	var unmatched_sources: Array = before["stat_sources"].duplicate(true)
	var gained_sources: Array = []
	for source_entry in unit.stat_sources:
		var previous_index := unmatched_sources.find(source_entry)
		if previous_index >= 0:
			unmatched_sources.remove_at(previous_index)
		else:
			gained_sources.append(source_entry.duplicate(true))
	return {
		"atk": unit.atk - before["atk"], "hp": unit.hp - before["hp"], "armor": unit.armor - before["armor"],
		"critico": maxi(0, unit.critico - before["critico"]), "rapidez": maxi(0, unit.rapidez - before["rapidez"]),
		"cap_atk_gain": maxi(0, unit.cap_atk_gain - before["cap_atk_gain"]),
		"keywords": gained_keywords, "shield": unit.shield and not before["shield"],
		"magic_shield": unit.magic_shield and not before["magic_shield"],
		"supreme_shield": unit.supreme_shield and not before["supreme_shield"],
		"stat_sources": gained_sources,
	}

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

## Gives one of the unit's equipment back to its owner's hand, to be played again (all of them when `only` is null).
func return_equipment_to_hand(c: Card, only: Card = null) -> void:
	var leaving := _equipment_leaving(c, only)
	for old_equipment in leaving:
		if not c.equipped_cards.has(old_equipment):
			continue
		c.equipped_cards.erase(old_equipment)
		remove_equipment_bonus(c, old_equipment)
		game.players[c.owner]["hand"].append(old_equipment)
		game._move(old_equipment, "hand")
		game.emit_event({"type": "equipment_returned", "uid": c.uid, "equip_uid": old_equipment.uid, "card_id": old_equipment.card_id})

## Sends one of the unit's equipment to its owner's graveyard (all of them when `only` is null). `unit_died` is true
## only when the unit died (not on a bounce or a banish): the equipment's card_moved event carries it so Mala Sem Alça can tell.
func release_equipment(c: Card, unit_died := false, only: Card = null) -> void:
	var leaving := _equipment_leaving(c, only)
	for eq in leaving:
		if not c.equipped_cards.has(eq):
			continue
		c.equipped_cards.erase(eq)
		game.players[c.owner]["graveyard"].append(eq)
		game._move(eq, "graveyard", {"unit_died": unit_died})
		game.emit_event({"type": "equipment_break", "uid": c.uid, "equip_uid": eq.uid, "card_id": eq.card_id})

## Removes stack item `sid` without resolving it; a countered card goes to the graveyard.
func counter(p: int, sid: int) -> void:
	var it := stack_item(sid)
	if it.is_empty() or is_uncounterable(it):
		return
	game.stack.erase(it)
	if it.get("virtual", false):
		pass # a countered unit-cast Bola just disappears
	elif it["kind"] in ["card", "subito"]:
		var countered := take_stack_card(it)
		if it.get("requiem", false) or countered.banish_after_cast:
			game._banish_requiem(countered)
		else:
			game.players[it["player"]]["graveyard"].append(countered)
			game._move(countered, "graveyard")
	game.emit_event({"type": "countered", "sid": sid, "player": it["player"], "by": p, "card_id": it["card_id"], "kind": it["kind"], "target": it.get("target", 0), "target2": it.get("target2", 0)})

## Who holds priority when a window opens or the stack empties: always the active player
## (in the pre-combat window the attacker acts first, then the defender).
func window_owner() -> int:
	return game.active

func open_window(w: String) -> void:
	game.window = w
	game.priority = window_owner()
	game.emit_event({"type": "window", "window": w, "player": game.priority})

func pass_once() -> void:
	if not game.stack.is_empty():
		if game.self_response_enabled and not game.stack_passed:
			# first pass of the round: the other player may respond (or stack more) before it resolves
			game.stack_passed = true
			game.priority = game.opponent(game.priority)
		else:
			resolve_stack() # both passed in a row: resolve the top item, then reopen priority if needed
		return
	if game.summon_window:
		game.summon_window = false
		game.priority = game.active
		return
	if game.combat_system().is_reacting(game.priority):
		game.combat_system().pass_reaction() # the defender lets the declared attack land
		return
	match game.window:
		"pre_combat":
			if game.priority == game.active:
				game.priority = game.opponent(game.active) # attacker passed: the defender may still act
			else:
				game.combat_system().start_attacks() # both passed in a row with an empty stack
		"attacks":
			game.combat_system().end_combat() # passing during the attacks = ENCERRAR COMBATE

## After a unit enters from hand/Santuário in the main phase, the opponent may respond.
func open_summon_window(p: int) -> void:
	if game.phase in ["search", "enter_target", "enter_tapped", "effect_choice"] and p == game.active:
		game._summon_pending = true
		return
	if game.phase == "main" and game.stack.is_empty() and p == game.active:
		game.summon_window = true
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
	if game._summon_pending and game.phase == "main":
		game._summon_pending = false
		open_summon_window(game.active)

## Can p do anything right now besides passing?
func has_play(p: int) -> bool:
	if game.combat_system().can_block_now(p):
		return true
	for c in game.players[p]["hand"]:
		if game.can_play(p, c.uid):
			return true
	for c in game.players[p]["board"] + game.players[p]["relics"]:
		if game.can_activate(p, c.uid):
			return true
	for c in game.players[p]["graveyard"]:
		if game.is_requiem(c) and game.can_play(p, c.uid):
			return true
	return game.can_use_ability(p)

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
	var settle_limit := maxi(64, game.stack.size() * 2 + 16)
	var guard := 0
	while guard < settle_limit:
		guard += 1
		if game.phase not in ["main", "combat"]:
			return
		if not game.pending_tap.is_empty() and game.ask_enter_tapped():
			return # a Provocação just entered: its controller chooses tapped or not first
		if game.start_queued_enter():
			continue # a unit that entered by an effect: its Ao Entrar asks a target or goes on the stack
		if game.stack.is_empty():
			game.stack_passed = false
			game.combat_system().finish_pending_attack()
			if game.phase not in ["main", "combat"]:
				return
		if game.stack.is_empty() and game.phase == "main" and not game.summon_window:
			game.priority = game.active
			return
		if game.phase == "combat" and game.window == "attacks" and game.stack.is_empty() and not game.combat_system().is_reacting(game.priority):
			return # the attacker declares attacks (or ends combat) by hand; never auto-pass here
		var holder: int = game.priority
		# "PASSAR TUDO" only covers answering the opponent's moves, never the player's own turn,
		# and it still stops to ask when the opponent's move on the stack would kill the holder's Leader
		var passing_everything: bool = game.skip_rest_of_turn[holder] and holder != game.active and not stack_would_kill_leader(holder)
		if not passing_everything and (not game.auto_pass[holder] or has_play(holder)):
			return
		pass_once()
