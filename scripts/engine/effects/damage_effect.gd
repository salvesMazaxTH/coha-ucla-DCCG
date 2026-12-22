class_name DamageEffect
extends Effect
## "damage": deals `amount` damage to each target.
## "amount_from": "sacrificed_atk" uses the attack of the unit a "sacrifice" just killed;
## "self_half_armor" uses half of this unit's own Armadura, rounded up (Tharox);
## "target_veneno_markers" deals `amount` damage per Veneno marker on the target (Hikari);
## "self_atk" uses this unit's current Ataque (its Ataque at the hit that fired the effect if it already died; Rália).
## "ally_reduce": {"element", "amount"} = own units of that element take only that much.
## "adjacent_amount": the units right beside each target also take this much (Deslizamento de Placas).
## "freeze": true also freezes each target that survives the damage (Mestra do Gelo Frígido).
## "stun": true also gives each target that survives the damage one Atordoamento marker.
## "amount_if_frozen": a target that is already Congelada takes this much instead of `amount` (Sabrina).
## "amount_if_stunned": same for a target that is already Atordoada (Layla's Ao Atacar).
## "amount_from": "momentum_left" deals `amount` damage per `divisor` Momentum the controller still has (Antena de Varal, Curto-Circuito).
## "amount_from": "own_graveyard_cards" deals `amount` damage per `divisor` cards in the controller's graveyard (Ossada Rancorosa).
## "graveyard_kind": with own_graveyard_cards, only cards of that type (unit/spell/artifact) in the graveyard count.
## "amount_from": "distinct_spells_cast_this_turn" counts other names cast by the controller this turn.
## "distinct_spell_damage_tier": {"min_names", "amount_per_name"} replaces the per-name rate at that threshold.
## "requires_allied_unit": a card ID (or any ID in a list) must be on the controller's board at resolution.
## "spend_momentum": true (with momentum_left) also spends all that Momentum (Curto-Circuito).
## "amount_from": "healing_this_round" deals `amount` damage per Vida the controller's Leader and units recovered this turn (Banquete Carmesim).
## "lifesteal": true heals the controller's Leader by the damage this effect really dealt (Rália).
## "lifesteal_self": true (with lifesteal) also heals this unit by that same damage, if it is still on the board.
## "spend_own_armor": true (with self_atk) also spends ALL of this unit's own Armadura and adds it to the damage (Farkoveth).
## "source_gain_per_kill": N = if the damage kills a unit, this unit permanently gains +N Ataque (Jovahr).
## "non_lethal": true = a Leader target takes at most the damage that leaves it with 1 Vida (Rai, Imortal Imperfeito).

var amount := 0
var amount_from := ""
var distinct_spell_damage_tier: Dictionary = {}
var ally_reduce: Dictionary = {}
var adjacent_amount := 0
var freezes_target := false
var stuns_target := false
var stun_if_source_rapidez := 0
var amount_if_frozen := 0
var amount_if_stunned := 0
## One untargeted jump from a previously stunned unit to the next living enemy, or to their Leader.
var jump_if_stunned := 0
var amount_if_leader := 0
var heals_by_damage_dealt := false
var heals_source_too := false
var divisor := 1
var spends_momentum := false
var source_gain_per_kill := 0
var graveyard_kind := ""
var attacker_tribe := ""
var token_tribe := ""
var spends_own_armor := false
var is_non_lethal := false
var required_allied_units: Array = []

func _read_parameters(data: Dictionary) -> void:
	divisor = maxi(1, int(data.get("divisor", 1)))
	spends_momentum = bool(data.get("spend_momentum", false))
	amount = int(data.get("amount", 0))
	amount_from = String(data.get("amount_from", ""))
	distinct_spell_damage_tier = data.get("distinct_spell_damage_tier", {})
	ally_reduce = data.get("ally_reduce", {})
	adjacent_amount = int(data.get("adjacent_amount", 0))
	freezes_target = bool(data.get("freeze", false))
	stuns_target = bool(data.get("stun", false))
	stun_if_source_rapidez = int(data.get("stun_if_source_rapidez", 0))
	amount_if_frozen = int(data.get("amount_if_frozen", 0))
	amount_if_stunned = int(data.get("amount_if_stunned", 0))
	jump_if_stunned = int(data.get("jump_if_stunned", 0))
	amount_if_leader = int(data.get("amount_if_leader", 0))
	heals_by_damage_dealt = bool(data.get("lifesteal", false))
	heals_source_too = bool(data.get("lifesteal_self", false))
	source_gain_per_kill = int(data.get("source_gain_per_kill", 0))
	graveyard_kind = String(data.get("graveyard_kind", ""))
	attacker_tribe = String(data.get("attacker_tribe", ""))
	token_tribe = String(data.get("token_tribe", ""))
	spends_own_armor = bool(data.get("spend_own_armor", false))
	is_non_lethal = bool(data.get("non_lethal", false))
	var requirement: Variant = data.get("requires_allied_unit", [])
	required_allied_units = requirement if requirement is Array else ([requirement] if requirement is String and not requirement.is_empty() else [])

