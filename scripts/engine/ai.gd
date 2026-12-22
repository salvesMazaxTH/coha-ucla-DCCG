class_name SimpleAI
extends RefCounted
## Greedy AI: spends Momentum on plays, then declares attacks and blocks for the whole combat.
## Weigh face damage, possible exchanges and the blockers needed on the opponent's turn.

## Aggression knobs. The ones that change per deck (trades, rush, burn, face value) live in AIProfile.
const FREE_KILL_BONUS := 10 ## challenge score added for a kill that costs nothing; a score above it = take it at once
## face_point_value_late (AIProfile) applies with the enemy Leader at NEAR_END_HP or below, or from LATE_GAME_TURN on
const TRAMPLE_TRADE_MIN_DAMAGE := 5
const TRAMPLE_LOSS_MIN_DAMAGE := 7
const OVERLOAD_MIN_EXTRA_DAMAGE := 5
const OVERLOAD_EXTRA_BLOCKER_COST := 2
const FRENZY_CARD_ID := "frenesi_escarlate"
const FRENZY_MIN_FACE_GAIN := 4
const FRENZY_PREVIEW_TARGETS := 8
const NEAR_END_HP := 12
const LATE_GAME_TURN := 16
const LADEIRA_CARD_ID := "ladeira_abaixo_e_sem_freio"
const SNOWBALL_CARD_IDS := ["bola_de_neve", "grande_bola_de_neve"]
const SNOWBALL_COMBO_MIN_ENEMY_UNITS := 2
const PROTECTED_UNIT_MIN_ATK := 6 ## a unit with at least this Ataque and PROTECTED_UNIT_MIN_HP of total Vida is never sacrificed
const PROTECTED_UNIT_MIN_HP := 3

## The Encarnação competes with the hand (see _untaxed_incarnation_should_come_first and _incarnation_rank_against_hand).
const INCARNATION_WALL_MIN_UNITS := 4 ## an enemy board this wide may be too dangerous to cast into
const INCARNATION_WALL_STAT_LIMIT := 20 ## ...when its units' Ataque + Vida (current) add up to this much: ~5 per unit, i.e. real
## units. Four 0/2 fichas add up to 8 and never stop the cast; four 2/3 units add up to 20 and do.
const INCARNATION_RELIEF_MAX_CHAIN := 3 ## on a dangerous table, hand plays up to this long are tried on a copy
const INCARNATION_MAX_EXTRA_WASTED_MOMENTUM := 2 ## casting may waste at most this much more Momentum than the hand would
const INCARNATION_HEAVY_TAX := 3 ## from tax 3 on, a hand card of the same cost is usually stronger
const INCARNATION_RANK_FIRST := 99 ## rank of an Encarnação cast before every card of the hand


## Performs one action for player p; returns its events, or [] when there is nothing left to do.
## `held_card_ids`: cards left to a scripted pilot (see ComboPilot), never played by the AI itself.
static func step(g: GameState, p: int, held_card_ids: Array = []) -> Array:
	match g.phase:
		"mulligan":
			return g.choose_opening_hand(p, _redraw_opening_hand(g, p))
		"enter_tapped":
			var waiting_unit := g.find_unit(int(g.pending_tap[0]))
			return g.choose_enter_tapped(p, _wants_enter_tapped(g, p, waiting_unit))
		"search":
			if g.pending_search.get("sofi_vision", false):
				return g.choose_search(p, 0)
			if g.pending_search.get("scry", false):
				return _resolve_scry(g, p)
			return g.choose_search(p, _choose_search(g))
		"enter_target":
			var card_data := CardDB.card(g.pending_enter["card_id"])
			var asked_spec: String = (g.pending_enter["spec2"]
				if g.pending_enter.has("first")
				else g.pending_enter["spec"])
			# lethal first: the damage goes to the Leader when it is the road to the win, otherwise the usual pick
			var target := _lethal_enter_target(g, p, card_data, asked_spec, int(g.pending_enter["uid"]))
			if target == 0:
				target = _pick_target(g, p, asked_spec, card_data, int(g.pending_enter["uid"]))
			var events := g.choose_enter_target(p, target)
			if not events.is_empty():
				return events
			if g.pending_enter.get("required", false):
				var options := g.affordable_aims(p, g.valid_targets(p, asked_spec, int(g.pending_enter["uid"]), false, card_data["effects"]), 0, false)
				if not options.is_empty():
					return g.choose_enter_target(p, int(options[0]))
			return g.choose_enter_target(p, 0)
		"effect_choice":
			return _choose_effect_option(g, p)
		"discard":
			var hand := _hand_most_expensive_first(g, p)
			var uids_to_discard: Array = []
			for i in hand.size() - GameState.HAND_LIMIT:
				uids_to_discard.append(hand[i].uid)
			return g.discard(p, uids_to_discard)
		"combat":
			var combat := g.combat_system()
			if combat.in_attacks_window(p):
				# the attacks: one declaration, ending the combat when nothing is worth it
				var attack_events := _try_attack(g, p)
				return attack_events if not attack_events.is_empty() else g.end_combat(p)
			if combat.in_blockers_window(p):
				# the blocks: one declaration too (every block, then the confirmation)
				var block_events := _try_block(g, p)
				if not block_events.is_empty():
					return block_events
			if combat.in_damage_assignment_window(p):
				var damage_events := g.confirm_damage_assignments(p)
				if not damage_events.is_empty():
					return damage_events
			# the pre-combat window (or an answer on the stack): play a Rápido/Instantâneo if there
			# is a worthwhile one, otherwise pass
			var events := _try_play(g, p, held_card_ids)
			return events if not events.is_empty() else g.pass_priority(p)
		"main":
			if not g.stack.is_empty() or p != g.active or g.step not in ["main1", "main2"]:
				var response := _try_play(g, p, held_card_ids)
				return response if not response.is_empty() else g.pass_priority(p)
			var events := _try_play(g, p, held_card_ids)
			if not events.is_empty():
				return events
			if g.can_go_to_combat(p):
				return g.go_to_combat(p)
			return g.end_turn(p)
	return []


## Leader power that discounts one card (Sengoku, Peso dos Séculos). It has to come before the
## cheap plays, which would spend the Momentum the discount is meant to stretch.
## 1. an offer is active: the dearest matching unit of the hand is played with it;
## 2. otherwise the power is used when it unlocks a unit that is not playable at full price and that costs more
##    than anything the hand can play right now.
static func _play_with_discount_power(g: GameState, p: int, held_card_ids: Array, reserve := 0) -> Array:
	var ability: Dictionary = CardDB.leader(g.players[p]["leader_id"])["ability"]
	var discount := _discount_effect(ability)
	if discount == null:
		return []
	var offer: Dictionary = g.players[p]["play_discount"]
	if not offer.is_empty() and int(offer["until_turn"]) == g.turn:
		for card: Card in _hand_most_expensive_first(g, p):
			if g.play_discount_applies(p, card) and not held_card_ids.has(card.card_id):
				var card_events := _try_play_card(g, p, card, reserve)
				if not card_events.is_empty():
					return card_events
		return []
	if not g.can_use_ability(p) or int(g.players[p]["leader_hp"]) - g.ability_life_cost(p, ability) < MIN_LIFE_AFTER_PAYING:
		return []
	if _keeps_counter(g, p, reserve, int(ability.get("cost", 0))) and _discount_unlocks_dearer_unit(g, p, discount, held_card_ids):
		return g.use_ability(p, 0)
	return []


static func _discount_effect(ability: Dictionary) -> GrantPlayDiscountEffect:
	for effect in EffectRegistry.parse_list(ability["effects"]):
		if effect is GrantPlayDiscountEffect:
			return effect
	return null


static func _discount_unlocks_dearer_unit(g: GameState, p: int, discount: GrantPlayDiscountEffect, held_card_ids: Array) -> bool:
	var best_playable_cost := -1
	var playable_without_offer: Array = []
	for card: Card in g.players[p]["hand"]:
		if not held_card_ids.has(card.card_id) and g.entry_interdiction_index(p, card.card_id) < 0 and g.can_play(p, card.uid):
			playable_without_offer.append(card.uid)
			best_playable_cost = maxi(best_playable_cost, _base_cost(card))
	var previous_offer: Dictionary = g.players[p]["play_discount"]
	g.players[p]["play_discount"] = discount.offer(g.turn)
	var best_unlocked_cost := -1
	for card: Card in g.players[p]["hand"]:
		if (
			held_card_ids.has(card.card_id) or playable_without_offer.has(card.uid) or CardDB.card(card.card_id)["type"] != "unit"
			or g.entry_interdiction_index(p, card.card_id) >= 0
			or not g.play_discount_applies(p, card) or not g.can_play(p, card.uid) or not g.has_free_slot(p)
		):
			continue
		best_unlocked_cost = maxi(best_unlocked_cost, _base_cost(card))
	g.players[p]["play_discount"] = previous_offer
	return best_unlocked_cost > best_playable_cost


# Uses the public board only: don't let the AI read a hidden hand or deck.
static func _predict_opening_event(g: GameState, p: int) -> int:
	var defenders: Array = g.players[p]["board"]
	var sees_attacker := false
	for attacker: Card in g.players[g.active]["board"]:
		if attacker.is_stunned() or attacker.is_frozen() or g.strike_power_of(attacker) <= 0:
			continue
		sees_attacker = true
		for defender: Card in defenders:
			if g.strike_power_of(attacker) >= g.hp_left(defender) or g.strike_power_of(defender) >= g.hp_left(attacker):
				return 0
	return 1 if sees_attacker else 2


static func _choose_effect_option(g: GameState, p: int) -> Array:
	if g.pending_effect_choice.get("sofi_forecast", false):
		return g.choose_effect_option(p, _predict_opening_event(g, p))
	var options: Array = g.pending_effect_choice.get("options", [])
	if options.any(func(o): return o.has("payment_zone")):
		var target := g.find_unit(g._effect_choice_context.chosen_target)
		if target == null or target.owner == p or target.has_kw("indestrutivel") or target.supreme_shield or target.magic_shield:
			for index in options.size():
				if options[index].get("skip", false):
					return g.choose_effect_option(p, index)
		for index in options.size(): # the offered graveyard mode comes first: prefer not to lose a hand card
			if options[index].has("payment_zone") and g.effect_choice_available(index):
				return g.choose_effect_option(p, index)
	var best_index := -1
	var best_target := 0
	var best_score := -INF
	for index in options.size():
		if not g.effect_choice_available(index):
			continue
		var option: Dictionary = options[index]
		var targets := g.effect_choice_targets(index)
		if targets.is_empty():
			targets = [0]
		for uid in targets:
			var actual_uid := int(uid)
			if actual_uid == 0:
				actual_uid = int(g.pending_effect_choice["opposed"])
			var unit := g.find_unit(actual_uid)
			var damage := 0
			var score := 0.0
			# when the opponent is forced to choose, the effects work for the other side
			var benefit := 1.0 if int(g.pending_effect_choice["player"]) == p else -1.0
			for effect: Dictionary in option.get("effects", []):
				if effect.get("action", "") == "damage":
					damage += int(effect.get("amount", 0))
				elif effect.get("action", "") == "destroy" and effect.get("target", "") == "picked_unit":
					var doomed := g.find_unit(g._effect_choice_context.chosen_target)
					if doomed != null:
						score += benefit * float(g.atk_of(doomed) + g.hp_left(doomed))
				elif effect.get("action", "") == "release_creature_seal":
					var seal_source := g.find_unit(int(g.pending_effect_choice["uid"]))
					if seal_source != null:
						var balance := 4.0 # unlocking a future attack is valuable even on an otherwise even board
						for held in g.sealed_creatures(seal_source.uid):
							var value := 1.0 + float(held.data().get("cost", 0)) * 0.65
							balance += value if held.owner == seal_source.owner else -value
						score += benefit * balance
				elif effect.get("action", "") == "pay_shield_counter" and unit != null:
					var spell := g.stack_system().stack_item(int(effect.get("spell_sid", 0)))
					var shield_value := 0.5 + minf(2.5, 0.2 * float(g.atk_of(unit) + g.hp_left(unit)))
					if unit.shield_until_end_turn:
						shield_value *= 0.6
					score += benefit * (2.0 + float(g.stack_cost(spell)) * 0.6 - shield_value) if not spell.is_empty() else -INF
				elif effect.get("action", "") in ["drain", "accept_event_drain"]:
					score += benefit * float(effect.get("amount", 0)) * 1.5
				elif effect.get("action", "") in ["sacrifice_pledge_pay", "sacrifice_pledge_match"]:
					var payer: Card = unit if unit != null else g.find_equip_artifact(actual_uid)
					if payer == null:
						payer = g.find_enchantment(actual_uid)
					if payer != null:
						var price := float(payer.data().get("cost", 0)) * 0.8 + (0.5 if payer.is_token() else 1.5)
						score += -price
						if effect.get("action", "") == "sacrifice_pledge_pay":
							score += 2.0 if payer.is_token() else 3.5
				elif effect.get("action", "") == "draw":
					score += benefit * 1.5 * float(effect.get("amount", 1))
				elif effect.get("action", "") in ["buff", "put_counters", "heal_unit", "heal_leader", "add_dot"]:
					score += benefit
			if unit != null:
				var sign := 1.0 if unit.owner != p else -1.0
				score += sign * float(mini(damage, g.hp_left(unit)))
				if damage >= g.hp_left(unit):
					score += sign * float(g.atk_of(unit) + 3)
			elif actual_uid < 0:
				score += (float(damage)
					if actual_uid == GameState.LEADER_UID[g.opponent(p)]
					else -float(damage))
			if actual_uid != 0 and actual_uid == int(g.pending_effect_choice["opposed"]):
				score += 1.0
			if score > best_score:
				best_score = score
				best_index = index
				best_target = int(uid)
	if best_index < 0:
		push_error("No available effect choice for AI")
		return []
	return g.choose_effect_option(p, best_index, best_target)


## Printed cost of a card (ignores discounts).
static func _base_cost(card: Card) -> int:
	return int(card.data()["cost"])


## The AI uses the same one-shot keep/redraw decision as a human.
static func _redraw_opening_hand(g: GameState, p: int) -> bool:
	var early := 0
	var late := 0
	for card: Card in g.players[p]["hand"]:
		var cost := _base_cost(card)
		if cost <= 3:
			early += 1
		if cost >= 5:
			late += 1
	return early == 0 or (early == 1 and late >= 2)


## Copy of the hand sorted from the most to the least expensive card.
static func _hand_most_expensive_first(g: GameState, p: int) -> Array:
	var hand: Array = g.players[p]["hand"].duplicate()
	hand.sort_custom(
		func(a: Card, b: Card):
			return _base_cost(a) > _base_cost(b),
	)
	return hand


## Vislumbrar / Garimpar: expensive cards (7+) go to the bottom when that is where they go (never to the
## graveyard); the rest return on top, cheapest first.
static func _resolve_scry(g: GameState, p: int) -> Array:
	var away: Array = []
	var kept: Array = []
	for option in g.pending_search["cards"]:
		var cost := int(CardDB.card(option["card_id"]).get("cost", 0))
		if cost >= 7 and g.pending_search.get("send_to", "bottom") == "bottom":
			away.append(int(option["uid"]))
		else:
			kept.append(option)
	kept.sort_custom(func(a, b): return int(CardDB.card(a["card_id"]).get("cost", 0)) < int(CardDB.card(b["card_id"]).get("cost", 0)))
	var kept_uids: Array = []
	for option in kept:
		kept_uids.append(int(option["uid"]))
	return g.resolve_scry(p, away, kept_uids)


static func _choose_search(g: GameState) -> int:
	var best_uid := 0
	var best_score := -999
	# a discard and a forced sacrifice (Censo de Baixas) both give up the least valuable option
	if g.pending_search.get("sacrifice_pick", false):
		var board_uids: Array = []
		for option in g.pending_search.get("cards", []):
			board_uids.append(int(option["uid"]))
		return _pick_weakest_sacrifice(g, board_uids, true)
	var discarding: bool = (
		g.pending_search.get("discard_hand", false)
		or g.pending_search.get("own_hand_bottom", false)
	)
	if g.pending_search.get("hand_bottom", false):
		# Bob Veyr: take the opponent's best card, unless it is a unit and the discards would cost more than it is worth
		var best_foe_card := 0
		var best_foe_cost := -1
		for option in g.pending_search.get("cards", []):
			var foe_data := CardDB.card(option["card_id"])
			var foe_cost := int(foe_data.get("cost", 0))
			foe_cost -= 4 * int(g.pending_search.get("discard_cost", 0))
			if foe_data.get("type", "") == "unit":
				foe_cost -= 4 * int(g.pending_search.get("discard_if_unit", 0))
			if foe_cost > best_foe_cost:
				best_foe_cost = foe_cost
				best_foe_card = int(option["uid"])
		if int(g.pending_search.get("cost_increase", 0)) > 0:
			return best_foe_card # Cornélia Aldrovane: nothing is lost by taxing the opponent's priciest card
		return best_foe_card if best_foe_cost >= 0 else 0
	if g.pending_search.get("inventory_artifacts", false):
		# First favor a creature over a piece of gear if one can be saved, then
		# keep the priciest eligible piece. Even a worn item comes back at full Durability.
		var best_option := 0
		var best_value := -1
		for option: Dictionary in g.pending_search.get("cards", []):
			var data := CardDB.card(option["card_id"])
			var value := 3 * int(data.get("cost", 0)) + int(data.get("atk", 0)) + int(data.get("hp", 0))
			if option["inventory_kind"] == "creature":
				value += 10
			if value > best_value:
				best_value = value
				best_option = int(option["uid"])
		return best_option
	if g.pending_search.get("destroy_payment", "") == "graveyard":
		var lowest := 999
		for option: Dictionary in g.pending_search.get("cards", []):
			var cd := CardDB.card(option["card_id"])
			var value := int(cd.get("cost", 0)) + (10 if cd.get("keywords", []).has("requiem") else 0)
			if value < lowest:
				lowest = value
				best_uid = int(option["uid"])
		return best_uid
	if g.pending_search.get("either_grave", false):
		for option: Dictionary in g.pending_search.get("cards", []):
			var cd := CardDB.card(option["card_id"])
			var score := int(cd.get("cost", 0)) + (10 if cd.get("keywords", []).has("requiem") else 0)
			if int(option["owner"]) == g.decider():
				score -= 100
			if best_uid == 0 or score > best_score:
				best_uid = int(option["uid"])
				best_score = score
		return best_uid
	# search options are plain dicts {uid, card_id}
	for option in g.pending_search.get("cards", []):
		var card_data := CardDB.card(option["card_id"])
		var score := int(card_data.get("cost", 0)) * 10
		if card_data.get("type", "") == "unit":
			score += 2
		if discarding:
			score = -score # a discard gives up the least valuable card in hand
		if score > best_score:
			best_score = score
			best_uid = int(option["uid"])
	return best_uid


## Plans Ladeira -> Bola as one turn-only line instead of treating the level increase as lasting value.
## A momentum spell may be the first step when it makes the whole line affordable.
static func _play_snowball_combo(g: GameState, p: int, held_card_ids: Array, reserve := 0) -> Array:
	if g.phase != "main" or g.active != p or not g.stack.is_empty():
		return []
	if g.players[g.opponent(p)]["board"].size() < SNOWBALL_COMBO_MIN_ENEMY_UNITS:
		return []
	var ladeira_is_held := held_card_ids.has(LADEIRA_CARD_ID)
	var snowball_is_held := (held_card_ids.has("bola_de_neve") or held_card_ids.has("grande_bola_de_neve"))
	if snowball_is_held:
		return []

	# Finish an already-created temporary level increase before other cards spend the remaining Momentum.
	if int(g.players[p]["snowball"]) > int(g.players[p]["snowball_base"]):
		for finisher: Card in g.players[p]["hand"]:
			if finisher.card_id in SNOWBALL_CARD_IDS and not held_card_ids.has(finisher.card_id):
				var finisher_events := _try_play_card(g, p, finisher, reserve)
				if not finisher_events.is_empty():
					return finisher_events

	if ladeira_is_held:
		return []
	for ladeira: Card in g.players[p]["hand"]:
		if ladeira.card_id == LADEIRA_CARD_ID and _ladeira_has_playable_finisher(g, p, ladeira, reserve):
			var ladeira_events := g.play_card(p, ladeira.uid)
			if not ladeira_events.is_empty():
				return ladeira_events

	# A play like Ritual do Degelo can make a three-card line affordable. Test it on a copy so the AI
	# does not spend the accelerator unless Ladeira and its Bola can both follow this turn.
	for accelerator: Card in g.players[p]["hand"]:
		if (ladeira_is_held or held_card_ids.has(accelerator.card_id) or not _is_on_play_momentum_generator(accelerator)):
			continue
		var plan := _plan_card_play(g, p, accelerator)
		if plan.is_empty():
			continue
		var preview := _play_plan_on_copy(g, p, accelerator, plan)
		if preview == null:
			continue
		if preview.phase != "main" or preview.active != p or not preview.stack.is_empty():
			continue
		for ladeira: Card in preview.players[p]["hand"]:
			if (ladeira.card_id == LADEIRA_CARD_ID and _ladeira_has_playable_finisher(preview, p, ladeira, reserve)):
				return g.play_card(p, accelerator.uid, plan["target"], plan["second_target"])
	return []


## True when casting this Ladeira now leaves a playable Bola de Neve in hand against a multi-unit board.
static func _ladeira_has_playable_finisher(g: GameState, p: int, ladeira: Card, reserve := 0) -> bool:
	if g.phase != "main" or g.active != p or not g.stack.is_empty():
		return false
	if g.players[g.opponent(p)]["board"].size() < SNOWBALL_COMBO_MIN_ENEMY_UNITS:
		return false
	if ladeira.card_id != LADEIRA_CARD_ID or not g.can_play(p, ladeira.uid):
		return false
	var preview := g.preview_copy()
	if preview == null:
		return false
	var preview_ladeira := _card_in_hand(preview, p, ladeira.uid)
	if preview_ladeira == null or preview.play_card(p, preview_ladeira.uid).is_empty():
		return false
	_resolve_preview_stack(preview)
	_answer_preview_prompts(preview)
	if preview.phase != "main" or preview.active != p or not preview.stack.is_empty():
		return false
	for finisher: Card in preview.players[p]["hand"]:
		if (finisher.card_id in SNOWBALL_CARD_IDS and not _try_play_card(preview, p, finisher).is_empty()):
			if reserve <= 0:
				return true
			_resolve_preview_stack(preview)
			_answer_preview_prompts(preview)
			return _counter_hold_worth_spending(g, p, reserve, preview)
	return false


## Only main-phase spells that gain current-turn Momentum can be accelerators for this line.
static func _is_on_play_momentum_generator(card: Card) -> bool:
	var card_data := CardDB.card(card.card_id)
	if card_data.get("type", "") != "spell":
		return false
	for effect: Dictionary in card_data.get("effects", []):
		if (
			effect.get("trigger", "") == "on_play" and effect.get("action", "") == "gain_momentum" \
					and int(effect.get("amount", 0)) > 0
			and not effect.get("next_turn", false)
		):
			return true
	return false


