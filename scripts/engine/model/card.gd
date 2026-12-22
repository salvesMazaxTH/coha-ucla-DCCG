class_name Card
extends RefCounted
## One physical card. The same object travels between zones (deck, hand, board, graveyard,
## banished, stack) for the whole match, so a card can keep state and react wherever it is.
## Board fields are (re)initialized by enter_board(); permanent_buffs are the exception that survives
## a non-death return to hand or the Santuário. to_dict() gives the JSON form sent over the network.

var uid: int
var card_id: String
var owner: int
var zone := "" ## "deck" / "hand" / "board" / "relics" / "reservoir" / "graveyard" / "banished" / "sanctuary" / "stack" / "equipped" / ""
var discount := 0 ## costs this much less while it stays in hand (Tecnomante; negative = costs more, Cornélia Aldrovane); cleared when it leaves the hand
var turn_discount := 0 ## costs this much less until the end of the current turn while it stays in hand
var cost_zero_turn := -1 ## this copy costs 0 during this turn; -1 = no turn-specific zero cost
var cost_mod := 0 ## added to the cost in every zone and never reset (A Vagante Sombria: -1 per card of yours sent to the graveyard)
var permanent_buffs: Dictionary = {} ## permanent unit upgrades that survive a non-death return to hand or the Santuário
var banish_after_cast := false ## taken back from the graveyard by "grave_retrieve": it is banished when its next cast ends
var banish_upkeep_player := -1 ## controller at creation; preserved between zones, including a stolen card
var banish_upkeep_number := -1 ## that player's own_turns_started deadline; -1 means no pending deadline
var requiem_sacrifice_turn := -1 ## A creature cast via Réquiem must be sacrificed at this turn's end step.
var banish_at_turn_end := false ## put into play by "summon_hand_pick" (Dona Gertrudes): banished when the turn ends
var home_owner := -1 ## set only while the unit is under borrowed control ("take_control"): the player it really belongs to; -1 = it is under its own owner's control
var over: Dictionary = {} ## per-instance overrides of the card data (atk, hp, keywords, effects, text...)

# board state
var incarnation := false ## the Leader's Encarnação (from the Santuário), NOT the "mythic" rarity; it keeps the flag while it sits in a hand
var atk := 0
var hp := 0
var intrinsic_atk := 0 ## dynamic base stats from the unit's own ability, not a buff or bonus
var intrinsic_hp := 0
var damage := 0
var temp_atk := 0
var temp_hp := 0 ## extra Vida that lasts until the end of the turn; it soaks damage first, so nothing dies from it expiring
var temp_hp_until_next_turn := 0 ## extra Vida that lasts until this unit's owner's next turn starts
var rapidez := 0 ## Rapidez 0-3, as written on the card (0 = no Rapidez keyword): in a challenge, the faster unit deals its damage first (equal = at the same time)
var keywords: Array = []
var temp_keywords: Array = []
var rapidez_until_next_turn := 0 ## Rapidez lent only until this unit's owner's next turn starts (Corrente de Ar); the higher of this and `rapidez` counts
var temp_rapidez := 0 ## extra Rapidez that is ADDED on top and lasts until the end of the turn (Drake's power); the total is still capped at 3
var keywords_until_next_turn: Array = [] ## keywords granted only until this unit's owner's next turn starts (Cortina de Fumaça Barata); they leave then
var keywords_until_owner_turn_end: Array = [] ## keywords granted only until the end of the turn this unit's owner plays next (Jurema Falamansa's Pacifista on an enemy)
var lost_keywords: Array = [] ## keywords taken away only until the end of this turn (Saltador de Cerca); they come back then
var shield_until_end_turn := false ## True only for an unspent, temporary Escudo.
var shield := false:
	set(value):
		shield = value
		shield_until_end_turn = false
var temp_armor := 0 ## extra Armadura that ends when its owner's next turn starts
var turn_armor := 0 ## extra Armadura that ends with the current turn ("temp": true on a buff)
var temp_atk_until_next_turn := 0 ## extra Ataque that also ends when its owner's next turn starts ("atk_temp", e.g. Morakhan)
var armor := 0 ## Armadura: every damage instance is reduced by this much (stacks when given more)
var critico := 0 ## Crítico level 0-4 (0 = none): each combat blow has level x 25% chance to be a critical hit
var temp_critico := 0 ## extra Crítico levels that last until the end of the turn
var attacks_made := 0 ## attacks declared this turn (Ataque Duplo lets a unit attack twice before it is spent)
var magic_shield := false
var magic_shield_until_next_turn := false ## the Escudo Mágico was granted only until its owner's next turn starts (Tyren)
var magic_shield_until_end_turn := false ## the Escudo Mágico was granted with temp:true and expires at the current turn's end
var magic_shield_expires_after_turn := 0 ## global turn number whose end expires this Escudo Mágico; 0 = no deadline
const SUPREME_SHIELD_LENGTH := {"end_turn": 1, "next_turn": 2, "": 3} ## how long each expiry lasts, to keep the longest

