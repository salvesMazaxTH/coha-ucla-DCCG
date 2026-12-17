extends RefCounted
## Only deck legality and the opening/normal draw cadence. Combat and resource accrual are separate.
signal changed(snapshot: Dictionary)
const DECK_SIZE := 15
const STARTING_HAND := 3
const HAND_LIMIT := 6
const CRYSTAL := "cristal_de_momentum"
const UNSUPPORTED_DRAW_CARDS := ["hora_extra_compulsoria"]
const STARTING_LIFE := 20
var _players: Array[Dictionary] = []
var _first := 0
var _active := -1
var _turn := 0

static func validate_deck(ids: Array, selected_domains: Array) -> Array[String]:
	var errors: Array[String] = []
	if ids.size() != DECK_SIZE:
		errors.append("O deck de compra precisa ter exatamente 15 cartas.")
	if selected_domains.is_empty() or selected_domains.size() > 2:
		errors.append("Escolha um ou dois domínios.")
	var seen_domains := {}
	for value in selected_domains:
		var domain := String(value)
		if domain == "neutra" or not CardDB.DOMAIN_ORDER.has(domain) or seen_domains.has(domain):
			errors.append("Domínio inválido ou repetido: %s." % domain)
		seen_domains[domain] = true
	var catalog: Dictionary = CardDB.data()["cards"]
	var seen := {}
	for value in ids:
		var id := String(value)
		if seen.has(id):
			errors.append("Não pode repetir cartas: %s." % id)
			continue
		seen[id] = true
		if not catalog.has(id):
			errors.append("Carta inexistente: %s." % id)
			continue
		var d: Dictionary = catalog[id]
		if bool(d.get("unreleased", false)):
			errors.append("Carta não lançada no UCLA 3.5: %s." % id)
			continue
		if id == CRYSTAL or id in UNSUPPORTED_DRAW_CARDS or d.get("token", false) or d.get("undraftable", false) or d.get("transform_only", false):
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

func _take_draws(seat: int, amount: int) -> int:
	if seat < 0 or seat >= _players.size() or amount <= 0:
		return 0
	var player: Dictionary = _players[seat]
	var count := mini(amount, mini(player.deck.size(), maxi(0, HAND_LIMIT - player.hand.size())))
	for i in count:
		player.hand.append(player.deck.pop_back())
	return count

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