## Compare the AI's normal next play against Crystal plus an otherwise unaffordable follow-up.
## The Crystal's temporary orb does not count toward a counter held for the opponent's turn.
static func _try_crystal_line(g: GameState, p: int, held_card_ids: Array, reserve: int) -> Array:
	if not g._sorcery_time(p) or held_card_ids.has(GameState.SECOND_PLAYER_CRYSTAL_ID):
		return []
	var crystal: Card = null
	for card: Card in g.players[p]["hand"]:
		if card.card_id == GameState.SECOND_PLAYER_CRYSTAL_ID:
			crystal = card
			break
	if crystal == null:
		return []
	var sanctuary: Dictionary = g.players[p]["incarnation"]
	var commander := String(sanctuary.get("card_id", ""))
	var commander_data := CardDB.card(commander) if commander != "" else {}
	var commander_short := not commander_data.is_empty() and bool(sanctuary.get("in_zone", false)) \
		and g.incarnation_cost(p) == g.budget(p, false, commander_data) + 1
	var has_candidate := commander_short
	for card: Card in g.players[p]["hand"]:
		if card == crystal or held_card_ids.has(card.card_id):
			continue
		var cd := card.data()
		var available := g.budget(p, g._battery_pays_card(cd), cd)
		var cost := g.cost_of(p, cd, card)
		if cost == available + 1 or (cost <= available and g.card_spec(cd) != ""):
			has_candidate = true # a targeted spell may need the extra orb for Repulsao
			break
	if not has_candidate:
		return []
	var plan := _plan_card_play(g, p, crystal)
	if plan.is_empty():
		return []
	var held := held_card_ids.duplicate()
	held.append(GameState.SECOND_PLAYER_CRYSTAL_ID)
	var with_crystal := _play_plan_on_copy(g, p, crystal, plan)
	if with_crystal == null or not with_crystal._sorcery_time(p):
		return []
	var follow_up := _try_play(with_crystal, p, held)
	var unlocked := false
	for event: Dictionary in follow_up:
		if event.get("type", "") != "play" or int(event.get("player", -1)) != p:
			continue
		if bool(event.get("incarnation", false)):
			unlocked = commander_short
			break
		var uid := int(event.get("uid", 0))
		var card := g._castable_card(p, uid)
		if card == null:
			continue
		var cd := card.data()
		var tax := g.repulsao_tax(p, [int(event.get("target", 0)), int(event.get("target2", 0))])
		var cost := g.cost_of(p, cd, card)
		var fast := g._battery_pays_card(cd)
		unlocked = cost + tax > g.budget(p, fast, cd) or tax > g.budget(p, fast)
		break
	if not unlocked:
		return []
	_resolve_preview_stack(with_crystal)
	_answer_preview_prompts(with_crystal)
	if not _crystal_preview_settled(with_crystal):
		return []

	var without_crystal := g.preview_copy()
	if without_crystal == null:
		return []
	var normal := _try_play(without_crystal, p, held)
	if not normal.is_empty():
		_resolve_preview_stack(without_crystal)
		_answer_preview_prompts(without_crystal)
		if not _crystal_preview_settled(without_crystal):
			return []
	if not _crystal_position_is_better(with_crystal, without_crystal, p, reserve):
		return []
	return g.play_card(p, crystal.uid, plan["target"], plan["second_target"])


static func _crystal_preview_settled(state: GameState) -> bool:
	return state.stack.is_empty() and state.phase in ["main", "over"]


static func _crystal_position_is_better(with_crystal: GameState, without_crystal: GameState, p: int, reserve: int) -> bool:
	var foe := with_crystal.opponent(p)
	if with_crystal.phase == "over" or without_crystal.phase == "over":
		var with_result := 2 if with_crystal.winner == p else (0 if with_crystal.winner == foe else 1)
		var without_result := 2 if without_crystal.winner == p else (0 if without_crystal.winner == foe else 1)
		return with_result > without_result
	var with_safety := int(with_crystal.players[p]["leader_hp"]) - _counter_hold_return_damage(with_crystal, p)
	var without_safety := int(without_crystal.players[p]["leader_hp"]) - _counter_hold_return_damage(without_crystal, p)
	if (with_safety <= 0) != (without_safety <= 0):
		return with_safety > 0
	# Never trade away the held answer for mere board value. Escaping lethal was checked above.
	if reserve > 0 and _durable_reaction_budget(without_crystal, p) >= reserve and _durable_reaction_budget(with_crystal, p) < reserve:
		return false
	var with_lethal := _crystal_has_lethal_pressure(with_crystal, p)
	var without_lethal := _crystal_has_lethal_pressure(without_crystal, p)
	if with_lethal != without_lethal:
		return with_lethal
	# A small margin values keeping this one-shot resource when the lines are effectively tied.
	return _crystal_position_value(with_crystal, p, with_safety) >= _crystal_position_value(without_crystal, p, without_safety) + 2


static func _crystal_has_lethal_pressure(g: GameState, p: int) -> bool:
	var foe := g.opponent(p)
	var hp := int(g.players[foe]["leader_hp"])
	return _board_strike_total(g, p) >= hp and not g.leader_is_undying(foe) \
		and g._lethal_ward_of(foe) == null and _counter_hold_attack_damage(g, p) >= hp


static func _crystal_position_value(g: GameState, p: int, safety: int) -> int:
	var foe := g.opponent(p)
	var value := 2 * safety - 2 * int(g.players[foe]["leader_hp"])
	for side: int in [p, foe]:
		var sign_multiplier := 1 if side == p else -1
		for unit: Card in g.players[side]["board"]:
			if g.hp_left(unit) <= 0:
				continue
			var presence := _unit_value(g, unit)
			presence += 2 if g.has_kw(unit, "provocacao") and not unit.exhausted else 0
			presence += 1 if unit.shield or unit.magic_shield or unit.supreme_shield else 0
			value += sign_multiplier * presence
		for zone in ["relics", "enchantments"]:
			for permanent: Card in g.players[side][zone]:
				value += sign_multiplier * (1 + _base_cost(permanent))
	return value


## Find one real response we can keep open. Never inspect the opponent's private hand;
## a tax counter is only reliable if the opponent's public resources won't pay the tax.
static func _held_counter_cost(g: GameState, p: int, held_card_ids: Array) -> int:
	var foe := g.opponent(p)
	if g.players[foe]["hand"].is_empty():
		return 0
	var available := _durable_reaction_budget(g, p)
	var foe_mana := g.next_turn_mana_orb_count(foe) if g.active == p else g.budget(foe, false)
	var cheapest := available + 1
	for card: Card in g.players[p]["hand"]:
		if held_card_ids.has(card.card_id):
			continue
		var cd := card.data()
		if cd.get("type", "") != "spell" or not g.battery_pays(cd) or g.is_play_restricted(p, cd) or not g.play_condition_met(p, cd):
			continue
		var counter := _counter_effect(cd)
		if counter.is_empty() or (counter["action"] == "counter_unless_pay" and foe_mana >= int(counter.get("pay", 0))):
			continue
		if cd.has("extra_cost"):
			var extra: Dictionary = cd["extra_cost"]
			if extra.get("kind") == "sacrifice" and g.survival_ward_active(p):
				continue
			var payers := g.valid_targets(p, String(extra["target"]))
			if not payers.any(func(uid): return g.find_unit(int(uid)) != null and (extra.get("kind") != "sacrifice" or not _is_too_strong_to_sacrifice(g, g.find_unit(int(uid))))):
				continue
		var cost := g.cost_of(p, cd, card) + maxi(0, card.turn_discount)
		var kicker := int(counter.get("kicker_cost", 0))
		# Don't tie up the whole turn just to overpay a flexible answer. Keep its
		# broader mode when large plays are possible and there is still room to develop.
		if kicker > 0 and foe_mana > int(counter.get("max_cost", 99)) and available >= cost + kicker + 2:
			cost += kicker
		if cost <= available:
			cheapest = mini(cheapest, cost)
	return cheapest if cheapest <= available else 0


static func _counter_effect(cd: Dictionary) -> Dictionary:
	for effect: Dictionary in cd.get("effects", []):
		if effect.get("action", "") in ["counter", "counter_unless_pay"] and effect.get("target", "") == "enemy_stack":
			return effect
	return { }


static func _durable_reaction_budget(g: GameState, p: int) -> int:
	# Temporary orbs disappear even when the turn changes to the enemy. Bateria and
	# unspent permanent orbs can be used in the next response window.
	return g.budget(p, true) - int(g.players[p]["temporary_mana"])


static func _keeps_counter(g: GameState, p: int, reserve: int, cost: int, nature := 0, tax := 0) -> bool:
	if reserve <= 0 or cost <= 0:
		return true
	# The game spends nature-only first on eligible cards, then Battery when allowed,
	# then full permanent orbs and only lastly temporary orbs. The first two generic
	# pools are interchangeable for a fast counter, so only their combined balance matters.
	var effective := cost - mini(maxi(0, cost - tax), nature)
	return _durable_reaction_budget(g, p) - effective >= reserve


static func _card_keeps_counter(g: GameState, p: int, card: Card, plan: Dictionary, reserve: int) -> bool:
	if reserve <= 0:
		return true
	var cd := card.data()
	if cd.get("type", "") == "provision" or not _counter_effect(cd).is_empty():
		return true
	var aimed: Array = []
	if cd.get("type", "") != "unit" and g.card_spec(cd) != "":
		aimed.append(plan["target"])
	if g.second_spec(cd) != "" and not cd.has("extra_cost"):
		aimed.append(plan["second_target"])
	var tax := g.repulsao_tax(p, aimed)
	var cost := g.subito_cost(p, cd, card) if g.is_subito_play(p, cd) else g.cost_of(p, cd, card)
	return _keeps_counter(g, p, reserve, cost + tax, g._nature_play_budget(p, cd), tax)


static func _counter_hold_return_damage(g: GameState, p: int) -> int:
	var foe := g.opponent(p)
	var attackers := _next_combat_attackers(g, foe)
	if g.active == foe and g.phase == "combat" and not g.combat_system().declared_attackers.is_empty():
		var declared: Array = g.combat_system().declared_attackers
		attackers = attackers.filter(func(unit: Card) -> bool: return declared.has(unit.uid))
	return _projected_counterattack(g, p, attackers, [])


static func _counter_hold_attack_damage(g: GameState, p: int) -> int:
	return _guaranteed_face_damage(g, p, _next_combat_attackers(g, p))


static func _counter_hold_can_preview(g: GameState, p: int, effects: Array) -> bool:
	# Cheap gate: don't copy the game for each speculative play while ahead and
	# nobody is close to losing. Strong resource and removal effects are the exception.
	var foe := g.opponent(p)
	return not g.stack.is_empty() or _under_pressure(g, p) or _leader_in_reach_of_enemy_board(g, p) \
		or int(g.players[foe]["leader_hp"]) <= NEAR_END_HP or _board_strike_total(g, p) >= int(g.players[foe]["leader_hp"]) \
		or effects.any(func(e): return e.get("action", "") in ["gain_momentum", "gain_battery", "refill_momentum", "destroy", "banish"])


static func _counter_hold_worth_spending(g: GameState, p: int, reserve: int, preview: GameState) -> bool:
	if preview == null:
		return false
	var foe := g.opponent(p)
	var life := int(g.players[p]["leader_hp"])
	var after_life := int(preview.players[p]["leader_hp"])
	var enemy_life := int(g.players[foe]["leader_hp"])
	var after_enemy_life := int(preview.players[foe]["leader_hp"])
	if after_life <= 0:
		return false
	if after_enemy_life <= 0 or _durable_reaction_budget(preview, p) >= reserve:
		return true
	var evaluated := g
	if not g.stack.is_empty():
		var without_play := g.preview_copy()
		if without_play != null:
			_resolve_preview_stack(without_play)
			_answer_preview_prompts(without_play)
			evaluated = without_play
			life = int(evaluated.players[p]["leader_hp"])
			enemy_life = int(evaluated.players[foe]["leader_hp"])
	var before_safety := life - _counter_hold_return_damage(evaluated, p)
	var after_safety := after_life - _counter_hold_return_damage(preview, p)
	if before_safety <= 0 and after_safety > before_safety:
		return true # escape lethal, or improve a position that otherwise dies before another action
	var before_reach := _counter_hold_attack_damage(evaluated, p)
	var after_reach := _counter_hold_attack_damage(preview, p)
	if after_safety > 0 and after_reach >= after_enemy_life and before_reach < enemy_life:
		return true # a credible closing attack, including a body that can swing next turn
	return after_safety > 0 and (int(evaluated.players[foe]["board"].size()) - int(preview.players[foe]["board"].size()) >= 2)


static func _try_reserved_ability(g: GameState, p: int, reserve: int, cost: int, tax: int, effects: Array, action: Callable) -> Array:
	if not _keeps_counter(g, p, reserve, cost + tax, 0, tax):
		if not _counter_hold_can_preview(g, p, effects):
			return []
		var preview := g.preview_copy()
		if preview == null or action.call(preview).is_empty():
			return []
		_resolve_preview_stack(preview)
		_answer_preview_prompts(preview)
		if not _counter_hold_worth_spending(g, p, reserve, preview):
			return []
	return action.call(g)


static func _try_reserve_incarnation(g: GameState, p: int, reserve: int) -> Array:
	var id := String(g.players[p]["incarnation"].get("card_id", ""))
	if g.entry_interdiction_index(p, id) >= 0:
		return []
	var cd := CardDB.card(id)
	var cost := maxi(0, g.incarnation_cost(p) - g._nature_play_budget(p, cd))
	return _try_reserved_ability(g, p, reserve, cost, 0, cd.get("effects", []), func(state: GameState): return state.cast_incarnation(p))


static func _try_reserved_activate(g: GameState, p: int, reserve: int, uid: int, target := 0, payer := 0) -> Array:
	var holder := g._activatable_card(uid)
	var ability: Dictionary = holder.data().get("activated", {}) if holder != null else {}
	var effects: Array = ability.get("effects", [])
	var tax := g.repulsao_tax(p, [target]) if g.target_spec(effects) != "" else 0
	return _try_reserved_ability(g, p, reserve, int(ability.get("cost", 0)), tax, effects, func(state: GameState): return state.activate(p, uid, target, payer))


## Node can capitalize on Rapidez 3 to disrupt a meaningful unit, or finish one at any speed.
static func _node_shock_target(g: GameState, p: int, node: Card) -> int:
	if not g.can_activate(p, node.uid):
		return 0
	var best := 0
	var best_score := 0
	var can_stun := node.rapidez_total() >= 3
	for uid: int in g.valid_targets(p, "enemy_unit", node.uid, false, node.data()["activated"]["effects"]):
		var foe := g.find_unit(uid)
		if foe == null or foe.supreme_shield or foe.magic_shield or g.has_kw(foe, "indestrutivel"):
			continue
		var effective := 0 if foe.shield else g.damage_after_armor(foe, 2)
		var score := 0
		if effective >= g.hp_left(foe):
			score = 20 + _unit_value(g, foe)
		elif can_stun and not foe.is_stunned() and (g.atk_of(foe) >= 3 or g.has_kw(foe, "provocacao")):
			score = 5 + g.atk_of(foe) + (3 if g.has_kw(foe, "provocacao") else 0)
		if score > best_score:
			best_score = score
			best = uid
	return best


static func _try_play(g: GameState, p: int, held_card_ids: Array = []) -> Array:
	if not g.stack.is_empty():
		for holder: Card in g.players[p]["board"]:
			var answer: Dictionary = holder.data().get("activated", {})
			var answer_effects: Array = answer.get("effects", [])
			if not answer_effects.any(func(e): return e.get("only_if_targets_ally_creature", false)) or not g.can_activate(p, holder.uid):
				continue
			var targets := g.valid_targets(p, "enemy_stack", holder.uid, false, answer_effects)
			if not targets.is_empty():
				var best := int(targets.back())
				for sid: int in targets:
					if g.stack_cost(g.stack_system().stack_item(sid)) > g.stack_cost(g.stack_system().stack_item(best)):
						best = sid
				var events := g.activate(p, holder.uid, best)
				if not events.is_empty():
					return events
		# Use a legal answer actually in hand before spending its resources on a different instant.
		for answer_card: Card in _hand_most_expensive_first(g, p):
			if not held_card_ids.has(answer_card.card_id) and not _counter_effect(answer_card.data()).is_empty():
				var counter_events := _try_play_card(g, p, answer_card)
				if not counter_events.is_empty():
					return counter_events
	var reserve := _held_counter_cost(g, p, held_card_ids)
	if g.stack.is_empty():
		for node: Card in g.players[p]["board"]:
			if node.card_id != "node_sparckina_07":
				continue
			var shock := _node_shock_target(g, p, node)
			if shock != 0:
				var used := _try_reserved_activate(g, p, reserve, node.uid, shock)
				if not used.is_empty():
					return used
	# the road to lethal comes first, before the Momentum is spent on anything else: burn, Ao Entrar damage,
	# Rompante and this-turn buffs that, added to the board's hits, finish the enemy Leader
	if g.active == p and g.stack.is_empty():
		var lethal_events := _play_toward_lethal(g, p, held_card_ids)
		if not lethal_events.is_empty():
			return lethal_events
		var snowball_events := _play_snowball_combo(g, p, held_card_ids, reserve)
		if not snowball_events.is_empty():
			return snowball_events
		if g.step in ["main1", "main2"]:
			var discount_events := _play_with_discount_power(g, p, held_card_ids, reserve)
			if not discount_events.is_empty():
				return discount_events
		for card: Card in g.players[p]["hand"]:
			if not held_card_ids.has(card.card_id) and card.data().get("provision_effect", "") == "nature_creature_momentum" and not g.provision_mode_used(p, card.card_id) and g.provision_options(p, card.uid).has(GameState.PROVISION_DOMAIN) and _provision_unlocks_nature_unit(g, p):
				var ramp_events := g.play_card(p, card.uid, GameState.PROVISION_DOMAIN)
				if not ramp_events.is_empty():
					return ramp_events
	# the untaxed Encarnação goes before the hand: the earlier the champion is out, the more it snowballs
	if _untaxed_incarnation_should_come_first(g, p):
		var first_incarnation_events := _try_reserve_incarnation(g, p, reserve)
		if not first_incarnation_events.is_empty():
			return first_incarnation_events
	var incarnation_rank := _incarnation_rank_against_hand(g, p)
	var incarnation_was_tried := false
	# Gear already on the table can be equipped before buying another card.
	for artifact: Card in g.players[p]["relics"]:
		if not g.can_equip_from_field(p, artifact.uid):
			continue
		var best: Card = null
		for uid in g.equip_targets_from_field(p, artifact.uid):
			var ally := g.find_unit(uid)
			if ally != null and ally.has_equipment_room() and (best == null or g.atk_of(ally) > g.atk_of(best)):
				best = ally
		if best != null:
			var equipped := _try_reserved_ability(g, p, reserve, int(artifact.data()["equip_from_field"]["cost"]), g.repulsao_tax(p, [best.uid]), artifact.data()["equip_from_field"].get("effects", []), func(state: GameState): return state.equip_from_field(p, artifact.uid, best.uid))
			if not equipped.is_empty():
				return equipped
	var crystal_events := _try_crystal_line(g, p, held_card_ids, reserve)
	if not crystal_events.is_empty():
		return crystal_events
	# hand first; Réquiem spells in the graveyard are the fallback (they cost 1 more)
	var candidates: Array = g.playable_prepared_cards(p) + _hand_most_expensive_first(g, p) + g.requiem_cards(p)
	if bool(g.players[p].get("neural_experimental", false)) and NeuralPosition.available():
		candidates = _neural_order_simple_units(g, p, candidates, held_card_ids, reserve)
	for card: Card in candidates:
		if not incarnation_was_tried and incarnation_rank >= _base_cost(card):
			incarnation_was_tried = true
			var ranked_incarnation_events := _try_reserve_incarnation(g, p, reserve)
			if not ranked_incarnation_events.is_empty():
				return ranked_incarnation_events
		if held_card_ids.has(card.card_id):
			continue
		if card.card_id == GameState.SECOND_PLAYER_CRYSTAL_ID:
			continue
		var card_events := _try_play_card(g, p, card, reserve)
		if not card_events.is_empty():
			return card_events
	# Last resort: the Encarnação was ranked below everything the hand could play (or the hand had nothing
	# worth playing), so it still gets cast rather than leaving the Momentum unspent.
	if not incarnation_was_tried and g.can_cast_incarnation(p) and g.has_free_slot(p): # never banishes its own permanent to make room
		var incarnation_events := _try_reserve_incarnation(g, p, reserve)
		if not incarnation_events.is_empty():
			return incarnation_events
	var bait := _try_entry_interdiction_bait(g, p, held_card_ids, reserve)
	if not bait.is_empty():
		return bait
	for unit: Card in g.players[p]["board"]:
		# untargeted Ao Ativar, before attacking (e.g. Yuki's temporary attack)
		var ability: Dictionary = unit.data().get("activated", {})
		var activated_effects: Array = ability.get("effects", [])
		if ability.has("destroy_cost_over_payer") and g.can_activate(p, unit.uid):
			var trade := _pick_sacrifice_destroy(g, p, unit.uid)
			if not trade.is_empty():
				var used := _try_reserved_activate(g, p, reserve, unit.uid, trade["target"], trade["payer"])
				if not used.is_empty():
					return used
		if ability.has("sacrifice_artifacts") and g.target_spec(activated_effects) == "enemy_unit" and g.can_activate(p, unit.uid):
			var shot := _pick_target(g, p, "enemy_unit", ability, unit.uid, true)
			var victim := g.find_unit(shot)
			if victim != null and not (victim.shield or victim.magic_shield or victim.supreme_shield or victim.has_kw("indestrutivel")):
				for effect: Dictionary in activated_effects:
					if effect.get("action") == "damage" and g.damage_after_armor(victim, int(effect.get("amount", 0))) >= g.hp_left(victim):
						var used := _try_reserved_activate(g, p, reserve, unit.uid, shot)
						if not used.is_empty():
							return used
		if unit.card_id == "coveira_do_expediente" and g.can_activate(p, unit.uid) and not g.survival_ward_active(p) and not g.players[p]["deck"].is_empty():
			var fodder: Array = []
			for uid in g.valid_targets(p, "other_ally_unit", unit.uid, false, activated_effects):
				var ally := g.find_unit(uid)
				if ally.supreme_shield:
					continue
				# Scry 1 is not worth a live attacker: prefer a body that replaces itself or must die anyway.
				if ally.requiem_sacrifice_turn == g.turn or g._has_trigger_effect(ally.effect_list(), "on_death") or g.atk_of(ally) == 0:
					fodder.append(uid)
			var sacrifice := _pick_weakest_sacrifice(g, fodder)
			if sacrifice != 0:
				var used := _try_reserved_activate(g, p, reserve, unit.uid, sacrifice)
				if not used.is_empty():
					return used
		if g.target_spec(activated_effects) == "ally_artifact" and g._has_action(activated_effects, "sacrifice") and g.can_activate(p, unit.uid):
			# Zulmira can seed the cemetery herself. Don't trade a valuable permanent or worn gear.
			for uid in g.valid_targets(p, "ally_artifact", unit.uid, false, activated_effects):
				var spare := g.find_relic(uid)
				if spare != null and not spare.supreme_shield and int(spare.data().get("cost", 0)) <= 1 and not spare.is_token():
					var used := _try_reserved_activate(g, p, reserve, unit.uid, uid)
					if not used.is_empty():
						return used
		if g._has_action(activated_effects, "rebuild_artifact") and g.can_activate(p, unit.uid):
			var payer := _rebuild_artifact_pick(g, p, unit, activated_effects)
			if payer != 0:
				var used := _try_reserved_activate(g, p, reserve, unit.uid, payer)
				if not used.is_empty():
					return used
		if (
			g.can_activate(p, unit.uid) and g.target_spec(activated_effects) == "" and g.can_attack(unit)
			and _revive_is_worth_it(g, p, activated_effects) and _filtered_banish_is_worth_it(g, p, unit, activated_effects)
			and not _dot_only_effects_are_wasted(g, p, activated_effects)
		):
			if unit.data().get("activated", { }).has("extra_cost"):
				# Discard-or-sacrifice cost (Drex): only worth it with a cheap payer
				var payer_uid := _pick_activation_payer(g, p, unit)
				if payer_uid != 0:
					var used := _try_reserved_activate(g, p, reserve, unit.uid, payer_uid)
					if not used.is_empty():
						return used
				continue
			var used := _try_reserved_activate(g, p, reserve, unit.uid)
			if not used.is_empty():
				return used
	for artifact: Card in g.players[p]["relics"]:
		# free-standing artifacts' untargeted Ao Ativar (e.g. Ossuário Sem Fundo's revive)
		var artifact_ability: Dictionary = CardDB.card(artifact.card_id).get("activated", { })
		var artifact_effects: Array = artifact_ability.get("effects", [])
		if artifact_ability.get("sacrifice_self", false) and g._has_action(artifact_effects, "draw") and g.players[p]["deck"].is_empty():
			continue
		if g._has_action(artifact_effects, "any_grave_banish") and not g.players[g.opponent(p)]["graveyard"].is_empty() and g.can_activate(p, artifact.uid):
			var used := _try_reserved_activate(g, p, reserve, artifact.uid)
			if not used.is_empty():
				return used
		# The Bateria refills even when empty; stored Momentum is released whenever there is room.
		if artifact.data().has("momentum_store"):
			var player: Dictionary = g.players[p]
			var can_gain_battery := int(player["battery"]) <g.battery_cap(p)
			var can_release_stored := (
				artifact.stored_momentum > 0
				and int(player["momentum"]) < g.momentum_cap(p)
				and int(player["momentum_lock_turn"]) != g.turn
			)
			if not can_gain_battery and not can_release_stored:
				continue
		if (g.can_activate(p, artifact.uid) and g.target_spec(artifact_effects) == "" and _revive_is_worth_it(g, p, artifact_effects)):
			var used := _try_reserved_activate(g, p, reserve, artifact.uid)
			if not used.is_empty():
				return used
	for artifact: Card in g.players[p]["relics"]:
		# Ampola / Garrafão Curativos: aimed heal, only when enough Vida is missing
		var heal_ability: Dictionary = CardDB.card(artifact.card_id).get("activated", { })
		var heal_effects: Array = heal_ability.get("effects", [])
		if (
			heal_effects.size() == 1 and heal_effects[0].get("action", "") == "heal_unit"
			and g.can_activate(p, artifact.uid) and _heal_is_worth_it(g, p, heal_effects[0])
		):
			var heal_target := _pick_target(g, p, g.target_spec(heal_effects), heal_ability, artifact.uid, true)
			if heal_target != 0:
				var used := _try_reserved_activate(g, p, reserve, artifact.uid, heal_target)
				if not used.is_empty():
					return used
	for unit: Card in g.players[p]["board"]:
		if g.can_transform(p, unit.uid):
			var tf: Dictionary = unit.data().get("transform", {})
			var transformed := _try_reserved_ability(g, p, reserve, int(tf.get("cost", 0)), 0, CardDB.card(String(tf.get("into", ""))).get("effects", []), func(state: GameState): return state.transform(p, unit.uid))
			if not transformed.is_empty():
				return transformed
	if (g.can_use_ability(p) and not _ability_borrows_momentum(CardDB.leader(g.players[p]["leader_id"])["ability"]["effects"])) \
			and not _dot_only_effects_are_wasted(g, p, CardDB.leader(g.players[p]["leader_id"])["ability"]["effects"]) \
			and _ability_is_worth_its_life_cost(g, p, CardDB.leader(g.players[p]["leader_id"])["ability"]) \
			and _ability_is_worth_its_graveyard_cost(g, p, CardDB.leader(g.players[p]["leader_id"])["ability"]):
		var ability: Dictionary = CardDB.leader(g.players[p]["leader_id"])["ability"]
		var ability_spec := g.target_spec(ability["effects"])
		var target := _pick_target(g, p, ability_spec, ability, 0, true)
		var temporary_armor := _temporary_armor_amount(ability["effects"])
		if temporary_armor > 0:
			# Massa Inamolgável: the bonus is temporary, so it is only worth Momentum to save an ally from a kill
			target = _pick_armor_save(g, p, temporary_armor)
		if ability_spec == "" or target != 0:
			var payer := 0
			if ability.has("extra_cost"):
				payer = _pick_weakest_sacrifice(g, g.leader_ability_cost_payers(p))
				if payer == 0:
					return []
			var grave_payers: Array[int] = []
			var grave_count := g.ability_graveyard_cost_amount(ability)
			for card: Card in g.graveyard_cost_cards(p, ability).slice(0, grave_count):
				grave_payers.append(card.uid)
			return _try_reserved_ability(g, p, reserve, int(ability.get("cost", 0)), g.repulsao_tax(p, [target]), ability["effects"], func(state: GameState): return state.use_ability(p, target, payer, grave_payers))
	return []