var supreme_shield := false ## Escudo Supremo: one charge that absorbs absolutely anything aimed at this card (a free-standing artifact can hold it too)
var supreme_shield_expires := "" ## "" = until used; "next_turn" = until its owner's next turn starts; "end_turn" = until the current turn ends
var exhausted := false
var reservoir_revealed_turn := -1 ## face-up only during the turn this card entered the Reservoir
var revealed_in_hand := false ## this exact copy is known until it leaves the hand
var face_up_in_deck := false ## given back from the Reservoir: sits face-up at the deck bottom, skipped by the Reservoir
var sick := true
var bonus_atk := 0 ## from "constante" scale effects (see GameState.refresh_scaling)
var bonus_hp := 0
var has_bonus := false ## bonus_* were computed at least once (they only show up in to_dict then)
var surge_keywords: Array = [] ## keywords given while the owner has 11+ Momentum ("momentum_surge"); recomputed by refresh_scaling
var aura_keywords: Array = [] ## keywords an ally's "keyword_aura" Constante gives this unit right now; recomputed by refresh_scaling
var surge_critico := 0 ## Crítico level given by the same surge (the higher of it and the unit's own wins)
var surge_active := false ## the surge was on at the last refresh: Escudo is granted only when it turns on, not on every refresh
var plunder_until := -1 ## Last turn of a face-up Pilhagem offer.
var plunder_group := 0 ## Playing one card closes the other offers in its group.
var plunder_home := -1 ## Real owner, separate from temporary on-board control.
var exile_discount_turn := -1 ## Turn this copy received its playable exile replacement.
var prepared_turn := -1 ## When this public banished card was prepared; -1 if not prepared.
var counters := 0 ## Marcadores +1/+1; entram em atk/hp, mas não são bônus que sobrevivem à volta para a mão.
var frozen := 0 ## marcadores de Congelamento (perde 1 no fim do próprio turno)
var stunned := 0 ## marcadores de Atordoamento (perde 1 no fim do próprio turno)
var condemned_turn := 0 ## Condenada: the turn at whose START it dies; 0 = not condemned
var pending_self_revive_turn := 0 ## the turn at whose end this graveyard unit returns; 0 = none
var pending_self_revive_atk := 0
var pending_self_revive_hp := 0
var pending_self_revive_half_life := false
var dot_markers: Dictionary = {} ## accumulated periodic-status markers, keyed by dot id
var unripe_dot_markers: Dictionary = {} ## of those, the ones put on during the controller's own turn: they skip that turn's end tick
var fragments := 0 ## Fragmentos de Rai'Emofitir: +1 ATQ and 1 self-damage per turn each; they hop to an ally when the bearer dies
## Stats gained by a "lasting_growth" effect (Jeff The Death): kept in every zone, never reset by a zone change.
## Shared by every copy of the card its owner has (see GameState.add_lasting_growth); on the board they are part of atk / hp.
var lasting_growth_atk := 0
var lasting_growth_hp := 0
var tide_mark := false
var armor_spent_since_turn_start := false ## it spent its own Armadura since its owner's last turn began (Farkoveth)
var armor_spent_last_turn := false ## the flag above as it stood when its owner's current turn began
var used_turn: Dictionary = {} ## effect index -> turn it was last used (once_per_turn)
var capped_uses: Dictionary = {} ## effect index -> [turn, times it fired that turn] (max_per_turn on a unit trigger)
var conditional_uses_turn := -1 ## the turn "conditional_uses_per_turn" is counting (Seymour)
var conditional_uses := 0 ## how many Condicional effects of this card were triggered in that turn
var trigger_counts: Dictionary = {} ## trigger -> how many times this instance fired it, only counted for triggers that have "nth" effects (Vørn Ω)
var equipped_cards: Array[Card] = [] ## the equipment this unit wears, oldest first (see equipment_capacity)
var worn_grant: Dictionary = {} ## on an equipment card: what it gave its unit ({atk, hp, armor, keywords}); taken back when it leaves
var cap_atk_gain := 0 ## attack given so far by "cap_atk" buffs
var dodge_turn := -1 ## turn its Esquiva was last used
var aimed_dodge_turn := -1 ## turn its Esquiva can also avoid a targeted non-Instant effect
var leader_struck_turn := -1 ## turn it last struck the enemy Leader in combat, even if the blow did 0 damage
var last_combat_damage_turn := -1
var last_combat_damage_owner := -1
var activated_turn := -1 ## turn its Ao Ativar was last used
var activated_zone_used := false ## its zone-limited Ao Ativar was used before leaving this zone
var zone_used_effects: Dictionary = {} ## effect index -> true once a trigger with "once_per_zone" fired in this zone
var zone_capped_uses: Dictionary = {} ## card face + effect index -> firings since this card entered this zone
var provision_bonuses: Dictionary = {} ## provision name keys applied to this instance in its current zone
var capped_heal_turn := -1 ## turn in which this card last accepted a capped Leader-heal trigger ("per_turn_cap")
var capped_heal_total := 0 ## requested healing accepted by this card during that turn
var capped_heal_locked := false ## later triggers stay off after this instance reaches its per-turn cap
var heal_blocked_until := -1 ## while game turn <= this, this unit cannot recover Vida (block_healing); -1 = not blocked
var leader_damage_guard_turn := -1 ## turn in which this card reduced the first damage to its Leader
var death_ward_armed := false ## a free-standing artifact is ready to prevent one allied unit death
var sealed_by_uid := 0 ## A temporary, public exile bound to this exact board instance.
var destroyed_by_effect_player := -1 ## controller of a pending explicit destruction, reset on leaving the board
var banish_on_death := false ## its lethal damage came from a "banish_what_it_kills" unit: when it dies it is banished instead (see GameState._move_dead_units)
var sacrificed := false ## its lethal damage is a sacrifice: the Aliado Morre it causes is told so ("dying_sacrificed", Inspetora Orna Lutuosa); read and cleared in GameState._move_dead_units
var durability_used := 0 ## Durability points this artifact has lost so far (see durability_left)
var durability_uses := 0 ## firings of an effect with "durability_every_uses" since the artifact last lost Durability
## Where this unit's stat changes came from, for the card overlay's "Modificadores" panel. One entry per change:
## {"source": card id ("" = the Leader's power), "until": "" (permanent) / "end_turn" / "next_turn",
## and the stats it changed: "atk", "hp", "armor", "critico", "rapidez" (negative = debuff)}.
## It only explains the numbers; the real stats stay in atk / temp_atk / armor... (see record_stat_change).
var stat_sources: Array = []
var healing_progress := 0 ## Life restored while this enchantment instance has been on the field.
var stored_momentum := 0 ## Momentum held by an artifact with "momentum_store": N (Bateria de Segunda Mão); lost when it leaves the field

## Fields copy_modifiers_from leaves alone: who the card is and where it is, what only matters in other zones, and
## what a unit DID (not what was done to it).
const NOT_COPIED_FIELDS := ["uid", "card_id", "owner", "zone", "over", "incarnation", "equipped_cards", "worn_grant",
		"discount", "turn_discount", "cost_zero_turn", "cost_mod", "banish_after_cast", "banish_upkeep_player", "banish_upkeep_number", "banish_at_turn_end", "requiem_sacrifice_turn", "home_owner", "exile_discount_turn", "plunder_until", "plunder_group", "plunder_home",
		"intrinsic_atk", "intrinsic_hp",
		"pending_self_revive_turn", "pending_self_revive_atk", "pending_self_revive_hp", "pending_self_revive_half_life",
		"exhausted", "sick", "attacks_made", "armor_spent_since_turn_start", "armor_spent_last_turn", "used_turn", "capped_uses", "conditional_uses_turn", "conditional_uses",
		"trigger_counts", "dodge_turn", "leader_struck_turn", "last_combat_damage_turn", "last_combat_damage_owner", "activated_turn", "activated_zone_used", "zone_used_effects", "zone_capped_uses", "provision_bonuses", "capped_heal_turn", "capped_heal_total",
		"capped_heal_locked", "heal_blocked_until", "leader_damage_guard_turn", "death_ward_armed", "destroyed_by_effect_player", "banish_on_death", "durability_used", "durability_uses",
		"stored_momentum"]

## Card-data fields that are an ability or a keyword's number: silence() deletes them from the unit.
const SILENCED_FIELDS := ["preemptive_blocker_damage", "activated", "transform", "rapidez", "critico", "armor", "adjacent_armor", "esquiva", "inert", "imune_critico",
		"critico_growth", "critico_maximo", "toxico_level", "toxico_equals_attack", "toxico_ignores_immunity",
		"toxico_hits_leader", "leader_damage_reduction", "conditional_uses_per_turn",
		"lethal_touch_immune", "lethal_ward", "death_ward", "spell_discount", "banish_what_it_kills"]

