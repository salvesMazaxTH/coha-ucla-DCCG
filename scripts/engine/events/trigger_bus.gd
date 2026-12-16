class_name TriggerBus
extends RefCounted
## Delivers GameEvents to the cards that react to them, in one place. The reactions are not run
## here: each one becomes a PendingTrigger in GameState's queue, resolved once the action is over.
##
## Two kinds of reaction:
##   - own trigger: {"trigger": "on_attack"} runs for the unit the event happened to (event.source);
##   - listening:   {"listen": "leader_damaged", "scope": "enemy", "zones": "any", "when": {...}}
##     runs for every card of the match that is in one of its zones and whose scope matches.
##
## "scope" is relative to the listening card: self (the event is about this card), carrier (about the unit
## wearing this equipment), ally (about its owner), enemy (about the opponent) or any (default). "zones" is a list among board, relics, hand,
## deck, graveyard, banished, or "any" (default: ["board"]). The extra zone "sanctuary" (never part of "any")
## is where the Encarnação waits before being cast: it has no card there, so its listening effects run
## at once instead of being queued, and can only do things that need no target (modify_cost).

const ShieldCounterEffectScript = preload("res://scripts/engine/effects/optional_shield_counter_effect.gd")

const ZONES := ["board", "relics", "enchantments", "hand", "deck", "graveyard", "banished", "exile"]
const SANCTUARY := "sanctuary"
## The zone of an equipment while a unit wears it: the card is in no list of the player, it hangs from its unit.
const EQUIPPED := "equipped"

var game: GameState
var _last_conditional_event := {} ## card uid -> the last event that spent one of its conditional uses
var _last_event_answered_by_card_id := {} ## card id -> the last event a copy answered (effects with "one_copy_per_event")

func _init(game_state: GameState) -> void:
	game = game_state

func emit(event: GameEvent) -> void:
	if game._chain_stopped():
		return
	if event.source != null and (event.trigger.begins_with("on_") or event.trigger == "before_attack"):
		_fire_own_effects(event)
	if event.trigger in GameEvent.LISTENABLE:
		_broadcast(event)

## The unit's own effects for this trigger (once_per_turn / not_in_combat respected).
func _fire_own_effects(event: GameEvent) -> void:
	var card := event.source
	var effects: Array = []
	var all_effects: Array = card.data().get("effects", [])
	var times_fired := _count_staged_trigger(card, all_effects, event.trigger)
	var context: EffectContext = null
	for i in all_effects.size():
		var e: Dictionary = all_effects[i]
		if e.get("trigger", "") != event.trigger:
			continue
		var crew_tribe := String(e.get("per_other_tribe_combat_hit", ""))
		if e.get("action") == "put_artifact" and not crew_tribe.is_empty() \
				and PutArtifactEffect.combat_hit_count(game, card.owner, card.uid, crew_tribe) == 0:
			continue
		if e.get("trigger", "") == event.trigger and e.has("nth") and int(e["nth"]) != times_fired:
			continue # a staged effect (Vørn Ω): this is not the occurrence it belongs to
		if e.get("trigger", "") == event.trigger and e.get("not_token", false) and event.data.get("dying_is_token", false):
			continue # the ally that died was a ficha
		if e.get("trigger", "") == event.trigger and e.has("dying_sacrificed") and bool(e["dying_sacrificed"]) != event.data.get("dying_was_sacrificed", false):
			continue # an Aliado Morre effect that only listens to a sacrifice (true) or only to any other death (false): Inspetora Orna Lutuosa
		if e.get("trigger", "") == event.trigger and e.has("dying_card") and e["dying_card"] != event.data.get("dying_card_id", ""):
			continue # an Aliado Morre effect that only listens to one card dying (Luto: Myrra)
		if e.get("trigger", "") == event.trigger and game.combat_damage and e.get("not_in_combat", false):
			continue
		if e.get("trigger", "") == event.trigger and e.get("only_from_spell", false) and not event.data.get("from_spell", false):
			continue # an Ao Sofrer Dano / Ao Sobreviver a Dano effect that only reacts to damage dealt by a spell (Tyren)
		if e.get("trigger", "") == event.trigger and e.get("hit_at_least_armor", false) and not event.data.get("hit_reached_armor", true):
			continue # an Ao Sofrer Dano / Ao Sobreviver a Dano effect that a hit weaker than the unit's Armadura can't trigger (Tharox)
		if e.get("trigger", "") == event.trigger and e.has("min_hit_damage") and int(event.data.get("hit_damage", 0)) < int(e["min_hit_damage"]):
			continue # an Ao Atingir o Líder effect that a lighter hit can't trigger (Barão Estrondoso)
		if e.get("trigger", "") == event.trigger and e.get("only_if_target_dies", false) and not event.data.get("target_died", false):
			continue # an Ao Causar Dano de Combate effect that only reacts when the hit destroyed the unit (Gorvakharr)
		if e.get("trigger", "") == event.trigger and e.get("own_turn_only", false) and game.active != card.owner:
			continue # an "own turn only" effect during the opponent's turn
		if effects.is_empty() and _is_public_turn_check(e.get("if")):
			# This is a check on what already happened when the trigger was offered,
			# not a condition a preceding effect of this own-trigger run can satisfy.
			if context == null:
				context = _own_context(event)
			if not ConditionRegistry.parse(e["if"]).check(context):
				continue
		if e.get("trigger", "") == event.trigger and e.get("once_per_turn", false):
			if card.used_turn.get(i, -1) == game.turn:
				continue # "once per turn" effect already used this turn
			card.used_turn[i] = game.turn
		if e.get("trigger", "") == event.trigger and e.get("once_per_zone", false):
			if card.zone_used_effects.has(i):
				continue # "once per zone" effect already used since the card entered this zone
			card.zone_used_effects[i] = true
		if e.get("trigger", "") == event.trigger and e.has("max_per_turn") and not _spend_capped_use(card, i, int(e["max_per_turn"])):
			continue # a capped effect that already fired its N times this turn (Tesoureira Troco-Certo)
		if e.has("max_per_zone"):
			var zone_key := card.card_id + ":" + str(i)
			var used := int(card.zone_capped_uses.get(zone_key, 0))
			if used >= int(e["max_per_zone"]):
				continue
			card.zone_capped_uses[zone_key] = used + 1
		effects.append(e)
	if effects.is_empty():
		return
	if context == null:
		context = _own_context(event)
	game.queue_trigger(PendingTrigger.new(card, effects, context, event.trigger))
	var wear := 0
	for e: Dictionary in effects:
		wear += int(e.get("durability_cost", 0))
	if wear > 0:
		game.lose_durability(card, wear)