## Plays one card of the hand (or a Réquiem spell of the graveyard) the way the AI would: picks its targets,
## skips it when it would change nothing, and returns the events, or [] when the card is not played.
## Used both for the real game and for plans made on a copy of it.
static func _rebuild_artifact_pick(g: GameState, p: int, unit: Card, effects: Array) -> int:
	var costs_in_deck := {}
	for candidate: Card in g.players[p]["deck"]:
		var cd := CardDB.card(candidate.card_id)
		if CardDB.is_artifact(cd):
			costs_in_deck[int(cd["cost"])] = true
	var best_uid := 0
	var best_loss := 10000
	for uid in g.valid_targets(p, "ally_artifact", unit.uid, false, effects):
		var artifact := g.find_equip_artifact(uid)
		if artifact == null or artifact.supreme_shield or artifact.has_kw("indestrutivel"):
			continue
		var cost := int(artifact.data()["cost"])
		if not costs_in_deck.has(cost + 1):
			continue
		var loss := cost * 8 + maxi(0, artifact.durability_left()) + (12 if artifact.zone == "equipped" else 0)
		if loss < best_loss:
			best_uid = uid
			best_loss = loss
	return best_uid


static func _provision_unlocks_nature_unit(g: GameState, p: int) -> bool:
	if not g.has_free_slot(p):
		return false
	for candidate: Card in g.players[p]["hand"]:
		var data := candidate.data()
		if data.get("type", "") == "unit" and g.entry_interdiction_index(p, candidate.card_id) < 0 and CardDB.essences_of(data).has("natureza") and not g.is_play_restricted(p, data) and g.play_condition_met(p, data):
			var before := g.budget(p, false, data)
			if g.cost_of(p, data, candidate) == before + 1:
				return true
	var commander := CardDB.card(g.players[p]["incarnation"]["card_id"])
	return g.players[p]["incarnation"]["in_zone"] and g.entry_interdiction_index(p, String(g.players[p]["incarnation"]["card_id"])) < 0 and commander.get("type", "") == "unit" and CardDB.essences_of(commander).has("natureza") and not g.is_play_restricted(p, commander) and g.incarnation_cost(p) == g.budget(p, false, commander) + 1


static func _plan_provision(g: GameState, p: int, card: Card) -> Dictionary:
	var options := g.provision_options(p, card.uid)
	var already_used := g.provision_mode_used(p, card.card_id)
	var can_cycle := g.provision_has_deck_copy(p, card.card_id)
	if options.has(GameState.PROVISION_DOMAIN) and not already_used:
		match card.data().get("provision_effect", ""):
			"empty_battery":
				if can_cycle or not options.has(GameState.PROVISION_TRADE):
					return {"target": GameState.PROVISION_DOMAIN, "second_target": 0}
			"nature_creature_momentum":
				if _provision_unlocks_nature_unit(g, p):
					return {"target": GameState.PROVISION_DOMAIN, "second_target": 0}
			"grave_stock":
				if can_cycle and g.players[p]["deck"].size() > 8:
					return {"target": GameState.PROVISION_DOMAIN, "second_target": 0}
			"flow_restoration":
				if not g.players[p]["deck"].is_empty() or g.players[p]["leader_hp"] < g.players[p]["leader_max"]:
					return {"target": GameState.PROVISION_DOMAIN, "second_target": 0}
			"furia_spark":
				return {"target": GameState.PROVISION_DOMAIN, "second_target": 0}
			"mountain_armor":
				if not g.players[p]["board"].is_empty():
					return {"target": GameState.PROVISION_DOMAIN, "second_target": 0}
			"devotion_heal":
				var best: Card = null
				for uid in g.provision_devotion_targets(p, card.card_id):
					var unit := g.find_unit(int(uid))
					if best == null or _unit_value(g, unit) > _unit_value(g, best):
						best = unit
				if best != null:
					return {"target": GameState.PROVISION_DOMAIN, "second_target": best.uid}
			"commander_relief":
				if can_cycle or g.incarnation_cost(p, false) > GameState.MOMENTUM_CAP:
					return {"target": GameState.PROVISION_DOMAIN, "second_target": 0}
	if options.has(GameState.PROVISION_TRADE) and not g.players[p]["deck"].is_empty():
		return {"target": GameState.PROVISION_TRADE, "second_target": 0}
	if options.has(GameState.PROVISION_SCRY) and can_cycle and g.players[p]["hand"].size() < 8:
		return {"target": GameState.PROVISION_SCRY, "second_target": 0}
	return {}


## Only fixed, automatic effects whose results can be measured from the public preview.
static func _neural_simple_enter_effects(effects: Array) -> bool:
	if effects.is_empty() or effects.size() > 2:
		return false
	for effect in effects:
		if not effect is Dictionary or effect.get("trigger") != "on_enter":
			return false
		var action := String(effect.get("action", ""))
		var target := String(effect.get("target", "none"))
		var allowed_keys := ["trigger", "action", "target", "amount"]
		match action:
			"draw", "heal_leader":
				if target != "own_leader":
					return false
			"damage":
				if target not in ["enemy_leader", "all_enemy_units", "own_leader"]:
					return false
			"heal_unit":
				if target != "all_ally_units":
					return false
			"refill_mana_orbs", "gain_empty_mana_orbs":
				if target != "none":
					return false
			"summon":
				if target != "none":
					return false
				allowed_keys = ["trigger", "action", "target", "card", "count"]
				var token: Dictionary = CardDB.data()["cards"].get(String(effect.get("card", "")), {})
				if token.get("type") != "unit" or not token.get("token", false) or not token.get("effects", []).is_empty():
					return false
			_:
				return false
		for key in effect:
			if key not in allowed_keys:
				return false
		var amount = effect.get("count", 1) if action == "summon" else effect.get("amount")
		if not (amount is int or amount is float) or float(amount) != floorf(float(amount)) or float(amount) < 1.0 or float(amount) > (3.0 if action == "summon" else 10.0):
			return false
	return true


## Experimental: reorder only eligible creatures in the same candidate slots. All special lines and
## the normal legality/reserve checks still run; at most four previews keep mobile cost bounded.
static func _neural_order_simple_units(g: GameState, p: int, candidates: Array, held: Array, reserve: int) -> Array:
	if g.phase != "main" or g.active != p or not g.stack.is_empty() or not g.can_preview_copy():
		return candidates
	var metrics: Dictionary = g.get_meta("neural_benchmark", {})
	if not metrics.is_empty():
		metrics["calls"] += 1
	var eligible: Array[int] = []
	var allow_enters := bool(g.players[p].get("neural_enter_experimental", false))
	for index in candidates.size():
		var card: Card = candidates[index]
		var cd := card.data()
		if card.zone != "hand" or held.has(card.card_id) or cd.get("type", "") != "unit":
			continue
		var effects: Array = cd.get("effects", [])
		if not effects.is_empty() and (not allow_enters or not _neural_simple_enter_effects(effects)):
			continue
		if cd.has("extra_cost") or cd.get("cost_sacrifice", false) or not g.can_play(p, card.uid):
			continue
		eligible.append(index)
	# A single eligible card cannot reorder any slot, regardless of its score.
	if eligible.size() < 2:
		if not metrics.is_empty() and eligible.size() == 1:
			metrics["single_candidate_skips"] += 1
		return candidates
	var slots: Array[int] = []
	var scores: Array = []
	for index in eligible:
		var card: Card = candidates[index]
		var preview := _neural_public_preview(g, p)
		if preview == null:
			break
		if not metrics.is_empty():
			metrics["previews"] += 1
			if not card.data().get("effects", []).is_empty():
				metrics["enter_previews"] = int(metrics.get("enter_previews", 0)) + 1
		var candidate := _card_in_hand(preview, p, card.uid)
		var plan := _plan_card_play(preview, p, candidate) if candidate != null else {}
		if not plan.is_empty() and _card_keeps_counter(preview, p, candidate, plan, reserve):
			if not preview.play_card(p, candidate.uid, plan["target"], plan["second_target"]).is_empty():
				_resolve_preview_stack(preview)
				if preview.phase in ["main", "combat", "over"] and preview.stack.is_empty() and preview.can_preview_copy():
					slots.append(index)
					var estimate := NeuralPosition.evaluate(preview, p)
					if allow_enters and preview.phase == "over":
						estimate = 2.0 if preview.winner == p else (-1.0 if preview.winner == g.opponent(p) else 0.5)
					scores.append({"card": card, "score": estimate, "order": index})
		_release_frenzy_preview(preview)
		if slots.size() >= 4:
			break
	if scores.size() < 2:
		return candidates
	scores.sort_custom(func(a: Dictionary, b: Dictionary):
		return int(a["order"]) < int(b["order"]) if is_equal_approx(float(a["score"]), float(b["score"])) else float(a["score"]) > float(b["score"]))
	if not metrics.is_empty():
		metrics["multi_candidate_rankings"] += 1
		var top: Card = scores[0]["card"]
		var top_changed: bool = candidates[slots[0]] != top
		metrics["top_candidate_changed"] += int(top_changed)
		if top_changed and not top.data().get("effects", []).is_empty():
			metrics["enter_promoted"] = int(metrics.get("enter_promoted", 0)) + 1
	var ordered := candidates.duplicate()
	for i in slots.size():
		ordered[slots[i]] = scores[i]["card"]
	return ordered


## Fixed placeholders and RNG make hidden card identity, order and RNG state unavailable to previews.
static func _neural_public_preview(g: GameState, p: int) -> GameState:
	var preview := g.preview_copy()
	if preview == null:
		return null
	var replacement_uid := 1000000000
	for side in 2:
		var zones := ["deck", "reservoir", "banished", "exile"]
		if side != p:
			zones.append("hand")
		for zone: String in zones:
			var hidden: Array = preview.players[side][zone]
			for i in hidden.size():
				hidden[i] = Card.new(replacement_uid, "gaivota_da_tempestade", side, zone)
				replacement_uid += 1
		if side != p:
			for ledger in ["lasting_growth", "critico_growth", "shared_x"]:
				preview.players[side][ledger] = {}
	preview.rng.seed = 54121
	return preview


## Only give the ward a small creature if its loss immediately opens a meaningful
## creature or Santuário play. Otherwise keep the hand until the ward expires.
static func _try_entry_interdiction_bait(g: GameState, p: int, held: Array, reserve: int) -> Array:
	if g.players[g.opponent(p)].get("entry_interdictions", []).is_empty() or not g._sorcery_time(p):
		return []
	var commander := String(g.players[p]["incarnation"].get("card_id", ""))
	var followups: Array[int] = []
	for card: Card in g.players[p]["hand"]:
		if not held.has(card.card_id) and _base_cost(card) >= 4 and g.entry_interdiction_index(p, card.card_id) >= 0:
			followups.append(card.uid)
	var commander_blocked := int(CardDB.card(commander).get("cost", 0)) >= 4 and g.entry_interdiction_index(p, commander) >= 0
	if followups.is_empty() and not commander_blocked:
		return []
	var choices := _hand_most_expensive_first(g, p)
	choices.reverse()
	for card: Card in choices:
		if _base_cost(card) > 2:
			break
		var cd := card.data()
		if held.has(card.card_id) or g.entry_interdiction_index(p, card.card_id) < 0 \
				or cd.get("cost_sacrifice", false) or cd.has("extra_cost") or card.atk_total() + card.hp_total() > 5:
			continue
		var plan := _plan_card_play(g, p, card, true)
		if plan.is_empty() or not _card_keeps_counter(g, p, card, plan, reserve):
			continue
		var preview := _neural_public_preview(g, p)
		if preview == null:
			return []
		var events := preview.play_card(p, card.uid, plan["target"], plan["second_target"])
		var worthwhile := false
		if events.any(func(e): return e.get("type", "") == "entry_interdiction_spent" and e.get("uid", 0) == card.uid):
			for uid: int in followups:
				var next := _card_in_hand(preview, p, uid)
				var next_plan := _plan_card_play(preview, p, next) if next != null else {}
				if not next_plan.is_empty() and _card_keeps_counter(preview, p, next, next_plan, reserve):
					worthwhile = true
					break
			if not worthwhile and commander_blocked and preview.entry_interdiction_index(p, commander) < 0 \
					and preview.can_cast_incarnation(p) and preview.has_free_slot(p):
				var commander_data := CardDB.card(commander)
				worthwhile = _keeps_counter(preview, p, reserve, preview.incarnation_cost(p), preview._nature_play_budget(p, commander_data))
		_release_frenzy_preview(preview)
		if worthwhile:
			return g.play_card(p, card.uid, plan["target"], plan["second_target"])
	return []


static func _try_play_card(g: GameState, p: int, card: Card, reserve := 0) -> Array:
	var plan := _plan_card_play(g, p, card)
	if plan.is_empty():
		return []
	if not _card_keeps_counter(g, p, card, plan, reserve):
		if not _counter_hold_can_preview(g, p, card.data().get("effects", [])) or not _counter_hold_worth_spending(g, p, reserve, _play_plan_on_copy(g, p, card, plan)):
			return []
	return g.play_card(p, card.uid, plan["target"], plan["second_target"])


## How the AI would play this card right now: its targets ({"target", "second_target"}), or { } when it would not
## play it. It only looks at the game, so the plan also holds on an exact copy (no need to copy just to find out).
static func _plan_card_play(g: GameState, p: int, card: Card, allow_veto_bait := false) -> Dictionary:
	if (not allow_veto_bait and g.entry_interdiction_index(p, card.card_id) >= 0) or not g.can_play(p, card.uid):
		return { }
	if card.card_id == FRENZY_CARD_ID:
		return _plan_frenzy(g, p, card)
	if card.card_id == LADEIRA_CARD_ID and not _ladeira_has_playable_finisher(g, p, card):
		return { }
	var card_data := CardDB.card(card.card_id)
	if card_data.get("type", "") == "provision":
		return _plan_provision(g, p, card)
	if card.card_id == "amparo_geminado":
		return _plan_twin_shields(g, p, card)
	if card.zone == "graveyard" and card_data.get("requiem_end_sacrifice", false):
		var aim_spec := g.enter_spec(card_data)
		if aim_spec != "" and g.valid_targets(p, aim_spec, card.uid, false, card_data["effects"]).is_empty():
			return {} # do not spend resources on a temporary body that cannot affect anything now
	if g.takes_field_slot(card_data, g.is_subito_play(p, card_data)) and not g.has_free_slot(p):
		return { } # the AI never banishes its own permanents to make room
	var is_unit: bool = card_data["type"] == "unit"
	if not is_unit and (g.is_dud(p, card_data) or not _spell_is_worth_it(g, p, card_data)):
		return { }
	var spec := g.card_spec(card_data)
	var target := 0
	if card.card_id == "cancelamento_do_plano_de_saude":
		target = _pick_health_plan_target(g, p, card, card_data)
	elif card_data.get("cost_sacrifice", false):
		target = _pick_sacrifice(g, p)
	else:
		target = _pick_target(g, p, spec, card_data, 0, not is_unit)
	if card_data.get("cost_sacrifice", false) and target == 0:
		return { } # every ally is too strong to give up
	if spec == "enemy_stack":
		# Include this copy's real discounts and kicker, not only the printed cost.
		var best := -1
		for sid: int in g.card_targets(p, card_data, card):
			var value := g.stack_cost(g.stack_system().stack_item(sid))
			if value > best:
				best = value
				target = sid
	var spec2 := g.second_spec(card_data)
	var second_target := 0
	if _has_sacrifice_effect(card_data):
		# Mordida / Colheita / Tributo: what is given up and where the damage goes is one decision
		var plan := _plan_sacrifice_spell(g, p, card_data)
		if plan.is_empty():
			return { }
		target = plan[0]
		second_target = plan[1] if spec2 != "" else 0
	elif _has_fight(card_data):
		# a fight needs a matching pair, not the "biggest" unit of each side
		var pair := _pick_fight(g, p)
		if pair.is_empty():
			return { }
		target = pair[0]
		second_target = pair[1]
	elif not is_unit and spec == "ally_unit" and not _temporary_buff_effect(card_data).is_empty():
		# a this-turn buff goes to the strongest ally that will actually attack with it
		var best_attack := -1
		for unit: Card in _temporary_buff_beneficiaries(g, p, _temporary_buff_effect(card_data)):
			if not _buff_target_is_worth_it(g, unit, _temporary_buff_effect(card_data)):
				continue
			if unit.atk_total() > best_attack:
				best_attack = unit.atk_total()
				target = unit.uid
	elif spec != "" and target == 0 and not is_unit:
		return { }
	elif card_data.has("extra_cost"):
		# Oferenda ao Vazio / Esporos / Tremor: the unit that pays the extra cost is the second pick
		second_target = _pick_extra_cost_payer(g, p, card_data, target)
		if second_target == 0:
			return { }
	elif spec2 != "":
		var foe_leader: int = GameState.LEADER_UID[g.opponent(p)]
		second_target = (foe_leader
			if g.valid_targets(p, spec2).has(foe_leader)
			else _pick_target(g, p, spec2, card_data, 0, true))
		if card_data.get("optional_second_target", false):
			if second_target == target:
				second_target = 0
				for candidate: int in g.valid_targets(p, spec2):
					if candidate != target and g.cost_of(p, card_data, card) + g.repulsao_tax(p, [target, candidate]) <= g.budget(p, g._battery_pays_card(card_data), card_data):
						second_target = candidate
						break
			elif second_target != 0 and g.cost_of(p, card_data, card) + g.repulsao_tax(p, [target, second_target]) > g.budget(p, g._battery_pays_card(card_data), card_data):
				second_target = 0
		elif second_target == 0:
			return { }
	var kept_cast := { }
	if (card_data["type"] == "spell" and not _spell_changes_the_game(g, p, card.uid, target, second_target, kept_cast)):
		return { } # it would resolve and change nothing: keep the Momentum (and the card)
	return {"target": target, "second_target": second_target, "played_copy": kept_cast.get("copy")}