func _init(card_uid: int, id: String, owner_player: int, in_zone: String = "") -> void:
	uid = card_uid
	card_id = id
	owner = owner_player
	zone = in_zone

## The player this card really belongs to: its owner, unless it is under borrowed control ("take_control"),
## in which case `owner` is the temporary controller and `home_owner` is the real one.
func rightful_owner() -> int:
	return plunder_home if plunder_home >= 0 else (home_owner if home_owner >= 0 else owner)

## Durability this artifact has left (-1 when the card has none: units, spells and "local" artifacts).
## Every artifact that is not "local" has "durability": N in its data; it loses points only as the card's own
## text says (an Ao Ativar, a Condicional firing, a discounted spell...) or from a "lose_durability" effect.
func durability_left() -> int:
	var total: int = int(data().get("durability", 0))
	if total <= 0:
		return -1
	return maxi(total - durability_used, 0)

## How many equipment this unit can wear at once: 1 unless its data says otherwise ("equipment_capacity": N, or -1 for no limit).
func equipment_capacity() -> int:
	return int(data().get("equipment_capacity", 1))

## The oldest equipment this unit wears, or null.
func first_equipment() -> Card:
	return null if equipped_cards.is_empty() else equipped_cards[0]

## True when equipping one more would not push an equipment back to the hand.
func has_equipment_room() -> bool:
	var capacity := equipment_capacity()
	return capacity < 0 or equipped_cards.size() < capacity

## Card data with this instance's overrides applied.
func data() -> Dictionary:
	return CardDB.card_for(card_id, {"over": over})

## Fichas include printed token cards and copies created with instance overrides.
func is_token() -> bool:
	return bool(over.get("token", CardDB.card(card_id).get("token", false)))


## Permanent identity of a stack; every token still retains its own UID and combat state.
## Ignore expired/temporary modifiers, damage, spent Escudos/Armadura, and turn counters.
func token_stack_key() -> String:
	var identity := over.duplicate()
	identity.erase("token")
	var stable_keywords: Array = keywords.duplicate()
	for keyword in temp_keywords + keywords_until_next_turn + keywords_until_owner_turn_end:
		if not data().get("keywords", []).has(keyword):
			stable_keywords.erase(keyword)
	for keyword in lost_keywords:
		if not stable_keywords.has(keyword):
			stable_keywords.append(keyword)
	stable_keywords.sort()
	var armor_granted := 0
	for change: Dictionary in stat_sources:
		if change.get("until", "") == "":
			armor_granted += int(change.get("armor", 0))
	var equipment_identity: Array = []
	for item: Card in equipped_cards:
		equipment_identity.append(item.card_id)
	equipment_identity.sort()
	return JSON.stringify([card_id, identity, atk, hp, critico, rapidez, stable_keywords, armor_granted, equipment_identity])


## Unlike the visual stack key, this includes transient state and per-instance effect uses.
func token_target_state_fields() -> Array[StringName]:
	var fields: Array[StringName] = []
	for property in get_property_list():
		var field: StringName = property["name"]
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and field != &"uid":
			fields.append(field)
	return fields


## This instance's effects as Effect objects: its own overrides if it has any, else the catalog's.
func effect_list() -> Array:
	if over.has("effects"):
		return EffectRegistry.parse_list(over["effects"])
	return CardDB.def(card_id).effects()

## Makes this card carry every modifier `source` carries right now, good or bad: buffs, damage, Armadura, shields,
## keywords (permanent and temporary), Congelada / Atordoamento / Condenada, periodic-status markers, stat sources...
## It reads every script variable of Card, so a modifier added to Card later is copied without touching this method.
## Not copied: identity (uid, owner, zone, overrides, equipment list; the caller handles those) and what the unit did
## this turn (tapped, summoning sickness, attacks made, effect uses), because the copy has just arrived.
func copy_modifiers_from(source: Card) -> void:
	for property in get_property_list():
		if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var property_name: String = property["name"]
		if NOT_COPIED_FIELDS.has(property_name):
			continue
		var value: Variant = source.get(property_name)
		if value is Array or value is Dictionary:
			value = value.duplicate(true)
		set(property_name, value)
	intrinsic_atk = 0
	intrinsic_hp = 0

## Puts fresh board state on the card as it enters the board.
func enter_board(is_incarnation: bool, overrides: Dictionary = {}) -> void:
	over = overrides
	pending_self_revive_turn = 0
	pending_self_revive_atk = 0
	pending_self_revive_hp = 0
	pending_self_revive_half_life = false
	var cd := data()
	var kws: Array = cd.get("keywords", []).duplicate()
	incarnation = is_incarnation
	banish_at_turn_end = false # a revived copy is a normal unit again
	requiem_sacrifice_turn = -1
	atk = int(cd["atk"])
	hp = int(cd["hp"])
	intrinsic_atk = 0
	intrinsic_hp = 0
	damage = 0
	temp_atk = 0
	temp_hp = 0
	temp_hp_until_next_turn = 0
	rapidez = int(cd.get("rapidez", 0))
	armor = int(cd.get("armor", 0))
	temp_armor = 0
	turn_armor = 0
	temp_atk_until_next_turn = 0
	magic_shield_until_next_turn = false
	magic_shield_until_end_turn = false
	magic_shield_expires_after_turn = 0
	supreme_shield = kws.has("escudo_supremo")
	supreme_shield_expires = ""
	critico = int(cd.get("critico", 0))
	temp_critico = 0
	attacks_made = 0
	shield = kws.has("escudo")
	magic_shield = kws.has("escudo_magico")
	kws.erase("escudo")
	kws.erase("escudo_magico")
	kws.erase("escudo_supremo")
	keywords = kws
	temp_keywords = []
	keywords_until_next_turn = []
	keywords_until_owner_turn_end = []
	rapidez_until_next_turn = 0
	temp_rapidez = 0
	lost_keywords = []
	exhausted = false
	sick = true
	bonus_atk = 0
	bonus_hp = 0
	has_bonus = false
	frozen = 0
	stunned = 0
	condemned_turn = 0
	dot_markers = {}
	unripe_dot_markers = {}
	counters = 0
	fragments = 0
	tide_mark = false
	armor_spent_since_turn_start = false
	armor_spent_last_turn = false
	used_turn = {}
	capped_uses = {}
	conditional_uses_turn = -1
	conditional_uses = 0
	trigger_counts = {}
	equipped_cards = []
	worn_grant = {}
	cap_atk_gain = 0
	dodge_turn = -1
	aimed_dodge_turn = -1
	leader_struck_turn = -1
	activated_turn = -1
	capped_heal_turn = -1
	capped_heal_total = 0
	capped_heal_locked = false
	heal_blocked_until = -1
	leader_damage_guard_turn = -1
	death_ward_armed = false
	stat_sources = []
	apply_permanent_buffs()
	atk += lasting_growth_atk
	hp += lasting_growth_hp

