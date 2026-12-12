class_name DeckEffect
extends Effect
## Effects that open a deck choice after their trigger resolves, told apart by `action`:
## "search_deck": the player picks a matching card from the deck.
##   Filters (read by GameState._begin_search): essence, element, max_cost, type, types_any (one of several types), tribe,
##   card_ids (only those named cards), top (only the N cards on top of the deck are searched; the player must take
##   one eligible card and the looked-at cards not taken go, shuffled among themselves, to the bottom of the deck
##   instead of a shuffle. If none is eligible the player still sees the cards and the only way out is to
##   shuffle the deck, then `fallback_draw` still applies). Without "top" the whole deck is searched: the player sees the entire deck in its order (top first), must take an
##   eligible card unless "optional": true, and the deck is shuffled afterwards; a whiff shows the deck dimmed with the
##   same "shuffle the deck" exit. Keep that for very narrow filters (a single named card, like a specific card id);
##   a broad filter over the whole deck is too strong.
##   `attach_fragment` (Partir-se): the card taken never reaches the hand. It is banished and becomes a Fragmento on the unit
##   the player chose as target ("ally_fragment_bearer"); the card's own effects (like a search for another copy) never run.
##   `attach_fragment_hp` (Partir-se): the unit also gains that much permanent Vida. With `attach_fragment` the search never whiffs:
##   when the looked-at cards hold no Fragmento (or the deck is empty), the Fragmento is conjured onto the unit anyway and still counts as given.
## "discard_hand_pick": the player picks one card from their own hand and discards it to
##   the graveyard.
##   `who` (default "self"): "opponent" makes the OPPONENT pick the card from their own hand (Calvin Sem-Face); an empty hand does nothing.
## "discard_if_over" (Soren): BOTH players holding MORE than `limit` cards (default 4) discard `amount` (default 1) cards
##   from their own hand to the graveyard. The controller chooses first, then the opponent; a player at the limit or below discards nothing.
## "enemy_sacrifice_pick" (Censo de Baixas): the OPPONENT picks one unit they control and sacrifices it (it dies, no Escudo
##   Supremo, Ao Morrer still triggers). With exactly one unit it is sacrificed without asking; with none nothing happens.
## "summon_hand_pick": the player picks a unit card of the given `rarity` (e.g. "champion"; "" = any) from
##   their own hand and it enters the board for free. It is banished when the turn ends.
## "grave_retrieve": the player picks a copy of `card_id` (or of any card in the `card_ids` list) from their own
## graveyard and takes it to the hand;
##   that card is BANISHED once it has been cast (the price of getting a second use out of it).
## "grave_to_hand" (Rebobinar): the player may pick ONE card from their own graveyard that passes the card filter (any
##   CardFilter key: type, types_any, tribe_any, element, max_cost, any_of...; no filter = any card) and takes it to the
##   hand, or takes none. `cost_increase` (default 0) makes that copy cost that much more from now on. The card is not banished.
## "enemy_grave_banish": choose up to `amount` (default 2) distinct cards from the opponent's graveyard, then banish
##   them together. Once at least one card has been banished, the opposing leader recovers `leader_heal` Vida (default 0).
## "grave_copy_to_hand": the player picks a card from their graveyard that passes the card filter; a fresh copy goes to
##   their hand and costs 0 for the rest of the current turn. The original card stays in the graveyard.
## "enemy_hand_bottom" (Bob Veyr): the player may pick ONE card from the OPPONENT'S hand (only the player sees it) and it goes to the
##   bottom of the opponent's deck, or takes none. If the card is a unit, the player discards `discard_if_unit` (default 0)
##   cards from their own hand (as many as they have). Any other card costs nothing.
##   `destination` (Seraphina Volkov, Vesper, default "deck_bottom"): "graveyard" discards the picked card from the opponent's hand instead
##   (their graveyard, with a normal discard event); `discard_cost` is then her price for it.
##   `discard_cost` (Vesper, default 0): the player also discards that many cards from their own hand for ANY card sent.
##   `exclude_type` (Vesper, default "" = none): cards of that type are shown but cannot be picked (the player still sees the whole hand).
## "enemy_hand_tax" (Cornélia Aldrovane): the same look at the OPPONENT'S hand, but the picked card stays where it is and costs
##   `cost_increase` more while it stays in the hand (it ends when the card is played or leaves the hand). The player may pick none.
##   `only_type` (Rex Farejador, default "" = any): only cards of that type can be picked (the whole hand is still shown).
## "hand_to_bottom" (Wendell Comportão): the player may pick ONE card from their own hand and put it at the bottom of their own deck.
##   If they do, they draw `draw_after` cards (default 1). Picking none does nothing.
## "look_top": the player looks at the top `count` cards and takes one; the rest go to the
##   bottom (or the deck is shuffled, with "shuffle": true).
## "scry" (Vislumbrar / Garimpar): the player looks at the top `count` cards (default 2) in secret, chooses which ones
##   leave the deck and puts the rest back on top in any order. `send_to` "bottom" (Vislumbrar, default) or "graveyard"
##   (Garimpar) is where the chosen ones go. Any number may leave, including none or all.
## "look_top_to_reservoir" (Agiota das Nuvens): the player sees the top card of their deck, then chooses to put either
##   that card or the bottom card (unseen) into their Reservoir. The choice is mandatory; an empty deck does nothing.
## "look_bottom" (Dragar): `count` cards (default 2) drawn at random from the bottom `window` cards of the deck
##   (default 5) are looked at privately; the player takes one to the hand (revealed to everyone) and the others
##   stay in the deck where they were.