## A temporary pair of shields is a combat response, not an offensive stat buff.
static func _plan_twin_shields(g: GameState, p: int, card: Card) -> Dictionary:
	var candidates: Array[Dictionary] = []
	var combat := g.combat_system()
	var data := CardDB.card(card.card_id)
	for uid: int in g.card_targets(p, data, card):
		var unit := g.find_unit(uid)
		if unit == null:
			continue
		var threatened := false
		if g.phase == "combat" and not combat.damage_dealt:
			if combat.block_assignments.has(uid):
				for blocker_uid in combat.block_assignments[uid]:
					var blocker := g.find_unit(int(blocker_uid))
					if blocker != null and g.strike_power_of(blocker) > 0:
						threatened = true
			if combat.blocker_assignments.has(uid):
				for attacker_uid in combat.blocker_assignments[uid]:
					var attacker := g.find_unit(int(attacker_uid))
					if attacker != null and g.strike_power_of(attacker) > 0:
						threatened = true
		for item: Dictionary in g.stack:
			if int(item.get("player", p)) == p:
				continue
			for e: Dictionary in g.stack_system().effects_of(item):
				if e.get("action", "") == "damage" and (int(item.get("target", 0)) == uid or int(item.get("target2", 0)) == uid or e.get("target", "") in ["all_enemy_units", "all_units"]):
					threatened = true
		var useful := not unit.shield and not unit.supreme_shield and not g.has_kw(unit, "indestrutivel")
		candidates.append({"uid": uid, "score": (_unit_value(g, unit) + 100 * int(threatened)) if useful else -100, "needed": useful and threatened})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.score) > int(b.score))
	if candidates.size() < 2 or not candidates[0].needed:
		return {}
	var chosen := {}
	for i in range(1, candidates.size()):
		var first := int(candidates[0].uid)
		var second := int(candidates[i].uid)
		if g.cost_of(p, data, card) + g.repulsao_tax(p, [first, second]) > g.budget(p, g._battery_pays_card(data), data):
			continue
		if _spell_changes_the_game(g, p, card.uid, first, second, chosen):
			return {"target": first, "second_target": second, "played_copy": chosen.get("copy")}
	return {}


## Vida the AI keeps in reserve after paying an ability's life cost (Sengoku, Peso dos Séculos).
const MIN_LIFE_AFTER_PAYING := 10


## False when paying the ability's Vida would leave the Leader too low, or (for a play discount) when every
## matching card in hand is already playable at its full price, so the Vida would buy nothing.
static func _ability_is_worth_its_life_cost(g: GameState, p: int, ability: Dictionary) -> bool:
	var life_cost := g.ability_life_cost(p, ability)
	if life_cost == 0:
		return true
	if int(g.players[p]["leader_hp"]) - life_cost < MIN_LIFE_AFTER_PAYING:
		return false
	for effect in ability["effects"]:
		if effect.get("action") != "grant_play_discount":
			continue
		for card: Card in g.players[p]["hand"]:
			if (CardFilter.matches(card.card_id, effect.get("card_filter", { })) and g.can_play(p, card.uid)):
				return false
	return true


## Cards in hand at or below which the AI will burn graveyard cards (graveyard_cost) to refill: it is a card-advantage
## engine, so a full hand gains nothing from it.
const MAX_HAND_FOR_GRAVEYARD_COST := 3


## False when the ability banishes cards from the graveyard and the AI's hand is already comfortably full.
static func _ability_is_worth_its_graveyard_cost(g: GameState, p: int, ability: Dictionary) -> bool:
	if g.ability_graveyard_cost_amount(ability) == 0:
		return true
	return (g.players[p]["hand"] as Array).size() <= MAX_HAND_FOR_GRAVEYARD_COST


## True when an ability lends Momentum now and takes it back next turn (Eryon's Leader). The AI uses
## this ability only after all its plays, when the loan can no longer buy anything, so it just skips it.
static func _ability_borrows_momentum(effects: Array) -> bool:
	for effect in effects:
		if (effect.get("action") == "gain_momentum" and effect.get("next_turn", false) and int(effect.get("amount", 0)) < 0):
			return true
	return false


## Temporary Armadura an ability gives to one ally (Massa Inamolgável), or 0 when it has none.
static func _temporary_armor_amount(effects: Array) -> int:
	for effect in effects:
		if effect.get("action") == "buff" and effect.get("target", "") == "ally_unit":
			return int(effect.get("armor_temp", 0))
	return 0


## The ally that `bonus` extra Armadura saves from dying: an enemy unit can challenge it and kill it as it
## is, and with the bonus none of the enemy units that can challenge it still kills it. When several
## qualify the most valuable one is picked. 0 when nobody is in that danger (the ability is not used).
static func _pick_armor_save(g: GameState, p: int, bonus: int) -> int:
	var best_uid := 0
	var best_value := -999
	for ally: Card in g.players[p]["board"]:
		if ally.shield:
			continue # the shield already absorbs the first hit
		var killed_today := false
		var killed_with_bonus := false
		for enemy_unit: Card in g.players[g.opponent(p)]["board"]:
			if not g.can_attack(enemy_unit) or not g.combat_system().unit_can_block(ally) \
					or not g.combat_system().can_reach(ally, enemy_unit):
				continue
			var attack := g.strike_power_of(enemy_unit)
			if g.damage_after_armor(ally, attack) >= g.hp_left(ally):
				killed_today = true
			if attack > 0 and maxi(1, attack - g.armor_of(ally) - bonus) >= g.hp_left(ally):
				killed_with_bonus = true
		if killed_today and not killed_with_bonus and _unit_value(g, ally) > best_value:
			best_value = _unit_value(g, ally)
			best_uid = ally.uid
	return best_uid


## True when the card has a "sacrifice" effect (Mordida de Defunto, Colheita de Almas, Tributo ao Abismo).
static func _has_sacrifice_effect(card_data: Dictionary) -> bool:
	for effect in card_data.get("effects", []):
		if effect.get("action") == "sacrifice":
			return true
	return false


## Plan for a spell that sacrifices an ally: [ally to sacrifice, damage target], or [] when not worth casting now.
## With damage it is a finisher: it fires when the damage kills the enemy Leader (smallest ally that suffices) or trades
## a cheap ally for a clearly more valuable enemy unit. Without damage (Tributo ao Abismo) the weakest ally is given up.
static func _plan_sacrifice_spell(g: GameState, p: int, card_data: Dictionary) -> Array:
	var allies: Array = g.players[p]["board"]
	if allies.is_empty():
		return []
	var damage_effect: Dictionary = { }
	for effect in card_data["effects"]:
		for follow_up in effect.get("then", []):
			if follow_up.get("action") == "damage":
				damage_effect = follow_up
	if damage_effect.is_empty():
		var weakest_uid := _pick_sacrifice(g, p)
		return [weakest_uid, 0] if weakest_uid != 0 else []
	var foe: int = g.opponent(p)
	var foe_leader_uid: int = GameState.LEADER_UID[foe]
	var leader_hp: int = g.players[foe]["leader_hp"]
	var from_attack: bool = damage_effect.get("amount_from", "") == "sacrificed_atk"
	var lethal_ally: Card = null
	var lethal_damage := 999
	for ally: Card in allies:
		var damage: int = ally.atk_total() if from_attack else int(damage_effect.get("amount", 0))
		if damage >= leader_hp and damage < lethal_damage:
			lethal_damage = damage
			lethal_ally = ally
	if lethal_ally != null:
		return [lethal_ally.uid, foe_leader_uid]
	if not from_attack:
		return [] # fixed damage that doesn't finish the Leader: not worth a unit
	# no lethal: only trade a cheap ally for an enemy unit worth clearly more
	var best_plan: Array = []
	var best_gain := 2
	for ally: Card in allies:
		for enemy_unit: Card in g.players[foe]["board"]:
			if (
				enemy_unit.shield or enemy_unit.magic_shield or enemy_unit.supreme_shield
				or not g.valid_targets(p, "any").has(enemy_unit.uid)
			):
				continue
			if g.damage_after_armor(enemy_unit, ally.atk_total()) < g.hp_left(enemy_unit):
				continue
			var gain := _unit_value(g, enemy_unit) - _unit_value(g, ally)
			if gain > best_gain:
				best_gain = gain
				best_plan = [ally.uid, enemy_unit.uid]
	return best_plan


## Most passes of priority a preview makes while waiting for its spell to resolve.
const PREVIEW_PASS_LIMIT := 20


## True when casting this spell now (with these targets) would change anything. It is cast in two copies of the game,
## one with the effects stripped; if both end the same, the spell only burns Momentum and the card. True when no copy can be made.
## The copy where the spell was really cast is left in `kept_cast["copy"]`, to be reused (see _play_plan_on_copy).
static func _spell_changes_the_game(g: GameState, p: int, card_uid: int, target: int, second_target: int,
		kept_cast: Dictionary = { }) -> bool:
	var real_cast := g.preview_copy()
	var blank_cast := g.preview_copy()
	if real_cast == null or blank_cast == null:
		return true
	blank_cast.preview_blank_uid = card_uid
	for preview: GameState in [real_cast, blank_cast]:
		if preview.play_card(p, card_uid, target, second_target).is_empty():
			return true # the copy refused the play: let the real game decide
		_resolve_preview_stack(preview)
	kept_cast["copy"] = real_cast
	return real_cast.preview_snapshot() != blank_cast.preview_snapshot()


## A copy of the game after this card was played as planned and settled, or null when the copy refuses the play.
## A spell's plan already holds that copy (made to check the spell does something), so it is not made twice.
static func _play_plan_on_copy(g: GameState, p: int, card: Card, plan: Dictionary) -> GameState:
	var preview: GameState = plan.get("played_copy")
	if preview == null:
		preview = g.preview_copy()
		if preview == null or preview.play_card(p, card.uid, plan["target"], plan["second_target"]).is_empty():
			return null
		_resolve_preview_stack(preview)
	plan.erase("played_copy") # a copy changes as it is used, so it serves only once
	_answer_preview_prompts(preview)
	return preview


## Lets the stack of a preview copy resolve: whoever holds priority passes, nobody answers.
static func _resolve_preview_stack(preview: GameState) -> void:
	for pass_number in PREVIEW_PASS_LIMIT:
		if preview.stack.is_empty() or preview.phase not in ["main", "combat"]:
			return
		if preview.pass_priority(preview.decider()).is_empty():
			return


## Filters out plays that would waste Momentum: heals with little to heal, revives of trivial units
## and area removal that isn't worth it (see _sweeper_is_worth_it).
static func _spell_is_worth_it(g: GameState, p: int, card_data: Dictionary) -> bool:
	var effects: Array = card_data.get("effects", [])
	if _is_face_burn(card_data) and _burn_plan(g, p) == "hold":
		return false # the burn is the finisher: it waits for the face
	if not _revive_is_worth_it(g, p, effects):
		return false
	if _dot_only_effects_are_wasted(g, p, effects):
		return false # every possible target already dies of its markers (or is immune): more would change nothing
	var temporary_buff := _temporary_buff_effect(card_data)
	if not temporary_buff.is_empty():
		var beneficiaries := _temporary_buff_beneficiaries(g, p, temporary_buff)
		if (beneficiaries.is_empty() or _temporary_all_ally_buff_is_wasted_by_sickness(g, p, temporary_buff, beneficiaries)):
			return false
	for effect in effects:
		var action: String = effect.get("action", "")
		if action == "cap_stats" and not _board_reset_is_worth_it(g, p, effect):
			return false
		if (action in ["heal_unit", "heal_leader", "heal_full"] and not _heal_is_worth_it(g, p, effect)):
			return false
		if (action in ["damage", "destroy"] and effect.get("target", "") in ["all_enemy_units", "all_units"]):
			if not _sweeper_is_worth_it(g, p, effect):
				return false
	return true


## The buff effect of a spell whose gain only lasts this turn (+ATK, Ímpeto, Crítico...), or {} when the
## card has none. Such a buff is wasted unless an ally actually attacks with it.
static func _temporary_buff_effect(card_data: Dictionary) -> Dictionary:
	for effect in card_data.get("effects", []):
		if (effect.get("action") == "buff" and effect.get("target", "") in ["ally_unit", "all_ally_units"]) \
				and (effect.get("temp", false) or int(effect.get("critico_temp", 0)) > 0):
			return effect
	return { }


## Whether this buff actually applies to `unit`, including its printed target filters.
static func _temporary_buff_applies_to_unit(effect: Dictionary, unit: Card) -> bool:
	var unit_filter: Dictionary = effect.get("unit_filter", { })
	if not unit_filter.is_empty() and not CardFilter.matches_instance(unit, unit_filter):
		return false
	if effect.get("requires_exhausted", false) and not unit.exhausted:
		return false
	var card_data := CardDB.card(unit.card_id)
	if (effect.get("not_rarity", []) as Array).has(card_data.get("rarity", "")):
		return false
	var tribes: Array = card_data.get("tribe", [])
	var only_tribe: Array = effect.get("only_tribe", [])
	if not only_tribe.is_empty():
		var shares_tribe := false
		for tribe in only_tribe:
			if tribes.has(tribe):
				shares_tribe = true
				break
		if not shares_tribe:
			return false
	var only_rarity: Array = effect.get("only_rarity", [])
	return only_rarity.is_empty() or CardDB.rarity_in(String(card_data.get("rarity", "")), only_rarity)


## A unit with summoning sickness can attack with a temporary buff only if it grants Rompante.
static func _temporary_buff_allows_sick_unit_trade(g: GameState, unit: Card, effect: Dictionary) -> bool:
	if not unit.sick:
		return true
	var keywords: Array = effect.get("keywords", [])
	if not keywords.has("rompante") and not keywords.has("impeto"):
		return false
	var granted: Array = []
	for keyword in keywords:
		if not unit.keywords.has(keyword):
			granted.append(keyword)
	unit.keywords.append_array(granted)
	var can_trade := g.can_attack(unit)
	for keyword in granted:
		unit.keywords.erase(keyword)
	return can_trade


## Allies that would really use a this-turn buff: it must be our own turn and the unit must have something
## to attack once it has the keywords the buff grants.
static func _temporary_buff_beneficiaries(g: GameState, p: int, effect: Dictionary) -> Array:
	var beneficiaries: Array = []
	if g.active != p:
		return beneficiaries
	for unit: Card in g.players[p]["board"]:
		if not _temporary_buff_applies_to_unit(effect, unit):
			continue
		var granted: Array = []
		for keyword in effect.get("keywords", []):
			if not unit.keywords.has(keyword):
				granted.append(keyword)
		unit.keywords.append_array(granted)
		var has_target := g.can_attack(unit)
		for keyword in granted:
			unit.keywords.erase(keyword)
		if has_target and _temporary_buff_allows_sick_unit_trade(g, unit, effect):
			beneficiaries.append(unit)
	return beneficiaries


## A broad temporary buff also reaches sick allies, so it is held when any affected sick ally cannot trade with it.
static func _temporary_all_ally_buff_is_wasted_by_sickness(g: GameState, p: int, effect: Dictionary, beneficiaries: Array) -> bool:
	if effect.get("target", "") != "all_ally_units":
		return false
	var affected_count := 0
	var has_sick_nonbeneficiary := false
	for unit: Card in g.players[p]["board"]:
		if not _temporary_buff_applies_to_unit(effect, unit):
			continue
		affected_count += 1
		if unit.sick and not beneficiaries.has(unit):
			has_sick_nonbeneficiary = true
	return affected_count > 1 and has_sick_nonbeneficiary


## Preview pending effects before judging a heal: the AI can get priority again while its previous heal is
## still on the stack, before the Leader's Vida has actually changed.
static func _healing_projection(g: GameState) -> GameState:
	if g.stack.is_empty():
		return g
	var preview := g.preview_copy()
	if preview == null:
		return g
	_resolve_preview_stack(preview)
	return preview


## A heal needs enough missing life to be worth the card: all but 1 point of it must land, unless the
## own Leader is in danger (then any real heal counts).
static func _heal_is_worth_it(g: GameState, p: int, effect: Dictionary) -> bool:
	var amount := int(effect.get("amount", 99))
	var projected := _healing_projection(g)
	var leader_amount := projected.fixed_leader_heal_amount(p, amount) if HealEffect.has_fixed_amount(effect) and effect.get("action", "") in ["heal_unit", "heal_leader"] else amount
	var leader_missing := 0 if projected.leader_heal_blocked(p) else projected.potential_leader_heal(p, leader_amount)
	var most_missing := 0
	var total_unit_missing := 0
	for unit: Card in projected.players[p]["board"]:
		most_missing = maxi(most_missing, unit.damage)
		total_unit_missing += unit.damage
	var target: String = effect.get("target", "")
	if target == "own_leader" or (projected.leader_life_uncapped(p) and effect.get("action", "") == "heal_leader"):
		most_missing = leader_missing
		amount = leader_amount
	elif target == "all_ally_units":
		most_missing = total_unit_missing
	elif target == "ally_or_own_leader":
		if leader_missing > 0 and leader_missing >= maxi(1, leader_amount - 1):
			return true
	var leader_in_danger: bool = (projected.players[p]["leader_hp"] <= 8 and leader_missing >= 2 and target != "all_ally_units")
	return most_missing >= maxi(1, amount - 1) or leader_in_danger


## True when the AI should cast its Encarnação before spending Momentum on the hand. Only the first cast (no tax yet);
## it waits when the cast isn't possible or the table is too dangerous (see _incarnation_rank_against_hand).
static func _untaxed_incarnation_should_come_first(g: GameState, p: int) -> bool:
	if not _incarnation_can_be_cast_now(g, p):
		return false
	if GameState.commander_tax(int(g.players[p]["incarnation"]["casts"])) != 0:
		return false # already cast before: it competes with the hand (see _incarnation_rank_against_hand)
	return not _leader_in_reach_of_enemy_board(g, p) and not _enemy_wall_stands(g, p)


## The Encarnação is castable now, on our own turn with an empty stack and a free slot (the AI never
## banishes its own permanent to make room).
static func _incarnation_can_be_cast_now(g: GameState, p: int) -> bool:
	return g.active == p and g.stack.is_empty() and g.can_cast_incarnation(p) and g.has_free_slot(p) \
		and g.entry_interdiction_index(p, String(g.players[p]["incarnation"].get("card_id", ""))) < 0


## Our Leader may die to one swing of the enemy board: the Momentum is better spent on defense.
static func _leader_in_reach_of_enemy_board(g: GameState, p: int) -> bool:
	return _board_strike_total(g, g.opponent(p)) >= int(g.players[p]["leader_hp"])


## The enemy has a wall: INCARNATION_WALL_MIN_UNITS+ units whose Ataque + Vida add up to
## INCARNATION_WALL_STAT_LIMIT or more. A table of 0/2 tokens is no wall; four 3/4 units are.
static func _enemy_wall_stands(g: GameState, p: int) -> bool:
	var foe_units: Array = g.players[g.opponent(p)]["board"]
	if foe_units.size() < INCARNATION_WALL_MIN_UNITS:
		return false
	var foe_stat_total := 0
	for unit: Card in foe_units:
		foe_stat_total += unit.atk_total() + g.hp_left(unit)
	return foe_stat_total >= INCARNATION_WALL_STAT_LIMIT


## The most Momentum the plays of the hand can spend, paying at most `budget` (a subset of the playable
## cards, by their real cost). The Bateria is ignored: it only pays spells and abilities.
static func _most_momentum_the_hand_can_spend(g: GameState, p: int, budget: int) -> int:
	var reachable := { 0: true } # every total some subset of the hand costs, within the budget
	for card: Card in g.players[p]["hand"]:
		if not g.can_play(p, card.uid):
			continue
		var cost := g.cost_of(p, CardDB.card(card.card_id), card)
		if cost <= 0 or cost > budget:
			continue
		for total: int in reachable.keys():
			if total + cost <= budget:
				reachable[total + cost] = true
	var best := 0
	for total: int in reachable:
		best = maxi(best, total)
	return best


## Where the Encarnação stands in the order of plays: cast before the first hand card whose printed cost is <= the rank.
## -1 = after the whole hand (fallback), INCARNATION_RANK_FIRST = before everything. Rules:
##   - our Leader in reach of the enemy board: -1, the hand defends first;
##   - an enemy wall stands: -1 if the hand can break it (see _hand_can_relieve_the_wall), else first, unless casting it
##     wastes more than INCARNATION_MAX_EXTRA_WASTED_MOMENTUM compared with keeping the Momentum for the hand;
##   - no danger, first or second cast: ranks at its own cost, tying with hand cards of the same cost;
##   - no danger, third cast or more (tax 3+): the hand goes first if its plays can spend that much Momentum, else the Encarnação.
static func _incarnation_rank_against_hand(g: GameState, p: int) -> int:
	if not _incarnation_can_be_cast_now(g, p) or _leader_in_reach_of_enemy_board(g, p):
		return -1
	var cost := g.incarnation_cost(p)
	var momentum := int(g.players[p]["momentum"])
	if _enemy_wall_stands(g, p):
		var momentum_left_unspent_if_hand_goes_first := momentum - _most_momentum_the_hand_can_spend(g, p, momentum)
		var momentum_left_unspent_if_cast_first := (momentum - cost) - _most_momentum_the_hand_can_spend(g, p, momentum - cost)
		if momentum_left_unspent_if_cast_first - momentum_left_unspent_if_hand_goes_first > INCARNATION_MAX_EXTRA_WASTED_MOMENTUM:
			return -1
		# (checked last: it plays the hand on copies of the game, the slowest question the AI asks)
		if _hand_can_relieve_the_wall(g, p):
			return -1
		return INCARNATION_RANK_FIRST
	if GameState.commander_tax(int(g.players[p]["incarnation"]["casts"])) < INCARNATION_HEAVY_TAX:
		return cost
	return -1 if _most_momentum_the_hand_can_spend(g, p, momentum) >= cost else INCARNATION_RANK_FIRST


