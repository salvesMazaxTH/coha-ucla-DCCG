class_name EffectRegistry
extends RefCounted
## Maps each "action" of cards.json to its Effect class.
## A new action: write its class in this folder and add one line here.

const ManaOrbEffectScript = preload("res://scripts/engine/effects/mana_orb_effect.gd")
const AddDotEffectScript = preload("res://scripts/engine/effects/add_dot_effect.gd")
const DeathWardEffectScript = preload("res://scripts/engine/effects/death_ward_effect.gd")
const AutoAttackEffectScript = preload("res://scripts/engine/effects/auto_attack_effect.gd")
const SpendAllMomentumEffectScript = preload("res://scripts/engine/effects/spend_all_momentum_effect.gd")
const TopDeckToReservoirEffectScript = preload("res://scripts/engine/effects/top_deck_to_reservoir_effect.gd")
const GrantReservoirStoreEffectScript = preload("res://scripts/engine/effects/grant_reservoir_store_effect.gd")
const UntapReservoirEffectScript = preload("res://scripts/engine/effects/untap_reservoir_effect.gd")
const EquipSelfEffectScript = preload("res://scripts/engine/effects/equip_self_effect.gd")
const ShoutEffectScript = preload("res://scripts/engine/effects/shout_effect.gd")
const ChooseEffectScript = preload("res://scripts/engine/effects/choose_effect.gd")
const CounterUnlessPayScript = preload("res://scripts/engine/effects/counter_unless_pay_effect.gd")
const EchoNextSpellEffectScript = preload("res://scripts/engine/effects/echo_next_spell_effect.gd")
const SummonRandomEffectScript = preload("res://scripts/engine/effects/summon_random_effect.gd")
const LastingGrowthEffectScript = preload("res://scripts/engine/effects/lasting_growth_effect.gd")
const RedirectDamageEffectScript = preload("res://scripts/engine/effects/redirect_damage_effect.gd")
const ReflectCombatDamageEffectScript = preload("res://scripts/engine/effects/reflect_combat_damage_effect.gd")
const ConfiscateArmorEffectScript = preload("res://scripts/engine/effects/confiscate_armor_effect.gd")

