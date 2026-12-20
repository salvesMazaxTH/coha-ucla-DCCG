class_name EffectContext
extends RefCounted
## Everything one run of effects needs to know: who controls it, what triggered it and which
## targets were picked. It replaces the old loose GameState variables (_chosen2, _sac_atk,
## _dying, _milled), so nothing leaks from one effect run into an unrelated one.

var game: GameState
var controller := 0 ## the player whose effects are running
var trigger := "" ## the trigger being resolved ("" = run every effect, e.g. spells on the stack)
var banish_visual_group := 0 ## equal only for targets of the same simultaneous banish effect
var self_uid := 0 ## the unit whose effects these are (0 for spells and leader abilities)
var other_uid := 0 ## the opposing unit in combat triggers (blocker, attacker, damage source)
var source_card_id := "" ## the card being resolved from the stack (spells...), "" when a unit's own effect runs
var thorson_stun_hits: Dictionary = {}
var thorson_first_copy := false
var source_speed := "" ## exact speed of a resolved stack item (including activated abilities)
var dodged_uids: Array[int] = [] ## aimed targets that dodged the current source
var is_leader_ability := false ## these effects are a Leader's ability
var chosen_target := 0 ## the target picked when the card was played
var forced_target := false ## the chosen target needs no re-check (a Bola de Neve cast by a unit aims at what the unit attacked)
var second_target := 0 ## the second pick ("pick"/"pick2", e.g. the damage target of a sacrifice spell)
var dying_card: Card = null ## the unit whose Ao Morrer is resolving (for summon "self" and revive_self)
var death_position := -1 ## original position on the controller’s row
var death_row_size := 0 ## includes occupied relic and frozen cells for visual projection
var sacrificed_attack := 0 ## total attack of the unit a "sacrifice" just killed (read by its "then" effects)
var sacrificed_health := 0 ## remaining Vida of that unit immediately before the sacrifice
var paid_armor := 0 ## Armadura an Ao Ativar took from an ally as its extra cost (read by "confiscate_armor")
var sacrificed_cost := 0 ## printed Momentum cost of the unit a "sacrifice" just killed (read by its "then" effects)
var sacrificed_count := 0 ## units the "sacrifice" effects of this run have killed so far (read by the "sacrificed_units" compare stat)
var repeated_enter_batch_queued := false ## the same entry may only select one bounded replay batch
var returned_ally_count := 0 ## allied units a "return_to_hand" of this run sent back to the hand (read by "gain_momentum" per "returned_allies")
var last_drawn_card: Card = null ## the latest card drawn by this effect run, for follow-up effects
var event: GameEvent = null ## the event that made a listening card react (null for plain triggers)
var milled_cards: Array = [] ## cards the latest mill of this run sent to the graveyard (offered by mill_pick)
var listening_card_id := "" ## the card whose Condicional heard the event, in any zone (the Santuário too)
var conditional_use := 0 ## which use of the turn this Condicional is, for cards with "conditional_uses_per_turn" (0 = no limit); fixed when the event is offered

var shielded_uids: Array[int] = [] ## units whose shield cancelled an earlier effect of this run: the card's later aimed effects skip them
var shielded_this_effect: Array[int] = [] ## shields broken by the effect running now; repeated hits of one effect (Repique) are independent, so they only count once that effect is over

func _init(game_state: GameState, controller_player: int, trigger_name: String = "") -> void:
	game = game_state
	controller = controller_player
	trigger = trigger_name

## Only creatures already in this declaration count, including attacking tokens.
func other_allied_attackers(tribe := "", sole_tribe := false) -> int:
	var count := 0
	for uid in game.combat_system().declared_attackers:
		if uid == self_uid:
			continue
		var ally := game.find_unit(uid)
		if ally == null or ally.owner != controller:
			continue
		var tribes: Array = ally.data().get("tribe", [])
		if not tribe.is_empty() and (not tribes.has(tribe) or (sole_tribe and tribes.size() != 1)):
			continue
		count += 1
	return count