func _own_context(event: GameEvent) -> EffectContext:
	var context := EffectContext.new(game, event.source.owner, event.trigger)
	context.self_uid = event.source.uid
	context.other_uid = event.other_uid
	context.event = event
	return context


## Only checks of recorded turn history are safe to reject here. A condition on private
## contents, current targets, or an earlier effect belongs to resolution as before.
static func _is_public_turn_check(value: Variant) -> bool:
	if value is String:
		return value in ["cast_spell_this_turn", "played_card_this_turn", "played_two",
			"struck_enemy_leader_this_turn", "armor_spent_last_turn"]
	if not value is Dictionary:
		return false
	if value.has("compare"):
		return value["compare"] is Dictionary and value["compare"].get("stat", "") == "milled_this_turn"
	if value.has("not"):
		return _is_public_turn_check(value["not"])
	for op in ["all", "any"]:
		if value.has(op) and value[op] is Array:
			return not value[op].is_empty() and value[op].all(_is_public_turn_check)
	return false


## Own-trigger effects with "max_per_turn": N fire at most N times a turn. Takes one use of effect `index` and
## says whether there was one left.
func _spend_capped_use(card: Card, index: int, limit: int) -> bool:
	var uses: Array = card.capped_uses.get(index, [-1, 0])
	if int(uses[0]) != game.turn:
		uses = [game.turn, 0]
	if int(uses[1]) >= limit:
		return false
	uses[1] = int(uses[1]) + 1
	card.capped_uses[index] = uses
	return true

## Staged effects ("nth": 2 = only on the 2nd time this instance fires that trigger, counted across turns).
## Counts this occurrence when the card has any "nth" effect for the trigger and returns the new total
## (0 when the card has none, so ordinary cards keep no counter).
func _count_staged_trigger(card: Card, all_effects: Array, trigger: String) -> int:
	for e: Dictionary in all_effects:
		if e.get("trigger", "") == trigger and e.has("nth"):
			card.trigger_counts[trigger] = int(card.trigger_counts.get(trigger, 0)) + 1
			return int(card.trigger_counts[trigger])
	return 0