static var ACTIONS: Dictionary = {
	"prior_transfer_shield": preload("res://scripts/engine/effects/prior_transfer_shield_effect.gd"),
	"thorson_spell": preload("res://scripts/engine/effects/thorson_spell_effect.gd"),
	"damage": DamageEffect,
	"sequence": preload("res://scripts/engine/effects/sequence_effect.gd"),
	"minimum_individual_blocker_atk": StaticEffect,
	"choose_effect": ChooseEffectScript,
	"combat_life_charge": preload("res://scripts/engine/effects/combat_life_charge_effect.gd"),
	"seal_other_creatures": preload("res://scripts/engine/effects/creature_seal_effect.gd"),
	"release_creature_seal": preload("res://scripts/engine/effects/creature_seal_effect.gd"),
	"sofi_vision": preload("res://scripts/engine/effects/sofi_vision_effect.gd"),
	"sofi_forecast": Effect, # offered in the turn's opening checkpoint before upkeep actions

	"heal_leader": HealEffect,
	"drain": HealEffect,
	"offer_event_drain": preload("res://scripts/engine/effects/optional_event_drain_effect.gd"),
	"accept_event_drain": preload("res://scripts/engine/effects/optional_event_drain_effect.gd"),
	"offer_shield_counter": preload("res://scripts/engine/effects/optional_shield_counter_effect.gd"),
	"pay_shield_counter": preload("res://scripts/engine/effects/optional_shield_counter_effect.gd"),
	"leader_max_up": HealEffect,
	"set_leader_max_hp": HealEffect,
	"heal_full": HealEffect,
	"heal_unit": HealEffect,
	"restorative_ebb": preload("res://scripts/engine/effects/restorative_ebb_effect.gd"),
	"draw": DrawEffect,
	"draw_discounted": DrawEffect,
	"tide_mark": TideMarkEffect,
	"search_deck": DeckEffect,
	"look_top": DeckEffect,
	"look_top_to_reservoir": DeckEffect,
	"scry": DeckEffect,
	"look_bottom": DeckEffect,
	"grave_retrieve": DeckEffect,
	"grave_to_hand": DeckEffect,
	"enemy_grave_banish": DeckEffect,
	"any_grave_banish": DeckEffect,
	"grave_copy_to_hand": DeckEffect,
	"enemy_hand_bottom": DeckEffect,
	"hand_to_bottom": DeckEffect,
	"take_control": ControlEffect,
	"enemy_hand_tax": DeckEffect,
	"freeze": FreezeEffect,
	"unfreeze": FreezeEffect,
	"stun": StunEffect,
	"cap_stats": CapStatsEffect,
	"add_dot": AddDotEffectScript,
	"add_fragment": AddFragmentEffect,
	"burn": AddDotEffectScript, # compatibility alias for old card data
	"exhaust": ExhaustEffect,
	"ready": ReadyEffect,
	"condemn": CondemnEffect,
	"freeze_slots": FreezeSlotsEffect,
	"add_card": AddCardEffect,
	"snowball": SnowballEffect,
	"snowball_level": SnowballLevelEffect,
	"transform_self": TransformEffect,
	"molt": preload("res://scripts/engine/effects/molt_effect.gd"),
	"sediment_gain": preload("res://scripts/engine/effects/sediment_effect.gd"),
	"sediment_heal": preload("res://scripts/engine/effects/sediment_effect.gd"),
	"sediment_armor": StaticEffect,
	"entropy_collapse": preload("res://scripts/engine/effects/entropy_collapse_effect.gd"),
	"discard_hand_pick": DeckEffect,
	"discard_if_over": DeckEffect,
	"discard_hand_all": DiscardHandEffect,
	"discard_hand_random": DiscardHandEffect,
	"enemy_sacrifice_pick": DeckEffect,
	"summon_hand_pick": DeckEffect,
	"fight": FightEffect,
	"summon": SummonEffect,
	"repeat_allied_enters": preload("res://scripts/engine/effects/repeat_allied_enters_effect.gd"),
	"summon_delayed": SummonEffect,
	"shuffle_into_deck": ShuffleIntoDeckEffect,
	"summon_random": SummonRandomEffectScript,
	"summon_from": SummonFromEffect,
	"summon_copy": SummonCopyEffect,
	"put_artifact": PutArtifactEffect,
	"rebuild_artifact": preload("res://scripts/engine/effects/rebuild_artifact_effect.gd"),
	"equip_table_artifact": EquipTableArtifactEffect,
	"equip_self": EquipSelfEffectScript,
	"inherit_equipment": InheritEquipmentEffect,
	"lose_durability": LoseDurabilityEffect,
	"arm_death_ward": DeathWardEffectScript,
	"arm_survival_ward": preload("res://scripts/engine/effects/survival_ward_effect.gd"),
	"arm_entry_interdiction": preload("res://scripts/engine/effects/entry_interdiction_effect.gd"),
	"redirect_next_damage": RedirectDamageEffectScript,
	"link_noncombat_damage": preload("res://scripts/engine/effects/link_noncombat_damage_effect.gd"),
	"reflect_combat_damage": ReflectCombatDamageEffectScript,
	"confiscate_armor": ConfiscateArmorEffectScript,
	"decoy": DecoyEffect,
	"mill": MillEffect,
	"pilhagem": preload("res://scripts/engine/effects/plunder_effect.gd"),
	"fatigue_burn": FatigueBurnEffect,
	"mill_pick": MillEffect,
	"revive": ReviveEffect,
	"revive_self": ReviveEffect,
	"revive_self_delayed": ReviveEffect,
	"revive_pick": ReviveEffect,
	"destroy": RemoveEffect,
	"pay_to_destroy": preload("res://scripts/engine/effects/pay_to_destroy_effect.gd"),
	"pay_destroy_from_zone": preload("res://scripts/engine/effects/pay_to_destroy_effect.gd"),
	"destroy_artifact": RemoveEffect,
	"destroy_enchantment": RemoveEffect,
	"destroy_artifact_or_enchantment": RemoveEffect,
	"inventory_artifacts": RemoveEffect,
	"banish": RemoveEffect,
	"return_to_hand": ReturnToHandEffect,
	"shuffle_transformed_into_deck": ShuffleDeathFormEffect,
	"kill_leader": RemoveEffect,
	"hold_veneno": HoldVenenoEffect,
	"block_healing": BlockHealingEffect,
	"grow_shared_x": GrowSharedXEffect,
	"lasting_growth": LastingGrowthEffectScript,
	"resolve_dot": ResolveDotEffect,
	"gather_resolve_dot": ResolveDotEffect,
	"veneno_lethal": VenenoLethalEffect,
	"sacrifice": SacrificeEffect,
	"sacrifice_pledge": preload("res://scripts/engine/effects/sacrifice_pledge_effect.gd"),
	"sacrifice_pledge_pay": preload("res://scripts/engine/effects/sacrifice_pledge_effect.gd"),
	"sacrifice_pledge_match": preload("res://scripts/engine/effects/sacrifice_pledge_effect.gd"),
	"fuse": FuseEffect,
	"gain_momentum": GainMomentumEffect,
	"gain_empty_mana_orbs": ManaOrbEffectScript,
	"refill_mana_orbs": ManaOrbEffectScript,
	"refill_eletroad_mana": ManaOrbEffectScript,
	"raise_max_momentum": RaiseMaxMomentumEffect,
	"top_deck_to_reservoir": TopDeckToReservoirEffectScript,
	"untap_reservoir": UntapReservoirEffectScript,
	"gain_battery": GainBatteryEffect,
	"empty_momentum_store": EmptyMomentumStoreEffect,
	"extra_turn": ExtraTurnEffect,
	"spend_all_momentum": SpendAllMomentumEffectScript,
	"restrict_play": RestrictPlayEffect,
	"restrict_attacks": RestrictAttacksEffect,
	"buff": BuffEffect,
	"put_counters": preload("res://scripts/engine/effects/put_counters_effect.gd"),
	"counter": CounterEffect,
	"counter_unless_pay": CounterUnlessPayScript,
	"resolve_counter_payment": CounterUnlessPayScript,
	"damage_leader_by_stack_cost": StackCostDamageEffect,
	"modify_cost": ModifyCostEffect,
	"discount_hand": DiscountHandEffect,
	"modify_cost_cards": ModifyCostCardsEffect,
	"echo_next_spell": EchoNextSpellEffectScript,
	"grant_play_discount": GrantPlayDiscountEffect,
	"cost_reduction": StaticEffect,
	"silence": SilenceEffect,
	"nullify_constants": NullifyConstantsEffect,
	"strip_defenses": StripEffect,
	"strip_armor": StripEffect,
	"strip_magic_shield": StripEffect,
	"suppress_keyword": StripEffect,
	"scale": StaticEffect,
	"base_scale": StaticEffect,
	"tribe_aura": StaticEffect,
	"armor_aura": StaticEffect,
	"equipped_aura": StaticEffect,
	"graveyard_armor": StaticEffect,
	"graveyard_damage_reduction": StaticEffect,
	"double_constants": StaticEffect,
	"double_enter": StaticEffect,
	"double_death": StaticEffect,
	"double_highest_ally_atk": StaticEffect,
	"suppress_enemy_enter": StaticEffect,
	"leader_undying": StaticEffect,
	"other_allies_life_floor": StaticEffect,
	"momentum_surge": StaticEffect,
	"momentum_cap": StaticEffect,
	"battery_cap": StaticEffect,
	"grant_reservoir_store": GrantReservoirStoreEffectScript,
	"keyword_aura": StaticEffect,
	"opponent_aura": StaticEffect,
	"opponent_cost_tax": StaticEffect,
	"spell_amplifier": StaticEffect,
	"strike_cap": StaticEffect,
	"inert_combat_override": StaticEffect,
	"auto_attack": AutoAttackEffectScript,
	"shout": ShoutEffectScript,
}