## Adds lasting growth (see lasting_growth_atk); on the board the unit's stats go up right away too.
func add_lasting_growth(atk_gain: int, hp_gain: int) -> void:
	lasting_growth_atk += atk_gain
	lasting_growth_hp += hp_gain
	if zone == "board":
		atk += atk_gain
		hp += hp_gain

## Rebuilds the permanent bonuses that belong to this card, not to an aura or equipment.
func apply_permanent_buffs() -> void:
	atk += int(permanent_buffs.get("atk", 0))
	hp += int(permanent_buffs.get("hp", 0))
	armor += int(permanent_buffs.get("armor", 0))
	critico += int(permanent_buffs.get("critico", 0))
	rapidez += int(permanent_buffs.get("rapidez", 0))
	cap_atk_gain = int(permanent_buffs.get("cap_atk_gain", 0))
	for keyword in permanent_buffs.get("keywords", []):
		if not keywords.has(keyword):
			keywords.append(keyword)
	if bool(permanent_buffs.get("shield", false)):
		shield = true
	if bool(permanent_buffs.get("magic_shield", false)):
		magic_shield = true
	if bool(permanent_buffs.get("supreme_shield", false)):
		grant_supreme_shield()
	for source_entry: Dictionary in permanent_buffs.get("sources", []):
		stat_sources.append(source_entry.duplicate())

## Saves positive, permanent changes made directly to the unit. Equipment is removed before this is called;
## temporary effects and bonuses computed from other cards live in separate fields and are not captured.
func capture_permanent_buffs() -> void:
	var cd := data()
	var printed_keywords: Array = cd.get("keywords", [])
	var upgrades := {
		"atk": maxi(0, atk - counters - int(cd.get("atk", 0)) - lasting_growth_atk), # the lasting growth is kept apart, not as a buff
		"hp": maxi(0, hp - counters - int(cd.get("hp", 0)) - lasting_growth_hp),
		"armor": maxi(0, armor - int(cd.get("armor", 0))),
		"critico": maxi(0, critico - int(cd.get("critico", 0))),
		"rapidez": maxi(0, rapidez - int(cd.get("rapidez", 0))),
		"cap_atk_gain": cap_atk_gain,
	}
	if permanent_buffs.has("artifact_attack_grants"):
		upgrades["artifact_attack_grants"] = permanent_buffs["artifact_attack_grants"].duplicate(true)
	var added_keywords: Array = []
	for keyword in keywords:
		if not printed_keywords.has(keyword) and not temp_keywords.has(keyword) and not keywords_until_next_turn.has(keyword) and not keywords_until_owner_turn_end.has(keyword):
			added_keywords.append(keyword)
	if not added_keywords.is_empty():
		upgrades["keywords"] = added_keywords
	if shield and not shield_until_end_turn and not printed_keywords.has("escudo"):
		upgrades["shield"] = true
	if magic_shield and not printed_keywords.has("escudo_magico"):
		upgrades["magic_shield"] = true
	if supreme_shield and supreme_shield_expires == "" and not printed_keywords.has("escudo_supremo"):
		upgrades["supreme_shield"] = true
	var permanent_sources: Array = []
	for source_entry: Dictionary in stat_sources:
		if String(source_entry.get("until", "")) == "" and not source_entry.has("counters"):
			permanent_sources.append(source_entry.duplicate())
	if not permanent_sources.is_empty():
		upgrades["sources"] = permanent_sources
	permanent_buffs = upgrades

func reset_permanent_buffs() -> void:
	permanent_buffs = {}

## Notes where a stat change came from (see stat_sources). `until` is "" (permanent), "end_turn" or "next_turn";
## `changes` holds the stats it changed, e.g. {"atk": 2, "hp": 2}. Zero changes are left out.
func record_stat_change(source: String, until: String, changes: Dictionary) -> void:
	var source_entry := {"source": source, "until": until}
	for stat_name in changes:
		if int(changes[stat_name]) != 0:
			source_entry[stat_name] = int(changes[stat_name])
	if source_entry.size() > 2:
		stat_sources.append(source_entry)

## Forgets the source notes of the changes that just expired ("end_turn" or "next_turn").
func expire_stat_sources(until: String) -> void:
	stat_sources = stat_sources.filter(func(source_entry: Dictionary) -> bool: return String(source_entry.get("until", "")) != until)

## Forgets the source notes of one stat (its value was reset, e.g. Armadura stripped).
func forget_stat_sources(stat_name: String) -> void:
	for source_entry: Dictionary in stat_sources:
		source_entry.erase(stat_name)
	stat_sources = stat_sources.filter(func(source_entry: Dictionary) -> bool: return source_entry.size() > 2)

## Keep buffs and their original durations, but undo penalties before changing the printed base.
func lift_transform_debuffs() -> void:
	var fields := {
		"": {"atk": "atk", "hp": "hp", "armor": "armor", "critico": "critico", "rapidez": "rapidez"},
		"end_turn": {"atk": "temp_atk", "hp": "temp_hp", "armor": "turn_armor", "critico": "temp_critico", "rapidez": "temp_rapidez"},
		"next_turn": {"atk": "temp_atk_until_next_turn", "hp": "temp_hp_until_next_turn", "armor": "temp_armor"},
	}
	for change: Dictionary in stat_sources:
		var affected: Dictionary = fields.get(change.get("until", ""), {})
		for key: String in affected:
			var penalty := int(change.get(key, 0))
			if penalty < 0:
				var field := String(affected[key])
				set(field, int(get(field)) - penalty)
				change.erase(key)
	stat_sources = stat_sources.filter(func(change: Dictionary) -> bool: return change.size() > 2)
	temp_atk = maxi(0, temp_atk)
	temp_hp = maxi(0, temp_hp)
	temp_atk_until_next_turn = maxi(0, temp_atk_until_next_turn)
	temp_hp_until_next_turn = maxi(0, temp_hp_until_next_turn)
	for keyword in lost_keywords:
		if not keywords.has(keyword):
			keywords.append(keyword)
	lost_keywords.clear()
	for keyword in ["pacifista", "prudencia", "inerte"]:
		keywords.erase(keyword)
		temp_keywords.erase(keyword)
		keywords_until_next_turn.erase(keyword)
		keywords_until_owner_turn_end.erase(keyword)


## Silenciada: the unit lost every keyword and effect (see silence()).
func is_silenced() -> bool:
	return bool(over.get("silenced", false))