## True when the hand can answer the enemy wall by itself: one card, or a chain of up to INCARNATION_RELIEF_MAX_CHAIN cards
## (every order tried on copies of the game) leaves the wall below its limit or one of our Provocação units standing to guard.
## True when the game can't be copied: the hand gets the benefit of the doubt.
static func _hand_can_relieve_the_wall(g: GameState, p: int) -> bool:
	var playable_cards: Array = []
	for card: Card in _hand_most_expensive_first(g, p):
		if g.can_play(p, card.uid):
			playable_cards.append(card.uid)
	return _a_chain_relieves_the_wall(g, p, playable_cards, 0, INCARNATION_RELIEF_MAX_CHAIN)


## One step of _hand_can_relieve_the_wall: plays each of `card_uids[first_index..]` on a fresh copy of `g` and looks.
## Each card is tried at most once per chain, in a fixed order.
static func _a_chain_relieves_the_wall(g: GameState, p: int, card_uids: Array, first_index: int, plays_left: int) -> bool:
	if first_index < card_uids.size() and not g.can_preview_copy():
		return true
	for index in range(first_index, card_uids.size()):
		var card := _card_in_hand(g, p, int(card_uids[index]))
		var plan := _plan_card_play(g, p, card) if card != null else { }
		if plan.is_empty():
			continue # not playable here (or not worth playing): this card is no step of a chain
		var preview := _play_plan_on_copy(g, p, card, plan)
		if preview == null:
			continue
		if not _enemy_wall_stands(preview, p) or _a_guard_stands(preview, p):
			return true
		if (plays_left > 1 and _a_chain_relieves_the_wall(preview, p, card_uids, index + 1, plays_left - 1)):
			return true
	return false


static func _card_in_hand(g: GameState, p: int, uid: int) -> Card:
	for card: Card in g.players[p]["hand"]:
		if card.uid == uid:
			return card
	return null


## Settles the questions a play leaves open on a copy (enter tapped, searches, targets on entry) the way the
## AI itself would answer them, so the copy is back in the main phase.
static func _answer_preview_prompts(preview: GameState) -> void:
	for answer_number in PREVIEW_PASS_LIMIT:
		if preview.phase not in ["enter_tapped", "search", "enter_target", "discard"]:
			return
		if step(preview, preview.decider()).is_empty():
			return


## Provocação intercepts only while the defender is ready.
static func _a_guard_stands(g: GameState, p: int) -> bool:
	return g.combat_system().oldest_ready_provocation(p) != null


## Pressure = our Leader is low, or the enemy board outnumbers ours by 2+.
static func _under_pressure(g: GameState, p: int) -> bool:
	return (g.players[p]["leader_hp"] <= 10 or g.players[g.opponent(p)]["board"].size() >= g.players[p]["board"].size() + 2)


## Area removal: worth it when it kills 2+ enemy units for more value than it costs us, or, under real
## pressure, 1+ of them. Never to kill a lone unit while we are comfortable.
static func _sweeper_is_worth_it(g: GameState, p: int, effect: Dictionary) -> bool:
	var killed_enemies := 0
	var net_value := 0
	var hits_own: bool = effect.get("target", "") == "all_units"
	for side in [g.opponent(p), p]:
		if side == p and not hits_own:
			continue
		for unit: Card in g.players[side]["board"]:
			var dies: bool = (
				effect.get("action") == "destroy" or g.damage_after_armor(unit, int(effect.get("amount", 0))) >= g.hp_left(unit)
			)
			if not dies or unit.shield or unit.supreme_shield: # an area effect passes through Escudo Mágico
				continue
			if side == p:
				net_value -= _unit_value(g, unit)
			else:
				killed_enemies += 1
				net_value += _unit_value(g, unit)
	if net_value <= 0:
		return false
	return killed_enemies >= 2 or (killed_enemies >= 1 and _under_pressure(g, p))


## Effects that only come along with a marker effect and are worth nothing alone (Drex: X grows by 1).
const DOT_COMPANION_ACTIONS := ["grow_shared_x"]


## Putting markers on this target changes nothing: the markers it holds already kill it at its next tick
## (GameState reads 2 per Veneno/Sangramento), or it cannot gain any of the statuses
## the effects bring. `dot_effects` are the add_dot effects aimed at it.
static func _dot_is_pointless_on(g: GameState, target_uid: int, dot_effects: Array) -> bool:
	if target_uid < 0:
		if g.dots_already_kill_leader(GameState.LEADER_UID.find(target_uid)):
			return true
		for effect in dot_effects:
			if String(effect.get("dot", "queimadura")) != "queimadura":
				return false
		return true
	var unit := g.find_unit(target_uid)
	if unit == null or g.dots_already_kill_unit(unit):
		return true
	for effect in dot_effects:
		var dot_id := String(effect.get("dot", "queimadura"))
		if dot_id == "queimadura" and int(unit.dot_markers.get(dot_id, 0)) > 0:
			continue
		if bool(effect.get("ignores_immunity", false)) or not g.unit_is_immune_to_dot(unit, dot_id):
			return false
	return true


## True when the enemies that an area or random marker effect (Viprax, Drex) can reach still gain something.
## Aimed effects are judged by _pick_target, so any spec this does not know counts as useful.
static func _dot_effect_has_useful_target(g: GameState, p: int, effect: Dictionary) -> bool:
	var spec := String(effect.get("target", ""))
	if not spec in [
		"all_enemy_units",
		"random_enemy_spread",
		"random_enemy_unit_spread",
		"random_enemy_unit",
		"enemy_unit",
		"enemy_leader",
	]:
		return true
	var foe := g.opponent(p)
	if (spec in ["random_enemy_spread", "enemy_leader"] and not _dot_is_pointless_on(g, GameState.LEADER_UID[foe], [effect])):
		return true
	if spec == "enemy_leader":
		return false
	for unit: Card in g.players[foe]["board"]:
		if g.hp_left(unit) > 0 and not _dot_is_pointless_on(g, unit.uid, [effect]):
			return true
	return false


## The add_dot effects of a list that does nothing else but put markers (companions like Drex's X growth
## allowed), or [] when it has none or also does something else that makes it worth using.
static func _marker_only_effects(effects: Array) -> Array:
	var dot_effects: Array = []
	for effect in effects:
		var action: String = effect.get("action", "")
		if action == "add_dot":
			dot_effects.append(effect)
		elif not action in DOT_COMPANION_ACTIONS:
			return []
	return dot_effects


## An effect list whose whole point is putting markers (a companion like Drex's X growth does not count), and
## where no marker would still land on anything. Spending Momentum or a cost on it would be a pure waste.
static func _dot_only_effects_are_wasted(g: GameState, p: int, effects: Array) -> bool:
	var dot_effects := _marker_only_effects(effects)
	if dot_effects.is_empty():
		return false
	for effect in dot_effects:
		if _dot_effect_has_useful_target(g, p, effect):
			return false
	return true


## Area banish narrowed by unit states (Fulgurvoltz, exhausted or weaker enemies): worth it when it takes at least
## two enemy units, or one while under pressure (it never hits our own side, and Escudo units pass through it).
static func _filtered_banish_is_worth_it(g: GameState, p: int, source: Card, effects: Array) -> bool:
	for effect in effects:
		if (effect.get("action", "") != "banish" or effect.get("target", "") != "all_enemy_units" or not effect.has("unit_state_any")):
			continue
		var banished := 0
		for unit: Card in g.players[g.opponent(p)]["board"]:
			if unit.shield or unit.supreme_shield:
				continue
			if effect["unit_state_any"].any(
				func(state: String) -> bool:
					return GroupTarget.unit_has_state(g, unit, state, source.uid),
			):
				banished += 1
		return banished >= 2 or (banished >= 1 and _under_pressure(g, p))
	return true


## Board reset (Última Badalada): worth it when the stats it takes from the enemy board (plus the enemy
## units it keeps from attacking) clearly outweigh the stats it takes from our own board.
static func _board_reset_is_worth_it(g: GameState, p: int, effect: Dictionary) -> bool:
	var enemy_loss := 0
	var own_loss := 0
	var enemy_units: Array = g.players[g.opponent(p)]["board"]
	for side in [g.opponent(p), p]:
		for unit: Card in g.players[side]["board"]:
			var lost := maxi(0, unit.atk_total() - int(effect.get("atk", 99))) + maxi(0, g.hp_left(unit) - int(effect.get("hp", 99)))
			if side == p:
				own_loss += lost
			else:
				enemy_loss += lost
	return enemy_units.size() >= 2 and enemy_loss - own_loss >= 6


## Reviving only pays when the best unit that could come back is not a throwaway.
static func _revive_is_worth_it(g: GameState, p: int, effects: Array) -> bool:
	for effect in effects:
		var action: String = effect.get("action", "")
		if action != "revive" and action != "revive_pick":
			continue
		var best_cost := -1
		for option in g.revive_options(p, int(effect.get("max_cost", 99))):
			best_cost = maxi(best_cost, int(CardDB.card(option["card_id"]).get("cost", 0)))
		if best_cost < 2 or not g.has_free_slot(p):
			return false
	return true


static func _has_fight(card_data: Dictionary) -> bool:
	for effect in card_data.get("effects", []):
		if effect.get("action") == "fight":
			return true
	return false


## Best fight for a "fight" spell: an ally that kills an enemy unit and survives the fight.
## Returns [ally uid, enemy uid], or [] when no fight is worth it. Armadura counts on both sides.
static func _pick_fight(g: GameState, p: int) -> Array:
	var best_pair: Array = []
	var best_score := 0
	for ally: Card in g.players[p]["board"]:
		for enemy: Card in g.players[g.opponent(p)]["board"]:
			var damage_to_enemy := g.damage_after_armor(enemy, ally.atk_total())
			var damage_to_ally := g.damage_after_armor(ally, enemy.atk_total())
			var kills_enemy := (
				(damage_to_enemy >= enemy.hp_left() or (damage_to_enemy > 0 and g.lethal_touch_on_unit(ally, enemy)))
				and not enemy.shield and not enemy.magic_shield and not enemy.supreme_shield
				and not g.has_kw(enemy, "indestrutivel") and not g.has_kw(enemy, "inabalavel")
			)
			var enemy_lethal := damage_to_ally > 0 and g.lethal_touch_on_unit(enemy, ally)
			var ally_survives := (damage_to_ally < ally.hp_left() and not enemy_lethal) or ally.shield \
				or ally.supreme_shield or g.has_kw(ally, "indestrutivel") or g.has_kw(ally, "inabalavel")
			if kills_enemy and ally_survives:
				var score := enemy.atk_total() + enemy.hp_left()
				if score > best_score:
					best_score = score
					best_pair = [ally.uid, enemy.uid]
	return best_pair


## Sacrifice to destroy: compare complete legal pairs, not an arbitrary payer and target.
static func _pick_sacrifice_destroy(g: GameState, p: int, uid: int) -> Dictionary:
	var best := {}
	var best_gain := 0
	for payer_uid: int in g.extra_cost_payers(p, uid):
		var ally := g.find_unit(payer_uid)
		for target_uid: int in g.activation_targets_for_payer(p, uid, payer_uid):
			var target := g.find_unit(target_uid)
			if g.has_kw(target, "indestrutivel") or target.magic_shield or target.supreme_shield \
					or target.death_ward_armed or g.survival_ward_active(target.owner):
				continue
			var gain := _unit_value(g, target) - _unit_value(g, ally) + 2 - g.repulsao_tax(p, [target_uid])
			if gain > best_gain:
				best_gain = gain
				best = { "payer": payer_uid, "target": target_uid }
	return best


## Additional sacrifice cost: give up the weakest ally, or nobody (0) when every ally is too strong to lose.
static func _pick_sacrifice(g: GameState, p: int) -> int:
	var ally_uids: Array = []
	for unit: Card in g.players[p]["board"]:
		ally_uids.append(unit.uid)
	return _pick_weakest_sacrifice(g, ally_uids)


## A unit this strong is never given up for a sacrifice, not even the only one on the board.
## A favorable trade (a finisher that kills the Leader, or a sacrifice spell that takes a pricier enemy unit) is planned separately.
static func _is_too_strong_to_sacrifice(g: GameState, unit: Card) -> bool:
	return g.atk_of(unit) >= PROTECTED_UNIT_MIN_ATK and unit.hp_total() >= PROTECTED_UNIT_MIN_HP


## The weakest of `option_uids` to give up (lowest _unit_value), skipping the protected strong units. 0 when none is left.
## `forced`: the sacrifice cannot be refused (an enemy Censo de Baixas), so the protection is lifted.
static func _pick_weakest_sacrifice(g: GameState, option_uids: Array, forced := false) -> int:
	var weakest_uid := 0
	var weakest_value := 999
	for uid in option_uids:
		var unit := g.find_unit(int(uid))
		if unit == null or (not forced and _is_too_strong_to_sacrifice(g, unit)):
			continue
		var value := _unit_value(g, unit)
		if value < weakest_value:
			weakest_value = value
			weakest_uid = unit.uid
	return weakest_uid


## Who pays the "pay_one_of" cost of an Ao Ativar (Drex), or 0 when it is not worth paying: the cheapest
## card in hand when there are at least 2 cards (keeps a play for next turn), else a very cheap ally unit.
static func _pick_activation_payer(g: GameState, p: int, unit: Card) -> int:
	var payers: Array = g.extra_cost_payers(p, unit.uid)
	var cheapest_hand_uid := 0
	var cheapest_hand_cost := 999
	for hand_card: Card in g.players[p]["hand"]:
		if not payers.has(hand_card.uid):
			continue
		var hand_cost := int(CardDB.card(hand_card.card_id).get("cost", 0))
		if hand_cost < cheapest_hand_cost:
			cheapest_hand_cost = hand_cost
			cheapest_hand_uid = hand_card.uid
	if cheapest_hand_uid != 0 and g.players[p]["hand"].size() >= 2:
		return cheapest_hand_uid
	for payer_uid in payers:
		var ally := g.find_unit(int(payer_uid))
		if ally != null and _unit_value(g, ally) <= 2:
			return ally.uid
	return 0


## The unit that pays a spell's `extra_cost`, or 0 when nobody is cheap enough to give up.
## Losing Armadura is almost free, so any unit that can pay does. A sacrifice only happens when the
## cheapest eligible unit is not worth much more than the spell it answers (`stack_id`).
static func _pick_extra_cost_payer(g: GameState, p: int, card_data: Dictionary, stack_id: int) -> int:
	var extra_cost: Dictionary = card_data["extra_cost"]
	var cheapest_uid := 0
	var cheapest_value := 999
	for uid in g.valid_targets(p, String(extra_cost["target"])):
		var unit := g.find_unit(int(uid))
		if unit != null and extra_cost["kind"] == "sacrifice" and _is_too_strong_to_sacrifice(g, unit):
			continue
		if unit != null and _unit_value(g, unit) < cheapest_value:
			cheapest_value = _unit_value(g, unit)
			cheapest_uid = unit.uid
	if cheapest_uid == 0 or extra_cost["kind"] != "sacrifice":
		return cheapest_uid
	var answered_cost := 0
	for item in g.stack:
		if item["sid"] == stack_id:
			answered_cost = g.stack_cost(item)
	return cheapest_uid if cheapest_value <= answered_cost + 3 else 0


## The effects of `source` played right when it is cast or enters (spells: on_play, units: on_enter, abilities: no trigger).
## Its later triggers (Ao Sobreviver a Dano, Ao Morrer...) must not decide the target: Ronan's Ao Sobreviver a Dano buff
## once made the AI skip his Ao Entrar damage.
static func _effects_that_use_the_pick(source) -> Array:
	var effects: Array = []
	if not (source is Dictionary):
		return effects
	for effect in source.get("effects", []):
		if effect.get("trigger", "") in ["", "on_play", "on_enter"]:
			effects.append(effect)
	return effects


## True when damage that leaves `unit` alive would make it better (an Ao Sobreviver a Dano buff, e.g. Ronan's +1 Ataque).
## A harmless Ao Sobreviver a Dano (nothing good for the unit) does not count: damaging it is just as fine.
static func _punishes_surviving_damage(unit: Card) -> bool:
	for effect in unit.data().get("effects", []):
		if effect.get("trigger", "") == "on_survive_damage" and effect.get("action", "") in ["buff", "put_counters"]:
			return true
	return false


## Returning one of its own units to the hand (Naelys) only pays off when the unit comes back with an Ao Entrar to repeat,
## so the AI picks the weakest such unit and otherwise declines (0). A token never comes back: it just leaves the game.
static func _pick_bounce_ally(g: GameState, options: Array) -> int:
	var best_uid := 0
	var best_score := 9999
	for uid in options:
		var unit := g.find_unit(uid)
		if unit == null or unit.data().get("token", false):
			continue
		var has_enter_effect := false
		for effect in unit.data().get("effects", []):
			if effect.get("trigger", "") == "on_enter":
				has_enter_effect = true
		if not has_enter_effect:
			continue
		var score := unit.atk_total() + unit.hp_left()
		if score < best_score:
			best_score = score
			best_uid = uid
	return best_uid


## Hostile effects pick the biggest enemy (or the Leader); friendly ones the biggest ally.
## Damage that doesn't kill is worth nothing on a unit with Regeneração (it heals at the start of the next turn, before its owner acts)
## or one that gets stronger from it; on any other unit it stays marked, so it is never skipped.
## `strict` (spells and abilities): that chip damage is only worth its amount (the face is usually better).
## `source` is the card data (or leader ability) whose effects need a target.
## Cancelamento: deny healing to the player by default. A damaged regenerating body can
## be worth denying instead, because its next heal is visible and automatic.
static func _pick_health_plan_target(g: GameState, p: int, card: Card, cd: Dictionary) -> int:
	var enemy := g.opponent(p)
	var options := g.card_targets(p, cd, card)
	var best_uid := 0
	var best_score := 0
	for uid: int in options:
		if uid < 0:
			continue
		var unit := g.find_unit(uid)
		if unit == null or unit.owner != enemy or unit.hp_total() < 4 or unit.hp_left() <= 0 \
				or unit.damage <= 0 or not g.has_kw(unit, "regeneracao") or g.unit_heal_blocked(unit) \
				or unit.magic_shield or unit.supreme_shield:
			continue
		var score := unit.damage * 4 + _unit_value(g, unit)
		if score > best_score:
			best_score = score
			best_uid = uid
	if best_uid != 0:
		return best_uid
	var leader_uid: int = GameState.LEADER_UID[enemy]
	return leader_uid if options.has(leader_uid) and not g.leader_heal_blocked(enemy) else 0


static func _pick_target(g: GameState, p: int, spec: String, source, self_uid := 0, strict := false) -> int:
	if spec == "":
		return 0
	if spec == "enemy_stack": # counter the priciest enemy spell/ability in reach
		var best_stack_id := 0
		var best_cost := -1
		for stack_id in g.card_targets(p, source):
			for item in g.stack:
				if item["sid"] == stack_id and g.stack_cost(item) > best_cost:
					best_cost = g.stack_cost(item)
					best_stack_id = stack_id
		return best_stack_id
	var effects: Array = _effects_that_use_the_pick(source)
	var options := g.valid_targets(p, spec, self_uid, false, effects) # Ponto Final never aims at a unit without enough Veneno
	if source is Dictionary and CardDB.is_equipment(source):
		var equipment_targets: Array = []
		for uid in options:
			var unit := g.find_unit(int(uid))
			if unit != null and unit.has_equipment_room():
				equipment_targets.append(uid)
		options = equipment_targets
	if options.is_empty():
		return 0
	if _has_sacrifice_effect({ "effects": effects }):
		return _pick_weakest_sacrifice(g, options) # Jeff, Eryon, Esther...: the weakest ally goes, never the best one
	if spec == "ally_or_own_leader":
		return _most_damaged(g, p, options, effects)
	if spec == "any_leader":
		return _pick_leader_to_reset_max(g, p, options, effects)
	if spec in ["enemy_artifact", "ally_artifact", "any_artifact"]:
		return _priciest_artifact(g, options)
	if spec in ["enemy_enchantment", "any_enchantment", "any_artifact_or_enchantment"]:
		var best_permanent := 0
		var best_value := -999
		for uid in options:
			var permanent := g.find_enchantment(uid)
			if permanent == null:
				permanent = g.find_equip_artifact(uid)
			if permanent == null:
				permanent = g.find_unit(uid)
			if permanent == null or permanent.owner == p or permanent.has_kw("indestrutivel"):
				continue
			var value := _unit_value(g, permanent) if permanent.zone == "board" else 3 + 2 * int(permanent.data().get("cost", 0))
			if permanent.supreme_shield or permanent.magic_shield:
				value -= 10
			if value > best_value:
				best_value = value
				best_permanent = uid
		return best_permanent
	for effect in effects:
		if effect.get("action") == "return_to_hand" and spec in ["ally_unit", "other_ally_unit"]:
			return _pick_bounce_ally(g, options)
	var friendly := spec in ["ally_unit", "other_ally_unit", "ally_or_own_leader", "ally_fragment_bearer"]
	if not friendly:
		for effect in effects:
			if effect.get("action") in ["buff", "put_counters"]:
				friendly = true
	var marker_effects := _marker_only_effects(effects) # non-empty when the pick only receives markers
	var best_uid := 0
	var best_score := -999
	for uid in options:
		var score := 0
		if not marker_effects.is_empty() and _dot_is_pointless_on(g, int(uid), marker_effects):
			continue # its markers already kill it (or it is immune): a new marker would be wasted
		if uid < 0: # a Leader
			if friendly or uid != GameState.LEADER_UID[g.opponent(p)]:
				continue
			score = 3
			# go face when the damage finishes the enemy Leader
			if not friendly:
				for effect in effects:
					if (effect.get("action") == "damage" and int(effect["amount"]) >= g.players[g.opponent(p)]["leader_hp"]):
						score = 999
		else:
			var unit := g.find_unit(uid)
			var is_mine: bool = unit.owner == p
			if is_mine != friendly:
				continue
			if friendly:
				var buff_effect: Dictionary = { }
				for effect in effects:
					if effect.get("action") in ["buff", "put_counters"]:
						buff_effect = effect
						break
				if not buff_effect.is_empty() and not _buff_target_is_worth_it(g, unit, buff_effect):
					continue
			score = unit.atk_total() + unit.hp_left()
			# prefer damage that actually kills
			if not friendly:
				var hits := false
				var kills := false
				var damage_amount := 0
				for effect in effects:
					if effect.get("action") == "damage":
						hits = true
						var incoming := int(effect.get("amount", 0))
						if effect.get("amount_from", "") == "allied_armor_total":
							# Before a unit enters, include its own printed Armadura; after
							# entering (target prompt), effective armor is already in the board.
							var prospective := 0
							if self_uid == 0 and source is Dictionary and source.get("type", "") == "unit":
								prospective = int(source.get("armor", 0))
							incoming = DamageEffect.allied_armor_damage(g, p, int(effect.get("max_amount", 2147483647)), prospective)
							incoming = g.damage_after_armor(unit, incoming) if incoming > 0 else 0
							if unit.magic_shield or unit.has_kw("indestrutivel"):
								incoming = 0
						damage_amount += incoming
						if incoming >= unit.hp_left() and not unit.shield and not unit.supreme_shield:
							kills = true
				if kills:
					score += 10
				elif hits:
					# Damage that doesn't kill stays marked on the unit, so it is worth doing...
					if unit.has_kw("regeneracao"):
						continue # ...except on Regeneração: it heals at the start of the next turn, before its owner acts
					if _punishes_surviving_damage(unit):
						continue # ...and except on a unit that grows stronger from it (Ao Sobreviver a Dano)
					if strict:
						score = damage_amount + 1 # chip damage from a spell: the face is usually better
				if unit.magic_shield:
					score -= 20 # wasted on Escudo Mágico: any effect we aim at it only breaks it
				if unit.supreme_shield:
					score -= 20 # wasted on Escudo Supremo: it absorbs anything, from any source
		if score > best_score:
			best_score = score
			best_uid = uid
	return best_uid