var count := 4
var shuffle := false
var window := 5 ## look_bottom: how many cards at the bottom of the deck the looked-at ones are drawn from

func _read_parameters(data: Dictionary) -> void:
	count = int(data.get("count", 2 if action in ["look_bottom", "scry"] else 4))
	window = int(data.get("window", 5))
	shuffle = bool(data.get("shuffle", false))

func opens_choice() -> bool:
	return true

func open_choice(context: EffectContext) -> void:
	if action == "discard_hand_pick":
		var opponent_discards: bool = String(raw.get("who", "self")) == "opponent"
		if opponent_discards:
			context.game._begin_hand_discard(context.game.opponent(context.controller), context.self_uid, true)
		elif raw.get("optional", false):
			context.game._begin_own_hand_bottom(context.controller, int(raw.get("draw_after", 0)), context.self_uid, true)
		else:
			context.game._begin_hand_discard(context.controller, context.self_uid)
	elif action == "discard_if_over":
		context.game._begin_discard_if_over(context.controller, int(raw.get("limit", 4)), int(raw.get("amount", 1)), context.self_uid)
	elif action == "enemy_sacrifice_pick":
		context.game._begin_enemy_sacrifice(context.opponent(), context.self_uid)
	elif action == "summon_hand_pick":
		context.game._begin_hand_summon(context.controller, String(raw.get("rarity", "")), context.self_uid)
	elif action == "grave_retrieve":
		var wanted_ids: Array = raw.get("card_ids", [str(raw.get("card_id", ""))])
		context.game._begin_grave_retrieve(context.controller, wanted_ids, context.self_uid)
	elif action == "grave_to_hand":
		context.game._begin_grave_to_hand(context.controller, raw, context.self_uid)
	elif action == "enemy_grave_banish":
		context.game._begin_enemy_grave_banish(context.controller, context.self_uid, int(raw.get("amount", 2)), int(raw.get("leader_heal", 0)))
	elif action == "any_grave_banish":
		context.game._begin_enemy_grave_banish(context.controller, context.self_uid, 1, 0, true, int(raw.get("source_wear", 0)))
	elif action == "grave_copy_to_hand":
		context.game._begin_grave_copy_to_hand(context.controller, raw, context.self_uid)
	elif action == "enemy_hand_bottom":
		context.game._begin_enemy_hand_bottom(context.controller, int(raw.get("discard_if_unit", 0)), context.self_uid, String(raw.get("exclude_type", "")), int(raw.get("discard_cost", 0)), 0, "", String(raw.get("destination", "deck_bottom")))
	elif action == "enemy_hand_tax":
		context.game._begin_enemy_hand_bottom(context.controller, 0, context.self_uid, "", 0, int(raw.get("cost_increase", 1)), String(raw.get("only_type", "")))
	elif action == "hand_to_bottom":
		context.game._begin_own_hand_bottom(context.controller, int(raw.get("draw_after", 1)), context.self_uid)
	elif action == "look_top":
		context.game._begin_look(context.controller, count, context.self_uid, shuffle)
	elif action == "scry":
		context.game._begin_scry(context.controller, count, String(raw.get("send_to", "bottom")), context.self_uid)
	elif action == "look_top_to_reservoir":
		context.game._begin_reservoir_look(context.controller, context.self_uid)
	elif action == "look_bottom":
		context.game._begin_look_bottom(context.controller, count, window, context.self_uid)
	else:
		# "attach_fragment": the card taken is banished and attached as a Fragmento to the unit chosen with the card/ability
		# (target "ally_fragment_bearer") instead of going to the hand
		var fragment_receiver_uid: int = context.chosen_target if raw.get("attach_fragment", false) else 0
		context.game._begin_search(context.controller, raw, context.self_uid, fragment_receiver_uid)