## Silence (permanent while the unit stays on the board): strips the card's keywords and every ability, and puts the
## unit back to its printed Ataque and Vida (buffs and equipment stats are gone). It keeps the damage it already took
## and its status effects (Veneno, Congelada...).
## It only removes what belongs to THIS unit. A Constante of an ally (tribe_aura, adjacent_armor...) is the ally's
## effect, not this unit's, so its bonus stays until that ally is silenced or leaves: bonus_atk / bonus_hp are
## therefore left alone here (GameState.refresh_scaling rebuilds them from the allies' auras and drops the unit's own
## scaling, which went away with its effects). SilenceEffect refreshes and then calls keep_alive_with_one_hp().
## It is written as per-instance overrides ("over"), so everything that reads the card through data() sees a card without
## abilities, and the network mirror carries it for free. A null override deletes that field from the merged data.
## Entering the board again starts clean (enter_board replaces "over").
func silence() -> void:
	permanent_buffs.erase("artifact_attack_grants")
	var cd := data()
	clear_counters() # remove the markers AND their contribution before resetting the stat fields
	# back to the printed stats: permanent buffs, temporary buffs, scaling bonuses and what the equipment gave
	atk = int(cd["atk"])
	hp = int(cd["hp"])
	temp_atk = 0
	temp_hp = 0
	temp_hp_until_next_turn = 0
	temp_atk_until_next_turn = 0
	cap_atk_gain = 0
	for worn in equipped_cards: # the equipment stays attached but gives nothing now, so there is nothing to take back later
		worn.worn_grant = {}
	keep_alive_with_one_hp()
	# keywords the card had: the printed ones plus whatever it gained since (an equipment's, a buff's)
	keywords = []
	temp_keywords = []
	keywords_until_next_turn = []
	keywords_until_owner_turn_end = []
	rapidez_until_next_turn = 0
	temp_rapidez = 0
	lost_keywords = [] # nothing left to give back
	aimed_dodge_turn = -1
	shield = false
	magic_shield = false
	magic_shield_until_next_turn = false
	magic_shield_until_end_turn = false
	magic_shield_expires_after_turn = 0
	supreme_shield = false
	supreme_shield_expires = ""
	# keyword numbers: Rapidez and Crítico are keyword-only; of the Armadura only the printed part goes
	rapidez = 0
	critico = 0
	temp_critico = 0
	armor = maxi(0, armor - innate_armor_remaining())
	# only the Armadura changes survive a silence, so only their source notes stay
	for stat_name in ["atk", "hp", "critico", "rapidez"]:
		forget_stat_sources(stat_name)
	var silenced_over := over.duplicate(true)
	silenced_over["silenced"] = true
	silenced_over["keywords"] = []
	silenced_over["effects"] = []
	silenced_over["text"] = "Silenciada: perdeu as palavras-chave e os efeitos."
	for lost_field in SILENCED_FIELDS:
		silenced_over[lost_field] = null
	over = silenced_over

## True when "nullify_constants" stripped this unit's Constantes (the UI shows a red X).
func has_constants_nullified() -> bool:
	return bool(over.get("constants_nullified", false))

## Permanently removes this unit's Constante effects (and the "adjacent_armor" Constante field), keeping everything else.
## Returns false, changing nothing, when the unit had no Constante: only a unit that really lost one is marked.
## The caller refreshes GameState.refresh_scaling(), which rebuilds the bonuses the Constantes used to give.
func nullify_constants() -> bool:
	var kept_effects: Array = []
	var lost_constant := false
	for effect_data: Dictionary in data().get("effects", []):
		if effect_data.get("trigger", "") == "constante":
			lost_constant = true
		else:
			kept_effects.append(effect_data)
	if int(data().get("adjacent_armor", 0)) > 0:
		lost_constant = true
	if not lost_constant:
		return false
	var nullified_over := over.duplicate(true)
	nullified_over["effects"] = kept_effects
	nullified_over["adjacent_armor"] = null
	nullified_over["constants_nullified"] = true
	over = nullified_over
	return true

## Like losing an equipment: a silence never kills the unit, it stays with 1 Vida.
func keep_alive_with_one_hp() -> void:
	if hp_left() < 1:
		damage = hp_total() - 1

## Escudo Supremo granted by an effect. `expires` is "" (until used), "next_turn" or "end_turn". A longer protection
## is never shortened by a later, shorter grant.
## A temporary Escudo never shortens an Escudo that is already active.
func grant_shield(only_this_turn := false) -> void:
	if shield and only_this_turn:
		return
	shield = true
	shield_until_end_turn = only_this_turn


func grant_supreme_shield(expires := "") -> void:
	if supreme_shield and SUPREME_SHIELD_LENGTH[supreme_shield_expires] >= SUPREME_SHIELD_LENGTH[expires]:
		return
	supreme_shield = true
	supreme_shield_expires = expires

func has_kw(kw: String) -> bool:
	if kw == "escudo":
		return shield
	if kw == "escudo_magico":
		return magic_shield
	if kw == "escudo_supremo":
		return supreme_shield
	if kw == "inerte":
		return keywords.has(kw) or bool(data().get("inert", false))
	return keywords.has(kw) or surge_keywords.has(kw) or aura_keywords.has(kw)

## The most Armadura a unit can have unless its card says otherwise ("ignores_armor_cap": true, Tharox).
const DEFAULT_ARMOR_CAP := 5

## Armadura after the default cap: a card that "ignores_armor_cap" keeps the whole value.
static func capped_armor(total: int, card_data: Dictionary) -> int:
	if bool(card_data.get("ignores_armor_cap", false)):
		return total
	return mini(total, DEFAULT_ARMOR_CAP)

func armor_total() -> int:
	return armor + temp_armor + turn_armor

## Loses up to `amount` of its own Armadura: the permanent one first, then the kinds that expire on their own.
## (The Armadura that comes from an ally's Constante is not the unit's own, so it can't be lost.)
func innate_armor_remaining() -> int:
	return maxi(0, int(data().get("armor", 0)) - int(trigger_counts.get("innate_armor_lost", 0)))


func lose_armor(amount: int) -> void:
	for kind in ["armor", "temp_armor", "turn_armor"]:
		var lost := mini(amount, int(get(kind)))
		if kind == "armor" and data().get("track_innate_armor", false):
			var innate_left := innate_armor_remaining()
			trigger_counts["innate_armor_lost"] = int(trigger_counts.get("innate_armor_lost", 0)) + mini(lost, innate_left)
		set(kind, int(get(kind)) - lost)
		amount -= lost

## ATK right now (a Congelada unit keeps its full ATK: it still strikes back when challenged).
func atk_total() -> int:
	return maxi(0, atk + intrinsic_atk + temp_atk + temp_atk_until_next_turn + bonus_atk + fragments)

## Rapidez right now (0-3). A Congelada unit has its Rapidez suppressed, so it counts as Rapidez 0 until it thaws.
func rapidez_total() -> int:
	if is_frozen() or is_stunned():
		return 0
	return clampi(maxi(rapidez, rapidez_until_next_turn) + temp_rapidez, 0, 3)

## Crítico level right now (0 = none, 4 = every blow is critical).
func critico_total() -> int:
	return clampi(maxi(critico + temp_critico, surge_critico), 0, 4)

func hp_total() -> int:
	return hp + intrinsic_hp + bonus_hp + temp_hp + temp_hp_until_next_turn

func hp_left() -> int:
	return hp_total() - damage

