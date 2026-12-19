extends RefCounted
## Only deck legality and the opening/normal draw cadence. Combat and resource accrual are separate.
signal changed(snapshot: Dictionary)
const Artifacts := preload("res://scripts/ucla35/artifact_reserve_rules.gd")
const STANDARD_FORMAT := "standard"
const FORMATION_FORMAT := "formation"
const FORMATION_DECK_SIZE := 50
const FORMATION_ELITE_LIMIT := 30
const FORMATION_STARTING_HAND := 6
const FORMATION_HAND_LIMIT := 7
const DECK_SIZE := 20
const ELITE_LIMIT := 12
const STARTING_HAND := 3
const HAND_LIMIT := 6
const RUSCO := "rusco"
const CRYSTAL := "cristal_de_momentum"
const UNSUPPORTED_DRAW_CARDS := ["hora_extra_compulsoria"]
const PLAYABLE_SPELLS := ["bola_de_fogo", "sentenca_do_badalo", "lanca_das_mares", "geada_relampago", "investida_da_manada", "contracorrente", "picada_surpresa", "ponto_final_sem_virgula", "julgamento_da_era_afogada", "afogar", "ultima_badalada", "raizes_profundas", "negacao_de_neraqa", "veto_do_limiar", "pacto_de_mortalha", "oferenda_ao_vazio", "cova_rasa", "tributo_ao_abismo"]
const STARTING_LIFE := 20
var _players: Array[Dictionary] = []
var _first := 0
var _active := -1
var _turn := 0
var _format := STANDARD_FORMAT
var _mulligan_done: Array[bool] = [true, true]
var _mulligan_seeds: Array[int] = [0, 0]

static func is_playable(id: String) -> bool:
	var catalog: Dictionary = CardDB.data()["cards"]
	if not catalog.has(id):
		return false
	var d: Dictionary = catalog[id]
	for flag in ["unreleased", "undraftable", "token", "transform_only"]:
		if bool(d.get(flag, false)):
			return false
	return id != CRYSTAL and not id in UNSUPPORTED_DRAW_CARDS and (d.get("type") == "unit" or id in PLAYABLE_SPELLS or (d.get("type") == "artifact" and id in Artifacts.PLAYABLE_ARTIFACTS))

static func deck_size(format: String = STANDARD_FORMAT) -> int:
	return FORMATION_DECK_SIZE if format == FORMATION_FORMAT else DECK_SIZE

static func elite_limit(format: String = STANDARD_FORMAT) -> int:
	return FORMATION_ELITE_LIMIT if format == FORMATION_FORMAT else ELITE_LIMIT

static func copy_limit(id: String, format: String = STANDARD_FORMAT) -> int:
	if format == FORMATION_FORMAT and id == "jeff":
		return 1
	var champion: bool = CardDB.data()["cards"].get(id, {}).get("rarity") == "champion"
	return (2 if champion else 4) if format == FORMATION_FORMAT else (1 if champion else 2)

static func is_elite(id: String) -> bool:
	return CardDB.data()["cards"].get(id, {}).get("rarity") in ["mythic", "champion"]

static func elite_count(ids: Array) -> int:
	var total := 0
	for id in ids:
		if is_elite(String(id)):
			total += 1
	return total

static func validate_quantities(ids: Array, format: String = STANDARD_FORMAT) -> Array[String]:
	var errors: Array[String] = []
	var counts := {}
	for value in ids:
		var id := String(value)
		counts[id] = int(counts.get(id, 0)) + 1
		if counts[id] == copy_limit(id, format) + 1:
			errors.append("Limite de %d por carta: %s." % [copy_limit(id, format), id])
	if elite_count(ids) > elite_limit(format):
		errors.append("Limite de %d Elite(s) (Míticas e Campeãs)." % elite_limit(format))
	return errors

