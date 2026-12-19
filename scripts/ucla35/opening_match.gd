extends RefCounted
## Only deck legality and the opening/normal draw cadence. Combat and resource accrual are separate.
signal changed(snapshot: Dictionary)
const DECK_SIZE := 20
const ELITE_LIMIT := 12
const STARTING_HAND := 3
const HAND_LIMIT := 6
const RUSCO := "rusco"
const CRYSTAL := "cristal_de_momentum"
const UNSUPPORTED_DRAW_CARDS := ["hora_extra_compulsoria"]
const PLAYABLE_SPELLS := ["bola_de_fogo", "sentenca_do_badalo", "lanca_das_mares", "geada_relampago", "investida_da_manada", "contracorrente", "picada_surpresa", "ponto_final_sem_virgula", "julgamento_da_era_afogada", "afogar", "ultima_badalada", "raizes_profundas", "negacao_de_neraqa", "veto_do_limiar", "pacto_de_mortalha", "oferenda_ao_vazio"]
const STARTING_LIFE := 20
var _players: Array[Dictionary] = []
var _first := 0
var _active := -1
var _turn := 0

static func is_playable(id: String) -> bool:
	var catalog: Dictionary = CardDB.data()["cards"]
	if not catalog.has(id):
		return false
	var d: Dictionary = catalog[id]
	for flag in ["unreleased", "undraftable", "token", "transform_only"]:
		if bool(d.get(flag, false)):
			return false
	return id != CRYSTAL and not id in UNSUPPORTED_DRAW_CARDS and (d.get("type") == "unit" or id in PLAYABLE_SPELLS)

static func copy_limit(id: String) -> int:
	return 1 if CardDB.data()["cards"].get(id, {}).get("rarity") == "champion" else 2

static func is_elite(id: String) -> bool:
	return CardDB.data()["cards"].get(id, {}).get("rarity") in ["mythic", "champion"]

static func elite_count(ids: Array) -> int:
	var total := 0
	for id in ids:
		if is_elite(String(id)):
			total += 1
	return total

static func validate_quantities(ids: Array) -> Array[String]:
	var errors: Array[String] = []
	var counts := {}
	for value in ids:
		var id := String(value)
		counts[id] = int(counts.get(id, 0)) + 1
		if counts[id] == copy_limit(id) + 1:
			errors.append("Limite de %d por carta: %s." % [copy_limit(id), id])
	if elite_count(ids) > ELITE_LIMIT:
		errors.append("Limite de %d Elite(s) (Míticas e Campeãs)." % ELITE_LIMIT)
	return errors

static func validate_deck(ids: Array, selected_domains: Array) -> Array[String]:
	var errors: Array[String] = []
	if ids.size() != DECK_SIZE:
		errors.append("O deck de compra precisa ter exatamente %d cartas." % DECK_SIZE)
	if selected_domains.is_empty() or selected_domains.size() > 2:
		errors.append("Escolha um ou dois domínios.")
	var seen_domains := {}
	for value in selected_domains:
		var domain := String(value)
		if domain == "neutra" or not CardDB.DOMAIN_ORDER.has(domain) or seen_domains.has(domain):
			errors.append("Domínio inválido ou repetido: %s." % domain)
		seen_domains[domain] = true
	var catalog: Dictionary = CardDB.data()["cards"]
	errors.append_array(validate_quantities(ids))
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

func start(deck_a: Array, domains_a: Array, deck_b: Array, domains_b: Array, first_seat: int, seed_value: int) -> Array[String]:
	var errors := validate_deck(deck_a, domains_a)
	errors.append_array(validate_deck(deck_b, domains_b))
	if first_seat not in [0, 1]:
		errors.append("Jogador inicial inválido.")
	if not errors.is_empty():
		return errors
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_first = first_seat
	_active = -1
	_turn = 0
	_players.clear()
	for ids in [deck_a, deck_b]:
		var pile: Array = ids.duplicate()
		for index in range(pile.size() - 1, 0, -1):
			var other := rng.randi_range(0, index)
			var hold = pile[index]
			pile[index] = pile[other]
			pile[other] = hold
		var hand: Array = []
		for draw_index in STARTING_HAND:
			hand.append(pile.pop_back())
		_players.append({"deck": pile, "hand": hand, "life": STARTING_LIFE})
	_players[1 - _first]["hand"].append(CRYSTAL)
	begin_next_turn()
	return errors

func begin_next_turn() -> bool:
	if _players.size() != 2:
		return false
	_turn += 1
	_active = _first if _turn == 1 else (1 - _active)
	# The first player skips precisely turn one. No extra draw step/mulligan is introduced.
	if _turn in [3, 4]:
		_draw_rusco(_active)
	if _turn > 1:
		_take_draws(_active, 1)
	changed.emit(snapshot())
	return true

func snapshot() -> Dictionary:
	return {"first": _first, "active": _active, "turn": _turn, "players": _players.duplicate(true)}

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
	if player.hand.size() >= HAND_LIMIT:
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
	var count := mini(amount, mini(player.deck.size(), maxi(0, HAND_LIMIT - player.hand.size())))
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
	if seat < 0 or seat >= _players.size() or id.is_empty() or _players[seat].hand.size() >= HAND_LIMIT:
		return false
	_players[seat].hand.append(id)
	changed.emit(snapshot())
	return true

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