## Congelada until the end of the next turn: it doesn't attack, doesn't untap and
## doesn't guard its Leader (see CombatSystem.attack_targets). ATK and strike back stay whole.
func is_frozen() -> bool:
	return frozen > 0

## Atordoada until the end of the next turn, like Congelada, but the stun also tapped the unit, and it untaps
## the moment it recovers. It doesn't attack and has no Rapidez; being tapped, it can be challenged.
func is_stunned() -> bool:
	return stunned > 0

func add_frozen(amount: int = 1) -> void:
	frozen += amount


func add_stunned(amount: int = 1) -> void:
	stunned += amount


func has_markers() -> bool:
	return frozen > 0 or stunned > 0


func decay_markers() -> Dictionary:
	var lost := {"frozen": 0, "stunned": 0}
	if frozen > 0:
		frozen -= 1
		lost["frozen"] = 1
	if stunned > 0:
		stunned -= 1
		lost["stunned"] = 1
	return lost


func is_condemned() -> bool:
	return condemned_turn > 0

## The live counters of this card's "every_n_events" effects, for the UI: one {"event", "scope", "count", "goal"}
## per such effect, in the card's effect order (e.g. Mali: your spells 1/2, then the opponent's spells 0/2).
## The count lives under the same key the TriggerBus writes ("every_" + the effect's index).
func event_counters() -> Array:
	var counters: Array = []
	var effects: Array = CardDB.def(card_id).effects()
	for index in effects.size():
		var effect: Effect = effects[index]
		if effect.action == "sediment_gain" and effect.raw.get("marker_id", "") == "sedimento":
			counters.append({"event": "sedimento", "scope": "self", "marker": "sedimento",
				"count": int(trigger_counts.get("sedimento", 0)), "goal": int(effect.raw.get("max", 3))})
			continue
		if effect.action == "molt":
			counters.append({"event": effect.listen, "scope": effect.scope,
				"count": int(trigger_counts.get("muda", 0)), "goal": int(effect.raw.get("threshold", 2))})
			continue
		if effect.listen == "" or effect.every_n_events <= 1:
			continue
		counters.append({
			"event": effect.listen,
			"scope": effect.scope,
			"marker": String(effect.raw.get("marker_id", "")),
			"count": int(trigger_counts.get("every_" + str(index), 0)),
			"goal": effect.every_n_events,
		})
	return counters

## JSON form: {uid, card_id} off the board (plus "discount" in hand); the full unit on the board.
func to_dict() -> Dictionary:
	var d := {"uid": uid, "card_id": card_id}
	if banish_upkeep_player >= 0:
		d["banish_upkeep_player"] = banish_upkeep_player
		d["banish_upkeep_number"] = banish_upkeep_number
	if zone == "hand" and revealed_in_hand:
		d["revealed_in_hand"] = true
	if zone == "enchantments" and healing_progress > 0:
		d["healing_progress"] = healing_progress
	if lasting_growth_atk != 0 or lasting_growth_hp != 0:
		d["lasting_growth_atk"] = lasting_growth_atk
		d["lasting_growth_hp"] = lasting_growth_hp
	if zone == "reservoir":
		d["exhausted"] = exhausted
		d["reservoir_revealed_turn"] = reservoir_revealed_turn
		return d
	if zone == "banished" and sealed_by_uid != 0:
		d["sealed_by_uid"] = sealed_by_uid
	if zone == "exile" and exile_discount_turn >= 0:
		d["exile_discount_turn"] = exile_discount_turn
	if zone == "exile" and prepared_turn >= 0:
		d["prepared_turn"] = prepared_turn
	if zone == "exile" and plunder_until >= 0:
		d["plunder_until"] = plunder_until
		d["plunder_group"] = plunder_group
	if plunder_home >= 0:
		d["plunder_home"] = plunder_home
	if zone == "hand" and discount != 0: # negative = a tax (Cornélia, Rex Farejador); dropping it hid the higher cost from the client
		d["discount"] = discount
	if zone == "hand" and turn_discount != 0:
		d["turn_discount"] = turn_discount
	if zone == "hand" and cost_zero_turn >= 0:
		d["cost_zero_turn"] = cost_zero_turn
	if cost_mod != 0:
		d["cost_mod"] = cost_mod
	if not permanent_buffs.is_empty():
		d["permanent_buffs"] = permanent_buffs.duplicate(true)
	if requiem_sacrifice_turn >= 0 and zone == "board":
		d["requiem_sacrifice_turn"] = requiem_sacrifice_turn
	if banish_after_cast:
		d["banish_after_cast"] = true # so the client can warn that the next cast banishes it
	if death_ward_armed:
		d["death_ward_armed"] = true
	if durability_used > 0:
		d["durability_used"] = durability_used
	if durability_uses > 0:
		d["durability_uses"] = durability_uses
	if stored_momentum > 0:
		d["stored_momentum"] = stored_momentum
	if pending_self_revive_turn > 0:
		d["pending_self_revive_turn"] = pending_self_revive_turn
		d["pending_self_revive_atk"] = pending_self_revive_atk
		d["pending_self_revive_hp"] = pending_self_revive_hp
		d["pending_self_revive_half_life"] = pending_self_revive_half_life
	if supreme_shield: # written before the board-only part: a free-standing artifact can hold it too
		d["supreme_shield"] = true
		if supreme_shield_expires != "":
			d["supreme_shield_expires"] = supreme_shield_expires
	if zone != "board":
		if zone == "exile" and over.get("thorson_exiled_spell", false):
			d["over"] = {"thorson_exiled_spell": true}
		return d
	d.merge({
		"owner": owner, "incarnation": incarnation, "atk": atk, "hp": hp, "damage": damage,
		"temp_atk": temp_atk, "keywords": keywords.duplicate(), "temp_keywords": temp_keywords.duplicate(),
		"shield": shield, "magic_shield": magic_shield, "exhausted": exhausted, "sick": sick,
	})
	if not over.is_empty():
		d["over"] = over.duplicate(true)
	if armor > 0:
		d["armor"] = armor
	if temp_armor > 0:
		d["temp_armor"] = temp_armor
	if turn_armor > 0:
		d["turn_armor"] = turn_armor
	if temp_atk_until_next_turn > 0:
		d["temp_atk_until_next_turn"] = temp_atk_until_next_turn
	if shield_until_end_turn:
		d["shield_until_end_turn"] = true
	if magic_shield_until_next_turn:
		d["magic_shield_until_next_turn"] = true
	if magic_shield_until_end_turn:
		d["magic_shield_until_end_turn"] = true
	if magic_shield_expires_after_turn > 0:
		d["magic_shield_expires_after_turn"] = magic_shield_expires_after_turn
	if not keywords_until_next_turn.is_empty():
		d["keywords_until_next_turn"] = keywords_until_next_turn.duplicate()
	if not keywords_until_owner_turn_end.is_empty():
		d["keywords_until_owner_turn_end"] = keywords_until_owner_turn_end.duplicate()
	if rapidez_until_next_turn > 0:
		d["rapidez_until_next_turn"] = rapidez_until_next_turn
	if temp_rapidez > 0:
		d["temp_rapidez"] = temp_rapidez
	if not lost_keywords.is_empty():
		d["lost_keywords"] = lost_keywords.duplicate()
	if temp_hp > 0:
		d["temp_hp"] = temp_hp
	if temp_hp_until_next_turn > 0:
		d["temp_hp_until_next_turn"] = temp_hp_until_next_turn
	if rapidez != 0:
		d["rapidez"] = rapidez
	if critico > 0:
		d["critico"] = critico
	if temp_critico > 0:
		d["temp_critico"] = temp_critico
	if attacks_made > 0:
		d["attacks_made"] = attacks_made
	if has_bonus:
		d["bonus_atk"] = bonus_atk
		d["bonus_hp"] = bonus_hp
	if intrinsic_atk != 0:
		d["intrinsic_atk"] = intrinsic_atk
	if intrinsic_hp != 0:
		d["intrinsic_hp"] = intrinsic_hp
	if not surge_keywords.is_empty():
		d["surge_keywords"] = surge_keywords.duplicate()
	if not aura_keywords.is_empty():
		d["aura_keywords"] = aura_keywords.duplicate()
	if surge_critico > 0:
		d["surge_critico"] = surge_critico
	if surge_active:
		d["surge_active"] = true
	if frozen > 0:
		d["frozen"] = frozen
	if stunned > 0:
		d["stunned"] = stunned
	if condemned_turn > 0:
		d["condemned_turn"] = condemned_turn
	if counters != 0:
		d["counters"] = counters
	if not dot_markers.is_empty():
		d["dot_markers"] = dot_markers.duplicate()
	if not unripe_dot_markers.is_empty():
		d["unripe_dot_markers"] = unripe_dot_markers.duplicate()
	if fragments > 0:
		d["fragments"] = fragments
	if tide_mark:
		d["tide_mark"] = true
	if armor_spent_since_turn_start or armor_spent_last_turn:
		d["armor_spent"] = [armor_spent_since_turn_start, armor_spent_last_turn]
	if not used_turn.is_empty():
		d["used_turn"] = used_turn.duplicate()
	if not capped_uses.is_empty():
		d["capped_uses"] = capped_uses.duplicate()
	if conditional_uses > 0:
		d["conditional_uses"] = [conditional_uses_turn, conditional_uses]
	if not trigger_counts.is_empty():
		d["trigger_counts"] = trigger_counts.duplicate()
	if not equipped_cards.is_empty():
		var worn_list: Array = []
		for worn in equipped_cards:
			var worn_data := {"uid": worn.uid, "card_id": worn.card_id}
			if not worn.worn_grant.is_empty():
				worn_data["grant"] = worn.worn_grant.duplicate(true)
			if worn.durability_used > 0:
				worn_data["durability_used"] = worn.durability_used
			worn_list.append(worn_data)
		d["equipment"] = worn_list
	if cap_atk_gain > 0:
		d["cap_atk_gain"] = cap_atk_gain
	if dodge_turn >= 0:
		d["dodge_turn"] = dodge_turn
	if aimed_dodge_turn >= 0:
		d["aimed_dodge_turn"] = aimed_dodge_turn
	if leader_struck_turn >= 0:
		d["leader_struck_turn"] = leader_struck_turn
	if activated_turn >= 0:
		d["activated_turn"] = activated_turn
	if activated_zone_used:
		d["activated_zone_used"] = true
	if not zone_capped_uses.is_empty():
		d["zone_capped_uses"] = zone_capped_uses.duplicate()
	if not zone_used_effects.is_empty():
		d["zone_used_effects"] = zone_used_effects.keys()
	if not provision_bonuses.is_empty():
		d["provision_bonuses"] = provision_bonuses.duplicate()
	if capped_heal_turn >= 0:
		d["capped_heal_turn"] = capped_heal_turn
		d["capped_heal_total"] = capped_heal_total
		if capped_heal_locked:
			d["capped_heal_locked"] = true
	if heal_blocked_until >= 0:
		d["heal_blocked_until"] = heal_blocked_until
	if leader_damage_guard_turn >= 0:
		d["leader_damage_guard_turn"] = leader_damage_guard_turn
	if not stat_sources.is_empty():
		d["stat_sources"] = stat_sources.duplicate(true)
	return d