func opponent() -> int:
	return game.opponent(controller)

## The card these effects come from: the spell/card on the stack, else the unit running its own
## effect (alive on the board or the one whose Ao Morrer is resolving). "" for Leader abilities.
func source_id() -> String:
	if source_card_id != "":
		return source_card_id
	if dying_card != null:
		return dying_card.card_id
	var source_unit: Card = game.find_unit(self_uid) if self_uid > 0 else null
	return source_unit.card_id if source_unit != null else ""

## True while a spell from the stack is the source of these effects (not a unit's own effect, not an artifact).
func is_spell_source() -> bool:
	return source_card_id != "" and String(CardDB.card(source_card_id).get("type", "")) == "spell"

## Who is healing when an effect of this run heals: "unit" (a unit's own effect, including its Ao Morrer and
## Ativar), "spell" (a spell from the stack), "artifact" (an artifact or equipment), "leader_ability" (the
## Leader's ability). It travels in the heal events as `healed_by`, so a listener can ask for a given origin.
func heal_origin() -> String:
	if is_leader_ability:
		return "leader_ability"
	if source_card_id != "":
		var source_type := String(CardDB.card(source_card_id).get("type", ""))
		return "spell" if source_type == "spell" else "artifact"
	if dying_card != null or game.find_unit(self_uid) != null:
		return "unit"
	return "artifact" if self_uid > 0 else ""

## The context for a sacrifice's "then" effects: no trigger filter, and the second pick becomes
## the chosen target. The dying unit, the unit whose effect this is (so "self" in a "then" still
## means the sacrificer, e.g. Esther) and where the effects come from (the spell or ability that
## sacrificed) carry over.
func for_then_effects() -> EffectContext:
	var child := EffectContext.new(game, controller, "")
	child.self_uid = self_uid
	child.source_card_id = source_card_id
	child.is_leader_ability = is_leader_ability
	child.source_speed = source_speed
	child.dodged_uids = dodged_uids
	child.thorson_first_copy = thorson_first_copy
	child.thorson_stun_hits = thorson_stun_hits
	child.chosen_target = second_target
	child.second_target = second_target
	child.dying_card = dying_card
	return child

func for_choice_effects(picked_target: int) -> EffectContext:
	var child := EffectContext.new(game, controller)
	child.self_uid = self_uid
	child.other_uid = other_uid
	child.source_card_id = source_card_id
	child.is_leader_ability = is_leader_ability
	child.source_speed = source_speed
	child.dodged_uids = dodged_uids
	child.thorson_first_copy = thorson_first_copy
	child.thorson_stun_hits = thorson_stun_hits
	child.chosen_target = picked_target
	child.second_target = second_target
	child.forced_target = forced_target
	child.dying_card = dying_card
	child.sacrificed_attack = sacrificed_attack
	child.sacrificed_health = sacrificed_health
	child.paid_armor = paid_armor
	child.sacrificed_cost = sacrificed_cost
	child.sacrificed_count = sacrificed_count
	child.returned_ally_count = returned_ally_count
	child.last_drawn_card = last_drawn_card
	child.event = event
	child.conditional_use = conditional_use
	child.milled_cards = milled_cards.duplicate()
	child.shielded_uids.assign(shielded_uids)
	return child

## Carry per-resolution results back without replacing the original trigger or its chosen targets.
func absorb_choice_results(child: EffectContext) -> void:
	sacrificed_attack = child.sacrificed_attack
	sacrificed_health = child.sacrificed_health
	sacrificed_cost = child.sacrificed_cost
	sacrificed_count = child.sacrificed_count
	returned_ally_count = child.returned_ally_count
	last_drawn_card = child.last_drawn_card
	milled_cards = child.milled_cards.duplicate()
	shielded_uids.assign(child.shielded_uids)