func apply(context: EffectContext, target_uid: int) -> void:
	var game := context.game
	if not required_allied_units.is_empty():
		var has_required_unit := false
		for ally: Card in game.players[context.controller]["board"]:
			if ally.card_id in required_allied_units:
				has_required_unit = true
				break
		if not has_required_unit:
			return
	var damage_amount := context.sacrificed_attack if amount_from == "sacrificed_atk" else amount
	if amount_from == "event_amount":
		damage_amount = context.event.amount if context.event != null else 0
	if amount_from == "self_half_armor":
		var source_unit := game.find_unit(context.self_uid)
		damage_amount = ceili(game.armor_of(source_unit) / 2.0) if source_unit != null else 0
	if amount_from == "best_ally_half_armor":
		var best_armor := 0
		for ally: Card in game.players[context.controller]["board"]:
			best_armor = maxi(best_armor, game.armor_of(ally))
		damage_amount = ceili(best_armor / 2.0)
		if damage_amount <= 0:
			return
	if amount_from == "allied_armor_total":
		damage_amount = allied_armor_damage(game, context.controller, int(raw.get("max_amount", 2147483647)))
		if damage_amount <= 0:
			return
	if amount_from == "self_atk":
		damage_amount = _current_attack_of_source(context)
		if spends_own_armor:
			damage_amount += _spend_own_armor(context)
	if amount_from == "momentum_left":
		var momentum_left := int(game.players[context.controller]["momentum"])
		damage_amount = amount * (momentum_left / divisor)
		if spends_momentum:
			game.drain_momentum(context.controller)
		if damage_amount <= 0:
			return
	if amount_from == "own_graveyard_cards":
		var graveyard_size: int = game.graveyard_size_of_kind(context.controller, graveyard_kind)
		damage_amount = amount * (graveyard_size / divisor)
		if damage_amount <= 0:
			return
	if amount_from == "distinct_spells_cast_this_turn":
		var names := game.distinct_spell_names_cast(context.controller, context.source_id())
		var per_name := amount
		if not distinct_spell_damage_tier.is_empty() and names >= maxi(1, int(distinct_spell_damage_tier.get("min_names", 1))):
			per_name = int(distinct_spell_damage_tier.get("amount_per_name", amount))
		damage_amount = per_name * names
		if damage_amount <= 0:
			return
	if amount_from == "healing_this_round":
		damage_amount = game.damage_scaled_by_healing(context.controller, amount)
		if damage_amount <= 0:
			return
	if amount_from == "other_allied_attackers":
		damage_amount = amount * context.other_allied_attackers(attacker_tribe, bool(raw.get("attacker_sole_tribe", false)))
		if raw.has("max_amount"):
			damage_amount = mini(damage_amount, maxi(0, int(raw["max_amount"])))
		if damage_amount <= 0:
			return
	var victim := game.find_unit(target_uid)
	if amount_from == "allied_token_count":
		damage_amount = 0
		for ally: Card in game.players[context.controller]["board"]:
			if ally.is_token() and (token_tribe.is_empty() or token_tribe in ally.data().get("tribe", [])):
				damage_amount += amount
	if amount_from == "target_veneno_markers":
		var marker_count := int(victim.dot_markers.get("veneno", 0)) if victim != null else 0
		damage_amount = amount * marker_count
	# checked before the damage, so a freeze applied by this same effect doesn't count
	if amount_if_frozen > 0 and victim != null and game.is_frozen(victim):
		damage_amount = amount_if_frozen
	if amount_if_stunned > 0 and victim != null and victim.is_stunned():
		damage_amount = amount_if_stunned
	if amount_if_leader > 0 and GameState.LEADER_UID.has(target_uid):
		damage_amount = amount_if_leader
	if not ally_reduce.is_empty() and victim != null and victim.owner == context.controller \
			and CardDB.has_element(victim.data(), ally_reduce["element"]):
		damage_amount = int(ally_reduce["amount"])
	# a spell that already deals damage deals more under a "spell_amplifier" Constante (Ottilia Varnholt)
	var amplifier_bonus := game.spell_amplifier_bonus(context.controller, "damage") if context.is_spell_source() else 0
	if damage_amount > 0:
		damage_amount += amplifier_bonus
	if is_non_lethal and GameState.LEADER_UID.has(target_uid):
		var leader_hp := int(game.players[GameState.LEADER_UID.find(target_uid)]["leader_hp"])
		damage_amount = clampi(damage_amount, 0, maxi(0, leader_hp - 1))
	# the neighbours are found before any damage, so they stay the same if the target dies
	var neighbour_uids := _neighbours_of(game, victim) if adjacent_amount > 0 else []
	var jump_uid := _jump_after_stunned(game, victim, context.controller) if jump_if_stunned > 0 else 0
	var damage_dealt := game.deal_damage(target_uid, damage_amount, null, 0, context)
	if jump_uid != 0:
		game.deal_damage(jump_uid, jump_if_stunned, null, target_uid, context)
	var heal_block_turns := int(raw.get("block_healing_turns_on_hit", 0))
	if heal_block_turns > 0 and damage_dealt > 0 and victim != null and game.hp_left(victim) > 0:
		game.block_healing_on_unit(victim, heal_block_turns)
	# deaths are settled later, so a victim left with no Vida on the board is the one this damage killed
	if source_gain_per_kill > 0 and victim != null and damage_dealt > 0 and victim.hp_left() <= 0:
		_grant_kill_bonus(context)
	for neighbour_uid in neighbour_uids:
		damage_dealt += game.deal_damage(neighbour_uid, adjacent_amount + amplifier_bonus, null, 0, context)
	if heals_by_damage_dealt:
		game._heal_leader(context.controller, damage_dealt, context.heal_origin(), game.find_unit(context.self_uid), true)
		if heals_source_too:
			_heal_source_unit(context, damage_dealt)
	# a unit the damage already killed is gone from the board, so find_unit finds nothing to freeze
	if freezes_target:
		FreezeEffect.new().apply(context, target_uid)
	var source_for_stun := game.find_unit(context.self_uid)
	if stuns_target or (stun_if_source_rapidez > 0 and source_for_stun != null and source_for_stun.rapidez_total() >= stun_if_source_rapidez and victim != null and game.hp_left(victim) > 0):
		StunEffect.new().apply(context, target_uid)