## Rebuilds a card from to_dict() output (network mirror). Board cards need "owner".
static func from_dict(d: Dictionary, in_zone: String, owner_player: int) -> Card:
	var c := Card.new(int(d["uid"]), String(d["card_id"]), int(d.get("owner", owner_player)), in_zone)
	c.revealed_in_hand = in_zone == "hand" and bool(d.get("revealed_in_hand", false))
	c.discount = int(d.get("discount", 0))
	c.turn_discount = int(d.get("turn_discount", 0))
	c.cost_zero_turn = int(d.get("cost_zero_turn", -1))
	c.cost_mod = int(d.get("cost_mod", 0))
	c.banish_upkeep_player = int(d.get("banish_upkeep_player", -1))
	c.banish_upkeep_number = int(d.get("banish_upkeep_number", -1))
	c.lasting_growth_atk = int(d.get("lasting_growth_atk", 0))
	c.lasting_growth_hp = int(d.get("lasting_growth_hp", 0))
	c.permanent_buffs = d.get("permanent_buffs", {}).duplicate(true)
	c.death_ward_armed = bool(d.get("death_ward_armed", false))
	c.durability_used = int(d.get("durability_used", 0))
	c.durability_uses = int(d.get("durability_uses", 0))
	c.stored_momentum = int(d.get("stored_momentum", 0))
	c.healing_progress = int(d.get("healing_progress", 0)) if in_zone == "enchantments" else 0
	c.pending_self_revive_turn = int(d.get("pending_self_revive_turn", 0))
	c.pending_self_revive_atk = int(d.get("pending_self_revive_atk", 0))
	c.pending_self_revive_hp = int(d.get("pending_self_revive_hp", 0))
	c.pending_self_revive_half_life = bool(d.get("pending_self_revive_half_life", false))
	c.supreme_shield = bool(d.get("supreme_shield", false))
	c.supreme_shield_expires = String(d.get("supreme_shield_expires", ""))
	c.over = d.get("over", {})
	c.exile_discount_turn = int(d.get("exile_discount_turn", -1))
	c.prepared_turn = int(d.get("prepared_turn", -1))
	c.plunder_until = int(d.get("plunder_until", -1))
	c.plunder_group = int(d.get("plunder_group", 0))
	c.plunder_home = int(d.get("plunder_home", -1))
	c.sealed_by_uid = int(d.get("sealed_by_uid", 0))
	if in_zone == "reservoir":
		c.exhausted = bool(d.get("exhausted", false))
		c.reservoir_revealed_turn = int(d.get("reservoir_revealed_turn", -1))
		return c
	if in_zone != "board":
		return c
	c.requiem_sacrifice_turn = int(d.get("requiem_sacrifice_turn", -1))
	c.incarnation = bool(d["incarnation"])
	c.atk = int(d["atk"])
	c.hp = int(d["hp"])
	c.intrinsic_atk = int(d.get("intrinsic_atk", 0))
	c.intrinsic_hp = int(d.get("intrinsic_hp", 0))
	c.damage = int(d["damage"])
	c.temp_atk = int(d["temp_atk"])
	c.keywords = d["keywords"]
	c.temp_keywords = d["temp_keywords"]
	c.armor = int(d.get("armor", 0))
	c.temp_armor = int(d.get("temp_armor", 0))
	c.turn_armor = int(d.get("turn_armor", 0))
	c.temp_atk_until_next_turn = int(d.get("temp_atk_until_next_turn", 0))
	c.magic_shield_until_next_turn = bool(d.get("magic_shield_until_next_turn", false))
	c.magic_shield_until_end_turn = bool(d.get("magic_shield_until_end_turn", false))
	c.magic_shield_expires_after_turn = int(d.get("magic_shield_expires_after_turn", 0))
	c.keywords_until_next_turn = d.get("keywords_until_next_turn", [])
	c.keywords_until_owner_turn_end = d.get("keywords_until_owner_turn_end", [])
	c.rapidez_until_next_turn = int(d.get("rapidez_until_next_turn", 0))
	c.temp_rapidez = int(d.get("temp_rapidez", 0))
	c.lost_keywords = d.get("lost_keywords", [])
	c.temp_hp = int(d.get("temp_hp", 0))
	c.temp_hp_until_next_turn = int(d.get("temp_hp_until_next_turn", 0))
	c.rapidez = int(d.get("rapidez", 0))
	c.critico = int(d.get("critico", 0))
	c.temp_critico = int(d.get("temp_critico", 0))
	c.attacks_made = int(d.get("attacks_made", 0))
	c.shield = bool(d["shield"])
	c.shield_until_end_turn = c.shield and bool(d.get("shield_until_end_turn", false))
	c.magic_shield = bool(d["magic_shield"])
	c.exhausted = bool(d["exhausted"])
	c.sick = bool(d["sick"])
	c.has_bonus = d.has("bonus_atk")
	c.bonus_atk = int(d.get("bonus_atk", 0))
	c.bonus_hp = int(d.get("bonus_hp", 0))
	c.surge_keywords = d.get("surge_keywords", []).duplicate()
	c.aura_keywords = d.get("aura_keywords", []).duplicate()
	c.surge_critico = int(d.get("surge_critico", 0))
	c.surge_active = bool(d.get("surge_active", false))
	c.frozen = int(d.get("frozen", 0))
	c.stunned = int(d.get("stunned", 0))
	c.condemned_turn = int(d.get("condemned_turn", 0))
	c.counters = int(d.get("counters", 0))
	c.dot_markers = d.get("dot_markers", {}).duplicate()
	c.unripe_dot_markers = d.get("unripe_dot_markers", {}).duplicate()
	c.fragments = int(d.get("fragments", 0))
	# Compatibility with snapshots produced before periodic markers became generic.
	if int(d.get("burn", 0)) > 0 or int(c.dot_markers.get("queimadura", 0)) > 0:
		c.dot_markers["queimadura"] = 1
	else:
		c.dot_markers.erase("queimadura")
	c.unripe_dot_markers.erase("queimadura")
	c.tide_mark = bool(d.get("tide_mark", false))
	if d.has("armor_spent"):
		c.armor_spent_since_turn_start = bool(d["armor_spent"][0])
		c.armor_spent_last_turn = bool(d["armor_spent"][1])
	c.used_turn = d.get("used_turn", {})
	c.capped_uses = d.get("capped_uses", {}).duplicate()
	c.trigger_counts = d.get("trigger_counts", {}).duplicate()
	if d.has("conditional_uses"):
		c.conditional_uses_turn = int(d["conditional_uses"][0])
		c.conditional_uses = int(d["conditional_uses"][1])
	for worn_data: Dictionary in d.get("equipment", []):
		var worn := Card.new(int(worn_data["uid"]), String(worn_data["card_id"]), c.owner, "equipped")
		worn.worn_grant = worn_data.get("grant", {})
		worn.durability_used = int(worn_data.get("durability_used", 0))
		c.equipped_cards.append(worn)
	c.cap_atk_gain = int(d.get("cap_atk_gain", 0))
	c.dodge_turn = int(d.get("dodge_turn", -1))
	c.aimed_dodge_turn = int(d.get("aimed_dodge_turn", -1))
	c.leader_struck_turn = int(d.get("leader_struck_turn", -1))
	c.activated_turn = int(d.get("activated_turn", -1))
	c.activated_zone_used = bool(d.get("activated_zone_used", false))
	c.zone_capped_uses = d.get("zone_capped_uses", {}).duplicate()
	for used_index in d.get("zone_used_effects", []):
		c.zone_used_effects[int(used_index)] = true
	c.provision_bonuses = d.get("provision_bonuses", {}).duplicate()
	c.capped_heal_turn = int(d.get("capped_heal_turn", -1))
	c.capped_heal_total = int(d.get("capped_heal_total", 0))
	c.capped_heal_locked = bool(d.get("capped_heal_locked", false))
	c.heal_blocked_until = int(d.get("heal_blocked_until", -1))
	c.leader_damage_guard_turn = int(d.get("leader_damage_guard_turn", -1))
	c.stat_sources = d.get("stat_sources", []).duplicate(true)
	return c