static func validate_deck(ids: Array, selected_domains: Array, format: String = STANDARD_FORMAT) -> Array[String]:
	var errors: Array[String] = []
	if format not in [STANDARD_FORMAT, FORMATION_FORMAT]:
		errors.append("Formato de deck desconhecido.")
	if ids.size() != deck_size(format):
		errors.append("O deck de compra precisa ter exatamente %d cartas." % deck_size(format))
	if selected_domains.is_empty() or selected_domains.size() > 2:
		errors.append("Escolha um ou dois domínios.")
	var seen_domains := {}
	for value in selected_domains:
		var domain := String(value)
		if domain == "neutra" or not CardDB.DOMAIN_ORDER.has(domain) or seen_domains.has(domain):
			errors.append("Domínio inválido ou repetido: %s." % domain)
		seen_domains[domain] = true
	var catalog: Dictionary = CardDB.data()["cards"]
	errors.append_array(validate_quantities(ids, format))
	for value in ids:
		var id := String(value)
		if not catalog.has(id):
			errors.append("Carta inexistente: %s." % id)
			continue
		var d: Dictionary = catalog[id]
		if bool(d.get("unreleased", false)):
			errors.append("Carta não lançada no UCLA 3.5: %s." % id)
			continue
		if not is_playable(id):
			errors.append("Carta fora do deck de compra: %s." % id)
			continue
		var domains := CardDB.essences_of(d)
		if not domains.has("neutra") and not domains.any(func(domain): return seen_domains.has(domain)):
			errors.append("Carta fora dos domínios escolhidos: %s." % id)
	return errors

func start(deck_a: Array, domains_a: Array, deck_b: Array, domains_b: Array, first_seat: int, seed_value: int, format: String = STANDARD_FORMAT) -> Array[String]:
	var errors := validate_deck(deck_a, domains_a, format)
	errors.append_array(validate_deck(deck_b, domains_b, format))
	if first_seat not in [0, 1]:
		errors.append("Jogador inicial inválido.")
	if not errors.is_empty():
		return errors
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_first = first_seat
	_format = format
	_active = -1
	_turn = 0
	_players.clear()
	_mulligan_done.assign([true, true])
	for ids in [deck_a, deck_b]:
		var pile: Array = ids.duplicate()
		_shuffle_pile(pile, rng)
		var hand: Array = []
		for draw_index in (FORMATION_STARTING_HAND if _format == FORMATION_FORMAT else STARTING_HAND):
			hand.append(pile.pop_back())
		_players.append({"deck": pile, "hand": hand, "life": STARTING_LIFE})
	if format == FORMATION_FORMAT:
		_mulligan_done.assign([false, false])
		# Separate streams preserve each seat's redraw irrespective of which seat
		# answers first in hotseat or multiplayer, with the same match seed.
		_mulligan_seeds.assign([rng.randi(), rng.randi()])
		changed.emit(snapshot())
	else:
		_finish_opening()
	return errors

func is_mulligan() -> bool:
	return _turn == 0 and _players.size() == 2 and (not _mulligan_done[0] or not _mulligan_done[1])

func can_decide_mulligan(seat: int) -> bool:
	return seat in [0, 1] and is_mulligan() and not _mulligan_done[seat]

## As in UCLA 1, one whole-hand redraw per player, with no reduction in hand size.
func choose_mulligan(seat: int, redraw: bool) -> bool:
	if not can_decide_mulligan(seat):
		return false
	_mulligan_done[seat] = true
	if redraw:
		var player: Dictionary = _players[seat]
		var count: int = player.hand.size()
		player.deck.append_array(player.hand)
		player.hand.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = _mulligan_seeds[seat]
		_shuffle_pile(player.deck, rng)
		_take_draws(seat, count)
	if _mulligan_done[0] and _mulligan_done[1]:
		_finish_opening()
	else:
		changed.emit(snapshot())
	return true

