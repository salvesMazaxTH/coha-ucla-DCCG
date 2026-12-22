class_name CombatSystem
extends RefCounted
## Attacks are declared and resolved together. A defender's ready Provocação automatically intercepts
## the current attack; the oldest ready Provocação takes priority.
##
## pre_combat -> attacks (the active player picks the attackers) -> attackers_response
## -> blockers (the defender assigns blockers; blocking is free for any untapped unit)
## -> blockers_response (blockers receive damage in the order declared by the defender)
## -> damage_assignment (the attacker splits damage among the blockers) -> end_combat (last response) -> main 2.
##
## Every attacker goes at the enemy player. The defender answers by blocking. A blocked attacker
## hits only its blockers (unless the block is an automatic Provocação interception).

const INTIMIDATE_ATK_TOTAL := 4

var game: GameState
## Older UCLA1 card effects only: a bonus attack granted by a specific card, and
## per-strike substitutions from a decoy. Neither adds a generic attack or block action.
var auto_attack_queue: Array = []
var _combat_redirects: Dictionary = {}
## Attackers selected by the active player, in selection order.
var selected_attackers: Array[int] = []
## Attackers declared this combat, in the order announced.
var declared_attackers: Array[int] = []
var life_charged: Array[int] = [] ## Attacking units that use Vida and gain Sobrepujanca until this combat ends.
## Attacker uid -> blocker uids, in the order assigned by the defending player.
var block_assignments: Dictionary = { }
## Blocker uid -> the attacker uids it blocks (Provocação can intercept multiple attackers).
var blocker_assignments: Dictionary = { }
var provocation_attackers: Dictionary = { }
## Number of ordinary blocks each defender has already made this combat; Provocação intercepts do not count.
var combat_block_counts: Dictionary = { }
## Attacker-chosen blocker order, attacker uid -> blocker uids.
var blocker_orders: Dictionary = { }
## Attacker-chosen damage, attacker uid -> {blocker uid -> damage}.
var damage_assignments: Dictionary = { }
var _life_power_at_assignment: Dictionary = {}
var _wave_life_power: Dictionary = {}
## Durability that equipment owes for an attack ("durability_after_attack"): paid once that attack's
## blows have landed.
## Entries are {"card": the equipment, "effect": the listening Effect that charges it}.
var wear_after_attack: Array = []
## Players whose "spend_all_mana" fired while the blows were still to land: the mana is spent only
## once combat damage is over, so the blow still has the surge.
var players_to_spend_mana: Array = []
## True once this combat's damage has been dealt.
var damage_dealt := false


func _init(game_state: GameState) -> void:
	game = game_state


## Opens the pre-combat window (the attacker holds priority first).
func start_combat(player: int) -> void:
	game.phase = "combat"
	game.step = "begin_combat"
	game.stack_passed = false
	_clear_combat_state()
	game.emit_event({ "type": "combat_step", "player": player })
	game.emit_event({ "type": "turn_step", "step": "begin_combat", "player": player })
	var combat_began := GameEvent.new("step_began", player)
	combat_began.data["step"] = "combat"
	game.bus().emit(combat_began)
	# "No Início do Combate": the triggers wait in the queue and go on the stack as the pre-combat window opens
	game.fire_combat_start_triggers(player)
	game.check_state()
	game.stack_system().open_window("pre_combat")


## Both players passed in a row with an empty stack: the attacks begin.
func start_attacks() -> void:
	start_next_attack()


## Reopens the attack decision after the previous attack's damage and response window resolve.
func start_next_attack() -> void:
	_clear_attack_state()
	if not has_any_attacker():
		end_combat()
		return
	game.step = "attackers"
	game.stack_system().open_window("attacks")
	game.emit_event({ "type": "turn_step", "step": "attackers", "player": game.active })
	for uid: int in game.forced_attackers(game.active):
		selected_attackers.append(uid)


func _clear_combat_state() -> void:
	_clear_attack_state()
	combat_block_counts.clear()
	surviving_striker_candidates.clear()
	combat_damage_received.clear()
	enemy_combat_contacts.clear()
	wear_after_attack.clear()
	players_to_spend_mana.clear()


var thorson_block_damage: Dictionary = {}
var prior_shield_recipients: Dictionary = {}
var prior_departed_blockers: Dictionary = {}
var surviving_blockers: Dictionary = {}
var surviving_blockers_turn := -1
var surviving_striker_candidates: Dictionary = {} # uid -> owner, in actual hit order
var enemy_combat_contacts: Dictionary = {} # positive combat damage dealt to or received from an enemy unit
var combat_damage_received: Dictionary = {} # uid -> actual damage, across all strike waves


func _clear_attack_state() -> void:
	thorson_block_damage.clear()
	prior_shield_recipients.clear()
	prior_departed_blockers.clear()
	selected_attackers.clear()
	declared_attackers.clear()
	life_charged.clear()
	block_assignments.clear()
	blocker_assignments.clear()
	provocation_attackers.clear()
	blocker_orders.clear()
	damage_assignments.clear()
	damage_dealt = false
	auto_attack_queue.clear()
	_combat_redirects.clear()


## True while the active player still has a unit that can attack.
func has_any_attacker() -> bool:
	for unit: Card in game.players[game.active]["board"]:
		if game.can_attack(unit):
			return true
	return false


## Voo and Furtividade: can `unit` reach `other`? Voo needs Voo or Longo Alcance, Furtividade needs
## Furtividade or Vigilância. Used for blocks (a blocker must reach the attacker).
func can_reach(unit: Card, other: Card) -> bool:
	if game.has_kw(other, "voo") and not (game.has_kw(unit, "voo") or game.has_kw(unit, "longo_alcance")):
		return false
	if (
		game.has_kw(other, "furtividade")
		and not (game.has_kw(unit, "furtividade") or game.has_kw(unit, "vigilancia"))
	):
		return false
	return true


## Intimidação (on the attacker): once blocked, its blockers must add up to ATK 4 or more (a lone blocker
## with ATK 4+ is enough). Blocks are built one blocker at a time, so a short block is legal while the
## defender is still assigning; it is `confirm_blockers` that refuses to go on with one.
## A Provocação interception is exempt: it is forced, not chosen.
## How much ATK `blockers` still lack to block the intimidating `attacker`; 0 = fine (or no Intimidação).
func individual_blocker_minimum(attacker: Card) -> int:
	if attacker == null or attacker.is_silenced() or attacker.has_constants_nullified():
		return 0
	for e: Dictionary in attacker.data().get("effects", []):
		if e.get("trigger", "") == "constante" and e.get("action", "") == "minimum_individual_blocker_atk" \
				and game.atk_of(attacker) >= int(e.get("source_min_atk", 0)):
			return int(e.get("minimum", 0))
	return 0


