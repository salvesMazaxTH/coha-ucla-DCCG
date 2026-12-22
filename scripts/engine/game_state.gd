class_name GameState
extends RefCounted
## Pure, UI-free rules engine. Every public action validates input, mutates
## state and returns an Array of event Dictionaries the UI can animate.
## Invalid actions return [] and leave state untouched.

const START_HAND := 4
const GRAND_COMMANDER_START_HAND := 7
const HAND_LIMIT := 7
const STARTING_MANA_ORBS := 2
const MAX_MANA_ORBS := 10
const BOARD_LIMIT := 8
const MOMENTUM_CAP := 12
const MOMENTUM_ABSOLUTE_CAP := 20 ## no effect, combo or future card takes a Reservoir cap past this (except in development mode / test scenarios)
## debug / dev-tools gain ceiling only
const MOMENTUM_OVERFLOW_CAP := 12
const UNSPENT_MOMENTUM_THRESHOLD := 2 ## a turn that starts with this much unspent Momentum or more counts for "unspent_turns" and "unspent_momentum_threshold"
const LETHAL_WARD_NEGATED_HITS := 4 # Câmara de Êxtase: how many hits it negates after saving the Leader
const BATTERY_CAP := 2 ## refills at the start of each player's turn; pays only Rápido and Instantâneo plays
const COMMANDER_TAX_STEP := 1 ## the Encarnação's tax grows by this much per previous cast: +1, then +2, +3, +4... (totals 1, 3, 6, 10)
const WEAK_UNIT_MAX_HP := 3 ## "weak_enemy_unit" targets: enemy units with this much current Vida or less (Isarelis)
const INTIMIDATE_ATK_TOTAL := 4 ## Intimidação: total de Ataque mínimo do grupo que bloqueia.
const SECOND_PLAYER_CRYSTAL_ID := "cristal_de_momentum"
const SNOWBALL_GRANDE_AT := 7 ## Bola de Neve level at which every Bola de Neve card of the player evolves into a Grande Bola de Neve
## Bola de Neve level a player starts at; each player's own base can grow permanently (Devaneio Gelado), see
## players[p]["snowball_base"]
const SNOWBALL_BASE_LEVEL := 2
const SNOWBALL_CARD_ID := "bola_de_neve"
const GRANDE_SNOWBALL_CARD_ID := "grande_bola_de_neve" ## a card of its own (transform_only): it only exists through that evolution
const REQUIEM_EXTRA_COST := 1 ## Réquiem: a spell cast from the graveyard costs this much more, then is banished
const ChoiceOptions = preload("res://scripts/engine/choice_options.gd")

## Periodic marker rules. New marker types reuse add_dot/resolve_dot; only their damage policy differs.
## "flat": 1 damage per marker. "poison": 2 damage per marker. Either way every marker wears off at its tick
## (unless held). Only Veneno itself is affected by its hold/lethal cards (see veneno_is_held).
const DOT_RULES := { "veneno": "poison", "sangramento": "poison" }

## Each marker of a "poison" kind (Veneno, Sangramento) deals 2 damage, then the whole pile is removed.
const VENENO_DAMAGE_PER_MARKER := 2

## Leaders are addressed with negative uids so targets are a single int.
const LEADER_UID := [-1, -2]

var players: Array = []
var active := 0
var turn := 0
var veneno_held_from := 0 ## the first turn whose end tick the Greve Geral dos Antídotos hold reaches
var veneno_held_until := 0 ## from held_from to this turn, no Veneno marker is consumed anywhere (Greve Geral dos Antídotos)
var veneno_lethal_from := 0 ## the first turn whose end tick Neráxia's window reaches
var veneno_lethal_until := 0 ## from lethal_from to this turn, a unit's Veneno tick deals damage equal to its current Vida (Neráxia)
var first := 0 ## who takes turn 1 (skips that draw; decides first only on a shared screen)
var phase := "mulligan"
var step := "main1"
var pending_end_turn := false
var pending_combat := false
var turn_draw_pending := false
var end_step_triggers_done := false
var winner := -1 ## -1 none, 0/1 player, 2 draw
## Units with Provocação that just entered and wait for their controller to choose whether they
## enter tapped (phase "enter_tapped"), oldest first. Holds uids.
var pending_tap: Array = []
var _enter_tapped_return := "main" ## the phase to go back to after the choice
## Units that entered by an effect and still owe their Ao Entrar, in entry order ({uid}). settle() takes
## them one at a time: the target is asked, the Ao Entrar goes on the stack, and the next waits until it resolved.
var entering_queue: Array = []
var _entering_resume_depth := -1 ## stack size under the last queued Ao Entrar pushed (-1 = none waiting)
var _enter_target_return := "main" ## the phase to go back to after an Ao Entrar target is picked
## Pending deterministic deck search. The matching cards are public until chosen.
var pending_search: Dictionary = { }
## Ao Entrar waiting for its owner to pick a target, after the unit is already on the board
## (phase "enter_target"): {player, uid, card_id, spec}. Optional: target 0 skips the effect.
var pending_enter: Dictionary = { }
## Public choice data is serialized for the online client; effect contexts remain on the server.
var pending_effect_choice: Dictionary = { }
# Forecasts are authoritative state, never part of a player's network snapshot.
var _forecast_sources: Array[int] = []
var _forecasts: Array[Dictionary] = []
var _forecast_outcome := 0
var _forecast_batch := 0
var _forecast_batch_depth := 0
var _forecast_previous_orbs := 0
const FORECAST_DEATH := 1
const FORECAST_LEADER_DAMAGE := 2

var _effect_choice_context: EffectContext = null
var _effect_choice_continuations: Array = []
var _effect_choice_spell_resolving := false
## Spells, equipment and leader abilities wait here (LIFO) until both players let them resolve.
## Item: {sid, player, kind:"card"|"ability"|"unit_ability"|"artifact_equip"|"enter_trigger"|"trigger", uid, card_id, target, speed}
## ("unit_ability" = a unit's Ao Ativar; uid is the unit, card_id its card.
## "artifact_equip" = an artifact's own Equipar action; uid stays in its current zone until resolution.
## "enter_trigger" = the Ao Entrar of a unit just played: uid is the unit, target the ally picked; counterable as an ability.
## "block" = a Bloqueio: uid is the blocker, target the unit first aimed at, "attacker" the attacking unit,
## "cost" what was paid; virtual, it only redirects the declared attack when it resolves.)
var stack: Array = []
## Who may act during "main"/"combat". Casting hands priority to the opponent (response);
## after an item resolves, priority reopens before any lower item resolves.
var priority := 0
## Combat window while phase == "combat": "pre_combat" (attacker first, then defender; both may
## cast Rápido/Instantâneo; ends when both pass in a row), then "attacks" (attacks one by one; between two
## attacks only the attacker may cast an Instantâneo, and the defender answers it through the stack).
var window := ""
## Main-phase response window right after the active player summoned a unit from hand or
## the Santuário (stack empty): the opponent holds priority and may cast Rápido/Instantâneo.
var summon_window := false
## The other player has already passed since the newest item was put on the stack. The player
## holding priority may still stack another Instantâneo (and the opponent answers again);
## both players passing resolves only the top item, then priority reopens for what's below.
var stack_passed := false
## Bloqueios the defender made during the current turn: the next one costs this plus 1 Momentum.
var blocks_this_turn := 0
## Turns the "pass, then it comes back to the caster" rule on or off (on in real games; with it
## off, the opponent's pass resolves the stack at once, which the older stack tests expect).
var self_response_enabled := true
var _summon_pending := false # a summon's search delays its response window
## Per seat: skip priority windows where that player has no legal play (a player can turn
## this off to be asked every time). Also skips a block prompt with no possible blocker.
var auto_pass: Array = [true, true]
const STOP_STEPS := ["upkeep", "draw", "main1", "combat", "main2", "end"]
var stops: Array = [{}, {}]
## Per seat: "PASSAR TUDO". Until the end of the opponent's turn, every response window that player
## would be asked about is passed for them, even when they do have a legal play. Cleared when a turn begins.
var skip_rest_of_turn: Array = [false, false]
var search_return := "main"
## Choices (discard a card, search the deck...) that an effect list opened while an earlier choice of the same list
## was still waiting for its answer. Each entry is {"effect": Effect, "context": EffectContext}; they open one by one,
## in order, as each answer comes in (see StackSystem.after_search). Peça Sobressalente: look first, then discard.
var queued_choices: Array = []
## True when the latest deck search ended with the player taking a card. A choice marked "only_if_search_took"
## (Peça Sobressalente's discard) is skipped when it is false.
var last_search_took_card := false
## True while combat damage is being dealt and the deaths it causes are resolved; effects
## marked "not_in_combat" stay silent then (Cientista da Morte).
var combat_damage := false
## True while a spell's effects are being resolved; damage it deals (with no unit as the source) counts as
## "from a spell" for effects marked "only_from_spell" (Tyren).
var _spell_resolving := false
var _suffering_fatigue := false # true while a Fadiga hits a Leader (it is nobody's damage dealt)
## Armed damage redirects (redirect_next_damage): { protected: uid, to: uid }. The next hit on `protected` lands on `to`.
var damage_redirects: Array = []
var damage_links: Dictionary = {} # protector uid -> protected uid, battlefield stay only
## Players whose Parede Falsa is up: until the end of the turn, the combat damage of their opponent's units hits that opponent's own Leader.
var combat_reflect_owners: Array = []
## Cards sent to the graveyard by the latest mill (offered by mill_pick).
var rng := RandomNumberGenerator.new()
var _next_uid := 1
## Match-long creation limits. Not tied to any one copy or zone of its source.
var limited_creature_summons: Array[Dictionary] = [{}, {}]
var _events: Array = []
var _banish_visual_serial := 0
## Triggers that happened but have not resolved yet (PendingTrigger), oldest first.
var _pending: Array = []
var _trigger_items: Dictionary = {}
var _trigger_hold := 0
var _bus: TriggerBus ## built on first use (RemoteState never runs GameState._init)
var _stack_system: StackSystem ## built on first use, like _bus
var _combat_system: CombatSystem ## built on first use, like _bus
const EVENT_CAP := 300 ## events one action may produce before triggers/effects stop resolving
const MAX_TRIGGERS_PER_ACTION := 60 ## queued triggers resolved in one go, so trigger loops always end
## Cards played from hand while they wait on the stack (uid -> Card); stack items themselves stay plain dicts.
var _stack_cards: Dictionary = { }
## Only set on a preview copy (see preview_copy): the card with this uid resolves with no effects at all,
## so the AI can compare "cast it for real" against "cast it and nothing happens".
var preview_blank_uid := 0


func _init(deck_a: String = "", deck_b: String = "", seed_value: int = 0, first_player: int = 0) -> void:
	if deck_a == "":
		return # an empty game, filled in by preview_copy()
	rng.seed = seed_value if seed_value != 0 else randi()
	first = first_player
	for i in 2:
		players.append(_make_player(i, [deck_a, deck_b][i]))
	for i in 2:
		_draw(i, opening_hand_size(i))
	_events.clear()


## The stack and priority windows (built on first use, like bus()).
func stack_system() -> StackSystem:
	if _stack_system == null:
		_stack_system = StackSystem.new(self)
	return _stack_system


## Attack, block and damage resolution (built on first use).
func combat_system() -> CombatSystem:
	if _combat_system == null:
		_combat_system = CombatSystem.new(self)
	return _combat_system


## Delivers GameEvents to the cards that react to them (own triggers and "listen").
func bus() -> TriggerBus:
	if _bus == null:
		_bus = TriggerBus.new(self)
	return _bus


func _make_player(i: int, deck_id: String) -> Dictionary:
	var d := DeckDB.get_deck(deck_id)
	var leaderless: bool = DeckDB.is_commander_format(d.get("format", ""))
	var ld := CardDB.leader(d["leader"])
	var starting_hp := DeckDB.commander_starting_hp(d.get("format", "")) if leaderless else CardDB.leader_starting_hp(ld)
	var incarnation_id := String(d["commander"]) if leaderless else DeckDB.resolved_incarnation_id(String(d["leader"]), String(d.get("incarnation_id", "")))
	var deck: Array = []
	var incarnation_reserved := leaderless # in Comandante the sanctuary copy is outside the 39
	for id in d["cards"]:
		for n in int(d["cards"][id]):
			if String(id) == incarnation_id and not incarnation_reserved:
				incarnation_reserved = true
				continue
			deck.append(Card.new(_uid(), id, i, "deck"))
	_shuffle(deck)
	return {
		"index": i,
		"deck_id": deck_id,
		"leader_id": d["leader"],
		"leader_hp": starting_hp,
		"leader_max": starting_hp,
		"deck_format": String(d.get("format", "standard")),
		"commander_combat_damage": 0,
		# once true, no effect changes this Leader's maximum Vida anymore (Mirela Vance)
		"leader_max_locked": false,
		"mana_sources": [],
		"temporary_mana": 0,
		"nature_mana": 0,
		"provision_name_turns": {},
		"provision_trade_turn": -1,
		# Read-only compatibility totals for existing abilities, AI and event logs.
		"momentum": 0,
		"max_momentum": 0,
		"turn_start_momentum": 0,
		"momentum_float": 0,
		"momentum_cap_extras": 0,
		"momentum_cap_extras_over_constante": 0,
		"battery": BATTERY_CAP,
		"reservoir": [],
		"unspent_turns": 0,
		"next_momentum": 0,
		"play_restrictions": [],
		"entry_interdictions": [], # public, consumed in cast order when an eligible event would resolve
		"attack_ban_turns": [], # turn numbers in which this player's units cannot attack
		"unspent": 0,
		"saved_momentum": 0,
		# the last turn in which an effect really raised this player's Momentum ("already gained Momentum this turn")
		"momentum_gain_turn": -1,
		# while it equals the current turn, plain (non-refresh) Momentum gains do nothing (Bateria de Segunda Mão)
		"momentum_lock_turn": -1,
		"healing_this_round": 0,
		"last_spell_cast_turn": -1,
		"last_card_played_turn": -1,
		"played_during_own_turn": false,
		"played_during_previous_own_turn": false,
		"spell_names_cast_this_turn": {},
		"healing_last_round": 0,
		"damage_this_round": 0,
		"damage_last_round": 0,
		"deck": deck,
		"hand": [],
		"board": [],
		"scheduled_token_summons": [],
		"relics": [],
		"enchantments": [],
		"graveyard": [],
		"banished": [],
		"exile": [],
		# cost_mod and non-death upgrades are shared by the Santuário and every copy in play
		"incarnation": { "card_id": incarnation_id, "in_zone": true, "casts": 0, "cost_mod": 0, "permanent_buffs": { } },
		"ability_used": false,
		"passive_used": false,
		"attacked": false,
		"fatigue": 0,
		"mulligan_done": false,
		"played_two": false,
		# damage the next Bola de Neve starts at (grows with every Bola de Neve cast, goes back to snowball_base at the end of the
		# owner's turn)
		"snowball": SNOWBALL_BASE_LEVEL,
		# the level the Bola de Neve goes back to every turn; raised for the rest of the game by Devaneio Gelado
		"snowball_base": SNOWBALL_BASE_LEVEL,
		"critico_growth": { }, # card_id -> Crítico level reached by "critico_growth" cards (Vael), shared by every copy of it
		"lasting_growth": { }, # card_id -> {"atk", "hp"} gained by a "lasting_growth" effect (Jeff), shared by every copy of it
		"shared_x": { }, # card_id -> how many times a "shared_x" card (Drex) has grown its X; read through shared_x_of
		"fragments_given": { }, # card_id -> Fragmentos that spell has handed out so far (the ritual payoff reads it)
		"ice_spell_discount_used": false, # the Amuleto Glacial (ice spell) discount was already spent this turn
		"damage_negated_until": 0, # Câmara de Êxtase aftermath: the Leader's next hits are negated while turn <= this
		"damage_negated_left": 0, # ...and this is how many hits are still left to negate
		# dot_id -> markers on the Leader. They tick at the end of every turn of its controller and are consumed like a unit's
		"leader_dots": { },
		# dot_id -> how many of those were put on during the controller's own turn (they skip that turn's end tick)
		"leader_unripe_dots": { },
		# while turn <= this, this Leader cannot recover Vida (block_healing); -1 = not blocked (0 would block the mulligan, which
		# runs on turn 0)
		"leader_heal_blocked_until": -1,
		# from the first turn to the last one, this Leader's Veneno markers hurt but are not consumed (Antídoto Fora de Estoque)
		"leader_veneno_held_from": 0,
		"leader_veneno_held_until": 0,
		"frozen_slots": 0, # Rei Gelado: empty field slots of this player that accept no permanent
		"frozen_slots_until": 0, # they thaw at the end of this player's own turn, once the turn counter reaches this
		# how many turns this player has started so far (extra turns included); the global `turn` counts both players
		"own_turns_started": 0,
		"extra_turns_taken": 0, # how many extra turns this player has already been given in the whole game
		"extra_turn_pending": false, # an extra turn was promised: it starts as soon as the current turn finishes
		"in_extra_turn": false, # the turn being played right now IS an extra turn: it can never promise another one in a row
		"extra_turn_draws": true, # whether that extra turn begins with the normal card draw
		# card_id -> turn in which the last copy of that free-standing artifact left this player's field (Erguer o Baluarte
		# lockout)
		"relic_fall_turns": { },
		# {card_filter, divisor, reduction, min_cost, until_turn}: this turn, ONE matching hand card gets the discount; spent when a
		# card is played
		"play_discount": { },
		# echo_next_spell: 0 = not armed, otherwise the uid of the unit that armed it (-1 = no unit); spent by the next spell this
		# player casts
		"spell_echo_source": 0,
	}


func _uid() -> int:
	_next_uid += 1
	return _next_uid


func _shuffle(arr: Array) -> void:
	for item in arr:
		if item is Card:
			item.face_up_in_deck = false # a shuffled deck is all face-down again
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


func emit_event(e: Dictionary) -> void:
	_events.append(e)
	var kind: String = e.get("type", "")
	# These results already name the exact copy publicly. Only remember it if it actually reached the hand
	# (some search results attach a Fragment instead; returned tokens disappear).
	if kind in ["search_take", "return_to_hand"] or (kind == "card_created" and e.get("to", "") == "hand"):
		var held := _hand_card(int(e["player"]), int(e["uid"]))
		if held != null:
			held.revealed_in_hand = true
	if kind in ["mill", "discard"]:
		_broadcast_deck_or_hand_loss(e, kind)
	if _forecasts.is_empty() or _forecast_outcome != 0:
		return
	if kind == "death":
		_record_forecast_event(FORECAST_DEATH)
	elif kind == "damage" and int(e.get("uid", 0)) in LEADER_UID and int(e.get("amount", 0)) > 0:
		_record_forecast_event(FORECAST_LEADER_DAMAGE)


## Routes actual mill/discard results to listeners once per card, never for an empty deck or hand.
func _broadcast_deck_or_hand_loss(result: Dictionary, kind: String) -> void:
	var p := int(result.get("player", -1))
	if p < 0 or p >= players.size():
		return
	var count: int = (result.get("cards", []) as Array).size() if kind == "mill" else 1
	if kind == "mill" and count > 0:
		var total := cards_milled_this_turn(p) + count
		players[p]["milled_turn"] = turn
		players[p]["milled_count"] = total
	for i in count:
		var event := GameEvent.new("deck_or_hand_loss", p)
		event.amount = 1
		event.data["kind"] = kind
		bus().emit(event)


func cards_milled_this_turn(p: int) -> int:
	return int(players[p].get("milled_count", 0)) if int(players[p].get("milled_turn", -1)) == turn else 0


func _record_forecast_event(outcome: int) -> void:
	if _forecast_batch_depth > 0:
		_forecast_batch |= outcome
	else:
		_forecast_outcome = outcome


# One combat speed/exchange is simultaneous even though its events are emitted in order.
func begin_forecast_batch() -> void:
	_forecast_batch_depth += 1


func end_forecast_batch() -> void:
	_forecast_batch_depth -= 1
	if _forecast_batch_depth == 0:
		if _forecast_outcome == 0:
			_forecast_outcome = _forecast_batch
		_forecast_batch = 0


func _offer_opening_forecast() -> void:
	while not _forecast_sources.is_empty():
		var unit := find_unit(_forecast_sources.pop_front())
		if unit == null or unit.owner == active or unit.is_silenced():
			continue
		var owner := unit.owner
		pending_effect_choice = {
			"player": owner, "uid": unit.uid, "card_id": unit.card_id,
			"sofi_forecast": true, "return_phase": "main", "opposed": 0,
			"options": [
				{"title": "Uma criatura morre", "detail": "Antes de um Líder sofrer dano.", "effects": []},
				{"title": "Um Líder sofre dano", "detail": "Antes de uma criatura morrer.", "effects": []},
				{"title": "Nenhum dos dois", "detail": "Nem morte, nem dano a um Líder até o fim do turno.", "effects": []},
			],
		}
		phase = "effect_choice"
		emit_event({"type": "effect_choice", "player": owner, "chooser": owner, "uid": unit.uid, "card_id": unit.card_id})
		return
	_continue_upkeep(_forecast_previous_orbs)


func _choose_opening_forecast(p: int, index: int) -> Array:
	_forecasts.append({
		"player": p, "uid": pending_effect_choice["uid"],
		"card_id": pending_effect_choice["card_id"], "option": index,
	})
	pending_effect_choice.clear()
	phase = "main"
	_offer_opening_forecast()
	return flush_events()


func _reveal_forecasts() -> void:
	var sealed := _forecasts
	_forecasts = []
	var outcome := _forecast_outcome
	for prediction in sealed:
		var option: int = prediction["option"]
		var hit := outcome == 0 if option == 2 else (outcome & (1 << option)) != 0
		var reveal := prediction.duplicate()
		reveal["type"] = "sofi_forecast_revealed"
		reveal["outcome"] = outcome
		reveal["hit"] = hit
		emit_event(reveal)
		if hit and not _chain_stopped():
			_draw(prediction["player"], 2)


func open_sofi_vision(p: int, source_uid: int) -> void:
	var cards: Array = []
	for pair in [[p, "own_top"], [opponent(p), "enemy_top"]]:
		var deck: Array = players[pair[0]]["deck"]
		if not deck.is_empty():
			var top: Card = deck.back()
			cards.append({"uid": top.uid, "card_id": top.card_id, "vision_zone": pair[1]})
	for card: Card in players[opponent(p)]["hand"]:
		card.revealed_in_hand = true
		cards.append({"uid": card.uid, "card_id": card.card_id, "vision_zone": "enemy_hand"})
	search_return = phase
	pending_search = {"player": p, "source_uid": source_uid, "look": true, "sofi_vision": true, "cards": cards}
	phase = "search"



## Triggers and effects stop resolving once a Leader is down (combat strikes still land, so the overkill shows,
## but nothing new fires off it) or when one action has already produced EVENT_CAP events (runaway chain).
func _chain_stopped() -> bool:
	return phase == "over" or _events.size() >= EVENT_CAP or leader_is_down(0) or leader_is_down(1)


func flush_events() -> Array:
	var out := _events
	_events = []
	return out


# ---------------------------------------------------------------- previews (used by the AI)

## Variables a preview never copies or compares: the helper systems are rebuilt on first use, the event list
## starts empty, and the random generator / uid counter move on even when a spell changes nothing.
const PREVIEW_SKIPPED_VARIABLES := ["_bus", "_stack_system", "_combat_system", "_events", "rng", "_next_uid", "_banish_visual_serial"]
static var _variable_names_by_script := { } ## Script -> names of its variables, read once (listing them on every copy was slow)
static var _card_variables_sorted := false
static var _card_plain_list_names: Array = [] ## a Card's lists and dictionaries of plain data (see _sort_card_variables)
static var _card_names_holding_cards: Array = [] ## a Card's variables that can hold other Cards (its equipment)


## Sorts a Card's variables once. Its lists and dictionaries hold plain data (uids, numbers, text: they travel
## over the network as they are), so a native deep copy is enough for them; only the equipment (and any untyped
## variable) can hold other Cards, which must be copied one by one.
static func _sort_card_variables(card: Card) -> void:
	for property in card.get_property_list():
		if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		if property["type"] in [TYPE_OBJECT, TYPE_NIL] or property["hint_string"] == "Card":
			_card_names_holding_cards.append(property["name"])
		elif property["type"] in [TYPE_ARRAY, TYPE_DICTIONARY]:
			_card_plain_list_names.append(property["name"])
	_card_variables_sorted = true


## The variables declared in the script of `object` (a Card has ~90), in declaration order.
static func _script_variable_names(object: Object) -> Array:
	var script: Script = object.get_script()
	if not _variable_names_by_script.has(script):
		var names: Array = []
		for property in object.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				names.append(property["name"])
		_variable_names_by_script[script] = names
	return _variable_names_by_script[script]


## A full, independent copy of this game for the AI to try a move on ("what would happen if I cast this?").
## Every Card is copied too, so nothing done on the copy touches this game. The random generator is copied
## with its current state, so random effects pick the same way they would right now.
## Returns null when a safe copy can't be made (see can_preview_copy).
func preview_copy() -> GameState:
	if not can_preview_copy():
		return null
	var copy := GameState.new()
	var copied_cards := { } # original Card -> its copy, so a card referenced from two places stays one card
	for variable_name: String in _script_variable_names(self):
		if variable_name in PREVIEW_SKIPPED_VARIABLES:
			continue
		copy.set(variable_name, _preview_copy_value(get(variable_name), copied_cards))
	copy.rng.seed = rng.seed
	copy.rng.state = rng.state
	copy.set("_next_uid", _next_uid)
	return copy


## False while triggers still wait to resolve or a choice is open, and in a network game (its mirror is no GameState).
func can_preview_copy() -> bool:
	return _pending.is_empty() and _trigger_items.is_empty() and pending_effect_choice.is_empty() and get_script() == GameState


static func _preview_copy_value(value: Variant, copied_cards: Dictionary) -> Variant:
	if value is Card:
		return _preview_copy_card(value, copied_cards)
	if value is Array:
		var array_copy: Array = value.duplicate(false)
		for index in array_copy.size():
			array_copy[index] = _preview_copy_value(array_copy[index], copied_cards)
		return array_copy
	if value is Dictionary:
		var dictionary_copy: Dictionary = value.duplicate(false)
		for key in dictionary_copy.keys():
			dictionary_copy[key] = _preview_copy_value(dictionary_copy[key], copied_cards)
		return dictionary_copy
	return value # numbers, strings, flags (other objects are shared: they are read-only data)


static func _preview_copy_card(card: Card, copied_cards: Dictionary) -> Card:
	if copied_cards.has(card):
		return copied_cards[card]
	if not _card_variables_sorted:
		_sort_card_variables(card)
	var fields: Dictionary = inst_to_dict(card) # every variable at once: much faster than one get() each
	for variable_name in _card_plain_list_names:
		fields[variable_name] = fields[variable_name].duplicate(true)
	var card_copy: Card = dict_to_inst(fields)
	copied_cards[card] = card_copy # before the equipment, so a card met twice stays one card
	for variable_name in _card_names_holding_cards:
		card_copy.set(variable_name, _preview_copy_value(card.get(variable_name), copied_cards))
	return card_copy


## Everything that matters in this game right now (Leaders, every card in every zone, the stack, markers,
## counters...), as plain data. Two games with equal snapshots are the same game, give or take random luck.
func preview_snapshot() -> Dictionary:
	var snapshot := { }
	for variable_name: String in _script_variable_names(self):
		if variable_name in PREVIEW_SKIPPED_VARIABLES or variable_name == "preview_blank_uid":
			continue
		snapshot[variable_name] = _snapshot_value(get(variable_name))
	return snapshot


static func _snapshot_value(value: Variant) -> Variant:
	if value is Card:
		if not _card_variables_sorted:
			_sort_card_variables(value)
		var card_fields: Dictionary = inst_to_dict(value) # its plain lists are shared, not copied: compare right away
		for variable_name in _card_names_holding_cards:
			var field: Variant = card_fields[variable_name]
			# a card inside a card (its equipment) is written as its uid, so the snapshot never loops
			card_fields[variable_name] = field.uid if field is Card else _snapshot_value(field)
		return card_fields
	if value is Array:
		var array_snapshot: Array = []
		for element in value:
			array_snapshot.append(_snapshot_value(element))
		return array_snapshot
	if value is Dictionary:
		var dictionary_snapshot := { }
		for key in value:
			dictionary_snapshot[key] = _snapshot_value(value[key])
		return dictionary_snapshot
	if value is Object:
		return null # helper objects (pending triggers) are not part of what the board looks like
	return value

# ---------------------------------------------------------------- queries


func opponent(p: int) -> int:
	return 1 - p


## The player whose input the game is waiting for.
func decider() -> int:
	match phase:
		"mulligan":
			return first if not players[first]["mulligan_done"] else opponent(first)
		"enter_tapped":
			var waiting := find_unit(int(pending_tap[0])) if not pending_tap.is_empty() else null
			return waiting.owner if waiting != null else active
		"search":
			return int(pending_search.get("player", active))
		"enter_target":
			return int(pending_enter.get("player", active))
		"effect_choice":
			# "chooser" is set when the opponent of the effect's controller picks the option
			return int(pending_effect_choice.get("chooser", pending_effect_choice.get("player", active)))
		"main", "combat":
			return priority
	return active


## The unit with this uid on either board, or null.
func find_unit(uid: int) -> Card:
	for p in players:
		for c: Card in p["board"]:
			if c.uid == uid:
				return c
	return null


## The card with this uid in any zone of either player (board, hand, deck, graveyard, banished), or null.
func find_card(uid: int) -> Card:
	for p in players:
		for zone in TriggerBus.ZONES:
			for c: Card in p[zone]:
				if c.uid == uid:
					return c
	return null


## The free-standing artifact with this uid on either side of the field, or null.
func find_relic(uid: int) -> Card:
	for p in players:
		for c: Card in p["relics"]:
			if c.uid == uid:
				return c
	return null


## Finds an enchantment on either side; artifact effects do not use this lookup.
func find_enchantment(uid: int) -> Card:
	for p in players:
		for c: Card in p["enchantments"]:
			if c.uid == uid:
				return c
	return null


## The eight physical creature slots exclude every ficha, including a token copy of a normal card.
func normal_board(p: int) -> Array:
	return players[p]["board"].filter(func(unit: Card) -> bool: return not unit.is_token())


## Whether a summon by card ID can enter without first making room.
func can_summon_card(p: int, card_id: String, overrides: Dictionary = {}) -> bool:
	return bool(overrides.get("token", CardDB.card(card_id).get("token", false))) or has_free_slot(p)


## Physical order is the regular creatures followed by the compact token shelf.
func insert_board_card(p: int, c: Card, slot := -1) -> void:
	var board: Array = players[p]["board"]
	if c.is_token():
		board.append(c)
		return
	var normal_count := normal_board(p).size()
	board.insert(clampi(slot, 0, normal_count) if slot >= 0 else normal_count, c)


## How many of p's BOARD_LIMIT creature slots are taken: creatures plus the slots
## of p's units that an enemy is borrowing right now (take_control): those slots stay reserved so the unit can come home.
## A reserved slot is shared with an enemy unit p is holding at the same time (a swap): at the end of the turn one
## leaves and the other comes back, so only the surplus of away units over held ones needs extra room.
func slots_used(p: int) -> int:
	var away := 0 # p's units standing on the enemy field
	for borrowed: Card in players[opponent(p)]["board"]:
		if borrowed.home_owner == p and not borrowed.is_token():
			away += 1
	var held := 0 # the enemy's units standing on p's field
	for borrowed: Card in players[p]["board"]:
		if borrowed.home_owner >= 0 and not borrowed.is_token():
			held += 1
	return normal_board(p).size() + maxi(0, away - held)


## True while p still has a free creature slot. Slots frozen by Rei Gelado don't count.
func has_free_slot(p: int) -> bool:
	return slots_used(p) + int(players[p]["frozen_slots"]) < BOARD_LIMIT


## True when p can put one more permanent on the field: either a slot is free, or the field is full
## but something on it can be banished to make room (see room_banish_options).
func has_slot_or_banish(p: int) -> bool:
	return has_free_slot(p) or not room_banish_options(p).is_empty()


## The uids p may banish from their own field to make room for a new permanent when the field is
## full: creatures they control. Artifacts cannot pay this cost. Empty while a slot is still free.
func room_banish_options(p: int) -> Array:
	var options: Array = []
	if has_free_slot(p):
		return options
	if not survival_ward_active(p): # a banish prevented by the ward cannot pay a placement cost
		for unit: Card in normal_board(p):
			if normal_removal_frees_slot(p, unit):
				options.append(unit.uid)
	return options


## Removing a token never frees one of the eight. Removing a swapped-in normal unit
## only frees a slot if it is not the unit currently covering a borrowed-out unit's return.
func normal_removal_frees_slot(p: int, unit: Card) -> bool:
	if unit == null or unit.is_token():
		return false
	if unit.home_owner < 0:
		return true
	var own: Array = normal_board(p)
	var away := slots_used(p) - own.size()
	if away > 0:
		return false
	var held := own.filter(func(c: Card) -> bool: return c.home_owner >= 0).size()
	var loaned := normal_board(opponent(p)).filter(func(c: Card) -> bool: return c.home_owner == p).size()
	return held > loaned


## Move a card from its owner's graveyard into the deck, then shuffle.
func shuffle_into_deck(c: Card) -> bool:
	if c == null or c.zone != "graveyard":
		return false
	var player: Dictionary = players[c.owner]
	if not player["graveyard"].has(c):
		return false
	player["graveyard"].erase(c)
	player["deck"].append(c)
	_move(c, "deck")
	_shuffle(player["deck"])
	return true


## Moves a card to another zone (the caller takes it out of its old array and puts it in the new one).
## The single place a card changes zone, so later "goes to the graveyard" hooks live here.
## `extra_data` is added to the card_moved event ("unit_died": true tells that an equipment fell because its unit died).
func _move(c: Card, to_zone: String, extra_data := { }) -> void:
	var from_zone := c.zone
	if to_zone == "graveyard" and from_zone in ["hand", "deck"] and not c.incarnation and c.data().get("exile_instead_of_graveyard", false):
		players[c.owner]["graveyard"].erase(c)
		players[c.owner]["exile"].append(c)
		to_zone = "exile"
		c.exile_discount_turn = turn
		emit_event({"type": "exile", "player": c.owner, "uid": c.uid, "card_id": c.card_id})
	if c.plunder_home >= 0 and to_zone in ["graveyard", "hand", "deck", "banished"]:
		_redirect_plunder_to_owner(c, to_zone)
	c.face_up_in_deck = false
	if from_zone == "reservoir":
		return # cards deposited there are permanent and cannot be moved by effects
	if from_zone in ["relics", "equipped"] and c.is_token() and to_zone in ["graveyard", "hand", "deck", "banished"]:
		players[c.owner][to_zone].erase(c)
		to_zone = ""
	if to_zone == "graveyard" and (c.card_id == SECOND_PLAYER_CRYSTAL_ID or c.data().get("type", "") == "provision"):
		# The opening bonus leaves the match instead of becoming graveyard fuel.
		players[c.owner]["graveyard"].erase(c)
		to_zone = ""
	if from_zone != to_zone:
		c.revealed_in_hand = false
		c.healing_progress = 0
		if from_zone == "board" and _combat_system != null:
			_combat_system.life_charged.erase(c.uid)
		c.activated_zone_used = false
		c.zone_used_effects.clear()
		c.zone_capped_uses = { } # new stay; old queued zone-limited effects cannot apply to this stay
		c.provision_bonuses.clear()
	if to_zone == "hand":
		if from_zone == "board":
			c.capture_permanent_buffs()
		elif from_zone != "hand":
			c.reset_permanent_buffs()
	elif to_zone in ["graveyard", "banished", "exile", "deck", "relics", "equipped", "reservoir"] or (to_zone == "" and from_zone == "board"):
		c.reset_permanent_buffs()
	elif to_zone == "sanctuary" and c.incarnation:
		players[c.owner]["incarnation"]["permanent_buffs"] = c.permanent_buffs.duplicate(true)
		players[c.owner]["incarnation"]["in_zone"] = true
	# An Encarnação can be reconstructed as a new instance in the Santuário or on retirement.
	if c.incarnation and to_zone != "board" and from_zone != to_zone:
		var incarnation: Dictionary = players[c.owner]["incarnation"]
		incarnation["lasting_growth_atk"] = c.lasting_growth_atk
		incarnation["lasting_growth_hp"] = c.lasting_growth_hp
	if from_zone == "board" and to_zone in ["hand", "sanctuary"] and c.incarnation:
		var l: Dictionary = players[c.owner]["incarnation"]
		if int(l.get("provision_return_uid", 0)) == c.uid:
			l.erase("provision_return_uid")
	if from_zone == "board" and to_zone != "board":
		c.destroyed_by_effect_player = -1
		c.over.erase("thorson_remembered_spell")
		damage_links.erase(c.uid)
		for protector_uid in damage_links.keys():
			if int(damage_links[protector_uid]) == c.uid:
				damage_links.erase(protector_uid)
		if _combat_system != null:
			_combat_system.thorson_block_damage.erase(c.uid)
			_combat_system.prior_shield_recipients.erase(c.uid)
			_combat_system.surviving_striker_candidates.erase(c.uid)
			_combat_system.combat_damage_received.erase(c.uid)
			_combat_system.enemy_combat_contacts.erase(c.uid)
			if _combat_system.blocker_assignments.has(c.uid):
				_combat_system.prior_departed_blockers[c.uid] = true
		c.requiem_sacrifice_turn = -1
		c.last_combat_damage_turn = -1
		c.last_combat_damage_owner = -1
	if from_zone != to_zone and from_zone in ["board", "relics", "equipped", "enchantments"]:
		# Death captures any explicitly inherited markers before moving the old card.
		c.clear_zone_markers()
	if to_zone != "graveyard":
		c.pending_self_revive_turn = 0 # a delayed return only makes sense while waiting in the graveyard
		c.pending_self_revive_half_life = false
	if (
		c.incarnation and c.sealed_by_uid == 0 and to_zone in ["graveyard", "banished"]
		and not (to_zone == "graveyard" and extra_data.get("incarnation_revives", false))
	):
		# The Encarnação never rests in the graveyard or among the banished, wherever it was headed
		# (discard, overdraw, a fizzled cast...): it goes back to the Santuário instead.
		# Exception: one that died with a keeps_incarnation revive waits in the graveyard for it.
		players[c.owner][to_zone].erase(c)
		to_zone = ""
		c.incarnation = false # this copy is gone; the Santuário makes a fresh one on the next cast
		_incarnation_leaves(c.owner)
	if to_zone != "exile":
		c.plunder_until = -1
		c.plunder_group = 0
		c.prepared_turn = -1
		c.exile_discount_turn = -1
	if to_zone != "banished":
		c.sealed_by_uid = 0
	c.zone = to_zone
	_arm_next_upkeep_banish(c)
	if to_zone != "hand":
		c.discount = 0
		c.turn_discount = 0
	if to_zone != "relics":
		c.stored_momentum = 0 # a Bateria that leaves the field loses what it stored
	if to_zone != "relics" and to_zone != "equipped":
		c.durability_used = 0 # an artifact that leaves the field comes back whole
		c.durability_uses = 0
	# a Bola de Neve that reaches the hand, deck or graveyard of a player already at Grande level is born Grande
	# (the copy that was being cast, one fetched from the graveyard, one created by an effect...)
	if c.card_id == SNOWBALL_CARD_ID and to_zone in ["hand", "deck", "graveyard"] and snowball_is_grande(c.owner):
		c.card_id = GRANDE_SNOWBALL_CARD_ID
	# a "critico_growth" copy (Vael) always carries the level its owner's copies have reached, wherever it is going
	if CardDB.card(c.card_id).get("critico_growth", false):
		c.critico = maxi(c.critico, int(players[c.owner]["critico_growth"].get(c.card_id, 0)))
	# a "lasting_growth" card (Jeff) carries what its owner's copies have gained, wherever it is going
	var growth: Dictionary = players[c.owner]["lasting_growth"].get(c.card_id, { })
	if not growth.is_empty():
		c.add_lasting_growth(int(growth["atk"]) - c.lasting_growth_atk, int(growth["hp"]) - c.lasting_growth_hp)
	var moved := GameEvent.new("card_moved", c.owner, c)
	moved.data = { "from": from_zone, "to": to_zone, "returns_to_hand": false }
	moved.data.merge(extra_data, true)
	bus().emit(moved)
	if from_zone == "board" and to_zone != "board":
		release_creature_seal(c)


## A "critico_growth" card (Vael) landed a critical: its Crítico goes up one level (max 4) for EVERY copy
## its owner has, in the deck, hand, field, graveyard or banished, and for the copies that show up later.
## Returns the new level.
func grow_critico(striker: Card) -> int:
	var owner: int = striker.owner
	var reached: int = int(players[owner]["critico_growth"].get(striker.card_id, 0))
	var new_level := mini(4, maxi(reached, striker.critico) + 1)
	players[owner]["critico_growth"][striker.card_id] = new_level
	for zone in ["deck", "hand", "board", "relics", "graveyard", "banished", "exile"]:
		for copy: Card in players[owner][zone]:
			if copy.card_id == striker.card_id:
				copy.critico = new_level
	striker.critico = new_level
	return new_level


## A "lasting_growth" effect (Jeff): `owner`'s card `card_id` gains +atk/+hp for good, on EVERY copy the owner
## has (deck, hand, field, graveyard, banished...) and on the copies that show up later (the Santuário's too).
func add_lasting_growth(owner: int, card_id: String, atk_gain: int, hp_gain: int, announce := false) -> void:
	var growth: Dictionary = players[owner]["lasting_growth"].get(card_id, {"atk": 0, "hp": 0})
	growth["atk"] = int(growth["atk"]) + atk_gain
	growth["hp"] = int(growth["hp"]) + hp_gain
	players[owner]["lasting_growth"][card_id] = growth
	for zone in ["deck", "hand", "board", "relics", "graveyard", "banished", "exile"]:
		for copy: Card in players[owner][zone]:
			if copy.card_id == card_id:
				copy.add_lasting_growth(atk_gain, hp_gain)
	if announce:
		emit_event({"type": "lasting_growth", "player": owner, "card_id": card_id, "atk": growth["atk"], "hp": growth["hp"]})


## The X of a "shared_x" card (Drex): its printed start plus every time one of its owner's copies grew it.
## It lives on the player, not on a copy, so every Drex in play shares it and a copy drawn later already has it.
func shared_x_of(owner: int, card_id: String) -> int:
	var start := int(CardDB.card(card_id).get("shared_x", { }).get("start", 0))
	return start + int(players[owner]["shared_x"].get(card_id, 0))


## Raises the X of a "shared_x" card by `amount` for all its owner's copies. Returns the new X.
func grow_shared_x(owner: int, card_id: String, amount := 1) -> int:
	players[owner]["shared_x"][card_id] = int(players[owner]["shared_x"].get(card_id, 0)) + amount
	var new_x := shared_x_of(owner, card_id)
	emit_event({ "type": "shared_x", "player": owner, "card_id": card_id, "x": new_x })
	return new_x


func card_of(c: Card) -> Dictionary:
	return c.data()


func has_kw(c: Card, kw: String) -> bool:
	if kw == "sobrepujanca" and has_combat_life_charge(c):
		return true
	return c.has_kw(kw)


func has_combat_life_charge(c: Card) -> bool:
	return c != null and c.zone == "board" and not c.is_silenced() and _combat_system != null and _combat_system.life_charged.has(c.uid)


## Veneno markers one Tóxico hit leaves. Plain Tóxico is 1; a card can print "toxico:N" (level N) or
## "toxico:atk" (X is its current Ataque, buffs included). A unit that only gained Tóxico in play has 1.
func toxico_markers(source: Card) -> int:
	var card_data := source.data()
	if card_data.get("toxico_equals_attack", false):
		return maxi(1, source.atk_total())
	return maxi(1, int(card_data.get("toxico_level", 1)))


func atk_of(c: Card) -> int:
	return c.atk_total()


## Combat may substitute current Vida for Ataque. Fight effects opt out; Pacifista
## and strike caps still apply, and nothing changes the unit's actual Ataque.
func strike_power_of(c: Card, combat := true) -> int:
	if has_kw(c, "pacifista"):
		return 0
	return strike_cap_applied(c, atk_of(c), combat)


func combat_uses_life(p: int) -> bool:
	if p == active and _combat_system != null and not _combat_system.life_charged.is_empty():
		return true
	for source: Card in players[p]["board"]:
		if _is_life_strike_source(source):
			return true
	return false


func _is_life_strike_source(source: Card) -> bool:
	for e in card_of(source).get("effects", []):
		if e.get("trigger", "") == "constante" and e.get("action", "") == "combat_damage_from_life":
			return true
	return false


## "strike_cap" Constante (the edicts of Avarik and Avarion): every unit on EITHER board whose `stat`
## ("atk" or "hp_left", the CURRENT value) is at most `at_most` strikes for only `capped_damage`.
## It only touches unit strikes (combat blows and "fight"), never spells or periodic damage.
## Two strike_cap sources of different cards on the boards cancel each other: both edicts go off.
func strike_cap_applied(striker: Card, damage: int, combat := false) -> int:
	if combat and has_combat_life_charge(striker):
		damage = maxi(0, hp_left(striker))
	var sources: Array = []
	for p in 2:
		for source: Card in players[p]["board"]:
			for e in card_of(source).get("effects", []):
				if e.get("trigger", "") != "constante":
					continue
				match e.get("action", ""):
					"strike_cap":
						sources.append({ "card_id": source.card_id, "effect": e })
					"combat_damage_from_life":
						if combat and p == striker.owner:
							damage = maxi(0, hp_left(striker))
	if sources.is_empty():
		return damage
	for entry in sources:
		if entry["card_id"] != sources[0]["card_id"]:
			return damage # the two edicts nullify each other
	for entry in sources:
		var e: Dictionary = entry["effect"]
		var stat_value := hp_left(striker) if e.get("stat", "atk") == "hp_left" else atk_of(striker)
		if stat_value <= int(e.get("at_most", 0)):
			damage = mini(damage, int(e.get("capped_damage", 1)))
	return damage


func hp_left(c: Card) -> int:
	return c.hp_left()


## Unit cards in a player's graveyard.
## Cards in player p's graveyard; with a `kind` ("unit", "spell", "artifact") only cards of that type count.
func graveyard_size_of_kind(p: int, kind: String) -> int:
	if kind == "":
		return players[p]["graveyard"].size()
	var n := 0
	for entry: Card in players[p]["graveyard"]:
		if CardDB.card(entry.card_id).get("type", "") == kind:
			n += 1
	return n


func graveyard_units(p: int) -> int:
	var n := 0
	for e: Card in players[p]["graveyard"]:
		if CardDB.card(e.card_id)["type"] == "unit":
			n += 1
	return n


## Recomputes the "constante" effects of board units. Action "scale" gives bonuses;
## "base_scale" computes a unit's intrinsic base stats instead.
## A living unit never dies from LOSING a bonus (an aura source silenced, banished or killed, a smaller
## graveyard...): it stays with 1 Vida left, like losing an equipment. Only damage kills.
# Local to one pure scaling pass. Derived buffs cannot change a source's printed
# Constantes, so hundreds of unrelated tokens need not be rescanned per creature.
var _scaling_sources: Array = []


func _constant_sources_for_action(p: int, action: String) -> Array:
	if _scaling_sources.is_empty():
		return players[p]["board"]
	return _scaling_sources[p].get(action, [])


func refresh_scaling() -> void:
	_scaling_sources = [{}, {}]
	for p in 2:
		for source: Card in players[p]["board"]:
			var seen := {}
			for effect: Dictionary in card_of(source).get("effects", []):
				if effect.get("trigger", "") != "constante":
					continue
				var action := String(effect.get("action", ""))
				if seen.has(action):
					continue
				seen[action] = true
				if not _scaling_sources[p].has(action):
					_scaling_sources[p][action] = []
				_scaling_sources[p][action].append(source)
	for p in 2:
		for c: Card in players[p]["board"]:
			var was_alive := c.hp_left() >= 1
			var intrinsic := intrinsic_stats_of(p, card_of(c), c)
			var b := scale_bonus(p, card_of(c), c)
			var aura := tribe_aura_bonus(c) + equipped_aura_bonus(c) + opponent_aura_bonus(c)
			var surge := momentum_surge_of(p, c)
			c.intrinsic_atk = intrinsic.x
			c.intrinsic_hp = intrinsic.y
			c.bonus_atk = b.x + aura.x + int(surge.get("atk", 0)) + granted_artifact_attack_bonus(c)
			c.bonus_hp = b.y + aura.y
			if was_alive:
				c.keep_alive_with_one_hp()
			c.has_bonus = true
			var surge_keywords: Array = surge.get("keywords", [])
			# Escudo is a one-use flag, not a keyword that stays on: it is granted once, at the moment the surge turns on
			if surge_keywords.has("escudo"):
				surge_keywords.erase("escudo")
				if not c.surge_active:
					c.shield = true
			c.surge_keywords = surge_keywords
			c.surge_critico = int(surge.get("critico", 0))
			c.aura_keywords = keyword_aura_of(c)
			c.surge_active = not surge.is_empty()
	for p in 2:
		apply_atk_doubling(p)
	_scaling_sources.clear()


## "double_highest_ally_atk" Constante (Otávio): the allied unit with the highest Ataque (a tie goes to the one
## that has been on the board longest, so the first in board order) has that Ataque doubled. It runs after every
## other bonus, so it doubles the final value. It is NOT a multiplier of the Constante family: double_constants
## never touches it, and any number of sources still gives exactly one extra copy of the unit's Ataque.
func apply_atk_doubling(p: int) -> void:
	if not has_doubler(p, "double_highest_ally_atk"):
		return
	var best: Card = null
	for c: Card in players[p]["board"]:
		if best == null or c.atk_total() > best.atk_total():
			best = c
	if best != null:
		best.bonus_atk += best.atk_total()


## Keywords that allied "keyword_aura" Constantes give unit c right now. Each aura names the keywords, a
## "min_rapidez" the receiving unit must have (its own Rapidez, so the aura switches on and off as Rapidez
## changes), "min_armor" (the same for its own Armadura; Viktor, Rex is unreachable while he has any), "unit_filter" (a
## CardFilter the receiving unit must pass; Adestradora Regina Tavares: {"tribe_any": ["fera"]})
## and "include_self" (default false). Drake: allied units with Rapidez 2+ get Ataque Duplo.
func keyword_aura_of(c: Card) -> Array:
	var granted: Array = []
	for source: Card in _constant_sources_for_action(c.owner, "keyword_aura"):
		for e in card_of(source).get("effects", []):
			if e.get("trigger", "") != "constante" or e.get("action", "") != "keyword_aura":
				continue
			if source == c and not bool(e.get("include_self", false)):
				continue
			if c.rapidez_total() < int(e.get("min_rapidez", 0)):
				continue
			if c.armor_total() < int(e.get("min_armor", 0)):
				continue
			if e.has("unit_filter") and not CardFilter.matches_instance(c, e["unit_filter"]):
				continue
			for kw in e.get("keywords", []):
				if not granted.has(kw):
					granted.append(kw)
	return granted


## What a unit's "momentum_surge" Constante gives it right now: {atk, keywords, critico}, or {} while its
## controller has less than the effect's "min_momentum" (default: one above MOMENTUM_CAP).
## Barão Estrondoso: +15 Ataque, Escudo (once, when the surge turns on), Sobrepujança, Ímpeto and Crítico 4
## only while the surge is on.
func momentum_surge_of(p: int, c: Card) -> Dictionary:
	for e in card_of(c).get("effects", []):
		if e.get("trigger", "") != "constante" or e.get("action", "") != "momentum_surge":
			continue
		var momentum_now := int(players[p]["momentum"])
		if momentum_now < int(e.get("min_momentum", MOMENTUM_CAP + 1)):
			continue
		return { "atk": int(e.get("atk", 0)), "keywords": e.get("keywords", []).duplicate(), "critico": int(e.get("critico", 0)) }
	return { }


## Off in development mode and test scenarios.
var absolute_momentum_cap_enabled := not DeckDB.development_mode_enabled()


## The most Momentum p can hold: MOMENTUM_CAP + extras, or the "momentum_cap" Constante (Agiota) + the extras
## raised while it was on the board, whichever is higher. Never past MOMENTUM_ABSOLUTE_CAP.
func momentum_cap(p: int) -> int:
	var cap := MOMENTUM_CAP + int(players[p].get("momentum_cap_extras", 0))
	var constante_cap := constante_momentum_cap(p)
	if constante_cap > MOMENTUM_CAP:
		cap = maxi(cap, constante_cap + int(players[p].get("momentum_cap_extras_over_constante", 0)))
	return limit_to_absolute_cap(cap)


func constante_momentum_cap(p: int) -> int:
	var cap := 0
	for unit: Card in players[p]["board"]:
		for e in card_of(unit).get("effects", []):
			if e.get("trigger", "") == "constante" and e.get("action", "") == "momentum_cap":
				cap = maxi(cap, int(e.get("cap", MOMENTUM_CAP)))
	return cap


func add_momentum_cap_extras(p: int, amount: int) -> void:
	players[p]["momentum_cap_extras"] = int(players[p].get("momentum_cap_extras", 0)) + amount
	if constante_momentum_cap(p) > MOMENTUM_CAP:
		players[p]["momentum_cap_extras_over_constante"] = int(players[p].get("momentum_cap_extras_over_constante", 0)) + amount
	_sync_reservoir_momentum(p)


func limit_to_absolute_cap(cap: int) -> int:
	return mini(cap, MOMENTUM_ABSOLUTE_CAP) if absolute_momentum_cap_enabled else cap


## How much Momentum p's Bateria holds when it refills: BATTERY_CAP, unless one of their units on the board has a
## "battery_cap" Constante (Agiota das Nuvens: {"cap": 3}). The highest one counts.
func battery_cap(p: int) -> int:
	var cap := BATTERY_CAP
	for unit: Card in players[p]["board"]:
		for e in card_of(unit).get("effects", []):
			if e.get("trigger", "") == "constante" and e.get("action", "") == "battery_cap":
				cap = maxi(cap, int(e.get("cap", BATTERY_CAP)))
	return cap


## Atk/hp a card's "constante" scale effects would give it under player p right
## now.
## `self_card` is the unit carrying the effect (null for a card that is not on the board): "other_allied_copies"
## needs it so the unit does not count itself.
func scale_bonus(p: int, cd: Dictionary, self_card: Card = null) -> Vector2i:
	var out := Vector2i.ZERO
	for e in cd.get("effects", []):
		if e.get("trigger", "") != "constante" or e.get("action", "") != "scale":
			continue
		var n := _scale_count(p, e, self_card)
		out += Vector2i(n * int(e.get("atk", 0)), n * int(e.get("hp", 0)))
	return out * constants_multiplier(p)


## Dynamic base stats defined by a unit's own Constante; these are not bonuses or modifiers.
func intrinsic_stats_of(p: int, cd: Dictionary, self_card: Card = null) -> Vector2i:
	var out := Vector2i.ZERO
	for e in cd.get("effects", []):
		if e.get("trigger", "") != "constante" or e.get("action", "") != "base_scale":
			continue
		var count := _scale_count(p, e, self_card)
		out += Vector2i(
			int(e.get("base_atk", cd.get("atk", 0))) - int(cd.get("atk", 0)) + count * int(e.get("atk", 0)),
			int(e.get("base_hp", cd.get("hp", 0))) - int(cd.get("hp", 0)) + count * int(e.get("hp", 0)),
		)
	return out


## Which of a player's units on the board carry a "doubler" Constante (action "double_constants",
## "double_enter" or "double_death"). `ignoring_uid` skips one unit (a doubler never doubles its own Ao Entrar).
func has_doubler(p: int, doubler_action: String, ignoring_uid := 0) -> bool:
	for source: Card in _constant_sources_for_action(p, doubler_action):
		if source.uid == ignoring_uid:
			continue
		for e in card_of(source).get("effects", []):
			if e.get("trigger", "") == "constante" and e.get("action", "") == doubler_action:
				return true
	return false


## True while the opponent of p has a "suppress_enemy_enter" unit on the board: p's units enter without their Ao Entrar.
func enter_is_suppressed(p: int) -> bool:
	return has_doubler(1 - p, "suppress_enemy_enter")


## True while player p has a "leader_undying" unit on the board: the Leader cannot be destroyed, even at 0 or less Vida.
func leader_is_undying(p: int) -> bool:
	return has_doubler(p, "leader_undying")


## Leader Vida at 0 or less that nothing protects: the Leader is down.
func leader_is_down(p: int) -> bool:
	return bool(players[p].get("fatigue_defeat", false)) or (players[p]["leader_hp"] <= 0 and not leader_is_undying(p))


## Grande Comandante tracks actual combat damage separately from Vida or healing.
func commander_damage_limit(p: int) -> int:
	return DeckDB.GRAND_COMMANDER_DAMAGE_LIMIT if DeckDB.is_provision_format(players[p].get("deck_format", "")) else 0


func commander_damage_defeat(p: int) -> bool:
	var limit := commander_damage_limit(p)
	return limit > 0 and int(players[p].get("commander_combat_damage", 0)) >= limit


## The actual opposing Commander keeps its identity through transformations. Other
## cards can contribute only if their printed name matches the opposing Commander exactly.
func _counts_as_opposing_commander(victim: int, source: Card) -> bool:
	if source == null or source.owner != opponent(victim):
		return false
	if source.incarnation and source.rightful_owner() == source.owner:
		return true
	var commander_id: String = players[source.owner]["incarnation"]["card_id"]
	var printed_name := String(CardDB.card(source.card_id).get("name", ""))
	return not printed_name.is_empty() and printed_name == String(CardDB.card(commander_id).get("name", ""))


## 2 while the player has a "double_constants" unit (Contador Exagerado), else 1. It never stacks: two of them still give 2.
## Only the text Constantes (scale, tribe_aura, graveyard_armor, adjacent_armor) are multiplied;
## keywords like Armadura or Rapidez are not.
func constants_multiplier(p: int) -> int:
	return 2 if has_doubler(p, "double_constants") else 1


## What the "tribe_aura" effects of the OTHER allied units on the board give unit `c`:
## x = Ataque, y = Vida, z = Armadura. An aura only reaches units sharing one of its tribe
## (a card can list several, e.g. ["divindade", "celestial"]). The source's own aura does not reach itself
## unless the effect says "include_self": true (Mefi'Urdim).
## `sources_out`, when given, receives one {"source": card id, "atk", "hp", "armor"} per aura that reaches the unit.
func tribe_aura_bonus(c: Card, sources_out: Array = []) -> Vector3i:
	var bonus := Vector3i.ZERO
	var unit_data := card_of(c)
	var unit_tribe: Array = unit_data.get("tribe", [])
	var unit_is_token := bool(unit_data.get("token", false))
	if unit_tribe.is_empty() and not unit_is_token:
		return bonus
	for source: Card in _constant_sources_for_action(c.owner, "tribe_aura"):
		for e in card_of(source).get("effects", []):
			if e.get("trigger", "") != "constante" or e.get("action", "") != "tribe_aura":
				continue
			if source == c and not bool(e.get("include_self", false)):
				continue
			var aura_reaches := unit_is_token and bool(e.get("tokens", false)) # an aura for tokens gives its bonus once as well
			for aura_tribe in e.get("tribe", []):
				if unit_tribe.has(aura_tribe):
					aura_reaches = true
					break # one aura gives its bonus once, however many tribe match
			if not aura_reaches:
				continue
			bonus += Vector3i(int(e.get("atk", 0)), int(e.get("hp", 0)), int(e.get("armor", 0)))
			var multiplier := constants_multiplier(c.owner)
			sources_out.append(
				{
					"source": source.card_id,
					"atk": int(e.get("atk", 0)) * multiplier,
					"hp": int(e.get("hp", 0)) * multiplier,
					"armor": int(e.get("armor", 0)) * multiplier,
				}
			)
	return bonus * constants_multiplier(c.owner)


## What allied "equipped_aura" Constantes give unit c: only other units wearing at least one equipment qualify.
## x = Ataque, y = Vida. The source's own aura never reaches itself.
## `sources_out`, when given, receives one entry per aura that reaches the unit.
func equipped_aura_bonus(c: Card, sources_out: Array = []) -> Vector3i:
	var bonus := Vector3i.ZERO
	if c.equipped_cards.is_empty():
		return bonus
	for source: Card in _constant_sources_for_action(c.owner, "equipped_aura"):
		if source == c:
			continue
		for e in card_of(source).get("effects", []):
			if e.get("trigger", "") != "constante" or e.get("action", "") != "equipped_aura":
				continue
			var multiplier := constants_multiplier(c.owner)
			var aura := Vector3i(int(e.get("atk", 0)) * multiplier, int(e.get("hp", 0)) * multiplier, 0)
			bonus += aura
			sources_out.append({ "source": source.card_id, "atk": aura.x, "hp": aura.y })
	return bonus


## What the "opponent_aura" Constantes on the OTHER side of the board give unit `c` (a curse the source puts on the
## enemy units: Magni gives every enemy unit +1 Ataque). x = Ataque, y = Vida. The source's owner's double_constants applies.
## `sources_out`, when given, receives one {"source": card id, "atk", "hp"} per aura that reaches the unit.
func opponent_aura_bonus(c: Card, sources_out: Array = []) -> Vector3i:
	var bonus := Vector3i.ZERO
	var source_owner := 1 - c.owner
	for source: Card in _constant_sources_for_action(source_owner, "opponent_aura"):
		for e in card_of(source).get("effects", []):
			if e.get("trigger", "") != "constante" or e.get("action", "") != "opponent_aura":
				continue
			var multiplier := constants_multiplier(source_owner)
			var aura_bonus := Vector3i(int(e.get("atk", 0)) * multiplier, int(e.get("hp", 0)) * multiplier, 0)
			bonus += aura_bonus
			sources_out.append({ "source": source.card_id, "atk": aura_bonus.x, "hp": aura_bonus.y })
	return bonus


## What the "opponent_cost_tax" Constantes on the OTHER side of the board add to the cost of a card of player `p`
## (Cornélia Aldrovane: the opponent's spells cost 1 more). `card_type` limits it to one card type (empty = every card).
## The source's owner's double_constants applies.
func opponent_cost_tax(p: int, cd: Dictionary) -> int:
	var tax := 0
	for source: Card in players[opponent(p)]["board"]:
		for e in card_of(source).get("effects", []):
			if e.get("trigger", "") != "constante" or e.get("action", "") != "opponent_cost_tax":
				continue
			var taxed_type := String(e.get("card_type", ""))
			if taxed_type != "" and taxed_type != String(cd.get("type", "")):
				continue
			tax += int(e.get("amount", 1)) * constants_multiplier(opponent(p))
	return tax


## What the "spell_amplifier" Constantes on player `p`'s board add to a spell of theirs: `bonus_kind` is "damage"
## (spells that already deal damage deal more) or "draw" (spells that already draw cards draw more). Ottilia Varnholt:
## {"damage": 1, "draw": 1, "deck_units_max": 0, "deck_spell_ratio": 2, "deck_spell_ratio_strict": true}. The
## condition looks at the units and spells still in the DECK (the library, recounted every time it is asked): it holds
## when the deck has at most "deck_units_max" units, or when its spells are at least "deck_spell_ratio" times its
## units ("deck_spell_ratio_strict": true makes it MORE than that many times, e.g. "mais do que o dobro"). The source's own
## double_constants applies; two sources add up.
func spell_amplifier_bonus(p: int, bonus_kind: String) -> int:
	var bonus := 0
	for source: Card in players[p]["board"]:
		for e in card_of(source).get("effects", []):
			if e.get("trigger", "") != "constante" or e.get("action", "") != "spell_amplifier":
				continue
			if int(e.get(bonus_kind, 0)) > 0 and _spell_amplifier_condition_holds(p, e):
				bonus += int(e[bonus_kind]) * constants_multiplier(p)
	return bonus


## The bonuses other cards add RIGHT NOW to the numbers printed in the text of a spell of player `p`, for the
## card view to mark them: {"damage": N, "draw": N}, a key only when N > 0 (so {} = the printed numbers are exact).
## Anything that is not a spell gets {}, because the "spell_amplifier" Constante only touches spells.
func live_text_bonuses(p: int, card_data: Dictionary) -> Dictionary:
	var bonuses := { }
	if not CardDB.has_type(card_data, "spell"):
		return bonuses
	for bonus_kind in ["damage", "draw"]:
		var bonus := spell_amplifier_bonus(p, bonus_kind)
		if bonus > 0:
			bonuses[bonus_kind] = bonus
	return bonuses


func _spell_amplifier_condition_holds(p: int, e: Dictionary) -> bool:
	var deck_counts := _deck_unit_and_spell_counts(p)
	var units_in_deck: int = deck_counts["units"]
	var spells_in_deck: int = deck_counts["spells"]
	if units_in_deck <= int(e.get("deck_units_max", -1)):
		return true
	var ratio := int(e.get("deck_spell_ratio", 0))
	return ratio > 0 and spells_in_deck >= _spells_needed_for_ratio(e, units_in_deck)


## How many spells the deck needs for the "deck_spell_ratio" way of a spell_amplifier to hold, given its unit count:
## ratio x units ("pelo menos o dobro"), or one more than that when "deck_spell_ratio_strict" ("mais do que o dobro").
func _spells_needed_for_ratio(e: Dictionary, units_in_deck: int) -> int:
	var needed := int(e.get("deck_spell_ratio", 0)) * units_in_deck
	if bool(e.get("deck_spell_ratio_strict", false)):
		needed += 1
	return needed


## How many units and how many spells are still in player `p`'s deck: {"units", "spells"}.
func _deck_unit_and_spell_counts(p: int) -> Dictionary:
	var units_in_deck := 0
	var spells_in_deck := 0
	for card: Card in players[p]["deck"]:
		var card_data := CardDB.card(card.card_id)
		if CardDB.has_type(card_data, "unit"):
			units_in_deck += 1
		elif CardDB.has_type(card_data, "spell"):
			spells_in_deck += 1
	return { "units": units_in_deck, "spells": spells_in_deck }


## The live state of the Constantes on board unit `c` whose bonus depends on a condition the player cannot see on
## the table, for the card view and overlay: one {"holds": bool, "units": int, "spells": int, "needed_spells": int}
## per such effect (Ottilia Varnholt: "holds" says whether her bonus is on right now; "units"/"spells" are the deck
## counts; "needed_spells" is how many spells the deck needs for the ratio to hold, or -1 when only the empty-of-units
## way is open). Empty when the card has no such Constante.
func constant_conditions_of(c: Card) -> Array:
	var conditions: Array = []
	for e in card_of(c).get("effects", []):
		if e.get("trigger", "") != "constante" or e.get("action", "") != "spell_amplifier":
			continue
		var deck_counts := _deck_unit_and_spell_counts(c.owner)
		var ratio := int(e.get("deck_spell_ratio", 0))
		conditions.append(
			{
				"holds": _spell_amplifier_condition_holds(c.owner, e),
				"units": deck_counts["units"],
				"spells": deck_counts["spells"],
				"needed_spells": _spells_needed_for_ratio(e, int(deck_counts["units"])) if ratio > 0 else -1,
			}
		)
	return conditions


## Where each Constante bonus on a unit comes from, for the card overlay's "Modificadores" panel: one
## {"source": card id, "until": "constant", "atk", "hp", "armor", "critico"} per effect (its own scaling, each ally's
## aura, the Momentum surge, Armadura from the graveyard or from the neighbours). Zero stats are left out.
func constant_sources_of(c: Card) -> Array:
	var raw_sources: Array = []
	var multiplier := constants_multiplier(c.owner)
	for e in card_of(c).get("effects", []):
		if e.get("trigger", "") == "constante" and e.get("action", "") == "scale":
			var count := _scale_count(c.owner, e, c)
			raw_sources.append(
				{
					"source": c.card_id,
					"atk": count * int(e.get("atk", 0)) * multiplier,
					"hp": count * int(e.get("hp", 0)) * multiplier,
				}
			)
	granted_artifact_attack_bonus(c, raw_sources)
	tribe_aura_bonus(c, raw_sources)
	armor_aura_bonus(c, raw_sources)
	equipped_aura_bonus(c, raw_sources)
	opponent_aura_bonus(c, raw_sources)
	var surge := momentum_surge_of(c.owner, c)
	# the surge level only counts when it is higher
	var critico_from_surge := c.critico_total() - clampi(c.critico + c.temp_critico, 0, 4)
	raw_sources.append({ "source": c.card_id, "atk": int(surge.get("atk", 0)), "critico": critico_from_surge })
	raw_sources.append({ "source": c.card_id, "armor": graveyard_armor_of(c) })
	var board: Array = players[c.owner]["board"]
	var index := board.find(c)
	for neighbour_index in [index - 1, index + 1]:
		if index >= 0 and neighbour_index >= 0 and neighbour_index < board.size():
			var neighbour: Card = board[neighbour_index]
			raw_sources.append({ "source": neighbour.card_id, "armor": int(card_of(neighbour).get("adjacent_armor", 0)) * multiplier })
	var sources: Array = []
	for raw_source: Dictionary in raw_sources:
		var source_entry := { "source": raw_source["source"], "until": "constant" }
		for stat_name in ["atk", "hp", "armor", "critico"]:
			if int(raw_source.get(stat_name, 0)) != 0:
				source_entry[stat_name] = int(raw_source[stat_name])
		if source_entry.size() > 2:
			sources.append(source_entry)
	return sources


## Armadura a unit gets from its own "graveyard_armor" effect: +1 per card of the given type and
## essence in its owner's graveyard (e.g. Sagrada spells for Nerithia).
func graveyard_armor_of(c: Card) -> int:
	var total := 0
	for e in card_of(c).get("effects", []):
		if e.get("trigger", "") != "constante" or e.get("action", "") != "graveyard_armor":
			continue
		for entry: Card in players[c.owner]["graveyard"]:
			var entry_data := CardDB.card(entry.card_id)
			if (
				CardDB.has_type(entry_data, String(e.get("card_type", "spell")))
				and CardDB.has_essence(entry_data, String(e.get("essence", "")))
			):
				total += 1
	return total * constants_multiplier(c.owner)


## Damage reduction from a graveyard threshold, or -1 when the card has no active one.
## This replaces Armadura for that hit, so it may reduce damage all the way to 0.
func graveyard_damage_reduction_of(c: Card, amount: int) -> int:
	for e in card_of(c).get("effects", []):
		if e.get("trigger", "") != "constante" or e.get("action", "") != "graveyard_damage_reduction":
			continue
		var count := 0
		for entry: Card in players[c.owner]["graveyard"]:
			var entry_data := CardDB.card(entry.card_id)
			if (
				CardDB.has_type(entry_data, String(e.get("card_type", "spell")))
				and CardDB.has_essence(entry_data, String(e.get("essence", "")))
			):
				count += 1
		if count < int(e.get("minimum_count", 2)):
			continue
		var divisor := maxi(1, int(e.get("divisor", 2)))
		return maxi(0, ceili(float(amount) / divisor) - int(e.get("flat_reduction", 0)))
	return -1


func _scale_count(p: int, e: Dictionary, self_card: Card = null) -> int:
	match e.get("per", ""):
		"other_allied_copies":
			return other_allied_copies(p, String(e.get("card_id", "")), self_card)
		"allied_copies":
			return other_allied_copies(p, String(e.get("card_id", "")))
		"other_allied_tribe":
			return other_allied_tribe_units(p, String(e.get("tribe", "")), self_card)
		"self_armor":
			return armor_of(self_card) if self_card != null else 0
		"own_graveyard_units":
			return graveyard_units(p)
		"enemy_graveyard_units":
			return graveyard_units(opponent(p))
		"own_artifacts":
			return artifact_count(p) / maxi(1, int(e.get("divisor", 1)))
		"own_graveyard_cards":
			return players[p]["graveyard"].size() / maxi(1, int(e.get("divisor", 1)))
		"own_graveyard_artifacts":
			return graveyard_artifacts(p) / maxi(1, int(e.get("divisor", 1)))
	return 0


## Artifacts sitting in player p's graveyard, unit-artifacts included (Zulmira Ferro-Velho grows with them).
func graveyard_artifacts(p: int) -> int:
	var n := 0
	for entry: Card in players[p]["graveyard"]:
		if CardDB.has_type(CardDB.card(entry.card_id), "artifact"):
			n += 1
	return n


## Units of player p on the board that are the card `card_id`, not counting `except_card` itself.
func other_allied_copies(p: int, card_id: String, except_card: Card = null) -> int:
	var n := 0
	for c: Card in players[p]["board"]:
		if c != except_card and c.card_id == card_id:
			n += 1
	return n


## Units of player p on the board with the given tribe, not counting `except_card` itself (Sven grows with the other Dragões Negros).
func other_allied_tribe_units(p: int, tribe: String, except_card: Card = null) -> int:
	var n := 0
	for c: Card in players[p]["board"]:
		if c != except_card and (c.data().get("tribe", []) as Array).has(tribe):
			n += 1
	return n


## Allied units in play that are a Planta or a ficha (Capina Seletiva counts them).
func allied_plants_or_tokens(p: int) -> int:
	var n := 0
	for c: Card in players[p]["board"]:
		var cd := c.data()
		if cd.get("token", false) or (cd.get("tribe", []) as Array).has("planta"):
			n += 1
	return n


## Artifacts a player has in play: free-standing ones, the equipment worn by their units, and the units that
## are artifacts too (CardDB.is_unit_artifact: Relojoeiro Pino-14, Matusalém).
func artifact_count(p: int) -> int:
	var n: int = players[p]["relics"].size()
	for c: Card in players[p]["board"]:
		n += c.equipped_cards.size()
		if CardDB.is_unit_artifact(c.data()):
			n += 1
	return n


## Free-standing matching artifacts, in field order. A payment of identical tokens needs no picker.
func loose_artifacts_named(p: int, card_id: String) -> Array[Card]:
	var matches: Array[Card] = []
	for artifact: Card in players[p]["relics"]:
		if artifact.card_id == card_id:
			matches.append(artifact)
	return matches


## Permanently granted Constantes depend on the recipient's current controller and live artifacts.
func granted_artifact_attack_bonus(c: Card, sources_out: Array = []) -> int:
	var grants: Array = c.permanent_buffs.get("artifact_attack_grants", [])
	if grants.is_empty():
		return 0
	var counts := {}
	var total := 0
	var multiplier := constants_multiplier(c.owner)
	for grant: Dictionary in grants:
		var id := String(grant["card"])
		if not counts.has(id):
			counts[id] = loose_artifacts_named(c.owner, id).size()
		var bonus := int(grant["atk"]) * int(counts[id]) * multiplier
		total += bonus
		if bonus != 0:
			sources_out.append({"source": grant["source"], "atk": bonus})
	return total


## Uses the same accumulated effective healing as the spell at resolution.
func damage_scaled_by_healing(p: int, damage_per_life: int) -> int:
	return damage_per_life * int(players[p].get("healing_this_round", 0))


## Base damage to preview for a healing-scaled spell; -1 means the card has no such effect.
func healing_spell_base_damage(p: int, cd: Dictionary) -> int:
	if not CardDB.has_type(cd, "spell"):
		return -1
	for e: Dictionary in cd.get("effects", []):
		if e.get("trigger", "") == "on_play" and e.get("action", "") == "damage" and e.get("amount_from", "") == "healing_this_round":
			return maxi(0, damage_scaled_by_healing(p, int(e.get("amount", 0))))
	return -1


## What a "scale" card counts right now (shown in its text off the board), or -1 if it has none.
func scale_count(p: int, cd: Dictionary) -> int:
	for e in cd.get("effects", []):
		if e.get("trigger", "") != "constante":
			continue
		if e.get("action", "") == "scale":
			return _scale_count(p, e)
		if e.get("action", "") == "base_scale":
			return int(e.get("base_atk", cd.get("atk", 0))) + _scale_count(p, e) * int(e.get("atk", 0))
	return -1


## How far player p is from a "since your previous turn" cost reduction (Gigante Marinho / Vulcânico): {"have": N, "need": M}
## with what they did so far and what the card asks for. Empty when the card has no such reduction. The card text shows it live.
func window_progress(p: int, cd: Dictionary) -> Dictionary:
	for e in cd.get("effects", []):
		if e.get("action", "") != "cost_reduction":
			continue
		match e.get("per", ""):
			"healing_since_last_turn":
				return { "have": _since_last_turn(p, "healing"), "need": int(e.get("threshold", 1)) }
			"damage_since_last_turn":
				return { "have": _since_last_turn(p, "damage"), "need": int(e.get("threshold", 1)) }
	return { }


## The Encarnação would go to the graveyard or be banished (from the board, the hand or anywhere else;
## a return to hand does NOT count: it stays a card in hand and keeps being the Encarnação).
## If its next cast would cost more than the Momentum cap, it retires: it goes to the bottom of
## the deck as a normal card at its base cost, for good. Otherwise it goes back to the Santuário.
func _incarnation_leaves(p: int, dead_uid := 0) -> void:
	var l: Dictionary = players[p]["incarnation"]
	var protected_death := dead_uid > 0 and int(l.get("provision_return_uid", 0)) == dead_uid
	l.erase("provision_return_uid")
	l["permanent_buffs"] = { } # dying or being banished resets the Encarnação before it returns
	if incarnation_cost(p, false) <= MOMENTUM_CAP:
		l["in_zone"] = true
		return
	if protected_death:
		# Replace this retirement, even when the preceding tax tier is still over the cap.
		l["casts"] = maxi(0, int(l["casts"]) - 1)
		l["in_zone"] = true
		emit_event({"type": "provision_commander_return", "player": p, "card_id": l["card_id"], "cost": incarnation_cost(p)})
		return
	l["retired"] = true
	var retiring := Card.new(_uid(), l["card_id"], p, "deck")
	retiring.add_lasting_growth(int(l.get("lasting_growth_atk", 0)), int(l.get("lasting_growth_hp", 0)))
	players[p]["deck"].insert(0, retiring) # draws pop the back
	emit_event({ "type": "incarnation_retired", "player": p, "card_id": l["card_id"] })


## True while the Encarnação sits in this player's hand (it came back through a return-to-hand effect).
func incarnation_in_hand(p: int) -> bool:
	for c in players[p]["hand"]:
		if c.incarnation:
			return true
	return false


func incarnation_cost(p: int, include_provision := true) -> int:
	var l: Dictionary = players[p]["incarnation"]
	# the stored reduction may overshoot (no floor), the cost itself never goes below 0
	var current_cost := maxi(0, cost_of(p, CardDB.card(l["card_id"])) + incarnation_cost_mod(p))
	var total := current_cost + commander_tax(int(l["casts"]))
	var applies := include_provision and incarnation_provision_discount_state(p) == "active"
	return maxi(0, total - int(applies))


## The UI can preview an armed discount, but only the active state changes payment.
func incarnation_provision_discount_state(p: int) -> String:
	var own_turn := int(players[p]["own_turns_started"])
	var due := int(players[p]["incarnation"].get("provision_discount_own_turn", -1))
	if due == own_turn + 1:
		return "pending"
	if due == own_turn and active == p:
		return "active"
	return ""


## Total modify_cost of p's Encarnação. The Santuário has no card to hold it, and a copy in hand or on the
## field would lose it when it goes back, so it lives on the player and every copy reads it from here.
func incarnation_cost_mod(p: int) -> int:
	return int(players[p]["incarnation"].get("cost_mod", 0))


## Applies a modify_cost `change` to `card`, or to p's Encarnação when the card is it (or when there is no
## card: the Santuário). `min_cost` (0 = none) stops a reduction at that cost: it only takes what fits.
func add_cost_mod(p: int, card: Card, change: int, min_cost := 0) -> void:
	var sanctuary_owner := card.rightful_owner() if card != null and card.incarnation else p
	var l: Dictionary = players[sanctuary_owner]["incarnation"]
	var on_incarnation := card == null or card.incarnation
	if change < 0 and min_cost > 0:
		var current := cost_of(p, CardDB.card(l["card_id"] if on_incarnation else card.card_id), card) \
				+ (incarnation_cost_mod(p) if card == null else 0)
		change = mini(0, maxi(change, min_cost - current))
	if on_incarnation:
		l["cost_mod"] = incarnation_cost_mod(sanctuary_owner) + change
	else:
		card.cost_mod += change


## Extra cost of the Encarnação after `casts` previous casts: 1 + 2 + ... + casts, times COMMANDER_TAX_STEP.
static func commander_tax(casts: int) -> int:
	return COMMANDER_TAX_STEP * casts * (casts + 1) / 2


## Congelada: no attack, no untap, no guarding the Leader until the end of the next turn.
func is_frozen(c: Card) -> bool:
	return c.is_frozen()


## The unit is ready to attack: not tapped, not Congelada, not summoning sick (unless Rompante). A unit with 0 ATK may attack too: it deals no damage, but the attack animation plays
## and the defender still strikes back (Morakhan can use it to hurt himself).
func can_attack(c: Card) -> bool:
	# one declaration per combat: a tapped unit has already acted
	return (
		not c.exhausted and not is_attack_banned(c.owner) and not has_creature_seal(c.uid)
		and (not has_kw(c, "inerte") or inert_combat_override_active(c))
		and not c.is_frozen() and not c.is_stunned()
		and not has_kw(c, "prudencia")
		and (not c.sick or has_kw(c, "rompante"))
	)


## Attacks per turn: 2 with Ataque Duplo, which a card can also earn by reaching Crítico 4
## ("critico_maximo": {"ataque_duplo": true}, Vael); otherwise 1.
func attacks_allowed(c: Card) -> int:
	if has_kw(c, "ataque_duplo"):
		return 2
	if c.critico_total() >= 4 and c.data().get("critico_maximo", { }).get("ataque_duplo", false):
		return 2
	return 1


## Can `attacker` challenge `target` (an exhausted or Vulnerable enemy unit within reach)? See CombatSystem.
func can_challenge(attacker: Card, target: Card) -> bool:
	return combat_system().can_challenge(attacker, target)


## Every uid `attacker` may hit right now (challengeable units and/or the enemy Leader's negative uid).
func attack_targets(attacker: Card) -> Array:
	return combat_system().attack_targets(attacker)


## Effect spec of a card/ability that needs a chosen target, or "" if none.
func target_spec(effects: Array) -> String:
	for e in effects:
		if e.get("target", "") in [
			"enemy_unit",
			"enemy_unit_or_leader",
			"enemy_flying_unit",
			"enemy_taunt_unit",
			"weak_enemy_unit",
			"ally_unit",
			"other_ally_unit",
			"ally_or_own_leader",
			"any_leader",
			"ally_fragment_bearer",
			"any_unit",
			"any",
			"enemy_stack",
			"enemy_artifact",
			"ally_artifact",
			"any_artifact",
			"enemy_enchantment",
			"any_enchantment",
			"any_artifact_or_enchantment",
		]:
			return e["target"]
	return ""


## Second target a card needs on top of its first (e.g. the damage target after the sacrifice), or "".
## Declared on a "then" effect with "pick": true, or on a top-level effect with "pick2": true
## (Relâmpagos Gêmeos; "same_target_ok" on the card lets both picks be the same target).
## A "fight" effect names its second unit with "second_target" instead.
func second_spec(cd: Dictionary) -> String:
	if cd["type"] == "unit":
		return "" # a unit's Ao Entrar picks its targets after it enters (see enter_second_spec)
	if cd.has("extra_cost"):
		return String(cd["extra_cost"]["target"]) # whoever pays the extra cost is the second pick
	for e in cd.get("effects", []):
		if e.get("pick2", false):
			return e["target"]
		if e.has("second_target"):
			return e["second_target"]
		for t in e.get("then", []):
			if t.get("pick", false):
				return t["target"]
	return ""


## True when a spell would do nothing right now (only revive effects, and no unit to bring back).
func is_dud(p: int, cd: Dictionary) -> bool:
	var effects: Array = cd.get("effects", [])
	if effects.is_empty():
		return false
	for e in effects:
		if e.get("action") != "revive":
			return false
		if has_free_slot(p):
			for grave: Card in players[p]["graveyard"]:
				var gd := CardDB.card(grave.card_id)
				if gd["type"] == "unit" and int(gd["cost"]) <= int(e.get("max_cost", 99)):
					return false
	return true


## Target a card needs when played: its additional sacrifice cost (the unit to sacrifice)
## or the chosen target of its effects. A unit's Ao Entrar target is picked after it enters
## (see enter_spec), so it is not part of playing it.
func card_spec(cd: Dictionary) -> String:
	if cd.get("cost_sacrifice", false):
		return "ally_unit"
	return "" if cd["type"] == "unit" else target_spec(cd["effects"])


## Target spec of a unit's Ao Entrar, or "".
func enter_spec(cd: Dictionary) -> String:
	var on_enter: Array = []
	for e in cd.get("effects", []):
		if e.get("trigger", "") == "on_enter":
			on_enter.append(e)
	return target_spec(on_enter)


## Target spec of the second pick of a unit's Ao Entrar (an on_enter effect with "pick2": true), or "".
## It is asked after the first pick; "same_target_ok" on the card lets both picks be the same target.
func enter_second_spec(cd: Dictionary) -> String:
	for e in cd.get("effects", []):
		if e.get("trigger", "") == "on_enter" and e.get("pick2", false):
			return e["target"]
	return ""


## How much "healing" or "damage" player p did since their previous turn started: last round plus the round in progress.
func _since_last_turn(p: int, kind: String) -> int:
	return int(players[p][kind + "_last_round"]) + int(players[p][kind + "_this_round"])


## Momentum cost of a card for player p, after its cost_reduction effects (no trigger: they apply
## wherever the card is, not only on the board, so they are not "Constante")
## (e.g. per: "unspent_turns" =
## per owner turn that started with UNSPENT_MOMENTUM_THRESHOLD or more unspent Momentum; "unspent_momentum" = a flat "amount" off when
## at least "threshold" plain Momentum was left over from the previous turn; "saved_momentum" = one flat reduction when
## leftover Momentum plus the existing Bateria met the threshold at turn start, counting each point once;
## "starting_momentum_surplus" = a flat "amount" off
## when the owner's turn began with at least "threshold" more Momentum than their maximum for that turn (a promise from the
## turn before, the second-player bonus, ...); "healing_since_last_turn" = a flat "amount" off
## when at least "threshold" actual Vida was recovered since the owner's previous turn started (that turn, the opponent's turn
## after it and the current turn so far), including healing effects, Roubo de Vida and Regeneração;
## "damage_since_last_turn" = the same for damage the owner dealt to the opponent's Leader).
## Never below 0, or below the effect's "min_cost".
func cost_of(p: int, cd: Dictionary, card: Card = null) -> int:
	# per-copy discounts; stacks with cost_reduction, same "min_cost" floor
	if card != null and card.zone == "exile" and (card.prepared_turn >= 0 or card.over.get("thorson_exiled_spell", false)):
		return 0
	var c := int(cd["cost"]) - (card.discount + card.turn_discount if card != null else 0)
	if card != null:
		c += card.cost_mod # permanent per-copy change (modify_cost), kept in every zone
		if card.incarnation:
			c += incarnation_cost_mod(card.rightful_owner())
	if card != null and card.zone == "exile" and card.exile_discount_turn >= 0 and card.exile_discount_turn == turn:
		c -= int(cd["cost"]) / 2
	var floor_cost := 0
	for e in cd.get("effects", []):
		if e.get("action", "") != "cost_reduction":
			continue
		var n := 0
		match e.get("per", ""):
			"unspent_turns":
				n = int(players[p]["unspent_turns"])
			"allied_plants_or_tokens":
				n = allied_plants_or_tokens(p)
			"allied_board_attack":
				for ally: Card in players[p]["board"]:
					if hp_left(ally) > 0:
						n += atk_of(ally)
			"own_graveyard_cards":
				n = players[p]["graveyard"].size() / maxi(1, int(e.get("divisor", 1)))
			"unspent_momentum":
				n = 1 if int(players[p]["unspent"]) >= int(e.get("threshold", 1)) else 0
			"filled_orbs_before_refill":
				n = int(players[p]["unspent"])
			"saved_momentum":
				n = 1 if int(players[p]["saved_momentum"]) >= int(e.get("threshold", 1)) else 0
			"starting_momentum_surplus":
				var surplus: int = int(players[p]["turn_start_momentum"]) - int(players[p]["max_momentum"])
				n = 1 if surplus >= int(e.get("threshold", 1)) else 0
			"healing_since_last_turn":
				n = 1 if _since_last_turn(p, "healing") >= int(e.get("threshold", 1)) else 0
			"damage_since_last_turn":
				n = 1 if _since_last_turn(p, "damage") >= int(e.get("threshold", 1)) else 0
		c -= n * int(e.get("amount", 1))
		floor_cost = maxi(floor_cost, int(e.get("min_cost", 0)))
	var amulet_discount := ice_spell_discount(p, cd)
	if amulet_discount > 0:
		# the amulets' own "min_cost" floor never raises a spell that was already cheaper than it
		floor_cost = maxi(floor_cost, mini(ice_spell_discount_floor(p, cd), c))
	c -= amulet_discount
	c = maxi(c, floor_cost)
	if card != null and card.zone == "hand" and card.cost_zero_turn == turn:
		c = 0
	c += opponent_cost_tax(p, cd) # a curse from the other side of the board; it is a cost, not a discount, so no floor applies
	if card != null and card.zone == "hand" and play_discount_applies(p, card):
		c = GrantPlayDiscountEffect.discounted_cost(c, players[p]["play_discount"])
	var requiem_extra := 0
	if card != null and card.zone == "graveyard":
		requiem_extra = int(cd.get("requiem_cost", int(cd["cost"]) + REQUIEM_EXTRA_COST)) - int(cd["cost"])
	return c + requiem_extra


## True when the one-card offer of grant_play_discount is live this turn and this hand card matches its filter.
func play_discount_applies(p: int, card: Card) -> bool:
	var offer: Dictionary = players[p]["play_discount"]
	if offer.is_empty() or int(offer["until_turn"]) != turn:
		return false
	return CardFilter.matches(card.card_id, offer["card_filter"])


## Sets the Bola de Neve level of player p. When the level crosses into Grande (from below
## SNOWBALL_GRANDE_AT to at or above it) every Bola de Neve card of p evolves into a Grande Bola de Neve,
## and listeners hear "snowball_grande" once (Princesa Wanessa becomes Tempesfrost even if the Grande
## level came from a card and not from a cast).
func set_snowball_level(p: int, new_level: int) -> void:
	var old_level: int = int(players[p]["snowball"])
	players[p]["snowball"] = new_level
	if old_level < SNOWBALL_GRANDE_AT and new_level >= SNOWBALL_GRANDE_AT:
		_evolve_snowball_cards(p)
		var crossing := GameEvent.new("snowball_grande", p, null)
		crossing.amount = new_level
		bus().emit(crossing)


## End of p's own turn: the Bola de Neve level goes back to the player's base level, so a combo has to happen inside a single turn.
## If it was Grande, every Grande Bola de Neve card of p turns back into a normal Bola de Neve.
func reset_snowball_level(p: int) -> void:
	var was_grande := snowball_is_grande(p)
	var base_level: int = int(players[p]["snowball_base"])
	var level_before: int = int(players[p]["snowball"])
	players[p]["snowball"] = base_level
	if was_grande:
		_devolve_snowball_cards(p)
	if level_before != base_level: # decks with no Bola de Neve never move the level, so there is nothing to announce
		emit_event({ "type": "snowball_reset", "player": p, "level": base_level })


func snowball_is_grande(p: int) -> bool:
	return int(players[p]["snowball"]) >= SNOWBALL_GRANDE_AT


## Turns every Bola de Neve card of player p (hand, deck, graveyard and the stack) into a Grande Bola de
## Neve. The card keeps its uid, its discount and its cost changes: only the card it is changes.
func _evolve_snowball_cards(p: int) -> void:
	var evolved := 0
	var evolved_uids: Array = [] # lets the UI play the transformation on the cards that are visible (the hand)
	for zone_name in ["hand", "deck", "graveyard"]:
		for c: Card in players[p][zone_name]:
			if c.card_id == SNOWBALL_CARD_ID:
				c.card_id = GRANDE_SNOWBALL_CARD_ID
				evolved += 1
				evolved_uids.append(c.uid)
	for item in stack:
		if int(item["player"]) == p and item["kind"] == "card" and item["card_id"] == SNOWBALL_CARD_ID:
			item["card_id"] = GRANDE_SNOWBALL_CARD_ID
			evolved += 1
	if evolved > 0:
		emit_event({ "type": "snowball_evolve", "player": p, "count": evolved, "uids": evolved_uids })


## The reverse of _evolve_snowball_cards: every Grande Bola de Neve card of player p goes back to being a Bola de Neve.
func _devolve_snowball_cards(p: int) -> void:
	var reverted := 0
	var reverted_uids: Array = []
	for zone_name in ["hand", "deck", "graveyard"]:
		for c: Card in players[p][zone_name]:
			if c.card_id == GRANDE_SNOWBALL_CARD_ID:
				c.card_id = SNOWBALL_CARD_ID
				reverted += 1
				reverted_uids.append(c.uid)
	for item in stack:
		if int(item["player"]) == p and item["kind"] == "card" and item["card_id"] == GRANDE_SNOWBALL_CARD_ID:
			item["card_id"] = SNOWBALL_CARD_ID
			reverted += 1
	if reverted > 0:
		emit_event({ "type": "snowball_devolve", "player": p, "count": reverted, "uids": reverted_uids })


## Momentum off the first spell of an element each turn, from the equipped "spell_discount" artifacts
## (Amuleto do Primeiro Floco) on p's units. The discounts of several amulets add up.
## 0 when there is none, it is not that element, or it was spent.
func ice_spell_discount(p: int, cd: Dictionary) -> int:
	var total := 0
	for rule in _applicable_discount_rules(p, cd):
		total += int(rule["amount"])
	return total


## The cost the amulets' discount cannot push the spell under: the highest "min_cost" among the amulets that apply.
func ice_spell_discount_floor(p: int, cd: Dictionary) -> int:
	var floor_cost := 0
	for rule in _applicable_discount_rules(p, cd):
		floor_cost = maxi(floor_cost, int(rule.get("min_cost", 0)))
	return floor_cost


func _applicable_discount_rules(p: int, cd: Dictionary) -> Array:
	var rules: Array = []
	for amulet in _applicable_discount_equipment(p, cd):
		rules.append(amulet.data()["spell_discount"])
	return rules


## The equipment whose "spell_discount" applies to this spell right now (the ones that wear down when it is cast).
func _applicable_discount_equipment(p: int, cd: Dictionary) -> Array:
	var amulets: Array = []
	if cd.get("type", "") != "spell" or players[p]["ice_spell_discount_used"]:
		return amulets
	for unit: Card in players[p]["board"]:
		for worn in unit.equipped_cards:
			var rule: Dictionary = worn.data().get("spell_discount", { })
			if not rule.is_empty() and CardDB.has_element(cd, String(rule["element"])):
				amulets.append(worn)
	return amulets


## The Reservoir is retired. The old serialized zone stays empty for consumers of earlier snapshots.
func reservoir_ready(_p: int) -> int:
	return 0

func _sync_reservoir_momentum(p: int) -> void:
	_sync_mana(p)

func _sync_mana(p: int) -> void:
	var pl: Dictionary = players[p]
	var sources: Array = pl["mana_sources"]
	var temporary := int(pl["temporary_mana"])
	pl["max_momentum"] = sources.size()
	pl["momentum_float"] = temporary
	pl["momentum"] = sources.count(true) + temporary

func mana_orb_count(p: int) -> int:
	return players[p]["mana_sources"].size()

## Natural growth in the player's next upkeep, before any card effects.
func next_turn_mana_orb_count(p: int) -> int:
	var gain := STARTING_MANA_ORBS if int(players[p]["own_turns_started"]) == 0 else 1
	return mini(MAX_MANA_ORBS, mana_orb_count(p) + gain)


## Public state, independent of both decklists, spent orbs, temporary orbs and Bateria.
func is_full_moon() -> bool:
	if players.size() < 2:
		return false
	var smallest_pool := mana_orb_count(0)
	for p in range(1, players.size()):
		smallest_pool = mini(smallest_pool, mana_orb_count(p))
	return smallest_pool > 0 and smallest_pool % 3 == 0


func _announce_full_moon(was_full: bool) -> void:
	if not was_full and is_full_moon():
		emit_event({"type": "full_moon"})


func empty_mana_orbs(p: int) -> int:
	return players[p]["mana_sources"].count(false)

## Ramp adds empty permanent orbs, never usable in the same turn without a refill effect.
func gain_empty_mana_orbs(p: int, amount: int) -> int:
	var was_full := is_full_moon()
	var sources: Array = players[p]["mana_sources"]
	var gained := clampi(amount, 0, MAX_MANA_ORBS - sources.size())
	for i in gained:
		sources.append(false)
	if gained > 0:
		_sync_mana(p)
		emit_event({"type": "momentum", "player": p})
	if gained > 0:
		_announce_full_moon(was_full)
		_queue_leader_orb_milestone(p, sources.size() - gained)
	return gained

func refill_mana_orbs(p: int, amount: int) -> int:
	var sources: Array = players[p]["mana_sources"]
	var filled := 0
	for i in sources.size():
		if filled >= amount:
			break
		if not bool(sources[i]):
			sources[i] = true
			filled += 1
	if filled > 0:
		_sync_mana(p)
		players[p]["momentum_gain_turn"] = turn
		refresh_scaling()
		emit_event({"type": "momentum", "player": p})
	return filled

## Retired Reservoir API. Old tooling can still query it, but no move is legal.
func reservoir_store_limit(_p: int) -> int:
	return 0

func grant_reservoir_stores(_p: int, _amount: int) -> void:
	pass

func reservoir_stores_used(_p: int) -> int:
	return 0

func can_store_in_reservoir(_p: int, _hand_uid: int) -> bool:
	return false

func store_in_reservoir(_p: int, _hand_uid: int) -> Array:
	return []

func move_top_deck_to_reservoir(_p: int, _amount := 1, _source_uid := 0, _enters_exhausted := false) -> int:
	return 0

func move_bottom_deck_to_reservoir(_p: int, _source_uid := 0) -> bool:
	return false

func reservoir_returnable_uids(_p: int) -> Array:
	return []

func can_return_reservoir_card(_p: int, _uid: int) -> bool:
	return false

func return_reservoir_card(_p: int, _uid: int) -> Array:
	return []

func _reservoir_card(_p: int, _uid: int) -> Card:
	return null

func untap_reservoir_cards(p: int, amount := 1) -> int:
	return refill_mana_orbs(p, amount)

func budget(p: int, fast: bool, cd := { }) -> int:
	return int(players[p]["momentum"]) + (int(players[p]["battery"]) if fast else 0) + _nature_play_budget(p, cd)


func _nature_play_budget(p: int, cd: Dictionary) -> int:
	if cd.get("type", "") == "unit" and CardDB.essences_of(cd).has("natureza"):
		return int(players[p].get("nature_mana", 0))
	return 0


## Effect gains are temporary; refills only restore spent permanent orbs.
func gain_momentum(p: int, gain: int, refresh := false) -> void:
	var pl: Dictionary = players[p]
	if refresh:
		refill_mana_orbs(p, mini(gain, maxi(0, int(pl["turn_start_momentum"]) - budget(p, false))))
		return
	if gain <= 0 or int(pl["momentum_lock_turn"]) == turn:
		return
	pl["temporary_mana"] = int(pl["temporary_mana"]) + gain
	_sync_mana(p)
	pl["momentum_gain_turn"] = turn
	refresh_scaling()
	emit_event({"type": "momentum", "player": p})

func pay_momentum(p: int, amount: int, fast: bool) -> void:
	_pay(p, amount, fast)

## Fast spells and abilities use Battery first. Other payments start with permanent orbs.
func _pay(p: int, amount: int, fast: bool, play_cd := {}, non_card_cost := 0) -> int:
	var pl: Dictionary = players[p]
	var remaining := maxi(0, amount)
	var nature_spent := mini(maxi(0, remaining - non_card_cost), _nature_play_budget(p, play_cd))
	if nature_spent > 0:
		pl["nature_mana"] -= nature_spent
		remaining -= nature_spent
	var battery_spent := 0
	if fast:
		battery_spent = mini(remaining, int(pl["battery"]))
		pl["battery"] -= battery_spent
		remaining -= battery_spent
	var sources: Array = pl["mana_sources"]
	for i in sources.size():
		if remaining <= 0:
			break
		if bool(sources[i]):
			sources[i] = false
			remaining -= 1
	pl["temporary_mana"] = maxi(0, int(pl["temporary_mana"]) - remaining)
	_sync_mana(p)
	refresh_scaling()
	return maxi(0, amount - battery_spent)

## Spends all mana orbs. The separate Battery is never included.
func drain_momentum(p: int) -> int:
	var drained := budget(p, false)
	_pay(p, drained, false)
	if drained > 0:
		emit_event({"type": "momentum", "player": p})
	return drained


static func _is_spell(cd: Dictionary) -> bool:
	return cd.get("type", "") == "spell"


## Regular spell and ability costs may use Bateria only at Rápido or Instantâneo speed.
## Equipar is a separate exception, independent of its speed.
func battery_pays(src: Dictionary) -> bool:
	return speed_of(src) != "lento"


## Same for a card being played: only spells count (units never use the Bateria, not even Saque Rápido ones).
func _battery_pays_card(cd: Dictionary) -> bool:
	return _is_spell(cd) and battery_pays(cd)


## include_unreachable: also lists the enemy units with Salvaguarda (only to explain why a target is refused).
## effects: the effect dictionaries about to be aimed at the pick. A target that cannot satisfy one of their
## "requires_markers" (Ponto Final Sem Vírgula needs 3+ Veneno) is not offered: the effect would do nothing.
func valid_targets(p: int, spec: String, self_uid: int = 0, include_unreachable := false, effects: Array = []) -> Array:
	# An opponent choosing their own sacrifice is not being targeted by the source.
	if spec == "enemy_enchantment" and _has_action(effects, "sacrifice_pledge_match"):
		return valid_targets(opponent(p), "any_enchantment", 0, false, [{"action": "sacrifice_pledge_pay"}])
	if spec in ["enemy_unit", "enemy_artifact"] and _has_action(effects, "sacrifice_pledge_match"):
		return valid_targets(opponent(p), spec.replace("enemy_", "ally_"), 0, false, [{"action": "sacrifice"}])
	var out: Array = []
	var mine: Array = players[p]["board"]
	# Salvaguarda: enemy units with it can't be picked as a target by this player
	# (effects that don't aim, like area or random ones, still reach them)
	var theirs: Array = []
	for enemy_unit: Card in players[opponent(p)]["board"]:
		if include_unreachable or not has_kw(enemy_unit, "salvaguarda"):
			theirs.append(enemy_unit)
	match spec:
		"enemy_unit":
			for c: Card in theirs:
				out.append(c.uid)
		"enemy_unit_or_leader": # an enemy unit or the enemy Leader (Cancelamento do Plano de Saúde)
			for c: Card in theirs:
				out.append(c.uid)
			out.append(LEADER_UID[opponent(p)])
		"enemy_flying_unit": # an enemy unit with Voo (Estilingueiro Teimoso)
			for c: Card in theirs:
				if c.has_kw("voo"):
					out.append(c.uid)
		"enemy_taunt_unit": # an enemy unit with Provocação (Saltador de Cerca)
			for c: Card in theirs:
				if c.has_kw("provocacao"):
					out.append(c.uid)
		"weak_enemy_unit": # an enemy unit whose current Vida is WEAK_UNIT_MAX_HP or less (Isarelis' execution)
			for c: Card in theirs:
				if c.hp_left() <= WEAK_UNIT_MAX_HP:
					out.append(c.uid)
		"ally_unit":
			for c: Card in mine:
				out.append(c.uid)
		"ally_unit_with_armor": # an ally unit with at least 1 Armadura of its own (Tremor de Contenção pays with it)
			for c: Card in mine:
				if c.armor_total() > 0:
					out.append(c.uid)
		"ally_plant_or_token": # an ally planta or ficha (Esporos de Emergência sacrifices one)
			for c: Card in mine:
				if c.data().get("token", false) or "planta" in c.data().get("tribe", []):
					out.append(c.uid)
		"other_ally_unit":
			for c: Card in mine:
				if c.uid != self_uid:
					out.append(c.uid)
		"other_ally_unit_with_armor": # another ally unit with Armadura of its own (Viktor, Rex takes it all)
			for c: Card in mine:
				if c.uid != self_uid and c.armor_total() > 0:
					out.append(c.uid)
		"ally_or_own_leader": # an ally unit or your own Leader (healing like Maré Curativa)
			for c: Card in mine:
				out.append(c.uid)
			out.append(LEADER_UID[p])
		"any_leader": # either Leader, own or enemy (Mirela Vance)
			out.append(LEADER_UID[p])
			out.append(LEADER_UID[opponent(p)])
		"ally_fragment_bearer": # an ally unit that can take one more Fragmento (Partir-se)
			for c: Card in mine:
				if can_receive_fragment(c):
					out.append(c.uid)
		"any_unit":
			for c: Card in mine + theirs:
				out.append(c.uid)
		# truly any target: every unit on both sides and both Leaders, own ones included ("inimigo" in the text uses an enemy_*
		# spec)
		"any":
			for c: Card in mine + theirs:
				out.append(c.uid)
			out.append(LEADER_UID[p])
			out.append(LEADER_UID[opponent(p)])
		"enemy_artifact":
			for c: Card in players[opponent(p)]["relics"] + _unit_artifacts_on_board(opponent(p)):
				out.append(c.uid)
			for bearer: Card in players[opponent(p)]["board"]:
				for worn: Card in bearer.equipped_cards:
					out.append(worn.uid)
		"ally_artifact":
			for c: Card in players[p]["relics"]:
				out.append(c.uid)
			var sacrifices_artifact := _has_action(effects, "sacrifice") or _has_action(effects, "sacrifice_pledge_pay")
			if sacrifices_artifact:
				for c: Card in _unit_artifacts_on_board(p):
					out.append(c.uid)
			if sacrifices_artifact or _has_action(effects, "rebuild_artifact"):
				for player in players:
					for bearer: Card in player["board"]:
						for worn: Card in bearer.equipped_cards:
							if worn.owner == p and CardDB.is_artifact(worn.data()):
								out.append(worn.uid)
		"any_artifact": # a free-standing artifact on either side, or a unit that is also an artifact
			var artifacts: Array = players[p]["relics"] + players[opponent(p)]["relics"]
			artifacts += _unit_artifacts_on_board(p) + _unit_artifacts_on_board(opponent(p))
			for c: Card in artifacts:
				out.append(c.uid)
		"any_artifact_or_enchantment":
			for seat in [p, opponent(p)]:
				for permanent: Card in players[seat]["relics"] + players[seat]["enchantments"]:
					out.append(permanent.uid)
				for unit: Card in players[seat]["board"]:
					if CardDB.is_unit_artifact(unit.data()) and (seat == p or unit in theirs):
						out.append(unit.uid)
					for worn: Card in unit.equipped_cards:
						if CardDB.is_artifact(worn.data()):
							out.append(worn.uid)
		"enemy_enchantment", "any_enchantment":
			var seats := [opponent(p), p] if spec == "any_enchantment" else [opponent(p)]
			if _has_action(effects, "sacrifice_pledge_pay"):
				seats = [p]
			for seat in seats:
				for enchantment: Card in players[seat]["enchantments"]:
					var eligible := true
					for effect: Dictionary in effects:
						if effect.get("target", "") == spec and CardDB.has_essence(enchantment.data(), String(effect.get("exclude_domain", ""))):
							eligible = false
							break
					if eligible:
						out.append(enchantment.uid)
		"enemy_stack":
			var targeted_trigger_exception := effects.any(func(e): return e.get("include_targeted_triggers", false))
			for it in stack:
				if it["player"] != p and not stack_system().is_uncounterable(it, targeted_trigger_exception):
					out.append(it["sid"])
			# a counter's own filters (max_cost, only_if_ability...) also bind an Ao Ativar that counters, not only a spell
			# (a kicker price, if any, is checked against the budget by card_targets)
			if _has_action(effects, "counter") or _has_action(effects, "counter_unless_pay"):
				out = out.filter(
					func(stack_id: int) -> bool:
						return counter_extra({ "effects": effects }, stack_id) >= 0,
				)
	if not effects.is_empty():
		out = out.filter(
			func(target_uid: int) -> bool:
				return (
					meets_marker_requirement(target_uid, spec, effects) and meets_subtype_requirement(target_uid, spec, effects)
					and meets_unit_requirement(target_uid, spec, effects, self_uid)
				),
		)
	return out


## Choice options carry ordinary effect lists; the current trigger and its continuation wait for the answer.
func begin_effect_choice(context: EffectContext, effect: Dictionary) -> void:
	if phase not in ["main", "combat"]:
		push_error("choose_effect requires a resolving effect in main or combat")
		return
	pending_effect_choice = {
		"player": context.controller,
		"uid": context.self_uid,
		"card_id": context.source_id(),
		"opposed": context.chosen_target if effect.get("exclude_previous_choice", false) else context.other_uid,
		"return_phase": phase,
		"options": effect.get("options", []).duplicate(true),
	}
	# "chooser": "opponent" = the controller's opponent answers; targets and effects stay the controller's
	if String(effect.get("chooser", "")) == "opponent":
		pending_effect_choice["chooser"] = opponent(context.controller)
	if pending_effect_choice["options"].is_empty():
		push_error("choose_effect requires at least one option")
		pending_effect_choice.clear()
		return
	var available := false
	for index in pending_effect_choice["options"].size():
		if effect.get("skip_if_only_pass", false) and pending_effect_choice["options"][index].get("skip", false):
			continue
		if effect_choice_available(index):
			available = true
			break
	if not available:
		pending_effect_choice.clear()
		return
	_effect_choice_context = context
	_effect_choice_spell_resolving = _spell_resolving
	phase = "effect_choice"
	emit_event(
		{
			"type": "effect_choice",
			"player": context.controller,
			"chooser": decider(),
			"uid": context.self_uid,
			"card_id": context.source_id(),
		}
	)


func effect_choice_targets(index: int) -> Array:
	var options: Array = pending_effect_choice.get("options", [])
	if index < 0 or index >= options.size():
		return []
	var option: Dictionary = options[index]
	if option.has("thorson_spell"):
		return _thorson_choice_targets(int(pending_effect_choice["player"]), option)
	return ChoiceOptions.targets(
		self,
		int(pending_effect_choice["player"]),
		int(pending_effect_choice["uid"]),
		int(pending_effect_choice["opposed"]),
		option,
	)


func effect_choice_available(index: int) -> bool:
	var options: Array = pending_effect_choice.get("options", [])
	if index < 0 or index >= options.size():
		return false
	var option: Dictionary = options[index]
	if option.has("thorson_spell") and target_spec(option["effects"]) != "":
		return not effect_choice_targets(index).is_empty()
	return ChoiceOptions.available(
		self,
		int(pending_effect_choice["player"]),
		int(pending_effect_choice["uid"]),
		int(pending_effect_choice["opposed"]),
		option,
	)


func choose_effect_option(p: int, index: int, target: int = 0) -> Array:
	if phase != "effect_choice" or p != decider() or not effect_choice_available(index):
		return []
	var option: Dictionary = pending_effect_choice["options"][index]
	var effects: Array = option.get("effects", [])
	var spec := target_spec(effects)
	if (spec != "" and not effect_choice_targets(index).has(target)) or (spec == "" and target != 0):
		return []
	if pending_effect_choice.get("sofi_forecast", false):
		return _choose_opening_forecast(p, index)
	var parent_context := _effect_choice_context
	var context := parent_context.for_choice_effects(target if spec != "" else parent_context.chosen_target)
	var uid := int(pending_effect_choice["uid"])
	var card_id := String(pending_effect_choice["card_id"])
	var return_phase := String(pending_effect_choice["return_phase"])
	var spell_resolving := _effect_choice_spell_resolving
	pending_effect_choice.clear()
	_effect_choice_context = null
	phase = return_phase
	# "hit_fx" on an option is cosmetic: the style its effects fly out of the card with (see FxShots)
	emit_event(
		{
			"type": "effect_choice_chosen",
			"player": p,
			"uid": uid,
			"card_id": card_id,
			"option": index,
			"target": target,
			"hit_fx": String(option.get("hit_fx", "")),
		}
	)
	_spell_resolving = spell_resolving
	_effect_choice_continuations.push_front({ "parent_context": parent_context, "child_context": context })
	_run_effects(context, effects, true)
	_continue_effect_choices()
	_spell_resolving = false
	if phase in ["effect_choice", "search"]:
		return flush_events()
	stack_system().resume_choice_resolution()
	check_state()
	if phase in ["effect_choice", "search"]:
		return flush_events()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## The units on a player's board that also count as an artifact (Relojoeiro Pino-14, Matusalém).
func _unit_artifacts_on_board(p: int) -> Array:
	return players[p]["board"].filter(
		func(unit: Card) -> bool:
			return CardDB.is_unit_artifact(unit.data()),
	)


## False when an effect aimed with `spec` only works on units of some kind and this target is not one:
## "requires_exhausted" (only a tapped unit, like "ready"), "not_rarity" (never these rarities, like champions) or
## "unit_filter" (a CardFilter on the printed card, e.g. {"max_cost": 3}: Rajada de Quintal only aims at cheap units).
## Effects aimed at another spec, or without these parameters, ignore this check.
func meets_unit_requirement(target_uid: int, spec: String, effects: Array, self_uid: int = 0) -> bool:
	var unit := find_unit(target_uid)
	for effect in effects:
		if effect.get("target", "") != spec:
			continue
		if effect.get("action", "") == "prior_transfer_shield" and not combat_system().can_transfer_prior_shield(find_unit(self_uid), unit):
			return false
		if effect.get("requires_shield", false) and (unit == null or not unit.shield or hp_left(unit) <= 0):
			return false
		var unit_state := String(effect.get("unit_state", ""))
		if not unit_state.is_empty() and (unit == null or not GroupTarget.unit_has_state(self, unit, unit_state, self_uid)):
			return false
		if effect.get("requires_wounded", false) and (unit == null or unit.damage <= 0 or hp_left(unit) <= 0):
			return false
		if effect.get("requires_attacking", false) and (unit == null or not combat_system().declared_attackers.has(target_uid)):
			return false
		if effect.has("max_current_hp") and (unit == null or hp_left(unit) > int(effect["max_current_hp"])):
			return false
		if effect.get("requires_exhausted", false) and (unit == null or not unit.exhausted):
			return false
		# "take_control" only aims at enemy units, so the thief is the opponent of the target's owner;
		# with "swap_with_self" the unit that carries the ability must also be able to go across (and no free slot is needed)
		if effect.get("action", "") == "take_control" and unit != null:
			var swapping: bool = effect.get("swap_with_self", false)
			if not ControlEffect.can_take(self, opponent(unit.owner), unit, find_unit(self_uid) if swapping else null):
				return false
			if swapping and not ControlEffect.can_be_swapped_out(find_unit(self_uid)):
				return false
		if effect.get("action", "") == "add_fragment" and unit != null and unit.fragments >= MAX_FRAGMENTS_PER_UNIT:
			return false
		if unit != null and CardDB.rarity_in(String(CardDB.card(unit.card_id).get("rarity", "")), effect.get("not_rarity", [])):
			return false
		var unit_filter: Dictionary = effect.get("unit_filter", { })
		if unit != null and not unit_filter.is_empty() and not CardFilter.matches_instance(unit, unit_filter):
			return false
	return true


## False when an effect aimed with `spec` only works on artifacts of one subtype ("subtype": "local" on
## "destroy_artifact" = "destroy a Local") and this target is an artifact of another subtype.
## "no_subtypes": true is the opposite: only an artifact without any subtype (a pure artifact, neither Equipamento
## nor Local) is a valid target (Grã-Montadora Nina).
## Effects aimed at another spec, or without these parameters, ignore this check.
func meets_subtype_requirement(target_uid: int, spec: String, effects: Array) -> bool:
	for effect in effects:
		if effect.get("target", "") != spec:
			continue
		var wanted_subtype := String(effect.get("subtype", ""))
		if wanted_subtype != "":
			var artifact := find_equip_artifact(target_uid)
			if artifact == null or not artifact.data().get("subtypes", []).has(wanted_subtype):
				return false
		if effect.get("no_subtypes", false):
			var plain_artifact := find_relic(target_uid)
			if plain_artifact == null or not (plain_artifact.data().get("subtypes", []) as Array).is_empty():
				return false
	return true


## False when an effect aimed with `spec` only works on a target holding enough markers ("requires_markers":
## the banish of Ponto Final Sem Vírgula, the execution of Viprax) and this target does not have them.
## A Leader target uid is negative. Effects aimed at another spec are not about this pick and are ignored.
func meets_marker_requirement(target_uid: int, spec: String, effects: Array) -> bool:
	for effect in effects:
		var requirement: Dictionary = effect.get("requires_markers", { })
		if requirement.is_empty() or effect.get("target", "") != spec:
			continue
		var dot_id := String(requirement.get("dot", ""))
		var needed := int(requirement.get("amount", 0))
		var held := 0
		if target_uid < 0:
			held = leader_dot_markers(LEADER_UID.find(target_uid), dot_id)
		else:
			var unit := find_unit(target_uid)
			held = int(unit.dot_markers.get(dot_id, 0)) if unit != null else 0
		if held < needed:
			return false
	return true


## True when the only thing stopping an aimed effect is Salvaguarda: there would be a target without it.
## The screen keeps such an action enabled and explains the refusal when the player aims at the unit.
func targets_blocked_by_reach(p: int, spec: String, self_uid: int = 0) -> bool:
	return (
		spec != "" and spec != "enemy_stack" and valid_targets(p, spec, self_uid).is_empty()
		and not valid_targets(p, spec, self_uid, true).is_empty()
	)


## Targets a card from hand can be played on right now (counters filter by reach and Momentum).
func card_targets(p: int, cd: Dictionary, inst: Card = null) -> Array:
	var spec := card_spec(cd)
	var out := valid_targets(p, spec, 0, false, cd.get("effects", []))
	if cd.get("cost_sacrifice", false) and not has_free_slot(p) and not cd.get("token", false) and (inst == null or not inst.is_token()):
		out = out.filter(func(uid: int) -> bool: return normal_removal_frees_slot(p, find_unit(uid)))
	if spec != "enemy_stack":
		return affordable_aims(p, out, cost_of(p, cd, inst), _battery_pays_card(cd))
	var ok: Array = []
	for sid in out:
		var x := counter_extra(cd, sid)
		if x >= 0 and cost_of(p, cd, inst) + x <= budget(p, _battery_pays_card(cd), cd):
			ok.append(sid)
	return ok


## Speed of a card or leader ability: "lento" (default), "rapido" or "instantaneo".
func speed_of(src: Dictionary) -> String:
	if src.has("speed"):
		return String(src["speed"])
	if (src.get("keywords", []) as Array).has("saque_rapido"):
		return "rapido"
	return "lento"


## Lento: own Main Phase with an empty stack. Rápido: also the pre-combat window (both players)
## and the summon response window. Instantâneo: also as a response to anything on the stack, and in the attacks
## window with an empty stack: for the attacker between two attacks, and for the defender while they hold
## priority to react to a declared attack. Only the priority holder passes the first check above.
func can_cast_speed(p: int, speed: String) -> bool:
	if phase not in ["main", "combat"] or p != priority:
		return false
	if not stack.is_empty():
		return speed == "instantaneo"
	if phase == "combat" and window in ["attacks", "blockers", "damage_assignment"]:
		return false # these are turn-based decisions, not priority windows
	if speed == "instantaneo":
		return true
	if phase == "combat" and window in ["attackers_response", "blockers_response", "end_combat"]:
		return speed == "rapido"
	if phase == "main":
		if summon_window:
			return speed != "lento"
		if step in ["upkeep", "draw"]:
			return false
		if speed == "rapido" and p != active:
			return true
		return p == active and step in ["main1", "main2"]
	if window == "pre_combat":
		return speed == "rapido" # both players may use Rápido before attacks
	if speed == "rapido" and p != active:
		return true
	return false


## Units, the Encarnação and ending the turn: own Main Phase, empty stack.
func _sorcery_time(p: int) -> bool:
	return _main_phase_idle(p)


## Own Main Phase, empty stack, nothing pending.
func _main_phase_idle(p: int) -> bool:
	return phase == "main" and step in ["main1", "main2"] and p == active and priority == p and stack.is_empty() and not summon_window


## True when p still has a legal attack this turn (so "IR PARA O COMBATE" is worth offering).
func can_go_to_combat(p: int) -> bool:
	return _sorcery_time(p) and step == "main1" and not players[p]["attacked"]


## Ends the first Main Phase and opens the pre-combat window (attacker first, then defender).
func go_to_combat(p: int) -> Array:
	if not can_go_to_combat(p):
		return []
	pending_combat = true
	return pass_priority(p)


## One attack during the "attacks" window: `attacker_uid` taps and hits `target_uid`
## (the enemy Leader's negative uid, or an enemy unit it can challenge). Resolves at once.
func attack_unit(p: int, attacker_uid: int, target_uid: int) -> Array:
	return combat_system().attack(p, attacker_uid, target_uid)


## "ENCERRAR COMBATE": the attacker stops attacking and goes to the second Main Phase.
func end_combat(p: int) -> Array:
	if not combat_system().in_attacks_window(p):
		return []
	if not forced_attackers(p).is_empty():
		return [] # a unit that must attack can't skip the attack
	combat_system().end_combat()
	stack_system().settle()
	return flush_events()


## Leaves combat without attacking: no more attacks this turn (second Main Phase).
## Works from the Main Phase (skipping combat entirely) or from the attacks window.
func skip_combat(p: int) -> Array:
	if combat_system().in_attacks_window(p):
		return end_combat(p)
	if not _main_phase_idle(p) or step != "main1" or players[p]["attacked"]:
		return []
	players[p]["attacked"] = true
	_advance_turn_step("main2")
	emit_event({ "type": "combat_skipped", "player": p })
	return flush_events()


## Súbito (cards.json unit field "subito": its Súbito cost, e.g. 5 = "Súbito (5)"): outside your own
## idle Main Phase, the unit can still be summoned in any window where a Rápido spell could be cast,
## by paying its Súbito cost. That summon is an ability, not a play: it goes on the stack (Rápido),
## so the opponent can respond to it and counter it. In your own idle Main Phase it is played normally.
func is_subito_play(p: int, cd: Dictionary) -> bool:
	return cd.get("type", "") == "unit" and cd.has("subito") and not _sorcery_time(p) and can_cast_speed(p, "rapido")


## The Súbito cost for this copy: the normal cost (with its discounts) plus the Súbito premium.
## A card with "subito_fixed": true always costs exactly its "subito" value (no discounts, no premium).
func subito_cost(p: int, cd: Dictionary, card: Card = null) -> int:
	if cd.get("subito_fixed", false):
		return int(cd["subito"])
	var premium := int(cd["subito"]) - int(cd["cost"])
	return cost_of(p, cd, card) + premium


## allow_unreachable: true for the screen (see targets_blocked_by_reach); the AI and the actions stay strict.
func can_play(p: int, hand_uid: int, allow_unreachable := false) -> bool:
	var inst := _castable_card(p, hand_uid)
	if inst == null:
		return false
	var cd := CardDB.card(inst.card_id)
	if cd.get("type", "") == "provision":
		return inst.zone == "hand" and not provision_options(p, hand_uid).is_empty()
	if inst.zone == "exile" and inst.prepared_turn >= 0 and not _sorcery_time(p):
		return false # prepared cards are always cast at sorcery timing
	if is_play_restricted(p, cd) or not play_condition_met(p, cd):
		return false
	if is_subito_play(p, cd):
		# Súbito is a Rápido play, so the Bateria counts
		return inst.zone == "hand" and (inst.is_token() or has_slot_or_banish(p)) and not cd.get("cost_sacrifice", false) \
				and subito_cost(p, cd, inst) <= budget(p, true, cd)
	if cost_of(p, cd, inst) > budget(p, _battery_pays_card(cd), cd):
		return false
	if cd["type"] == "unit":
		if not _sorcery_time(p):
			return false
		if cd.get("cost_sacrifice", false):
			return not survival_ward_active(p) and players[p]["board"].any(func(ally: Card) -> bool: return inst.is_token() or has_free_slot(p) or normal_removal_frees_slot(p, ally))
		return inst.is_token() or has_slot_or_banish(p) # on a full field the player banishes one of their permanents
	if CardDB.is_relic(cd):
		return can_cast_speed(p, speed_of(cd)) # artifacts never use a creature slot
	if not can_cast_speed(p, speed_of(cd)):
		return false
	if cd.has("extra_cost"):
		if cd["extra_cost"].get("kind") == "sacrifice" and survival_ward_active(p):
			return false
		if valid_targets(p, String(cd["extra_cost"]["target"])).is_empty():
			return false # nobody can pay the extra cost (no ally to sacrifice, none with Armadura...)
	var spec := target_spec(cd["effects"])
	return spec == "" or not card_targets(p, cd, inst).is_empty() or (allow_unreachable and targets_blocked_by_reach(p, spec))


## Starts a play restriction on p (see PlayRestriction for the rule format). It lasts `turns` turns
## counting the current one (`turn` goes up at every player's turn start, so no cleanup is needed).
func add_play_restriction(p: int, rule: Dictionary) -> void:
	var still_active: Array = []
	for existing in players[p]["play_restrictions"]:
		if int(existing["until_turn"]) >= turn:
			still_active.append(existing) # drop the ones that already ended
	still_active.append({ "rule": rule, "until_turn": turn + int(rule.get("turns", 1)) - 1 })
	players[p]["play_restrictions"] = still_active


## Bans p's units from attacking in one turn: "this_turn" or "next_own_turn" (the next turn in
## which p is the active player; `turn` goes up at every player's turn start).
func add_attack_ban(p: int, window: String) -> void:
	var banned_turn := turn
	if window == "next_own_turn":
		banned_turn = turn + (2 if active == p else 1)
	var still_ahead: Array = []
	for existing_turn: int in players[p]["attack_ban_turns"]:
		if existing_turn >= turn:
			still_ahead.append(existing_turn)
	still_ahead.append(banned_turn)
	players[p]["attack_ban_turns"] = still_ahead


func is_attack_banned(p: int) -> bool:
	return players[p]["attack_ban_turns"].has(turn)


## True when an active restriction of p bars this card (its data `cd`). It covers every way of
## playing a card: hand, Réquiem from the graveyard, Súbito and the Encarnação.
func is_play_restricted(p: int, cd: Dictionary) -> bool:
	for restriction in players[p]["play_restrictions"]:
		if int(restriction["until_turn"]) >= turn and PlayRestriction.blocks(restriction["rule"], cd):
			return true
	return false


## True when the card's innate "play_condition" (if it has one) holds right now for p. Today it is a
## {"compare": {...}} spec (or {"all": [...]} of them) checked like any other compare condition, before the card
## is on the board (Magni: only playable while the opponent has 3+ units and more than p).
func play_condition_met(p: int, cd: Dictionary) -> bool:
	if bool(cd.get("requires_empty_previous_own_turn", false)) and bool(players[p].get("played_during_previous_own_turn", false)):
		return false
	var condition: Dictionary = cd.get("play_condition", { })
	if condition.is_empty():
		return true
	for spec: Dictionary in CompareCondition.play_condition_specs(condition):
		if not CompareCondition.new(spec).check_players(self, p):
			return false
	return true


func can_cast_incarnation(p: int) -> bool:
	if is_play_restricted(p, CardDB.card(players[p]["incarnation"]["card_id"])):
		return false
	return (
		_sorcery_time(p) and players[p]["incarnation"]["in_zone"] \
				and incarnation_cost(p) <= budget(p, false, CardDB.card(players[p]["incarnation"]["card_id"]))
		and has_slot_or_banish(p)
	)


## True when playing this card takes a field slot, so a full field makes the player banish a permanent
## first. A unit paid by sacrifice frees its own slot, and a plain spell never takes one.
func takes_field_slot(cd: Dictionary, as_subito := false) -> bool:
	if cd.get("token", false):
		return false
	if as_subito:
		return true
	if cd["type"] == "unit":
		return not cd.get("cost_sacrifice", false)
	return false


## The extra cost of putting a permanent on a full field: banishes `banish_uid` from p's field.
## Returns the board slot to use, moved one to the left when the banished unit stood before it.
func _banish_for_room(p: int, banish_uid: int, slot: int) -> int:
	var banished_unit := find_unit(banish_uid)
	if banished_unit != null:
		var banished_index: int = normal_board(p).find(banished_unit)
		if banished_index < slot:
			slot -= 1 # the slot was picked with the banished unit still on the board
		banish_unit(banished_unit)
	return slot


func can_use_ability(p: int, allow_unreachable := false) -> bool:
	if players[p]["leader_id"] == CardDB.LEADERLESS_ID:
		return false
	var ab: Dictionary = CardDB.leader(players[p]["leader_id"])["ability"]
	if ab.get("passive", false):
		return false # passives fire on their own trigger
	if not can_cast_speed(p, speed_of(ab)) or int(ab["cost"]) > budget(p, battery_pays(ab)):
		return false
	if (ab.get("once_per_turn", false) or ab.get("once_per_cycle", false)) and players[p]["ability_used"]:
		return false
	if ab.get("blocked_after_debt", false) and players[p].get("paid_debt_this_turn", false):
		return false # the loan was just repaid this turn: no borrowing again right away
	if ability_life_cost(p, ab) >= int(players[p]["leader_hp"]):
		return false # a Leader never pays an ability with their last Vida
	if graveyard_cost_cards(p, ab).size() < ability_graveyard_cost_amount(ab):
		return false # not enough cards of the required kind in the graveyard to banish
	if ab.has("extra_cost") and leader_ability_cost_payers(p).is_empty():
		return false
	for effect in EffectRegistry.parse_list(ab["effects"]):
		if effect is PutArtifactEffect and not effect.can_put(self, p):
			return false # the artifact is already out (or there is no free slot): the ability would do nothing
		if effect is GrantPlayDiscountEffect and not _has_playable_with_discount(p, effect):
			return false # no card in hand could use the offer, so paying for it would be a waste
	var spec := target_spec(ab["effects"])
	return (
		spec == "" or not affordable_aims(p, valid_targets(p, spec, 0, false, ab["effects"]), int(ab["cost"]), battery_pays(ab)).is_empty()
		or (allow_unreachable and targets_blocked_by_reach(p, spec))
	)


## Eligible payment pieces for a Leader ability, never targets of its effect.
func leader_ability_cost_payers(p: int) -> Array:
	var ab: Dictionary = CardDB.leader(players[p]["leader_id"]).get("ability", {})
	var cost: Dictionary = ab.get("extra_cost", {})
	if cost.get("kind", "") != "sacrifice" or survival_ward_active(p):
		return []
	return valid_targets(p, String(cost.get("target", "")))


## The Vida a Leader ability costs p on top of its Momentum: {"life_cost": {"start": S, "increase_per_own_turn": K}}
## = S on p's first turn, then K more with every further turn of p's own (Sengoku, Peso dos Séculos: cheap early,
## ruinous late). The opponent's turns never count. 0 when the ability has no life_cost.
func ability_life_cost(p: int, ab: Dictionary) -> int:
	var life_cost: Dictionary = ab.get("life_cost", { })
	if life_cost.is_empty():
		return 0
	var later_own_turns := maxi(int(players[p]["own_turns_started"]) - 1, 0)
	return int(life_cost.get("start", 0)) + int(life_cost.get("increase_per_own_turn", 0)) * later_own_turns


## How many cards a Leader ability banishes from its owner's graveyard as a cost:
## {"graveyard_cost": {"kind": "spell", "amount": 2}}. 0 when the ability has no graveyard_cost.
func ability_graveyard_cost_amount(ab: Dictionary) -> int:
	return int((ab.get("graveyard_cost", { }) as Dictionary).get("amount", 0))


## The cards of p's graveyard that can pay the ability's graveyard_cost, OLDEST FIRST (the order they are banished in).
## "kind" is a card type ("spell", "unit", "artifact"). Empty when the ability has no graveyard_cost.
func graveyard_cost_cards(p: int, ab: Dictionary) -> Array:
	var graveyard_cost: Dictionary = ab.get("graveyard_cost", { })
	var payers: Array = []
	if graveyard_cost.is_empty():
		return payers
	for c: Card in players[p]["graveyard"]:
		if CardDB.card(c.card_id).get("type", "") == String(graveyard_cost.get("kind", "")):
			payers.append(c)
	return payers


## Resolve every UID before paying anything. Selection is public, but only the controller's
## eligible graveyard cards can pay; identical printed cards still have distinct UIDs.
func selected_graveyard_cost_cards(p: int, ab: Dictionary, uids: Array) -> Array[Card]:
	var chosen: Array[Card] = []
	if uids.size() != ability_graveyard_cost_amount(ab):
		return chosen
	if uids.is_empty():
		return chosen
	var eligible := {}
	for card: Card in graveyard_cost_cards(p, ab):
		eligible[card.uid] = card
	for raw_uid in uids:
		if not (raw_uid is int or (raw_uid is float and is_finite(raw_uid) and raw_uid == floorf(raw_uid))):
			return []
		if not eligible.has(int(raw_uid)):
			return []
		chosen.append(eligible[int(raw_uid)])
		eligible.erase(int(raw_uid))
	return chosen


func _pay_graveyard_cost(p: int, payers: Array[Card]) -> void:
	for c: Card in payers:
		players[p]["graveyard"].erase(c)
		players[p]["banished"].append(c)
		_move(c, "banished")
		emit_event({ "type": "banish", "uid": c.uid, "player": p, "card_id": c.card_id })


## True when some card in p's hand could be played right now if the offer of `effect` (grant_play_discount) were
## live: it matches the filter and p can afford and place it. The offer is only borrowed for the check.
func _has_playable_with_discount(p: int, effect: GrantPlayDiscountEffect) -> bool:
	var previous_offer: Dictionary = players[p]["play_discount"]
	players[p]["play_discount"] = effect.offer(turn)
	var found := false
	for card: Card in players[p]["hand"]:
		if play_discount_applies(p, card) and can_play(p, card.uid):
			found = true
			break
	players[p]["play_discount"] = previous_offer
	return found


## Ao Ativar on a unit or free-standing artifact (`activated`: cost, speed, effects, once_per_turn, exhaust):
## paid like an ability (the Bateria counts). Ordinary activations use the stack.
## "once_per_cycle" recharges on the controller’s next own turn; "once_per_turn" recharges each turn.
## "exhaust" is unit-only: the unit must be ready and
## cannot pay that cost while summoning sick unless it has Rompante.
func can_activate(p: int, uid: int, allow_unreachable := false) -> bool:
	var c := _activatable_card(uid)
	if c == null or c.owner != p:
		return false
	var is_unit := find_unit(uid) != null
	if not is_unit and equip_pending(uid):
		return false # mid-Equipar on the stack: the artifact is already becoming equipment, it cannot also be activated
	var ab: Dictionary = card_of(c).get("activated", { })
	if ab.is_empty() or not can_cast_speed(p, speed_of(ab)) or int(ab["cost"]) > budget(p, battery_pays(ab)):
		return false
	var unit_life_cost := int(ab.get("unit_life_cost", 0))
	if unit_life_cost > 0 and (not is_unit or hp_left(c) <= unit_life_cost):
		return false
	if ab.get("exhaust", false) and is_unit:
		if c.exhausted or has_kw(c, "inerte") or (c.sick and not has_kw(c, "rompante")):
			return false
	if ab.get("once_per_cycle", false) and c.activated_turn >= 0:
		return false
	if ab.get("once_per_turn", false) and c.activated_turn == turn:
		return false
	if ab.get("once_per_zone", false) and c.activated_zone_used:
		return false
	if _has_action(ab["effects"], "arm_survival_ward") and survival_ward_active(p):
		return false # one team ward at a time
	if _has_action(ab["effects"], "arm_death_ward") and c.death_ward_armed:
		return false # rearming an already active death shield would only waste Momentum
	if _has_action(ab["effects"], "any_grave_banish") and players[p]["graveyard"].is_empty() and players[opponent(p)]["graveyard"].is_empty():
		return false
	if _has_action(ab["effects"], "revive_pick") and (not has_free_slot(p) or revive_options(p).is_empty()):
		return false # nothing to bring back, or no slot for it
	for effect: Dictionary in ab["effects"]:
		if effect.get("action", "") == "grave_copy_to_hand" and _grave_copy_options(opponent(p) if effect.get("enemy_graveyard", false) else p, effect).is_empty():
			return false # no matching card to copy from the graveyard
	for fusion in ab["effects"]:
		if fusion.get("action", "") == "fuse" and EffectRegistry.parse(fusion).available_parts(self, p) == 0:
			return false # not enough units to fuse
	if ab.has("extra_cost") and extra_cost_payers(p, uid).is_empty():
		return false # nothing to discard or sacrifice
	if ab.has("sacrifice_artifacts"):
		var sacrifice: Dictionary = ab["sacrifice_artifacts"]
		if loose_artifacts_named(p, String(sacrifice["card"])).size() < int(sacrifice["amount"]):
			return false
	if ab.has("destroy_cost_over_payer"):
		return true # the eligible payer check above also required an affordable, legal target
	var spec := target_spec(ab["effects"])
	return (
		spec == "" or not affordable_aims(p, valid_targets(p, spec, uid, false, ab["effects"]), int(ab["cost"]), battery_pays(ab)).is_empty()
		or (allow_unreachable and targets_blocked_by_reach(p, spec, uid))
	)


## What a "pay_one_of" option says when the card does not write its own title/detail/reason, per `pick`.
const ACTIVATION_COST_TEXTS := {
	"hand_card": {
		"title": "Descartar uma carta",
		"detail": "Escolha uma carta da sua mão para ir ao cemitério.",
		"reason": "sua mão está vazia.",
	},
	"other_ally_unit": {
		"title": "Sacrificar uma criatura",
		"detail": "Escolha no campo outra criatura aliada para sacrificar.",
		"reason": "não há outra criatura aliada para sacrificar.",
	},
	"other_ally_unit_with_armor": {
		"title": "Tomar a Armadura de uma criatura",
		"detail": "Escolha no campo outra criatura aliada: ela perde toda a sua Armadura.",
		"reason": "nenhuma outra criatura aliada tem Armadura.",
	},
}


## Options of a "pay_one_of" cost paid before an Ao Ativar goes on the stack (the player pays exactly ONE of them; a card
## may list a single option). They are evaluated by the same choice rules as effect options, but stay cancelable.
## Missing title/detail/reason come from ACTIVATION_COST_TEXTS.
func activation_cost_options(uid: int) -> Array:
	var c := _activatable_card(uid)
	if c == null:
		return []
	var options: Array = []
	for written: Dictionary in card_of(c).get("activated", { }).get("extra_cost", { }).get("options", []):
		options.append(ACTIVATION_COST_TEXTS.get(written.get("pick", ""), { }).merged(written, true))
	return options


func activation_cost_option_targets(p: int, uid: int, index: int) -> Array:
	var options := activation_cost_options(uid)
	if index < 0 or index >= options.size():
		return []
	var option: Dictionary = options[index]
	if survival_ward_active(p) and option.get("pick") in ["ally_unit", "other_ally_unit"]:
		return [] # paid unit sacrifices must actually remove the unit
	var targets := ChoiceOptions.targets(self, p, uid, 0, option)
	var ability: Dictionary = card_of(_activatable_card(uid)).get("activated", {})
	if ability.has("destroy_cost_over_payer"):
		return targets.filter(func(payer: int) -> bool: return not activation_targets_for_payer(p, uid, payer).is_empty())
	return targets


## Target choices for the second half of a sacrifice-to-destroy activation.
## Filter by the sacrifice's printed cost and by payable Repulsão before taking any payment.
func activation_targets_for_payer(p: int, uid: int, payer_uid: int) -> Array:
	var source := _activatable_card(uid)
	if source == null:
		return []
	var ability: Dictionary = card_of(source).get("activated", {})
	var effects: Array = ability.get("effects", [])
	var targets := valid_targets(p, target_spec(effects), uid, false, effects)
	if not ability.has("destroy_cost_over_payer"):
		return targets
	var payer := find_unit(payer_uid)
	if payer == null or payer.owner != p or payer.uid == uid or hp_left(payer) <= 0:
		return []
	var ceiling := int(payer.data()["cost"]) + int(ability["destroy_cost_over_payer"])
	var eligible := targets.filter(func(target: int) -> bool:
		var enemy := find_unit(target)
		return enemy != null and hp_left(enemy) > 0 and int(enemy.data()["cost"]) <= ceiling
	)
	return affordable_aims(p, eligible, int(ability["cost"]), battery_pays(ability))


func activation_cost_option_available(p: int, uid: int, index: int) -> bool:
	var options := activation_cost_options(uid)
	if index < 0 or index >= options.size():
		return false
	var option: Dictionary = options[index]
	if survival_ward_active(p) and option.get("pick") in ["ally_unit", "other_ally_unit"]:
		return false
	var ability: Dictionary = card_of(_activatable_card(uid)).get("activated", {})
	if ability.has("destroy_cost_over_payer"):
		return not activation_cost_option_targets(p, uid, index).is_empty()
	return ChoiceOptions.available(self, p, uid, 0, option)


## All valid payers for the alternative cost; activate() validates again before paying.
func extra_cost_payers(p: int, uid: int) -> Array:
	var c := _activatable_card(uid)
	if c == null:
		return []
	var ab: Dictionary = card_of(c).get("activated", { })
	if ab.get("extra_cost", { }).get("kind", "") != "pay_one_of":
		return []
	var payers: Array = []
	for index in activation_cost_options(uid).size():
		payers.append_array(activation_cost_option_targets(p, uid, index))
	return payers


## First step of paying an Ao Ativar extra cost by DISCARDING (the player picked "Descartar uma carta"): opens the
## same hand-pick screen as Folheio. Nothing is spent yet; choose_search then activates with the picked card as the
## payer, or (uid 0) cancels and goes back to the previous phase.
func begin_activation_discard(p: int, uid: int) -> Array:
	if phase == "search" or p != decider() or not can_activate(p, uid):
		return []
	if players[p]["hand"].is_empty():
		return []
	var extra_cost_spec: Dictionary = card_of(_activatable_card(uid))["activated"].get("extra_cost", { })
	if extra_cost_spec.get("kind", "") != "pay_one_of":
		return []
	var payers := extra_cost_payers(p, uid)
	var options: Array = []
	for hand_card: Card in players[p]["hand"]:
		if payers.has(hand_card.uid):
			options.append({ "uid": hand_card.uid, "card_id": hand_card.card_id })
	if options.is_empty():
		return []
	pending_search = { "player": p, "source_uid": uid, "cards": options, "discard_hand": true, "then_activate": uid }
	search_return = phase
	phase = "search"
	emit_event({ "type": "discard_pick", "player": p, "source_uid": uid })
	return flush_events()


## Pays a "pay_one_of" cost with `payer_uid`: a hand card goes to the graveyard, an ally unit is sacrificed, or
## (pick "other_ally_unit_with_armor") the ally loses all its Armadura. Returns the Armadura taken, else 0.
func _pay_activation_cost(p: int, payer_uid: int, ability: Dictionary) -> int:
	var hand_card := _hand_card(p, payer_uid)
	if hand_card != null:
		players[p]["hand"].erase(hand_card)
		players[p]["graveyard"].append(hand_card)
		_move(hand_card, "graveyard")
		emit_event({ "type": "discard", "player": p, "uid": payer_uid, "card_id": hand_card.card_id })
		check_state()
		return 0
	for option: Dictionary in ability["extra_cost"].get("options", []):
		if option.get("pick", "") == "other_ally_unit_with_armor":
			var payer := find_unit(payer_uid)
			var taken := payer.armor_total()
			_pay_extra_cost({ "kind": "lose_armor", "amount": taken }, payer_uid)
			return taken
	_pay_extra_cost({ "kind": "sacrifice" }, payer_uid)
	return 0


## Finds a loose or attached artifact with its own Equipar action.
func find_equip_artifact(uid: int) -> Card:
	var loose := find_relic(uid)
	if loose != null:
		return loose
	for player in players:
		for carrier: Card in player["board"]:
			for artifact: Card in carrier.equipped_cards:
				if artifact.uid == uid:
					return artifact
	return null


## Legal Equipar targets, excluding the current bearer and applying the card's restrictions.
func equip_targets_from_field(p: int, uid: int) -> Array:
	var artifact := find_equip_artifact(uid)
	if artifact == null or artifact.owner != p:
		return []
	var action: Dictionary = artifact.data().get("equip_from_field", {})
	var effects: Array = action.get("effects", [])
	var spec := target_spec(effects)
	if spec == "":
		return []
	var carrier := equipment_carrier(artifact)
	if carrier != null and carrier.owner != p:
		return []
	var aims := valid_targets(p, spec, uid, false, effects).filter(func(target: int) -> bool:
		var holder := find_unit(target)
		return holder != null and holder.equipment_capacity() != 0
	)
	if carrier != null:
		aims.erase(carrier.uid)
	return aims


## Equipar is a separate action, and can move gear to a different allied creature.
## Its cost is paid with Bateria first, even when the action is Lento.
func can_equip_from_field(p: int, uid: int, allow_unreachable := false) -> bool:
	var artifact := find_equip_artifact(uid)
	if artifact == null or artifact.owner != p:
		return false
	if equip_pending(uid):
		return false # its Equipar is already on the stack: equipping it twice makes no sense
	var action: Dictionary = card_of(artifact).get("equip_from_field", { })
	if action.is_empty() or not can_cast_speed(p, speed_of(action)) or int(action["cost"]) > budget(p, true):
		return false
	var effects: Array = action.get("effects", [])
	var spec := target_spec(effects)
	return (
		spec != ""
		and (
			not affordable_aims(p, equip_targets_from_field(p, uid), int(action["cost"]), true).is_empty()
			or (allow_unreachable and targets_blocked_by_reach(p, spec, uid))
		)
	)


## Pays for a free-standing artifact's own Equipar action and puts it on the stack.
func equip_from_field(p: int, uid: int, target: int) -> Array:
	if not can_equip_from_field(p, uid):
		return []
	var artifact := find_equip_artifact(uid)
	var action: Dictionary = card_of(artifact).get("equip_from_field", { })
	if not equip_targets_from_field(p, uid).has(target):
		return []
	var tax := repulsao_tax(p, [target])
	if int(action["cost"]) + tax > budget(p, true):
		return []
	_pay(p, int(action["cost"]) + tax, true)
	if tax > 0:
		emit_event({"type": "repulsao_paid", "player": p, "amount": tax})
	stack_system().push(p, "artifact_equip", uid, artifact.card_id, target, speed_of(action))
	stack_system().settle()
	return flush_events()


## True while this free-standing artifact's own Equipar action waits on the stack.
func equip_pending(artifact_uid: int) -> bool:
	for item in stack:
		if item["kind"] == "artifact_equip" and int(item["uid"]) == artifact_uid:
			return true
	return false


## The card whose Ao Ativar can be used: a unit on the board or a free-standing artifact.
func _activatable_card(uid: int) -> Card:
	var unit := find_unit(uid)
	return unit if unit != null else find_relic(uid)


## True if one of these effect dictionaries has this action.
func _has_action(effects: Array, action_name: String) -> bool:
	for e in effects:
		if e.get("action", "") == action_name:
			return true
	return false


## Transformar (cards.json unit field "transform": {into, cost}) (cards.json unit field {into, cost}): Lento, paid like an ability
## (the Bateria counts), and it never uses the stack, so it cannot be answered or countered.
func can_transform(p: int, uid: int) -> bool:
	var c := find_unit(uid)
	if c == null or c.owner != p or not _sorcery_time(p):
		return false
	var tf: Dictionary = card_of(c).get("transform", { })
	return not tf.is_empty() and int(tf["cost"]) <= budget(p, false)


func _hand_card(p: int, uid: int) -> Card:
	for c: Card in players[p]["hand"]:
		if c.uid == uid:
			return c
	return null


## True for a spell with Réquiem (it can be cast from the graveyard).
func is_requiem(c: Card) -> bool:
	var cd := CardDB.card(c.card_id)
	return (cd.get("keywords", []) as Array).has("requiem") and (cd["type"] == "spell" or (cd["type"] == "unit" and cd.has("requiem_cost")))


## The card a play action with this uid refers to: from the hand, or a Réquiem spell in the graveyard.
func _castable_card(p: int, uid: int) -> Card:
	var from_hand := _hand_card(p, uid)
	if from_hand != null:
		return from_hand
	for c: Card in players[p]["graveyard"]:
		if c.uid == uid and is_requiem(c):
			return c
	for c: Card in players[p]["exile"]:
		if c.uid == uid and (is_prepared_ready(p, c) or is_plunder_ready(p, c) or c.exile_discount_turn >= 0 or c.over.get("thorson_exiled_spell", false)):
			return c
	return null


## Réquiem spells in p's graveyard that p could cast right now, newest first.
func requiem_cards(p: int) -> Array:
	var out: Array = []
	for c: Card in players[p]["graveyard"]:
		if is_requiem(c) and can_play(p, c.uid):
			out.append(c)
	out.reverse()
	return out


## Banishes a Réquiem spell once its cast is over (resolved, fizzled or countered).
func _banish_requiem(c: Card) -> void:
	players[c.owner]["banished"].append(c)
	_move(c, "banished")
	emit_event({ "type": "banish", "uid": c.uid, "player": c.owner, "card_id": c.card_id })

# ---------------------------------------------------------------- actions


## Both seats may independently make one opening decision. decider() still gives shared-screen
## and AI scheduling a stable order; it does not gate a player's mulligan.
func opening_hand_size(p: int) -> int:
	return GRAND_COMMANDER_START_HAND if DeckDB.is_provision_format(players[p].get("deck_format", "")) else START_HAND


func can_decide_opening_hand(p: int) -> bool:
	return phase == "mulligan" and p >= 0 and p < players.size() and not players[p]["mulligan_done"]


func choose_opening_hand(p: int, redraw: bool) -> Array:
	if not can_decide_opening_hand(p):
		return []
	var uids: Array = []
	if redraw:
		for c: Card in players[p]["hand"]:
			uids.append(c.uid)
	return mulligan(p, uids)


## Keep, or return the whole hand, shuffle and draw the same number with no penalty.
## The empty/all-UIDs wire form also rejects any stale, duplicate or partial selection.
func mulligan(p: int, hand_uids: Array) -> Array:
	if not can_decide_opening_hand(p):
		return []
	var pl: Dictionary = players[p]
	var redraw := not hand_uids.is_empty()
	var hand: Array = pl["hand"]
	if redraw:
		if hand_uids.size() != hand.size():
			return []
		for c: Card in hand:
			if not hand_uids.has(c.uid):
				return []
	pl["mulligan_done"] = true
	emit_event({"type": "mulligan", "player": p, "count": hand.size() if redraw else 0})
	if redraw:
		var back := hand.duplicate()
		hand.clear()
		for c: Card in back:
			pl["deck"].append(c)
			_move(c, "deck")
		_shuffle(pl["deck"])
		_draw(p, back.size(), true)
	if players[0]["mulligan_done"] and players[1]["mulligan_done"]:
		var second := opponent(first)
		if DeckDB.is_provision_format(players[second].get("deck_format", "")):
			players[second]["opening_cleanup_exempt"] = true
		var crystal := Card.new(_uid(), SECOND_PLAYER_CRYSTAL_ID, second)
		players[second]["hand"].append(crystal)
		_move(crystal, "hand")
		emit_event({"type": "card_created", "player": second, "uid": crystal.uid, "card_id": crystal.card_id, "to": "hand"})
		_start_turn(first, false)
	return flush_events()


## slot: where a unit enters the board (0 = leftmost, -1 = rightmost); ignored for spells.
## banish_uid: with a full field, the permanent of p's own field banished to make room (part of the cost).
## MODE_DOMAIN also represents the cycle-only play after the first copy this turn.
const PROVISION_DOMAIN := 1
const PROVISION_SCRY := 2
const PROVISION_TRADE := 3


func _provision_match_index(p: int, name_key: String) -> int:
	var deck: Array = players[p]["deck"]
	for i in range(deck.size() - 1, -1, -1):
		var card: Card = deck[i]
		if not card.card_id.is_empty() and card.data().get("type", "") == "provision" and DeckDB.card_name_key(card.card_id) == name_key:
			return i
	return -1


func provision_has_deck_copy(p: int, card_id: String) -> bool:
	var name_key := DeckDB.card_name_key(card_id)
	var player: Dictionary = players[p]
	if player.has("visible_provision_copies"):
		return bool(player["visible_provision_copies"].get(name_key, false))
	return _provision_match_index(p, name_key) >= 0


func provision_mode_used(p: int, card_id: String) -> bool:
	return int(players[p].get("provision_name_turns", {}).get(DeckDB.card_name_key(card_id), -1)) == turn


func provision_devotion_targets(p: int, card_id: String) -> Array:
	var name_key := DeckDB.card_name_key(card_id)
	var eligible: Array = []
	for uid in valid_targets(p, "ally_unit"):
		var unit := find_unit(int(uid))
		if unit != null and not unit.provision_bonuses.has(name_key):
			eligible.append(uid)
	return eligible


func provision_options(p: int, hand_uid: int) -> Array:
	var pl: Dictionary = players[p]
	if not DeckDB.is_provision_format(pl.get("deck_format", "")) or not _sorcery_time(p) or budget(p, false) < 1:
		return []
	var inst := _hand_card(p, hand_uid)
	if inst == null or inst.card_id.is_empty():
		return []
	var cd := inst.data()
	if cd.get("type", "") != "provision" or is_play_restricted(p, cd) or not play_condition_met(p, cd):
		return []
	var options: Array = []
	if provision_mode_used(p, inst.card_id):
		options.append(PROVISION_DOMAIN)
	else:
		match String(cd.get("provision_effect", "")):
			"nature_creature_momentum":
				if int(pl["momentum_lock_turn"]) != turn:
					options.append(PROVISION_DOMAIN)
			"empty_battery":
				if int(pl["battery"]) == 0:
					options.append(PROVISION_DOMAIN)
			"grave_stock":
				if not pl["deck"].is_empty():
					options.append(PROVISION_DOMAIN)
			"commander_relief":
				if not pl["incarnation"].get("retired", false):
					options.append(PROVISION_DOMAIN)
			"flow_restoration", "furia_spark", "mountain_armor":
				options.append(PROVISION_DOMAIN)
			"devotion_heal":
				if not provision_devotion_targets(p, inst.card_id).is_empty():
					options.append(PROVISION_DOMAIN)
		options.append(PROVISION_SCRY)
	if int(pl.get("provision_trade_turn", -1)) != turn and not provision_has_deck_copy(p, inst.card_id):
		options.append(PROVISION_TRADE)
	return options


func _apply_neutral_provision(p: int) -> void:
	var pl: Dictionary = players[p]
	var l: Dictionary = pl["incarnation"]
	l["provision_discount_own_turn"] = int(pl["own_turns_started"]) + 1
	for side in 2:
		for unit: Card in players[side]["board"]:
			var original_owner := unit.home_owner if unit.home_owner >= 0 else unit.owner
			if unit.incarnation and original_owner == p:
				l["provision_return_uid"] = unit.uid
				return


func _cycle_provision(p: int, name_key: String) -> void:
	var index := _provision_match_index(p, name_key)
	if index < 0:
		return
	var deck: Array = players[p]["deck"]
	var c: Card = deck.pop_at(index)
	players[p]["hand"].append(c)
	_move(c, "hand")
	# Animate it like a draw, but putting a specific card into hand is not buying it.
	emit_event({"type": "draw", "player": p, "uid": c.uid, "provision_cycle": true})


func _play_provision(p: int, c: Card, cd: Dictionary, mode: int, target_uid: int = 0) -> Array:
	var options := provision_options(p, c.uid)
	if options.is_empty():
		return []
	if mode == 0:
		mode = int(options[0])
	if not options.has(mode):
		return []
	var pl: Dictionary = players[p]
	var name_key := DeckDB.card_name_key(c.card_id)
	var first := not provision_mode_used(p, c.card_id)
	if first and mode == PROVISION_DOMAIN and cd.get("provision_effect", "") == "devotion_heal":
		if not provision_devotion_targets(p, c.card_id).has(target_uid):
			return []
	_pay(p, 1, false)
	pl["hand"].erase(c)
	_note_card_played(p, cd, 1)
	_move(c, "")
	emit_event({"type": "play", "player": p, "uid": c.uid, "card_id": c.card_id, "cost": 1, "provision_mode": mode})
	if mode == PROVISION_TRADE:
		pl["provision_trade_turn"] = turn
		_draw(p, 1)
	else:
		pl["provision_name_turns"][name_key] = turn
		if first and mode == PROVISION_SCRY:
			_begin_scry(p, 2, "bottom", c.uid)
			if phase == "search":
				pending_search["provision_cycle_name"] = name_key
				return flush_events()
		elif first:
			match String(cd.get("provision_effect", "")):
				"nature_creature_momentum":
					pl["nature_mana"] += 2
					pl["momentum_gain_turn"] = turn
					refresh_scaling()
					emit_event({"type": "momentum", "player": p})
				"empty_battery":
					pl["battery"] = mini(2, battery_cap(p))
					emit_event({"type": "momentum", "player": p})
				"grave_stock":
					_apply_effect(p, {"action": "mill", "target": "none", "amount": 2}, 0, c.card_id)
				"commander_relief":
					_apply_neutral_provision(p)
				"flow_restoration":
					_heal_leader(p, 1)
					_draw(p, 1)
				"furia_spark":
					_run_effect_dicts(p, [{"action": "damage", "target": "random_enemy", "amount": 1}], "", 0, 0, c.card_id)
				"mountain_armor":
					_run_effect_dicts(p, [{"action": "buff", "target": "random_ally_unit", "armor_temp": 1}], "", 0, 0, c.card_id)
				"devotion_heal":
					var unit := find_unit(target_uid)
					_apply_effect(p, {"action": "buff", "target": "ally_unit", "hp": 1}, target_uid, c.card_id)
					unit.provision_bonuses[name_key] = true
		_cycle_provision(p, name_key)
	check_state()
	stack_system().settle()
	return flush_events()


func play_card(p: int, hand_uid: int, target: int = 0, target2: int = 0, slot: int = -1, banish_uid: int = 0) -> Array:
	_trigger_hold += 1
	return _end_action_hold(_play_card(p, hand_uid, target, target2, slot, banish_uid))


func _play_card(p: int, hand_uid: int, target: int = 0, target2: int = 0, slot: int = -1, banish_uid: int = 0) -> Array:
	if not can_play(p, hand_uid):
		return []
	var inst := _castable_card(p, hand_uid)
	var from_graveyard := inst.zone == "graveyard" # Réquiem
	var from_exile := inst.zone == "exile"
	var from_prepared := from_exile and inst.prepared_turn >= 0
	var from_thorson := from_exile and bool(inst.over.get("thorson_exiled_spell", false))
	var plunder_group := inst.plunder_group if from_exile else 0
	var cd := CardDB.card(inst.card_id)
	if cd.get("type", "") == "provision":
		return _play_provision(p, inst, cd, target, target2)
	var as_subito := is_subito_play(p, cd)
	var must_banish := not inst.is_token() and takes_field_slot(cd, as_subito) and not has_free_slot(p)
	if must_banish and not room_banish_options(p).has(banish_uid):
		return [] # a full field needs a valid permanent to banish
	if as_subito:
		return _play_subito(p, inst, cd, slot, banish_uid if must_banish else 0)
	var sacrifice: bool = cd["type"] == "unit" and cd.get("cost_sacrifice", false)
	var spec := target_spec(cd["effects"])
	if sacrifice:
		if not valid_targets(p, "ally_unit").has(target):
			return []
		if not inst.is_token() and not has_free_slot(p) and not normal_removal_frees_slot(p, find_unit(target)):
			return []
	elif cd["type"] != "unit" and spec != "" and not card_targets(p, cd, inst).has(target):
		return []
	var spec2 := second_spec(cd)
	if spec2 != "" and not (target2 == 0 and cd.get("optional_second_target", false)):
		if (target2 == target and not cd.get("same_target_ok", false)) or not valid_targets(p, spec2).has(target2):
			return []
	var pl: Dictionary = players[p]
	var discount_amulets := [] if from_thorson else _applicable_discount_equipment(p, cd) # read before paying: the discount is for the first spell only
	var paid_cost := cost_of(p, cd, inst) + (counter_extra(cd, target) if spec == "enemy_stack" else 0)
	var aimed := [target] if not sacrifice and cd["type"] != "unit" and spec != "" else []
	if spec2 != "" and not cd.has("extra_cost"):
		aimed.append(target2)
	var tax := repulsao_tax(p, aimed)
	if tax > budget(p, _battery_pays_card(cd)) or paid_cost + tax > budget(p, _battery_pays_card(cd), cd):
		return []
	paid_cost += tax

	var paid_momentum := _pay(p, paid_cost, _battery_pays_card(cd), cd, tax)
	if tax > 0:
		emit_event({"type": "repulsao_paid", "player": p, "amount": tax})

	if inst.zone == "hand" and play_discount_applies(p, inst):
		players[p]["play_discount"] = { } # the one-card offer is spent
	if not discount_amulets.is_empty():
		pl["ice_spell_discount_used"] = true
		# each amulet whose discount was used loses its Durability cost (its own "durability_cost" in the spell_discount rule)
		for amulet: Card in discount_amulets:
			lose_durability(amulet, int(amulet.data()["spell_discount"].get("durability_cost", 0)))
	pl[inst.zone].erase(inst)
	_note_card_played(p, cd, paid_momentum)
	_move(inst, "")
	var play_event := { "type": "play", "player": p, "uid": hand_uid, "card_id": inst.card_id, "cost": paid_cost }
	if target != 0:
		play_event["target"] = target
	if target2 != 0:
		play_event["target2"] = target2
	if from_graveyard:
		play_event["requiem"] = true
	if from_prepared:
		play_event["prepared"] = true
	if plunder_group != 0:
		_end_plunder_offer(p, plunder_group)
		play_event["plundered"] = true
	emit_event(play_event)
	if cd.has("extra_cost"):
		_pay_extra_cost(cd["extra_cost"], target2)
		if phase == "over":
			return flush_events()
	if must_banish:
		slot = _banish_for_room(p, banish_uid, slot)
	if sacrifice:
		# additional cost: the chosen ally dies first (its Ao Morrer / Aliado Morre resolve before the card enters)
		var sacrificed_index: int = normal_board(p).find(find_unit(target))
		if sacrificed_index >= 0 and sacrificed_index < slot:
			slot -= 1 # the slot was picked with the sacrificed unit still on the board
		kill_as_sacrifice(find_unit(target), 1000000)
		emit_event({ "type": "sacrifice", "player": p, "uid": target })
		check_state()
		if phase == "over":
			return flush_events()
		if not inst.is_token() and not has_free_slot(p): # a death effect refilled the slot
			pl["graveyard"].append(inst)
			_move(inst, "graveyard")
			stack_system().settle()
			return flush_events()
	if cd["type"] == "unit":
		_enter_played_creature(p, inst, slot, paid_cost, from_graveyard)
	else:
		_stack_cards[hand_uid] = inst
		_move(inst, "stack")
		if cd["type"] == "spell":
			_announce_spell_cast(p, inst, cd, target, 0 if cd.has("extra_cost") else target2)
		var echo_fields := { }
		if from_thorson:
			echo_fields["thorson_first_copy"] = true
		if cd["type"] == "spell" and int(pl["spell_echo_source"]) != 0:
			echo_fields["echo_source"] = int(pl["spell_echo_source"]) # this cast is repeated once it resolves
			pl["spell_echo_source"] = 0
		stack_system().push(p, "card", hand_uid, inst.card_id, target, speed_of(cd), target2, from_graveyard, echo_fields)
	stack_system().settle()
	return flush_events()


## Pays the "extra_cost" of a spell on top of its Momentum: {"kind": "sacrifice" | "lose_armor", "amount": N,
## "target": spec of who pays}. `payer_uid` is the unit the player picked as the second target. It is a play cost,
## so it is gone even if the spell is countered afterwards.
func _pay_extra_cost(extra_cost: Dictionary, payer_uid: int) -> void:
	var payer := find_unit(payer_uid)
	if payer == null:
		return
	if extra_cost["kind"] == "sacrifice":
		kill_as_sacrifice(payer, 1000000)
		emit_event({ "type": "sacrifice", "player": payer.owner, "uid": payer_uid })
		check_state()
	elif extra_cost["kind"] == "lose_armor":
		payer.lose_armor(int(extra_cost.get("amount", 1)))


## Invocations do not occupy the stack. The ordinary queued Ao Entrar still opens its own response window.
func _enter_played_creature(p: int, c: Card, slot: int, paid_cost: int, via_requiem := false) -> void:
	var summon_data := {"paid_cost": paid_cost}
	if via_requiem:
		summon_data["requiem"] = true
	_summon(p, c, c.incarnation, 0, {}, false, slot, false, false, summon_data)
	check_state()


## Súbito retains its Rápida timing and payment, but the creature enters immediately.
## `banish_uid` (0 = none) is the creature banished from a full field to make room.
func _play_subito(p: int, inst: Card, cd: Dictionary, slot: int, banish_uid := 0) -> Array:
	var paid_cost := subito_cost(p, cd, inst)
	var paid_momentum := _pay(p, paid_cost, true, cd) # Súbito can spend Bateria first
	if not cd.get("subito_fixed", false) and play_discount_applies(p, inst):
		players[p]["play_discount"] = { }
	players[p]["hand"].erase(inst)
	_note_card_played(p, cd, paid_momentum)
	_move(inst, "")
	emit_event({ "type": "play", "player": p, "uid": inst.uid, "card_id": inst.card_id, "subito": true, "cost": paid_cost })
	if banish_uid != 0:
		slot = _banish_for_room(p, banish_uid, slot)
	_enter_played_creature(p, inst, slot, paid_cost)
	stack_system().settle()
	return flush_events()


## Records an accepted play, not an effect that simply puts a card into play.
## Rusco also remembers whether any such play had cost, ATK or HP exactly 2.
func _note_card_played(p: int, card_data: Dictionary, paid_momentum := 0) -> void:
	players[p]["last_card_played_turn"] = turn
	if active == p:
		players[p]["played_during_own_turn"] = true
	if int(card_data.get("cost", 0)) == 2 or int(card_data.get("atk", 0)) == 2 or int(card_data.get("hp", 0)) == 2:
		players[p]["played_two"] = true
	if paid_momentum > 0:
		var paid := GameEvent.new("paid_card_played", p)
		paid.amount = paid_momentum
		paid.data = {"card_type": card_data.get("type", "")}
		bus().emit(paid)


## banish_uid: with a full field, the permanent of p's own field banished to make room.
func cast_incarnation(p: int, _target: int = 0, slot: int = -1, banish_uid: int = 0) -> Array:
	_trigger_hold += 1
	return _end_action_hold(_cast_incarnation(p, _target, slot, banish_uid))


func _cast_incarnation(p: int, _target: int = 0, slot: int = -1, banish_uid: int = 0) -> Array:
	if not can_cast_incarnation(p):
		return []
	var must_banish := not has_free_slot(p)
	if must_banish and not room_banish_options(p).has(banish_uid):
		return []
	var pl: Dictionary = players[p]
	var paid_cost := incarnation_cost(p)
	var paid_momentum := _pay(p, paid_cost, false, CardDB.card(pl["incarnation"]["card_id"]))
	pl["incarnation"]["in_zone"] = false
	pl["incarnation"].erase("provision_return_uid")
	pl["incarnation"]["casts"] += 1
	var c := Card.new(_uid(), pl["incarnation"]["card_id"], p)
	c.permanent_buffs = pl["incarnation"].get("permanent_buffs", { }).duplicate(true)
	c.add_lasting_growth(int(pl["incarnation"].get("lasting_growth_atk", 0)), int(pl["incarnation"].get("lasting_growth_hp", 0)))
	_note_card_played(p, CardDB.card(c.card_id), paid_momentum) # casting from the Santuário is playing a card too
	emit_event({ "type": "play", "player": p, "uid": c.uid, "card_id": c.card_id, "incarnation": true, "cost": paid_cost })
	if must_banish:
		slot = _banish_for_room(p, banish_uid, slot)
	c.incarnation = true
	_enter_played_creature(p, c, slot, paid_cost)
	stack_system().settle()
	return flush_events()


## `payer` is only for an ability that has BOTH an extra cost and a target of its own (Cornélia Aldrovane: sacrifice an ally,
## banish an enemy): `target` is then the enemy and `payer` the ally. Without a target spec of its own, `target` is the payer (Drex).
func activate(p: int, uid: int, target: int = 0, payer: int = 0) -> Array:
	_trigger_hold += 1
	return _end_action_hold(_activate(p, uid, target, payer))


func _activate(p: int, uid: int, target: int = 0, payer: int = 0) -> Array:
	if not can_activate(p, uid):
		return []
	var c := _activatable_card(uid)
	var ab: Dictionary = card_of(c)["activated"]
	var spec := target_spec(ab["effects"])
	if spec != "" and not valid_targets(p, spec, uid, false, ab["effects"]).has(target):
		return []
	# an extra cost is paid by the card or ally passed as `target`; the ability itself then has no target
	var payer_uid := 0
	if ab.has("extra_cost"):
		payer_uid = payer if spec != "" else target
		if not extra_cost_payers(p, uid).has(payer_uid):
			return []
		if spec == "":
			target = 0
	var destroy_ceiling := -1
	if ab.has("destroy_cost_over_payer"):
		if not activation_targets_for_payer(p, uid, payer_uid).has(target):
			return [] # incompatible pair: spend neither Momentum nor the creature
		destroy_ceiling = int(find_unit(payer_uid).data()["cost"]) + int(ab["destroy_cost_over_payer"])
	var tax := repulsao_tax(p, [target]) if spec != "" else 0
	if int(ab["cost"]) + tax > budget(p, battery_pays(ab)):
		return []
	_pay(p, int(ab["cost"]) + tax, battery_pays(ab))
	if tax > 0:
		emit_event({"type": "repulsao_paid", "player": p, "amount": tax})
	var unit_life_cost := int(ab.get("unit_life_cost", 0))
	if unit_life_cost > 0:
		# Life payment is not damage for rule triggers; it cannot be warded or stolen.
		c.damage += unit_life_cost
		emit_event({"type": "damage", "uid": c.uid, "amount": unit_life_cost, "src": 0,
			"hp_after": hp_left(c), "paid": true})
	var armor_paid := 0
	if payer_uid != 0:
		armor_paid = _pay_activation_cost(p, payer_uid, ab)
	if ab.has("sacrifice_artifacts"):
		var sacrifice: Dictionary = ab["sacrifice_artifacts"]
		var artifacts := loose_artifacts_named(p, String(sacrifice["card"]))
		for i in int(sacrifice["amount"]):
			var artifact: Card = artifacts[i]
			destroy_relic(artifact)
			record_artifact_sacrifice(artifact)
	c.activated_turn = turn
	if ab.get("once_per_zone", false):
		c.activated_zone_used = true
	if ab.get("exhaust", false) and find_unit(uid) != null and not c.has_kw("inerte"):
		c.exhausted = true
	emit_event({ "type": "trigger", "uid": uid, "player": p, "card_id": c.card_id, "trigger": "on_activate", "target": target })
	# an artifact whose Ao Ativar has "durability_cost": N loses that much Durability; the last point breaks it,
	# but the ability already on the stack still resolves
	var wore_out := spend_durability(c, int(ab.get("durability_cost", 0)))
	if ab.get("sacrifice_self", false):
		# A cost, not Durability loss: the ability remains on the stack even without its source.
		destroy_relic(c)
		record_artifact_sacrifice(c)
	var paid_fields := { "armor_paid": armor_paid } if armor_paid > 0 else { }
	if destroy_ceiling >= 0:
		paid_fields["destroy_ceiling"] = destroy_ceiling
	var is_unit_mana := find_unit(uid) != null and _is_temporary_orb_ability(ab["effects"])
	if is_unit_mana or is_mana_ability(ab, spec):
		var mana_context := EffectContext.new(self, p, "")
		mana_context.self_uid = uid
		mana_context.chosen_target = target
		mana_context.paid_armor = armor_paid
		_run_effects(mana_context, ab["effects"])
		check_state()
	else:
		stack_system().push(p, "unit_ability", uid, c.card_id, target, speed_of(ab), 0, false, paid_fields)
	if wore_out:
		break_artifact(c)
	stack_system().settle()
	return flush_events()


## Takes `amount` Durability from an artifact on the field. True when none is left (the caller then calls
## break_artifact). Does nothing for a card without Durability.
func spend_durability(c: Card, amount: int) -> bool:
	var before := c.durability_left()
	if amount <= 0 or before < 0:
		return false
	if before > 0 and amount >= before and CardDB.is_artifact(c.data()) and c.zone in ["relics", "equipped"]:
		var spare := _find_durability_spare(c)
		if spare != null:
			emit_event({ "type": "trigger", "uid": spare.uid, "player": spare.owner,
				"card_id": spare.card_id, "trigger": "condicional", "target": c.uid })
			c.durability_used += before - 1
			break_artifact(spare) # destroy directly; another spare cannot replace this one
			if before > 1:
				emit_event({ "type": "durability_lost", "player": c.owner, "uid": c.uid, "card_id": c.card_id, "left": 1 })
			return false
	c.durability_used += amount
	emit_event({ "type": "durability_lost", "player": c.owner, "uid": c.uid, "card_id": c.card_id, "left": c.durability_left() })
	return c.durability_left() == 0


## Consume only one spare per break, preferring the oldest loose one before using equipped spares.
func _find_durability_spare(worn: Card) -> Card:
	var player: Dictionary = players[worn.owner]
	for spare: Card in player["relics"]:
		if spare != worn and bool(spare.data().get("durability_spare", false)):
			return spare
	for carrier: Card in player["board"]:
		for spare: Card in carrier.equipped_cards:
			if spare != worn and spare.owner == worn.owner and bool(spare.data().get("durability_spare", false)):
				return spare
	return null


## spend_durability followed by breaking the artifact when it runs out: the one call for "X loses N Durability".
func lose_durability(c: Card, amount: int) -> void:
	if spend_durability(c, amount):
		break_artifact(c)


## An artifact with no Durability left is destroyed: a free-standing one goes to the graveyard, equipment falls off
## its unit (which keeps what it is, minus the bonus the equipment gave) and goes to the graveyard too.
func break_artifact(c: Card) -> void:
	if c.zone == "equipped":
		var carrier := equipment_carrier(c)
		if carrier != null:
			stack_system().remove_equipment_bonus(carrier, c)
			stack_system().release_equipment(carrier, false, c)
	else:
		destroy_relic(c)


## The unit wearing this equipment, or null.
func equipment_carrier(equipment: Card) -> Card:
	for p in players:
		for unit: Card in p["board"]:
			if unit.equipped_cards.has(equipment):
				return unit
	return null


## Bloqueio: the defender redirects the declared attack to one of their ready units.
func block(p: int, blocker_uid: int) -> Array:
	if not combat_system().block(p, blocker_uid):
		return []
	stack_system().settle()
	return flush_events()


func use_ability(p: int, target: int = 0, payer: int = 0, grave_payers: Array = []) -> Array:
	_trigger_hold += 1
	return _end_action_hold(_use_ability(p, target, payer, grave_payers))


func _use_ability(p: int, target: int, payer: int, grave_payers: Array) -> Array:
	if not can_use_ability(p):
		return []
	var ab: Dictionary = CardDB.leader(players[p]["leader_id"])["ability"]
	var grave_cost := ability_graveyard_cost_amount(ab)
	var grave_cards := selected_graveyard_cost_cards(p, ab, grave_payers)
	if grave_payers.size() != grave_cost or grave_cards.size() != grave_cost:
		return []
	if ab.has("extra_cost") and not leader_ability_cost_payers(p).has(payer):
		return []
	var spec := target_spec(ab["effects"])
	if spec != "" and not valid_targets(p, spec, 0, false, ab["effects"]).has(target):
		return []
	var tax := repulsao_tax(p, [target]) if spec != "" else 0
	if int(ab["cost"]) + tax > budget(p, battery_pays(ab)):
		return []
	_pay(p, int(ab["cost"]) + tax, battery_pays(ab))
	if tax > 0:
		emit_event({"type": "repulsao_paid", "player": p, "amount": tax})
	var life_cost := ability_life_cost(p, ab)
	if life_cost > 0:
		players[p]["leader_hp"] -= life_cost
		# same event as a hit, so the screen and the Chronicle show the Vida the Leader paid
		emit_event(
			{
				"type": "damage",
				"uid": LEADER_UID[p],
				"amount": life_cost,
				"src": 0,
				"hp_after": players[p]["leader_hp"],
				"paid": true,
			}
		)
	_pay_graveyard_cost(p, grave_cards)
	players[p]["ability_used"] = true
	if ab.has("extra_cost"):
		_pay_extra_cost(ab["extra_cost"], payer)
		if phase == "over":
			return flush_events()
	emit_event({ "type": "ability", "player": p, "target": target })
	stack_system().push(p, "ability", 0, "", target, speed_of(ab))
	stack_system().settle()
	return flush_events()


## Transformar (paid): the unit becomes its "transform" card, then the usual checks run.
func transform(p: int, uid: int) -> Array:
	if not can_transform(p, uid):
		return []
	var c := find_unit(uid)
	var tf: Dictionary = card_of(c)["transform"]
	_pay(p, int(tf["cost"]), false)
	emit_event({ "type": "trigger", "uid": uid, "player": p, "card_id": c.card_id, "trigger": "transform" })
	transform_into(c, tf["into"])
	check_state()
	stack_system().settle()
	return flush_events()


## The unit becomes card `into_id` in place (same uid, keeps damage, exhaustion, summoning sickness and
## equipment; base stats and keywords come from the new card), then its Ao Entrar fires. Used by the paid
## Transformar and by the "transform_self" effect.
func transform_into(c: Card, into_id: String, fire_enter := true, lunar := false) -> void:
	var uid := c.uid
	var p := c.owner
	var from: String = c.card_id
	var cd := CardDB.card(into_id)
	var kws: Array = cd.get("keywords", []).duplicate()
	# the new form inherits everything GOOD the unit earned on the board (permanent Ataque/Vida buffs, keywords granted
	# to it); debuffs are not inherited. Only the printed numbers change. Equipment is left out here
	# because it is added back further down.
	var old_printed: Dictionary = c.data()
	var carried_atk: int = c.atk - int(old_printed.get("atk", 0)) - c.counters
	var carried_hp: int = c.hp - int(old_printed.get("hp", 0)) - c.counters
	for worn in c.equipped_cards:
		carried_atk -= int(worn.worn_grant.get("atk", 0))
		carried_hp -= int(worn.worn_grant.get("hp", 0))
	var carried_keywords: Array = []
	for keyword in c.keywords:
		if (
			not old_printed.get("keywords", []).has(keyword) and not c.temp_keywords.has(keyword)
			and not c.keywords_until_next_turn.has(keyword) and not c.keywords_until_owner_turn_end.has(keyword)
		):
			carried_keywords.append(keyword)
	var was_token := c.is_token()
	var copy_cost := int(c.over.get("copied_base_cost", 0))
	c.card_id = into_id
	c.over = {"token": true, "copied_base_cost": copy_cost} if was_token else {}
	c.used_turn = { }
	# the "every N events" counts are keyed by effect index, which means something else on the new card
	c.trigger_counts = { }
	c.atk = int(cd["atk"]) + c.counters + maxi(0, carried_atk) # same unit, same +1/+1 counters
	c.hp = int(cd["hp"]) + c.counters + maxi(0, carried_hp)
	if kws.has("escudo"):
		c.shield = true
	c.magic_shield = c.magic_shield or kws.has("escudo_magico")
	if kws.has("escudo_supremo"):
		c.grant_supreme_shield()
	kws.erase("escudo")
	kws.erase("escudo_magico")
	kws.erase("escudo_supremo")
	c.keywords = kws
	for keyword in carried_keywords:
		if not c.keywords.has(keyword) and not ["escudo", "escudo_magico", "escudo_supremo"].has(keyword):
			c.keywords.append(keyword)
	for worn in c.equipped_cards: # the equipment stays on, so what it gave the unit stays too
		if worn.data().has("equipped_mechanical_hp"):
			worn.worn_grant["hp"] = int(stack_system().equipment_grant_for(c, worn).get("hp", 0))
		c.atk += int(worn.worn_grant.get("atk", 0))
		c.hp += int(worn.worn_grant.get("hp", 0))
		for keyword in worn.worn_grant.get("keywords", []):
			if not c.keywords.has(keyword):
				c.keywords.append(keyword)
	emit_event({ "type": "transform", "player": p, "uid": uid, "from": from, "card_id": into_id, "lunar": lunar })
	fire_trigger(c, "on_transform")
	if not fire_enter:
		return
	_announce(c, cd["effects"], "on_enter")
	var target := uid if target_spec(cd["effects"]) == "ally_unit" else 0
	run_enter_effects(_enter_context(p, uid, target), cd["effects"])


## A unit under borrowed control (take_control) that has just been taken off the thief's board belongs to its real
## owner again: whatever happens to it next (graveyard, hand, banished, its equipment) goes to the real owner.
## Call it right after erasing the unit from the board array; it only changes who owns the card.
func _end_borrowed_control(c: Card) -> void:
	if c.home_owner >= 0:
		c.owner = c.home_owner
		c.home_owner = -1


## Puts a borrowed unit back on its real owner's board (the end of the turn it was taken in). Its slot there was
## kept reserved by slots_used, so there is always room.
func _return_borrowed_unit(c: Card) -> void:
	var thief: int = c.owner
	players[thief]["board"].erase(c)
	_end_borrowed_control(c)
	insert_board_card(c.owner, c)
	emit_event({ "type": "control_return", "uid": c.uid, "from": thief, "to": c.owner })


## Exiles a unit from the board: it never dies (no Ao Morrer) and never reaches the graveyard;
## its equipment does. A banished ficha just vanishes. A banished Encarnação goes back to the
## Santuário (or retires) exactly as if it had died, so a single banish never costs a deck its Encarnação.
func banish_unit(exiled: Card, visual_group := 0, seal_uid := 0) -> void:
	if _save_unit_with_survival_ward(exiled, "banish"):
		return
	players[exiled.owner]["board"].erase(exiled)
	_end_borrowed_control(exiled)
	var owner_player: int = exiled.owner
	_release_equipment(exiled)
	if seal_uid != 0:
		exiled.sealed_by_uid = seal_uid
		players[owner_player]["banished"].append(exiled)
		_move(exiled, "banished")
	elif exiled.incarnation:
		_move(exiled, "")
		_incarnation_leaves(owner_player)
	elif exiled.data().get("token", false):
		_move(exiled, "")
	else:
		players[owner_player]["banished"].append(exiled)
		_move(exiled, "banished")
	_emit_banish(exiled, owner_player, visual_group)


## Cards already banished by another effect are never picked up by this seal.
func sealed_creatures(source_uid: int) -> Array[Card]:
	var held: Array[Card] = []
	if source_uid <= 0:
		return held
	for pl in players:
		for unit: Card in pl["banished"]:
			if unit.sealed_by_uid == source_uid:
				held.append(unit)
	return held


func has_creature_seal(source_uid: int) -> bool:
	if source_uid <= 0:
		return false
	for pl in players:
		for unit: Card in pl["banished"]:
			if unit.sealed_by_uid == source_uid:
				return true
	return false


func seal_other_creatures(source: Card) -> void:
	var units: Array = players[source.owner]["board"].duplicate()
	units.append_array(players[opponent(source.owner)]["board"])
	_banish_visual_serial += 1
	for unit: Card in units:
		if unit != source and unit.zone == "board":
			banish_unit(unit, _banish_visual_serial, source.uid)
	if has_creature_seal(source.uid):
		emit_event({"type": "creature_seal", "player": source.owner, "uid": source.uid, "card_id": source.card_id, "opened": false})


func release_creature_seal(source: Card) -> void:
	var held := sealed_creatures(source.uid)
	if held.is_empty():
		return
	emit_event({"type": "creature_seal", "player": source.owner, "uid": source.uid, "card_id": source.card_id, "opened": true})
	for unit in held:
		var owner := unit.owner
		players[owner]["banished"].erase(unit)
		unit.sealed_by_uid = 0
		if unit.is_token() or has_free_slot(owner):
			_summon(owner, unit, unit.incarnation, 0, unit.over)
		else:
			players[owner]["hand"].append(unit)
			_move(unit, "hand")
			emit_event({"type": "return_to_hand", "player": owner, "uid": unit.uid, "card_id": unit.card_id})


func _emit_banish(card: Card, player: int, visual_group: int, relic := false) -> void:
	var event := {"type": "banish", "uid": card.uid, "player": player, "card_id": card.card_id}
	if relic:
		event["relic"] = true
	if visual_group > 0:
		event["visual_group"] = visual_group
	emit_event(event)


## Sends a card back to its owner's hand: a unit from the board (a bounce, not a death: no Ao Morrer, no Aliado Morre;
## its permanent buffs stay, and its equipment returns separately) or a card from the graveyard.
## `cost_increase` makes this copy cost that much more from now on (it stacks on every return).
## A token just vanishes (it is deleted from the game). The Encarnação CAN come back to the hand like any
## unit (it keeps its Encarnação status; played from the hand it costs its normal cost, with no commander
## tax and without counting as a new cast) and only goes back to the Santuário if it would go to the graveyard
## or be banished. Cards in any other zone are left alone.
## The hand may go past HAND_LIMIT: the owner discards the excess at the end of their turn, as with any overdraw.
func return_to_hand(c: Card, cost_increase := 0) -> bool:
	var owner_player: int = c.owner
	if c.zone == "board":
		players[owner_player]["board"].erase(c)
		_end_borrowed_control(c) # a borrowed unit goes back to its real owner's hand, not the thief's
		owner_player = c.owner
		stack_system().detach_equipment(c)
		if c.data().get("token", false):
			_move(c, "")
			emit_event({ "type": "return_to_hand", "uid": c.uid, "player": owner_player, "card_id": c.card_id })
			return false
	elif c.zone == "graveyard":
		players[owner_player]["graveyard"].erase(c)
	else:
		return false
	c.cost_mod += cost_increase
	players[owner_player]["hand"].append(c)
	_move(c, "hand")
	emit_event({ "type": "return_to_hand", "uid": c.uid, "player": c.owner, "card_id": c.card_id })
	return true


## Returns the Encarnação to the Santuário without treating it as a death; its permanent upgrades survive.
func return_incarnation_to_sanctuary(c: Card) -> bool:
	if c == null or not c.incarnation:
		return false
	var owner_player := c.rightful_owner()
	var sanctuary: Dictionary = players[owner_player]["incarnation"]
	if sanctuary["in_zone"] or sanctuary.get("retired", false):
		return false
	if c.zone == "board":
		players[c.owner]["board"].erase(c)
		_end_borrowed_control(c)
		stack_system().detach_equipment(c)
		c.capture_permanent_buffs()
	elif c.zone == "hand":
		players[owner_player]["hand"].erase(c)
	else:
		return false
	_move(c, "sanctuary")
	return true


## Gives up priority. With items on the stack, everything resolves (newest first);
## in an empty combat window the combat moves on to the next window.
func pass_priority(p: int) -> Array:
	if phase not in ["main", "combat"] or p != priority:
		return []
	# Empty upkeep/draw priority belongs only to the active player. The opponent
	# receives priority there only while answering an item on the stack.
	if phase == "main" and stack.is_empty() and not summon_window \
			and step in ["upkeep", "draw"] and p != active:
		return []
	# In an empty Main Phase, the active player must explicitly choose to leave
	# Main 1 for combat or Main 2 for the end step; a stale PASS cannot hand priority away.
	if phase == "main" and stack.is_empty() and not summon_window and p == active \
			and step in ["main1", "main2"] and not pending_end_turn and not pending_combat:
		return []
	emit_event({ "type": "pass", "player": p })
	stack_system().pass_once()
	stack_system().settle()
	return flush_events()


## Gives up the match: the opponent wins at once. Allowed at any moment, even off-turn or mid-stack.
func concede(p: int) -> Array:
	if phase == "over":
		return []
	emit_event({ "type": "concede", "player": p })
	winner = opponent(p)
	phase = "over"
	emit_event({ "type": "game_over", "winner": winner })
	return flush_events()


func end_turn(p: int) -> Array:
	if not _sorcery_time(p):
		return []
	pending_combat = false
	pending_end_turn = true
	return pass_priority(p)


func discard(p: int, hand_uids: Array) -> Array:
	if phase != "discard" or p != active:
		return []
	var need: int = players[p]["hand"].size() - HAND_LIMIT
	if hand_uids.size() != need:
		return []
	# Validate the entire selection before moving any card, including repeated IDs.
	var seen := {}
	var chosen: Array[Card] = []
	for uid in hand_uids:
		var card := _hand_card(p, uid)
		if card == null or seen.has(card.uid):
			return []
		seen[card.uid] = true
		chosen.append(card)
	for card in chosen:
		players[p]["hand"].erase(card)
		players[p]["graveyard"].append(card)
		_move(card, "graveyard")
		emit_event({ "type": "discard", "player": p, "uid": card.uid, "card_id": card.card_id })
	phase = "main"
	_finish_turn()
	stack_system().settle()
	return flush_events()


## Picks the target of the pending Ao Entrar (0 = decline: its targeted effects are skipped,
## the rest still happen), then the unit's summon response window opens.
## An Ao Entrar with a second pick asks twice (pending_enter["first"] holds the first answer):
## declining the first pick skips every targeted effect, declining the second skips only the "pick2" ones.
func choose_enter_target(p: int, target: int) -> Array:
	if phase != "enter_target" or p != decider():
		return []
	var uid := int(pending_enter["uid"])
	var asking_second: bool = pending_enter.has("first")
	var asked_spec: String = pending_enter["spec2"] if asking_second else pending_enter["spec"]
	if target == 0 and pending_enter.get("required", false):
		return []
	var entering_effects: Array = CardDB.card(pending_enter["card_id"]).get("effects", [])
	if target != 0 and not valid_targets(p, asked_spec, uid, false, entering_effects).has(target):
		return []
	var picked := [int(pending_enter.get("first", 0)), target]
	if repulsao_tax(p, picked) > budget(p, false):
		return []
	var same_target_ok: bool = CardDB.card(pending_enter["card_id"]).get("same_target_ok", false)
	if asking_second and target != 0 and target == int(pending_enter["first"]) and not same_target_ok:
		return []
	if not asking_second and target != 0 and pending_enter.get("spec2", "") != "":
		# the second pick comes next, unless nothing is left to pick
		var second_options := valid_targets(p, pending_enter["spec2"], uid, false, entering_effects)
		second_options = second_options.filter(func(second): return repulsao_tax(p, [target, second]) <= budget(p, false))
		if not same_target_ok:
			second_options.erase(target)
		if not second_options.is_empty():
			pending_enter["first"] = target
			emit_event({ "type": "enter_target", "player": p, "uid": uid, "card_id": pending_enter["card_id"] })
			return flush_events()
	var first_target: int = int(pending_enter["first"]) if asking_second else target
	var second_target: int = target if asking_second else 0
	var tax := repulsao_tax(p, [first_target, second_target])
	if tax > 0:
		_pay(p, tax, false)
		emit_event({"type": "repulsao_paid", "player": p, "amount": tax})
	var respond: bool = pending_enter.get("respond", false)
	pending_enter.clear()
	phase = _enter_target_return
	var c := find_unit(uid)
	var effects: Array = card_of(c)["effects"]
	if first_target == 0 or (asking_second and second_target == 0):
		emit_event({ "type": "enter_skip", "player": p, "uid": uid, "card_id": c.card_id })
	# a declined (or impossible) pick drops the effects that needed it, the rest still happen
	var rest: Array = []
	for e in effects:
		var needs_pick: bool = target_spec([e]) != ""
		var dropped: bool = needs_pick and (first_target == 0 or (e.get("pick2", false) and second_target == 0))
		if not dropped:
			rest.append(e)
	effects = rest
	_trigger_enter(p, c, effects, first_target, respond, second_target)
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## A Provocação that just entered waits for its controller: enter tapped or not.
## Returns false when no living unit is waiting (units that already left are dropped).
func ask_enter_tapped() -> bool:
	while not pending_tap.is_empty() and find_unit(int(pending_tap[0])) == null:
		pending_tap.pop_front()
	if pending_tap.is_empty():
		return false
	if phase != "enter_tapped":
		_enter_tapped_return = phase
		phase = "enter_tapped"
	var unit := find_unit(int(pending_tap[0]))
	emit_event({ "type": "enter_tapped_choice", "player": unit.owner, "uid": unit.uid, "card_id": unit.card_id })
	return true


## The controller's answer for the waiting Provocação: tapped = true makes it enter exhausted,
## so it forces enemy attackers to challenge it (and can be challenged).
func choose_enter_tapped(p: int, tapped: bool) -> Array:
	if phase != "enter_tapped" or pending_tap.is_empty() or p != decider():
		return []
	var unit := find_unit(int(pending_tap.pop_front()))
	if unit != null:
		if tapped and not unit.has_kw("inerte"):
			unit.exhausted = true
		emit_event({ "type": "enter_tapped", "player": p, "uid": unit.uid, "tapped": tapped })
	# the next waiting Provocação is asked by settle(); otherwise the game goes back to where it was
	phase = _enter_tapped_return
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## Choose one of the public cards revealed by a deterministic deck search.
func choose_search(p: int, card_uid: int) -> Array:
	if phase != "search" or p != decider():
		return []
	if pending_search.get("sofi_vision", false):
		if card_uid != 0:
			return []
		pending_search.clear()
		phase = search_return
		emit_event({"type": "sofi_vision_closed", "player": p})
		check_state()
		stack_system().after_search()
		stack_system().settle()
		return flush_events()
	if pending_search.get("scry", false):
		return [] # a scry is answered by resolve_scry
	if pending_search.get("inventory_artifacts", false):
		return _finish_inventory_pick(p, card_uid)
	if pending_search.has("destroy_payment"):
		return _finish_destroy_payment(p, card_uid)
	if pending_search.has("enemy_grave_banish"):
		return _finish_enemy_grave_banish(p, card_uid)
	if pending_search.get("thorson_imprint", false):
		return _finish_thorson_imprint(p, card_uid)
	if pending_search.get("summon_from", false):
		return _finish_summon_from(p, card_uid)
	if card_uid == 0 and pending_search.get("hand_summon", false):
		# Dona Gertrudes: the pick is optional, so choosing no card puts nothing on the board
		pending_search.clear()
		phase = search_return
		emit_event({ "type": "hand_summon_skip", "player": p })
		check_state()
		stack_system().after_search()
		stack_system().settle()
		return flush_events()
	if card_uid == 0 and pending_search.has("then_activate"):
		# the player backed out of paying an activation by discarding: nothing was spent, back to where they were
		pending_search.clear()
		phase = search_return
		check_state()
		return flush_events()
	var options: Array = pending_search.get("cards", [])
	var chosen: Dictionary = { }
	for c in options:
		if int(c["uid"]) == card_uid:
			chosen = c
			break
	# uid 0 takes no card on an optional search or a search that found no match.
	var declined: bool = (
		card_uid == 0
		and (
			pending_search.get("deck_search", false) or pending_search.get("grave_optional", false)
			or pending_search.get("hand_bottom", false) or pending_search.get("own_hand_bottom", false)
		)
	)
	if chosen.is_empty() and not declined:
		return []
	# Searches default to mandatory when there is a match, except when the card says "você pode".
	if declined and (pending_search.has("to_bottom") or pending_search.has("whole_deck")) \
			and not pending_search.get("deck_search_optional", false) and not options.is_empty():
		return []
	if pending_search.get("revive", false):
		# Move the selected graveyard Card, giving it a new board uid like random revival.
		var revived: Card = null
		for grave_card: Card in players[p]["graveyard"]:
			if grave_card.uid == card_uid:
				revived = grave_card
				break
		pending_search.clear()
		phase = search_return
		if revived != null and can_summon_card(p, revived.card_id, revived.over):
			players[p]["graveyard"].erase(revived)
			emit_event({ "type": "revive", "player": p, "card_id": revived.card_id })
			revived.uid = _uid()
			_summon(p, revived, false, 0)
		check_state()
		stack_system().after_search()
		stack_system().settle()
		return flush_events()
	if pending_search.get("hand_summon", false):
		# Dona Gertrudes: the chosen card goes from the hand to the board without paying its cost
		var summoned_card := _hand_card(p, card_uid)
		if summoned_card == null or (not summoned_card.is_token() and not has_free_slot(p)):
			return []
		players[p]["hand"].erase(summoned_card)
		pending_search.clear()
		phase = search_return
		emit_event({ "type": "hand_summon", "player": p, "uid": card_uid, "card_id": summoned_card.card_id })
		_summon(p, summoned_card, false, 0, { }, true)
		summoned_card.banish_at_turn_end = true # set after entering, because enter_board resets it
		check_state()
		stack_system().after_search()
		stack_system().settle()
		return flush_events()
	if pending_search.get("sacrifice_pick", false):
		return _finish_enemy_sacrifice(p, card_uid)
	if pending_search.get("hand_bottom", false):
		return _finish_enemy_hand_bottom(p, card_uid, declined)
	if pending_search.get("own_hand_bottom", false):
		return _finish_own_hand_bottom(p, card_uid, declined)
	if pending_search.get("discard_hand", false):
		var activation_uid: int = int(pending_search.get("then_activate", 0))
		if activation_uid != 0:
			# the discard is the extra cost of an Ao Ativar: leave the search first, then activate with this card as the payer
			if _hand_card(p, card_uid) == null:
				return []
			pending_search.clear()
			phase = search_return
			return activate(p, activation_uid, card_uid)
		# the chosen card leaves the hand for the graveyard (a normal discard)
		var discarded_card := _hand_card(p, card_uid)
		if discarded_card == null:
			return []
		players[p]["hand"].erase(discarded_card)
		players[p]["graveyard"].append(discarded_card)
		_move(discarded_card, "graveyard")
		var discards_left := int(pending_search.get("discards_left", 1)) - 1
		emit_event({ "type": "discard", "player": p, "uid": card_uid, "card_id": discarded_card.card_id })
		var discard_queue: Array = pending_search.get("discard_queue", [])
		if discards_left > 0 and not players[p]["hand"].is_empty():
			# a multi-card discard (Bob Veyr): the same screen opens again for the next card
			_open_hand_discard_pick(p, int(pending_search.get("source_uid", 0)), discards_left, discard_queue)
			return flush_events()
		if _open_next_queued_discard(int(pending_search.get("source_uid", 0)), discard_queue):
			return flush_events() # Soren: the other player's turn to discard
		pending_search.clear()
		phase = search_return
		check_state()
		stack_system().after_search()
		stack_system().settle()
		return flush_events()
	if pending_search.get("grave_copy_to_hand", false):
		if declined:
			pending_search.clear()
			phase = search_return
			emit_event({ "type": "search_decline", "player": p })
			check_state()
			stack_system().after_search()
			stack_system().settle()
			return flush_events()
		var original: Card = null
		for grave_card: Card in players[int(pending_search.get("grave_owner", p))]["graveyard"]:
			if grave_card.uid == card_uid:
				original = grave_card
				break
		if original == null:
			return []
		var created := Card.new(_uid(), original.card_id, p)
		players[p]["hand"].append(created)
		_move(created, "hand")
		if not pending_search.get("keep_cost", false):
			created.cost_zero_turn = turn
		last_search_took_card = true
		pending_search.clear()
		phase = search_return
		emit_event({ "type": "search_take", "player": p, "uid": created.uid, "card_id": created.card_id })
		check_state()
		stack_system().after_search()
		stack_system().settle()
		return flush_events()
	if pending_search.get("grave", false):
		if declined:
			# No card was taken; resolve the optional fallback before continuing.
			var fallback_card := String(pending_search.get("fallback_card", ""))
			pending_search.clear()
			phase = search_return
			emit_event({ "type": "search_decline", "player": p })
			_create_grave_to_hand_fallback(p, fallback_card)
			check_state()
			stack_system().after_search()
			stack_system().settle()
			return flush_events()
		# Moer + escolher: the card comes out of the graveyard; the others stay there
		var grave: Array = players[p]["graveyard"]
		var gi := -1
		for i in grave.size():
			if grave[i].uid == card_uid:
				gi = i
				break
		if gi < 0:
			return []
		var taken: Card = grave[gi]
		grave.remove_at(gi)
		if pending_search.get("banish_after_cast", false):
			taken.banish_after_cast = true # banished when this cast ends (see StackSystem)
		taken.cost_mod += int(pending_search.get("cost_increase", 0)) # Rebobinar: the copy that comes back may cost more
		players[p]["hand"].append(taken)
		_move(taken, "hand")
		pending_search.clear()
		phase = search_return
		emit_event({ "type": "search_take", "player": p, "uid": card_uid, "card_id": chosen["card_id"] })
		check_state() # resumes the triggers that waited for this choice
		stack_system().after_search()
		stack_system().settle()
		return flush_events()
	var deck: Array = players[p]["deck"]
	var rebuild_cost := int(pending_search.get("rebuild_artifact_cost", -1))
	var rebuilt := false
	if not declined:
		var found: Card = null
		for c: Card in deck:
			if c.uid == card_uid:
				found = c
				break
		if found == null:
			return []
		if rebuild_cost >= 0 and (not CardDB.is_artifact(CardDB.card(found.card_id)) or int(CardDB.card(found.card_id)["cost"]) != rebuild_cost):
			return []
		deck.erase(found)
		var fragment_receiver_uid := int(pending_search.get("attach_fragment_to", 0))
		if rebuild_cost >= 0:
			_place_relic(p, found)
			rebuilt = found.zone == "relics"
		elif fragment_receiver_uid != 0:
			# Partir-se: the Fragmento never reaches the hand, it is banished and attached to the unit the player chose
			players[p]["banished"].append(found)
			_move(found, "banished")
			emit_event({ "type": "ban", "player": p, "uid": found.uid })
			_give_fragment_with_health(fragment_receiver_uid, found.card_id, int(pending_search.get("attach_fragment_hp", 0)))
		else:
			players[p]["hand"].append(found)
			_move(found, "hand")
			# "discount": the card taken costs this much less (Vendedora de Grimório), same per-copy discount as a discount effect
			found.discount += int(pending_search.get("discount", 0))
			# "turn_discount": the card taken costs this much less only until the end of this turn. It stops at
			# "turn_discount_min_cost" (default 1, Sven; 0 lets the card become free, Desvelar o Arcano)
			var turn_discount_amount: int = int(pending_search.get("turn_discount", 0))
			if turn_discount_amount > 0:
				var cost_now := cost_of(p, found.data(), found)
				var lowest_cost: int = int(pending_search.get("turn_discount_min_cost", 1))
				found.turn_discount += clampi(turn_discount_amount, 0, maxi(cost_now - lowest_cost, 0))
		last_search_took_card = true
	var look: bool = pending_search.get("look", false)
	var top_search: bool = pending_search.has("to_bottom") # a search limited to the top N cards
	var reshuffle: bool = pending_search.get("shuffle", false)
	var stays_in_deck: bool = pending_search.get("stay_in_deck", false)
	var whiff := top_search and options.is_empty() # a top-N look where nothing was eligible
	var bottom_remaining: bool = (look or top_search) and not reshuffle and (not whiff or pending_search.get("bottom_on_miss", false))
	if stays_in_deck:
		pass # Dragar: the cards looked at were never taken out of the deck, so the ones not taken stay in place
	elif bottom_remaining:
		var not_taken: Array = []
		if top_search:
			not_taken = pending_search["to_bottom"]
		else:
			for c in options:
				not_taken.append(int(c["uid"]))
		var returned_cards: Array[Card] = []
		for uid in not_taken:
			if int(uid) == card_uid:
				continue
			for d: Card in deck:
				if d.uid == int(uid):
					deck.erase(d)
					returned_cards.append(d)
					break
		# the cards not taken go to the bottom of the deck as a block shuffled among itself, like on a table:
		# nobody chooses where each one goes, so there is no bias to exploit
		_shuffle(returned_cards)
		for returned in returned_cards:
			deck.push_front(returned)
	else:
		_shuffle(deck) # also the way out of a top-N look that found nothing: the player saw the cards, so the deck is shuffled
	# a look that found nothing offered no card, so there was nothing to decline: the log only says the deck was shuffled
	var nothing_was_offered := options.is_empty()
	var fallback_draw := int(pending_search.get("fallback_draw", 0))
	var conjured_receiver_uid := int(pending_search.get("attach_fragment_to", 0)) if nothing_was_offered else 0
	var conjured_card_id := String(pending_search.get("attach_fragment_card_id", ""))
	var conjured_health := int(pending_search.get("attach_fragment_hp", 0))
	pending_search.clear()
	phase = search_return
	if conjured_receiver_uid != 0:
		# Partir-se never whiffs: the 7 cards held no Fragmento, so one is conjured onto the chosen unit
		_give_fragment_with_health(conjured_receiver_uid, conjured_card_id, conjured_health)
	if declined and not nothing_was_offered:
		emit_event({ "type": "search_decline", "player": p })
	elif not declined:
		emit_event({ "type": "enter_from_deck" if rebuilt else "search_take", "player": p, "uid": card_uid, "card_id": chosen["card_id"] })
	if not stays_in_deck:
		emit_event(
			{ "type": "look_bottom" if bottom_remaining else "search_shuffle", "player": p }
		)
	if rebuilt:
		var context := EffectContext.new(self, p)
		EffectRegistry.parse({"action": "gain_battery", "target": "none", "amount": 1}).apply(context, 0)
	if nothing_was_offered and fallback_draw > 0:
		_draw(p, fallback_draw)
	check_state() # resumes the triggers that waited for this choice
	stack_system().after_search()
	stack_system().settle()
	return flush_events()

# ---------------------------------------------------------------- stack & combat (see systems/)


## Momentum cost of a spell/ability on the stack.
func stack_cost(item: Dictionary) -> int:
	return stack_system().stack_cost(item)


## Extra Momentum a counter must pay to hit stack item `sid` (-1 when out of reach).
func counter_extra(cd: Dictionary, sid: int) -> int:
	return stack_system().counter_extra(cd, sid)


func _resolve_stack() -> void:
	stack_system().resolve_stack()


func _counter(p: int, sid: int, include_targeted_triggers := false) -> void:
	stack_system().counter(p, sid, include_targeted_triggers)


## Real annulments only. A countering effect can remove an opposing stack item
## or an actual Ao Entrar through a Veto; a blocked summon alone isn't an ability.
func _announce_counter_succeeded(p: int, target_player: int, kind: String, spell_or_ability: bool) -> void:
	var event := GameEvent.new("counter_succeeded", p)
	event.data = {"enemy_spell_or_ability": p != target_player and spell_or_ability,
		"countered_player": target_player, "kind": kind}
	bus().emit(event)


## Pay-to-destroy first targets on the stack, then chooses a payment mode and a specific card.
func begin_destroy_payment(context: EffectContext, zone: String) -> void:
	var p := context.controller
	if phase == "search" or zone not in ["hand", "graveyard"]:
		return
	if not valid_targets(p, "any_unit", context.self_uid).has(context.chosen_target):
		return
	var options: Array = []
	for card: Card in players[p][zone]:
		options.append({"uid": card.uid, "card_id": card.card_id})
	if options.is_empty():
		return
	pending_search = {
		"player": p, "source_uid": context.self_uid, "source_card_id": context.source_id(),
		"cards": options, "destroy_payment": zone, "destroy_target": context.chosen_target,
		"discard_hand": zone == "hand", "grave": zone == "graveyard",
	}
	search_return = phase
	phase = "search"
	emit_event({"type": "search_reveal", "player": p, "source_uid": context.self_uid, "cards": options, "private": zone == "hand"})


func _finish_destroy_payment(p: int, card_uid: int) -> Array:
	var zone := String(pending_search["destroy_payment"])
	var source_uid := int(pending_search["source_uid"])
	var source_id := String(pending_search["source_card_id"])
	var target_uid := int(pending_search["destroy_target"])
	if valid_targets(p, "any_unit", source_uid).has(target_uid):
		var payer: Card = null
		for card: Card in players[p][zone]:
			if card.uid == card_uid:
				payer = card
				break
		if payer == null:
			return []
		players[p][zone].erase(payer)
		if zone == "hand":
			players[p]["graveyard"].append(payer)
			_move(payer, "graveyard")
			emit_event({"type": "discard", "player": p, "uid": card_uid, "card_id": payer.card_id})
		else:
			players[p]["banished"].append(payer)
			_move(payer, "banished")
			_emit_banish(payer, p, 0)
		var context := EffectContext.new(self, p)
		context.self_uid = source_uid
		context.source_card_id = source_id
		context.chosen_target = target_uid
		EffectRegistry.parse({"action": "destroy", "target": "any_unit"}).apply_to(context, target_uid)
	pending_search.clear()
	phase = search_return
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## A loose artifact resolves into its own unlimited zone, not a creature slot.
func _place_relic(p: int, c: Card, first_in_batch := true) -> void:
	players[p]["relics"].append(c)
	_move(c, "relics")
	# an artifact can be born protected (Escudo Supremo) or indestructible (Baluarte Santo)
	var printed_keywords: Array = CardDB.card(c.card_id).get("keywords", [])
	c.keywords = printed_keywords.filter(func(keyword): return keyword != "escudo_supremo")
	c.supreme_shield = printed_keywords.has("escudo_supremo")
	c.supreme_shield_expires = ""
	emit_event({ "type": "relic_enter", "player": p, "uid": c.uid, "card_id": c.card_id })
	var entered := GameEvent.new("artifact_entered", p, c)
	entered.data["first_in_batch"] = first_in_batch
	bus().emit(entered)


## An enchantment is a public permanent separate from artifacts and creature slots.
func _place_enchantment(p: int, c: Card) -> void:
	players[p]["enchantments"].append(c)
	_move(c, "enchantments")
	emit_event({ "type": "enchantment_enter", "player": p, "uid": c.uid, "card_id": c.card_id })


## True when a copy of `card_id` left p's field `turns` or fewer turns ago (the current turn counts as 0).
func relic_fell_within(p: int, card_id: String, turns: int) -> bool:
	var fall_turns: Dictionary = players[p].get("relic_fall_turns", { })
	return fall_turns.has(card_id) and turn - int(fall_turns[card_id]) <= turns


## Escudo Supremo: spends the holder's one charge. True when there was a charge to spend.
func spend_supreme_shield(holder: Card, source_uid := 0, spectral_opening := false) -> bool:
	if not holder.supreme_shield:
		return false
	holder.supreme_shield = false
	holder.supreme_shield_expires = ""
	emit_event({ "type": "supreme_shield_break", "uid": holder.uid, "src": source_uid, "spectral_opening": spectral_opening })
	return true


## Destroys a loose artifact and puts it in the graveyard.
func destroy_relic(c: Card) -> void:
	var p := c.owner
	if not players[p]["relics"].has(c):
		return
	players[p]["relics"].erase(c)
	players[p]["relic_fall_turns"][c.card_id] = turn
	players[p]["graveyard"].append(c)
	emit_event({ "type": "relic_destroyed", "player": p, "uid": c.uid, "card_id": c.card_id })
	_move(c, "graveyard")
	# Ao Morrer of a free-standing artifact (Baluarte Santo heals its Leader), same pattern as a dying unit
	var death_context := EffectContext.new(self, p, "on_death")
	death_context.self_uid = c.uid
	death_context.dying_card = c
	if not _chain_stopped():
		queue_trigger(PendingTrigger.new(c, c.effect_list(), death_context, "on_death"))


## Only an artifact that actually left as a sacrifice reaches this event (not ordinary destruction).
func record_artifact_sacrifice(artifact: Card) -> void:
	var p := artifact.owner
	var previous: Dictionary = players[p].get("artifact_sacrifice_turns", {})
	var first := int(previous.get(artifact.card_id, -1)) != turn
	previous[artifact.card_id] = turn
	players[p]["artifact_sacrifice_turns"] = previous
	emit_event({"type": "sacrifice", "player": p, "uid": artifact.uid, "card_id": artifact.card_id})
	var sacrificed := GameEvent.new("artifact_sacrificed", p, artifact)
	sacrificed.data["first_this_turn"] = first
	bus().emit(sacrificed)


## Permanently removes an enchantment without touching either creature slots or artifact lanes.
func destroy_enchantment(c: Card) -> void:
	var p := c.owner
	if not players[p]["enchantments"].has(c):
		return
	players[p]["enchantments"].erase(c)
	players[p]["graveyard"].append(c)
	emit_event({"type": "enchantment_destroyed", "player": p, "uid": c.uid, "card_id": c.card_id})
	_move(c, "graveyard")
	var effects := c.effect_list()
	if not _chain_stopped() and _has_trigger_effect(effects, "on_death"):
		var context := EffectContext.new(self, p, "on_death")
		context.self_uid = c.uid
		context.dying_card = c
		queue_trigger(PendingTrigger.new(c, effects, context, "on_death"))


## Exiles a free-standing artifact from the field: it never goes to the graveyard, so no Ao Morrer
## and no "fell recently" memory (unlike destroy_relic).
func banish_relic(c: Card, visual_group := 0) -> void:
	var p := c.owner
	if not players[p]["relics"].has(c):
		return
	players[p]["relics"].erase(c)
	players[p]["banished"].append(c)
	_move(c, "banished")
	_emit_banish(c, p, visual_group, true)


func _release_equipment(c: Card, unit_died := false) -> void:
	stack_system().detach_equipment(c, unit_died)


## Can p do anything right now besides passing?
func _has_play(p: int) -> bool:
	return stack_system().has_play(p)


## "PASSAR TUDO": p stops being asked for responses during the rest of the opponent's turn.
## Valid at any moment of the opponent's turn. If p is being asked right now, that window is passed too;
## otherwise the flag just waits for the opponent's next play. A stack that would kill p's Leader is never
## passed for them: the window stays open so p can still answer it.
func pass_rest_of_turn(p: int) -> Array:
	if phase not in ["main", "combat"] or p == active or skip_rest_of_turn[p]:
		return []
	skip_rest_of_turn[p] = true
	if p != priority or stack_system().stack_would_kill_leader(p):
		emit_event({ "type": "pass_all_on", "player": p })
		return flush_events()
	emit_event({ "type": "pass", "player": p })
	stack_system().pass_once()
	stack_system().settle()
	return flush_events()


## Takes "PASSAR TUDO" back: from now on p is asked for responses again. Windows already passed stay passed.
## A setting like set_auto_pass, so it is allowed at any moment.
func cancel_pass_rest_of_turn(p: int) -> Array:
	if not skip_rest_of_turn[p]:
		return []
	skip_rest_of_turn[p] = false
	emit_event({ "type": "pass_all_off", "player": p })
	return flush_events()


## Turns p's auto-pass on or off. Turning it on while p holds an unusable window passes it.
func set_auto_pass(p: int, on: bool) -> Array:
	auto_pass[p] = on
	if on:
		stack_system().settle()
	return flush_events()

# ---------------------------------------------------------------- internals


## ask: played from hand/Santuário, so a targeted Ao Entrar waits for its owner's pick
## (phase "enter_target") instead of resolving right away.
## slot: board position to enter at (0 = leftmost); -1 or past the end = rightmost. Position
## matters for adjacency (Armadura from neighbours, "random_enemy_and_adjacent", ...).
## respond: the unit was played (hand or Santuário), so its Ao Entrar goes on the stack as an item the
## opponent may answer with an Instantâneo (it cannot be countered) instead of resolving at once.
func _summon(
	p: int,
	c: Card,
	incarnation: bool,
	target: int,
	over: Dictionary = { },
	ask := false,
	slot := -1,
	respond := false,
	suppress_enter := false,
	summon_data: Dictionary = { },
) -> void:
	var uid := c.uid
	var card_id := c.card_id
	c.owner = p
	if consume_entry_interdiction(p, c.card_id, uid, "summon"):
		c.incarnation = incarnation or c.incarnation
		players[p]["graveyard"].append(c)
		_move(c, "graveyard", {"summon_interdicted": true})
		return # never occupied the board: no unit_entered, Ao Entrar, or Ao Morrer
	if c.is_token() and not bool(over.get("token", false)):
		over = over.duplicate()
		over["token"] = true
		if c.over.has("copied_base_cost"):
			over["copied_base_cost"] = c.over["copied_base_cost"]
	c.enter_board(incarnation or c.incarnation, over) # an Encarnação played back from the hand is still the Encarnação
	var cd := c.data()
	if summon_data.get("requiem", false) and cd.get("requiem_end_sacrifice", false):
		c.requiem_sacrifice_turn = turn

	_move(c, "board")
	insert_board_card(p, c, slot)
	var starting_counters := int(summon_data.get("starting_counters", 0))
	if starting_counters > 0:
		c.add_counters(starting_counters, String(summon_data.get("counter_source", "")))
	if summon_data.get("half_life", false):
		refresh_scaling()
		c.damage = floori(float(c.hp_total()) * 0.5)
	var entrance := { "type": "summon", "player": p, "uid": uid, "card_id": card_id }
	entrance.merge(summon_data)
	# If a copied token leaves in this same batch, only the event can give replay its exact face.
	if c.is_token() and not c.over.is_empty():
		entrance["token_over"] = c.over.duplicate(true)
	emit_event(entrance)
	# Listeners such as Alderion react to the exact unit that just entered, including summoned Plants.
	var entered := GameEvent.new("unit_entered", p, c)
	entered.data["is_token"] = c.is_token()
	entered.data["plant"] = CardDB.card(c.card_id).get("tribe", []).has("planta")
	bus().emit(entered)
	if CardDB.is_unit_artifact(cd):
		bus().emit(GameEvent.new("artifact_entered", p, c))
	# Leaders may react to their first token entering each turn. The card is already on the
	# board, so a passive buff can include the newly summoned token among its legal targets.
	if cd.get("token", false):
		_fire_leader_passive(p, "on_ally_token_summon", uid)
	if suppress_enter:
		return # suppress_enter: the unit is on the field but its own Ao Entrar does not run (an identical copy, summon_copy)
	if not respond and _has_enter_effects(cd.get("effects", [])):
		entering_queue.append({ "uid": uid }) # entered by an effect: settle() asks its target and stacks it in turn
		return
	_begin_enter(p, c, target, ask, respond)


## The Ao Entrar of the unit at the front of entering_queue starts (its target is asked, or it goes
## straight on the stack). Waits while the previous one from the queue is still on the stack.
## Returns true when it did something; units that already left the board are dropped.
func start_queued_enter() -> bool:
	if entering_queue.is_empty():
		return false
	if _entering_resume_depth >= 0 and stack.size() > _entering_resume_depth:
		return false
	_entering_resume_depth = -1
	while not entering_queue.is_empty():
		var queued: Dictionary = entering_queue.pop_front()
		var unit := find_unit(int(queued["uid"]))
		if unit == null:
			continue
		if queued.has("replay_owner") and (unit.owner != int(queued["replay_owner"]) or unit.is_silenced()):
			continue
		_entering_resume_depth = stack.size() if not entering_queue.is_empty() else -1
		_begin_enter(unit.owner, unit, 0, true, true)
		return true
	return false


## The unit c is on the board: its Ao Entrar asks for a target (ask) or runs with `target`;
## respond puts it on the stack instead of running it at once.
func _begin_enter(p: int, c: Card, target: int, ask: bool, respond: bool) -> void:
	if enter_is_suppressed(p):
		return
	var uid := c.uid
	var cd := c.data()
	if _has_enter_effects(cd.get("effects", [])) and consume_entry_interdiction(p, c.card_id, uid, "enter"):
		return
	var spec := enter_spec(cd)
	var enter_options: Array = affordable_aims(p, valid_targets(p, spec, uid, false, cd.get("effects", [])), 0, false) if spec != "" else []
	if _enter_pick_is_moot(p, cd.get("effects", [])):
		enter_options = [] # nothing would come of the pick, so it is not even asked
	# the unit itself as the only possible target is no real choice: it is picked without asking
	var only_itself: bool = enter_options.size() == 1 and enter_options[0] == uid
	if only_itself and target == 0:
		target = uid
	if ask and spec != "" and not enter_options.is_empty() and (not only_itself or _has_action(cd["effects"], "pay_to_destroy")):
		pending_enter = {
			"player": p,
			"uid": uid,
			"card_id": c.card_id,
			"spec": spec,
			"spec2": enter_second_spec(cd),
			"respond": respond,
			"required": bool(cd.get("enter_target_required", false)),
		}
		_enter_target_return = phase
		phase = "enter_target"
		emit_event({ "type": "enter_target", "player": p, "uid": uid, "card_id": c.card_id })
		return
	# "ally_unit" Ao Entrar with no chosen ally falls back to the unit itself
	if target == 0 and target_spec(cd["effects"]) == "ally_unit":
		target = uid
	_trigger_enter(p, c, cd["effects"], target, respond)


## True when an Ao Entrar pick can have no effect: a return that is only paid for by an earlier discounted draw
## (Naelys), while the deck has no card that draw could take. The pick is asked before the draw happens, so this checks the deck now.
func _enter_pick_is_moot(p: int, effects: Array) -> bool:
	if _has_action(effects, "pay_to_destroy") and players[p]["hand"].is_empty() and players[p]["graveyard"].is_empty():
		return true
	var draw_min_base_cost := -1
	for effect in effects:
		if effect.get("trigger", "") == "on_enter" and effect.get("action", "") == "draw_discounted":
			draw_min_base_cost = int(effect.get("min_base_cost", 0))
	if draw_min_base_cost < 0:
		return false
	var needs_the_draw := false
	for effect in effects:
		if effect.get("trigger", "") == "on_enter" and effect.get("needs_drawn_card", false):
			needs_the_draw = true
	if not needs_the_draw:
		return false
	for deck_card in players[p]["deck"]:
		if int(CardDB.card(deck_card.card_id)["cost"]) >= draw_min_base_cost:
			return false
	return true


## A temporary-orb Ao Entrar resolves directly; other Ao Entrar use their normal response window.
func _trigger_enter(p: int, c: Card, effects: Array, target: int, respond: bool, second_target := 0) -> void:
	if respond and _has_enter_effects(effects) and not _is_temporary_orb_ability(effects, "on_enter"):
		stack_system().push(p, "enter_trigger", c.uid, c.card_id, target, "instantaneo", second_target)
		return
	_announce(c, effects, "on_enter")
	run_enter_effects(_enter_context(p, c.uid, target, second_target), effects)


## Each spell arms its own one-use ward. These are public player state, so snapshots
## and previews keep the same number and ordering until the caster starts their next turn.
func arm_entry_interdiction(p: int, maximum: int) -> void:
	var wards: Array = players[p].get("entry_interdictions", [])
	wards.append(maxi(0, maximum))
	players[p]["entry_interdictions"] = wards
	emit_event({"type": "entry_interdiction_armed", "player": p, "left": wards.size(), "maximum": maximum})


## Cost means printed cost, not the amount paid (or zero for invocations by effects).
## Read-only eligibility is shared with the AI: the armed wards are public.
func entry_interdiction_index(enemy: int, card_id: String) -> int:
	var wards: Array = players[opponent(enemy)].get("entry_interdictions", [])
	if wards.is_empty():
		return -1
	var card := CardDB.card(card_id)
	if card.get("type", "") != "unit":
		return -1
	for i in wards.size():
		if int(card.get("cost", 0)) <= int(wards[i]):
			return i
	return -1


func consume_entry_interdiction(enemy: int, card_id: String, uid: int, kind: String) -> bool:
	var i := entry_interdiction_index(enemy, card_id)
	if i < 0:
		return false
	var p := opponent(enemy)
	var wards: Array = players[p]["entry_interdictions"]
	wards.remove_at(i)
	emit_event({"type": "entry_interdiction_spent", "player": p, "opponent": enemy,
		"left": wards.size(), "card_id": card_id, "uid": uid, "kind": kind})
	_announce_counter_succeeded(p, enemy, kind, kind == "enter")
	return true


## Runs a unit's Ao Entrar effects; a second time when its controller has a "double_enter" unit (Arauto Repeteco)
## on the board that is not the entering unit itself. The same chosen target is used, no new input is asked.
func run_enter_effects(context: EffectContext, effects: Array) -> void:
	if enter_is_suppressed(context.controller):
		return
	var doubled := has_doubler(context.controller, "double_enter", context.self_uid)
	_run_effects(context, effects)
	if doubled:
		if phase == "effect_choice":
			_effect_choice_continuations.append({ "context": context, "effects": effects, "fresh": true })
		else:
			_run_effects(context, effects)


func _has_enter_effects(effects: Array) -> bool:
	for e in effects:
		if (e.trigger if e is Effect else e.get("trigger", "")) == "on_enter":
			return true
	return false


## Tells the listening cards (Mestra do Gelo Frígido) that p cast a spell. The event's data says
## which essences and elements the spell has, one "essence_<id>" / "element_<id>": true fact each, for the "when" filter.
func _announce_spell_cast(p: int, spell: Card, cd: Dictionary, target := 0, target2 := 0) -> void:
	var player: Dictionary = players[p]
	if int(player["last_spell_cast_turn"]) != turn:
		player["spell_names_cast_this_turn"] = {}
	player["last_spell_cast_turn"] = turn
	var names: Dictionary = player["spell_names_cast_this_turn"]
	names[spell.card_id] = true
	_emit_spell_event("spell_cast", p, spell, cd, target, target2)


## Each current-turn card ID counts once; an echo of a spell does not add a name.
func distinct_spell_names_cast(p: int, exclude_card_id := "") -> int:
	var player: Dictionary = players[p]
	if int(player["last_spell_cast_turn"]) != turn:
		return 0
	var names: Dictionary = player["spell_names_cast_this_turn"]
	return names.size() - int(names.has(exclude_card_id))


## Tells the listening cards that p's spell has just finished resolving (it was not countered and did not fizzle).
## Unlike spell_cast, which fires when the spell goes on the stack, the spell's effects already happened by now.
func _announce_spell_resolved(p: int, spell: Card, cd: Dictionary) -> void:
	_apply_maestria(p)
	_emit_spell_event("spell_resolved", p, spell, cd)


## Maestria grows only units already on its caster's board. It is a keyword, not a Condicional.
func _apply_maestria(p: int) -> void:
	const STAT_GAIN := 1
	for unit: Card in (players[p]["board"] as Array).duplicate():
		if not has_kw(unit, "maestria"):
			continue
		unit.temp_atk += STAT_GAIN
		unit.temp_hp += STAT_GAIN
		unit.record_stat_change(unit.card_id, "end_turn", {"atk": STAT_GAIN, "hp": STAT_GAIN})
		emit_event({"type": "buff", "uid": unit.uid, "atk": STAT_GAIN, "hp": STAT_GAIN, "keywords": [], "keyword": "maestria"})


func _emit_spell_event(event_type: String, p: int, spell: Card, cd: Dictionary, target := 0, target2 := 0) -> void:
	var event := GameEvent.new(event_type, p, spell)
	if event_type == "spell_cast":
		event.data["cast_target"] = target
		event.data["cast_target2"] = target2
	# Cast listeners need the caster-relative turn and the actual card speed.
	event.data["quick_spell"] = speed_of(cd) in ["rapido", "instantaneo"]
	event.data["off_turn"] = active != p
	for essence_id in CardDB.essences_of(cd):
		event.data["essence_" + String(essence_id)] = true
	for element_id in CardDB.elements_of(cd):
		event.data["element_" + String(element_id)] = true
	bus().emit(event)


## Context for a unit's Ao Entrar effects; `target` is the ally the player chose (0 if none).
func _enter_context(p: int, uid: int, target: int, second_target := 0) -> EffectContext:
	var context := EffectContext.new(self, p, "on_enter")
	context.self_uid = uid
	context.chosen_target = target
	context.second_target = second_target
	return context


## Tells the UI that unit c's `trigger` went off, so it can show where the effects that
## follow come from. A shout alone is cosmetic and uses its own cinematic, without the
## generic trigger pop and sound.
## A card that heard an event (a "listen" effect) is the source of what it does, not the card that
## caused the event, so it is announced too, under the name "condicional", unless it is still in hand or deck:
## those are hidden, and announcing it would show the opponent the card. Says whether it announced.
func _announce(c: Card, effects: Array, trigger: String) -> bool:
	var has_non_shout_effect := false
	for e in effects:
		var entry_trigger: String = e.trigger if e is Effect else e.get("trigger", "")
		if entry_trigger != trigger:
			continue
		var entry_action: String = e.action if e is Effect else e.get("action", "")
		if entry_action != "shout":
			has_non_shout_effect = true
			break
	if not has_non_shout_effect:
		return false
	var is_listen := trigger.begins_with(Effect.LISTEN_PREFIX)
	if is_listen and c.zone in ["hand", "deck"]:
		return false
	var shown_trigger := _trigger_display_key(effects, trigger, "condicional")
	emit_event({ "type": "trigger", "uid": c.uid, "player": c.owner, "card_id": c.card_id, "trigger": shown_trigger })
	return true


func _trigger_display_key(effects: Array, trigger: String, listener_fallback: String) -> String:
	if not trigger.begins_with(Effect.LISTEN_PREFIX):
		return trigger
	if not effects.is_empty():
		var entry: Dictionary = effects[0].raw if effects[0] is Effect else effects[0]
		var display_trigger := CardDB.display_trigger_id(entry)
		if not display_trigger.is_empty():
			return display_trigger
	return listener_fallback


## Tells the UI that the card running `context` yells `text` (an effect's "shout"). Cosmetic only.
func _announce_shout(context: EffectContext, text: String, style := "") -> void:
	var shouting_card := find_card(context.self_uid)
	if shouting_card == null:
		return
	emit_event(
		{
			"type": "shout",
			"uid": shouting_card.uid,
			"player": shouting_card.owner,
			"card_id": shouting_card.card_id,
			"text": text,
			"style": style,
		}
	)


## Fires a unit's own trigger. Depth-capped so on_damaged / on_survive_damage chains cannot loop forever.
func fire_trigger(c: Card, trigger: String, other_uid: int = 0, event_data: Dictionary = { }) -> void:
	if c == null:
		return
	var event := GameEvent.new(trigger, c.owner, c)
	event.other_uid = other_uid
	event.data = event_data
	bus().emit(event)


## Gatilhos (cards.json "triggers"): on_play, on_enter, on_death, before_attack, on_attack, on_challenge,
## on_challenged, on_damaged, on_survive_damage, on_hit_leader, on_deal_combat_damage, on_turn_start, on_turn_end (owner's turn
## only), on_any_turn_start, on_any_turn_end (every turn). "constante" never fires
## here: it is continuous and handled by refresh_scaling.
## other_uid is the opposing unit in combat triggers (challenged unit, attacker, damage source).
func _run_effects(context: EffectContext, effects: Array, resume := false) -> void:
	if not resume:
		context.shielded_uids.clear() # a repeated run (Arauto Repeteco) is a new application
		context.shielded_this_effect.clear()
		context.last_drawn_card = null
	for index in effects.size():
		var entry = effects[index]
		# entries are Effect objects (raw card dictionaries are parsed on the fly)
		var effect: Effect = entry if entry is Effect else EffectRegistry.parse(entry)
		if _chain_stopped():
			return
		if context.trigger != "" and effect.trigger != context.trigger:
			continue
		if context.trigger == "" and effect.listen != "":
			continue # listening effects only run when their event happens
		if effect.is_static() or effect.action == "cost_reduction":
			continue
		if effect.condition != null and not effect.condition.check(context):
			continue
		if effect.shout != "":
			_announce_shout(context, effect.shout, effect.shout_style)
		if effect.target.hits_one_at_a_time():
			# one hit at a time: nothing else resolves in between (deaths and their Ao Morrer wait for check_state)
			for hit in effect.target.hit_count(context, effect):
				for target_uid in effect.target.resolve_hit(context, effect):
					effect.apply_to(context, target_uid)
		else:
			var targets := effect.target.resolve(context, effect)
			var previous_group := context.banish_visual_group
			if effect.action == "banish" and effect.target is GroupTarget and targets.size() > 1:
				_banish_visual_serial += 1
				context.banish_visual_group = _banish_visual_serial
			for target_uid in targets:
				effect.apply_to(context, target_uid)
			context.banish_visual_group = previous_group
		context.shielded_uids.append_array(context.shielded_this_effect)
		context.shielded_this_effect.clear()
		if phase == "effect_choice":
			var remaining := effects.slice(index + 1)
			if not remaining.is_empty():
				_effect_choice_continuations.push_front({ "context": context, "effects": remaining })
			return
		if effect.opens_choice() and effect.trigger == context.trigger:
			if phase == "search":
				queued_choices.append({ "effect": effect, "context": context }) # waits for the choice that is open now
			elif choice_is_due(effect):
				effect.open_choice(context)


## False when a choice must be skipped: "only_if_search_took" means it happens only if the deck search
## before it in the same effect list ended with the player taking a card (Peça Sobressalente's discard).
func choice_is_due(effect: Effect) -> bool:
	return last_search_took_card or not effect.raw.get("only_if_search_took", false)


## Effects a card has while it sits in the deck ("deck_effects": [{trigger, if, action}]).
## "summon_self": that copy leaves the deck and enters its owner's board (no shuffle, nothing is
## drawn). Optional "cost" is paid on entry; "battery_first" allows Bateria before orbs.
## If the fee cannot be paid, or the board is full, the copy stays in the deck.
func _fire_deck_effects(p: int, trigger: String) -> void:
	for c in players[p]["deck"].duplicate():
		for e in CardDB.card(c.card_id).get("deck_effects", []):
			if e.get("trigger", "") != trigger:
				continue
			if not _deck_effect_condition_holds(p, e, trigger):
				continue
			var fee := int(e.get("cost", 0))
			var battery_first := bool(e.get("battery_first", false))
			if e.get("action", "") == "summon_self" and players[p]["deck"].has(c) and (c.is_token() or has_free_slot(p)) and budget(p, battery_first) >= fee:
				_pay(p, fee, battery_first)
				players[p]["deck"].erase(c)
				emit_event({ "type": "enter_from_deck", "player": p, "uid": c.uid, "card_id": c.card_id })
				_summon(p, c, false, 0)


func _deck_effect_condition_holds(p: int, deck_effect: Dictionary, trigger: String) -> bool:
	var condition := ConditionRegistry.parse(deck_effect.get("if", ""))
	return condition == null or condition.check(EffectContext.new(self, p, trigger))


## What the "summon_self" cards sitting in p's deck are about to do at the end of p's turn, for the deck pile
## to show (Rusco). One entry per such card: {"uid", "card_id", "fee", "battery_first", "state", "missing"}.
## state: "waiting" (the condition isn't met yet, or it isn't p's turn), "ready" (it enters when the turn ends)
## or "blocked" (the condition is met but the entry can't happen right now; "missing" says why: "momentum" or "room").
## Reads the same rules as _fire_deck_effects, so what the player sees is what will happen.
func deck_summon_watches(p: int) -> Array:
	var watches: Array = []
	for c in players[p]["deck"]:
		if c.card_id.is_empty(): # Network snapshots hide the deck.
			continue
		for e in CardDB.card(c.card_id).get("deck_effects", []):
			if e.get("trigger", "") != "on_turn_end" or e.get("action", "") != "summon_self":
				continue
			var fee := int(e.get("cost", 0))
			var battery_first := bool(e.get("battery_first", false))
			var state := "waiting"
			var missing := ""
			if p == active and phase != "over" and _deck_effect_condition_holds(p, e, "on_turn_end"):
				if budget(p, battery_first) < fee:
					state = "blocked"
					missing = "momentum"
				elif not c.is_token() and not has_free_slot(p):
					state = "blocked"
					missing = "room"
				else:
					state = "ready"
			watches.append({ "uid": c.uid, "card_id": c.card_id, "fee": fee, "battery_first": battery_first, "state": state, "missing": missing })
	return watches


func _begin_search(p: int, e: Dictionary, source_uid: int, fragment_receiver_uid := 0) -> void:
	if phase == "search":
		return
	last_search_took_card = false
	var matches: Array = []
	# "top": N looks only at the N cards on top of the deck (the top is the back of the array);
	# without it the whole deck is searched, which is only for very narrow filters (a single named card)
	var top_only := int(e.get("top", 0)) > 0
	var searched: Array = players[p]["deck"]
	if top_only:
		var deck_size: int = searched.size()
		searched = searched.slice(maxi(deck_size - int(e["top"]), 0), deck_size)
	for c in searched:
		# the filter keys (essence, element, max_cost, type, card_ids, tribe, tribe_any...) are shared with "summon_from"
		if not CardFilter.matches(c.card_id, e):
			continue
		# every copy that is really in the deck is listed, like cards laid out on a table
		matches.append({ "uid": c.uid, "card_id": c.card_id })
	# a search that finds nothing still shows the player the cards looked at (the top N or the whole deck, like
	# on a table), so it opens the choice with no eligible card: the only way out is to shuffle the deck
	var looked_but_found_nothing := matches.is_empty() and not searched.is_empty()
	if matches.is_empty() and not looked_but_found_nothing:
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		if not top_only:
			_shuffle(searched)
			emit_event({ "type": "search_shuffle", "player": p })
		if fragment_receiver_uid != 0:
			# Partir-se never whiffs: with an empty deck the Fragmento is conjured
			_give_fragment_with_health(fragment_receiver_uid, String(e.get("card_ids", [""])[0]), int(e.get("attach_fragment_hp", 0)))
		# "fallback_draw": the consolation prize when nothing matched, so the spell is never a dead card (Recado Urgente)
		if int(e.get("fallback_draw", 0)) > 0:
			_draw(p, int(e["fallback_draw"]))
		return
	# "deck_search": the options are private to the searcher; the opponent only learns the card that was taken (search_take)
	pending_search = {
		"player": p,
		"source_uid": source_uid,
		"cards": matches,
		"deck_search": true,
		"deck_search_optional": bool(e.get("optional", false)),
		"discount": int(e.get("discount", 0)),
		"turn_discount": int(e.get("turn_discount", 0)),
		"turn_discount_min_cost": int(e.get("turn_discount_min_cost", 1)),
		"fallback_draw": int(e.get("fallback_draw", 0)),
	}
	if e.has("rebuild_artifact_cost"):
		pending_search["rebuild_artifact_cost"] = int(e["rebuild_artifact_cost"])
	if fragment_receiver_uid != 0:
		pending_search["attach_fragment_to"] = fragment_receiver_uid # the card taken is banished onto this unit, not put in hand
		pending_search["attach_fragment_card_id"] = String(e.get("card_ids", [""])[0])
		pending_search["attach_fragment_hp"] = int(e.get("attach_fragment_hp", 0))
	# every card looked at, topmost first; "cards" holds only the eligible ones, so the UI can show the rest dimmed
	var looked_cards: Array = []
	for index in range(searched.size() - 1, -1, -1):
		looked_cards.append({ "uid": searched[index].uid, "card_id": searched[index].card_id })
	pending_search["looked_cards"] = looked_cards
	if top_only:
		# the cards looked at but not taken go to the bottom of the deck instead of a shuffle
		var looked_uids: Array = []
		for c: Card in searched:
			looked_uids.append(c.uid)
		pending_search["to_bottom"] = looked_uids
		pending_search["bottom_on_miss"] = bool(e.get("bottom_on_miss", false))
		pending_search["looked"] = searched.size()
	else:
		# the whole deck is laid out in its order; the deck is shuffled afterwards
		pending_search["whole_deck"] = true
	search_return = phase
	phase = "search"
	emit_event(
		{
			"type": "search_reveal",
			"player": p,
			"source_uid": source_uid,
			"cards": matches,
			"private": true,
			"looked": pending_search.get("looked", 0),
		}
	)
	if looked_but_found_nothing:
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })


## The player picks one card from their own hand to discard to the graveyard.
## Uses the same choice screen as the overdraw discard; the options are private to the owner.
## `p` is the player who discards. When it is the opponent of the card's controller (Calvin Sem-Face), an empty hand
## does nothing and says nothing: the "nothing to discard" notice belongs to the controller's own searches.
func _begin_hand_discard(p: int, source_uid: int, silent_when_empty := false) -> void:
	if phase == "search":
		return
	if players[p]["hand"].is_empty():
		if not silent_when_empty:
			emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	search_return = phase
	phase = "search"
	_open_hand_discard_pick(p, source_uid, 1)


## Soren ("discard_if_over"): each player holding MORE than `limit` cards discards `amount` of them, the controller first.
## The players still waiting for their turn travel in `discard_queue` inside pending_search.
func _begin_discard_if_over(p: int, limit: int, amount: int, source_uid: int) -> void:
	if phase == "search":
		return
	var discard_queue: Array = [
		{ "player": p, "limit": limit, "amount": amount },
		{ "player": opponent(p), "limit": limit, "amount": amount },
	]
	search_return = phase
	phase = "search"
	if not _open_next_queued_discard(source_uid, discard_queue):
		phase = search_return # nobody held more than the limit


## Opens the discard screen for the next player in `discard_queue` who holds more cards than their limit.
## Returns false (and opens nothing) when nobody in the queue has to discard.
func _open_next_queued_discard(source_uid: int, discard_queue: Array) -> bool:
	var waiting: Array = discard_queue.duplicate()
	while not waiting.is_empty():
		var next_entry: Dictionary = waiting.pop_front()
		var next_player := int(next_entry["player"])
		if players[next_player]["hand"].size() > int(next_entry["limit"]):
			_open_hand_discard_pick(next_player, source_uid, int(next_entry["amount"]), waiting)
			return true
	return false


## Shows the hand-discard screen; `discards_left` cards still have to be discarded in this sequence.
## `discard_queue` (Soren) lists the other players who discard after this one finishes.
func _open_hand_discard_pick(p: int, source_uid: int, discards_left: int, discard_queue: Array = []) -> void:
	var options: Array = []
	for c: Card in players[p]["hand"]:
		options.append({ "uid": c.uid, "card_id": c.card_id })
	pending_search = { "player": p, "source_uid": source_uid, "cards": options, "discard_hand": true, "discards_left": discards_left }
	if not discard_queue.is_empty():
		pending_search["discard_queue"] = discard_queue
	emit_event({ "type": "discard_pick", "player": p, "source_uid": source_uid })


## Bob Veyr ("enemy_hand_bottom"): the player looks at the opponent's hand and may send one card of it to the bottom of
## the opponent's deck. If it was a unit, the player then discards `discard_if_unit` cards of their own; `discard_cost`
## (Vesper) is a price paid for ANY card sent, on top of that (as many as they have in hand).
## `exclude_type` (Vesper: "unit") keeps cards of that type from being picked, but they are still shown in the look.
## `cost_increase` (Cornélia Aldrovane, "enemy_hand_tax") swaps the outcome: the picked card stays in the hand but costs that much more
## for as long as it stays there (a negative per-copy discount, so it ends when the card is played or leaves the hand).
## `only_type` (Rex Farejador: "spell") is the opposite of `exclude_type`: only cards of that type can be picked.
## `destination` "graveyard" (Seraphina Volkov, Vesper) discards the picked card to its owner's graveyard instead of the deck bottom.
func _begin_enemy_hand_bottom(
	p: int,
	discard_if_unit: int,
	source_uid: int,
	exclude_type := "",
	discard_cost := 0,
	cost_increase := 0,
	only_type := "",
	destination := "deck_bottom",
) -> void:
	if phase == "search":
		return
	var options: Array = []
	var looked_cards: Array = []
	for c: Card in players[opponent(p)]["hand"]:
		c.revealed_in_hand = true
		looked_cards.append({ "uid": c.uid, "card_id": c.card_id })
		var card_type: String = CardDB.card(c.card_id)["type"]
		var allowed: bool = (exclude_type == "" or card_type != exclude_type) and (only_type == "" or card_type == only_type)
		if allowed:
			options.append({ "uid": c.uid, "card_id": c.card_id })
	if looked_cards.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = {
		"player": p,
		"source_uid": source_uid,
		"cards": options,
		"hand_bottom": true,
		"discard_if_unit": discard_if_unit,
		"discard_cost": discard_cost,
		"cost_increase": cost_increase,
		"destination": destination,
	}
	if exclude_type != "" or only_type != "":
		pending_search["looked_cards"] = looked_cards # the UI shows every card, the pickable ones glow
		pending_search["exclude_type"] = exclude_type
		pending_search["only_type"] = only_type
	search_return = phase
	phase = "search"
	emit_event({ "type": "hand_bottom_pick", "player": p, "source_uid": source_uid })


## The answer to the screen above: uid 0 takes no card; otherwise the picked card goes to the bottom of its owner's deck
## (the FRONT of the array: draws pop the back) and a unit makes the player discard.
func _finish_enemy_hand_bottom(p: int, card_uid: int, declined: bool) -> Array:
	var foe := opponent(p)
	var discards_for_unit := int(pending_search.get("discard_if_unit", 0))
	var discards_for_any := int(pending_search.get("discard_cost", 0))
	var source_uid := int(pending_search.get("source_uid", 0))
	var sent_to_bottom: Card = null
	var cost_increase := int(pending_search.get("cost_increase", 0))
	if not declined and cost_increase > 0:
		var taxed := _hand_card(foe, card_uid)
		if taxed == null:
			return []
		taxed.discount -= cost_increase
		emit_event(
			{ "type": "hand_cost_up", "player": p, "owner": foe, "uid": card_uid, "card_id": taxed.card_id, "amount": cost_increase }
		)
	elif not declined:
		sent_to_bottom = _hand_card(foe, card_uid)
		if sent_to_bottom == null:
			return []
		players[foe]["hand"].erase(sent_to_bottom)
		if pending_search.get("destination", "deck_bottom") == "graveyard":
			players[foe]["graveyard"].append(sent_to_bottom)
			_move(sent_to_bottom, "graveyard")
			emit_event({ "type": "discard", "player": foe, "uid": card_uid, "card_id": sent_to_bottom.card_id })
		else:
			players[foe]["deck"].push_front(sent_to_bottom)
			_move(sent_to_bottom, "deck")
			emit_event({ "type": "hand_bottom", "player": p, "owner": foe, "uid": card_uid, "card_id": sent_to_bottom.card_id })
	else:
		emit_event({ "type": "search_decline", "player": p })
	var discards := 0
	if sent_to_bottom != null:
		discards = discards_for_any
		if CardDB.card(sent_to_bottom.card_id)["type"] == "unit":
			discards += discards_for_unit
	var price_is_due: bool = discards > 0
	if price_is_due and not players[p]["hand"].is_empty():
		_open_hand_discard_pick(p, source_uid, discards)
		return flush_events()
	pending_search.clear()
	phase = search_return
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## Wendell Comportão ("hand_to_bottom"): the player may put ONE card of their own hand at the bottom of their own deck.
## If they do, they draw `draw_after` cards (a loot that never shrinks the hand). Declining (uid 0) does nothing and draws nothing.
## The hand is private to its owner, like the discard screen.
func _begin_own_hand_bottom(p: int, draw_after: int, source_uid: int, discard_instead := false) -> void:
	if phase == "search":
		return
	if players[p]["hand"].is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	var options: Array = []
	for c: Card in players[p]["hand"]:
		options.append({ "uid": c.uid, "card_id": c.card_id })
	pending_search = { "player": p, "source_uid": source_uid, "cards": options, "own_hand_bottom": true, "draw_after": draw_after }
	if discard_instead:
		pending_search["own_hand_discard"] = true
	search_return = phase
	phase = "search"
	emit_event({ "type": "discard_pick" if discard_instead else "own_hand_bottom_pick", "player": p, "source_uid": source_uid })


## The answer to the screen above: the picked card goes to the bottom of the deck (the FRONT of the array: draws pop the back),
## then the player draws. Choosing nothing ends the effect without drawing.
func _finish_own_hand_bottom(p: int, card_uid: int, declined: bool) -> Array:
	var draw_after := int(pending_search.get("draw_after", 1))
	if declined:
		emit_event({ "type": "search_decline", "player": p })
	else:
		var sent_to_bottom := _hand_card(p, card_uid)
		if sent_to_bottom == null:
			return []
		players[p]["hand"].erase(sent_to_bottom)
		if pending_search.get("own_hand_discard", false):
			players[p]["graveyard"].append(sent_to_bottom)
			_move(sent_to_bottom, "graveyard")
			emit_event({ "type": "discard", "player": p, "uid": card_uid, "card_id": sent_to_bottom.card_id })
		else:
			players[p]["deck"].push_front(sent_to_bottom)
			_move(sent_to_bottom, "deck")
			emit_event({ "type": "own_hand_bottom", "player": p, "uid": card_uid, "card_id": sent_to_bottom.card_id })
		pending_search.clear()
		phase = search_return
		_draw(p, draw_after)
		check_state()
		stack_system().after_search()
		stack_system().settle()
		return flush_events()
	pending_search.clear()
	phase = search_return
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## Queima de Arquivo ("discard_hand_all"): every card in the player's hand goes to the graveyard (a normal discard, not a banish).
func _discard_whole_hand(p: int) -> void:
	var hand: Array = players[p]["hand"]
	var discarded_cards: Array = hand.duplicate()
	hand.clear()
	for discarded_card: Card in discarded_cards:
		players[p]["graveyard"].append(discarded_card)
		_move(discarded_card, "graveyard")
		emit_event({ "type": "discard", "player": p, "uid": discarded_card.uid, "card_id": discarded_card.card_id })


## Censo de Baixas ("enemy_sacrifice_pick"): player `p` (the OPPONENT of the card's controller) sacrifices one unit they control.
## No units: nothing happens. Exactly one unit: it is sacrificed without asking. Otherwise `p` picks on the search screen
## (the options are public board units, so nothing is hidden from the other seat).
func _begin_enemy_sacrifice(p: int, source_uid: int) -> void:
	var board_units: Array = players[p]["board"]
	if board_units.is_empty():
		return
	if board_units.size() == 1:
		_sacrifice_unit(p, board_units[0])
		return
	if phase == "search":
		return
	var options: Array = []
	for unit: Card in board_units:
		options.append({ "uid": unit.uid, "card_id": unit.card_id })
	pending_search = { "player": p, "source_uid": source_uid, "cards": options, "sacrifice_pick": true }
	search_return = phase
	phase = "search"
	emit_event({ "type": "sacrifice_pick", "player": p, "source_uid": source_uid })


## Every sacrifice goes through here: lethal damage plus the mark that tells the Aliado Morre it causes that the
## unit was sacrificed (filter "dying_sacrificed"). The death itself is settled later by _move_dead_units.
func kill_as_sacrifice(unit: Card, lethal_damage: int) -> bool:
	if _save_unit_with_survival_ward(unit, "sacrifice"):
		return false
	unit.sacrificed = true
	unit.damage = lethal_damage
	return true


## The unit dies as a sacrifice: lethal damage and a "sacrifice" event; the death itself is settled by check_state.
func _sacrifice_unit(owner_player: int, victim: Card) -> void:
	if kill_as_sacrifice(victim, victim.hp_total()):
		emit_event({ "type": "sacrifice", "player": owner_player, "uid": victim.uid })


## The answer to the screen above: the chosen unit (it must be on the picker's own board) is sacrificed.
func _finish_enemy_sacrifice(p: int, card_uid: int) -> Array:
	var victim := find_unit(card_uid)
	if victim == null or victim.owner != p:
		return []
	pending_search.clear()
	phase = search_return
	_sacrifice_unit(p, victim)
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## The player picks a unit card (of `rarity`; "" = any) from their own hand; it enters the board
## for free and is banished at the end of the turn. The options are private to the owner.
## The pick is optional: choose_search with uid 0 declines it.
func _begin_hand_summon(p: int, rarity: String, source_uid: int) -> void:
	if phase == "search":
		return
	var options: Array = []
	for c: Card in players[p]["hand"]:
		var card_data := CardDB.card(c.card_id)
		if card_data["type"] == "unit" and (c.is_token() or has_free_slot(p)) and (rarity == "" or CardDB.canonical_rarity(String(card_data.get("rarity", ""))) == CardDB.canonical_rarity(rarity)):
			options.append({ "uid": c.uid, "card_id": c.card_id })
	if options.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = { "player": p, "source_uid": source_uid, "cards": options, "hand_summon": true }
	search_return = phase
	phase = "search"
	emit_event({ "type": "hand_summon_pick", "player": p, "source_uid": source_uid })


## Offers every copy of `card_id` in the graveyard (just one entry per copy); the pick goes to the
## hand marked to be banished after its next cast.
func _begin_grave_retrieve(p: int, wanted_ids: Array, source_uid: int) -> void:
	if phase == "search":
		return
	var options: Array = []
	for c in players[p]["graveyard"]:
		if wanted_ids.has(c.card_id):
			options.append({ "uid": c.uid, "card_id": c.card_id })
	if options.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = { "player": p, "source_uid": source_uid, "cards": options, "grave": true, "banish_after_cast": true }
	search_return = phase
	phase = "search"
	emit_event({ "type": "search_reveal", "player": p, "source_uid": source_uid, "cards": options })


## Rebobinar ("grave_to_hand"): offers the cards of the graveyard that pass the effect's card filter; the player takes ONE
## to the hand (it may cost `cost_increase` more from now on) or none. The graveyard is public, so the options are too.
func _begin_grave_to_hand(p: int, e: Dictionary, source_uid: int) -> void:
	if phase == "search":
		return
	var options: Array = []
	for c: Card in players[p]["graveyard"]:
		if CardFilter.matches(c.card_id, e):
			options.append({ "uid": c.uid, "card_id": c.card_id })
	var fallback_card := String(e.get("fallback_card", ""))
	if options.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		_create_grave_to_hand_fallback(p, fallback_card)
		return
	pending_search = {
		"player": p,
		"source_uid": source_uid,
		"cards": options,
		"grave": true,
		"grave_optional": bool(e.get("optional_pick", true)),
		"cost_increase": int(e.get("cost_increase", 0)),
	}
	if not fallback_card.is_empty():
		pending_search["fallback_card"] = fallback_card
	search_return = phase
	phase = "search"
	emit_event({ "type": "search_reveal", "player": p, "source_uid": source_uid, "cards": options })


func _create_grave_to_hand_fallback(p: int, card_id: String) -> void:
	if card_id.is_empty():
		return
	var effect := EffectRegistry.parse({"action": "add_card", "target": "none", "card": card_id, "to": "hand"})
	effect.apply_to(EffectContext.new(self, p, ""), 0)


func _thorson_eligible(card: Card) -> bool:
	var cd := CardDB.card(card.card_id)
	return cd.get("type", "") == "spell" and CardDB.has_essence(cd, "tormenta") and int(cd["cost"]) <= 4


func begin_thorson_imprint(context: EffectContext) -> void:
	var p := context.controller
	var options: Array = []
	for card: Card in players[p]["graveyard"]:
		if _thorson_eligible(card):
			options.append({"uid": card.uid, "card_id": card.card_id})
	if options.is_empty():
		return
	pending_search = {"player": p, "source_uid": context.self_uid, "cards": options, "thorson_imprint": true, "grave_owner": p}
	search_return = phase
	phase = "search"
	emit_event({"type": "search_reveal", "player": p, "source_uid": context.self_uid, "cards": options})


func _finish_thorson_imprint(p: int, card_uid: int) -> Array:
	var original: Card = null
	for card: Card in players[p]["graveyard"]:
		if card.uid == card_uid and _thorson_eligible(card):
			original = card
			break
	if original == null:
		return []
	var source := find_unit(int(pending_search["source_uid"]))
	pending_search.clear()
	phase = search_return
	players[p]["graveyard"].erase(original)
	players[p]["banished"].append(original)
	_move(original, "banished")
	_emit_banish(original, p, 0)
	if source != null and source.owner == p:
		source.over["thorson_remembered_spell"] = original.card_id
	var copy := Card.new(_uid(), original.card_id, p, "exile")
	_arm_next_upkeep_banish(copy)
	copy.over["thorson_exiled_spell"] = true
	copy.banish_after_cast = true
	players[p]["exile"].append(copy)
	emit_event({"type": "exile", "player": p, "uid": copy.uid, "card_id": copy.card_id})
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


func _thorson_choice_targets(p: int, option: Dictionary) -> Array:
	var cd := CardDB.card(String(option["thorson_spell"]))
	var second: bool = option.get("second", false)
	var first := int(option.get("first_target", 0))
	var spec := second_spec(cd) if second else card_spec(cd)
	var out: Array = []
	for target: int in valid_targets(p, spec, 0, false, [] if second else cd.get("effects", [])):
		if second and target == first and not cd.get("same_target_ok", false):
			continue
		if spec == "enemy_stack" and counter_extra(cd, target) < 0:
			continue
		if not _thorson_affordable(p, cd, first if second else target, target if second else 0):
			continue
		if not second and second_spec(cd) != "" and _thorson_choice_targets(p, {
			"thorson_spell": option["thorson_spell"], "first_target": target, "second": true,
		}).is_empty():
			continue
		out.append(target)
	return out


func _thorson_affordable(p: int, cd: Dictionary, target: int, target2: int) -> bool:
	var tax := repulsao_tax(p, [target, target2] if not cd.has("extra_cost") else [target])
	var extra := maxi(0, counter_extra(cd, target)) if card_spec(cd) == "enemy_stack" else 0
	return tax <= budget(p, _battery_pays_card(cd)) and tax + extra <= budget(p, _battery_pays_card(cd), cd)


func offer_thorson_spell(context: EffectContext, first_target := 0, second := false) -> void:
	var source := find_unit(context.self_uid)
	if source == null or not combat_system().declared_attackers.has(source.uid):
		return
	var spell_id := String(source.over.get("thorson_remembered_spell", ""))
	if spell_id.is_empty():
		return
	var cd := CardDB.card(spell_id)
	if is_play_restricted(context.controller, cd) or not play_condition_met(context.controller, cd):
		return
	var spec := second_spec(cd) if second else card_spec(cd)
	var needs_second := not second and second_spec(cd) != ""
	if spec == "" and needs_second:
		offer_thorson_spell(context, 0, true)
		return
	var effect := {
		"action": "thorson_spell", "mode": "pick_second" if needs_second else "cast",
		"target": spec if spec != "" else "none", "first_target": first_target, "second": second,
	}
	var title := "Escolher segundo alvo" if second else "Lançar %s" % cd["name"]
	var option := {
		"title": title, "detail": String(cd.get("text", "")), "effects": [effect],
		"thorson_spell": spell_id, "first_target": first_target, "second": second,
	}
	begin_effect_choice(context, {
		"skip_if_only_pass": true,
		"options": [option, {"title": "Não lançar", "skip": true, "effects": [{"action": "shout", "target": "none"}]}],
	})


func cast_thorson_spell(context: EffectContext, effect: Dictionary) -> void:
	var source := find_unit(context.self_uid)
	if source == null or source.owner != context.controller or not combat_system().declared_attackers.has(source.uid):
		return
	var p := context.controller
	var spell_id := String(source.over.get("thorson_remembered_spell", ""))
	if spell_id.is_empty():
		return
	var cd := CardDB.card(spell_id)
	var second: bool = effect.get("second", false)
	var spec := card_spec(cd)
	var spec2 := second_spec(cd)
	var target := int(effect["first_target"]) if second else (context.chosen_target if spec != "" else 0)
	var target2 := context.chosen_target if second else 0
	if spec != "" and not _thorson_choice_targets(p, {"thorson_spell": spell_id}).has(target):
		return
	if spec2 != "" and not _thorson_choice_targets(p, {"thorson_spell": spell_id, "first_target": target, "second": true}).has(target2):
		return
	if not _thorson_affordable(p, cd, target, target2):
		return
	var tax := repulsao_tax(p, [target, target2] if not cd.has("extra_cost") else [target])
	var paid := tax + (maxi(0, counter_extra(cd, target)) if spec == "enemy_stack" else 0)
	var paid_momentum := _pay(p, paid, _battery_pays_card(cd), cd, tax)
	if tax > 0:
		emit_event({"type": "repulsao_paid", "player": p, "amount": tax})
	if cd.has("extra_cost"):
		_pay_extra_cost(cd["extra_cost"], target2)
		if phase == "over":
			return
	var uid := _uid()
	combat_system().thorson_block_damage[source.uid] = true
	_note_card_played(p, cd, paid_momentum)
	emit_event({"type": "play", "player": p, "uid": uid, "card_id": spell_id, "source_uid": source.uid, "target": target, "target2": target2, "cost": paid})
	_announce_spell_cast(p, Card.new(uid, spell_id, p, "stack"), cd, target, 0 if cd.has("extra_cost") else target2)
	stack_system().push(p, "card", uid, spell_id, target, speed_of(cd), target2, false, {"virtual": true, "source_uid": source.uid, "thorson_repeat": true})


## Offers the matching cards in p's graveyard; the pick creates a fresh hand copy and leaves the original behind.
func _grave_copy_options(p: int, e: Dictionary) -> Array:
	var options: Array = []
	for c: Card in players[p]["graveyard"]:
		if CardFilter.matches(c.card_id, e):
			options.append({ "uid": c.uid, "card_id": c.card_id })
	return options


func _begin_grave_copy_to_hand(p: int, e: Dictionary, source_uid: int) -> void:
	if phase == "search":
		return
	last_search_took_card = false
	var grave_owner := opponent(p) if e.get("enemy_graveyard", false) else p
	var options := _grave_copy_options(grave_owner, e)
	if options.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = {
		"player": p, "source_uid": source_uid, "cards": options, "grave_copy_to_hand": true,
		"grave_owner": grave_owner, "keep_cost": bool(e.get("keep_cost", false)),
		"grave_optional": bool(e.get("optional_pick", true)),
	}
	search_return = phase
	phase = "search"
	emit_event({ "type": "search_reveal", "player": p, "source_uid": source_uid, "cards": options })


## The opponent's graveyard is public. Collect the choices before moving any cards.
## Each seat may keep exactly two public permanents. The options are rebuilt after the
## first pick, so a pair always includes equipment. No card moves until both seats decide.
func _inventory_options(p: int, first_uid := 0) -> Array:
	var equipped: Array = []
	var creatures: Array = []
	for bearer: Card in players[p]["board"]:
		if CardDB.is_unit_artifact(bearer.data()):
			creatures.append({"uid": bearer.uid, "card_id": bearer.card_id, "inventory_kind": "creature"})
	# Borrowing a creature does not transfer ownership of its equipment.
	for side: int in [p, opponent(p)]:
		for bearer: Card in players[side]["board"]:
			for worn: Card in bearer.equipped_cards:
				if worn.owner == p and CardDB.is_artifact(worn.data()):
					equipped.append({"uid": worn.uid, "card_id": worn.card_id, "inventory_kind": "equipped", "bearer_id": bearer.card_id})
	if first_uid == 0:
		return equipped + creatures if not equipped.is_empty() and equipped.size() + creatures.size() >= 2 else []
	var first_is_equipped := equipped.any(func(option): return int(option["uid"]) == first_uid)
	var next := equipped + creatures if first_is_equipped else equipped
	return next.filter(func(option): return int(option["uid"]) != first_uid)


func _begin_artifact_inventory(source_uid: int) -> void:
	var previous_phase := phase
	if not _open_inventory_pick(active, source_uid, false, []):
		if not _open_inventory_pick(opponent(active), source_uid, true, []):
			_destroy_inventory_artifacts(source_uid)
			return
	search_return = previous_phase


func _open_inventory_pick(p: int, source_uid: int, last_seat: bool, saved: Array) -> bool:
	var options := _inventory_options(p)
	if options.is_empty():
		return false
	pending_search = {
		"player": p, "source_uid": source_uid, "cards": options, "inventory_artifacts": true,
		"inventory_last_seat": last_seat, "inventory_saved": saved,
	}
	phase = "search"
	emit_event({"type": "artifact_inventory_pick", "player": p})
	return true


func _finish_inventory_pick(p: int, uid: int) -> Array:
	var source_uid := int(pending_search["source_uid"])
	var first_uid := int(pending_search.get("inventory_first_uid", 0))
	var saved: Array = pending_search["inventory_saved"]
	if uid != 0:
		var options := _inventory_options(p, first_uid)
		if not options.any(func(option): return int(option["uid"]) == uid):
			return []
		if first_uid == 0:
			pending_search["inventory_first_uid"] = uid
			pending_search["cards"] = _inventory_options(p, uid)
			var options_with_first: Array = pending_search["cards"].duplicate()
			for option: Dictionary in options:
				if int(option["uid"]) == uid:
					options_with_first.push_front(option)
					break
			pending_search["looked_cards"] = options_with_first
			emit_event({"type": "artifact_inventory_pick", "player": p})
			return flush_events()
		saved.append_array([first_uid, uid])
	if not pending_search["inventory_last_seat"] and _open_inventory_pick(opponent(p), source_uid, true, saved):
		return flush_events()
	pending_search.clear()
	phase = search_return
	# Save equipment first, even if its bearer is also saved. Unchosen gear comes loose
	# when a saved bearer leaves, and is still part of the ensuing destruction.
	for saved_uid: int in saved:
		var gear := find_equip_artifact(saved_uid)
		if gear == null or gear.zone != "equipped":
			continue
		var bearer := equipment_carrier(gear)
		if bearer != null:
			stack_system().unlink_equipment(bearer, gear)
			players[gear.owner]["hand"].append(gear)
			_move(gear, "hand")
			emit_event({"type": "return_to_hand", "uid": gear.uid, "player": gear.owner, "card_id": gear.card_id})
	for saved_uid: int in saved:
		var creature := find_unit(saved_uid)
		if creature != null:
			return_to_hand(creature)
	_destroy_inventory_artifacts(source_uid)
	emit_event({"type": "artifact_inventory_complete"})
	check_state()
	stack_system().after_search()
	if stack.is_empty() and phase in ["main", "combat"] and not summon_window:
		priority = stack_system().window_owner()
	stack_system().settle()
	return flush_events()


func _destroy_inventory_artifacts(source_uid: int) -> void:
	var gear: Array[Card] = []
	var creatures: Array[Card] = []
	for p in [active, opponent(active)]:
		for loose: Card in players[p]["relics"]:
			gear.append(loose)
		for bearer: Card in players[p]["board"]:
			if CardDB.is_unit_artifact(bearer.data()):
				creatures.append(bearer)
			for worn: Card in bearer.equipped_cards:
				if CardDB.is_artifact(worn.data()):
					gear.append(worn)
	# Remove grants before marking artifact creatures dead: breaking equipment on a
	# lethally damaged bearer can normally raise it to 1 HP. No effects resolve between groups.
	for artifact: Card in gear:
		if not artifact.has_kw("indestrutivel"):
			break_artifact(artifact)
	var context := EffectContext.new(self, active, "on_enter")
	context.self_uid = source_uid
	var destroy := EffectRegistry.parse({"action": "destroy", "target": "none"})
	for creature: Card in creatures:
		destroy.apply(context, creature.uid)


func _begin_enemy_grave_banish(p: int, source_uid: int, amount: int, leader_heal: int, either := false, wear := 0) -> void:
	if phase == "search" or amount <= 0:
		return
	var options := _grave_copy_options(opponent(p), {})
	if either:
		for option: Dictionary in options:
			option["owner"] = opponent(p)
		for option: Dictionary in _grave_copy_options(p, {}):
			option["owner"] = p
			options.append(option)
	if options.is_empty():
		return
	pending_search = {
		"player": p, "source_uid": source_uid, "cards": options,
		"enemy_grave_banish": mini(amount, options.size()), "leader_heal": fixed_leader_heal_amount(opponent(p), leader_heal),
		"either_grave": either, "banish_source_wear": wear,
		"picked_uids": [],
	}
	search_return = phase
	phase = "search"
	emit_event({"type": "search_reveal", "player": p, "source_uid": source_uid, "cards": options.duplicate()})


func _finish_enemy_grave_banish(p: int, card_uid: int) -> Array:
	var options: Array = pending_search["cards"]
	var index := options.find_custom(func(option: Dictionary) -> bool: return int(option["uid"]) == card_uid)
	if index < 0:
		return []
	var picked: Array = pending_search["picked_uids"]
	picked.append(card_uid)
	options.remove_at(index)
	var remaining := int(pending_search["enemy_grave_banish"]) - 1
	if remaining > 0 and not options.is_empty():
		pending_search["enemy_grave_banish"] = remaining
		# The local table and the server both require an event to publish the new selection state.
		emit_event({"type": "grave_banish_pick", "player": p, "uid": card_uid})
		return flush_events()

	var enemy := opponent(p)
	var leader_heal := int(pending_search["leader_heal"])
	var source_uid := int(pending_search["source_uid"])
	var source := find_card(source_uid)
	var wear := int(pending_search.get("banish_source_wear", 0))
	var grave_owners := [enemy, p] if pending_search.get("either_grave", false) else [enemy]
	pending_search.clear()
	phase = search_return
	var targets: Array[Card] = []
	for seat in grave_owners:
		for c: Card in players[seat]["graveyard"]:
			if picked.has(c.uid):
				targets.append(c)
	for c: Card in targets:
		players[c.owner]["graveyard"].erase(c)
		players[c.owner]["banished"].append(c)
		_move(c, "banished")
		_emit_banish(c, c.owner, 0)
	if not targets.is_empty() and leader_heal > 0:
		_heal_leader(enemy, leader_heal, "", source)
	if not targets.is_empty() and wear > 0:
		var source_artifact := find_equip_artifact(source_uid)
		if source_artifact != null:
			lose_durability(source_artifact, wear)
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()
## Offers the cards just milled (public: they are in the graveyard); one goes to the hand.
func _begin_grave_pick(p: int, milled: Array, source_uid: int) -> void:
	if phase == "search":
		return
	var options: Array = []
	for c in milled:
		for g in players[p]["graveyard"]:
			if g.uid == c.uid:
				options.append({ "uid": c.uid, "card_id": c.card_id })
				break
	if options.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = { "player": p, "source_uid": source_uid, "cards": options, "grave": true }
	search_return = phase
	phase = "search"
	emit_event({ "type": "search_reveal", "player": p, "source_uid": source_uid, "cards": options })

# ---------------------------------------------------------------- "summon_from" (see SummonFromEffect)


## True when the card is a unit that passes the effect's card filter (only units can be summoned).
func _summon_from_accepts(card_id: String, e: Dictionary) -> bool:
	return CardDB.card(card_id)["type"] == "unit" and CardFilter.matches(card_id, e)


## True when the effect looks through the WHOLE deck (neither "top" nor "reveal_until"): the deck is shuffled afterwards.
func _summon_from_scans_whole_deck(e: Dictionary) -> bool:
	return String(e.get("source", "deck")) == "deck" and int(e.get("top", 0)) <= 0 and not bool(e.get("reveal_until", false))


## The cards a "summon_from" can bring in, and (deck only) every card looked at on the way, topmost first.
## Returns {"matches": Array[Card], "looked": Array[Card]}.
func _summon_from_candidates(p: int, e: Dictionary) -> Dictionary:
	var source := String(e.get("source", "deck"))
	var matches: Array = []
	var looked: Array = []
	if source != "deck":
		for c: Card in players[p][source]:
			if _summon_from_accepts(c.card_id, e):
				matches.append(c)
		return { "matches": matches, "looked": looked }
	var window := int(e.get("top", 0))
	var reveal_until := bool(e.get("reveal_until", false))
	var whole_deck := _summon_from_scans_whole_deck(e)
	var seen: Dictionary = { }
	var deck: Array = players[p]["deck"]
	# the top of the deck is the back of the array
	for index in range(deck.size() - 1, -1, -1):
		if window > 0 and looked.size() >= window:
			break
		var c: Card = deck[index]
		looked.append(c)
		if not _summon_from_accepts(c.card_id, e):
			continue
		# a whole-deck look lists each different card once
		if whole_deck:
			if seen.has(c.card_id):
				continue
			seen[c.card_id] = true
		matches.append(c)
		if reveal_until:
			break
	return { "matches": matches, "looked": looked }


## A card the "summon_from" picked leaves its zone and enters the board for free.
## `ask`: lets the player choose the targets of its Ao Entrar (off for a random pick, which resolves in the middle of an effect).
func _summon_from_zone(p: int, card: Card, source: String, banish_at_turn_end: bool, ask: bool) -> void:
	players[p][source].erase(card)
	if source == "hand":
		emit_event({ "type": "hand_summon", "player": p, "uid": card.uid, "card_id": card.card_id })
	elif source == "graveyard":
		card.uid = _uid() # back on the board as a new instance
		emit_event({ "type": "revive", "player": p, "card_id": card.card_id })
	else:
		emit_event({ "type": "enter_from_deck", "player": p, "uid": card.uid, "card_id": card.card_id })
	_summon(p, card, false, 0, { }, ask)
	if banish_at_turn_end:
		card.banish_at_turn_end = true # set after entering, because enter_board resets it


## The deck cards looked at but not summoned: a shuffled trip to the bottom of the deck (the order of the
## top is never learned) or to the graveyard. A whole-deck look just reshuffles the deck.
func _dispose_summon_leftover(p: int, mode: String, looked: Array, summoned: Card, shuffle_after: bool) -> void:
	var deck: Array = players[p]["deck"]
	if shuffle_after:
		_shuffle(deck)
		emit_event({ "type": "search_shuffle", "player": p })
		return
	var leftover: Array = []
	for c: Card in looked:
		if c != summoned:
			leftover.append(c)
	if leftover.is_empty():
		return
	_shuffle(leftover)
	if mode == "graveyard":
		var milled_ids: Array = []
		for c: Card in leftover:
			deck.erase(c)
			players[p]["graveyard"].append(c)
			_move(c, "graveyard")
			milled_ids.append(c.card_id)
		emit_event({ "type": "mill", "player": p, "cards": milled_ids })
	else:
		for c: Card in leftover:
			deck.erase(c)
			deck.push_front(c)
		emit_event({ "type": "look_bottom", "player": p })


## "summon_from" with "pick": "random": a random matching card enters at once, no choice.
func summon_from_random(p: int, e: Dictionary, source_uid: int) -> void:
	var found := _summon_from_candidates(p, e)
	var matches: Array = found["matches"]
	if not has_free_slot(p):
		matches = matches.filter(func(c: Card) -> bool: return c.is_token())
		if matches.is_empty():
			emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
			return
	var summoned: Card = null
	if not matches.is_empty():
		summoned = matches[rng.randi_range(0, matches.size() - 1)]
		_summon_from_zone(p, summoned, String(e.get("source", "deck")), bool(e.get("banish_at_turn_end", false)), false)
	else:
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
	_dispose_summon_leftover(p, String(e.get("leftover", "bottom")), found["looked"], summoned, _summon_from_scans_whole_deck(e))


## "summon_from" with "pick": "choose": offers the matching cards; the controller picks one (or none) and it enters the board.
## Uses the same choice screen as the searches; the options are private unless they come from the graveyard.
func _begin_summon_from(p: int, e: Dictionary, source_uid: int) -> void:
	if phase == "search":
		return
	var source := String(e.get("source", "deck"))
	var found := _summon_from_candidates(p, e)
	var matches: Array = found["matches"]
	if not has_free_slot(p):
		matches = matches.filter(func(c: Card) -> bool: return c.is_token())
		if matches.is_empty():
			emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
			return
	var looked: Array = found["looked"]
	var shuffle_after := _summon_from_scans_whole_deck(e)
	var leftover_mode := String(e.get("leftover", "bottom"))
	if matches.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		# nothing was offered, so nothing was shown: the deck keeps its order
		# (only a public mill or a whole-deck shuffle still happens)
		if leftover_mode != "bottom" or shuffle_after:
			_dispose_summon_leftover(p, leftover_mode, looked, null, shuffle_after)
		return
	var options: Array = []
	for c: Card in matches:
		options.append({ "uid": c.uid, "card_id": c.card_id })
	var looked_uids: Array = []
	for c: Card in looked:
		looked_uids.append(c.uid)
	pending_search = {
		"player": p,
		"source_uid": source_uid,
		"cards": options,
		"summon_from": true,
		"summon_required": bool(e.get("required", false)),
		"source": source,
		"banish_at_turn_end": bool(e.get("banish_at_turn_end", false)),
		"leftover": leftover_mode,
		"leftover_uids": looked_uids,
		"shuffle_after": shuffle_after,
	}
	# the same flags the other pickers use, so the choice screen and the network masking treat the zone's privacy right
	if source == "hand":
		pending_search["hand_summon"] = true
	elif source == "graveyard":
		pending_search["grave"] = true
	else:
		pending_search["deck_search"] = true
		# a top-N window and a "reveal_until" both show everything that was looked at, topmost first (the unfit cards
		# dimmed): a card is only sent to the bottom of the deck after the controller has seen it
		if int(e.get("top", 0)) > 0 or bool(e.get("reveal_until", false)):
			var looked_cards: Array = []
			for c: Card in looked:
				looked_cards.append({ "uid": c.uid, "card_id": c.card_id })
			pending_search["looked"] = looked.size()
			pending_search["looked_cards"] = looked_cards
	search_return = phase
	phase = "search"
	emit_event(
		{
			"type": "search_reveal",
			"player": p,
			"source_uid": source_uid,
			"cards": options,
			"private": source != "graveyard",
			"looked": pending_search.get("looked", 0),
		}
	)


## The controller answered a "summon_from" choice: card_uid 0 summons nothing.
func _finish_summon_from(p: int, card_uid: int) -> Array:
	var pending: Dictionary = pending_search.duplicate()
	if card_uid == 0 and pending.get("summon_required", false):
		return []
	var source: String = pending["source"]
	var summoned: Card = null
	if card_uid != 0:
		var offered := false
		for option in pending["cards"]:
			if int(option["uid"]) == card_uid:
				offered = true
				break
		if offered:
			for c: Card in players[p][source]:
				if c.uid == card_uid:
					summoned = c
					break
		if summoned == null or (not summoned.is_token() and not has_free_slot(p)):
			return []
	pending_search.clear()
	phase = search_return
	if summoned != null:
		_summon_from_zone(p, summoned, source, bool(pending["banish_at_turn_end"]), true)
	else:
		emit_event({ "type": "search_decline", "player": p })
	var looked: Array = []
	for c: Card in players[p]["deck"]:
		if pending["leftover_uids"].has(c.uid):
			looked.append(c)
	_dispose_summon_leftover(p, String(pending["leftover"]), looked, summoned, bool(pending["shuffle_after"]))
	check_state() # resumes the triggers that waited for this choice
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## Unit cards in p's graveyard a "revive_pick" could bring back (one entry per different card).
func revive_options(p: int, max_cost := 99) -> Array:
	var options: Array = []
	var seen: Dictionary = { }
	for c: Card in players[p]["graveyard"]:
		var cd := CardDB.card(c.card_id)
		if cd["type"] != "unit" or int(cd.get("cost", 0)) > max_cost or seen.has(c.card_id):
			continue
		seen[c.card_id] = true
		options.append({ "uid": c.uid, "card_id": c.card_id })
	return options


## Offers the unit cards of p's graveyard; the chosen card leaves it and enters the board
## (Ossuário Sem Fundo). Uses the same choice screen as the searches.
func _begin_revive_pick(p: int, max_cost: int, source_uid: int) -> void:
	if phase == "search":
		return
	var options := revive_options(p, max_cost)
	if options.is_empty() or not has_free_slot(p):
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = { "player": p, "source_uid": source_uid, "cards": options, "revive": true }
	search_return = phase
	phase = "search"
	emit_event({ "type": "search_reveal", "player": p, "source_uid": source_uid, "cards": options })


## Private look at the top `n` cards: only the owner sees them (StateView hides them from
## the other seat); the one taken is revealed by search_take, the rest go to the bottom (or, with "shuffle", the deck is shuffled).
func _begin_look(p: int, n: int, source_uid: int, reshuffle: bool = false) -> void:
	if phase == "search":
		return
	var deck: Array = players[p]["deck"]
	var top: Array = []
	for i in range(deck.size() - 1, maxi(deck.size() - n, 0) - 1, -1): # top of the deck is the back
		top.append({ "uid": deck[i].uid, "card_id": deck[i].card_id })
	if top.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = { "player": p, "source_uid": source_uid, "cards": top, "look": true, "shuffle": reshuffle }
	search_return = phase
	phase = "search"
	emit_event({ "type": "look_top", "player": p, "source_uid": source_uid, "cards": top })


## "scry" (Vislumbrar / Garimpar): the owner privately sees the top `n` cards, then chooses which of them leave the deck
## (`send_to` "bottom" or "graveyard") and in which order the others go back on top. Answered with resolve_scry.
func _begin_scry(p: int, n: int, send_to: String, source_uid: int) -> void:
	if phase == "search":
		return
	var deck: Array = players[p]["deck"]
	var top: Array = []
	for i in range(deck.size() - 1, maxi(deck.size() - n, 0) - 1, -1): # top of the deck is the back
		top.append({ "uid": deck[i].uid, "card_id": deck[i].card_id })
	if top.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = { "player": p, "source_uid": source_uid, "cards": top, "look": true, "scry": true, "send_to": send_to }
	search_return = phase
	phase = "search"
	emit_event({ "type": "look_top", "player": p, "source_uid": source_uid, "cards": top })


## Answer to a scry: `away_uids` leave the deck, `top_uids` go back on top (first = the new top card).
## Together they must be exactly the cards that were looked at.
func resolve_scry(p: int, away_uids: Array, top_uids: Array) -> Array:
	if phase != "search" or p != decider() or not pending_search.get("scry", false):
		return []
	var looked_uids: Array = []
	for looked in pending_search["cards"]:
		looked_uids.append(int(looked["uid"]))
	var answered: Array = away_uids + top_uids
	if answered.size() != looked_uids.size():
		return []
	for uid in looked_uids:
		if not answered.has(int(uid)):
			return []
	var source_uid: int = int(pending_search.get("source_uid", 0))
	var send_to: String = String(pending_search.get("send_to", "bottom"))
	var cycle_name := String(pending_search.get("provision_cycle_name", ""))
	pending_search.clear()
	phase = search_return
	var deck: Array = players[p]["deck"]
	var looked_cards: Dictionary = { }
	for card: Card in deck:
		if looked_uids.has(card.uid):
			looked_cards[card.uid] = card
	for card in looked_cards.values():
		deck.erase(card)
	for i in range(top_uids.size() - 1, -1, -1):
		deck.append(looked_cards[int(top_uids[i])])
	var sent_ids: Array = []
	for uid in away_uids:
		var sent: Card = looked_cards[int(uid)]
		sent_ids.append(sent.card_id)
		if send_to == "graveyard":
			players[p]["graveyard"].append(sent)
			_move(sent, "graveyard")
		else:
			deck.push_front(sent)
	emit_event({ "type": "scry_done", "player": p, "source_uid": source_uid, "looked": looked_uids.size(), "away": away_uids.size(), "send_to": send_to })
	if send_to == "graveyard" and not sent_ids.is_empty():
		emit_event({ "type": "mill", "player": p, "cards": sent_ids })
	if not cycle_name.is_empty():
		_cycle_provision(p, cycle_name)
	check_state()
	stack_system().after_search()
	stack_system().settle()
	return flush_events()


## Retired selection endpoint. New cards never open a Reservoir choice.
const RESERVOIR_PICK_BOTTOM := -1

func _begin_reservoir_look(_p: int, _source_uid: int) -> void:
	pass


## "look_bottom" (Dragar): `shown` cards drawn at random from the bottom `window` cards of the deck are looked at
## privately, like a top look; the one taken goes to the hand (revealed to everyone by search_take) and the others
## stay exactly where they were in the deck ("stay_in_deck").
func _begin_look_bottom(p: int, shown: int, window: int, source_uid: int) -> void:
	if phase == "search":
		return
	var deck: Array = players[p]["deck"]
	var bottom_cards: Array = [] # the bottom of the deck is the front of the array
	for i in mini(window, deck.size()):
		bottom_cards.append(deck[i])
	_shuffle(bottom_cards)
	var options: Array = []
	for i in mini(shown, bottom_cards.size()):
		options.append({ "uid": bottom_cards[i].uid, "card_id": bottom_cards[i].card_id })
	if options.is_empty():
		emit_event({ "type": "search_empty", "player": p, "source_uid": source_uid })
		return
	pending_search = {
		"player": p,
		"source_uid": source_uid,
		"cards": options,
		"look": true,
		"from_bottom": true,
		"stay_in_deck": true,
	}
	search_return = phase
	phase = "search"
	emit_event({ "type": "look_top", "player": p, "source_uid": source_uid, "cards": options, "from_bottom": true })


## Returns damage actually dealt. source is the dealing unit or null.
## Armadura a unit really has: its own (printed + buffs), plus the "graveyard_armor" it counts
## itself, the "tribe_aura" Armadura of its allies, and "adjacent_armor" from the allies
## standing right next to it on the board (the board order is the order the units were played).
## The adjacent Armadura is a text Constante, so a Contador Exagerado doubles it.
func armor_of(c: Card) -> int:
	# the default cap of 5 applies to the final total; a card with "ignores_armor_cap" (Tharox) skips it
	return Card.capped_armor(uncapped_armor_of(c), card_of(c))


## The Armadura sum before the default cap (see armor_of).
func uncapped_armor_of(c: Card) -> int:
	var total := c.armor_total() + graveyard_armor_of(c)
	if players[c.owner]["board"].has(c):
		total += tribe_aura_bonus(c).z + armor_aura_bonus(c)
		for effect: Dictionary in card_of(c).get("effects", []):
			if effect.get("trigger", "") == "constante" and effect.get("action", "") == "sediment_armor":
				total += int(c.trigger_counts.get("sedimento", 0)) * constants_multiplier(c.owner)
	var board: Array = players[c.owner]["board"]
	var index := board.find(c)
	if index < 0:
		return total
	var adjacent_total := 0
	for neighbour_index in [index - 1, index + 1]:
		if neighbour_index >= 0 and neighbour_index < board.size():
			adjacent_total += int(card_of(board[neighbour_index]).get("adjacent_armor", 0))
	return total + adjacent_total * constants_multiplier(c.owner)


## An allied enchantment may give a flat Armadura bonus to every creature, including tokens.
func armor_aura_bonus(c: Card, sources_out: Array = []) -> int:
	var total := 0
	for charm: Card in players[c.owner]["enchantments"]:
		for effect: Dictionary in card_of(charm).get("effects", []):
			if effect.get("trigger", "") == "constante" and effect.get("action", "") == "armor_aura":
				var granted := int(effect.get("armor", 0)) * constants_multiplier(c.owner)
				total += granted
				sources_out.append({"source": charm.card_id, "armor": granted})
	return total


## Damage a unit takes from one hit of `amount` after its Armadura: reduced, but never below 1
## (a hit of 0 stays 0).
func damage_after_armor(c: Card, amount: int) -> int:
	if amount <= 0:
		return 0
	var graveyard_reduction := graveyard_damage_reduction_of(c, amount)
	if graveyard_reduction >= 0:
		return graveyard_reduction
	return maxi(1, amount - armor_of(c))


func has_aimed_dodge(unit: Card) -> bool:
	return unit.aimed_dodge_turn == turn and unit.dodge_turn != turn and has_kw(unit, "esquiva")


func deal_damage(t: int, amount: int, source: Card, shot_origin_uid := 0, context: EffectContext = null) -> int:
	return _deal_damage_internal(t, amount, source, false, "", false, shot_origin_uid, context)


func deal_combat_damage(target_uid: int, amount: int, source: Card, spectral_opening := false) -> int:
	return _deal_damage_internal(target_uid, amount, source, false, "", true, 0, null, false, spectral_opening)


## Fight damage keeps its creature source but is never a combat hit.
func deal_fight_damage(target_uid: int, amount: int, source: Card) -> int:
	return _deal_damage_internal(target_uid, amount, source, false, "", false, 0, null, true)


## Periodic damage is already an applied status, so its damage bypasses Armadura, Escudo and
## Escudo Mágico. Indestrutível remains the stronger protection and still prevents it.
func _deal_dot_damage(t: int, amount: int, dot_id: String) -> int:
	return _deal_damage_internal(t, amount, null, true, dot_id)


## Santa Maria Helena: the first damage instance to her Leader each turn is reduced by 3,
## but the hit itself can never be reduced below 1. This applies before other Leader modifiers.
func _apply_leader_damage_guard(p: int, amount: int, src_uid: int) -> int:
	for c: Card in players[p]["board"]:
		var reduction := int(c.data().get("leader_damage_reduction", 0))
		if reduction <= 0 or c.leader_damage_guard_turn == turn:
			continue
		c.leader_damage_guard_turn = turn
		var reduced := maxi(1, amount - reduction)
		var prevented := amount - reduced
		if prevented > 0:
			emit_event({ "type": "leader_guard", "uid": c.uid, "amount": prevented, "src": src_uid })
		return reduced
	return amount


## Consumes the redirect armed on `t` (if any) and returns the uid that takes the hit instead. Periodic damage and
## Fadiga are never redirected; a redirect whose protector left the board lapses and the hit stays where it was.
func _take_damage_redirect(t: int, damage_kind: String) -> int:
	if damage_redirects.is_empty() or damage_kind != "" or _suffering_fatigue:
		return t
	for i in damage_redirects.size():
		var redirect: Dictionary = damage_redirects[i]
		if int(redirect["protected"]) != t:
			continue
		damage_redirects.remove_at(i)
		var protector_uid := int(redirect["to"])
		if protector_uid != t and find_unit(protector_uid) != null:
			emit_event({ "type": "damage_redirected", "uid": t, "to": protector_uid })
			return protector_uid
		return t
	return t


func link_noncombat_damage(protector: Card, protected: Card) -> void:
	if protector == null or protected == null or protected == protector or protected.owner != protector.owner:
		return
	damage_links[protector.uid] = protected.uid
	emit_event({ "type": "damage_redirect_armed", "uid": protected.uid, "to": protector.uid })


## Redirect at most once. Normal protections apply to the new recipient.
func _take_noncombat_damage_link(t: int) -> int:
	if damage_links.is_empty() or t <= 0 or _suffering_fatigue:
		return t
	var protected := find_unit(t)
	if protected == null:
		return t
	for key: Variant in damage_links:
		if int(damage_links[key]) != t:
			continue
		var protector := find_unit(int(key))
		if protector != null and protector.owner == protected.owner and hp_left(protector) > 0:
			emit_event({ "type": "damage_redirected", "uid": t, "to": protector.uid })
			return protector.uid
	return t


## Parede Falsa: combat damage dealt by a unit of the opponent of a player whose reflect is up lands on its own Leader instead.
func _reflect_combat_damage(t: int, source: Card) -> int:
	if not combat_damage or source == null or combat_reflect_owners.is_empty():
		return t
	if not combat_reflect_owners.has(opponent(source.owner)):
		return t
	var own_leader: int = LEADER_UID[source.owner]
	if t != own_leader:
		emit_event({ "type": "combat_reflected", "uid": t, "to": own_leader, "src": source.uid })
	return own_leader


func _deal_damage_internal(t: int, amount: int, source: Card, bypass_unit_protections: bool, damage_kind := "", is_combat_hit := false, shot_origin_uid := 0, context: EffectContext = null, is_fight_hit := false, spectral_opening := false) -> int:
	if amount <= 0:
		return 0
	var counts_as_combat := combat_damage and not is_fight_hit
	if not is_fight_hit:
		t = _reflect_combat_damage(t, source)
	var before_redirect := t
	t = _take_damage_redirect(t, damage_kind)
	if t == before_redirect and not is_combat_hit:
		t = _take_noncombat_damage_link(t)
	var dealt := 0
	var victim_owner := -1
	var src_uid := source.uid if source != null else 0
	# Presentation-only event for the actual recipient after redirection, even when protection absorbs the blow.
	if spectral_opening:
		emit_event({"type": "spectral_opening", "uid": t, "src": src_uid})
	var unit_victim: Card = null # the unit this hit landed on (stays null for a Leader), to tell if the hit killed it
	if t < 0:
		var tp := LEADER_UID.find(t)
		victim_owner = tp
		var hp_before: int = players[tp]["leader_hp"]
		amount = _apply_leader_damage_guard(tp, amount, src_uid)
		# Câmara de Êxtase aftermath: the next 4 damage instances are reduced to 0, until the end of the
		# controller's next turn (whichever comes first)
		if amount > 0 and turn <= int(players[tp]["damage_negated_until"]) and int(players[tp]["damage_negated_left"]) > 0:
			players[tp]["damage_negated_left"] -= 1
			emit_event(
				{
					"type": "leader_hit_negated",
					"spectral_opening": spectral_opening,
					"uid": t,
					"player": tp,
					"amount": amount,
					"src": src_uid,
					"left": int(players[tp]["damage_negated_left"]),
				}
			)
			return 0
		# Câmara de Êxtase: a killing blow is cancelled completely and the Chamber is spent
		var ward := _lethal_ward_of(tp)
		if ward != null and amount >= hp_before:
			_trigger_lethal_ward(tp, ward, amount, src_uid, spectral_opening)
			return 0
		if amount >= hp_before and hp_before > 0 and not leader_is_undying(tp) and _consume_survival_ward(tp, t, "damage"):
			amount = hp_before - 1
			if amount == 0:
				return 0
		players[tp]["leader_hp"] -= amount
		dealt = amount
		# "hp_after": the life left once this hit landed (the Chronicle shows it next to the damage)
		var damage_event := { "type": "damage", "uid": t, "amount": amount, "src": src_uid, "hp_after": players[tp]["leader_hp"] }
		if is_combat_hit:
			damage_event["combat_hit"] = true
			if spectral_opening:
				damage_event["spectral_opening"] = true
		if is_combat_hit and commander_damage_limit(tp) > 0 and _counts_as_opposing_commander(tp, source):
			players[tp]["commander_combat_damage"] += amount
			damage_event["commander_damage_delta"] = amount
		if shot_origin_uid != 0:
			damage_event["shot_origin_uid"] = shot_origin_uid
		emit_event(damage_event)
		var damaged := GameEvent.new("leader_damaged", tp, source)
		damaged.amount = amount
		damaged.hp_before = hp_before
		damaged.hp_after = players[tp]["leader_hp"]
		if damage_kind != "":
			damaged.data = { "dot": damage_kind }
		bus().emit(damaged)
		if source != null:
			fire_trigger(source, "on_hit_leader", 0, { "hit_damage": amount })
		# Tóxico normally skips Leaders; a card with "toxico_hits_leader" is the exception
		if counts_as_combat and source != null and has_kw(source, "toxico") and source.data().get("toxico_hits_leader", false):
			add_leader_dot_markers(tp, "veneno", toxico_markers(source))
	else:
		var c := find_unit(t)
		if c == null:
			return 0
		if has_kw(c, "indestrutivel"):
			return 0 # damage is always 0 against it (Escudo isn't consumed)
		# Effects and reflected hits can resolve during the combat damage step without being strikes.
		if not is_combat_hit and has_kw(c, "inabalavel"):
			emit_event({ "type": "dot_immune", "uid": t, "dot": "", "src": src_uid })
			return 0
		# Proteção contra Trevas: the combat damage of an enemy Trevas unit is always 0 (Escudo isn't
		# consumed). Effect damage is covered in Effect.apply_to, and only when it aims at this unit.
		if counts_as_combat and source != null and source.owner != c.owner and is_immune_to_essence_of(c, source.card_id):
			emit_event({ "type": "dot_immune", "uid": t, "dot": "" })
			return 0
		# Escudo Supremo absorbs any damage at all (even a periodic tick) and is spent by it
		if spend_supreme_shield(c, src_uid, spectral_opening):
			return 0
		# What the hit was worth before Armadura, and the Armadura it met (Tharox only grows from hard hits)
		var raw_amount := amount
		var armor_before := armor_of(c)
		if not bypass_unit_protections:
			# Esquiva: the first combat damage each turn from a qualifying attacker is avoided
			if (
				counts_as_combat and has_kw(c, "esquiva") and source != null
				and combat_system().dodges(c, source) and c.dodge_turn != turn
			):
				c.dodge_turn = turn
				emit_event({ "type": "dodge", "uid": t, "src": src_uid, "spectral_opening": spectral_opening })
				return 0
			# Armadura: reduces every damage instance, but a hit always deals at least 1
			amount = damage_after_armor(c, amount)
			if is_fight_hit and amount <= 0:
				return 0
			if c.shield:
				c.shield = false
				var shield_event := { "type": "shield_break", "uid": t, "src": src_uid, "spectral_opening": spectral_opening }
				if shot_origin_uid != 0:
					shield_event["shot_origin_uid"] = shot_origin_uid
				emit_event(shield_event)
				return 0
		# Baluarte Santo: cancel the complete damage instance if it would kill this unit.
		# For combat or fight Toque Letal, any connected hit is lethal unless the target is immune.
		var total_hp := c.hp_total()
		var lethal_touch := (counts_as_combat or is_fight_hit) and lethal_touch_on_unit(source, c)
		var hp_before_hit := c.hp_left()
		var would_kill := amount >= hp_before_hit or lethal_touch
		var protected := hp_before_hit > 0 and would_kill and protect_ally_life(c, src_uid)
		if would_kill and not protected and _consume_death_ward(c, src_uid, spectral_opening):
			return 0
		var saved := hp_before_hit > 0 and would_kill and not protected \
				and _consume_survival_ward(c.owner, c.uid, "damage")
		if protected:
			amount = mini(amount, hp_before_hit - 1)
			if amount <= 0:
				return 0
		if saved:
			amount = mini(amount, hp_before_hit - 1)
			if amount <= 0:
				return 0
		c.damage = total_hp - 1 if saved else c.damage + amount
		# A fighter killed by Toque Letal did not survive the hit. Do not increase the damage dealt.
		if is_fight_hit and lethal_touch and not saved and not protected:
			c.damage = maxi(c.damage, total_hp)
		dealt = amount
		unit_victim = c
		if counts_as_combat and is_combat_hit and source != null:
			combat_system().note_combat_damage_received(c, dealt)
			if c.owner != source.owner:
				combat_system().enemy_combat_contacts[c.uid] = true
				combat_system().enemy_combat_contacts[source.uid] = true
		var damage_event := { "type": "damage", "uid": t, "amount": amount, "src": src_uid, "hp_after": c.hp_left() }
		if is_combat_hit:
			damage_event["combat_hit"] = true
			if spectral_opening:
				damage_event["spectral_opening"] = true
		if damage_kind != "":
			damage_event["dot"] = damage_kind
		if shot_origin_uid != 0:
			damage_event["shot_origin_uid"] = shot_origin_uid
		emit_event(damage_event)
		if context != null and context.thorson_first_copy and c.owner != context.controller and c.hp_left() > 0 and not context.thorson_stun_hits.has(c.uid):
			context.thorson_stun_hits[c.uid] = true
			StunEffect.new().apply(context, c.uid)
		var unit_hurt := GameEvent.new("unit_damaged", c.owner, c)
		unit_hurt.other_uid = src_uid
		unit_hurt.amount = amount
		unit_hurt.hp_before = hp_before_hit
		unit_hurt.hp_after = c.hp_left()
		unit_hurt.data = { "survived": c.hp_left() > 0 } # a "when": {"survived": true} listener ignores lethal hits (Ampola Curativa)
		if damage_kind != "":
			unit_hurt.data["dot"] = damage_kind
		bus().emit(unit_hurt)
		# Mar que Retorna: the marked unit survived damage -> its owner draws once
		if c.tide_mark and c.hp_left() > 0:
			c.tide_mark = false
			emit_event({ "type": "tide_draw", "uid": t, "player": c.owner })
			_draw(c.owner, 1)
		# Ao Sofrer Dano fires on every hit that lands, lethal or not; Ao Sobreviver a Dano only when the unit is still alive
		var hit_data := { "from_spell": _spell_resolving and source == null, "hit_reached_armor": raw_amount >= armor_before }
		fire_trigger(c, "on_damaged", src_uid, hit_data)
		if c.hp_left() > 0:
			fire_trigger(c, "on_survive_damage", src_uid, hit_data.duplicate())
		# Reflexão: half of the damage taken (rounded up) goes back to the unit that dealt it. The
		# returning damage has no source, so two mirrors facing each other can't bounce it forever.
		if has_kw(c, "reflexao") and source != null and source != c and find_unit(src_uid) != null:
			emit_event({ "type": "reflect", "uid": t, "target": src_uid, "amount": ceili(amount / 2.0) })
			deal_damage(src_uid, ceili(amount / 2.0), null)
		# The combat rider keeps its existing timing. Fight already applied its lethal rider above.
		# Toque Letal is not a destroy effect: Escudo and combat Esquiva
		# return before this point with dealt == 0, while Indestrutível is checked here as
		# the first absolute protection. Keep the data flag/keyword hook for future protections
		# such as Proteção contra Trevas without making them damage effects.
		if not saved and not protected and counts_as_combat and dealt > 0 and lethal_touch_on_unit(source, c):
			c.damage = maxi(c.damage, c.hp_total())
		# Rai'Emofitir: a unit whose lethal damage came from a "banish_what_it_kills" source is exiled
		# instead of dying (decided when the death is processed; see _move_dead_units)
		if c.hp_left() <= 0 and banishes_what_it_kills(source):
			c.banish_on_death = true
		# Tóxico X: combat damage that really got through leaves X Veneno markers (blocked damage returned above)
		if counts_as_combat and source != null and has_kw(source, "toxico") and dealt > 0 and c.hp_left() > 0:
			add_dot_markers(c, "veneno", toxico_markers(source), source.data().get("toxico_ignores_immunity", false))
	# damage dealt to a Leader counts for the dealer, on either player's turn (Gigante Vulcânico). A source
	# card says who the dealer is; damage with no source (spells, Marcadores) comes from the victim's opponent.
	# Fadiga is the Leader's own deck hurting them, so it counts for nobody.
	if dealt > 0 and victim_owner >= 0 and not _suffering_fatigue:
		var dealer := source.owner if source != null else opponent(victim_owner)
		if dealer != victim_owner:
			players[dealer]["damage_this_round"] = int(players[dealer]["damage_this_round"]) + dealt
	var via_lifesteal := source != null and has_kw(source, "roubo_de_vida")
	if via_lifesteal:
		# the lifesteal keyword is a unit healing, so "healed_by": "unit" listeners hear it
		_heal_leader(source.owner, dealt, "unit", source, true)
	# Ao Causar Dano de Combate fires once per combat damage instance, never for Fight.
	# Effect damage never fires it, so a damage effect on this trigger can't fire itself again.
	# "dealer_atk" keeps its Ataque at the moment of the hit, in case it died before the effect resolves.
	# "target_died": the hit used up the Vida of a unit (never true for a Leader), for effects that read
	# "only_if_target_dies" (Gorvakharr grows when he destroys a unit in combat).
	if counts_as_combat and source != null and dealt > 0:
		if is_combat_hit and source.zone == "board":
			source.last_combat_damage_turn = turn
			source.last_combat_damage_owner = source.owner
			combat_system().note_combat_striker(source)
		fire_trigger(
			source,
			"on_deal_combat_damage",
			t,
			{
				"hit_damage": dealt,
				"target_is_leader": t < 0,
				"dealer_atk": atk_of(source),
				"target_died": unit_victim != null and unit_victim.hp_left() <= 0,
			},
		)
		# The same fact for listeners (an equipment hears it with scope "carrier": Dentadura Postiça).
		var combat_hit := GameEvent.new("combat_damage_dealt", source.owner, source)
		combat_hit.other_uid = t
		combat_hit.amount = dealt
		combat_hit.data["is_combat_hit"] = is_combat_hit
		combat_hit.data["via_lifesteal"] = via_lifesteal
		bus().emit(combat_hit)
	return dealt


## Only Dragões Negros and the Veyr family can bear Fragmentos. Every way of giving them goes through this rule.
const FRAGMENT_BEARER_FILTER := { "any_of": [{ "tribe_any": ["dragoes_negros"] }, { "name_contains": "Veyr" }] }


func can_bear_fragments(unit: Card) -> bool:
	return unit != null and CardFilter.matches_instance(unit, FRAGMENT_BEARER_FILTER)


## No unit carries more than this many Fragmentos at once.
const MAX_FRAGMENTS_PER_UNIT := 3


## True when the unit is eligible and still has room for one more Fragmento.
func can_receive_fragment(unit: Card) -> bool:
	return can_bear_fragments(unit) and unit.fragments < MAX_FRAGMENTS_PER_UNIT


## Puts `amount` Fragmentos de Rai'Emofitir on a unit. They are not a periodic status: they stay until the bearer
## leaves the board, and hop to the bearer's allies when it dies (see _hop_fragments).
## `source_card_id` is the spell that handed them out; the ritual payoff counts them (_resolve_fragment_payoffs).
func add_fragments(unit: Card, amount: int, source_card_id := "") -> void:
	if unit == null or amount <= 0 or not can_bear_fragments(unit):
		return
	amount = mini(amount, MAX_FRAGMENTS_PER_UNIT - unit.fragments)
	if amount <= 0:
		return
	unit.fragments += amount
	if source_card_id != "":
		var given: Dictionary = players[unit.owner]["fragments_given"]
		given[source_card_id] = int(given.get(source_card_id, 0)) + amount
	emit_event({ "type": "dot", "uid": unit.uid, "dot": "fragmento", "amount": amount, "total": unit.fragments })


## Partir-se hands one Fragmento to the chosen unit (whether it came from the deck or was conjured) and also gives it
## `bonus_health` permanent Vida, so it survives its first tick.
func _give_fragment_with_health(receiver_uid: int, fragment_card_id: String, bonus_health: int) -> void:
	var receiver := find_unit(receiver_uid)
	if receiver == null or not can_receive_fragment(receiver):
		return
	add_fragments(receiver, 1, fragment_card_id)
	if bonus_health > 0:
		receiver.hp += bonus_health
		receiver.record_stat_change(fragment_card_id, "", { "hp": bonus_health })
		emit_event({ "type": "buff", "uid": receiver.uid, "atk": 0, "hp": bonus_health, "keywords": [] })


## Start of the bearer's turn: it hurts itself 1 per Fragmento. Armadura and Escudo do not help, like any marker.
func _resolve_fragments(unit: Card) -> void:
	if unit.fragments <= 0:
		return
	emit_event(
		{
			"type": "dot",
			"uid": unit.uid,
			"dot": "fragmento",
			"amount": unit.fragments,
			"damage": unit.fragments,
			"total": unit.fragments,
			"cleared": true,
			"held": true,
		}
	)
	_deal_dot_damage(unit.uid, unit.fragments, "fragmento")


## A bearer died: each of its Fragmentos lands on a random eligible ally of its controller that still has room
## (see MAX_FRAGMENTS_PER_UNIT). With none left they are lost.
func _hop_fragments(p: int, count: int, from_uid: int) -> void:
	var lost := 0
	for index in count:
		var allies: Array = []
		for unit: Card in players[p]["board"]:
			if can_receive_fragment(unit):
				allies.append(unit)
		if allies.is_empty():
			lost = count - index
			break
		var receiver: Card = allies[rng.randi_range(0, allies.size() - 1)]
		receiver.fragments += 1
		emit_event({ "type": "dot", "uid": receiver.uid, "dot": "fragmento", "amount": 1, "total": receiver.fragments })
	if lost > 0:
		emit_event({ "type": "fragments_lost", "uid": from_uid, "player": p, "amount": lost })


## How far player p is from the ritual of a spell with "fragment_payoff": Fragmentos granted so far ("given"), Fragmentos
## on their side now ("markers") and what the card asks for. Empty when the card has no ritual. The overlay shows it live.
func fragment_progress(p: int, cd: Dictionary, card_id: String) -> Dictionary:
	var payoff: Dictionary = cd.get("fragment_payoff", { })
	if payoff.is_empty():
		return { }
	var on_board := 0
	for unit: Card in players[p]["board"]:
		on_board += unit.fragments
	return {
		"given": int(players[p]["fragments_given"].get(card_id, 0)),
		"given_needed": int(payoff.get("given", 0)),
		"markers": on_board,
		"markers_needed": int(payoff.get("markers", 0)),
	}


## End of p's turn: a spell card with a "fragment_payoff" ({"markers": 4, "given": 10, "summon": card_id}) summons its
## unit once p's side holds enough Fragmentos and enough were granted by the spell or the Leader's ability. The Fragmentos are consumed
## and their bearers destroyed.
func _resolve_fragment_payoffs(p: int) -> void:
	var given: Dictionary = players[p]["fragments_given"]
	for source_card_id in given.keys().duplicate():
		var payoff: Dictionary = CardDB.card(String(source_card_id)).get("fragment_payoff", { })
		if payoff.is_empty() or int(given[source_card_id]) < int(payoff.get("given", 0)):
			continue
		var holders: Array = []
		var total := 0
		for unit: Card in players[p]["board"]:
			if unit.fragments > 0:
				holders.append(unit)
				total += unit.fragments
		# the bearers leave the field before the summon, so they open the room it needs
		var room_after_ritual := can_summon_card(p, String(payoff["summon"])) or holders.any(func(unit: Card) -> bool: return normal_removal_frees_slot(p, unit) and not unit.has_kw("indestrutivel"))
		if total < int(payoff.get("markers", 0)) or not room_after_ritual:
			continue
		given.erase(source_card_id)
		for unit: Card in holders:
			unit.fragments = 0
		emit_event({ "type": "fragments_consumed", "player": p, "amount": total })
		for unit: Card in holders:
			_destroy_consumed_bearer(unit)
		_move_dead_units()
		if can_summon_card(p, String(payoff["summon"])):
			_summon(p, Card.new(_uid(), String(payoff["summon"]), p), false, 0)


## The ritual spends its bearers: each one is destroyed like any destroyed unit (an indestructible one
## survives and a death ward still cancels it). Their Fragmentos are already gone, so none hop to an ally.
func _destroy_consumed_bearer(unit: Card) -> void:
	if unit.has_kw("indestrutivel") or protect_ally_life(unit) or _consume_death_ward(unit):
		return
	unit.damage = 1000000
	emit_event({ "type": "destroy", "uid": unit.uid, "card_id": unit.card_id })


## Records a persistent Queimadura or accumulating markers for a unit.
func add_dot_markers(unit: Card, dot_id: String, amount: int, ignores_immunity := false) -> void:
	if dot_id == "queimadura" and (amount <= 0 or int(unit.dot_markers.get(dot_id, 0)) > 0):
		return # No refresh, extra markers, or application event.
	if not ignores_immunity and unit_is_immune_to_dot(unit, dot_id):
		emit_event({ "type": "dot_immune", "uid": unit.uid, "dot": dot_id })
		return
	if dot_id == "queimadura":
		unit.dot_markers[dot_id] = 1
		emit_event({"type": "dot", "uid": unit.uid, "dot": dot_id, "amount": 1, "total": 1})
		return
	unit.dot_markers[dot_id] = int(unit.dot_markers.get(dot_id, 0)) + amount
	if players[active]["board"].has(unit):
		unit.unripe_dot_markers[dot_id] = int(unit.unripe_dot_markers.get(dot_id, 0)) + amount
	emit_event({ "type": "dot", "uid": unit.uid, "dot": dot_id, "amount": amount, "total": int(unit.dot_markers[dot_id]) })


## Puts markers on a Leader (player `p`). Like a unit's, they hurt it and are consumed at the start
## of its controller's turn (see _resolve_leader_dot), unless a card holds the Veneno in place.
## Any number of markers is harmless to the engine; killing a Leader by markers is a card effect.
func add_leader_dot_markers(p: int, dot_id: String, amount: int) -> void:
	if p < 0 or p >= players.size() or dot_id == "queimadura":
		return # UCLA 3 Queimadura only affects units.
	var leader_dots: Dictionary = players[p]["leader_dots"]
	leader_dots[dot_id] = int(leader_dots.get(dot_id, 0)) + amount
	if p == active:
		var unripe: Dictionary = players[p]["leader_unripe_dots"]
		unripe[dot_id] = int(unripe.get(dot_id, 0)) + amount
	emit_event({ "type": "dot", "uid": LEADER_UID[p], "dot": dot_id, "amount": amount, "total": int(leader_dots[dot_id]) })


## Move only the chosen marker kind, retaining other statuses and their timing.
func gather_unit_dots_on_leader(p: int, dot_id: String) -> void:
	if dot_id == "queimadura": # the Leader cannot hold Queimadura
		return
	var count := 0
	for unit: Card in players[p]["board"]:
		var moved := int(unit.dot_markers.get(dot_id, 0))
		if moved <= 0:
			continue
		unit.dot_markers.erase(dot_id)
		unit.unripe_dot_markers.erase(dot_id)
		count += moved
		emit_event({"type": "dot", "uid": unit.uid, "dot": dot_id, "amount": moved, "total": 0, "transferred": true})
	if count > 0:
		add_leader_dot_markers(p, dot_id, count)


## Purify: removes every periodic-status marker (Veneno, Queimadura, Sangramento) from the unit.
func cleanse_unit_markers(unit: Card) -> void:
	if unit.dot_markers.is_empty():
		return
	unit.dot_markers = { }
	unit.unripe_dot_markers = { }
	emit_event({ "type": "cleanse", "uid": unit.uid })


## Purify: removes every periodic-status marker from the Leader of player `p`.
func cleanse_leader_markers(p: int) -> void:
	if players[p]["leader_dots"].is_empty():
		return
	players[p]["leader_dots"] = { }
	players[p]["leader_unripe_dots"] = { }
	emit_event({ "type": "cleanse", "uid": LEADER_UID[p] })


## Only explicit card keywords prevent status markers; an element never does.
func unit_is_immune_to_dot(unit: Card, dot_id: String) -> bool:
	match dot_id:
		"congelar", "congelamento": return has_kw(unit, "imune_congelamento")
		"veneno": return has_kw(unit, "imune_veneno")
		"queimadura": return has_kw(unit, "imune_queimadura")
		_: return false


## Kills the Leader of player `p` on the spot (a card effect, e.g. Viprax's execution). Câmara de
## Êxtase and the damage halving do not apply. This is not damage: it emits its own "leader_executed"
## event (never a "damage" one) so the UI can play a dedicated execution animation instead of a big hit.
func kill_leader_outright(p: int, dot_id := "", color_hex := "", style := "") -> void:
	var hp_before: int = players[p]["leader_hp"]
	if hp_before <= 0 or leader_is_undying(p):
		return
	if _consume_survival_ward(p, LEADER_UID[p], "execution"):
		players[p]["leader_hp"] = 1
		return
	players[p]["leader_hp"] = 0
	var execution_event := { "type": "leader_executed", "uid": LEADER_UID[p], "player": p, "hp_before": hp_before }
	if dot_id != "":
		execution_event["dot"] = dot_id
	if color_hex != "":
		execution_event["color"] = color_hex
	if style != "":
		execution_event["style"] = style
	emit_event(execution_event)


## How many markers of `dot_id` the Leader of player `p` holds.
func leader_dot_markers(p: int, dot_id: String) -> int:
	return int(players[p]["leader_dots"].get(dot_id, 0))


## True when unit `c` has the Proteção contra <domínio> of the domain of the card `source_card_id` (keyword "imunidade_" + domain id).
## Only the opposing side's cards of that essence are blocked; the unit's own owner can still affect it.
func is_immune_to_essence_of(c: Card, source_card_id: String) -> bool:
	if source_card_id == "":
		return false
	# a dual card counts as every one of its essences, so one matching immunity is enough
	for source_essence in CardDB.essences_of(CardDB.card(source_card_id)):
		if has_kw(c, "imunidade_" + String(source_essence)):
			return true
	return false


## Caller supplies positive damage after shields and chooses combat or Fight, never ordinary effect damage.
func lethal_touch_on_unit(source: Card, victim: Card) -> bool:
	return source != null and has_kw(source, "toque_letal") and not _immune_to_lethal_touch(victim)


func _immune_to_lethal_touch(c: Card) -> bool:
	if c == null:
		return true
	return has_kw(c, "indestrutivel") \
			or has_kw(c, "imunidade_trevas") \
			or bool(c.data().get("lethal_touch_immune", false))


## The free-standing artifact of player p that cancels a lethal blow to their Leader (Câmara de Êxtase), if any.
func _lethal_ward_of(p: int) -> Card:
	for relic: Card in players[p]["relics"]:
		if relic.data().get("lethal_ward", false):
			return relic
	return null


## The Chamber cancels `prevented` damage, is destroyed, and then negates the Leader's next 4 damage
## instances (even in this same turn) until the end of its controller's next turn. `source_uid` is the unit whose
## blow was cancelled (0 = not a unit), so the screen can show that blow landing on the Leader.
func _trigger_lethal_ward(p: int, ward: Card, prevented: int, source_uid := 0, spectral_opening := false) -> void:
	var until := turn + (2 if p == active else 1)
	players[p]["damage_negated_until"] = maxi(int(players[p]["damage_negated_until"]), until)
	players[p]["damage_negated_left"] = LETHAL_WARD_NEGATED_HITS
	emit_event(
		{
			"type": "lethal_ward",
			"spectral_opening": spectral_opening,
			"player": p,
			"uid": ward.uid,
			"card_id": ward.card_id,
			"amount": prevented,
			"src": source_uid,
			"hits": LETHAL_WARD_NEGATED_HITS,
		}
	)
	destroy_relic(ward)


## How many of the Leader's next hits are still reduced to 0 by the Câmara de Êxtase aftermath (0 once its window closed).
func leader_negations_left(p: int) -> int:
	if turn > int(players[p]["damage_negated_until"]):
		return 0
	return int(players[p]["damage_negated_left"])


## Commander formats and leaders with this passive ignore the recovery ceiling.
## A locked maximum (Mirela) always takes precedence.
func leader_life_uncapped(p: int) -> bool:
	var pl: Dictionary = players[p]
	if bool(pl.get("leader_max_locked", false)):
		return false
	if DeckDB.is_commander_format(pl.get("deck_format", "")):
		return true
	var ability: Dictionary = CardDB.leader(pl["leader_id"]).get("ability", {})
	return bool(ability.get("passive", false)) and bool(ability.get("life_uncapped", false))


## Amount a normal heal can gain before heal-blocking is considered.
func fixed_leader_heal_amount(p: int, amount: int) -> int:
	return DeckDB.fixed_leader_heal_amount(amount, DeckDB.is_commander_format(players[p].get("deck_format", "")))


## Drenar changes Vida directly; it never emits a hit or gains commander combat damage.
func drain_enemy_leader(p: int, amount: int, healed_by := "", healer: Card = null) -> void:
	var victim := opponent(p)
	var hp_before := int(players[victim]["leader_hp"])
	if amount <= 0 or hp_before <= 0:
		return
	var hp_after := maxi(0, hp_before - amount)
	if hp_after == 0 and not leader_is_undying(victim) and _consume_survival_ward(victim, LEADER_UID[victim], "life_loss"):
		hp_after = 1
	var lost := hp_before - hp_after
	if lost <= 0:
		return
	players[victim]["leader_hp"] = hp_after
	emit_event({"type": "leader_life_set", "uid": LEADER_UID[victim], "hp_before": hp_before, "hp_after": hp_after, "reason": "drain"})
	# The heal is proportional to actual loss, not to the printed number.
	_heal_leader(p, lost, healed_by, healer, false, true)


func potential_leader_heal(p: int, amount: int) -> int:
	if leader_life_uncapped(p):
		return maxi(0, amount)
	return clampi(amount, 0, maxi(0, int(players[p]["leader_max"]) - int(players[p]["leader_hp"])))


## `healed_by` says who is healing (see EffectContext.heal_origin); "" for heals with no effect behind them
## (the lifesteal keyword counts as a unit healing: "unit"). `healer` is the unit whose lifesteal heals, if any.
func _heal_leader(p: int, amount: int, healed_by := "", healer: Card = null, via_lifesteal := false, via_drain := false) -> void:
	if leader_heal_prevented(p, amount):
		return
	var pl: Dictionary = players[p]
	var healed := potential_leader_heal(p, amount)
	if healed > 0:
		var hp_before: int = pl["leader_hp"]
		pl["leader_hp"] += healed
		pl["healing_this_round"] = int(pl["healing_this_round"]) + healed
		emit_event({ "type": "heal", "uid": LEADER_UID[p], "amount": healed, "hp_after": pl["leader_hp"] })
		_emit_leader_healed(p, healed, hp_before, healed_by, healer, via_lifesteal, via_drain)


## A Leader heal with a hard budget per turn ("per_turn_cap" on a heal_leader effect, e.g. Tox Vipranna and Drex 10).
## Each instance of the card has its own budget per turn. The trigger that would pass the cap heals only what is
## left of it; later triggers from that instance are ignored until the next turn. "source_temp_hp" (opt-in) gives the
## card that many temporary Vida, until the start of its owner's next turn, for each accepted trigger.
## `heal_origin` is what listeners are told about this heal (a card that hears its own heal passes "reaction").
func _apply_capped_leader_heal(context: EffectContext, amount: int, per_turn_cap: int, source_temp_hp: int, heal_origin := "") -> void:
	var source := find_unit(context.self_uid)
	if source == null or amount <= 0:
		return
	if source.capped_heal_turn != turn:
		source.capped_heal_turn = turn
		source.capped_heal_total = 0
		source.capped_heal_locked = false
	if source.capped_heal_locked:
		return
	amount = mini(amount, per_turn_cap - source.capped_heal_total)
	if amount <= 0 or leader_heal_prevented(context.controller, amount):
		return
	_heal_leader(context.controller, amount, heal_origin if heal_origin != "" else context.heal_origin(), source)
	source.capped_heal_total += amount
	if source_temp_hp > 0:
		source.temp_hp_until_next_turn += source_temp_hp
		source.record_stat_change(source.card_id, "next_turn", { "hp": source_temp_hp })
		emit_event({ "type": "buff", "uid": source.uid, "atk": 0, "hp": source_temp_hp, "keywords": [], "until_next_turn": true })
	if source.capped_heal_total >= per_turn_cap:
		source.capped_heal_locked = true


## Raises the Leader's maximum life and its current life by the same amount (can pass the starting life).
func _raise_leader_max(p: int, amount: int, healed_by := "") -> void:
	var pl: Dictionary = players[p]
	if pl["leader_max_locked"]:
		return
	pl["leader_max"] += amount
	var hp_before: int = pl["leader_hp"]
	pl["leader_hp"] += amount
	pl["healing_this_round"] = int(pl["healing_this_round"]) + amount
	emit_event({ "type": "heal", "uid": LEADER_UID[p], "amount": amount, "hp_after": pl["leader_hp"] })
	_emit_leader_healed(p, amount, hp_before, healed_by)


## Sets the Leader's maximum Vida to `new_max` (its current Vida never stays above it). With `lock`, the maximum can
## never change again. With `heal_full`, the Leader is then healed to the new maximum. A Leader whose maximum is
## already locked keeps it, and is only healed.
func set_leader_max_hp(p: int, new_max: int, lock: bool, heal_full: bool, healed_by := "") -> void:
	var pl: Dictionary = players[p]
	if not pl["leader_max_locked"]:
		pl["leader_max"] = new_max
		var hp_before := int(pl["leader_hp"])
		pl["leader_hp"] = mini(int(pl["leader_hp"]), new_max)
		if hp_before > new_max:
			emit_event({"type": "leader_life_set", "uid": LEADER_UID[p], "hp_before": hp_before, "hp_after": new_max})
		pl["leader_max_locked"] = lock
	if heal_full:
		_heal_leader(p, int(pl["leader_max"]) - int(pl["leader_hp"]), healed_by)


## Tells the listeners (Seymour) that a unit just got `amount` Vida back. Call it after the damage was removed.
## `healed_by` says who is healing (see _heal_leader); listeners read it with "when": {"healed_by": ...}.
func emit_unit_healed(unit: Card, amount: int, healed_by := "", healer: Card = null) -> void:
	players[unit.owner]["healing_this_round"] = int(players[unit.owner]["healing_this_round"]) + amount
	var healed := GameEvent.new("unit_healed", unit.owner, unit)
	healed.amount = amount
	healed.hp_after = unit.hp_left()
	healed.hp_before = healed.hp_after - amount
	healed.data = { "healed_by": healed_by, "healer_uid": healer.uid if healer != null else 0,
		"healer_owner": healer.owner if healer != null else -1 }
	if unit.zone == "board":
		_record_healing_goal(unit.owner, amount)
		_emit_unit_life_restored(unit, amount)
	bus().emit(healed)
	if amount > 0:
		_fire_leader_passive(unit.owner, "on_ally_healed", unit.uid)


## Enchantments can listen to real unit healing, including Regeneração.
func _emit_unit_life_restored(unit: Card, amount: int) -> void:
	if amount <= 0 or players[unit.owner]["enchantments"].is_empty():
		return
	var restored := GameEvent.new("unit_life_restored", unit.owner, unit)
	restored.amount = amount
	restored.hp_after = hp_left(unit)
	restored.hp_before = restored.hp_after - amount
	bus().emit(restored)


func _emit_leader_healed(p: int, amount: int, hp_before: int, healed_by := "", healer: Card = null, via_lifesteal := false, via_drain := false) -> void:
	# When known, keep the healing creature as the source of a Leader heal.
	var healed := GameEvent.new("leader_healed", p, healer)
	healed.amount = amount
	healed.hp_before = hp_before
	healed.hp_after = players[p]["leader_hp"]
	healed.data = { "healed_by": healed_by, "healer_uid": healer.uid if healer != null else 0,
		"healer_owner": healer.owner if healer != null else -1 }
	healed.data["via_lifesteal"] = via_lifesteal
	healed.data["via_drain"] = via_drain
	_record_healing_goal(p, amount)
	bus().emit(healed)


## Each enchantment tracks only life actually restored while that copy is in play.
func _record_healing_goal(p: int, amount: int) -> void:
	if amount <= 0 or phase == "over":
		return
	for charm: Card in players[p]["enchantments"]:
		var goal := int(charm.data().get("healing_goal", 0))
		if goal > 0:
			charm.healing_progress = mini(goal, charm.healing_progress + amount)


## The goal is only checked on the controller's upkeep, before any upkeep effects.
func _check_upkeep_healing_goal(p: int) -> bool:
	if phase == "over":
		return true
	var completed: Card = null
	for charm: Card in players[p]["enchantments"]:
		var goal := int(charm.data().get("healing_goal", 0))
		if goal > 0 and charm.healing_progress >= goal:
			completed = charm
			break
	if completed == null:
		return false
	var enemy := opponent(p)
	var hp_before := int(players[enemy]["leader_hp"])
	var execution := not DeckDB.is_commander_format(players[enemy].get("deck_format", ""))
	if execution:
		players[enemy]["leader_hp"] = 0
	emit_event({"type": "healing_goal_won", "uid": LEADER_UID[enemy], "player": enemy,
		"hp_before": hp_before, "hp_after": int(players[enemy]["leader_hp"]),
		"source_uid": completed.uid, "card_id": completed.card_id})
	# This is an alternate victory, not lethal damage or a concession.
	winner = p
	phase = "over"
	emit_event({"type": "game_over", "winner": winner, "source_uid": completed.uid, "card_id": completed.card_id})
	return true


## Fadiga: damage of the next draw from an empty deck. Doubles each time: 2, 4, 8, 16…
func fatigue_next(p: int) -> int:
	if DeckDB.is_provision_format(players[p].get("deck_format", "")):
		return maxi(0, int(players[p]["leader_hp"]))
	return _progressive_fatigue_next(p)


func _progressive_fatigue_next(p: int) -> int:
	return 2 << int(players[p]["fatigue"])


## Player `p` suffers one Fadiga: damage to their Leader, and the next one doubles. A draw from an empty deck,
## milling an already-empty deck and Hora Extra Compulsória all end up here.
func suffer_fatigue(p: int) -> void:
	if phase == "over":
		return
	var pl: Dictionary = players[p]
	var grand_commander: bool = DeckDB.is_provision_format(pl.get("deck_format", ""))
	if grand_commander and pl["deck"].is_empty():
		var lethal_damage := fatigue_next(p)
		pl["fatigue"] += 1
		# This is a format loss, not a preventable card effect. Keep the normal
		# damage animation, but don't run damage guards or reactive card effects.
		emit_event({ "type": "fatigue", "player": p, "amount": lethal_damage })
		pl["leader_hp"] -= lethal_damage
		if lethal_damage > 0:
			emit_event({ "type": "damage", "uid": LEADER_UID[p], "amount": lethal_damage, "src": 0, "hp_after": 0 })
		pl["fatigue_defeat"] = true
		check_leaders()
		return
	var damage_amount := _progressive_fatigue_next(p)
	pl["fatigue"] += 1
	# Hora Extra Compulsória can force the old scaling hit with cards left.
	# In Grande Comandante this forced hit is not deck-out Fadiga.
	if not grand_commander:
		emit_event({ "type": "fatigue", "player": p, "amount": damage_amount })
	var was_suffering_fatigue := _suffering_fatigue
	_suffering_fatigue = true
	deal_damage(LEADER_UID[p], damage_amount, null)
	_suffering_fatigue = was_suffering_fatigue


## `routine` marks the normal draw of the turn start: the event carries it so the Crônica can skip it
## (it only lists draws caused by effects).
func _draw(p: int, n: int, routine: bool = false, permanent_discount := 0) -> void:
	var pl: Dictionary = players[p]
	var drawn := 0
	for i in n:
		if pl["deck"].is_empty():
			suffer_fatigue(p)
			if phase == "over":
				break
			continue
		var c: Card = pl["deck"].pop_back()
		pl["hand"].append(c)
		c.cost_mod -= permanent_discount
		_move(c, "hand")
		emit_event({ "type": "draw", "player": p, "uid": c.uid, "routine": routine })
		bus().emit(GameEvent.new("card_drawn", p, c))
		drawn += 1
	_emit_card_draw_batch(p, drawn)


## Once per actual draw instruction, not per card or failed draw.
func _emit_card_draw_batch(p: int, drawn: int) -> void:
	if drawn <= 0:
		return
	var event := GameEvent.new("card_draw_batch", p)
	event.amount = drawn
	bus().emit(event)


## Local development tools. These actions intentionally bypass normal costs and are never sent online.
func debug_draw_cards(p: int, amount: int) -> Array:
	if not _debug_player_valid(p) or amount < 1 or amount > 100:
		return []
	_draw(p, amount)
	return _debug_finish()


func debug_draw_specific_card(p: int, card_id: String) -> Array:
	if not _debug_player_valid(p) or card_id.is_empty():
		return []
	var deck: Array = players[p]["deck"]
	for i in range(deck.size() - 1, -1, -1):
		var c: Card = deck[i]
		if c.card_id != card_id:
			continue
		deck.remove_at(i)
		players[p]["hand"].append(c)
		_move(c, "hand")
		emit_event({ "type": "draw", "player": p, "uid": c.uid })
		bus().emit(GameEvent.new("card_drawn", p, c))
		_emit_card_draw_batch(p, 1)
		return _debug_finish()
	return []


func debug_add_momentum(p: int, amount: int) -> Array:
	if not _debug_player_valid(p) or amount < 1 or amount > MOMENTUM_OVERFLOW_CAP:
		return []
	gain_momentum(p, amount)
	return _debug_finish()


func debug_refill_momentum(p: int) -> Array:
	if not _debug_player_valid(p):
		return []
	refill_mana_orbs(p, MAX_MANA_ORBS)
	return _debug_finish()


func debug_refill_battery(p: int) -> Array:
	if not _debug_player_valid(p):
		return []
	players[p]["battery"] = battery_cap(p)
	emit_event({ "type": "momentum", "player": p })
	return _debug_finish()


func debug_raise_leader_max(p: int, amount: int) -> Array:
	if not _debug_player_valid(p) or amount < 1 or amount > 1000:
		return []
	_raise_leader_max(p, amount, "debug")
	return _debug_finish()


func debug_heal_leader(p: int) -> Array:
	if not _debug_player_valid(p):
		return []
	var pl: Dictionary = players[p]
	var healed := int(pl["leader_max"]) - int(pl["leader_hp"])
	if healed <= 0:
		return []
	var hp_before: int = int(pl["leader_hp"])
	pl["leader_hp"] = int(pl["leader_max"])
	pl["healing_this_round"] = int(pl["healing_this_round"]) + healed
	emit_event({ "type": "heal", "uid": LEADER_UID[p], "amount": healed, "hp_after": pl["leader_hp"] })
	_emit_leader_healed(p, healed, hp_before, "debug")
	return _debug_finish()


func debug_damage_leader(p: int, amount: int) -> Array:
	if not _debug_player_valid(p) or amount < 1 or amount > 1000:
		return []
	deal_damage(LEADER_UID[p], amount, null)
	return _debug_finish()


func _debug_player_valid(p: int) -> bool:
	return p >= 0 and p < players.size() and phase != "over"


func _debug_finish() -> Array:
	check_state()
	return flush_events()


## Draws the first card (from the top) whose base cost is at least `min_base_cost`; that copy costs
## `discount` less while it stays in hand (Tecnomante). Nothing happens, and no Fadiga, if none qualifies.
func _draw_discounted(p: int, min_base_cost: int, discount: int) -> Card:
	var deck: Array = players[p]["deck"]
	for i in range(deck.size() - 1, -1, -1):
		if int(CardDB.card(deck[i].card_id)["cost"]) >= min_base_cost:
			var c: Card = deck[i]
			deck.remove_at(i)
			players[p]["hand"].append(c)
			_move(c, "hand")
			c.discount += discount
			emit_event({ "type": "draw", "player": p, "uid": c.uid })
			bus().emit(GameEvent.new("card_drawn", p, c))
			_emit_card_draw_batch(p, 1)
			return c
	return null


## Stabilizes the game after an action: moves dead units out, then resolves the queued triggers one
## at a time (active player's first), looping until nothing is left to do. A trigger that opens a
## choice (search, enter target) pauses the queue; it resumes when the choice is made.
func check_state() -> void:
	var resolved := 0
	while true:
		_move_dead_units()
		if _pending.is_empty() and _trigger_items.is_empty():
			_send_stranded_incarnations_home()
		if _pending.is_empty() or phase in ["search", "enter_target", "enter_tapped", "effect_choice"]:
			break
		if _chain_stopped() or resolved >= MAX_TRIGGERS_PER_ACTION:
			_pending.clear() # a Leader is down or a trigger loop ran away: nothing new resolves
			break
		if phase in ["main", "combat"] and get_script() == GameState:
			if _trigger_hold == 0:
				flush_pending_to_stack()
			break
		resolved += 1
		_take_next_pending().resolve(self)
	if not combat_damage:
		check_leaders()


func settle_state() -> void:
	check_state()


## Called by the TriggerBus (and the death/passive code) when a trigger fires.
func queue_trigger(trigger: PendingTrigger) -> void:
	_pending.append(trigger)


## APNAP: the oldest trigger of the active player goes first, else the oldest of the opponent.
func _take_next_pending() -> PendingTrigger:
	for i in _pending.size():
		if _pending[i].controller() == active:
			return _pending.pop_at(i)
	return _pending.pop_front()


## Moves dead units out and queues their Ao Morrer / Aliado Morre. Loops until stable.
## Deaths are processed active player first (APNAP), then the opponent.
func _move_dead_units() -> void:
	var changed := true
	while changed:
		changed = false
		refresh_scaling()
		# decided before anyone leaves, so a "double_death" unit that dies together with its allies still doubles them
		var death_doubled := [has_doubler(0, "double_death"), has_doubler(1, "double_death")]
		for p in [active, opponent(active)]:
			for c in players[p]["board"].duplicate():
				if hp_left(c) <= 0:
					if _prevent_unit_death(c):
						c.banish_on_death = false
						c.destroyed_by_effect_player = -1
						c.sacrificed = false # it lived: a later, ordinary death is not a sacrifice
						changed = true
						continue
					if c.banish_on_death:
						# destroyed by a "banish_what_it_kills" unit: exiled on the spot, so it never dies
						# (no Ao Morrer, no Aliado Morre), exactly like banish_unit
						c.banish_on_death = false
						banish_unit(c)
						changed = true
						continue
					if _replace_death_with_transform(c):
						c.destroyed_by_effect_player = -1
						changed = true
						continue
					var destroyer_player: int = c.destroyed_by_effect_player
					var dead_uid: int = c.uid # a revive_self below gives c a new uid
					var dying_is_token: bool = c.data().get("token", false) # "not_token" effects ignore a token dying
					var dying_card_id: String = c.card_id # "dying_card" effects only hear this card (Luto: Myrra)
					var dying_was_sacrificed: bool = c.sacrificed # "dying_sacrificed" effects only hear a sacrifice
					var dying_veneno_markers: int = int(c.dot_markers.get("veneno", 0)) # read before the unit leaves; unit_died hands them on
					var dying_fragments: int = c.fragments # read before the unit leaves; they hop to its allies below
					c.sacrificed = false # a revive_self brings the same Card back: its next death is a fresh one
					var effects: Array = c.effect_list()
					# remembered before the equipment drops to the graveyard, so an Aliado Morre can still take it (Nina)
					var dying_equipment: Array = c.equipped_cards.duplicate()
					var death_position: int = players[p]["board"].find(c)
					var death_row_size: int = players[p]["board"].size() + int(players[p]["frozen_slots"])
					players[p]["board"].erase(c)
					# a borrowed unit rests in its REAL owner's graveyard; the death triggers stay with the controller p
					_end_borrowed_control(c)
					changed = true
					_hop_fragments(p, dying_fragments, dead_uid)
					emit_event({ "type": "death", "uid": dead_uid, "player": p, "card_id": dying_card_id })
					_release_equipment(c, true)
					var equipment_revives := dying_equipment.any(func(eq: Card) -> bool:
						return bool(eq.data().get("revive_bearer_half_life_on_death", false)))
					var waits_to_revive: bool = c.incarnation and (equipment_revives or _incarnation_revives_after_death(effects))
					if c.incarnation and not waits_to_revive:
						_move(c, "")
						_incarnation_leaves(c.owner, dead_uid)
					elif c.data().get("token", false):
						_move(c, "") # a ficha dies without ever reaching the graveyard (Vagante, Jeff don't count it)
					else:
						players[c.owner]["graveyard"].append(c)
						_move(c, "graveyard", { "incarnation_revives": waits_to_revive, "returns_to_hand": _returns_to_hand_after_death(effects) })
					if equipment_revives:
						if c.is_token():
							players[c.owner]["scheduled_token_summons"].append({
								"card_id": c.card_id, "due_turn": turn, "end_step": true,
								"overrides": c.over.duplicate(true),
							})
						elif c.zone == "graveyard":
							c.pending_self_revive_turn = turn
							c.pending_self_revive_half_life = true
					var death_context := EffectContext.new(self, p, "on_death")
					death_context.self_uid = dead_uid
					death_context.dying_card = c
					death_context.death_position = death_position
					death_context.death_row_size = death_row_size
					if not _chain_stopped() and _has_trigger_effect(effects, "on_death"):
						queue_trigger(PendingTrigger.new(c, effects, death_context, "on_death"))
						if death_doubled[p]:
							queue_trigger(PendingTrigger.new(c, effects, death_context, "on_death"))
					# Aliado Morre fires on every death, even if the unit comes right back (Revivente, Fênix)
					# or the Encarnação returns to the Santuário.
					for ally in players[p]["board"].duplicate():
						if players[p]["board"].has(ally):
							fire_trigger(
								ally,
								"on_ally_death",
								dead_uid,
								{
									"dying_is_token": dying_is_token,
									"dying_card_id": dying_card_id,
									"dying_equipment": dying_equipment,
									"dying_was_sacrificed": dying_was_sacrificed,
								},
							)
					for relic in players[p]["relics"].duplicate(): # free-standing artifacts hear it too
						fire_trigger(
							relic,
							"on_ally_death",
							dead_uid,
							{
								"dying_is_token": dying_is_token,
								"dying_card_id": dying_card_id,
								"dying_equipment": dying_equipment,
								"dying_was_sacrificed": dying_was_sacrificed,
							},
						)
					_fire_leader_passive(p, "on_ally_death")
					var died_event := GameEvent.new("unit_died", p, c)
					died_event.amount = dying_veneno_markers
					died_event.data = { "was_token": dying_is_token, "card_id": dying_card_id }
					if destroyer_player >= 0:
						died_event.data["destroyer_player"] = destroyer_player
					bus().emit(died_event)


## Resolve from the graveyard, so a second trigger or a competing return cannot duplicate it.
func shuffle_death_form(card: Card, into_id: String, top_count: int) -> void:
	if card == null or card.zone != "graveyard" or card.incarnation or card.is_token():
		return
	if top_count < 1 or String(CardDB.card(into_id).get("name", "")) != String(card.data().get("name", "")):
		return
	var player: Dictionary = players[card.owner]
	player["graveyard"].erase(card)
	var deck: Array = player["deck"]
	var depth := rng.randi_range(0, mini(deck.size(), top_count - 1))
	# A newly hidden card must not be trackable through its public battlefield UID.
	card.uid = _uid()
	card.card_id = into_id
	card.over = {}
	deck.insert(deck.size() - depth, card)
	_move(card, "deck")


## True when the unit's Ao Morrer takes it straight back from the graveyard to the hand (Vincent, Nerithia).
## The "card_moved" of that death says so ("returns_to_hand"), so a listener can ignore a unit that never stays.
func _returns_to_hand_after_death(effects: Array) -> bool:
	for effect: Effect in effects:
		if effect is ReturnToHandEffect and effect.trigger == "on_death" and effect.target_name == "self_card":
			return true
	return false


## True when the Encarnação schedules a delayed return on death or on entering the graveyard:
## it waits in the graveyard and returns as the Encarnação instead of going back to the Santuário.
func _incarnation_revives_after_death(effects: Array) -> bool:
	for effect: Effect in effects:
		if (
			effect is ReviveEffect and effect.action == "revive_self_delayed" and effect.keeps_incarnation
			and (effect.trigger == "on_death" or (effect.listen == "card_moved" and effect.scope == "self"
				and effect.listens_in("graveyard") and effect.when.get("to") == "graveyard"))
		):
			return true
	return false


## An Encarnação left in the graveyard with no return pending (the revive was stopped, or could not happen)
## goes back to the Santuário, exactly as an ordinary death of the Encarnação would have.
func _send_stranded_incarnations_home() -> void:
	for p in 2:
		for card: Card in players[p]["graveyard"].duplicate():
			if card.incarnation and card.pending_self_revive_turn <= 0:
				players[p]["graveyard"].erase(card)
				_move(card, "")
				_incarnation_leaves(p, card.uid)


## True when `source` is a unit whose card says "banish_what_it_kills", or that carries a Fragmento de Rai'Emofitir:
## a unit it would destroy (combat damage, Toque Letal, its own destroy effects) is banished instead.
func banishes_what_it_kills(source: Card) -> bool:
	return source != null and (bool(source.data().get("banish_what_it_kills", false)) or source.fragments > 0)


## Returns the Baluarte-like artifact of p, if any.
func _death_ward_of(p: int) -> Card:
	for relic: Card in players[p]["relics"]:
		if relic.data().get("death_ward", false):
			return relic
	return null


## Consumes the automatic ward when a unit would die. Banishment bypasses this death path.
## `source_uid` is the unit whose blow was cancelled (0 = not a unit), so the screen can show that blow landing.
func _consume_death_ward(victim: Card, source_uid := 0, spectral_opening := false) -> bool:
	var ward := _death_ward_of(victim.owner)
	if ward == null:
		return false
	emit_event(
		{
			"type": "death_prevented",
			"spectral_opening": spectral_opening,
			"player": victim.owner,
			"uid": victim.uid,
			"card_id": victim.card_id,
			"ward_uid": ward.uid,
			"ward_card_id": ward.card_id,
			"src": source_uid,
		}
	)
	destroy_relic(ward)
	return true


## Fallback for deaths from effects not intercepted at their damage/removal point.
## A death replacement changes the existing board object rather than queueing Ao Morrer.
## No unit died, so death listeners (including Coveiro Bis) never see this event.
func _replace_death_with_transform(unit: Card) -> bool:
	for effect: Effect in unit.effect_list():
		if effect.trigger != "on_death" or effect.action != "transform_self" or not effect.raw.get("instead_of_death", false):
			continue
		var next_form := String(effect.raw.get("into", ""))
		if next_form == unit.card_id or CardDB.card(next_form).get("type", "") != "unit":
			continue
		cleanse_unit_markers(unit)
		unit.unripe_dot_markers.clear()
		unit.damage = 0
		unit.frozen = 0
		unit.stunned = 0
		unit.condemned_turn = 0
		unit.heal_blocked_until = -1
		unit.sacrificed = false
		unit.lift_transform_debuffs()
		# If a temporary gift is also printed on the new form, its expiry must not strip that printed keyword.
		for keyword in CardDB.card(next_form).get("keywords", []):
			unit.temp_keywords.erase(keyword)
			unit.keywords_until_next_turn.erase(keyword)
			unit.keywords_until_owner_turn_end.erase(keyword)
		transform_into(unit, next_form)
		return true
	return false


## Continuous protection never grants Indestrutível (damage still hurts) and
## does not stop sacrifice or true banishment.
func ally_life_protector(victim: Card) -> Card:
	if victim == null or victim.zone != "board" or victim.sacrificed:
		return null
	for ally: Card in players[victim.owner]["board"]:
		if ally == victim or ally.hp_left() <= 0:
			continue
		for effect: Effect in ally.effect_list():
			if effect.trigger == "constante" and effect.action == "other_allies_life_floor":
				return ally
	return null

func protect_ally_life(victim: Card, source_uid := 0) -> bool:
	var protector := ally_life_protector(victim)
	if protector == null:
		return false
	emit_event({"type":"ally_life_protected", "uid":victim.uid, "player":victim.owner, "card_id":victim.card_id,
		"protector_uid":protector.uid, "src":source_uid})
	return true

func _prevent_unit_death(victim: Card) -> bool:
	if protect_ally_life(victim):
		victim.keep_alive_with_one_hp()
		return true
	if not _consume_death_ward(victim):
		return _save_unit_with_survival_ward(victim, "death")
	var total_hp := victim.hp_total()
	victim.damage = maxi(0, total_hp - 1)
	victim.condemned_turn = 0
	return true


## One shared insurance charge per controller; the current turn counts toward duration.
func arm_survival_ward(p: int, source_uid: int, turns: int) -> void:
	if survival_ward_active(p):
		return
	var until := turn + maxi(1, turns) - 1
	players[p]["survival_ward"] = {"until_turn": until, "source_uid": source_uid}
	emit_event({"type": "survival_ward_armed", "player": p, "uid": source_uid, "until_turn": until})


func survival_ward_active(p: int) -> bool:
	return int(players[p].get("survival_ward", {}).get("until_turn", -1)) >= turn


func _consume_survival_ward(p: int, target_uid: int, cause: String) -> bool:
	if not survival_ward_active(p):
		return false
	var ward: Dictionary = players[p]["survival_ward"]
	players[p].erase("survival_ward")
	var unit := find_unit(target_uid) if target_uid > 0 else null
	emit_event({"type": "survival_ward_saved", "player": p, "uid": target_uid,
		"src": ward["source_uid"], "cause": cause, "hp_after": 1,
		"card_id": unit.card_id if unit != null else ""})
	return true


func _save_unit_with_survival_ward(unit: Card, cause: String) -> bool:
	if unit == null or unit.zone != "board" or not _consume_survival_ward(unit.owner, unit.uid, cause):
		return false
	unit.temp_hp += maxi(0, 1 - unit.hp_total())
	unit.damage = unit.hp_total() - 1
	unit.banish_on_death = false
	unit.sacrificed = false
	unit.condemned_turn = 0
	return true


func check_leaders() -> void:
	if phase == "over":
		return
	var commander_defeats := [commander_damage_defeat(0), commander_damage_defeat(1)]
	var dead := [leader_is_down(0) or commander_defeats[0], leader_is_down(1) or commander_defeats[1]]
	if dead[0] or dead[1]:
		winner = 2 if dead[0] and dead[1] else (1 if dead[0] else 0)
		phase = "over"
		emit_event({ "type": "game_over", "winner": winner, "commander_defeats": commander_defeats })


## Leader passive ("passive": true in the leader's ability): runs its effects when `trigger` happens,
## once per turn if "once_per_turn", or at most "max_per_turn" times a turn. `trigger_unit_uid` is the unit that
## caused the trigger (the token that just entered): the passive's "random_other_ally_unit" never picks it.
## Depth-capped like unit triggers.
func _fire_leader_passive(p: int, trigger: String, trigger_unit_uid := 0) -> void:
	var ab: Dictionary = CardDB.leader(players[p]["leader_id"])["ability"]
	if not ab.get("passive", false) or ab.get("trigger", "") != trigger or _chain_stopped():
		return
	if ab.get("own_turn_only", false) and active != p:
		return
	if ab.get("once_per_turn", false) and players[p]["passive_used"]:
		return
	# "passive_uses" only exists for passives with a limit above 1 (it is wiped every turn start)
	if ab.has("max_per_turn") and int(players[p].get("passive_uses", 0)) >= int(ab["max_per_turn"]):
		return
	var passive_context := EffectContext.new(self, p, "")
	passive_context.self_uid = trigger_unit_uid
	var passive_effects := EffectRegistry.parse_list(ab["effects"])
	if _passive_conditions_all_fail(passive_effects, passive_context):
		return # e.g. Sobrecarga without enough unspent Momentum: do not announce a passive that does nothing
	if _passive_has_nobody_to_target(passive_effects, passive_context):
		return # e.g. Crescimento do Dossel when the only plant is the token that just entered
	players[p]["passive_used"] = true
	if ab.has("max_per_turn"):
		players[p]["passive_uses"] = int(players[p].get("passive_uses", 0)) + 1
	emit_event({ "type": "passive", "player": p })
	queue_trigger(PendingTrigger.new(null, passive_effects, passive_context))


## Checks permanent orb growth only, regardless of its source or whose turn it is.
func _queue_leader_orb_milestone(p: int, previous_orbs: int) -> void:
	var player: Dictionary = players[p]
	var current_orbs := mana_orb_count(p)
	if player.get("orb_milestone_reached", false) or previous_orbs >= current_orbs:
		return
	var ability: Dictionary = CardDB.leader(player["leader_id"]).get("ability", {})
	var rule: Dictionary = ability.get("orb_milestone", {})
	if not ability.get("passive", false) or rule.is_empty():
		return
	var threshold := int(rule["count"])
	if not (previous_orbs < threshold and current_orbs >= threshold):
		return
	player["orb_milestone_reached"] = true
	emit_event({"type": "passive", "player": p})
	queue_trigger(PendingTrigger.new(null, EffectRegistry.parse_list(rule["effects"]),
		EffectContext.new(self, p, "")))


## True when every effect of the passive is a random ally pick with no candidate, so firing it would
## only announce "ativou ..." and burn one of its uses for nothing.
func _passive_has_nobody_to_target(effects: Array, context: EffectContext) -> bool:
	if effects.is_empty():
		return false
	for effect: Effect in effects:
		var selector := effect.target as RandomTarget
		if selector == null or not selector.has_no_ally_candidates(context, effect):
			return false
	return true


## True when every effect of the passive has an "if" that fails right now, so firing it would only
## show a pointless "ativou ...".
func _passive_conditions_all_fail(effects: Array, context: EffectContext) -> bool:
	if effects.is_empty():
		return false
	for effect: Effect in effects:
		if effect.condition == null or effect.condition.check(context):
			return false
	return true


func _finish_turn() -> void:
	damage_redirects.clear()
	combat_reflect_owners.clear()
	if phase == "over":
		return
	players[active].erase("opening_cleanup_exempt")
	reset_snowball_level(active)
	# a Bateria bigger than the normal one (Agiota) shrinks back when the unit that gave it is gone
	for battery_owner in players.size():
		if int(players[battery_owner]["battery"]) > battery_cap(battery_owner):
			players[battery_owner]["battery"] = battery_cap(battery_owner)
			emit_event({ "type": "momentum", "player": battery_owner })
	# units borrowed with take_control go home now, before the end-of-turn cleanup below, so each is cleaned as its real owner's
	for thief_state in players:
		for c: Card in thief_state["board"].duplicate():
			if c.home_owner >= 0:
				_return_borrowed_unit(c)
	# Dona Gertrudes: the champions she borrowed from the hand leave the game now
	for p in players:
		for c: Card in p["board"].duplicate():
			if c.banish_at_turn_end:
				banish_unit(c)
	for p in players:
		for c in p["board"]:
			# Damage stays marked between turns. Temporary Vida soaked damage first, so when it
			# expires it takes that much damage away with it (a unit never dies from a buff ending).
			# Negative temporary Vida (a debuff "this turn") just wears off: it never adds damage.
			c.damage = maxi(0, c.damage - maxi(0, c.temp_hp))
			c.temp_hp = 0
			c.temp_atk = 0
			c.turn_armor = 0
			c.temp_critico = 0
			c.temp_rapidez = 0
			c.expire_stat_sources("end_turn")
			for kw in c.temp_keywords:
				c.keywords.erase(kw)
			c.temp_keywords.clear()
			for kw in c.lost_keywords: # a keyword taken away "this turn" comes back
				if not c.keywords.has(kw):
					c.keywords.append(kw)
			c.lost_keywords.clear()
			# keywords lent "until the end of the owner's turn" leave when the turn that ends now is the owner's own
			if c.owner == active:
				for kw in c.keywords_until_owner_turn_end:
					c.keywords.erase(kw)
				c.keywords_until_owner_turn_end.clear()
			if c.shield_until_end_turn:
				c.shield = false
			if c.magic_shield_until_end_turn:
				c.magic_shield = false
				c.magic_shield_until_end_turn = false
				c.magic_shield_expires_after_turn = 0
			if c.magic_shield_expires_after_turn > 0 and turn >= c.magic_shield_expires_after_turn:
				c.magic_shield = false
				c.magic_shield_expires_after_turn = 0
			if c.supreme_shield_expires == "end_turn":
				c.supreme_shield = false
				c.supreme_shield_expires = ""
			c.tide_mark = false
	# a free-standing artifact can hold a temporary Escudo Supremo too
	for relic_owner in players:
		for relic: Card in relic_owner["relics"]:
			if relic.supreme_shield_expires == "end_turn":
				relic.supreme_shield = false
				relic.supreme_shield_expires = ""
	# Freeze and stun are UCLA 2 markers: each wears off on its controller's end step.
	for c: Card in players[active]["board"]:
		_decay_unit_markers(c)
	# Rei Gelado: the frozen empty slots thaw at the END of their owner's turn, so that turn really felt them
	var ending: Dictionary = players[active]
	if int(ending["frozen_slots"]) > 0 and turn >= int(ending["frozen_slots_until"]):
		ending["frozen_slots"] = 0
		emit_event({ "type": "slots_thaw", "player": active })
	for player_state: Dictionary in players:
		for card: Card in player_state["hand"]:
			card.turn_discount = 0
	if _resolve_delayed_self_revives():
		check_state()
		if phase == "over":
			return
	emit_event({ "type": "end_turn", "player": active })
	for owner in range(2):
		if int(players[owner]["temporary_mana"]) > 0 or int(players[owner].get("nature_mana", 0)) > 0:
			players[owner]["temporary_mana"] = 0
			players[owner]["nature_mana"] = 0
			_sync_mana(owner)
			emit_event({"type": "momentum", "player": owner})
	refresh_scaling()
	if players[active]["extra_turn_pending"]:
		# an extra turn: the same player plays again instead of handing the turn over
		players[active]["extra_turn_pending"] = false
		players[active]["in_extra_turn"] = true # set before the turn starts, so its own Início do Turno cannot chain another
		emit_event({ "type": "extra_turn", "player": active })
		_start_turn(active, bool(players[active]["extra_turn_draws"]))
		return
	players[active]["in_extra_turn"] = false
	_start_turn(opponent(active), true)


## A ficha é independente do original: não retira a carta do cemitério nem copia seus bônus.
func schedule_token_summon(p: int, card_id: String, delay_turns: int, context: EffectContext) -> void:
	players[p]["scheduled_token_summons"].append({
		"card_id": card_id, "due_turn": turn + delay_turns,
		"source_uid": context.self_uid, "source_player": context.controller,
		"source_position": context.death_position, "source_row_size": context.death_row_size,
	})


func _resolve_scheduled_tokens() -> void:
	for p in 2:
		var scheduled: Array = players[p]["scheduled_token_summons"]
		players[p]["scheduled_token_summons"] = []
		for entry: Dictionary in scheduled:
			if bool(entry.get("end_step", false)) or int(entry["due_turn"]) > turn:
				players[p]["scheduled_token_summons"].append(entry)
				continue
			if not can_summon_card(p, String(entry["card_id"])):
				continue
			var card := Card.new(_uid(), String(entry["card_id"]), p)
			var slot := -1 if card.is_token() else rng.randi_range(0, normal_board(p).size())
			var visual := {}
			if card.card_id == "fenix_menor_ficha":
				visual = entry.duplicate()
				visual.erase("due_turn")
				visual["summon_vfx"] = "phoenix_rebirth"
			_summon(p, card, false, 0, {}, false, slot, false, false, visual)


func _resolve_delayed_self_revives() -> bool:
	var revived_any := false
	for p in 2:
		for card: Card in players[p]["graveyard"].duplicate():
			if card.pending_self_revive_turn <= 0 or card.pending_self_revive_turn > turn:
				continue
			var revive_atk := card.pending_self_revive_atk
			var revive_hp := card.pending_self_revive_hp
			var half_life := card.pending_self_revive_half_life
			card.pending_self_revive_half_life = false
			card.pending_self_revive_turn = 0
			card.pending_self_revive_atk = 0
			card.pending_self_revive_hp = 0
			if not (card.is_token() or has_free_slot(p)) or (not half_life and (revive_atk + card.lasting_growth_atk <= 0 or revive_hp + card.lasting_growth_hp <= 0)):
				continue
			players[p]["graveyard"].erase(card)
			var overrides: Dictionary = card.over.duplicate(true)
			if not half_life:
				overrides["atk"] = revive_atk
				overrides["hp"] = revive_hp
			card.uid = _uid()
			emit_event({ "type": "revive", "player": p, "card_id": card.card_id })
			var visual := {"summon_vfx": "jeff_return"} if card.card_id == "jeff" else {}
			if half_life:
				visual["half_life"] = true
			_summon(p, card, false, 0, overrides, false, -1, false, false, visual)
			revived_any = true
	for p in 2:
		var scheduled: Array = players[p]["scheduled_token_summons"]
		for entry: Dictionary in scheduled.duplicate():
			if not bool(entry.get("end_step", false)) or int(entry["due_turn"]) > turn:
				continue
			scheduled.erase(entry)
			var id := String(entry["card_id"])
			var overrides: Dictionary = entry["overrides"]
			if not can_summon_card(p, id, overrides):
				continue
			emit_event({ "type": "revive", "player": p, "card_id": id })
			_summon(p, Card.new(_uid(), id, p), false, 0, overrides, false, -1, false, false, {"half_life": true})
			revived_any = true
	_send_stranded_incarnations_home() # a return that found the field full leaves the Encarnação stranded
	return revived_any


## The Momentum p left unspent is about to be lost to the untap: each artifact with "momentum_store" keeps as much of it
## as it has room for (Bateria de Segunda Mão).
func _store_unspent_momentum(p: int, unspent: int) -> void:
	var left := unspent
	for relic: Card in players[p]["relics"]:
		var capacity := int(relic.data().get("momentum_store", 0))
		if left <= 0:
			return
		if capacity <= 0:
			continue
		var kept := mini(left, capacity - relic.stored_momentum)
		if kept <= 0:
			continue
		relic.stored_momentum += kept
		left -= kept
		emit_event({"type": "momentum_stored", "player": p, "uid": relic.uid, "stored": relic.stored_momentum})


## Arm the printed lifetime only once, when the physical card first enters a zone.
## Count actual own upkeeps, rather than assuming alternating turns (extra turns exist).
func _arm_next_upkeep_banish(card: Card) -> void:
	if card.banish_upkeep_player >= 0 or not card.data().get("banish_next_upkeep", false):
		return
	card.banish_upkeep_player = card.owner
	card.banish_upkeep_number = int(players[card.owner]["own_turns_started"]) + 1


## The deadline belongs to the player who received the card, not wherever the
## physical spell has since moved. A spell already cast/countered may still be
## retrieved until its deadline; it is not a ficha and goes to the Cemitério normally.
func _banish_expired_upkeep_cards(p: int) -> void:
	var upkeep_count := int(players[p]["own_turns_started"])
	for holder in players:
		for zone in ["hand", "deck", "graveyard", "exile", "banished"]:
			for card: Card in (holder[zone] as Array).duplicate():
				if card.banish_upkeep_player != p or card.banish_upkeep_number < 0 or card.banish_upkeep_number > upkeep_count:
					continue
				card.banish_upkeep_number = -1 # one deadline; a card already banished needn't move again
				if zone == "banished":
					continue
				holder[zone].erase(card)
				players[card.owner]["banished"].append(card)
				_move(card, "banished")
				emit_event({"type": "banish", "uid": card.uid, "player": card.owner, "card_id": card.card_id,
					"expired_upkeep": true})


func _start_turn(p: int, draw: bool) -> void:
	active = p
	priority = p
	step = "upkeep"
	window = ""
	turn_draw_pending = draw
	end_step_triggers_done = false
	pending_end_turn = false
	pending_combat = false
	stack_passed = false
	summon_window = false
	_summon_pending = false
	skip_rest_of_turn = [false, false]
	turn += 1
	_expire_plunder_offers()
	phase = "main"
	var pl: Dictionary = players[p]
	var next_orb_count := next_turn_mana_orb_count(p)
	pl["played_during_previous_own_turn"] = bool(pl.get("played_during_own_turn", false))
	pl["played_during_own_turn"] = false
	pl["own_turns_started"] += 1
	_banish_expired_upkeep_cards(p)
	var expired_wards: Array = pl["entry_interdictions"]
	if not expired_wards.is_empty():
		var expired_count := expired_wards.size()
		expired_wards.clear()
		emit_event({"type": "entry_interdiction_expired", "player": p, "count": expired_count})
	# a new round begins for p: what was healed/dealt since their previous turn started becomes "last round"
	pl["healing_last_round"] = int(pl["healing_this_round"])
	pl["healing_this_round"] = 0
	pl["damage_last_round"] = int(pl["damage_this_round"])
	pl["damage_this_round"] = 0
	# The first own upkeep grants the starting pool. Later upkeeps each add one.
	var first_own_turn := int(pl["own_turns_started"]) == 1
	var sources: Array = pl["mana_sources"]
	var previous_orbs := sources.size()
	var was_full := is_full_moon()
	var unspent := sources.count(true) if not first_own_turn else 0
	pl["unspent"] = unspent
	pl["saved_momentum"] = unspent
	if unspent >= UNSPENT_MOMENTUM_THRESHOLD:
		pl["unspent_turns"] += 1
	_store_unspent_momentum(p, unspent)
	sources.fill(true)
	for i in range(previous_orbs, next_orb_count):
		sources.append(true)
	pl["temporary_mana"] = 0
	pl["nature_mana"] = 0
	pl["battery"] = battery_cap(p)
	_sync_mana(p)
	refresh_scaling()
	for i in 2:
		var q: Dictionary = players[i]
		# once_per_turn: refreshed every turn, so instants can be used on either turn.
		# once_per_cycle: refreshed only when its owner's own turn starts.
		if i == p or not CardDB.leader(q["leader_id"])["ability"].get("once_per_cycle", false):
			q["ability_used"] = false
		q["passive_used"] = false
		q.erase("passive_uses")
	# remembered for the whole turn: a Leader ability with "blocked_after_debt" (Eryon's loan) cannot be
	# used on the turn its owner pays a Momentum debt, so the loan can't be rolled over forever
	var promised := int(pl["next_momentum"])
	pl["paid_debt_this_turn"] = promised < 0
	pl["next_momentum"] = 0
	if promised > 0:
		gain_momentum(p, promised)
	elif promised < 0:
		_pay(p, -promised, false)
	# what this turn began with, after the second-player bonus and any promise or debt: a "refresh" gain
	# (gain_momentum with "refresh": true) can win back spent Momentum only up to this
	pl["turn_start_momentum"] = int(pl["momentum"])
	pl["attacked"] = false
	blocks_this_turn = 0
	pl["played_two"] = false
	pl["ice_spell_discount_used"] = false
	# Only the active player’s cards recharge, even when activated on the opponent’s turn.
	for c: Card in pl["board"] + pl["relics"]:
		if c.activated_turn >= 0 and card_of(c).get("activated", {}).get("once_per_cycle", false):
			c.activated_turn = -1
	for c in pl["board"]:
		if c.temp_hp_until_next_turn > 0:
			c.damage = maxi(0, c.damage - c.temp_hp_until_next_turn)
			c.temp_hp_until_next_turn = 0
		# a Congelada or Atordoada unit stays tapped through this whole turn
		c.exhausted = false
		c.sick = false
		c.temp_armor = 0
		c.temp_atk_until_next_turn = 0
		c.expire_stat_sources("next_turn")
		if c.magic_shield_until_next_turn:
			c.magic_shield = false
			c.magic_shield_until_next_turn = false
			c.magic_shield_expires_after_turn = 0
		if c.supreme_shield_expires == "next_turn":
			c.supreme_shield = false
			c.supreme_shield_expires = ""
		for expiring_keyword in c.keywords_until_next_turn:
			c.keywords.erase(expiring_keyword)
		c.keywords_until_next_turn = []
		c.rapidez_until_next_turn = 0
		c.attacks_made = 0
	emit_event({ "type": "start_turn", "player": p, "turn": turn })
	emit_event({"type": "turn_step", "step": "upkeep", "player": p})
	_announce_full_moon(was_full)
	_forecast_outcome = 0
	_forecast_sources.clear()
	_forecast_previous_orbs = previous_orbs
	for unit: Card in players[opponent(p)]["board"]:
		if _has_trigger_effect(unit.effect_list(), "on_opp_forecast"):
			_forecast_sources.append(unit.uid)
	_offer_opening_forecast()


## Both directions are checked only on the controller's maintenance, never on play.
func _check_moon_forms(p: int) -> void:
	var moon := is_full_moon()
	for unit: Card in players[p]["board"].duplicate():
		if unit.is_silenced():
			continue
		var rule: Dictionary = unit.data().get("moon_form", {})
		var next_form := String(rule.get("full" if moon else "other", ""))
		if not next_form.is_empty() and next_form != unit.card_id:
			transform_into(unit, next_form, false, moon)


func _continue_upkeep(previous_orbs: int) -> void:
	var p := active
	if _check_upkeep_healing_goal(p):
		return
	var pl: Dictionary = players[p]
	_check_moon_forms(p)
	var upkeep_began := GameEvent.new("step_began", active)
	upkeep_began.data["step"] = "upkeep"
	bus().emit(upkeep_began)
	_resolve_scheduled_tokens()
	_regenerate_all_units()
	if phase == "over":
		return
	_tick_burning()
	_resolve_board_fragments(p)
	_resolve_condemned()
	bus().emit(GameEvent.new("turn_started", p))
	_queue_leader_orb_milestone(p, previous_orbs)
	_fire_leader_passive(p, "on_turn_start")
	for c in pl["board"].duplicate():
		# A unit killed by its own periodic damage no longer gets a turn-start trigger.
		if find_unit(c.uid) != null:
			# remembers whether it spent its own Armadura during its owner's previous turn (Farkoveth)
			c.armor_spent_last_turn = c.armor_spent_since_turn_start
			c.armor_spent_since_turn_start = false
			fire_trigger(c, "on_turn_start")
	_fire_any_turn_trigger(p, "on_any_turn_start")
	for c in players[opponent(p)]["board"].duplicate():
		if find_unit(c.uid) != null:
			fire_trigger(c, "on_opp_upkeep")
	for charm: Card in pl["enchantments"].duplicate():
		if phase == "over":
			return
		if charm.zone == "enchantments":
			fire_trigger(charm, "on_turn_start")
	if phase == "over":
		return
	for relic in pl["relics"].duplicate():
		fire_trigger(relic, "on_upkeep")
	for relic in players[opponent(p)]["relics"].duplicate():
		fire_trigger(relic, "on_opp_upkeep")
	check_state()
	stack_system().settle()


## "No Início/Fim de Qualquer Turno": unlike on_turn_start/on_turn_end (only the owner's own turn), these
## fire on every turn, for the units of BOTH players. The player whose turn it is goes first, then the
## opponent, so the order is predictable.
func _fire_any_turn_trigger(turn_player: int, trigger: String) -> void:
	for player_index in [turn_player, opponent(turn_player)]:
		for unit in players[player_index]["board"].duplicate():
			# A unit that died earlier in this same step no longer triggers.
			if find_unit(unit.uid) != null:
				fire_trigger(unit, trigger)


## Regeneração: at the start of every turn (either player's) all the damage of each unit that has it is
## healed. It happens before the periodic markers and the turn-start triggers, so damage dealt at the end of
## the previous turn (Flor Voraz) is still on the unit while end-of-turn effects resolve, and damage that
## the new turn itself deals (markers, turn-start triggers) stays on the unit.
func _regenerate_all_units() -> void:
	for pl in players:
		for unit: Card in pl["board"]:
			if has_kw(unit, "regeneracao") and not unit_heal_prevented(unit, unit.damage) and unit.damage > 0:
				var healed_amount: int = unit.damage
				unit.damage = 0
				players[unit.owner]["healing_this_round"] = int(players[unit.owner]["healing_this_round"]) + healed_amount
				emit_event(
					{ "type": "heal", "uid": unit.uid, "amount": healed_amount, "regeneration": true, "hp_after": unit.hp_left() }
				)
				_record_healing_goal(unit.owner, healed_amount)
				_emit_unit_life_restored(unit, healed_amount)
				if phase == "over":
					return
				_fire_leader_passive(unit.owner, "on_ally_healed", unit.uid)


## Resolves every periodic marker on every unit controlled by p, and on p's Leader, at the end of that turn.
## The markers put on during this very turn are still unripe and wait for the end of p's next turn.
func _resolve_dot_markers(p: int) -> void:
	for unit: Card in players[p]["board"].duplicate():
		for dot_id in unit.dot_markers.keys().duplicate():
			if dot_id != "queimadura":
				resolve_dot(unit, String(dot_id), false, true)
	for dot_id in players[p]["leader_dots"].keys().duplicate():
		if dot_id != "queimadura":
			_resolve_leader_dot(p, String(dot_id), false, true)
	# what is left, including what the ticks themselves added, is ripe for the next end of turn
	for unit: Card in players[p]["board"]:
		unit.unripe_dot_markers = { }
	players[p]["leader_unripe_dots"] = { }


## The Fragmentos on every unit controlled by p hurt it at the start of p's turn.
func _resolve_board_fragments(p: int) -> void:
	for unit: Card in players[p]["board"].duplicate():
		_resolve_fragments(unit)


## Keeps the unripe count of one marker kind from exceeding what is left of it.
func _trim_unripe_markers(unripe: Dictionary, dot_id: String, remaining: int) -> void:
	if remaining <= 0:
		unripe.erase(dot_id)
	elif int(unripe.get(dot_id, 0)) > remaining:
		unripe[dot_id] = remaining


## A Leader's markers hurt it by the same per-marker damage as a unit's and wear off the same way. It is normal
## damage, so Câmara de Êxtase still applies. While its Veneno is held (see veneno_is_held) the
## markers hurt but none wear off. `only_ripe` (the end-of-turn tick) leaves out the markers put on this turn.
func _resolve_leader_dot(p: int, dot_id: String, keep_markers := false, only_ripe := false) -> void:
	var total := leader_dot_markers(p, dot_id)
	var unripe: Dictionary = players[p]["leader_unripe_dots"]
	var markers := total - (mini(int(unripe.get(dot_id, 0)), total) if only_ripe else 0)
	if markers <= 0:
		return
	var held := keep_markers or veneno_is_held(dot_id, LEADER_UID[p])
	var consumed := 0 if held else markers
	var damage := leader_dot_damage(dot_id, markers)
	emit_event(
		{
			"type": "dot",
			"uid": LEADER_UID[p],
			"dot": dot_id,
			"amount": markers,
			"damage": damage,
			"total": total - consumed,
			"cleared": true,
			"held": held,
		}
	)
	_deal_dot_damage(LEADER_UID[p], damage, dot_id)
	if held:
		return
	# markers added by a trigger during the damage above wait for the next turn
	var remaining := leader_dot_markers(p, dot_id) - consumed
	if remaining > 0:
		players[p]["leader_dots"][dot_id] = remaining
	else:
		players[p]["leader_dots"].erase(dot_id)
	_trim_unripe_markers(unripe, dot_id, remaining)


## True when the Veneno markers of `target_uid` (a unit, or a Leader's negative uid) are not consumed
## right now: either a Greve Geral dos Antídotos is running, or a Leader's own hold is.
func veneno_is_held(dot_id: String, target_uid: int) -> bool:
	if dot_id != "veneno":
		return false
	if turn >= veneno_held_from and turn <= veneno_held_until:
		return true
	var leader_player := LEADER_UID.find(target_uid)
	if leader_player < 0:
		return false
	var leader_state: Dictionary = players[leader_player]
	return turn >= int(leader_state["leader_veneno_held_from"]) and turn <= int(leader_state["leader_veneno_held_until"])


## Nobody's Veneno is consumed at the end of the next `turn_starts` turns (of either player).
func hold_veneno_for_everyone(turn_starts: int) -> void:
	if turn > veneno_held_until:
		veneno_held_from = turn + 1
	veneno_held_until = maxi(veneno_held_until, turn + turn_starts)
	emit_event({ "type": "veneno_hold", "player": -1, "turn_starts": turn_starts })


## The Veneno on the Leader of player `p` is not consumed at the end of the next `turn_starts` turns of
## that Leader's controller.
func hold_veneno_on_leader(p: int, turn_starts: int) -> void:
	var first_turn_start := turn + (2 if p == active else 1)
	var until := first_turn_start + 2 * (turn_starts - 1)
	if turn > int(players[p]["leader_veneno_held_until"]):
		players[p]["leader_veneno_held_from"] = turn + 1
	players[p]["leader_veneno_held_until"] = maxi(int(players[p]["leader_veneno_held_until"]), until)
	emit_event({ "type": "veneno_hold", "player": p, "turn_starts": turn_starts })


## True while the Leader of player `p` cannot recover Vida (see block_healing_on_leader).
func leader_heal_blocked(p: int) -> bool:
	return turn <= int(players[p]["leader_heal_blocked_until"])


## True while `unit` cannot recover Vida (see block_healing_on_unit).
func unit_heal_blocked(unit: Card) -> bool:
	return unit != null and turn <= unit.heal_blocked_until


## True when the block keeps the Leader of player `p` from recovering `amount` Vida it was really missing; the
## player sees "Bloqueada!" (heal_prevented). A heal that would have recovered nothing anyway stays silent.
func leader_heal_prevented(p: int, amount: int) -> bool:
	if not leader_heal_blocked(p):
		return false
	if potential_leader_heal(p, amount) > 0:
		emit_event({ "type": "heal_prevented", "uid": LEADER_UID[p] })
	return true


## Same as leader_heal_prevented, for a unit: reports the block only when `amount` would really have healed damage.
func unit_heal_prevented(unit: Card, amount: int) -> bool:
	if not unit_heal_blocked(unit):
		return false
	if amount > 0 and unit.damage > 0:
		emit_event({ "type": "heal_prevented", "uid": unit.uid })
	return true


## The last game turn a heal block is active. It covers the rest of the current turn and runs through the end
## of the blocked side's controller `p` having played `turns` more turns.
func _heal_block_last_turn(p: int, turns: int) -> int:
	var first_turn_of_controller := turn + (2 if p == active else 1)
	return first_turn_of_controller + 2 * (turns - 1)


## The Leader of player `p` cannot recover Vida for `turns` of its controller's next turns.
## A longer block already running is never shortened.
func block_healing_on_leader(p: int, turns: int) -> void:
	players[p]["leader_heal_blocked_until"] = maxi(int(players[p]["leader_heal_blocked_until"]), _heal_block_last_turn(p, turns))
	emit_event({ "type": "heal_block", "uid": LEADER_UID[p], "turns": turns })


## `unit` cannot recover Vida for `turns` of its controller's next turns. A longer block already running is never shortened.
func block_healing_on_unit(unit: Card, turns: int) -> void:
	unit.heal_blocked_until = maxi(unit.heal_blocked_until, _heal_block_last_turn(unit.owner, turns))
	emit_event({ "type": "heal_block", "uid": unit.uid, "turns": turns })


## Until the start of player `p`'s next turn, the Veneno tick of every poisoned unit deals damage equal to
## that unit's current Vida. When `p` casts it on their own turn it only reaches the end of the opponent's
## turn; cast on the opponent's turn, it also reaches the end of that turn.
func make_veneno_lethal_until_next_turn_of(p: int) -> void:
	var next_turn_start := turn + (2 if p == active else 1)
	if turn > veneno_lethal_until:
		veneno_lethal_from = turn + 1 if p == active else turn
	veneno_lethal_until = maxi(veneno_lethal_until, next_turn_start - 1)
	emit_event({ "type": "veneno_lethal", "player": p })


## Carries out every sentence that is due: a Condenada unit (on either board) dies when the turn
## number stored on it arrives. Indestrutível survives, but the mark is spent either way.
func _resolve_condemned() -> void:
	for player_index in 2:
		for unit: Card in players[player_index]["board"].duplicate():
			if not unit.is_condemned() or unit.condemned_turn > turn:
				continue
			unit.condemned_turn = 0
			if unit.has_kw("indestrutivel") or protect_ally_life(unit):
				emit_event({ "type": "doom_resisted", "uid": unit.uid })
				continue
			if not _save_unit_with_survival_ward(unit, "death"):
				unit.damage = 1000000
				emit_event({ "type": "doom", "uid": unit.uid })
	# Clear the dead right away, so a doomed unit gets no start-of-turn trigger.
	check_state()


## Resolves one marker type. Only the markers present when this call starts are consumed;
## a new marker added by an on_survive_damage trigger remains for the next turn. Every marker wears off,
## except while Veneno is held (see veneno_is_held): the markers hurt and stay.
## `keep_markers` (a card effect, Coagulhão) holds them the same way for this one tick, for any marker kind.
## `only_ripe` (the end-of-turn tick) leaves out the markers put on during the controller's own turn.
func resolve_dot(unit: Card, dot_id: String, keep_markers := false, only_ripe := false) -> void:
	if unit == null:
		return
	var total := int(unit.dot_markers.get(dot_id, 0))
	var markers := total - (mini(int(unit.unripe_dot_markers.get(dot_id, 0)), total) if only_ripe else 0)
	if markers <= 0:
		return
	var damage := dot_damage(dot_id, unit, markers)
	var held := keep_markers or dot_id == "queimadura" or veneno_is_held(dot_id, unit.uid)
	var consumed := 0 if held else markers
	emit_event(
		{
			"type": "dot",
			"uid": unit.uid,
			"dot": dot_id,
			"amount": markers,
			"damage": damage,
			"total": total - consumed,
			"cleared": true,
			"held": held,
		}
	)
	_deal_dot_damage(unit.uid, damage, dot_id)
	if held:
		return
	var remaining := int(unit.dot_markers.get(dot_id, 0)) - consumed
	if remaining > 0:
		unit.dot_markers[dot_id] = remaining
	else:
		unit.dot_markers.erase(dot_id)
	_trim_unripe_markers(unit.unripe_dot_markers, dot_id, remaining)


## Calculates the damage for one periodic marker type without applying it. `tick_turn` is the turn whose end
## does the ticking (the current turn by default); Neráxia's window is read at that turn.
func dot_damage(dot_id: String, unit: Card, markers: int, tick_turn := -1) -> int:
	if unit == null or markers <= 0 or has_kw(unit, "inabalavel"):
		return 0
	if dot_id == "queimadura":
		var life := hp_left(unit)
		if life <= 0 or has_kw(unit, "indestrutivel"):
			return 0
		return maxi(1, floori(life * 0.5))
	if DOT_RULES.get(dot_id, "flat") != "poison":
		return markers
	var normal_damage := markers * VENENO_DAMAGE_PER_MARKER
	var window_turn := turn if tick_turn < 0 else tick_turn
	if dot_id == "veneno" and window_turn >= veneno_lethal_from and window_turn <= veneno_lethal_until:
		# Neráxia's window: the tick takes all the Vida the unit has left (never less than the normal tick)
		return maxi(normal_damage, unit.hp_left())
	return normal_damage


## Same calculation for a Leader's markers (a Leader is not a Card, so dot_damage cannot take it).
func leader_dot_damage(dot_id: String, markers: int) -> int:
	if markers <= 0 or dot_id == "queimadura":
		return 0
	return markers * VENENO_DAMAGE_PER_MARKER if DOT_RULES.get(dot_id, "flat") == "poison" else markers


## All the damage the markers a unit holds right now will deal at the end of its controller's turn,
## for Veneno/Sangramento (2 per marker), plus the next start-of-turn Queimadura if present.
func pending_dot_damage(unit: Card) -> int:
	var tick_turn := turn if players[active]["board"].has(unit) else turn + 1
	var total := 0
	for dot_id in unit.dot_markers:
		total += dot_damage(String(dot_id), unit, int(unit.dot_markers[dot_id]), tick_turn)
	return total


## The same for the Leader of player `p`.
func pending_leader_dot_damage(p: int) -> int:
	var total := 0
	for dot_id in players[p]["leader_dots"]:
		total += leader_dot_damage(String(dot_id), leader_dot_markers(p, String(dot_id)))
	return total


## True when the markers a unit already holds are enough to kill it at its next tick: more markers on it
## would change nothing. A marker ignores Armadura and the shields, but an Indestrutível unit survives it.
func dots_already_kill_unit(unit: Card) -> bool:
	return not has_kw(unit, "indestrutivel") and pending_dot_damage(unit) >= hp_left(unit)


## The same for the Leader of player `p`.
func dots_already_kill_leader(p: int) -> bool:
	return pending_leader_dot_damage(p) >= int(players[p]["leader_hp"])


## Test helpers: apply one raw effect dictionary / run raw effect dictionaries as a trigger would.
func _apply_effect(player: int, effect_data: Dictionary, target_uid: int, source_card_id := "") -> void:
	var context := EffectContext.new(self, player, "")
	context.source_card_id = source_card_id
	EffectRegistry.parse(effect_data).apply_to(context, target_uid)


func _run_effect_dicts(player: int, effects: Array, trigger: String, chosen: int, self_uid: int, source_card_id := "") -> void:
	var context := EffectContext.new(self, player, trigger)
	context.chosen_target = chosen
	context.self_uid = self_uid
	context.source_card_id = source_card_id
	_run_effects(context, effects)


func forced_attackers(_p: int) -> Array[int]:
	return []


func must_attack(_c: Card) -> bool:
	return false


func inert_combat_override_active(c: Card) -> bool:
	if c == null:
		return false
	for effect: Dictionary in card_of(c).get("effects", []):
		if effect.get("trigger", "") != "constante" or effect.get("action", "") != "inert_combat_override":
			continue
		if inert_combat_override_ally_count(c, effect) > 0:
			return true
	return false


func inert_combat_override_ally_count(c: Card, effect: Dictionary) -> int:
	if c == null or c.owner < 0 or c.owner >= players.size():
		return 0
	var minimum_atk := int(effect.get("ally_atk_at_least", 5))
	var count := 0
	for ally: Card in players[c.owner]["board"]:
		if ally == c or hp_left(ally) <= 0:
			continue
		if atk_of(ally) >= minimum_atk:
			count += 1
	return count


func fire_combat_start_triggers(attacker: int) -> void:
	_fire_any_turn_trigger(attacker, "on_combat_start")


func toggle_attacker(p: int, attacker_uid: int) -> Array:
	if not combat_system().toggle_attacker(p, attacker_uid):
		return []
	emit_event({ "type": "attacker_selection", "player": p, "attackers": combat_system().selected_attackers.duplicate() })
	return flush_events()


func select_all_attackers(p: int) -> Array:
	if not combat_system().select_all_attackers(p):
		return []
	emit_event({ "type": "attacker_selection", "player": p, "attackers": combat_system().selected_attackers.duplicate() })
	return flush_events()


func declare_attackers(p: int) -> Array:
	if not combat_system().declare_attackers(p):
		return []
	stack_system().settle()
	return flush_events()


func declare_all_attackers(p: int) -> Array:
	if not combat_system().declare_all_attackers(p):
		return []
	stack_system().settle()
	return flush_events()


func assign_blocker(p: int, attacker_uid: int, blocker_uid: int) -> Array:
	if not combat_system().assign_blocker(p, attacker_uid, blocker_uid):
		return []
	return flush_events()


func unassign_blocker(p: int, blocker_uid: int, attacker_uid := 0) -> Array:
	if not combat_system().unassign_blocker(p, blocker_uid, attacker_uid):
		return []
	return flush_events()


func confirm_blockers(p: int) -> Array:
	if not combat_system().confirm_blockers(p):
		return []
	stack_system().settle()
	return flush_events()


func adjust_damage_assignment(p: int, attacker_uid: int, blocker_uid: int, delta: int) -> Array:
	if not combat_system().adjust_damage_assignment(p, attacker_uid, blocker_uid, delta):
		return []
	return flush_events()


func reset_damage_assignment(p: int) -> Array:
	if not combat_system().reset_damage_assignment(p):
		return []
	return flush_events()


func confirm_damage_assignments(p: int) -> Array:
	if not combat_system().confirm_damage_assignments(p):
		return []
	stack_system().settle()
	return flush_events()


func _complete_end_turn_request() -> void:
	pending_end_turn = false
	pending_combat = false
	_begin_end_step()


## The player going second in Grande Comandante keeps the excess through their first cleanup.
func opening_cleanup_exempt(p: int) -> bool:
	return bool(players[p].get("opening_cleanup_exempt", false))


func _complete_end_step() -> void:
	if phase == "over":
		return
	if not _forecasts.is_empty():
		_reveal_forecasts()
		check_state()
		if phase != "main" or not stack.is_empty():
			return # any rewards' triggers resolve in the existing final-step window
	step = "cleanup"
	window = ""
	emit_event({ "type": "turn_step", "step": "cleanup", "player": active })
	if not opening_cleanup_exempt(active) and players[active]["hand"].size() > HAND_LIMIT:
		phase = "discard"
		emit_event({ "type": "discard_required", "player": active, "count": players[active]["hand"].size() - HAND_LIMIT })
	else:
		_finish_turn()


func stop_step() -> String:
	if phase == "combat":
		return "combat"
	if phase == "main" and step in STOP_STEPS:
		return step
	return ""


func stop_on(p: int, own: bool, step_key: String) -> bool:
	if own and step_key in ["main1", "main2"]:
		return true # your own main phases always stop: only you can say "combat" or "end the turn"
	var side: Dictionary = (stops[p] as Dictionary).get("own" if own else "opp", {})
	return bool(side.get(step_key, true))


func stops_here(p: int) -> bool:
	var step_key := stop_step()
	return step_key == "" or stop_on(p, p == active, step_key)


func set_stop(p: int, own: bool, step_key: String, on: bool) -> Array:
	if step_key not in STOP_STEPS:
		return []
	var side_key := "own" if own else "opp"
	var player_stops: Dictionary = stops[p]
	var side: Dictionary = player_stops.get(side_key, {})
	side[step_key] = on
	player_stops[side_key] = side
	if not on:
		stack_system().settle()
	return flush_events()


func load_stops(p: int, saved: Dictionary) -> void:
	var clean := {}
	for side_key in ["own", "opp"]:
		var side := {}
		var saved_side = saved.get(side_key, {})
		if saved_side is Dictionary:
			for step_key in STOP_STEPS:
				if (saved_side as Dictionary).has(step_key):
					side[step_key] = bool(saved_side[step_key])
		clean[side_key] = side
	stops[p] = clean


func _advance_turn_step(next_step: String) -> void:
	step = next_step
	window = ""
	priority = active
	stack_passed = false
	emit_event({ "type": "turn_step", "step": next_step, "player": active })
	var began := GameEvent.new("step_began", active)
	var phase_step := "main" if next_step in ["main1", "main2"] else next_step
	began.data["step"] = phase_step
	bus().emit(began)


func _enter_draw_step() -> void:
	_advance_turn_step("draw")
	if turn_draw_pending:
		_draw(active, 1, true)
	turn_draw_pending = false
	check_state()


func _end_action_hold(events: Array) -> Array:
	_trigger_hold = maxi(0, _trigger_hold - 1)
	if _trigger_hold == 0 and not _pending.is_empty() and phase in ["main", "combat"]:
		check_state()
		stack_system().settle()
		events.append_array(flush_events())
	return events


func flush_pending_to_stack() -> void:
	if _pending.is_empty():
		return
	if stack.size() >= MAX_TRIGGERS_PER_ACTION * 2:
		_pending.clear() # a trigger loop ran away: it stops here
		return
	var waiting: Array = _pending
	_pending = []
	var ordered: Array = []
	for want_active in [true, false]:
		for pt in waiting:
			if (pt.controller() == active) == want_active:
				ordered.append(pt)
	for pt: PendingTrigger in ordered:
		var source: Card = pt.source
		var item := {
			"sid": _uid(), "player": pt.controller(), "kind": "trigger",
			"uid": source.uid if source != null else 0, "card_id": source.card_id if source != null else "",
			"target": pt.context.chosen_target if find_unit(pt.context.chosen_target) != null else 0,
			"target2": pt.context.second_target if find_unit(pt.context.second_target) != null else 0, "speed": "rapido",
			"trigger_as": _trigger_display_key(pt.effects, pt.announce_as, pt.announce_as),
		}
		if source != null and pt.context.trigger == "on_enter":
			item["enter_ability"] = true
		_trigger_items[int(item["sid"])] = pt
		stack.append(item)
		emit_event({ "type": "stack_push", "item": item.duplicate() })
	summon_window = false
	_summon_pending = false
	stack_passed = false
	priority = active


func take_trigger_item(sid: int) -> PendingTrigger:
	var pt: PendingTrigger = _trigger_items.get(sid)
	_trigger_items.erase(sid)
	return pt


func _continue_effect_choices() -> void:
	while phase not in ["effect_choice", "search"] and not _effect_choice_continuations.is_empty():
		var continuation: Dictionary = _effect_choice_continuations.pop_front()
		if continuation.has("parent_context"):
			continuation["parent_context"].absorb_choice_results(continuation["child_context"])
		else:
			_run_effects(continuation["context"], continuation["effects"], not continuation.get("fresh", false))


func resume_effect_choice_after_search() -> void:
	if phase in ["search", "effect_choice"] or _effect_choice_continuations.is_empty():
		return
	_spell_resolving = _effect_choice_spell_resolving
	_continue_effect_choices()
	_spell_resolving = false
	if phase in ["effect_choice", "search"]:
		return
	stack_system().resume_choice_resolution()
	check_state()


func _has_trigger_effect(effects: Array, trigger: String) -> bool:
	for effect in effects:
		var effect_trigger: String = effect.trigger if effect is Effect else String(effect.get("trigger", ""))
		if effect_trigger == trigger:
			return true
	return false

## Classify the whole ability, not the entire card: a source can have unrelated
## triggers. An effect that does more than produce mana keeps its normal stack window.
func _is_temporary_orb_ability(effects: Array, trigger := "") -> bool:
	var relevant := effects if trigger.is_empty() else effects.filter(
		func(e): return String(e.get("trigger", "")) == trigger,
	)
	return _temporary_orb_payload(relevant) == 1


## 1 = immediate orb ability or scheduled temporary gain, 0 = no effect, -1 = non-mana.
## Recognize a controller's optional refill (Eletroad) and a sacrifice whose sole
## payoff is mana (Eryon). A draw, opposing target or non-mana choice disqualifies it.
func _temporary_orb_payload(effects: Array) -> int:
	var produces := false
	for e: Dictionary in effects:
		var act := String(e.get("action", ""))
		var target := String(e.get("target", ""))
		if act == "sacrifice" and target in ["ally_unit", "other_ally_unit"]:
			if _temporary_orb_payload(e.get("then", [])) != 1:
				return -1
			produces = true
			continue
		if target not in ["", "none", "self", "own_leader"]:
			return -1
		match act:
			"gain_momentum":
				if e.get("refresh", false) or (int(e.get("amount", 0)) <= 0 and e.get("amount_from", "") != "sacrificed_cost"):
					return -1
				produces = true # next_turn schedules the gain now; it does not advance its payout.
			"refill_eletroad_mana":
				produces = true # keep the existing immediate choice and built-in play restriction.
			"choose_effect":
				if e.get("chooser", "self") == "opponent":
					return -1
				for option: Dictionary in e.get("options", []):
					var kind := _temporary_orb_payload(option.get("effects", []))
					if kind < 0:
						return -1
					produces = produces or kind == 1
			"shout":
				pass
			_:
				return -1
	return 1 if produces else 0


## Legacy untargeted immediate resource activations (including the Bateria) still bypass the stack.
func is_mana_ability(ab: Dictionary, spec: String) -> bool:
	if spec != "" or ab.has("extra_cost") or ab["effects"].is_empty():
		return false
	for effect: Dictionary in ab["effects"]:
		if String(effect.get("action", "")) not in ["gain_momentum", "refill_mana_orbs", "gain_battery"] or bool(effect.get("next_turn", false)):
			return false
	return true


## No separate Source deck: the UCLA 2 automatic step advances into draw with orbs unchanged.
func _enter_channel_step() -> void:
	_enter_draw_step()


func _begin_end_step() -> void:
	step = "end"
	window = ""
	priority = active
	if not end_step_triggers_done:
		end_step_triggers_done = true
		# Remove temporary Réquiem returns before the remaining permanents see the end step.
		var had_requiem_returns := false
		for seat in [active, opponent(active)]:
			for card: Card in players[seat]["board"].duplicate():
				if card.requiem_sacrifice_turn == turn:
					card.requiem_sacrifice_turn = -1
					_sacrifice_unit(seat, card)
					had_requiem_returns = true
		if had_requiem_returns:
			_move_dead_units()
		var began := GameEvent.new("step_began", active)
		began.data["step"] = "end"
		bus().emit(began)
		bus().emit(GameEvent.new("turn_ended", active))
		for c in players[active]["board"].duplicate():
			fire_trigger(c, "on_turn_end")
		_fire_deck_effects(active, "on_turn_end") # internal hook of deck_effects, not a trigger a card can print
		_resolve_fragment_payoffs(active)
		_fire_any_turn_trigger(active, "on_any_turn_end")
		_resolve_dot_markers(active)
		check_state()
	if phase != "over":
		emit_event({ "type": "turn_step", "step": "end", "player": active })


func _decay_unit_markers(c: Card) -> void:
	if not c.has_markers():
		return
	var lost: Dictionary = c.decay_markers()
	if lost["frozen"] > 0:
		if c.frozen == 0:
			emit_event({ "type": "thaw", "uid": c.uid })
		else:
			emit_event({ "type": "marker_lost", "uid": c.uid, "kind": "congelamento", "left": c.frozen })
	if lost["stunned"] > 0:
		if c.stunned == 0:
			emit_event({ "type": "stun_end", "uid": c.uid })
		else:
			emit_event({ "type": "marker_lost", "uid": c.uid, "kind": "atordoamento", "left": c.stunned })

## Snapshot both boards before applying start-of-turn Queimadura, as in UCLA 3.
## It is a binary status that persists through ticks, not an end-step marker.
func _tick_burning() -> void:
	var ticks: Array[Dictionary] = []
	for seat in [active, opponent(active)]:
		for unit: Card in players[seat]["board"]:
			if int(unit.dot_markers.get("queimadura", 0)) <= 0 or has_kw(unit, "indestrutivel"):
				continue
			var damage := dot_damage("queimadura", unit, 1)
			if damage > 0:
				ticks.append({"uid": unit.uid, "damage": damage})
	for tick in ticks:
		var uid := int(tick["uid"])
		emit_event({"type": "dot", "uid": uid, "dot": "queimadura", "amount": 1,
			"damage": tick["damage"], "total": 1, "cleared": true, "held": true})
		_deal_dot_damage(uid, int(tick["damage"]), "queimadura")

## Repulsão uses UCLA 1 mana only; there is no Deck de Fontes or Tributo.
func repulsao_of(unit: Card) -> int:
	if unit == null or not has_kw(unit, "repulsao"):
		return 0
	var printed := maxi(1, int(unit.data().get("repulsao_level", 1))) if unit.keywords.has("repulsao") else 0
	return maxi(1, printed + unit.aura_keywords.count("repulsao") + unit.surge_keywords.count("repulsao"))


## Only enemy units, and each uid contributes its tax at most once.
func repulsao_tax(p: int, target_uids: Array) -> int:
	var seen := {}
	var tax := 0
	for value in target_uids:
		var uid := int(value)
		if seen.has(uid):
			continue
		seen[uid] = true
		var unit := find_unit(uid)
		if unit != null and unit.owner != p:
			tax += repulsao_of(unit)
	return tax


func affordable_aims(p: int, targets: Array, base: int, battery: bool) -> Array:
	var available := budget(p, battery) - base
	return targets.filter(func(uid): return repulsao_tax(p, [uid]) <= available)


func castable_card(p: int, uid: int) -> Card:
	return _castable_card(p, uid)


func is_prepared_ready(p: int, c: Card) -> bool:
	return c != null and c.zone == "exile" and c.owner == p and c.prepared_turn >= 0 and c.prepared_turn < turn


## A Pilhagem offer is distinct from Preparar: a plundered card is never free.
func is_plunder_ready(p: int, c: Card) -> bool:
	return c.zone == "exile" and c.owner == p and c.plunder_until >= turn


## Move the temporary play permission to the original owner's zone, never to their hand
## merely because the offer ended. The card is still in exile in that case.
func _redirect_plunder_to_owner(c: Card, zone: String) -> void:
	var home := c.plunder_home
	if c.owner != home:
		players[c.owner][zone].erase(c)
		var destination: Array = players[home][zone]
		if zone == "deck":
			destination.insert(rng.randi_range(0, destination.size()), c)
		else:
			destination.append(c)
	c.owner = home
	c.plunder_home = -1
	c.plunder_until = -1
	c.plunder_group = 0


func _end_plunder_offer(p: int, group: int) -> void:
	for c: Card in (players[p]["exile"] as Array).duplicate():
		if c.plunder_group == group and c.plunder_home >= 0:
			_banish_expired_plunder(c)


func _expire_plunder_offers() -> void:
	for p in players:
		for c: Card in (p["exile"] as Array).duplicate():
			if c.plunder_home >= 0 and c.plunder_until < turn:
				_banish_expired_plunder(c)


func _banish_expired_plunder(c: Card) -> void:
	players[c.owner]["exile"].erase(c)
	players[c.owner]["banished"].append(c)
	_move(c, "banished")


## Pilhagem X: exile the top X face up, with permission to play one until the
## end of your next turn. An empty deck simply has nothing to plunder.
func plunder(p: int, amount: int) -> Array:
	var victim := opponent(p)
	var deck: Array = players[victim]["deck"]
	var taken: Array[Card] = []
	var group := 0
	var until := turn + (2 if active == p else 1)
	for i in mini(amount, deck.size()):
		var c: Card = deck.pop_back()
		if group == 0:
			group = c.uid
		c.owner = p
		c.plunder_home = victim
		c.plunder_until = until
		c.plunder_group = group
		players[p]["exile"].append(c)
		_move(c, "exile")
		taken.append(c)
	if not taken.is_empty():
		emit_event({
			"type": "plunder", "player": p, "from": victim,
			"uids": taken.map(func(c: Card) -> int: return c.uid),
			"cards": taken.map(func(c: Card) -> String: return c.card_id),
		})
	return taken


## Cards in the extra fan waiting for Preparar or an open Pilhagem offer.
func prepared_cards(p: int) -> Array:
	var out: Array = []
	for c: Card in players[p]["exile"]:
		if c.owner == p and (c.prepared_turn >= 0 or c.exile_discount_turn >= 0 or is_plunder_ready(p, c) or c.over.get("thorson_exiled_spell", false)):
			out.append(c)
	return out


func playable_prepared_cards(p: int) -> Array:
	var out: Array = []
	for c: Card in prepared_cards(p):
		if can_play(p, c.uid):
			out.append(c)
	out.reverse()
	return out


func can_prepare(p: int, hand_uid: int) -> bool:
	var c := _hand_card(p, hand_uid)
	if c == null or not _sorcery_time(p):
		return false
	var cd := CardDB.card(c.card_id)
	if not (cd.get("keywords", []) as Array).has("preparar"):
		return false
	return int(cd.get("preparar_cost", 0)) <= budget(p, false)


func prepare_card(p: int, hand_uid: int) -> Array:
	if not can_prepare(p, hand_uid):
		return []
	var inst := _hand_card(p, hand_uid)
	var cd := CardDB.card(inst.card_id)
	var cost := int(cd.get("preparar_cost", 0))
	_pay(p, cost, false)
	players[p]["hand"].erase(inst)
	players[p]["exile"].append(inst)
	inst.prepared_turn = turn
	_move(inst, "exile")
	emit_event({ "type": "prepare", "player": p, "uid": inst.uid, "card_id": inst.card_id, "cost": cost })
	return flush_events()