## Declare profitable attacks, preserving blockers only when they actually prevent counterattack damage.
## Compare zero/one/two copies on the same attacker. Use the actual effect pipeline
## so the shield, life loss and Battery payment are not guessed by the AI.
static func _plan_frenzy(g: GameState, p: int, card: Card) -> Dictionary:
	if g.active != p or not g.stack.is_empty() or not g.can_preview_copy():
		return {}
	var after_blocks := g.phase == "combat" and g.window in ["blockers_response", "end_combat"] \
		and not g.combat_system().damage_dealt
	if not after_blocks and not ((g.phase == "main" and g.step == "main1") \
			or (g.phase == "combat" and g.window == "pre_combat")):
		return {}
	var baseline := _frenzy_combat_read(g, p, after_blocks)
	if baseline["lethal"]:
		return {}
	var second_uid := 0
	for copy: Card in g.players[p]["hand"]:
		if copy.uid != card.uid and copy.card_id == card.card_id:
			second_uid = copy.uid
			break
	var best := {}
	var best_score := -1
	var candidates: Array[Card] = []
	var committed: Array = baseline["attackers"]
	for unit: Card in g.players[p]["board"]:
		if (after_blocks and committed.has(unit.uid)) or (not after_blocks and g.can_attack(unit) and not committed.has(unit.uid)):
			candidates.append(unit)
	candidates.sort_custom(func(a: Card, b: Card): return g.strike_power_of(a) > g.strike_power_of(b))
	for index in mini(candidates.size(), FRENZY_PREVIEW_TARGETS):
		var unit := candidates[index]
		var first := _frenzy_preview_copy(g, after_blocks)
		if first == null:
			continue
		if not _preview_frenzy(first, p, card.uid, unit.uid):
			_release_frenzy_preview(first)
			continue
		var once := _frenzy_combat_read(first, p, after_blocks)
		var first_valid: bool = once["safe"] and once["attackers"].has(unit.uid)
		var first_delta := int(once["face"]) - int(baseline["face"])
		var first_worth: bool = first_valid and (once["lethal"] or first_delta >= _frenzy_gain_needed(baseline, once, unit.uid))
		var score := first_delta if first_worth else -1
		if first_valid and once["lethal"]:
			_release_frenzy_preview(first)
			return {"target": unit.uid, "second_target": 0}
		# Evaluate the pair even when one copy isn't worth it, but in that case only
		# allow the pair when it wins. Do not spend for a merely bigger nonlethal hit.
		var twice := {}
		if second_uid != 0:
			var second := _frenzy_preview_copy(first, after_blocks)
			if second != null:
				if _preview_frenzy(second, p, second_uid, unit.uid):
					twice = _frenzy_combat_read(second, p, after_blocks)
				_release_frenzy_preview(second)
		_release_frenzy_preview(first)
		if not twice.is_empty() and twice["safe"] and twice["attackers"].has(unit.uid):
			if twice["lethal"]:
				score = 100000 + int(twice["face"])
			elif first_worth and int(twice["face"]) - int(once["face"]) >= _frenzy_gain_needed(once, twice, unit.uid):
				score = int(twice["face"]) - int(baseline["face"])
		if score > best_score:
			best_score = score
			best = {"target": unit.uid, "second_target": 0}
	return best


static func _release_frenzy_preview(preview: GameState) -> void:
	# Preview systems reference their GameState; release the cycles after each simulation.
	preview._bus = null
	preview._stack_system = null
	preview._combat_system = null


static func _frenzy_preview_copy(g: GameState, after_blocks: bool) -> GameState:
	var preview := g.preview_copy()
	if preview == null or not after_blocks:
		return preview
	# The general preview copies GameState but deliberately rebuilds its combat system.
	# Retain the current declaration/blocks when evaluating a trick during combat.
	var source := g.combat_system()
	var dest := preview.combat_system()
	dest.declared_attackers.assign(source.declared_attackers)
	dest.block_assignments = source.block_assignments.duplicate(true)
	dest.blocker_assignments = source.blocker_assignments.duplicate(true)
	dest.blocker_orders = source.blocker_orders.duplicate(true)
	dest.provocation_attackers = source.provocation_attackers.duplicate(true)
	dest.combat_block_counts = source.combat_block_counts.duplicate(true)
	dest.damage_assignments = source.damage_assignments.duplicate(true)
	return preview


static func _preview_frenzy(g: GameState, p: int, card_uid: int, target: int) -> bool:
	if not g.can_play(p, card_uid) or g.play_card(p, card_uid, target).is_empty():
		return false
	_resolve_preview_stack(g)
	return g.stack.is_empty() and g.find_unit(target) != null and int(g.players[p]["leader_hp"]) > 0


static func _frenzy_gain_needed(before: Dictionary, after: Dictionary, uid: int) -> int:
	var gains_kill: bool = after["kills"].has(uid) and not before["kills"].has(uid)
	var worsens_survival: bool = after["losses"].has(uid) and not before["losses"].has(uid)
	return FRENZY_MIN_FACE_GAIN - int(gains_kill and not worsens_survival)


static func _frenzy_combat_read(g: GameState, p: int, after_blocks: bool) -> Dictionary:
	var enemy := g.opponent(p)
	var combat := g.combat_system()
	var uids: Array = combat.declared_attackers if after_blocks else _attack_plan(g, p)
	var blockers := _combat_ready_blockers(g, enemy)
	var attackers: Array[Card] = []
	var kills := {}
	var losses := {}
	var committed_face := 0
	for uid in uids:
		var unit := g.find_unit(int(uid))
		if unit == null:
			continue
		attackers.append(unit)
		var possible: Array[Card] = []
		if after_blocks:
			for blocker_uid in combat.block_assignments.get(uid, []):
				var blocker := g.find_unit(int(blocker_uid))
				if blocker != null:
					possible.append(blocker)
		else:
			var mandatory := combat.oldest_ready_provocation(enemy, combat.individual_blocker_minimum(unit), unit)
			for blocker: Card in blockers:
				if blocker == mandatory or combat.can_reach(blocker, unit):
					possible.append(blocker)
			if mandatory == null and combat.intimidation_shortfall(unit, possible) > 0:
				possible.clear()
		var forecast := _trample_block_forecast(g, unit, possible, after_blocks)
		if forecast.y > 0:
			kills[uid] = true
		if after_blocks:
			var back := 0
			var touch := false
			for blocker: Card in possible:
				if combat.strike_step(unit) > combat.strike_step(blocker) and forecast.y > 0:
					continue
				var hit := g.damage_after_armor(unit, g.strike_power_of(blocker))
				back += hit
				touch = touch or (hit > 0 and g.has_kw(blocker, "toque_letal"))
			if not (unit.shield or unit.supreme_shield or g.has_kw(unit, "indestrutivel")) and (touch or back >= g.hp_left(unit)):
				losses[uid] = true
			var was_blocked: bool = not (combat.block_assignments.get(uid, []) as Array).is_empty()
			if not possible.is_empty() or not was_blocked or combat.attack_tramples(unit):
				committed_face += forecast.x
		elif _worst_exchange(g, unit) < 0:
			losses[uid] = true
	var face := committed_face if after_blocks else _guaranteed_face_damage(g, p, attackers)
	if g.combat_reflect_owners.has(enemy) or (int(g.players[enemy]["damage_negated_left"]) > 0 \
			and g.turn <= int(g.players[enemy]["damage_negated_until"])):
		face = 0
	var lethal := face >= int(g.players[enemy]["leader_hp"]) and not g.survival_ward_active(enemy) \
		and not g.leader_is_undying(enemy) and g._lethal_ward_of(enemy) == null
	var reply := _next_combat_attackers(g, enemy)
	var unavailable := uids.duplicate()
	for uid in losses:
		if not unavailable.has(uid):
			unavailable.append(uid)
	var counter := _projected_counterattack(g, p, reply, unavailable, losses)
	return {"face": face, "lethal": lethal, "safe": lethal or counter < int(g.players[p]["leader_hp"]),
		"attackers": uids, "kills": kills, "losses": losses}


static func _try_attack(g: GameState, p: int) -> Array:
	var chosen := _attack_plan(g, p)
	if chosen.is_empty():
		return []
	var combat := g.combat_system()
	var seen := {}
	for uid in combat.selected_attackers:
		seen[uid] = true
	for uid in chosen:
		if not seen.has(uid):
			combat.selected_attackers.append(uid)
			seen[uid] = true
	combat.selected_attackers.assign(_order_into_provocation(g, p, combat.selected_attackers))
	return g.declare_attackers(p)


## Keep the chosen attackers and the original order on ties. Probe only when a ready defender
## can intercept, and only a fixed number of permutations regardless of board size.
const PROVOCATION_ORDER_BUDGET := 8

static func _order_into_provocation(g: GameState, p: int, order: Array[int]) -> Array[int]:
	var combat := g.combat_system()
	if order.size() < 2 or not g.can_preview_copy():
		return order
	var relevant := false
	for uid in order:
		var attacker := g.find_unit(uid)
		if attacker != null and combat.oldest_ready_provocation(g.opponent(p), combat.individual_blocker_minimum(attacker), attacker) != null:
			relevant = true
			break
	if not relevant:
		return order
	var options: Array = [order]
	var reversed := order.duplicate()
	reversed.reverse()
	options.append(reversed)
	# Try both a different lead and a different follower on small boards. On larger boards
	# spend the fixed budget on alternates at the front, where interception can change.
	for i in range(1, mini(order.size(), PROVOCATION_ORDER_BUDGET - 1)):
		var alternate := order.duplicate()
		alternate.push_front(alternate.pop_at(i))
		if not options.has(alternate):
			options.append(alternate)
		if order.size() <= 3:
			alternate = alternate.duplicate()
			alternate.reverse()
			if not options.has(alternate):
				options.append(alternate)
	var best := order
	var baseline := _preview_order_into_provocation(g, p, order)
	if baseline < 0:
		return order
	var best_damage := baseline
	for i in range(1, mini(options.size(), PROVOCATION_ORDER_BUDGET)):
		var candidate: Array[int] = options[i]
		var damage := _preview_order_into_provocation(g, p, candidate)
		if damage > best_damage:
			best_damage = damage
			best = candidate
	return best


## Use the same interception, strike waves, barriers and overflow as live combat. Unseen cards
## and live RNG are not used for the decision. No hand reactions are assumed in these previews.
static func _preview_order_into_provocation(g: GameState, p: int, order: Array[int]) -> int:
	var preview := _neural_public_preview(g, p)
	if preview == null:
		return -1
	var combat := preview.combat_system()
	combat.selected_attackers.assign(order)
	var result := -1
	var enemy := g.opponent(p)
	if combat.declare_attackers(p):
		var before_damage: int = preview.players[enemy]["leader_hp"]
		for i in 24:
			if combat.damage_dealt:
				result = before_damage - int(preview.players[enemy]["leader_hp"])
				if int(preview.players[p]["leader_hp"]) <= 0 and int(preview.players[enemy]["leader_hp"]) > 0:
					result = -1
				break
			if preview.phase != "combat":
				break # unresolved player choice; do not guess a result
			var acting := preview.decider()
			if combat.in_blockers_window(acting):
				_try_block(preview, acting)
			elif combat.in_damage_assignment_window(acting):
				if not combat.confirm_damage_assignments(acting):
					break
			else:
				preview.pass_priority(acting)
	_release_frenzy_preview(preview)
	return result


static func _attack_plan(g: GameState, p: int) -> Array[int]:
	var enemy := g.opponent(p)
	var enemy_hp: int = g.players[enemy]["leader_hp"]
	var ready: Array[Card] = []
	for unit: Card in g.players[p]["board"]:
		if g.can_attack(unit) and g.strike_power_of(unit) > 0:
			ready.append(unit)
	var chosen: Array[int] = []
	for forced_uid: int in g.forced_attackers(p):
		chosen.append(forced_uid)
	if ready.is_empty() and chosen.is_empty():
		return []
	var face_power := _guaranteed_face_damage(g, p, ready)
	var all_in := face_power >= enemy_hp
	var hit_cache := {}
	for unit in ready:
		hit_cache[unit.uid] = _unblocked_hit(g, unit)
	ready.sort_custom(func(a: Card, b: Card): return hit_cache[a.uid] > hit_cache[b.uid])
	# On a guaranteed lethal swing the exchange/counterattack estimates cannot change the decision.
	if all_in:
		var seen := {}
		for uid in chosen:
			seen[uid] = true
		for unit in ready:
			if not seen.has(unit.uid):
				chosen.append(unit.uid)
				seen[unit.uid] = true
		return chosen
	var burn_reach := maxi(_burn_reach(g, p, g.budget(p, false)), _burn_reach(g, p, _next_turn_plain_budget(g, p)))
	var rush: bool = face_power > 0 and enemy_hp - burn_reach <= face_power * int(AIProfile.of_player(g, p)["rush_turns"])
	var return_attackers := _next_combat_attackers(g, enemy)
	var leader_hp := int(g.players[p]["leader_hp"])
	var held_damage := _projected_counterattack(g, p, return_attackers, chosen)
	var trample_blockers: Array[Card] = []
	var trample_blockers_loaded := false
	for attacker in ready:
		if chosen.has(attacker.uid):
			continue
		var chosen_with := chosen.duplicate()
		chosen_with.append(attacker.uid)
		var tapped_damage := _projected_counterattack(g, p, return_attackers, chosen_with)
		var prevented := maxi(0, tapped_damage - held_damage)
		var worst := _worst_exchange(g, attacker)
		var worth := false
		if prevented > 0 and tapped_damage >= leader_hp:
			# Don't spend a blocker that improves our survival just to take a nonlethal swing.
			worth = false
		elif worst == NO_BLOCK:
			worth = rush or _free_hit_outweighs_defense(g, p, attacker, burn_reach, prevented)
		else:
			# A battery-powered attack ping is guaranteed to choose a living foe, but not a particular one.
			# Value the expected chip conservatively; never override the survival guard above.
			var attack_ping := 0
			for effect: Dictionary in attacker.data().get("effects", []):
				var fee := int(effect.get("battery_cost", 0))
				if effect.get("trigger", "") == "on_attack" and effect.get("target", "") == "random_enemy_unit" and fee > 0 and int(g.players[p]["battery"]) >= fee and not g.players[enemy]["board"].is_empty():
					attack_ping = maxi(attack_ping, int(effect.get("amount", 0)))
			worth = worst + attack_ping >= 0
			if not worth and g.combat_system().attack_tramples(attacker):
				if not trample_blockers_loaded:
					trample_blockers = _combat_ready_blockers(g, enemy)
					trample_blockers_loaded = true
				var forecast := _trample_block_forecast(g, attacker, trample_blockers)
				var minimum := TRAMPLE_TRADE_MIN_DAMAGE if forecast.y > 0 else TRAMPLE_LOSS_MIN_DAMAGE
				worth = forecast.x >= minimum + prevented
		if worth:
			chosen.append(attacker.uid)
			held_damage = tapped_damage
	# One additional candidate, not a search over attacker subsets. A blocker
	# that would win every separate duel cannot block every attacker at once.
	if ready.size() >= 3 and ready.size() > chosen.size() and face_power >= OVERLOAD_MIN_EXTRA_DAMAGE:
		if not trample_blockers_loaded:
			trample_blockers = _combat_ready_blockers(g, enemy)
		if not trample_blockers.is_empty() and ready.size() - trample_blockers.size() >= 2:
			var kept: Array[Card] = []
			var swing := chosen.duplicate()
			var exposed := {}
			for attacker in ready:
				if chosen.has(attacker.uid):
					kept.append(attacker)
				else:
					swing.append(attacker.uid)
				# Even a Prontidão attacker could die in a block: don't rely on it
				# to survive on defense when justifying this extra aggression.
				exposed[attacker.uid] = true
			var current_face := 0 if kept.is_empty() else _guaranteed_face_damage(g, p, kept)
			var damage_needed := OVERLOAD_MIN_EXTRA_DAMAGE + OVERLOAD_EXTRA_BLOCKER_COST * (trample_blockers.size() - 1)
			if face_power - current_face >= damage_needed:
				var return_damage := _projected_counterattack(g, p, return_attackers, swing, exposed)
				if return_damage * 2 >= leader_hp:
					damage_needed += maxi(0, return_damage - held_damage)
				if return_damage < leader_hp and face_power - current_face >= damage_needed:
					return swing
	return chosen


static func _free_hit_outweighs_defense(g: GameState, p: int, attacker: Card, burn_reach: int, prevented: int) -> bool:
	if not _is_engine(attacker):
		return true
	var hit := _unblocked_hit(g, attacker)
	return int(g.players[g.opponent(p)]["leader_hp"]) - hit <= burn_reach or hit > prevented


static func _face_hit_is_acceptable(g: GameState, p: int, attacker: Card, burn_reach: int) -> bool:
	var reply := _next_combat_attackers(g, g.opponent(p))
	var held := _projected_counterattack(g, p, reply, [])
	var tapped := _projected_counterattack(g, p, reply, [attacker.uid])
	var prevented := maxi(0, tapped - held)
	return (prevented == 0 or tapped < int(g.players[p]["leader_hp"])) and _free_hit_outweighs_defense(g, p, attacker, burn_reach, prevented)


## Current tapped state and summoning sickness don't survive the enemy's next upkeep.
## Their own frozen/stun marks do; they only decay at the end of their turn.
static func _next_combat_attackers(g: GameState, enemy: int) -> Array[Card]:
	var ready: Array[Card] = []
	if g.players[enemy]["attack_ban_turns"].has(g.turn + 1):
		return ready
	for unit: Card in g.players[enemy]["board"]:
		if unit.is_frozen() or unit.is_stunned() or g.has_creature_seal(unit.uid) or g.has_kw(unit, "prudencia"):
			continue
		if g.has_kw(unit, "inerte") and not g.inert_combat_override_active(unit):
			continue
		if g.strike_power_of(unit) > 0:
			ready.append(unit)
	return ready


static func _projected_counterattack(g: GameState, p: int, reply: Array[Card], chosen_attackers: Array, lost_blockers: Dictionary = {}) -> int:
	if reply.is_empty():
		return 0
	var blockers: Array[Card] = []
	for blocker: Card in g.players[p]["board"]:
		if lost_blockers.has(blocker.uid):
			continue
		var taps_on_attack := chosen_attackers.has(blocker.uid) and not g.has_kw(blocker, "prontidao")
		if not blocker.exhausted and not taps_on_attack and g.combat_system().unit_can_block(blocker):
			blockers.append(blocker)
	return _face_after_blocks(g, reply, blockers, true)

## Returned by _worst_exchange when no enemy unit can block the attacker.
const NO_BLOCK := 1000


## The worst result `attacker` can get from a block: the lowest _exchange_score over the enemy units that are
## untapped, able to block and able to reach it (NO_BLOCK when there are none).
static func _worst_exchange(g: GameState, attacker: Card) -> int:
	var combat := g.combat_system()
	var provoke := combat.oldest_ready_provocation(g.opponent(attacker.owner), combat.individual_blocker_minimum(attacker), attacker)
	if provoke != null:
		return _exchange_score(g, attacker, provoke)
	var worst := NO_BLOCK
	var available: Array[Card] = []
	for blocker: Card in g.players[g.opponent(attacker.owner)]["board"]:
		if blocker.exhausted or not combat.unit_can_block(blocker) or not combat.can_reach(blocker, attacker):
			continue
		available.append(blocker)
	# Intimidação: nobody can block it unless the available blockers add up to enough ATK together
	if combat.intimidation_shortfall(attacker, available) > 0:
		return NO_BLOCK
	for blocker: Card in available:
		# a lone blocker too weak for Intimidação cannot block; only a group of them could (judged as a neutral exchange)
		if combat.intimidation_shortfall(attacker, [blocker]) > 0:
			worst = mini(worst, 0)
			continue
		worst = mini(worst, _exchange_score(g, attacker, blocker))
	return worst


## What `attacker` gains (positive) or loses (negative) when `blocker` blocks it. Strikes follow Rapidez: a faster
## attacker that kills the blocker takes nothing back.
static func _exchange_score(g: GameState, attacker: Card, blocker: Card) -> int:
	var damage_to_blocker := (0
		if blocker.shield or blocker.supreme_shield
		else g.damage_after_armor(blocker, g.strike_power_of(attacker)))
	var kills_blocker := damage_to_blocker >= g.hp_left(blocker)
	var strikes_first := attacker.rapidez_total() > blocker.rapidez_total()
	var damage_back := (
		0
		if attacker.shield or attacker.supreme_shield or (kills_blocker and strikes_first)
		else g.damage_after_armor(attacker, g.strike_power_of(blocker))
	)
	var attacker_dies := damage_back >= g.hp_left(attacker)
	var blocker_value := _unit_value(g, blocker)
	var attacker_value := _unit_value(g, attacker)
	# a Roubo de Vida blocker heals its player with the blow it strikes back (it never lands if we kill it first)
	var enemy_heal := mini(damage_back, g.hp_left(attacker)) if g.has_kw(blocker, "roubo_de_vida") else 0
	if kills_blocker and not attacker_dies:
		return blocker_value + FREE_KILL_BONUS - enemy_heal
	if kills_blocker and attacker_dies:
		return blocker_value - attacker_value + 1 - enemy_heal # a trade: only worth it against something more valuable
	if attacker_dies:
		return -attacker_value - enemy_heal
	return -enemy_heal


## The whole block declaration, then the confirmation (the defender's only action in the blockers window).
# Limits apply only to optional pair forecasts; no board copies or trigger simulations.
const BLOCK_PAIR_BUDGET := 84
const BLOCK_PAIR_ROLE_LIMIT := 3

class BlockBody:
	var uid: int
	var hp: int
	var atk: int
	var power: int
	var speed: int
	var armor: int
	var value: int
	var shields: int
	var touch: bool
	var doubles: bool
	var indestructible: bool
	var preemptive_blocker_damage: bool
	var profile: String