## Effective Armadura on all allied units at resolution, with each unit's actual cap
## and buffs. prospective_armor is only supplied by AI before the incoming unit enters.
static func allied_armor_damage(game: GameState, p: int, maximum: int, prospective_armor := 0) -> int:
	var total := maxi(0, prospective_armor)
	for ally: Card in game.players[p]["board"]:
		total += game.armor_of(ally)
	return mini(total, maxi(0, maximum))


## Spends every point of Armadura the source unit has of its own and returns how much counted (0 if it already left).
func _spend_own_armor(context: EffectContext) -> int:
	var source_unit := context.game.find_unit(context.self_uid)
	if source_unit == null:
		return 0
	var counted_armor := context.game.armor_of(source_unit)
	if source_unit.armor_total() > 0:
		source_unit.lose_armor(source_unit.armor_total())
		source_unit.armor_spent_since_turn_start = true
	return counted_armor

## The unit that owns this effect permanently gains Ataque for a kill (nothing happens if it already left the board).
func _grant_kill_bonus(context: EffectContext) -> void:
	var source_unit := context.game.find_unit(context.self_uid)
	if source_unit == null:
		return
	source_unit.atk += source_gain_per_kill
	source_unit.record_stat_change(context.source_id(), "", {"atk": source_gain_per_kill})
	context.game.emit_event({"type": "buff", "uid": source_unit.uid, "atk": source_gain_per_kill, "hp": 0, "keywords": []})

## Heals the unit that owns this effect (never above its Vida); a unit that already left the board is not healed.
func _heal_source_unit(context: EffectContext, heal_amount: int) -> void:
	var source_unit := context.game.find_unit(context.self_uid)
	if source_unit == null or context.game.unit_heal_prevented(source_unit, heal_amount):
		return
	var healed := mini(heal_amount, source_unit.damage)
	if healed > 0:
		context.game.emit_event({"type": "heal", "uid": source_unit.uid, "amount": healed})
		source_unit.damage -= healed
		context.game.emit_unit_healed(source_unit, healed, context.heal_origin(), source_unit)

## The Ataque of the unit that owns this effect: live while it is on the board, otherwise the
## Ataque it had when it dealt the damage that fired an Ao Causar Dano (0 if neither is known).
func _current_attack_of_source(context: EffectContext) -> int:
	var source_unit := context.game.find_unit(context.self_uid)
	if source_unit != null:
		return context.game.atk_of(source_unit)
	if context.event != null:
		return int(context.event.data.get("dealer_atk", 0))
	return 0

func _jump_after_stunned(game: GameState, victim: Card, controller: int) -> int:
	if victim == null or victim.owner == controller or not victim.is_stunned():
		return 0
	var board: Array = game.players[victim.owner]["board"]
	var start := board.find(victim)
	if start < 0:
		return 0
	# Scan rightward only. If no living unit remains on that side, the jump hits the Leader.
	for index in range(start + 1, board.size()):
		var next: Card = board[index]
		if next != null and game.hp_left(next) > 0:
			return next.uid
	return GameState.LEADER_UID[victim.owner]


## The units right to the left and right of `unit` on its owner's board.
func _neighbours_of(game: GameState, unit: Card) -> Array:
	if unit == null:
		return []
	var board: Array = game.players[unit.owner]["board"]
	var index := board.find(unit)
	var neighbour_uids: Array = []
	for neighbour_index in [index - 1, index + 1]:
		if index >= 0 and neighbour_index >= 0 and neighbour_index < board.size():
			neighbour_uids.append(board[neighbour_index].uid)
	return neighbour_uids