func intimidation_shortfall(attacker: Card, blockers: Array) -> int:
	if attacker == null or blockers.is_empty():
		return 0
	var minimum := individual_blocker_minimum(attacker)
	if minimum == 0 and (not game.has_kw(attacker, "intimidacao") or provocation_attackers.has(attacker.uid)):
		return 0
	var strength := 0
	for blocker: Variant in blockers:
		var unit: Card = blocker if blocker is Card else game.find_unit(int(blocker))
		if unit != null:
			var atk := maxi(0, game.atk_of(unit))
			strength = maxi(strength, atk) if minimum > 0 else strength + atk
	return maxi(0, (minimum if minimum > 0 else INTIMIDATE_ATK_TOTAL) - strength)


## The ATK the current blockers of `attacker_uid` add up to (what the "INTIM 2/4" tag shows).
func block_atk_total(attacker_uid: int) -> int:
	var total := 0
	for blocker_uid in block_assignments.get(attacker_uid, []):
		var unit := game.find_unit(int(blocker_uid))
		if unit != null:
			total += maxi(0, game.atk_of(unit))
	return total


## Declared attackers whose current block is too weak for their Intimidação.
func short_blocked_attackers() -> Array[int]:
	var out: Array[int] = []
	for attacker_uid in declared_attackers:
		var blockers: Array = block_assignments.get(attacker_uid, [])
		if intimidation_shortfall(game.find_unit(int(attacker_uid)), blockers) > 0:
			out.append(int(attacker_uid))
	return out


## Sobrepujança: the damage left over after the blockers goes to the player.
func tramples(attacker: Card) -> bool:
	return game.has_kw(attacker, "sobrepujanca")


## Frozen, stunned, Inerte and Obsessão units never block (Obsessão only ever goes for the player).
func unit_can_block(unit: Card) -> bool:
	return not unit.is_frozen() and not unit.is_stunned() \
		and (not game.has_kw(unit, "inerte") or game.inert_combat_override_active(unit)) \
		and not game.has_kw(unit, "obsessao")


## True while `player` may declare attackers (their own "attacks" window, nothing pending).
func in_attacks_window(player: int) -> bool:
	return game.phase == "combat" and game.window == "attacks" and player == game.active \
		and game.priority == player and game.stack.is_empty()


func in_blockers_window(player: int) -> bool:
	return game.phase == "combat" and game.window == "blockers" \
		and player == game.opponent(game.active) and game.priority == player and game.stack.is_empty()


func in_damage_assignment_window(player: int) -> bool:
	return game.phase == "combat" and game.window == "damage_assignment" and player == game.active \
		and game.priority == player and game.stack.is_empty()


## True while `player` holds priority in one of the response windows of a declared attack with an
## empty stack (the "Reagir?" moment). Readable from the public state alone.
func is_reacting(player: int) -> bool:
	return game.phase == "combat" and game.window in ["attackers_response", "blockers_response", "end_combat"] \
		and game.priority == player and game.stack.is_empty()


# --- attackers ---------------------------------------------------------------------------------

func toggle_attacker(player: int, attacker_uid: int) -> bool:
	if not in_attacks_window(player):
		return false
	var attacker := game.find_unit(attacker_uid)
	if attacker == null or attacker.owner != player or not game.can_attack(attacker):
		return false
	if selected_attackers.has(attacker_uid):
		if game.must_attack(attacker):
			return false # it has to attack
		selected_attackers.erase(attacker_uid)
	else:
		selected_attackers.append(attacker_uid)
	return true


func select_all_attackers(player: int) -> bool:
	if not in_attacks_window(player):
		return false
	selected_attackers.clear()
	for attacker: Card in game.players[player]["board"]:
		if game.can_attack(attacker):
			selected_attackers.append(attacker.uid)
	return true


## Declares all selected and mandatory attackers together.
func declare_attackers(player: int) -> bool:
	if not in_attacks_window(player):
		return false
	var chosen: Array[int] = []
	for uid in selected_attackers + game.forced_attackers(player):
		var attacker := game.find_unit(uid)
		if attacker != null and attacker.owner == player and game.can_attack(attacker) and not chosen.has(uid):
			chosen.append(uid)
	if chosen.is_empty():
		selected_attackers.clear()
		end_combat()
		return true
	selected_attackers = chosen.duplicate()
	declared_attackers = chosen.duplicate()
	block_assignments.clear()
	blocker_assignments.clear()
	blocker_orders.clear()
	damage_assignments.clear()
	damage_dealt = false
	var player_uid: int = GameState.LEADER_UID[game.opponent(player)]
	for chosen_uid in chosen:
		var attacker := game.find_unit(chosen_uid)
		# Prontidao only prevents the tap caused by declaring an attack.
		if not game.has_kw(attacker, "prontidao"):
			attacker.exhausted = true
		attacker.attacks_made += 1
		game.emit_event({
			"type": "attack", "player": player, "attacker": chosen_uid, "target": player_uid,
			"attacker_card_id": attacker.card_id, "target_card_id": "",
		})
	game.players[player]["attacked"] = true
	game.step = "attackers_response"
	game.window = "attackers_response"
	game.priority = game.active
	game.stack_passed = false
	game.emit_event({ "type": "attackers_declared", "player": player, "attackers": declared_attackers.duplicate() })
	game.emit_event({ "type": "turn_step", "step": "attackers_response", "player": player })
	for uid in declared_attackers:
		var declared_attacker := game.find_unit(uid)
		if declared_attacker != null:
			game.fire_trigger(declared_attacker, "before_attack", player_uid)
			game.fire_trigger(declared_attacker, "on_attack", 0)
			game.fire_trigger(declared_attacker, "unit_attacked", 0)
	var attack_event := GameEvent.new("attackers_declared", player)
	attack_event.amount = declared_attackers.size()
	game.bus().emit(attack_event)
	game.check_state()
	return true


func declare_all_attackers(player: int) -> bool:
	if not select_all_attackers(player):
		return false
	return declare_attackers(player)


# --- blockers ----------------------------------------------------------------------------------

## Both players passed after the attackers were declared: the defender chooses blockers.
func start_blockers() -> void:
	game.step = "blockers"
	game.window = "blockers"
	game.priority = game.opponent(game.active)
	game.stack_passed = false
	game.emit_event({ "type": "turn_step", "step": "blockers", "player": game.priority })
	for attacker_uid in declared_attackers:
		var attacker := game.find_unit(attacker_uid)
		var protector := oldest_ready_provocation(game.priority, individual_blocker_minimum(attacker), attacker)
		if protector == null:
			continue
		provocation_attackers[attacker_uid] = true
		block_assignments[attacker_uid] = [protector.uid]
		if not blocker_assignments.has(protector.uid):
			blocker_assignments[protector.uid] = []
		blocker_assignments[protector.uid].append(attacker_uid)
		game.emit_event({ "type": "block_assigned", "player": game.priority, "attacker": attacker_uid, "blocker": protector.uid })