## Offers the event to every card that listens to it: active player first, then the other.
func _broadcast(event: GameEvent) -> void:
	var key := Effect.LISTEN_PREFIX + event.trigger
	# This stream includes regeneration and is for the healed player's enchantments.
	# The separate unit_healed stream retains the established semantics for all other listeners.
	if event.trigger == "unit_life_restored":
		for charm: Card in game.players[event.player]["enchantments"].duplicate():
			for effect: Effect in CardDB.def(charm.card_id).listeners():
				if effect.trigger == key and effect.listens_in("enchantments"):
					_offer(charm, effect, event)
		return
	for player_index in [game.active, game.opponent(game.active)]:
		for zone in ZONES:
			for card: Card in game.players[player_index][zone].duplicate():
				if card.is_silenced():
					continue # a Silenciada unit hears nothing (the listeners come from the catalog, not from data())
				for effect: Effect in CardDB.def(card.card_id).listeners():
					if effect.trigger == key and effect.listens_in(zone):
						_offer(card, effect, event)
		_offer_worn_equipment(player_index, key, event)
		_offer_in_sanctuary(player_index, key, event)

## The equipment worn by a player's units hears the event too (zone "equipped").
func _offer_worn_equipment(p: int, key: String, event: GameEvent) -> void:
	for unit: Card in game.players[p]["board"].duplicate():
		for equipment in unit.equipped_cards.duplicate():
			for effect: Effect in CardDB.def(equipment.card_id).listeners():
				if effect.trigger == key and effect.listens_in(EQUIPPED):
					_offer(equipment, effect, event)

## The Encarnação still waiting in the Santuário hears the event too (see SANCTUARY).
func _offer_in_sanctuary(p: int, key: String, event: GameEvent) -> void:
	var incarnation: Dictionary = game.players[p]["incarnation"]
	if not incarnation["in_zone"]:
		return
	for effect: Effect in CardDB.def(incarnation["card_id"]).listeners():
		if effect.trigger != key or not effect.listens_in(SANCTUARY):
			continue
		if effect.scope == "self" or (effect.scope in ["ally", "other_ally"] and event.player != p) \
				or (effect.scope == "enemy" and event.player == p) or not _when_matches(effect.when, event):
			continue
		if event.amount < effect.min_amount:
			continue
		if effect.own_turn_only and game.active != p:
			continue
		var context := EffectContext.new(game, p, effect.trigger)
		context.event = event
		context.listening_card_id = incarnation["card_id"]
		if effect.condition != null and not effect.condition.check(context):
			continue
		if effect.one_copy_per_event:
			if _last_event_answered_by_card_id.get(incarnation["card_id"]) == event:
				continue # a copy of this card in another zone already reacted to this very event
			_last_event_answered_by_card_id[incarnation["card_id"]] = event
		effect.apply(context, 0)

func _offer(card: Card, effect: Effect, event: GameEvent) -> void:
	if not _scope_matches(effect.scope, card, event) or not _when_matches(effect.when, event):
		return
	if event.amount < effect.min_amount:
		return # e.g. "heals the Leader by at least 2"
	if effect.own_turn_only and game.active != card.owner:
		return # only works during its owner's turn
	if game._chain_stopped():
		return
	var context := EffectContext.new(game, card.owner, effect.trigger)
	context.self_uid = card.uid
	context.other_uid = event.other_uid
	context.event = event
	context.listening_card_id = card.card_id
	context.conditional_use = _conditional_use_number(card, event)
	# intervening-if: checked now, and again by _run_effects right before the effect applies
	if effect.condition != null and not effect.condition.check(context):
		return
	if effect.action == "offer_shield_counter" and not ShieldCounterEffectScript.can_offer(game, card, event):
		return
	if effect.one_copy_per_event:
		if _last_event_answered_by_card_id.get(card.card_id) == event:
			return # an older copy of this card already reacted to this very event
		_last_event_answered_by_card_id[card.card_id] = event
	if effect.once_per_turn:
		var index := CardDB.def(card.card_id).effects().find(effect)
		if card.used_turn.get(index, -1) == game.turn:
			return
		# Optional payments spend their use only if the player accepts the offer.
		if effect.action not in ["offer_event_drain", "offer_shield_counter"]:
			card.used_turn[index] = game.turn
	if effect.once_per_zone:
		var zone_index := CardDB.def(card.card_id).effects().find(effect)
		if card.zone_used_effects.has(zone_index):
			return
		card.zone_used_effects[zone_index] = true
	if not _spend_conditional_use(card, event):
		return # the card already used all of its "conditional_uses_per_turn" this turn
	if effect.every_n_events > 1 and not _is_nth_event(card, effect):
		return # an "every_n_events" effect: this event only moved its count forward
	var pending := PendingTrigger.new(card, [effect], context, effect.trigger)
	if effect.action == "modify_cost" or card.zone in ["hand", "deck"] \
			or (effect.action == "lasting_growth" and card.zone != "board") \
			or (effect.action == "revive_self_delayed" and effect.listen == "card_moved"):
		game._run_effects(context, [effect]) # private growth and delayed scheduling need no stack item
	elif effect.immediate:
		pending.resolve(game)
	else:
		game.queue_trigger(pending)
	# the Durability goes after the effect is queued (or done), so the last use still resolves its effect
	if effect.durability_cost > 0:
		if effect.durability_after_attack:
			game.combat_system().wear_after_attack.append({"card": card, "effect": effect})
		else:
			pay_durability(card, effect)