## Actions with no target: continuous abilities, never run by a trigger.
const STATIC_ACTIONS := [
	"cost_reduction",
	"scale",
	"base_scale",
	"tribe_aura",
	"armor_aura",
	"equipped_aura",
	"graveyard_armor",
	"graveyard_damage_reduction",
	"double_constants",
	"double_enter",
	"double_death",
	"double_highest_ally_atk",
	"suppress_enemy_enter",
	"leader_undying",
	"other_allies_life_floor",
	"momentum_surge",
	"momentum_cap",
	"battery_cap",
	"keyword_aura",
	"opponent_aura",
	"opponent_cost_tax",
	"spell_amplifier",
	"strike_cap",
	"inert_combat_override",
]


const DEFAULT_TARGETS := {"drain": "enemy_leader"}


static func is_known(action: String) -> bool:
	return ACTIONS.has(action)


## The Effect object for one JSON entry (an unknown action becomes an effect that does nothing).
static func parse(data: Dictionary) -> Effect:
	var effect_class: Variant = ACTIONS.get(String(data.get("action", "")), Effect)
	var effect: Effect = effect_class.new()
	var default_target := String(DEFAULT_TARGETS.get(data.get("action", ""), ""))
	if not default_target.is_empty() and not data.has("target"):
		var entry := data.duplicate()
		entry["target"] = default_target
		effect.setup(entry)
	else:
		effect.setup(data)
	return effect


## Effect objects for a JSON "effects" list, in the same order.
static func parse_list(entries: Array) -> Array:
	var effects: Array = []
	for data in entries:
		if data is Dictionary:
			effects.append(parse(data))
	return effects