## Untapped, alive and able to block: what a Provocação unit needs to intercept.
func _can_intercept(unit: Card) -> bool:
	return not unit.exhausted and game.hp_left(unit) > 0 and unit_can_block(unit)


## True when both lists hold the same cards in the same order.
func _same_cards(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for index in a.size():
		if a[index] != b[index]:
			return false
	return true


## The oldest able, untapped defender with Provocação intercepts attacks regardless of reach.
func oldest_ready_provocation(player: int, min_atk := 0, attacker: Card = null) -> Card:
	var oldest: Card = null
	for unit: Card in game.players[player]["board"]:
		if not _can_intercept(unit) or _block_pair_forbidden(attacker, unit) or not game.has_kw(unit, "provocacao") or (min_atk > 0 and game.atk_of(unit) < min_atk):
			continue
		if oldest == null or unit.uid < oldest.uid:
			oldest = unit
	return oldest


## The defender's units that could block `attacker_uid` right now: untapped, able to block, with a
## voluntary block left, not already blocking this attacker, and able to reach it.
func block_candidates_for(attacker_uid: int, player: int) -> Array[int]:
	var out: Array[int] = []
	if not in_blockers_window(player) or not declared_attackers.has(attacker_uid):
		return out
	var attacker := game.find_unit(attacker_uid)
	if attacker == null:
		return out
	for blocker: Card in game.players[player]["board"]:
		if can_assign_blocker_card(attacker, blocker):
			out.append(blocker.uid)
	return out


## A restriction on this pairing, not on blocking any other attacker.
func _block_pair_forbidden(attacker: Card, blocker: Card) -> bool:
	return attacker != null and blocker != null and not attacker.is_silenced() \
		and int(blocker.dot_markers.get("veneno", 0)) > 0 \
		and bool(game.card_of(attacker).get("unblockable_by_poisoned", false))


## Single pairing check for UI/AI callers that already hold the exact units.
func can_assign_blocker_card(attacker: Card, blocker: Card) -> bool:
	if attacker == null or blocker == null or attacker.owner == blocker.owner or blocker.exhausted or not unit_can_block(blocker) or _block_pair_forbidden(attacker, blocker):
		return false
	var blocking: Array = blocker_assignments.get(blocker.uid, [])
	return int(combat_block_counts.get(blocker.uid, 0)) + blocking.size() < 1 and can_reach(blocker, attacker)


func assign_blocker(player: int, attacker_uid: int, blocker_uid: int) -> bool:
	if not block_candidates_for(attacker_uid, player).has(blocker_uid):
		return false
	if not block_assignments.has(attacker_uid):
		block_assignments[attacker_uid] = []
	block_assignments[attacker_uid].append(blocker_uid)
	if not blocker_assignments.has(blocker_uid):
		blocker_assignments[blocker_uid] = []
	blocker_assignments[blocker_uid].append(attacker_uid)
	game.emit_event({ "type": "block_assigned", "player": player, "attacker": attacker_uid, "blocker": blocker_uid })
	return true


## Any complete voluntary block is a real decision, including combined ATK for Intimidação.
func has_legal_block(player: int) -> bool:
	for attacker_uid in declared_attackers:
		var candidates := block_candidates_for(attacker_uid, player)
		if not candidates.is_empty() and intimidation_shortfall(game.find_unit(attacker_uid), candidates) == 0:
			return true
	return false


## Removes a voluntary block. The attacker uid is optional; 0 selects the last assignment.
func unassign_blocker(player: int, blocker_uid: int, attacker_uid := 0) -> bool:
	if not in_blockers_window(player) or not blocker_assignments.has(blocker_uid):
		return false
	var blocked: Array = blocker_assignments[blocker_uid]
	if attacker_uid == 0:
		attacker_uid = int(blocked[blocked.size() - 1])
	if not blocked.has(attacker_uid):
		return false
	var attacker := game.find_unit(attacker_uid)
	var forced_blocker := oldest_ready_provocation(player, individual_blocker_minimum(attacker), attacker)
	if forced_blocker != null and forced_blocker.uid == blocker_uid:
		return false
	blocked.erase(attacker_uid)
	if blocked.is_empty():
		blocker_assignments.erase(blocker_uid)
	if block_assignments.has(attacker_uid):
		block_assignments[attacker_uid].erase(blocker_uid)
		if block_assignments[attacker_uid].is_empty():
			block_assignments.erase(attacker_uid)
	game.emit_event({ "type": "block_unassigned", "player": player, "attacker": attacker_uid, "blocker": blocker_uid })
	return true


## The defender is done blocking. Refused while an intimidating attacker has a block that is too weak
## (the defender adds blockers or takes them back first).
func confirm_blockers(player: int) -> bool:
	if not in_blockers_window(player):
		return false
	if not short_blocked_attackers().is_empty():
		return false
	blocker_orders.clear()
	for attacker_uid in declared_attackers:
		blocker_orders[int(attacker_uid)] = (block_assignments.get(int(attacker_uid), []) as Array).duplicate()
		for blocker_uid in block_assignments.get(int(attacker_uid), []):
			var blocker := game.find_unit(int(blocker_uid))
			if blocker != null and not game.has_kw(blocker, "provocacao"):
				combat_block_counts[int(blocker_uid)] = int(combat_block_counts.get(int(blocker_uid), 0)) + 1
	game.step = "blockers_response"
	game.window = "blockers_response"
	game.priority = game.active
	game.stack_passed = false
	game.emit_event({ "type": "blockers_declared", "player": player, "assignments": block_assignments.duplicate(true) })
	game.emit_event({ "type": "turn_step", "step": "blockers_response", "player": game.active })
	for attacker_uid in declared_attackers:
		for blocker_uid in block_assignments.get(int(attacker_uid), []):
			var blocker := game.find_unit(int(blocker_uid))
			if blocker == null:
				continue
			_emit_block_triggers(int(blocker_uid), int(attacker_uid), player)
	# Block assignments are final; resolve these hits before ordinary combat damage.
	for uid in declared_attackers:
		if not thorson_block_damage.has(uid):
			continue
		thorson_block_damage.erase(uid)
		var source := game.find_unit(int(uid))
		if source == null:
			continue
		for blocker_uid in blocker_orders.get(int(uid), []):
			game.deal_damage(int(blocker_uid), 2, source)
	game.check_state()
	return true


func _emit_block_triggers(blocker_uid: int, attacker_uid: int, player: int) -> void:
	var blocker := game.find_unit(blocker_uid)
	if blocker == null:
		return
	var player_uid: int = GameState.LEADER_UID[player]
	game.emit_event({ "type": "block", "player": player, "uid": blocker_uid, "attacker": attacker_uid, "target": player_uid, "cost": 0 })
	game.fire_trigger(blocker, "on_block", attacker_uid)
	game.fire_trigger(blocker, "unit_blocked", attacker_uid)
	var blocked_attacker := game.find_unit(attacker_uid)
	if blocked_attacker != null:
		game.fire_trigger(blocked_attacker, "on_blocked", blocker_uid)
		# UCLA1 compatibility: these authored triggers now mean fighting an actual blocker.
		game.fire_trigger(blocked_attacker, "on_challenge", blocker_uid)
		game.fire_trigger(blocker, "on_challenged", attacker_uid)


func blocker_order_for(attacker_uid: int) -> Array:
	return (blocker_orders.get(attacker_uid, block_assignments.get(attacker_uid, [])) as Array).duplicate()


# --- damage assignment -------------------------------------------------------------------------

func _live_blockers_for(attacker_uid: int) -> Array[Card]:
	var out: Array[Card] = []
	var attacker := game.find_unit(attacker_uid)
	for blocker_uid in blocker_order_for(attacker_uid):
		var blocker := game.find_unit(int(blocker_uid))
		if blocker != null and not _block_pair_forbidden(attacker, blocker) and (blocker_assignments.get(int(blocker_uid), []) as Array).has(attacker_uid):
			out.append(blocker)
	return out


## The damage that is lethal for `blocker` as far as the ordering rule goes (Toque Letal: 1).
func _lethal_damage_for(attacker: Card, blocker: Card) -> int:
	if game.has_kw(attacker, "toque_letal"):
		return 1
	return maxi(1, game.hp_left(blocker))


## Lucretia's extra hit, independent of her ordinary Rapidez.
func preemptive_blocker_damage(attacker: Card) -> bool:
	return attacker != null and not attacker.is_silenced() \
		and bool(game.card_of(attacker).get("preemptive_blocker_damage", false))


## The default split: each blocker in order gets lethal damage, the last one gets the rest.
func _default_damage_assignment(attacker: Card, blockers: Array[Card], power := -1) -> Dictionary:
	var out := { }
	var remaining := _wave_power_of(attacker) if power < 0 else power
	var tramples_over := attack_tramples(attacker)
	for index in blockers.size():
		var blocker: Card = blockers[index]
		var last_blocker := index == blockers.size() - 1
		var assigned := remaining if last_blocker and not tramples_over else mini(remaining, _lethal_damage_for(attacker, blocker))
		out[blocker.uid] = assigned
		remaining -= assigned
	return out


func attack_tramples(attacker: Card) -> bool:
	# Provocation forces a block; it does not remove the attacker's keyword.
	return tramples(attacker)


func _build_default_assignments() -> void:
	damage_assignments.clear()
	_life_power_at_assignment.clear()
	var uses_life := game.combat_uses_life(game.active)
	for attacker_uid in declared_attackers:
		var attacker := game.find_unit(int(attacker_uid))
		var blockers := _live_blockers_for(int(attacker_uid))
		if attacker != null and not blockers.is_empty():
			var power := game.strike_power_of(attacker)
			damage_assignments[int(attacker_uid)] = _default_damage_assignment(attacker, blockers, power)
			if uses_life:
				_life_power_at_assignment[attacker.uid] = power


## Atordoamento prevents a new block, not one already confirmed. Preserve the original target
## for this attacker while it remains alive and on the defending side. Lethal damage still hands
## off to the next ready Provocação, including between attackers in the same damage wave.
func _committed_or_ready_provocation(attacker_uid: int, defender: int) -> Card:
	var attacker := game.find_unit(attacker_uid)
	var assigned: Array = block_assignments.get(attacker_uid, [])
	if provocation_attackers.has(attacker_uid) and not assigned.is_empty():
		var first := game.find_unit(int(assigned[0]))
		if first != null and first.owner == defender and not _block_pair_forbidden(attacker, first) and first.is_stunned() \
				and game.hp_left(first) > 0 and game.has_kw(first, "provocacao") \
				and not first.exhausted and not first.is_frozen() \
				and (not game.has_kw(first, "inerte") or game.inert_combat_override_active(first)) \
				and not game.has_kw(first, "obsessao"):
			return first
	return oldest_ready_provocation(defender, individual_blocker_minimum(attacker), attacker)


## A response may remove or exhaust the current interceptor before damage. Recheck priority now.
func _refresh_provocation_interception(attacker_uid: int) -> bool:
	var defender := game.opponent(game.active)
	var protector := _committed_or_ready_provocation(attacker_uid, defender)
	var current: Array = block_assignments.get(attacker_uid, [])
	if protector != null:
		provocation_attackers[attacker_uid] = true
		if current.has(protector.uid):
			return false
		if not block_assignments.has(attacker_uid):
			block_assignments[attacker_uid] = []
		block_assignments[attacker_uid].push_front(protector.uid)
		if not blocker_assignments.has(protector.uid):
			blocker_assignments[protector.uid] = []
		blocker_assignments[protector.uid].append(attacker_uid)
		blocker_orders[attacker_uid] = block_assignments[attacker_uid].duplicate()
		game.emit_event({ "type": "block_assigned", "player": defender, "attacker": attacker_uid, "blocker": protector.uid })
		_emit_block_triggers(protector.uid, attacker_uid, defender)
		return true
	elif provocation_attackers.has(attacker_uid) and not current.is_empty():
		var assigned_blocker := game.find_unit(int(current[0]))
		if assigned_blocker == null or game.has_kw(assigned_blocker, "provocacao"):
			_remove_blockers_for_attack(attacker_uid)
			return true
	return false


func _prune_forbidden_blocks(attacker_uid: int) -> void:
	var attacker := game.find_unit(attacker_uid)
	for uid: int in (block_assignments.get(attacker_uid, []) as Array).duplicate():
		if not _block_pair_forbidden(attacker, game.find_unit(uid)):
			continue
		(block_assignments[attacker_uid] as Array).erase(uid)
		(blocker_orders.get(attacker_uid, []) as Array).erase(uid)
		if blocker_assignments.has(uid):
			(blocker_assignments[uid] as Array).erase(attacker_uid)
			if (blocker_assignments[uid] as Array).is_empty():
				blocker_assignments.erase(uid)
		game.emit_event({ "type": "block_unassigned", "player": game.opponent(game.active), "attacker": attacker_uid, "blocker": uid })


func _remove_blockers_for_attack(attacker_uid: int) -> void:
	for blocker_uid in block_assignments.get(attacker_uid, []):
		if blocker_assignments.has(blocker_uid):
			(blocker_assignments[blocker_uid] as Array).erase(attacker_uid)
			if (blocker_assignments[blocker_uid] as Array).is_empty():
				blocker_assignments.erase(blocker_uid)
	block_assignments.erase(attacker_uid)
	blocker_orders.erase(attacker_uid)
	damage_assignments.erase(attacker_uid)


## Both players passed after the blockers: the attacker assigns damage. When there is nothing to
## decide the damage is dealt at once.
func start_damage_assignment() -> bool:
	if game.phase != "combat" or game.window != "blockers_response" or not game.stack.is_empty():
		return false
	# A response can remove the current interceptor or make an older one unable to intercept.
	# Resolve any newly created block triggers before damage, then verify the next protector again.
	for _attempt in 16:
		var changed := false
		for attacker_uid in declared_attackers:
			_prune_forbidden_blocks(int(attacker_uid))
			changed = _refresh_provocation_interception(int(attacker_uid)) or changed
		if not changed:
			break
		game.check_state()
		if not game.stack.is_empty():
			game.step = "blockers_response"
			game.window = "blockers_response"
			game.priority = game.active
			game.stack_passed = false
			return true
	_build_default_assignments()
	game.step = "damage_assignment"
	game.window = "damage_assignment"
	game.priority = game.active
	game.stack_passed = false
	if damage_assignment_is_trivial():
		return confirm_damage_assignments(game.active)
	game.emit_event({ "type": "damage_assignment_started", "player": game.active, "assignments": damage_assignments.duplicate(true) })
	game.emit_event({ "type": "turn_step", "step": "damage_assignment", "player": game.active })
	return true


## True when there is nothing to decide: every blocked attacker has exactly one live blocker and no
## Sobrepujança.
func damage_assignment_is_trivial() -> bool:
	for attacker_uid in damage_assignments:
		if damage_split_has_choice(int(attacker_uid)):
			return false
	return true


func damage_split_has_choice(attacker_uid: int) -> bool:
	var attacker := game.find_unit(attacker_uid)
	if attacker == null:
		return false
	var blockers := _live_blockers_for(attacker_uid)
	if preemptive_blocker_damage(attacker) or blockers.is_empty() or (blockers.size() == 1 and not attack_tramples(attacker)):
		return false
	# If the first blocker needs all the damage (or more), no later blocker or player can take any.
	return game.strike_power_of(attacker) > _lethal_damage_for(attacker, blockers.front())


func has_edited_damage_split() -> bool:
	for attacker_uid in damage_assignments:
		var attacker := game.find_unit(int(attacker_uid))
		if attacker != null and damage_assignments[attacker_uid] != _default_damage_assignment(attacker, _live_blockers_for(int(attacker_uid))):
			return true
	return false


func adjust_damage_assignment(player: int, attacker_uid: int, blocker_uid: int, delta: int) -> bool:
	if not in_damage_assignment_window(player) or delta == 0:
		return false
	var attacker := game.find_unit(attacker_uid)
	if attacker == null or preemptive_blocker_damage(attacker) or not damage_assignments.has(attacker_uid) or not damage_assignments[attacker_uid].has(blocker_uid):
		return false
	var next := int(damage_assignments[attacker_uid][blocker_uid]) + delta
	if next < 0 or next > game.strike_power_of(attacker):
		return false
	damage_assignments[attacker_uid][blocker_uid] = next
	game.emit_event({ "type": "damage_assignment_changed", "player": player, "attacker": attacker_uid, "blocker": blocker_uid, "amount": next })
	return true


func reset_damage_assignment(player: int) -> bool:
	if not in_damage_assignment_window(player):
		return false
	_build_default_assignments()
	game.emit_event({ "type": "damage_assignments_reset", "player": player, "assignments": damage_assignments.duplicate(true) })
	return true


## The split follows the rules: it adds up to the attacker's ATK (with Sobrepujança it may be less,
## the rest tramples, but then every blocker must have lethal damage), and a blocker later in the
## order gets nothing until each earlier one has lethal damage.
func damage_assignments_are_legal() -> bool:
	for attacker_uid in declared_attackers:
		var attacker := game.find_unit(int(attacker_uid))
		if attacker == null:
			continue
		var blockers := _live_blockers_for(int(attacker_uid))
		if blockers.is_empty():
			continue
		var amounts: Dictionary = damage_assignments.get(int(attacker_uid), { })
		var total := 0
		for blocker in blockers:
			var amount := int(amounts.get(blocker.uid, 0))
			if amount < 0:
				return false
			total += amount
		var tramples_over := attack_tramples(attacker)
		var power := game.strike_power_of(attacker)
		if (tramples_over and total > power) or (not tramples_over and total != power):
			return false
		if tramples_over and total < power:
			for blocker in blockers:
				if int(amounts.get(blocker.uid, 0)) < _lethal_damage_for(attacker, blocker):
					return false
		for index in blockers.size():
			if int(amounts.get(blockers[index].uid, 0)) <= 0:
				continue
			for earlier in index:
				if int(amounts.get(blockers[earlier].uid, 0)) < _lethal_damage_for(attacker, blockers[earlier]):
					return false
	return true


func confirm_damage_assignments(player: int) -> bool:
	if not in_damage_assignment_window(player) or not damage_assignments_are_legal():
		return false
	game.step = "damage"
	game.emit_event({ "type": "combat_damage" })
	game.emit_event({ "type": "turn_step", "step": "damage", "player": game.active })
	game.combat_damage = true
	_resolve_legacy_bonus_attacks()
	for step in STRIKE_STEPS:
		game.begin_forecast_batch()
		_strike_at(step)
		game.check_state()
		game.end_forecast_batch()
	# Ataque Duplo: a second full exchange, again in Rapidez order, for the fights that have one
	for step in STRIKE_STEPS:
		game.begin_forecast_batch()
		_strike_at(step, true)
		game.check_state()
		game.end_forecast_batch()
	# a player that drops to 0 still takes the remaining strikes (overkill); the result is decided
	# once, here
	game.combat_damage = false
	game.check_state()
	game.check_leaders()
	damage_dealt = true
	_pay_wear_after_attack()
	spend_postponed_mana()
	if game.phase == "over":
		return true
	game.emit_event({ "type": "combat_damage_resolved", "player": game.active })
	end_combat()
	return true


## Every combatant whose Rapidez equals `step` deals its combat damage now: attackers hit their
## blockers (as assigned) or the player, blockers hit back at every attacker they block. All the
## blows of one step land together, so a unit killed in this step still strikes in it.
## `second`: the Ataque Duplo exchange. An attacker with it strikes again and its blockers hit back
## again; a blocker with it strikes its attacker again and that attacker hits back at it.
func _strike_at(step: int, second := false) -> void:
	_capture_life_strikes(step)
	if not declared_attackers.is_empty():
		game.emit_event({"type": "combat_strike_wave", "step": step, "second": second})
	var defending_player := game.opponent(game.active)
	var player_uid: int = GameState.LEADER_UID[defending_player]
	for attacker_uid in declared_attackers:
		var attacker := game.find_unit(int(attacker_uid))
		if attacker == null:
			continue
		var assigned_blockers: Array = block_assignments.get(int(attacker_uid), [])
		if bool(game.card_of(attacker).get("unblockable_by_poisoned", false)):
			assigned_blockers = assigned_blockers.filter(func(uid: int) -> bool: return not _block_pair_forbidden(attacker, game.find_unit(uid)))
		var live_blockers := _live_blockers_for(int(attacker_uid))
		# Provocação intercepts each attacker in declaration order. Once an interceptor has
		# lethal damage, the next ready one takes over; without one the attack reaches the player.
		var forced_interception := bool(provocation_attackers.get(attacker_uid, false))
		for blocker in live_blockers:
			if game.has_kw(blocker, "provocacao"):
				forced_interception = true
				break
		var declared_blockers := live_blockers.duplicate()
		if forced_interception:
			var protector := _committed_or_ready_provocation(int(attacker_uid), defending_player)
			live_blockers.clear()
			if protector != null:
				live_blockers.append(protector)
			# The interceptor is mandatory, not exclusive: the other units the defender chose to
			# block with still trade blows. Only an interceptor that can no longer intercept
			# (it already took lethal damage from an earlier attacker) gives way to the next one.
			for blocker in declared_blockers:
				if blocker != protector and not (game.has_kw(blocker, "provocacao") and not _can_intercept(blocker)):
					live_blockers.append(blocker)
		var attacker_doubles := has_double_strike(attacker)
		# Lucretia: an extra combat hit in the fastest wave, only against actual blockers.
		# Same-wave blockers still retaliate; the normal strike is a separate Rapidez wave.
		if not second and step == STRIKE_STEPS[0] and preemptive_blocker_damage(attacker):
			var opening_power := _wave_power_of(attacker)
			for blocker in live_blockers:
				if opening_power > 0:
					_deal_assigned_blow(attacker, blocker, opening_power, true)
		if strike_step(attacker) == step and (not second or attacker_doubles):
			var power := _wave_power_of(attacker)
			if assigned_blockers.is_empty() or (forced_interception and live_blockers.is_empty()):
				_hit_player(attacker, player_uid, power)
			else:
				var amounts: Dictionary = damage_assignments.get(int(attacker_uid), { })
				# Keep the split the attacker confirmed; only recompute it when the interceptor changed,
				# or for the second blow of an Ataque Duplo when a blocker died to the first one.
				if preemptive_blocker_damage(attacker):
					# Recompute the ordinary split using the survivors of the opening strike.
					amounts = _default_damage_assignment(attacker, live_blockers, power)
				elif forced_interception and not live_blockers.is_empty() and not _same_cards(live_blockers, declared_blockers):
					amounts = _default_damage_assignment(attacker, live_blockers)
				elif assigned_blockers.size() != (block_assignments.get(int(attacker_uid), []) as Array).size() \
						or (second and live_blockers.size() < assigned_blockers.size()) \
						or ((_wave_life_power.has(attacker.uid) or _life_power_at_assignment.has(attacker.uid))
						and power != int(_life_power_at_assignment.get(attacker.uid, -1))):
					amounts = _default_damage_assignment(attacker, live_blockers, power)
				var assigned_total := 0
				for blocker in live_blockers:
					var amount := int(amounts.get(blocker.uid, 0))
					assigned_total += amount
					if amount > 0:
						_deal_assigned_blow(attacker, blocker, amount)
				if attack_tramples(attacker) and power > assigned_total:
					_hit_player(attacker, player_uid, power - assigned_total)
		for blocker in live_blockers:
			if strike_step(blocker) == step and (not second or attacker_doubles or has_double_strike(blocker)):
				# A defending decoy takes its summoner's place in this exchange.
				if _redirected_target(attacker.uid, blocker.uid) == blocker.uid:
					_deal_assigned_blow(blocker, attacker)
		# the attacker hits back at a blocker that strikes it a second time
		if second and not attacker_doubles and strike_step(attacker) == step:
			for blocker in live_blockers:
				if has_double_strike(blocker):
					_deal_assigned_blow(attacker, blocker)
	_wave_life_power.clear()


## Snapshots at the start of each Rapidez wave: simultaneous hits must not weaken
## the other hit in that wave. Faster hits do change Vida for later waves.
func _capture_life_strikes(step: int) -> void:
	_wave_life_power.clear()
	if declared_attackers.is_empty():
		return
	for p in 2:
		if not game.combat_uses_life(p):
			continue
		for unit: Card in game.players[p]["board"]:
			if (strike_step(unit) == step or (step == STRIKE_STEPS[0] and preemptive_blocker_damage(unit))) and (declared_attackers.has(unit.uid) \
					or blocker_assignments.has(unit.uid) or game.has_kw(unit, "provocacao")):
				_wave_life_power[unit.uid] = game.strike_power_of(unit)


func _wave_power_of(unit: Card) -> int:
	if _wave_life_power.has(unit.uid):
		return int(_wave_life_power[unit.uid])
	return game.strike_power_of(unit)


## Substitute a decoy only for this exact blow, and never if it already left the board.
func register_combat_redirect(striker_uid: int, intended_uid: int, decoy_uid: int) -> void:
	if striker_uid > 0 and intended_uid > 0 and decoy_uid > 0:
		_combat_redirects[Vector2i(striker_uid, intended_uid)] = decoy_uid


func _redirected_target(striker_uid: int, intended_uid: int) -> int:
	var decoy_uid := int(_combat_redirects.get(Vector2i(striker_uid, intended_uid), 0))
	return decoy_uid if decoy_uid > 0 and game.find_unit(decoy_uid) != null else intended_uid


func _deal_assigned_blow(striker: Card, original: Card, amount := -1, spectral_opening := false) -> void:
	var uid := _redirected_target(striker.uid, original.uid)
	game.deal_combat_damage(uid, _blow_damage(striker, uid, amount), striker, spectral_opening)


## Barão Estrondoso's printed exception: a bonus exchange, before the volley.
## It belongs to combat damage, not a separate declaration or a new response window.
func _resolve_legacy_bonus_attacks() -> void:
	var pending := auto_attack_queue.duplicate()
	auto_attack_queue.clear()
	for uid in pending:
		var unit := game.find_unit(int(uid))
		if unit == null or not declared_attackers.has(unit.uid) or unit.is_frozen() or unit.is_stunned() or game.has_kw(unit, "prudencia"):
			continue
		var opponent := game.opponent(unit.owner)
		var targets: Array[int] = [GameState.LEADER_UID[opponent]]
		for other: Card in game.players[opponent]["board"]:
			targets.append(other.uid)
		var target_uid := targets[game.rng.randi_range(0, targets.size() - 1)]
		var target := game.find_unit(target_uid) if target_uid > 0 else null
		game.emit_event({
			"type": "attack", "player": unit.owner, "attacker": unit.uid, "target": target_uid,
			"attacker_card_id": unit.card_id, "target_card_id": target.card_id if target != null else "",
			"bonus": true,
		})
		if target_uid < 0:
			_hit_player(unit, target_uid, game.strike_power_of(unit))
			game.check_state()
			continue
		for strike in STRIKE_STEPS:
			var attacker := game.find_unit(int(uid))
			var defender := game.find_unit(target_uid)
			if attacker == null or defender == null:
				break
			var attacker_power := game.strike_power_of(attacker)
			var defender_power := game.strike_power_of(defender)
			if strike_step(attacker) == strike:
				_deal_assigned_blow(attacker, defender, attacker_power)
			if strike_step(defender) == strike:
				_deal_assigned_blow(defender, attacker, defender_power)
			game.check_state()


func _hit_player(attacker: Card, player_uid: int, base: int) -> void:
	attacker.leader_struck_turn = game.turn
	game.deal_combat_damage(player_uid, _blow_damage(attacker, player_uid, base), attacker)


## The blows have landed: the equipment that waited for them loses its Durability now.
func _pay_wear_after_attack() -> void:
	var owed := wear_after_attack.duplicate()
	wear_after_attack.clear()
	for entry: Dictionary in owed:
		var equipment: Card = entry["card"]
		if equipment.zone == TriggerBus.EQUIPPED: # it may have fallen off already (its unit died)
			game.bus().pay_durability(equipment, entry["effect"])


## Asks to spend all of `player`'s mana: right now, unless this combat's blows have not landed yet
## (then it is spent once they have, see spend_postponed_mana).
func spend_all_mana_after_attacks(player: int) -> void:
	if damage_dealt or declared_attackers.is_empty():
		_spend_all_mana(player)
	elif not players_to_spend_mana.has(player):
		players_to_spend_mana.append(player)


## The blows have landed: spends the mana that was waiting for this moment.
func spend_postponed_mana() -> void:
	var waiting := players_to_spend_mana.duplicate()
	players_to_spend_mana.clear()
	for player: int in waiting:
		_spend_all_mana(player)


func _spend_all_mana(player: int) -> void:
	game.drain_momentum(player)


## Crítico: every level is this much chance (in percent) that a blow is critical; level 4 is
## certain.
const CRITICO_CHANCE_PER_LEVEL := 25
## A critical blow adds this much damage (a card can set its own with "critico_maximo" at level 4).
const CRITICO_BONUS := 2


func _critical_bonus(striker: Card, target_hp: int, target_is_player: bool = false) -> int:
	var maximum_critical: Dictionary = striker.data().get("critico_maximo", { })
	var bonus := CRITICO_BONUS
	if striker.critico_total() >= 4:
		bonus = int(maximum_critical.get("bonus", CRITICO_BONUS))
		var threshold_key := "vida_minima_lider" if target_is_player else "vida_minima_alvo"
		var target_hp_threshold := int(maximum_critical.get(threshold_key, 0))
		if target_hp_threshold > 0 and target_hp >= target_hp_threshold:
			bonus = int(maximum_critical.get("bonus_alvo", bonus))
	return bonus


## The damage of one blow: `base` (the striker's ATK unless the blow carries only part of it, as an
## assigned share does), plus the Crítico bonus when the roll succeeds.
## The bonus is added before Armadura and Escudo (they work on the final number). A defender with
## "imune_critico" cancels the critical: no bonus, and nothing grows.
func _blow_damage(striker: Card, target_uid: int, base := -1) -> int:
	var damage := _wave_power_of(striker) if base < 0 else base
	# a Pacifista deals 0 (and a critical never adds to a zero blow)
	var level := striker.critico_total()
	if level <= 0 or damage <= 0:
		return damage
	# level 4 is certain and never touches the random generator
	if level < 4 and game.rng.randi_range(1, 100) > level * CRITICO_CHANCE_PER_LEVEL:
		return damage
	var target := game.find_unit(target_uid) if target_uid > 0 else null
	if target != null and target.data().get("imune_critico", false):
		game.emit_event({ "type": "crit_negated", "uid": target.uid })
		return damage
	game.emit_event({ "type": "crit", "uid": striker.uid })
	var target_hp := int(game.players[game.opponent(striker.owner)]["leader_hp"])
	if target != null:
		target_hp = game.hp_left(target)
	var bonus := _critical_bonus(striker, target_hp, target == null)
	# "critico_growth" (Vael): every critical blow raises his Crítico one level, up to 4, for ALL his
	# copies (hand, deck, field... and future ones, see GameState.grow_critico); the temporary levels
	# don't count
	if striker.data().get("critico_growth", false) and striker.critico < 4:
		game.grow_critico(striker)
		game.emit_event({ "type": "critico_up", "uid": striker.uid, "level": striker.critico_total() })
	return damage + bonus


# --- leaving combat ----------------------------------------------------------------------------

## Opens the sole closing response window, after damage or when there was no attack.
func end_combat() -> void:
	game.window = "end_combat"
	game.step = "end_combat"
	game.stack_passed = false
	if game.phase != "over":
		# a deck search opened by this attack (an on_attack/on_hit search effect) must stay open: the
		# player answers it first and the game then returns to the Main Phase
		if game.phase == "search":
			game.search_return = "main"
		else:
			game.phase = "combat"
		game.priority = game.active
		game.players[game.active]["attacked"] = true
		game.emit_event({ "type": "turn_step", "step": "end_combat", "player": game.active })


## Both players passed in the end-of-combat window: Main Phase 2 begins.
func finish_combat() -> void:
	_reward_surviving_blockers()
	_emit_surviving_combat_strikers()
	_emit_surviving_combat_recipients()
	for uid: int in enemy_combat_contacts:
		var unit := game.find_unit(uid)
		if unit != null and game.hp_left(unit) > 0:
			game.bus().emit(GameEvent.new("unit_survived_enemy_combat", unit.owner, unit))
	game.emit_event({ "type": "combat_end", "player": game.active })
	spend_postponed_mana()
	_clear_combat_state()
	game.phase = "main"
	game.step = "main2"
	game.window = ""
	game.priority = game.active
	game.stack_passed = false
	game.emit_event({ "type": "turn_step", "step": "main2", "player": game.active })
	var main_began := GameEvent.new("step_began", game.active)
	main_began.data["step"] = "main"
	game.bus().emit(main_began)


## Record damage that actually reached Vida; links and mitigation were already applied.
func note_combat_damage_received(unit: Card, amount: int) -> void:
	combat_damage_received[unit.uid] = int(combat_damage_received.get(unit.uid, 0)) + amount


func _emit_surviving_combat_recipients() -> void:
	for uid: int in combat_damage_received:
		var unit := game.find_unit(uid)
		if unit == null or unit.is_silenced() or game.hp_left(unit) <= 0:
			continue
		var event := GameEvent.new("unit_survived_combat_damage", unit.owner, unit)
		event.amount = int(combat_damage_received[uid])
		game.bus().emit(event)


func can_transfer_prior_shield(source: Card, target: Card) -> bool:
	return source != null and target != null and source.uid != target.uid \
		and source.owner == target.owner and source.shield and not target.shield \
		and not damage_dealt and not prior_departed_blockers.has(target.uid) \
		and blocker_assignments.has(target.uid)


func other_ally_survived_block(source: Card) -> bool:
	if source == null or surviving_blockers_turn != game.turn:
		return false
	for uid in surviving_blockers:
		if uid != source.uid and surviving_blockers[uid] == source.owner:
			return true
	return false


func _reward_surviving_blockers() -> void:
	if surviving_blockers_turn != game.turn:
		surviving_blockers_turn = game.turn
		surviving_blockers.clear()
	for uid in blocker_assignments:
		var survivor := game.find_unit(uid)
		if survivor == null or prior_departed_blockers.has(uid) or game.hp_left(survivor) <= 0:
			continue
		surviving_blockers[uid] = survivor.owner
		if prior_shield_recipients.has(uid):
			var context := EffectContext.new(game, survivor.owner)
			context.self_uid = uid
			context.source_card_id = "prior_do_cerne"
			EffectRegistry.parse({"action": "put_counters", "target": "self", "amount": int(prior_shield_recipients[uid])}).apply(context, uid)


## A unit can hit several times, but is offered once, in first positive hit order.
func note_combat_striker(source: Card) -> void:
	if not surviving_striker_candidates.has(source.uid):
		surviving_striker_candidates[source.uid] = source.owner


func _emit_surviving_combat_strikers() -> void:
	if surviving_striker_candidates.is_empty():
		return
	var interested: Dictionary = {}
	for p in 2:
		for unit: Card in game.players[p]["board"]:
			if unit.card_id == "aldren_bastiao_dos_vivos" and not unit.is_silenced():
				interested[p] = true
				break
	for uid: Variant in surviving_striker_candidates:
		var owner := int(surviving_striker_candidates[uid])
		if not interested.has(owner):
			continue
		var striker := game.find_unit(int(uid))
		if striker != null and striker.owner == owner and game.hp_left(striker) > 0:
			game.bus().emit(GameEvent.new("unit_survived_combat_hit", owner, striker))


## Esquiva condition (once per turn): by default the other unit has less Rapidez than the dodger.
## A card can override it with "esquiva": {"max_rapidez": N} = the other unit has Rapidez N or less.
func dodges(c: Card, source: Card) -> bool:
	var rule: Dictionary = c.data().get("esquiva", { })
	if rule.has("max_rapidez"):
		return source.rapidez_total() <= int(rule["max_rapidez"])
	return source.rapidez_total() < c.rapidez_total()


## The strike steps of one combat, fastest first (Rapidez 3 down to 0).
const STRIKE_STEPS := [3, 2, 1, 0]


## The step at which a combatant deals its combat damage: its Rapidez.
func strike_step(unit: Card) -> int:
	return unit.rapidez_total()


## Ataque Duplo: the "ataque_duplo" keyword, or a "critico_maximo" with "ataque_duplo" while the unit
## is at Crítico 4 (Vael). After the normal exchange, the fight is fought again: the unit strikes a
## second time and the units it fights hit back a second time, both rounds in Rapidez order.
func has_double_strike(unit: Card) -> bool:
	if game.has_kw(unit, "ataque_duplo"):
		return true
	var maximum_critical: Dictionary = unit.data().get("critico_maximo", { })
	return unit.critico_total() >= 4 and bool(maximum_critical.get("ataque_duplo", false))

# --- UCLA1 compatibility -------------------------------------------------------------

## Legacy callers can no longer select an enemy unit as an attack target.
func can_challenge(_attacker: Card, _target: Card) -> bool:
	return false


func attack_targets(attacker: Card) -> Array:
	if attacker == null or not game.can_attack(attacker):
		return []
	return [GameState.LEADER_UID[game.opponent(attacker.owner)]]


func forced_taunts(attacker: Card) -> Array:
	if attacker == null:
		return []
	var interrupter := oldest_ready_provocation(game.opponent(attacker.owner), individual_blocker_minimum(attacker), attacker)
	return [interrupter.uid] if interrupter != null else []


func attack(player: int, attacker_uid: int, target_uid: int) -> Array:
	if target_uid != GameState.LEADER_UID[game.opponent(player)] or not in_attacks_window(player):
		return []
	if not selected_attackers.has(attacker_uid) and not toggle_attacker(player, attacker_uid):
		return []
	if not declare_attackers(player):
		return []
	game.stack_system().settle()
	return game.flush_events()


func cheapest_block_cost(_player: int) -> int:
	return 0


func block_candidates(player: int) -> Array:
	var result: Array = []
	for attacker_uid in declared_attackers:
		for uid in block_candidates_for(attacker_uid, player):
			if not result.has(uid):
				result.append(uid)
	return result


func can_block_now(player: int) -> bool:
	return not block_candidates(player).is_empty()


func block(player: int, blocker_uid: int) -> bool:
	for attacker_uid in declared_attackers:
		if assign_blocker(player, attacker_uid, blocker_uid):
			return true
	return false


## Historical callers can inspect the first declared attack, but there is no pending one-off attack.
var pending_attack: Dictionary:
	get:
		if declared_attackers.is_empty() or damage_dealt:
			return {}
		return {"attacker": declared_attackers[0], "target": GameState.LEADER_UID[game.opponent(game.active)]}


func spend_all_momentum_after_attacks(player: int) -> void:
	spend_all_mana_after_attacks(player)


## Old Hikari checks whether the opposing blocker can hurt her before summoning a decoy.
func defender_will_counter(attacker: Card, defender: Card) -> bool:
	if game.strike_power_of(defender) <= 0:
		return false
	if strike_step(attacker) <= strike_step(defender):
		return true
	if game.has_kw(defender, "indestrutivel") or defender.shield:
		return true
	if game.has_kw(defender, "esquiva") and defender.dodge_turn != game.turn and dodges(defender, attacker):
		return true
	return game.damage_after_armor(defender, game.strike_power_of(attacker)) < game.hp_left(defender)