## Markers belong to this stay in a play zone, not to the travelling card.
## Don't clear lasting growth, temporary/global rules, durability, or other non-marker state here.
func clear_zone_markers() -> void:
	clear_counters()
	fragments = 0
	frozen = 0
	stunned = 0
	dot_markers.clear()
	unripe_dot_markers.clear()
	trigger_counts.erase("sedimento")
	if not trigger_counts.is_empty():
		var effects := CardDB.def(card_id).effects()
		for index in effects.size():
			var effect: Effect = effects[index]
			if effect.raw.has("marker_id"):
				trigger_counts.erase("every_" + str(index))
	condemned_turn = 0
	tide_mark = false


func clear_counters() -> void:
	if counters == 0:
		return
	atk = maxi(-intrinsic_atk, atk - counters)
	hp = maxi(1 - intrinsic_hp, hp - counters)
	counters = 0
	stat_sources = stat_sources.filter(func(source_entry: Dictionary) -> bool: return not source_entry.has("counters"))


func add_counters(amount: int, source := "") -> void:
	counters += amount
	atk += amount
	hp += amount
	if source != "":
		var before := stat_sources.size()
		record_stat_change(source, "", {"atk": amount, "hp": amount})
		if stat_sources.size() > before:
			stat_sources[stat_sources.size() - 1]["counters"] = true