static func _block_body(g: GameState, c: Card, cache: Dictionary) -> BlockBody:
	if cache.has(c.uid):
		return cache[c.uid]
	var body := BlockBody.new()
	body.uid = c.uid
	body.hp = g.hp_left(c)
	body.atk = maxi(0, g.atk_of(c))
	body.power = g.strike_power_of(c)
	body.speed = g.combat_system().strike_step(c)
	body.armor = g.armor_of(c)
	body.value = _unit_value(g, c)
	body.shields = int(c.shield) + int(c.supreme_shield)
	body.touch = g.has_kw(c, "toque_letal")
	body.doubles = g.combat_system().has_double_strike(c)
	body.indestructible = g.has_kw(c, "indestrutivel")
	body.preemptive_blocker_damage = g.combat_system().preemptive_blocker_damage(c)
	body.profile = str([body.hp, body.atk, body.power, body.speed, body.armor, body.value,
		body.shields, body.touch, body.doubles, body.indestructible, body.preemptive_blocker_damage])
	cache[c.uid] = body
	return body


## Evaluate direct blows in one lane only, without effects, random crits or mutable GameState.
## Return face damage and the net value of the units lost.
static func _block_exchange(a: BlockBody, first: BlockBody, second: BlockBody, tramples: bool) -> Vector2i:
	var bodies: Array[BlockBody] = [a, first]
	if second != null:
		bodies.append(second)
	var hp := PackedInt32Array()
	var shields := PackedInt32Array()
	for body in bodies:
		hp.append(body.hp)
		shields.append(body.shields)
	var face := 0
	var has_second := a.doubles or first.doubles or (second != null and second.doubles)
	for round_index in range(2 if has_second else 1):
		for speed: int in CombatSystem.STRIKE_STEPS:
			if hp[0] <= 0:
				break
			var returns := 0
			for index in range(1, bodies.size()):
				var b := bodies[index]
				if hp[index] > 0 and b.speed == speed and (round_index == 0 or a.doubles or b.doubles):
					returns |= 1 << index
			if round_index == 0 and speed == CombatSystem.STRIKE_STEPS[0] and a.preemptive_blocker_damage:
				for index in range(1, bodies.size()):
					if hp[index] > 0:
						_apply_block_hit(bodies[index], index, a.power, a.touch, hp, shields)
			var attack_wave: bool = a.speed == speed and (round_index == 0 or a.doubles)
			if a.speed == speed and round_index == 1 and not a.doubles:
				attack_wave = (hp[1] > 0 and first.doubles) or (second != null and hp[2] > 0 and second.doubles)
			if attack_wave:
				var power := a.power
				for index in range(1, bodies.size()):
					var b := bodies[index]
					if hp[index] <= 0 or (round_index == 1 and not a.doubles and not b.doubles):
						continue
					var lethal := 1 if a.touch else b.hp
					var later := index == 1 and second != null and hp[2] > 0 and (round_index == 0 or a.doubles or second.doubles)
					var hit := mini(power, lethal) if tramples or later else power
					power -= hit
					_apply_block_hit(b, index, hit, a.touch, hp, shields)
				if tramples and (round_index == 0 or a.doubles):
					face += power
			# Same-Rapidez blows land together, even from a blocker just reduced to zero.
			for index in range(1, bodies.size()):
				if returns & (1 << index):
					var b := bodies[index]
					_apply_block_hit(a, 0, b.power, b.touch, hp, shields)
	var exchange := a.value if hp[0] <= 0 else 0
	for index in range(1, bodies.size()):
		if hp[index] <= 0:
			exchange -= bodies[index].value
	return Vector2i(face, exchange)


static func _apply_block_hit(body: BlockBody, index: int, hit: int, touch: bool, hp: PackedInt32Array, shields: PackedInt32Array) -> void:
	if hit <= 0 or body.indestructible:
		return
	if shields[index] > 0:
		shields[index] -= 1
		return
	hp[index] = 0 if touch else hp[index] - maxi(1, hit - body.armor)


static func _block_plan_score(forecast: Vector2i, others: int, life: int, unblocked: int, count: int) -> int:
	var stopped := unblocked - forecast.x
	var score := 3 * forecast.y + stopped - count
	if others + unblocked >= life:
		# A line that survives wins before any trade. If every option is lethal, reduce the damage.
		score += 12 * stopped + (100000 if others + forecast.x < life else 0)
	return score


static func _keep_block_role(pool: Array[int], uid: int, ranks: Dictionary, role: int) -> void:
	var key: int = ranks[uid][role]
	var index := pool.size()
	while index > 0 and key > int(ranks[pool[index - 1]][role]):
		index -= 1
	if index < BLOCK_PAIR_ROLE_LIMIT:
		pool.insert(index, uid)
		if pool.size() > BLOCK_PAIR_ROLE_LIMIT:
			pool.pop_back()


## Rank crowded boards with cheap, cached reads. Aura/strike-cap evaluation runs only for the shortlist.
static func _shortlist_blockers(g: GameState, choices: Array[int], defenders: Dictionary, ranks: Dictionary, intimidation: bool) -> Array[int]:
	if choices.size() <= BLOCK_PAIR_ROLE_LIMIT * 3:
		return choices
	var retaliators: Array[int] = []
	var tanks: Array[int] = []
	var cheap: Array[int] = []
	for uid in choices:
		if not ranks.has(uid):
			var unit: Card = defenders[uid]
			var atk := maxi(0, g.atk_of(unit))
			var strike := 0 if g.has_kw(unit, "pacifista") else atk
			var speed := unit.rapidez_total()
			var touch_bonus := 64 * int(strike > 0 and g.has_kw(unit, "toque_letal"))
			var bulk := g.hp_left(unit) * 3 + unit.armor_total() + 4 * (int(unit.shield) + int(unit.supreme_shield))
			ranks[uid] = Vector4i(strike * 8 + speed + touch_bonus, bulk, -_unit_value(g, unit), atk * 8 + speed)
		_keep_block_role(retaliators, uid, ranks, 3 if intimidation else 0)
		_keep_block_role(tanks, uid, ranks, 1)
		_keep_block_role(cheap, uid, ranks, 2)
	var out: Array[int] = []
	for i in range(retaliators.size()):
		for pool in [retaliators, tanks, cheap]:
			if not out.has(pool[i]):
				out.append(pool[i])
	return out


## Process dangerous attacks first. Compare no block, singles and a bounded shortlist of pairs.
static func _try_block(g: GameState, p: int) -> Array:
	var combat := g.combat_system()
	if not combat.in_blockers_window(p):
		return []
	var events: Array = []
	var attackers: Array = []
	var cache := {}
	var ranks := {}
	var defenders := {}
	for blocker: Card in g.players[p]["board"]:
		defenders[blocker.uid] = blocker
	var incoming := {}
	var unblocked_total := 0
	var pairs_left := BLOCK_PAIR_BUDGET
	for attacker_uid in combat.declared_attackers:
		var attacker := g.find_unit(int(attacker_uid))
		if attacker == null:
			continue
		attackers.append(attacker)
		var damage := _estimated_blocked_face_damage(g, attacker)
		incoming[attacker.uid] = damage
		unblocked_total += damage
	attackers.sort_custom(func(a: Card, b: Card): return int(incoming[a.uid]) > int(incoming[b.uid]))
	var life: int = g.players[p]["leader_hp"]
	for attacker: Card in attackers:
		if not (combat.block_assignments.get(attacker.uid, []) as Array).is_empty():
			continue # Provocation was assigned by the engine; do not alter mandatory interceptions.
		var unblocked: int = incoming[attacker.uid]
		if unblocked <= 0:
			continue
		var others := unblocked_total - unblocked
		var lethal := unblocked_total >= life
		var individual_minimum := combat.individual_blocker_minimum(attacker)
		var intimidates := individual_minimum > 0 or g.has_kw(attacker, "intimidacao")
		var tramples := combat.attack_tramples(attacker)
		var a := _block_body(g, attacker, cache)
		var choices := combat.block_candidates_for(attacker.uid, p)
		var shortlist: Array[BlockBody] = []
		for uid in _shortlist_blockers(g, choices, defenders, ranks, intimidates):
			shortlist.append(_block_body(g, defenders[uid], cache))
		var best := Vector2i(unblocked, 0)
		var best_score := _block_plan_score(best, others, life, unblocked, 0)
		var best_first := 0
		var best_second := 0
		var single_cache := {}
		for b in shortlist:
			if intimidates and b.atk < (individual_minimum if individual_minimum > 0 else CombatSystem.INTIMIDATE_ATK_TOTAL):
				continue
			if not single_cache.has(b.profile):
				single_cache[b.profile] = _block_exchange(a, b, null, tramples)
			var forecast: Vector2i = single_cache[b.profile]
			var score := _block_plan_score(forecast, others, life, unblocked, 1)
			if score > best_score:
				best = forecast
				best_score = score
				best_first = b.uid
		# No pair can improve on removing the attacker for free with zero damage to face.
		if pairs_left > 0 and shortlist.size() > 1 and not (best.x == 0 and best.y == a.value):
			var pair_profiles := {}
			for i in shortlist.size() - 1:
				for j in range(i + 1, shortlist.size()):
					if pairs_left <= 0:
						break
					var b := shortlist[i]
					var c := shortlist[j]
					if individual_minimum > 0 and maxi(b.atk, c.atk) < individual_minimum:
						continue
					if individual_minimum == 0 and intimidates and b.atk + c.atk < CombatSystem.INTIMIDATE_ATK_TOTAL:
						continue
					if not lethal and not (intimidates and best_first == 0):
						# An extra body is not needed just to absorb a nonlethal hit unless it improves the trade.
						var max_return := b.power + c.power
						if a.doubles or b.doubles or c.doubles:
							max_return *= 2
						var any_touch := (b.touch and b.power > 0) or (c.touch and c.power > 0)
						if a.indestructible or (not any_touch and max_return < a.hp):
							continue
					var profiles := [b.profile, c.profile]
					profiles.sort()
					var pair_key := String(profiles[0]) + ":" + String(profiles[1])
					if pair_profiles.has(pair_key):
						continue
					pair_profiles[pair_key] = true
					pairs_left -= 1
					var forward := _block_exchange(a, b, c, tramples)
					var reverse := forward if b.profile == c.profile else _block_exchange(a, c, b, tramples)
					# The attacker chooses the order: plan around the worse outcome for us.
					var forward_score := _block_plan_score(forward, others, life, unblocked, 2)
					var reverse_score := _block_plan_score(reverse, others, life, unblocked, 2)
					var score := mini(forward_score, reverse_score)
					if score > best_score:
						best_score = score
						best = Vector2i(maxi(forward.x, reverse.x), mini(forward.y, reverse.y))
						best_first = b.uid
						best_second = c.uid
		if best_first == 0:
			# Preserve the rare lethal Intimidation fallback when three or more bodies are needed.
			if lethal and intimidates and individual_minimum == 0:
				unblocked_total -= _block_intimidator_as_group(g, p, attacker, choices, events)
			continue
		var assigned := g.assign_blocker(p, attacker.uid, best_first)
		if assigned.is_empty():
			continue
		events.append_array(assigned)
		if best_second > 0:
			var extra := g.assign_blocker(p, attacker.uid, best_second)
			events.append_array(extra)
			if extra.is_empty():
				best.x = _estimated_blocked_face_damage(g, attacker)
		unblocked_total = others + best.x
	for short_uid in combat.short_blocked_attackers():
		for blocker_uid in (combat.block_assignments.get(short_uid, []) as Array).duplicate():
			events.append_array(g.unassign_blocker(p, int(blocker_uid), short_uid))
	events.append_array(g.confirm_blockers(p))
	return events


## Estimate trampling damage through assigned blockers, including a second strike.
static func _estimated_blocked_face_damage(g: GameState, attacker: Card) -> int:
	var combat := g.combat_system()
	var assigned: Array = combat.block_assignments.get(attacker.uid, [])
	if assigned.is_empty():
		return _unblocked_hit(g, attacker)
	if not combat.attack_tramples(attacker):
		return 0
	var hp_total := 0
	for uid in assigned:
		var unit := g.find_unit(int(uid))
		if unit != null:
			hp_total += g.hp_left(unit)
	return maxi(0, _unblocked_hit(g, attacker) - hp_total)


## A lethal attack with Intimidação that no single blocker can take: the strongest candidates block it together
## until their ATK adds up. Nothing is assigned when they cannot reach the total. Returns the damage stopped.
static func _block_intimidator_as_group(g: GameState, p: int, attacker: Card, candidates: Array, events: Array) -> int:
	var combat := g.combat_system()
	var pool: Array[Card] = []
	for blocker_uid in candidates:
		var unit := g.find_unit(int(blocker_uid))
		if unit != null:
			pool.append(unit)
	if combat.intimidation_shortfall(attacker, pool) > 0:
		return 0
	pool.sort_custom(func(a: Card, b: Card): return g.atk_of(a) > g.atk_of(b))
	var group: Array[Card] = []
	for unit: Card in pool:
		group.append(unit)
		if combat.intimidation_shortfall(attacker, group) == 0:
			break
	var hp_total := 0
	for unit: Card in group:
		events.append_array(g.assign_blocker(p, attacker.uid, unit.uid))
		hp_total += g.hp_left(unit)
	var overflow := maxi(0, _unblocked_hit(g, attacker) - hp_total) if combat.attack_tramples(attacker) else 0
	return maxi(0, _unblocked_hit(g, attacker) - overflow)


## How much a unit is worth keeping (or killing): its stats on the board, what was paid for it,
## and a bonus for engines, whose effects keep paying off while they live.
static func _unit_value(g: GameState, unit: Card) -> int:
	var value := g.atk_of(unit) + g.hp_left(unit) + int(unit.data().get("cost", 0))
	if _is_engine(unit):
		value += 4
	return value


## Don't spend a single-target buff on a throwaway body unless it changes a high-value combat or saves
## the Leader from a lethal attack. Broad all-unit buffs are handled separately and aren't filtered here.
static func _buff_target_is_worth_it(g: GameState, unit: Card, effect: Dictionary) -> bool:
	if (effect.get("temp", false) or int(effect.get("critico_temp", 0)) > 0) \
			and not _temporary_buff_allows_sick_unit_trade(g, unit, effect):
		return false
	var counters := int(effect.get("amount", 1)) if effect.get("action") == "put_counters" else 0
	var atk_gain := counters + int(effect.get("atk", 0)) + int(effect.get("atk_temp", 0))
	var hp_gain := counters + int(effect.get("hp", 0)) + int(effect.get("hp_temp", 0))
	var enemy: int = g.opponent(unit.owner)
	var leader_hp: int = int(g.players[unit.owner]["leader_hp"])
	var enemy_strike := _board_strike_total(g, enemy)
	var lethal_risk := enemy_strike >= leader_hp
	var gains_taunt: bool = (effect.get("keywords", []) as Array).has("provocacao")
	if lethal_risk and (gains_taunt or (g.has_kw(unit, "provocacao") and hp_gain > 0)):
		return true
	# Pacifistas always strike for zero, even with Ataque buffs; only defensive stats can matter in a lethal block.
	if g.has_kw(unit, "pacifista"):
		return false
	# Cheap, low-impact bodies such as Vigia do Farol aren't worth a single-target buff by default.
	if _unit_value(g, unit) <= 6:
		# Exception: the buff must turn a losing combat into a trade for an equally or more valuable enemy.
		pass
	else:
		return true
	for foe: Card in g.players[enemy]["board"]:
		var foe_value := _unit_value(g, foe)
		var buffed_strike := maxi(0, unit.atk_total() + atk_gain)
		var damage_to_foe := (0
			if foe.shield or foe.supreme_shield
			else g.damage_after_armor(foe, buffed_strike))
		var kills_foe := damage_to_foe >= foe.hp_left() and foe.hp_left() > 0
		var base_damage := (0
			if foe.shield or foe.supreme_shield
			else g.damage_after_armor(foe, g.strike_power_of(unit)))
		var buff_enables_kill := kills_foe and base_damage < foe.hp_left()
		if buff_enables_kill and foe_value >= _unit_value(g, unit):
			var damage_back := (0
				if foe.shield or foe.supreme_shield
				else g.damage_after_armor(unit, foe.atk_total()))
			if damage_back < unit.hp_left() + hp_gain or unit.shield or unit.supreme_shield:
				return true
	return false


## Triggers that keep paying off turn after turn while the unit stays on the board.
const ENGINE_TRIGGERS := ["on_ally_death", "on_turn_start", "on_turn_end", "on_any_turn_start", "on_any_turn_end", "constante"]


## True for a synergy engine (e.g. Diabrete Sombrio: "Aliado Morre"): a unit with a repeating
## trigger, an Ao Ativar ability, or the Encarnação. The AI values these extra when evaluating combat exchanges.
static func _is_engine(unit: Card) -> bool:
	var card_data := unit.data()
	if unit.incarnation or card_data.has("activated"):
		return true
	for effect in card_data.get("effects", []):
		if effect.get("action") == "entropy_collapse" or effect.get("listen") == "counter_succeeded" or ENGINE_TRIGGERS.has(effect.get("trigger", "")):
			return true
	return false


## True when the ready units would deal the enemy player a lethal amount even against the best blocks the
## defender can make (see _guaranteed_face_damage).
static func _lethal_push(g: GameState, p: int, ready: Array) -> bool:
	return _guaranteed_face_damage(g, p, ready) >= g.players[g.opponent(p)]["leader_hp"]


## Both strikes hit an unblocked Leader. The actual combat still owns critical rolls and damage resolution.
static func _unblocked_hit(g: GameState, attacker: Card) -> int:
	return g.strike_power_of(attacker) * (2 if g.combat_system().has_double_strike(attacker) else 1)


## Conservative board estimate for Sobrepujanca: any reachable blocker may join the same group.
static func _trample_block_forecast(g: GameState, attacker: Card, blockers: Array[Card], locked := false) -> Vector2i:
	var combat := g.combat_system()
	var mandatory := combat.oldest_ready_provocation(g.opponent(attacker.owner), combat.individual_blocker_minimum(attacker), attacker)
	var power := g.strike_power_of(attacker)
	var assigned := 0
	var guaranteed_kill := true
	var early_damage := 0
	var early_lethal := false
	var attacker_first := combat.strike_step(attacker)
	for blocker in blockers:
		if not locked and blocker != mandatory and not combat.can_reach(blocker, attacker):
			continue
		var lethal := 1 if g.has_kw(attacker, "toque_letal") else maxi(1, g.hp_left(blocker))
		assigned += lethal
		if blocker.shield or blocker.supreme_shield or g.has_kw(blocker, "indestrutivel") \
				or (not g.has_kw(attacker, "toque_letal") and g.damage_after_armor(blocker, lethal) < g.hp_left(blocker)):
			guaranteed_kill = false
		var killed_before_return := combat.preemptive_blocker_damage(attacker) and combat.strike_step(blocker) < CombatSystem.STRIKE_STEPS[0] \
			and not blocker.shield and not blocker.supreme_shield and not g.has_kw(blocker, "indestrutivel") \
			and not g.has_kw(blocker, "esquiva") and g.damage_after_armor(blocker, power) >= g.hp_left(blocker)
		if combat.strike_step(blocker) > attacker_first and not killed_before_return:
			var back := g.damage_after_armor(attacker, g.strike_power_of(blocker))
			# Assume the least favorable strike order; don't credit a blow if a faster group can kill it.
			early_damage += back
			early_lethal = early_lethal or (back > 0 and g.has_kw(blocker, "toque_letal"))
	if assigned == 0:
		return Vector2i(_unblocked_hit(g, attacker), 0)
	if not g.has_kw(attacker, "indestrutivel") and (early_lethal or early_damage >= g.hp_left(attacker)):
		return Vector2i.ZERO
	# Count only the first hit through a block. A second hit is not guaranteed.
	var excess := maxi(0, power - assigned) if combat.attack_tramples(attacker) else 0
	return Vector2i(excess, int(guaranteed_kill and power >= assigned))


static func _combat_ready_blockers(g: GameState, p: int) -> Array[Card]:
	var blockers: Array[Card] = []
	var combat := g.combat_system()
	for blocker: Card in g.players[p]["board"]:
		if not blocker.exhausted and combat.unit_can_block(blocker):
			blockers.append(blocker)
	return blockers


## Predict board damage after likely blocks. No future hand plays or speculative combat triggers.
static func _guaranteed_face_damage(g: GameState, p: int, attackers: Array) -> int:
	var combat := g.combat_system()
	var enemy := g.opponent(p)
	var blockers := _combat_ready_blockers(g, enemy)
	var trample_floor := 0
	for attacker: Card in attackers:
		if combat.attack_tramples(attacker):
			trample_floor += _trample_block_forecast(g, attacker, blockers).x
	if combat.oldest_ready_provocation(enemy) != null:
		return trample_floor
	# Each of these lower estimates can independently apply. Adding both double-counts free hits.
	return maxi(trample_floor, _face_after_blocks(g, attackers, blockers))


## Match biggest threats to legal block slots. An augmenting path moves an already-matched threat
## to another compatible slot if necessary, so a ground-only or flying blocker isn't wasted.
## The return forecast only credits intimidation blocks a single unit can legally make;
## for our outgoing estimate, groups are treated conservatively in the defender's favor.
static func _face_after_blocks(g: GameState, attackers: Array, blockers: Array[Card], counterattack := false) -> int:
	var combat := g.combat_system()
	var slots := blockers
	var threats: Array = []
	for attacker: Card in attackers:
		var hit := _unblocked_hit(g, attacker)
		if hit <= 0:
			continue
		var reachable: Array[Card] = []
		for blocker in blockers:
			if combat.can_reach(blocker, attacker):
				reachable.append(blocker)
		var group_can_block := not reachable.is_empty() and combat.intimidation_shortfall(attacker, reachable) == 0
		var links: Array[int] = []
		for index in slots.size():
			var blocker := slots[index]
			if counterattack and g.has_kw(blocker, "provocacao"):
				links.append(index)
			elif reachable.has(blocker) and ((not counterattack and group_can_block) or combat.intimidation_shortfall(attacker, [blocker]) == 0):
				links.append(index)
		threats.append({"hit": hit, "links": links})
	threats.sort_custom(func(a: Dictionary, b: Dictionary): return int(a["hit"]) > int(b["hit"]))
	var occupied := PackedInt32Array()
	occupied.resize(slots.size())
	occupied.fill(-1)
	var total := 0
	for index in threats.size():
		if not _fit_block_slot(index, threats, occupied, {}):
			total += int(threats[index]["hit"])
	return total


static func _fit_block_slot(index: int, threats: Array, occupied: PackedInt32Array, seen: Dictionary) -> bool:
	for slot: int in threats[index]["links"]:
		if seen.has(slot):
			continue
		seen[slot] = true
		if occupied[slot] < 0 or _fit_block_slot(occupied[slot], threats, occupied, seen):
			occupied[slot] = index
			return true
	return false

## Face damage the ready units can deal this turn (those that can reach the enemy player).
static func _face_strike_total(g: GameState, p: int) -> int:
	return _guaranteed_face_damage(g, p, _face_capable_attackers(g, p))


## Everything a player's board would hit for in one swing (used as "how fast can they kill a Leader").
static func _board_strike_total(g: GameState, player: int) -> int:
	var total := 0
	for unit: Card in g.players[player]["board"]:
		total += _unblocked_hit(g, unit)
	return total