## Counts one more event for an "every_n_events" effect and says whether this was the Nth (the count then starts over).
## The count lives on the card, under the effect's position in the card's effect list.
func _is_nth_event(card: Card, effect: Effect) -> bool:
	var key := "every_" + str(CardDB.def(card.card_id).effects().find(effect))
	var count := int(card.trigger_counts.get(key, 0)) + 1
	if effect.listen == "unit_speed_gained":
		# Presentation only: preserve each charge even if several grants resolve in one batch.
		var discharged := count >= effect.every_n_events
		game.emit_event({"type": "impulse_progress", "uid": card.uid, "count": 0 if discharged else count, "discharge": discharged})
	if count >= effect.every_n_events:
		card.trigger_counts.erase(key)
		return true
	card.trigger_counts[key] = count
	return false

## Charges the Durability a listening effect costs for one firing (see Effect.durability_cost and durability_every_uses).
func pay_durability(card: Card, effect: Effect) -> void:
	card.durability_uses += 1
	if card.durability_uses < effect.durability_every_uses:
		return # this firing is still free: the wear is paid once every N firings
	card.durability_uses = 0
	game.lose_durability(card, effect.durability_cost)

## Cards with "conditional_uses_per_turn": N may trigger their Condicional (listen) effects, all of them
## together, at most N times a turn (Seymour). Own effects like On Turn Start are not counted. Takes one
## use and says whether there was one left; cards without the field always may. Several Condicional effects
## reacting to the same event (Drex: buff + heal) are one single use.
func _spend_conditional_use(card: Card, event: GameEvent) -> bool:
	var limit: int = int(card.data().get("conditional_uses_per_turn", 0))
	if limit <= 0:
		return true
	if _last_conditional_event.get(card.uid) == event:
		return true # this event already paid for its use through another effect of the same card
	if card.conditional_uses_turn != game.turn:
		card.conditional_uses_turn = game.turn
		card.conditional_uses = 0
	if card.conditional_uses >= limit:
		return false
	card.conditional_uses += 1
	_last_conditional_event[card.uid] = event
	return true

## Which use of the turn this event is for a card with "conditional_uses_per_turn" (1 = first), without spending
## it: the number a {"conditional_use": N} condition compares against. 0 for cards without the field. An event
## that already paid for its use (through another effect of the same card) keeps that use's number.
func _conditional_use_number(card: Card, event: GameEvent) -> int:
	if int(card.data().get("conditional_uses_per_turn", 0)) <= 0:
		return 0
	var uses_this_turn := card.conditional_uses if card.conditional_uses_turn == game.turn else 0
	if _last_conditional_event.get(card.uid) == event:
		return uses_this_turn # the use was already counted for this very event
	return uses_this_turn + 1

func _scope_matches(scope: String, card: Card, event: GameEvent) -> bool:
	match scope:
		"self": return event.source == card
		"carrier": return event.source != null and event.source == game.equipment_carrier(card)
		"ally": return event.player == card.owner
		"other_ally": return event.player == card.owner and event.source != card ## an ally, but not this very card
		"other_ally_healer": # Healing targets and healing sources need not be the same card.
			var healer_uid := int(event.data.get("healer_uid", 0))
			return event.player == card.owner and healer_uid > 0 and healer_uid != card.uid \
				and int(event.data.get("healer_owner", -1)) == card.owner
		"enemy_destroyed_by_you":
			return event.player != card.owner and int(event.data.get("destroyer_player", -1)) == card.owner \
				and card.zone == "board" and game.hp_left(card) > 0
		"enemy": return event.player != card.owner
	return true

## Match event facts and optionally the source card's printed properties via CardFilter.
func _when_matches(when: Dictionary, event: GameEvent) -> bool:
	for key in when:
		if key == "source_filter":
			var filter: Variant = when[key]
			if not filter is Dictionary or event.source == null or not CardFilter.matches_instance(event.source, filter):
				return false
			continue
		if event.data.get(key) != when[key]:
			return false
	return true