static func _shuffle_pile(pile: Array, rng: RandomNumberGenerator) -> void:
	for index in range(pile.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var hold = pile[index]
		pile[index] = pile[other]
		pile[other] = hold

func _finish_opening() -> void:
	_players[1 - _first]["hand"].append(CRYSTAL)
	begin_next_turn()

func begin_next_turn() -> bool:
	if _players.size() != 2 or is_mulligan():
		return false
	_turn += 1
	_active = _first if _turn == 1 else (1 - _active)
	# The first player skips precisely turn one, including after Formation mulligans.
	if _turn in [3, 4]:
		_draw_rusco(_active)
	if _turn > 1:
		_take_draws(_active, 1)
	changed.emit(snapshot())
	return true

func snapshot() -> Dictionary:
	return {"first": _first, "active": _active, "turn": _turn, "players": _players.duplicate(true), "mulligan": is_mulligan(), "mulligan_done": _mulligan_done.duplicate()}

func sync_life(side: int, value: int) -> void:
	if side >= 0 and side < _players.size():
		_players[side]["life"] = value

func draw(seat: int, amount: int = 1) -> int:
	var taken := _take_draws(seat, amount)
	if taken > 0:
		changed.emit(snapshot())
	return taken

func _draw_rusco(seat: int) -> void:
	var player := _players[seat]
	if _format != FORMATION_FORMAT and player.hand.size() >= HAND_LIMIT:
		return
	var index: int = player.deck.find(RUSCO)
	if index < 0:
		return
	player.deck.remove_at(index)
	player.hand.append(RUSCO)

func _take_draws(seat: int, amount: int) -> int:
	if seat < 0 or seat >= _players.size() or amount <= 0:
		return 0
	var player: Dictionary = _players[seat]
	var count := mini(amount, int(player.deck.size()))
	if _format != FORMATION_FORMAT:
		count = mini(count, maxi(0, HAND_LIMIT - player.hand.size()))
	for i in count:
		player.hand.append(player.deck.pop_back())
	return count

## Remove actual top cards without drawing, discarding from hand or inflicting fatigue.
func mill(seat: int, amount: int = 1) -> Array[String]:
	var cards: Array[String] = []
	if seat < 0 or seat >= _players.size() or amount <= 0:
		return cards
	var pile: Array = _players[seat].deck
	for i in mini(amount, pile.size()):
		cards.append(String(pile.pop_back()))
	if not cards.is_empty():
		changed.emit(snapshot())
	return cards

func add_to_hand(seat: int, id: String) -> bool:
	if seat < 0 or seat >= _players.size() or id.is_empty() or (_format != FORMATION_FORMAT and _players[seat].hand.size() >= HAND_LIMIT):
		return false
	_players[seat].hand.append(id)
	changed.emit(snapshot())
	return true

func hand_limit() -> int:
	return FORMATION_HAND_LIMIT if _format == FORMATION_FORMAT else HAND_LIMIT

func excess_cards(seat: int) -> int:
	if _format != FORMATION_FORMAT or seat < 0 or seat >= _players.size():
		return 0
	return maxi(0, _players[seat].hand.size() - hand_limit())

## Formation cleanup. Exact distinct hand positions protect against stale or
## duplicate choices and distinguish several copies of the same card.
func discard_excess(seat: int, indices: Array) -> Array[String]:
	var result: Array[String] = []
	var excess := excess_cards(seat)
	if seat != _active or excess == 0 or indices.size() != excess:
		return result
	var hand: Array = _players[seat].hand
	var wanted: Array[int] = []
	for index in indices:
		if not index is int or index < 0 or index >= hand.size() or index in wanted:
			return result
		wanted.append(index)
	wanted.sort()
	for index in wanted:
		result.append(String(hand[index]))
	wanted.reverse()
	for index in wanted:
		hand.remove_at(index)
	changed.emit(snapshot())
	return result

func return_to_deck(seat: int, id: String, on_top: bool) -> bool:
	if seat < 0 or seat >= _players.size() or id.is_empty():
		return false
	var pile: Array = _players[seat]["deck"]
	if on_top:
		pile.append(id)
	else:
		pile.push_front(id)
	changed.emit(snapshot())
	return true

func remove_from_hand(seat: int, index: int) -> void:
	_players[seat].hand.remove_at(index)
	changed.emit(snapshot())