## Permanent orbs after the next own upkeep; the Battery is counted separately.
static func _next_turn_plain_budget(g: GameState, p: int) -> int:
	return g.next_turn_mana_orb_count(p)


## True for a spell that can send damage to the enemy Leader (Bola de Fogo "any", Choque "enemy_leader").
static func _is_face_burn(card_data: Dictionary) -> bool:
	return _face_burn_damage(card_data) > 0


## Damage a spell sends at the enemy Leader (0 for anything else).
static func _face_burn_damage(card_data: Dictionary) -> int:
	if card_data.get("type", "") != "spell":
		return 0
	var total := 0
	for effect in card_data.get("effects", []):
		if effect.get("trigger", "") == "on_play" and effect.get("action", "") == "damage" \
				and effect.get("target", "") in ["any", "enemy_leader"]:
			total += int(effect.get("amount", 0))
	return total


## The most face damage the burn spells in hand can deal paying at most `budget` Momentum (best subset).
static func _burn_reach(g: GameState, p: int, plain_budget: int) -> int:
	var battery := int(g.players[p]["battery"])
	var damages: Array = []
	var costs: Array = []
	var fast: Array = [] # only Rápido/Instantâneo burn can be paid from the Bateria
	for card: Card in g.players[p]["hand"]:
		var card_data := CardDB.card(card.card_id)
		var damage := _face_burn_damage(card_data)
		if damage > 0 and not g.is_dud(p, card_data):
			damages.append(damage)
			costs.append(g.cost_of(p, card_data, card))
			fast.append(g.battery_pays(card_data))
	var best := 0
	for subset in range(1, 1 << damages.size()): # burn is a handful of cards, so trying every subset is cheap
		var damage_sum := 0
		var slow_cost := 0
		var fast_cost := 0
		for i in damages.size():
			if subset & (1 << i):
				damage_sum += damages[i]
				if fast[i]:
					fast_cost += costs[i]
				else:
					slow_cost += costs[i]
		if slow_cost + maxi(0, fast_cost - battery) <= plain_budget:
			best = maxi(best, damage_sum)
	return best


## What to do with the burn in hand. Walks these cases in order:
##   - "free": no burn in hand -> nothing to plan;
##   - "lethal": on our own turn, burn + the attackers that can reach the face kill the enemy Leader -> cast
##     it at the face now, before anything else is bought;
##   - "free": we are about to die, or the hand is nearly full -> cast it the usual way (kill a unit, or
##     whatever _pick_target prefers);
##   - "hold": the enemy Leader is within hold_turns swings of our board plus the burn (an aggro deck against a
##     slow one) -> keep the burn for the face, do not spend it on units;
##   - otherwise "free" (a control deck uses burn as removal).
static func _burn_plan(g: GameState, p: int) -> String:
	var enemy := g.opponent(p)
	var enemy_hp: int = g.players[enemy]["leader_hp"]
	var burn_now := _burn_reach(g, p, g.budget(p, false))
	if burn_now <= 0:
		return "free"
	if g.active == p and enemy_hp <= burn_now + _face_strike_total(g, p):
		return "lethal"
	var burn_next := maxi(burn_now, _burn_reach(g, p, _next_turn_plain_budget(g, p)))
	var in_danger: bool = _board_strike_total(g, enemy) >= g.players[p]["leader_hp"]
	var hand_nearly_full: bool = g.players[p]["hand"].size() >= GameState.HAND_LIMIT - 1
	if in_danger or hand_nearly_full:
		return "free"
	if enemy_hp - burn_next <= _board_strike_total(g, p) * int(AIProfile.of_player(g, p)["hold_turns"]):
		return "hold"
	return "free"


## Casts a burn spell at the enemy Leader (the "lethal" plan). [] when none can be cast.
static func _cast_face_burn(g: GameState, p: int, held_card_ids: Array) -> Array:
	var enemy_leader_uid: int = GameState.LEADER_UID[g.opponent(p)]
	var hand: Array = g.players[p]["hand"].duplicate()
	hand.sort_custom(
		func(a: Card, b: Card):
			return _face_burn_damage(CardDB.card(a.card_id)) > _face_burn_damage(CardDB.card(b.card_id)),
	)
	for card: Card in hand:
		var card_data := CardDB.card(card.card_id)
		if (not _is_face_burn(card_data) or held_card_ids.has(card.card_id) or not g.can_play(p, card.uid) or g.is_dud(p, card_data)):
			continue
		if not g.valid_targets(p, g.card_spec(card_data)).has(enemy_leader_uid):
			continue
		var events := g.play_card(p, card.uid, enemy_leader_uid, 0)
		if not events.is_empty():
			return events
	return []

## Lethal planner, top priority of the main phase. Adds up what the board hits the enemy Leader for (_face_strike_total);
## when short, finds the cheapest group of hand cards (burn, Ao Entrar damage aimed at "any", Rompante units, this-turn
## +ATK) that covers the shortfall within our Momentum and plays it, always aiming at the face. With no such group,
## the usual trade/value logic runs.


## True when a tapped enemy Provocação would force a fresh Rompante unit to challenge it instead of hitting the face.
static func _enemy_guard_closes_face(g: GameState, p: int) -> bool:
	return _a_guard_stands(g, g.opponent(p))


## Our units that can hit the enemy Leader this turn (what a temporary +ATK buff would actually pump).
static func _face_capable_attackers(g: GameState, p: int) -> Array:
	var attackers: Array = []
	for unit: Card in g.players[p]["board"]:
		if g.can_attack(unit):
			attackers.append(unit)
	return attackers


## Damage a card of the hand adds to the enemy Leader this turn (0 when it adds none):
##   - spell: its burn damage, plus the +ATK of a this-turn buff times the attackers that would use it;
##   - unit: Ao Entrar damage that can be aimed at the Leader, plus (Rompante, face not guarded) its own
##     attack and the damage it deals to the Leader when attacking.
static func _face_damage_of_hand_card(g: GameState, p: int, card_data: Dictionary, face_attackers: Array) -> int:
	var total := 0
	if card_data.get("type", "") == "spell":
		total += _face_burn_damage(card_data)
		var temporary_buff := _temporary_buff_effect(card_data)
		if not temporary_buff.is_empty() and not face_attackers.is_empty():
			var beneficiaries := _temporary_buff_beneficiaries(g, p, temporary_buff)
			if not _temporary_all_ally_buff_is_wasted_by_sickness(g, p, temporary_buff, beneficiaries):
				var pumped_attackers := 0
				for unit: Card in beneficiaries:
					if face_attackers.has(unit):
						pumped_attackers += 1
						if temporary_buff.get("target", "") != "all_ally_units":
							break
				total += int(temporary_buff.get("atk", 0)) * pumped_attackers
		return total
	if card_data.get("type", "") != "unit":
		return 0
	for effect in card_data.get("effects", []):
		if effect.get("trigger", "") == "on_enter" and effect.get("action", "") == "damage" \
				and effect.get("target", "") in ["any", "enemy_leader"]:
			total += int(effect.get("amount", 0))
	if card_data.get("keywords", []).has("rompante") and not _enemy_guard_closes_face(g, p):
		total += int(card_data.get("atk", 0))
		for effect in card_data.get("effects", []):
			if effect.get("trigger", "") == "on_attack" and effect.get("action", "") == "damage" \
					and effect.get("target", "") == "enemy_leader":
				total += int(effect.get("amount", 0))
	return total


## The buff of an ability that can make an attacker hit harder this turn (+ATK to itself, to one ally or to all of
## them), or {} when the ability has none.
static func _attack_buff_effect(effects: Array) -> Dictionary:
	for effect in effects:
		if (effect.get("action", "") not in ["buff", "put_counters"] or not effect.get("target", "") in ["self", "ally_unit", "all_ally_units"]):
			continue
		var tribe_bonus: Dictionary = effect.get("tribe_temp_bonus", { })
		if int(effect.get("atk", 0)) > 0 or int(tribe_bonus.get("atk", 0)) > 0 or effect.get("action") == "put_counters":
			return effect
	return { }


## Attack one buff adds to one unit: its "atk" (times the artifacts in play for "per": "own_artifacts") plus the
## bonus of the right tribe (Drake's power). A buff that scales with something else is not counted: not a promise.
static func _attack_gain_of_buff(g: GameState, p: int, buff: Dictionary, unit: Card) -> int:
	var per: String = buff.get("per", "")
	var multiplier := 1
	if per == "own_artifacts":
		multiplier = g.artifact_count(p)
	elif per != "":
		multiplier = 0
	var atk := int(buff.get("amount", 1)) if buff.get("action") == "put_counters" else int(buff.get("atk", 0))
	var gain := atk * multiplier
	var tribe_bonus: Dictionary = buff.get("tribe_temp_bonus", { })
	var unit_tribes: Array = CardDB.card(unit.card_id).get("tribe", [])
	for tribe in tribe_bonus.get("tribe", []):
		if unit_tribes.has(tribe):
			gain += int(tribe_bonus.get("atk", 0))
			break
	return gain


## Face damage an Ao Ativar (of a unit or artifact) or the Leader power adds this turn. `activator` is that unit or
## artifact, null for the Leader power. Answer: {"damage": int, "aim": int, "direct": bool}, or {} when it adds none.
##   - direct damage that can be aimed at the enemy Leader: "aim" is the Leader, "direct" is true;
##   - an +ATK buff: its gain on the best attacker that can reach the face ("aim" is that unit, 0 when it needs no
##     aim); a unit that taps itself to activate gives up its own attack, which is taken off the gain.
## Abilities that cost Vida, or make a unit pay (discard / sacrifice), are left out: too fiddly to promise in a plan.
static func _face_gain_of_ability(g: GameState, p: int, ability: Dictionary, activator: Card, face_attackers: Array) -> Dictionary:
	if ability.has("extra_cost") or ability.has("life_cost") or ability.has("graveyard_cost"):
		return { }
	var effects: Array = ability.get("effects", [])
	var enemy_leader_uid: int = GameState.LEADER_UID[g.opponent(p)]
	var activator_uid := activator.uid if activator != null else 0
	var aim_spec := g.target_spec(effects)
	var direct_damage := 0
	for effect in effects:
		if (effect.get("action", "") == "damage" and effect.get("target", "") in ["any", "enemy_leader"]):
			direct_damage += int(effect.get("amount", 0))
	if direct_damage > 0 and aim_spec in ["any", "enemy_leader"] \
			and g.valid_targets(p, aim_spec, activator_uid, false, effects).has(enemy_leader_uid):
		return { "damage": direct_damage, "aim": enemy_leader_uid, "direct": true }
	var buff := _attack_buff_effect(effects)
	if buff.is_empty() or face_attackers.is_empty():
		return { }
	var taps_itself: bool = ability.get("exhaust", false) and activator != null
	var best_gain := 0
	var best_aim := 0
	match buff.get("target", ""):
		"self":
			if activator != null and not taps_itself and face_attackers.has(activator):
				best_gain = _attack_gain_of_buff(g, p, buff, activator)
				best_aim = 0
		"all_ally_units":
			for unit: Card in face_attackers:
				if (buff.has("unit_filter") and not CardFilter.matches_instance(unit, buff["unit_filter"])):
					continue
				best_gain += _attack_gain_of_buff(g, p, buff, unit)
		"ally_unit":
			var valid_aims: Array = g.valid_targets(p, aim_spec, activator_uid, false, effects)
			for unit: Card in face_attackers:
				if not valid_aims.has(unit.uid) or (taps_itself and unit == activator):
					continue
				var gain := _attack_gain_of_buff(g, p, buff, unit)
				if gain > best_gain:
					best_gain = gain
					best_aim = unit.uid
	if taps_itself and face_attackers.has(activator):
		best_gain -= g.strike_power_of(activator) # it turns to activate, so it no longer attacks
	if best_gain <= 0:
		return { }
	return { "damage": best_gain, "aim": best_aim, "direct": false }


## Every ability the player could activate for face damage right now: the Leader power, then the Ao Ativar of the
## units and artifacts in play. Same entry shape as a hand card (see _affordable_face_lines), with "activator"
## (the unit/artifact; null for the Leader power) in place of "card".
static func _face_ability_sources(g: GameState, p: int, face_attackers: Array) -> Array:
	var sources: Array = []
	if g.can_use_ability(p):
		var power: Dictionary = CardDB.leader(g.players[p]["leader_id"])["ability"]
		var power_gain := _face_gain_of_ability(g, p, power, null, face_attackers)
		if not power_gain.is_empty():
			sources.append(_ability_source(g, power, null, power_gain))
	var holders: Array = g.players[p]["board"] + g.players[p]["relics"]
	for holder: Card in holders:
		var ability: Dictionary = holder.data().get("activated", { })
		if ability.is_empty() or not g.can_activate(p, holder.uid):
			continue
		var gain := _face_gain_of_ability(g, p, ability, holder, face_attackers)
		if not gain.is_empty():
			sources.append(_ability_source(g, ability, holder, gain))
	return sources


static func _ability_source(g: GameState, ability: Dictionary, activator: Card, gain: Dictionary) -> Dictionary:
	return {
		"card": null,
		"activator": activator,
		"aim": int(gain["aim"]),
		"damage": int(gain["damage"]),
		"cost": int(ability.get("cost", 0)),
		"paid_by_battery": g.battery_pays(ability),
		"needs_slot": false,
		"rank": 1 if gain["direct"] else 2,
	}


## Every group of things that adds face damage and can be paid this turn: hand cards (Momentum, or Bateria for
## Rápido/Instantâneo spells; units need a free slot), the Leader power and the Ao Ativar of what is in play.
## Each line: {"steps": Array[Dictionary], "damage": int, "cost": int}; a step is a source as built here or by
## _face_ability_sources: {"card", "activator", "aim", "damage", "cost", "paid_by_battery", "needs_slot", "rank"}.
## "rank" is the order to act in (0 unit, 1 direct damage, 2 buff).
static func _affordable_face_lines(g: GameState, p: int, held_card_ids: Array = []) -> Array:
	var face_attackers := _face_capable_attackers(g, p)
	var sources: Array = []
	for card: Card in g.players[p]["hand"]:
		var card_data := CardDB.card(card.card_id)
		if held_card_ids.has(card.card_id) or g.entry_interdiction_index(p, card.card_id) >= 0 or g.is_dud(p, card_data) or not g.can_play(p, card.uid):
			continue
		if card_data.get("cost_sacrifice", false) or card_data.has("extra_cost"):
			continue # another unit pays for it: too fiddly to promise in a plan
		var damage := _face_damage_of_hand_card(g, p, card_data, face_attackers)
		if damage <= 0:
			continue
		var card_rank := 0
		if card_data.get("type", "") != "unit":
			card_rank = 1 if _is_face_burn(card_data) else 2
		sources.append(
			{
				"card": card,
				"activator": null,
				"aim": 0,
				"damage": damage,
				"cost": g.cost_of(p, card_data, card),
				"paid_by_battery": card_data.get("type", "") == "spell" and g.battery_pays(card_data),
				"needs_slot": g.takes_field_slot(card_data, false),
				"rank": card_rank,
			}
		)
	sources.append_array(_face_ability_sources(g, p, face_attackers))
	var plain_budget := g.budget(p, false)
	var battery := int(g.players[p]["battery"])
	var free_slots: int = GameState.BOARD_LIMIT - g.slots_used(p) - int(g.players[p]["frozen_slots"])
	var lines: Array = []
	for subset in range(1, 1 << sources.size()): # a hand holds a handful of useful cards, so every subset is cheap to try
		var steps: Array = []
		var damage_sum := 0
		var slow_cost := 0
		var battery_cost := 0
		var slots_needed := 0
		for i in sources.size():
			if not subset & (1 << i):
				continue
			var source: Dictionary = sources[i]
			steps.append(source)
			damage_sum += int(source["damage"])
			if source["paid_by_battery"]:
				battery_cost += int(source["cost"])
			else:
				slow_cost += int(source["cost"])
			if source["needs_slot"]:
				slots_needed += 1
		if slots_needed > free_slots or slow_cost + maxi(0, battery_cost - battery) > plain_budget:
			continue
		lines.append({ "steps": steps, "damage": damage_sum, "cost": slow_cost + battery_cost })
	return lines


## The most face damage the hand, the Leader power and the Ao Ativar in play could still add this turn (0 when none reaches the face).
static func _hand_face_reach(g: GameState, p: int, held_card_ids: Array = []) -> int:
	var best := 0
	for line: Dictionary in _affordable_face_lines(g, p, held_card_ids):
		best = maxi(best, int(line["damage"]))
	return best


## The steps (in the order to do them: hand cards to play, abilities to activate) that close the game this turn
## together with the board, or [] when the board already does it, or when no affordable group covers the shortfall.
## Among the groups that do, the one with the fewest steps wins, then the cheapest: the rest of the Momentum stays
## free for other plays. A step is a source of _affordable_face_lines.
static func _lethal_line(g: GameState, p: int, held_card_ids: Array = []) -> Array:
	var shortfall: int = g.players[g.opponent(p)]["leader_hp"] - _face_strike_total(g, p)
	if shortfall <= 0:
		return [] # the attackers alone are lethal: nothing to buy, just swing
	var best_line: Dictionary = { }
	for line: Dictionary in _affordable_face_lines(g, p, held_card_ids):
		if int(line["damage"]) < shortfall:
			continue
		if best_line.is_empty() or line["steps"].size() < best_line["steps"].size() \
				or (line["steps"].size() == best_line["steps"].size() and int(line["cost"]) < int(best_line["cost"])):
			best_line = line
	if best_line.is_empty():
		return []
	var ordered: Array = best_line["steps"].duplicate()
	# units go first (their Ao Entrar and Rompante change the board), direct damage next, buffs last (they pump what is out by then)
	ordered.sort_custom(
		func(a: Dictionary, b: Dictionary):
			return int(a["rank"]) < int(b["rank"]),
	)
	return ordered


## Does the next step of the lethal line, if there is a line. [] when there is nothing to do (the usual logic runs).
static func _play_toward_lethal(g: GameState, p: int, held_card_ids: Array) -> Array:
	var enemy_leader_uid: int = GameState.LEADER_UID[g.opponent(p)]
	for step: Dictionary in _lethal_line(g, p, held_card_ids):
		var events: Array = []
		var card: Card = step["card"]
		if card == null:
			events = _run_ability_step(g, p, step)
		else:
			var card_data := CardDB.card(card.card_id)
			if card_data.get("type", "") == "spell" and _is_face_burn(card_data):
				if g.valid_targets(p, g.card_spec(card_data)).has(enemy_leader_uid):
					events = g.play_card(p, card.uid, enemy_leader_uid, 0)
			else:
				events = _try_play_card(g, p, card)
		if not events.is_empty():
			return events
	return []


## Activates the ability of a lethal-line step: the Leader power when it has no activator, else the Ao Ativar of
## the unit or artifact, aimed at the step's aim (the enemy Leader, or the unit that receives the buff).
static func _run_ability_step(g: GameState, p: int, step: Dictionary) -> Array:
	var activator: Card = step["activator"]
	if activator == null:
		return g.use_ability(p, int(step["aim"]))
	return g.activate(p, activator.uid, int(step["aim"]))


## Answer to a unit's Ao Entrar prompt when the unit's damage can be aimed at the enemy Leader and that, together
## with what the board and the rest of the hand can still add, finishes the game. 0 when it should not go face.
static func _lethal_enter_target(g: GameState, p: int, card_data: Dictionary, asked_spec: String, entering_uid: int) -> int:
	if g.active != p:
		return 0
	var enemy_leader_uid: int = GameState.LEADER_UID[g.opponent(p)]
	if not g.valid_targets(p, asked_spec, entering_uid).has(enemy_leader_uid):
		return 0
	var damage := 0
	for effect in card_data.get("effects", []):
		if (
			effect.get("trigger", "") == "on_enter" and effect.get("action", "") == "damage" and effect.get("target", "") == asked_spec
		):
			damage += int(effect.get("amount", 0))
	if damage <= 0:
		return 0
	var enemy_hp: int = g.players[g.opponent(p)]["leader_hp"]
	if damage + _face_strike_total(g, p) + _hand_face_reach(g, p) >= enemy_hp:
		return enemy_leader_uid
	return 0


## Keep Provocação ready so it can intercept.
static func _wants_enter_tapped(_g: GameState, _p: int, _unit: Card) -> bool:
	return false


## The artifact pick: free-standing artifacts are not units, so they have no stats to score; the priciest one wins.
## A unit that is also an artifact is an option too, and is judged by its cost like the others.
static func _priciest_artifact(g: GameState, options: Array) -> int:
	var best_uid := 0
	var best_cost := -1
	for uid in options:
		var artifact: Card = g.find_relic(uid) if g.find_relic(uid) != null else g.find_unit(uid)
		if artifact != null and int(artifact.data().get("cost", 0)) > best_cost:
			best_cost = int(artifact.data().get("cost", 0))
			best_uid = uid
	return best_uid


## For a "set_leader_max_hp" pick: the Leader that gains the most Vida (own) or loses the most (enemy), never a loss
## for the AI itself. Returns 0 when no Leader is worth it.
static func _pick_leader_to_reset_max(g: GameState, p: int, options: Array, effects: Array) -> int:
	var new_max := 0
	for effect in effects:
		if effect.get("action") == "set_leader_max_hp":
			new_max = int(effect.get("amount", 0))
	var best_uid := 0
	var best_gain := 0
	for uid in options:
		var owner: int = GameState.LEADER_UID.find(int(uid))
		var gain: int = new_max - int(g.players[owner]["leader_hp"])
		if owner != p:
			gain = -gain
		elif g.leader_life_uncapped(p) and g.leader_heal_blocked(p):
			gain = 0
		if gain > best_gain:
			best_gain = gain
			best_uid = int(uid)
	return best_uid


## The healing pick: whichever option (own Leader or ally unit) has the most damage to heal.
## Ties go to the Leader, which is listed last.
static func _most_damaged(g: GameState, p: int, options: Array, effects: Array = []) -> int:
	var projected := _healing_projection(g)
	var leader_heal_amount := 0
	for effect: Dictionary in effects:
		if effect.get("action", "") in ["heal_unit", "heal_leader"]:
			var base_amount := int(effect.get("amount", 0))
			leader_heal_amount += projected.fixed_leader_heal_amount(p, base_amount) if HealEffect.has_fixed_amount(effect) else base_amount
	var best_uid := 0
	var most_damage := -1
	for uid in options:
		var damage := 0
		if uid < 0:
			if projected.leader_heal_blocked(p):
				continue
			damage = projected.potential_leader_heal(p, leader_heal_amount) if projected.leader_life_uncapped(p) else int(projected.players[p]["leader_max"]) - int(projected.players[p]["leader_hp"])
		else:
			var unit := projected.find_unit(uid)
			if unit == null:
				continue
			damage = unit.damage
		if damage >= most_damage:
			most_damage = damage
			best_uid = uid
	return best_uid
