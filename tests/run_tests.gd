extends SceneTree
## Headless: godot --headless --path . -s tests/run_tests.gd

var failures := 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)


func _init() -> void:
	for d in DeckDB.ids():
		var errs := DeckDB.validate(d)
		check(errs.is_empty(), "deck %s: %s" % [d, errs])
		check(
			DeckDB.get_deck(d)["cards"].keys() == DeckDB.sorted_cards(DeckDB.get_deck(d)["cards"]).keys(),
			"deck %s: cartas fora de ordem de custo (rode tools/sort_decks.gd)" % d,
		)
		var ai_profile := String(DeckDB.get_deck(d).get("ai_profile", AIProfile.DEFAULT))
		check(AIProfile.PROFILES.has(ai_profile), "deck %s: ai_profile desconhecido '%s'" % [d, ai_profile])
	_test_card_sets()
	_test_flavor()
	_test_cristal_do_poder_equipado()
	_test_engrenagem_solta_free_equip()
	_test_equipment_modifier_sources()
	_test_porca_frouxa_herda_equipamento()
	_test_zulmira_ferro_velho()
	_test_avarik_avarion_edicts()
	_test_gorvakharr_growth()
	_test_farkoveth_armor_cycle()
	_test_ai_reservoir_return()
	_test_reservoir_turn_card()
	_test_reservoir_opening_card()
	_test_reservoir_store_effects()
	_test_art_crop()
	_test_art_cache_limit()
	_test_sfx()
	_test_domain_display_order()
	_test_domain_rules()
	_test_naelys_leader()
	_test_jeff_ceifa()
	_test_death_order()
	_test_sacrifice_damage()
	_test_domain_removals()
	_test_kazeminus()
	_test_agiota_das_nuvens()
	_test_diabrete_eletrico_untap()
	_test_tormenta_wave_one()
	_test_bateria_de_segunda_mao()
	_test_tormenta_wave_two()
	_test_magic_shield_scope()
	_test_magic_shield_grants_are_limited()
	_test_supreme_shield()
	_test_durability()
	_test_durability_rules()
	_test_two_dawns_axe()
	_test_artifact_subtypes()
	_test_room_banish()
	_test_twin_bolts()
	_test_furia_blood_cards()
	_test_cuspidor_de_brasas()
	_test_camundongo_solicito()
	_test_furia_remaining_cards()
	_test_furia_blood_price_cards()
	_test_setup()
	_test_first_player()
	_test_concede()
	_test_search()
	_test_scry()
	_test_freeze()
	_test_overlay_keyword_immunities()
	_test_stun_and_cap()
	_test_elias_oraculo()
	_test_cortejo_de_cinzas()
	_test_sven()
	_test_vincent_e_vesper()
	_test_figurantes_dragoes_negros()
	_test_burn()
	_test_condemn()
	_test_constant()
	_test_obscura()
	_test_vegetal()
	_test_ai_spell_preview()
	_test_ai_equipment_targets()
	_test_sengoku_leader()
	_test_sengoku_discount_current_cost()
	_test_jardim_do_avo()
	_test_sengoku_deck_cards()
	_test_obscura_rules()
	_test_cleanse()
	_test_sagrada_board_control()
	_test_devocao_epic_trio()
	_test_summon_from()
	_test_summon_random()
	_test_devocao_healers()
	_test_devocao_support()
	_test_devocao_new_batch()
	_test_eletrica()
	_test_ignisar()
	_test_play_slot()
	_test_ossuario()
	_test_ciclo_da_carpideira()
	_test_reembolso_do_ciclo()
	_test_tesoureira_compra_e_descarta()
	_test_fagulha_e_cutucada()
	_test_degelo_na_moenda()
	_test_zaza_fuzue()
	_test_yresa_fusion()
	_test_glacial()
	_test_glacial_combo()
	_test_gertrudes()
	_test_myrra_activate()
	_test_hoje_ninguem_erra()
	_test_devaneio_permanent()
	_test_metalica()
	_test_deslizamento()
	_test_self_response()
	_test_custo_e_contagem()
	_test_ban()
	_test_combat()
	_test_toque_letal()
	_test_banish_what_it_kills()
	_test_fragmentos_de_rai()
	_test_toxico()
	_test_leader_poison()
	_test_veneno_hold()
	_test_veneno_lethal()
	_test_dot_next_turn_timing()
	_test_hulglack_death_freeze()
	_test_venenosa_deck()
	_test_drex_deck()
	_test_layla_deck()
	_test_hikari_decoy()
	_test_dot_immunity()
	_test_provocacao()
	_test_persistent_damage()
	_test_triggers()
	_test_listeners()
	_test_stack()
	_test_reaction()
	_test_readiness_block()
	_test_ai_block_reserve()
	_test_summon_window()
	_test_subito()
	_test_combat_step()
	_test_leader_cycle()
	_test_leader_cut()
	_test_enter_target()
	_test_ai_enter_damage()
	_test_ai_sengoku_discount_power()
	_test_ai_armor_ability()
	_test_ai_incarnation_priority()
	_test_ai_untaxed_incarnation_first()
	_test_ai_incarnation_as_part_of_the_hand()
	_test_incarnation_retire()
	_test_jeff_incarnation_revives()
	_test_fatigue()
	_test_play_cost_snapshot()
	_test_bounce_permanent_buffs()
	_test_naelys_bounce_discount()
	_test_counter()
	_test_domain_instants()
	_test_fight()
	_test_conditional_counter()
	_test_battery()
	_test_challenge_triggers()
	_test_nicolas_effect_choice()
	_test_generic_effect_choice()
	_test_strike_order()
	_test_critico()
	_test_critico_temp()
	_test_double_attack()
	_test_dying_card_filter()
	_test_critico_data()
	_test_drake_power()
	_test_magni()
	_test_alvara_cassado()
	_test_cartoraria()
	_test_viktor_rex()
	_test_cornelia()
	_test_mirela_vance()
	_test_mali_and_ottilia()
	_test_natureza_canil()
	_test_wendell()
	_test_bruce()
	_test_tags_field_removed()
	_test_set2_neutral_spells()
	_test_mali_leader_graveyard_cost()
	_test_censo_and_queima()
	_test_lucian_soren()
	_test_overkill()
	_test_dud()
	_test_ai_no_waste()
	_test_ai_crystal_follow_up()
	_test_ai_snowball_combo()
	_test_ai_dot_awareness()
	_test_ai_attack_clauses()
	_test_ai_burn_plan()
	_test_ai_lethal_planner()
	_test_ai_lethal_planner_abilities()
	_test_requiem()
	_test_rusco()
	_test_deck_summon_watches()
	_test_elite_limits()
	_test_armor()
	_test_tharox_armor_growth()
	_test_armor_cap()
	_test_any_target_is_really_any()
	_test_isarelis_hit_leader()
	_test_silence_and_david()
	_test_silence_keeps_ally_auras()
	_test_nullify_constants()
	_test_double_highest_ally_atk()
	_test_suppress_enemy_enter()
	_test_leader_undying()
	_test_choose_effect_opponent()
	_test_restrict_attacks()
	_test_tech_cards()
	_test_vorn_staged_damage()
	_test_adjacent_armor()
	_test_sagrada_engine()
	_test_maria_helena()
	_test_hermes_pragueiro()
	_test_zelador_vinicius_rangel()
	_test_champion_rework()
	_test_momentum_overflow()
	_test_momentum_refresh()
	_test_eryon_deck()
	_test_ralia_deal_damage()
	_test_eight_new_cards()
	_test_play_restrictions()
	_test_cortina_de_fumaca()
	_test_sim()
	for e in CardDB.errors():
		check(false, e)
	_test_card_validation()
	_test_deck_builder_rules()
	_test_deck_code()
	_test_profile_stats()
	# the golden replays are NOT run here: every card/deck balance change would break them.
	# Run tests/golden_check.gd by hand before committing an engine/rules change.
	print("tests done, failures: ", failures)
	quit(1 if failures > 0 else 0)


## Profile: newest-first rows, an old row without snapshot and a deleted deck still count in the totals.
func _test_profile_stats() -> void:
	var snapshot := {"carga_acumulada": 2, "diabrete_eletrico": 3}
	var rows := [
		{"deck_key": "eryon", "result": "win", "created_at": "2026-11-15T10:05:00Z", "leader_id": "eryon", "deck_cards": snapshot,
			"card_plays": {"carga_acumulada": 4}},
		{"deck_key": "eryon", "result": "win", "created_at": "2026-11-15T10:04:00Z", "leader_id": "eryon", "deck_cards": snapshot,
			"card_plays": {}},
		{"deck_key": "eryon", "result": "loss", "created_at": "2026-11-15T10:03:00Z"},
		{"deck_key": "mine:apagado", "result": "win", "created_at": "2026-11-15T10:02:00Z"},
		{"deck_key": "eryon", "result": "abandoned", "created_at": "2026-11-15T10:01:00Z"},
	]
	var stats := ProfileStats.compute(rows, [])
	check(stats.games == 4 and stats.tracked_play_games == 2, "perfil: partidas %s / com entradas %s" % [stats.games, stats.tracked_play_games])
	for forbidden_key in ["wins", "losses", "draws", "current_streak", "best_win_streak"]:
		check(not stats.has(forbidden_key), "perfil: sem total geral de resultados (%s)" % forbidden_key)
	check(stats.known_deck_games == 3, "perfil: partidas com deck conhecido %s" % stats.known_deck_games)
	check(stats.recent.size() == 4 and stats.recent[0].result == "win", "perfil: últimas partidas trazem o resultado")
	check(stats.favorite_deck.wins == 2 and stats.best_domains.size() > 0, "perfil: vitórias por deck e por domínio continuam")
	check(stats.favorite_deck.key == "eryon" and stats.favorite_deck.games == 3, "perfil: deck favorito")
	check(stats.favorite_cards.size() == 2 and stats.favorite_cards[0].card_id == "diabrete_eletrico", "perfil: carta favorita por cópias")
	check(stats.most_played_card.get("card_id", "") == "carga_acumulada", "perfil: carta mais jogada")
	for domain in stats.favorite_domains:
		check(domain.domain_id != "neutra", "perfil: Neutra fica fora dos domínios")
	check(stats.favorite_domains.size() > 0 and stats.favorite_domains[0].domain_id == "tormenta", "perfil: domínio favorito")
	# a deleted deck never becomes the favorite, even with more matches than the existing one
	var deleted_rows := [
		{"deck_key": "mine:apagado", "result": "win", "leader_id": "eryon", "deck_cards": {"carga_acumulada": 3}},
		{"deck_key": "mine:apagado", "result": "win", "leader_id": "eryon", "deck_cards": {"carga_acumulada": 3}},
		{"deck_key": "mine:apagado", "result": "loss", "leader_id": "eryon", "deck_cards": {"carga_acumulada": 3}},
		{"deck_key": "eryon", "result": "win", "leader_id": "eryon", "deck_cards": snapshot, "card_plays": {}},
	]
	var deleted_stats := ProfileStats.compute(deleted_rows, [])
	check(deleted_stats.games == 4, "perfil: partidas de deck apagado contam nos totais")
	check(deleted_stats.favorite_deck.key == "eryon" and deleted_stats.favorite_deck.games == 1, "perfil: deck apagado não vira favorito")
	check(deleted_stats.favorite_cards.size() == 2, "perfil: cartas favoritas vêm do deck que ainda existe")
	# a full tie in decks and cards gives the same favorites whatever the order of the rows
	var tied_cards := {"carga_acumulada": 2, "diabrete_eletrico": 2, "voltexz": 2, "cristal_de_momentum": 2}
	var tied_rows := [
		{"deck_key": "eryon", "result": "win", "created_at": "2026-11-10T10:00:00Z", "leader_id": "eryon", "deck_cards": tied_cards, "card_plays": {}},
		{"deck_key": "sengoku", "result": "win", "created_at": "2026-11-11T10:00:00Z", "leader_id": "eryon", "deck_cards": tied_cards, "card_plays": {}},
	]
	var tied_first := ProfileStats.compute(tied_rows, [])
	tied_rows.reverse()
	var tied_second := ProfileStats.compute(tied_rows, [])
	var first_cards: Array = tied_first.favorite_cards.map(func(entry: Dictionary) -> String: return entry.card_id)
	var second_cards: Array = tied_second.favorite_cards.map(func(entry: Dictionary) -> String: return entry.card_id)
	check(tied_first.favorite_deck.key == "sengoku" and tied_second.favorite_deck.key == "sengoku", "perfil: empate de decks vai para o jogado mais recentemente, em qualquer ordem das linhas")
	# the two seats of one match share a created_at: the order of the rows must not matter either
	var same_time_rows := [
		{"deck_key": "sengoku", "result": "win", "created_at": "2026-11-11T10:00:00Z"},
		{"deck_key": "eryon", "result": "win", "created_at": "2026-11-11T10:00:00Z"},
	]
	var same_time_first := ProfileStats.compute(same_time_rows, [])
	same_time_rows.reverse()
	var same_time_second := ProfileStats.compute(same_time_rows, [])
	check(same_time_first.favorite_deck.key == same_time_second.favorite_deck.key, "perfil: mesmo horário dá o mesmo favorito em qualquer ordem")
	check(first_cards == second_cards and first_cards.size() == 3, "perfil: empate total entre cartas dá sempre a mesma ordem")


## Sets: every card lives in data/cards/<set>/<domínio>/ and says which set it belongs to; no folder is left out of the registry.
func _test_card_sets() -> void:
	var sets: Dictionary = CardDB.data()["sets"]
	check(sets.has("1") and sets.has("2"), "sets: os sets 1 e 2 cadastrados (por número) em data/cards.json")
	check(CardDB.set_full_name(2) == "Nuliterra (2026)", "sets: o nome completo do set 2 vem do registro")
	check(CardDB.set_numbers() == [1, 2], "sets: set_numbers lista os números em ordem")
	check(
		CardDB.set_abbreviation(1) == "ORI" and CardDB.set_abbreviation(2) == "NUL",
		"sets: a abreviação usa as três primeiras letras do nome",
	)
	for set_key in sets:
		check(str(int(set_key)) == set_key, "set %s: a chave do registro precisa ser só o número" % set_key)
		check(String(sets[set_key].get("name", "")) != "", "set %s: precisa de name" % set_key)
	# a folder under data/cards that is not in the registry would have all its cards silently ignored
	for folder in DirAccess.get_directories_at("res://data/cards"):
		var registered := false
		for set_number in CardDB.set_numbers():
			registered = registered or CardDB.set_folder_name(set_number) == folder
		check(registered, "pasta data/cards/%s não está cadastrada em \"sets\" de data/cards.json" % folder)
	# same for the Leaders: data/leaders/<set>/ folders must be registered, and every Leader carries a valid "set"
	for folder in DirAccess.get_directories_at("res://data/leaders"):
		var leader_folder_registered := false
		for set_number in CardDB.set_numbers():
			leader_folder_registered = leader_folder_registered or CardDB.set_folder_name(set_number) == folder
		check(leader_folder_registered, "pasta data/leaders/%s não está cadastrada em \"sets\" de data/cards.json" % folder)
	check(
		CardDB.data()["leaders"].size() == 25,
		"líderes: os 25 Líderes foram carregados de data/leaders (%d)" % CardDB.data()["leaders"].size(),
	)
	for leader_id in CardDB.data()["leaders"]:
		var leader_set := int(CardDB.leader(String(leader_id)).get("set", 0))
		check(sets.has(str(leader_set)), "líder %s: sem set válido (%d)" % [leader_id, leader_set])
	var cards_per_set := { }
	for card_id in CardDB.data()["cards"]:
		var set_number := CardDB.set_number_of(CardDB.card(card_id))
		check(sets.has(str(set_number)), "%s: sem set válido (%d)" % [card_id, set_number])
		cards_per_set[set_number] = int(cards_per_set.get(set_number, 0)) + 1
	check(int(cards_per_set.get(1, 0)) > 0, "set 1: tem cartas")
	# the deck builder / gallery filter by set: the facet value is the set number, shown with the full set name
	var sample_id: String = CardDB.data()["cards"].keys()[0]
	var sample_set := CardDB.set_number_of(CardDB.card(sample_id))
	check(
		CardCatalog.values_for(CardDB.card(sample_id), "set", sample_id) == [str(sample_set)],
		"filtro de set: o valor da carta é o número do set",
	)
	check(CardCatalog.facet_label("set", "2") == "Nuliterra (2026)", "filtro de set: o rótulo mostra o nome completo")
	var library: Dictionary = CardDB.card("biblioteca_de_pecas")
	check(
		int(library["cost"]) == 3 and String(library.get("speed", "")) == "instantaneo",
		"Biblioteca de Peças: custo 3 e velocidade Instantânea",
	)
	# the loader reports a wrong "set" field or a repeated id as a catalog error
	check(
		not CardDB
		.errors()
		.any(
			func(error: String):
				return (
					error.contains("set")
					and (
						error.contains("pasta do set") or error.contains("set desconhecido")
						or error.contains("número do set") or error.contains("id repetido")
					)
				),
		),
		"sets: nenhum erro de set/id no catálogo",
	)


## Same cards with the same copies, ignoring order and int-vs-float (deck JSON files load numbers as floats).
## The ids of a list of decks, in order.
func _deck_ids(decks: Array) -> Array:
	var ids: Array = []
	for deck in decks:
		ids.append(deck["id"])
	return ids


func _same_copies(first: Dictionary, second: Dictionary) -> bool:
	if first.size() != second.size():
		return false
	for card_id in first:
		if not second.has(card_id) or int(first[card_id]) != int(second[card_id]):
			return false
	return true


## Deck codes: the compact CSA3 format must give back exactly the deck that was written, and old CSA1 codes must still open.
func _test_deck_code() -> void:
	check(DeckCode.collisions().is_empty(), "deckCode: ids com o mesmo número: %s" % [DeckCode.collisions()])
	for deck_id in DeckDB.ids():
		var deck: Dictionary = DeckDB.get_deck(deck_id)
		var incarnation_id := String(deck.get("incarnation_id", ""))
		var code := DeckCode.encode("Deck é ção", deck["leader"], incarnation_id, deck["cards"])
		# more than 4 copies of a card (the Fragmento deck) does not fit the compact format, so it is written as CSA1
		var fits_compact := true
		for copies in deck["cards"].values():
			if int(copies) > DeckCode.MAX_COPIES_IN_CODE:
				fits_compact = false
		if fits_compact:
			check(code.begins_with(DeckCode.PREFIX_V3), "deckCode: %s sai no formato compacto" % deck_id)
		else:
			check(code.begins_with(DeckCode.PREFIX_V1), "deckCode: %s com mais de 4 cópias sai em CSA1" % deck_id)
		var decoded := DeckCode.decode(code)
		check(decoded.has("payload"), "deckCode: %s decodifica (%s)" % [deck_id, decoded.get("error", "")])
		if not decoded.has("payload"):
			continue
		var payload: Dictionary = decoded["payload"]
		check(
			payload["leader"] == deck["leader"] and _same_copies(payload["cards"], deck["cards"]),
			"deckCode: %s volta igual" % deck_id,
		)
		check(
			payload["name"] == "Deck é ção" and payload.get("description", "") == "",
			"deckCode: %s mantém o nome e não carrega descrição" % deck_id,
		)
		if fits_compact:
			check(code.length() < 200, "deckCode: %s tem %d caracteres" % [deck_id, code.length()])
	# a different Encarnação is kept, the Leader's own one is implied
	var leader_id: String = DeckDB.get_deck("fogo")["leader"]
	var own_incarnation: String = CardDB.leader(leader_id)["incarnation"]
	check(
		not DeckCode.decode(DeckCode.encode("x", leader_id, own_incarnation, { }))["payload"].has("incarnation_id"),
		"deckCode: Encarnação padrão não é gravada",
	)
	# a code with an unknown card or a cut-off ending is refused, not guessed
	check(DeckCode.decode("CSA2.AAAAAAEBAAAA").has("error"), "deckCode: Líder desconhecido é recusado")
	check(DeckCode.decode(DeckCode.PREFIX_V3 + "AAA").has("error"), "deckCode: código curto é recusado")
	check(DeckCode.decode("XYZ.abc").has("error"), "deckCode: prefixo errado é recusado")
	# 4 copies fit in the code, and a CSA2 code (3 copy groups, written before 4 copies existed) still opens
	var four_copies := { "rusco": 4, "bola_de_neve": 2 }
	var four_decoded := DeckCode.decode(DeckCode.encode("x", leader_id, own_incarnation, four_copies))
	check(
		four_decoded.has("payload") and _same_copies(four_decoded["payload"]["cards"], four_copies),
		"deckCode: 4 cópias voltam iguais",
	)
	var old_bytes := PackedByteArray()
	for number in [DeckCode.index_of(leader_id), DeckCode.index_of("rusco")]:
		old_bytes.append_array([(number >> 16) & 0xFF, (number >> 8) & 0xFF, number & 0xFF])
	old_bytes.insert(3, 0) # flags: no custom Encarnação
	old_bytes.insert(4, 1) # the group of 1 copy has one card
	old_bytes.append_array([0, 0]) # no cards with 2 or 3 copies
	var old_v2 := DeckCode.decode(
		DeckCode.PREFIX_V2 + Marshalls.raw_to_base64(old_bytes).replace("+", "-").replace("/", "_").trim_suffix("=")
	)
	check(
		old_v2.has("payload") and _same_copies(old_v2["payload"]["cards"], { "rusco": 1 }),
		"deckCode: código CSA2 antigo (3 grupos) ainda abre",
	)
	# an old JSON code
	var old_payload := {
		"name": "Antigo",
		"description": "",
		"leader": leader_id,
		"incarnation_id": own_incarnation,
		"cards": { "rusco": 1 },
	}
	var old_code := DeckCode.PREFIX_V1 + Marshalls.raw_to_base64(JSON.stringify(old_payload).to_utf8_buffer()).replace("+", "-").replace("/", "_").trim_suffix(
		"="
	)
	var old_decoded := DeckCode.decode(old_code)
	check(old_decoded.has("payload") and old_decoded["payload"]["name"] == "Antigo", "deckCode: código CSA1 antigo ainda abre")


## Deck builder: the DeckDB helpers it is built on, and the DeckStore (guest mode, a throwaway file).
func _test_deck_builder_rules() -> void:
	var fogo: Dictionary = DeckDB.get_deck("fogo")
	var leader: String = fogo["leader"]
	var totals := DeckDB.stats(leader, fogo["cards"])
	check(
		totals["total"] == DeckDB.DECK_SIZE and totals["incarnation"] == 1,
		"stats: deck pronto tem 59 cartas e 1 Encarnação (%s)" % [totals],
	)
	check(
		totals["domain_mode"] != "invalid" and totals["elite"] <= DeckDB.MAX_ELITE_CARDS,
		"stats: deck pronto respeita domínios e elites",
	)
	check(DeckDB.copy_limit("rusco") == 1, "copy_limit: carta Única")
	check(not DeckDB.is_deckable(CardDB.leader(leader)["incarnation"]), "is_deckable: a Encarnação não entra à mão")
	var token_id := ""
	var plain_id := ""
	for card_id in CardDB.data()["cards"]:
		var card: Dictionary = CardDB.card(card_id)
		if token_id == "" and card.get("token", false):
			token_id = card_id
		if (
			plain_id == "" and card.get("rarity", "") == "common" and not card.get("token", false)
			and not card.get("undraftable", false) and not card.get("transform_only", false) and not CardDB.is_leader_card(card_id)
		):
			plain_id = card_id
	check(token_id != "" and not DeckDB.is_deckable(token_id), "is_deckable: ficha fora")
	check(plain_id != "" and DeckDB.is_deckable(plain_id) and DeckDB.copy_limit(plain_id) >= 1, "is_deckable: carta comum entra")

	var store := DeckStore.new()
	store.use_web_storage = false
	store.allow_cloud = false
	store.local_path = "user://test_decks.json"
	if FileAccess.file_exists(store.local_path):
		DirAccess.remove_absolute(store.local_path)
	check(store.list().is_empty() and not store.is_cloud(), "DeckStore: começa vazio e como convidado")
	store.save_deck("", "  Meu teste  ", leader, fogo["cards"], "desc")
	var decks := store.list()
	check(
		decks.size() == 1 and decks[0]["name"] == "Meu teste" and decks[0]["leader"] == leader
		and _same_copies(decks[0]["cards"], fogo["cards"]) and String(decks[0]["id"]).begins_with(DeckStore.LOCAL_PREFIX),
		"DeckStore: salva e lê um deck local",
	)
	check(DeckDB.validate_cards(decks[0]["leader"], decks[0]["cards"]).is_empty(), "DeckStore: o deck salvo continua legal")
	store.save_deck(decks[0]["id"], "Renomeado", leader, fogo["cards"])
	decks = store.list()
	check(decks.size() == 1 and decks[0]["name"] == "Renomeado", "DeckStore: salvar com id atualiza em vez de duplicar")
	store.delete_deck(decks[0]["id"])
	check(store.list().is_empty(), "DeckStore: exclui o deck")
	if FileAccess.file_exists(store.local_path):
		DirAccess.remove_absolute(store.local_path)
	store.free()

	var broken := DeckStore.normalize(
		{
			"id": "x",
			"name": "n",
			"content": { "leader": "lider_que_nao_existe", "cards": { "carta_fantasma": 2, plain_id: 1, "zero": 0 } },
		},
		false,
	)
	check(
		broken["leader"] == "" and broken["cards"] == { plain_id: 1 } and broken["problems"].size() == 2,
		"DeckStore.normalize: remove cartas e Líder desconhecidos e avisa (%s)" % [broken],
	)
	check(
		DeckStore.clean_name("   ") == "Deck sem nome" and DeckStore.clean_name("x".repeat(90)).length() == DeckStore.MAX_NAME,
		"DeckStore.clean_name: vazio e longo",
	)

	# the limit of 24 decks per account (the database trigger enforces the same number)
	check(DeckStore.MAX_DECKS == 24, "DeckStore: limite de 24 decks por conta")
	var full_store := DeckStore.new()
	full_store.use_web_storage = false
	full_store.allow_cloud = false
	full_store.local_path = "user://test_decks_full.json"
	if FileAccess.file_exists(full_store.local_path):
		DirAccess.remove_absolute(full_store.local_path)
	for i in DeckStore.MAX_DECKS + 3:
		full_store.save_deck("", "Deck %d" % i, leader, fogo["cards"])
	check(
		full_store.list().size() == DeckStore.MAX_DECKS and full_store.is_full(),
		"DeckStore: o 25º deck novo é recusado (%d salvos)" % full_store.list().size(),
	)
	var first_deck_id: String = full_store.list()[0]["id"]
	full_store.save_deck(first_deck_id, "Renomeado cheio", leader, fogo["cards"])
	check(
		full_store.list().size() == DeckStore.MAX_DECKS and full_store.list()[0]["name"] == "Renomeado cheio",
		"DeckStore: com 24 decks ainda dá para editar um existente",
	)
	full_store.delete_deck(first_deck_id)
	check(not full_store.is_full(), "DeckStore: excluir um deck libera uma vaga")
	if FileAccess.file_exists(full_store.local_path):
		DirAccess.remove_absolute(full_store.local_path)
	full_store.free()

	# the order of the player's decks follows the CREATION date: editing a deck never moves it
	var order_store := DeckStore.new()
	order_store.use_web_storage = false
	order_store.allow_cloud = false
	order_store.local_path = "user://test_decks_order.json"
	if FileAccess.file_exists(order_store.local_path):
		DirAccess.remove_absolute(order_store.local_path)
	var order_content := DeckStore.to_content(leader, fogo["cards"])
	order_store._write_local(
		[
			{
				"id": "local-old",
				"name": "Velho",
				"content": order_content,
				"created_at": "2026-01-01T10:00:00Z",
				"updated_at": "2026-01-01T10:00:00Z",
			},
			{
				"id": "local-new",
				"name": "Novo",
				"content": order_content,
				"created_at": "2026-06-01T10:00:00Z",
				"updated_at": "2026-06-01T10:00:00Z",
			},
			# a deck saved before `created_at` existed: its last-changed date is used, once
			{ "id": "local-legacy", "name": "Antigo", "content": order_content, "updated_at": "2026-03-01T10:00:00Z" },
		]
	)
	check(
		_deck_ids(order_store.list()) == ["local-new", "local-legacy", "local-old"],
		"DeckStore: a lista segue a data de criação (%s)" % [_deck_ids(order_store.list())],
	)
	order_store.save_deck("local-old", "Velho editado", leader, fogo["cards"]) # the oldest deck, just modified
	order_store.save_deck("local-legacy", "Antigo editado", leader, fogo["cards"])
	check(
		_deck_ids(order_store.list()) == ["local-new", "local-legacy", "local-old"],
		"DeckStore: editar um deck não muda a posição dele (%s)" % [_deck_ids(order_store.list())],
	)
	order_store.save_deck("", "Recém-criado", leader, fogo["cards"])
	check(
		order_store.list()[0]["name"] == "Recém-criado" and order_store.list().size() == 4,
		"DeckStore: o deck recém-criado entra na ponta da lista",
	)
	if FileAccess.file_exists(order_store.local_path):
		DirAccess.remove_absolute(order_store.local_path)
	order_store.free()

	# decks registered at run time (the player's own and the ones received for an online room)
	DeckDB.register_custom("mine:teste", "Meu deck", "descrição", leader, fogo["cards"])
	check(
		DeckDB.has("mine:teste") and DeckDB.section_of("mine:teste") == DeckDB.SECTION_MINE
		and DeckDB.get_deck("mine:teste")["leader"] == leader,
		"DeckDB.register_custom: o deck existe e fica em MEUS DECKS",
	)
	check(
		DeckDB.custom_ids(DeckDB.PLAYER_PREFIX).has("mine:teste") and not DeckDB.ids().has("mine:teste"),
		"DeckDB.custom_ids: separado dos decks prontos",
	)
	check(DeckDB.section_of("fogo") != DeckDB.SECTION_MINE, "DeckDB.section_of: deck pronto não é MEUS DECKS")
	check(
		NetClient.deck_payload("fogo") is String and NetClient.deck_payload("mine:teste") is Dictionary
		and NetClient.deck_payload("mine:teste")["leader"] == leader,
		"NetClient.deck_payload: pronto vai como id, o seu como conteúdo",
	)
	DeckDB.clear_custom(DeckDB.PLAYER_PREFIX)
	check(not DeckDB.has("mine:teste") and DeckDB.has("fogo"), "DeckDB.clear_custom: remove só os do prefixo")

	# what a client sends to the server is never trusted
	var accepted := DeckDB.check_incoming({ "name": "  Online  ", "description": "x", "leader": leader, "cards": fogo["cards"] })
	check(
		accepted["errors"].is_empty() and accepted["deck"]["name"] == "Online",
		"check_incoming: aceita um deck legal e limpa o nome (%s)" % [accepted["errors"]],
	)
	check(
		not DeckDB.check_incoming("fogo")["errors"].is_empty() and not DeckDB.check_incoming(null)["errors"].is_empty(),
		"check_incoming: recusa o que não é deck",
	)
	check(
		not DeckDB.check_incoming({ "leader": "lider_que_nao_existe", "cards": { } })["errors"].is_empty(),
		"check_incoming: recusa Líder desconhecido",
	)
	check(
		not DeckDB.check_incoming({ "leader": leader, "cards": { "carta_fantasma": 1 } })["errors"].is_empty(),
		"check_incoming: recusa carta desconhecida",
	)
	check(
		not DeckDB.check_incoming({ "leader": leader, "cards": { plain_id: 99 } })["errors"].is_empty(),
		"check_incoming: recusa cópias demais",
	)
	check(
		not DeckDB.check_incoming({ "leader": leader, "cards": { token_id: 1 } })["errors"].is_empty(),
		"check_incoming: recusa ficha",
	)
	check(
		not DeckDB.check_incoming({ "leader": leader, "cards": { plain_id: 1 } })["errors"].is_empty(),
		"check_incoming: recusa deck incompleto (regras do deck)",
	)

	# BANIDO: a banned Leader stays listed but is unusable outside development mode (the tests run without --dev).
	# No Leader is banned in the data right now, so Sengoku is marked only for the duration of the test.
	if not DeckDB.development_mode_enabled():
		CardDB.leader("sengoku")["banned"] = true
		check(
			DeckDB.is_leader_banned("sengoku") and DeckDB.is_deck_banned("sengoku"),
			"BANIDO: Sengoku (Líder e deck pronto) está banido fora do modo de desenvolvimento",
		)
		check(
			not DeckDB.is_leader_banned(leader) and not DeckDB.is_deck_banned("fogo"),
			"BANIDO: outros Líderes e decks não são afetados",
		)
		check(DeckDB.ids().has("sengoku") and DeckDB.available_ids().has("sengoku"), "BANIDO: o deck continua listado (só marcado)")
		var banned_try := DeckDB.check_incoming({ "leader": "sengoku", "cards": DeckDB.get_deck("sengoku")["cards"] })
		check(not banned_try["errors"].is_empty(), "BANIDO: check_incoming recusa o Líder banido")
		check(
			not DeckDB.is_leader_banned("lider_que_nao_existe") and not DeckDB.is_deck_banned("deck_que_nao_existe"),
			"BANIDO: id desconhecido não quebra",
		)
		CardDB.leader("sengoku").erase("banned")
		check(not DeckDB.is_leader_banned("sengoku") and not DeckDB.is_deck_banned("sengoku"), "BANIDO: sem o campo, o Sengoku está liberado")

		# BANIDO em carta: marca uma carta comum como banida só durante o teste
		var card_data: Dictionary = CardDB.data()["cards"][plain_id]
		check(
			not DeckDB.is_card_banned(plain_id) and not DeckDB.is_card_banned("carta_fantasma"),
			"BANIDO carta: sem o campo, nada é banido e id desconhecido não quebra",
		)
		card_data["banned"] = true
		check(
			DeckDB.is_card_banned(plain_id) and DeckDB.has_banned_card({ plain_id: 1 }) and not DeckDB.has_banned_card({ }),
			"BANIDO carta: o campo banned marca a carta",
		)
		var legal_cards: Dictionary = DeckDB.get_deck("fogo")["cards"].duplicate()
		legal_cards[plain_id] = 1
		var banned_card_try := DeckDB.check_incoming({ "leader": leader, "cards": legal_cards })
		check(
			not banned_card_try["errors"].is_empty() and String(banned_card_try["errors"][0]).contains("banida"),
			"BANIDO carta: check_incoming recusa deck com carta banida (%s)" % [banned_card_try["errors"]],
		)
		card_data.erase("banned")
		check(not DeckDB.is_card_banned(plain_id), "BANIDO carta: sem o campo a carta volta a ser livre")


## (The Sfx autoload does not exist in -s mode, so the script is loaded directly; its table and mapping are static.)
## Any spell card: effects run with it as their source count as coming from a spell
const SPELL_SOURCE := "lianas_capturantes"
const SfxScript := preload("res://scripts/audio/sfx.gd")
const MusicScript := preload("res://scripts/audio/music.gd")


## Sound effects: every file in the SOUNDS table exists, and engine events map to the sound that fits.
func _test_sfx() -> void:
	for sound_name in SfxScript.SOUNDS:
		for file_name in SfxScript.SOUNDS[sound_name]["files"]:
			check(ResourceLoader.exists(SfxScript.sound_path(file_name)), "sfx %s: arquivo %s não existe" % [sound_name, file_name])
	check(SfxScript.sound_for_event({ "type": "damage", "amount": 3, "src": 5 }, true) == "hit_light", "sfx: golpe de combate leve")
	check(SfxScript.sound_for_event({ "type": "damage", "amount": 7, "src": 5 }, true) == "hit_heavy", "sfx: golpe de combate pesado")
	check(
		SfxScript.sound_for_event({ "type": "damage", "amount": 3, "src": 5 }, false) == "direct_damage",
		"sfx: dano de efeito fora do combate",
	)
	check(SfxScript.sound_for_event({ "type": "damage", "amount": 0, "src": 5 }, true) == "", "sfx: dano zero é silencioso")
	check(SfxScript.sound_for_event({ "type": "heal", "amount": 2 }, false) == "heal", "sfx: cura")
	check(SfxScript.sound_for_event({ "type": "draw" }, false) == "card_draw", "sfx: compra de carta")
	check(SfxScript.sound_for_event({ "type": "banish" }, false) == "banish", "sfx: banimento")
	check(SfxScript.sound_for_event({ "type": "mulligan" }, false) == "card_fan", "sfx: mulligan")
	check(SfxScript.sound_for_event({ "type": "play", "card_id": "alexa_neruvya" }, false) == "card_place", "sfx: jogar unidade")
	check(SfxScript.sound_for_event({ "type": "play", "card_id": "afogar" }, false) == "spell_cast", "sfx: jogar feitiço")
	check(SfxScript.sound_for_event({ "type": "play", "card_id": "pingente_das_ondas" }, false) == "relic", "sfx: jogar artefato")
	check(SfxScript.sound_for_event({ "type": "buff", "atk": 0, "hp": 0 }, false) == "", "sfx: buff vazio é silencioso")
	check(SfxScript.sound_for_event({ "type": "tipo_que_nao_existe" }, false) == "", "sfx: evento desconhecido é silencioso")
	check(
		SfxScript.sound_for_event({ "type": "passive", "player": 0 }, false) == "",
		"sfx: passiva de Líder (início de turno) é silenciosa",
	)
	check(SfxScript.sound_for_event({ "type": "ability", "player": 0 }, false) == "", "sfx: poder de Líder é silencioso")
	check(not SfxScript.SOUNDS.has("ability"), "sfx: o som do poder foi removido da tabela")
	check(
		float(SfxScript.SOUNDS["card_shuffle"].get("speed", 1.0)) == 2.25,
		"sfx: embaralhar do início da partida toca 2,25x mais rápido",
	)
	# the match music is a separate autoload with its own settings, apart from the effects
	var total_plays := 0
	for step in MusicScript.ROTEIRO:
		check(load(step["path"]) is AudioStreamOggVorbis, "música: %s existe e é um OGG" % step["path"])
		total_plays += int(step["plays"])
	check(
		MusicScript.ROTEIRO.size() == 4 and total_plays == 5,
		"música: roteiro de 4 faixas (chefe 1x, Winter Dust 2x, duas do CSA legado 1x cada)",
	)
	check(MusicScript.SETTINGS_PATH == SfxScript.SETTINGS_PATH, "música: salva no mesmo arquivo de configurações dos efeitos")
	check(SfxScript.DEFAULT_VOLUME == 0.5 and MusicScript.DEFAULT_VOLUME == 0.5, "áudio: efeitos e música começam em 50%")
	check(MusicScript.DEFAULT_VOLUME > 0.0 and MusicScript.DEFAULT_VOLUME < 1.0, "música: volume padrão fica no meio do slider")


func _test_flavor() -> void:
	for id in CardDB.data()["cards"]:
		var f: Variant = CardDB.card(id).get("flavor", "")
		check(f is String or (f is Array and f.size() <= 3), "%s: flavor é texto ou lista de até 3" % id)
	var ronan := CardDB.card("ronan")
	var lines := CardDB.flavor_lines(ronan)
	check(lines.size() == 3 and CardDB.flavor_for(ronan) == lines[0], "ronan: frase principal fora da partida")
	CardDB.reroll_flavor()
	var first := CardDB.flavor_for(ronan, true)
	check(lines.has(first) and CardDB.flavor_for(ronan, true) == first, "ronan: frase fixa durante a partida")
	check(
		CardDB.flavor_for({ "flavor": "x" }, true) == "x" and CardDB.flavor_for({ }, true) == "",
		"flavor em texto simples ou ausente",
	)


func _new_game(seed_value := 42) -> GameState:
	var g := GameState.new("fogo", "agua", seed_value)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	# the old stack tests expect priority to go straight to the opponent; _test_self_response turns it back on
	g.self_response_enabled = false
	_calm_start(g)
	return g


## Old tests expect an opponent with nothing to respond with (the Bateria starts full for both players) and turns
## that can end without a discard (a hand of 7 plus a draw goes past the limit): empty the Bateria, trim the hands (a long chain of turns would otherwise pass the limit of 7).
func _calm_start(g: GameState) -> void:
	for p in 2:
		g.players[p]["battery"] = 0
		while g.players[p]["hand"].size() > 2:
			g.players[p]["deck"].append(g.players[p]["hand"].pop_back())


## Gives player p exactly `amount` ready Reservatório cards (the Momentum a turn starts with) and fills their Momentum to match.
func _fill_reservoir(g: GameState, p: int, amount: int) -> void:
	g.players[p]["reservoir"].clear()
	for _index in amount:
		var card := Card.new(g._uid(), "bola_de_fogo", p)
		g.players[p]["reservoir"].append(card)
	g.players[p]["momentum_float"] = 0
	g.players[p]["reservoir_stored_turn"] = g.turn
	g._sync_reservoir_momentum(p)


## _start_turn without the turn's bottom deck card, for tests that count the Reservatório exactly.
func _start_turn_without_reservoir_card(g: GameState, p: int) -> void:
	g._start_turn(p, false)
	for uid in g.players[p]["reservoir_returnable"]:
		var card: Card = g._reservoir_card(p, int(uid))
		g.players[p]["reservoir"].erase(card)
		card.zone = "deck"
		g.players[p]["deck"].push_front(card)
	g.players[p]["reservoir_returnable"] = []
	g._sync_reservoir_momentum(p)
	g.players[p]["turn_start_momentum"] = int(g.players[p]["momentum"])


func _put(g: GameState, p: int, card_id: String, ready := true) -> Card:
	var uid := g._uid()
	g._summon(p, Card.new(uid, card_id, p), false, 0)
	_run_queued_enters_now(g)
	g.flush_events()
	# a card may open a search and then a scry (Meteorologista), so answer windows until none is left
	while g.phase == "search":
		var options: Array = g.pending_search["cards"]
		if g.pending_search.get("scry", false):
			var looked: Array = []
			for option in options:
				looked.append(int(option["uid"]))
			g.resolve_scry(p, [], looked)
		else:
			# a top-of-deck look with nothing eligible is a whiff: its only exit is uid 0 (shuffle the deck)
			g.choose_search(p, int(options[0]["uid"]) if not options.is_empty() else 0)
		g.flush_events()
	var c := g.find_unit(uid)
	# a Provocação put here skips the "enter tapped?" question: tests tap units by hand
	g.pending_tap.erase(uid)
	if ready:
		c.sick = false
	return c


## Test setup: the Ao Entrar of units placed by hand runs at once, with no stack.
## With ask, a target is still asked (and resolves as soon as it is picked).
func _run_queued_enters_now(g: GameState, ask := false) -> void:
	while not g.entering_queue.is_empty():
		var unit := g.find_unit(int(g.entering_queue.pop_front()["uid"]))
		if unit != null:
			g._begin_enter(unit.owner, unit, 0, ask, false)


## Cristal do Poder is one card with two states: loose on the table it can be activated; stored in a
## Grã-Montadora Nina it cannot, and it gives +2 Ataque to her while it stays there.
func _test_cristal_do_poder_equipado() -> void:
	var g := _new_game()
	var a := g.active
	var o := g.opponent(a)
	var cristal_data: Dictionary = CardDB.card("cristal_do_poder")
	check(g.speed_of(cristal_data["activated"]) == "instantaneo", "cristal: o Ao Ativar é Instantâneo")
	var montadora := _put(g, a, "gra_montadora_nina")
	var cristal := Card.new(g._uid(), "cristal_do_poder", a, "relics")
	g.players[a]["relics"].append(cristal)
	check(g.artifact_count(a) == 1, "cristal solto: conta como artefato")
	g.players[a]["momentum"] = 5
	g.auto_pass[o] = false
	g.activate(a, montadora.uid, cristal.uid)
	g.flush_events()
	g.pass_priority(o)
	g.flush_events()
	g.auto_pass[o] = true
	check(
		montadora.equipped_cards.has(cristal) and not g.players[a]["relics"].has(cristal),
		"montadora: o Cristal sai do campo e fica equipado nela",
	)
	check(montadora.atk == 4, "cristal equipado: +2 de Ataque para a portadora (2 -> 4)")
	check(g.artifact_count(a) == 1, "cristal equipado: continua contando como artefato")
	g.stack_system().remove_equipment_bonus(montadora, cristal)
	check(montadora.atk == 2, "cristal equipado: ao sair, o bônus é devolvido")

	# Equipar do campo: com o Equipar na pilha, o Cristal não pode ser ativado nem equipado de novo
	var g2 := _new_game()
	var p := g2.active
	var holder := _put(g2, p, "gra_montadora_nina")
	var loose := Card.new(g2._uid(), "cristal_do_poder", p, "relics")
	g2.players[p]["relics"].append(loose)
	g2.players[p]["momentum"] = 8
	g2.auto_pass[g2.opponent(p)] = false
	check(g2.can_activate(p, loose.uid, true), "cristal solto, nada na pilha: pode ser ativado")
	g2.equip_from_field(p, loose.uid, holder.uid)
	check(g2.stack.size() == 1, "cristal: o Equipar do campo fica na pilha")
	check(not g2.can_activate(p, loose.uid, true), "cristal com o Equipar na pilha: não pode ser ativado")
	check(not g2.can_equip_from_field(p, loose.uid, true), "cristal com o Equipar na pilha: não pode ser equipado de novo")


func _test_engrenagem_solta_free_equip() -> void:
	var g := _new_game()
	_quiet(g)
	var p := g.active
	var gear_data: Dictionary = CardDB.card("engrenagem_solta")
	var gear := Card.new(g._uid(), "engrenagem_solta", p, "relics")
	g.players[p]["relics"].append(gear)
	g.players[p]["momentum"] = 0
	g.players[p]["battery"] = 0
	_tcard("t_gear_target", 1, 5, [])
	_put(g, p, "t_gear_target")
	check(
		int(gear_data["cost"]) == 1 and int(gear_data["equip_from_field"]["cost"]) == 0,
		"Engrenagem Solta continua custando 1 para jogar e custa 0 para equipar",
	)
	check(g.can_equip_from_field(p, gear.uid), "Engrenagem Solta pode ser equipada sem Momentum adicional")


## An equipment's on_play buff belongs to the equipment, not to the unit after it returns to hand.
func _test_equipment_modifier_sources() -> void:
	var g := _new_game()
	var p: int = g.active
	var unit := _put(g, p, "tyren")
	g.players[p]["momentum"] = 10
	g.play_card(p, _give(g, p, "coracao_da_montanha"), unit.uid)
	g._resolve_stack()
	g.flush_events()
	check(unit.atk == 4 and unit.hp == 7, "Coração da Montanha: Ao Jogar concede +2/+3")
	check(unit.stat_sources.is_empty(), "Coração da Montanha: a fonte do buff passa a pertencer ao equipamento")
	var rows := CardOverlay.StatModifiersPanel.rows_for(unit.card_id, unit.to_dict())
	check(
		rows.size() == 1 and rows[0]["source"] == "coracao_da_montanha" and rows[0]["until"] == "equipment",
		"overlay: o bônus do Coração aparece só como equipamento",
	)

	var first_heart: Card = unit.first_equipment()
	g.players[p]["momentum"] = 10
	g.play_card(p, _give(g, p, "coracao_da_montanha"), unit.uid)
	g._resolve_stack()
	g.flush_events()
	check(
		unit.atk == 4 and unit.hp == 7 and g.players[p]["hand"].has(first_heart),
		"reequipar Coração da Montanha: só o bônus do equipamento atual fica",
	)
	check(unit.stat_sources.is_empty(), "reequipar Coração da Montanha: registros anteriores não se acumulam")

	g.players[p]["momentum"] = 10
	g.play_card(p, _give(g, p, "nucleo_de_geodo"), unit.uid)
	g._resolve_stack()
	g.flush_events()
	check(unit.atk == 2 and unit.hp == 5 and unit.armor == 1, "trocar o Coração pelo Geodo remove só o bônus antigo")
	check(unit.stat_sources.is_empty(), "trocar equipamento: fontes permanentes antigas não ficam no personagem")
	unit.damage = 4
	rows = CardOverlay.StatModifiersPanel.rows_for(unit.card_id, unit.to_dict())
	check(
		rows.size() == 1 and rows[0]["source"] == "nucleo_de_geodo" and rows[0]["changes"] == { "hp": 1, "armor": 1 },
		"overlay: dano marcado não aparece como modificador e o bônus antigo some",
	)


## Zulmira Ferro-Velho: gets +1 Ataque per 2 artifacts in her owner's graveyard, and her Ao Ativar takes one of
## those artifacts back to hand for 1 more (she exhausts; the player may also decline).
func _test_zulmira_ferro_velho() -> void:
	var g := _new_game()
	_quiet(g)
	var a := g.active
	var zulmira := _put(g, a, "zulmira_ferro_velho")
	check(g.atk_of(zulmira) == 2, "zulmira: sem artefatos no cemitério, fica com o Ataque base (2)")
	var graveyard_cards: Array = []
	for artifact_id in ["engrenagem_solta", "nucleo_de_geodo", "cristal_do_poder"]:
		var artifact := Card.new(g._uid(), artifact_id, a, "graveyard")
		g.players[a]["graveyard"].append(artifact)
		graveyard_cards.append(artifact)
	g.players[a]["graveyard"].append(Card.new(g._uid(), "tyren", a, "graveyard")) # a unit: not counted
	g.check_state()
	check(
		g.graveyard_artifacts(a) == 3 and g.atk_of(zulmira) == 3,
		"zulmira: 3 artefatos no cemitério dão +1 de Ataque (a unidade não conta)",
	)
	g.players[a]["graveyard"].append(Card.new(g._uid(), "placa_espelhada_de_adamantina", a, "graveyard"))
	g.check_state()
	check(g.atk_of(zulmira) == 4, "zulmira: 4 artefatos no cemitério dão +2 de Ataque")

	# Ao Ativar: pick the Cristal, a copy of it goes to hand costing (0) this turn (the original stays in the graveyard), and she exhausts
	g.players[a]["momentum"] = 3
	var hand_before: int = g.players[a]["hand"].size()
	g.activate(a, zulmira.uid)
	g.flush_events()
	check(g.phase == "search", "zulmira: o Ao Ativar abre a escolha de um artefato do cemitério")
	var offered: Array = g.pending_search["cards"]
	check(offered.size() == 4, "zulmira: só os 4 artefatos são oferecidos (a unidade não)")
	var cristal: Card = graveyard_cards[2]
	g.choose_search(a, cristal.uid)
	g.flush_events()
	var copy_in_hand: Card = null
	for hand_card: Card in g.players[a]["hand"]:
		if hand_card.card_id == "cristal_do_poder":
			copy_in_hand = hand_card
	check(
		copy_in_hand != null and copy_in_hand != cristal and g.players[a]["hand"].size() == hand_before + 1,
		"zulmira: uma cópia do artefato escolhido vai para a mão",
	)
	check(g.players[a]["graveyard"].has(cristal), "zulmira: o artefato original continua no cemitério")
	check(copy_in_hand != null and g.cost_of(a, copy_in_hand.data(), copy_in_hand) == 0, "zulmira: a cópia custa (0) neste turno")
	check(zulmira.exhausted and g.players[a]["momentum"] == 2, "zulmira: o Ao Ativar custa 1 e a exaure")
	check(g.graveyard_artifacts(a) == 4 and g.atk_of(zulmira) == 4, "zulmira: o original fica no cemitério, então o Ataque continua 4")

	# Relojoeiro Pino-14 é Unidade-Artefato: no cemitério conta como artefato (e continua sendo unidade para o filtro de unidades)
	g.players[a]["graveyard"].append(Card.new(g._uid(), "relojoeiro_pino_14", a, "graveyard"))
	g.check_state()
	check(
		g.graveyard_artifacts(a) == 5 and g.atk_of(zulmira) == 4,
		"zulmira: o Relojoeiro Pino-14 no cemitério conta como artefato (5 artefatos, ainda +2 de Ataque)",
	)
	check(
		CardDB.has_type(CardDB.card("relojoeiro_pino_14"), "unit") and CardDB.has_type(CardDB.card("relojoeiro_pino_14"), "artifact")
		and not CardDB.has_type(CardDB.card("relojoeiro_pino_14"), "spell"),
		"relojoeiro: é unidade e artefato ao mesmo tempo, mas não feitiço",
	)
	check(
		CardFilter.matches("relojoeiro_pino_14", { "type": "artifact" })
		and CardFilter.matches("relojoeiro_pino_14", { "types_any": ["spell", "artifact"] })
		and CardFilter.matches("relojoeiro_pino_14", { "type": "unit" }),
		"relojoeiro: filtros de busca o aceitam como artefato e como unidade",
	)


## Avarik e Avarion: os Éditos limitam o golpe das unidades fracas a 1, dos dois lados; os dois juntos se anulam.
func _test_avarik_avarion_edicts() -> void:
	_tcard("t_edict_weak", 2, 6, [])
	_tcard("t_edict_strong", 4, 6, [])
	_tcard("t_edict_fragile", 6, 2, [])
	var g := _new_game()
	_quiet(g)
	var a := g.active
	var b: int = g.opponent(a)
	var weak := _put(g, b, "t_edict_weak")
	var strong := _put(g, b, "t_edict_strong")
	var fragile := _put(g, a, "t_edict_fragile")
	check(g.strike_power_of(weak) == 2 and g.strike_power_of(fragile) == 6, "edito: sem Avarik nem Avarion, ninguém é limitado")

	var avarion := _put(g, a, "avarion")
	check(g.strike_power_of(weak) == 1, "avarion: unidade INIMIGA com Ataque 2 golpeia só 1")
	check(g.strike_power_of(strong) == 4 and g.strike_power_of(fragile) == 6, "avarion: Ataque 4 ou mais não é limitado")
	check(g.strike_power_of(avarion) == 5, "avarion: ele mesmo (Ataque 5) fica de fora")
	var ally_weak := _put(g, a, "t_edict_weak")
	check(g.strike_power_of(ally_weak) == 1, "avarion: vale também para as unidades do próprio dono")
	check(g.deal_damage(strong.uid, 3, null) == 3, "avarion: dano que não é golpe (feitiço, efeito, periódico) não é limitado")
	strong.damage = 0

	g.players[a]["board"].erase(avarion)
	check(g.strike_power_of(weak) == 2, "avarion: sem ele em campo o limite some")

	var avarik := _put(g, a, "avarik")
	check(g.strike_power_of(fragile) == 1, "avarik: unidade com 2 de Vida restante golpeia só 1")
	check(g.strike_power_of(strong) == 4 and g.strike_power_of(weak) == 2, "avarik: unidades com Vida alta não são limitadas")
	check(g.strike_power_of(avarik) == 4, "avarik: começa com 5 de Vida, então ainda golpeia com 4")
	avarik.damage = 2 # 3 de Vida restante
	check(g.strike_power_of(avarik) == 1, "avarik: ferido até 3 de Vida, o Édito o alcança e ele golpeia só 1")
	avarik.damage = 0

	var avarion_again := _put(g, a, "avarion")
	check(
		g.strike_power_of(weak) == 2 and g.strike_power_of(fragile) == 6,
		"edito: Avarik e Avarion juntos em campo, os dois Éditos se desligam",
	)
	g.players[a]["board"].erase(avarion_again)
	check(g.strike_power_of(fragile) == 1, "edito: sai um dos irmãos e o outro Édito volta a valer")


## Gorvakharr: grows +1/+1 for good only when his combat hit destroys a unit (not on a hit that leaves it alive, not on the Leader).
func _test_gorvakharr_growth() -> void:
	_tcard("t_gorva_frail", 1, 4, [])
	_tcard("t_gorva_tough", 1, 9, [])
	var g := _new_game()
	_quiet(g)
	var gorva := _put(g, 0, "gorvakharr") # 4/3
	var tough := _put(g, 1, "t_gorva_tough")
	tough.exhausted = true
	_hit(g, gorva, tough.uid)
	check(g.find_unit(tough.uid) != null and g.atk_of(gorva) == 4, "gorvakharr: golpe que não destrói a unidade não o faz crescer")

	g = _new_game()
	_quiet(g)
	gorva = _put(g, 0, "gorvakharr")
	var frail := _put(g, 1, "t_gorva_frail")
	frail.exhausted = true
	_hit(g, gorva, frail.uid)
	check(g.find_unit(frail.uid) == null, "gorvakharr: o golpe destrói a unidade de 4 de Vida")
	check(
		g.atk_of(gorva) == 5 and gorva.hp_left() == 3 + 1 - gorva.damage,
		"gorvakharr: ao destruir uma unidade em combate, recebe +1/+1 permanente",
	)

	g = _new_game()
	_quiet(g)
	gorva = _put(g, 0, "gorvakharr")
	_put(g, 1, "t_gorva_tough") # standing: doesn't close the face
	_hit(g, gorva)
	check(g.atk_of(gorva) == 4, "gorvakharr: bater no Líder não o faz crescer")


## Farkoveth: enters with Armadura 3; his Ao Ativar spends ALL of it for ATQ + Armadura damage; at the start of his
## owner's turn he regains 2 Armadura (never above 3) only if he spent none on his previous turn.
func _test_farkoveth_armor_cycle() -> void:
	_tcard("t_fark_dummy", 1, 20, [])
	var g := _new_game()
	_quiet(g)
	var a := g.active
	var farkoveth := _put(g, a, "farkoveth")
	var dummy := _put(g, 1 - a, "t_fark_dummy")
	check(g.armor_of(farkoveth) == 3, "farkoveth: entra com Armadura 3")

	g.players[a]["momentum"] = 3
	g.activate(a, farkoveth.uid, dummy.uid)
	g.flush_events()
	check(dummy.damage == 7, "farkoveth: o Ao Ativar causa Ataque (4) + Armadura gasta (3) = 7 de dano")
	check(g.armor_of(farkoveth) == 0 and farkoveth.exhausted, "farkoveth: gastou toda a Armadura e ficou exausto")

	_next_turn(g)
	_next_turn(g) # his turn starts: he spent Armadura last turn, so he regains nothing
	check(g.armor_of(farkoveth) == 0, "farkoveth: gastou Armadura no turno anterior, então não recupera")
	_next_turn(g)
	_next_turn(g) # a whole turn without spending
	check(g.armor_of(farkoveth) == 2, "farkoveth: sem gastar no turno anterior, recupera 2 de Armadura")
	_next_turn(g)
	_next_turn(g)
	check(g.armor_of(farkoveth) == 3, "farkoveth: a recuperação para no máximo de 3 de Armadura")
	_next_turn(g)
	_next_turn(g)
	check(g.armor_of(farkoveth) == 3, "farkoveth: já com 3 de Armadura, nada é acrescentado")

	# the markers survive a save/load round trip
	farkoveth.armor_spent_last_turn = true
	var restored := Card.from_dict(farkoveth.to_dict(), "board", a)
	check(
		restored.armor_spent_last_turn and not restored.armor_spent_since_turn_start,
		"farkoveth: os marcadores de Armadura gasta sobrevivem à serialização",
	)


## Grã-Montadora Nina: when an ally dies wearing equipment and she wears none, the equipment moves to her
## (out of the graveyard) and gives her the same bonus it gave the fallen unit.
func _test_porca_frouxa_herda_equipamento() -> void:
	_tcard("teste_alvo_gelo", 0, 20, [])
	var g := _new_game()
	_quiet(g)
	var montadora := _put(g, 0, "gra_montadora_nina")
	var fallen := _put(g, 0, "teste_alvo_gelo")
	var amulet := Card.new(g._uid(), "amuleto_do_primeiro_floco", 0)
	fallen.hp += 2
	g.stack_system().attach(fallen, amulet, { "hp": 2 })
	var hp_before: int = montadora.hp
	g.deal_damage(fallen.uid, 99, null)
	g.check_state()
	g.flush_events()
	check(g.find_unit(fallen.uid) == null, "porca-frouxa: a aliada equipada morreu")
	check(montadora.equipped_cards.has(amulet), "porca-frouxa: herda o equipamento da aliada morta")
	check(not g.players[0]["graveyard"].has(amulet), "porca-frouxa: o equipamento sai do cemitério")
	check(
		montadora.hp == hp_before + 2 and amulet.worn_grant.get("hp", 0) == 2,
		"porca-frouxa: recebe o mesmo bônus de Vida (+2) e o registra",
	)
	g.stack_system().remove_equipment_bonus(montadora, amulet)
	check(montadora.hp == hp_before, "porca-frouxa: ao perder o equipamento herdado, o bônus é devolvido")

	# already wearing something: nothing is inherited, the equipment stays in the graveyard
	g = _new_game()
	_quiet(g)
	montadora = _put(g, 0, "gra_montadora_nina")
	var own_cloak := Card.new(g._uid(), "manto_da_ladainha", 0)
	montadora.armor += 1
	g.stack_system().attach(montadora, own_cloak, { "armor": 1 })
	fallen = _put(g, 0, "teste_alvo_gelo")
	amulet = Card.new(g._uid(), "amuleto_do_primeiro_floco", 0)
	fallen.hp += 2
	g.stack_system().attach(fallen, amulet, { "hp": 2 })
	g.deal_damage(fallen.uid, 99, null)
	g.check_state()
	g.flush_events()
	check(
		montadora.equipped_cards == [own_cloak] and g.players[0]["graveyard"].has(amulet),
		"porca-frouxa: já equipada, o equipamento da aliada fica no cemitério",
	)

	# the fallen ally wore nothing: nothing to inherit
	g = _new_game()
	_quiet(g)
	montadora = _put(g, 0, "gra_montadora_nina")
	fallen = _put(g, 0, "teste_alvo_gelo")
	g.deal_damage(fallen.uid, 99, null)
	g.check_state()
	g.flush_events()
	check(montadora.equipped_cards.is_empty(), "porca-frouxa: aliada sem equipamento não dá nada")

	# Matusalém wears two equipment at once; a third pushes the oldest back to the hand
	g = _new_game()
	_quiet(g)
	var tartaruga := _put(g, 0, "matusalem_tartaruga_relicario")
	check(tartaruga.equipment_capacity() == 2, "matusalém: capacidade de 2 equipamentos")
	var first_cloak := Card.new(g._uid(), "manto_da_ladainha", 0)
	var second_cloak := Card.new(g._uid(), "manto_da_ladainha", 0)
	var third_cloak := Card.new(g._uid(), "manto_da_ladainha", 0)
	g.stack_system().attach(tartaruga, first_cloak, { })
	check(tartaruga.has_equipment_room(), "matusalém: com 1 equipamento ainda cabe outro")
	g.stack_system().attach(tartaruga, second_cloak, { })
	check(tartaruga.equipped_cards.size() == 2 and not tartaruga.has_equipment_room(), "matusalém: com 2 equipamentos está cheia")
	g.stack_system().attach(tartaruga, third_cloak, { })
	check(
		tartaruga.equipped_cards.size() == 2 and tartaruga.equipped_cards.has(third_cloak)
		and not tartaruga.equipped_cards.has(first_cloak),
		"matusalém: o terceiro equipamento devolve o mais antigo",
	)


func _test_search() -> void:
	var g := _new_game()
	var deck: Array = g.players[1]["deck"]
	var top: Array = deck.slice(deck.size() - 4)
	var deck_size: int = deck.size()
	var uid := g._uid()
	g._summon(1, Card.new(uid, "serpente_marinha", 1), false, 0)
	_run_queued_enters_now(g)
	var evs: Array = g.flush_events()
	check(g.phase == "search" and g.pending_search.get("look", false), "serpente olha o topo do deck")
	check(g.pending_search["cards"].size() == 4, "olha 4 cartas")
	var mine: Dictionary = StateView.snapshot(g, 1)["pending_search"]
	var theirs: Dictionary = StateView.snapshot(g, 0)["pending_search"]
	check(mine["cards"][0]["card_id"] != "", "dono vê as cartas do topo")
	check(
		theirs["cards"].all(
			func(c):
				return c["card_id"] == "",
		),
		"oponente não vê as cartas do topo",
	)
	var look_ev: Array = StateView.filter_events(evs, 0).filter(
		func(e):
			return e["type"] == "look_top",
	)
	check(
		look_ev.size() == 1
		and look_ev[0]["cards"].all(
			func(c):
				return c["card_id"] == "",
		),
		"evento do topo mascarado pro oponente",
	)
	var chosen: Card = top[1]
	var before_hand: int = g.players[1]["hand"].size()
	var picked: Array = g.choose_search(1, int(chosen.uid))
	check(g.phase == "main", "olhar termina após escolha")
	check(
		g.players[1]["hand"].size() == before_hand + 1 and g.players[1]["hand"][-1].uid == chosen.uid,
		"carta escolhida vai para a mão",
	)
	deck = g.players[1]["deck"]
	check(deck.size() == deck_size - 1, "deck perde só a escolhida")
	var bottom_uids: Array = deck.slice(0, 3).map(
		func(c):
			return c["uid"],
	)
	var rest: Array = top.filter(
		func(c):
			return c["uid"] != chosen.uid,
	).map(
		func(c):
			return c["uid"],
	)
	check(
		rest.all(
			func(u):
				return bottom_uids.has(u),
		),
		"as outras vão para o fundo do deck",
	)
	check(
		_has_event(picked, "search_take") and _has_event(picked, "look_bottom") and not _has_event(picked, "search_shuffle"),
		"serpente: fundo do deck, sem embaralhar",
	)
	var taken: Array = StateView.filter_events(picked, 0).filter(
		func(e):
			return e["type"] == "search_take",
	)
	check(taken.size() == 1 and taken[0]["card_id"] == chosen.card_id, "oponente vê a carta pega")

	# Oráculo das Marés: same look, but the rest stay in the deck and it is shuffled
	g = _new_game()
	deck = g.players[1]["deck"]
	deck_size = deck.size()
	g._summon(1, Card.new(g._uid(), "oraculo_das_mares", 1), false, 0)
	_run_queued_enters_now(g)
	g.flush_events()
	check(g.phase == "search" and g.pending_search["cards"].size() == 4, "oráculo olha 4 cartas")
	var pick: int = int(g.pending_search["cards"][2]["uid"])
	var picked2: Array = g.choose_search(1, pick)
	check(g.players[1]["deck"].size() == deck_size - 1, "oráculo: deck perde só a escolhida")
	check(_has_event(picked2, "search_shuffle") and not _has_event(picked2, "look_bottom"), "oráculo embaralha o deck")
	check(
		StateView.filter_events(picked2, 0).any(
			func(e):
				return e["type"] == "search_take" and e["uid"] == pick and e["card_id"] != "",
		),
		"oráculo: oponente vê a carta pega",
	)


func _test_scry() -> void:
	# Vislumbrar: one card to the bottom, the other two back on top in the chosen order
	var g := _new_game()
	var deck: Array = g.players[1]["deck"]
	var deck_size: int = deck.size()
	var first: Card = deck[deck.size() - 1]
	var second: Card = deck[deck.size() - 2]
	var third: Card = deck[deck.size() - 3]
	g._begin_scry(1, 3, "bottom", 0)
	check(g.phase == "search" and g.pending_search.get("scry", false), "vislumbrar abre a janela")
	check(g.pending_search["cards"].size() == 3 and int(g.pending_search["cards"][0]["uid"]) == first.uid, "olha 3 cartas, a do topo primeiro")
	check(
		StateView.snapshot(g, 0)["pending_search"]["cards"].all(
			func(c):
				return c["card_id"] == "",
		),
		"oponente não vê as cartas do vislumbre",
	)
	check(g.choose_search(1, int(first.uid)).is_empty() and g.phase == "search", "choose_search é recusado durante o vislumbre")
	check(g.resolve_scry(0, [], [first.uid, second.uid, third.uid]).is_empty(), "só quem olha responde")
	check(g.resolve_scry(1, [first.uid], [second.uid]).is_empty() and g.phase == "search", "resposta incompleta é recusada")
	check(g.resolve_scry(1, [first.uid], [second.uid, 999999]).is_empty() and g.phase == "search", "uid de fora é recusado")
	var events: Array = g.resolve_scry(1, [first.uid], [third.uid, second.uid])
	deck = g.players[1]["deck"]
	check(g.phase == "main" and g.pending_search.is_empty(), "vislumbrar termina após responder")
	check(deck.size() == deck_size and deck[0].uid == first.uid, "a descartada vai para o fundo do deck")
	check(deck[deck.size() - 1].uid == third.uid and deck[deck.size() - 2].uid == second.uid, "as outras voltam ao topo na ordem escolhida")
	check(_has_event(events, "scry_done") and not _has_event(events, "mill"), "vislumbrar não mói")

	# Garimpar: the chosen cards go to the graveyard
	g = _new_game()
	deck = g.players[1]["deck"]
	deck_size = deck.size()
	var graveyard_size: int = g.players[1]["graveyard"].size()
	var kept: Card = deck[deck.size() - 1]
	var dug: Card = deck[deck.size() - 2]
	g._begin_scry(1, 2, "graveyard", 0)
	events = g.resolve_scry(1, [dug.uid], [kept.uid])
	check(g.players[1]["deck"].size() == deck_size - 1, "garimpar tira a carta do deck")
	check(g.players[1]["graveyard"].size() == graveyard_size + 1 and g.players[1]["graveyard"][-1].uid == dug.uid, "a garimpada vai para o cemitério")
	check(g.players[1]["deck"][-1].uid == kept.uid, "a mantida continua no topo")
	check(_has_event(events, "scry_done") and _has_event(events, "mill"), "garimpar emite mill")

	# Everything away / nothing away are both legal
	g = _new_game()
	deck_size = g.players[1]["deck"].size()
	g._begin_scry(1, 2, "bottom", 0)
	var looked: Array = g.pending_search["cards"].map(
		func(c):
			return int(c["uid"]),
	)
	g.resolve_scry(1, looked, [])
	check(g.players[1]["deck"].size() == deck_size and g.players[1]["deck"][0].uid == looked[1] and g.players[1]["deck"][1].uid == looked[0], "mandar tudo ao fundo é válido")

	# Empty deck: no window
	g = _new_game()
	g.players[1]["deck"].clear()
	g._begin_scry(1, 2, "bottom", 0)
	check(g.phase != "search" and g.pending_search.is_empty(), "deck vazio: sem janela de vislumbre")

	# Titânico Morcegalma mills 2 and then opens a graveyard scry
	g = _new_game()
	g._summon(1, Card.new(g._uid(), "titanico_morcegalma", 1), false, 0)
	_run_queued_enters_now(g)
	check(g.phase == "search" and g.pending_search.get("scry", false) and g.pending_search.get("send_to", "") == "graveyard", "Titânico garimpa depois de moer")


func _test_constant() -> void:
	var g := _new_game()
	_quiet(g)
	var hand_uid := _give(g, 0, "jeff")
	var jeff_in_hand: Card = g._hand_card(0, hand_uid)
	var jeff_in_deck := Card.new(g._uid(), "jeff", 0, "deck")
	g.players[0]["deck"].append(jeff_in_deck)
	check(jeff_in_hand.lasting_growth_atk == 0, "jeff começa 2/2 sem crescimento")

	var ally := _put(g, 0, "serpente_marinha")
	_kill(g, ally)
	var growth: Dictionary = g.players[0]["lasting_growth"].get("jeff", { })
	check(int(growth.get("atk", 0)) == 1 and int(growth.get("hp", 0)) == 1, "aliada do campo ao cemitério dá +1/+1 (uma vez só, mesmo com 2 cópias)")
	check(jeff_in_hand.lasting_growth_atk == 1 and jeff_in_deck.lasting_growth_hp == 1, "cópias na mão e no deck recebem o crescimento")

	var enemy := _put(g, 1, "serpente_marinha")
	_kill(g, enemy)
	check(int(g.players[0]["lasting_growth"]["jeff"]["atk"]) == 1, "unidade inimiga morrendo não conta")

	var discarded_uid := _give(g, 0, "serpente_marinha")
	var discarded: Card = g._hand_card(0, discarded_uid)
	g.players[0]["hand"].erase(discarded)
	g.players[0]["graveyard"].append(discarded)
	g._move(discarded, "graveyard")
	g.flush_events()
	check(int(g.players[0]["lasting_growth"]["jeff"]["atk"]) == 1, "descarte (mão ao cemitério) não conta")

	g.players[0]["deck"].erase(jeff_in_deck)
	var jeff := _put(g, 0, "jeff")
	check(g.atk_of(jeff) == 3 and g.hp_left(jeff) == 3, "jeff entra no campo já com o crescimento (3/3)")
	var second_ally := _put(g, 0, "serpente_marinha")
	_kill(g, second_ally)
	check(g.atk_of(jeff) == 4 and g.hp_left(jeff) == 4, "jeff no campo cresce na hora (4/4)")
	_kill(g, jeff)
	check(int(g.players[0]["lasting_growth"]["jeff"]["atk"]) == 2, "a morte do próprio jeff não conta")


	# Vincent morre e volta para a mão (passa pelo cemitério por dentro do motor): não é "ir para o cemitério"
	var growth_before := int(g.players[0]["lasting_growth"]["jeff"]["atk"])
	var vincent := _put(g, 0, "vincent_morvane")
	_kill(g, vincent)
	check(int(g.players[0]["lasting_growth"]["jeff"]["atk"]) == growth_before, "unidade que volta para a mão ao morrer não faz o jeff crescer")


## The Obscura tests play the old Ceifa Veloz list (Rusco, no Vagante), kept as a fixture since it is no longer a prebuilt deck.
func _obscura_game() -> GameState:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/obscura_rapido.json"))
	DeckDB.register_custom("mine:fixture_obscura_rapido", fixture["name"], fixture["description"], fixture["leader"], fixture["cards"])
	var g := GameState.new("mine:fixture_obscura_rapido", "fogo", 7)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	return g


## Kills a unit by damage and resolves the deaths (revives and triggers included).
## Purificar: Luz Transbordante tira os marcadores do Líder e de uma unidade; o Ao Entrar do Mefi'Urdim tira os do Líder e dos aliados que ele buffa.
func _test_cleanse() -> void:
	var g := _new_game()
	g.players[0]["leader_dots"] = { "veneno": 3 }
	g.players[0]["leader_hp"] -= 5
	var light := Card.new(g._uid(), "luz_transbordante", 0, "hand")
	g.players[0]["hand"].append(light)
	g.players[0]["momentum"] = 10
	g.play_card(0, light.uid, GameState.LEADER_UID[0])
	g.flush_events()
	check(g.leader_dot_markers(0, "veneno") == 0, "Luz Transbordante purifica o Líder")
	var ally := _put(g, 0, "esqueleto_guerreiro")
	ally.dot_markers = { "veneno": 2, "queimadura": 1 }
	var light2 := Card.new(g._uid(), "luz_transbordante", 0, "hand")
	g.players[0]["hand"].append(light2)
	g.play_card(0, light2.uid, ally.uid)
	g.flush_events()
	check(ally.dot_markers.is_empty(), "Luz Transbordante purifica a unidade alvo")
	g.players[0]["leader_dots"] = { "veneno": 4 }
	var angel := _put(g, 0, "uriel")
	angel.dot_markers = { "veneno": 2 }
	_put(g, 0, "mefi_urdim")
	check(g.leader_dot_markers(0, "veneno") == 0, "Mefi'Urdim purifica o Líder ao entrar")
	check(angel.dot_markers.is_empty(), "Mefi'Urdim purifica as unidades que ele buffa")


func _test_devocao_epic_trio() -> void:
	# Dona Eufrásia: a cura do próprio Ao Entrar acorda a condicional dela (1 carta), e só 1x por turno
	var g := _new_game()
	g.active = 0
	g.players[0]["leader_hp"] -= 8
	var hand_before: int = g.players[0]["hand"].size()
	var nurse := _put(g, 0, "eufrasia_ponto_firme")
	g.check_state()
	check(
		g.players[0]["hand"].size() == hand_before + 1,
		"Eufrásia: o Ao Entrar cura o Líder e ela mesma compra 1 carta (mão %d -> %d)" % [hand_before, g.players[0]["hand"].size()],
	)
	g._heal_leader(0, 1)
	g.check_state()
	g._heal_leader(0, 1)
	g.check_state()
	check(g.players[0]["hand"].size() == hand_before + 1, "Eufrásia: a segunda cura no mesmo turno não compra de novo")
	check(nurse.atk == 1 and nurse.hp == 4, "Eufrásia: 1/4")
	# Zadquiel: Ao Entrar cura Líder e aliadas, Ao Atacar cura 2, Ao Morrer cura 5
	var g_angel := _new_game()
	g_angel.active = 0
	g_angel.players[0]["leader_hp"] -= 10
	var wounded := _put(g_angel, 0, "esqueleto_guerreiro")
	wounded.damage = 2
	var leader_before: int = g_angel.players[0]["leader_hp"]
	var angel := _put(g_angel, 0, "zadquiel_anjo_da_misericordia")
	check(
		wounded.damage == 0 and g_angel.players[0]["leader_hp"] == leader_before + 3,
		"Zadquiel: Ao Entrar cura 3 o Líder e as unidades aliadas",
	)
	# Iruvael: varre 3 de dano ao entrar e cresce no fim do turno
	var g_clarion := _new_game()
	g_clarion.active = 0
	var foe := _put(g_clarion, 1, "estrondador_igneo")
	var foe_damage_before: int = foe.damage
	var clarion := _put(g_clarion, 0, "iruvael_o_setimo_clarim")
	check(
		g_clarion.find_unit(foe.uid) == null or g_clarion.find_unit(foe.uid).damage == foe_damage_before + 3,
		"Iruvael: Ao Entrar causa 3 de dano às unidades inimigas",
	)
	var atk_before: int = clarion.atk
	g_clarion.end_turn(0)
	g_clarion.flush_events()
	check(
		g_clarion.find_unit(clarion.uid).atk == atk_before + 1,
		"Iruvael: ganha +1 de Ataque no Fim do Turno (%d -> %d)" % [atk_before, g_clarion.find_unit(clarion.uid).atk],
	)


## Puts a fresh card on the TOP of p's deck (the top is the end of the array).
func _stack_on_deck(g: GameState, p: int, card_id: String) -> Card:
	var card := Card.new(g._uid(), card_id, p, "deck")
	g.players[p]["deck"].append(card)
	return card


func _test_summon_from() -> void:
	# Rafaela: cura do Líder de 4+ revela o deck até o primeiro Anjo/Celestial de custo <= 4
	var g := _new_game()
	g.active = 0
	g.players[0]["deck"].clear()
	_stack_on_deck(g, 0, "esqueleto_guerreiro")
	var angel := _stack_on_deck(g, 0, "eliel_vigia_da_aurora")
	_stack_on_deck(g, 0, "iruvael_o_setimo_clarim") # Anjo, mas custo 7: é pulado
	_stack_on_deck(g, 0, "esqueleto_guerreiro")
	_put(g, 0, "rafaela_o_clarao_da_cura")
	g.players[0]["leader_hp"] -= 8
	g._heal_leader(0, 3)
	g.check_state()
	check(g.phase != "search", "Rafaela: cura de só 3 não dispara (min_amount)")
	g._heal_leader(0, 4)
	g.check_state()
	check(g.phase == "search" and g.pending_search.get("summon_from", false), "Rafaela: cura de 4 abre a escolha de invocação")
	var offered: Array = g.pending_search["cards"]
	check(
		offered.size() == 1 and int(offered[0]["uid"]) == angel.uid,
		"Rafaela: só o Anjo de custo <= 4 é oferecido (o de custo 7 é pulado)",
	)
	var shown: Array = g.pending_search["looked_cards"].map(
		func(option: Dictionary):
			return String(option["card_id"]),
	)
	check(
		shown == ["esqueleto_guerreiro", "iruvael_o_setimo_clarim", "eliel_vigia_da_aurora"],
		"Rafaela: o dono vê todas as cartas reveladas, na ordem do topo (%s)" % str(shown),
	)
	check(StateView.snapshot(g, 1)["pending_search"]["looked_cards"].is_empty(), "Rafaela: o oponente não vê as cartas reveladas")
	g.choose_search(0, angel.uid)
	g.flush_events()
	check(g.phase != "search" and g.find_unit(angel.uid) != null, "Rafaela: o Anjo escolhido entra em campo de graça")
	var deck: Array = g.players[0]["deck"]
	check(
		deck.size() == 3 and deck.back().card_id == "esqueleto_guerreiro",
		"Rafaela: o que foi revelado e não invocado vai ao fundo; o resto do deck fica por cima",
	)
	var seen_at_bottom: Array = [deck[0].card_id, deck[1].card_id]
	seen_at_bottom.sort()
	check(seen_at_bottom == ["esqueleto_guerreiro", "iruvael_o_setimo_clarim"], "Rafaela: o fundo do deck recebeu as 2 cartas puladas")
	g._heal_leader(0, 4)
	g.check_state()
	check(g.phase != "search", "Rafaela: só 1x por turno")
	# recusar: nada é invocado e as reveladas também vão ao fundo
	var g_decline := _new_game()
	g_decline.active = 0
	g_decline.players[0]["deck"].clear()
	var spare := _stack_on_deck(g_decline, 0, "eliel_vigia_da_aurora")
	_put(g_decline, 0, "rafaela_o_clarao_da_cura")
	g_decline.players[0]["leader_hp"] -= 8
	g_decline._heal_leader(0, 4)
	g_decline.check_state()
	g_decline.choose_search(0, 0)
	g_decline.flush_events()
	check(g_decline.phase != "search" and g_decline.find_unit(spare.uid) == null, "summon_from: recusar (uid 0) não invoca nada")
	check(g_decline.players[0]["deck"].size() == 1, "summon_from: a carta recusada continua no deck (fundo)")
	# sem nenhuma elegível nada é mostrado, então o deck não muda de ordem
	var g_none := _new_game()
	g_none.active = 0
	g_none.players[0]["deck"].clear()
	var first_card := _stack_on_deck(g_none, 0, "esqueleto_guerreiro")
	var second_card := _stack_on_deck(g_none, 0, "iruvael_o_setimo_clarim")
	g_none._begin_summon_from(
		0,
		{ "source": "deck", "reveal_until": true, "tribe_any": ["anjo"], "max_cost": 5, "leftover": "bottom" },
		0,
	)
	check(
		g_none.phase != "search" and g_none.players[0]["deck"] == [first_card, second_card],
		"summon_from: sem elegível, nada é mostrado e o deck mantém a ordem",
	)
	# cemitério e mão, com filtro de custo; e o banimento no fim do turno
	var g_zones := _new_game()
	g_zones.active = 0
	var dead := Card.new(g_zones._uid(), "eliel_vigia_da_aurora", 0, "graveyard")
	g_zones.players[0]["graveyard"].append(dead)
	var too_big := Card.new(g_zones._uid(), "iruvael_o_setimo_clarim", 0, "graveyard")
	g_zones.players[0]["graveyard"].append(too_big)
	g_zones._begin_summon_from(0, { "source": "graveyard", "max_cost": 3, "banish_at_turn_end": true }, 0)
	check(
		g_zones.phase == "search" and g_zones.pending_search["cards"].size() == 1,
		"summon_from: do cemitério, o filtro de custo deixa 1 opção",
	)
	g_zones.choose_search(0, dead.uid)
	g_zones.flush_events()
	var revived: Card = null
	for unit: Card in g_zones.players[0]["board"]:
		if unit.card_id == "eliel_vigia_da_aurora":
			revived = unit
	check(revived != null and g_zones.players[0]["graveyard"].size() == 1, "summon_from: a unidade sai do cemitério e entra em campo")
	check(revived != null and revived.banish_at_turn_end, "summon_from: banish_at_turn_end marca a unidade")
	# top: N olha só as N cartas do topo
	var g_top := _new_game()
	g_top.active = 0
	g_top.players[0]["deck"].clear()
	_stack_on_deck(g_top, 0, "eliel_vigia_da_aurora") # fundo: fora da janela
	_stack_on_deck(g_top, 0, "esqueleto_guerreiro")
	_stack_on_deck(g_top, 0, "esqueleto_guerreiro")
	g_top._begin_summon_from(0, { "source": "deck", "top": 2, "tribe_any": ["anjo"] }, 0)
	check(g_top.phase != "search", "summon_from: top 2 não enxerga o Anjo que está a 3 cartas do topo")
	# pick random: entra sozinha, sem escolha
	var g_random := _new_game()
	g_random.active = 0
	g_random.players[0]["deck"].clear()
	var lucky := _stack_on_deck(g_random, 0, "eliel_vigia_da_aurora")
	g_random.summon_from_random(0, { "source": "deck", "reveal_until": true, "tribe_any": ["anjo"] }, 0)
	g_random.flush_events()
	check(g_random.phase != "search" and g_random.find_unit(lucky.uid) != null, "summon_from: pick random invoca sem abrir escolha")


func _test_summon_random() -> void:
	var toninho: Dictionary = CardDB.card("seu_toninho_carrocinha")
	var toninho_enter: Dictionary = toninho["effects"][0]
	check(
		toninho["atk"] == 4 and toninho["hp"] == 5 and int(toninho_enter["per_graveyard"]["per"]) == 2,
		"Seu Toninho Carrocinha: é 4/5 e invoca uma Fera por cada 2 no cemitério",
	)
	var temporary_ids := [
		"t_sr_epic_4",
		"t_sr_legendary_5",
		"t_sr_epic_3",
		"t_sr_epic_8",
		"t_sr_common_5",
		"t_sr_champion_5",
		"t_sr_token",
		"t_sr_transform",
		"t_sr_undraftable",
		"t_sr_leader_domain",
		"t_sr_source_count",
		"t_sr_source_all",
		"t_sr_source_leader",
		"t_sr_source_token_default",
		"t_sr_source_token_enabled",
		"t_sr_source_exclusions",
		"t_sr_source_rarity_reject",
		"t_sr_source_cost_reject",
		"t_sr_source_fixed_count",
		"t_sr_source_board_cap",
		"t_sr_beast",
		"t_sr_source_per_tribe",
		"t_sr_source_as_token",
		"scenario_summon_random_playtest",
	]
	_tunit("t_sr_epic_4", "epic", 4, "neutra")
	_tunit("t_sr_legendary_5", "legendary", 5, "furia")
	_tunit("t_sr_epic_3", "epic", 3, "neutra")
	_tunit("t_sr_epic_8", "epic", 8, "neutra")
	_tunit("t_sr_common_5", "common", 5, "neutra")
	_tunit("t_sr_champion_5", "champion", 5, "neutra")
	_tunit("t_sr_token", "epic", 4, "neutra", { "token": true })
	_tunit("t_sr_transform", "legendary", 5, "neutra", { "transform_only": true })
	_tunit("t_sr_undraftable", "legendary", 5, "neutra", { "undraftable": true })

	_tsummon_random(
		"t_sr_source_count",
		{
			"domain": "all",
			"rarity_any": ["epic", "legendary"],
			"min_cost": 4,
			"max_cost": 5,
			"per_graveyard_spell": true,
			"card_ids": [
				"t_sr_epic_4",
				"t_sr_legendary_5",
				"t_sr_epic_3",
				"t_sr_epic_8",
				"t_sr_common_5",
				"t_sr_champion_5",
				"t_sr_token",
				"t_sr_transform",
				"t_sr_undraftable",
			],
		},
	)
	var g := _new_game()
	g.players[0]["graveyard"].append(Card.new(g._uid(), "bola_de_fogo", 0, "graveyard"))
	g.players[0]["graveyard"].append(Card.new(g._uid(), "tsunami", 0, "graveyard"))
	g.players[0]["graveyard"].append(Card.new(g._uid(), "esqueleto_guerreiro", 0, "graveyard"))
	_put(g, 0, "t_sr_source_count")
	var summoned: Array = g.players[0]["board"].filter(
		func(c: Card):
			return c.card_id != "t_sr_source_count",
	)
	check(summoned.size() == 2, "summon_random: invoca uma unidade por Feitiço no cemitério, não por outras cartas")
	check(
		summoned.all(
			func(c: Card):
				return ["t_sr_epic_4", "t_sr_legendary_5"].has(c.card_id),
		),
		"summon_random: aplica raridade, custo, fichas e exclusões obrigatórias",
	)
	check(
		CardFilter.matches("t_sr_legendary_5", { "rarity_any": ["epic", "legendary"], "min_cost": 4, "max_cost": 5 }),
		"summon_random: rarity_any aceita uma das raridades e custos inclusivos",
	)
	check(
		not CardFilter.matches("t_sr_epic_3", { "rarity_any": ["epic", "legendary"], "min_cost": 4 }),
		"summon_random: min_cost elimina unidades abaixo do custo",
	)

	var domain_game := _new_game()
	var leader_domain := String(CardDB.leader(domain_game.players[0]["leader_id"])["essences"][0])
	_tunit("t_sr_leader_domain", "epic", 4, leader_domain)
	_tsummon_random("t_sr_source_all", { "card_ids": ["t_sr_epic_4"] })
	domain_game.players[0]["graveyard"].append(Card.new(domain_game._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(domain_game, 0, "t_sr_source_all")
	check(
		domain_game.players[0]["board"].size() == 2 and domain_game.players[0]["board"][1].card_id == "t_sr_epic_4",
		"summon_random: domain all inclui unidade Neutra",
	)

	_tsummon_random("t_sr_source_leader", { "domain": "leader", "card_ids": ["t_sr_epic_4", "t_sr_leader_domain"] })
	var leader_game := _new_game()
	leader_game.players[0]["graveyard"].append(Card.new(leader_game._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(leader_game, 0, "t_sr_source_leader")
	check(
		leader_game.players[0]["board"].size() == 2 and leader_game.players[0]["board"][1].card_id == "t_sr_leader_domain",
		"summon_random: domain leader aceita domínio do Líder e exclui Neutras",
	)

	_tsummon_random("t_sr_source_token_default", { "card_ids": ["t_sr_token"] })
	var token_default := _new_game()
	token_default.players[0]["graveyard"].append(Card.new(token_default._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(token_default, 0, "t_sr_source_token_default")
	check(token_default.players[0]["board"].size() == 1, "summon_random: Fichas não entram por padrão")

	_tsummon_random("t_sr_source_token_enabled", { "include_tokens": true, "card_ids": ["t_sr_token"] })
	var token_enabled := _new_game()
	token_enabled.players[0]["graveyard"].append(Card.new(token_enabled._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(token_enabled, 0, "t_sr_source_token_enabled")
	check(
		token_enabled.players[0]["board"].size() == 2 and token_enabled.players[0]["board"][1].card_id == "t_sr_token",
		"summon_random: include_tokens permite Fichas",
	)

	_tsummon_random("t_sr_source_exclusions", { "include_tokens": true, "card_ids": ["t_sr_transform", "t_sr_undraftable"] })
	var excluded := _new_game()
	excluded.players[0]["graveyard"].append(Card.new(excluded._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(excluded, 0, "t_sr_source_exclusions")
	check(
		excluded.players[0]["board"].size() == 1,
		"summon_random: transform_only e undraftable nunca entram, mesmo com include_tokens",
	)

	_tsummon_random("t_sr_source_rarity_reject", { "rarity_any": ["legendary"], "card_ids": ["t_sr_epic_4"] })
	var rarity_reject := _new_game()
	rarity_reject.players[0]["graveyard"].append(Card.new(rarity_reject._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(rarity_reject, 0, "t_sr_source_rarity_reject")
	check(rarity_reject.players[0]["board"].size() == 1, "summon_random: filtro de raridade rejeita raridade diferente")

	_tsummon_random("t_sr_source_cost_reject", { "min_cost": 4, "card_ids": ["t_sr_epic_3"] })
	var cost_reject := _new_game()
	cost_reject.players[0]["graveyard"].append(Card.new(cost_reject._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(cost_reject, 0, "t_sr_source_cost_reject")
	check(cost_reject.players[0]["board"].size() == 1, "summon_random: filtro de custo rejeita custo abaixo do mínimo")

	_tsummon_random("t_sr_source_fixed_count", { "count": 2, "card_ids": ["t_sr_epic_4"] })
	var fixed_count := _new_game()
	for _i in 3:
		fixed_count.players[0]["graveyard"].append(Card.new(fixed_count._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(fixed_count, 0, "t_sr_source_fixed_count")
	check(
		fixed_count.players[0]["board"].size() == 3,
		"summon_random: count define o número fixo quando per_graveyard_spell não é usado",
	)

	_tsummon_random("t_sr_source_board_cap", { "per_graveyard_spell": true, "card_ids": ["t_sr_epic_4"] })
	var full_board := _new_game()
	for _i in GameState.BOARD_LIMIT + 2:
		full_board.players[0]["graveyard"].append(Card.new(full_board._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(full_board, 0, "t_sr_source_board_cap")
	check(
		full_board.players[0]["board"].size() == GameState.BOARD_LIMIT,
		"summon_random: interrompe as invocações quando a mesa enche",
	)
	check(
		full_board.players[0]["board"].filter(
			func(c: Card):
				return c.card_id == "t_sr_epic_4",
		).size()
		== GameState.BOARD_LIMIT - 1,
		"summon_random: o campo cheio não ultrapassa o limite",
	)

	# per_graveyard: one unit for every `per` graveyard cards that pass the filter (rounded down)
	_tunit("t_sr_beast", "common", 1, "natureza", { "tribe": ["fera"] })
	_tsummon_random("t_sr_source_per_tribe", { "per_graveyard": { "tribe": "fera", "per": 2 }, "card_ids": ["t_sr_epic_4"] })
	var per_tribe_game := _new_game()
	for _i in 5:
		per_tribe_game.players[0]["graveyard"].append(Card.new(per_tribe_game._uid(), "t_sr_beast", 0, "graveyard"))
	for _i in 3:
		per_tribe_game.players[0]["graveyard"].append(Card.new(per_tribe_game._uid(), "bola_de_fogo", 0, "graveyard"))
	_put(per_tribe_game, 0, "t_sr_source_per_tribe")
	check(
		per_tribe_game.players[0]["board"].filter(
			func(c: Card):
				return c.card_id == "t_sr_epic_4",
		).size()
		== 2,
		"summon_random per_graveyard: 5 Feras (e 3 não-Feras) com per 2 invocam 2 unidades",
	)
	var per_tribe_none := _new_game()
	per_tribe_none.players[0]["graveyard"].append(Card.new(per_tribe_none._uid(), "t_sr_beast", 0, "graveyard"))
	_put(per_tribe_none, 0, "t_sr_source_per_tribe")
	check(per_tribe_none.players[0]["board"].size() == 1, "summon_random per_graveyard: 1 Fera com per 2 não invoca nada")
	check(per_tribe_game.players[1]["board"].is_empty(), "summon_random per_graveyard: o oponente não ganha unidades")

	# as_token: the summoned unit is a ficha (it vanishes instead of going to the graveyard)
	_tsummon_random("t_sr_source_as_token", { "as_token": true, "card_ids": ["t_sr_epic_4"] })
	var as_token_game := _new_game()
	_put(as_token_game, 0, "t_sr_source_as_token")
	var summoned_units: Array = as_token_game.players[0]["board"].filter(
		func(c: Card):
			return c.card_id == "t_sr_epic_4",
	)
	check(
		summoned_units.size() == 1 and summoned_units[0].data().get("token", false),
		"summon_random as_token: a unidade invocada é uma ficha",
	)
	check(
		not per_tribe_game.players[0]["board"].any(
			func(c: Card):
				return c.data().get("token", false),
		),
		"summon_random sem as_token: nenhuma ficha entra",
	)

	var scenario_script: GDScript = load("res://tests/scenarios/summon_random_playtest.gd")
	var scenario_game := GameState.new("agua", "fogo", 42)
	scenario_script.setup(scenario_game)
	var scenario_hand: Array = scenario_game.players[0]["hand"]
	check(
		scenario_game.players[0]["graveyard"].size() == 12
		and scenario_game.players[0]["graveyard"].all(
			func(c: Card):
				return CardDB.card(c.card_id).get("type", "") == "spell",
		),
		"summon_random_playtest: prepara 12 Feitiços no cemitério",
	)
	check(scenario_hand.size() == 1, "summon_random_playtest: deixa a carta de teste na mão")
	if scenario_hand.size() == 1:
		var playtest_card: Card = scenario_hand[0]
		var playable: bool = CardDB.card(playtest_card.card_id).get("rarity", "") == "common" and scenario_game.can_play(
				0,
				playtest_card.uid,
			)
		check(playable, "summon_random_playtest: carta Comum está pronta para ser jogada")

	for id in temporary_ids:
		CardDB.data()["cards"].erase(id)


func _test_devocao_healers() -> void:
	# Querubina: cura 1 o Líder e protege outra aliada com Escudo Mágico
	var g := _new_game()
	g.active = 0
	var friend := _put(g, 0, "esqueleto_guerreiro")
	g.players[0]["leader_hp"] -= 4
	var hp_before: int = g.players[0]["leader_hp"]
	_put(g, 0, "querubina_guarda_chuva")
	g.flush_events()
	check(g.players[0]["leader_hp"] == hp_before + 1, "Querubina: o Ao Entrar cura 1 o Líder")
	# Irmã Gaze-Limpa: cura 2 e purifica todas as unidades aliadas
	var g_nun := _new_game()
	g_nun.active = 0
	var poisoned := _put(g_nun, 0, "esqueleto_guerreiro")
	poisoned.damage = 2
	_put(g_nun, 0, "irma_gaze_limpa")
	check(g_nun.find_unit(poisoned.uid).damage == 0, "Irmã Gaze-Limpa: cura 2 de Vida das aliadas")
	# Água Benta: compra 1 e cura o Líder
	var g_water := _new_game()
	g_water.active = 0
	g_water.players[0]["leader_hp"] -= 4
	var water := Card.new(g_water._uid(), "agua_benta_de_garrafinha", 0, "hand")
	g_water.players[0]["hand"].append(water)
	g_water.players[0]["momentum"] = 10
	var hand_before: int = g_water.players[0]["hand"].size()
	g_water.play_card(0, water.uid, 0)
	g_water.flush_events()
	check(g_water.players[0]["hand"].size() == hand_before, "Água Benta: sai da mão (-1) e compra 1 (+1)")


## Escudo Mágico nerf (2026-11-06): granting it ahead of time and for good made protect-the-queen decks too strong.
## Querubina now grants plain Escudo; Ressonância and Neraqa grant Escudo Mágico only until the end of the turn.
func _test_magic_shield_grants_are_limited() -> void:
	var g := _new_game()
	g.active = 0
	_quiet(g)
	var friend := _put(g, 0, "esqueleto_guerreiro")
	g.players[0]["momentum"] = 10
	var querubina := _give(g, 0, "querubina_guarda_chuva")
	g.play_card(0, querubina)
	if g.phase == "enter_target":
		g.choose_enter_target(0, friend.uid)
	_resolve_stack(g)
	check(friend.shield and not friend.magic_shield, "Querubina: concede Escudo comum, não Escudo Mágico")

	var g_neraqa := _new_game()
	g_neraqa.active = 0
	_quiet(g_neraqa)
	var neraqa_friend := _put(g_neraqa, 0, "esqueleto_guerreiro")
	var attack_before: int = g_neraqa.atk_of(neraqa_friend)
	g_neraqa.players[0]["momentum"] = 10
	var neraqa := _give(g_neraqa, 0, "neraqa")
	g_neraqa.play_card(0, neraqa)
	if g_neraqa.phase == "enter_target":
		g_neraqa.choose_enter_target(0, neraqa_friend.uid)
	_resolve_stack(g_neraqa)
	check(
		neraqa_friend.magic_shield and g_neraqa.atk_of(neraqa_friend) == attack_before + 1,
		"Neraqa: a aliada recebe +1/+1 e Escudo Mágico",
	)
	_next_turn(g_neraqa)
	check(
		not neraqa_friend.magic_shield and g_neraqa.atk_of(neraqa_friend) == attack_before + 1,
		"Neraqa: o Escudo Mágico some no fim do turno e o +1/+1 fica",
	)

	var g_resonance := _new_game()
	g_resonance.active = 0
	_quiet(g_resonance)
	var resonance_friend := _put(g_resonance, 0, "esqueleto_guerreiro")
	g_resonance.players[0]["momentum"] = 10
	var resonance := _give(g_resonance, 0, "ressonancia")
	g_resonance.play_card(0, resonance, resonance_friend.uid)
	_resolve_stack(g_resonance)
	check(resonance_friend.magic_shield, "Ressonância: concede Escudo Mágico à aliada")
	_next_turn(g_resonance)
	check(not resonance_friend.magic_shield, "Ressonância: o Escudo Mágico some no fim do turno")


func _test_devocao_support() -> void:
	# Chamada dos Ausentes: só ressuscita Luz ou Anjo/Celestial/Divindade (a ressurreição fica presa ao arquétipo)
	var g := _new_game()
	g.active = 0
	var celestial := Card.new(g._uid(), "querubina_guarda_chuva", 0, "graveyard") # Luz + Celestial
	var plain_unit := Card.new(g._uid(), "esqueleto_guerreiro", 0, "graveyard") # nem Luz nem celestial
	g.players[0]["graveyard"].append(celestial)
	g.players[0]["graveyard"].append(plain_unit)
	var call := Card.new(g._uid(), "chamada_dos_ausentes", 0, "hand")
	g.players[0]["hand"].append(call)
	g.players[0]["momentum"] = 10
	g.play_card(0, call.uid, 0)
	g.flush_events()
	g.pass_priority(1)
	g.flush_events()
	check(
		g.phase == "search" and g.pending_search["cards"].size() == 1 and int(g.pending_search["cards"][0]["uid"]) == celestial.uid,
		"Chamada dos Ausentes: só a unidade de Luz/celestial é oferecida, a comum não",
	)
	g.choose_search(0, celestial.uid)
	g.flush_events()
	check(
		g.find_unit(celestial.uid) != null
		or g.players[0]["board"].any(
			func(unit: Card):
				return unit.card_id == "querubina_guarda_chuva",
		),
		"Chamada dos Ausentes: a unidade escolhida volta ao campo",
	)
	# um Anjo sem o elemento Luz também serve (tribe_any), e um Divindade
	check(
		CardFilter.matches("uriel", { "any_of": [{ "element": "luz" }, { "tribe_any": ["anjo", "celestial", "divindade"] }] }),
		"any_of: aceita quem passa em qualquer das alternativas",
	)
	check(
		not CardFilter.matches("esqueleto_guerreiro", { "any_of": [{ "element": "luz" }, { "tribe_any": ["anjo"] }] }),
		"any_of: recusa quem não passa em nenhuma",
	)
	# Relicário de Cabeceira: cura 2 o Líder e 2 cada unidade aliada no fim do turno do dono, não no do oponente
	var g_relic := _new_game()
	g_relic.active = 0
	g_relic.players[0]["relics"].append(Card.new(g_relic._uid(), "relicario_de_cabeceira", 0, "relics"))
	g_relic.players[0]["leader_hp"] -= 8
	_tcard("t_relic_body", 1, 5, [])
	var relic_ally := _put(g_relic, 0, "t_relic_body")
	relic_ally.damage = 3 # fica com 2 de 5: sobra espaço para ver a cura de 2
	var relic_ally_hp: int = relic_ally.hp_left()
	var leader_before: int = g_relic.players[0]["leader_hp"]
	g_relic.end_turn(0)
	g_relic.flush_events()
	check(
		g_relic.players[0]["leader_hp"] == leader_before + 2,
		"Relicário de Cabeceira: cura 2 o Líder no fim do turno do dono (%d -> %d)" % [leader_before, g_relic.players[0]["leader_hp"]],
	)
	check(
		relic_ally.hp_left() == relic_ally_hp + 2,
		"Relicário de Cabeceira: cada unidade aliada ferida recupera 2 de Vida (%d -> %d)" % [relic_ally_hp, relic_ally.hp_left()],
	)
	var leader_mid: int = g_relic.players[0]["leader_hp"]
	g_relic.end_turn(1)
	g_relic.flush_events()
	check(g_relic.players[0]["leader_hp"] == leader_mid, "Relicário de Cabeceira: não cura no fim do turno do oponente")
	# "De Qualquer Turno": dispara no turno do dono E no do oponente; o "Seu Turno" só no do dono
	_tcard(
		"t_any_turn",
		1,
		9,
		[
			{ "trigger": "on_any_turn_start", "action": "buff", "target": "self", "atk": 1 },
			{ "trigger": "on_any_turn_end", "action": "buff", "target": "self", "hp": 1 },
		],
	)
	_tcard("t_own_turn", 1, 9, [{ "trigger": "on_turn_start", "action": "buff", "target": "self", "atk": 1 }])
	var g_any := _new_game()
	g_any.active = 0
	var any_turn_unit := _put(g_any, 0, "t_any_turn")
	var own_turn_unit := _put(g_any, 0, "t_own_turn")
	g_any.end_turn(0) # fim do turno do dono (+1 Vida) e início do turno do oponente (+1 Ataque)
	g_any.flush_events()
	check(
		any_turn_unit.atk == 2 and any_turn_unit.hp == 10,
		"No Início/Fim de Qualquer Turno: dispara na passagem para o turno do oponente (%d/%d)" % [any_turn_unit.atk, any_turn_unit.hp],
	)
	check(own_turn_unit.atk == 1, "No Início do Seu Turno: não dispara no turno do oponente")
	g_any.end_turn(1) # fim do turno do oponente e início do turno do dono: os dois disparam de novo
	g_any.flush_events()
	check(
		any_turn_unit.atk == 3 and any_turn_unit.hp == 11,
		"No Início/Fim de Qualquer Turno: dispara também no turno do dono (%d/%d)" % [any_turn_unit.atk, any_turn_unit.hp],
	)
	check(own_turn_unit.atk == 2, "No Início do Seu Turno: dispara no turno do dono")
	# Sino de Aviso Prévio: um efeito inimigo que mira a unidade dá Escudo Mágico a ela ANTES de atingi-la,
	# e cada disparo gasta 1 de Durabilidade (2 no total)
	_tcard("t_bell_hit", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "enemy_unit", "amount": 1 }])
	_tcard("t_bell_body", 1, 5, [])
	_tcard("t_bell_area", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "all_enemy_units", "amount": 1 }])
	var g_bell := _new_game()
	_quiet(g_bell)
	g_bell.active = 1
	var bell := Card.new(g_bell._uid(), "sino_de_aviso_previo", 0, "relics")
	g_bell.players[0]["relics"].append(bell)
	var guarded := _put(g_bell, 0, "t_bell_body")
	var second_guarded := _put(g_bell, 0, "t_bell_body")
	g_bell._run_effect_dicts(1, CardDB.card("t_bell_area")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	g_bell.check_state()
	check(not guarded.magic_shield, "Sino: efeito em área não mira ninguém e não dá escudo")
	guarded.damage = 0 # the area effect did hit; start counting from clean units
	second_guarded.damage = 0
	g_bell._run_effect_dicts(1, CardDB.card("t_bell_hit")["effects"], "on_enter", guarded.uid, 0, SPELL_SOURCE)
	g_bell.check_state()
	# the shield arrives BEFORE the effect, so it absorbs the hit (and is spent doing it): no damage, no shield left
	check(guarded.damage == 0 and not guarded.magic_shield, "Sino: o Escudo Mágico chega antes do efeito inimigo e o absorve")
	check(bell.durability_left() == 1, "Sino: o disparo gastou 1 de Durabilidade")
	g_bell._run_effect_dicts(1, CardDB.card("t_bell_hit")["effects"], "on_enter", second_guarded.uid, 0, SPELL_SOURCE)
	g_bell.check_state()
	check(second_guarded.damage == 0 and g_bell.find_relic(bell.uid) == null, "Sino: o 2º disparo ainda protege e quebra o Sino")
	var third_guarded := _put(g_bell, 0, "t_bell_body")
	g_bell._run_effect_dicts(1, CardDB.card("t_bell_hit")["effects"], "on_enter", third_guarded.uid, 0, SPELL_SOURCE)
	g_bell.check_state()
	check(third_guarded.damage == 1, "Sino: quebrado, não protege mais")
	var g_twin := _new_game()
	_quiet(g_twin)
	g_twin.active = 1
	var twin_bell_a := Card.new(g_twin._uid(), "sino_de_aviso_previo", 0, "relics")
	var twin_bell_b := Card.new(g_twin._uid(), "sino_de_aviso_previo", 0, "relics")
	g_twin.players[0]["relics"].append(twin_bell_a)
	g_twin.players[0]["relics"].append(twin_bell_b)
	var twin_target := _put(g_twin, 0, "t_bell_body")
	g_twin._run_effect_dicts(1, CardDB.card("t_bell_hit")["effects"], "on_enter", twin_target.uid, 0, SPELL_SOURCE)
	g_twin.check_state()
	check(twin_target.damage == 0, "Sino: dois Sinos em campo ainda protegem a unidade mirada")
	check(
		twin_bell_a.durability_left() == 1 and twin_bell_b.durability_left() == 2,
		"Sino: com dois em campo, só o mais antigo toca e gasta Durabilidade",
	)
	var twin_second := _put(g_twin, 0, "t_bell_body")
	g_twin._run_effect_dicts(1, CardDB.card("t_bell_hit")["effects"], "on_enter", twin_second.uid, 0, SPELL_SOURCE)
	g_twin.check_state()
	check(
		twin_second.damage == 0 and g_twin.find_relic(twin_bell_a.uid) == null and twin_bell_b.durability_left() == 2,
		"Sino: o mais antigo quebra primeiro e o mais novo segue intacto",
	)
	var twin_third := _put(g_twin, 0, "t_bell_body")
	g_twin._run_effect_dicts(1, CardDB.card("t_bell_hit")["effects"], "on_enter", twin_third.uid, 0, SPELL_SOURCE)
	g_twin.check_state()
	check(
		twin_third.damage == 0 and twin_bell_b.durability_left() == 1,
		"Sino: o mais novo assume a proteção depois que o antigo quebra",
	)
	var g_own := _new_game()
	_quiet(g_own)
	g_own.active = 0
	g_own.players[0]["relics"].append(Card.new(g_own._uid(), "sino_de_aviso_previo", 0, "relics"))
	var own_target := _put(g_own, 0, "t_bell_body")
	g_own._run_effect_dicts(
		0,
		[{ "trigger": "on_enter", "action": "buff", "target": "ally_unit", "atk": 1 }],
		"on_enter",
		own_target.uid,
		0,
		SPELL_SOURCE,
	)
	g_own.check_state()
	check(not own_target.magic_shield, "Sino: efeito do próprio dono não conta como ser mirado")


## Arquivista da Cripta Baixa (look_bottom), Chá de Boldo, Iconoclastia, Joio e Trigo e Leva-Frascos Apressado (durability_left).
func _test_devocao_new_batch() -> void:
	# Arquivista: olha 2 cartas aleatórias entre as 5 do fundo; a escolhida vai à mão, as outras ficam onde estavam
	var g := _new_game()
	g.active = 0
	g.players[0]["deck"].clear()
	for i in 7:
		_stack_on_deck(g, 0, "esqueleto_guerreiro")
	var bottom_uids: Array = g.players[0]["deck"].slice(0, 5).map(
		func(card: Card):
			return card.uid,
	)
	var deck_before: Array = g.players[0]["deck"].map(
		func(card: Card):
			return card.uid,
	)
	g._run_effect_dicts(0, CardDB.card("arquivista_da_cripta_baixa")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	check(g.phase == "search" and g.pending_search.get("from_bottom", false), "Arquivista: abre a escolha do fundo do deck")
	var offered: Array = g.pending_search["cards"]
	check(
		offered.size() == 2
		and offered.all(
			func(option: Dictionary):
				return bottom_uids.has(int(option["uid"])),
		),
		"Arquivista: mostra 2 cartas, só das 5 do fundo",
	)
	check(
		StateView.snapshot(g, 1)["pending_search"]["cards"].all(
			func(option: Dictionary):
				return option["card_id"] == "",
		),
		"Arquivista: o oponente não vê as cartas olhadas",
	)
	var hand_size: int = g.players[0]["hand"].size()
	var taken_uid := int(offered[0]["uid"])
	var picked: Array = g.choose_search(0, taken_uid)
	check(
		g.phase != "search" and g.players[0]["hand"].size() == hand_size + 1 and g.players[0]["hand"][-1].uid == taken_uid,
		"Arquivista: a escolhida vai para a mão",
	)
	check(
		_has_event(picked, "search_take") and not _has_event(picked, "search_shuffle"),
		"Arquivista: a escolhida é revelada e o deck não é embaralhado",
	)
	var deck_after: Array = g.players[0]["deck"].map(
		func(card: Card):
			return card.uid,
	)
	deck_before.erase(taken_uid)
	check(deck_after == deck_before, "Arquivista: as demais cartas ficam nas mesmas posições do deck")
	# com 3 cartas no deck mostra só 2, e a escolha é obrigatória
	var g_decline := _new_game()
	g_decline.active = 0
	g_decline.players[0]["deck"].clear()
	for i in 3:
		_stack_on_deck(g_decline, 0, "esqueleto_guerreiro")
	var untouched: Array = g_decline.players[0]["deck"].map(
		func(card: Card):
			return card.uid,
	)
	g_decline._run_effect_dicts(0, CardDB.card("arquivista_da_cripta_baixa")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	check(g_decline.pending_search["cards"].size() == 2, "Arquivista: com 3 cartas no deck, mostra 2")
	g_decline.choose_search(0, 0)
	check(
		g_decline.choose_search(0, 0).is_empty() and g_decline.phase == "search",
		"Arquivista: a escolha é obrigatória (como o Serpente), recusar não é aceito",
	)
	check(
		g_decline.players[0]["deck"].map(
			func(card: Card):
				return card.uid,
		)
		== untouched,
		"Arquivista: o deck não muda enquanto não há escolha",
	)
	# deck vazio: nada a olhar
	var g_empty := _new_game()
	g_empty.active = 0
	g_empty.players[0]["deck"].clear()
	g_empty._run_effect_dicts(0, CardDB.card("arquivista_da_cripta_baixa")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	check(g_empty.phase != "search", "Arquivista: deck vazio não abre escolha")

	# Ur'Khenaathem (Rebobinar): escolhe uma unidade ou feitiço do cemitério e leva à mão; só essas opções; pode recusar
	var g_rewind := _new_game()
	g_rewind.active = 0
	var rewind_unit := Card.new(g_rewind._uid(), "esqueleto_guerreiro", 0, "graveyard")
	var rewind_spell := Card.new(g_rewind._uid(), "joio_e_trigo", 0, "graveyard")
	var rewind_artifact := Card.new(g_rewind._uid(), "sino_de_aviso_previo", 0, "graveyard")
	g_rewind.players[0]["graveyard"].append_array([rewind_unit, rewind_spell, rewind_artifact])
	g_rewind._run_effect_dicts(0, CardDB.card("ur_khenaathem")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	check(
		g_rewind.phase == "search" and g_rewind.pending_search["cards"].size() == 2,
		"Rebobinar: só unidade e feitiço do cemitério são opções (artefato não)",
	)
	g_rewind.choose_search(0, rewind_spell.uid)
	check(
		g_rewind.phase != "search" and g_rewind.players[0]["hand"].has(rewind_spell)
		and not g_rewind.players[0]["graveyard"].has(rewind_spell),
		"Rebobinar: a carta escolhida sai do cemitério e vai para a mão",
	)
	check(g_rewind.players[0]["graveyard"].size() == 2, "Rebobinar: as outras continuam no cemitério")
	# recusar (uid 0) não pega nada
	var g_rewind_skip := _new_game()
	g_rewind_skip.active = 0
	var skipped := Card.new(g_rewind_skip._uid(), "esqueleto_guerreiro", 0, "graveyard")
	g_rewind_skip.players[0]["graveyard"].append(skipped)
	var hand_before: int = g_rewind_skip.players[0]["hand"].size()
	g_rewind_skip._run_effect_dicts(0, CardDB.card("ur_khenaathem")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	g_rewind_skip.choose_search(0, 0)
	check(
		g_rewind_skip.phase != "search" and g_rewind_skip.players[0]["hand"].size() == hand_before
		and g_rewind_skip.players[0]["graveyard"].has(skipped),
		"Rebobinar: recusar (uid 0) não leva nada à mão",
	)
	# cemitério sem unidade nem feitiço: nada abre
	var g_rewind_empty := _new_game()
	g_rewind_empty.active = 0
	g_rewind_empty._run_effect_dicts(0, CardDB.card("ur_khenaathem")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	check(g_rewind_empty.phase != "search", "Rebobinar: cemitério vazio não abre escolha")
	# cost_increase: a cópia que volta custa mais
	var g_rewind_cost := _new_game()
	g_rewind_cost.active = 0
	var pricey := Card.new(g_rewind_cost._uid(), "esqueleto_guerreiro", 0, "graveyard")
	g_rewind_cost.players[0]["graveyard"].append(pricey)
	g_rewind_cost._begin_grave_to_hand(0, { "cost_increase": 2 }, 0)
	g_rewind_cost.choose_search(0, pricey.uid)
	check(pricey.cost_mod == 2, "Rebobinar: cost_increase soma ao custo da carta que volta")

	# Bob Veyr, Ao Morrer: olha a mão do oponente, manda 1 carta ao fundo do deck dele; unidade custa descartar 2
	var bob_on_death := false
	for bob_effect in CardDB.card("bob_veyr")["effects"]:
		bob_on_death = (
			bob_on_death or (bob_effect.get("trigger", "") == "on_death" and bob_effect.get("action", "") == "enemy_hand_bottom")
		)
	check(bob_on_death, "Bob Veyr: tem o efeito Ao Morrer de mandar carta da mão do oponente ao fundo")
	for bob_case in ["unit", "spell", "decline"]:
		var g_bob := _new_game()
		g_bob.active = 0
		var foe_card_id := "esqueleto_guerreiro" if bob_case == "unit" else "bola_de_fogo"
		var foe_card := Card.new(g_bob._uid(), foe_card_id, 1, "hand")
		g_bob.players[1]["hand"] = [foe_card]
		var mine_hand_before: int = g_bob.players[0]["hand"].size()
		var foe_deck_before: int = g_bob.players[1]["deck"].size()
		g_bob._begin_enemy_hand_bottom(0, 2, 0)
		check(
			g_bob.phase == "search" and g_bob.decider() == 0 and g_bob.pending_search["cards"].size() == 1,
			"Bob (%s): quem escolhe é o dono do Bob e vê a mão do oponente" % bob_case,
		)
		g_bob.choose_search(0, 0 if bob_case == "decline" else foe_card.uid)
		if bob_case == "decline":
			check(
				g_bob.phase != "search" and g_bob.players[1]["hand"].size() == 1
				and g_bob.players[0]["hand"].size() == mine_hand_before,
				"Bob: recusar não move nem custa nada",
			)
			continue
		check(
			g_bob.players[1]["hand"].is_empty() and g_bob.players[1]["deck"].size() == foe_deck_before + 1
			and g_bob.players[1]["deck"][0] == foe_card,
			"Bob (%s): a carta vai para o fundo do deck do oponente" % bob_case,
		)
		if bob_case == "spell":
			check(
				g_bob.phase != "search" and g_bob.players[0]["hand"].size() == mine_hand_before,
				"Bob: carta que não é unidade não custa nada",
			)
		else:
			check(
				g_bob.phase == "search" and g_bob.pending_search.get("discard_hand", false)
				and int(g_bob.pending_search["discards_left"]) == 2,
				"Bob: unidade pede 2 descartes",
			)
			g_bob.choose_search(0, int(g_bob.pending_search["cards"][0]["uid"]))
			check(g_bob.phase == "search" and int(g_bob.pending_search["discards_left"]) == 1, "Bob: depois do 1º descarte falta 1")
			g_bob.choose_search(0, int(g_bob.pending_search["cards"][0]["uid"]))
			check(
				g_bob.phase != "search" and g_bob.players[0]["hand"].size() == mine_hand_before - 2,
				"Bob: descartou 2 e a escolha fecha",
			)
	var g_bob_empty := _new_game()
	g_bob_empty.active = 0
	g_bob_empty.players[1]["hand"] = []
	g_bob_empty._begin_enemy_hand_bottom(0, 2, 0)
	check(g_bob_empty.phase != "search", "Bob: oponente sem cartas na mão não abre escolha")

	# Gablúrio: Ao Entrar compra 2; quando o Líder recupera Vida compra 1, mas só 1x por turno
	var g_vicar := _new_game()
	g_vicar.active = 0
	g_vicar.players[0]["leader_hp"] = 10
	_tcard("t_vicar_victim", 1, 9, [])
	var vicar_victim := _put(g_vicar, 1, "t_vicar_victim")
	var vicar_victim_hp: int = vicar_victim.hp_left()
	var vicar_hand_before: int = g_vicar.players[0]["hand"].size()
	# o Ao Entrar roda aqui dentro; Gablúrio já está em campo, então a cura que ele causa aciona o próprio Condicional
	var vicar := _put(g_vicar, 0, "gabluro_dragao_vigario")
	g_vicar.check_state()
	check(g_vicar.players[0]["leader_hp"] == 14, "Gablúrio: Ao Entrar cura 4 o Líder (10 -> %d)" % g_vicar.players[0]["leader_hp"])
	# 2 cartas do Ao Entrar + 1 da cura do Líder que o próprio Ao Entrar provocou
	check(
		g_vicar.players[0]["hand"].size() == vicar_hand_before + 3,
		"Gablúrio: Ao Entrar compra 2 e a cura que ele mesmo causa compra mais 1",
	)
	check(
		vicar_victim.hp_left() == vicar_victim_hp - 3 or g_vicar.find_unit(vicar_victim.uid) == null,
		"Gablúrio: a cura do Líder também causa 3 de dano a uma unidade inimiga",
	)
	g_vicar._heal_leader(0, 1)
	g_vicar.check_state()
	check(g_vicar.players[0]["hand"].size() == vicar_hand_before + 3, "Gablúrio: a compra da cura é 1x por turno")

	# Ur'Khenaathem: the extra turn needs him to have lived through a full round; it repeats every round but never twice in a row
	var g_time := _new_game()
	g_time.active = 0
	var time_lord := _put(g_time, 0, "ur_khenaathem")
	g_time.end_turn(0)
	check(g_time.active == 1, "Ur'Khenaathem: no turno em que entra não há turno extra")
	g_time.end_turn(1) # player 0 starts a turn with him alive: the extra turn is promised
	check(
		g_time.active == 0 and g_time.players[0]["extra_turn_pending"],
		"Ur'Khenaathem: sobreviveu a uma volta, promete o turno extra",
	)
	var hand_before_extra: int = g_time.players[0]["hand"].size()
	var turn_before_extra: int = g_time.turn
	g_time.end_turn(0)
	check(g_time.active == 0 and g_time.turn == turn_before_extra + 1, "Ur'Khenaathem: o dono joga de novo em vez do oponente")
	check(g_time.players[0]["hand"].size() == hand_before_extra + 1, "Ur'Khenaathem: o turno extra compra carta como um turno normal")
	check(g_time.players[0]["momentum"] == g_time.players[0]["max_momentum"], "Ur'Khenaathem: o Momentum renova no turno extra")
	check(not g_time.players[0]["extra_turn_pending"], "Ur'Khenaathem: o turno extra não promete outro em seguida")
	g_time.end_turn(0)
	check(g_time.active == 1, "Ur'Khenaathem: depois do turno extra o oponente joga")
	g_time.end_turn(1)
	check(
		g_time.active == 0 and g_time.players[0]["extra_turn_pending"],
		"Ur'Khenaathem: sem limite por partida, o turno normal seguinte promete outro",
	)
	g_time.end_turn(0)
	check(g_time.active == 0, "Ur'Khenaathem: segundo turno extra da partida")
	check(time_lord.magic_shield, "Ur'Khenaathem: entra com Escudo Mágico")
	var g_dead := _new_game()
	g_dead.active = 0
	var dying_lord := _put(g_dead, 0, "ur_khenaathem")
	g_dead.end_turn(0)
	g_dead.banish_unit(dying_lord)
	g_dead.end_turn(1)
	g_dead.end_turn(0)
	check(g_dead.active == 1, "Ur'Khenaathem: se morrer antes de voltar o turno, não há turno extra")

	# Chá de Boldo da Vovó: purifica e dá +0/+2
	var g_tea := _new_game()
	g_tea.active = 0
	g_tea.players[0]["momentum"] = 10
	var sick := _put(g_tea, 0, "esqueleto_guerreiro")
	sick.dot_markers = { "veneno": 2, "queimadura": 1 }
	var health_before := sick.hp
	_cast_and_resolve(g_tea, 0, "cha_de_boldo_da_vovo", sick.uid)
	var healthy: Card = g_tea.find_unit(sick.uid)
	check(healthy != null and healthy.hp == health_before + 2, "Chá de Boldo: +2 de Vida permanente")
	check(healthy != null and healthy.dot_markers.is_empty(), "Chá de Boldo: remove Veneno e Queimadura")

	# Iconoclastia: destrói um artefato inimigo e compra 1
	var g_icon := _new_game()
	g_icon.active = 0
	g_icon.players[0]["momentum"] = 10
	g_icon.players[1]["relics"].append(Card.new(g_icon._uid(), "sino_de_aviso_previo", 1, "relics"))
	var icon_hand: int = g_icon.players[0]["hand"].size()
	var target_relic: Card = g_icon.players[1]["relics"][0]
	_cast_and_resolve(g_icon, 0, "iconoclastia", target_relic.uid)
	check(g_icon.players[1]["relics"].is_empty(), "Iconoclastia: o artefato inimigo é destruído")
	check(g_icon.players[0]["hand"].size() == icon_hand + 1, "Iconoclastia: compra 1 carta (a própria foi jogada, então +1 líquido)")

	# Unidade-artefato (Relojoeiro Pino-14): a remoção de artefato pode escolhê-la e ela morre como unidade;
	# já a Grã-Montadora Nina (artefato solto aliado) não a enxerga como alvo
	var g_unit_artifact := _new_game()
	g_unit_artifact.active = 0
	g_unit_artifact.players[0]["momentum"] = 10
	var enemy_clockmaker := _put(g_unit_artifact, 1, "relojoeiro_pino_14")
	var ally_clockmaker := _put(g_unit_artifact, 0, "relojoeiro_pino_14")
	check(
		g_unit_artifact.valid_targets(0, "enemy_artifact", 0).has(enemy_clockmaker.uid),
		"Unidade-artefato inimiga é alvo válido de 'enemy_artifact'",
	)
	check(
		not g_unit_artifact.valid_targets(0, "ally_artifact", 0).has(ally_clockmaker.uid),
		"Unidade-artefato aliada NÃO é alvo da Montadora ('ally_artifact')",
	)
	_cast_and_resolve(g_unit_artifact, 0, "iconoclastia", enemy_clockmaker.uid)
	check(g_unit_artifact.find_unit(enemy_clockmaker.uid) == null, "Iconoclastia destrói o Relojoeiro inimigo (morre como unidade)")
	check(g_unit_artifact.players[1]["graveyard"].size() == 1, "O Relojoeiro destruído vai para o cemitério do dono")

	# Joio e Trigo: 3 de dano nas inimigas, 3 de cura nas aliadas
	var g_toll := _new_game()
	g_toll.active = 0
	g_toll.players[0]["momentum"] = 10
	_tcard("t_toll_body", 1, 6, [])
	var ally_hurt := _put(g_toll, 0, "t_toll_body")
	ally_hurt.damage = 4
	var foe_body := _put(g_toll, 1, "t_toll_body")
	_cast_and_resolve(g_toll, 0, "joio_e_trigo")
	check(g_toll.find_unit(ally_hurt.uid).damage == 1, "Joio e Trigo: unidade aliada recupera 3 de Vida")
	check(g_toll.find_unit(foe_body.uid).damage == 3, "Joio e Trigo: unidade inimiga leva 3 de dano")

	# put_artifact com durability_left + Leva-Frascos: duas Ampolas com 1 de Durabilidade cada
	var g_vials := _new_game()
	g_vials.active = 0
	var runner := _put(g_vials, 0, "leva_frascos_apressado")
	g_vials.deal_damage(runner.uid, 99, null)
	g_vials.check_state()
	var vials: Array = g_vials.players[0]["relics"].filter(
		func(relic: Card):
			return relic.card_id == "ampola_curativa",
	)
	check(vials.size() == 2, "Leva-Frascos: ao morrer, duas Ampolas Curativas entram no campo (%d)" % vials.size())
	check(
		vials.all(
			func(vial: Card):
				return vial.durability_left() == 1,
		),
		"Leva-Frascos: cada Ampola entra com apenas 1 de Durabilidade",
	)
	# sem espaço livre só a primeira cabe
	var g_full := _new_game()
	g_full.active = 0
	_tcard("t_full_body", 1, 1, [])
	for i in GameState.BOARD_LIMIT - 1:
		_put(g_full, 0, "t_full_body")
	var runner_full := _put(g_full, 0, "leva_frascos_apressado")
	g_full.deal_damage(runner_full.uid, 99, null)
	g_full.check_state()
	var vials_full: Array = g_full.players[0]["relics"].filter(
		func(relic: Card):
			return relic.card_id == "ampola_curativa",
	)
	check(
		vials_full.size() == 1,
		"Leva-Frascos: com só 1 espaço livre entra 1 Ampola e a outra simplesmente não entra (%d)" % vials_full.size(),
	)


func _test_sagrada_board_control() -> void:
	# Seymour causes one damage on each qualifying trigger and once at the start of its owner's turn.
	var g := _new_game()
	var foe := _put(g, 1, "estrondador_igneo")
	_put(g, 0, "seymour")
	g.players[0]["leader_hp"] -= 6
	g._heal_leader(0, 2)
	g.check_state()
	check(g.find_unit(foe.uid).damage == 1, "Seymour reage à cura do Líder: 1 de dano (sobrou %d)" % g.find_unit(foe.uid).damage)
	var ally := _put(g, 0, "esqueleto_guerreiro")
	ally.damage = 1
	var light := Card.new(g._uid(), "luz_transbordante", 0, "hand")
	g.players[0]["hand"].append(light)
	g.players[0]["momentum"] = 10
	g.play_card(0, light.uid, ally.uid)
	g.check_state()
	# Luz Transbordante is a Devotion spell and heals an ally; the 2x cap allows one further trigger.
	check(g.find_unit(foe.uid) != null and g.find_unit(foe.uid).damage == 2, "Seymour causa mais 1 ao reagir à cura/feitiço (total 2)")
	var g_start := _new_game()
	var start_foe := _put(g_start, 1, "estrondador_igneo")
	var seymour_start := _put(g_start, 0, "seymour")
	g_start.active = 0
	g_start.bus().emit(_turn_start_event(g_start, seymour_start))
	g_start.check_state()
	check(g_start.find_unit(start_foe.uid).damage == 1, "Seymour causa 1 de dano no início do turno")
	# as condicionais ativam no máximo 2x por turno: a 3ª não faz nada
	var g_cap := _new_game()
	var cap_foe := _put(g_cap, 1, "anciao_do_primeiro_bosque")
	var seymour_cap := _put(g_cap, 0, "seymour")
	g_cap.active = 0
	g_cap.players[0]["leader_hp"] -= 6
	g_cap.bus().emit(_turn_start_event(g_cap, seymour_cap))
	g_cap._heal_leader(0, 1)
	g_cap._heal_leader(0, 1)
	g_cap.check_state()
	check(
		g_cap.find_unit(cap_foe.uid).damage == 3,
		"Seymour: o gatilho de turno e 2 curas causam 3 de dano (deu %d)" % g_cap.find_unit(cap_foe.uid).damage,
	)
	g_cap._heal_leader(0, 1)
	g_cap.check_state()
	check(g_cap.find_unit(cap_foe.uid).damage == 3, "Seymour: a 3ª condicional no mesmo turno não causa dano")
	# no turno seguinte do dono o contador volta a zero
	g_cap.turn += 2
	g_cap._heal_leader(0, 1)
	g_cap.check_state()
	check(g_cap.find_unit(cap_foe.uid).damage == 4, "Seymour: em outro turno ele volta a ativar")
	# só age no turno do dono: cura durante o turno do oponente não faz nada
	var g_theirs := _new_game()
	var theirs_foe := _put(g_theirs, 1, "estrondador_igneo")
	_put(g_theirs, 0, "seymour")
	g_theirs.active = 1
	g_theirs.players[0]["leader_hp"] -= 3
	g_theirs._heal_leader(0, 1)
	g_theirs.check_state()
	check(g_theirs.find_unit(theirs_foe.uid).damage == 0, "Seymour não reage a cura no turno do oponente")
	# sem unidade inimiga, não acontece nada
	var g_empty := _new_game()
	_put(g_empty, 0, "seymour")
	g_empty._heal_leader(0, 1)
	g_empty.check_state()
	var g_small := _new_game()
	var small_foe := _put(g_small, 1, "salamandra")
	var small_foe_two := _put(g_small, 1, "salamandra")
	_put(g_small, 0, "seymour")
	g_small.players[0]["leader_hp"] -= 3
	g_small._heal_leader(0, 1)
	g_small.check_state()
	check(
		g_small.find_unit(small_foe.uid) == null or g_small.find_unit(small_foe_two.uid) == null,
		"Seymour: a cura mata ao menos uma salamandra de 1 de Vida",
	)
	# Lucien: 2 de dano a até 2 unidades inimigas diferentes ao entrar
	_tcard("t_lucien_target", 0, 10, [])
	var g2 := _new_game()
	var lucien_targets: Array = []
	for i in 5:
		lucien_targets.append(_put(g2, 1, "t_lucien_target"))
	_put(g2, 0, "lucien")
	g2.check_state()
	var damaged_by_lucien: Array = lucien_targets.filter(
		func(unit: Card):
			return unit.damage > 0,
	)
	check(
		damaged_by_lucien.size() == 2
		and damaged_by_lucien.all(
			func(unit: Card):
				return unit.damage == 2,
		),
		"Lucien causa 2 de dano a 2 unidades diferentes, sem distribuir os pontos (%d alvos)" % damaged_by_lucien.size(),
	)
	_put(g2, 0, "uriel")
	g2.check_state()
	check(
		lucien_targets.filter(
			func(unit: Card):
				return unit.damage > 0,
		).size()
		== 2,
		"Uriel não causa dano ao entrar",
	)
	var uriel_data: Dictionary = CardDB.card("uriel")
	check(
		int(uriel_data["atk"]) == 5 and int(uriel_data["hp"]) == 4 and not uriel_data["keywords"].has("roubo_de_vida"),
		"Uriel é 5/4 e não tem Roubo de Vida inato",
	)
	var uriel_game := _new_game()
	_quiet(uriel_game)
	uriel_game.players[0]["leader_hp"] = 10
	var uriel := _put(uriel_game, 0, "uriel")
	check(uriel_game.players[0]["leader_hp"] == 10, "Uriel não tem Ao Entrar")
	_hit(uriel_game, uriel)
	uriel_game.flush_events()
	check(
		uriel_game.players[0]["leader_hp"] == 14,
		"Uriel cura 4 do Líder ao atacar, sem Roubo de Vida adicional (%d)" % uriel_game.players[0]["leader_hp"],
	)
	# Nerithia: Ímpeto, e o Ao Desafiar dá sempre ao menos +2 de Ataque
	var g3 := _new_game()
	var nerithia := _put(g3, 0, "nerithia")
	check(g3.has_kw(nerithia, "impeto") and not g3.has_kw(nerithia, "provocacao"), "Nerithia tem Ímpeto e não tem Provocação")
	var challenge_buff := BuffEffect.new()
	challenge_buff.setup({ "action": "buff", "target": "self", "copy_atk": "highest_ally", "copy_atk_min_gain": 2, "temp": true })
	challenge_buff.apply(EffectContext.new(g3, 0), nerithia.uid)
	check(
		g3.atk_of(nerithia) == 4,
		"Nerithia ganha ao menos +2 de Ataque ao Desafiar, mesmo sem aliada mais forte (Ataque %d)" % g3.atk_of(nerithia),
	)
	# Nerithia: Única, a taxa de retorno cabe 4 jogadas no teto de Momentum, e o golpe cura metade do Ataque (arredondada para cima)
	var nerithia_data: Dictionary = CardDB.card("nerithia")
	check(int(nerithia_data.get("max_copies", 0)) == 1, "Nerithia é Única (max_copies 1)")
	var return_tax := 0
	for effect_data in nerithia_data["effects"]:
		if effect_data["trigger"] == "on_death":
			return_tax = int(effect_data["cost_increase"])
	check(
		int(nerithia_data["cost"]) + 3 * return_tax <= GameState.MOMENTUM_CAP,
		"Nerithia: jogada 4 (3 mortes depois) ainda cabe no teto de Momentum (taxa %d)" % return_tax,
	)
	var nerithia_heal_game := _new_game()
	_quiet(nerithia_heal_game)
	nerithia_heal_game.players[0]["leader_hp"] = 10
	var nerithia_healer := _put(nerithia_heal_game, 0, "nerithia")
	nerithia_healer.atk = 3
	_hit(nerithia_heal_game, nerithia_healer)
	nerithia_heal_game.flush_events()
	check(
		nerithia_heal_game.players[0]["leader_hp"] == 12,
		"Nerithia com 3 de Ataque cura 2 do Líder ao causar dano de combate (%d)" % nerithia_heal_game.players[0]["leader_hp"],
	)


func _turn_start_event(g: GameState, unit: Card) -> GameEvent:
	return GameEvent.new("on_turn_start", unit.owner, unit)


func _test_sacrifice_damage() -> void:
	var g := _new_game()
	var jeff := _put(g, 0, "jeff")
	g.add_lasting_growth(0, "jeff", 4, 4)
	var atk: int = g.atk_of(jeff)
	check(atk == 6, "jeff com +4/+4 de crescimento tem 6 de ataque")
	var foe := _put(g, 1, "serpente_marinha")
	var ally := _put(g, 0, "esqueleto_guerreiro")
	var spell := Card.new(g._uid(), "mordida_de_defunto", 0, "hand")
	g.players[0]["hand"].append(spell)
	g.players[0]["momentum"] = 10
	# the target of the damage can't be the sacrificed unit
	check(g.play_card(0, spell.uid, jeff.uid, jeff.uid).is_empty(), "não pode causar dano na própria unidade sacrificada")
	var lf: int = g.players[1]["leader_hp"]
	g.play_card(0, spell.uid, jeff.uid, GameState.LEADER_UID[1])
	g.pass_priority(1)
	g.flush_events()
	check(g.find_unit(jeff.uid) == null, "unidade foi sacrificada")
	check(g.players[1]["leader_hp"] == lf - atk, "dano no Líder = ataque total do sacrificado (%d)" % atk)
	# works against a unit, and against an ally
	var s2 := Card.new(g._uid(), "mordida_de_defunto", 0, "hand")
	g.players[0]["hand"].append(s2)
	g.play_card(0, s2.uid, ally.uid, foe.uid)
	g.pass_priority(1)
	g.flush_events()
	check(g.find_unit(ally.uid) == null and g.find_unit(foe.uid).damage == 1, "dano também acerta unidade (ataque 1 do esqueleto)")


## The four epic unrestricted removals added so every domain has an answer: Expurgo Sagrado (Devoção), Desabamento Oportuno
## (Montanha), Capina Seletiva (Natureza) and Pacto de Mortalha (Trevas).
## Kazeminus: Ao Entrar sends every OTHER unit that costs 4 or less (both sides) back to the hand and untaps 1 Reservoir
## card per allied unit returned; his Ao Ativar (exhaust) bounces an enemy unit.
func _test_kazeminus() -> void:
	_tcard("t_k_cheap", 2, 2, [])
	_tcard("t_k_big", 2, 2, [])
	CardDB.data()["cards"]["t_k_big"]["cost"] = 6
	var g := _new_game()
	_quiet(g)
	var ally_cheap := _put(g, 0, "t_k_cheap")
	var ally_big := _put(g, 0, "t_k_big")
	var enemy_cheap := _put(g, 1, "t_k_cheap")
	var enemy_big := _put(g, 1, "t_k_big")
	var kazeminus := _put(g, 0, "kazeminus")
	check(
		g.find_unit(ally_cheap.uid) == null and _zone_has(g, 0, "hand", "t_k_cheap"),
		"Kazeminus: devolve a unidade aliada de custo 4 ou menos",
	)
	check(
		g.find_unit(enemy_cheap.uid) == null and _zone_has(g, 1, "hand", "t_k_cheap"),
		"Kazeminus: devolve a unidade inimiga de custo 4 ou menos",
	)
	check(
		g.find_unit(ally_big.uid) != null and g.find_unit(enemy_big.uid) != null,
		"Kazeminus: unidades de custo 5 ou mais ficam em campo",
	)
	check(g.find_unit(kazeminus.uid) != null, "Kazeminus: não devolve a si mesmo")

	# Ao Entrar untaps 1 Reservoir card per allied unit returned (enemy units do not count)
	var untap_game := _new_game()
	_quiet(untap_game)
	_fill_reservoir(untap_game, 0, 5)
	for reservoir_card: Card in untap_game.players[0]["reservoir"]:
		reservoir_card.exhausted = true
	untap_game._sync_reservoir_momentum(0)
	_put(untap_game, 0, "t_k_cheap")
	_put(untap_game, 0, "t_k_cheap")
	_put(untap_game, 1, "t_k_cheap")
	_put(untap_game, 0, "kazeminus")
	check(
		untap_game.players[0]["momentum"] == 2,
		"Kazeminus: desvira 1 carta do Reservatório por unidade aliada devolvida (só a aliada conta)",
	)

	# the untap never goes past the tapped cards: 3 allies returned but only 1 card tapped
	var capped_game := _new_game()
	_quiet(capped_game)
	_fill_reservoir(capped_game, 0, 5)
	capped_game.players[0]["reservoir"][0].exhausted = true
	capped_game._sync_reservoir_momentum(0)
	for ally_index in 3:
		_put(capped_game, 0, "t_k_cheap")
	_put(capped_game, 0, "kazeminus")
	check(capped_game.players[0]["momentum"] == 5, "Kazeminus: o desvirar não passa das cartas viradas")
	check(capped_game.players[0]["momentum_float"] == 0, "Kazeminus: não gera Momentum flutuante")

	# Ao Ativar (2) rápido, exhausts him: bounces an enemy unit
	_fill_reservoir(g, 0, 2)
	g.activate(0, kazeminus.uid, enemy_big.uid)
	_resolve_stack(g)
	check(
		g.find_unit(enemy_big.uid) == null and _zone_has(g, 1, "hand", "t_k_big"),
		"Kazeminus: Ao Ativar devolve a unidade inimiga escolhida",
	)
	check(kazeminus.exhausted and g.players[0]["momentum"] == 0, "Kazeminus: Ao Ativar custa 2 e exaure a unidade")
	check(not g.can_activate(0, kazeminus.uid), "Kazeminus: exausto não ativa de novo")


## Agiota das Nuvens: while on the board, his owner's Momentum cap is 15 and the Bateria holds 3 (two Constantes),
## and his Ao Ativar looks at the deck top, then puts either the top or the bottom card into the Reservatório.
func _test_agiota_das_nuvens() -> void:
	var g := _new_game()
	_quiet(g)
	check(g.momentum_cap(0) == GameState.MOMENTUM_CAP, "Agiota: sem ele o teto de Momentum é o normal")
	check(g.battery_cap(0) == GameState.BATTERY_CAP, "Agiota: sem ele a Bateria tem a capacidade normal")
	g.players[0]["momentum"] = 8
	g.gain_momentum(0, 30)
	check(
		g.players[0]["momentum"] == GameState.MOMENTUM_ABSOLUTE_CAP,
		"Agiota: sem ele o ganho flutuante passa do teto do Reservatório, até 20",
	)
	g.players[0]["momentum"] = 0
	g.players[0]["momentum_float"] = 0

	var agiota := _put(g, 0, "agiota_das_nuvens")
	check(g.momentum_cap(0) == 15, "Agiota: com ele em campo o teto do dono é 15")
	check(g.battery_cap(0) == 3, "Agiota: com ele em campo a Bateria do dono tem 3")
	check(g.momentum_cap(1) == GameState.MOMENTUM_CAP and g.battery_cap(1) == GameState.BATTERY_CAP, "Agiota: o adversário não muda")
	g.gain_momentum(0, 30)
	check(g.players[0]["momentum"] == GameState.MOMENTUM_ABSOLUTE_CAP, "Agiota: o ganho flutuante também para em 20")

	# turn start: the Bateria refills to 3 and no Momentum is gained on its own any more
	_fill_reservoir(g, 0, 4)
	_start_turn_without_reservoir_card(g, 0)
	check(g.players[0]["battery"] == 3, "Agiota: a Bateria enche até 3 no início do turno")
	check(g.players[0]["momentum"] == 4, "Agiota: o início do turno só dá o Momentum do Reservatório")

	# Ao Ativar: costs 1, does not exhaust, once per turn
	var reservoir_before: int = g.players[0]["reservoir"].size()
	var top_card: Card = g.players[0]["deck"].back()
	var bottom_card: Card = g.players[0]["deck"].front()
	var deck_before: int = g.players[0]["deck"].size()
	g.players[0]["momentum"] = 4
	check(g.can_activate(0, agiota.uid), "Agiota: pode ativar com Momentum")
	g.activate(0, agiota.uid, 0)
	_resolve_stack(g)
	check(
		g.phase == "search" and g.pending_search.get("reservoir_pick", false),
		"Agiota: o Ao Ativar abre a escolha entre topo e fundo",
	)
	check(
		not agiota.exhausted and g.players[0]["battery"] == 2 and g.players[0]["momentum"] == 4,
		"Agiota: o Ao Ativar custa 1 (paga com a Bateria primeiro) e não exaure",
	)
	check(g.choose_search(0, 0).is_empty() and g.phase == "search", "Agiota: uid 0 não é uma escolha válida")
	check(g.choose_search(0, 987654).is_empty() and g.phase == "search", "Agiota: uid desconhecido não é uma escolha válida")
	g.choose_search(0, top_card.uid)
	g.flush_events()
	check(g.phase != "search" and g.players[0]["deck"].size() == deck_before - 1, "Agiota: escolher o topo tira uma carta do deck")
	check(
		g.players[0]["reservoir"].has(top_card) and not g.players[0]["reservoir"].has(bottom_card),
		"Agiota: a carta do topo vai para o Reservatório",
	)
	check(g.players[0]["reservoir"].size() == reservoir_before + 1, "Agiota: o Reservatório ganha exatamente uma carta")
	check(not g.can_activate(0, agiota.uid), "Agiota: o Ao Ativar é 1x por turno")

	# next turn: choosing the bottom card instead
	g.players[0]["momentum"] = 4
	agiota.activated_turn = -1
	top_card = g.players[0]["deck"].back()
	bottom_card = g.players[0]["deck"].front()
	g._begin_reservoir_look(0, agiota.uid)
	g.choose_search(0, GameState.RESERVOIR_PICK_BOTTOM)
	g.flush_events()
	check(g.players[0]["reservoir"].has(bottom_card), "Agiota: escolher o fundo manda a carta do fundo do deck")
	check(
		not g.players[0]["reservoir"].has(top_card) and g.players[0]["deck"].back() == top_card,
		"Agiota: a carta do topo continua no deck",
	)

	# empty deck: nothing to look at
	g.players[0]["deck"].clear()
	g.phase = "main"
	g._begin_reservoir_look(0, agiota.uid)
	check(g.phase != "search", "Agiota: com o deck vazio o Ao Ativar não abre escolha")
	check(not g.move_bottom_deck_to_reservoir(0), "Reservatório: sem carta no fundo do deck nada se move")

	# without him the caps go back to normal
	g.players[0]["board"].erase(agiota)
	check(
		g.momentum_cap(0) == GameState.MOMENTUM_CAP and g.battery_cap(0) == GameState.BATTERY_CAP,
		"Agiota: ao sair de campo os tetos voltam ao normal",
	)


## Diabrete Elétrico: when it dies, its owner untaps one tapped Reservatório card (never more Momentum than cards held).
func _test_diabrete_eletrico_untap() -> void:
	var g := _new_game()
	_quiet(g)
	_fill_reservoir(g, 0, 3)
	g.players[0]["reservoir"][0].exhausted = true
	g.players[0]["reservoir"][1].exhausted = true
	g._sync_reservoir_momentum(0)
	check(g.players[0]["momentum"] == 1, "Diabrete: com 2 cartas viradas sobra 1 de Momentum")
	var imp := _put(g, 0, "diabrete_eletrico")
	imp.damage = 99
	g.check_state()
	_resolve_stack(g)
	check(g.find_unit(imp.uid) == null, "Diabrete: o dano letal o destrói")
	check(g.players[0]["momentum"] == 2, "Diabrete: Ao Morrer desvira uma carta do Reservatório")
	check(
		g.untap_reservoir_cards(0, 5) == 1 and g.players[0]["momentum"] == 3,
		"Reservatório: desvirar nunca passa das cartas viradas",
	)
	check(g.untap_reservoir_cards(0, 1) == 0, "Reservatório: sem carta virada nada é desvirado")


## Rajada de Quintal (bounce limited by cost, +1 cost), Corrente de Ar (timed Rapidez + Esquiva),
## Meteorologista Pessimista (takes a spell from the top of the deck) and Trovão Arrependido (Ao Morrer).
func _test_tormenta_wave_one() -> void:
	# Rajada de Quintal: only enemy units of cost 4 or less are valid targets; the bounced card costs 1 more
	var g := _new_game()
	_quiet(g)
	var cheap := _put(g, 1, "serpente_marinha") # cost 5: too expensive
	var small := _put(g, 1, "meteorologista_pessimista") # cost 2
	var targets: Array = g.valid_targets(0, "enemy_unit", 0, false, [{ "target": "enemy_unit", "unit_filter": { "max_cost": 4 } }])
	check(
		not targets.has(cheap.uid) and targets.has(small.uid),
		"Rajada de Quintal: unidade de custo 5 não é alvo válido, a de custo 2 é",
	)
	g.players[0]["momentum"] = 10
	_play_aimed(g, 0, "rajada_de_quintal", small.uid)
	check(
		g.find_unit(small.uid) == null and _zone_has(g, 1, "hand", "meteorologista_pessimista"),
		"Rajada de Quintal: devolve a unidade à mão do dono",
	)
	var returned: Card = g.players[1]["hand"].filter(
		func(c: Card) -> bool:
			return c.card_id == "meteorologista_pessimista",
	)[0]
	check(
		g.cost_of(1, returned.data(), returned) == int(returned.data()["cost"]) + 1,
		"Rajada de Quintal: a carta devolvida passa a custar 1 a mais",
	)

	# Corrente de Ar: Rapidez 1 + Esquiva until the owner's next turn; never lowers a higher Rapidez
	g = _new_game()
	_quiet(g)
	var quick := _put(g, 0, "kazeminus") # Rapidez 2 innate (put first: her Ao Entrar bounces cheap units)
	var plain := _put(g, 0, "meteorologista_pessimista")
	var foe := _put(g, 1, "trovao_arrependido")
	check(
		plain.rapidez_total() == 0 and not g.has_kw(plain, "esquiva"),
		"Corrente de Ar: unidade comum começa sem Rapidez nem Esquiva",
	)
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "corrente_de_ar"))
	_resolve_stack(g)
	check(plain.rapidez_total() == 1 and g.has_kw(plain, "esquiva"), "Corrente de Ar: concede Rapidez 1 e Esquiva")
	check(quick.rapidez_total() == 2, "Corrente de Ar: não reduz uma Rapidez maior")
	check(
		g.combat_system().dodges(plain, foe) == (foe.rapidez_total() < 1),
		"Corrente de Ar: a Esquiva concedida usa a Rapidez 1 concedida",
	)
	check(
		int(plain.to_dict().get("rapidez_until_next_turn", 0)) == 1,
		"Corrente de Ar: a Rapidez temporária sobrevive ao salvar e carregar",
	)
	g._start_turn(0, false)
	check(
		plain.rapidez_total() == 0 and not g.has_kw(plain, "esquiva"),
		"Corrente de Ar: tudo expira no início do próximo turno do dono",
	)

	# Meteorologista Pessimista: picks a spell among the top 5 cards; declining takes nothing
	g = _new_game()
	_quiet(g)
	var spell := Card.new(g._uid(), "choque_de_largada", 0, "deck")
	g.players[0]["deck"].append(spell)
	var hand_before: int = g.players[0]["hand"].size()
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "meteorologista_pessimista"))
	_resolve_stack(g)
	check(g.phase == "search", "Meteorologista: abre a escolha de um feitiço do topo")
	check(
		g.pending_search["cards"].all(
			func(option: Dictionary) -> bool:
				return CardDB.card(option["card_id"])["type"] == "spell",
		),
		"Meteorologista: só feitiços são oferecidos",
	)
	g.choose_search(0, int(spell.uid))
	check(
		g.players[0]["hand"].any(
			func(c: Card) -> bool:
				return c.uid == spell.uid,
		)
		and g.players[0]["hand"].size() == hand_before + 1,
		"Meteorologista: o feitiço escolhido vai para a mão",
	)
	# the Vislumbra 2 that follows the search waits for it and opens right after
	check(
		g.phase == "search" and g.pending_search.get("scry", false),
		"Meteorologista: depois da busca abre o Vislumbra 2",
	)
	var looked_uids: Array = []
	for option in g.pending_search["cards"]:
		looked_uids.append(int(option["uid"]))
	g.resolve_scry(0, [], looked_uids)
	check(g.phase != "search", "Meteorologista: o Vislumbra 2 fecha ao responder")

	# Trovão Arrependido: Ímpeto, and on death 5 damage to the enemy Leader plus untaps 2 Reservoir cards
	g = _new_game()
	_quiet(g)
	var thunder := _put(g, 0, "trovao_arrependido")
	check(g.has_kw(thunder, "impeto"), "Trovão Arrependido: tem Ímpeto")
	var leader_hp: int = g.players[1]["leader_hp"]
	_fill_reservoir(g, 0, 5)
	for reservoir_card: Card in g.players[0]["reservoir"]:
		reservoir_card.exhausted = true
	g._sync_reservoir_momentum(0)
	thunder.damage = 99
	g.check_state()
	check(g.players[1]["leader_hp"] == leader_hp - 5, "Trovão Arrependido: ao morrer causa 5 de dano ao Líder inimigo")
	check(
		g.players[0]["momentum"] == 2 and g.players[0]["momentum_float"] == 0,
		"Trovão Arrependido: ao morrer desvira 2 cartas do Reservatório (não gera flutuante)",
	)


## Kazeminus' Vento de Cauda, the "momentum_left" damage (Curto-Circuito, Antena de Varal) and the other
## second-wave Tormenta cards: Fio Desencapado, Gaivota Paraquedista, Caça-Raios Sem Mira, Capitã Redemoinho,
## Tufão de Gaveta, Cata-Vento Ambulante and Nuvem de Estimação.
func _test_tormenta_wave_two() -> void:
	# Vento de Cauda: 3 Momentum, once per turn; the chosen ally gets Ímpeto this turn and Rapidez 1 until our next turn
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["leader_id"] = "kazeminus"
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 5
	var runner := _put(g, p, "meteorologista_pessimista", false)
	check(not g.has_kw(runner, "impeto") and runner.rapidez_total() == 0, "Vento de Cauda: a unidade começa sem Ímpeto nem Rapidez")
	g.use_ability(p, runner.uid)
	_resolve_stack(g)
	check(g.players[p]["momentum"] == 2, "Vento de Cauda: custa 3 de Momentum")
	check(g.has_kw(runner, "impeto") and runner.rapidez_total() == 1, "Vento de Cauda: concede Ímpeto e Rapidez 1")
	check(not g.can_use_ability(p), "Vento de Cauda: só uma vez por turno")

	# Fio Desencapado: 2 damage to any unit and +1 Momentum back (a fast spell that nets out at 1 Momentum)
	g = _new_game()
	_quiet(g)
	var target := _put(g, 1, "serpente_marinha")
	_fill_reservoir(g, 0, 5)
	_play_aimed(g, 0, "fio_desencapado", target.uid)
	check(target.damage == 2, "Fio Desencapado: causa 2 de dano")
	check(
		g.players[0]["momentum"] == 4 and g.players[0]["momentum_float"] == 1,
		"Fio Desencapado: custa 2 e dá 1 de Momentum flutuante",
	)

	# Curto-Circuito: 1 damage to the enemy Leader per Momentum left after paying, and all of it is spent
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 8
	var leader_hp: int = g.players[1]["leader_hp"]
	_cast_and_resolve(g, 0, "curto_circuito")
	check(g.players[1]["leader_hp"] == leader_hp - 5, "Curto-Circuito: 8 de Momentum - 3 de custo = 5 de dano ao Líder")
	check(g.players[0]["momentum"] == 0, "Curto-Circuito: gasta todo o Momentum que sobrou")
	g.players[0]["momentum"] = 3
	leader_hp = g.players[1]["leader_hp"]
	_cast_and_resolve(g, 0, "curto_circuito")
	check(g.players[1]["leader_hp"] == leader_hp, "Curto-Circuito: sem Momentum sobrando não causa dano")

	# Antena de Varal: at the end of the turn, 1 damage per 2 Momentum left (rounded down); the Momentum stays
	g = _new_game()
	_quiet(g)
	var p_antenna: int = g.active
	g._place_relic(p_antenna, Card.new(g._uid(), "antena_de_varal", p_antenna))
	g.flush_events()
	g.players[p_antenna]["momentum"] = 7
	leader_hp = g.players[1 - p_antenna]["leader_hp"]
	g.end_turn(p_antenna)
	check(
		g.players[1 - p_antenna]["leader_hp"] == leader_hp - 3,
		"Antena de Varal: 7 de Momentum sobrando = 3 de dano no fim do turno",
	)

	# Gaivota Paraquedista: bounces another ally and untaps 1 Reservoir card
	g = _new_game()
	_quiet(g)
	var ally := _put(g, 0, "meteorologista_pessimista")
	_fill_reservoir(g, 0, 10)
	_play_aimed(g, 0, "gaivota_paraquedista", ally.uid)
	check(
		g.find_unit(ally.uid) == null and _zone_has(g, 0, "hand", "meteorologista_pessimista"),
		"Gaivota: devolve a outra aliada à mão",
	)
	check(g.players[0]["momentum"] == 9 and g.players[0]["momentum_float"] == 0, "Gaivota: custa 2 e desvira 1 carta do Reservatório")

	# Caça-Raios Sem Mira: hitting the Leader gives 1 Momentum (Ímpeto alone never reaches the face on the turn it enters)
	g = _new_game()
	_quiet(g)
	var hunter := _put(g, 0, "caca_raios_sem_mira")
	_fill_reservoir(g, 0, 3)
	leader_hp = g.players[1]["leader_hp"]
	g.players[1]["hand"] = [] # an Instantâneo in the defender's hand would make the game ask them to react first
	g.players[1]["ability_used"] = true
	_open_attacks(g)
	g.attack_unit(0, hunter.uid, GameState.LEADER_UID[1])
	_resolve_stack(g)
	check(g.players[1]["leader_hp"] == leader_hp - 4, "Caça-Raios: o ataque ao Líder causa 4 de dano")
	check(
		g.players[0]["momentum"] == 4 and g.players[0]["momentum_float"] == 1,
		"Caça-Raios: acertar o Líder dá 1 de Momentum flutuante",
	)

	# Pippa Ziguezague: hitting the Leader untaps 1 Reservoir card
	g = _new_game()
	_quiet(g)
	var pippa := _put(g, 0, "pippa_ziguezague")
	_fill_reservoir(g, 0, 3)
	for pippa_reservoir_card: Card in g.players[0]["reservoir"]:
		pippa_reservoir_card.exhausted = true
	g._sync_reservoir_momentum(0)
	g.players[1]["hand"] = []
	g.players[1]["ability_used"] = true
	_open_attacks(g)
	g.attack_unit(0, pippa.uid, GameState.LEADER_UID[1])
	_resolve_stack(g)
	check(
		g.players[0]["momentum"] == 1 and g.players[0]["momentum_float"] == 0,
		"Pippa Ziguezague: acertar o Líder desvira 1 carta do Reservatório",
	)

	# Capitã Redemoinho: when she attacks she bounces a random enemy unit, which then costs 1 more
	g = _new_game()
	_quiet(g)
	var captain := _put(g, 0, "capita_redemoinho")
	var victim := _put(g, 1, "meteorologista_pessimista")
	_open_attacks(g)
	g.attack_unit(0, captain.uid, GameState.LEADER_UID[1])
	_resolve_stack(g)
	check(
		g.find_unit(victim.uid) == null and _zone_has(g, 1, "hand", "meteorologista_pessimista"),
		"Capitã Redemoinho: ao atacar devolve uma unidade inimiga",
	)
	check(g.find_unit(captain.uid) != null, "Capitã Redemoinho: continua em campo depois do ataque")

	# Tufão de Gaveta: sends home every unit of cost 3 or less (both sides) and untaps 1 Reservoir card per ally sent
	g = _new_game()
	_quiet(g)
	var cheap_ally := _put(g, 0, "meteorologista_pessimista") # cost 2
	var big_ally := _put(g, 0, "trovao_arrependido") # cost 6
	var cheap_foe := _put(g, 1, "meteorologista_pessimista")
	_fill_reservoir(g, 0, 10)
	_cast_and_resolve(g, 0, "tufao_de_gaveta")
	check(
		g.find_unit(cheap_ally.uid) == null and g.find_unit(cheap_foe.uid) == null,
		"Tufão de Gaveta: devolve as unidades baratas dos dois lados",
	)
	check(g.find_unit(big_ally.uid) != null, "Tufão de Gaveta: unidades de custo maior ficam")
	check(g.players[0]["momentum"] == 5, "Tufão de Gaveta: custa 6 e desvira 1 carta do Reservatório por unidade aliada devolvida")

	# Cata-Vento Ambulante: grows only when Momentum was left over at the end of the turn
	g = _new_game()
	_quiet(g)
	var p_vane: int = g.active
	var vane := _put(g, p_vane, "cata_vento_ambulante")
	g.players[p_vane]["momentum"] = 0
	g.end_turn(p_vane)
	check(g.atk_of(vane) == 1, "Cata-Vento Ambulante: sem Momentum sobrando não cresce")
	g = _new_game()
	_quiet(g)
	p_vane = g.active
	vane = _put(g, p_vane, "cata_vento_ambulante")
	g.players[p_vane]["momentum"] = 3
	g.end_turn(p_vane)
	check(g.atk_of(vane) == 2, "Cata-Vento Ambulante: com Momentum sobrando ganha +1 de Ataque")

	# Nuvem de Estimação: +1 Ataque for each spell its controller casts (not the opponent's)
	g = _new_game()
	_quiet(g)
	var cloud := _put(g, 0, "nuvem_de_estimacao")
	g.players[0]["momentum"] = 10
	_cast_and_resolve(g, 0, "curto_circuito")
	check(g.atk_of(cloud) == 3, "Nuvem de Estimação: lançar um feitiço dá +1 de Ataque")
	g.players[1]["momentum"] = 10
	_cast_and_resolve(g, 1, "curto_circuito")
	check(g.atk_of(cloud) == 3, "Nuvem de Estimação: feitiço do oponente não conta")


func _test_bateria_de_segunda_mao() -> void:
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var store_artifact := Card.new(g._uid(), "bateria_de_segunda_mao", p)
	g._place_relic(p, store_artifact)
	g.flush_events()
	var pl: Dictionary = g.players[p]

	# at the owner's untap the artifact keeps the unspent Momentum, up to its capacity of 3
	pl["momentum"] = 2
	g._start_turn(p, false)
	check(store_artifact.stored_momentum == 2, "Artefato: ao desvirar, guarda o Momentum que sobrou")
	pl["momentum"] = 5
	g._start_turn(p, false)
	check(store_artifact.stored_momentum == 3, "Artefato: guarda no máximo 3 de Momentum")
	pl["momentum"] = 0
	store_artifact.stored_momentum = 1
	g._start_turn(p, false)
	check(store_artifact.stored_momentum == 1, "Artefato: sem Momentum sobrando, nada muda")
	var opponent: int = 1 - p
	g.players[opponent]["momentum"] = 2
	g._start_turn(opponent, false)
	check(store_artifact.stored_momentum == 1, "Artefato: o desvirar do oponente não enche o artefato")
	g.active = p
	g.priority = p # _start_turn(opponent) handed the priority over

	# the stored amount survives save and load
	store_artifact.stored_momentum = 3
	check(
		Card.from_dict(store_artifact.to_dict(), "relics", p).stored_momentum == 3,
		"Artefato: o Momentum guardado sobrevive ao salvar e carregar",
	)

	# Ao Ativar (0), once a turn: +1 Bateria, then releases 1 of the stored Momentum (the rest stays), and costs 1 Durability
	store_artifact.stored_momentum = 3
	pl["battery"] = 0
	pl["momentum"] = 0
	store_artifact.activated_turn = -1
	g.activate(p, store_artifact.uid)
	_resolve_stack(g)
	check(pl["battery"] == 1, "Artefato: a ativação dá 1 de Bateria")
	check(pl["momentum"] == 1 and store_artifact.stored_momentum == 2, "Artefato: libera só 1 do Momentum guardado, o resto fica")
	check(store_artifact.durability_left() == 2, "Artefato: a ativação gasta 1 de Durabilidade (3 → 2)")
	check(
		not store_artifact.exhausted and not g.can_activate(p, store_artifact.uid),
		"Artefato: não vira, mas só ativa 1 vez por turno",
	)

	# a blocked gain keeps the Momentum stored (the Bateria still comes)
	pl["battery"] = 0
	pl["momentum"] = 0
	pl["momentum_lock_turn"] = g.turn
	store_artifact.activated_turn = -1
	g.activate(p, store_artifact.uid)
	_resolve_stack(g)
	check(
		pl["battery"] == 1 and pl["momentum"] == 0 and store_artifact.stored_momentum == 2,
		"Artefato: ganho bloqueado não gasta o Momentum guardado",
	)
	pl["momentum_lock_turn"] = -1

	# a full Bateria gains nothing, but the Momentum is still released
	pl["battery"] = 2
	pl["momentum"] = 0
	store_artifact.activated_turn = -1
	store_artifact.durability_used = 0
	g.activate(p, store_artifact.uid)
	_resolve_stack(g)
	check(
		pl["battery"] == 2 and pl["momentum"] == 1 and store_artifact.stored_momentum == 1,
		"Artefato: Bateria cheia não ganha nada, mas libera o Momentum",
	)

	# an artifact holding nothing still gives the Bateria
	store_artifact.stored_momentum = 0
	pl["battery"] = 0
	pl["momentum"] = 0
	store_artifact.activated_turn = -1
	g.activate(p, store_artifact.uid)
	_resolve_stack(g)
	check(pl["battery"] == 1 and pl["momentum"] == 0, "Artefato: sem Momentum guardado, ainda dá 1 de Bateria")

	# leaving play loses the store
	var stored_card := Card.new(g._uid(), "bateria_de_segunda_mao", p)
	g._place_relic(p, stored_card)
	stored_card.stored_momentum = 3
	g.destroy_relic(stored_card)
	check(
		g.find_relic(stored_card.uid) == null and stored_card.stored_momentum == 0,
		"Artefato: destruído, o Momentum guardado se perde",
	)


func _test_domain_removals() -> void:
	# Expurgo Sagrado: destroys every unit, but Trevas units are banished on the spot (they never die: no Ao Morrer)
	var g := _new_game()
	_quiet(g)
	var rat := _put(g, 1, "rato_do_ossuario")
	var serpent := _put(g, 1, "serpente_marinha")
	var own := _put(g, 0, "serpente_marinha")
	var leader_hp: int = g.players[0]["leader_hp"]
	g.players[0]["momentum"] = 10
	var spell_uid := _give(g, 0, "expurgo_sagrado")
	g.play_card(0, spell_uid)
	_resolve_stack(g)
	check(
		g.find_unit(rat.uid) == null and g.find_unit(serpent.uid) == null and g.find_unit(own.uid) == null,
		"Expurgo Sagrado: destrói todas as unidades, as suas inclusive",
	)
	check(
		_zone_has(g, 1, "banished", "rato_do_ossuario") and not _zone_has(g, 1, "graveyard", "rato_do_ossuario"),
		"Expurgo Sagrado: unidade de Trevas é banida, não vai ao cemitério",
	)
	check(
		_zone_has(g, 1, "graveyard", "serpente_marinha") and _zone_has(g, 0, "graveyard", "serpente_marinha"),
		"Expurgo Sagrado: as outras vão ao cemitério",
	)
	check(
		g.players[0]["leader_hp"] == leader_hp,
		"Expurgo Sagrado: a unidade de Trevas banida não morre, então o Ao Morrer não dispara",
	)

	# Desabamento Oportuno: destroys the target, but the caster's units lose Escudo and every point of Armadura
	g = _new_game()
	_quiet(g)
	var foe := _put(g, 1, "serpente_marinha")
	var guard := _put(g, 0, "escudeiro_de_cascalho")
	guard.armor = 2
	guard.shield = true
	g.players[0]["momentum"] = 10
	_play_aimed(g, 0, "desabamento_oportuno", foe.uid)
	check(g.find_unit(foe.uid) == null, "Desabamento Oportuno: destrói a unidade escolhida")
	check(guard.armor == 0 and not guard.shield, "Desabamento Oportuno: as unidades aliadas perdem Escudo e Armadura")

	# Capina Seletiva: costs 1 less per allied Planta or ficha (floor 3) and banishes an enemy unit
	g = _new_game()
	_quiet(g)
	var capina_uid := _give(g, 0, "capina_seletiva")
	var capina: Card = g.players[0]["hand"].back()
	check(g.cost_of(0, capina.data(), capina) == 8, "Capina Seletiva: sem plantas custa 8")
	_put(g, 0, "flor_voraz")
	check(g.cost_of(0, capina.data(), capina) == 7, "Capina Seletiva: cada Planta aliada reduz 1")
	for i in 8:
		_put(g, 0, "flor_voraz")
	check(g.cost_of(0, capina.data(), capina) == 3, "Capina Seletiva: o custo mínimo é 3")
	var victim := _put(g, 1, "serpente_marinha")
	g.players[0]["momentum"] = 10
	g.play_card(0, capina_uid, victim.uid)
	_resolve_stack(g)
	check(
		g.find_unit(victim.uid) == null and _zone_has(g, 1, "banished", "serpente_marinha"),
		"Capina Seletiva: bane a unidade inimiga",
	)

	# Brann: Ao Entrar gives +1 Vida and Escudo to at most 3 random OTHER allies (never himself, never more than 3)
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var brann_allies: Array = []
	for i in 5:
		brann_allies.append(_put(g, 0, "flor_voraz"))
	var brann_uid := _give(g, 0, "brann_guardiao_dos_cervos")
	g.play_card(0, brann_uid)
	_resolve_stack(g)
	var brann_card: Card = g.players[0]["board"].filter(
		func(c: Card):
			return c.card_id == "brann_guardiao_dos_cervos",
	)[0]
	var shielded_allies := brann_allies.filter(
		func(c: Card):
			return c.shield,
	)
	check(
		shielded_allies.size() == 3
		and shielded_allies.all(
			func(c: Card):
				return c.hp_left() == 2,
		),
		"Brann: só 3 outras aliadas ganham +1 de Vida e Escudo (%d)" % shielded_allies.size(),
	)
	check(
		not brann_card.shield and brann_card.hp_left() == int(CardDB.card("brann_guardiao_dos_cervos")["hp"]),
		"Brann: não buffa a si mesmo",
	)

	# Pacto de Mortalha: sacrifices an ally and destroys the chosen enemy unit
	g = _new_game()
	_quiet(g)
	var victim2 := _put(g, 1, "serpente_marinha")
	var fodder := _put(g, 0, "esqueleto_guerreiro")
	g.players[0]["momentum"] = 10
	var pact_uid := _give(g, 0, "pacto_de_mortalha")
	g.play_card(0, pact_uid, fodder.uid, victim2.uid)
	_resolve_stack(g)
	check(
		g.find_unit(fodder.uid) == null and g.find_unit(victim2.uid) == null,
		"Pacto de Mortalha: sacrifica o aliado e destrói o inimigo",
	)


## Escudo Mágico is a temporary Salvaguarda: an enemy effect that picks the unit as its target (from any
## source) only breaks it; area, random and untargeted effects pass through it whole and it stays.
func _test_magic_shield_scope() -> void:
	_tcard("t_ss_enter", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "enemy_unit", "amount": 2 }])
	_tcard("t_ss_area", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "all_enemy_units", "amount": 2 }])
	_tcard("t_ss_random", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "random_enemy_unit", "amount": 2 }])
	_tcard("t_ss_foe", 1, 9, [])
	# an area effect passes through and the shield stays
	var g := _new_game()
	_quiet(g)
	var foe := _put(g, 1, "t_ss_foe")
	foe.magic_shield = true
	g._run_effect_dicts(0, CardDB.card("t_ss_area")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	check(foe.damage == 2 and foe.magic_shield, "Escudo Mágico: efeito em área passa inteiro e o escudo fica")
	# a random effect passes through too
	g._run_effect_dicts(0, CardDB.card("t_ss_random")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	check(foe.damage == 4 and foe.magic_shield, "Escudo Mágico: efeito aleatório passa inteiro e o escudo fica")
	# a unit's own Ao Entrar that picks it is cancelled, like a spell: only the shield breaks
	g._run_effect_dicts(0, CardDB.card("t_ss_enter")["effects"], "on_enter", foe.uid, 999)
	check(foe.damage == 4 and not foe.magic_shield, "Escudo Mágico anula o Ao Entrar de uma unidade que a escolhe como alvo")
	# with the shield gone, the same pick lands
	g._run_effect_dicts(0, CardDB.card("t_ss_enter")["effects"], "on_enter", foe.uid, 0, SPELL_SOURCE)
	check(foe.damage == 6, "sem o escudo, o efeito com alvo acerta normalmente")
	# an effect of the unit's own side that picks it goes through and the shield stays
	foe.magic_shield = true
	g._run_effect_dicts(
		1,
		[{ "trigger": "on_enter", "action": "damage", "target": "ally_unit", "amount": 1 }],
		"on_enter",
		foe.uid,
		0,
		SPELL_SOURCE,
	)
	check(foe.damage == 7 and foe.magic_shield, "Escudo Mágico não para os efeitos do próprio dono")
	# the Leader's ability is cancelled too when it picks the unit
	g = _new_game() # fogo: Ronan's Pavio Curto
	_quiet(g)
	var ability_victim := _put(g, 1, "t_ss_foe")
	ability_victim.magic_shield = true
	g.players[0]["ability_used"] = false
	g.players[0]["momentum"] = 5
	g.use_ability(0, ability_victim.uid)
	g.pass_priority(1)
	g.flush_events()
	check(not ability_victim.magic_shield and ability_victim.damage == 0, "Escudo Mágico anula a Habilidade de Líder")
	# the "then" effects of a spell keep the spell origin: Mordida de Defunto's damage is cancelled too
	g = _new_game()
	_quiet(g)
	var sacrificed := _put(g, 0, "esqueleto_guerreiro")
	var shielded_foe := _put(g, 1, "t_ss_foe")
	shielded_foe.magic_shield = true
	var bite := Card.new(g._uid(), "mordida_de_defunto", 0, "hand")
	g.players[0]["hand"].append(bite)
	g.players[0]["momentum"] = 10
	g.play_card(0, bite.uid, sacrificed.uid, shielded_foe.uid)
	g.pass_priority(1)
	g.flush_events()
	check(
		g.find_unit(sacrificed.uid) == null and shielded_foe.damage == 0 and not shielded_foe.magic_shield,
		"o dano do 'então' de um feitiço de sacrifício também é anulado pelo Escudo Mágico",
	)


## Escudo Supremo: one charge that absorbs damage and any effect, from any source, including sacrifice.
func _test_supreme_shield() -> void:
	_tcard("t_sup_unit", 1, 9, [])
	_tcard("t_sup_hit", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "enemy_unit", "amount": 2 }])
	var g := _new_game()
	_quiet(g)
	# a unit's own effect is absorbed too, and the charge is spent
	var holder := _put(g, 1, "t_sup_unit")
	holder.grant_supreme_shield()
	g._run_effect_dicts(0, CardDB.card("t_sup_hit")["effects"], "on_enter", holder.uid, 999)
	check(holder.damage == 0 and not holder.supreme_shield, "Escudo Supremo absorve o efeito de uma unidade e se gasta")
	# plain damage (a direct hit, not an effect) is absorbed as well
	holder.grant_supreme_shield()
	check(
		g.deal_damage(holder.uid, 3, null) == 0 and holder.damage == 0 and not holder.supreme_shield,
		"Escudo Supremo absorve dano comum",
	)
	# a destroy effect from a spell is absorbed
	holder.grant_supreme_shield()
	g._apply_effect(0, { "action": "destroy", "target": "enemy_unit" }, holder.uid, SPELL_SOURCE)
	check(g.find_unit(holder.uid) != null and not holder.supreme_shield, "Escudo Supremo absorve destruir")
	# it even absorbs the owner's own sacrifice: nobody dies and the charge is spent
	holder.grant_supreme_shield()
	g._apply_effect(1, { "action": "sacrifice", "target": "ally_unit" }, holder.uid, SPELL_SOURCE)
	check(g.find_unit(holder.uid) != null and not holder.supreme_shield, "Escudo Supremo absorve até o sacrifício do próprio dono")
	# the charge is gone: the next hit lands
	g.deal_damage(holder.uid, 3, null)
	check(holder.damage == 3, "sem a carga, o dano passa")
	# expiry: end_turn goes at the end of the turn, next_turn at the start of the controller's next turn
	holder.grant_supreme_shield("end_turn")
	g._finish_turn()
	check(not holder.supreme_shield, "Escudo Supremo 'neste turno' acaba no fim do turno")
	holder.grant_supreme_shield("next_turn")
	holder.grant_supreme_shield("end_turn") # a shorter grant never shortens a longer charge
	check(holder.supreme_shield_expires == "next_turn", "conceder um Supremo mais curto não encurta o que já existe")
	holder.grant_supreme_shield()
	holder.grant_supreme_shield("end_turn")
	check(holder.supreme_shield_expires == "", "um Supremo temporário não encurta o permanente")
	# Silenciar removes it
	holder.silence()
	check(not holder.supreme_shield, "silenciar remove o Escudo Supremo")
	# save and restore keep the charge and its length
	holder.grant_supreme_shield("next_turn")
	var restored := Card.from_dict(holder.to_dict(), "board", 1)
	check(restored.supreme_shield and restored.supreme_shield_expires == "next_turn", "Escudo Supremo sobrevive ao to_dict/from_dict")
	# a free-standing artifact (Baluarte Santo) is indestructible and survives Desmontador de Quinquilharia
	g = _new_game()
	_quiet(g)
	var bulwark := Card.new(g._uid(), "baluarte_santo", 0)
	g._place_relic(0, bulwark)
	g.flush_events()
	check(bulwark.has_kw("indestrutivel") and not bulwark.supreme_shield, "Baluarte Santo nasce Indestrutível, sem Escudo Supremo")
	for attempt in 2:
		g._run_effect_dicts(1, CardDB.card("desmontador_de_quinquilharia")["effects"], "on_enter", bulwark.uid, 999)
		g.flush_events()
		check(g.find_relic(bulwark.uid) != null, "Desmontador de Quinquilharia não destrói o Baluarte Santo Indestrutível (tentativa %d)" % (attempt + 1))


func _test_durability() -> void:
	# Ampola Curativa: 2 usos; Ao Ativar (1) Instantâneo cura 2 da unidade aliada ou do Líder escolhido
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var vial := Card.new(g._uid(), "ampola_curativa", p)
	g._place_relic(p, vial)
	g.flush_events()
	check(vial.durability_left() == 2, "Ampola Curativa começa com 2 de Durabilidade")
	check(Card.from_dict(vial.to_dict(), "relics", p).durability_left() == 2, "Durabilidade intacta no to_dict/from_dict")
	g.players[p]["momentum"] = 5
	var leader_uid: int = GameState.LEADER_UID[p]
	g.players[p]["leader_hp"] -= 6
	var leader_before: int = g.players[p]["leader_hp"]
	check(g.can_activate(p, vial.uid), "Ampola: pode ativar na fase principal")
	g.activate(p, vial.uid, leader_uid)
	check(g.players[p]["momentum"] == 4, "Ampola: a ativação custa 1")
	check(g.speed_of(CardDB.card("ampola_curativa")["activated"]) == "instantaneo", "Ampola: a ativação é Instantânea")
	_resolve_stack(g)
	check(g.players[p]["leader_hp"] == leader_before + 2, "Ampola cura 2 do Líder escolhido")
	check(vial.durability_left() == 1 and g.find_relic(vial.uid) != null, "a ativação gastou 1 de Durabilidade")
	check(Card.from_dict(vial.to_dict(), "relics", p).durability_left() == 1, "Durabilidade gasta sobrevive ao to_dict/from_dict")
	# the other target: an ally unit chosen by the player; the last point of Durability destroys the Ampola but the heal still lands
	var wounded := _put(g, p, "vigia_do_farol_do_norte")
	wounded.damage = 3
	var wounded_hp := wounded.hp_left()
	g.activate(p, vial.uid, wounded.uid)
	check(g.find_relic(vial.uid) == null and g.players[p]["graveyard"].has(vial), "na última Durabilidade a Ampola é destruída")
	_resolve_stack(g)
	check(wounded.hp_left() == wounded_hp + 2, "Ampola cura 2 da unidade aliada escolhida, mesmo destruída")
	# the enemy Leader and enemy units are not valid targets
	var g2 := _new_game()
	_quiet(g2)
	var p2: int = g2.active
	var jug := Card.new(g2._uid(), "garrafao_curativo", p2)
	g2._place_relic(p2, jug)
	g2.players[p2]["momentum"] = 5
	check(
		not g2.valid_targets(p2, "ally_or_own_leader").has(GameState.LEADER_UID[g2.opponent(p2)]),
		"Garrafão: Líder inimigo não é alvo",
	)
	# Garrafão Curativo is strictly better: more Durability, more healing, higher cost to play; same activation cost
	var small: Dictionary = CardDB.card("ampola_curativa")
	var big: Dictionary = CardDB.card("garrafao_curativo")
	check(
		int(big["durability"]) > int(small["durability"]) and int(big["cost"]) > int(small["cost"])
		and int(big["activated"]["effects"][0]["amount"]) > int(small["activated"]["effects"][0]["amount"])
		and int(big["activated"]["cost"]) == 1 and int(small["activated"]["cost"]) == 1,
		"Garrafão: mais Durabilidade, custo e cura que a Ampola; ativação custa 1",
	)


## Durabilidade: contador visível, gasto definido por cada carta, quebra em 0, equipamentos e efeitos "perde Durabilidade".
func _test_durability_rules() -> void:
	_tcard("teste_alvo_gelo", 0, 20, [])
	# Amuleto do Primeiro Floco: só gasta 1 de Durabilidade quando o desconto é de fato usado (o 1º feitiço glacial do turno)
	var g := _glacial_game()
	var a: int = g.active
	g.players[a]["momentum"] = 30
	var holder := _put(g, a, "teste_alvo_gelo")
	var base_hp: int = holder.hp_left()
	var amulet := Card.new(g._uid(), "amuleto_do_primeiro_floco", a)
	holder.hp += 2 # what the Equipar buff gives; attach() only records it as `granted`
	g.stack_system().attach(holder, amulet, { "hp": 2 })
	check(
		amulet.durability_left() == 3 and holder.hp_left() == base_hp + 2,
		"amuleto: entra com 3 de Durabilidade e concede +2 de Vida",
	)
	_cast_and_resolve(g, a, "avalanche")
	check(amulet.durability_left() == 2, "amuleto: o feitiço com desconto gastou 1 de Durabilidade")
	_cast_and_resolve(g, a, "avalanche")
	check(amulet.durability_left() == 2, "amuleto: o segundo feitiço do turno não tem desconto e não gasta")

	# on its last point the discounted spell wears the amulet out: it falls off and takes its +2 Vida with it
	g = _glacial_game()
	a = g.active
	g.players[a]["momentum"] = 30
	holder = _put(g, a, "teste_alvo_gelo")
	base_hp = holder.hp_left()
	amulet = Card.new(g._uid(), "amuleto_do_primeiro_floco", a)
	holder.hp += 2
	g.stack_system().attach(holder, amulet, { "hp": 2 })
	amulet.durability_used = 2
	_cast_and_resolve(g, a, "avalanche")
	check(
		holder.equipped_cards.is_empty() and g.find_unit(holder.uid) != null,
		"amuleto: sem Durabilidade ele se desfaz e a unidade fica",
	)
	check(amulet.worn_grant.is_empty(), "amuleto: a unidade perde o bônus de Vida ao quebrar")

	# efeito "perde Durabilidade" numa unidade: quebra o equipamento decorativo (1 de Durabilidade) e tira o bônus
	g = _new_game()
	_quiet(g)
	var carrier := _put(g, 0, "teste_alvo_gelo")
	var armor_before: int = carrier.armor
	var cloak := Card.new(g._uid(), "manto_da_ladainha", 0)
	carrier.armor += 1 # what the Equipar buff gives; attach() only records it as `granted`
	g.stack_system().attach(carrier, cloak, { "armor": 1 })
	check(
		cloak.durability_left() == 1 and carrier.armor == armor_before + 1,
		"equipamento só de atributos: 1 de Durabilidade decorativa e o bônus ativo",
	)
	var wear_effect := [{ "trigger": "on_enter", "action": "lose_durability", "target": "enemy_unit", "amount": 1 }]
	g._run_effect_dicts(1, wear_effect, "on_enter", carrier.uid, 0, SPELL_SOURCE)
	g.flush_events()
	check(
		carrier.equipped_cards.is_empty() and carrier.armor == armor_before and g.find_unit(carrier.uid) != null,
		"perde Durabilidade: o equipamento quebra, o bônus some e a unidade continua",
	)
	# a unit with no equipment is left alone
	g._run_effect_dicts(1, wear_effect, "on_enter", carrier.uid, 0, SPELL_SOURCE)
	g.flush_events()
	check(g.find_unit(carrier.uid) != null, "perde Durabilidade: unidade sem equipamento não sofre nada")

	# a free-standing artifact: loses points down to 0, then goes to the graveyard
	var jug := Card.new(g._uid(), "garrafao_curativo", 0)
	g._place_relic(0, jug)
	g.lose_durability(jug, 2)
	check(jug.durability_left() == 1 and g.find_relic(jug.uid) != null, "artefato: perder 2 de 3 deixa 1")
	g.lose_durability(jug, 5)
	check(g.find_relic(jug.uid) == null, "artefato: Durabilidade 0 destrói") # it leaves the field whole again, so no counter to read
	check(g.players[0]["graveyard"].has(jug), "artefato destruído por Durabilidade vai ao cemitério")

	# serialization and leaving the field: the wear is kept while on the field and forgotten once the card leaves
	var worn := Card.new(g._uid(), "urna_cochichante", 0)
	worn.durability_used = 3
	check(Card.from_dict(worn.to_dict(), "relics", 0).durability_left() == 2, "Durabilidade gasta sobrevive ao to_dict/from_dict")
	g._place_relic(0, worn)
	g.destroy_relic(worn)
	check(worn.durability_used == 0, "artefato que sai do campo volta inteiro")

	# Urna Cochichante: Ao Ativar custa 0 e gasta 1 de Durabilidade (5 no total)
	var urn_game := _new_game()
	_quiet(urn_game)
	var urn := Card.new(urn_game._uid(), "urna_cochichante", 0)
	urn_game._place_relic(0, urn)
	urn_game.flush_events()
	check(
		urn.durability_left() == 5 and int(CardDB.card("urna_cochichante")["activated"]["cost"]) == 0,
		"Urna: 5 de Durabilidade e Ao Ativar custa 0",
	)

	# Relicário de Cabeceira: cada fim de turno gasta 1 de Durabilidade no total (não 1 por efeito)
	var relic_game := _new_game()
	relic_game.active = 0
	var chapel := Card.new(relic_game._uid(), "relicario_de_cabeceira", 0, "relics")
	relic_game.players[0]["relics"].append(chapel)
	relic_game.end_turn(0)
	relic_game.flush_events()
	check(chapel.durability_left() == 3, "Relicário: um fim de turno gasta apenas 1 de Durabilidade (%d)" % chapel.durability_left())

	# Antena de Varal: gasta 1 por disparo mesmo sem causar dano
	var antenna_game := _new_game()
	antenna_game.active = 0
	var antenna := Card.new(antenna_game._uid(), "antena_de_varal", 0, "relics")
	antenna_game.players[0]["relics"].append(antenna)
	antenna_game.players[0]["momentum"] = 0
	antenna_game.end_turn(0)
	antenna_game.flush_events()
	check(antenna.durability_left() == 3, "Antena: disparou sem Momentum sobrando e mesmo assim gastou 1")

	# every non-"local" artifact has Durability, and "local" ones have none
	for card_id in CardDB.data()["cards"]:
		var data: Dictionary = CardDB.card(card_id)
		if data.get("type", "") != "artifact" or data.get("art", "") == "":
			continue # test fixtures have no art
		var is_local: bool = (data.get("subtypes", []) as Array).has("local")
		check(
			is_local == (not data.has("durability")),
			"Durabilidade: %s %s" % [card_id, "é Local e não tem" if is_local else "precisa ter"],
		)


## Machado Duas-Alvoradas: +4 ATK to the wearer, 3 damage to the enemy Leader on each of its attacks, and 1 Durability
## lost once the blows of each attack have landed (so the last attack still has the +4 ATK).
func _test_two_dawns_axe() -> void:
	_tcard("t_axe_bearer", 1, 20, [])
	CardDB.data()["cards"]["t_axe_bearer"]["keywords"] = ["ataque_duplo"]
	var g := _new_game()
	_quiet(g)
	g.players[1]["leader_hp"] = 100
	var bearer := _put(g, 0, "t_axe_bearer")
	var axe := Card.new(g._uid(), "machado_duas_alvoradas", 0)
	bearer.atk += 4 # what the Equipar buff gives; attach() only records it as `granted`
	g.stack_system().attach(bearer, axe, { "atk": 4 })
	check(axe.durability_left() == 2, "Machado: 2 de Durabilidade")
	_hit(g, bearer)
	g.flush_events()
	check(
		g.players[1]["leader_hp"] == 100 - 3 - 5,
		"Machado: o 1º ataque causa 3 ao Líder inimigo além do golpe de 1+4 (%d)" % g.players[1]["leader_hp"],
	)
	check(
		axe.durability_left() == 1 and bearer.first_equipment() == axe,
		"Machado: o 1º ataque gastou 1 de Durabilidade e ele segue equipado",
	)
	_hit(g, bearer)
	g.flush_events()
	check(
		g.players[1]["leader_hp"] == 100 - 2 * (3 + 5),
		"Machado: o último ataque ainda tem o +4 de Ataque (%d)" % g.players[1]["leader_hp"],
	)
	check(
		bearer.equipped_cards.is_empty() and bearer.atk == 1 and g.find_unit(bearer.uid) != null,
		"Machado: depois do 2º ataque ele quebra e leva o +4 de Ataque embora",
	)


func _test_artifact_subtypes() -> void:
	# Subtipos de artefato são comparáveis: filtro "subtype" nos alvos de artefato e no match do PlayRestriction
	var plain_card := {
		"name": "t_plain_artifact",
		"type": "artifact",
		"subtypes": [],
		"rarity": "common",
		"essence": "neutra",
		"cost": 1,
		"effects": [],
		"text": "",
		"flavor": "",
		"art": "",
	}
	var local_card := plain_card.duplicate(true)
	local_card["name"] = "t_local_artifact"
	local_card["subtypes"] = ["local"]
	CardDB.data()["cards"]["t_plain_artifact"] = plain_card
	CardDB.data()["cards"]["t_local_artifact"] = local_card
	var g := _new_game()
	_quiet(g)
	var enemy_plain := Card.new(g._uid(), "t_plain_artifact", 1)
	var enemy_local := Card.new(g._uid(), "t_local_artifact", 1)
	var own_local := Card.new(g._uid(), "t_local_artifact", 0)
	g._place_relic(1, enemy_plain)
	g._place_relic(1, enemy_local)
	g._place_relic(0, own_local)
	g.flush_events()
	var destroy_any := [{ "action": "destroy_artifact", "target": "enemy_artifact" }]
	var destroy_local := [{ "trigger": "on_play", "action": "destroy_artifact", "target": "enemy_artifact", "subtype": "local" }]
	check(
		g.valid_targets(0, "enemy_artifact", 0, false, destroy_any).size() == 2,
		"enemy_artifact sem subtype: qualquer artefato inimigo",
	)
	check(
		g.valid_targets(0, "enemy_artifact", 0, false, destroy_local) == [enemy_local.uid],
		"enemy_artifact com subtype local: só o Local inimigo",
	)
	check(g.valid_targets(0, "ally_artifact") == [own_local.uid], "ally_artifact: só os artefatos do próprio lado")
	check(g.valid_targets(0, "any_artifact").size() == 3, "any_artifact: artefatos dos dois lados")
	check(g.valid_targets(0, "any_artifact", 0, false, [{ "target": "any_artifact", "subtype": "equipment" }]).is_empty(), "subtype equipment não pega artefato solto")
	# a pick that stops being valid fizzles on resolution (the effect rechecks the subtype)
	g._run_effect_dicts(0, destroy_local, "on_play", enemy_plain.uid, 0)
	check(g.find_relic(enemy_plain.uid) != null, "destroy_artifact com subtype não destrói artefato de outro subtipo")
	g._run_effect_dicts(0, destroy_local, "on_play", enemy_local.uid, 0)
	check(g.find_relic(enemy_local.uid) == null, "destroy_artifact com subtype destrói o artefato daquele subtipo")
	# PlayRestriction: "não pode jogar Locais"
	var forbid_local := { "mode": "forbid", "match": { "subtype": ["local"] } }
	check(
		PlayRestriction.blocks(forbid_local, local_card) and not PlayRestriction.blocks(forbid_local, plain_card),
		"restriction subtype: barra só os Locais",
	)
	check(PlayRestriction.error_of(forbid_local, CardDB.data()["essences"]) == "", "restriction subtype local é válida")
	check(
		PlayRestriction.error_of({ "mode": "forbid", "match": { "subtype": ["nada"] } }, CardDB.data()["essences"]) != "",
		"restriction subtype desconhecido é recusado",
	)


## Campo cheio: uma permanente nova entra banindo uma permanente própria (unidade ou artefato solto).
func _test_room_banish() -> void:
	_tcard("t_room_body", 1, 1, [])
	_tcard("t_room_newcomer", 2, 2, [])
	CardDB.data()["cards"]["t_room_artifact"] = {
		"name": "t_room_artifact",
		"type": "artifact",
		"subtypes": [],
		"rarity": "common",
		"essence": "neutra",
		"cost": 1,
		"effects": [],
		"text": "",
		"flavor": "",
		"art": "",
	}
	CardDB.data()["cards"]["t_room_subito"] = CardDB.data()["cards"]["t_room_newcomer"].duplicate(true)
	CardDB.data()["cards"]["t_room_subito"]["subito"] = 1
	_tcard("t_room_trigger", 1, 1, [])

	# unit on a full field: refused without a banish pick, accepted with a valid one
	var g := _new_game()
	_quiet(g)
	g.active = 0
	g.players[0]["momentum"] = 10
	var bodies: Array = []
	for i in GameState.BOARD_LIMIT:
		bodies.append(_put(g, 0, "t_room_body"))
	var newcomer_uid := _give(g, 0, "t_room_newcomer")
	check(not g.has_free_slot(0) and g.can_play(0, newcomer_uid), "campo cheio: a unidade continua jogável se algo pode ser banido")
	check(
		g.room_banish_options(0).size() == GameState.BOARD_LIMIT,
		"campo cheio: todas as permanentes próprias são opções de banimento",
	)
	check(g.play_card(0, newcomer_uid).is_empty(), "campo cheio: jogar sem escolher o que banir é recusado")
	check(g.play_card(0, newcomer_uid, 0, 0, -1, 999999).is_empty(), "campo cheio: banir um uid que não é opção é recusado")
	var enemy_unit := _put(g, 1, "t_room_body")
	check(g.play_card(0, newcomer_uid, 0, 0, -1, enemy_unit.uid).is_empty(), "campo cheio: não dá para banir uma unidade do oponente")
	check(
		g.players[0]["hand"].size() > 0 and g.find_unit(newcomer_uid) == null and g.players[0]["momentum"] == 10,
		"campo cheio: a jogada recusada não gasta nada",
	)
	var victim: Card = bodies[2]
	check(not g.play_card(0, newcomer_uid, 0, 0, -1, victim.uid).is_empty(), "campo cheio: banir uma unidade própria abre espaço")
	_resolve_stack(g)
	check(
		g.find_unit(newcomer_uid) != null and g.players[0]["board"].size() == GameState.BOARD_LIMIT,
		"campo cheio: a nova unidade entra e o campo continua no limite",
	)
	check(
		g.players[0]["banished"].has(victim) and not g.players[0]["graveyard"].has(victim),
		"campo cheio: a unidade vai para os banidos, não para o cemitério",
	)

	# the chosen slot shifts left when the banished unit stood before it
	var shifted := _new_game()
	_quiet(shifted)
	shifted.active = 0
	shifted.players[0]["momentum"] = 10
	var shifted_bodies: Array = []
	for i in GameState.BOARD_LIMIT:
		shifted_bodies.append(_put(shifted, 0, "t_room_body"))
	var shifted_uid := _give(shifted, 0, "t_room_newcomer")
	shifted.play_card(0, shifted_uid, 0, 0, GameState.BOARD_LIMIT, shifted_bodies[0].uid)
	_resolve_stack(shifted)
	var shifted_board: Array = shifted.players[0]["board"]
	check(
		shifted_board.size() == GameState.BOARD_LIMIT and shifted_board.back().uid == shifted_uid,
		"campo cheio: banir à esquerda do espaço escolhido desloca o espaço (entra na ponta)",
	)

	# free-standing artifact on a full field, banishing another artifact (no Ao Morrer, no fall timer)
	var artifact_game := _new_game()
	_quiet(artifact_game)
	artifact_game.active = 0
	artifact_game.players[0]["momentum"] = 10
	for i in GameState.BOARD_LIMIT - 1:
		_put(artifact_game, 0, "t_room_body")
	var old_artifact := Card.new(artifact_game._uid(), "t_room_artifact", 0)
	artifact_game._place_relic(0, old_artifact)
	artifact_game.flush_events()
	check(not artifact_game.has_free_slot(0), "artefato solto ocupa espaço do campo")
	var artifact_uid := _give(artifact_game, 0, "t_room_artifact")
	check(artifact_game.play_card(0, artifact_uid).is_empty(), "campo cheio: artefato solto sem banimento é recusado")
	check(
		not artifact_game.play_card(0, artifact_uid, 0, 0, -1, old_artifact.uid).is_empty(),
		"campo cheio: artefato solto entra banindo outro artefato",
	)
	_resolve_stack(artifact_game)
	check(
		artifact_game.players[0]["banished"].has(old_artifact) and artifact_game.find_relic(old_artifact.uid) == null,
		"artefato banido sai do campo e vai para os banidos",
	)
	check(
		not artifact_game.players[0]["graveyard"].has(old_artifact)
		and not artifact_game.players[0]["relic_fall_turns"].has("t_room_artifact"),
		"artefato banido não passa pelo cemitério nem pelo contador de queda",
	)
	check(artifact_game.find_relic(artifact_uid) != null, "o novo artefato solto entra no campo")

	# a spell never needs to banish, even on a full field
	var spell_game := _new_game()
	_quiet(spell_game)
	spell_game.active = 0
	spell_game.players[0]["momentum"] = 10
	for i in GameState.BOARD_LIMIT:
		_put(spell_game, 0, "t_room_body")
	check(not spell_game.takes_field_slot(CardDB.card(SPELL_SOURCE)), "feitiço comum não ocupa espaço de campo")

	# Súbito: the summon takes a slot, so it needs the pick as well
	var subito_game := _new_game()
	_quiet(subito_game)
	subito_game.players[0]["momentum"] = 1
	subito_game.players[1]["momentum"] = 3
	for i in GameState.BOARD_LIMIT:
		_put(subito_game, 1, "t_room_body")
	var subito_uid := _give(subito_game, 1, "t_room_subito")
	subito_game.play_card(0, _give(subito_game, 0, "t_room_trigger"), 0)
	subito_game.set_auto_pass(0, false)
	check(subito_game.can_play(1, subito_uid), "Súbito com campo cheio continua jogável se algo pode ser banido")
	check(subito_game.play_card(1, subito_uid).is_empty(), "Súbito com campo cheio sem banimento é recusado")
	var subito_victim: Card = subito_game.players[1]["board"][0]
	check(
		not subito_game.play_card(1, subito_uid, 0, 0, -1, subito_victim.uid).is_empty()
		and subito_game.players[1]["banished"].has(subito_victim),
		"Súbito com campo cheio: paga banindo uma permanente",
	)

	# the Encarnação needs the pick too
	var incarnation_game := _new_game()
	_quiet(incarnation_game)
	incarnation_game.active = 0
	incarnation_game.players[0]["momentum"] = 10
	for i in GameState.BOARD_LIMIT:
		_put(incarnation_game, 0, "t_room_body")
	check(incarnation_game.can_cast_incarnation(0), "campo cheio: a Encarnação continua conjurável se algo pode ser banido")
	check(incarnation_game.cast_incarnation(0).is_empty(), "campo cheio: Encarnação sem banimento é recusada")
	var incarnation_victim: Card = incarnation_game.players[0]["board"][0]
	check(
		not incarnation_game.cast_incarnation(0, 0, -1, incarnation_victim.uid).is_empty()
		and incarnation_game.players[0]["banished"].has(incarnation_victim),
		"campo cheio: Encarnação conjurada banindo uma permanente",
	)

	# the AI never banishes its own permanents to make room
	var ai_game := _new_game()
	ai_game.active = 0
	ai_game.players[0]["hand"].clear()
	ai_game.players[0]["momentum"] = 10
	for i in GameState.BOARD_LIMIT:
		_put(ai_game, 0, "t_room_body")
	var ai_uid := _give(ai_game, 0, "t_room_newcomer")
	SimpleAI.step(ai_game, 0)
	check(
		_hand_has(ai_game, 0, ai_uid) and ai_game.players[0]["banished"].is_empty(),
		"IA: com o campo cheio não bane as próprias permanentes para jogar",
	)


func _test_death_order() -> void:
	# simultaneous deaths on both sides resolve active player first (APNAP)
	for first in 2:
		var g := _new_game()
		g.active = first
		var a := _put(g, 0, "vigia_do_farol_do_norte")
		var b := _put(g, 1, "vigia_do_farol_do_norte")
		a.damage = 1000
		b.damage = 1000
		g.check_state()
		var order: Array = []
		for e in g.flush_events():
			if e.get("type") == "death":
				order.append(int(e["player"]))
		check(order == [first, 1 - first], "mortes simultâneas: jogador da vez (%d) primeiro" % first)

	var lizard_game := _new_game()
	_quiet(lizard_game)
	var lizard := _put(lizard_game, 0, "lagartixa_de_parede")
	_kill(lizard_game, lizard)
	check(
		lizard_game.find_unit(lizard.uid) == null and _count(lizard_game, 0, "filhote_de_lagartixa") == 1,
		"Lagartixa de Parede: ao morrer invoca só 1 ficha de Filhote de Lagartixa",
	)


func _test_domain_display_order() -> void:
	# no primary domain: the JSON order never shows, everything follows CardDB.DOMAIN_ORDER
	check(CardDB.essences_of({ "essence": ["natureza", "furia"] }) == ["furia", "natureza"], "ordem fixa: Fúria antes de Natureza")
	check(
		CardDB.essences_of({ "essence": ["trevas", "devocao", "tormenta"] }) == ["tormenta", "devocao", "trevas"],
		"ordem fixa: Tormenta, Devoção, Trevas",
	)
	check(CardDB.essences_of({ "essence": ["neutra", "montanha"] }) == ["montanha", "neutra"], "ordem fixa: Neutra por último")
	check(CardDB.leader_essences({ "essences": ["montanha", "fluxo"] }) == ["fluxo", "montanha"], "ordem fixa também nos Líderes")
	var shuffled_array := ["natureza", "furia"]
	CardDB.essences_of({ "essence": shuffled_array })
	check(shuffled_array == ["natureza", "furia"], "ordenar domínios não muda o array do JSON")
	# the deck's row of domain badges is the exception: most numerous first, ties by the fixed order
	var fire_leader: String = DeckDB.get_deck("fogo")["leader"]
	var neutral_id := ""
	var fire_id := ""
	for card_id in CardDB.data()["cards"]:
		var domains := CardDB.essences_of(CardDB.card(card_id))
		if neutral_id == "" and domains == ["neutra"]:
			neutral_id = card_id
		if fire_id == "" and domains == ["furia"]:
			fire_id = card_id
	var deck_domains := DeckDB.domains_in(fire_leader, { neutral_id: 5, fire_id: 1 })
	check(deck_domains == ["neutra", "furia"], "linha de domínios do deck: o mais numeroso vem primeiro")
	deck_domains = DeckDB.domains_in(fire_leader, { neutral_id: 2, fire_id: 2 })
	check(deck_domains == ["furia", "neutra"], "linha de domínios do deck: empate segue a ordem fixa")


func _first_card_with_domains(domains: Array) -> String:
	for card_id in CardDB.data()["cards"].keys():
		if CardDB.essences_of(CardDB.card(card_id)) == domains and DeckDB.is_deckable(card_id):
			return card_id
	return ""


func _test_domain_rules() -> void:
	# a Leader's domain label must come from its own "essences", not default to neutral
	check(
		CardDB.leader_essence_names(CardDB.leader(DeckDB.get_deck("fogo")["leader"])) == String(CardDB.essence("furia")["name"]),
		"nome do domínio do Líder de fogo",
	)
	var fire_leader: String = DeckDB.get_deck("fogo")["leader"]
	var fire_card := _first_card_with_domains(["furia"])
	var water_card := _first_card_with_domains(["fluxo"])
	var storm_card := _first_card_with_domains(["tormenta"])
	var mountain_card := _first_card_with_domains(["montanha"])
	var neutral_card := _first_card_with_domains(["neutra"])
	check(
		fire_card != "" and water_card != "" and storm_card != "" and mountain_card != "" and neutral_card != "",
		"cartas de cada domínio existem para os testes",
	)
	# "só o domínio do Líder" filter and the outside tag: neutral is neither in the domain nor outside
	check(not DeckDB.is_in_leader_domain(fire_leader, neutral_card), "filtro de domínio: neutra não passa")
	check(DeckDB.is_in_leader_domain(fire_leader, fire_card), "filtro de domínio: carta do domínio passa")
	check(DeckDB.is_outside_leader_domain(fire_leader, water_card), "carta de outro domínio é 'de fora'")
	check(not DeckDB.is_outside_leader_domain(fire_leader, neutral_card), "neutra nunca é 'de fora'")
	check(not DeckDB.is_outside_leader_domain(fire_leader, fire_card), "carta do domínio não é 'de fora'")
	# a multi-domain card sharing one domain with the Leader is not outside
	check(not DeckDB.is_outside_leader_domain(fire_leader, "esther"), "Esther (Trevas + Fúria) não é de fora para Líder de Fúria")
	check(
		not DeckDB.is_outside_leader_domain(fire_leader, "lady_vultrixana"),
		"Lady Vultrixana (Fúria + Tormenta) não é de fora para Líder de Fúria",
	)
	check(
		not DeckDB.is_outside_leader_domain(fire_leader, "giripoca"),
		"Giripoca (Fluxo + Fúria + Tormenta) não é de fora para Líder de Fúria",
	)
	check(DeckDB.is_outside_leader_domain(fire_leader, "azkharon"), "Azkharon (Natureza + Fluxo) é de fora para Líder de Fúria")

	# up to 3 domains counting the Leader's; neutrals never add one
	var check_result := DeckDB.domain_check(fire_leader, { fire_card: 4, neutral_card: 20 })
	check(check_result["mode"] == "ok" and check_result["domains"] == ["furia"], "Líder de 1 domínio: só o dele + neutras é legal")
	check_result = DeckDB.domain_check(fire_leader, { fire_card: 31, neutral_card: 9, water_card: 10, storm_card: 10 })
	check(
		check_result["mode"] == "ok" and check_result["domains"] == ["furia", "fluxo", "tormenta"]
		and check_result["main_copies"] == 31,
		"31 do Líder + 2 domínios de fora + neutras é legal",
	)
	check_result = DeckDB.domain_check(fire_leader, { fire_card: 4, water_card: 4, storm_card: 1, mountain_card: 1 })
	check(check_result["mode"] == "invalid" and "domínios demais" in check_result["error"], "um quarto domínio é ilegal")
	# main domain: the cards outside it can never pass 60 - MAIN_DOMAIN_MIN
	check_result = DeckDB.domain_check(fire_leader, { fire_card: 10, water_card: 29 })
	check(check_result["mode"] == "ok", "29 cartas fora do domínio principal ainda cabem")
	check_result = DeckDB.domain_check(fire_leader, { fire_card: 10, water_card: 29, neutral_card: 1 })
	check(
		check_result["mode"] == "invalid" and "domínio principal" in check_result["error"],
		"neutra também ocupa a sobra fora do domínio principal",
	)
	# a dual card with the Leader's domain counts only as the Leader's and brings no domain
	check_result = DeckDB.domain_check(fire_leader, { fire_card: 4, "lady_vultrixana": 3, water_card: 2, mountain_card: 2 })
	check(
		check_result["mode"] == "ok" and check_result["domains"] == ["furia", "fluxo", "montanha"] and check_result["main_copies"] == 7,
		"dual com o domínio do Líder conta só como dele",
	)
	# a dual outside card needs one of its domains among the deck's
	check_result = DeckDB.domain_check(fire_leader, { fire_card: 4, "azkharon": 3, storm_card: 2 })
	check(check_result["mode"] == "ok" and (check_result["domains"] as Array).size() == 3, "dual de fora + outro domínio cabem em 3")
	check_result = DeckDB.domain_check(fire_leader, { fire_card: 4, "azkharon": 3, storm_card: 2, mountain_card: 1 })
	check(check_result["mode"] == "invalid", "dual de fora + 2 outros domínios passam de 3")

	# two-domain Leader (Drex): a card of either domain counts as main, one more domain allowed
	check_result = DeckDB.domain_check("drex", { water_card: 4, neutral_card: 20, "esther": 2, fire_card: 4 })
	check(
		check_result["mode"] == "ok" and check_result["main_copies"] == 6,
		"Líder de 2 domínios + 1 de fora é legal; duais contam como principal",
	)
	check_result = DeckDB.domain_check("drex", { water_card: 4, fire_card: 4, storm_card: 4 })
	check(
		check_result["mode"] == "invalid" and "domínios demais" in check_result["error"],
		"Líder de 2 domínios com 2 domínios de fora é ilegal",
	)

	# neutral Leader: Neutro is its own domain (2 real ones at most) and the main domain is any one
	for neutral_leader in ["vael", "saraya_kovan", "eryon", "mali_magarc"]:
		check_result = DeckDB.domain_check(neutral_leader, { fire_card: 4, water_card: 4, neutral_card: 30 })
		check(
			check_result["mode"] == "ok" and check_result["main_domains"] == ["neutra"] and check_result["main_copies"] == 30,
			"Líder neutro (%s): Neutro como principal" % neutral_leader,
		)
		check_result = DeckDB.domain_check(neutral_leader, { fire_card: 31, water_card: 15, neutral_card: 14 })
		check(
			check_result["mode"] == "ok" and check_result["main_domains"] == ["furia"],
			"Líder neutro (%s): outro domínio como principal" % neutral_leader,
		)
		check_result = DeckDB.domain_check(neutral_leader, { fire_card: 4, water_card: 4, storm_card: 1 })
		check(
			check_result["mode"] == "invalid" and "domínios demais" in check_result["error"],
			"Líder neutro (%s) não tem 3 domínios reais" % neutral_leader,
		)
		check_result = DeckDB.domain_check(neutral_leader, { fire_card: 20, water_card: 20, neutral_card: 20 })
		check(
			check_result["mode"] == "invalid" and "domínio principal" in check_result["error"],
			"Líder neutro (%s): 20-20-20 não tem principal" % neutral_leader,
		)

	# whole-deck integration: validate_cards and stats report the domain error
	var base: Dictionary = DeckDB.get_deck("fogo")["cards"].duplicate()
	check(
		DeckDB.validate_cards(fire_leader, base).filter(
			func(e):
				return "domínios demais" in e,
		).is_empty(),
		"deck pronto de fogo respeita os domínios",
	)
	var broken := base.duplicate()
	for card_id in [water_card, storm_card, mountain_card]:
		broken[card_id] = broken.get(card_id, 0) + 1
	check(
		not DeckDB.validate_cards(fire_leader, broken).filter(
			func(e):
				return "domínios demais" in e,
		).is_empty(),
		"deck com 3 domínios de fora é ilegal",
	)
	var stats_of_broken := DeckDB.stats(fire_leader, broken)
	check(
		stats_of_broken["domain_mode"] == "invalid" and stats_of_broken["domain_error"] != "",
		"stats expõe o modo e o erro de domínios",
	)


func _kill(g: GameState, c: Card) -> void:
	c.damage = 1000
	g.check_state()
	g.flush_events()


func _count(g: GameState, p: int, card_id: String) -> int:
	return g.players[p]["board"].filter(
		func(c: Card):
			return c.card_id == card_id,
	).size()


func _test_obscura() -> void:
	var g := _obscura_game()
	check(g.players[0]["leader_id"] == "jeff", "deck obscura tem o Jeff como Líder")
	g.players[0]["passive_used"] = true # silence the Leader passive: it has its own test below
	var deck_before: int = g.players[0]["deck"].size()
	# Necrófago: hiena zumbi 0 custo 3/2, no mill any more
	var nec := _put(g, 0, "necrofago_espectral")
	check(
		g.players[0]["deck"].size() == deck_before and g.players[0]["graveyard"].is_empty(),
		"necrófago não manda mais o topo do deck ao cemitério",
	)
	check(
		g.atk_of(nec) == 3 and g.hp_left(nec) == 2 and CardDB.card("necrofago_espectral")["tribe"] == ["morto_vivo", "fera"],
		"necrófago é uma hiena zumbi 3/2",
	)
	# Replicador summons one copy of itself without the effect (no chain)
	var repl := _put(g, 0, "replicador_maldito")
	check(_count(g, 0, "replicador_maldito") == 1, "replicador não invoca ao entrar")
	_kill(g, repl)
	check(_count(g, 0, "replicador_maldito") == 1, "replicador invoca uma cópia ao morrer")
	var copies: Array = g.players[0]["board"].filter(
		func(c: Card):
			return c.card_id == "replicador_maldito" and g.card_of(c)["effects"].is_empty(),
	)
	check(copies.size() == 1, "a cópia não tem o efeito")
	# Revivente returns at the end of the following turn, as a new instance
	var revival_game := _obscura_game()
	_put(revival_game, 0, "revivente_eterno")
	for i in 3:
		var cur: Array = revival_game.players[0]["board"].filter(
			func(c: Card):
				return c.card_id == "revivente_eterno",
		)
		if cur.size() != 1:
			check(false, "revivente está em campo (morte %d)" % i)
			break
		var old_uid: int = cur[0].uid
		_kill(revival_game, cur[0])
		check(_count(revival_game, 0, "revivente_eterno") == 0, "revivente não volta imediatamente (morte %d)" % i)
		if i == 0 and not revival_game.players[0]["graveyard"].is_empty():
			var waiting: Card = revival_game.players[0]["graveyard"].back()
			var restored := Card.from_dict(waiting.to_dict(), "graveyard", 0)
			check(
				restored.pending_self_revive_turn == revival_game.turn + 1
				and restored.pending_self_revive_atk == 3 and restored.pending_self_revive_hp == 2,
				"retorno pendente persiste no snapshot",
			)
		revival_game.end_turn(revival_game.active)
		check(_count(revival_game, 0, "revivente_eterno") == 0, "revivente espera o fim do turno da morte (morte %d)" % i)
		revival_game.end_turn(revival_game.active)
		var back: Array = revival_game.players[0]["board"].filter(
			func(c: Card):
				return c.card_id == "revivente_eterno",
		)
		check(
			back.size() == 1 and back[0].uid != old_uid and revival_game.atk_of(back[0]) == 3 and revival_game.hp_left(back[0]) == 2,
			"revivente volta sempre, como nova instância",
		)
	check(
		not revival_game.players[0]["graveyard"].any(
			func(e):
				return e["card_id"] == "revivente_eterno",
		),
		"revivente em campo não fica no cemitério",
	)
	var full_board_game := _obscura_game()
	_kill(full_board_game, _put(full_board_game, 0, "revivente_eterno"))
	while full_board_game.players[0]["board"].size() < GameState.BOARD_LIMIT:
		_put(full_board_game, 0, "esqueleto_guerreiro")
	full_board_game.end_turn(full_board_game.active)
	full_board_game.end_turn(full_board_game.active)
	check(
		_count(full_board_game, 0, "revivente_eterno") == 0
		and full_board_game.players[0]["graveyard"].any(
			func(c: Card):
				return c.card_id == "revivente_eterno" and c.pending_self_revive_turn == 0,
		),
		"revivente não retorna se o campo estiver cheio no prazo",
	)
	# Fênix: back with -2/-2 of what it had; stops at 0
	var fen := _put(g, 0, "fenix_da_chama_profana")
	_kill(g, fen)
	var fb: Array = g.players[0]["board"].filter(
		func(c: Card):
			return c.card_id == "fenix_da_chama_profana",
	)
	check(fb.size() == 1 and g.atk_of(fb[0]) == 2 and g.hp_left(fb[0]) == 2, "fênix 4/4 volta com -2/-2 (2/2)")
	_kill(g, fb[0])
	check(_count(g, 0, "fenix_da_chama_profana") == 0, "fênix com 0 de ataque ou vida não volta")
	check(
		g.players[0]["graveyard"].any(
			func(e):
				return e["card_id"] == "fenix_da_chama_profana",
		),
		"fênix acaba no cemitério",
	)
	# Titânico: 5/6 Roubo de Vida, no Voo, mill 2
	var gy: int = g.players[0]["graveyard"].size()
	var dk: int = g.players[0]["deck"].size()
	var tit := _put(g, 0, "titanico_morcegalma")
	check(
		g.atk_of(tit) == 5 and g.hp_left(tit) == 6 and g.has_kw(tit, "roubo_de_vida") and not g.has_kw(tit, "voo"),
		"titânico 5/6 Roubo de Vida sem Voo",
	)
	check(g.players[0]["deck"].size() == dk - 2 and g.players[0]["graveyard"].size() == gy + 2, "titânico mói 2")
	# Necromante revives a unit of cost <= 3 (seeded, so it does not depend on what the mill happened to hit)
	g.players[0]["graveyard"].clear()
	g.players[0]["graveyard"].append(Card.new(g._uid(), "esqueleto_guerreiro", 0, "graveyard"))
	gy = g.players[0]["graveyard"].size()
	_put(g, 0, "o_espiritomante")
	check(g.players[0]["graveyard"].size() == gy - 1, "necromante reviveu do cemitério")
	# the revived skeleton has Provocação and would trigger an "enter tapped?" question that blocks later plays: tests tap by hand
	g.pending_tap.clear()
	# Colheita de Almas: sacrifice -> 4 damage to the enemy leader
	var foe: int = g.players[1]["leader_hp"]
	var fodder := _put(g, 0, "esqueleto_guerreiro")
	var spell := _give(g, 0, "colheita_de_almas")
	g.players[0]["momentum"] = 10
	g.play_card(0, spell, fodder.uid)
	g.flush_events()
	check(g.players[1]["leader_hp"] == foe - 4 and g.find_unit(fodder.uid) == null, "colheita: sacrifica e causa 4")
	# Alexa Primordial: Ao Entrar heals every damaged ally fully
	_tcard("t_sturdy", 1, 4, []) # the Ao Entrar now waits on the stack, so a 1-life unit with 1 damage would die before the heal
	var hurt := _put(g, 0, "t_sturdy")
	hurt.damage = 1
	g.players[0]["momentum"] = 10
	var alx := _give(g, 0, "alexa_neruvya_primordial")
	g.play_card(0, alx, 0)
	_resolve_stack(g)
	check(hurt.damage == 0, "alexa primordial cura todos os aliados")
	# Alexa transforms into the Primordial in place: 8 Momentum, off the stack, Ao Entrar fires
	var tf_hurt := _put(g, 0, "esqueleto_guerreiro")
	tf_hurt.damage = 1
	var tf := _put(g, 0, "alexa_neruvya")
	g.players[0]["momentum"] = 7
	g.players[0]["battery"] = 0
	check(not g.can_transform(0, tf.uid), "transformar exige 8 de Momentum")
	g.players[0]["momentum"] = 8
	g.transform(0, tf.uid)
	g.flush_events()
	check(
		tf.card_id == "alexa_neruvya_primordial" and tf.atk == 7 and g.has_kw(tf, "sobrepujanca") and g.stack.is_empty(),
		"alexa vira a Primordial sem usar a pilha",
	)
	check(tf_hurt.damage == 0 and g.players[0]["momentum"] == 0, "transformar paga 8 e dispara o Ao Entrar")
	check(not g.can_transform(0, tf.uid), "a Primordial não transforma de novo")
	# Alexa Neruvya Mar-Mãe: o Ao Entrar dá -2/-2 permanente e o piso de Vida 1 impede a morte por esse efeito
	_tcard("t_floor_big", 4, 5, [])
	_tcard("t_floor_small", 3, 2, [])
	_tcard("t_mar_ally", 2, 2, [])
	var g_big := _new_game()
	var floor_big := _put(g_big, 1, "t_floor_big")
	g_big.players[0]["momentum"] = 10
	_play_aimed(g_big, 0, "alexa_neruvya_mar_mae", floor_big.uid)
	check(
		floor_big.atk_total() == 2 and floor_big.hp_left() == 3,
		"Mar-Mãe: Ao Entrar dá -2/-2 (%d/%d)" % [floor_big.atk_total(), floor_big.hp_left()],
	)
	var g_floor := _new_game()
	g_floor.players[0]["momentum"] = 10
	var floor_small := _put(g_floor, 1, "t_floor_small")
	_play_aimed(g_floor, 0, "alexa_neruvya_mar_mae", floor_small.uid)
	check(
		floor_small.atk_total() == 1 and floor_small.hp_left() == 1 and floor_small.zone == "board",
		"Mar-Mãe: o piso deixa a Vida em 1 em vez de matar",
	)
	# o -2/-2 é permanente: continua depois do fim do turno
	g_floor.end_turn(0)
	check(floor_small.atk_total() == 1 and floor_small.hp_left() == 1, "Mar-Mãe: o -2/-2 do Ao Entrar não some no fim do turno")
	# Ao Ativar: o Escudo Mágico em outra unidade aliada dura até o fim do próximo turno
	var g_mar_mae := _new_game()
	var mar_mae := _put(g_mar_mae, 0, "alexa_neruvya_mar_mae")
	var shield_ally := _put(g_mar_mae, 0, "t_mar_ally")
	g_mar_mae.players[0]["momentum"] = 10
	g_mar_mae.activate(0, mar_mae.uid, shield_ally.uid)
	_resolve_stack(g_mar_mae)
	check(g_mar_mae.has_kw(shield_ally, "escudo_magico"), "Mar-Mãe: Ao Ativar concede Escudo Mágico a outra unidade aliada")
	g_mar_mae.end_turn(0)
	check(g_mar_mae.has_kw(shield_ally, "escudo_magico"), "Mar-Mãe: o Escudo Mágico sobrevive ao fim do turno atual")
	g_mar_mae.end_turn(1)
	check(not g_mar_mae.has_kw(shield_ally, "escudo_magico"), "Mar-Mãe: o Escudo Mágico some no fim do próximo turno")
	# Yuki's Ao Ativar: goes on the stack (Rápido), +2/+2 temporary, once per turn
	var yk := _put(g, 0, "yuki")
	g.players[0]["momentum"] = 4
	g.players[0]["battery"] = 0
	check(g.can_activate(0, yk.uid), "yuki pode ativar")
	g.auto_pass[1] = false # keep the response window open
	g.activate(0, yk.uid)
	g.flush_events()
	check(g.stack.size() == 1 and g.stack[0]["kind"] == "unit_ability" and g.priority == 1, "ao ativar vai para a pilha")
	g.pass_priority(1)
	g.flush_events()
	g.auto_pass[1] = true
	check(
		g.stack.is_empty() and g.atk_of(yk) == 4 and g.hp_left(yk) == 4 and g.players[0]["momentum"] == 1,
		"yuki ganha +2/+2 temporário",
	)
	check(not g.can_activate(0, yk.uid), "ao ativar da yuki é 1x por turno")
	# the temporary Vida absorbs damage while it lasts; when it leaves, it takes that much damage with it
	var tg := _new_game()
	var temp_unit := _put(tg, 0, "yuki")
	temp_unit.temp_hp = 2
	temp_unit.temp_atk = 2
	temp_unit.damage = 3
	check(tg.hp_left(temp_unit) == 1, "vida temporária absorve dano")
	tg.end_turn(0)
	check(
		temp_unit.temp_hp == 0 and temp_unit.temp_atk == 0 and temp_unit.damage == 1 and tg.atk_of(temp_unit) == 2,
		"+2/+2 temporário some no fim do turno (fica só o dano além dele)",
	)
	# Afogar: rápido, destroys any chosen unit, even one's own, ignoring Escudo
	var af_t := _put(g, 1, "jeff")
	af_t.shield = true
	var af_own := _put(g, 0, "esqueleto_guerreiro")
	g.players[0]["momentum"] = 12
	var af1 := _give(g, 0, "afogar")
	g.play_card(0, af1, af_t.uid)
	g._resolve_stack()
	var af2 := _give(g, 0, "afogar")
	g.play_card(0, af2, af_own.uid)
	g._resolve_stack()
	g.flush_events()
	check(g.find_unit(af_t.uid) == null and g.find_unit(af_own.uid) == null, "afogar destrói a unidade escolhida, inclusive a própria")
	var af_ind := _put(g, 1, "jeff")
	af_ind.keywords.append("indestrutivel")
	var af3 := _give(g, 0, "afogar")
	g.players[0]["momentum"] = 10
	g.play_card(0, af3, af_ind.uid)
	g._resolve_stack()
	g.flush_events()
	check(not g.find_unit(af_ind.uid) == null, "afogar não destrói Indestrutível")
	_kill(g, af_ind)
	# Equipment: an artifact attached under the unit; dies with it
	var holder := _put(g, 0, "rato_do_ossuario")
	var eqid := _give(g, 0, "manoplas_incandescentes")
	g.players[0]["momentum"] = 10
	var atk0: int = holder.atk
	g.play_card(0, eqid, holder.uid)
	g._resolve_stack()
	g.flush_events()
	check(
		CardDB.is_equipment(CardDB.card("manoplas_incandescentes")) and CardDB.is_artifact(CardDB.card("manoplas_incandescentes")),
		"equipamento é artefato",
	)
	check(
		holder.first_equipment().card_id == "manoplas_incandescentes" and holder.atk == atk0 + 3,
		"equipamento anexado e buff aplicado",
	)
	# equipping an already equipped unit returns the old equipment to the hand (it does not go to the graveyard)
	var second_equipment_uid := _give(g, 0, "manoplas_incandescentes")
	var first_equipment: Card = holder.first_equipment()
	g.players[0]["momentum"] = 10
	var graveyard_before_swap: int = g.players[0]["graveyard"].size()
	g.play_card(0, second_equipment_uid, holder.uid)
	g._resolve_stack()
	g.flush_events()
	check(
		holder.first_equipment() != first_equipment
		and holder.first_equipment().uid == second_equipment_uid and holder.equipped_cards.size() == 1,
		"reequipar: a unidade passa a usar o novo equipamento",
	)
	check(
		g.players[0]["hand"].has(first_equipment) and first_equipment.zone == "hand",
		"reequipar: o equipamento anterior volta para a mão",
	)
	check(g.players[0]["graveyard"].size() == graveyard_before_swap, "reequipar: o equipamento anterior não vai ao cemitério")
	check(holder.atk == atk0 + 3, "reequipar: o bônus do equipamento anterior sai da unidade (só o do novo vale)")
	# Equipment buffs belong to the equipment: swapping takes back Vida and keywords, and never kills the unit
	var swap_unit := _put(g, 0, "rato_do_ossuario")
	var swap_base_hp: int = swap_unit.hp
	var swap_base_keywords: Array = swap_unit.keywords.duplicate()
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "pingente_das_ondas"), swap_unit.uid)
	g._resolve_stack()
	g.flush_events()
	check(swap_unit.hp == swap_base_hp + 1 and swap_unit.keywords.has("roubo_de_vida"), "equipamento dá +1 Vida e Roubo de Vida")
	swap_unit.damage = swap_unit.hp - 1 # one Vida left
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "manoplas_incandescentes"), swap_unit.uid)
	g._resolve_stack()
	g.flush_events()
	check(g.find_unit(swap_unit.uid) != null, "perder a Vida do equipamento não mata a unidade")
	check(swap_unit.hp_left() == 1, "a unidade fica com 1 de Vida quando perder o equipamento a mataria")
	check(
		swap_unit.hp == swap_base_hp and swap_unit.keywords == swap_base_keywords,
		"trocar o equipamento remove a Vida e o Roubo de Vida dele",
	)
	var gy0: int = g.players[0]["graveyard"].size()
	_kill(g, holder)
	var gy_ids: Array = g.players[0]["graveyard"].map(
		func(e):
			return e["card_id"],
	)
	check(
		g.players[0]["graveyard"].size() == gy0 + 2 and gy_ids.has("manoplas_incandescentes"),
		"equipamento vai ao cemitério com a unidade",
	)
	# Julgamento da Era Afogada: destroys every unit on both sides, whatever its size
	var jeff := _put(g, 1, "jeff")
	jeff.shield = true
	jeff.keywords.append("indestrutivel")
	var mine := _put(g, 0, "esqueleto_guerreiro")
	var jul := _give(g, 0, "julgamento_da_era_afogada")
	g.players[0]["momentum"] = 10
	g.play_card(0, jul, 0)
	g._resolve_stack()
	g.flush_events()
	check(
		not g.find_unit(jeff.uid) == null and g.find_unit(mine.uid) == null,
		"julgamento destrói todas as unidades, exceto Indestrutível",
	)
	# damage is always 0 against Indestrutível and does not consume its shield
	var dmg_dealt: int = g.deal_damage(jeff.uid, 50, null)
	check(
		dmg_dealt == 0 and g.find_unit(jeff.uid).damage == 0 and g.find_unit(jeff.uid).shield,
		"dano contra Indestrutível é sempre 0",
	)
	_kill(g, jeff)
	# Tributo ao Abismo: sacrifice -> mill 3 -> pick one of those 3 from the graveyard
	var ex_fodder := _put(g, 0, "esqueleto_guerreiro")
	var ex := _give(g, 0, "tributo_ao_abismo")
	g.players[0]["momentum"] = 10
	var ex_deck: int = g.players[0]["deck"].size()
	var ex_hand: int = g.players[0]["hand"].size()
	g.play_card(0, ex, ex_fodder.uid)
	g.flush_events()
	check(
		g.phase == "search" and g.pending_search.get("grave", false) and g.pending_search["cards"].size() == 3,
		"tributo oferece as 3 cartas moídas",
	)
	check(g.players[0]["deck"].size() == ex_deck - 3, "tributo moeu 3")
	var ex_pick: Dictionary = g.pending_search["cards"][1]
	var ex_grave: int = g.players[0]["graveyard"].size()
	check(not g.choose_search(0, int(ex_pick["uid"])).is_empty(), "tributo: escolha aceita")
	check(g.phase != "search" and g.players[0]["graveyard"].size() == ex_grave - 1, "tributo: a carta sai do cemitério")
	check(
		g.players[0]["hand"].size() == ex_hand - 1 + 1 and g._hand_card(0, int(ex_pick["uid"])) != null,
		"tributo: a carta vai à mão",
	)


func _test_fatigue() -> void:
	var g := _new_game()
	_quiet(g)
	g.players[0]["deck"].clear()
	var hp: int = g.players[0]["leader_hp"]
	var hits: Array = []
	for i in 3:
		g._draw(0, 1)
		hits.append(hp - g.players[0]["leader_hp"])
		hp = g.players[0]["leader_hp"]
	check(hits == [2, 4, 8] and g.fatigue_next(0) == 16, "fadiga dobra: 2, 4, 8, depois 16")


## Jeff's Ao Morrer carries "keeps_incarnation": as the Encarnação he waits in the graveyard and comes back as the Encarnação.
func _test_jeff_incarnation_revives() -> void:
	check(CardDB.card("jeff").get("max_copies", 3) == 1, "jeff: Única (max_copies 1)")
	var g := _obscura_game()
	_quiet(g)
	g.players[0]["passive_used"] = true
	var state: Dictionary = g.players[0]["incarnation"]
	check(state["card_id"] == "jeff", "jeff: é a Encarnação do Líder Obscura")
	g.players[0]["momentum"] = 10
	g.cast_incarnation(0)
	if g.phase == "enter_target":
		g.choose_enter_target(0, 0)
	if g.summon_window:
		g.pass_priority(1)
	var old_uid: int = g.players[0]["board"].back().uid
	_kill(g, g.players[0]["board"].back())
	check(_count(g, 0, "jeff") == 0 and not state["in_zone"], "jeff Encarnação: morto, espera no cemitério e não volta ao Santuário")
	check(not g.can_cast_incarnation(0), "jeff Encarnação: não pode ser conjurado de novo enquanto espera")
	g.end_turn(g.active)
	g.end_turn(g.active)
	var back: Array = g.players[0]["board"].filter(
		func(c: Card):
			return c.card_id == "jeff",
	)
	check(back.size() == 1 and back[0].uid != old_uid and back[0].incarnation, "jeff Encarnação: volta ao campo como Encarnação")
	check(
		not g.players[0]["graveyard"].any(
			func(c: Card):
				return c.card_id == "jeff",
		),
		"jeff Encarnação: não fica no cemitério depois de voltar",
	)
	# the base stats it comes back with are those it died with (lasting growth not counted twice)
	check(
		g.atk_of(back[0]) >= 2 and g.hp_left(back[0]) >= 2,
		"jeff Encarnação: volta com Ataque e Vida válidos (%d/%d)" % [g.atk_of(back[0]), g.hp_left(back[0])],
	)
	# banished from the field: no revive, ordinary Encarnação rule (back to the Santuário)
	g.banish_unit(back[0])
	check(state["in_zone"] and g.players[0]["banished"].is_empty(), "jeff Encarnação: banido volta ao Santuário")
	# a revive that finds the field full sends him home instead of stranding him in the graveyard
	var full_game := _obscura_game()
	_quiet(full_game)
	full_game.players[0]["passive_used"] = true
	var full_state: Dictionary = full_game.players[0]["incarnation"]
	full_game.players[0]["momentum"] = 10
	full_game.cast_incarnation(0)
	if full_game.phase == "enter_target":
		full_game.choose_enter_target(0, 0)
	if full_game.summon_window:
		full_game.pass_priority(1)
	_kill(full_game, full_game.players[0]["board"].back())
	while full_game.players[0]["board"].size() < GameState.BOARD_LIMIT:
		_put(full_game, 0, "esqueleto_guerreiro")
	full_game.end_turn(full_game.active)
	full_game.end_turn(full_game.active)
	check(
		full_state["in_zone"]
		and not full_game.players[0]["graveyard"].any(
			func(c: Card):
				return c.card_id == "jeff",
		),
		"jeff Encarnação: campo cheio no retorno, vai para o Santuário",
	)


func _test_incarnation_retire() -> void:
	var g := _new_game()
	_quiet(g)
	var l: Dictionary = g.players[0]["incarnation"]
	g.players[0]["momentum"] = 10
	g.cast_incarnation(0)
	if g.phase == "enter_target":
		g.choose_enter_target(0, 0)
	if g.summon_window:
		g.pass_priority(1)
	var u: Card = g.players[0]["board"].back()
	u.damage = 999
	g.check_state()
	check(l["in_zone"] and not l.get("retired", false), "encarnação: morte com custo pagável volta ao Santuário")
	g.players[0]["momentum"] = 10
	l["casts"] = 10
	l["in_zone"] = false
	g._summon(0, Card.new(g._uid(), l["card_id"], 0), true, 0)
	g.players[0]["board"].back().damage = 999
	var deck_n: int = g.players[0]["deck"].size()
	g.check_state()
	var bottom: Card = g.players[0]["deck"][0]
	check(l["retired"] and not l["in_zone"] and not g.can_cast_incarnation(0), "encarnação: custo acima de 10 aposenta")
	check(g.players[0]["deck"].size() == deck_n + 1 and bottom.card_id == l["card_id"], "encarnação: vai para o fundo do deck")
	g.players[0]["deck"].erase(bottom)
	g.players[0]["hand"].append(bottom)
	g.players[0]["momentum"] = 10
	check(g.can_play(0, bottom.uid), "encarnação aposentada: jogável da mão pelo custo normal")

	# banishing the Encarnação behaves like its death: back to the Santuário while the next cast is payable
	var banish_game := _new_game()
	_quiet(banish_game)
	var banish_incarnation_state: Dictionary = banish_game.players[0]["incarnation"]
	banish_game.players[0]["momentum"] = 10
	banish_game.cast_incarnation(0)
	if banish_game.phase == "enter_target":
		banish_game.choose_enter_target(0, 0)
	if banish_game.summon_window:
		banish_game.pass_priority(1)
	banish_game.banish_unit(banish_game.players[0]["board"].back())
	check(
		banish_incarnation_state["in_zone"] and not banish_incarnation_state.get("retired", false)
		and banish_game.players[0]["banished"].is_empty(),
		"encarnação: banida volta ao Santuário",
	)
	# ...and retires when the next cast would pass the Momentum cap, just like a death
	banish_incarnation_state["casts"] = 10
	banish_incarnation_state["in_zone"] = false
	banish_game._summon(0, Card.new(banish_game._uid(), banish_incarnation_state["card_id"], 0), true, 0)
	banish_game.banish_unit(banish_game.players[0]["board"].back())
	check(
		banish_incarnation_state["retired"] and not banish_incarnation_state["in_zone"],
		"encarnação: banida com custo acima de 10 aposenta",
	)

	# the Encarnação CAN return to hand (any return-to-hand effect); it only goes back to the Santuário
	# when it would go to the graveyard or be banished. Legendary RARITY has nothing to do with it.
	var bounce_game := _new_game()
	_quiet(bounce_game)
	var bounce_state: Dictionary = bounce_game.players[0]["incarnation"]
	bounce_game.players[0]["momentum"] = 10
	bounce_game.cast_incarnation(0)
	if bounce_game.phase == "enter_target":
		bounce_game.choose_enter_target(0, 0)
	if bounce_game.summon_window:
		bounce_game.pass_priority(1)
	var incarnation_unit: Card = bounce_game.players[0]["board"].back()
	var cost_with_tax: int = bounce_game.incarnation_cost(0)
	check(
		bounce_game.return_to_hand(incarnation_unit) and bounce_game.players[0]["hand"].has(incarnation_unit),
		"encarnação: pode voltar para a mão por um efeito de devolver",
	)
	check(
		incarnation_unit.incarnation and not bounce_state["in_zone"] and bounce_game.incarnation_in_hand(0),
		"encarnação: na mão continua sendo a Encarnação e não está no Santuário",
	)
	bounce_game.players[0]["momentum"] = 10
	check(bounce_game.can_play(0, incarnation_unit.uid), "encarnação na mão: pode ser jogada de lá")
	bounce_game.play_card(0, incarnation_unit.uid)
	if bounce_game.phase == "enter_target":
		bounce_game.choose_enter_target(0, 0)
	if bounce_game.summon_window:
		bounce_game.pass_priority(1)
	check(
		incarnation_unit.zone == "board" and incarnation_unit.incarnation and int(bounce_state["casts"]) == 1,
		"encarnação jogada da mão: custo normal, sem contar como nova conjuração",
	)
	check(bounce_game.incarnation_cost(0) == cost_with_tax, "encarnação jogada da mão: a taxa do Santuário não muda")
	incarnation_unit.damage = 999
	bounce_game.check_state()
	check(
		bounce_state["in_zone"] and bounce_game.players[0]["graveyard"].is_empty(),
		"encarnação: morrer depois de voltar da mão leva ao Santuário",
	)
	# discarded or banished from the hand, it also goes to the Santuário instead of the graveyard / banished zone
	for destination in ["graveyard", "banished"]:
		var hand_game := _new_game()
		_quiet(hand_game)
		var hand_state: Dictionary = hand_game.players[0]["incarnation"]
		var hand_copy := Card.new(hand_game._uid(), hand_state["card_id"], 0, "hand")
		hand_copy.incarnation = true
		hand_state["in_zone"] = false
		hand_game.players[0]["hand"].append(hand_copy)
		hand_game.players[0]["hand"].erase(hand_copy)
		hand_game.players[0][destination].append(hand_copy)
		hand_game._move(hand_copy, destination)
		check(
			hand_state["in_zone"] and hand_game.players[0]["graveyard"].is_empty() and hand_game.players[0]["banished"].is_empty(),
			"encarnação na mão (%s): volta ao Santuário, não ao cemitério nem aos banidos" % destination,
		)
	# a token that would return to hand is deleted from the game
	_tcard("t_incarnation_token", 1, 1, [])
	CardDB.data()["cards"]["t_incarnation_token"]["token"] = true
	var token_game := _new_game()
	_quiet(token_game)
	var token_card := _put(token_game, 0, "t_incarnation_token")
	var token_hand_before: int = token_game.players[0]["hand"].size()
	check(
		not token_game.return_to_hand(token_card) and token_game.find_unit(token_card.uid) == null
		and token_game.players[0]["hand"].size() == token_hand_before,
		"ficha: se fosse voltar para a mão, é apagada do jogo",
	)


func _test_enter_target() -> void:
	var g := _new_game()
	_quiet(g)
	var foe := _put(g, 1, "esqueleto_guerreiro")
	g.players[0]["momentum"] = 10
	var vul := _give(g, 0, "vulnara")
	g.play_card(0, vul, foe.uid) # a target given with the play is ignored: it is picked on the board
	check(
		g.phase == "enter_target" and not g.find_unit(vul) == null and g.decider() == 0,
		"ao entrar: unidade entra antes de escolher o alvo",
	)
	check(g.find_unit(foe.uid).damage == 0 and not g.summon_window, "ao entrar: nada resolve antes da escolha")
	check(g.choose_enter_target(0, vul).is_empty(), "ao entrar: alvo inválido recusado")
	g.choose_enter_target(0, foe.uid)
	check(g.phase == "main" and g.find_unit(foe.uid) == null, "ao entrar: dano no alvo escolhido")
	if g.summon_window:
		g.pass_priority(1)
	var foe2 := _put(g, 1, "esqueleto_guerreiro")
	var ner := _give(g, 0, "neraqa")
	g.play_card(0, ner)
	var neraqa_targets := g.valid_targets(0, g.pending_enter["spec"], ner)
	check(not neraqa_targets.has(ner) and neraqa_targets.has(vul), "neraqa: só outra unidade aliada, nunca ela mesma")
	g.choose_enter_target(0, 0)
	check(g.phase == "main" and not g.find_unit(ner).magic_shield, "ao entrar recusado: sem efeito")
	check(g.find_unit(foe2.uid).damage == 0, "ao entrar recusado: nada acontece")
	# the unit itself as the only possible target is no real choice: no prompt, it is the target
	var lone := _new_game()
	_quiet(lone)
	lone.players[0]["momentum"] = 10
	var myrra := _give(lone, 0, "myrra")
	lone.play_card(0, myrra)
	check(
		lone.phase != "enter_target" and lone.atk_of(lone.find_unit(myrra)) == 5,
		"Myrra sozinha no tabuleiro: não pede alvo e ganha o +1",
	)
	if lone.summon_window:
		lone.pass_priority(1)
	var myrra_ally := _give(lone, 0, "myrra")
	lone.play_card(0, myrra_ally)
	check(lone.phase == "enter_target", "Myrra com outra unidade aliada: pede alvo")
	_test_effect_entry_queue()


## Units that enter by an effect ask their Ao Entrar target like a hand play, one at a time in entry order,
## and each Ao Entrar goes on the stack (answerable, not counterable) before the next one is asked.
func _test_effect_entry_queue() -> void:
	_tcard("t_queue_enter", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "enemy_unit", "amount": 2 }])
	_tcard("t_queue_foe", 0, 2, [])
	_tspell("t_queue_summon_two", "lento", [{ "trigger": "on_play", "action": "summon", "target": "none", "card": "t_queue_enter", "count": 2 }])
	_tspell("t_queue_summon_one", "lento", [{ "trigger": "on_play", "action": "summon", "target": "none", "card": "t_queue_enter" }])

	var g := _new_game()
	_quiet(g)
	g.set_auto_pass(0, false)
	g.set_auto_pass(1, false)
	var first_foe := _put(g, 1, "t_queue_foe")
	var second_foe := _put(g, 1, "t_queue_foe")
	g.play_card(0, _give(g, 0, "t_queue_summon_two"))
	for guard in 6:
		if g.phase == "enter_target" or g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	check(g.phase == "enter_target" and g.decider() == 0, "entrada por efeito: o controlador escolhe o alvo do Ao Entrar")
	var first_uid: int = int(g.pending_enter["uid"])
	g.choose_enter_target(0, first_foe.uid)
	check(
		g.stack.size() == 1 and g.stack[0]["kind"] == "enter_trigger" and g.priority == 1,
		"entrada por efeito: o Ao Entrar vai para a pilha e o oponente tem prioridade",
	)
	check(g.valid_targets(1, "enemy_stack").is_empty(), "entrada por efeito: o Ao Entrar não pode ser anulado")
	check(g.phase != "enter_target", "entrada por efeito: a segunda unidade espera o primeiro Ao Entrar resolver")
	for guard in 6:
		if g.phase == "enter_target" or g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	check(g.find_unit(first_foe.uid) == null, "entrada por efeito: o primeiro Ao Entrar resolveu")
	check(g.phase == "enter_target" and int(g.pending_enter["uid"]) != first_uid, "entrada por efeito: depois a segunda unidade escolhe")
	var second_options := g.valid_targets(0, g.pending_enter["spec"], int(g.pending_enter["uid"]))
	check(second_options == [second_foe.uid], "entrada por efeito: alvos calculados na vez dela (o primeiro alvo já morreu)")
	g.choose_enter_target(0, second_foe.uid)
	_resolve_stack(g)
	check(g.find_unit(second_foe.uid) == null and g.phase == "main" and g.entering_queue.is_empty(), "entrada por efeito: fila vazia")

	# no valid target: nothing is asked, the turn goes on
	var empty := _new_game()
	_quiet(empty)
	empty.play_card(0, _give(empty, 0, "t_queue_summon_one"))
	_resolve_stack(empty)
	check(
		empty.phase == "main" and empty.entering_queue.is_empty() and empty.players[0]["board"].size() == 1,
		"entrada por efeito sem alvo válido: não pede nada",
	)


func _test_bounce_permanent_buffs() -> void:
	_tcard("t_persistent_bounce", 3, 4, [])
	var g := _new_game()
	var p: int = g.active
	var unit := _put(g, p, "t_persistent_bounce")
	var permanent_buff: Effect = EffectRegistry.parse_list(
		[{ "action": "buff", "target": "ally_unit", "atk": 2, "hp": 3, "armor": 1, "keywords": ["roubo_de_vida"] }]
	)[0]
	permanent_buff.apply(EffectContext.new(g, p, ""), unit.uid)
	var temporary_buff: Effect = EffectRegistry.parse_list([{ "action": "buff", "target": "ally_unit", "atk": 4, "temp": true }])[0]
	temporary_buff.apply(EffectContext.new(g, p, ""), unit.uid)
	unit.bonus_atk = 6 # a Constante is recomputed from its source, not retained on the card
	unit.bonus_hp = 2
	unit.has_bonus = true
	unit.shield = true
	unit.atk += 3
	var equipment := Card.new(g._uid(), "manoplas_incandescentes", p, "equipped")
	unit.equipped_cards.append(equipment)
	equipment.worn_grant = { "atk": 3, "shield": true }

	check(g.return_to_hand(unit), "devolver unidade fortalecida à mão")
	check(g.players[p]["hand"].has(equipment) and equipment.zone == "hand", "equipamento volta separado à mão")
	check(
		unit.permanent_buffs.get("atk", 0) == 2 and unit.permanent_buffs.get("hp", 0) == 3,
		"fortalecimentos permanentes próprios são guardados",
	)
	check(
		unit.permanent_buffs.get("armor", 0) == 1 and unit.permanent_buffs.get("keywords", []).has("roubo_de_vida"),
		"Armadura e palavra-chave permanentes são guardadas",
	)
	check(
		not unit.permanent_buffs.get("shield", false) and not unit.shield,
		"proteção concedida pelo equipamento não acompanha a unidade",
	)
	check(
		unit.permanent_buffs.get("temp_atk", 0) == 0 and unit.permanent_buffs.get("bonus_atk", 0) == 0,
		"bônus temporários e Constantes não são guardados",
	)
	check(
		unit.atk == 5 and unit.temp_atk == 4,
		"remover equipamento não desfaz buff próprio nem altera o estado temporário antes da nova entrada",
	)
	var mirrored := Card.from_dict(unit.to_dict(), "hand", p)
	check(mirrored.permanent_buffs == unit.permanent_buffs, "fortalecimentos da mão são sincronizados pela rede")

	g.players[p]["hand"].erase(unit)
	g._move(unit, "")
	g._summon(p, unit, false, 0)
	check(unit.atk == 5 and unit.hp == 7 and unit.armor == 1, "bônus permanentes voltam ao jogar a unidade da mão")
	check(unit.temp_atk == 0 and unit.bonus_atk == 0 and unit.bonus_hp == 0, "bônus temporário e aura não voltam da mão")
	check(unit.keywords.has("roubo_de_vida"), "palavra-chave permanente própria volta junto")

	_kill(g, unit)
	check(g.players[p]["graveyard"].has(unit) and unit.permanent_buffs.is_empty(), "morrer limpa os bônus permanentes")

	var direct_to_graveyard := _put(g, p, "t_persistent_bounce")
	permanent_buff.apply(EffectContext.new(g, p, ""), direct_to_graveyard.uid)
	g.players[p]["board"].erase(direct_to_graveyard)
	g.players[p]["graveyard"].append(direct_to_graveyard)
	g._move(direct_to_graveyard, "graveyard")
	check(direct_to_graveyard.permanent_buffs.is_empty(), "ir diretamente ao cemitério também limpa os bônus")

	var incarnation_state: Dictionary = g.players[p]["incarnation"]
	incarnation_state["card_id"] = "t_persistent_bounce"
	incarnation_state["in_zone"] = false
	var incarnation := Card.new(g._uid(), "t_persistent_bounce", p, "hand")
	incarnation.incarnation = true
	incarnation.permanent_buffs = { "atk": 2, "hp": 1 }
	g.players[p]["hand"].append(incarnation)
	check(g.return_incarnation_to_sanctuary(incarnation), "Encarnação pode ir ao Santuário sem morrer")
	check(incarnation_state["permanent_buffs"] == { "atk": 2, "hp": 1 }, "Santuário guarda os bônus da Encarnação sem morte")
	g.players[p]["momentum"] = GameState.MOMENTUM_CAP
	g.cast_incarnation(p)
	var restored_incarnation: Card = g.players[p]["board"].back()
	check(restored_incarnation.atk == 5 and restored_incarnation.hp == 5, "Encarnação conjurada do Santuário mantém os bônus")
	_kill(g, restored_incarnation)
	check(
		incarnation_state["in_zone"] and incarnation_state["permanent_buffs"].is_empty(),
		"morte da Encarnação limpa os bônus antes de voltar ao Santuário",
	)


func _test_play_cost_snapshot() -> void:
	_tspell("t_discounted_play_snapshot", "lento", [])
	var discounted_spell: Dictionary = CardDB.data()["cards"]["t_discounted_play_snapshot"]
	discounted_spell["cost"] = 5
	discounted_spell["effects"] = [{ "action": "cost_reduction", "per": "unspent_turns", "amount": 2 }]
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["momentum"] = 10
	g.players[p]["unspent_turns"] = 1
	var uid := _give(g, p, "t_discounted_play_snapshot")
	var play_events := g.play_card(p, uid)
	var play_event: Dictionary = play_events.filter(
		func(e):
			return e["type"] == "play",
	)[0]
	check(
		int(play_event.get("cost", -1)) == 3 and int(discounted_spell["cost"]) == 5,
		"evento de jogada captura o custo reduzido no momento do lançamento",
	)

	var incarnation_game := _new_game()
	_quiet(incarnation_game)
	p = incarnation_game.active
	incarnation_game.players[p]["momentum"] = 10
	incarnation_game.players[p]["incarnation"]["casts"] = 2
	var expected_incarnation_cost := incarnation_game.incarnation_cost(p)
	var incarnation_events := incarnation_game.cast_incarnation(p)
	var incarnation_play: Dictionary = incarnation_events.filter(
		func(e):
			return e["type"] == "play",
	)[0]
	check(int(incarnation_play.get("cost", -1)) == expected_incarnation_cost, "evento da Encarnação captura custo e taxa atuais")


func _test_naelys_bounce_discount() -> void:
	_tcard("t_naelys_bounce_ally", 1, 3, [])
	_tcard("t_naelys_bounce_draw", 1, 3, [])
	CardDB.data()["cards"]["t_naelys_bounce_draw"]["cost"] = 4
	CardDB.data()["cards"]["t_naelys_bounce_ally"]["cost"] = 3

	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var ally := _put(g, p, "t_naelys_bounce_ally")
	g.players[p]["deck"].clear()
	var drawn := Card.new(g._uid(), "t_naelys_bounce_draw", p, "deck")
	g.players[p]["deck"].append(drawn)
	var naelys := Card.new(g._uid(), "naelys", p, "hand")
	g.players[p]["hand"].append(naelys)
	g.players[p]["hand"].erase(naelys)
	g._summon(p, naelys, false, 0, { }, true)
	_run_queued_enters_now(g, true)
	var targets := g.valid_targets(p, "other_ally_unit", naelys.uid)
	check(
		g.phase == "enter_target" and targets.has(ally.uid) and not targets.has(naelys.uid),
		"Naelys só oferece outra unidade aliada como alvo",
	)
	g.choose_enter_target(p, ally.uid)
	check(g.find_unit(ally.uid) == null and _hand_has(g, p, ally.uid), "Naelys devolve a aliada escolhida à mão")
	check(
		drawn.discount == 1 and drawn.turn_discount == 0 and g.cost_of(p, CardDB.card(drawn.card_id), drawn) == 3,
		"Naelys: a carta comprada leva só o desconto de 1, sem o adicional",
	)
	check(
		ally.turn_discount == 1 and g.cost_of(p, CardDB.card(ally.card_id), ally) == 2,
		"Naelys: a carta devolvida custa 1 a menos neste turno",
	)
	var mirrored := Card.from_dict(ally.to_dict(), "hand", p)
	check(mirrored.turn_discount == 1, "o desconto temporário da Naelys é sincronizado")
	g.end_turn(p)
	check(
		ally.turn_discount == 0 and g.cost_of(p, CardDB.card(ally.card_id), ally) == 3,
		"o desconto da carta devolvida expira no fim do turno",
	)
	ally.turn_discount = 1
	g.end_turn(g.active)
	check(ally.turn_discount == 0, "desconto temporário expira mesmo se o dono da carta não for o jogador ativo")

	var skipped := _new_game()
	_quiet(skipped)
	p = skipped.active
	var skipped_ally := _put(skipped, p, "t_naelys_bounce_ally")
	skipped.players[p]["deck"].clear()
	var skipped_draw := Card.new(skipped._uid(), "t_naelys_bounce_draw", p, "deck")
	skipped.players[p]["deck"].append(skipped_draw)
	var skipped_naelys := Card.new(skipped._uid(), "naelys", p, "hand")
	skipped.players[p]["hand"].append(skipped_naelys)
	skipped.players[p]["hand"].erase(skipped_naelys)
	skipped._summon(p, skipped_naelys, false, 0, { }, true)
	_run_queued_enters_now(skipped, true)
	skipped.choose_enter_target(p, 0)
	check(
		skipped.find_unit(skipped_ally.uid) != null and skipped_draw.discount == 1 and skipped_ally.turn_discount == 0,
		"pular o alvo mantém a compra e não devolve unidade",
	)

	var no_draw := _new_game()
	_quiet(no_draw)
	p = no_draw.active
	var retained_ally := _put(no_draw, p, "t_naelys_bounce_ally")
	no_draw.players[p]["deck"].clear()
	var no_draw_naelys := Card.new(no_draw._uid(), "naelys", p, "hand")
	no_draw.players[p]["hand"].append(no_draw_naelys)
	no_draw.players[p]["hand"].erase(no_draw_naelys)
	no_draw._summon(p, no_draw_naelys, false, 0, { }, true)
	_run_queued_enters_now(no_draw, true)
	check(
		no_draw.phase != "enter_target" and no_draw.find_unit(retained_ally.uid) != null,
		"Naelys não pede alvo nem devolve aliada se o deck não tem carta para descontar",
	)

	# the AI only bounces a unit that comes back with an Ao Entrar to repeat: the weakest such unit, never a plain strong one
	_tcard("t_naelys_ai_strong", 5, 5, [])
	_tcard("t_naelys_ai_enter_weak", 1, 1, [{ "trigger": "on_enter", "action": "draw", "target": "none", "amount": 1 }])
	_tcard("t_naelys_ai_enter_strong", 3, 3, [{ "trigger": "on_enter", "action": "draw", "target": "none", "amount": 1 }])
	var ai_game := _new_game()
	_quiet(ai_game)
	p = ai_game.active
	var strong_plain := _put(ai_game, p, "t_naelys_ai_strong")
	var naelys_source := Card.new(ai_game._uid(), "naelys", p, "hand")
	check(
		SimpleAI._pick_target(ai_game, p, "other_ally_unit", CardDB.card("naelys"), naelys_source.uid) == 0,
		"IA: Naelys não devolve aliada sem Ao Entrar para repetir",
	)
	var enter_strong := _put(ai_game, p, "t_naelys_ai_enter_strong")
	var enter_weak := _put(ai_game, p, "t_naelys_ai_enter_weak")
	var ai_choice := SimpleAI._pick_target(ai_game, p, "other_ally_unit", CardDB.card("naelys"), naelys_source.uid)
	check(
		ai_choice == enter_weak.uid and ai_choice != strong_plain.uid and ai_choice != enter_strong.uid,
		"IA: Naelys devolve a aliada mais fraca que tem Ao Entrar",
	)


## The AI's spell preview: before casting a spell it tries it on a copy of the game and skips it when
## nothing would change (here: Repique Desgovernado, which only hits enemy units, against an empty board).
func _sagrada_preview_game() -> GameState:
	var g := GameState.new("sagrada", "fogo", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	_quiet(g)
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	g.players[0]["momentum"] = 5
	return g


func _hand_has(g: GameState, p: int, uid: int) -> bool:
	for card: Card in g.players[p]["hand"]:
		if card.uid == uid:
			return true
	return false


## Líder Naelys, "Maré de Retorno": Lenta, 3 Momentum, uma vez por turno. Devolve uma unidade aliada (ela custa 1 a menos
## neste turno) e compra 1 carta só se a mão tiver 4 ou menos cartas depois da devolução (a compra não tem desconto).
func _test_naelys_leader() -> void:
	var ability: Dictionary = CardDB.leader("naelys")["ability"]
	check(
		int(ability["cost"]) == 3 and ability["speed"] == "lento" and ability.get("once_per_turn", false),
		"Maré de Retorno: Lenta, custo 3, uma vez por turno",
	)
	check(
		CardDB.leader("naelys")["incarnation"] == "naelys" and DeckDB.validate("mare_consagrada").is_empty(),
		"Líder Naelys: o deck Maré Consagrada é legal",
	)
	_tcard("t_tide_ally", 2, 2, [])
	CardDB.data()["cards"]["t_tide_ally"]["cost"] = 4

	# hand of 3 before: 4 after the bounce, so the extra card is drawn
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["leader_id"] = "naelys"
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 8
	var ally := _put(g, p, "t_tide_ally")
	g.players[p]["hand"].clear()
	for filler in 3:
		g.players[p]["hand"].append(Card.new(g._uid(), "t_tide_ally", p, "hand"))
	var deck_before: int = g.players[p]["deck"].size()
	check(g.can_use_ability(p), "Maré de Retorno: disponível com uma unidade aliada em campo")
	g.use_ability(p, ally.uid)
	_resolve_stack(g)
	check(g.find_unit(ally.uid) == null and _hand_has(g, p, ally.uid), "Maré de Retorno: devolve a unidade aliada à mão")
	check(
		ally.turn_discount == 1 and g.cost_of(p, CardDB.card(ally.card_id), ally) == 3,
		"Maré de Retorno: a unidade devolvida custa 1 a menos neste turno",
	)
	check(
		g.players[p]["hand"].size() == 5 and g.players[p]["deck"].size() == deck_before - 1,
		"Maré de Retorno: mão com 4 ou menos depois da devolução compra 1 carta",
	)
	check(int(g.players[p]["momentum"]) == 5, "Maré de Retorno: custa 3 de Momentum")
	var drawn: Card = g.players[p]["hand"][g.players[p]["hand"].size() - 1]
	check(drawn.discount == 0 and drawn.turn_discount == 0, "Maré de Retorno: a carta comprada não ganha desconto")
	check(not g.can_use_ability(p), "Maré de Retorno: só uma vez por turno")

	# hand of 4 before: 5 after the bounce, so nothing is drawn
	var full := _new_game()
	_quiet(full)
	p = full.active
	full.players[p]["leader_id"] = "naelys"
	full.players[p]["ability_used"] = false
	full.players[p]["momentum"] = 8
	var full_ally := _put(full, p, "t_tide_ally")
	full.players[p]["hand"].clear()
	for filler in 4:
		full.players[p]["hand"].append(Card.new(full._uid(), "t_tide_ally", p, "hand"))
	var full_deck_before: int = full.players[p]["deck"].size()
	full.use_ability(p, full_ally.uid)
	_resolve_stack(full)
	check(
		_hand_has(full, p, full_ally.uid) and full.players[p]["hand"].size() == 5
		and full.players[p]["deck"].size() == full_deck_before,
		"Maré de Retorno: com mais de 4 cartas na mão depois da devolução não compra",
	)


## Líder Jeff, "Ceifa": Lenta, 1 Momentum, uma vez por turno. Sacrifica uma unidade aliada à escolha do jogador; se o
## sacrifício acontece, compra 1 carta e o Líder recupera 1 de Vida. Sem unidade aliada, não dá para usar.
func _test_jeff_ceifa() -> void:
	var ability: Dictionary = CardDB.leader("jeff")["ability"]
	check(
		not ability.get("passive", false) and int(ability["cost"]) == 1
		and ability["speed"] == "lento" and ability.get("once_per_turn", false),
		"Ceifa: ativa, Lenta, custo 1, uma vez por turno",
	)
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["leader_id"] = "jeff"
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 4
	check(not g.can_use_ability(p), "Ceifa: indisponível sem unidade aliada")
	var chosen := _put(g, p, "esqueleto_guerreiro")
	var spared := _put(g, p, "esqueleto_guerreiro")
	g.players[p]["leader_hp"] -= 3
	var hp_before: int = g.players[p]["leader_hp"]
	var hand_before: int = g.players[p]["hand"].size()
	var enemy_hp: int = g.players[1 - p]["leader_hp"]
	check(g.can_use_ability(p), "Ceifa: disponível com uma unidade aliada em campo")
	g.use_ability(p, chosen.uid)
	_resolve_stack(g)
	check(g.find_unit(chosen.uid) == null and g.find_unit(spared.uid) != null, "Ceifa: sacrifica só a aliada escolhida")
	check(g.players[p]["hand"].size() == hand_before + 1, "Ceifa: compra 1 carta")
	check(g.players[p]["leader_hp"] == hp_before + 1, "Ceifa: o Líder recupera 1 de Vida")
	check(g.players[1 - p]["leader_hp"] == enemy_hp, "Ceifa: não causa dano ao Líder inimigo")
	check(int(g.players[p]["momentum"]) == 3, "Ceifa: custa 1 de Momentum")
	check(not g.can_use_ability(p), "Ceifa: só uma vez por turno")


func _test_ai_spell_preview() -> void:
	# a copy looks exactly like the game it came from, and playing on it leaves the real game alone
	var original := _sagrada_preview_game()
	var copy := original.preview_copy()
	check(copy != null and copy.preview_snapshot() == original.preview_snapshot(), "IA/prévia: a cópia é idêntica ao jogo original")
	var bell_uid := _give(copy, 0, "repique_desgovernado")
	copy.play_card(0, bell_uid)
	check(
		original.players[0]["momentum"] == 5 and original.players[0]["hand"].is_empty(),
		"IA/prévia: jogar na cópia não mexe no jogo real",
	)

	# 1. empty enemy board: the spell would do nothing, so the AI keeps the card and the Momentum
	var empty := _sagrada_preview_game()
	var wasted_bell := _give(empty, 0, "repique_desgovernado")
	SimpleAI.step(empty, 0)
	check(_hand_has(empty, 0, wasted_bell), "IA/prévia: não lança Repique Desgovernado com o campo inimigo vazio") # it may spend Momentum on other plays, just not on the Repique

	# 2. an enemy unit to hit: now the spell changes something, so the AI casts it
	var target_game := _sagrada_preview_game()
	_put(target_game, 1, "bastionario_de_basalto")
	var useful_bell := _give(target_game, 0, "repique_desgovernado")
	SimpleAI.step(target_game, 0)
	check(not _hand_has(target_game, 0, useful_bell), "IA/prévia: lança Repique Desgovernado quando há unidade inimiga")


func _test_ai_equipment_targets() -> void:
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var regular := _put(g, p, "tyren")
	var matusalem := _put(g, p, "matusalem_tartaruga_relicario")
	var tobias := _put(g, p, "sacoleiro_tobias_bolso_fundo")
	regular.equipped_cards.append(Card.new(g._uid(), "nucleo_de_geodo", p, "equipped"))
	matusalem.equipped_cards.append(Card.new(g._uid(), "nucleo_de_geodo", p, "equipped"))
	for i in 8:
		tobias.equipped_cards.append(Card.new(g._uid(), "nucleo_de_geodo", p, "equipped"))

	var equipment := CardDB.card("nucleo_de_geodo")
	check(
		SimpleAI._pick_target(g, p, "ally_unit", equipment) == matusalem.uid,
		"IA/equipamento: ignora unidade cheia e pode equipar Matusalém com um item",
	)

	matusalem.equipped_cards.append(Card.new(g._uid(), "nucleo_de_geodo", p, "equipped"))
	check(
		SimpleAI._pick_target(g, p, "ally_unit", equipment) == tobias.uid,
		"IA/equipamento: respeita os dois espaços de Matusalém e aceita Tobias com vários",
	)

	var full := _new_game()
	_quiet(full)
	p = full.active
	var only_unit := _put(full, p, "tyren")
	only_unit.equipped_cards.append(Card.new(full._uid(), "nucleo_de_geodo", p, "equipped"))
	check(
		SimpleAI._pick_target(full, p, "ally_unit", equipment) == 0,
		"IA/equipamento: não escolhe unidade cheia quando não há exceção",
	)

	full.players[p]["hand"].clear()
	full.players[p]["momentum"] = 10
	var existing_equipment: Card = only_unit.first_equipment()
	var candidate_uid := _give(full, p, "coracao_da_montanha")
	SimpleAI.step(full, p)
	check(
		_hand_has(full, p, candidate_uid) and only_unit.first_equipment() == existing_equipment,
		"IA/equipamento: mantém o item na mão em vez de trocar o equipamento de unidade comum",
	)


## The AI's Ao Entrar damage (Ronan): it is never skipped when the damage stays marked on a target,
## even though Ronan also has an Ao Sobreviver a Dano buff. It is skipped only when it would be wasted.
func _test_ai_enter_damage() -> void:
	# 1. a plain enemy that survives the 3 damage: the damage is permanent, so the AI uses it
	var g := _new_game()
	_quiet(g)
	var bastion := _put(g, 1, "bastionario_de_basalto")
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "ronan"))
	check(g.phase == "enter_target", "IA/Ronan: pede alvo do Ao Entrar")
	SimpleAI.step(g, 0)
	check(g.find_unit(bastion.uid).damage == 3, "IA/Ronan: causa o dano do Ao Entrar em unidade sem regeneração")

	# 2. the only enemies would heal (Regeneração) or grow from the damage (Ao Sobreviver a Dano): nothing gained
	var wasted := _new_game()
	_quiet(wasted)
	var coral := _put(wasted, 1, "sentinela_coral")
	var enemy_grower := _put(wasted, 1, "geodo_vivo")
	wasted.players[0]["momentum"] = 10
	wasted.play_card(0, _give(wasted, 0, "ronan"))
	SimpleAI.step(wasted, 0)
	check(
		wasted.find_unit(coral.uid).damage == 0 and wasted.find_unit(enemy_grower.uid).damage == 0,
		"IA/Ronan: pula o Ao Entrar quando o dano se perderia ou fortaleceria o alvo",
	)
	check(wasted.phase != "enter_target", "IA/Ronan: recusar o Ao Entrar encerra a escolha")

	# 3. one regenerating enemy next to one that keeps the damage: it picks the one that keeps it
	var mixed := _new_game()
	_quiet(mixed)
	var healing := _put(mixed, 1, "sentinela_coral")
	var lasting := _put(mixed, 1, "bastionario_de_basalto")
	mixed.players[0]["momentum"] = 10
	mixed.play_card(0, _give(mixed, 0, "ronan"))
	SimpleAI.step(mixed, 0)
	check(
		mixed.find_unit(healing.uid).damage == 0 and mixed.find_unit(lasting.uid).damage == 3,
		"IA/Ronan: ignora quem regenera e fere quem guarda o dano",
	)


## Sengoku's AI: Peso dos Séculos comes BEFORE the cheap plays and the Reservatório storing, and is spent on a
## Dragonoide dearer than anything the hand could play without it.
func _test_ai_sengoku_discount_power() -> void:
	# 1. turn 1 with nothing stored yet: it stores one card for Momentum, then cheats the cost-3 Dragonoide for 1
	var g := GameState.new("sengoku", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.self_response_enabled = false
	for p in 2:
		g.players[p]["battery"] = 0
		g.players[p]["hand"].clear()
	g.players[0]["ability_used"] = false
	_give(g, 0, "sopra_brasas")
	_give(g, 0, "bola_de_fogo")
	_give(g, 0, "guerreiro_igneo")
	var life_before: int = g.players[0]["leader_hp"]
	_run_ai_turn(g)
	check(
		g.players[0]["leader_hp"] == life_before - 3,
		"IA/Sengoku: gasta o Peso dos Séculos no turno 1 em vez de só jogar e guardar cartas",
	)
	check(
		_board_has(g, 0, "sopra_brasas"),
		"IA/Sengoku: o Dragonoide de custo 3 entra em campo pelo preço com desconto",
	)

	# 2. a cost-3 Dragonoide is playable at full price, but a cost-4 one is dearer: the power goes to the dearer one
	var dearer := GameState.new("sengoku", "agua", 42)
	dearer.mulligan(0, [])
	dearer.mulligan(1, [])
	_calm_start(dearer)
	dearer.self_response_enabled = false
	dearer.players[0]["hand"].clear()
	dearer.players[0]["ability_used"] = false
	_fill_reservoir(dearer, 0, 3)
	_give(dearer, 0, "sopra_brasas")
	_give(dearer, 0, "ronan")
	_run_ai_turn(dearer)
	check(
		_board_has(dearer, 0, "ronan"),
		"IA/Sengoku: usa o poder para trapacear o Dragonoide mais caro em vez de jogar o mais barato",
	)

	# 3. the Leader is too low on Vida to pay: the power stays unused
	var weak := GameState.new("sengoku", "agua", 42)
	weak.mulligan(0, [])
	weak.mulligan(1, [])
	_calm_start(weak)
	weak.self_response_enabled = false
	weak.players[0]["hand"].clear()
	weak.players[0]["ability_used"] = false
	_fill_reservoir(weak, 0, 3)
	weak.players[0]["leader_hp"] = 11
	_give(weak, 0, "ronan")
	_run_ai_turn(weak)
	check(weak.players[0]["leader_hp"] == 11, "IA/Sengoku: não gasta o poder se a Vida ficaria abaixo do piso")


## Both players act until the turn changes (the opponent answers on the stack).
func _run_ai_turn(g: GameState) -> void:
	var turn_at_start := g.turn
	var guard := 0
	while g.turn == turn_at_start and guard < 60:
		guard += 1
		var progressed := false
		for p in 2:
			if not SimpleAI.step(g, p).is_empty():
				progressed = true
		if not progressed:
			break


func _board_has(g: GameState, p: int, card_id: String) -> bool:
	for unit in g.players[p]["board"]:
		if unit != null and unit.card_id == card_id:
			return true
	return false


## Tharox's Massa Inamolgável (+1 Armadura until his next turn): the AI only spends the Momentum when an
## exhausted ally would die to an enemy challenge without it and survive with it.
func _test_ai_armor_ability() -> void:
	_tcard("t_armor_ally", 2, 3, [])
	_tcard("t_armor_hit3", 3, 4, [])
	_tcard("t_armor_hit5", 5, 4, [])

	# 1. no enemy unit on the table: the bonus would be wasted
	var empty := GameState.new("rochosa", "agua", 42)
	empty.mulligan(0, [])
	empty.mulligan(1, [])
	_calm_start(empty)
	empty.players[0]["hand"].clear()
	empty.players[0]["incarnation"]["in_zone"] = false
	_fill_reservoir(empty, 0, 5)
	empty.players[0]["ability_used"] = false
	var lone_ally := _put(empty, 0, "t_armor_ally")
	lone_ally.exhausted = true
	SimpleAI.step(empty, 0)
	check(
		empty.players[0]["ability_used"] == false and empty.players[0]["momentum"] == 5,
		"IA/Tharox: sem unidade inimiga não gasta Momentum na Massa Inamolgável",
	)

	# 2. an enemy that kills the ally anyway (5 attack vs 3 life, armor 1 is not enough): wasted too
	var hopeless := GameState.new("rochosa", "agua", 42)
	hopeless.mulligan(0, [])
	hopeless.mulligan(1, [])
	_calm_start(hopeless)
	hopeless.players[0]["hand"].clear()
	hopeless.players[0]["incarnation"]["in_zone"] = false
	_fill_reservoir(hopeless, 0, 5)
	hopeless.players[0]["ability_used"] = false
	var doomed := _put(hopeless, 0, "t_armor_ally")
	doomed.exhausted = true
	_put(hopeless, 1, "t_armor_hit5")
	SimpleAI.step(hopeless, 0)
	check(hopeless.players[0]["ability_used"] == false, "IA/Tharox: não gasta Momentum quando 1 de Armadura não salva a unidade")

	# 3. an enemy with 3 attack against a 3 life ally: the extra Armadura saves it, so the AI uses it on that ally
	var threatened := GameState.new("rochosa", "agua", 42)
	threatened.mulligan(0, [])
	threatened.mulligan(1, [])
	_calm_start(threatened)
	threatened.players[0]["hand"].clear()
	threatened.players[0]["incarnation"]["in_zone"] = false
	_fill_reservoir(threatened, 0, 5)
	threatened.players[0]["ability_used"] = false
	var safe_ally := _put(threatened, 0, "t_armor_ally")
	var saved_ally := _put(threatened, 0, "t_armor_ally")
	saved_ally.exhausted = true
	_put(threatened, 1, "t_armor_hit3")
	SimpleAI.step(threatened, 0)
	check(threatened.players[0]["ability_used"] == true, "IA/Tharox: usa a Massa Inamolgável quando ela salva uma unidade")
	check(
		threatened.armor_of(threatened.find_unit(saved_ally.uid)) == 1
		and threatened.armor_of(threatened.find_unit(safe_ally.uid)) == 0,
		"IA/Tharox: a Armadura vai para a unidade ameaçada",
	)


## A taxed Encarnação (already cast once) is a fallback after worthwhile hand plays, not an automatic first action.
func _test_ai_incarnation_priority() -> void:
	_tcard("t_ai_incarnation_alternative", 2, 2, [])
	var hand_play := GameState.new("vegetal", "agua", 42)
	hand_play.mulligan(0, [])
	hand_play.mulligan(1, [])
	_calm_start(hand_play)
	hand_play.players[0]["hand"].clear()
	hand_play.players[0]["incarnation"]["casts"] = 1 # taxed
	_fill_reservoir(hand_play, 0, 6)
	var alternative_uid := _give(hand_play, 0, "t_ai_incarnation_alternative")
	SimpleAI.step(hand_play, 0)
	check(not _hand_has(hand_play, 0, alternative_uid), "IA/Encarnação: joga uma carta viável da mão antes de conjurar a Encarnação")
	check(
		hand_play.players[0]["incarnation"]["in_zone"] and hand_play.players[0]["momentum"] == 5,
		"IA/Encarnação: preserva o Momentum restante e deixa a Encarnação no Santuário após a jogada da mão",
	)

	var fallback := GameState.new("vegetal", "agua", 43)
	fallback.mulligan(0, [])
	fallback.mulligan(1, [])
	_calm_start(fallback)
	fallback.players[0]["hand"].clear()
	_fill_reservoir(fallback, 0, 6)
	SimpleAI.step(fallback, 0)
	check(
		not fallback.players[0]["incarnation"]["in_zone"] and fallback.players[0]["momentum"] == 0,
		"IA/Encarnação: conjura como fallback quando não há jogadas viáveis na mão",
	)


## The untaxed Encarnação is cast before the hand, unless the AI's Leader could die to one swing of the enemy
## board, or the enemy has 4+ units whose Ataque + Vida add up to INCARNATION_WALL_STAT_LIMIT or more.
func _test_ai_untaxed_incarnation_first() -> void:
	_tcard("t_ai_first_hand_card", 2, 2, [])
	_tcard("t_ai_first_token", 0, 2, [])
	_tcard("t_ai_first_soldier", 2, 3, [])
	_tcard("t_ai_first_striker", 3, 3, [])
	# a fresh game where player 0 holds one cheap hand card, plus whatever the scenario adds
	var new_scenario := func(momentum: int) -> GameState:
		var scenario := GameState.new("vegetal", "agua", 42)
		scenario.mulligan(0, [])
		scenario.mulligan(1, [])
		_calm_start(scenario)
		scenario.players[0]["hand"].clear()
		_fill_reservoir(scenario, 0, momentum)
		_give(scenario, 0, "t_ai_first_hand_card")
		return scenario

	var early: GameState = new_scenario.call(6)
	SimpleAI.step(early, 0)
	check(not early.players[0]["incarnation"]["in_zone"], "IA/Encarnação sem taxa: conjura antes de gastar o Momentum na mão")

	var taxed: GameState = new_scenario.call(6)
	taxed.players[0]["incarnation"]["casts"] = 1
	SimpleAI.step(taxed, 0)
	check(taxed.players[0]["incarnation"]["in_zone"], "IA/Encarnação com taxa: continua sendo só o fallback depois da mão")

	var short_of_momentum: GameState = new_scenario.call(5)
	SimpleAI.step(short_of_momentum, 0)
	check(
		short_of_momentum.players[0]["incarnation"]["in_zone"],
		"IA/Encarnação sem taxa: sem Momentum suficiente, joga a mão normalmente",
	)

	var full_board: GameState = new_scenario.call(6)
	for i in GameState.BOARD_LIMIT:
		_put(full_board, 0, "t_ai_first_soldier")
	SimpleAI.step(full_board, 0)
	check(full_board.players[0]["incarnation"]["in_zone"], "IA/Encarnação sem taxa: campo cheio, nunca bane uma permanente própria")

	var leader_at_risk: GameState = new_scenario.call(6)
	leader_at_risk.players[0]["leader_hp"] = 3
	_put(leader_at_risk, 1, "t_ai_first_striker")
	SimpleAI.step(leader_at_risk, 0)
	check(
		leader_at_risk.players[0]["incarnation"]["in_zone"],
		"IA/Encarnação sem taxa: Líder que morre no próximo golpe, não gasta o Momentum nela",
	)

	var token_table: GameState = new_scenario.call(6)
	for i in 4:
		_put(token_table, 1, "t_ai_first_token")
	SimpleAI.step(token_table, 0)
	check(
		not token_table.players[0]["incarnation"]["in_zone"],
		"IA/Encarnação sem taxa: mesa de 4 fichas 0/2 (soma 8) não impede a conjuração",
	)

	var wall_table: GameState = new_scenario.call(6)
	for i in 4:
		_put(wall_table, 1, "t_ai_first_soldier") # 2/3 each: 4 units adding up to 20
	SimpleAI.step(wall_table, 0)
	check(
		not wall_table.players[0]["incarnation"]["in_zone"],
		"IA/Encarnação sem taxa: muralha de 20, mas nada na mão resolve, então conjura mesmo assim",
	)

	var narrow_table: GameState = new_scenario.call(6)
	for i in 3:
		_put(narrow_table, 1, "t_ai_first_striker") # strong, but only 3 units
	SimpleAI.step(narrow_table, 0)
	check(
		not narrow_table.players[0]["incarnation"]["in_zone"],
		"IA/Encarnação sem taxa: menos de 4 unidades inimigas não contam como muralha",
	)


## The Encarnação is one more card of the hand: it ranks by its cost (first and second cast), prefers the hand
## when taxed heavily and the hand can spend as much, and on a walled table it steps aside only for a hand that
## really fixes the table (one card, a chain of cards, or a Provocação).
func _test_ai_incarnation_as_part_of_the_hand() -> void:
	_tcard("t_ai_rank_soldier", 2, 3, [])
	_tcard("t_ai_rank_cheap", 2, 2, [])
	_tcard("t_ai_rank_guard", 2, 5, [])
	CardDB.data()["cards"]["t_ai_rank_guard"]["keywords"] = ["provocacao"]
	CardDB.data()["cards"]["t_ai_rank_guard"]["cost"] = 3
	_tspell("t_ai_rank_sweep", "lento", [{ "trigger": "on_play", "action": "damage", "target": "all_enemy_units", "amount": 3 }])
	CardDB.data()["cards"]["t_ai_rank_sweep"]["cost"] = 3
	_tspell("t_ai_rank_scratch", "lento", [{ "trigger": "on_play", "action": "destroy", "target": "enemy_unit" }])
	CardDB.data()["cards"]["t_ai_rank_scratch"]["cost"] = 1
	var new_scenario := func(momentum: int, casts: int) -> GameState:
		var scenario := GameState.new("vegetal", "agua", 42)
		scenario.mulligan(0, [])
		scenario.mulligan(1, [])
		_calm_start(scenario)
		scenario.players[0]["hand"].clear()
		_fill_reservoir(scenario, 0, momentum)
		scenario.players[0]["incarnation"]["casts"] = casts
		return scenario

	# second cast (tax 1) ties by cost: a hand card dearer than the Encarnação goes first, a cheaper one after it
	var dearer_card: GameState = new_scenario.call(10, 1)
	CardDB.data()["cards"]["t_ai_rank_cheap"]["cost"] = dearer_card.incarnation_cost(0) + 1
	var dearer_uid := _give(dearer_card, 0, "t_ai_rank_cheap")
	SimpleAI.step(dearer_card, 0)
	check(
		not _hand_has(dearer_card, 0, dearer_uid) and dearer_card.players[0]["incarnation"]["in_zone"],
		"IA/Encarnação taxada 1x: carta mais cara que ela vem antes",
	)
	var cheaper_card: GameState = new_scenario.call(10, 1)
	CardDB.data()["cards"]["t_ai_rank_cheap"]["cost"] = cheaper_card.incarnation_cost(0) - 1
	var cheaper_uid := _give(cheaper_card, 0, "t_ai_rank_cheap")
	SimpleAI.step(cheaper_card, 0)
	check(
		_hand_has(cheaper_card, 0, cheaper_uid) and not cheaper_card.players[0]["incarnation"]["in_zone"],
		"IA/Encarnação taxada 1x: carta mais barata que ela vem depois",
	)

	# third cast (tax 3): cards that add up to its cost win; without them, the Encarnação still comes first
	CardDB.data()["cards"]["t_ai_rank_cheap"]["cost"] = 3
	var heavy_with_hand: GameState = new_scenario.call(10, 2)
	var heavy_cost: int = heavy_with_hand.incarnation_cost(0)
	var heavy_uids: Array = []
	for i in heavy_cost / 3:
		heavy_uids.append(_give(heavy_with_hand, 0, "t_ai_rank_cheap"))
	SimpleAI.step(heavy_with_hand, 0)
	check(
		heavy_with_hand.players[0]["incarnation"]["in_zone"] and heavy_with_hand.players[0]["momentum"] < 10,
		"IA/Encarnação taxada 2x: cartas da mão que somam o custo dela vêm antes",
	)
	var heavy_without_hand: GameState = new_scenario.call(10, 2)
	_give(heavy_without_hand, 0, "t_ai_rank_cheap")
	SimpleAI.step(heavy_without_hand, 0)
	check(
		not heavy_without_hand.players[0]["incarnation"]["in_zone"],
		"IA/Encarnação taxada 2x: a mão não gasta tanto, então ela vem primeiro",
	)

	# a walled table: 4 units of 2/3 (adding up to 20)
	var make_walled := func(hand_card_id: String, extra_enemy_units: int = 0) -> GameState:
		var walled: GameState = new_scenario.call(6, 0)
		for i in 4 + extra_enemy_units:
			_put(walled, 1, "t_ai_rank_soldier")
		if hand_card_id != "":
			_give(walled, 0, hand_card_id)
		return walled
	var walled_with_sweep: GameState = make_walled.call("t_ai_rank_sweep")
	SimpleAI.step(walled_with_sweep, 0)
	check(
		walled_with_sweep.players[0]["incarnation"]["in_zone"],
		"IA/muralha: uma carta da mão que desfaz a mesa vai antes da Encarnação",
	)
	var walled_with_guard: GameState = make_walled.call("t_ai_rank_guard")
	SimpleAI.step(walled_with_guard, 0)
	check(walled_with_guard.players[0]["incarnation"]["in_zone"], "IA/muralha: uma Provocação na mão vai antes da Encarnação")
	var walled_with_chain: GameState = make_walled.call("t_ai_rank_scratch", 1) # 5 units: one kill leaves 4 units (still a wall), two kills leave 3 (no wall)
	_give(walled_with_chain, 0, "t_ai_rank_scratch")
	SimpleAI.step(walled_with_chain, 0)
	check(
		walled_with_chain.players[0]["incarnation"]["in_zone"],
		"IA/muralha: dois feitiços em sequência que desfazem a mesa vão antes da Encarnação",
	)
	var walled_with_nothing: GameState = make_walled.call("t_ai_rank_cheap")
	SimpleAI.step(walled_with_nothing, 0)
	check(
		not walled_with_nothing.players[0]["incarnation"]["in_zone"],
		"IA/muralha: sem nada na mão que resolva, a Encarnação é conjurada",
	)


func _test_leader_cut() -> void:
	# the jagged cut is the same every time for a given Leader and differs between Leaders
	var heights := LeaderView.cut_heights("ronan")
	check(heights.size() == LeaderView.CUT_POINT_COUNT, "corte do Líder: um ponto por posição da linha")
	check(heights == LeaderView.cut_heights("ronan"), "corte do Líder: o mesmo Líder tem sempre o mesmo corte")
	check(heights != LeaderView.cut_heights("sengoku"), "corte do Líder: Líderes diferentes têm cortes diferentes")
	for i in heights.size() - 1:
		check(absf(heights[i] - heights[i + 1]) > 8.0, "corte do Líder: a linha é em zigue-zague, não reta")
	check(is_equal_approx(LeaderView.cut_y_at(heights, LeaderView.CUT_START_X), heights[0]), "corte do Líder: começa no primeiro ponto")
	check(is_equal_approx(LeaderView.cut_y_at(heights, LeaderView.CUT_END_X), heights[heights.size() - 1]), "corte do Líder: termina no último ponto")
	var leader_view := LeaderView.new()
	leader_view.leader_id = "ronan"
	check(leader_view.top_piece_outline().size() > 20, "parte de cima do Líder: contorno válido")
	leader_view.free()

func _test_leader_cycle() -> void:
	var g := _new_game() # fogo: Ronan's Pavio Curto is once per cycle
	_quiet(g)
	_put(g, 1, "esqueleto_guerreiro")
	g.players[0]["ability_used"] = false
	g.players[0]["momentum"] = 5
	g.players[1]["momentum"] = 5
	check(g.can_use_ability(0), "ronan: habilidade disponível no começo do ciclo")
	g.use_ability(0, g.players[1]["board"][0].uid)
	g.pass_priority(1)
	check(g.players[0]["ability_used"] and not g.can_use_ability(0), "ronan: usou no seu turno, bloqueada")
	g.end_turn(0)
	g.players[0]["momentum"] = 5
	check(g.players[0]["ability_used"] and not g.can_use_ability(0), "ronan: continua bloqueada no turno do oponente")
	g.end_turn(1)
	check(not g.players[0]["ability_used"], "ronan: recarrega no início do próprio turno")
	# not used on own turn: usable on the opponent's turn, then reloads anyway
	g.players[0]["momentum"] = 5
	g.end_turn(0)
	g.players[0]["momentum"] = 5
	g.players[1]["ability_used"] = true
	check(not g.players[0]["ability_used"], "ronan: sem uso no seu turno, ainda disponível no do oponente")


## Cost player 0 would pay for the hand card with this uid (the discount offers live on the card, not on the id).
func _hand_cost(g: GameState, uid: int) -> int:
	for card: Card in g.players[0]["hand"]:
		if card.uid == uid:
			return g.cost_of(0, card.data(), card)
	return -1


func _test_sengoku_leader() -> void:
	# Peso dos Séculos: pays 3 Vida on the owner's first turn, +2 for each further turn of the owner's own (the opponent's
	# turns never count), then ONE Dragão or Dragonoide of cost <= 7 in hand costs 2 less this turn (never below 1)
	var g := GameState.new("sengoku", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false
	g.players[0]["hand"].clear()
	g.players[0]["ability_used"] = false
	g.players[0]["momentum"] = 10
	check(not g.can_use_ability(0), "sengoku: sem Dragonoide jogável na mão, Peso dos Séculos não pode ser usado")
	var ronan_uid := _give(g, 0, "ronan") # Dragonoide, cost 4
	var ivan_uid := _give(g, 0, "ivan_ignisar") # Dragão primordial, cost 7: right at the cap
	var odd_cost_uid := _give(g, 0, "sopra_brasas") # Dragonoide, cost 3: pays 1
	var guerreiro_uid := _give(g, 0, "guerreiro_igneo") # not a Dragonoide
	check(g.can_use_ability(0), "sengoku: com Dragonoide jogável na mão, Peso dos Séculos pode ser usado")
	var expected_life_cost := 3 + 2 * (int(g.players[0]["own_turns_started"]) - 1)
	check(
		g.ability_life_cost(0, CardDB.leader("sengoku")["ability"]) == expected_life_cost and expected_life_cost == 3,
		"sengoku: no primeiro turno seu o custo é 3 de Vida",
	)
	var life_before: int = g.players[0]["leader_hp"]
	var ronan_full_cost: int = _hand_cost(g, ronan_uid)
	g.use_ability(0, 0)
	g.pass_priority(1)
	check(
		g.players[0]["leader_hp"] == life_before - expected_life_cost,
		"sengoku: paga de Vida o custo atual (3 no primeiro turno seu)",
	)
	check(_hand_cost(g, ronan_uid) == ronan_full_cost - 2, "sengoku: Dragonoide da mão custa 2 a menos")
	check(_hand_cost(g, odd_cost_uid) == 1, "sengoku: custo 3 cai para 1, o mínimo")
	check(_hand_cost(g, ivan_uid) == int(CardDB.card("ivan_ignisar")["cost"]) - 2, "sengoku: Dragão de custo 7 também recebe o desconto")
	check(
		_hand_cost(g, guerreiro_uid) == int(CardDB.card("guerreiro_igneo")["cost"]),
		"sengoku: quem não é Dragão nem Dragonoide não recebe desconto",
	)
	check(not g.can_use_ability(0), "sengoku: uma vez por turno")
	var momentum_before: int = g.players[0]["momentum"]
	g.play_card(0, ronan_uid)
	g.pass_priority(1)
	check(
		g.players[0]["momentum"] == momentum_before - (ronan_full_cost - 2),
		"sengoku: o Dragonoide é jogado pelo preço com desconto",
	)
	check(
		_hand_cost(g, odd_cost_uid) == int(CardDB.card("sopra_brasas")["cost"]),
		"sengoku: a oferta é gasta pela primeira carta jogada",
	)
	# the offer also lapses at the end of the turn it was granted in
	var g2 := GameState.new("sengoku", "agua", 42)
	g2.mulligan(0, [])
	g2.mulligan(1, [])
	_calm_start(g2)
	g2.self_response_enabled = false
	g2.players[0]["hand"].clear()
	g2.players[0]["ability_used"] = false
	g2.players[0]["momentum"] = 10
	var unused_uid := _give(g2, 0, "ronan")
	g2.use_ability(0, 0)
	g2.pass_priority(1)
	check(_hand_cost(g2, unused_uid) < int(CardDB.card("ronan")["cost"]), "sengoku: oferta ativa no turno em que foi concedida")
	g2.end_turn(0)
	check(_hand_cost(g2, unused_uid) == int(CardDB.card("ronan")["cost"]), "sengoku: oferta não usada expira no fim do turno")
	# the cost follows the owner's OWN turns: the opponent's turn changes nothing, the owner's next turn adds 2
	var sengoku_ability: Dictionary = CardDB.leader("sengoku")["ability"]
	var ability_panel := LeaderView.ability_panel(sengoku_ability, Color.WHITE, -1, 4)
	var ability_text := ability_panel.get_child(3) as RichTextLabel
	var expected_text := "Seu Líder paga X de Vida. Neste turno, seu próximo Dragão ou Dragonoide de custo base até (7) na mão custa (2) a menos (mínimo (1)). X começa em 3 e aumenta 2 por turno seu."
	check(
		ability_text.text == CardView.colorize_rules(expected_text, 21),
		"sengoku: texto da habilidade explica o custo de Vida sem repetir informações dos selos",
	)
	check(LeaderView._life_cost_chip_text(sengoku_ability["life_cost"], 4) == "4 VIDA", "sengoku: selo mostra o custo atual de Vida")
	ability_panel.free()
	check(g2.ability_life_cost(0, sengoku_ability) == 3, "sengoku: o turno do oponente não aumenta o custo")
	g2.end_turn(1)
	check(g2.ability_life_cost(0, sengoku_ability) == 5, "sengoku: cada turno seu soma 2 ao custo")
	# never lets the Leader pay a life cost that would kill it
	var g3 := GameState.new("sengoku", "agua", 42)
	g3.mulligan(0, [])
	g3.mulligan(1, [])
	_calm_start(g3)
	g3.players[0]["hand"].clear()
	g3.players[0]["ability_used"] = false
	_give(g3, 0, "ronan")
	g3.players[0]["leader_hp"] = g3.ability_life_cost(0, CardDB.leader("sengoku")["ability"])
	check(not g3.can_use_ability(0), "sengoku: Vida igual ao custo, a habilidade é bloqueada")


func _sengoku_offer(turn: int) -> Dictionary:
	return {
		"card_filter": { "tribe_any": ["dragao", "dragonoide"], "max_cost": 7 },
		"divisor": 2,
		"reduction": 2,
		"min_cost": 1,
		"until_turn": turn,
	}


func _test_sengoku_discount_current_cost() -> void:
	var g := GameState.new("sengoku", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false
	g.players[0]["hand"].clear()
	var brasilio_uid := _give(g, 0, "brasilio_cinzeiro")
	var jardim := Card.new(g._uid(), "jardim_do_avo", 0, "relics")
	g.players[0]["relics"].append(jardim)
	g.end_turn(0)
	g.end_turn(1)
	check(_hand_cost(g, brasilio_uid) == 4, "sengoku: Jardim reduz o custo base 5 de Brasílio para 4")
	g.players[0]["momentum"] = 2
	check(g.can_use_ability(0), "sengoku: pode ativar quando só o desconto sobre o custo atual torna a carta jogável")
	var life_before: int = g.players[0]["leader_hp"]
	g.use_ability(0, 0)
	g.pass_priority(1)
	check(g.players[0]["leader_hp"] == life_before - 5, "sengoku: paga a Vida ao ativar após Jardim")
	check(_hand_cost(g, brasilio_uid) == 2, "sengoku: custo atual 4 é reduzido para 2, não calculado sobre o custo base 5")
	var play_events := g.play_card(0, brasilio_uid)
	var play_events_for_card := play_events.filter(
		func(e):
			return e["type"] == "play" and e["uid"] == brasilio_uid,
	)
	check(
		play_events_for_card.size() == 1 and int(play_events_for_card[0]["cost"]) == 2,
		"sengoku: paga o custo atual reduzido ao jogar",
	)
	check(g.players[0]["play_discount"].is_empty(), "sengoku: jogar a carta consome a oferta")

	_tcard("t_sengoku_cost", 1, 1, [])
	var cd: Dictionary = CardDB.data()["cards"]["t_sengoku_cost"]
	cd["tribe"] = ["dragonoide"]
	cd["cost"] = 6
	g = _new_game()
	g.players[0]["hand"].clear()
	var uid := _give(g, 0, "t_sengoku_cost")
	var card: Card = g._hand_card(0, uid)
	g.players[0]["play_discount"] = _sengoku_offer(g.turn)
	card.discount = 1
	check(_hand_cost(g, uid) == 3, "sengoku: custo atual 5 vira 3")
	card.turn_discount = 1
	check(_hand_cost(g, uid) == 2, "sengoku: considera reduções permanentes e do turno")
	card.cost_mod = 4
	check(_hand_cost(g, uid) == 6, "sengoku: considera também aumentos no custo atual")
	card.cost_mod = -10
	check(_hand_cost(g, uid) == 0, "sengoku: custo atual não fica negativo")
	card.discount = 0
	card.turn_discount = 0
	card.cost_mod = 0
	cd["effects"] = [{ "action": "cost_reduction", "per": "unspent_turns", "amount": 2, "min_cost": 3 }]
	g.players[0]["unspent_turns"] = 2
	check(_hand_cost(g, uid) == 1, "sengoku: reduz o custo atual após aplicar o mínimo da redução anterior")
	card.discount = 5
	check(_hand_cost(g, uid) == 1, "sengoku: nunca deixa a carta custar menos de 1")
	check(GrantPlayDiscountEffect.discounted_cost(0, _sengoku_offer(g.turn)) == 0, "sengoku: o mínimo não encarece carta que já custa 0")
	card.discount = 0
	cd["cost"] = 8
	check(
		not g.play_discount_applies(0, card) and _hand_cost(g, uid) == 4,
		"sengoku: limite de 7 continua usando o custo base mesmo após redução",
	)

	_tcard("t_sengoku_subito_trigger", 1, 1, [])
	_tcard("t_sengoku_subito", 1, 1, [])
	var sub_data: Dictionary = CardDB.data()["cards"]["t_sengoku_subito"]
	sub_data["tribe"] = ["dragao"]
	sub_data["cost"] = 4
	sub_data["subito"] = 6
	for fixed in [false, true]:
		sub_data["subito_fixed"] = fixed
		g = _new_game()
		_quiet(g)
		g.players[1]["hand"].clear()
		g.players[0]["momentum"] = 1
		g.players[1]["momentum"] = 6
		var sub_uid := _give(g, 1, "t_sengoku_subito")
		var sub_card: Card = g._hand_card(1, sub_uid)
		sub_card.discount = 1
		g.players[1]["play_discount"] = _sengoku_offer(g.turn)
		g.play_card(0, _give(g, 0, "t_sengoku_subito_trigger"))
		check(g.can_play(1, sub_uid), "sengoku: Súbito pode ser jogado na janela de resposta")
		var sub_events := g.play_card(1, sub_uid)
		var sub_plays := sub_events.filter(
			func(e):
				return e["type"] == "play" and e["uid"] == sub_uid,
		)
		var expected_cost := 6 if fixed else 3
		check(sub_plays.size() == 1 and int(sub_plays[0]["cost"]) == expected_cost, "sengoku: Súbito paga o custo correto")
		check(g.players[1]["play_discount"].is_empty() != fixed, "sengoku: Súbito consome a oferta apenas quando usa o desconto")


func _test_jardim_do_avo() -> void:
	# Jardim do Avô: a Local that, at the start of its owner's turn, cheapens the Dragonoides in hand by 1 and then destroys itself
	var g := GameState.new("sengoku", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false
	g.players[0]["hand"].clear()
	var dragonoide_uid := _give(g, 0, "ronan")
	var other_uid := _give(g, 0, "guerreiro_igneo")
	var jardim := Card.new(g._uid(), "jardim_do_avo", 0, "relics")
	g.players[0]["relics"].append(jardim)
	var dragonoide_cost_before := _hand_cost(g, dragonoide_uid)
	var other_cost_before := _hand_cost(g, other_uid)
	g.end_turn(0)
	g.end_turn(1)
	check(
		_hand_cost(g, dragonoide_uid) == dragonoide_cost_before - 1,
		"jardim: o Dragonoide da mão custa 1 a menos no início do turno do dono",
	)
	check(_hand_cost(g, other_uid) == other_cost_before, "jardim: quem não é Dragonoide não recebe desconto")
	check(not g.players[0]["relics"].has(jardim), "jardim: se destrói depois de descontar")


func _test_sengoku_deck_cards() -> void:
	var samantha_game := _new_game()
	_quiet(samantha_game)
	var samantha := _put(samantha_game, 0, "samantha")
	check(CardDB.elements_of(samantha.data()).is_empty(), "Samantha: não tem elemento")
	samantha_game.add_dot_markers(samantha, "queimadura", 1)
	check(int(samantha.dot_markers.get("queimadura", 0)) == 1, "Samantha: sem Fogo não é imune a Queimadura")
	# Almoço de Domingo: costs the Leader 1 Vida and lends +2 Ataque this turn to the Dragonoides only
	var g := GameState.new("sengoku", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false
	g.players[0]["hand"].clear()
	g.players[0]["momentum"] = 10
	var dragonoide := _put(g, 0, "sopra_brasas")
	var outsider := _put(g, 0, "guerreiro_igneo")
	var dragonoide_attack_before := g.atk_of(dragonoide)
	var outsider_attack_before := g.atk_of(outsider)
	var life_before: int = g.players[0]["leader_hp"]
	var spell_uid := _give(g, 0, "almoco_de_domingo")
	g.play_card(0, spell_uid)
	g.pass_priority(1)
	check(g.players[0]["leader_hp"] == life_before - 1, "almoço: o Líder do dono sofre 1 de dano")
	check(g.atk_of(dragonoide) == dragonoide_attack_before + 2, "almoço: o Dragonoide ganha +2 de Ataque neste turno")
	check(g.atk_of(outsider) == outsider_attack_before, "almoço: quem não é Dragonoide não ganha Ataque")
	g.end_turn(0)
	check(g.atk_of(dragonoide) == dragonoide_attack_before, "almoço: o bônus some no fim do turno")
	# Tullio Chamarisco: Ao Entrar looks at the top 4 and takes a Dragonoide from them
	var g2 := GameState.new("sengoku", "agua", 42)
	g2.mulligan(0, [])
	g2.mulligan(1, [])
	_calm_start(g2)
	g2.self_response_enabled = false
	g2.players[0]["deck"].clear()
	g2.players[0]["deck"].append(Card.new(g2._uid(), "guerreiro_igneo", 0, "deck"))
	g2.players[0]["deck"].append(Card.new(g2._uid(), "ronan", 0, "deck"))
	g2.players[0]["hand"].clear()
	_put(g2, 0, "tullio_chamarisco")
	var took_dragonoide := false
	for card: Card in g2.players[0]["hand"]:
		if card.card_id == "ronan":
			took_dragonoide = true
	check(took_dragonoide, "tullio: Ao Entrar pega um Dragonoide entre as 4 cartas do topo")
	# The Dragão synergies: Linhagem de Ignisar, Gunnar Escamaferro and Seu Odorico Cinzento cover Dragões besides Dragonoides
	var g3 := GameState.new("sengoku", "agua", 42)
	g3.mulligan(0, [])
	g3.mulligan(1, [])
	_calm_start(g3)
	g3.self_response_enabled = false
	g3.players[0]["hand"].clear()
	g3.players[0]["momentum"] = 10
	g3.players[0]["deck"].clear()
	var plain_dragon_card := Card.new(g3._uid(), "dragaozinho_flamejante", 0, "deck")
	g3.players[0]["deck"].append(plain_dragon_card)
	g3.players[0]["deck"].append(Card.new(g3._uid(), "guerreiro_igneo", 0, "deck"))
	g3.play_card(0, _give(g3, 0, "linhagem_de_ignisar"))
	g3.pass_priority(1)
	var offered_plain_dragon := false
	if g3.phase == "search":
		for option: Dictionary in g3.pending_search["cards"]:
			if int(option["uid"]) == plain_dragon_card.uid:
				offered_plain_dragon = true
	check(offered_plain_dragon, "linhagem: oferece um Dragão que não é Dragonoide")
	var g4 := GameState.new("sengoku", "agua", 42)
	g4.mulligan(0, [])
	g4.mulligan(1, [])
	_calm_start(g4)
	g4.self_response_enabled = false
	var plain_dragon := _put(g4, 0, "dragaozinho_flamejante")
	var outsider_unit := _put(g4, 0, "guerreiro_igneo")
	var plain_dragon_armor_before := g4.armor_of(plain_dragon)
	var outsider_armor_before := g4.armor_of(outsider_unit)
	_put(g4, 0, "gunnar_escamaferro")
	check(g4.armor_of(plain_dragon) == plain_dragon_armor_before + 1, "gunnar: o Dragão que não é Dragonoide ganha Armadura 1")
	check(g4.armor_of(outsider_unit) == outsider_armor_before, "gunnar: quem não é Dragonoide nem Dragão não ganha Armadura")
	var g5 := GameState.new("sengoku", "agua", 42)
	g5.mulligan(0, [])
	g5.mulligan(1, [])
	_calm_start(g5)
	g5.self_response_enabled = false
	g5.players[0]["hand"].clear()
	var odorico := _put(g5, 0, "seu_odorico_cinzento")
	var dragon_in_hand_uid := _give(g5, 0, "ivan_ignisar")
	var outsider_in_hand_uid := _give(g5, 0, "guerreiro_igneo")
	var dragon_cost_before := _hand_cost(g5, dragon_in_hand_uid)
	var outsider_cost_before := _hand_cost(g5, outsider_in_hand_uid)
	_kill(g5, odorico)
	check(_hand_cost(g5, dragon_in_hand_uid) == dragon_cost_before - 1, "odorico: o Dragão da mão custa 1 a menos quando ele morre")
	check(
		_hand_cost(g5, outsider_in_hand_uid) == outsider_cost_before,
		"odorico: quem não é Dragonoide nem Dragão não recebe desconto",
	)


func _test_obscura_rules() -> void:
	# Diabrete: hits the enemy Leader when another ally dies (not for itself), Ao Morrer too
	var g := _obscura_game()
	g.players[0]["passive_used"] = true
	var dia := _put(g, 0, "diabrete_sombrio")
	check(g.atk_of(dia) == 2 and g.hp_left(dia) == 1 and CardDB.card("diabrete_sombrio")["cost"] == 2, "diabrete 2-drop 2/1")
	var fodder := _put(g, 0, "esqueleto_guerreiro")
	var other_fodder := _put(g, 0, "esqueleto_guerreiro")
	var hand: int = g.players[0]["hand"].size()
	var foe0: int = g.players[1]["leader_hp"]
	_kill(g, fodder)
	check(
		g.players[1]["leader_hp"] == foe0 - 1 and g.players[0]["hand"].size() == hand + 1,
		"diabrete causa 1 ao Líder e compra 1 carta quando um aliado morre",
	)
	check(g.phase == "search" and g.pending_search.get("discard_hand", false), "diabrete: depois de comprar, pede o descarte")
	g.choose_search(0, int(g.pending_search["cards"][0]["uid"]))
	check(g.players[0]["hand"].size() == hand, "diabrete: compra 1 e descarta 1, a mão volta ao tamanho de antes")
	# once per turn: a second ally dying in the same turn does nothing
	_kill(g, other_fodder)
	check(
		g.players[1]["leader_hp"] == foe0 - 1 and g.phase != "search" and g.players[0]["hand"].size() == hand,
		"diabrete só ativa uma vez por turno (Aliado Morre)",
	)
	var foe: int = g.players[1]["leader_hp"]
	_kill(g, dia)
	check(g.players[1]["leader_hp"] == foe - 1, "diabrete não ativa por si mesmo; Ao Morrer fere o Líder")
	check(g.phase != "search" and g.players[0]["hand"].size() == hand, "diabrete: o Ao Morrer não compra nem descarta")
	# Aliado Morre fires on every death, even a Revivente that comes right back
	var gr := _obscura_game()
	gr.players[0]["passive_used"] = true
	_put(gr, 0, "diabrete_sombrio")
	var rv := _put(gr, 0, "revivente_eterno")
	var hr: int = gr.players[1]["leader_hp"]
	_kill(gr, rv)
	check(
		gr.players[1]["leader_hp"] == hr - 1 and _count(gr, 0, "revivente_eterno") == 0,
		"Aliado Morre ativa na morte antes do retorno atrasado",
	)
	check(gr.phase == "search", "diabrete: o descarte do Aliado Morre fica pendente")
	gr.choose_search(0, int(gr.pending_search["cards"][0]["uid"]))
	gr.end_turn(gr.active)
	gr.end_turn(gr.active)
	check(_count(gr, 0, "revivente_eterno") == 1, "Revivente retorna depois de ativar Aliado Morre")
	# Cientista da Morte summons a skeleton on Aliado Morre, but only when a non-token ally dies
	var sg := _obscura_game()
	sg.players[0]["passive_used"] = true
	_put(sg, 0, "cientista_da_morte")
	var rat := _put(sg, 0, "rato_do_ossuario")
	var n0: int = _count(sg, 0, "esqueleto_guerreiro")
	_kill(sg, rat)
	check(_count(sg, 0, "esqueleto_guerreiro") == n0 + 1, "cientista invoca um esqueleto quando um aliado comum morre")
	var token_skeleton := _put(sg, 0, "esqueleto_guerreiro")
	var n_token: int = _count(sg, 0, "esqueleto_guerreiro")
	_kill(sg, token_skeleton)
	check(_count(sg, 0, "esqueleto_guerreiro") == n_token - 1, "cientista ignora a morte de uma ficha (o esqueleto não gera outro)")
	var rat2 := _put(sg, 0, "rato_do_ossuario")
	var rat3 := _put(sg, 0, "rato_do_ossuario")
	var n1: int = _count(sg, 0, "esqueleto_guerreiro")
	_kill(sg, rat2)
	_kill(sg, rat3)
	check(_count(sg, 0, "esqueleto_guerreiro") == n1 + 2, "cientista invoca um esqueleto por aliado que morre (sem limite por turno)")
	# a death caused by combat damage triggers it too (no restriction)
	sg.combat_damage = true
	var rat4 := _put(sg, 0, "rato_do_ossuario")
	var n3: int = _count(sg, 0, "esqueleto_guerreiro")
	_kill(sg, rat4)
	sg.combat_damage = false
	check(_count(sg, 0, "esqueleto_guerreiro") == n3 + 1, "cientista também invoca quando o aliado morre em combate")
	# an enemy ally dying does not count
	var g2 := _obscura_game()
	g2.players[0]["passive_used"] = true
	_put(g2, 0, "diabrete_sombrio")
	var enemy := _put(g2, 1, "kai")
	var h2: int = g2.players[1]["leader_hp"]
	_kill(g2, enemy)
	check(g2.players[1]["leader_hp"] == h2, "morte de unidade inimiga não ativa Aliado Morre")

	# an enemy ally dying no longer hurts anyone: Jeff's Ceifa is an activated ability now (see _test_jeff_ceifa)
	var j2 := _obscura_game()
	var e1 := _put(j2, 1, "kai")
	var jf2: int = j2.players[1]["leader_hp"]
	_kill(j2, e1)
	check(j2.players[1]["leader_hp"] == jf2, "aliado inimigo morrendo não causa dano ao Líder")

	# Vagante Sombria: each card of yours sent to the graveyard makes her 1 cheaper wherever she is; indestructible
	var v := _obscura_game()
	var vag: Dictionary = CardDB.card("a_vagante_sombria")
	var vag_hand := v.find_card(_give(v, 0, "a_vagante_sombria"))
	var vag_deck := Card.new(v._uid(), "a_vagante_sombria", 0, "deck")
	v.players[0]["deck"].append(vag_deck)
	check(v.cost_of(0, vag, vag_hand) == 12, "vagante custa 12 com cemitério vazio")
	for i in 5:
		var dead := Card.new(v._uid(), "esqueleto_guerreiro", 0, "board")
		v.players[0]["graveyard"].append(dead)
		v._move(dead, "graveyard")
	v.check_state() # the listeners were queued by the moves; resolve them
	check(v.cost_of(0, vag, vag_hand) == 7, "vagante na mão custa 1 a menos por carta sua que foi ao cemitério")
	check(v.cost_of(0, vag, vag_deck) == 7, "vagante no deck também baixa o custo")
	for i in 20:
		var dead2 := Card.new(v._uid(), "cova_rasa", 0, "board")
		v.players[0]["graveyard"].append(dead2)
		v._move(dead2, "graveyard")
	v.check_state()
	check(v.cost_of(0, vag, vag_hand) == 0, "custo nunca fica abaixo de 0")
	var enemy_dead := Card.new(v._uid(), "esqueleto_guerreiro", 1, "board")
	v.players[1]["graveyard"].append(enemy_dead)
	v._move(enemy_dead, "graveyard")
	var fresh_copy := Card.new(v._uid(), "a_vagante_sombria", 1, "hand")
	check(v.cost_of(1, vag, fresh_copy) == 12, "carta do inimigo no cemitério não reduz")
	var late := _obscura_game()
	late.players[0]["graveyard"].append(Card.new(late._uid(), "esqueleto_guerreiro", 0, "graveyard"))
	check(
		late.cost_of(0, vag, late.find_card(_give(late, 0, "a_vagante_sombria"))) == 12,
		"cartas que já estavam no cemitério não contam",
	)
	check(Card.from_dict(vag_hand.to_dict(), "hand", 0).cost_mod == vag_hand.cost_mod, "cost_mod sobrevive à rede")
	var vc := _put(v, 0, "a_vagante_sombria")
	v._apply_effect(1, { "action": "damage", "target": "any", "amount": 99 }, vc.uid)
	check(not v.find_unit(vc.uid) == null and vc.damage == 0, "vagante ignora dano")
	var fresh := _obscura_game()
	fresh.players[0]["passive_used"] = true
	var vc2 := _put(fresh, 0, "a_vagante_sombria")
	var sc := _give(fresh, 0, "colheita_de_almas")
	fresh.players[0]["momentum"] = 10
	fresh.play_card(0, sc, vc2.uid)
	fresh.flush_events()
	check(fresh.find_unit(vc2.uid) == null, "sacrifício ainda mata a vagante")

	# Necrófago additional cost: sacrifice an ally you control (the AI pays with its weakest)
	var n := _obscura_game()
	n.players[0]["passive_used"] = true
	var nid := _give(n, 0, "necrofago_espectral")
	n.players[0]["momentum"] = 0
	check(not n.can_play(0, nid), "necrófago exige uma unidade para sacrificar")
	var weak := _put(n, 0, "rato_do_ossuario")
	var strong := _put(n, 0, "titanico_morcegalma")
	check(n.can_play(0, nid), "necrófago custa 0 com um aliado para sacrificar")
	check(n.card_spec(CardDB.card("necrofago_espectral")) == "ally_unit", "necrófago pede um alvo aliado")
	check(n.play_card(0, nid, 0).is_empty(), "necrófago sem alvo de sacrifício não entra")
	n.play_card(0, nid, weak.uid)
	n.flush_events()
	check(
		n.find_unit(weak.uid) == null and _count(n, 0, "necrofago_espectral") == 1 and not n.find_unit(strong.uid) == null,
		"necrófago sacrificou o escolhido e entrou",
	)
	check(
		n.players[0]["graveyard"].any(
			func(e):
				return e["card_id"] == "rato_do_ossuario",
		),
		"o sacrificado foi ao cemitério",
	)
	# full board: the sacrifice itself frees the slot
	var fb := _obscura_game()
	fb.players[0]["passive_used"] = true
	for i in GameState.BOARD_LIMIT:
		_put(fb, 0, "esqueleto_guerreiro")
	var fid := _give(fb, 0, "necrofago_espectral")
	check(fb.can_play(0, fid), "com o campo cheio o sacrifício libera a vaga")
	var ai_pick := SimpleAI._pick_sacrifice(fb, 0)
	fb.play_card(0, fid, ai_pick)
	fb.flush_events()
	check(
		fb.players[0]["board"].size() == GameState.BOARD_LIMIT and _count(fb, 0, "necrofago_espectral") == 1,
		"campo cheio: troca o sacrificado pelo necrófago",
	)


## Armadura reduces every damage instance, stacks when given again, and the temporary part ends at the owner's next turn.
func _test_armor() -> void:
	var g := _new_game()
	var wall := _put(g, 0, "bastionario_de_basalto") # 1/5, no printed armor
	var armor_effect: Effect = EffectRegistry.parse_list(
		[{ "trigger": "on_play", "action": "buff", "target": "ally_unit", "armor": 1, "armor_temp": 2 }]
	)[0]
	armor_effect.apply(EffectContext.new(g, 0, ""), wall.uid)
	armor_effect.apply(EffectContext.new(g, 0, ""), wall.uid)
	check(wall.armor_total() == 6, "Armadura soma: 2 x (1 fixa + 2 temporária) = 6 (%d)" % wall.armor_total())
	check(g.deal_damage(wall.uid, 5, null) == 1 and wall.damage == 1, "dano menor ou igual à Armadura passa mesmo assim, como 1")
	# the stored sum is 6 but the default cap of 5 applies, so a hit of 8 passes 8 - 5 = 3
	check(
		g.deal_damage(wall.uid, 8, null) == 3 and wall.damage == 4,
		"dano acima da Armadura passa só o excedente (já com o teto de 5)",
	)
	wall.shield = true
	g.deal_damage(wall.uid, 4, null)
	check(not wall.shield, "a Armadura nunca zera o dano: o golpe de 1 gasta o Escudo")
	g._start_turn(0, false)
	check(wall.armor_total() == 2, "a parte temporária some no início do próximo turno do dono (%d)" % wall.armor_total())


## Tharox only gains Armadura from a hit whose damage (before Armadura) is equal to or bigger than the Armadura he already has.
func _test_tharox_armor_growth() -> void:
	var g := _new_game()
	var tharox := _put(g, 0, "tharox")
	check(g.armor_of(tharox) == 0, "Tharox começa sem Armadura")
	# each row: [damage of the hit, expected Armadura afterwards]
	for step in [[1, 1], [1, 2], [1, 2], [2, 3], [2, 3], [3, 4]]:
		g.deal_damage(tharox.uid, step[0], null)
		g.check_state()
		check(
			g.armor_of(tharox) == step[1],
			"Tharox: golpe de %d deixa a Armadura em %d (%d)" % [step[0], step[1], g.armor_of(tharox)],
		)


## Armadura has a default maximum of 5 (the final total, own + auras + neighbours); a card that "ignores_armor_cap" (Tharox) goes past it.
## "qualquer alvo" (spec "any") is literally any: own and enemy units, own and enemy Leader. Only text that says
## "inimigo" uses an enemy_* spec. The AI still never aims harm at its own side.
func _test_any_target_is_really_any() -> void:
	var g := _new_game()
	g.players[0]["momentum"] = 9
	var mine := _put(g, 0, "kai")
	var theirs := _put(g, 1, "kai")
	var options := g.valid_targets(0, "any")
	check(options.has(mine.uid), "qualquer alvo inclui unidade aliada")
	check(options.has(theirs.uid), "qualquer alvo inclui unidade inimiga")
	check(options.has(GameState.LEADER_UID[0]), "qualquer alvo inclui o próprio Líder")
	check(options.has(GameState.LEADER_UID[1]), "qualquer alvo inclui o Líder inimigo")
	var enemy_only := g.valid_targets(0, "enemy_unit_or_leader")
	check(not enemy_only.has(mine.uid) and not enemy_only.has(GameState.LEADER_UID[0]), "alvo de inimigo continua sem aliados")
	var own_leader_hp: int = g.players[0]["leader_hp"]
	g.play_card(0, _give(g, 0, "bola_de_fogo"), GameState.LEADER_UID[0])
	g.pass_priority(1)
	check(g.players[0]["leader_hp"] == own_leader_hp - 3, "Bola de Fogo pode ser mirada no próprio Líder")
	g.play_card(0, _give(g, 0, "bola_de_fogo"), mine.uid)
	g.pass_priority(1)
	check(mine.damage == 3, "Bola de Fogo pode ser mirada em unidade aliada")
	var ai_pick := SimpleAI._pick_target(g, 0, "any", CardDB.card("bola_de_fogo"))
	check(
		ai_pick == 0 or ai_pick == theirs.uid or ai_pick == GameState.LEADER_UID[1],
		"IA nunca mira dano do qualquer alvo no próprio lado",
	)


func _test_armor_cap() -> void:
	_tcard("t_cap_plain", 1, 9, [])
	var g := _new_game()
	var plain := _put(g, 0, "t_cap_plain")
	plain.armor = 4
	g._apply_effect(0, { "action": "buff", "target": "ally_unit", "armor": 3 }, plain.uid)
	check(plain.armor == 7 and g.armor_of(plain) == 5, "Armadura 7 guardada, mas o máximo padrão é 5 (%d)" % g.armor_of(plain))
	check(g.damage_after_armor(plain, 9) == 4, "o golpe de 9 só é reduzido em 5 (%d)" % g.damage_after_armor(plain, 9))
	var tharox := _put(g, 0, "tharox")
	tharox.armor = 8
	check(
		g.armor_of(tharox) == 8 and g.damage_after_armor(tharox, 9) == 1,
		"Tharox ignora o máximo de Armadura (%d)" % g.armor_of(tharox),
	)
	check(CardView.armor_of_view(CardDB.card("t_cap_plain"), { "damage": 0, "armor": 7 }) == 5, "a UI também mostra no máximo 5")
	check(CardView.armor_of_view(CardDB.card("tharox"), { "damage": 0, "armor": 8 }) == 8, "a UI mostra a Armadura inteira do Tharox")
	var keyword_text: String = str(CardDB.data()["keywords"]["armadura"]["text"])
	check(keyword_text.contains("máximo") and keyword_text.contains("5"), "o texto da regra de Armadura diz que o máximo é 5")


## Operador Abinésio Ferreira: Ao Entrar tira os efeitos Constantes de todas as unidades em campo (aliadas e inimigas),
## para sempre (mesmo que ele saia); quem entra depois mantém os seus; o resto da carta continua.
func _test_nullify_constants() -> void:
	_tcard(
		"t_nul_aura_source",
		1,
		5,
		[{ "trigger": "constante", "action": "tribe_aura", "tribe": ["anjo"], "atk": 1, "hp": 1, "armor": 1 }, { "trigger": "on_death", "action": "draw", "amount": 1 }],
	)
	CardDB.data()["cards"]["t_nul_aura_source"]["tribe"] = ["humano"]
	_tcard("t_nul_angel", 2, 4, [])
	CardDB.data()["cards"]["t_nul_angel"]["tribe"] = ["anjo"]
	_tcard("t_nul_plain", 2, 3, [])
	var g := _new_game()
	_quiet(g)
	var source := _put(g, 0, "t_nul_aura_source")
	var enemy_source := _put(g, 1, "t_nul_aura_source")
	var angel := _put(g, 0, "t_nul_angel")
	var plain := _put(g, 1, "t_nul_plain")
	g.refresh_scaling()
	check(g.atk_of(angel) == 4, "anular: o Anjo recebe as duas auras antes (%d)" % g.atk_of(angel))
	var operator := _put(g, 0, "operador_abinesio_ferreira")
	for unit: Card in [source, enemy_source, angel, plain, operator]:
		g._apply_effect(0, { "action": "nullify_constants", "target": "all_units" }, unit.uid)
	g.check_state()
	check(source.has_constants_nullified() and enemy_source.has_constants_nullified(), "anular: aliada e inimiga com Constante perdem")
	check(not plain.has_constants_nullified() and not angel.has_constants_nullified(), "anular: quem não tinha Constante não fica marcado (sem Xis)")
	check(g.atk_of(angel) == 2 and g.armor_of(angel) == 0, "anular: o bônus das auras some (%d, arm %d)" % [g.atk_of(angel), g.armor_of(angel)])
	check(source.effect_list().size() == 1 and source.effect_list()[0].get("trigger", "") == "on_death", "anular: o Ao Morrer continua")
	operator.damage = operator.hp
	g.check_state()
	check(g.atk_of(angel) == 2, "anular: com o Operador fora de campo a Constante continua anulada")
	var late := _put(g, 0, "t_nul_aura_source")
	g.refresh_scaling()
	check(g.atk_of(angel) == 3 and not late.has_constants_nullified(), "anular: quem entra depois mantém a Constante (%d)" % g.atk_of(angel))


func _test_suppress_enemy_enter() -> void:
	_tcard("t_sup_pinger", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "all_enemy_units", "amount": 2 }])
	_tcard("t_sup_victim", 1, 9, [])
	var g := _new_game()
	_quiet(g)
	var victim := _put(g, 1, "t_sup_victim")
	var warden := _put(g, 1, "fiscal_wanderson_nascimento")
	g.refresh_scaling()
	_play_aimed(g, 0, "t_sup_pinger", 0)
	check(victim.damage == 0, "Fiscal: a unidade do oponente entra sem rodar o Ao Entrar (%d)" % victim.damage)
	check(g.enter_is_suppressed(0) and not g.enter_is_suppressed(1), "Fiscal: só suprime o lado do oponente")
	# a nullified Constante stops the suppression
	g._apply_effect(0, { "action": "nullify_constants", "target": "all_units" }, warden.uid)
	g.check_state()
	check(not g.enter_is_suppressed(0), "Fiscal: com a Constante anulada o Ao Entrar volta a rodar")
	_play_aimed(g, 0, "t_sup_pinger", 0)
	check(victim.damage == 2, "Fiscal anulado: o Ao Entrar da unidade do oponente acerta (%d)" % victim.damage)
	# leaving the field also ends it
	var g2 := _new_game()
	_quiet(g2)
	var warden2 := _put(g2, 1, "fiscal_wanderson_nascimento")
	check(g2.enter_is_suppressed(0), "Fiscal em campo: suprime")
	g2.deal_damage(warden2.uid, 99, null)
	g2.check_state()
	check(not g2.enter_is_suppressed(0), "Fiscal fora de campo: não suprime mais")


func _test_leader_undying() -> void:
	var g := _new_game()
	_quiet(g)
	var augusto := _put(g, 0, "augusto")
	g.refresh_scaling()
	check(g.leader_is_undying(0) and not g.leader_is_undying(1), "Augusto: só o Líder do dono fica imortal")
	g.deal_damage(GameState.LEADER_UID[0], 999, null)
	g.check_state()
	check(g.players[0]["leader_hp"] <= 0 and g.phase != "over", "Augusto: Vida 0 ou menos e o jogo continua (%d)" % g.players[0]["leader_hp"])
	var hp_low: int = g.players[0]["leader_hp"]
	g.deal_damage(GameState.LEADER_UID[0], 3, null)
	check(g.players[0]["leader_hp"] == hp_low - 3, "Augusto: o dano continua baixando a Vida negativa")
	g.kill_leader_outright(0)
	g.check_state()
	check(g.phase != "over", "Augusto: execução direta não faz nada")
	g._apply_effect(0, { "action": "heal_leader", "target": "own_leader", "amount": 2 }, 0)
	check(g.players[0]["leader_hp"] <= 0, "Augusto: a cura soma sobre a Vida negativa sem salvar o Líder")
	# losing the Constante with Vida <= 0 ends the game
	g._apply_effect(1, { "action": "nullify_constants", "target": "all_units" }, augusto.uid)
	g.check_state()
	check(not g.leader_is_undying(0) and g.phase == "over" and g.winner == 1, "Augusto: sem a Constante, o Líder em 0 ou menos cai")
	# leaving the field has the same effect
	var g2 := _new_game()
	_quiet(g2)
	var augusto2 := _put(g2, 0, "augusto")
	g2.deal_damage(GameState.LEADER_UID[0], 999, null)
	g2.check_state()
	check(g2.phase != "over", "Augusto (saída): vivo com Vida negativa")
	g2.deal_damage(augusto2.uid, 99, null)
	g2.check_state()
	check(g2.phase == "over" and g2.winner == 1, "Augusto (saída): ao sair de campo o Líder cai")
	# above 0 Vida nothing changes when he leaves
	var g3 := _new_game()
	_quiet(g3)
	var augusto3 := _put(g3, 0, "augusto")
	g3.deal_damage(augusto3.uid, 99, null)
	g3.check_state()
	check(g3.phase != "over", "Augusto (saída, Vida positiva): o jogo continua")


## Juíza Marta Quaresma: the controller picks an enemy unit, then the OPPONENT decides between
## destroying it and letting the controller draw 2 cards.
func _test_choose_effect_opponent() -> void:
	_tcard("t_judge_victim", 1, 5, [])
	for option_index in [0, 1]:
		var g := _new_game()
		_quiet(g)
		g.players[0]["momentum"] = 10
		var victim := _put(g, 1, "t_judge_victim")
		var judge_uid := _give(g, 0, "juiza_marta_quaresma")
		g.play_card(0, judge_uid)
		g.choose_enter_target(0, victim.uid)
		_pass_windows(g)
		check(g.phase == "effect_choice", "Juíza: o Ao Entrar abre a escolha (%s)" % g.phase)
		check(g.decider() == 1, "Juíza: quem decide é o oponente do dono (%d)" % g.decider())
		check(g.choose_effect_option(0, option_index).is_empty(), "Juíza: o dono não pode escolher no lugar do oponente")
		var hand_before: int = g.players[0]["hand"].size()
		g.choose_effect_option(1, option_index)
		_resolve_stack(g)
		if option_index == 0:
			check(g.find_unit(victim.uid) == null, "Juíza: aceitar a sentença destrói a unidade escolhida")
			check(g.players[0]["hand"].size() == hand_before, "Juíza: aceitar a sentença não faz o dono comprar")
		else:
			check(g.find_unit(victim.uid) != null, "Juíza: pagar a fiança poupa a unidade")
			check(g.players[0]["hand"].size() == hand_before + 2, "Juíza: pagar a fiança faz o dono comprar 2 (%d)" % (g.players[0]["hand"].size() - hand_before))
	var errs := CardDB.errors()
	var before := errs.size()
	CardDB._validate_effects(
		func(message: String):
			errs.append(message),
		[{ "action": "choose_effect", "target": "none", "chooser": "self", "options": [{ "title": "A", "effects": [{ "action": "draw", "target": "own_leader", "amount": 1 }] }] }],
	)
	check(errs.size() - before == 1, "validação: chooser só aceita \"opponent\"")
	errs.resize(before)


func _test_restrict_attacks() -> void:
	_tcard("t_ban_unit", 2, 3, [])
	var g := _new_game()
	_quiet(g)
	var mine := _put(g, 0, "t_ban_unit")
	var theirs := _put(g, 1, "t_ban_unit")
	check(g.can_attack(mine) and g.can_attack(theirs), "Interdição: sem efeito, as duas unidades atacam")
	g._apply_effect(0, { "action": "restrict_attacks", "target": "none", "who": "opponent", "window": "this_turn" }, 0)
	g._apply_effect(0, { "action": "restrict_attacks", "target": "none", "who": "self", "window": "next_own_turn" }, 0)
	check(g.is_attack_banned(1) and not g.is_attack_banned(0), "Interdição: neste turno só o oponente fica sem atacar")
	check(not g.can_attack(theirs) and g.can_attack(mine), "Interdição: a unidade do oponente não ataca, a minha sim")
	_next_turn(g)
	check(not g.is_attack_banned(0) and not g.is_attack_banned(1), "Interdição: no turno do oponente ninguém está travado")
	_next_turn(g)
	check(g.is_attack_banned(0) and not g.is_attack_banned(1), "Interdição: no meu próximo turno minhas unidades não atacam")
	check(not g.can_attack(mine), "Interdição: can_attack respeita a trava do próprio turno")
	_next_turn(g)
	_next_turn(g)
	check(not g.is_attack_banned(0), "Interdição: a trava acaba depois de um turno")

func _test_double_highest_ally_atk() -> void:
	_tcard("t_dbl_small", 2, 3, [])
	_tcard("t_dbl_big", 5, 3, [])
	var g := _new_game()
	_quiet(g)
	var small := _put(g, 0, "t_dbl_small")
	var big := _put(g, 0, "t_dbl_big")
	var enemy := _put(g, 1, "t_dbl_big")
	var otavio := _put(g, 0, "otavio")
	g.refresh_scaling()
	check(g.atk_of(big) == 10 and g.atk_of(small) == 2 and g.atk_of(enemy) == 5, "Otávio: só a aliada de maior Ataque dobra (%d/%d/%d)" % [g.atk_of(big), g.atk_of(small), g.atk_of(enemy)])
	big.temp_atk = 2
	g.refresh_scaling()
	check(g.atk_of(big) == 14, "Otávio: dobra o valor final, com buffs do turno (%d)" % g.atk_of(big))
	big.temp_atk = 0
	_put(g, 0, "contador_exagerado")
	var second := _put(g, 0, "otavio")
	g.refresh_scaling()
	check(g.atk_of(big) == 10, "Otávio: Contador Exagerado e uma 2ª cópia não passam do dobro (%d)" % g.atk_of(big))
	g.deal_damage(otavio.uid, 99, null)
	g.deal_damage(second.uid, 99, null)
	g.check_state()
	check(g.atk_of(big) == 5, "Otávio: ao sair de campo o Ataque volta ao normal (%d)" % g.atk_of(big))
	var g2 := _new_game()
	_quiet(g2)
	var first := _put(g2, 0, "t_dbl_big")
	var tie := _put(g2, 0, "t_dbl_big")
	_put(g2, 0, "otavio")
	g2.refresh_scaling()
	check(g2.atk_of(first) == 10 and g2.atk_of(tie) == 5, "Otávio: em empate dobra a mais antiga em campo (%d/%d)" % [g2.atk_of(first), g2.atk_of(tie)])


## Vørn Ω grows in three steps, one per Ao Sobreviver a Dano of that instance (across turns); later hits do nothing.
func _test_vorn_staged_damage() -> void:
	var g := _new_game()
	var vorn := _put(g, 0, "vorn_omega")
	check(
		vorn.atk == 3 and g.armor_of(vorn) == 0,
		"Vørn Ω começa com 3 de Ataque e nenhuma Armadura (%d/%d)" % [vorn.atk, g.armor_of(vorn)],
	)
	var other_vorn := _put(g, 0, "vorn_omega")
	# each row: [expected Ataque, expected Armadura] after one more hit; a turn passes between hits
	for step in [[5, 0], [10, 0], [10, 3], [10, 3], [10, 3]]:
		g.deal_damage(vorn.uid, 1, null)
		g.check_state()
		check(
			vorn.atk == step[0] and g.armor_of(vorn) == step[1],
			"Vørn Ω: Ataque %d e Armadura %d após o golpe (%d/%d)" % [step[0], step[1], vorn.atk, g.armor_of(vorn)],
		)
		g.turn += 1
	check(other_vorn.atk == 3, "a contagem é por instância: o outro Vørn Ω continua no 1º degrau")


## Bastionário gives Armadura only to the allies standing right next to it on the board.
## A Constante of an ally is the ALLY's effect: silencing the unit it buffs does not turn it off; silencing the carrier does.
func _test_silence_keeps_ally_auras() -> void:
	_tcard(
		"t_sil_aura_source",
		1,
		5,
		[{ "trigger": "constante", "action": "tribe_aura", "tribe": ["anjo"], "atk": 1, "hp": 1, "armor": 1 }],
	)
	CardDB.data()["cards"]["t_sil_aura_source"]["tribe"] = ["humano"]
	_tcard("t_sil_aura_angel", 2, 4, [])
	CardDB.data()["cards"]["t_sil_aura_angel"]["tribe"] = ["anjo"]
	var g := _new_game()
	_quiet(g)
	var source := _put(g, 0, "t_sil_aura_source")
	var angel := _put(g, 0, "t_sil_aura_angel")
	g.refresh_scaling()
	check(g.atk_of(angel) == 3 and g.hp_left(angel) == 5 and g.armor_of(angel) == 1, "aura: o Anjo começa com +1/+1 e Armadura 1")
	angel.damage = 4 # 1 Vida left, counting the aura
	g._apply_effect(0, { "action": "silence", "target": "enemy_unit" }, angel.uid)
	g.check_state()
	check(angel.is_silenced(), "aura: o Anjo foi silenciado")
	check(
		g.atk_of(angel) == 3 and g.armor_of(angel) == 1,
		"aura: silenciar o buffado NÃO tira o bônus da Constante aliada (%d, arm %d)" % [g.atk_of(angel), g.armor_of(angel)],
	)
	check(g.hp_left(angel) == 1, "aura: o Silêncio não cura nem mata o buffado (sobra %d)" % g.hp_left(angel))
	g._apply_effect(0, { "action": "silence", "target": "enemy_unit" }, source.uid)
	g.check_state()
	check(
		g.atk_of(angel) == 2 and g.armor_of(angel) == 0,
		"aura: silenciar quem carrega a Constante desliga o bônus (%d, arm %d)" % [g.atk_of(angel), g.armor_of(angel)],
	)
	check(
		g.find_unit(angel.uid) != null and g.hp_left(angel) == 1,
		"aura: perder a aura (fonte silenciada) nunca mata o aliado ferido, sobra 1 Vida (%d)" % g.hp_left(angel),
	)

	# the aura source dying (not just silenced) does not kill the wounded ally either
	g = _new_game()
	_quiet(g)
	source = _put(g, 0, "t_sil_aura_source")
	angel = _put(g, 0, "t_sil_aura_angel")
	g.refresh_scaling()
	angel.damage = 4
	source.damage = source.hp
	g.check_state()
	check(g.find_unit(source.uid) == null, "aura: a fonte morreu")
	check(
		g.find_unit(angel.uid) != null and g.hp_left(angel) == 1,
		"aura: a fonte morrer também não mata o aliado ferido (sobra %d)" % g.hp_left(angel),
	)
	angel.damage = angel.hp
	g.check_state()
	check(g.find_unit(angel.uid) == null, "aura: dano de verdade ainda mata")

	# adjacent_armor: the Armadura comes from the neighbour's Constante
	g = _new_game()
	_quiet(g)
	var left := _put(g, 0, "bastionario_de_basalto")
	var guard := _put(g, 0, "bastionario_de_basalto")
	var right := _put(g, 0, "escudeiro_de_cascalho")
	g._apply_effect(0, { "action": "silence", "target": "enemy_unit" }, right.uid)
	check(g.armor_of(right) == 1, "Armadura adjacente: silenciar quem recebe não tira o que o vizinho dá")
	g._apply_effect(0, { "action": "silence", "target": "enemy_unit" }, guard.uid)
	check(g.armor_of(right) == 0, "Armadura adjacente: silenciar o Bastionário desliga a Constante dele")
	check(g.armor_of(left) == 0, "Armadura adjacente: o Bastionário silenciado também não dá ao outro lado")


func _test_adjacent_armor() -> void:
	var g := _new_game()
	var left := _put(g, 0, "bastionario_de_basalto")
	var guard := _put(g, 0, "bastionario_de_basalto")
	var right := _put(g, 0, "escudeiro_de_cascalho")
	var far := _put(g, 0, "escudeiro_de_cascalho")
	check(
		g.armor_of(left) == 1 and g.armor_of(guard) == 1 and g.armor_of(right) == 1,
		"Armadura adjacente vem dos vizinhos, não da própria unidade",
	)
	check(g.armor_of(far) == 0, "unidade longe do Bastionário não recebe")
	check(g.deal_damage(right.uid, 1, null) == 1, "dano 1 passa mesmo com a Armadura adjacente (mínimo 1)")
	# Contador Exagerado doubles the adjacent Armadura (a text Constante), and never stacks
	_put(g, 0, "contador_exagerado")
	check(g.armor_of(right) == 2 and g.armor_of(left) == 2, "Contador: a Armadura adjacente conta em dobro")
	check(g.armor_of(far) == 0, "Contador: quem não está ao lado de um Bastionário continua sem Armadura")
	_put(g, 0, "contador_exagerado")
	check(g.armor_of(right) == 2, "Contador: dois Contadores não dão x4 na Armadura adjacente")


## Atordoamento (auto-exhausting status with Congelada's timing, never stacks) and the cap_stats effect behind Última Badalada.
## Elias, Oráculo: Ao Entrar stuns up to 2 different enemy units; Ao Ativar (instantâneo) counters only cheap things on the stack.
func _test_elias_oraculo() -> void:
	_tspell("t_cheap_spell", "instantaneo", [{ "trigger": "on_play", "action": "damage", "target": "enemy_leader", "amount": 1 }])
	CardDB.data()["cards"]["t_cheap_spell"]["cost"] = 2
	_tspell("t_dear_spell", "instantaneo", [{ "trigger": "on_play", "action": "damage", "target": "enemy_leader", "amount": 1 }])
	CardDB.data()["cards"]["t_dear_spell"]["cost"] = 3
	_tcard("t_elias_victim", 1, 9, [])

	# Ao Entrar: the 2 stuns go to 2 different enemy units (the same unit can't be picked twice)
	var g := _new_game()
	_quiet(g)
	var victim := _put(g, 1, "t_elias_victim")
	var second_victim := _put(g, 1, "t_elias_victim")
	var elias_a := _give(g, 0, "elias_oraculo")
	g.players[0]["momentum"] = 4
	g.play_card(0, elias_a, 0)
	_resolve_stack(g)
	if g.phase == "enter_target":
		g.choose_enter_target(0, victim.uid)
		g.choose_enter_target(0, victim.uid) # refused: same unit
		check(g.phase == "enter_target", "Elias: a mesma unidade não pode receber a segunda escolha")
		g.choose_enter_target(0, second_victim.uid)
		_resolve_stack(g)
	if g.phase == "search" and g.pending_search.get("scry", false):
		var elias_looked: Array = []
		for option in g.pending_search["cards"]:
			elias_looked.append(int(option["uid"]))
		g.resolve_scry(0, [], elias_looked)
	check(victim.is_stunned() and second_victim.is_stunned(), "Elias: 2 unidades inimigas diferentes ficam Atordoadas")

	# Ao Ativar: answers a cheap card, cannot target an expensive one
	g = _new_game()
	_quiet(g)
	g.set_auto_pass(0, false)
	g.set_auto_pass(1, false)
	var elias := _put(g, 1, "elias_oraculo")
	check(elias.card_id == "elias_oraculo", "Elias existe no banco de cartas")
	var cheap := _give(g, 0, "t_cheap_spell")
	var dear := _give(g, 0, "t_dear_spell")
	g.players[0]["momentum"] = 6
	g.players[1]["momentum"] = 3
	var foe_hp: int = g.players[1]["leader_hp"]
	g.play_card(0, dear, 0)
	var ability: Dictionary = CardDB.card("elias_oraculo")["activated"]
	check(g.valid_targets(1, "enemy_stack", elias.uid, false, ability["effects"]).is_empty(), "Elias não pode anular carta de custo 3")
	_resolve_stack(g)
	check(g.players[1]["leader_hp"] == foe_hp - 1, "a carta de custo 3 resolveu normalmente")

	g.players[0]["momentum"] = 6
	g.play_card(0, cheap, 0)
	var targets: Array = g.valid_targets(1, "enemy_stack", elias.uid, false, ability["effects"])
	check(targets.size() == 1, "Elias pode mirar a carta de custo 2 na pilha")
	check(g.can_activate(1, elias.uid), "Elias ativa em velocidade instantânea na vez do oponente")
	var hp_before: int = g.players[1]["leader_hp"]
	g.activate(1, elias.uid, targets[0])
	check(elias.exhausted, "Elias fica exausto ao anular")
	_resolve_stack(g)
	check(g.players[1]["leader_hp"] == hp_before, "a carta de custo 2 foi anulada: sem dano")


func _test_cortejo_de_cinzas() -> void:
	# "side": "enemy" summons the tokens for the opponent, and the caster draws 2
	var g := _new_game()
	_quiet(g)
	var cortejo := _give(g, 0, "cortejo_de_cinzas")
	g.players[0]["momentum"] = 3
	var hand_before: int = g.players[0]["hand"].size()
	var enemy_board_before := _board_count(g, 1)
	var own_board_before := _board_count(g, 0)
	g.play_card(0, cortejo, 0)
	_resolve_stack(g)
	check(
		_board_count(g, 1) == enemy_board_before + 2,
		"Cortejo: o oponente recebe 2 fichas (%d)" % (_board_count(g, 1) - enemy_board_before),
	)
	check(_board_count(g, 0) == own_board_before, "Cortejo: nenhuma ficha entra do lado de quem jogou")
	check(g.players[0]["hand"].size() == hand_before - 1 + 2, "Cortejo: quem jogou compra 2 cartas")

	# a nearly full enemy board only takes what fits
	g = _new_game()
	_quiet(g)
	while g.has_free_slot(1):
		_put(g, 1, "espirito_choroso")
	var free_filled := _board_count(g, 1)
	cortejo = _give(g, 0, "cortejo_de_cinzas")
	g.players[0]["momentum"] = 3
	g.play_card(0, cortejo, 0)
	_resolve_stack(g)
	check(_board_count(g, 1) == free_filled, "Cortejo: campo cheio do oponente não ganha fichas extras")


## Sven: the Dragão Negro taken from the top 4 costs 3 less this turn but never below 1, and he grows with the other Dragões Negros.
func _test_sven() -> void:
	_tcard("t_sven_dn", 2, 2, [])
	CardDB.card("t_sven_dn")["tribe"] = ["dragoes_negros"]
	CardDB.card("t_sven_dn")["cost"] = 4
	_tcard("t_sven_dn_cheap", 1, 1, [])
	CardDB.card("t_sven_dn_cheap")["tribe"] = ["dragoes_negros"]
	CardDB.card("t_sven_dn_cheap")["cost"] = 2

	var g := _new_game()
	_quiet(g)
	g.players[0]["deck"].append(Card.new(g._uid(), "t_sven_dn", 0, "deck"))
	_put(g, 0, "sven")
	var taken: Array = g.players[0]["hand"].filter(
		func(c: Card):
			return c.card_id == "t_sven_dn",
	)
	check(
		taken.size() == 1 and g.cost_of(0, taken[0].data(), taken[0]) == 1,
		"Sven: a carta de custo 4 pega custa 1 neste turno (4 - 3)",
	)

	g = _new_game()
	_quiet(g)
	g.players[0]["deck"].append(Card.new(g._uid(), "t_sven_dn_cheap", 0, "deck"))
	_put(g, 0, "sven")
	var cheap: Array = g.players[0]["hand"].filter(
		func(c: Card):
			return c.card_id == "t_sven_dn_cheap",
	)
	check(cheap.size() == 1 and g.cost_of(0, cheap[0].data(), cheap[0]) == 1, "Sven: a carta de custo 2 pega nunca custa 0 (piso 1)")

	g = _new_game()
	_quiet(g)
	var sven := _put(g, 0, "sven")
	g.refresh_scaling()
	check(g.atk_of(sven) == 2, "Sven: sozinho continua 2/3")
	_put(g, 0, "t_sven_dn")
	_put(g, 0, "t_sven_dn_cheap")
	g.refresh_scaling()
	check(
		g.atk_of(sven) == 4 and sven.hp_total() == 5,
		"Sven: +1/+1 por outro Dragão Negro que você controla (%d/%d)" % [g.atk_of(sven), sven.hp_total()],
	)


func _test_vincent_e_vesper() -> void:
	# Vincent: when he dies he teleports back to the hand and costs 1 more each time
	var g := _new_game()
	_quiet(g)
	var vincent := _put(g, 0, "vincent_morvane")
	var base_cost: int = CardDB.card("vincent_morvane")["cost"]
	_kill(g, vincent)
	check(g.find_unit(vincent.uid) == null, "Vincent: saiu do campo ao morrer")
	var in_hand: Array = g.players[0]["hand"].filter(
		func(c: Card):
			return c.card_id == "vincent_morvane",
	)
	check(in_hand.size() == 1, "Vincent: volta para a mão ao morrer (%d)" % in_hand.size())
	if in_hand.size() == 1:
		check(in_hand[0].cost_mod == 1, "Vincent: volta custando 1 a mais (%d)" % in_hand[0].cost_mod)
		var again := _put(g, 0, "vincent_morvane")
		again.cost_mod = in_hand[0].cost_mod
		_kill(g, again)
		var second: Array = g.players[0]["hand"].filter(
			func(c: Card):
				return c.card_id == "vincent_morvane" and c.cost_mod >= 2,
		)
		check(not second.is_empty(), "Vincent: a segunda morte soma mais 1 ao custo (base %d)" % base_cost)

	# Vincent's Ao Entrar: the chosen other ally goes back to its owner's hand costing 2 less this turn; Ímpeto lets him attack right away
	g = _new_game()
	_quiet(g)
	_tcard("t_vin_ally", 2, 3, [])
	CardDB.card("t_vin_ally")["cost"] = 4
	var ally := _put(g, 0, "t_vin_ally")
	g.players[0]["momentum"] = 10
	g.players[0]["turn_start_momentum"] = 10
	_play_aimed(g, 0, "vincent_morvane", ally.uid)
	check(
		g.find_unit(ally.uid) == null and _zone_has(g, 0, "hand", "t_vin_ally"),
		"Vincent: Ao Entrar devolve a outra unidade aliada à mão",
	)
	var bounced: Array = g.players[0]["hand"].filter(
		func(c: Card):
			return c.card_id == "t_vin_ally",
	)
	check(
		bounced.size() == 1 and bounced[0].turn_discount == 2 and g.cost_of(0, bounced[0].data(), bounced[0]) == 2,
		"Vincent: a unidade devolvida custa 2 a menos neste turno",
	)
	check(CardDB.card("vincent_morvane")["keywords"].has("impeto"), "Vincent: tem Ímpeto")

	# Calvin (efeito trocado com a Vesper em 2026-11-22): Ao Atingir o Líder shows the whole enemy hand; only a card that is not a unit can go to the bottom of their deck, and it costs a discard
	_tcard("t_vesper_foe", 1, 1, [])
	check(CardDB.card("calvin_sem_face")["keywords"].has("furtividade"), "Calvin: tem Furtividade")
	var g_vesper := _vesper_game(["bola_de_fogo", "t_vesper_foe"])
	var spy: Card = g_vesper["spy"]
	g = g_vesper["game"]
	var foe_spell: Card = g.players[1]["hand"][0]
	var foe_unit: Card = g.players[1]["hand"][1]
	var foe_deck_before: int = g.players[1]["deck"].size()
	var my_hand_before: int = g.players[0]["hand"].size()
	_vesper_hits_leader(g, spy)
	check(g.phase == "search" and g.decider() == 0, "Calvin: quem escolhe é o dono dela (%s)" % g.phase)
	check(
		g.pending_search.get("looked_cards", []).size() == 2 and g.pending_search["cards"].size() == 1,
		"Calvin: vê a mão toda, mas só a que não é unidade pode ser escolhida",
	)
	check(g.choose_search(0, foe_unit.uid).is_empty() and g.phase == "search", "Calvin: uma unidade não pode ser escolhida")
	g.choose_search(0, foe_spell.uid)
	check(g.players[1]["hand"] == [foe_unit], "Calvin: a carta escolhida sai da mão do oponente")
	check(
		g.players[1]["deck"].size() == foe_deck_before + 1 and g.players[1]["deck"][0] == foe_spell,
		"Calvin: a carta escolhida vai para o fundo do deck do oponente",
	)
	check(
		g.phase == "search" and g.pending_search.get("discard_hand", false) and int(g.pending_search["discards_left"]) == 1,
		"Calvin: mandar a carta custa descartar 1 da mão dela",
	)
	g.choose_search(0, int(g.pending_search["cards"][0]["uid"]))
	check(g.phase != "search" and g.players[0]["hand"].size() == my_hand_before - 1, "Calvin: descartou 1 e a escolha fecha")

	# declining keeps both hands untouched and costs nothing
	g_vesper = _vesper_game(["bola_de_fogo"])
	g = g_vesper["game"]
	my_hand_before = g.players[0]["hand"].size()
	_vesper_hits_leader(g, g_vesper["spy"])
	g.choose_search(0, 0)
	check(
		g.phase != "search" and g.players[1]["hand"].size() == 1 and g.players[0]["hand"].size() == my_hand_before,
		"Calvin: recusar não move nem custa nada",
	)

	# a hand with only units can be looked at but nothing is offered
	g_vesper = _vesper_game(["t_vesper_foe"])
	g = g_vesper["game"]
	_vesper_hits_leader(g, g_vesper["spy"])
	check(g.phase == "search" and g.pending_search["cards"].is_empty(), "Calvin: mão só de unidades não oferece nenhuma carta")

	# an empty hand opens nothing
	g_vesper = _vesper_game([])
	g = g_vesper["game"]
	_vesper_hits_leader(g, g_vesper["spy"])
	check(g.phase != "search", "Calvin: mão vazia não abre escolha")


## The five Dragões Negros figurantes of the Drake prebuilt: Recruta Cinzento, Mensageira Ilse Rott, Calvin Sem-Face,
## Convocação Muda and Carga do Sapador.
func _test_figurantes_dragoes_negros() -> void:
	_tcard("t_dn_foe", 1, 3, [])
	_tcard("t_dn_ally", 1, 1, [])
	CardDB.card("t_dn_ally")["tribe"] = ["dragoes_negros"]
	_tcard("t_dn_other", 1, 1, [])

	# Recruta Cinzento: Ao Morrer deals 1 damage to a random enemy unit
	var g := _new_game()
	_quiet(g)
	var recruit := _put(g, 0, "recruta_cinzento")
	var recruit_victim := _put(g, 1, "t_dn_foe")
	_kill(g, recruit)
	check(recruit_victim.damage == 1, "Recruta Cinzento: ao morrer causa 1 de dano a uma unidade inimiga (%d)" % recruit_victim.damage)
	check(CardDB.card("recruta_cinzento")["keywords"].has("impeto"), "Recruta Cinzento: tem Ímpeto")

	# Mensageira Ilse Rott: may sacrifice another ally to draw 1; declining changes nothing
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var fodder := _put(g, 0, "t_dn_other")
	var messenger_uid := _give(g, 0, "mensageira_ilse_rott")
	g.play_card(0, messenger_uid)
	var hand_after_play: int = g.players[0]["hand"].size()
	check(g.phase == "enter_target", "Mensageira: pede a unidade a sacrificar")
	g.choose_enter_target(0, fodder.uid)
	check(
		g.find_unit(fodder.uid) == null and g.players[0]["hand"].size() == hand_after_play + 1,
		"Mensageira: sacrifica o aliado e compra 1 carta",
	)
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var spared := _put(g, 0, "t_dn_other")
	g.play_card(0, _give(g, 0, "mensageira_ilse_rott"))
	hand_after_play = g.players[0]["hand"].size()
	g.choose_enter_target(0, 0)
	check(
		g.find_unit(spared.uid) != null and g.players[0]["hand"].size() == hand_after_play,
		"Mensageira: recusar o sacrifício não compra carta",
	)
	check(CardDB.card("mensageira_ilse_rott")["keywords"].has("esquiva"), "Mensageira: tem Esquiva")

	# Seraphina Vesper: her Ao Entrar asks the opponent to choose and discard one card from their hand
	_tcard("t_calvin_foe", 1, 1, [])
	g = _new_game()
	_quiet(g)
	g.players[1]["hand"].clear()
	var vesper_discard := Card.new(g._uid(), "t_calvin_foe", 1, "hand")
	var vesper_keep := Card.new(g._uid(), "t_dn_other", 1, "hand")
	g.players[1]["hand"] = [vesper_discard, vesper_keep]
	g._summon(0, Card.new(g._uid(), "seraphina_vesper", 0), false, 0)
	_run_queued_enters_now(g)
	check(g.phase == "search" and g.decider() == 1, "Vesper: o oponente escolhe o descarte no Ao Entrar")
	check(g.pending_search["cards"].size() == 2, "Vesper: o oponente pode escolher qualquer carta da própria mão")
	g.choose_search(1, vesper_discard.uid)
	check(
		g.phase != "search" and g.players[1]["hand"] == [vesper_keep] and g.players[1]["graveyard"].has(vesper_discard),
		"Vesper: o oponente descarta a carta escolhida para o próprio cemitério",
	)
	g = _new_game()
	_quiet(g)
	g.players[1]["hand"].clear()
	g._summon(0, Card.new(g._uid(), "seraphina_vesper", 0), false, 0)
	_run_queued_enters_now(g)
	check(g.phase != "search", "Vesper: mão vazia do oponente não abre escolha")

	# Her original Ao Atingir o Líder effect remains: the owner picks an enemy card and pays a discard
	var vesper_game := _vesper_game(["t_calvin_foe", "t_dn_other"], "seraphina_vesper")
	g = vesper_game["game"]
	var pick_one: Card = g.players[1]["hand"][0]
	var keep_one: Card = g.players[1]["hand"][1]
	var vesper_hand_before: int = g.players[0]["hand"].size()
	_vesper_hits_leader(g, vesper_game["spy"])
	check(g.phase == "search" and g.decider() == 0, "Vesper: quem escolhe a carta inimiga é a dona dela")
	g.choose_search(0, pick_one.uid)
	check(
		g.players[1]["hand"] == [keep_one] and g.players[1]["graveyard"].has(pick_one),
		"Vesper: a carta escolhida vai da mão do oponente para o cemitério dele",
	)
	check(
		g.phase == "search" and g.pending_search.get("discard_hand", false) and int(g.pending_search["discards_left"]) == 1,
		"Vesper: o efeito original ainda custa descartar 1 carta da própria mão",
	)
	g.choose_search(0, int(g.pending_search["cards"][0]["uid"]))
	check(g.phase != "search" and g.players[0]["hand"].size() == vesper_hand_before - 1, "Vesper: paga o descarte do efeito original")

	check(CardDB.card("seraphina_vesper")["keywords"].has("furtividade"), "Vesper: tem Furtividade")
	check(
		int(CardDB.card("seraphina_vesper")["atk"]) == 4 and int(CardDB.card("seraphina_vesper")["hp"]) == 2,
		"Vesper: é 4/2",
	)

	# Convocação Muda: only a Dragão Negro ally can be aimed at; it gets +1 Ataque and Ímpeto this turn only
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var dragon := _put(g, 0, "t_dn_ally")
	var human := _put(g, 0, "t_dn_other")
	var targets: Array = g.card_targets(0, CardDB.card("convocacao_muda"))
	check(targets.has(dragon.uid) and not targets.has(human.uid), "Convocação Muda: só mira Dragão Negro aliado")
	var atk_before: int = g.atk_of(dragon)
	g.play_card(0, _give(g, 0, "convocacao_muda"), dragon.uid)
	_resolve_stack(g)
	check(g.atk_of(dragon) == atk_before + 1 and g.has_kw(dragon, "impeto"), "Convocação Muda: +1 Ataque e Ímpeto")
	g.end_turn(0)
	check(g.atk_of(dragon) == atk_before and not g.has_kw(dragon, "impeto"), "Convocação Muda: o bônus acaba no fim do turno")

	# Carga do Sapador: the sacrifice is the price, then 3 damage to the target and 1 to its neighbours
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var sapper := _put(g, 0, "t_dn_ally")
	var west := _put(g, 1, "t_dn_foe")
	var center := _put(g, 1, "t_dn_foe")
	var east := _put(g, 1, "t_dn_foe")
	var spell_uid := _give(g, 0, "carga_do_sapador")
	check(g.can_play(0, spell_uid), "Carga do Sapador: com um aliado para sacrificar dá para jogar")
	g.play_card(0, spell_uid, center.uid, sapper.uid)
	check(g.find_unit(sapper.uid) == null, "Carga do Sapador: o aliado é sacrificado ao jogar")
	_resolve_stack(g)
	check(
		g.find_unit(center.uid) == null and west.damage == 1 and east.damage == 1,
		"Carga do Sapador: 3 de dano ao alvo e 1 aos adjacentes (%d/%d)" % [west.damage, east.damage],
	)
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	_put(g, 1, "t_dn_foe")
	check(not g.can_play(0, _give(g, 0, "carga_do_sapador")), "Carga do Sapador: sem aliado para sacrificar não dá para jogar")


## A fresh game with Vesper (or another spy card) on player 0's board and the given cards in player 1's hand.
func _vesper_game(foe_hand_ids: Array, spy_card_id := "calvin_sem_face") -> Dictionary:
	var g := _new_game()
	_quiet(g)
	g.active = 0
	var spy := _put(g, 0, spy_card_id)
	var foe_hand: Array = []
	for card_id in foe_hand_ids:
		foe_hand.append(Card.new(g._uid(), card_id, 1, "hand"))
	g.players[1]["hand"] = foe_hand
	return { "game": g, "spy": spy }


## A real attack on the Leader, with every response window passed, so Vesper's Ao Atingir o Líder resolves.
func _vesper_hits_leader(g: GameState, spy: Card) -> void:
	_hit(g, spy)
	_pass_windows(g)
	_resolve_stack(g)


func _board_count(g: GameState, p: int) -> int:
	return g.players[p]["board"].size()


func _test_stun_and_cap() -> void:
	_tcard("t_stn_hit", 1, 5, [])
	_tcard("t_stn_vic", 3, 5, [])
	var g := _new_game()
	_quiet(g)
	var hitter := _put(g, 0, "t_stn_hit")
	var victim := _put(g, 1, "t_stn_vic")
	check(not victim.exhausted and not victim.is_stunned(), "atordoamento: unidade começa em pé e sem marcador")
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, victim.uid)
	check(
		victim.is_stunned() and victim.exhausted,
		"atordoar: a unidade fica Atordoada e exausta na hora",
	)
	check(not g.can_attack(victim) and victim.rapidez_total() == 0, "atordoada: não ataca e a Rapidez é suprimida")
	check(g.combat_system().attack_targets(hitter).has(victim.uid), "atordoada: está exausta, então pode ser desafiada")
	_hit(g, hitter, victim.uid)
	check(hitter.damage == 3 and victim.damage == 1, "atordoada: desafiada, revida com o ATK cheio")
	# never stacks: stunning again only renews the deadline (same turn here, so nothing changes)
	var stunned_until := victim.stunned
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, victim.uid)
	check(victim.stunned == stunned_until, "atordoar de novo na mesma janela não acumula nem prolonga")
	# recovers at the END of the next turn and untaps at once
	_quiet(g)
	g.end_turn(0)
	check(g.active == 1 and victim.is_stunned() and victim.exhausted, "turno do dono: segue Atordoada e NÃO desvira")
	_quiet(g)
	g.end_turn(1)
	check(g.active == 0 and not victim.is_stunned() and not victim.exhausted, "fim do turno seguinte: recupera e desvira na hora")
	_quiet(g)
	g.end_turn(0)
	check(g.active == 1 and not victim.exhausted and g.can_attack(victim), "início do turno seguinte do dono: pronta e ataca")
	# stunning again one turn later renews the deadline to the end of the turn after THAT, still one stun
	g.end_turn(1)
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, victim.uid)
	var first_deadline := victim.stunned
	g.end_turn(0)
	g._apply_effect(1, { "action": "stun", "target": "enemy_unit" }, victim.uid)
	check(victim.stunned == first_deadline + 1, "atordoar de novo renova o prazo (não soma)")
	# a stunned Provocação forces nothing
	_tcard("t_stn_taunt", 2, 5, [])
	CardDB.data()["cards"]["t_stn_taunt"]["keywords"] = ["provocacao"]
	g = _new_game()
	_quiet(g)
	hitter = _put(g, 0, "t_stn_hit")
	var taunt := _put(g, 1, "t_stn_taunt")
	taunt.exhausted = true
	check(g.combat_system().attack_targets(hitter) == [taunt.uid], "Provocação exausta obriga o ataque")
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, taunt.uid)
	check(g.combat_system().forced_taunts(hitter).is_empty(), "Provocação atordoada não obriga ataques")
	# Escudo Mágico cancels the stun aimed at it, like it cancels a freeze
	var shielded := _put(g, 1, "t_stn_vic")
	shielded.magic_shield = true
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, shielded.uid, SPELL_SOURCE)
	check(not shielded.is_stunned() and not shielded.magic_shield, "Escudo Mágico anula o atordoamento")
	# the shield cancels the whole card on that unit: Lianas Capturantes' -3 Ataque must not land after the exhaust is cancelled
	g = _new_game()
	_quiet(g)
	var vines_target := _put(g, 1, "t_stn_vic")
	vines_target.magic_shield = true
	var vines_atk_before := g.atk_of(vines_target)
	g._run_effect_dicts(0, CardDB.card("lianas_capturantes")["effects"], "on_play", vines_target.uid, 0, "lianas_capturantes")
	check(
		not vines_target.magic_shield and not vines_target.exhausted and g.atk_of(vines_target) == vines_atk_before,
		"Escudo Mágico cancela todos os efeitos da carta na unidade (exaurir e -3 Ataque)",
	)
	g._run_effect_dicts(0, CardDB.card("lianas_capturantes")["effects"], "on_play", vines_target.uid, 0)
	check(
		vines_target.exhausted and g.atk_of(vines_target) == maxi(0, vines_atk_before - 3),
		"sem escudo, Lianas Capturantes exaure e dá -3 Ataque",
	)
	# Repique's hits are rolled at random: all of them pass through Escudo Mágico and it stays
	g = _new_game()
	_quiet(g)
	_tcard("t_rep_vic", 1, 20, [])
	var repique_target := _put(g, 1, "t_rep_vic")
	repique_target.magic_shield = true
	g._run_effect_dicts(0, CardDB.card("repique_desgovernado")["effects"], "on_play", 0, 0, "repique_desgovernado")
	check(
		repique_target.magic_shield and repique_target.damage == 8,
		"Repique Desgovernado: hits aleatórios passam pelo Escudo Mágico (os 8 acertam e ele fica)",
	)
	# save/load keeps the markers
	var restored := Card.from_dict(taunt.to_dict(), "board", 1)
	check(restored.is_stunned(), "atordoamento sobrevive a salvar e carregar")

	# cap_stats: big units shrink, small ones stay, damage never kills, temporary bonuses go first
	_tcard("t_cap_big", 5, 5, [])
	_tcard("t_cap_small", 1, 1, [])
	g = _new_game()
	_quiet(g)
	var big := _put(g, 0, "t_cap_big")
	var small := _put(g, 1, "t_cap_small")
	var wounded := _put(g, 1, "t_cap_big")
	wounded.damage = 4
	var buffed := _put(g, 0, "t_cap_big")
	buffed.temp_atk = 2
	buffed.temp_hp = 2
	g._apply_effect(0, { "action": "cap_stats", "target": "all_units", "atk": 2, "hp": 2 }, big.uid)
	g._apply_effect(0, { "action": "cap_stats", "target": "all_units", "atk": 2, "hp": 2 }, small.uid)
	g._apply_effect(0, { "action": "cap_stats", "target": "all_units", "atk": 2, "hp": 2 }, wounded.uid)
	g._apply_effect(0, { "action": "cap_stats", "target": "all_units", "atk": 2, "hp": 2 }, buffed.uid)
	check(g.atk_of(big) == 2 and big.hp_left() == 2, "cap_stats: 5/5 vira 2/2 (inclusive a unidade de quem joga)")
	check(g.atk_of(small) == 1 and small.hp_left() == 1, "cap_stats: unidade menor não cresce")
	check(wounded.hp_left() == 1 and g.find_unit(wounded.uid) != null, "cap_stats: unidade ferida (1 de Vida) fica com 1 e não morre")
	check(
		buffed.temp_atk == 0 and buffed.temp_hp == 0 and g.atk_of(buffed) == 2 and buffed.hp_left() == 2,
		"cap_stats: bônus temporário sai primeiro e o resultado é 2/2",
	)
	g._apply_effect(0, { "action": "buff", "target": "ally_unit", "atk": 3, "hp": 3 }, big.uid)
	check(g.atk_of(big) == 5 and big.hp_left() == 5, "cap_stats não é trava: buffs depois ainda crescem a unidade")

	# the real spell: Última Badalada in a Sagrada vs Fogo game
	var sg := GameState.new("sagrada", "fogo", 7)
	sg.mulligan(0, [])
	sg.mulligan(1, [])
	_calm_start(sg)
	sg.self_response_enabled = false
	_quiet(sg)
	var cd := CardDB.card("ultima_badalada")
	check(cd["type"] == "spell" and int(cd["cost"]) == 5 and cd["rarity"] == "epic", "Última Badalada: feitiço épico de custo 5")
	check(int(DeckDB.get_deck("sagrada")["cards"].get("ultima_badalada", 0)) == 2, "Última Badalada: 2 cópias no deck Sagrada")
	var wall := _put(sg, 0, "uriel")
	var foe_a := _put(sg, 1, "t_cap_big")
	var foe_b := _put(sg, 1, "t_cap_big")
	sg.players[0]["momentum"] = 30
	_cast_and_resolve(sg, 0, "ultima_badalada")
	check(sg.atk_of(wall) == 2 and wall.hp_left() == 2, "Última Badalada: encolhe a própria unidade (Uriel 5/5 -> 2/2)")
	var survivors: Array = [foe_a, foe_b].filter(
		func(c: Card):
			return sg.find_unit(c.uid) != null,
	)
	check(
		survivors.all(
			func(c: Card):
				return c.is_stunned() and c.exhausted,
		),
		"Última Badalada: todo inimigo que sobrou está atordoado e exausto",
	)
	check(not wall.is_stunned(), "Última Badalada: não atordoa as próprias unidades")
	var total_damage := 0
	for foe in [foe_a, foe_b]:
		total_damage += 2 if sg.find_unit(foe.uid) == null else (2 - foe.hp_left())
	check(total_damage >= 2, "Última Badalada: os 5 golpes de 1 caem nos inimigos (2/2 cada: pode matar)")


func _test_freeze() -> void:
	# Congelada: doesn't attack and doesn't untap until the end of its owner's next turn; ATK stays whole
	_tcard("t_frz_hit", 1, 5, [])
	_tcard("t_frz_vic", 3, 5, [])
	_tcard("t_glacial_freeze_immune", 3, 5, [])
	CardDB.data()["cards"]["t_glacial_freeze_immune"]["element"] = "gelo"
	var g := _new_game()
	_quiet(g)
	var hitter := _put(g, 0, "t_frz_hit")
	var tapped := _put(g, 1, "t_frz_vic")
	var standing := _put(g, 1, "t_frz_vic")
	var glacial := _put(g, 1, "t_glacial_freeze_immune")
	tapped.exhausted = true
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, tapped.uid)
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, standing.uid)
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, glacial.uid)
	check(g.is_frozen(tapped) and g.is_frozen(standing), "congelar marca a unidade")
	check(not g.is_frozen(glacial), "imunidade inata: unidades de Gelo não podem ser congeladas")
	check(g.atk_of(tapped) == 3 and tapped.rapidez_total() == 0, "congelada: ATK segue o mesmo, Rapidez é suprimida (vira 0)")
	check(not standing.exhausted, "congelar não exaure: a unidade em pé continua em pé")
	_quiet(g)
	g.end_turn(0)
	check(
		g.active == 1 and g.is_frozen(tapped) and g.is_frozen(standing),
		"congelada no meu turno: segue congelada no turno seguinte (do dono)",
	)
	check(tapped.exhausted, "congelada: não desvira no início do turno do dono")
	check(not g.can_attack(standing), "congelada: não pode atacar no turno do dono")
	_quiet(g)
	g.end_turn(1)
	check(g.active == 0 and not g.is_frozen(tapped) and not g.is_frozen(standing), "descongela no fim do turno seguinte")
	check(tapped.exhausted, "a exausta só desvira no turno seguinte do dono, já descongelada")
	_quiet(g)
	g.end_turn(0)
	check(g.active == 1 and not tapped.exhausted and g.can_attack(standing), "descongelada: desvira e ataca normalmente")
	# frozen during its owner's own turn (an Instantâneo in their pre-combat): no attack now, and it
	# doesn't guard its Leader through my next turn; it thaws at the end of my turn
	standing.exhausted = true
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, standing.uid)
	check(g.is_frozen(standing), "congelada no próprio turno do dono")
	_quiet(g)
	g.end_turn(1)
	var my_attacker := _put(g, 0, "t_frz_hit")
	check(
		g.active == 0 and g.is_frozen(standing) and g.combat_system().attack_targets(my_attacker).has(GameState.LEADER_UID[1]),
		"congelada no turno do dono: no meu turno segue congelada e não protege o Líder",
	)
	_quiet(g)
	g.end_turn(0)
	check(
		g.active == 1 and not g.is_frozen(standing) and not standing.exhausted,
		"congelada no turno do dono: descongela no fim do meu turno e desvira no turno dele",
	)
	_quiet(g)
	g.end_turn(1)
	# a unit frozen while still summoning sick is no exception: it can't attack in its owner's next turn
	var fresh := _put(g, 1, "t_frz_vic", false)
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, fresh.uid)
	_quiet(g)
	g.end_turn(0)
	check(
		g.active == 1 and g.is_frozen(fresh) and not fresh.sick and not g.can_attack(fresh),
		"congelada com enjoo: no turno do dono, sem enjoo mas sem atacar",
	)
	_quiet(g)
	g.end_turn(1)
	check(not g.is_frozen(fresh), "congelada com enjoo: descongela no fim do turno do dono")
	var s := _put(g, 1, "tritao_lanceiro")
	s.magic_shield = true
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, s.uid, SPELL_SOURCE)
	check(not g.is_frozen(s) and not s.magic_shield, "Escudo Mágico anula congelar")
	# a frozen tapped unit can be challenged and strikes back with its full ATK
	g = _new_game()
	_quiet(g)
	hitter = _put(g, 0, "t_frz_hit")
	var ice := _put(g, 1, "t_frz_vic")
	ice.exhausted = true
	var enemy_leader: int = GameState.LEADER_UID[1]
	check(
		g.combat_system().attack_targets(hitter) == [ice.uid, enemy_leader],
		"exausta não congelada: pode ser desafiada ou ignorada (a face segue aberta)",
	)
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, ice.uid)
	var targets: Array = g.combat_system().attack_targets(hitter)
	check(targets.has(ice.uid) and targets.has(enemy_leader), "congelada exausta: pode ser desafiada e o Líder segue como alvo")
	var guard := _put(g, 1, "t_frz_vic")
	guard.exhausted = true
	check(g.combat_system().attack_targets(hitter).has(enemy_leader), "outra exausta não congelada também não fecha a face")
	_hit(g, hitter, ice.uid)
	check(hitter.damage == 3 and ice.damage == 1, "congelada: desafiada, revida com o ATK cheio")
	# a frozen Provocação forces nothing
	_tcard("t_frz_taunt", 2, 5, [])
	CardDB.data()["cards"]["t_frz_taunt"]["keywords"] = ["provocacao"]
	g = _new_game()
	_quiet(g)
	hitter = _put(g, 0, "t_frz_hit")
	var taunt := _put(g, 1, "t_frz_taunt")
	taunt.exhausted = true
	check(g.combat_system().attack_targets(hitter) == [taunt.uid], "Provocação exausta obriga o ataque")
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, taunt.uid)
	targets = g.combat_system().attack_targets(hitter)
	check(
		g.combat_system().forced_taunts(hitter).is_empty() and targets.has(taunt.uid) and targets.has(GameState.LEADER_UID[1]),
		"Provocação congelada não obriga nem protege o Líder",
	)
	check(
		CardDB.has_essence(CardDB.card("sabrina"), "fluxo") and CardDB.has_element(CardDB.card("sabrina"), "gelo")
		and CardDB.has_element(CardDB.card("sabrina"), "agua"),
		"sabrina é de Fluxo, elemento Gelo e Água",
	)
	# Sabrina: 1 damage, or 3 if the target was already Congelada (a freeze by the same effect doesn't count)
	g = _new_game()
	_quiet(g)
	var cold := _put(g, 1, "t_frz_taunt")
	var warm := _put(g, 1, "t_frz_taunt")
	g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, cold.uid)
	for victim in [cold, warm]:
		g._apply_effect(0, { "action": "damage", "target": "enemy_unit", "amount": 1, "amount_if_frozen": 3 }, victim.uid)
	check(cold.damage == 3 and warm.damage == 1, "dano extra só em alvo já Congelado")
	check(
		CardDB.card("sabrina")["effects"].size() == 1 and not CardDB.card("sabrina")["effects"][0].has("freeze"),
		"sabrina não congela mais",
	)


func _test_overlay_keyword_immunities() -> void:
	var freeze_overlay := CardOverlay.describe("geada_relampago", { }, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	var frozen_overlay := CardOverlay.describe("estilhaco_gelido", { }, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	var burn_overlay := CardOverlay.describe("irina_lancachamas", { }, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	var poison_overlay := CardOverlay.describe("cicuta_no_cha", { }, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	var equipment_overlay := CardOverlay.describe("manoplas_incandescentes", { }, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	var set2_overlay := CardOverlay.describe("randy_cassetete", { }, -1, "", GameState.SNOWBALL_BASE_LEVEL)
	check(
		freeze_overlay.contains("Congelar[/b]") and freeze_overlay.contains("Unidades de Gelo têm imunidade inata ao "),
		"overlay: a menção a Congele explica Congelar e a imunidade de Gelo",
	)
	check(frozen_overlay.contains("Congelar[/b]"), "overlay: a menção a Congelada também explica Congelar")
	check(
		burn_overlay.contains("Queimadura[/b]") and burn_overlay.contains("Unidades de Fogo não recebem"),
		"overlay: a menção a Queimadura explica sua imunidade inata",
	)
	check(
		poison_overlay.contains("Veneno[/b]") and poison_overlay.contains("ou de Metal não recebem"),
		"overlay: a menção a Veneno explica suas imunidades inatas",
	)
	check(
		equipment_overlay.contains("Regra inata:") and equipment_overlay.contains("Uma unidade só pode ter um Equipamento por vez")
		and equipment_overlay.contains("o anterior volta para a mão do dono"),
		"overlay: equipamento explica a regra inata de um equipamento por unidade",
	)
	check(
		set2_overlay.ends_with("[right][font_size=20][color=#888888]002/NUL[/color][/font_size][/right]"),
		"overlay: número e abreviação do set aparecem depois de todo o texto",
	)


func _test_burn() -> void:
	# Queimadura accumulates, uses its periodic-damage rule at the end of the controller's turn, then clears.
	_tcard("t_burn", 1, 8, [])
	_tcard("t_tank", 1, 13, [])
	var g := _new_game()
	_quiet(g)
	var victim := _put(g, 1, "t_burn")
	var tank := _put(g, 1, "t_tank")
	g._apply_effect(0, { "action": "add_dot", "dot": "queimadura", "target": "enemy_unit", "amount": 2 }, victim.uid)
	g._apply_effect(0, { "action": "add_dot", "dot": "queimadura", "target": "enemy_unit", "amount": 1 }, victim.uid)
	check(int(victim.dot_markers.get("queimadura", 0)) == 3, "Queimadura acumula marcadores genéricos")
	check(
		g.dot_damage("veneno", victim, 3) == 6 and g.dot_damage("sangramento", tank, 3) == 6,
		"Veneno e Sangramento causam 2 de dano por marcador, sem depender da Vida máxima",
	)
	pass # (the old half-wear-off helper is gone: every marker wears off at its tick, see the resolve_dot tests)
	victim.temp_hp = 2
	check(
		g.dot_damage("veneno", victim, 3) == 6 and CardDB.keyword("veneno")["name"] == "Veneno"
		and CardDB.keyword("sangramento")["name"] == "Sangramento",
		"Veneno ignora Vida máxima e as keywords estão no dicionário",
	)
	victim.temp_hp = 0
	var before := victim.to_dict()
	var mirror := Card.from_dict(before, "board", 1)
	check(int(mirror.dot_markers.get("queimadura", 0)) == 3, "marcadores de Queimadura sobrevivem ao espelho de rede genérico")
	g._resolve_dot_markers(1)
	check(victim.damage == 3 and victim.dot_markers.is_empty(), "no fim do turno, Queimadura causa o total e remove os marcadores")
	# Queimadura bypasses Armadura and Escudo: the full marker count becomes damage, and the shield stays.
	victim.armor = 1
	victim.shield = true
	victim.dot_markers["queimadura"] = 2
	g._resolve_dot_markers(1)
	check(
		victim.damage == 5 and victim.dot_markers.is_empty() and victim.shield,
		"Queimadura ignora Armadura e Escudo, causando o total e limpando os marcadores",
	)
	# Indestrutível remains the stronger protection currently defined by the game.
	victim.keywords.append("indestrutivel")
	victim.dot_markers["queimadura"] = 2
	g._resolve_dot_markers(1)
	check(victim.damage == 5 and victim.dot_markers.is_empty(), "Queimadura ainda respeita Indestrutível como proteção superior")
	# Escudo Mágico cancels the marker application just like any other targeted effect.
	victim.magic_shield = true
	g._apply_effect(0, { "action": "add_dot", "dot": "queimadura", "target": "enemy_unit", "amount": 2 }, victim.uid, SPELL_SOURCE)
	check(victim.dot_markers.is_empty() and not victim.magic_shield, "Escudo Mágico anula a aplicação de Queimadura")


func _test_condemn() -> void:
	# Condenada: the unit dies at the start of the marker-giver's next turn, even if the source is long gone
	_tcard("t_cdm_vic", 3, 5, [])
	var g := _new_game()
	_quiet(g)
	var first := _put(g, 1, "t_cdm_vic")
	var second := _put(g, 1, "t_cdm_vic")
	var condemn_spec := { "action": "condemn", "target": "enemy_unit" }
	g._apply_effect(0, condemn_spec, first.uid)
	check(first.is_condemned() and not second.is_condemned(), "condenar marca só a unidade alvo")
	check(
		CondemnEffect.new().is_already_applied_to(first) and not CondemnEffect.new().is_already_applied_to(second),
		"condenada: já marcada conta como aplicada",
	)
	var round_trip := Card.from_dict(first.to_dict(), "board", 1)
	check(round_trip.condemned_turn == first.condemned_turn, "condenada: a marca sobrevive a to_dict/from_dict")
	_quiet(g)
	g.end_turn(0)
	check(g.active == 1 and g.find_unit(first.uid) != null, "condenada no meu turno: segue viva no turno do dono")
	_quiet(g)
	g.end_turn(1)
	check(
		g.active == 0 and g.find_unit(first.uid) == null and g.find_unit(second.uid) != null,
		"condenada: morre no início do meu próximo turno",
	)
	# marked during the opponent's own turn: it dies already at the start of my very next turn
	_quiet(g)
	g.end_turn(0)
	g._apply_effect(0, condemn_spec, second.uid)
	_quiet(g)
	g.end_turn(1)
	check(g.active == 0 and g.find_unit(second.uid) == null, "condenada no turno do dono: morre no início do meu turno seguinte")
	# Escudo Mágico cancels the mark
	g = _new_game()
	_quiet(g)
	var shielded := _put(g, 1, "t_cdm_vic")
	shielded.magic_shield = true
	g._apply_effect(0, condemn_spec, shielded.uid, SPELL_SOURCE)
	check(not shielded.is_condemned() and not shielded.magic_shield, "Escudo Mágico anula condenar")
	# Indestrutível survives, and the mark is spent
	var tough := _put(g, 1, "t_cdm_vic")
	tough.keywords.append("indestrutivel")
	g._apply_effect(0, condemn_spec, tough.uid)
	_quiet(g)
	g.end_turn(0)
	g.end_turn(1)
	check(g.find_unit(tough.uid) != null and not tough.is_condemned(), "Indestrutível resiste à condenação e a marca é gasta")
	# leaving the board undoes the mark
	var leaver := _put(g, 1, "t_cdm_vic")
	g._apply_effect(0, condemn_spec, leaver.uid)
	leaver.enter_board(false)
	check(not leaver.is_condemned(), "sair de campo desfaz a condenação")
	# the Ceifador marks two different enemy units, and they still die when it is gone
	g = _new_game()
	_quiet(g)
	var victim_a := _put(g, 1, "t_cdm_vic")
	var victim_b := _put(g, 1, "t_cdm_vic")
	var victim_c := _put(g, 1, "t_cdm_vic")
	g.players[0]["momentum"] = 10
	var reaper_uid := _give(g, 0, "ceifador_do_ultimo_toque")
	g.play_card(0, reaper_uid)
	if g.phase == "enter_target":
		g.choose_enter_target(0, victim_a.uid)
	check(g.phase == "enter_target", "Ceifador: depois do primeiro alvo pede o segundo")
	g.choose_enter_target(0, victim_a.uid)
	check(victim_a.is_condemned() == false and g.phase == "enter_target", "Ceifador: não deixa repetir o mesmo alvo")
	g.choose_enter_target(0, victim_c.uid)
	if g.summon_window:
		g.pass_priority(1)
	var marked := 0
	for victim in [victim_a, victim_b, victim_c]:
		if victim.is_condemned():
			marked += 1
	check(
		victim_a.is_condemned() and victim_c.is_condemned() and not victim_b.is_condemned() and marked == 2,
		"Ceifador: condena exatamente os dois alvos escolhidos",
	)
	var reaper := g.find_unit(reaper_uid)
	if reaper != null:
		_kill(g, reaper)
	check(g.find_unit(reaper_uid) == null, "Ceifador removido de campo")
	_quiet(g)
	g.end_turn(0)
	g.end_turn(1)
	check(_count(g, 1, "t_cdm_vic") == 1, "as duas condenadas morrem mesmo sem o Ceifador em campo")


func _test_setup() -> void:
	var g := GameState.new("fogo", "agua", 1)
	check(
		g.players[0]["hand"].size() == GameState.START_HAND and g.players[1]["hand"].size() == GameState.START_HAND,
		"starting hands",
	)
	check(g.players[0]["deck"].size() == DeckDB.DECK_SIZE - GameState.START_HAND, "incarnation not in deck")
	g.mulligan(0, [g.players[0]["hand"][0].uid])
	g.mulligan(1, [])
	check(g.phase == "main" and g.active == 0 and g.players[0]["momentum"] == 2, "turn 1 starts with the free Reservoir card plus the turn's bottom card")
	check(g.players[0]["hand"].size() == GameState.START_HAND, "no draw turn 1")
	check(
		g.players[0]["reservoir"].size() == 2 and not g.players[0]["reservoir"][0].exhausted and g.players[0]["momentum_float"] == 0,
		"first player starts with two ready Reservoir cards and no float",
	)
	check(
		g.players[1]["reservoir"].size() == 1 and g.players[1]["reservoir"][0].zone == "reservoir" and not g.players[1]["reservoir"][0].exhausted,
		"second player also starts with one ready Reservoir card",
	)
	check(
		g.players[0]["deck"].size() == DeckDB.DECK_SIZE - GameState.START_HAND - 2
		and g.players[1]["deck"].size() == DeckDB.DECK_SIZE - GameState.START_HAND - 1,
		"the Reservoir cards leave the deck",
	)


func _test_first_player() -> void:
	var g := GameState.new("fogo", "agua", 1, 1)
	check(
		g.players[1]["hand"].size() == GameState.START_HAND and g.players[0]["hand"].size() == GameState.START_HAND,
		"first=1: mãos iniciais iguais",
	)
	check(g.decider() == 1, "first=1: mulligan começa pelo jogador 1")
	g.mulligan(1, [])
	check(g.decider() == 0, "first=1: depois o jogador 0")
	check(
		g.players[0]["hand"].all(
			func(card: Card):
				return card.card_id != GameState.SECOND_PLAYER_CRYSTAL_ID,
		),
		"Cristal: não entra antes do mulligan terminar",
	)
	g.mulligan(0, [])
	check(g.phase == "main" and g.active == 1 and g.turn == 1, "first=1: o jogador 1 abre o turno 1")
	check(g.players[1]["hand"].size() == GameState.START_HAND, "first=1: sem compra no turno 1")
	var crystal_uid := 0
	for card: Card in g.players[0]["hand"]:
		if card.card_id == GameState.SECOND_PLAYER_CRYSTAL_ID:
			crystal_uid = card.uid
			break
	check(
		crystal_uid != 0 and g.players[0]["hand"].size() == GameState.START_HAND + 1,
		"Cristal: dado ao segundo jogador após o mulligan",
	)
	check(g.players[0]["reservoir"].size() == 1 and g.players[0]["momentum_float"] == 0, "Cristal: só a carta grátis do Reservatório no início, sem float")
	g.end_turn(1)
	g.players[0]["reservoir"].clear() # keeps the Momentum numbers below about the Cristal alone
	g._sync_reservoir_momentum(0)
	check(g.players[0]["hand"].size() == GameState.START_HAND + 2, "first=1: o segundo compra normalmente no turno dele")
	check(not g.can_store_in_reservoir(0, crystal_uid), "Cristal: sem efeito que libere o depósito, não vai ao Reservatório")
	check(g.can_play(0, crystal_uid), "Cristal: pode ser conjurado normalmente")
	g.players[0]["battery"] = 0
	g.players[1]["battery"] = 0 # an opponent with nothing to respond with lets the Cristal resolve at once
	g.players[1]["reservoir"].clear()
	g._sync_reservoir_momentum(1)
	g.play_card(0, crystal_uid)
	check(
		g.players[0]["momentum_float"] == 1 and g.players[0]["battery"] == GameState.BATTERY_CAP
		and g.budget(0, false) == 1 and g.budget(0, true) == 3,
		"Cristal: concede 1 Momentum flutuante e recarrega a Bateria",
	)
	g._pay(0, 1, true)
	check(
		g.players[0]["momentum_float"] == 1 and g.players[0]["momentum"] == 1 and g.players[0]["battery"] == GameState.BATTERY_CAP - 1,
		"Cristal: um pagamento Rápido gasta a Bateria antes do Momentum flutuante",
	)
	g._pay(0, 2, true)
	check(
		g.players[0]["momentum_float"] == 0 and g.players[0]["momentum"] == 0 and g.players[0]["battery"] == 0,
		"Momentum flutuante é gasto depois da Bateria",
	)
	g.gain_momentum(0, 1)
	g.end_turn(0) # 8 cards in hand: the turn waits for the discard
	g.discard(0, [g.players[0]["hand"][0].uid])
	check(g.players[0]["momentum_float"] == 0 and g.active == 1, "Momentum flutuante não usado expira no fim do turno")
	g.end_turn(1)
	g.discard(1, [g.players[1]["hand"][0].uid])
	check(
		g.active == 0 and g.players[0]["momentum_float"] == 0 and g.players[0]["reservoir"].size() == 1,
		"nos turnos seguintes só a carta do fundo do deck, sem float",
	)


func _test_concede() -> void:
	var g := _new_game()
	var ev := g.concede(1) # off-turn: it is player 0's turn
	check(g.phase == "over" and g.winner == 0, "conceder: o oponente vence, mesmo fora do turno")
	check(
		ev.any(
			func(e):
				return e["type"] == "concede" and e["player"] == 1,
		)
		and ev.any(
			func(e):
				return e["type"] == "game_over" and e["winner"] == 0,
		),
		"conceder: eventos concede + game_over",
	)
	check(g.concede(0).is_empty() and g.winner == 0, "conceder: sem efeito depois do fim")
	g = _new_game()
	g.concede(0)
	check(g.winner == 1, "conceder: o jogador 0 desiste, o 1 vence")


func _test_combat() -> void:
	# only a tapped (exhausted) enemy can be challenged; the faster unit strikes first
	var g := _new_game()
	_quiet(g)
	var a := _put(g, 0, "kai") # 2/2, Rapidez 1
	var b := _put(g, 1, "tritao_lanceiro") # 2/2, sem Rapidez, Ao Ser Desafiada: 1 de dano ao atacante
	check(g.attack_targets(a) == [GameState.LEADER_UID[1]], "unidade pronta não pode ser desafiada: só o Líder é alvo")
	b.exhausted = true
	check(g.attack_targets(a) == [b.uid, GameState.LEADER_UID[1]], "unidade exaurida pode ser desafiada (e não fecha o Líder)")
	_hit(g, a, b.uid)
	check(g.find_unit(b.uid) == null, "Rapidez 1 mata o desafiado (sem Rapidez) antes dele revidar")
	check(not g.find_unit(a.uid) == null and a.damage == 1 and a.exhausted, "o atacante exaure e só leva o 1 do Tritão")

	# equal Rapidez: both strike at the same time; hitting the Leader takes nothing back
	_tcard("t_c33", 3, 3, [])
	g = _new_game()
	_quiet(g)
	var left := _put(g, 0, "t_c33")
	var right := _put(g, 1, "t_c33")
	right.exhausted = true
	_hit(g, left, right.uid)
	check(g.find_unit(left.uid) == null and g.find_unit(right.uid) == null, "mesma Rapidez: os dois morrem")
	g = _new_game()
	_quiet(g)
	var face := _put(g, 0, "t_c33")
	_put(g, 1, "t_c33") # standing (not tapped): it doesn't close the face
	var leader_hp: int = g.players[1]["leader_hp"]
	_hit(g, face)
	check(g.players[1]["leader_hp"] == leader_hp - 3 and face.damage == 0, "atacar o Líder: dano na face, nada volta")
	check(g.phase == "main" and g.players[0]["attacked"], "sem atacantes sobrando, o combate acaba sozinho")

	# Ímpeto: the turn it enters, the unit may only challenge; the Leader's face waits a turn
	g = _new_game()
	_quiet(g)
	var rushing := _put(g, 0, "ronan", false) # Ímpeto, still summoning sick
	check(g.attack_targets(rushing).is_empty(), "Ímpeto recém-chegado: sem unidade exaurida, não há o que atacar")
	var tapped_enemy := _put(g, 1, "t_c33")
	tapped_enemy.exhausted = true
	check(g.attack_targets(rushing) == [tapped_enemy.uid], "Ímpeto recém-chegado: só desafia, o Líder fica para o próximo turno")
	rushing.sick = false
	check(
		g.attack_targets(rushing) == [tapped_enemy.uid, GameState.LEADER_UID[1]],
		"Ímpeto no turno seguinte: unidade normal, desafia a exaurida ou vai no Líder",
	)
	g.players[1]["board"].erase(tapped_enemy)
	check(g.attack_targets(rushing) == [GameState.LEADER_UID[1]], "Ímpeto no turno seguinte: sem exauridas, o Líder volta a ser alvo")

	# Rompante: the turn it enters, the unit ignores ordinary tapped units and hits the Leader; only a tapped Provocação stops it
	g = _new_game()
	_quiet(g)
	var charging := _put(g, 0, "faisca_errante", false) # Rompante, still summoning sick
	var tapped_foe := _put(g, 1, "t_c33")
	tapped_foe.exhausted = true
	check(g.can_attack(charging), "Rompante recém-chegado pode atacar")
	check(g.attack_targets(charging) == [GameState.LEADER_UID[1]], "Rompante recém-chegado: só o Líder é alvo")
	check(not g.can_challenge(charging, tapped_foe), "Rompante recém-chegado não desafia")
	var taunt_foe := _put(g, 1, "esqueleto_guerreiro") # Provocação
	taunt_foe.exhausted = true
	check(g.attack_targets(charging) == [taunt_foe.uid], "Rompante recém-chegado: a Provocação exaurida a obriga a desafiar")
	check(_hit(g, charging).is_empty(), "Rompante recém-chegado não passa por cima da Provocação")
	g.players[1]["board"].erase(taunt_foe)
	var leader_before: int = g.players[1]["leader_hp"]
	_hit(g, charging, GameState.LEADER_UID[1])
	check(g.players[1]["leader_hp"] == leader_before - 1 and charging.exhausted, "Rompante bate no Líder e fica exausta")
	charging.sick = false
	charging.exhausted = false
	check(
		g.attack_targets(charging) == [tapped_foe.uid, GameState.LEADER_UID[1]],
		"Rompante no turno seguinte: unidade normal, desafia a exaurida ou vai no Líder",
	)

	# Voo: a flying attacker sails over ordinary tapped units, so it may challenge them or hit the Leader
	g = _new_game()
	_quiet(g)
	var flyer := _put(g, 0, "gaivota_da_tempestade")
	var grounded_foe := _put(g, 1, "t_c33")
	grounded_foe.exhausted = true
	check(g.has_kw(flyer, "voo"), "teste Voo: a Gaivota da Tempestade voa")
	check(
		g.attack_targets(flyer) == [grounded_foe.uid, GameState.LEADER_UID[1]],
		"Voo: pode desafiar a exaurida ou ir direto no Líder",
	)

	# Sobrepujança against Escudo: the shield soaks the hit, the excess goes to the Leader
	g = _new_game()
	_quiet(g)
	var t := _put(g, 0, "kael_drath_vulcano") # 5/8 sobrepujança
	var s := _put(g, 1, "espirito_da_mare") # 1/2 escudo
	s.exhausted = true
	var hp: int = g.players[1]["leader_hp"]
	_hit(g, t, s.uid)
	check(not g.find_unit(s.uid) == null, "escudo absorve o golpe")
	check(g.players[1]["leader_hp"] == hp - 3, "sobrepujança: excesso contra escudo (%d)" % (hp - g.players[1]["leader_hp"]))

	# Voo: only Voo or Longo Alcance can challenge it
	g = _new_game()
	var fly := _put(g, 1, "fenix_menor") # voo
	fly.exhausted = true
	check(g.can_challenge(_put(g, 0, "tritao_lanceiro"), fly), "longo alcance desafia voo")
	check(g.can_challenge(_put(g, 0, "fenix_menor"), fly), "voo desafia voo")
	check(not g.can_challenge(_put(g, 0, "serpente_marinha"), fly), "sem voo/longo alcance não desafia voo")

	# Furtividade: only Furtividade or Vigilância can challenge it
	g = _new_game()
	var sneak := _put(g, 1, "gorvakharr") # furtividade
	sneak.exhausted = true
	check(g.can_challenge(_put(g, 0, "sentinela_coral"), sneak), "vigilância desafia furtividade")
	check(g.can_challenge(_put(g, 0, "gorvakharr"), sneak), "furtividade desafia furtividade")
	check(not g.can_challenge(_put(g, 0, "serpente_marinha"), sneak), "sem furtividade/vigilância não desafia furtividade")

	# Obsessão: the Revivente only hits the Leader
	var obsessed := _put(g, 0, "revivente_eterno")
	_put(g, 1, "serpente_marinha").exhausted = true
	check(g.attack_targets(obsessed) == [GameState.LEADER_UID[1]], "obsessão: só ataca o Líder")
	# ...but a tapped Provocação still holds it back: it must challenge it (a frozen one forces nothing)
	_tcard("t_obsession_taunt", 1, 6, [])
	CardDB.data()["cards"]["t_obsession_taunt"]["keywords"] = ["provocacao"]
	var obsession_taunt := _put(g, 1, "t_obsession_taunt")
	obsession_taunt.exhausted = true
	check(g.attack_targets(obsessed) == [obsession_taunt.uid], "obsessão: Provocação exaurida obriga a desafiar")
	obsession_taunt.frozen = 1
	check(
		g.attack_targets(obsessed) == [obsession_taunt.uid, GameState.LEADER_UID[1]],
		"obsessão: Provocação Congelada não obriga (desafia ou vai no Líder)",
	)

	# Prudência (the opposite of Obsessão): it only challenges, the Leader's face is never a target
	g = _new_game()
	var wary := _put(g, 0, "tharox")
	check(
		g.has_kw(wary, "prudencia") and g.has_kw(_put(g, 0, "cryo_hulglack"), "prudencia") \
				and g.has_kw(_put(g, 0, "anciao_do_primeiro_bosque"), "prudencia"),
		"prudência: Tharox, Hulglack e Ancião têm",
	)
	check(g.attack_targets(wary).is_empty(), "prudência: sem unidade exaurida para desafiar, não ataca (nem o Líder)")
	var wary_prey := _put(g, 1, "serpente_marinha")
	wary_prey.exhausted = true
	check(g.attack_targets(wary) == [wary_prey.uid], "prudência: desafia a unidade exaurida e nunca vai no Líder")
	check(g.attack_unit(0, wary.uid, GameState.LEADER_UID[1]).is_empty(), "prudência: o ataque direto ao Líder é recusado")

	# Imunidade a Desafio: never challenged, not even with Provocação (so it forces nobody)
	_tcard("t_ghost", 1, 3, [])
	CardDB.data()["cards"]["t_ghost"]["keywords"] = ["eterea", "provocacao"]
	g = _new_game()
	var ghost := _put(g, 1, "t_ghost")
	ghost.exhausted = true
	var chaser := _put(g, 0, "serpente_marinha")
	check(
		not g.can_challenge(chaser, ghost) and g.attack_targets(chaser) == [GameState.LEADER_UID[1]],
		"etérea: ninguém desafia, a Provocação não obriga",
	)

	# Salvaguarda: enemies can't target it, but it can still be challenged
	_tcard("t_far", 1, 3, [])
	CardDB.data()["cards"]["t_far"]["keywords"] = ["salvaguarda"]
	var far := _put(g, 1, "t_far")
	far.exhausted = true
	check(
		not g.valid_targets(0, "enemy_unit").has(far.uid) and g.can_challenge(chaser, far),
		"inalcançável: sem alvo de inimigos, mas desafiável",
	)
	# only Salvaguarda enemies left: the screen keeps the aimed action enabled (to explain the refusal), the engine stays strict
	g.players[1]["board"] = [far]
	check(
		g.valid_targets(0, "enemy_unit").is_empty() and g.targets_blocked_by_reach(0, "enemy_unit"),
		"inalcançável: só ele no campo bloqueia o alvo por alcance",
	)
	check(g.valid_targets(0, "enemy_unit", 0, true) == [far.uid], "inalcançável: aparece na lista quando se pede o motivo")
	g.players[1]["board"] = []
	check(not g.targets_blocked_by_reach(0, "enemy_unit"), "inalcançável: campo vazio não é bloqueio por alcance")

	# Roubo de Vida on the Leader's face
	g = _new_game()
	_quiet(g)
	var thief := _put(g, 0, "gorvakharr") # 4/3 roubo de vida
	g.players[0]["leader_hp"] = 10
	_hit(g, thief)
	check(g.players[0]["leader_hp"] == 14, "roubo de vida cura o Líder")


func _test_toque_letal() -> void:
	var legendary := CardDB.card("ceifador_do_ultimo_toque")
	var early := CardDB.card("rastejante_do_fim")
	check(CardDB.keyword("toque_letal")["name"] == "Toque Letal", "Toque Letal: keyword registrada")
	check(
		int(legendary["cost"]) == 10 and int(legendary["atk"]) == 3 and String(legendary["text"]).contains("condenar"),
		"Ceifador: custo 10, ATK 3 e texto de Contrato com a Morte",
	)
	check(
		int(early["cost"]) == 2 and early["rarity"] == "epic" and early["text"] == "",
		"Rastejante: épica de early game e texto vazio",
	)

	_tcard("t_lethal", 1, 4, [])
	CardDB.data()["cards"]["t_lethal"]["keywords"] = ["toque_letal"]
	_tcard("t_target", 2, 4, [])
	_tcard("t_target_shield", 2, 4, [])
	CardDB.data()["cards"]["t_target_shield"]["keywords"] = ["escudo"]
	var g := _new_game()
	_quiet(g)
	var attacker := _put(g, 0, "t_lethal")
	var target := _put(g, 1, "t_target")
	target.exhausted = true
	_hit(g, attacker, target.uid)
	check(g.find_unit(target.uid) == null, "Toque Letal: dano de combate destrói a unidade")

	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_lethal")
	var shielded := _put(g, 1, "t_target_shield")
	shielded.exhausted = true
	_hit(g, attacker, shielded.uid)
	check(
		g.find_unit(shielded.uid) != null and shielded.damage == 0 and not shielded.shield,
		"Toque Letal: Escudo bloqueia dano e impede a morte",
	)

	_tcard("t_target_immune", 2, 4, [])
	CardDB.data()["cards"]["t_target_immune"]["keywords"] = ["indestrutivel"]
	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_lethal")
	var immune := _put(g, 1, "t_target_immune")
	immune.exhausted = true
	_hit(g, attacker, immune.uid)
	check(g.find_unit(immune.uid) != null and immune.damage == 0, "Toque Letal: Indestrutível sobrevive")


## Rai'Emofitir: "banish_what_it_kills" makes every unit this unit would destroy be banished instead
## (combat damage, Toque Letal, destroy effects). It never dies: no Ao Morrer, no graveyard.
func _test_banish_what_it_kills() -> void:
	_tcard("t_exiler", 1, 4, [])
	CardDB.data()["cards"]["t_exiler"]["banish_what_it_kills"] = true
	CardDB.data()["cards"]["t_exiler"]["keywords"] = ["toque_letal"]
	_tcard("t_exiler_destroyer", 1, 4, [{ "trigger": "on_enter", "action": "destroy", "target": "enemy_unit" }])
	CardDB.data()["cards"]["t_exiler_destroyer"]["banish_what_it_kills"] = true
	_tcard("t_dies_with_sting", 1, 4, [{ "trigger": "on_death", "action": "damage", "target": "enemy_leader", "amount": 2 }])
	_tcard("t_plain_attacker", 1, 4, [])
	CardDB.data()["cards"]["t_plain_attacker"]["keywords"] = ["toque_letal"]

	# Toque Letal in combat: the victim is banished, not buried, and its Ao Morrer never happens
	var g := _new_game()
	_quiet(g)
	var attacker := _put(g, 0, "t_exiler")
	var victim := _put(g, 1, "t_dies_with_sting")
	victim.exhausted = true
	var leader_hp: int = g.players[0]["leader_hp"]
	_hit(g, attacker, victim.uid)
	check(g.find_unit(victim.uid) == null, "banish_what_it_kills: a vítima sai do campo")
	check(
		_zone_has(g, 1, "banished", "t_dies_with_sting") and not _zone_has(g, 1, "graveyard", "t_dies_with_sting"),
		"banish_what_it_kills: Toque Letal bane em vez de ir ao cemitério",
	)
	check(g.players[0]["leader_hp"] == leader_hp, "banish_what_it_kills: a vítima banida não dispara Ao Morrer")

	# Control: a normal Toque Letal unit still sends its victim to the graveyard
	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_plain_attacker")
	victim = _put(g, 1, "t_dies_with_sting")
	victim.exhausted = true
	_hit(g, attacker, victim.uid)
	check(
		_zone_has(g, 1, "graveyard", "t_dies_with_sting") and not _zone_has(g, 1, "banished", "t_dies_with_sting"),
		"banish_what_it_kills: sem o campo a vítima vai ao cemitério",
	)

	# Indestrutível victim: nothing is destroyed, so nothing is banished
	_tcard("t_immune_unit", 2, 4, [])
	CardDB.data()["cards"]["t_immune_unit"]["keywords"] = ["indestrutivel"]
	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_exiler")
	var immune := _put(g, 1, "t_immune_unit")
	immune.exhausted = true
	_hit(g, attacker, immune.uid)
	check(g.find_unit(immune.uid) != null and g.players[1]["banished"].is_empty(), "banish_what_it_kills: Indestrutível não é banido")

	# Destroy effect from the unit itself
	g = _new_game()
	_quiet(g)
	victim = _put(g, 1, "t_dies_with_sting")
	leader_hp = g.players[0]["leader_hp"]
	var destroyer := _put(g, 0, "t_exiler_destroyer")
	g._run_effect_dicts(0, CardDB.card("t_exiler_destroyer")["effects"], "on_enter", victim.uid, destroyer.uid)
	g.check_state()
	check(
		_zone_has(g, 1, "banished", "t_dies_with_sting") and not _zone_has(g, 1, "graveyard", "t_dies_with_sting"),
		"banish_what_it_kills: efeito de destruição da unidade também bane",
	)
	check(g.players[0]["leader_hp"] == leader_hp, "banish_what_it_kills: destruição por efeito banida não dispara Ao Morrer")

	# The real card: field, Condicional label and the challenge Indestrutível
	var rai := CardDB.card("rai_emofitir")
	check(
		bool(rai.get("banish_what_it_kills", false)) and String(rai["text"]).begins_with("Condicional:"),
		"Rai'Emofitir: regra de banir e texto Condicional",
	)
	check(CardView._has_conditional_rule(rai), "Rai'Emofitir: a carta mostra o selo Condicional")
	g = _new_game()
	_quiet(g)
	_tcard("t_big_retaliator", 12, 4, [])
	var rai_unit := _put(g, 0, "rai_emofitir")
	var retaliator := _put(g, 1, "t_big_retaliator")
	retaliator.exhausted = true
	_hit(g, rai_unit, retaliator.uid)
	check(g.find_unit(rai_unit.uid) != null, "Rai'Emofitir: sobrevive ao revide por causa do Indestrutível ao desafiar")
	check(_zone_has(g, 1, "banished", "t_big_retaliator"), "Rai'Emofitir: a unidade desafiada é banida")
	check(rai_unit.has_kw("indestrutivel"), "Rai'Emofitir: Indestrutível dura até o fim do turno")
	g.end_turn(0)
	check(not rai_unit.has_kw("indestrutivel"), "Rai'Emofitir: Indestrutível some no fim do turno")


## Fragmentos de Rai'Emofitir: marcador fixo na unidade (+1 Ataque, 1 de dano próprio no início do turno do dono),
## pula para aliados quando o portador morre, bane o que destrói, e o ritual invoca o Rai com 10 entregues e 5 em campo.
func _test_fragmentos_de_rai() -> void:
	_tcard("t_bearer", 2, 6, [])
	_tcard("t_bearer_ally", 1, 8, [])
	_tcard("t_frail_victim", 1, 1, [])
	_tcard("t_ordinary_ally", 1, 8, [])
	# Only Dragões Negros and the Veyr family can bear Fragmentos
	CardDB.data()["cards"]["t_bearer"]["tribe"] = ["dragoes_negros"]
	CardDB.data()["cards"]["t_bearer_ally"]["name"] = "Teste Veyr"
	var source_id := "fragmento_de_rai_emofitir"

	var g := _new_game()
	_quiet(g)
	var bearer := _put(g, 0, "t_bearer")
	var ally := _put(g, 0, "t_bearer_ally")
	g.add_fragments(bearer, 2, source_id)
	check(bearer.atk_total() == 4, "Fragmento: cada marcador dá +1 Ataque")
	check(int(g.players[0]["fragments_given"][source_id]) == 2, "Fragmento: a magia registra quantos entregou")
	g._resolve_fragments(bearer)
	check(bearer.damage == 2 and bearer.fragments == 2, "Fragmento: no início do turno o portador sofre 1 por marcador e os mantém")

	# Banir o que destrói
	var victim := _put(g, 1, "t_frail_victim")
	victim.exhausted = true
	_hit(g, bearer, victim.uid)
	check(_zone_has(g, 1, "banished", "t_frail_victim"), "Fragmento: o portador bane o que destrói")

	# Morte do portador: os marcadores pulam para o aliado
	_kill(g, bearer)
	check(ally.fragments == 2, "Fragmento: ao morrer, os marcadores passam para um aliado")

	# Unidade comum nunca recebe Fragmento, nem por efeito, nem pulando de um portador que morreu
	g = _new_game()
	_quiet(g)
	bearer = _put(g, 0, "t_bearer")
	var ordinary := _put(g, 0, "t_ordinary_ally")
	g.add_fragments(ordinary, 1, source_id)
	check(ordinary.fragments == 0 and not g.players[0]["fragments_given"].has(source_id), "Fragmento: unidade comum não pode receber")
	g.add_fragments(bearer, 2, source_id)
	_kill(g, bearer)
	check(ordinary.fragments == 0, "Fragmento: ao morrer, os marcadores não pulam para unidade comum")
	g = _new_game()
	_quiet(g)
	bearer = _put(g, 0, "t_bearer")
	ally = _put(g, 0, "t_bearer_ally")
	ordinary = _put(g, 0, "t_ordinary_ally")
	g.add_fragments(bearer, 3, source_id)
	_kill(g, bearer)
	check(ally.fragments == 3 and ordinary.fragments == 0, "Fragmento: ao morrer, só o aliado elegível recebe")

	# Teto de 3 por unidade: nada passa disso, nem por efeito, nem pulando de um portador que morreu
	g = _new_game()
	_quiet(g)
	bearer = _put(g, 0, "t_bearer")
	ally = _put(g, 0, "t_bearer_ally")
	g.add_fragments(bearer, 5, source_id)
	check(bearer.fragments == 3 and int(g.players[0]["fragments_given"][source_id]) == 3, "Fragmento: uma unidade nunca passa de 3 e só conta o que coube")
	g.add_fragments(ally, 3, source_id)
	_kill(g, bearer)
	check(ally.fragments == 3, "Fragmento: ao morrer, os marcadores não pulam para quem já tem 3 (se perdem)")
	g = _new_game()
	_quiet(g)
	bearer = _put(g, 0, "t_bearer")
	ally = _put(g, 0, "t_bearer_ally")
	g.add_fragments(bearer, 3, source_id)
	g.add_fragments(ally, 2, source_id)
	_kill(g, bearer)
	check(ally.fragments == 3, "Fragmento: ao morrer, só cabe o que falta para o aliado chegar a 3")

	# Sem aliado, os marcadores se perdem sem erro
	g = _new_game()
	_quiet(g)
	bearer = _put(g, 0, "t_bearer")
	ally = _put(g, 0, "t_bearer_ally")
	g.add_fragments(bearer, 2, source_id)
	_kill(g, bearer)
	_kill(g, ally)
	check(g.players[0]["board"].is_empty(), "Fragmento: sem aliado os marcadores se perdem")

	# Sair do campo zera os marcadores
	g = _new_game()
	_quiet(g)
	bearer = _put(g, 0, "t_bearer")
	g.add_fragments(bearer, 3, source_id)
	g._move(bearer, "hand")
	check(bearer.fragments == 0, "Fragmento: voltar à mão apaga os marcadores")

	# Ritual: só com 10 entregues e 5 em campo
	g = _new_game()
	_quiet(g)
	bearer = _put(g, 0, "t_bearer")
	ally = _put(g, 0, "t_bearer_ally")
	g.add_fragments(bearer, 3, source_id)
	g.add_fragments(ally, 2, source_id)
	g._resolve_fragment_payoffs(0)
	check(_count(g, 0, "rai_imortal_imperfeito") == 0, "Fragmento: com menos de 10 entregues o ritual não acontece")
	var enemy_unit := _put(g, 1, "t_frail_victim")
	var enemy_relic := _put_relic(g, 1, "sino_de_aviso_previo")
	var own_relic := _put_relic(g, 0, "sino_de_aviso_previo")
	g.players[0]["fragments_given"][source_id] = 10
	g._resolve_fragment_payoffs(0)
	_resolve_stack(g)
	if g.phase == "search":
		g.choose_search(0, 0)
		g.flush_events()
	check(_count(g, 0, "rai_imortal_imperfeito") == 1, "Fragmento: 10 entregues e 5 em campo invocam o Rai")
	check(bearer.fragments == 0 and ally.fragments == 0, "Fragmento: o ritual consome os marcadores")
	g.check_state()
	check(not g.players[0]["board"].has(bearer) and not g.players[0]["board"].has(ally), "Fragmento: o ritual destrói todos os portadores")
	check(_count(g, 0, "rai_imortal_imperfeito") == 1, "Fragmento: o Rai sobrevive à destruição dos portadores")
	check(
		_zone_has(g, 1, "banished", "t_frail_victim") and _zone_has(g, 1, "banished", "sino_de_aviso_previo"),
		"Rai: o Ao Entrar bane as unidades e os artefatos soltos inimigos",
	)
	check(not g.players[1]["relics"].has(enemy_relic) and g.players[1]["graveyard"].is_empty(), "Rai: o artefato banido não vai ao cemitério")
	check(g.players[0]["relics"].has(own_relic), "Rai: os artefatos do próprio lado ficam")

	# Campo cheio: os portadores abrem o espaço que o Rai precisa
	g = _new_game()
	_quiet(g)
	g.players[0]["fragments_given"][source_id] = 10
	for slot_index in GameState.BOARD_LIMIT:
		var full_bearer := _put(g, 0, "t_bearer")
		if slot_index < 5:
			g.add_fragments(full_bearer, 1, source_id)
	g._resolve_fragment_payoffs(0)
	g.flush_events()
	if g.phase == "search":
		g.choose_search(0, 0)
		g.flush_events()
	check(_count(g, 0, "rai_imortal_imperfeito") == 1, "Fragmento: com o campo cheio, os portadores destruídos abrem espaço para o Rai")

	# Dados da carta real
	var spell := CardDB.card(source_id)
	check(int(spell.get("max_copies", 0)) == 10 and spell.has("fragment_payoff"), "Fragmento: carta real com 10 cópias e ritual")
	check(CardDB.card("rai_imortal_imperfeito").get("undraftable", false), "Rai, Imortal Imperfeito: não entra em deck")
	var rai_execution_style := ""
	for effect in CardDB.card("rai_imortal_imperfeito").get("effects", []):
		if effect.get("action", "") == "kill_leader":
			rai_execution_style = String(effect.get("execution_style", ""))
	check(
		rai_execution_style == "rai",
		"Rai, Imortal Imperfeito: a execução usa a animação própria (execution_style rai)",
	)

	# O limite de cópias vem do max_copies da carta, não do padrão
	check(DeckDB.copy_limit(source_id) == 10, "Fragmento: o limite de cópias no deck é 10")
	var deck_leader: String = DeckDB.get_deck("fogo")["leader"]
	var deck_cards: Dictionary = DeckDB.get_deck("fogo")["cards"].duplicate()
	deck_cards[source_id] = 10
	check(
		DeckDB.validate_cards(deck_leader, deck_cards).filter(
			func(error: String):
				return source_id in error and "mais de" in error,
		).is_empty(),
		"Fragmento: 10 cópias não geram erro de limite de cópias",
	)
	deck_cards[source_id] = 11
	check(
		not DeckDB.validate_cards(deck_leader, deck_cards).filter(
			func(error: String):
				return source_id in error and "mais de 10" in error,
		).is_empty(),
		"Fragmento: 11 cópias passam do limite",
	)

	# damage com non_lethal nunca mata o Líder (o Ao Entrar do Rai)
	_tcard("t_soft_blow", 1, 4, [{ "trigger": "on_enter", "action": "damage", "target": "own_leader", "amount": 6, "non_lethal": true }])
	for case: Array in [[1, 1], [4, 4], [20, 20]]:
		g = _new_game()
		_quiet(g)
		g.players[0]["leader_hp"] = int(case[0])
		_put(g, 0, "t_soft_blow")
		var expected_hp: int = 1 if int(case[0]) <= 6 else int(case[0]) - 6
		check(int(g.players[0]["leader_hp"]) == expected_hp, "non_lethal: Líder com %d de Vida termina com %d" % [case[0], expected_hp])

	# Rai'Emofitir, Dissolvido: no fim do turno revive um Dragão Negro ou Veyr de custo 3 ou menos e sofre 1; ao morrer passa um marcador
	var dissolved_id := "rai_emofitir_dissolvido"
	g = _new_game()
	_quiet(g)
	var dissolved := _put(g, 0, dissolved_id)
	var friend := _put(g, 0, "t_bearer_ally")
	var commoner := _put(g, 0, "t_ordinary_ally")
	var fallen_bearer := Card.new(g._uid(), "t_bearer", 0, "graveyard")
	var fallen_commoner := Card.new(g._uid(), "t_ordinary_ally", 0, "graveyard")
	g.players[0]["graveyard"].append_array([fallen_bearer, fallen_commoner])
	g.end_turn(0)
	g.flush_events()
	check(
		g.players[0]["board"].any(func(unit: Card): return unit.card_id == "t_bearer"),
		"Dissolvido: revive o Dragão Negro do cemitério",
	)
	check(_zone_has(g, 0, "graveyard", "t_ordinary_ally"), "Dissolvido: a unidade comum fica no cemitério")
	check(dissolved.damage == 1, "Dissolvido: sofre 1 de dano no fim do turno")
	var revived_bearer: Card = g.players[0]["board"].filter(func(unit: Card): return unit.card_id == "t_bearer")[0]
	_kill(g, dissolved)
	check(
		friend.fragments + revived_bearer.fragments == 1 and commoner.fragments == 0,
		"Dissolvido: ao morrer, só uma unidade aliada elegível recebe 1 Fragmento",
	)

	# Poder do Líder Rai'Emofitir: olha o topo 7, escolhe obrigatoriamente um Fragmento, que é banido e preso à unidade escolhida
	var depth_cases := [
		{ "copy_position_from_top": 0, "found": true },
		{ "copy_position_from_top": 6, "found": true },
		{ "copy_position_from_top": 7, "found": false },
	]
	for depth_case: Dictionary in depth_cases:
		g = GameState.new("rai_emofitir", "agua", 42)
		g.mulligan(0, [])
		g.mulligan(1, [])
		_calm_start(g)
		g.self_response_enabled = false
		g.players[0]["hand"].clear()
		g.players[0]["ability_used"] = false
		g.players[0]["momentum"] = 10
		var filler_deck: Array = []
		for _index in 12:
			filler_deck.append(Card.new(g._uid(), "t_ordinary_ally", 0))
		var buried_copy := Card.new(g._uid(), source_id, 0)
		filler_deck[filler_deck.size() - 1 - int(depth_case["copy_position_from_top"])] = buried_copy
		g.players[0]["deck"] = filler_deck
		var unit_name := "Leader power, copy at position %d" % depth_case["copy_position_from_top"]
		check(not g.can_use_ability(0), unit_name + ": sem unidade elegível o poder não pode ser usado")
		var first_carrier := _put(g, 0, "t_bearer")
		var chosen_carrier := _put(g, 0, "t_bearer")
		var ordinary_unit := _put(g, 0, "t_ordinary_ally")
		check(g.can_use_ability(0), unit_name + ": com unidade elegível o poder pode ser usado")
		check(g.valid_targets(0, "ally_fragment_bearer").has(chosen_carrier.uid), unit_name + ": a unidade elegível é um alvo válido")
		check(not g.valid_targets(0, "ally_fragment_bearer").has(ordinary_unit.uid), unit_name + ": a unidade comum não é alvo")
		var deck_size_before: int = g.players[0]["deck"].size()
		var hand_size_before: int = g.players[0]["hand"].size()
		var top_seven_ids: Array = []
		for index in 7:
			top_seven_ids.append(g.players[0]["deck"][deck_size_before - 1 - index].uid)
		g.use_ability(0, chosen_carrier.uid)
		g.pass_priority(1)
		check(g.phase == "search", unit_name + ": abre a tela de busca com as cartas do topo")
		check(int(g.pending_search.get("looked", 0)) == 7 and g.pending_search.get("looked_cards", []).size() == 7, unit_name + ": o jogador olha as 7 cartas do topo")
		if not bool(depth_case["found"]):
			check(g.pending_search.get("cards", []).is_empty(), unit_name + ": sem Fragmento nas 7 do topo não há o que escolher")
			var carrier_hp_before := chosen_carrier.hp
			g.choose_search(0, 0)
			g.flush_events()
			check(chosen_carrier.fragments == 1 and first_carrier.fragments == 0, unit_name + ": sem Fragmento no topo, um é criado na unidade escolhida")
			check(chosen_carrier.hp == carrier_hp_before + 1, unit_name + ": a unidade escolhida recebe +0/+1")
			check(g.phase != "search", unit_name + ": a tela de busca fecha")
			continue
		check(g.pending_search["cards"].size() == 1, unit_name + ": a única opção é o Fragmento")
		g.choose_search(0, buried_copy.uid)
		g.flush_events()
		check(chosen_carrier.fragments == 1 and first_carrier.fragments == 0, unit_name + ": só a unidade escolhida recebe 1 Fragmento")
		check(int(g.players[0]["fragments_given"][source_id]) == 1, unit_name + ": conta como Fragmento entregue pela carta")
		check(g.players[0]["deck"].size() == deck_size_before - 1, unit_name + ": só a cópia sai do deck, sem buscar outra")
		check(g.players[0]["hand"].size() == hand_size_before, unit_name + ": a mão não muda")
		check(_zone_has(g, 0, "banished", source_id), unit_name + ": a cópia usada é banida")
		check(g.players[0]["deck"].size() == 11, unit_name + ": as outras 6 cartas olhadas continuam no deck (fundo)")
		check(not g.can_use_ability(0), unit_name + ": uma vez por turno")

	# Alvo inelegível é recusado e o poder não gasta Momentum
	g = GameState.new("rai_emofitir", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false
	g.players[0]["ability_used"] = false
	g.players[0]["momentum"] = 10
	var refused_ordinary := _put(g, 0, "t_ordinary_ally")
	check(not g.can_use_ability(0), "Leader power: só com unidade comum aliada o poder não pode ser usado")
	check(g.use_ability(0, refused_ordinary.uid).is_empty(), "Leader power: unidade que não porta Fragmento é recusada como alvo")

	# Só com unidades já em 3 Fragmentos o poder fica indisponível; uma com espaço o libera
	var capped_carrier := _put(g, 0, "t_bearer")
	g.add_fragments(capped_carrier, 3, source_id)
	check(not g.can_use_ability(0), "Leader power: só com unidades em 3 Fragmentos o poder não pode ser usado")
	check(g.use_ability(0, capped_carrier.uid).is_empty(), "Leader power: unidade com 3 Fragmentos é recusada como alvo")
	var roomy_carrier := _put(g, 0, "t_bearer")
	check(g.can_use_ability(0), "Leader power: uma unidade com espaço libera o poder")
	check(g.valid_targets(0, "ally_fragment_bearer") == [roomy_carrier.uid], "Leader power: só a unidade com espaço é alvo")


func _test_toxico() -> void:
	check(CardDB.keyword("toxico")["name"] == "Tóxico", "Tóxico: keyword registrada")
	_tcard("t_toxic", 1, 4, [])
	CardDB.data()["cards"]["t_toxic"]["keywords"] = ["toxico"]
	_tcard("t_plain", 1, 6, [])
	_tcard("t_plain_shield", 1, 6, [])
	CardDB.data()["cards"]["t_plain_shield"]["keywords"] = ["escudo"]
	var g := _new_game()
	_quiet(g)
	var attacker := _put(g, 0, "t_toxic")
	var target := _put(g, 1, "t_plain")
	target.exhausted = true
	_hit(g, attacker, target.uid)
	check(int(target.dot_markers.get("veneno", 0)) == 1, "Tóxico: dano de combate coloca 1 marcador de Veneno")

	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_toxic")
	var shielded := _put(g, 1, "t_plain_shield")
	shielded.exhausted = true
	_hit(g, attacker, shielded.uid)
	check(shielded.dot_markers.is_empty(), "Tóxico: dano bloqueado pelo Escudo não coloca Veneno")

	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_toxic")
	_hit(g, attacker)
	check(
		attacker.dot_markers.is_empty() and g.players[1]["leader_hp"] < g.players[1]["leader_max"],
		"Tóxico: bater no Líder causa o dano e não coloca Veneno",
	)

	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_plain")
	var toxic_defender := _put(g, 1, "t_toxic")
	toxic_defender.exhausted = true # only exhausted units can be challenged
	_hit(g, attacker, toxic_defender.uid)
	check(int(attacker.dot_markers.get("veneno", 0)) == 1, "Tóxico: quem revida também envenena")

	# Tóxico X: the card's level is how many markers each hit leaves
	_tcard("t_toxic_three", 1, 4, [])
	CardDB.data()["cards"]["t_toxic_three"]["keywords"] = ["toxico"]
	CardDB.data()["cards"]["t_toxic_three"]["toxico_level"] = 3
	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_toxic_three")
	target = _put(g, 1, "t_plain")
	target.exhausted = true
	_hit(g, attacker, target.uid)
	check(int(target.dot_markers.get("veneno", 0)) == 3, "Tóxico 3: dano de combate coloca 3 marcadores")

	# Tóxico X where X is the Ataque: temporary and permanent buffs both count
	_tcard("t_toxic_attack", 2, 9, [])
	CardDB.data()["cards"]["t_toxic_attack"]["keywords"] = ["toxico"]
	CardDB.data()["cards"]["t_toxic_attack"]["toxico_equals_attack"] = true
	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_toxic_attack")
	attacker.atk += 2 # a permanent buff, like Zophiróx's
	attacker.temp_atk = 1
	target = _put(g, 1, "t_plain")
	target.exhausted = true
	_hit(g, attacker, target.uid)
	check(int(target.dot_markers.get("veneno", 0)) == 5, "Tóxico X = Ataque: 2 base +2 permanente +1 temporário = 5 marcadores")

	# the tag on the card face
	var level_three_data: Dictionary = CardDB.card("t_toxic_three")
	check(CardView.toxico_tag_of_view(level_three_data, { }) == "Tóxico 3", "Tag: Tóxico com nível mostra o número")
	check(CardView.toxico_tag_of_view(CardDB.card("t_toxic"), { }) == "Tóxico", "Tag: Tóxico comum não mostra número")
	var attack_data: Dictionary = CardDB.card("t_toxic_attack")
	check(CardView.toxico_tag_of_view(attack_data, { }) == "Tóxico X", "Tag: fora do campo o Tóxico por Ataque mostra X")
	check(CardView.toxico_tag_of_view(attack_data, attacker.to_dict()) == "Tóxico 5", "Tag: no campo mostra o Ataque atual")

	# Veneno on a unit deals 2 damage per marker, then the whole pile wears off, like Queimadura
	g = _new_game()
	_quiet(g)
	_tcard("t_decay_tank", 1, 60, [])
	var decaying := _put(g, 1, "t_decay_tank")
	g.add_dot_markers(decaying, "veneno", 3)
	g.add_dot_markers(decaying, "queimadura", 2)
	g.resolve_dot(decaying, "veneno")
	g.resolve_dot(decaying, "queimadura")
	check(
		decaying.damage == 8 and int(decaying.dot_markers.get("veneno", 0)) == 0,
		"Veneno em unidade: 3 marcadores causam 6 e todos somem depois do tick",
	)
	check(int(decaying.dot_markers.get("queimadura", 0)) == 0, "Queimadura em unidade: consumida inteira")
	g.resolve_dot(decaying, "veneno")
	check(decaying.damage == 8, "Veneno em unidade: sem marcadores, um novo tick não causa dano")


## Veneno on Leaders: Tóxico exception per card, markers that tick but stay, the card-made kill at 12+ and the X+ banish.
func _test_leader_poison() -> void:
	_tcard("t_toxic_leader", 1, 4, [])
	CardDB.data()["cards"]["t_toxic_leader"]["keywords"] = ["toxico"]
	CardDB.data()["cards"]["t_toxic_leader"]["toxico_hits_leader"] = true
	var g := _new_game()
	_quiet(g)
	var attacker := _put(g, 0, "t_toxic_leader")
	_hit(g, attacker)
	check(g.leader_dot_markers(1, "veneno") == 1, "Veneno no Líder: Tóxico com exceção coloca 1 marcador ao bater no Líder")

	# the Leader's markers hurt it at the end of its controller's turn (2 per marker) and are consumed, like a unit's
	var leader_hp_before: int = g.players[1]["leader_hp"]
	g.end_turn(g.active)
	g.flush_events()
	check(g.players[1]["leader_hp"] == leader_hp_before, "Veneno no Líder: no início do turno dele ainda não fere")
	g.end_turn(g.active)
	g.flush_events()
	check(g.players[1]["leader_hp"] == leader_hp_before - 2, "Veneno no Líder: no fim do turno dele, 2 de dano por marcador")
	check(g.leader_dot_markers(1, "veneno") == 0, "Veneno no Líder: os marcadores são consumidos depois de causar dano")
	g.end_turn(g.active)
	g.end_turn(g.active)
	g.flush_events()
	check(
		g.players[1]["leader_hp"] == leader_hp_before - 2,
		"Veneno no Líder: sem marcadores, o turno seguinte não causa dano adicional",
	)

	# Veneno on a Leader: a pile of 3 hurts for 6 and the whole pile wears off
	g = _new_game()
	_quiet(g)
	g.add_leader_dot_markers(1, "veneno", 3)
	leader_hp_before = g.players[1]["leader_hp"]
	g.end_turn(g.active)
	g.end_turn(g.active)
	g.flush_events()
	check(
		g.players[1]["leader_hp"] == leader_hp_before - 6 and g.leader_dot_markers(1, "veneno") == 0,
		"Veneno no Líder: 3 marcadores ferem 6 e todos somem",
	)
	g.end_turn(g.active)
	g.end_turn(g.active)
	g.flush_events()
	check(
		g.players[1]["leader_hp"] == leader_hp_before - 6 and g.leader_dot_markers(1, "veneno") == 0,
		"Veneno no Líder: no turno seguinte não sobra nada para ferir",
	)

	# Queimadura on a Leader goes away in full too
	g = _new_game()
	_quiet(g)
	g.add_leader_dot_markers(1, "queimadura", 3)
	g.end_turn(g.active)
	g.end_turn(g.active)
	g.flush_events()
	check(g.leader_dot_markers(1, "queimadura") == 0, "Queimadura no Líder: consumida inteira")

	# Tóxico X on a Leader: only a card with toxico_hits_leader leaves X markers, and X is its level
	_tcard("t_toxic_three", 1, 4, [])
	CardDB.data()["cards"]["t_toxic_three"]["keywords"] = ["toxico"]
	CardDB.data()["cards"]["t_toxic_three"]["toxico_level"] = 3
	CardDB.data()["cards"]["t_toxic_three"]["toxico_hits_leader"] = true
	g = _new_game()
	_quiet(g)
	attacker = _put(g, 0, "t_toxic_three")
	_hit(g, attacker)
	check(g.leader_dot_markers(1, "veneno") == 3, "Tóxico 3 com exceção: bater no Líder coloca 3 marcadores")

	# add_dot reaches a Leader through its negative uid
	g = _new_game()
	_quiet(g)
	var add_marker: Effect = EffectRegistry.parse_list(
		[{ "trigger": "on_play", "action": "add_dot", "target": "enemy_leader", "dot": "veneno", "amount": 3 }]
	)[0]
	add_marker.apply(EffectContext.new(g, 0, ""), GameState.LEADER_UID[1])
	check(
		g.leader_dot_markers(1, "veneno") == 3 and g.players[1]["leader_hp"] == g.players[1]["leader_max"],
		"Veneno no Líder: add_dot põe marcadores sem tirar Vida",
	)

	# the engine never kills by markers alone: 12+ markers are harmless until a card effect asks
	add_marker = EffectRegistry.parse_list(
		[{ "trigger": "on_play", "action": "add_dot", "target": "enemy_leader", "dot": "veneno", "amount": 9 }]
	)[0]
	add_marker.apply(EffectContext.new(g, 0, ""), GameState.LEADER_UID[1])
	g.check_leaders()
	check(
		g.leader_dot_markers(1, "veneno") == 12 and g.phase != "over",
		"Veneno no Líder: 12 marcadores sozinhos não matam (não é regra do motor)",
	)

	var execution: Effect = EffectRegistry.parse_list(
		[
			{
				"trigger": "on_play",
				"action": "kill_leader",
				"target": "enemy_leader",
				"requires_markers": { "dot": "veneno", "amount": 12 },
			}
		]
	)[0]
	var short_game := _new_game()
	_quiet(short_game)
	short_game.add_leader_dot_markers(1, "veneno", 11)
	execution.apply(EffectContext.new(short_game, 0, ""), GameState.LEADER_UID[1])
	short_game.check_leaders()
	check(short_game.phase != "over", "kill_leader: com 11 marcadores nada acontece")
	execution.apply(EffectContext.new(g, 0, ""), GameState.LEADER_UID[1])
	g.check_leaders()
	check(
		g.players[1]["leader_hp"] <= 0 and g.phase == "over" and g.winner == 0,
		"kill_leader: com 12 marcadores o Líder morre na hora",
	)

	# banish only if the unit holds enough markers
	g = _new_game()
	_quiet(g)
	_tcard("t_plain", 1, 6, [])
	var marked := _put(g, 1, "t_plain")
	var banish: Effect = EffectRegistry.parse_list(
		[{ "trigger": "on_play", "action": "banish", "target": "enemy_unit", "requires_markers": { "dot": "veneno", "amount": 3 } }]
	)[0]
	g.add_dot_markers(marked, "veneno", 2)
	banish.apply(EffectContext.new(g, 0, ""), marked.uid)
	check(g.find_unit(marked.uid) != null, "Banir por Veneno: com marcadores a menos nada acontece")
	g.add_dot_markers(marked, "veneno", 1)
	banish.apply(EffectContext.new(g, 0, ""), marked.uid)
	check(g.find_unit(marked.uid) == null, "Banir por Veneno: com marcadores suficientes a unidade é banida")

	# the AI must not aim Ponto Final Sem Vírgula at units that do not hold 3+ Veneno markers
	var ai_game := _new_game()
	_quiet(ai_game)
	var unpoisoned := _put(ai_game, 1, "t_plain")
	var barely_poisoned := _put(ai_game, 1, "t_plain")
	ai_game.add_dot_markers(barely_poisoned, "veneno", 2)
	var final_period := CardDB.card("ponto_final_sem_virgula")
	check(
		SimpleAI._pick_target(ai_game, 0, "enemy_unit", final_period, 0, true) == 0,
		"IA: sem alvo com 3+ marcadores de Veneno, Ponto Final Sem Vírgula não escolhe ninguém",
	)
	ai_game.add_dot_markers(barely_poisoned, "veneno", 1)
	check(
		SimpleAI._pick_target(ai_game, 0, "enemy_unit", final_period, 0, true) == barely_poisoned.uid,
		"IA: Ponto Final Sem Vírgula mira a unidade com 3+ marcadores de Veneno, e só ela",
	)

	# the human player gets the same rule: units without 3+ Veneno are not valid targets, and playing on one is refused
	var human_game := _new_game()
	_quiet(human_game)
	var caster: int = human_game.active
	var foe := 1 - caster
	var weak_victim := _put(human_game, foe, "t_plain")
	var poisoned_victim := _put(human_game, foe, "t_plain")
	human_game.add_dot_markers(weak_victim, "veneno", 2)
	var final_period_uid := _give(human_game, caster, "ponto_final_sem_virgula")
	human_game.players[caster]["momentum"] = 10
	check(
		human_game.card_targets(caster, final_period).is_empty() and not human_game.can_play(caster, final_period_uid),
		"Ponto Final Sem Vírgula: ninguém com 3+ Veneno, a carta não pode ser jogada",
	)
	check(
		human_game.play_card(caster, final_period_uid, weak_victim.uid).is_empty() and human_game.find_unit(weak_victim.uid) != null,
		"Ponto Final Sem Vírgula: jogar em unidade com 2 Veneno é recusado",
	)
	human_game.add_dot_markers(poisoned_victim, "veneno", 3)
	check(
		human_game.card_targets(caster, final_period) == [poisoned_victim.uid],
		"Ponto Final Sem Vírgula: só a unidade com 3+ Veneno é alvo",
	)
	check(
		human_game.valid_targets(caster, "enemy_unit", 0, false, final_period["effects"]) == [poisoned_victim.uid],
		"valid_targets filtra por requires_markers",
	)


## Antídoto Fora de Estoque (the Leader's Veneno stays for its next turn) and Greve Geral dos Antídotos
## (nobody's Veneno is consumed for one turn start of each player). Both still hurt, and both expire.
func _test_veneno_hold() -> void:
	_tcard("t_hold_dummy", 1, 30, [])

	# Antídoto Fora de Estoque: 1 marker now, and the Leader's markers survive its next turn start
	var g := _new_game()
	_quiet(g)
	var caster: int = g.active
	var victim := 1 - caster
	var antidote_effects := EffectRegistry.parse_list(CardDB.card("antidoto_fora_de_estoque")["effects"])
	for antidote_effect: Effect in antidote_effects:
		antidote_effect.apply(EffectContext.new(g, caster, ""), GameState.LEADER_UID[victim])
	g.add_leader_dot_markers(victim, "veneno", 2)
	var poisoned_unit := _put(g, victim, "t_hold_dummy")
	g.add_dot_markers(poisoned_unit, "veneno", 1)
	var leader_hp_start: int = g.players[victim]["leader_hp"]
	_next_turn(g)
	_next_turn(g) # the end of the victim's first turn
	check(g.players[victim]["leader_hp"] == leader_hp_start - 6, "Antídoto: o Veneno do Líder ainda fere (3 marcadores = 6 de dano)")
	check(g.leader_dot_markers(victim, "veneno") == 3, "Antídoto: os marcadores do Líder ficam no primeiro turno dele")
	check(poisoned_unit.dot_markers.get("veneno", 0) == 0, "Antídoto: só vale pro Líder, o Veneno de unidade é consumido normal")
	_next_turn(g)
	_next_turn(g) # the end of the victim's second turn: the hold is over
	check(
		g.leader_dot_markers(victim, "veneno") == 0 and g.players[victim]["leader_hp"] == leader_hp_start - 12,
		"Antídoto: no segundo turno dele o Veneno fere e remove todos os marcadores",
	)

	# Greve Geral dos Antídotos: units and Leaders keep their Veneno for one turn start of each player
	g = _new_game()
	_quiet(g)
	caster = g.active
	victim = 1 - caster
	var strike_effect: Effect = EffectRegistry.parse_list(CardDB.card("greve_geral_dos_antidotos")["effects"])[0]
	strike_effect.apply(EffectContext.new(g, caster, ""), 0)
	var enemy_unit := _put(g, victim, "t_hold_dummy")
	var own_unit := _put(g, caster, "t_hold_dummy")
	g.add_dot_markers(enemy_unit, "veneno", 2)
	g.add_dot_markers(enemy_unit, "queimadura", 1)
	g.add_dot_markers(own_unit, "veneno", 1)
	g.add_leader_dot_markers(victim, "veneno", 2)
	_next_turn(g)
	_next_turn(g) # the end of the victim's turn
	check(
		enemy_unit.dot_markers.get("veneno", 0) == 2 and g.leader_dot_markers(victim, "veneno") == 2,
		"Greve: unidade e Líder inimigos mantêm o Veneno no turno do dono",
	)
	check(enemy_unit.dot_markers.get("queimadura", 0) == 0, "Greve: só segura Veneno, Queimadura continua sendo consumida")
	_next_turn(g) # the end of the caster's next turn (the marker put on their own turn was unripe before)
	check(own_unit.dot_markers.get("veneno", 0) == 1, "Greve: o Veneno de quem jogou também fica no turno dele")
	_next_turn(g) # the end of the victim's next turn: the hold is over
	check(
		enemy_unit.dot_markers.get("veneno", 0) == 0 and g.leader_dot_markers(victim, "veneno") == 0,
		"Greve: depois da rodada, o Veneno volta a ser consumido inteiro",
	)
	_next_turn(g)
	check(own_unit.dot_markers.get("veneno", 0) == 0, "Greve: o Veneno de quem jogou também volta a ser consumido inteiro")


## Neráxia: until the start of the caster's next turn, the Veneno tick takes all the Vida a poisoned unit has left.
## The window closes right before the caster's own tick, so only the opponent's units are reached, and only once.
func _test_hulglack_death_freeze() -> void:
	# Cryo Hulglack: Ao Morrer congela 3 unidades inimigas aleatórias, sempre 3 diferentes
	var g := _new_game()
	_quiet(g)
	var hulglack := _put(g, 0, "cryo_hulglack")
	var foes: Array = [_put(g, 1, "geodo_vivo"), _put(g, 1, "geodo_vivo"), _put(g, 1, "geodo_vivo"), _put(g, 1, "geodo_vivo")]
	_kill(g, hulglack)
	var frozen_count := foes.filter(
		func(foe: Card):
			return foe.frozen > 0,
	).size()
	check(frozen_count == 3, "Cryo Hulglack: ao morrer congela exatamente 3 unidades inimigas diferentes (%d)" % frozen_count)
	var few := _new_game()
	_quiet(few)
	var lone_hulglack := _put(few, 0, "cryo_hulglack")
	var only_foes: Array = [_put(few, 1, "geodo_vivo"), _put(few, 1, "geodo_vivo")]
	_kill(few, lone_hulglack)
	check(
		only_foes.all(
			func(foe: Card):
				return foe.frozen > 0,
		),
		"Cryo Hulglack: com menos de 3 inimigas, congela todas as que existem",
	)


func _test_veneno_lethal() -> void:
	_tcard("t_lethal_dummy", 1, 10, [])
	var g := _new_game()
	_quiet(g)
	var caster: int = g.active
	var victim := 1 - caster
	var lethal_effect: Effect = EffectRegistry.parse_list(CardDB.card("neraxia_flor_do_ultimo_suspiro")["effects"])[0]
	lethal_effect.apply(EffectContext.new(g, caster, ""), 0)
	var enemy_unit := _put(g, victim, "t_lethal_dummy")
	var enemy_unit_without_poison := _put(g, victim, "t_lethal_dummy")
	var own_unit := _put(g, caster, "t_lethal_dummy")
	g.add_dot_markers(enemy_unit, "veneno", 1)
	g.add_dot_markers(own_unit, "veneno", 1)
	var enemy_leader_hp_before: int = g.players[victim]["leader_hp"]
	g.add_leader_dot_markers(victim, "veneno", 1)
	_next_turn(g)
	_next_turn(g) # the end of the victim's turn: inside the window
	check(
		not g.players[victim]["board"].has(enemy_unit),
		"Neráxia: o tique de Veneno mata a unidade inimiga envenenada (10 de Vida, 1 marcador)",
	)
	check(g.players[victim]["board"].has(enemy_unit_without_poison), "Neráxia: unidade sem Veneno não é afetada")
	check(g.players[victim]["leader_hp"] == enemy_leader_hp_before - 2, "Neráxia: o Líder não é unidade e leva o tique normal")
	_next_turn(g) # the end of the caster's next turn: the window is already closed
	check(own_unit.hp_left() == 8, "Neráxia: a unidade envenenada de quem jogou leva só o tique normal (2)")

	# a second, later tick on an enemy unit is back to normal
	g = _new_game()
	_quiet(g)
	caster = g.active
	victim = 1 - caster
	lethal_effect.apply(EffectContext.new(g, caster, ""), 0)
	_next_turn(g)
	_next_turn(g) # the end of the victim's first turn (inside the window)
	_next_turn(g) # the end of the caster's turn
	var late_unit := _put(g, victim, "t_lethal_dummy")
	g.add_dot_markers(late_unit, "veneno", 1)
	_next_turn(g) # the end of the victim's turn (the marker was put on it, so it is not ripe yet)
	_next_turn(g)
	_next_turn(g) # the end of the victim's second turn after the cast: the window is over
	check(late_unit.hp_left() == 8, "Neráxia: depois da janela o Veneno volta ao tique normal (2)")


## DOT markers tick at the end of their controller's NEXT turn: markers put on during the controller's own
## turn skip that turn's end, markers put on during the opponent's turn tick at the end of the controller's turn.
func _test_dot_next_turn_timing() -> void:
	_tcard("t_timing_dummy", 1, 10, [])
	var g := _new_game()
	_quiet(g)
	var own_player: int = g.active
	var other_player := 1 - own_player
	var own_unit := _put(g, own_player, "t_timing_dummy")
	var other_unit := _put(g, other_player, "t_timing_dummy")
	g.add_dot_markers(own_unit, "veneno", 1)
	g.add_dot_markers(other_unit, "veneno", 1)
	var own_leader_hp: int = g.players[own_player]["leader_hp"]
	var other_leader_hp: int = g.players[other_player]["leader_hp"]
	g.add_leader_dot_markers(own_player, "veneno", 1)
	g.add_leader_dot_markers(other_player, "veneno", 1)

	_next_turn(g) # the end of the turn in which the markers were put
	check(own_unit.hp_left() == 10, "DOT: marcador posto no próprio turno não fere no fim dele")
	check(g.players[own_player]["leader_hp"] == own_leader_hp, "DOT: marcador de Líder posto no próprio turno não fere no fim dele")
	check(own_unit.dot_markers.get("veneno", 0) == 1, "DOT: o marcador do próprio turno continua na unidade")

	_next_turn(g) # the end of the other player's first turn
	check(other_unit.hp_left() == 8, "DOT: marcador posto no turno do adversário fere no fim do turno do dono")
	check(g.players[other_player]["leader_hp"] == other_leader_hp - 2, "DOT: o Líder do adversário também leva o tique")
	check(other_unit.dot_markers.is_empty(), "DOT: o tique consome os marcadores")

	_next_turn(g) # the end of the next turn of the player who put them on first
	check(own_unit.hp_left() == 8, "DOT: no fim do turno seguinte o marcador antigo fere")
	check(g.players[own_player]["leader_hp"] == own_leader_hp - 2, "DOT: o Líder também leva o tique no turno seguinte")


## Ends the active player's turn and settles everything that starts the next one.
func _next_turn(g: GameState) -> void:
	var ending_player: int = g.active
	g.end_turn(ending_player)
	if g.phase == "discard":
		var hand: Array = g.players[ending_player]["hand"]
		var surplus: Array = []
		for index in hand.size() - GameState.HAND_LIMIT:
			surplus.append(hand[index].uid)
		g.discard(ending_player, surplus)
	g.flush_events()


## Hikari's Decoy: a 0/2 inert token that takes the blow in her place (when challenged) or the counter-blow
## (when she challenges, but only if she would have suffered it).
## Innate immunity to markers by essence: Venenosa and Metálica ignore Veneno, Ígnea ignores
## Queimadura (units and Leaders alike); effects that say "ignores_immunity" go through anyway.
func _test_dot_immunity() -> void:
	_tcard("t_neutral_target", 1, 9, [])
	var g := _new_game()
	_quiet(g)
	var poison_unit := _put(g, 1, "cobra_de_sofa") # Venenosa
	var steel_unit := _put(g, 1, "fresadora_dona_cleide") # Metálica
	var fire_unit := _put(g, 1, "irina_lancachamas") # Ígnea
	var plain_unit := _put(g, 1, "t_neutral_target")

	g.add_dot_markers(poison_unit, "veneno", 2)
	g.add_dot_markers(steel_unit, "veneno", 2)
	check(poison_unit.dot_markers.get("veneno", 0) == 0, "Imunidade: unidade Venenosa não recebe Veneno")
	check(steel_unit.dot_markers.get("veneno", 0) == 0, "Imunidade: unidade Metálica não recebe Veneno")
	g.add_dot_markers(poison_unit, "queimadura", 1)
	check(poison_unit.dot_markers.get("queimadura", 0) == 1, "Imunidade: Venenosa continua vulnerável à Queimadura")

	g.add_dot_markers(fire_unit, "queimadura", 2)
	check(fire_unit.dot_markers.get("queimadura", 0) == 0, "Imunidade: unidade Ígnea não recebe Queimadura")
	g.add_dot_markers(fire_unit, "veneno", 1)
	check(fire_unit.dot_markers.get("veneno", 0) == 1, "Imunidade: Ígnea continua vulnerável ao Veneno")
	g.add_dot_markers(plain_unit, "veneno", 1)
	g.add_dot_markers(plain_unit, "queimadura", 1)
	check(
		plain_unit.dot_markers.get("veneno", 0) == 1 and plain_unit.dot_markers.get("queimadura", 0) == 1,
		"Imunidade: unidade neutra recebe tudo",
	)

	# the immune float: an event, and nothing is added
	g.add_dot_markers(poison_unit, "veneno", 3)
	check(poison_unit.dot_markers.get("veneno", 0) == 0, "Imunidade: segunda tentativa também é barrada")

	# an effect that ignores immunity goes through
	g.add_dot_markers(poison_unit, "veneno", 2, true)
	g.add_dot_markers(fire_unit, "queimadura", 2, true)
	check(
		poison_unit.dot_markers.get("veneno", 0) == 2 and fire_unit.dot_markers.get("queimadura", 0) == 2,
		"Imunidade: ignores_immunity passa por cima",
	)
	var bypass: Effect = EffectRegistry.parse_list(
		[{ "trigger": "on_play", "action": "add_dot", "dot": "veneno", "target": "enemy_unit", "amount": 1, "ignores_immunity": true }]
	)[0]
	bypass.apply(EffectContext.new(g, 0, ""), steel_unit.uid)
	check(steel_unit.dot_markers.get("veneno", 0) == 1, "Imunidade: o efeito add_dot com ignores_immunity coloca Veneno em Metálica")
	var blocked: Effect = EffectRegistry.parse_list(
		[{ "trigger": "on_play", "action": "add_dot", "dot": "veneno", "target": "enemy_unit", "amount": 1 }]
	)[0]
	blocked.apply(EffectContext.new(g, 0, ""), steel_unit.uid)
	check(steel_unit.dot_markers.get("veneno", 0) == 1, "Imunidade: o mesmo efeito sem a marca é barrado")

	# Leaders have no immunity: Venenosa and Metálica Leaders take Veneno, an Ígnea Leader takes Queimadura
	for leader_id in ["tox_vipranna", "morakhan"]:
		g.players[1]["leader_id"] = leader_id
		var poison_before: int = g.leader_dot_markers(1, "veneno")
		g.add_leader_dot_markers(1, "veneno", 2)
		check(g.leader_dot_markers(1, "veneno") == poison_before + 2, "Líder %s aceita Veneno (Líderes não têm imunidade)" % leader_id)
	g.players[1]["leader_id"] = "ronan"
	g.add_leader_dot_markers(1, "queimadura", 2)
	check(g.leader_dot_markers(1, "queimadura") == 2, "Líder Ígneo aceita Queimadura")

	# Tóxico: Viprax's combat poison ignores it, a plain Tóxico unit does not
	var g2 := _new_game()
	_quiet(g2)
	var viprax := _put(g2, 0, "viprax")
	var plain_toxic := _put(g2, 0, "naja_cobradora")
	var steel_victim := _put(g2, 1, "fresadora_dona_cleide")
	g2.add_dot_markers(steel_victim, "veneno", 1, viprax.data().get("toxico_ignores_immunity", false))
	check(steel_victim.dot_markers.get("veneno", 0) == 1, "Imunidade: Viprax marca o Tóxico para ignorar imunidade")
	check(not plain_toxic.data().get("toxico_ignores_immunity", false), "Imunidade: Tóxico comum não ignora imunidade")

	# Viprax's Ao Ativar adds a marker first, so 6 markers are already enough; 5 are not
	var execution_game := _new_game()
	_quiet(execution_game)
	var executioner := _put(execution_game, 0, "viprax")
	execution_game.players[0]["momentum"] = 6
	execution_game.add_leader_dot_markers(1, "veneno", 5)
	execution_game.activate(0, executioner.uid)
	execution_game.flush_events()
	check(
		execution_game.leader_dot_markers(1, "veneno") == 6 and execution_game.phase != "over",
		"Viprax: Ao Ativar com 5 marcadores coloca o 6º e o Líder sobrevive",
	)
	executioner.activated_turn = -1
	var execution_events: Array = execution_game.activate(0, executioner.uid)
	check(
		execution_game.phase == "over" and execution_game.winner == 0,
		"Viprax: Ao Ativar com 6 marcadores coloca o 7º e executa o Líder",
	)
	var executed_events := execution_events.filter(
		func(e):
			return e["type"] == "leader_executed",
	)
	var leader_damage_events := execution_events.filter(
		func(e):
			return e["type"] == "damage" and e["uid"] == GameState.LEADER_UID[1],
	)
	check(
		executed_events.size() == 1 and executed_events[0]["hp_before"] > 0,
		"Execução: emite um evento leader_executed com a Vida anterior do Líder",
	)
	check(leader_damage_events.is_empty(), "Execução: o Líder não recebe evento de dano (a UI toca a animação própria)")
	check(
		executed_events.size() == 1 and not executed_events[0].has("style"),
		"Execução: a da Viprax usa a animação padrão (sem execution_style)",
	)

	# the printed cards: D'Lorafya's Queimadura and Tox Vipranna's Veneno carry the flag
	var dlorafya_effects: Array = CardDB.card("dlorafya")["effects"]
	check(
		dlorafya_effects.any(
			func(e):
				return e.get("action", "") == "add_dot" and e.get("ignores_immunity", false),
		),
		"Imunidade: D'Lorafya ignora imunidade",
	)
	check(
		CardDB.card("tox_vipranna")["effects"][0].get("ignores_immunity", false),
		"Imunidade: Tox Vipranna ignora imunidade ao entrar",
	)
	check(
		CardDB.leader("tox_vipranna")["ability"]["effects"][0].get("ignores_immunity", false),
		"Imunidade: Beijo de Jardim ignora imunidade",
	)


func _test_hikari_decoy() -> void:
	_tcard("t_hitter", 3, 5, []) # strikes at Rapidez 0
	_tcard("t_counter", 2, 5, [])
	_tcard("t_frail", 2, 3, [])
	var decoy_count := func(g: GameState, p: int) -> int:
		var total := 0
		for unit: Card in g.players[p]["board"]:
			if unit.card_id == "hikari_dummy":
				total += 1
		return total

	# challenged: the Decoy takes the blow and Hikari is untouched; the token leaves no card behind
	var g := _new_game()
	_quiet(g)
	var hikari := _put(g, 1, "hikari")
	hikari.exhausted = true
	var hitter := _put(g, 0, "t_hitter")
	var second_hitter := _put(g, 0, "t_hitter") # ready before combat starts, so the same combat goes on
	_hit(g, hitter, hikari.uid) # no _pass_windows here: passing in the attacks window would end the combat
	check(hikari.damage == 0 and hitter.damage == 0, "Decoy: ao ser desafiada, a Hikari não recebe o golpe (e nada volta no atacante)")
	check(decoy_count.call(g, 1) == 0 and g.players[1]["graveyard"].is_empty(), "Decoy: a ficha morre e não deixa carta no cemitério")
	# once per turn: a second challenger in the same turn hits Hikari for real
	_hit(g, second_hitter, hikari.uid)
	check(g.find_unit(hikari.uid) == null and decoy_count.call(g, 1) == 0, "Decoy: só uma vez por turno ao ser desafiada")

	# board full: no room for the Decoy, Hikari takes the blow
	g = _new_game()
	_quiet(g)
	hikari = _put(g, 1, "hikari")
	hikari.exhausted = true
	while g.has_free_slot(1):
		_put(g, 1, "t_frail")
	hitter = _put(g, 0, "t_hitter")
	_hit(g, hitter, hikari.uid)
	_pass_windows(g)
	check(g.find_unit(hikari.uid) == null, "Decoy: campo cheio, a Hikari recebe o golpe")

	# challenging: the counter-blow lands on the Decoy
	g = _new_game()
	_quiet(g)
	hikari = _put(g, 0, "hikari")
	var counter := _put(g, 1, "t_counter")
	counter.exhausted = true
	_hit(g, hikari, counter.uid)
	_pass_windows(g)
	check(
		counter.damage == 3 and hikari.damage == 0,
		"Decoy: ao desafiar, o revide cai no Decoy (alvo %d, Hikari %d)" % [counter.damage, hikari.damage],
	)
	check(decoy_count.call(g, 0) == 0, "Decoy: o Decoy que tomou o revide morreu (0/2 contra 2 de dano)")

	# challenging something she kills first (Rapidez 1 vs 0): no counter-blow, so no Decoy is summoned
	g = _new_game()
	_quiet(g)
	hikari = _put(g, 0, "hikari")
	var frail := _put(g, 1, "t_frail")
	frail.exhausted = true
	_hit(g, hikari, frail.uid)
	_pass_windows(g)
	check(g.find_unit(frail.uid) == null and hikari.damage == 0, "Decoy: Hikari mata antes e não sofre revide")
	check(decoy_count.call(g, 0) == 0, "Decoy: sem revide para evitar, nada é invocado")

	# the Decoy itself never attacks or taps
	g = _new_game()
	var token := _put(g, 0, "hikari_dummy")
	check(not g.can_attack(token), "Decoy: inerte, não pode atacar")
	var tapper: Effect = EffectRegistry.parse_list([{ "action": "exhaust", "target": "enemy_unit" }])[0]
	tapper.apply(EffectContext.new(g, 1, ""), token.uid)
	check(not token.exhausted, "Decoy: inerte, nem efeito consegue virá-lo")


## The Layla deck: Layla Veyr is the Leader's Encarnação through the card's "identity" field (the set 1 Layla stays a
## normal card), the Leader ability hits harder on a stunned unit, and the damage cards that care about Atordoamento.
func _test_layla_deck() -> void:
	check(DeckDB.validate("layla").is_empty(), "deck Layla é legal: %s" % [DeckDB.validate("layla")])
	check(CardDB.leader("layla")["incarnation"] == "layla_veyr", "Layla: a Encarnação do Líder é a Layla Veyr")
	check(
		CardDB.is_incarnation_option("layla", "layla_veyr") and CardDB.is_incarnation_option("layla", "layla"),
		"Layla: Layla Veyr (identity) e a Layla do set 1 (nome) são opções de Encarnação",
	)
	check(not CardDB.is_incarnation_option("drex", "layla_veyr"), "identity: Layla Veyr não é Encarnação de outro Líder")
	check(
		DeckDB.is_deckable("layla", "layla") and DeckDB.copy_limit("layla") >= 1,
		"Layla: a do set 1 continua entrando no deck do Líder Layla",
	)

	# Leader ability: 1 damage, 2 on a stunned unit
	var g := GameState.new("layla", "agua", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false
	_quiet(g)
	_tcard("t_layla_victim", 1, 9, [])
	var plain := _put(g, 1, "t_layla_victim")
	var stunned := _put(g, 1, "t_layla_victim")
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, stunned.uid)
	g.active = 0
	g.priority = 0
	g.players[0]["momentum"] = 10
	g.players[0]["ability_used"] = false # _quiet marks it as used
	check(g.can_use_ability(0), "Descarga Dirigida: pode ser usada com 2 de Momentum e alvo")
	g.use_ability(0, plain.uid)
	_resolve_stack(g)
	check(plain.damage == 1, "Descarga Dirigida: 1 de dano numa unidade comum")
	g.players[0]["ability_used"] = false
	g.use_ability(0, stunned.uid)
	_resolve_stack(g)
	check(stunned.damage == 2, "Descarga Dirigida: 2 de dano numa unidade Atordoada")

	# Cumulonimbra: 1 damage to every enemy, 3 to the stunned ones
	g = _new_game()
	_quiet(g)
	_tcard("t_layla_victim", 1, 9, [])
	var rasga_plain := _put(g, 1, "t_layla_victim")
	var rasga_stunned := _put(g, 1, "t_layla_victim")
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, rasga_stunned.uid)
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "cumulonimbra"))
	_resolve_stack(g)
	check(rasga_plain.damage == 1 and rasga_stunned.damage == 3, "Cumulonimbra: 1 de dano em todas as inimigas, 3 nas Atordoadas")

	# Apagão no Quarteirão: 1 stun marker on up to 3 different random enemy units
	g = _new_game()
	_quiet(g)
	_tcard("t_layla_victim", 1, 9, [])
	var apagao_victims: Array = []
	for victim_index in 4:
		apagao_victims.append(_put(g, 1, "t_layla_victim"))
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "apagao_no_quarteirao"))
	_resolve_stack(g)
	var apagao_stunned := 0
	for apagao_victim in apagao_victims:
		if apagao_victim.is_stunned():
			apagao_stunned += 1
	check(apagao_stunned == 2, "Apagão no Quarteirão: 1 marcador em 2 unidades inimigas diferentes (de 4)")
	g = _new_game()
	_quiet(g)
	_tcard("t_layla_victim", 1, 9, [])
	var apagao_lone := _put(g, 1, "t_layla_victim")
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "apagao_no_quarteirao"))
	_resolve_stack(g)
	check(apagao_lone.is_stunned(), "Apagão no Quarteirão: com menos de 2 inimigas, atordoa só as que existem")

	# Hildegard Voltmann: enters stunning 1 marker on up to 3 different random enemy units; only 1 copy per deck
	g = _new_game()
	_quiet(g)
	_tcard("t_layla_victim", 1, 9, [])
	var hildegard_victims: Array = []
	for victim_index in 4:
		hildegard_victims.append(_put(g, 1, "t_layla_victim"))
	g.players[0]["momentum"] = 10
	g.play_card(0, _give(g, 0, "hildegard_voltmann"))
	_resolve_stack(g)
	var hildegard_stunned := 0
	for hildegard_victim in hildegard_victims:
		if hildegard_victim.is_stunned():
			hildegard_stunned += 1
	check(hildegard_stunned == 3, "Hildegard Voltmann: Ao Entrar atordoa 3 unidades inimigas diferentes (de 4)")
	check(
		DeckDB.copy_limit("hildegard_voltmann") == DeckDB.MAX_COPIES,
		"Hildegard Voltmann: limite padrão de cópias (o 1-of é escolha do deck)",
	)

	# Repique da Queda: 3 damage, 5 on a stunned unit
	g = _new_game()
	_quiet(g)
	_tcard("t_layla_victim", 1, 9, [])
	var repique_plain := _put(g, 1, "t_layla_victim")
	var repique_stunned := _put(g, 1, "t_layla_victim")
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, repique_stunned.uid)
	g.players[0]["momentum"] = 10
	_play_aimed(g, 0, "repique_da_queda", repique_plain.uid)
	_play_aimed(g, 0, "repique_da_queda", repique_stunned.uid)
	check(
		repique_plain.damage == 3 and repique_stunned.damage == 5,
		"Repique da Queda: 3 de dano, ou 5 se a unidade estiver Atordoada",
	)

	# Layla Veyr enters stunning the chosen enemy; each stun of an enemy in her turn stands her up and gives
	# +2 Ataque this turn, at most twice per turn
	g = _new_game()
	_quiet(g)
	_tcard("t_layla_victim", 1, 9, [])
	var victim := _put(g, 1, "t_layla_victim")
	var second_victim := _put(g, 1, "t_layla_victim")
	var third_victim := _put(g, 1, "t_layla_victim")
	g.players[0]["momentum"] = 10
	var veyr_card := g.find_unit(_play_aimed(g, 0, "layla_veyr", victim.uid))
	_resolve_stack(g)
	check(victim.is_stunned() and victim.damage == 0, "Layla Veyr: Ao Entrar só Atordoa, sem dano")
	check(g.atk_of(veyr_card) == 7, "Layla Veyr: o Atordoamento do próprio Ao Entrar dá +2 de Ataque (5 + 2)")
	veyr_card.exhausted = true
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, second_victim.uid)
	g.check_state() # the stun was applied outside a play, so its triggers still wait in the queue
	_resolve_stack(g)
	check(not veyr_card.exhausted and g.atk_of(veyr_card) == 9, "Layla Veyr: novo Atordoamento a desvira e dá mais +2 de Ataque")
	veyr_card.exhausted = true
	g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, third_victim.uid)
	g.check_state() # the stun was applied outside a play, so its triggers still wait in the queue
	_resolve_stack(g)
	check(veyr_card.exhausted and g.atk_of(veyr_card) == 9, "Layla Veyr: o Condicional dispara no máximo 2x por turno")

	# Jack Veyr: each stun of an enemy in his owner's turn deals 2 damage to that very unit, at most twice per turn
	g = _new_game()
	_quiet(g)
	_tcard("t_layla_victim", 1, 9, [])
	var jack_victims: Array[Card] = [_put(g, 1, "t_layla_victim"), _put(g, 1, "t_layla_victim"), _put(g, 1, "t_layla_victim")]
	_put(g, 0, "jack_veyr")
	for jack_victim in jack_victims:
		g._apply_effect(0, { "action": "stun", "target": "enemy_unit" }, jack_victim.uid)
		g.check_state() # the stun was applied outside a play, so its triggers still wait in the queue
		_resolve_stack(g)
	check(jack_victims[0].damage == 2 and jack_victims[1].damage == 2, "Jack Veyr: a unidade que ficou Atordoada sofre 2 de dano")
	check(jack_victims[2].damage == 0, "Jack Veyr: só reage 2x por turno (a terceira Atordoada não sofre dano)")

	# Ellen Veyr: cover fire. Each attack declared in the match makes her shoot before the combat, at most 3 times per
	# turn: 1 damage the first two times, 3 the third. In her owner's turn the shot hits the unit an ally challenged;
	# in the enemy's turn it hits the attacker. An attack on a Leader has no unit to shoot.
	_tcard("t_ellen_target", 1, 20, [])
	_tcard("t_ellen_attacker", 1, 20, [])
	g = _new_game()
	_quiet(g)
	_put(g, 0, "ellen_veyr")
	var ellen_targets: Array[Card] = [_put(g, 1, "t_ellen_target"), _put(g, 1, "t_ellen_target"), _put(g, 1, "t_ellen_target"), _put(g, 1, "t_ellen_target")]
	var ellen_allies: Array[Card] = [_put(g, 0, "t_ellen_attacker"), _put(g, 0, "t_ellen_attacker"), _put(g, 0, "t_ellen_attacker"), _put(g, 0, "t_ellen_attacker")]
	for ellen_target in ellen_targets:
		ellen_target.exhausted = true
	_hit(g, ellen_allies[0], ellen_targets[0].uid)
	check(
		ellen_targets[0].damage == 1 + 1,
		"Ellen Veyr: no turno dela, o 1º ataque aliado leva 1 de dano na unidade desafiada (+1 do combate)",
	)
	_hit(g, ellen_allies[1], ellen_targets[1].uid)
	check(ellen_targets[1].damage == 1 + 1, "Ellen Veyr: o 2º tiro do turno também causa 1 de dano (+1 do combate)")
	_hit(g, ellen_allies[2], ellen_targets[2].uid)
	check(ellen_targets[2].damage == 3 + 1, "Ellen Veyr: o 3º tiro do turno causa 3 de dano (+1 do combate)")
	_hit(g, ellen_allies[3], ellen_targets[3].uid)
	check(ellen_targets[3].damage == 1, "Ellen Veyr: só atira 3x por turno (o 4º ataque só sofre o combate)")

	# the enemy's turn: the attacker is the one who is shot, first 1, 1 and then 3 damage
	g = _new_game()
	_quiet(g)
	var ellen_unit := _put(g, 0, "ellen_veyr")
	var ellen_wall: Array[Card] = [_put(g, 0, "t_ellen_target"), _put(g, 0, "t_ellen_target"), _put(g, 0, "t_ellen_target")]
	g.end_turn(0)
	var enemy_attackers: Array[Card] = [_put(g, 1, "t_ellen_attacker"), _put(g, 1, "t_ellen_attacker"), _put(g, 1, "t_ellen_attacker")]
	for wall in ellen_wall:
		wall.exhausted = true
	_hit(g, enemy_attackers[0], ellen_wall[0].uid)
	check(
		enemy_attackers[0].damage == 1 + 1,
		"Ellen Veyr: no turno inimigo, o atacante leva 1 de dano antes do combate (+1 do combate)",
	)
	_hit(g, enemy_attackers[1], ellen_wall[1].uid)
	check(enemy_attackers[1].damage == 1 + 1, "Ellen Veyr: o 2º atacante do turno inimigo leva 1 de dano (+1 do combate)")
	_hit(g, enemy_attackers[2], ellen_wall[2].uid)
	check(enemy_attackers[2].damage == 3 + 1, "Ellen Veyr: o 3º atacante do turno inimigo leva 3 de dano (+1 do combate)")
	check(ellen_unit.conditional_uses == 3, "Ellen Veyr: os três tiros ficam contados como usos do Condicional")

	# an attack on a Leader leaves no unit to shoot: her own side's attacker is never hit
	g = _new_game()
	_quiet(g)
	_put(g, 0, "ellen_veyr")
	var leader_hitter := _put(g, 0, "t_ellen_attacker")
	_hit(g, leader_hitter)
	check(leader_hitter.damage == 0, "Ellen Veyr: ataque ao Líder não tem unidade para atirar")


## The Drex deck: heal blocks (Cancelamento do Plano de Saúde), the instant Sangramento tick (Ponto de
## Ruptura), the "enemy unit or Leader" target and Banquete Carmesim turning healing into damage.
func _test_drex_deck() -> void:
	check(DeckDB.validate("drex").is_empty(), "deck Atrito Sangrento é legal: %s" % [DeckDB.validate("drex")])
	_tcard("t_target_dummy", 1, 12, [])

	# Cancelamento do Plano de Saúde on a Leader: no healing, nothing credited, and it runs out after 2 of its turns
	var g := _new_game()
	_quiet(g)
	# nobody starts blocked, not even on turn 0 (the mulligan): the "Sem cura" badge must not show before the match begins
	var turn_before_mulligan_check := g.turn
	g.turn = 0
	check(
		not g.leader_heal_blocked(0) and not g.leader_heal_blocked(1),
		"Plano de Saúde: nenhum Líder começa bloqueado, nem no mulligan (turno 0)",
	)
	g.turn = turn_before_mulligan_check
	var enemy := g.opponent(g.active)
	var block_healing: Effect = EffectRegistry.parse_list(CardDB.card("cancelamento_do_plano_de_saude")["effects"])[0]
	block_healing.apply(EffectContext.new(g, g.active, ""), GameState.LEADER_UID[enemy])
	g.players[enemy]["leader_max"] = 100
	g.players[enemy]["leader_hp"] = 50
	g._heal_leader(enemy, 5)
	check(
		g.players[enemy]["leader_hp"] == 50 and int(g.players[enemy]["healing_this_round"]) == 0,
		"Plano de Saúde: Líder bloqueado não recupera Vida nem conta como cura",
	)
	g.turn += 2 # the first turn of the blocked side's controller
	check(g.leader_heal_blocked(enemy), "Plano de Saúde: o bloqueio ainda vale no segundo turno de quem o controla")
	g.turn += 2
	check(not g.leader_heal_blocked(enemy), "Plano de Saúde: o bloqueio acaba depois de 2 turnos de quem o controla")
	g._heal_leader(enemy, 5)
	check(g.players[enemy]["leader_hp"] == 55, "Plano de Saúde: depois do bloqueio o Líder volta a recuperar Vida")

	# the same card on a unit
	g = _new_game()
	_quiet(g)
	var patient := _put(g, g.opponent(g.active), "t_target_dummy")
	block_healing.apply(EffectContext.new(g, g.active, ""), patient.uid)
	check(g.unit_heal_blocked(patient), "Plano de Saúde: unidade bloqueada não recupera Vida")
	g.turn += 4
	check(not g.unit_heal_blocked(patient), "Plano de Saúde: o bloqueio da unidade também acaba")

	# feedback: a heal that would have recovered something emits heal_prevented; one with nothing to heal stays silent
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	block_healing.apply(EffectContext.new(g, g.active, ""), GameState.LEADER_UID[enemy])
	g.players[enemy]["leader_max"] = 100
	g.players[enemy]["leader_hp"] = 100
	g._events.clear()
	g._heal_leader(enemy, 5)
	check(
		not g._events.any(
			func(e):
				return e["type"] == "heal_prevented",
		),
		"Plano de Saúde: Líder com a Vida cheia não avisa cura bloqueada",
	)
	g.players[enemy]["leader_hp"] = 50
	g._heal_leader(enemy, 5)
	check(
		g._events.any(
			func(e):
				return e["type"] == "heal_prevented" and e["uid"] == GameState.LEADER_UID[enemy],
		),
		"Plano de Saúde: cura bloqueada no Líder avisa com heal_prevented",
	)
	var wounded := _put(g, enemy, "t_target_dummy")
	block_healing.apply(EffectContext.new(g, g.active, ""), wounded.uid)
	var unit_heal: Effect = EffectRegistry.parse_list([{ "action": "heal_unit", "target": "ally_unit", "amount": 3 }])[0]
	g._events.clear()
	unit_heal.apply(EffectContext.new(g, enemy, ""), wounded.uid)
	check(
		not g._events.any(
			func(e):
				return e["type"] == "heal_prevented",
		),
		"Plano de Saúde: unidade sem dano não avisa cura bloqueada",
	)
	wounded.damage = 4
	unit_heal.apply(EffectContext.new(g, enemy, ""), wounded.uid)
	check(
		g._events.any(
			func(e):
				return e["type"] == "heal_prevented" and e["uid"] == wounded.uid,
		)
		and wounded.damage == 4,
		"Plano de Saúde: cura bloqueada na unidade avisa com heal_prevented e não cura",
	)

	# the block travels in the network snapshot, and the medallion counts the controller's turns left
	var revived := Card.from_dict(wounded.to_dict(), "board", enemy)
	check(
		revived.heal_blocked_until == wounded.heal_blocked_until and revived.heal_blocked_until >= 0,
		"Plano de Saúde: o bloqueio sobrevive a to_dict/from_dict",
	)
	check(
		CardView.heal_block_turns_left(10, 7) == 2 and CardView.heal_block_turns_left(10, 8) == 2
		and CardView.heal_block_turns_left(10, 9) == 1 and CardView.heal_block_turns_left(10, 10) == 1
		and CardView.heal_block_turns_left(10, 11) == 0,
		"Plano de Saúde: o medalhão conta os turnos que faltam de quem controla",
	)
	check(CardView.heal_block_turns_left(-1, 5) == 0, "Plano de Saúde: sem bloqueio o medalhão não aparece")

	# Ponto de Ruptura: the tick happens now, exactly as the turn-start tick would, on a unit and on a Leader
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	var bleeding_by_spell := _put(g, enemy, "t_target_dummy")
	var bleeding_by_turn := _put(g, enemy, "t_target_dummy")
	g.add_dot_markers(bleeding_by_spell, "sangramento", 3)
	g.add_dot_markers(bleeding_by_turn, "sangramento", 3)
	var rupture: Effect = EffectRegistry.parse_list(CardDB.card("ponto_de_ruptura")["effects"])[0]
	rupture.apply(EffectContext.new(g, g.active, ""), bleeding_by_spell.uid)
	g.resolve_dot(bleeding_by_turn, "sangramento")
	check(
		bleeding_by_spell.damage > 0 and bleeding_by_spell.damage == bleeding_by_turn.damage,
		"Ponto de Ruptura: o tique de Sangramento acontece agora, igual ao do início do turno",
	)
	g.players[enemy]["leader_max"] = 100
	g.players[enemy]["leader_hp"] = 50
	g.add_leader_dot_markers(enemy, "sangramento", 3)
	rupture.apply(EffectContext.new(g, g.active, ""), GameState.LEADER_UID[enemy])
	check(g.players[enemy]["leader_hp"] < 50, "Ponto de Ruptura: também faz o Sangramento do Líder inimigo agir agora")
	check(
		int(bleeding_by_spell.dot_markers.get("sangramento", 0)) == 3 and g.leader_dot_markers(enemy, "sangramento") == 3,
		"Ponto de Ruptura: os marcadores de Sangramento ferem, mas não se consomem",
	)

	# the new target: any enemy unit, plus the enemy Leader, and never an ally
	var ally := _put(g, g.active, "t_target_dummy")
	var targets := g.valid_targets(g.active, "enemy_unit_or_leader")
	check(
		targets.has(bleeding_by_spell.uid) and targets.has(GameState.LEADER_UID[enemy])
		and not targets.has(ally.uid) and not targets.has(GameState.LEADER_UID[g.active]),
		"enemy_unit_or_leader: unidades inimigas e o Líder inimigo, nunca aliados",
	)

	# Banquete Carmesim: 1 damage per Vida the Leader and units recovered this turn
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	g.players[enemy]["leader_max"] = 100
	g.players[enemy]["leader_hp"] = 50
	g.players[g.active]["healing_this_round"] = 7
	var feast: Effect = EffectRegistry.parse_list(CardDB.card("banquete_carmesim")["effects"])[0]
	feast.apply(EffectContext.new(g, g.active, ""), GameState.LEADER_UID[enemy])
	check(g.players[enemy]["leader_hp"] == 43, "Banquete Carmesim: 7 de cura neste turno viram 7 de dano no Líder inimigo")

	# Drex champion, phase 1 (shared X below 6): when Sangramento hurts an enemy, or ANOTHER ally unit heals with its own
	# effect, he gets +1 Vida permanent (no Armadura yet) and his Leader recovers X+1 (at most 10 a turn)
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	var vampire := _put(g, g.active, "drex")
	var victim := _put(g, enemy, "t_target_dummy")
	var healer := _put(g, g.active, "t_target_dummy")
	check(vampire.atk == 2 and vampire.hp == 4 and vampire.armor == 0, "Drex: entra como 2/4 sem Armadura")
	g.players[g.active]["leader_max"] = 100
	g.players[g.active]["leader_hp"] = 50
	g.add_dot_markers(victim, "sangramento", 2)
	g.resolve_dot(victim, "sangramento")
	g.check_state()
	check(
		vampire.atk == 2 and vampire.hp == 5 and vampire.armor == 0,
		"Drex fase 1: o Sangramento causando dano a uma unidade inimiga dá só +1 de Vida permanente (sem Ataque nem Armadura)",
	)
	check(g.players[g.active]["leader_hp"] == 53, "Drex: o Líder recupera X+1 de Vida (2+1) por inimigo atingido")
	g.players[enemy]["leader_max"] = 100
	g.players[enemy]["leader_hp"] = 50
	g.add_leader_dot_markers(enemy, "sangramento", 2)
	g._resolve_leader_dot(enemy, "sangramento")
	g.check_state()
	check(
		vampire.hp == 6 and vampire.armor == 0 and g.players[g.active]["leader_hp"] == 56,
		"Drex fase 1: o Sangramento causando dano ao Líder inimigo também dá +1 de Vida e cura X+1",
	)
	g.turn += 2 # new turn: the 2 uses above are spent
	g.grow_shared_x(g.active, "drex")
	g.add_dot_markers(victim, "sangramento", 2)
	g.resolve_dot(victim, "sangramento")
	g.check_state()
	check(g.players[g.active]["leader_hp"] == 56 + 4, "Drex: com o X em 3 o Líder recupera 4 por inimigo atingido")
	check(vampire.hp == 7 and vampire.armor == 0 and vampire.damage == 0, "Drex fase 1: não cura a si mesmo, só ganha +1 de Vida")

	# another ally unit healing with its own effect also sets the Conditional off (new turn: the use above is spent)
	g.turn += 2
	var hp_before_heal := vampire.hp
	var leader_hp_before_heal: int = g.players[g.active]["leader_hp"]
	healer.damage = 3
	g.emit_unit_healed(healer, 1, "spell")
	g.check_state()
	g._heal_leader(g.active, 1, "leader_ability")
	g._heal_leader(g.active, 1, "artifact")
	g._heal_leader(g.active, 1)
	g.check_state()
	check(
		vampire.hp == hp_before_heal and vampire.armor == 0 and g.players[g.active]["leader_hp"] == leader_hp_before_heal + 3,
		"Drex: cura de feitiço, habilidade de Líder, artefato ou sem origem não dispara a Condicional",
	)
	leader_hp_before_heal = g.players[g.active]["leader_hp"]
	g.emit_unit_healed(healer, 1, "unit")
	g.check_state()
	check(
		vampire.hp == hp_before_heal + 1 and vampire.armor == 0 and g.players[g.active]["leader_hp"] == leader_hp_before_heal + 4,
		"Drex: cura de outra unidade aliada (em unidade) dá +1 de Vida e cura X+1 (3+1)",
	)
	leader_hp_before_heal = g.players[g.active]["leader_hp"]
	g._heal_leader(g.active, 1, "unit")
	g.check_state()
	check(
		vampire.hp == hp_before_heal + 2 and g.players[g.active]["leader_hp"] == leader_hp_before_heal + 1 + 4,
		"Drex: cura de outra unidade aliada (no Líder) também dispara a Condicional",
	)
	var hp_before_enemy_heal := vampire.hp
	g.players[enemy]["leader_hp"] = 40
	g._heal_leader(enemy, 1, "unit")
	g.check_state()
	check(vampire.hp == hp_before_enemy_heal, "Drex: cura feita por unidade inimiga não dispara a Condicional")
	# the lifesteal keyword is a unit healing: an ally's sets him off, his own does not
	g.turn += 2
	check(vampire.has_kw("roubo_de_vida"), "Drex: tem Roubo de Vida inato")
	_tcard("t_lifesteal_victim", 1, 12, [])
	_tcard("t_lifesteal_ally", 3, 3, [])
	CardDB.card("t_lifesteal_ally")["keywords"] = ["roubo_de_vida"]
	var leader_hp_before_lifesteal: int = g.players[g.active]["leader_hp"]
	var hp_before_lifesteal := vampire.hp
	var lifesteal_victim := _put(g, enemy, "t_lifesteal_victim")
	g.deal_damage(lifesteal_victim.uid, 1, vampire)
	g.check_state()
	check(
		vampire.hp == hp_before_lifesteal and g.players[g.active]["leader_hp"] == leader_hp_before_lifesteal + 1,
		"Drex: o próprio Roubo de Vida não dispara a Condicional (só cura 1)",
	)
	var ally_lifesteal := _put(g, g.active, "t_lifesteal_ally")
	hp_before_lifesteal = vampire.hp
	g.deal_damage(lifesteal_victim.uid, 1, ally_lifesteal)
	g.check_state()
	check(vampire.hp == hp_before_lifesteal + 1, "Drex: o Roubo de Vida de outra unidade aliada dispara a Condicional")

	# phase 2 (shared X of 6 or more): +1 Armadura permanent INSTEAD of Vida, and he also heals himself X+1
	check(
		vampire.hp == 10 and vampire.armor == 0 and g.shared_x_of(g.active, "drex") == 3,
		"Drex: ainda na fase 1 com X em 3, sem Armadura",
	)
	while g.shared_x_of(g.active, "drex") < 5:
		g.grow_shared_x(g.active, "drex")
	g.turn += 2
	g.emit_unit_healed(healer, 1, "unit")
	g.check_state()
	check(vampire.hp == 11 and vampire.armor == 0, "Drex: com X em 5 ainda é fase 1, dá +1 de Vida")
	g.grow_shared_x(g.active, "drex") # X = 6
	g.turn += 2
	vampire.damage = 9
	leader_hp_before_heal = g.players[g.active]["leader_hp"]
	g.emit_unit_healed(healer, 1, "unit")
	g.check_state()
	check(vampire.hp == 11 and vampire.armor == 1, "Drex fase 2: com X em 6 o gatilho dá +1 de Armadura permanente no lugar da Vida")
	check(
		g.players[g.active]["leader_hp"] == leader_hp_before_heal + 7 and vampire.damage == 2,
		"Drex fase 2: o Líder recupera X+1 (7) e o próprio Drex também recupera X+1 (7)",
	)
	g.emit_unit_healed(healer, 1, "unit")
	g.check_state()
	check(
		vampire.armor == 2 and vampire.damage == 0,
		"Drex fase 2: a cura do próprio Drex não o dispara de novo, e o 2º gatilho do turno dá mais 1 de Armadura",
	)
	leader_hp_before_heal = g.players[g.active]["leader_hp"]
	g.emit_unit_healed(healer, 1, "unit")
	g.check_state()
	check(
		vampire.armor == 2 and g.players[g.active]["leader_hp"] == leader_hp_before_heal,
		"Drex: a Condicional funciona no máximo 2 vezes por turno (buff e curas do mesmo gatilho gastam 1 uso só)",
	)
	g.turn += 2
	for armor_trigger in 4:
		g.emit_unit_healed(healer, 1, "unit")
		g.check_state()
		if armor_trigger == 1:
			g.turn += 2
	check(g.armor_of(vampire) == 5, "Drex fase 2: a Armadura efetiva para no limite padrão de 5")
	check(vampire.hp == 11, "Drex fase 2: a Vida base não cresce mais")

	# the Leader heal of one Drex is capped at 10 a turn: the trigger that would pass it heals only what is left; his own heal is not capped
	g.turn += 2
	while g.shared_x_of(g.active, "drex") < 7:
		g.grow_shared_x(g.active, "drex") # X = 7: each trigger asks for 8
	g.players[g.active]["leader_max"] = 1000
	g.players[g.active]["leader_hp"] = 500
	vampire.damage = 9
	g.emit_unit_healed(healer, 1, "unit")
	g.check_state()
	check(
		g.players[g.active]["leader_hp"] == 508 and vampire.damage == 1,
		"Drex: o 1º gatilho cura X+1 inteiro (8) ao Líder, por estar abaixo do limite de 10, e 8 a si mesmo",
	)
	vampire.damage = 9
	g.emit_unit_healed(healer, 1, "unit")
	g.check_state()
	check(
		g.players[g.active]["leader_hp"] == 510 and vampire.capped_heal_total == 10,
		"Drex: o 2º gatilho cura só os 2 que restam do limite de 10 por turno no Líder",
	)
	check(vampire.damage == 1, "Drex: o limite de 10 vale só para a cura do Líder, a cura de si mesmo (8) continua inteira")
	g.turn += 2
	g.emit_unit_healed(healer, 1, "unit")
	g.check_state()
	check(g.players[g.active]["leader_hp"] == 518, "Drex: o limite de cura volta no turno seguinte")

	# Coagulhão: Ao Entrar makes the Sangramento tick at once on every enemy without consuming it, its Leader heals by the full damage, Ao Morrer ticks again (also without consuming)
	_tcard("t_target_dummy", 1, 12, [])
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	var first_victim := _put(g, enemy, "t_target_dummy")
	var second_victim := _put(g, enemy, "t_target_dummy")
	g.players[enemy]["leader_max"] = 100
	g.players[enemy]["leader_hp"] = 50
	g.players[g.active]["leader_max"] = 100
	g.players[g.active]["leader_hp"] = 40
	var blob := _put(g, g.active, "coagulhao")
	g.check_state()
	check(
		first_victim.damage == 2 and second_victim.damage == 2,
		"Coagulhão: ao entrar (1 marcador = 2 de dano), o marcador de Sangramento de cada unidade inimiga faz efeito na hora",
	)
	check(g.players[enemy]["leader_hp"] == 48, "Coagulhão: ao entrar, o Líder inimigo também sangra na hora")
	check(g.players[g.active]["leader_hp"] == 46, "Coagulhão: o Líder dele recupera o dano inteiro de cada tick (2 + 2 + 2)")
	check(
		int(first_victim.dot_markers.get("sangramento", 0)) == 1 and g.leader_dot_markers(enemy, "sangramento") == 1,
		"Coagulhão: ao entrar, os marcadores ferem mas ficam (nenhum se consome)",
	)
	g.add_dot_markers(first_victim, "sangramento", 3)
	g.add_leader_dot_markers(enemy, "sangramento", 3)
	var leader_hp_before_death: int = g.players[g.active]["leader_hp"]
	_kill(g, blob)
	g.check_state()
	check(
		first_victim.damage == 10 and g.players[enemy]["leader_hp"] == 40,
		"Coagulhão: ao morrer, os 4 marcadores de cada inimigo causam o dano na hora (4 x 2)",
	)
	check(
		int(first_victim.dot_markers.get("sangramento", 0)) == 4 and g.leader_dot_markers(enemy, "sangramento") == 4,
		"Coagulhão: ao morrer, os marcadores também ficam",
	)
	check(g.players[g.active]["leader_hp"] == leader_hp_before_death, "Coagulhão: depois de morto não cura mais ninguém")

	# Lorde Sanguessuga: Ao Entrar plants 3 Sangramento markers, one random enemy unit per marker (never the Leader)
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	var lone_victim := _put(g, enemy, "t_target_dummy")
	_put(g, g.active, "lorde_sanguessuga")
	g.check_state()
	check(
		int(lone_victim.dot_markers.get("sangramento", 0)) == 3,
		"Lorde Sanguessuga: com uma só unidade inimiga, os 3 marcadores vão todos nela",
	)
	check(g.leader_dot_markers(enemy, "sangramento") == 0, "Lorde Sanguessuga: o Líder inimigo não recebe marcadores")
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	var spread_a := _put(g, enemy, "t_target_dummy")
	var spread_b := _put(g, enemy, "t_target_dummy")
	_put(g, g.active, "lorde_sanguessuga")
	g.check_state()
	var planted_total: int = int(spread_a.dot_markers.get("sangramento", 0)) + int(spread_b.dot_markers.get("sangramento", 0))
	check(planted_total == 3, "Lorde Sanguessuga: com várias unidades inimigas, os 3 marcadores são sorteados entre elas (total 3)")
	g = _new_game()
	_quiet(g)
	_put(g, g.active, "lorde_sanguessuga")
	g.check_state()
	check(g.leader_dot_markers(g.opponent(g.active), "sangramento") == 0, "Lorde Sanguessuga: sem unidades inimigas, nada acontece")

	# Drex Ao Ativar: costs a discard OR sacrificing another ally, spreads X Sangramento markers (X starts at 2) among enemy units AND the Leader, and X grows by 1 for every Drex
	_tcard("t_drex_fodder", 3, 2, [])
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	var vampire_two := _put(g, g.active, "drex")
	var fodder := _put(g, g.active, "t_drex_fodder")
	var first_target := _put(g, enemy, "t_target_dummy")
	var second_target := _put(g, enemy, "t_target_dummy")
	g.players[g.active]["momentum"] = 3
	vampire_two.exhausted = false
	vampire_two.activated_turn = -1
	var cost_hand_uid := _give(g, g.active, "t_drex_fodder")
	check(
		g.activation_cost_options(vampire_two.uid).size() == 2 and g.activation_cost_option_available(g.active, vampire_two.uid, 0)
		and g.activation_cost_option_available(g.active, vampire_two.uid, 1),
		"Drex: opções de custo disponíveis pela escolha compartilhada",
	)
	check(
		g.activation_cost_option_targets(g.active, vampire_two.uid, 0).has(cost_hand_uid)
		and not g.activation_cost_option_targets(g.active, vampire_two.uid, 0).has(fodder.uid),
		"Drex: descarte oferece só cartas da mão",
	)
	check(
		g.activation_cost_option_targets(g.active, vampire_two.uid, 1).has(fodder.uid)
		and not g.activation_cost_option_targets(g.active, vampire_two.uid, 1).has(vampire_two.uid),
		"Drex: sacrifício oferece outra unidade aliada",
	)
	var cost_remote := RemoteState.new()
	cost_remote.apply_snapshot(StateView.snapshot(g, g.active))
	check(
		cost_remote.activation_cost_option_targets(g.active, vampire_two.uid, 0).has(cost_hand_uid)
		and cost_remote.activation_cost_option_targets(g.active, vampire_two.uid, 1).has(fodder.uid),
		"Drex: opções e alvos são iguais no cliente online",
	)
	var cost_sent := { }
	cost_remote.send = func(message: Dictionary):
		cost_sent.merge(message)
	cost_remote.begin_activation_discard(g.active, vampire_two.uid)
	check(
		cost_sent == { "t": "act", "a": "activate_discard", "uid": vampire_two.uid },
		"Drex: cliente pede a escolha de descarte ao servidor",
	)
	cost_sent.clear()
	cost_remote.activate(g.active, vampire_two.uid, fodder.uid)
	check(
		cost_sent == { "t": "act", "a": "activate", "uid": vampire_two.uid, "target": fodder.uid, "payer": 0 },
		"Drex: cliente envia o pagador de sacrifício ao servidor",
	)
	check(
		g.begin_activation_discard(enemy, vampire_two.uid).is_empty() and g.activate(enemy, vampire_two.uid, fodder.uid).is_empty(),
		"Drex: adversário não escolhe nem paga o custo",
	)
	_give(g, g.active, "t_drex_fodder")
	var ai_hand_payer := SimpleAI._pick_activation_payer(g, g.active, vampire_two)
	check(
		g.extra_cost_payers(g.active, vampire_two.uid).has(ai_hand_payer) and _hand_has(g, g.active, ai_hand_payer),
		"Drex: IA escolhe pagador válido entre cartas da mão",
	)
	check(g.shared_x_of(g.active, "drex") == 2, "Drex: o X começa em 2")
	check(
		vampire_two.has_kw("escudo") and vampire_two.atk == 2 and vampire_two.hp == 4 and vampire_two.armor == 0,
		"Drex: 2/4 com Escudo e sem Armadura",
	)
	g.activate(g.active, vampire_two.uid, fodder.uid)
	g.flush_events()
	g.check_state()
	var spread_total := int(first_target.dot_markers.get("sangramento", 0)) + int(second_target.dot_markers.get("sangramento", 0)) + g.leader_dot_markers(
		enemy,
		"sangramento",
	)
	check(spread_total == 2, "Drex Ativar: distribui X (2) marcadores entre os inimigos, incluindo o Líder")
	check(
		first_target.damage == 0 and second_target.damage == 0 and g.players[enemy]["leader_hp"] == g.players[enemy]["leader_max"],
		"Drex Ativar: não causa dano na hora",
	)
	check(g.find_unit(fodder.uid) == null, "Drex Ativar: sacrificar a unidade aliada paga o custo adicional")
	check(
		vampire_two.activated_turn == g.turn and not vampire_two.exhausted and g.players[g.active]["momentum"] == 2,
		"Drex Ativar: custa 1 de Momentum e não exaure o Drex",
	)
	check(g.shared_x_of(g.active, "drex") == 3, "Drex Ativar: o X sobe 1")
	check(not g.can_activate(g.active, vampire_two.uid), "Drex Ativar: só 1x por turno")
	check(g.shared_x_of(g.opponent(g.active), "drex") == 2, "Drex: o X é de cada jogador, o do oponente não muda")

	# the cost can also be a discarded card, and the X is shared with Drex copies that show up later
	vampire_two.activated_turn = -1
	var discarded_uid := _give(g, g.active, "t_drex_fodder")
	g.activate(g.active, vampire_two.uid, discarded_uid)
	g.flush_events()
	g.check_state()
	check(not _hand_has(g, g.active, discarded_uid), "Drex Ativar: descartar uma carta da mão também paga o custo adicional")
	check(g.shared_x_of(g.active, "drex") == 4, "Drex Ativar: o segundo Ativar leva o X a 4")
	var spread_after_second := int(first_target.dot_markers.get("sangramento", 0)) + int(
		second_target.dot_markers.get("sangramento", 0)
	) + g.leader_dot_markers(enemy, "sangramento")
	check(spread_after_second == 2 + 3, "Drex Ativar: o segundo Ativar distribui X (3) marcadores")
	var later_copy := _put(g, g.active, "drex")
	check(g.shared_x_of(g.active, later_copy.card_id) == 4, "Drex: uma cópia que entra depois já usa o X crescido")

	# invalid payers are rejected and nothing is spent
	vampire_two.activated_turn = -1
	var momentum_before_invalid: int = g.players[g.active]["momentum"]
	var markers_before_invalid := int(first_target.dot_markers.get("sangramento", 0)) + int(
		second_target.dot_markers.get("sangramento", 0)
	) + g.leader_dot_markers(enemy, "sangramento")
	g.activate(g.active, vampire_two.uid, vampire_two.uid)
	g.activate(g.active, vampire_two.uid, first_target.uid)
	g.flush_events()
	check(
		g.players[g.active]["momentum"] == momentum_before_invalid and vampire_two.activated_turn != g.turn,
		"Drex Ativar: ele mesmo ou uma unidade inimiga não pagam o custo, nada é gasto",
	)
	check(
		int(first_target.dot_markers.get("sangramento", 0))
		+ int(second_target.dot_markers.get("sangramento", 0)) + g.leader_dot_markers(enemy, "sangramento")
		== markers_before_invalid,
		"Drex Ativar: pagador inválido não distribui marcadores",
	)

	# the discard window: begin_activation_discard opens the pick, nothing is spent until a card is chosen
	vampire_two.activated_turn = -1
	var window_card_uid := _give(g, g.active, "t_drex_fodder")
	var window_phase_before: String = g.phase
	var window_momentum_before: int = g.players[g.active]["momentum"]
	var window_x_before: int = g.shared_x_of(g.active, "drex")
	g.begin_activation_discard(g.active, vampire_two.uid)
	check(
		g.phase == "search" and g.pending_search.get("discard_hand", false)
		and int(g.pending_search.get("then_activate", 0)) == vampire_two.uid,
		"Drex Ativar (janela): descartar abre a escolha da mão marcada para ativar depois",
	)
	check(
		g.players[g.active]["momentum"] == window_momentum_before
		and vampire_two.activated_turn != g.turn and _hand_has(g, g.active, window_card_uid),
		"Drex Ativar (janela): nada é gasto antes de escolher a carta",
	)
	g.choose_search(g.active, 0)
	check(g.phase == window_phase_before and g.pending_search.is_empty(), "Drex Ativar (janela): cancelar volta para onde estava")
	check(
		g.players[g.active]["momentum"] == window_momentum_before and vampire_two.activated_turn != g.turn
		and _hand_has(g, g.active, window_card_uid) and g.shared_x_of(g.active, "drex") == window_x_before,
		"Drex Ativar (janela): cancelar não gasta Momentum, carta nem X",
	)
	g.begin_activation_discard(g.active, vampire_two.uid)
	g.choose_search(g.active, window_card_uid)
	g.flush_events()
	g.check_state()
	check(
		g.phase == window_phase_before and not _hand_has(g, g.active, window_card_uid),
		"Drex Ativar (janela): escolher a carta a descarta e volta ao jogo",
	)
	check(
		vampire_two.activated_turn == g.turn and g.players[g.active]["momentum"] == window_momentum_before - 1
		and g.shared_x_of(g.active, "drex") == window_x_before + 1,
		"Drex Ativar (janela): escolher a carta paga o Momentum, gasta o 1x por turno e ativa",
	)
	# with an empty hand the discard window does not open
	vampire_two.activated_turn = -1
	g.players[g.active]["hand"].clear()
	_tcard("t_drex_cheap_payer", 0, 1, [])
	var cheap_payer := _put(g, g.active, "t_drex_cheap_payer")
	cheap_payer.damage = 0
	check(
		SimpleAI._pick_activation_payer(g, g.active, vampire_two) in g.extra_cost_payers(g.active, vampire_two.uid),
		"Drex: IA escolhe outro aliado elegível quando não descarta",
	)
	check(
		not g.activation_cost_option_available(g.active, vampire_two.uid, 0)
		and g.activation_cost_option_available(g.active, vampire_two.uid, 1),
		"Drex: sem mão apenas sacrifício fica disponível",
	)
	check(
		g.begin_activation_discard(g.active, vampire_two.uid).is_empty() and g.phase != "search",
		"Drex Ativar (janela): sem cartas na mão a janela de descarte não abre",
	)

	# with no enemy unit on the board every marker lands on the enemy Leader
	g = _new_game()
	_quiet(g)
	enemy = g.opponent(g.active)
	var vampire_three := _put(g, g.active, "drex")
	var spare_fodder := _put(g, g.active, "t_drex_fodder")
	g.players[g.active]["momentum"] = 3
	vampire_three.activated_turn = -1
	g.activate(g.active, vampire_three.uid, spare_fodder.uid)
	g.flush_events()
	g.check_state()
	check(
		g.leader_dot_markers(enemy, "sangramento") == 2,
		"Drex Ativar: sem unidades inimigas, os X marcadores vão todos no Líder inimigo",
	)

	# with no other unit and an empty hand there is nothing to pay with
	g = _new_game()
	_quiet(g)
	var lonely := _put(g, g.active, "drex")
	g.players[g.active]["hand"].clear()
	g.players[g.active]["momentum"] = 3
	lonely.activated_turn = -1
	check(
		not g.activation_cost_option_available(g.active, lonely.uid, 0)
		and not g.activation_cost_option_available(g.active, lonely.uid, 1),
		"Drex: ambas opções indisponíveis sem pagadores",
	)
	check(not g.can_activate(g.active, lonely.uid), "Drex Ativar: sem carta na mão nem outra unidade aliada, não dá para ativar")


## The Venenosa cards that need engine support: Hikari's damage per marker, Tox Vipranna healing from
## Veneno ticks, Az'Kharon poisoning whoever challenges it.
func _test_venenosa_deck() -> void:
	check(DeckDB.validate("venenosa").is_empty(), "deck Jardim da Rainha Tox é legal: %s" % [DeckDB.validate("venenosa")])
	_tcard("t_target_dummy", 1, 12, [])

	# Hikari: 2 damage per Veneno marker on the target (no markers = no damage)
	var g := _new_game()
	_quiet(g)
	var dummy := _put(g, 1, "t_target_dummy")
	var hikari_damage: Effect = EffectRegistry.parse_list(CardDB.card("hikari")["effects"])[0]
	hikari_damage.apply(EffectContext.new(g, 0, ""), dummy.uid)
	check(dummy.damage == 0, "Hikari: sem marcadores de Veneno não causa dano")
	g.add_dot_markers(dummy, "veneno", 3)
	hikari_damage.apply(EffectContext.new(g, 0, ""), dummy.uid)
	check(dummy.damage == 6, "Hikari: 3 marcadores de Veneno = 6 de dano")

	# Tox Vipranna: an enemy unit taking Veneno damage heals her owner's Leader by 2
	g = _new_game()
	_quiet(g)
	var vipranna := _put(g, 0, "tox_vipranna")
	var poisoned := _put(g, 1, "t_target_dummy")
	g.players[0]["leader_max"] = 100
	g.players[0]["leader_hp"] = 20
	g.add_dot_markers(poisoned, "veneno", 2)
	g.resolve_dot(poisoned, "veneno")
	g.check_state()
	check(
		g.players[0]["leader_hp"] == 22 and vipranna.temp_hp_until_next_turn == 1 and vipranna.capped_heal_total == 2,
		"Tox Vipranna: 2 marcadores causam 4, curam 2 e dão +1 Vida temporária",
	)
	# The cap is per turn and per Vipranna; the trigger that would pass 10 heals only what is left.
	var big_target := _put(g, 1, "t_target_dummy") # 6 markers hurt for 12, half is 6
	g.players[0]["leader_hp"] = 20
	g.add_dot_markers(big_target, "veneno", 6)
	g.resolve_dot(big_target, "veneno")
	g.check_state()
	check(
		g.players[0]["leader_hp"] == 26 and vipranna.temp_hp_until_next_turn == 2 and vipranna.capped_heal_total == 8,
		"Tox Vipranna: tick de 12 de dano cura 6 e acumula 8 no turno",
	)
	var odd_target := _put(g, 1, "t_target_dummy") # 9 markers hurt for 18, half is 9, but only 2 of the 10 are left
	g.players[0]["leader_hp"] = 20
	g.add_dot_markers(odd_target, "veneno", 9)
	g.resolve_dot(odd_target, "veneno")
	g.check_state()
	check(
		g.players[0]["leader_hp"] == 22 and vipranna.capped_heal_locked and vipranna.capped_heal_total == 10,
		"Tox Vipranna: a cura que passaria de 10 recupera só o que resta do limite e bloqueia as seguintes",
	)
	_tcard("t_small_tank", 1, 5, [])
	var small_target := _put(g, 1, "t_small_tank") # 1 marker hurts for 2, half is 1 (below the minimum of 2)
	g.players[0]["leader_hp"] = 20
	g.add_dot_markers(small_target, "veneno", 1)
	g.resolve_dot(small_target, "veneno")
	g.check_state()
	check(
		g.players[0]["leader_hp"] == 20 and vipranna.temp_hp_until_next_turn == 3,
		"Tox Vipranna: depois de atingir 10 nenhum trigger futuro cura ou dá Vida temporária",
	)
	g.players[0]["leader_hp"] = 20
	var own_poisoned := _put(g, 0, "t_target_dummy")
	g.add_dot_markers(own_poisoned, "veneno", 2)
	g.resolve_dot(own_poisoned, "veneno")
	g.check_state()
	check(g.players[0]["leader_hp"] == 20, "Tox Vipranna: Veneno em unidade aliada não cura")
	# the Leader ticks heal her owner too: 2 damage per marker, half rounded up, minimum 2
	g = _new_game()
	_quiet(g)
	vipranna = _put(g, 0, "tox_vipranna")
	g.players[0]["leader_max"] = 100
	g.players[0]["leader_hp"] = 20
	g.add_leader_dot_markers(1, "veneno", 5)
	g._resolve_leader_dot(1, "veneno")
	g.check_state()
	check(g.players[0]["leader_hp"] == 25, "Tox Vipranna: tick de 10 de Veneno no Líder inimigo cura 5")
	g.players[0]["leader_hp"] = 20
	g.players[1]["leader_dots"].clear() # isolate the next tick
	g.add_leader_dot_markers(1, "veneno", 1)
	g._resolve_leader_dot(1, "veneno")
	g.check_state()
	check(g.players[0]["leader_hp"] == 22, "Tox Vipranna: tick de 1 de Veneno no Líder inimigo cura o mínimo de 2")
	g.players[0]["leader_hp"] = 20
	g.add_leader_dot_markers(0, "veneno", 4)
	g._resolve_leader_dot(0, "veneno")
	check(g.players[0]["leader_hp"] == 12, "Tox Vipranna: Veneno no Líder dela causa 2 por marcador e não cura")
	check(vipranna.temp_hp_until_next_turn == 2, "Tox Vipranna: cada trigger aceito acumula Vida temporária")
	g.deal_damage(vipranna.uid, 1, null)
	check(vipranna.hp_left() == 6, "Tox Vipranna: a Vida temporária absorve dano antes de expirar")
	g._start_turn(vipranna.owner, false)
	check(
		vipranna.temp_hp_until_next_turn == 0 and vipranna.damage == 0,
		"Tox Vipranna: a Vida temporária dura até o início do próximo turno dela",
	)
	var reset_target := _put(g, 1, "t_target_dummy")
	g.players[0]["leader_hp"] = 20
	g.add_dot_markers(reset_target, "veneno", 1)
	g.resolve_dot(reset_target, "veneno")
	g.check_state()
	check(
		g.players[0]["leader_hp"] == 22 and vipranna.capped_heal_total == 2 and not vipranna.capped_heal_locked,
		"Tox Vipranna: o limite de 10 reinicia no turno seguinte",
	)

	# Julian: played from the hand, his Ao Entrar asks for two picks after he enters: who takes the 2 damage, then who gets the Veneno
	g = _new_game()
	_quiet(g)
	var julian_hurt := _put(g, 1, "t_target_dummy")
	var julian_poisoned := _put(g, 1, "t_target_dummy")
	var julian_uid := _give(g, 0, "julian")
	g.players[0]["momentum"] = 10
	check(not g.play_card(0, julian_uid).is_empty(), "Julian: dá pra jogar da mão sem alvo extra")
	check(g.phase == "enter_target" and not g.pending_enter.has("first"), "Julian: primeiro pede o alvo do dano")
	g.choose_enter_target(0, julian_hurt.uid)
	check(
		g.phase == "enter_target" and int(g.pending_enter.get("first", 0)) == julian_hurt.uid,
		"Julian: depois do primeiro alvo pede o segundo (Veneno)",
	)
	g.choose_enter_target(0, julian_poisoned.uid)
	g.stack_system().settle()
	g.flush_events()
	check(
		julian_hurt.damage == 2 and int(julian_hurt.dot_markers.get("veneno", 0)) == 0,
		"Julian: o primeiro alvo toma 2 de dano e nenhum Veneno",
	)
	check(
		julian_poisoned.damage == 0 and int(julian_poisoned.dot_markers.get("veneno", 0)) == 1,
		"Julian: o segundo alvo toma 1 Veneno e nenhum dano",
	)
	# the same unit may take both
	g = _new_game()
	_quiet(g)
	var julian_both := _put(g, 1, "t_target_dummy")
	julian_uid = _give(g, 0, "julian")
	g.players[0]["momentum"] = 10
	g.play_card(0, julian_uid)
	g.choose_enter_target(0, julian_both.uid)
	g.choose_enter_target(0, julian_both.uid)
	g.stack_system().settle()
	g.flush_events()
	check(
		julian_both.damage == 2 and int(julian_both.dot_markers.get("veneno", 0)) == 1,
		"Julian: pode dar dano e Veneno na mesma unidade",
	)
	# declining the second pick keeps the damage and drops only the Veneno
	g = _new_game()
	_quiet(g)
	var julian_half := _put(g, 1, "t_target_dummy")
	julian_uid = _give(g, 0, "julian")
	g.players[0]["momentum"] = 10
	g.play_card(0, julian_uid)
	g.choose_enter_target(0, julian_half.uid)
	g.choose_enter_target(0, 0)
	g.stack_system().settle()
	g.flush_events()
	check(
		g.phase == "main" and julian_half.damage == 2 and int(julian_half.dot_markers.get("veneno", 0)) == 0,
		"Julian: pular o segundo alvo mantém o dano e tira só o Veneno",
	)
	# no unit may ask for a second pick when played: its picks are asked after it enters
	for unit_id in CardDB.data()["cards"]:
		var unit_data: Dictionary = CardDB.card(unit_id)
		if unit_data["type"] == "unit":
			check(
				g.second_spec(unit_data) == "",
				"%s: unidade não pede segundo alvo ao ser jogada (o Ao Entrar pergunta depois)" % unit_id,
			)

	# Az'Kharon: the unit that challenges it leaves with 1 Veneno marker
	g = _new_game()
	_quiet(g)
	var wall := _put(g, 1, "azkharon")
	var challenger := _put(g, 0, "t_target_dummy")
	g.stack_system().settle() # Az'Kharon's own Ao Entrar must be resolved before combat can open
	wall.exhausted = true # a unit can only be challenged while tapped
	_hit(g, challenger, wall.uid)
	_pass_windows(g)
	check(int(challenger.dot_markers.get("veneno", 0)) == 1, "Az'Kharon: quem a desafia recebe 1 marcador de Veneno")


## Goes to combat (if still in the Main Phase) and lets the pre-combat window pass, so attacks can be declared.
func _open_attacks(g: GameState) -> void:
	if g.phase == "main":
		g.go_to_combat(g.active)
	for i in 20:
		if g.phase != "combat" or g.window != "pre_combat":
			return
		g.pass_priority(g.priority)


## One attack: `attacker` taps and hits `target_uid` (0 = the enemy Leader's face).
func _hit(g: GameState, attacker: Card, target_uid := 0) -> Array:
	_open_attacks(g)
	if target_uid == 0:
		target_uid = GameState.LEADER_UID[g.opponent(attacker.owner)]
	return g.attack_unit(g.active, attacker.uid, target_uid)


## Lets every combat priority pass (stack responses, the pre-combat window).
func _pass_windows(g: GameState) -> void:
	for i in 20:
		if g.phase != "combat":
			return
		g.pass_priority(g.priority)


## Janela B: a declared attack is only answered when it matters and the defender really can answer.
## A fresh game where player 1 (the defender) holds only the given cards and has the given Momentum.
func _reaction_game(defender_cards: Array, defender_momentum: int) -> GameState:
	var g := _new_game()
	_quiet(g)
	g.players[1]["hand"] = []
	g.players[1]["momentum"] = defender_momentum
	for card_id in defender_cards:
		_give(g, 1, card_id)
	return g


func _test_reaction() -> void:
	_tcard("t_hitter", 2, 3, [])
	_tcard("t_sponge", 1, 9, [])
	_tcard("t_glass", 1, 2, [])
	# Instantâneos with a real cost, so "enough Momentum" matters
	_tspell("t_react_heal", "instantaneo", [{ "trigger": "on_play", "action": "buff", "target": "any_unit", "hp": 3 }])
	_tspell("t_react_kill", "instantaneo", [{ "trigger": "on_play", "action": "damage", "target": "any_unit", "amount": 9 }])
	CardDB.data()["cards"]["t_react_heal"]["cost"] = 2
	CardDB.data()["cards"]["t_react_kill"]["cost"] = 2
	var leader_max: int = GameState.new("fogo", "agua", 1).players[1]["leader_hp"]

	# no Instantâneo in hand: the attack lands without anybody being asked
	var g := _reaction_game([], 5)
	var hitter := _put(g, 0, "t_hitter")
	_hit(g, hitter)
	check(not g.combat_system().is_reacting(1) and g.priority == 0, "reagir: sem Instantânea na mão ninguém é perguntado")
	check(g.players[1]["leader_hp"] == leader_max - 2, "reagir: sem Instantânea o dano ao Líder cai na hora")

	# an Instantâneo and Momentum for it, attack on the Leader: the defender is asked and the blows wait
	g = _reaction_game(["t_react_heal"], 5)
	hitter = _put(g, 0, "t_hitter")
	g.players[1]["leader_hp"] = 18
	_hit(g, hitter)
	check(
		g.combat_system().is_reacting(1) and g.players[1]["leader_hp"] == 18,
		"reagir: ataque à face abre a janela mesmo com o Líder bem acima da metade",
	)

	# a second scenario: the window also opens when the hit takes the Leader to exactly 15
	g = _reaction_game(["t_react_heal"], 5)
	hitter = _put(g, 0, "t_hitter")
	var second_hitter := _put(g, 0, "t_hitter")
	g.players[1]["leader_hp"] = 17
	var events := _hit(g, hitter)
	check(_has_event(events, "reaction"), "reagir: o ataque ao Líder emite o evento de reação")
	check(g.combat_system().is_reacting(1) and g.priority == 1 and g.decider() == 1, "reagir: o defensor recebe a prioridade")
	check(g.players[1]["leader_hp"] == 17, "reagir: enquanto o defensor decide, o dano não caiu")
	check(
		not g.combat_system().in_attacks_window(0) and g.attack_unit(0, second_hitter.uid, GameState.LEADER_UID[1]).is_empty(),
		"reagir: o atacante espera, não declara outro ataque",
	)
	check(g.pass_priority(0).is_empty() and g.end_combat(0).is_empty(), "reagir: o atacante também não encerra o combate")

	# passing the prompt lets the attack land and gives the turn owner the next attack back
	g.pass_priority(1)
	check(g.players[1]["leader_hp"] == 15 and not g.combat_system().is_reacting(1), "reagir: passar deixa o ataque acontecer")
	check(
		g.priority == 0 and g.combat_system().in_attacks_window(0) and g.combat_system().pending_attack.is_empty(),
		"reagir: depois de passar o dono do turno volta a atacar",
	)
	_hit(g, second_hitter)
	check(g.combat_system().is_reacting(1), "reagir: o segundo ataque pergunta de novo")

	# not enough Momentum for the Instantâneo (cost 2): not asked
	g = _reaction_game(["t_react_heal"], 1)
	g.players[1]["leader_hp"] = 17
	_hit(g, _put(g, 0, "t_hitter"))
	check(
		not g.combat_system().is_reacting(1) and g.players[1]["leader_hp"] == 15,
		"reagir: sem Momentum para a Instantânea ninguém é perguntado",
	)

	# a challenge that cannot kill anybody (2 dmg vs 9 HP, 1 counter vs 3 HP): asked anyway
	g = _reaction_game(["t_react_heal"], 5)
	hitter = _put(g, 0, "t_hitter")
	var sponge := _put(g, 1, "t_sponge")
	sponge.exhausted = true # only a tapped unit can be challenged
	_hit(g, hitter, sponge.uid)
	check(
		g.combat_system().is_reacting(1) and g.find_unit(sponge.uid).damage == 0,
		"reagir: desafio sem risco de morte também pergunta",
	)

	# the blow could kill the defender's unit: asked
	g = _reaction_game(["t_react_heal"], 5)
	hitter = _put(g, 0, "t_hitter")
	var glass := _put(g, 1, "t_glass")
	glass.exhausted = true
	_hit(g, hitter, glass.uid)
	check(
		g.combat_system().is_reacting(1) and g.find_unit(glass.uid) != null,
		"reagir: o golpe pode matar a unidade do defensor, então pergunta",
	)

	# the counter-blow could kill the attacker: asked too
	g = _reaction_game(["t_react_heal"], 5)
	var fragile_attacker := _put(g, 0, "t_glass")
	var counter_hitter := _put(g, 1, "t_hitter")
	counter_hitter.exhausted = true
	_hit(g, fragile_attacker, counter_hitter.uid)
	check(g.combat_system().is_reacting(1), "reagir: o contragolpe pode matar o atacante, então pergunta")

	# the defender answers by killing the attacker: the attack fizzles and the Leader is untouched
	g = _reaction_game(["t_react_kill"], 5)
	hitter = _put(g, 0, "t_hitter")
	_put(g, 0, "t_sponge") # a second attacker, so combat goes on
	g.players[1]["leader_hp"] = 17
	_hit(g, hitter)
	var kill_uid: int = g.players[1]["hand"][0].uid
	g.play_card(1, kill_uid, hitter.uid)
	_pass_windows_until_attacks(g)
	check(
		g.find_unit(hitter.uid) == null and g.players[1]["leader_hp"] == 17,
		"reagir: a resposta mata o atacante e o ataque não acontece",
	)
	check(
		g.stack.is_empty() and not g.combat_system().is_reacting(1) and g.combat_system().pending_attack.is_empty(),
		"reagir: nada fica pendente depois do ataque cancelado",
	)

	# a cast that resolves without stopping the attack: the defender is asked again, and can still pass
	g = _reaction_game(["t_react_heal", "t_react_heal"], 4)
	hitter = _put(g, 0, "t_hitter")
	sponge = _put(g, 1, "t_sponge")
	g.players[1]["leader_hp"] = 17
	_hit(g, hitter)
	g.play_card(1, g.players[1]["hand"][0].uid, sponge.uid)
	_pass_windows_until_attacks(g)
	check(
		g.combat_system().is_reacting(1) and g.players[1]["leader_hp"] == 17,
		"reagir: resolvida a primeira resposta, o defensor é perguntado de novo",
	)
	g.pass_priority(1)
	check(g.players[1]["leader_hp"] == 15 and not g.combat_system().is_reacting(1), "reagir: passando na segunda vez o ataque cai")

	# the switches: PASSAR TUDO lets it land; auto-pass off or on still asks (the defender has a real play)
	g = _reaction_game(["t_react_heal"], 5)
	g.players[1]["leader_hp"] = 17
	g.pass_rest_of_turn(1)
	_hit(g, _put(g, 0, "t_hitter"))
	check(
		not g.combat_system().is_reacting(1) and g.players[1]["leader_hp"] == 15,
		"reagir: passar tudo deixa o ataque cair sem perguntar",
	)
	for auto in [true, false]:
		g = _reaction_game(["t_react_heal"], 5)
		g.players[1]["leader_hp"] = 17
		g.auto_pass[1] = auto
		_hit(g, _put(g, 0, "t_hitter"))
		check(g.combat_system().is_reacting(1), "reagir: com passe automático %s o defensor com jogada ainda é perguntado" % auto)

	# an AI defender never gets stuck: it either answers or passes, and the attack resolves
	g = _reaction_game(["t_react_heal"], 5)
	_put(g, 1, "t_sponge")
	_hit(g, _put(g, 0, "t_hitter"))
	for step in 6:
		if g.combat_system().is_reacting(1) or g.stack.size() > 0:
			SimpleAI.step(g, g.decider())
	check(not g.combat_system().is_reacting(1) and g.stack.is_empty(), "reagir: a IA defensora responde ou passa, sem travar")
	check(g.players[1]["leader_hp"] == leader_max - 2, "reagir: depois da IA decidir o ataque ao Líder acontece")


## Lets the pass/response priorities settle until the attacker declares again (or combat is over).
## The AI keeps 1 Momentum on its own turn when a ready unit would block well on the enemy turn,
## but only by giving up a cheap play; a dearer play still goes first.
func _test_ai_block_reserve() -> void:
	_tcard("t_reserve_guard", 3, 4, [])
	_tcard("t_reserve_ready_guard", 3, 4, [])
	CardDB.data()["cards"]["t_reserve_ready_guard"]["keywords"] = ["prontidao"]
	_tcard("t_reserve_raider", 2, 2, [])
	_tcard("t_reserve_cheap", 2, 2, [])
	CardDB.data()["cards"]["t_reserve_cheap"]["cost"] = 2
	_tcard("t_reserve_dear", 3, 3, [])
	CardDB.data()["cards"]["t_reserve_dear"]["cost"] = 3
	# player 0 on its main phase with `momentum`, the given guard (or none), one hand card and an enemy 2/2
	var new_scenario := func(momentum: int, guard_id: String, hand_card_id: String) -> Array:
		var scenario := GameState.new("vegetal", "agua", 42)
		scenario.mulligan(0, [])
		scenario.mulligan(1, [])
		_calm_start(scenario)
		scenario.players[0]["hand"].clear()
		scenario.players[0]["incarnation"]["casts"] = 1 # taxed: never cast before the hand
		_fill_reservoir(scenario, 0, momentum)
		if guard_id != "":
			_put(scenario, 0, guard_id)
		_put(scenario, 1, "t_reserve_raider")
		return [scenario, _give(scenario, 0, hand_card_id)]

	var kept: Array = new_scenario.call(2, "t_reserve_guard", "t_reserve_cheap")
	SimpleAI.step(kept[0], 0)
	check(_hand_has(kept[0], 0, kept[1]), "IA/Bloqueio: guarda 1 de Momentum em vez de uma jogada barata quando bloquearia bem")
	var no_guard: Array = new_scenario.call(2, "", "t_reserve_cheap")
	SimpleAI.step(no_guard[0], 0)
	check(not _hand_has(no_guard[0], 0, no_guard[1]), "IA/Bloqueio: sem um bom bloqueador, gasta o Momentum normalmente")
	var with_spare: Array = new_scenario.call(3, "t_reserve_guard", "t_reserve_cheap")
	SimpleAI.step(with_spare[0], 0)
	check(not _hand_has(with_spare[0], 0, with_spare[1]), "IA/Bloqueio: com Momentum de sobra, joga e ainda guarda o do bloqueio")
	var dear: Array = new_scenario.call(3, "t_reserve_guard", "t_reserve_dear")
	SimpleAI.step(dear[0], 0)
	check(not _hand_has(dear[0], 0, dear[1]), "IA/Bloqueio: uma jogada cara vale mais que a reserva")
	var free_block: Array = new_scenario.call(2, "t_reserve_ready_guard", "t_reserve_cheap")
	SimpleAI.step(free_block[0], 0)
	check(not _hand_has(free_block[0], 0, free_block[1]), "IA/Bloqueio: com Prontidão pronta o bloqueio é grátis, sem reserva")


func _test_readiness_block() -> void:
	_tcard("t_ready_hitter", 2, 3, [])
	_tcard("t_ready_guard", 1, 6, [])
	CardDB.data()["cards"]["t_ready_guard"]["keywords"] = ["prontidao"]
	_tcard("t_plain_guard", 1, 6, [])

	# Leader at full Vida: any ready unit can block, but the ready Prontidão unit does it for free
	var g := _reaction_game([], 0)
	var hitter := _put(g, 0, "t_ready_hitter")
	var plain := _put(g, 1, "t_plain_guard")
	var guard := _put(g, 1, "t_ready_guard")
	var full_life: int = g.players[1]["leader_hp"]
	_hit(g, hitter)
	var candidates: Array = g.combat_system().block_candidates(1)
	check(g.combat_system().is_reacting(1), "Bloqueio: o ataque ao Líder cheio abre a janela de bloqueio")
	check(candidates.has(guard.uid) and not candidates.has(plain.uid), "Bloqueio: sem Momentum só a unidade com Prontidão bloqueia o Líder cheio")
	var paying_game := _reaction_game([], 1)
	var paying_hitter := _put(paying_game, 0, "t_ready_hitter")
	var paying_plain := _put(paying_game, 1, "t_plain_guard")
	_hit(paying_game, paying_hitter)
	check(paying_game.combat_system().block_candidates(1).has(paying_plain.uid), "Bloqueio: com Momentum, qualquer unidade pronta bloqueia o Líder cheio")
	var sick_game := _reaction_game([], 1)
	var sick_hitter := _put(sick_game, 0, "t_ready_hitter")
	var sick_guard := _put(sick_game, 1, "t_plain_guard")
	sick_guard.sick = true # just entered (e.g. on the attacker's turn)
	_hit(sick_game, sick_hitter)
	check(sick_game.combat_system().block(1, sick_guard.uid), "Bloqueio: unidade com enjoo de invocação bloqueia")
	check(g.combat_system().cheapest_block_cost(1) == 0, "Prontidão: pronta, o bloqueio custa 0")
	check(g.combat_system().block(1, guard.uid), "Prontidão: bloqueia sem Momentum")
	check(g.blocks_this_turn == 0 and guard.exhausted, "Prontidão: o bloqueio grátis não avança o contador e cansa a unidade")
	_pass_windows_until_attacks(g)
	check(
		g.players[1]["leader_hp"] == full_life and g.find_unit(guard.uid).damage == 2,
		"Prontidão: a unidade leva o golpe no lugar do Líder",
	)

	# already cansada: still a candidate, but pays the normal cost and moves the counter
	g = _reaction_game([], 0)
	hitter = _put(g, 0, "t_ready_hitter")
	guard = _put(g, 1, "t_ready_guard")
	guard.exhausted = true
	_hit(g, hitter)
	check(not g.combat_system().block_candidates(1).has(guard.uid), "Prontidão: cansada e sem Momentum não bloqueia")
	g = _reaction_game([], 1)
	hitter = _put(g, 0, "t_ready_hitter")
	guard = _put(g, 1, "t_ready_guard")
	guard.exhausted = true
	_hit(g, hitter)
	check(g.combat_system().block(1, guard.uid), "Prontidão: cansada, bloqueia pagando o custo")
	check(g.blocks_this_turn == 1 and g.players[1]["momentum"] == 0, "Prontidão: cansada, paga 1 e avança o contador")

	# Congelada never blocks, even with Prontidão
	g = _reaction_game([], 5)
	hitter = _put(g, 0, "t_ready_hitter")
	guard = _put(g, 1, "t_ready_guard")
	guard.frozen = 1
	_hit(g, hitter)
	check(not g.combat_system().block_candidates(1).has(guard.uid), "Prontidão: Congelada não bloqueia")

	# Voo / Furtividade on the attacker: the blocker must be able to challenge it
	_tcard("t_flying_hitter", 2, 3, [])
	CardDB.data()["cards"]["t_flying_hitter"]["keywords"] = ["voo"]
	_tcard("t_stealth_hitter", 2, 3, [])
	CardDB.data()["cards"]["t_stealth_hitter"]["keywords"] = ["furtividade"]
	_tcard("t_ranged_guard", 1, 6, [])
	CardDB.data()["cards"]["t_ranged_guard"]["keywords"] = ["prontidao", "longo_alcance"]
	_tcard("t_watch_guard", 1, 6, [])
	CardDB.data()["cards"]["t_watch_guard"]["keywords"] = ["prontidao", "vigilancia"]
	g = _reaction_game([], 0)
	hitter = _put(g, 0, "t_flying_hitter")
	guard = _put(g, 1, "t_ready_guard")
	var ranged := _put(g, 1, "t_ranged_guard")
	var watcher := _put(g, 1, "t_watch_guard")
	_hit(g, hitter)
	candidates = g.combat_system().block_candidates(1)
	check(
		candidates.has(ranged.uid) and not candidates.has(guard.uid) and not candidates.has(watcher.uid),
		"Bloqueio: atacante com Voo só é bloqueado por Voo/Longo Alcance",
	)
	g = _reaction_game([], 0)
	hitter = _put(g, 0, "t_stealth_hitter")
	guard = _put(g, 1, "t_ready_guard")
	ranged = _put(g, 1, "t_ranged_guard")
	watcher = _put(g, 1, "t_watch_guard")
	_hit(g, hitter)
	candidates = g.combat_system().block_candidates(1)
	check(
		candidates.has(watcher.uid) and not candidates.has(guard.uid) and not candidates.has(ranged.uid),
		"Bloqueio: atacante com Furtividade só é bloqueado por Furtividade/Vigilância",
	)


func _pass_windows_until_attacks(g: GameState) -> void:
	for i in 10:
		if g.phase != "combat" or g.combat_system().in_attacks_window(g.active) or g.combat_system().is_reacting(g.opponent(g.active)):
			return
		g.pass_priority(g.priority)


func _test_provocacao() -> void:
	_tcard("t_taunt", 1, 6, [])
	CardDB.data()["cards"]["t_taunt"]["keywords"] = ["provocacao"]
	_tcard("t_taunt_fly", 1, 6, [])
	CardDB.data()["cards"]["t_taunt_fly"]["keywords"] = ["provocacao", "voo"]
	_tcard("t_other", 1, 6, [])

	# a tapped Provocação forces every attacker that can challenge it
	var g := _new_game()
	_quiet(g)
	var taunt := _put(g, 1, "t_taunt")
	var other := _put(g, 1, "t_other")
	other.exhausted = true
	var attacker := _put(g, 0, "serpente_marinha")
	check(
		g.attack_targets(attacker) == [other.uid, GameState.LEADER_UID[1]],
		"provocação pronta não obriga ninguém (a outra exaurida só é um alvo possível)",
	)
	taunt.exhausted = true
	check(g.attack_targets(attacker) == [taunt.uid], "provocação exaurida: o único alvo é ela")
	check(
		_hit(g, attacker).is_empty() and g.attack_unit(0, attacker.uid, other.uid).is_empty(),
		"não dá para ir no Líder nem em outra unidade",
	)
	check(not g.attack_unit(0, attacker.uid, taunt.uid).is_empty() and taunt.damage == 4, "desafiar a provocação funciona")

	# "se puder": an attacker that can't challenge it (Voo) is free
	g = _new_game()
	var flying_taunt := _put(g, 1, "t_taunt_fly")
	flying_taunt.exhausted = true
	var walker := _put(g, 0, "serpente_marinha")
	var flyer := _put(g, 0, "fenix_menor")
	check(g.attack_targets(walker) == [GameState.LEADER_UID[1]], "quem não pode desafiar a provocação fica livre")
	check(g.attack_targets(flyer) == [flying_taunt.uid], "quem pode é obrigado")

	# an ordinary tapped unit doesn't guard the Leader: only a Provocação closes the face
	g = _new_game()
	_quiet(g)
	var guard := _put(g, 1, "t_other")
	var bruiser := _put(g, 0, "serpente_marinha")
	check(g.attack_targets(bruiser) == [GameState.LEADER_UID[1]], "sem exauridas: o Líder é o alvo")
	guard.exhausted = true
	check(g.attack_targets(bruiser) == [guard.uid, GameState.LEADER_UID[1]], "exaurida sem Provocação não fecha o Líder")
	var leader_hp_before: int = g.players[1]["leader_hp"]
	check(
		not _hit(g, bruiser).is_empty() and g.players[1]["leader_hp"] < leader_hp_before,
		"dá para ir no Líder mesmo com uma exaurida desafiável",
	)
	# one it can't reach (Voo) doesn't close the face
	g = _new_game()
	_put(g, 1, "fenix_menor").exhausted = true
	check(
		g.attack_targets(_put(g, 0, "serpente_marinha")) == [GameState.LEADER_UID[1]],
		"exaurida inalcançável (Voo) não fecha o Líder",
	)

	# Voo / Furtividade only limit who can CHALLENGE a unit; they no longer change whether the face is open
	_tcard("t_sneak", 1, 6, [])
	CardDB.data()["cards"]["t_sneak"]["keywords"] = ["furtividade"]
	var leader_uid: int = GameState.LEADER_UID[1]
	g = _new_game()
	var plain_guard := _put(g, 1, "t_other")
	plain_guard.exhausted = true
	var sneaker := _put(g, 0, "t_sneak")
	check(g.attack_targets(sneaker) == [plain_guard.uid, leader_uid], "Furtividade: desafia a exaurida comum ou vai no Líder")
	var sneaky_guard := _put(g, 1, "t_sneak")
	sneaky_guard.exhausted = true
	check(
		g.attack_targets(sneaker) == [plain_guard.uid, sneaky_guard.uid, leader_uid],
		"Furtividade: pode desafiar a exaurida com Furtividade e o Líder segue aberto",
	)
	var flyer_vs_flyer := _put(g, 0, "fenix_menor")
	check(g.attack_targets(flyer_vs_flyer) == [plain_guard.uid, leader_uid], "Voo: desafia a exaurida comum ou vai no Líder")
	var flying_guard := _put(g, 1, "fenix_menor")
	flying_guard.exhausted = true
	check(
		g.attack_targets(flyer_vs_flyer) == [plain_guard.uid, flying_guard.uid, leader_uid],
		"Voo: pode desafiar a exaurida voadora e o Líder segue aberto",
	)
	check(not g.attack_targets(sneaker).has(flying_guard.uid), "Furtividade sem Voo não alcança a exaurida voadora")
	# a Provocação still holds back any attacker that can challenge it
	g = _new_game()
	var tapped_taunt := _put(g, 1, "t_taunt")
	tapped_taunt.exhausted = true
	check(g.attack_targets(_put(g, 0, "t_sneak")) == [tapped_taunt.uid], "Furtividade: Provocação exaurida ainda obriga a desafiar")
	g = _new_game()
	var tapped_taunt_vs_flyer := _put(g, 1, "t_taunt")
	tapped_taunt_vs_flyer.exhausted = true
	check(
		g.attack_targets(_put(g, 0, "fenix_menor")) == [tapped_taunt_vs_flyer.uid],
		"Voo: Provocação exaurida ainda obriga a desafiar",
	)

	# two Provocações: the attacker chooses
	g = _new_game()
	var first_taunt := _put(g, 1, "t_taunt")
	var second_taunt := _put(g, 1, "t_taunt")
	first_taunt.exhausted = true
	second_taunt.exhausted = true
	var targets := g.attack_targets(_put(g, 0, "serpente_marinha"))
	targets.sort()
	check(targets == [first_taunt.uid, second_taunt.uid], "várias provocações: escolhe qualquer uma")

	# played from hand: its controller chooses whether it enters tapped
	for tapped in [true, false]:
		g = _new_game()
		_quiet(g)
		g.players[0]["momentum"] = 1
		var hand_uid := _give(g, 0, "t_taunt")
		g.play_card(0, hand_uid)
		check(g.phase == "enter_tapped" and g.decider() == 0, "provocação da mão: pergunta se entra exaurida")
		check(g.end_turn(0).is_empty(), "nada acontece antes de escolher")
		g.choose_enter_tapped(0, tapped)
		check(g.phase == "main" and g.find_unit(hand_uid).exhausted == tapped, "entrou %s" % ("exaurida" if tapped else "pronta"))

	# entering from an effect asks too
	g = _new_game()
	_quiet(g)
	var uid := g._uid()
	g._summon(0, Card.new(uid, "t_taunt", 0), false, 0)
	g.stack_system().settle()
	check(g.phase == "enter_tapped", "provocação que entra por efeito também pergunta")
	g.choose_enter_tapped(0, true)
	check(g.find_unit(uid).exhausted and g.phase == "main", "entrou exaurida por efeito")


func _test_persistent_damage() -> void:
	_tcard("t_pd", 1, 5, [])
	# damage stays marked between turns
	var g := _new_game()
	_quiet(g)
	var unit := _put(g, 0, "t_pd")
	g.deal_damage(unit.uid, 3, null)
	g.end_turn(0)
	check(unit.damage == 3, "o dano fica marcado entre os turnos")

	# temporary Vida soaks the damage first, and leaves without killing
	g = _new_game()
	_quiet(g)
	var soaker := _put(g, 0, "t_pd")
	g._apply_effect(0, { "action": "buff", "target": "self", "hp": 3, "temp": true }, soaker.uid)
	g.deal_damage(soaker.uid, 2, null)
	var bigger := _put(g, 0, "t_pd")
	g._apply_effect(0, { "action": "buff", "target": "self", "hp": 3, "temp": true }, bigger.uid)
	g.deal_damage(bigger.uid, 7, null)
	g.check_state()
	check(not g.find_unit(bigger.uid) == null, "com Vida temporária, 7 de dano não mata uma 1/5+3")
	g.end_turn(0)
	check(soaker.damage == 0, "vida temporária absorveu o dano todo")
	check(not g.find_unit(bigger.uid) == null and bigger.damage == 4, "o buff acaba e só sobra o dano além dele (%d)" % bigger.damage)

	# Regeneração: all damage healed at the start of every turn
	g = _new_game()
	_quiet(g)
	var coral := _put(g, 1, "sentinela_coral")
	check(g.has_kw(coral, "regeneracao"), "sentinela de coral tem regeneração")
	g.deal_damage(coral.uid, 2, null)
	check(coral.damage == 2, "regeneração não cura no meio do turno")
	g.end_turn(0)
	check(coral.damage == 0, "regeneração cura no início do próximo turno (até o do oponente)")


## Puts an artifact straight onto the player's relic row (no summon effects).
func _put_relic(g: GameState, p: int, card_id: String) -> Card:
	var relic := Card.new(g._uid(), card_id, p, "relics")
	g.players[p]["relics"].append(relic)
	return relic


func _give(g: GameState, p: int, card_id: String) -> int:
	var uid := g._uid()
	g.players[p]["hand"].append(Card.new(uid, card_id, p, "hand"))
	return uid


func _tspell(id: String, speed: String, effects: Array) -> void:
	CardDB.data()["cards"][id] = {
		"name": id,
		"type": "spell",
		"rarity": "common",
		"essence": "neutra",
		"cost": 0,
		"speed": speed,
		"art": "",
		"effects": effects,
		"text": "",
		"flavor": "",
	}


func _has_event(events: Array, type: String) -> bool:
	for e in events:
		if e["type"] == type:
			return true
	return false


func _test_battery() -> void:
	var g := _new_game()
	var p := g.active
	g.players[p]["momentum"] = 5
	g.end_turn(p)
	g.end_turn(g.active)
	check(g.active == p and g.players[p]["battery"] == GameState.BATTERY_CAP, "Bateria guarda o Momentum não gasto, até 2")
	g.players[p]["momentum"] = 0
	var unit := _give(g, p, "guerreiro_igneo")
	check(not g.can_play(p, unit), "Bateria não paga unidades")
	g.players[p]["momentum"] = 1
	var hp: int = g.players[1 - p]["leader_hp"]
	var bola := _give(g, p, "bola_de_fogo")
	check(g.can_play(p, bola), "Bateria + Momentum pagam feitiço")
	g.play_card(p, bola, GameState.LEADER_UID[1 - p])
	if not g.stack.is_empty(): # Naelthos' ability is instant, so its owner may answer
		g.pass_priority(g.priority)
	_pass_windows(g)
	# the Bateria (2) is spent before the Momentum, whatever the spell costs now
	var momentum_left := 1 - maxi(0, CardDB.card("bola_de_fogo")["cost"] - GameState.BATTERY_CAP)
	check(g.players[p]["battery"] == 0 and g.players[p]["momentum"] == momentum_left, "feitiço gasta a Bateria primeiro")
	check(g.players[1 - p]["leader_hp"] < hp, "feitiço pago com a Bateria resolve")
	var g2 := _new_game()
	var q := g2.active
	g2.players[q]["leader_id"] = "ronan"
	g2.players[q]["momentum"] = 0
	g2.players[q]["battery"] = 2
	check(g2.can_use_ability(q), "Bateria paga habilidade do líder")
	g2.use_ability(q, GameState.LEADER_UID[1 - q])
	check(g2.players[q]["battery"] == 0, "habilidade gasta a Bateria")


## "fight" (Arena Tectônica): ally and enemy hit each other at the same time, outside combat.
func _test_fight() -> void:
	_tcard("t_fighter", 4, 6, [])
	_tcard("t_target", 2, 3, [])
	_tcard("t_lifesteal_fighter", 4, 6, [])
	CardDB.card("t_lifesteal_fighter")["keywords"] = ["roubo_de_vida"]
	var g := _new_game()
	g.players[0]["momentum"] = 9
	var ally := _put(g, 0, "t_fighter")
	var foe := _put(g, 1, "t_target")
	g.play_card(0, _give(g, 0, "arena_tectonica"), ally.uid, foe.uid)
	g.pass_priority(1)
	check(g.find_unit(foe.uid) == null, "luta: o inimigo toma o Ataque do aliado e morre")
	check(ally.damage == 2, "luta: o aliado toma o Ataque do inimigo ao mesmo tempo (%d)" % ally.damage)

	# Roubo de Vida counts the damage the unit deals in a fight, even though it is not combat.
	g = _new_game()
	g.players[0]["momentum"] = 9
	g.players[0]["leader_max"] = 100
	g.players[0]["leader_hp"] = 50
	var leeching_ally := _put(g, 0, "t_lifesteal_fighter")
	var lifesteal_foe := _put(g, 1, "t_target")
	g.play_card(0, _give(g, 0, "arena_tectonica"), leeching_ally.uid, lifesteal_foe.uid)
	g.pass_priority(1)
	check(g.players[0]["leader_hp"] == 54, "luta: Roubo de Vida cura o Líder pelo dano realmente causado")

	# Armadura reduces fight damage like any other damage
	g = _new_game()
	g.players[0]["momentum"] = 9
	var wall := _put(g, 0, "bastionario_de_basalto") # 1/5, Armadura adjacente só para vizinhos
	var big := _put(g, 1, "t_fighter")
	wall.armor += 3
	g.play_card(0, _give(g, 0, "arena_tectonica"), wall.uid, big.uid)
	g.pass_priority(1)
	check(wall.damage == 1 and big.damage == 1, "luta: Armadura reduz o dano (parede %d, inimigo %d)" % [wall.damage, big.damage])

	# Escudo Mágico on the enemy cancels the whole fight
	g = _new_game()
	g.players[0]["momentum"] = 9
	ally = _put(g, 0, "t_fighter")
	foe = _put(g, 1, "t_target")
	foe.magic_shield = true
	g.play_card(0, _give(g, 0, "arena_tectonica"), ally.uid, foe.uid)
	g.pass_priority(1)
	check(not foe.magic_shield and foe.damage == 0 and ally.damage == 0, "luta: Escudo Mágico cancela a luta inteira")

	# The AI only picks a fight its unit wins and survives
	g = _new_game()
	_put(g, 0, "t_target")
	_put(g, 1, "t_fighter")
	check(SimpleAI._pick_fight(g, 0).is_empty(), "IA não escolhe luta que perde")
	g = _new_game()
	_put(g, 0, "t_fighter")
	_put(g, 1, "t_target")
	check(SimpleAI._pick_fight(g, 0).size() == 2, "IA escolhe luta que ganha")


## Muralha Cara-de-Pedra: only answers a spell that targets one of the caster's opponent's units or Leader.
func _test_conditional_counter() -> void:
	_tspell("t_aoe", "lento", [{ "trigger": "on_play", "action": "damage", "target": "all_enemy_units", "amount": 1 }])
	var g := _new_game()
	g.players[0]["momentum"] = 9
	g.players[1]["momentum"] = 9
	var wall_card := CardDB.card("muralha_cara_de_pedra")
	g.play_card(0, _give(g, 0, "t_aoe"), 0)
	check(g.card_targets(1, wall_card).is_empty(), "Muralha não anula efeito em área")
	g = _new_game()
	g.players[0]["momentum"] = 9
	g.players[1]["momentum"] = 9
	g.play_card(0, _give(g, 0, "bola_de_fogo"), GameState.LEADER_UID[1])
	check(g.card_targets(1, wall_card).size() == 1, "Muralha anula feitiço que mira o Líder aliado")
	g = _new_game()
	g.players[0]["momentum"] = 9
	g.players[1]["momentum"] = 9
	var mine := _put(g, 1, "kai")
	g.play_card(0, _give(g, 0, "bola_de_fogo"), mine.uid)
	check(g.card_targets(1, wall_card).size() == 1, "Muralha anula feitiço que mira unidade aliada")
	g.play_card(1, _give(g, 1, "muralha_cara_de_pedra"), g.stack[0]["sid"])
	g.pass_priority(0)
	check(g.stack.is_empty() and mine.damage == 0, "Muralha anula o feitiço")


func _test_counter() -> void:
	# Negação de Neraqa: cost-3 spell is in base reach (no extra)
	var g := _new_game()
	g.players[0]["momentum"] = 6
	g.players[1]["momentum"] = 3
	var hp: int = g.players[1]["leader_hp"]
	var neg := _give(g, 1, "negacao_de_neraqa")
	g.play_card(0, _give(g, 0, "bola_de_fogo"), GameState.LEADER_UID[1])
	check(g.can_play(1, neg), "counter can answer a spell on the stack")
	var sid: int = g.stack[0]["sid"]
	g.play_card(1, neg, sid)
	check(g.players[1]["momentum"] == 0, "base counter costs 3")
	check(g.card_targets(0, CardDB.card("negacao_de_neraqa")).size() == 1, "only enemy items are counter targets")
	var ev := g.pass_priority(0)
	check(_has_event(ev, "countered") and g.stack.is_empty(), "counter removes the spell")
	check(g.players[1]["leader_hp"] == hp, "countered spell does nothing")
	var gy: Array = []
	for c in g.players[0]["graveyard"]:
		gy.append(c.card_id)
	check(gy.has("bola_de_fogo"), "countered card goes to the graveyard")

	# cost-5 spell needs the +2 kicker
	_tspell("t_big", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_leader", "amount": 3 }])
	CardDB.data()["cards"]["t_big"]["cost"] = 5
	g = _new_game()
	g.players[0]["momentum"] = 5
	g.players[1]["momentum"] = 4
	neg = _give(g, 1, "negacao_de_neraqa")
	_give(g, 1, "labareda") # keeps priority open (an instant is castable)
	_put(g, 1, "tritao_lanceiro")
	g.play_card(0, _give(g, 0, "t_big"), 0)
	check(g.stack.size() == 1 and not g.can_play(1, neg), "cost 5 out of reach without 5 Momentum")
	g.players[1]["momentum"] = 5
	check(g.can_play(1, neg), "kicker reach with 5 Momentum")
	g.play_card(1, neg, g.stack[0]["sid"])
	check(g.players[1]["momentum"] == 0, "kicker charges +2")
	g.pass_priority(0)
	check(g.stack.is_empty() and g.players[1]["leader_hp"] == hp, "kicked counter stops the big spell")


## Whoever holds priority passes until the stack is empty (bounded, so a bug cannot hang the suite).
func _resolve_whole_stack(g: GameState) -> void:
	for pass_number in 20:
		if g.stack.is_empty():
			return
		g.pass_priority(g.decider())


## A spell of the given cost that hurts the enemy Leader for 1 (the cost is what the reactions look at).
func _tcost_spell(id: String, cost: int) -> void:
	_tspell(id, "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_leader", "amount": 1 }])
	CardDB.data()["cards"][id]["cost"] = cost


## A game where both players have plenty of Momentum, for the reaction tests.
func _rich_game() -> GameState:
	var g := _new_game()
	g.players[0]["momentum"] = 9
	g.players[1]["momentum"] = 9
	return g


## The seven Instantâneas of the domains (Represália, Contracorrente, Atraso, Quarentena, Esporos, Tremor, Oferenda).
func _test_domain_instants() -> void:
	for cost in [2, 3, 4, 5, 7]:
		_tcost_spell("t_cost%d" % cost, cost)
	_tcard("t_plant", 1, 1, [])
	CardDB.data()["cards"]["t_plant"]["tribe"] = ["planta"]
	_tcard("t_plain", 2, 2, [])
	_tcard("t_ability_unit", 1, 3, [])
	CardDB.data()["cards"]["t_ability_unit"]["activated"] = {
		"cost": 0,
		"speed": "rapido",
		"effects": [{ "action": "damage", "target": "enemy_leader", "amount": 1 }],
	}
	_tspell("t_area", "lento", [{ "trigger": "on_play", "action": "damage", "target": "all_enemy_units", "amount": 1 }])

	# Represália Ardente: the Leader of whoever played the item takes its cost (max 5) and the play still resolves
	var g := _rich_game()
	var caster_hp: int = g.players[0]["leader_hp"]
	var victim_hp: int = g.players[1]["leader_hp"]
	g.play_card(0, _give(g, 0, "t_cost3"), 0)
	var represalia := _give(g, 1, "represalia_ardente")
	check(g.can_play(1, represalia), "Represália: pode responder a um feitiço inimigo")
	g.play_card(1, represalia, g.stack[0]["sid"])
	_resolve_whole_stack(g)
	check(
		g.players[0]["leader_hp"] == caster_hp - 3,
		"Represália: o Líder de quem jogou sofre dano igual ao custo (%d)" % g.players[0]["leader_hp"],
	)
	check(g.players[1]["leader_hp"] == victim_hp - 1, "Represália: o feitiço punido resolve normalmente")
	g = _rich_game()
	caster_hp = g.players[0]["leader_hp"]
	g.play_card(0, _give(g, 0, "t_cost7"), 0)
	g.play_card(1, _give(g, 1, "represalia_ardente"), g.stack[0]["sid"])
	_resolve_whole_stack(g)
	check(g.players[0]["leader_hp"] == caster_hp - 5, "Represália: o dano para em 5")

	# Contracorrente: only an activated ability; the owner draws 1
	g = _rich_game()
	var contracorrente := CardDB.card("contracorrente")
	g.play_card(0, _give(g, 0, "t_cost3"), 0)
	check(g.card_targets(1, contracorrente).is_empty(), "Contracorrente: não alcança um feitiço")
	_resolve_whole_stack(g)
	var ability_unit := _put(g, 0, "t_ability_unit")
	g.activate(0, ability_unit.uid)
	var hand_before: int = g.players[0]["hand"].size()
	var victim_hp_before: int = g.players[1]["leader_hp"]
	check(g.card_targets(1, contracorrente).size() == 1, "Contracorrente: alcança uma habilidade ativada")
	g.play_card(1, _give(g, 1, "contracorrente"), g.stack[0]["sid"])
	_resolve_whole_stack(g)
	check(g.players[1]["leader_hp"] == victim_hp_before, "Contracorrente: a habilidade foi anulada")
	check(g.players[0]["hand"].size() == hand_before + 1, "Contracorrente: o dono da habilidade compra 1 carta")

	# Atraso de Voo: cost 2 or less; the owner gains 1 Momentum
	var atraso := CardDB.card("atraso_de_voo")
	g = _rich_game()
	g.play_card(0, _give(g, 0, "t_cost3"), 0)
	check(g.card_targets(1, atraso).is_empty(), "Atraso de Voo: não alcança custo 3")
	g = _rich_game()
	g.play_card(0, _give(g, 0, "t_cost2"), 0)
	var momentum_after_cast: int = g.players[0]["momentum"]
	check(g.card_targets(1, atraso).size() == 1, "Atraso de Voo: alcança custo 2")
	g.play_card(1, _give(g, 1, "atraso_de_voo"), g.stack[0]["sid"])
	_resolve_whole_stack(g)
	check(g.players[0]["momentum"] == momentum_after_cast + 1, "Atraso de Voo: o dono ganha 1 de Momentum")

	# Quarentena Sagrada: only area effects
	var quarentena := CardDB.card("quarentena_sagrada")
	g = _rich_game()
	g.play_card(0, _give(g, 0, "bola_de_fogo"), GameState.LEADER_UID[1])
	check(g.card_targets(1, quarentena).is_empty(), "Quarentena: não alcança um feitiço de alvo único")
	g = _rich_game()
	var exposed := _put(g, 1, "t_plain")
	g.play_card(0, _give(g, 0, "t_area"), 0)
	check(g.card_targets(1, quarentena).size() == 1, "Quarentena: alcança um efeito em área")
	g.play_card(1, _give(g, 1, "quarentena_sagrada"), g.stack[0]["sid"])
	_resolve_whole_stack(g)
	check(exposed.damage == 0, "Quarentena: o efeito em área foi anulado")

	# Esporos de Emergência: sacrifices a plant or token, cost 3 or less
	g = _rich_game()
	var plain_ally := _put(g, 1, "t_plain")
	g.play_card(0, _give(g, 0, "t_cost3"), 0)
	var esporos := _give(g, 1, "esporos_de_emergencia")
	check(not g.can_play(1, esporos), "Esporos: sem planta nem ficha aliada não dá para jogar")
	var plant := _put(g, 1, "t_plant")
	check(g.can_play(1, esporos), "Esporos: com uma planta aliada dá para jogar")
	check(g.play_card(1, esporos, g.stack[0]["sid"], plain_ally.uid).is_empty(), "Esporos: uma unidade comum não paga o custo")
	g.play_card(1, esporos, g.stack[0]["sid"], plant.uid)
	check(g.find_unit(plant.uid) == null, "Esporos: a planta é sacrificada ao jogar")
	_resolve_whole_stack(g)
	check(g.players[1]["leader_hp"] == g.players[1]["leader_max"], "Esporos: o feitiço de custo 3 foi anulado")
	g = _rich_game()
	_put(g, 1, "t_plant")
	g.play_card(0, _give(g, 0, "t_cost4"), 0)
	check(g.card_targets(1, CardDB.card("esporos_de_emergencia")).is_empty(), "Esporos: não alcança custo 4")

	# Tremor de Contenção: an ally with Armadura loses 1 of it to play the card; cost 4 or less
	g = _rich_game()
	var armored := _put(g, 1, "t_plain")
	g.play_card(0, _give(g, 0, "t_cost4"), 0)
	var tremor := _give(g, 1, "tremor_de_contencao")
	check(not g.can_play(1, tremor), "Tremor: sem aliado com Armadura não dá para jogar")
	armored.armor = 2
	check(g.can_play(1, tremor), "Tremor: com um aliado com Armadura dá para jogar")
	g.play_card(1, tremor, g.stack[0]["sid"], armored.uid)
	check(armored.armor == 1, "Tremor: a unidade perde 1 de Armadura ao jogar (%d)" % armored.armor)
	_resolve_whole_stack(g)
	check(g.players[1]["leader_hp"] == g.players[1]["leader_max"], "Tremor: o feitiço de custo 4 foi anulado")
	g = _rich_game()
	_put(g, 1, "t_plain").armor = 1
	g.play_card(0, _give(g, 0, "t_cost5"), 0)
	check(g.card_targets(1, CardDB.card("tremor_de_contencao")).is_empty(), "Tremor: não alcança custo 5")

	# Oferenda ao Vazio: sacrifices any ally, cost 5 or less, and the price is paid as soon as it is cast
	g = _rich_game()
	var offering := _put(g, 1, "t_plain")
	g.play_card(0, _give(g, 0, "t_cost5"), 0)
	var oferenda := _give(g, 1, "oferenda_ao_vazio")
	check(g.can_play(1, oferenda), "Oferenda: alcança custo 5")
	g.play_card(1, oferenda, g.stack[0]["sid"], offering.uid)
	check(g.find_unit(offering.uid) == null, "Oferenda: a unidade é sacrificada assim que a carta é jogada")
	_resolve_whole_stack(g)
	check(g.players[1]["leader_hp"] == g.players[1]["leader_max"], "Oferenda: o feitiço de custo 5 foi anulado")
	g = _rich_game()
	g.play_card(0, _give(g, 0, "t_cost3"), 0)
	check(not g.can_play(1, _give(g, 1, "oferenda_ao_vazio")), "Oferenda: sem aliado para sacrificar não dá para jogar")


## Magic-style combat entry: attacking needs the explicit "IR PARA O COMBATE" step first.
func _test_combat_step() -> void:
	_tcard("t_cs", 1, 1, [])
	_tspell("t_cs_slow", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])
	_tspell("t_cs_fast", "rapido", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])
	var g := _new_game()
	_quiet(g)
	var attacker := _put(g, 0, "t_cs")
	_put(g, 0, "t_cs") # a second attacker, so the combat doesn't end after one attack
	_put(g, 1, "t_cs") # a target, so the spells are castable when allowed
	var slow := _give(g, 0, "t_cs_slow")
	var fast_mine := _give(g, 0, "t_cs_fast")
	var fast_theirs := _give(g, 1, "t_cs_fast")
	g.players[0]["momentum"] = 3
	g.players[1]["momentum"] = 3
	var face: int = GameState.LEADER_UID[1]
	check(g.attack_unit(0, attacker.uid, face).is_empty(), "sem atacar antes de ir para o combate")
	check(g.can_go_to_combat(0), "IR PARA O COMBATE aparece com um atacante pronto")
	g.go_to_combat(0)
	check(g.phase == "combat" and g.window == "pre_combat" and g.priority == 0, "o combate abre a preparação, atacante primeiro")
	check(g.can_play(0, fast_mine) and not g.can_play(0, slow), "preparação: só Rápido/Instantâneo")
	check(g.attack_unit(0, attacker.uid, face).is_empty() and g.end_turn(0).is_empty(), "sem ataques nem fim de turno na preparação")
	g.pass_priority(0)
	check(g.window == "pre_combat" and g.priority == 1 and g.can_play(1, fast_theirs), "o defensor também joga na preparação")
	g.pass_priority(1)
	check(g.window == "attacks" and g.priority == 0, "os dois passaram: começam os ataques")
	check(not g.can_play(0, fast_mine) and not g.can_play(1, fast_theirs), "ninguém joga cartas durante os ataques")
	check(not g.attack_unit(0, attacker.uid, face).is_empty() and g.window == "attacks", "um ataque por vez; o combate continua")
	g.pass_priority(1) # the defender holds a unit and Momentum, so the attack opens a reaction prompt
	check(g.attack_unit(0, attacker.uid, face).is_empty(), "quem já atacou (exaurido) não ataca de novo")
	g.end_combat(0)
	check(
		g.phase == "main" and g.players[0]["attacked"] and not g.can_go_to_combat(0),
		"ENCERRAR COMBATE: segunda fase principal, sem outro combate",
	)
	check(g.can_play(0, slow), "lento volta na segunda fase principal")
	g.end_turn(0)
	check(g.phase == "main" and g.window == "", "o combate nunca passa para o próximo turno")

	# skipping combat from the Main Phase
	g = _new_game()
	_quiet(g)
	_put(g, 0, "t_cs")
	g.skip_combat(0)
	check(g.players[0]["attacked"] and not g.can_go_to_combat(0), "pular o combate gasta o ataque do turno")

	g = _new_game()
	_quiet(g)
	check(not g.can_go_to_combat(0) and g.go_to_combat(0).is_empty(), "sem atacante pronto: sem combate")


## Súbito (N): a unit summoned at Rápido speed by paying N; the summon goes on the stack and can be countered.
func _test_subito() -> void:
	_tcard("t_sub_trigger", 1, 1, [])
	_tcard("t_sub", 2, 2, [])
	CardDB.data()["cards"]["t_sub"]["subito"] = 3

	# in the opponent's summon window: pays 3, goes on the stack, enters when it resolves
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 1
	g.players[1]["momentum"] = 3
	var sub := _give(g, 1, "t_sub")
	check(not g.can_play(1, sub), "Súbito: not playable while the opponent holds the turn and no window is open")
	g.play_card(0, _give(g, 0, "t_sub_trigger"), 0)
	check(g.can_play(1, sub) and g.subito_cost(1, CardDB.card("t_sub")) == 3, "Súbito: playable in the window for its Súbito cost")
	g.set_auto_pass(0, false)
	g.play_card(1, sub)
	check(
		g.stack.size() == 1 and g.stack[0]["kind"] == "subito" and g.players[1]["momentum"] == 0,
		"Súbito: paid and put on the stack",
	)
	check(g.find_unit(sub) == null, "Súbito: the unit is not on the board before it resolves")
	g.pass_priority(0)
	check(g.stack.is_empty() and g.find_unit(sub) != null and g.find_unit(sub).owner == 1, "Súbito: the unit enters when it resolves")

	# the Bateria pays for Súbito too (drained first, like any ability)
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 1
	g.players[1]["momentum"] = 1
	g.players[1]["battery"] = 2
	sub = _give(g, 1, "t_sub")
	g.play_card(0, _give(g, 0, "t_sub_trigger"), 0)
	check(g.can_play(1, sub), "Súbito: 1 Momentum + 2 Bateria are enough for Súbito (3)")
	g.play_card(1, sub)
	check(
		g.players[1]["battery"] == 0 and g.players[1]["momentum"] == 0 and g.find_unit(sub) != null,
		"Súbito: the Bateria is spent first",
	)

	# a counter answers it: the card goes to the graveyard
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 4
	g.players[1]["momentum"] = 3
	sub = _give(g, 1, "t_sub")
	var neg := _give(g, 0, "negacao_de_neraqa")
	g.play_card(0, _give(g, 0, "t_sub_trigger"), 0)
	g.play_card(1, sub)
	check(g.can_play(0, neg), "Súbito: the summon can be countered")
	g.play_card(0, neg, int(g.stack[0]["sid"]))
	g.pass_priority(1)
	var graveyard_ids: Array = []
	for c in g.players[1]["graveyard"]:
		graveyard_ids.append(c.card_id)
	check(g.find_unit(sub) == null and graveyard_ids.has("t_sub"), "Súbito: countered, the card goes to the graveyard")

	# in your own idle Main Phase it is played normally, at its normal cost, without the stack
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 1
	sub = _give(g, 0, "t_sub")
	check(not g.is_subito_play(0, CardDB.card("t_sub")) and g.can_play(0, sub), "Súbito: normal play in your own Main Phase")
	g.play_card(0, sub)
	check(g.find_unit(sub) != null and g.players[0]["momentum"] == 0, "Súbito: normal play costs the normal cost")


func _test_summon_window() -> void:
	_tcard("t_sw", 1, 1, [])
	_tspell("t_sw_fast", "rapido", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])
	_tspell("t_sw_slow", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])

	# opponent with a Rápido gets a window after a unit is played from hand
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 3
	g.players[1]["momentum"] = 3
	var fast := _give(g, 1, "t_sw_fast")
	var u := _give(g, 0, "t_sw")
	g.play_card(0, u, 0)
	check(g.summon_window and g.priority == 1 and g.decider() == 1, "summon opens a response window for the opponent")
	check(not g.can_play(0, _give(g, 0, "t_sw")), "active player cannot act during the window")
	check(g.end_turn(0).is_empty() and g.go_to_combat(0).is_empty(), "no sorcery-speed actions during the window")
	check(g.can_play(1, fast), "opponent can cast Rápido in the window")
	g.pass_priority(1)
	check(not g.summon_window and g.priority == 0 and g.phase == "main", "pass closes the window, turn goes on")

	# casting in the window stacks the spell and gives priority back
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 3
	g.players[1]["momentum"] = 3
	g.set_auto_pass(0, false) # otherwise the stack resolves at once: player 0 has nothing to answer with
	fast = _give(g, 1, "t_sw_fast")
	var mine := _put(g, 0, "t_sw")
	g.play_card(0, _give(g, 0, "t_sw"), 0)
	g.play_card(1, fast, mine.uid)
	check(not g.summon_window and g.stack.size() == 1 and g.priority == 0, "spell cast in the window stacks, priority returns")
	g.pass_priority(0)
	check(g.stack.is_empty() and g.priority == 0 and g.phase == "main", "stack resolves back to the main phase")

	# a Lento spell is not castable in the window
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 3
	g.players[1]["momentum"] = 3
	g.players[1]["hand"].clear() # the opening hand of the Água deck must not hold a castable Rápido
	var slow := _give(g, 1, "t_sw_slow")
	_put(g, 0, "t_sw")
	g.play_card(0, _give(g, 0, "t_sw"), 0)
	check(not g.summon_window and not g.can_play(1, slow) and g.priority == 0, "nothing to cast: window auto-passes")

	# auto-pass off: the window stays open even with no legal play
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 3
	g.set_auto_pass(1, false)
	g.play_card(0, _give(g, 0, "t_sw"), 0)
	check(g.summon_window and g.priority == 1, "auto-pass off keeps the window open")
	g.pass_priority(1)
	check(not g.summon_window and g.priority == 0, "manual pass closes it")
	g.play_card(0, _give(g, 0, "t_sw"), 0)
	g.set_auto_pass(1, true)
	check(not g.summon_window and g.priority == 0, "turning auto-pass on passes an unusable window")

	# "Passar tudo": the opponent has a usable Rápido, yet every window is passed until the turn ends
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 6
	g.players[1]["momentum"] = 3
	var fast_in_hand := _give(g, 1, "t_sw_fast")
	g.play_card(0, _give(g, 0, "t_sw"), 0)
	check(g.summon_window and g.priority == 1 and g.can_play(1, fast_in_hand), "com jogada válida a janela fica aberta")
	check(g.pass_rest_of_turn(0).is_empty(), "o jogador da vez não pode usar o passar tudo")
	g.pass_rest_of_turn(1)
	check(not g.summon_window and g.priority == 0 and g.skip_rest_of_turn[1], "passar tudo fecha a janela atual")
	g.play_card(0, _give(g, 0, "t_sw"), 0)
	check(
		not g.summon_window and g.priority == 0 and g.players[0]["board"].size() == 2,
		"passar tudo: a próxima janela é pulada mesmo com o Rápido na mão",
	)
	g.end_turn(0)
	check(not g.skip_rest_of_turn[1] and not g.skip_rest_of_turn[0], "passar tudo vale só até o fim do turno")

	# the switch can be armed with no priority at all, and only affects windows opened afterwards
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 6
	g.players[1]["momentum"] = 3
	_give(g, 1, "t_sw_fast")
	check(
		g.priority == 0 and not g.pass_rest_of_turn(1).is_empty() and g.skip_rest_of_turn[1],
		"passar tudo pode ser armado sem prioridade",
	)
	check(g.pass_rest_of_turn(1).is_empty(), "armar de novo não faz nada")
	g.play_card(0, _give(g, 0, "t_sw"), 0)
	check(
		not g.summon_window and g.priority == 0 and g.players[0]["board"].size() == 1,
		"armado antes: a jogada seguinte do oponente é passada",
	)

	# turning it off only clears the flag: the next window is asked again
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 6
	g.players[1]["momentum"] = 3
	_give(g, 1, "t_sw_fast")
	check(g.cancel_pass_rest_of_turn(1).is_empty(), "desligar sem estar ligado não faz nada")
	g.pass_rest_of_turn(1)
	var off_events := g.cancel_pass_rest_of_turn(1)
	check(
		not g.skip_rest_of_turn[1]
		and off_events.any(
			func(e):
				return e["type"] == "pass_all_off",
		),
		"desligar limpa a flag",
	)
	g.play_card(0, _give(g, 0, "t_sw"), 0)
	check(g.summon_window and g.priority == 1, "desligado: a janela volta a ser perguntada")

	# safety exception: a stack item that would kill the Leader is still asked, a harmless one is passed
	for lethal in [true, false]:
		g = _new_game()
		_quiet(g)
		_tspell("t_pa_finisher", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_leader", "amount": 5 }])
		_tspell("t_pa_answer", "instantaneo", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])
		g.players[0]["momentum"] = 6
		g.players[1]["momentum"] = 3
		g.players[1]["leader_hp"] = 5 if lethal else 6
		_give(g, 1, "t_pa_answer") # only an Instantâneo can answer a spell on the stack
		_put(g, 0, "t_sw") # a target, so the answer is playable and the window would stay open
		g.pass_rest_of_turn(1)
		g.play_card(0, _give(g, 0, "t_pa_finisher"), 0)
		if lethal:
			check(
				g.priority == 1 and not g.stack.is_empty() and g.players[1]["leader_hp"] == 5,
				"passar tudo: jogada letal ainda pergunta ao dono do Líder",
			)
			g.pass_priority(1)
			check(g.players[1]["leader_hp"] <= 0, "passar manualmente deixa a jogada letal resolver")
		else:
			check(g.stack.is_empty() and g.players[1]["leader_hp"] == 1, "passar tudo: jogada não letal é passada sozinha")

	# the flag travels in the snapshot and RemoteState mirrors it
	g = _new_game()
	_quiet(g)
	g.pass_rest_of_turn(1)
	var mirror := RemoteState.new()
	mirror.apply_snapshot(StateView.snapshot(g, 1))
	check(mirror.skip_rest_of_turn == [false, true], "RemoteState espelha o passar tudo do servidor")

	# the pre-combat window: with nothing to play it auto-passes; auto-pass off keeps it open
	for auto in [true, false]:
		g = _new_game()
		_quiet(g)
		_put(g, 0, "t_sw")
		g.set_auto_pass(0, auto)
		g.set_auto_pass(1, auto)
		g.go_to_combat(0)
		check((g.window == "attacks") == auto, "preparação sem jogadas: pula só com auto-pass (%s)" % auto)

	# the defender holding a Rápido gets the pre-combat window
	g = _new_game()
	_quiet(g)
	g.players[1]["momentum"] = 3
	var at2 := _put(g, 0, "t_sw")
	var fast2 := _give(g, 1, "t_sw_fast")
	g.go_to_combat(0)
	check(g.window == "pre_combat" and g.priority == 1 and g.can_play(1, fast2), "defensor com Rápido recebe a preparação")
	g.play_card(1, fast2, at2.uid)
	_pass_windows(g)
	check(g.find_unit(at2.uid) == null and g.phase == "main", "o atacante morreu na preparação: sem ataques, o combate acaba")

	# a summon whose on_play searches opens the window once the pick is made
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 9
	g.players[1]["momentum"] = 3
	g.players[1]["hand"].clear() # the opening hand of the Água deck must not hold a castable Rápido
	var fast3 := _give(g, 1, "t_sw_fast")
	_put(g, 1, "t_sw") # no target for the Rápido otherwise
	g.play_card(0, _give(g, 0, "serpente_marinha"), 0)
	check(g.phase == "search" and not g.summon_window, "search comes first")
	check(g.stack.is_empty(), "search: the Ao Entrar already resolved (nobody could answer a Rápido)")
	g.choose_search(0, int(g.pending_search["cards"][0]["uid"]))
	check(
		g.phase == "main" and not g.summon_window and g.priority == 0 and g.stack.is_empty(),
		"search done: the response moment already happened, the turn goes on",
	)
	check(not g.can_play(1, fast3), "a Rápido cannot answer an Ao Entrar (only Instantâneo)")

	_test_enter_response()


## A unit's Ao Entrar waits on the stack as its own item: the opponent may answer with an Instantâneo first.
func _test_enter_response() -> void:
	_tcard("t_sw_enter", 1, 1, [{ "trigger": "on_enter", "action": "damage", "target": "enemy_leader", "amount": 3 }])
	_tspell("t_sw_inst_kill", "instantaneo", [{ "trigger": "on_play", "action": "damage", "target": "any_unit", "amount": 9 }])
	_tspell("t_sw_inst_buff", "instantaneo", [{ "trigger": "on_play", "action": "buff", "target": "ally_unit", "hp": 2 }])
	_tspell("t_sw_counter", "instantaneo", [{ "trigger": "on_play", "action": "counter", "target": "enemy_stack" }])

	# the Ao Entrar sits on the stack, the opponent has priority, nothing happened yet
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 3
	g.players[1]["momentum"] = 3
	g.set_auto_pass(0, false)
	g.set_auto_pass(1, false) # otherwise the stack resolves as soon as someone has nothing left to answer with
	var inst_kill := _give(g, 1, "t_sw_inst_kill")
	var enter_unit_id := _give(g, 0, "t_sw_enter")
	var foe_hp: int = g.players[1]["leader_hp"]
	g.play_card(0, enter_unit_id, 0)
	check(
		g.find_unit(enter_unit_id) != null and g.stack.size() == 1 and g.stack[0]["kind"] == "enter_trigger",
		"Ao Entrar goes on the stack as its own item",
	)
	check(g.players[1]["leader_hp"] == foe_hp and g.priority == 1, "the Ao Entrar has not resolved: the opponent has priority")
	check(g.can_play(1, inst_kill), "opponent can answer with an Instantâneo")
	check(g.valid_targets(1, "enemy_stack").is_empty(), "the Ao Entrar cannot be countered")

	# the opponent kills the entering unit in response; the owner answers the answer; the Ao Entrar still resolves
	g.players[0]["momentum"] = 3
	var inst_buff := _give(g, 0, "t_sw_inst_buff")
	g.play_card(1, inst_kill, enter_unit_id)
	check(g.stack.size() == 2 and g.priority == 0, "the response stacks on top and the owner gets priority")
	check(g.can_play(0, inst_buff), "the owner can answer the answer")
	g.play_card(0, inst_buff, enter_unit_id)
	check(g.stack.size() == 3 and g.priority == 1, "the owner's answer stacks as a third item")
	_resolve_stack(g)
	check(g.stack.is_empty() and g.phase == "main" and g.priority == 0, "the whole stack resolved")
	check(g.find_unit(enter_unit_id) == null, "newest-first: the buff came first, the 9 damage still killed it")
	check(g.players[1]["leader_hp"] == foe_hp - 3, "the Ao Entrar resolved even though its unit died in response")

	# no Instantâneo in the opponent's hand: no window, the Ao Entrar resolves at once
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 3
	foe_hp = g.players[1]["leader_hp"]
	g.play_card(0, _give(g, 0, "t_sw_enter"), 0)
	check(
		g.stack.is_empty() and g.players[1]["leader_hp"] == foe_hp - 3 and g.priority == 0,
		"no Instantâneo to answer with: the Ao Entrar resolves at once",
	)

	# a unit with no Ao Entrar keeps the old summon window
	_tcard("t_sw_plain", 1, 1, [])
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 3
	g.set_auto_pass(1, false)
	g.play_card(0, _give(g, 0, "t_sw_plain"), 0)
	check(g.summon_window and g.stack.is_empty(), "a unit without Ao Entrar still opens the summon window")

	# an Instantâneo response only helps if auto-pass is off: manual pass resolves the Ao Entrar
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 3
	g.set_auto_pass(1, false)
	foe_hp = g.players[1]["leader_hp"]
	g.play_card(0, _give(g, 0, "t_sw_enter"), 0)
	check(g.stack.size() == 1 and g.priority == 1, "auto-pass off: the window stays open for the opponent")
	g.pass_priority(1)
	_resolve_stack(g)
	check(g.stack.is_empty() and g.players[1]["leader_hp"] == foe_hp - 3, "opponent passes: the Ao Entrar resolves")


func _test_stack() -> void:
	_tcard("t_wall2", 1, 2, [])
	_tspell("t_inst_hp", "instantaneo", [{ "trigger": "on_play", "action": "buff", "target": "ally_unit", "hp": 3 }])
	_tspell("t_inst_kill", "instantaneo", [{ "trigger": "on_play", "action": "damage", "target": "any_unit", "amount": 9 }])
	_tspell("t_fast", "rapido", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])

	# response resolves first (LIFO): +3 HP lands before the 2 damage
	var g := _new_game()
	g.players[0]["momentum"] = 5
	var foe := _put(g, 1, "t_wall2")
	var lab := _give(g, 0, "labareda")
	var inst := _give(g, 1, "t_inst_hp")
	g.play_card(0, lab, foe.uid)
	check(g.stack.size() == 1 and g.priority == 1, "spell goes on the stack, opponent gets priority")
	check(g.find_unit(foe.uid).damage == 0, "spell waits on the stack")
	check(not g.can_play(1, _give(g, 1, "bola_de_fogo")), "lento cannot respond")
	g.play_card(1, inst, foe.uid)
	check(g.stack.size() == 2 and g.priority == 0, "instant response stacks and passes priority back")
	_resolve_stack(g) # a double pass resolves one item at a time: the buff first, then the damage
	var fc := g.find_unit(foe.uid)
	check(g.stack.is_empty() and g.priority == 0 and g.phase == "main", "passing in turn resolves the whole stack")
	check(not fc == null and fc.damage == 2, "LIFO: buff before damage")

	# target gone -> fizzle
	g = _new_game()
	g.players[0]["momentum"] = 5
	foe = _put(g, 1, "t_wall2")
	lab = _give(g, 0, "labareda")
	var kill := _give(g, 1, "t_inst_kill")
	g.play_card(0, lab, foe.uid)
	g.play_card(1, kill, foe.uid)
	var fizzled := false
	for guard in 6: # the kill resolves first, the spell on the bottom fizzles one pass later
		if g.stack.is_empty():
			break
		fizzled = _has_event(g.pass_priority(g.priority), "fizzle") or fizzled
	check(fizzled, "spell fizzles when its target is gone")

	# nobody can respond -> resolves at once
	g = _new_game()
	g.players[0]["momentum"] = 1
	foe = _put(g, 1, "t_wall2")
	lab = _give(g, 0, "labareda")
	g.play_card(0, lab, foe.uid)
	check(g.stack.is_empty() and g.find_unit(foe.uid) == null, "auto-pass when opponent has no response")

	# pre-combat window: a Rápido resolves, then both players must pass again in a row
	g = _new_game()
	g.players[0]["momentum"] = 2
	g.players[1]["momentum"] = 2
	var kai := _put(g, 0, "kai")
	_put(g, 1, "t_wall")
	var fast := _give(g, 1, "t_fast")
	g.go_to_combat(0)
	check(g.phase == "combat" and g.window == "pre_combat" and g.priority == 0, "preparação: atacante primeiro")
	if g.priority == 0:
		g.pass_priority(0)
	check(g.priority == 1, "depois o defensor")
	_tspell("t_slow", "lento", [])
	check(not g.can_play(1, _give(g, 1, "t_slow")), "lento não entra no combate")
	g.play_card(1, fast, kai.uid)
	check(g.priority == 0 and g.stack.size() == 1, "rápido vai para a pilha na preparação")
	g.pass_priority(0)
	check(g.find_unit(kai.uid).damage == 1 and g.window == "pre_combat", "resolveu; a preparação continua")
	_open_attacks(g)
	check(g.window == "attacks", "os dois passaram: ataques")
	check(not g.can_play(0, _give(g, 0, "bola_de_fogo")), "sem lento fora da fase principal")

	# Janela A: between two attacks the attacker may cast an Instantânea (never a Rápido), the defender answers it
	g = _new_game()
	g.players[0]["momentum"] = 5
	g.players[1]["momentum"] = 5
	var first_attacker := _put(g, 0, "t_wall2")
	var second_attacker := _put(g, 0, "t_wall2")
	var defender_wall := _put(g, 1, "t_wall")
	var window_instant := _give(g, 0, "t_inst_hp")
	var window_fast := _give(g, 0, "t_fast")
	var window_slow := _give(g, 0, "bola_de_fogo")
	var defender_instant := _give(g, 1, "t_inst_hp")
	_open_attacks(g)
	check(g.window == "attacks" and g.priority == 0, "janela A: ataques, o dono do turno tem a prioridade")
	check(g.can_play(0, window_instant), "janela A: entre ataques o dono do turno joga Instantânea")
	check(not g.can_play(0, window_fast) and not g.can_play(0, window_slow), "janela A: entre ataques nem Rápido nem Lento")
	check(not g.can_play(1, defender_instant), "janela A: o defensor não começa nada, só responde")
	# the defender's hand is set aside for this first attack: holding an Instantâneo would make the game ask them to react (Janela B)
	var defender_hand: Array = g.players[1]["hand"]
	g.players[1]["hand"] = []
	g.players[1]["momentum"] = 0 # without Momentum there is no block either
	g.players[1]["ability_used"] = true # the Leader's ability is a play too, and would be offered the same way
	g.attack_unit(0, first_attacker.uid, GameState.LEADER_UID[1])
	g.players[1]["hand"] = defender_hand
	g.players[1]["momentum"] = 5
	check(g.combat_system().in_attacks_window(0), "janela A: depois de um ataque a janela continua aberta")
	g.play_card(0, window_instant, first_attacker.uid)
	check(g.stack.size() == 1 and g.priority == 1, "janela A: a Instantânea vai para a pilha e o defensor recebe a prioridade")
	check(
		not g.combat_system().in_attacks_window(0) and not g.combat_system().in_attacks_window(1),
		"janela A: com a pilha cheia ninguém declara ataque",
	)
	check(g.can_play(1, defender_instant), "janela A: o defensor responde com Instantânea")
	g.play_card(1, defender_instant, defender_wall.uid)
	check(g.stack.size() == 2 and g.priority == 0, "janela A: a resposta empilha e a prioridade volta ao dono do turno")
	_resolve_stack(g) # one item per double pass: the defender's response, then the attacker's Instantânea
	check(g.stack.is_empty(), "janela A: passando em sequência, a pilha resolve")
	check(
		g.find_unit(first_attacker.uid).hp == 5 and g.find_unit(defender_wall.uid) != null,
		"janela A: as duas Instantâneas resolveram",
	)
	check(
		g.window == "attacks" and g.combat_system().in_attacks_window(0),
		"janela A: resolvida a pilha, o dono do turno volta a atacar",
	)
	var second_events := g.attack_unit(0, second_attacker.uid, GameState.LEADER_UID[1])
	check(not second_events.is_empty(), "janela A: o segundo ataque acontece normalmente")
	g.pass_priority(1) # the defender still holds a unit and Momentum, so the second attack asks for a reaction
	g.pass_priority(0)
	check(g.phase != "combat" or g.window != "attacks", "janela A: passar com a pilha vazia ainda encerra o combate")

	# Escudo Mágico (Neraqa only shields another ally; she is Salvaguarda herself)
	g = _new_game()
	g.players[0]["momentum"] = 5
	var ner := _put(g, 1, "neraqa")
	check(not g.has_kw(ner, "escudo_magico"), "neraqa never shields herself")
	check(not g.card_targets(0, CardDB.card("labareda")).has(ner.uid), "neraqa is Salvaguarda: enemy spells can't target her")
	# the screen keeps the spell enabled (to explain the refusal) but the auto-pass still sees no play
	g.players[0]["hand"] = []
	var blocked_spell := _give(g, 0, "labareda")
	check(not g.can_play(0, blocked_spell) and g.can_play(0, blocked_spell, true), "inalcançável: feitiço só habilitado para a tela")
	check(g.stack_system().has_play(0) == g.can_use_ability(0), "inalcançável: o auto-passe não conta o feitiço bloqueado como jogada")
	var shielded := _put(g, 1, "t_wall")
	g._apply_effect(1, { "action": "buff", "keywords": ["escudo_magico"] }, shielded.uid)
	g.play_card(0, _give(g, 0, "labareda"), shielded.uid)
	check(shielded.damage == 0 and not g.has_kw(shielded, "escudo_magico"), "magic shield cancels the spell, then breaks")
	g.play_card(0, _give(g, 0, "labareda"), shielded.uid)
	check(shielded.damage == 2, "second spell hits")
	var ally := _put(g, 1, "t_wall")
	g._apply_effect(1, { "action": "buff", "keywords": ["escudo_magico"] }, ally.uid)
	g._apply_effect(1, { "action": "buff", "atk": 1 }, ally.uid)
	check(g.has_kw(ally, "escudo_magico") and ally.atk == 2, "own effects don't pop the magic shield")

	# Mar que Retorna (Naelthos): +1 vida máxima e atual, instantânea, respondível mas não anulável
	g = _new_game()
	g.players[0]["momentum"] = 2 # can respond, so the ability stays on the stack
	g.players[1]["momentum"] = 4
	check(
		CardDB.leader("naelthos")["ability"]["cost"] == 2 and CardDB.leader("ronan")["ability"]["cost"] == 2,
		"poderes de Ronan e Naelthos custam 2",
	)
	var start_hp: int = g.players[1]["leader_max"]
	_put(g, 0, "kai")
	g.go_to_combat(0)
	if g.priority == 0:
		g.pass_priority(0)
	check(g.window == "pre_combat" and g.priority == 1, "naelthos (instantânea) recebe a preparação")
	var hp_before: int = g.players[1]["leader_hp"]
	g.use_ability(1)
	check(g.stack.size() == 1 and g.players[1]["leader_hp"] == hp_before, "poder vai para a pilha antes de resolver")
	check(g.valid_targets(0, "enemy_stack").is_empty(), "poder do Naelthos não pode ser alvo de anular")
	g._counter(0, g.stack[0]["sid"])
	check(g.stack.size() == 1, "_counter ignora poder não anulável")
	g._resolve_stack()
	check(g.players[1]["leader_hp"] == hp_before + 1 and g.players[1]["leader_max"] == start_hp + 1, "+1 vida atual e máxima")
	g.players[1]["leader_hp"] = g.players[1]["leader_max"]
	g._apply_effect(1, { "action": "leader_max_up", "amount": 1 }, 0)
	check(g.players[1]["leader_hp"] == start_hp + 2 and g.players[1]["leader_max"] == start_hp + 2, "passa da vida inicial")
	g._apply_effect(1, { "action": "heal_leader", "amount": 5 }, 0)
	check(g.players[1]["leader_hp"] == start_hp + 2, "cura normal respeita a nova vida máxima")


## A 3/3 challenges a tapped 3/3 with the given Rapidez: "A" = attacker alive, "B" = defender alive.
func _strike_result(attacker_rapidez: int, defender_rapidez: int, defender_frozen := false) -> String:
	_tcard("t_s_att", 3, 3, [])
	_tcard("t_s_def", 3, 3, [])
	CardDB.data()["cards"]["t_s_att"]["rapidez"] = attacker_rapidez
	CardDB.data()["cards"]["t_s_def"]["rapidez"] = defender_rapidez
	var g := _new_game()
	_quiet(g)
	var attacker := _put(g, 0, "t_s_att")
	var defender := _put(g, 1, "t_s_def")
	if defender_frozen:
		g._apply_effect(0, { "action": "freeze", "target": "enemy_unit" }, defender.uid)
	defender.exhausted = true
	_hit(g, attacker, defender.uid)
	return ("A" if not g.find_unit(attacker.uid) == null else "-") + ("B" if not g.find_unit(defender.uid) == null else "-")


## Registers a unit fixture with Crítico already parsed (level) and optional extra card fields.
func _tcrit(id: String, atk: int, hp: int, level: int, extra := { }) -> void:
	_tcard(id, atk, hp, [])
	CardDB.data()["cards"][id]["critico"] = level
	CardDB.data()["cards"][id].merge(extra, true)


## Crítico: chance per level, +2 flat damage, Desdém (imune_critico), Vael's growth and +4 at level 4.
func _test_critico() -> void:
	# level 4 always crits: +2 damage on the Leader hit, no RNG involved
	_tcrit("t_crit4", 3, 5, 4)
	var g := _new_game()
	_quiet(g)
	var striker := _put(g, 0, "t_crit4")
	var leader_before: int = g.players[1]["leader_hp"]
	var events := _hit(g, striker)
	check(_has_event(events, "crit"), "crítico 4: o golpe sempre é crítico")
	check(g.players[1]["leader_hp"] == leader_before - 5, "crítico: +2 de dano no Líder (3 + 2)")

	# a unit with no Crítico never crits
	_tcard("t_nocrit", 3, 5, [])
	var g_plain := _new_game()
	_quiet(g_plain)
	var plain := _put(g_plain, 0, "t_nocrit")
	check(not _has_event(_hit(g_plain, plain), "crit"), "sem Crítico não há crítico")

	# Desdém: the crit is negated and no bonus is added; the retaliation of a Crítico unit is also rolled
	_tcrit("t_desdem", 1, 9, 0, { "imune_critico": true })
	var g_immune := _new_game()
	_quiet(g_immune)
	var immune := _put(g_immune, 1, "t_desdem")
	immune.exhausted = true
	var crit_attacker := _put(g_immune, 0, "t_crit4")
	var immune_events := _hit(g_immune, crit_attacker, immune.uid)
	check(_has_event(immune_events, "crit_negated") and not _has_event(immune_events, "crit"), "Desdém anula o crítico")
	check(immune.damage == 3, "Desdém: dano normal, sem o +2 (%d)" % immune.damage)

	# Crítico also rolls on the retaliation
	_tcard("t_sturdy", 1, 9, [])
	var g_retal := _new_game()
	_quiet(g_retal)
	var retal_attacker := _put(g_retal, 0, "t_sturdy")
	var retal_defender := _put(g_retal, 1, "t_crit4")
	retal_defender.exhausted = true
	var retal_events := _hit(g_retal, retal_attacker, retal_defender.uid)
	check(
		_has_event(retal_events, "crit") and retal_attacker.damage == 5,
		"Crítico também vale no revide (3 + 2 = 5, foi %d)" % retal_attacker.damage,
	)

	# Akane deals +1 critical damage normally, and +2 against a target with at least 7 current Vida.
	_tcard("t_akane_target", 0, 10, [])
	var g_akane_low := _new_game()
	_quiet(g_akane_low)
	var akane_low := _put(g_akane_low, 0, "akane")
	var akane_target_low := _put(g_akane_low, 1, "t_akane_target")
	akane_target_low.damage = 4
	akane_target_low.exhausted = true
	var akane_damage_before := akane_target_low.damage
	var akane_low_events := _hit(g_akane_low, akane_low, akane_target_low.uid)
	check(
		_has_event(akane_low_events, "crit") and akane_target_low.damage - akane_damage_before == 5,
		"Akane: alvo com 6 de Vida recebe +1 de dano crítico (crit=%s, dano=%d)"
		% [_has_event(akane_low_events, "crit"), akane_target_low.damage - akane_damage_before],
	)
	var g_akane_high := _new_game()
	_quiet(g_akane_high)
	var akane_high := _put(g_akane_high, 0, "akane")
	var akane_target_high := _put(g_akane_high, 1, "t_akane_target")
	akane_target_high.damage = 3
	akane_target_high.exhausted = true
	akane_damage_before = akane_target_high.damage
	var akane_high_events := _hit(g_akane_high, akane_high, akane_target_high.uid)
	check(
		_has_event(akane_high_events, "crit") and akane_target_high.damage - akane_damage_before == 7,
		"Akane: alvo com 7 de Vida recebe +3 de dano crítico (crit=%s, dano=%d)"
		% [_has_event(akane_high_events, "crit"), akane_target_high.damage - akane_damage_before],
	)
	var g_akane_leader := _new_game()
	_quiet(g_akane_leader)
	var akane_leader := _put(g_akane_leader, 0, "akane")
	g_akane_leader.players[1]["leader_hp"] = 9
	_hit(g_akane_leader, akane_leader)
	check(g_akane_leader.players[1]["leader_hp"] == 4, "Akane: Líder com 9 de Vida recebe +1 de dano crítico")
	g_akane_leader = _new_game()
	_quiet(g_akane_leader)
	akane_leader = _put(g_akane_leader, 0, "akane")
	g_akane_leader.players[1]["leader_hp"] = 12
	_hit(g_akane_leader, akane_leader)
	check(g_akane_leader.players[1]["leader_hp"] == 7, "Akane: Líder com 12 de Vida recebe +1 de dano crítico")
	g_akane_leader = _new_game()
	_quiet(g_akane_leader)
	akane_leader = _put(g_akane_leader, 0, "akane")
	g_akane_leader.players[1]["leader_hp"] = 15
	_hit(g_akane_leader, akane_leader)
	check(g_akane_leader.players[1]["leader_hp"] == 8, "Akane: Líder com 15 de Vida recebe +3 de dano crítico")

	# Vael: +1 permanent level per crit, up to 4; at level 4 the bonus is +3 and he attacks twice
	_tcrit("t_vael", 3, 9, 1, { "critico_growth": true, "critico_maximo": { "bonus": 3, "ataque_duplo": true } })
	# a level-1 Vael crits 25% of the time: try seeds until one lands (each attack ends the combat, so a fresh game per try)
	var grew := false
	var vael: Card = null
	var g_vael: GameState = null
	for seed_value in 80:
		g_vael = _new_game(seed_value)
		_quiet(g_vael)
		g_vael.players[1]["leader_hp"] = 999
		vael = _put(g_vael, 0, "t_vael")
		var vael_events := _hit(g_vael, vael)
		if _has_event(vael_events, "crit"):
			check(vael.critico == 2 and _has_event(vael_events, "critico_up"), "Vael sobe 1 nível de Crítico a cada crítico")
			grew = true
			break
		check(vael.critico == 1, "sem crítico o nível do Vael não muda")
	check(grew, "Vael acabou acertando um crítico em 80 sementes de 25%")
	check(g_vael.attacks_allowed(vael) == 1, "Vael abaixo do nível 4 ataca uma vez")
	# the level is shared by every copy of Vael of that player: hand, deck, field and copies that show up later
	var g_shared := _new_game()
	_quiet(g_shared)
	var vael_on_field := _put(g_shared, 0, "t_vael")
	var vael_in_hand := Card.new(g_shared._uid(), "t_vael", 0, "hand")
	g_shared.players[0]["hand"].append(vael_in_hand)
	var vael_in_deck := Card.new(g_shared._uid(), "t_vael", 0, "deck")
	g_shared.players[0]["deck"].append(vael_in_deck)
	var vael_of_opponent := _put(g_shared, 1, "t_vael")
	g_shared.grow_critico(vael_on_field)
	check(
		vael_on_field.critico == 2 and vael_in_hand.critico == 2 and vael_in_deck.critico == 2,
		"o Crítico do Vael sobe em todas as cópias (campo, mão e deck)",
	)
	check(vael_of_opponent.critico == 1, "o Crítico do Vael do oponente não muda")
	var vael_later := Card.new(g_shared._uid(), "t_vael", 0, "deck")
	g_shared._move(vael_later, "hand")
	check(vael_later.critico == 2, "cópia que aparece depois já vem com o Crítico alcançado")
	var vael_summoned := Card.new(g_shared._uid(), "t_vael", 0, "hand")
	g_shared._summon(0, vael_summoned, false, 0)
	check(vael_summoned.critico == 2, "cópia que entra em campo depois começa no Crítico alcançado")
	for step in 5:
		g_shared.grow_critico(vael_on_field)
	check(vael_in_hand.critico == 4 and vael_summoned.critico == 4, "o Crítico compartilhado para no nível 4")
	# at level 4: +3 damage, and two attacks per turn
	var g_max := _new_game()
	_quiet(g_max)
	g_max.players[1]["leader_hp"] = 999
	var vael_max := _put(g_max, 0, "t_vael")
	vael_max.critico = 4
	check(g_max.attacks_allowed(vael_max) == 2, "Vael no Crítico 4 ganha Ataque Duplo")
	_hit(g_max, vael_max)
	check(g_max.players[1]["leader_hp"] == 999 - 6, "Vael no Crítico 4: +3 de dano (3 + 3)")
	check(g_max.can_attack(vael_max), "Vael no Crítico 4 ainda pode atacar a segunda vez")
	# the crit that lifts Vael from level 3 to 4 still pays the OLD bonus (+2); the +3 only counts from the next blow
	var crossed_to_level_four := false
	for seed_value in range(1, 81):
		var g_cross := _new_game(seed_value)
		_quiet(g_cross)
		g_cross.players[1]["leader_hp"] = 999
		var vael_cross := _put(g_cross, 0, "t_vael")
		g_cross.grow_critico(vael_cross)
		g_cross.grow_critico(vael_cross)
		var cross_events := _hit(g_cross, vael_cross)
		if _has_event(cross_events, "crit"):
			crossed_to_level_four = true
			check(vael_cross.critico == 4, "Vael: o crítico do nível 3 o leva ao nível 4")
			check(
				g_cross.players[1]["leader_hp"] == 999 - 5,
				"Vael: o crítico que sobe do 3 ao 4 ainda dá +2 (3 + 2), não +3 (foi %d)" % (999 - g_cross.players[1]["leader_hp"]),
			)
			check(g_cross.can_attack(vael_cross), "Vael: depois de subir ao nível 4 ele já pode atacar de novo (Ataque Duplo)")
			break
	check(crossed_to_level_four, "Vael acabou acertando o crítico do nível 3 em 80 sementes de 75%")
	# what the client shows: the live level (temporary included) and the Ataque Duplo state
	var vael_card := CardDB.card("t_vael")
	check(
		CardView.critico_of_view(vael_card, { "critico": 3, "temp_critico": 2 }) == 4,
		"a tela soma o Crítico temporário e trava em 4",
	)
	check(CardView.critico_of_view({ }, { "temp_critico": 2 }) == 2, "uma unidade sem Crítico impresso mostra o temporário")
	check(
		CardView.critico_of_view(vael_card, { }) == int(vael_card.get("critico", 0)),
		"fora do campo a tela mostra o Crítico impresso",
	)
	check(CardView.attacks_allowed_of_view(vael_card, vael_max.to_dict()) == 2, "a tela mostra o Ataque Duplo do Vael no Crítico 4")
	check(CardView.attacks_allowed_of_view(vael_card, { "critico": 3 }) == 1, "a tela não mostra o Ataque Duplo abaixo do Crítico 4")
	check(
		CardView.attacks_allowed_of_view(vael_card, { "critico": 3, "temp_critico": 1 }) == 2,
		"o Crítico temporário até 4 também liga o Ataque Duplo (como no motor)",
	)


## "critico_temp" (Afiar a Lâmina) lasts until the end of the turn and never goes past level 4.
func _test_critico_temp() -> void:
	_tcrit("t_edge", 2, 5, 0)
	var g := _new_game()
	_quiet(g)
	var unit := _put(g, 0, "t_edge")
	var sharpen: Effect = EffectRegistry.parse_list(
		[{ "trigger": "on_play", "action": "buff", "target": "ally_unit", "critico_temp": 3 }]
	)[0]
	sharpen.apply(EffectContext.new(g, 0, ""), unit.uid)
	check(unit.critico_total() == 3, "critico_temp soma níveis (%d)" % unit.critico_total())
	sharpen.apply(EffectContext.new(g, 0, ""), unit.uid)
	check(unit.critico_total() == 4, "critico_temp nunca passa do nível 4 (%d)" % unit.critico_total())
	g.end_turn(0)
	check(unit.temp_critico == 0 and unit.critico_total() == 0, "o Crítico temporário some no fim do turno")


## Drake: Revoada Negra (an ally gets +1 Rapidez until the end of the turn, only if it already has some; a Dragão Negro also gets
## +1 Ataque and the Rapidez even with none) and the Constante that gives Ataque Duplo to allied units with Rapidez 2+.
func _test_drake_power() -> void:
	_tcard("t_drake_dn", 2, 4, [])
	CardDB.data()["cards"]["t_drake_dn"]["tribe"] = ["humano", "dragoes_negros"]
	_tcard("t_drake_fast_dn", 2, 4, [])
	CardDB.data()["cards"]["t_drake_fast_dn"]["tribe"] = ["dragoes_negros"]
	CardDB.data()["cards"]["t_drake_fast_dn"]["rapidez"] = 1
	_tcard("t_drake_other", 2, 4, [])
	CardDB.data()["cards"]["t_drake_other"]["tribe"] = ["humano"]
	_tcard("t_drake_fast_other", 2, 4, [])
	CardDB.data()["cards"]["t_drake_fast_other"]["tribe"] = ["humano"]
	CardDB.data()["cards"]["t_drake_fast_other"]["rapidez"] = 1
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["leader_id"] = "drake"
	var plain_dn := _put(g, p, "t_drake_dn", false)
	var fast_dn := _put(g, p, "t_drake_fast_dn", false)
	var plain_other := _put(g, p, "t_drake_other", false)
	var fast_other := _put(g, p, "t_drake_fast_other", false)

	# a Dragão Negro with no Rapidez gets Rapidez 1 and +1 Ataque
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 5
	g.use_ability(p, plain_dn.uid)
	_resolve_stack(g)
	check(g.players[p]["momentum"] == 3, "Revoada Negra: custa 2 de Momentum")
	check(
		plain_dn.rapidez_total() == 1 and g.atk_of(plain_dn) == 3,
		"Revoada Negra: Dragão Negro sem Rapidez ganha Rapidez 1 e +1 ATQ (%d / %d)" % [plain_dn.rapidez_total(), g.atk_of(plain_dn)],
	)
	check(not g.can_use_ability(p), "Revoada Negra: só uma vez por turno")

	# a Dragão Negro that already has Rapidez 1 goes to 2 (it adds up)
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 5
	g.use_ability(p, fast_dn.uid)
	_resolve_stack(g)
	check(
		fast_dn.rapidez_total() == 2 and g.atk_of(fast_dn) == 3,
		"Revoada Negra: Dragão Negro com Rapidez 1 vai a 2 e ganha +1 ATQ (%d / %d)" % [fast_dn.rapidez_total(), g.atk_of(fast_dn)],
	)

	# any other unit: nothing without Rapidez, +1 with it
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 5
	g.use_ability(p, plain_other.uid)
	_resolve_stack(g)
	check(plain_other.rapidez_total() == 0 and g.atk_of(plain_other) == 2, "Revoada Negra: outra unidade sem Rapidez não ganha nada")
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 5
	g.use_ability(p, fast_other.uid)
	_resolve_stack(g)
	check(
		fast_other.rapidez_total() == 2 and g.atk_of(fast_other) == 2,
		"Revoada Negra: outra unidade com Rapidez 1 vai a 2, sem ATQ (%d / %d)" % [fast_other.rapidez_total(), g.atk_of(fast_other)],
	)

	# Drake's Constante: Rapidez 2+ gives Ataque Duplo, himself included (Rapidez 2)
	var drake := _put(g, p, "drake")
	g.check_state() # after every action the real game settles the Constantes
	check(
		g.has_kw(fast_other, "ataque_duplo") and g.has_kw(fast_dn, "ataque_duplo"),
		"Drake: unidades aliadas com Rapidez 2 têm Ataque Duplo",
	)
	check(
		not g.has_kw(plain_dn, "ataque_duplo") and not g.has_kw(plain_other, "ataque_duplo"),
		"Drake: Rapidez 1 ou nenhuma não basta",
	)
	check(g.has_kw(drake, "ataque_duplo") and g.attacks_allowed(drake) == 2, "Drake: ele mesmo (Rapidez 2) tem Ataque Duplo")
	var enemy_fast := _put(g, 1 - p, "t_drake_fast_other")
	enemy_fast.temp_rapidez = 1
	g._move_dead_units()
	check(not g.has_kw(enemy_fast, "ataque_duplo"), "Drake: unidades do oponente não ganham")

	# the aura switches on the moment the ability resolves (no end of turn needed)
	var g2 := _new_game()
	_quiet(g2)
	g2.players[p]["leader_id"] = "drake"
	g2.players[p]["momentum"] = 5
	g2.players[p]["ability_used"] = false
	_put(g2, p, "drake")
	var ally := _put(g2, p, "t_drake_fast_other", false)
	check(not g2.has_kw(ally, "ataque_duplo"), "Drake: Rapidez 1 ainda não tem Ataque Duplo")
	g2.use_ability(p, ally.uid)
	_resolve_stack(g2)
	check(
		g2.has_kw(ally, "ataque_duplo") and g2.attacks_allowed(ally) == 2,
		"Revoada Negra: o Ataque Duplo liga assim que a habilidade resolve",
	)

	# save/load keeps the temporary Rapidez and the aura keywords
	var copy := Card.from_dict(fast_other.to_dict(), "board", p)
	check(
		copy.temp_rapidez == 1 and copy.aura_keywords.has("ataque_duplo") and copy.rapidez_total() == 2,
		"temp_rapidez e aura_keywords sobrevivem ao to_dict/from_dict",
	)
	check(CardView.rapidez_of_view(CardDB.card("t_drake_fast_other"), fast_other.to_dict()) == 2, "a tela soma a Rapidez temporária")
	# a silenced unit loses its Rapidez: the view must not fall back to the printed value (sparks, tag, glossary)
	var silenced_fast := _put(g2, p, "t_drake_fast_other", false)
	silenced_fast.silence()
	check(
		CardView.rapidez_of_view(CardDB.card("t_drake_fast_other"), silenced_fast.to_dict()) == 0,
		"a tela não mostra Rapidez numa unidade silenciada",
	)
	check(
		CardView.attacks_allowed_of_view(CardDB.card("t_drake_fast_other"), fast_other.to_dict()) == 2,
		"a tela mostra 2 ataques com a aura do Drake",
	)

	# the temporary Rapidez, the +1 Ataque and the aura all end with the turn
	g.end_turn(p)
	check(
		plain_dn.rapidez_total() == 0 and plain_dn.temp_atk == 0 and fast_dn.rapidez_total() == 1 and fast_other.rapidez_total() == 1,
		"Revoada Negra: Rapidez e ATQ temporários somem no fim do turno",
	)
	check(
		not g.has_kw(fast_other, "ataque_duplo") and not g.has_kw(fast_dn, "ataque_duplo"),
		"Drake: sem a Rapidez extra, o Ataque Duplo vai embora",
	)


## Alvará Cassado: play_condition "armor_total" (the sum of the Armadura of p's units on the board is 8 or more), only p's units count.
func _test_alvara_cassado() -> void:
	_tcard("t_alvara_wall", 1, 9, [])
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["momentum"] = 12
	var alvara_uid := _give(g, p, "alvara_cassado")
	var victim := _put(g, 1 - p, "t_alvara_wall")
	check(not g.can_play(p, alvara_uid), "Alvará Cassado: sem unidades (soma 0) não pode ser jogado")

	var first := _put(g, p, "t_alvara_wall")
	var second := _put(g, p, "t_alvara_wall")
	var third := _put(g, p, "t_alvara_wall")
	first.armor = 3
	second.armor = 3
	third.armor = 1
	check(not g.can_play(p, alvara_uid), "Alvará Cassado: soma 7 não pode ser jogado (%d)" % (g.armor_of(first) + g.armor_of(second) + g.armor_of(third)))

	# the Armadura of the enemy units does not help
	victim.armor = 5
	check(not g.can_play(p, alvara_uid), "Alvará Cassado: a Armadura do inimigo não conta")

	third.armor = 2
	check(g.can_play(p, alvara_uid), "Alvará Cassado: soma 8 pode ser jogado")

	g.play_card(p, alvara_uid, victim.uid)
	_resolve_stack(g)
	check(not g.players[1 - p]["board"].has(victim), "Alvará Cassado: destrói a unidade escolhida")


## Cartorária Irene Siqueira: Ao Entrar summons one unit of the Leader's domain, common, or epic when the Armadura sum of p's units is 4+ (exactly one summon, never more).
func _test_cartoraria() -> void:
	for armor_sum in [3, 4]:
		_tcard("t_cartoraria_wall", 1, 9, [])
		var g := _new_game()
		_quiet(g)
		var p: int = g.active
		var wall := _put(g, p, "t_cartoraria_wall")
		wall.armor = armor_sum
		var cartoraria := _put(g, p, "cartoraria_irene_siqueira")
		var summoned: Array = []
		for unit in g.players[p]["board"]:
			if unit != null and unit.uid != wall.uid and unit.uid != cartoraria.uid:
				summoned.append(unit.data()["rarity"])
		var expected := "epic" if armor_sum >= 4 else "common"
		check(summoned == [expected], "Cartorária: Armadura %d invoca exatamente uma unidade %s (%s)" % [armor_sum, expected, str(summoned)])


## Viktor, Rex: Ao Ativar tira toda a Armadura de outra aliada, ele a ganha e causa esse dano; com Armadura ele não pode ser alvo do oponente.
func _test_viktor_rex() -> void:
	_tcard("t_viktor_wall", 1, 9, [])
	_tcard("t_viktor_foe", 1, 9, [])
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["momentum"] = 12
	var viktor := _put(g, p, "viktor_rex")
	viktor.sick = false
	var wall := _put(g, p, "t_viktor_wall")
	var foe := _put(g, 1 - p, "t_viktor_foe")

	check(not g.can_activate(p, viktor.uid), "Viktor: sem outra aliada com Armadura não ativa")
	wall.armor = 2
	check(g.can_activate(p, viktor.uid), "Viktor: com uma aliada com Armadura pode ativar")

	g.activate(p, viktor.uid, foe.uid, wall.uid)
	_resolve_stack(g)
	check(g.armor_of(wall) == 0, "Viktor: a aliada perde toda a Armadura (%d)" % g.armor_of(wall))
	check(g.armor_of(viktor) == 2, "Viktor: ele ganha a Armadura tirada (%d)" % g.armor_of(viktor))
	check(foe.damage == 2, "Viktor: o inimigo sofre dano igual à Armadura tirada (%d)" % foe.damage)
	check(viktor.exhausted, "Viktor: fica exaurido")

	# Constante: with Armadura he cannot be picked by the opponent; without it he can
	var enemy_picks: Array = g.valid_targets(1 - p, "enemy_unit")
	check(not enemy_picks.has(viktor), "Viktor: com Armadura o oponente não pode escolhê-lo")
	viktor.armor = 0
	enemy_picks = g.valid_targets(1 - p, "enemy_unit")
	check(enemy_picks.has(viktor), "Viktor: sem Armadura o oponente pode escolhê-lo")


## Magni: innate play_condition (opponent has 3+ units and more units than p), the enemy-side Constante (+1 Ataque) and +4 Ataque when he challenges / is challenged.
func _test_magni() -> void:
	_tcard("t_magni_body", 2, 6, [])
	_tcard("t_magni_foe", 2, 20, [])
	_tcard("t_magni_big", 5, 20, [])
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["momentum"] = 12
	var magni_uid := _give(g, p, "magni")

	# play_condition: the opponent has 3+ units AND more units than p (so the +1 Ataque always hurts)
	check(not g.can_play(p, magni_uid), "Magni: sem unidades (0 contra 0) não pode ser jogado")
	_put(g, p, "t_magni_body")
	check(not g.can_play(p, magni_uid), "Magni: 1 unidade contra 0 não pode (situação favorável)")
	_put(g, 1 - p, "t_magni_foe")
	_put(g, 1 - p, "t_magni_foe")
	check(not g.can_play(p, magni_uid), "Magni: 1 unidade contra 2 não pode (o oponente precisa de 3 ou mais)")
	_put(g, 1 - p, "t_magni_foe")
	check(g.can_play(p, magni_uid), "Magni: 1 unidade contra 3 pode ser jogado")
	_put(g, p, "t_magni_body")
	check(g.can_play(p, magni_uid), "Magni: 2 unidades contra 3 pode ser jogado")
	_put(g, p, "t_magni_body")
	check(not g.can_play(p, magni_uid), "Magni: 3 unidades contra 3 não pode (empate)")

	# the enemy-side Constante: +1 Ataque to enemy units only, gone when he leaves
	var foe: Card = g.players[1 - p]["board"][0]
	var ally: Card = g.players[p]["board"][0]
	var magni := _put(g, p, "magni")
	g.check_state()
	check(
		g.atk_of(foe) == 3 and g.atk_of(ally) == 2,
		"Magni: unidades inimigas ganham +1 Ataque, as aliadas não (%d / %d)" % [g.atk_of(foe), g.atk_of(ally)],
	)
	check(g.atk_of(magni) == 8, "Magni: a própria aura não o alcança (%d)" % g.atk_of(magni))
	var sources: Array = g.constant_sources_of(foe)
	check(
		sources.size() == 1 and sources[0]["source"] == "magni" and int(sources[0]["atk"]) == 1,
		"Magni: a aura aparece em Modificadores da unidade inimiga",
	)

	# +4 Ataque when he challenges a unit (until end of turn)
	magni.sick = false
	g.go_to_combat(p)
	foe.exhausted = true # only a tapped unit can be challenged
	_hit(g, magni, foe.uid)
	_resolve_stack(g)
	check(g.atk_of(magni) == 12 and magni.temp_atk == 4, "Magni: Ao Desafiar dá +4 de Ataque (%d)" % g.atk_of(magni))
	g.end_combat(p)
	g.end_turn(p)
	check(magni.temp_atk == 0 and g.atk_of(magni) == 8, "Magni: o bônus acaba no fim do turno")

	# +4 Ataque when a unit challenges him
	var g2 := _new_game()
	_quiet(g2)
	var q: int = g2.active
	var defender := _put(g2, q, "magni")
	var attacker := _put(g2, 1 - q, "t_magni_big") # ATQ 5+1
	g2.end_turn(q)
	g2.go_to_combat(1 - q)
	attacker.sick = false
	defender.exhausted = true
	_hit(g2, attacker, defender.uid)
	_resolve_stack(g2)
	check(defender.temp_atk == 4, "Magni: Ao Ser Desafiada dá +4 de Ataque (%d)" % defender.temp_atk)

	# the Constante disappears with him
	g.players[p]["board"].erase(magni)
	g.check_state()
	check(g.atk_of(foe) == 2, "Magni: ao sair do campo as unidades inimigas voltam ao Ataque normal (%d)" % g.atk_of(foe))


## Mali Magarc (desconto persistente em feitiços, reação ao feitiço inimigo, eco na forma Primordial) e a Constante
## "spell_amplifier" da Ottilia Varnholt.
## The Mali Magarc Leader: Instantânea, 1 Momentum, banishes the 2 oldest SPELLS of the owner's graveyard (generic
## "graveyard_cost"), draws 1 card and refills the Bateria to its cap. Not once per turn.
func _test_mali_leader_graveyard_cost() -> void:
	_tspell("t_mlg_spell", "instantaneo", [])
	_tcard("t_mlg_unit", 1, 1, [])

	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["leader_id"] = "mali_magarc"
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 5
	g.players[p]["battery"] = 0
	var ability: Dictionary = CardDB.leader("mali_magarc")["ability"]
	check(ability.get("once_per_turn", false), "Líder Mali: o poder é de uma vez por turno")
	check(g.speed_of(ability) == "instantaneo", "Líder Mali: o poder é Instantâneo")

	# nothing in the graveyard, or only ONE spell, or only units: unavailable
	check(not g.can_use_ability(p), "Líder Mali: sem feitiços no cemitério o poder não pode ser usado")
	var first_spell := Card.new(g._uid(), "t_mlg_spell", p, "graveyard")
	g.players[p]["graveyard"].append(first_spell)
	check(not g.can_use_ability(p), "Líder Mali: 1 feitiço no cemitério não basta")
	g.players[p]["graveyard"].append(Card.new(g._uid(), "t_mlg_unit", p, "graveyard"))
	check(not g.can_use_ability(p), "Líder Mali: unidade no cemitério não conta como feitiço")
	var second_spell := Card.new(g._uid(), "t_mlg_spell", p, "graveyard")
	g.players[p]["graveyard"].append(second_spell)
	var third_spell := Card.new(g._uid(), "t_mlg_spell", p, "graveyard")
	g.players[p]["graveyard"].append(third_spell)
	check(g.can_use_ability(p), "Líder Mali: com 2+ feitiços no cemitério o poder fica disponível")

	var hand_before: int = g.players[p]["hand"].size()
	var momentum_before: int = g.players[p]["momentum"]
	g.use_ability(p)
	_resolve_stack(g)
	var graveyard: Array = g.players[p]["graveyard"]
	var banished: Array = g.players[p]["banished"]
	check(banished.has(first_spell) and banished.has(second_spell), "Líder Mali: bane os 2 feitiços mais antigos")
	check(graveyard.has(third_spell) and not graveyard.has(first_spell), "Líder Mali: o 3º feitiço (mais recente) fica no cemitério")
	check(first_spell.zone == "banished", "Líder Mali: o feitiço banido muda de zona (%s)" % first_spell.zone)
	check(
		g.players[p]["hand"].size() == hand_before + 1,
		"Líder Mali: compra 1 carta (%d -> %d)" % [hand_before, g.players[p]["hand"].size()],
	)
	check(g.players[p]["momentum"] == momentum_before - 1, "Líder Mali: custa 1 Momentum")
	check(g.players[p]["battery"] == GameState.BATTERY_CAP, "Líder Mali: enche a Bateria até o limite (%d)" % g.players[p]["battery"])

	# once per turn: even with another pair of spells in the graveyard it cannot be used again this turn
	g.players[p]["graveyard"].append(Card.new(g._uid(), "t_mlg_spell", p, "graveyard"))
	g.players[p]["graveyard"].append(Card.new(g._uid(), "t_mlg_spell", p, "graveyard"))
	check(not g.can_use_ability(p), "Líder Mali: uma vez por turno, não repete no mesmo turno mesmo com outro par no cemitério")
	g.players[p]["ability_used"] = false # next turn
	check(g.can_use_ability(p), "Líder Mali: no turno seguinte o poder volta")

	# paid from the Bateria alone (no Momentum): Instantânea is a fast play
	var g2 := _new_game()
	_quiet(g2)
	var q: int = g2.active
	g2.players[q]["leader_id"] = "mali_magarc"
	g2.players[q]["ability_used"] = false
	g2.players[q]["momentum"] = 0
	g2.players[q]["battery"] = 1
	g2.players[q]["graveyard"].append(Card.new(g2._uid(), "t_mlg_spell", q, "graveyard"))
	g2.players[q]["graveyard"].append(Card.new(g2._uid(), "t_mlg_spell", q, "graveyard"))
	check(g2.can_use_ability(q), "Líder Mali: a Bateria paga o poder Instantâneo")
	g2.use_ability(q)
	_resolve_stack(g2)
	check(
		g2.players[q]["battery"] == GameState.BATTERY_CAP,
		"Líder Mali: pago com a Bateria, o poder a enche de novo (%d)" % g2.players[q]["battery"],
	)
	check(g2.players[q]["momentum"] == 0, "Líder Mali: pagar com a Bateria não gasta Momentum do Reservatório")

	# Bateria already full: the power still works and the Bateria stays at the cap (no overflow)
	var g_full := _new_game()
	_quiet(g_full)
	var full_owner: int = g_full.active
	g_full.players[full_owner]["leader_id"] = "mali_magarc"
	g_full.players[full_owner]["ability_used"] = false
	g_full.players[full_owner]["momentum"] = 3
	g_full.players[full_owner]["battery"] = GameState.BATTERY_CAP
	g_full.players[full_owner]["graveyard"].append(Card.new(g_full._uid(), "t_mlg_spell", full_owner, "graveyard"))
	g_full.players[full_owner]["graveyard"].append(Card.new(g_full._uid(), "t_mlg_spell", full_owner, "graveyard"))
	g_full.use_ability(full_owner)
	_resolve_stack(g_full)
	check(
		g_full.players[full_owner]["battery"] == GameState.BATTERY_CAP and g_full.players[full_owner]["momentum"] == 3,
		"Líder Mali: com a Bateria cheia, ela paga o custo e volta cheia (Momentum intacto)",
	)

	# validation of the generic field
	var bad_kind: Dictionary = CardDB.leader("mali_magarc").duplicate(true)
	bad_kind["ability"]["graveyard_cost"] = { "kind": "banana", "amount": 2 }
	var errors_before: int = CardDB._errors.size()
	CardDB._validate_leader("t_bad_kind", bad_kind)
	check(CardDB._errors.size() > errors_before, "graveyard_cost com tipo desconhecido é rejeitado pela validação")
	CardDB._errors.resize(errors_before)
	var bad_amount: Dictionary = CardDB.leader("mali_magarc").duplicate(true)
	bad_amount["ability"]["graveyard_cost"] = { "kind": "spell", "amount": 0 }
	CardDB._validate_leader("t_bad_amount", bad_amount)
	check(CardDB._errors.size() > errors_before, "graveyard_cost com amount 0 é rejeitado pela validação")
	CardDB._errors.resize(errors_before)


## Set 2 neutral pack (Mali's deck): Desvelar o Arcano, Suspiro de Alívio, Arco Informe, Afrouxar as Amarras,
## Feitiço Indeferido (generic "only_if_spell" counter), Pipoca Arcana and Quem Guarda, Tem (generic "graveyard_kind").
func _test_set2_neutral_spells() -> void:
	for card_id in [
		"desvelar_o_arcano",
		"suspiro_de_alivio",
		"arco_informe",
		"afrouxar_as_amarras",
		"feitico_indeferido",
		"pipoca_arcana",
		"quem_guarda_tem",
	]:
		check(
			not CardDB.card(card_id).is_empty() and CardDB.card(card_id)["essence"] == "neutra",
			"%s: carta neutra do set 2 carregada" % card_id,
		)
	_tspell("t_nsp_cost1", "instantaneo", [])
	_tspell("t_nsp_cost3", "lento", [])
	_tspell("t_nsp_cost4", "lento", [])
	_tspell("t_nsp_hit", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_leader", "amount": 2 }])
	CardDB.data()["cards"]["t_nsp_cost1"]["cost"] = 1
	CardDB.data()["cards"]["t_nsp_cost3"]["cost"] = 3
	CardDB.data()["cards"]["t_nsp_cost4"]["cost"] = 4
	CardDB.data()["cards"]["t_nsp_hit"]["cost"] = 3
	_tcard("t_nsp_unit", 1, 1, [])

	# Feitiço Indeferido: only SPELLS of cost 3 or less (never a unit being played, never a spell of cost 4)
	var indeferido := CardDB.card("feitico_indeferido")
	check(int(indeferido["cost"]) == 2 and indeferido["speed"] == "instantaneo", "Feitiço Indeferido: custo 2, Instantânea")
	var g := _rich_game()
	g.play_card(0, _give(g, 0, "t_nsp_cost4"), 0)
	check(g.card_targets(1, indeferido).is_empty(), "Feitiço Indeferido: não alcança um feitiço de custo 4")
	g = _rich_game()
	g.play_card(0, _give(g, 0, "t_nsp_unit"), 0)
	check(g.card_targets(1, indeferido).is_empty(), "Feitiço Indeferido: não alcança uma unidade sendo jogada")
	g = _rich_game()
	var leader_before: int = g.players[1]["leader_hp"]
	g.play_card(0, _give(g, 0, "t_nsp_hit"), GameState.LEADER_UID[1])
	check(g.card_targets(1, indeferido).size() == 1, "Feitiço Indeferido: alcança um feitiço de custo 3")
	g.play_card(1, _give(g, 1, "feitico_indeferido"), g.stack[0]["sid"])
	_resolve_whole_stack(g)
	check(g.players[1]["leader_hp"] == leader_before, "Feitiço Indeferido: o feitiço anulado não causa dano")

	# Quem Guarda, Tem: 1 damage per 2 SPELLS in the owner's graveyard, rounded down (units there do not count)
	g = _rich_game()
	for i in 5:
		g.players[0]["graveyard"].append(Card.new(g._uid(), "t_nsp_cost1", 0, "graveyard"))
	g.players[0]["graveyard"].append(Card.new(g._uid(), "t_nsp_unit", 0, "graveyard"))
	g.players[0]["graveyard"].append(Card.new(g._uid(), "t_nsp_unit", 0, "graveyard"))
	leader_before = g.players[1]["leader_hp"]
	g.play_card(0, _give(g, 0, "quem_guarda_tem"), GameState.LEADER_UID[1])
	_resolve_whole_stack(g)
	check(
		g.players[1]["leader_hp"] == leader_before - 2,
		"Quem Guarda, Tem: 5 feitiços no cemitério = 2 de dano (1 a cada 2, arredonda para baixo); as unidades não contam (%d)"
		% (leader_before - g.players[1]["leader_hp"]),
	)

	# Arco Informe: 2 damage to the enemy Leader or to an enemy unit
	g = _rich_game()
	var arco_target := _put(g, 1, "t_nsp_unit")
	arco_target.hp = 5
	leader_before = g.players[1]["leader_hp"]
	g.play_card(0, _give(g, 0, "arco_informe"), GameState.LEADER_UID[1])
	_resolve_whole_stack(g)
	check(g.players[1]["leader_hp"] == leader_before - 2, "Arco Informe: 2 de dano no Líder inimigo")
	g.play_card(0, _give(g, 0, "arco_informe"), arco_target.uid)
	_resolve_whole_stack(g)
	check(arco_target.damage == 2, "Arco Informe: 2 de dano em uma unidade inimiga (%d)" % arco_target.damage)

	# Suspiro de Alívio: draws 1, then discards 1 of the player's choice (cost 3)
	g = _rich_game()
	var suspiro := _give(g, 0, "suspiro_de_alivio")
	var hand_before: int = g.players[0]["hand"].size()
	var graveyard_before: int = g.players[0]["graveyard"].size()
	check(CardDB.card("suspiro_de_alivio")["cost"] == 3, "Suspiro de Alívio: custa 3")
	g.play_card(0, suspiro, 0)
	_resolve_whole_stack(g)
	check(g.phase == "search" and g.pending_search.get("discard_hand", false), "Suspiro de Alívio: depois de comprar, pede o descarte")
	g.choose_search(0, int(g.pending_search["cards"][0]["uid"]))
	check(
		g.players[0]["hand"].size() == hand_before - 1,
		"Suspiro de Alívio: gasta a carta, compra 1 e descarta 1 (mão %d -> %d)" % [hand_before, g.players[0]["hand"].size()],
	)
	check(
		g.players[0]["graveyard"].size() == graveyard_before + 2,
		"Suspiro de Alívio: a própria carta e a descartada vão para o cemitério",
	)

	# Afrouxar as Amarras: spells in hand cost 1 less (never below 1); units and the deck are untouched
	g = _rich_game()
	var hand_big := Card.new(g._uid(), "t_nsp_cost4", 0, "hand")
	var hand_small := Card.new(g._uid(), "t_nsp_cost1", 0, "hand")
	var hand_unit := Card.new(g._uid(), "t_nsp_unit", 0, "hand")
	var deck_big := Card.new(g._uid(), "t_nsp_cost4", 0, "deck")
	g.players[0]["hand"].append_array([hand_big, hand_small, hand_unit])
	g.players[0]["deck"].append(deck_big)
	var unit_cost_before: int = g.cost_of(0, hand_unit.data(), hand_unit)
	g.play_card(0, _give(g, 0, "afrouxar_as_amarras"), 0)
	_resolve_whole_stack(g)
	check(g.cost_of(0, hand_big.data(), hand_big) == 3, "Afrouxar as Amarras: feitiço de custo 4 na mão passa a custar 3")
	check(g.cost_of(0, hand_small.data(), hand_small) == 1, "Afrouxar as Amarras: feitiço de custo 1 não cai abaixo de 1")
	check(g.cost_of(0, hand_unit.data(), hand_unit) == unit_cost_before, "Afrouxar as Amarras: unidade na mão não muda")
	check(g.cost_of(0, deck_big.data(), deck_big) == 4, "Afrouxar as Amarras: feitiço no deck não muda")

	# Pipoca Arcana: every 2nd spell its owner casts draws 1 (the opponent's spells do not count)
	g = _rich_game()
	_put(g, 0, "pipoca_arcana")
	hand_before = g.players[0]["hand"].size()
	g.play_card(0, _give(g, 0, "t_nsp_cost1"), 0)
	_resolve_whole_stack(g)
	check(g.players[0]["hand"].size() == hand_before, "Pipoca Arcana: o 1º feitiço não compra (mão %d)" % g.players[0]["hand"].size())
	g.play_card(0, _give(g, 0, "t_nsp_cost1"), 0)
	_resolve_whole_stack(g)
	check(
		g.players[0]["hand"].size() == hand_before + 1,
		"Pipoca Arcana: o 2º feitiço compra 1 (mão %d, esperado %d)" % [g.players[0]["hand"].size(), hand_before + 1],
	)

	# Desvelar o Arcano: looks at the top 4, must take a SPELL, which costs 1 less this turn
	g = _rich_game()
	var wanted_spell := Card.new(g._uid(), "t_nsp_cost3", 0, "deck")
	var far_spell := Card.new(g._uid(), "t_nsp_cost3", 0, "deck")
	var second_spell := Card.new(g._uid(), "t_nsp_cost4", 0, "deck")
	var filler: Array = []
	for i in 6:
		filler.append(Card.new(g._uid(), "t_nsp_unit", 0, "deck"))
	# the top of the deck is the BACK of the array: far_spell sits first, so it is beyond the 4 cards that are looked at
	g.players[0]["deck"] = [far_spell, filler[0], filler[1], filler[2], filler[3], second_spell, filler[4], wanted_spell]
	g.play_card(0, _give(g, 0, "desvelar_o_arcano"), 0)
	_resolve_whole_stack(g)
	check(g.phase == "search", "Desvelar o Arcano: abre a escolha entre as cartas do topo")
	var offered: Array = g.pending_search["cards"]
	check(
		offered.size() == 2,
		"Desvelar o Arcano: das 4 do topo, oferece só os 2 feitiços, não a unidade nem o que está fora do topo (%d)" % offered.size(),
	)
	var picked_uid := 0
	for entry in offered:
		if entry["card_id"] == "t_nsp_cost3":
			picked_uid = int(entry["uid"])
	check(picked_uid != 0, "Desvelar o Arcano: o feitiço aparece entre as 4 do topo")
	g.choose_search(0, picked_uid)
	var in_hand: Array = g.players[0]["hand"].filter(
		func(c: Card) -> bool:
			return c.uid == picked_uid,
	)
	check(
		in_hand.size() == 1 and g.cost_of(0, in_hand[0].data(), in_hand[0]) == 2,
		"Desvelar o Arcano: o feitiço escolhido vai para a mão e custa 1 a menos neste turno",
	)

	# a cost-1 spell may become free (no floor of 1), and the discount still ends with the turn
	g = _rich_game()
	var cheap_spell := Card.new(g._uid(), "t_nsp_cost1", 0, "deck")
	g.players[0]["deck"] = [cheap_spell]
	g.play_card(0, _give(g, 0, "desvelar_o_arcano"), 0)
	_resolve_whole_stack(g)
	g.choose_search(0, cheap_spell.uid)
	check(
		g.cost_of(0, cheap_spell.data(), cheap_spell) == 0,
		"Desvelar o Arcano: feitiço de custo 1 fica grátis (custo %d)" % g.cost_of(0, cheap_spell.data(), cheap_spell),
	)


func _test_mali_and_ottilia() -> void:
	_tspell("t_mali_hit", "instantaneo", [{ "trigger": "on_play", "action": "damage", "target": "enemy_leader", "amount": 2 }])
	_tspell("t_mali_aim", "instantaneo", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])
	_tspell("t_mali_draw", "instantaneo", [{ "trigger": "on_play", "action": "draw", "target": "none", "amount": 1 }])
	_tspell("t_mali_plain", "instantaneo", [])
	_tspell("t_mali_cost1", "instantaneo", [])
	CardDB.data()["cards"]["t_mali_cost1"]["cost"] = 1
	CardDB.data()["cards"]["t_mali_hit"]["cost"] = 3
	_tcard("t_mali_foe", 1, 9, [])
	_tcard("t_mali_side", 1, 9, [])
	_tcard("t_mali_deck_unit", 1, 1, [])

	# Ao Entrar: spells in the HAND cost 1 less, never below 1; the deck, units and cost-0 spells are untouched
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var hand_spell := Card.new(g._uid(), "t_mali_hit", p, "hand")
	var hand_cheap := Card.new(g._uid(), "t_mali_cost1", p, "hand")
	var hand_free := Card.new(g._uid(), "t_mali_plain", p, "hand")
	var hand_unit := Card.new(g._uid(), "t_mali_deck_unit", p, "hand")
	var deck_spell := Card.new(g._uid(), "t_mali_hit", p, "deck")
	g.players[p]["hand"] = [hand_spell, hand_cheap, hand_free, hand_unit]
	g.players[p]["deck"] = [deck_spell]
	var before_unit: int = g.cost_of(p, hand_unit.data(), hand_unit)
	_put(g, p, "mali_magarc")
	check(
		g.cost_of(p, hand_spell.data(), hand_spell) == 2,
		"Mali: feitiço na mão custa 1 a menos (%d)" % g.cost_of(p, hand_spell.data(), hand_spell),
	)
	check(
		g.cost_of(p, deck_spell.data(), deck_spell) == 3,
		"Mali: feitiço no deck NÃO é afetado (%d)" % g.cost_of(p, deck_spell.data(), deck_spell),
	)
	check(g.cost_of(p, hand_cheap.data(), hand_cheap) == 1, "Mali: feitiço de custo 1 não cai abaixo de 1")
	check(g.cost_of(p, hand_free.data(), hand_free) == 0, "Mali: feitiço de custo 0 continua em 0 (nunca é encarecido)")
	check(g.cost_of(p, hand_unit.data(), hand_unit) == before_unit, "Mali: unidade na mão não é afetada")
	g._draw(p, 1)
	check(
		g.players[p]["hand"].has(deck_spell) and g.cost_of(p, deck_spell.data(), deck_spell) == 3,
		"Mali: feitiço comprado depois de Mali entrar vem sem desconto",
	)
	# a second Mali (bounce/revive/another copy) only discounts what is in hand at that moment, stacking on the hand copies
	_put(g, p, "mali_magarc")
	check(
		g.cost_of(p, hand_spell.data(), hand_spell) == 1,
		"Mali: segunda entrada desconta de novo só o que está na mão (%d)" % g.cost_of(p, hand_spell.data(), hand_spell),
	)
	check(
		g.cost_of(p, deck_spell.data(), deck_spell) == 2,
		"Mali: a segunda entrada alcança o feitiço agora na mão (%d)" % g.cost_of(p, deck_spell.data(), deck_spell),
	)

	# Condicional: every 2nd spell of EACH side (separate counts) gives +1 Ataque (permanent) AND Escudo Mágico until the end of the turn
	var g2 := _new_game()
	_quiet(g2)
	var caster: int = g2.active
	var owner: int = 1 - caster
	g2.players[caster]["momentum"] = 10 # t_mali_hit costs 3 and _quiet zeroes the pool
	var mali := _put(g2, owner, "mali_magarc")
	var attack_before: int = g2.atk_of(mali)
	check(not mali.magic_shield, "Mali: começa sem Escudo Mágico")
	_cast_and_resolve(g2, caster, "t_mali_hit", GameState.LEADER_UID[owner])
	check(
		g2.atk_of(mali) == attack_before and not mali.magic_shield,
		"Mali: o 1º feitiço do oponente não dá nada (conta 1/2) (%d)" % g2.atk_of(mali),
	)
	_cast_and_resolve(g2, caster, "t_mali_plain")
	check(
		g2.atk_of(mali) == attack_before + 1 and mali.magic_shield,
		"Mali: o 2º feitiço do oponente dá +1 de Ataque e Escudo Mágico juntos (%d)" % g2.atk_of(mali),
	)
	_cast_and_resolve(g2, caster, "t_mali_plain") # leaves the opponent's count at 1/2 for the separation check below
	check(
		g2.atk_of(mali) == attack_before + 1 and mali.magic_shield,
		"Mali: a contagem recomeça (3º feitiço não dá Ataque) e o escudo segue até o fim do turno",
	)
	_next_turn(g2)
	check(not mali.magic_shield and g2.atk_of(mali) == attack_before + 1, "Mali: o Escudo Mágico some no fim do turno e o Ataque fica")
	var mali_attack_now: int = g2.atk_of(mali)
	_cast_and_resolve(g2, owner, "t_mali_plain")
	check(
		g2.atk_of(mali) == mali_attack_now and not mali.magic_shield,
		"Mali: o 1º feitiço do próprio dono não dá nada, e não completa a contagem do oponente (%d)" % g2.atk_of(mali),
	)
	_cast_and_resolve(g2, owner, "t_mali_plain")
	check(
		g2.atk_of(mali) == mali_attack_now + 1 and mali.magic_shield,
		"Mali: o 2º feitiço do próprio dono completa a contagem própria: +1 de Ataque e Escudo Mágico (%d)" % g2.atk_of(mali),
	)

	# UI counters: one live "N/2" per every_n_events effect, in the card's order (own spells, then the opponent's)
	var counters_now: Array = mali.event_counters()
	check(
		counters_now.size() == 2 and counters_now[0]["scope"] == "ally" and counters_now[1]["scope"] == "enemy",
		"Mali: expõe duas contagens para a interface (suas, do oponente)",
	)
	check(
		int(counters_now[0]["count"]) == 0 and int(counters_now[1]["count"]) == 1 and int(counters_now[0]["goal"]) == 2,
		"Mali: as contagens mostram 0/2 (suas, recém completada) e 1/2 (oponente) (%s)" % str(counters_now),
	)
	_cast_and_resolve(g2, owner, "t_mali_plain")
	check(
		int(mali.event_counters()[0]["count"]) == 1 and int(mali.event_counters()[1]["count"]) == 1,
		"Mali: um feitiço seu sobe só a contagem dele (1/2 · 1/2)",
	)

	# Timing: the trigger is queued when the spell is cast, but it only resolves AFTER the spell leaves the stack. So the
	# 2nd spell of a pair, even aimed at Mali, still hits him (no immortal Mali: the opponent can remove him with a spell);
	# the shield he gains then blocks the NEXT targeted spell of the turn.
	var g_timing := _new_game()
	_quiet(g_timing)
	var timing_caster: int = g_timing.active
	var timing_mali := _put(g_timing, 1 - timing_caster, "mali_magarc")
	_cast_and_resolve(g_timing, timing_caster, "t_mali_aim", timing_mali.uid)
	check(
		timing_mali.damage == 1 and not timing_mali.magic_shield,
		"Mali: o 1º feitiço que o mira o atinge e ainda não há escudo (dano %d)" % timing_mali.damage,
	)
	_cast_and_resolve(g_timing, timing_caster, "t_mali_aim", timing_mali.uid)
	check(
		timing_mali.damage == 2 and timing_mali.magic_shield,
		"Mali: o 2º feitiço ainda o atinge e só depois ele ganha o escudo (dano %d)" % timing_mali.damage,
	)
	_cast_and_resolve(g_timing, timing_caster, "t_mali_aim", timing_mali.uid)
	check(
		timing_mali.damage == 2 and not timing_mali.magic_shield,
		"Mali: o 3º feitiço mirado é anulado e consome o escudo (dano %d)" % timing_mali.damage,
	)

	# Transformar (4): vira a forma Primordial 4/7 com Voo
	var g3 := _new_game()
	_quiet(g3)
	var q: int = g3.active
	var mali3 := _put(g3, q, "mali_magarc")
	g3.players[q]["momentum"] = 6
	check(g3.can_transform(q, mali3.uid), "Mali: pode se transformar com 4 de Momentum")
	g3.transform(q, mali3.uid)
	_resolve_stack(g3)
	check(
		mali3.card_id == "mali_magarc_primordial" and g3.atk_of(mali3) == 4 and g3.hp_left(mali3) == 7 and mali3.has_kw("voo"),
		"Mali Primordial: 4/7 com Voo",
	)
	check(CardDB.card("mali_magarc_primordial").get("transform_only", false), "Mali Primordial: só existe pela transformação")
	check(mali3.event_counters().size() == 2, "Mali Primordial: também expõe as duas contagens")

	# Primordial: the Condicional mirrors Mali's exactly (every 2nd spell of each side: +1 Ataque and Escudo Mágico this turn)
	var g_mirror := _new_game()
	_quiet(g_mirror)
	var mirror_caster: int = g_mirror.active
	var mirror_owner: int = 1 - mirror_caster
	g_mirror.players[mirror_caster]["momentum"] = 10
	g_mirror.players[mirror_owner]["momentum"] = 10
	var mirror_form := _put(g_mirror, mirror_owner, "mali_magarc_primordial")
	var mirror_attack: int = g_mirror.atk_of(mirror_form)
	_cast_and_resolve(g_mirror, mirror_caster, "t_mali_plain")
	check(
		g_mirror.atk_of(mirror_form) == mirror_attack and not mirror_form.magic_shield,
		"Primordial: o 1º feitiço do oponente não dá nada (conta 1/2)",
	)
	_cast_and_resolve(g_mirror, mirror_caster, "t_mali_plain")
	check(
		g_mirror.atk_of(mirror_form) == mirror_attack + 1 and mirror_form.magic_shield,
		"Primordial: o 2º feitiço do oponente dá +1 de Ataque e Escudo Mágico (%d)" % g_mirror.atk_of(mirror_form),
	)
	_next_turn(g_mirror)
	_cast_and_resolve(g_mirror, mirror_owner, "t_mali_plain")
	check(
		g_mirror.atk_of(mirror_form) == mirror_attack + 1 and not mirror_form.magic_shield,
		"Primordial: o escudo do turno anterior sumiu e o 1º feitiço do dono não dá nada",
	)
	_cast_and_resolve(g_mirror, mirror_owner, "t_mali_plain")
	check(
		g_mirror.atk_of(mirror_form) == mirror_attack + 2 and mirror_form.magic_shield,
		"Primordial: o 2º feitiço do dono dá +1 de Ataque e escudo, com contagem separada (%d)" % g_mirror.atk_of(mirror_form),
	)

	# Transformar zera as contagens (as chaves são por índice de efeito e mudam de dono na carta nova)
	var g_carry := _new_game()
	_quiet(g_carry)
	var carry_owner: int = g_carry.active
	g_carry.players[carry_owner]["momentum"] = 10
	var carry_mali := _put(g_carry, carry_owner, "mali_magarc")
	_cast_and_resolve(g_carry, carry_owner, "t_mali_plain")
	check(int(carry_mali.event_counters()[0]["count"]) == 1, "Mali: 1/2 antes de transformar")
	g_carry.transform(carry_owner, carry_mali.uid)
	_resolve_stack(g_carry)
	check(
		carry_mali.card_id == "mali_magarc_primordial" and int(carry_mali.event_counters()[0]["count"]) == 0
		and int(carry_mali.event_counters()[1]["count"]) == 0,
		"Mali: transformar zera as contagens de feitiços",
	)

	# Transformar herda o que há de bom: bônus permanentes de Ataque/Vida e palavras-chave concedidas; debuffs não
	var g_inherit := _new_game()
	_quiet(g_inherit)
	var inherit_owner: int = g_inherit.active
	g_inherit.players[inherit_owner]["momentum"] = 10
	var inherit_mali := _put(g_inherit, inherit_owner, "mali_magarc")
	inherit_mali.atk += 3 # buff permanente ganho no campo
	inherit_mali.hp += 2
	inherit_mali.keywords.append("rapidez") # palavra-chave concedida
	g_inherit.transform(inherit_owner, inherit_mali.uid)
	_resolve_stack(g_inherit)
	check(
		inherit_mali.card_id == "mali_magarc_primordial" and inherit_mali.atk == 7 and inherit_mali.hp == 9,
		"Transformar: a forma nova herda os buffs permanentes (%d/%d, esperado 7/9)" % [inherit_mali.atk, inherit_mali.hp],
	)
	check(
		inherit_mali.keywords.has("rapidez") and inherit_mali.keywords.has("voo"),
		"Transformar: herda a palavra-chave concedida e mantém as da forma nova",
	)

	var g_debuff := _new_game()
	_quiet(g_debuff)
	var debuff_owner: int = g_debuff.active
	g_debuff.players[debuff_owner]["momentum"] = 10
	var debuff_mali := _put(g_debuff, debuff_owner, "mali_magarc")
	debuff_mali.atk -= 1 # debuff permanente: não é herdado
	g_debuff.transform(debuff_owner, debuff_mali.uid)
	_resolve_stack(g_debuff)
	check(debuff_mali.atk == 4, "Transformar: debuff permanente não é herdado (%d, esperado 4)" % debuff_mali.atk)

	# Eco: Ao Ativar arma; o próximo feitiço do dono é lançado de novo com o mesmo alvo
	var g4 := _new_game()
	_quiet(g4)
	var r: int = g4.active
	var o: int = 1 - r
	var primordial := _put(g4, r, "mali_magarc_primordial")
	_put(g4, o, "t_mali_foe")
	g4.players[r]["momentum"] = 8
	var attack_start: int = g4.atk_of(primordial)
	check(g4.can_activate(r, primordial.uid), "Mali Primordial: pode ativar o eco")
	g4.activate(r, primordial.uid)
	_resolve_stack(g4)
	check(primordial.exhausted, "Mali Primordial: ativar exaure")
	check(int(g4.players[r]["spell_echo_source"]) != 0, "Mali Primordial: o eco fica armado")
	var life_before: int = g4.players[o]["leader_hp"]
	var graveyard_before: int = g4.players[r]["graveyard"].size()
	var uid_hit := _give(g4, r, "t_mali_hit")
	g4.play_card(r, uid_hit, GameState.LEADER_UID[o])
	_resolve_stack(g4)
	check(
		g4.players[o]["leader_hp"] == life_before - 4,
		"Eco: o feitiço de 2 de dano é lançado duas vezes (%d)" % (life_before - g4.players[o]["leader_hp"]),
	)
	check(g4.players[r]["graveyard"].size() == graveyard_before + 1, "Eco: só o original vai ao cemitério")
	check(int(g4.players[r]["spell_echo_source"]) == 0, "Eco: depois de usado, não fica armado")
	check(
		g4.atk_of(primordial) == attack_start + 1,
		"Eco: o eco conta como um lançamento (original + eco = 2 feitiços = +1 de Ataque) (%d)"
		% (g4.atk_of(primordial) - attack_start),
	)
	life_before = g4.players[o]["leader_hp"]
	_cast_and_resolve(g4, r, "t_mali_hit", GameState.LEADER_UID[o])
	check(g4.players[o]["leader_hp"] == life_before - 2, "Eco: o feitiço seguinte, sem eco armado, causa o dano normal")

	# Eco: alvo morto no original = o eco falha sozinho e não escolhe outro alvo
	var g5 := _new_game()
	_quiet(g5)
	var s: int = g5.active
	var t: int = 1 - s
	var echo_unit := _put(g5, s, "mali_magarc_primordial")
	var weak := _put(g5, t, "t_mali_side")
	weak.hp = 1
	var bystander := _put(g5, t, "t_mali_foe")
	g5.players[s]["momentum"] = 8
	g5.activate(s, echo_unit.uid)
	_resolve_stack(g5)
	var uid_aim := _give(g5, s, "t_mali_aim")
	g5.play_card(s, uid_aim, weak.uid)
	_resolve_stack(g5)
	check(
		g5.find_unit(weak.uid) == null and g5.find_unit(bystander.uid) != null and bystander.damage == 0,
		"Eco: alvo morto no original, o eco falha e não bate em outro alvo",
	)

	# Eco: armar duas vezes não acumula
	var g6 := _new_game()
	_quiet(g6)
	var u: int = g6.active
	var v: int = 1 - u
	var echoer := _put(g6, u, "mali_magarc_primordial")
	g6.players[u]["momentum"] = 8
	g6.activate(u, echoer.uid)
	_resolve_stack(g6)
	echoer.exhausted = false
	g6.activate(u, echoer.uid)
	_resolve_stack(g6)
	var hp_before: int = g6.players[v]["leader_hp"]
	_cast_and_resolve(g6, u, "t_mali_hit", GameState.LEADER_UID[v])
	check(
		g6.players[v]["leader_hp"] == hp_before - 4,
		"Eco: armar duas vezes continua sendo um eco só (%d)" % (hp_before - g6.players[v]["leader_hp"]),
	)

	# Ottilia Varnholt: +1 de dano e +1 de compra nos feitiços que já causam dano / compram, se o deck for só feitiços
	var g7 := _new_game()
	_quiet(g7)
	var w: int = g7.active
	var x: int = 1 - w
	g7.players[w]["momentum"] = 20 # t_mali_hit costs 3 and _quiet zeroes the pool
	_put(g7, w, "ottilia_varnholt")
	g7.players[w]["deck"] = []
	for i in 8:
		g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))
	g7.players[w]["hand"] = []
	var leader_before: int = g7.players[x]["leader_hp"]
	_cast_and_resolve(g7, w, "t_mali_hit", GameState.LEADER_UID[x])
	check(
		g7.players[x]["leader_hp"] == leader_before - 3,
		"Ottilia: deck sem unidades, feitiço de 2 de dano causa 3 (%d)" % (leader_before - g7.players[x]["leader_hp"]),
	)
	var hand_before: int = g7.players[w]["hand"].size()
	_cast_and_resolve(g7, w, "t_mali_draw")
	check(
		g7.players[w]["hand"].size() == hand_before + 2,
		"Ottilia: feitiço que compra 1 compra 2 (%d)" % (g7.players[w]["hand"].size() - hand_before),
	)
	var hand_after_draw: int = g7.players[w]["hand"].size()
	_cast_and_resolve(g7, w, "t_mali_plain")
	check(g7.players[w]["hand"].size() == hand_after_draw, "Ottilia: feitiço sem dano nem compra não muda")

	# a unit's own damage is not a spell: no bonus
	_tcard("t_ottilia_pinger", 1, 3, [{ "trigger": "on_enter", "action": "damage", "target": "enemy_leader", "amount": 1 }])
	leader_before = g7.players[x]["leader_hp"]
	_put(g7, w, "t_ottilia_pinger")
	check(g7.players[x]["leader_hp"] == leader_before - 1, "Ottilia: dano de unidade não é ampliado")

	# mais do que o dobro: com 1 unidade e 3 feitiços no deck vale; com 1 unidade e 2 feitiços (só o dobro), não; recontado a cada vez
	g7.players[w]["deck"] = [Card.new(g7._uid(), "t_mali_deck_unit", w, "deck")]
	for i in 3:
		g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))
	check(g7.spell_amplifier_bonus(w, "damage") == 1, "Ottilia: 3 feitiços para 1 unidade no deck ativa o bônus")
	g7.players[w]["deck"].pop_back()
	check(g7.spell_amplifier_bonus(w, "damage") == 0, "Ottilia: 2 feitiços para 1 unidade (exatamente o dobro) não ativa")
	leader_before = g7.players[x]["leader_hp"]
	_cast_and_resolve(g7, w, "t_mali_hit", GameState.LEADER_UID[x])
	check(g7.players[x]["leader_hp"] == leader_before - 2, "Ottilia: com a condição falsa o feitiço causa o dano normal")
	g7.players[w]["deck"] = []
	check(
		g7.spell_amplifier_bonus(w, "damage") == 1 and g7.spell_amplifier_bonus(w, "draw") == 1,
		"Ottilia: deck vazio conta como 0 unidades",
	)
	# o texto da carta marca os números amplificados como "*N*"
	var amplified := { "damage": 1, "draw": 1 }
	check(g7.live_text_bonuses(w, CardDB.card("t_mali_hit")) == amplified, "Ottilia: feitiço recebe os bônus ativos para o texto")
	check(g7.live_text_bonuses(w, CardDB.card("t_ottilia_pinger")).is_empty(), "Ottilia: só feitiços mostram números amplificados")
	check(
		CardView.fill_live_numbers("Causa 3 de dano a uma unidade inimiga à sua escolha.", 1, amplified)
		== "Causa *4* de dano a uma unidade inimiga à sua escolha.",
		"Texto: dano amplificado aparece como *N*",
	)
	check(
		CardView.fill_live_numbers("Você compra 2 cartas.", 1, amplified) == "Você compra *3* cartas.",
		"Texto: compra amplificada aparece como *N*",
	)
	check(
		CardView.fill_live_numbers("Seu Líder sofre 3 de dano; você compra 2 cartas.", 1, amplified)
		== "Seu Líder sofre *4* de dano; você compra *3* cartas.",
		"Texto: dano e compra juntos",
	)
	check(
		CardView.fill_live_numbers("Causa 2 de dano a uma unidade. Se ela estiver Congelada, causa 4.", 1, amplified)
		== "Causa *3* de dano a uma unidade. Se ela estiver Congelada, causa *5*.",
		"Texto: a variante condicional também sobe",
	)
	check(
		CardView.fill_live_numbers("Causa 3 de dano a uma unidade, ou 5 se ela estiver Atordoada.", 1, amplified)
		== "Causa *4* de dano a uma unidade, ou *6* se ela estiver Atordoada.",
		"Texto: 'ou N se' também sobe",
	)
	check(
		CardView.fill_live_numbers("Causa 3 de dano e 2 às unidades adjacentes a ela.", 1, amplified)
		== "Causa *4* de dano e *3* às unidades adjacentes a ela.",
		"Texto: dano às adjacentes também sobe",
	)
	check(
		CardView.fill_live_numbers("Causa 1 de dano ao Líder inimigo para cada Momentum.", 1, amplified)
		== "Causa 1 de dano ao Líder inimigo para cada Momentum.",
		"Texto: dano 'para cada' fica como impresso",
	)
	check(CardView.fill_live_numbers("Você compra 2 cartas.", 1, { }) == "Você compra 2 cartas.", "Texto: sem bônus nada muda")

	# outra cópia da própria Ottilia no deck conta como unidade: só mais do que o dobro de feitiços ativa (a via do "0" fica desligada)
	g7.players[w]["deck"] = [Card.new(g7._uid(), "ottilia_varnholt", w, "deck")]
	g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))
	g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))
	check(g7.spell_amplifier_bonus(w, "damage") == 0, "Ottilia: outra cópia dela no deck conta como unidade (2 feitiços não bastam)")
	g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))
	check(g7.spell_amplifier_bonus(w, "damage") == 1, "Ottilia: com outra cópia dela no deck, 3 feitiços ativam (mais do que o dobro)")

	# 2 unidades: 4 feitiços (o dobro) não ativa, 5 feitiços ativa
	g7.players[w]["deck"] = [Card.new(g7._uid(), "t_mali_deck_unit", w, "deck"), Card.new(g7._uid(), "t_mali_deck_unit", w, "deck")]
	for i in 4:
		g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))
	check(g7.spell_amplifier_bonus(w, "damage") == 0, "Ottilia: 4 feitiços para 2 unidades (exatamente o dobro) não ativa")
	g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))
	check(g7.spell_amplifier_bonus(w, "damage") == 1, "Ottilia: 5 feitiços para 2 unidades ativa")
	g7.players[w]["deck"] = [Card.new(g7._uid(), "ottilia_varnholt", w, "deck")]
	for i in 3:
		g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))

	# indicador na carta/overlay: constant_conditions_of diz se a condição vale agora e mostra as contagens do deck
	var ottilia_on_board: Card = null
	for board_card: Card in g7.players[w]["board"]:
		if board_card.card_id == "ottilia_varnholt":
			ottilia_on_board = board_card
	check(ottilia_on_board != null, "Ottilia: (teste) ela está no campo")
	if ottilia_on_board != null:
		var status_on: Array = g7.constant_conditions_of(ottilia_on_board)
		check(
			status_on.size() == 1 and bool(status_on[0]["holds"])
			and int(status_on[0]["units"]) == 1 and int(status_on[0]["spells"]) == 3,
			"Ottilia: indicador ATIVA com 1 unidade e 3 feitiços no deck",
		)
		g7.players[w]["deck"].pop_back()
		var status_off: Array = g7.constant_conditions_of(ottilia_on_board)
		check(
			not bool(status_off[0]["holds"]) and int(status_off[0]["needed_spells"]) == 3,
			"Ottilia: indicador INATIVA com 2 feitiços e 1 unidade (precisa de 3)",
		)
		g7.players[w]["deck"].append(Card.new(g7._uid(), "t_mali_plain", w, "deck"))
		check(bool(g7.constant_conditions_of(ottilia_on_board)[0]["holds"]), "Ottilia: o indicador volta a ATIVA ao recontar o deck")
	var plain_unit := _put(g7, x, "t_mali_foe")
	check(g7.constant_conditions_of(plain_unit).is_empty(), "Ottilia: carta sem Constante de condição não tem indicador")

	# dano nos vizinhos também sobe
	_tspell(
		"t_mali_splash",
		"instantaneo",
		[{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1, "adjacent_amount": 1 }],
	)
	var left := _put(g7, x, "t_mali_side")
	var middle := _put(g7, x, "t_mali_foe")
	var right := _put(g7, x, "t_mali_side")
	var splash_uid := _give(g7, w, "t_mali_splash")
	g7.play_card(w, splash_uid, middle.uid)
	_resolve_stack(g7)
	check(
		middle.damage == 2 and left.damage == 2 and right.damage == 2,
		"Ottilia: o dano nos vizinhos também ganha +1 (%d/%d/%d)" % [left.damage, middle.damage, right.damage],
	)


## Cornélia Aldrovane: Ao Entrar taxes 1 card of the opponent's hand (+2 while it stays there), Ao Ativar sacrifices an ally
## to banish an enemy, and the Constante makes the opponent's spells cost 1 more.
## Set 2 Natureza "canil" (USNACOM dogs that hunt magic users): Rex Farejador, Gavião de Vigília, Adestradora Regina Tavares,
## Hank Coleira-Dura, Brutus Vigia-De-Ferro, Alcateia de Esquina and Rinha Clandestina.
func _test_natureza_canil() -> void:
	_tcard("t_nat_human", 1, 9, [])
	_tcard("t_nat_foe", 1, 9, [])
	_tspell("t_nat_spell", "instantaneo", [])

	# Rex Farejador: Ao Entrar looks at the opponent's hand and offers only SPELLS; the chosen one costs 1 more
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var foe_player: int = 1 - p
	var fireball := Card.new(g._uid(), "bola_de_fogo", foe_player, "hand")
	var skeleton := Card.new(g._uid(), "esqueleto_guerreiro", foe_player, "hand")
	g.players[foe_player]["hand"] = [fireball, skeleton]
	var fireball_cost: int = g.cost_of(foe_player, fireball.data(), fireball)
	var skeleton_cost: int = g.cost_of(foe_player, skeleton.data(), skeleton)
	g._summon(p, Card.new(g._uid(), "rex_farejador", p), false, 0)
	_run_queued_enters_now(g)
	g.flush_events()
	check(g.phase == "search" and g.pending_search.get("hand_bottom", false), "Rex Farejador: Ao Entrar abre a mão do oponente")
	var rex_offered: Array = g.pending_search["cards"]
	check(
		rex_offered.size() == 1 and int(rex_offered[0]["uid"]) == fireball.uid,
		"Rex Farejador: só o feitiço é oferecido, a unidade não (%d cartas)" % rex_offered.size(),
	)
	g.choose_search(p, fireball.uid)
	check(
		g.cost_of(foe_player, fireball.data(), fireball) == fireball_cost + 1,
		"Rex Farejador: o feitiço escolhido custa 1 a mais (%d)" % g.cost_of(foe_player, fireball.data(), fireball),
	)
	check(g.cost_of(foe_player, skeleton.data(), skeleton) == skeleton_cost, "Rex Farejador: a unidade do oponente não é afetada")

	# Gavião de Vigília: Ao Desafiar strips the Escudo Mágico of the challenged unit
	g = _new_game()
	_quiet(g)
	var hawk := _put(g, 0, "gaviao_de_vigilia")
	var shielded := _put(g, 1, "t_nat_foe")
	shielded.exhausted = true
	shielded.magic_shield = true
	_hit(g, hawk, shielded.uid)
	check(not shielded.magic_shield, "Gavião de Vigília: a unidade desafiada perde o Escudo Mágico")

	# Adestradora Regina Tavares: allied Feras get Ímpeto and Vigilância; she and non-Feras do not
	g = _new_game()
	_quiet(g)
	var trainer := _put(g, 0, "adestradora_regina_tavares")
	var dog := _put(g, 0, "cao_k9")
	var human := _put(g, 0, "t_nat_human")
	var dog_keywords: Array = g.keyword_aura_of(dog)
	check(dog_keywords.has("impeto") and dog_keywords.has("vigilancia"), "Regina: uma Fera aliada recebe Ímpeto e Vigilância")
	check(g.keyword_aura_of(human).is_empty(), "Regina: unidade que não é Fera não recebe nada")
	check(g.keyword_aura_of(trainer).is_empty(), "Regina: ela mesma não se concede nada")

	# Alcateia de Esquina: +1/+2 permanent only on allied Cães
	g.players[0]["momentum"] = 10
	var human_atk: int = human.atk_total()
	var dog_atk: int = dog.atk_total()
	g.play_card(0, _give(g, 0, "alcateia_de_esquina"), 0)
	_resolve_whole_stack(g)
	check(
		dog.atk_total() == dog_atk + 1 and dog.hp_total() == 3,
		"Alcateia de Esquina: o Cão aliado ganha +1/+2 (%d/%d)" % [dog.atk_total(), dog.hp_total()],
	)
	check(human.atk_total() == human_atk, "Alcateia de Esquina: quem não é Cão não ganha nada")

	# Rinha Clandestina: an allied Fera and an enemy unit fight (both take damage); a non-Fera cannot be the fighter
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var fighter := _put(g, 0, "cao_k9") # 2/1
	var not_a_dog := _put(g, 0, "t_nat_human")
	var victim := _put(g, 1, "t_nat_foe") # 1/9
	var rinha_uid := _give(g, 0, "rinha_clandestina")
	check(g.play_card(0, rinha_uid, not_a_dog.uid, victim.uid).is_empty(), "Rinha Clandestina: quem não é Fera não pode lutar")
	g.play_card(0, rinha_uid, fighter.uid, victim.uid)
	_resolve_whole_stack(g)
	check(
		victim.damage == 2 and fighter.damage == 1,
		"Rinha Clandestina: cada um causa dano igual ao seu Ataque (inimigo %d, Fera %d)" % [victim.damage, fighter.damage],
	)

	# Hank Coleira-Dura: Ao Entrar summons 2 Cães K9; each enemy spell buffs a random allied Fera +1/+1
	g = _new_game()
	_quiet(g)
	var hank := _put(g, 0, "hank_coleira_dura")
	# the two Cães K9 have Provocação, so each asks "enter tapped?": answer no, as a player would
	for guard in 4:
		if g.phase == "enter_tapped":
			g.choose_enter_tapped(g.decider(), false)
	g.pending_tap.clear()
	var dogs: Array = g.players[0]["board"].filter(
		func(c: Card) -> bool:
			return c.card_id == "cao_k9",
	)
	check(dogs.size() == 2, "Hank: invoca 2 Cães K9 (%d)" % dogs.size())
	check(hank.card_id == "hank_coleira_dura" and g.find_unit(hank.uid) != null, "Hank: continua em campo")
	g.end_turn(0)
	check(g.active == 1, "Hank: turno passou para o oponente")
	g.play_card(1, _give(g, 1, "t_nat_spell"), 0)
	_resolve_whole_stack(g)
	var total_atk := 0
	for d: Card in dogs:
		total_atk += d.atk_total()
	check(total_atk == 5, "Hank: feitiço do oponente dá +1/+1 a UMA Fera aliada (ataque somado %d, esperado 5)" % total_atk)


## Wendell Comportão (Fluxo): Ao Entrar pode mandar 1 carta da própria mão ao fundo do deck e, se mandou, compra 1.
func _test_wendell() -> void:
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var kept := Card.new(g._uid(), "esqueleto_guerreiro", p, "hand")
	var sent := Card.new(g._uid(), "bola_de_fogo", p, "hand")
	g.players[p]["hand"] = [kept, sent]
	var deck_before: int = g.players[p]["deck"].size()
	g._summon(p, Card.new(g._uid(), "wendell_comportao", p), false, 0)
	_run_queued_enters_now(g)
	g.flush_events()
	check(g.phase == "search" and g.pending_search.get("own_hand_bottom", false), "Wendell: Ao Entrar abre a escolha na própria mão")
	check(g.pending_search["cards"].size() == 2, "Wendell: as duas cartas da mão são oferecidas")
	g.choose_search(p, sent.uid)
	check(g.players[p]["deck"][0] == sent, "Wendell: a carta escolhida vai para o FUNDO do deck")
	check(
		not g.players[p]["hand"].has(sent) and g.players[p]["hand"].has(kept) and g.players[p]["hand"].size() == 2,
		"Wendell: a carta sai da mão e uma nova é comprada (mão %d)" % g.players[p]["hand"].size(),
	)
	check(
		g.players[p]["deck"].size() == deck_before,
		"Wendell: o deck ganha 1 e perde 1 (%d -> %d)" % [deck_before, g.players[p]["deck"].size()],
	)
	check(g.phase != "search", "Wendell: a escolha termina")

	# recusar (uid 0) não custa nada e não compra
	g = _new_game()
	_quiet(g)
	p = g.active
	var only := Card.new(g._uid(), "esqueleto_guerreiro", p, "hand")
	g.players[p]["hand"] = [only]
	var deck_declined: int = g.players[p]["deck"].size()
	g._summon(p, Card.new(g._uid(), "wendell_comportao", p), false, 0)
	_run_queued_enters_now(g)
	g.flush_events()
	g.choose_search(p, 0)
	check(
		g.players[p]["hand"] == [only] and g.players[p]["deck"].size() == deck_declined,
		"Wendell: recusar não move nem compra carta",
	)

	# mão vazia: nada acontece
	g = _new_game()
	_quiet(g)
	p = g.active
	g.players[p]["hand"] = []
	var deck_empty_hand: int = g.players[p]["deck"].size()
	g._summon(p, Card.new(g._uid(), "wendell_comportao", p), false, 0)
	_run_queued_enters_now(g)
	g.flush_events()
	check(
		g.phase != "search" and g.players[p]["hand"].is_empty() and g.players[p]["deck"].size() == deck_empty_hand,
		"Wendell: com a mão vazia nada acontece",
	)


## Bruce (Fluxo): Ao Entrar rouba uma unidade inimiga até o fim do turno ("take_control").
func _test_bruce() -> void:
	_tcard("t_bruce_victim", 2, 4, [])
	_tcard("t_bruce_filler", 1, 1, [])
	# rouba, a unidade pode atacar na hora e volta para o dono no fim do turno
	var g := _new_game()
	_quiet(g)
	var victim := _put(g, 1, "t_bruce_victim")
	victim.exhausted = true # estava virada: o novo dono a desvira
	g.players[0]["momentum"] = 10
	_play_aimed(g, 0, "bruce", victim.uid)
	check(
		g.players[0]["board"].has(victim) and not g.players[1]["board"].has(victim),
		"Bruce: a unidade inimiga passa para o campo de quem jogou",
	)
	check(
		victim.owner == 0 and victim.home_owner == 1,
		"Bruce: controlador %d, dono de verdade %d" % [victim.owner, victim.home_owner],
	)
	check(not victim.exhausted and not victim.sick, "Bruce: a unidade roubada vem desvirada e pronta para atacar")
	check(g.slots_used(1) == 1, "Bruce: o espaço da vítima continua reservado (%d)" % g.slots_used(1))
	_hit(g, victim)
	check(victim.exhausted, "Bruce: a unidade roubada atacou")
	g.end_turn(0)
	check(
		g.players[1]["board"].has(victim) and not g.players[0]["board"].has(victim),
		"Bruce: no fim do turno ela volta para o campo do dono",
	)
	check(victim.owner == 1 and victim.home_owner == -1, "Bruce: dono restaurado")
	# Ao Entrar da unidade roubada não dispara de novo (ela não foi invocada)
	# morrer sob controle alheio: vai para o cemitério do dono de verdade
	var g_die := _new_game()
	_quiet(g_die)
	var doomed := _put(g_die, 1, "t_bruce_victim")
	g_die.players[0]["momentum"] = 10
	_play_aimed(g_die, 0, "bruce", doomed.uid)
	doomed.damage = 99
	g_die.check_state()
	check(
		g_die.players[1]["graveyard"].has(doomed) and not g_die.players[0]["graveyard"].has(doomed),
		"Bruce: a roubada que morre vai para o cemitério do dono de verdade",
	)
	check(doomed.owner == 1 and doomed.home_owner == -1, "Bruce: dono restaurado depois de morrer")
	check(
		g_die.slots_used(1) == 0 and g_die.slots_used(0) == 1,
		"Bruce: sem reserva sobrando depois da morte (%d/%d)" % [g_die.slots_used(0), g_die.slots_used(1)],
	)
	# devolver à mão: vai para a mão do dono de verdade
	var g_hand := _new_game()
	_quiet(g_hand)
	var bounced := _put(g_hand, 1, "t_bruce_victim")
	g_hand.players[0]["momentum"] = 10
	_play_aimed(g_hand, 0, "bruce", bounced.uid)
	g_hand.return_to_hand(bounced)
	check(
		g_hand.players[1]["hand"].has(bounced) and not g_hand.players[0]["hand"].has(bounced),
		"Bruce: devolvida à mão do dono de verdade",
	)
	check(bounced.owner == 1, "Bruce: dono restaurado depois de voltar à mão")
	# banir: vai para os banidos do dono de verdade
	var g_ban := _new_game()
	_quiet(g_ban)
	var banished := _put(g_ban, 1, "t_bruce_victim")
	g_ban.players[0]["momentum"] = 10
	_play_aimed(g_ban, 0, "bruce", banished.uid)
	g_ban.banish_unit(banished)
	check(
		banished.owner == 1 and banished.home_owner == -1 and not g_ban.players[0]["board"].has(banished),
		"Bruce: banida volta a pertencer ao dono de verdade",
	)
	# campo cheio de quem rouba: não há alvo válido
	var g_full := _new_game()
	_quiet(g_full)
	var far := _put(g_full, 1, "t_bruce_victim")
	for i in 7: # Bruce em si ocupa o último espaço livre ao entrar, então 7 + ele = 8
		_put(g_full, 0, "t_bruce_filler")
	check(not ControlEffect.can_take(g_full, 0, far) or g_full.has_free_slot(0), "Bruce: pode_roubar respeita o limite de campo")
	_put(g_full, 0, "t_bruce_filler")
	check(not g_full.has_free_slot(0) and not ControlEffect.can_take(g_full, 0, far), "Bruce: com o campo cheio ninguém é roubado")
	# Encarnação nunca é roubada
	var g_inc := _new_game()
	var inc := _put(g_inc, 1, "t_bruce_victim")
	inc.incarnation = true
	check(not ControlEffect.can_take(g_inc, 0, inc), "Bruce: Encarnação não pode ser roubada")
	# uma unidade que já está emprestada não é roubada de novo (o dono de verdade seria esquecido)
	var g_twice := _new_game()
	_quiet(g_twice)
	var twice := _put(g_twice, 1, "t_bruce_victim")
	g_twice.players[0]["momentum"] = 10
	_play_aimed(g_twice, 0, "bruce", twice.uid)
	check(
		twice.home_owner == 1 and not ControlEffect.can_take(g_twice, 1, twice),
		"Bruce: a unidade emprestada ao jogador 0 não pode ser tomada de volta no mesmo turno",
	)

	# ---- Ao Ativar: troca de lado ----
	var g_swap := _new_game()
	_quiet(g_swap)
	var swapper := _put(g_swap, 0, "bruce")
	check(not g_swap.can_activate(0, swapper.uid), "Bruce: sem unidade inimiga a troca de lado não é possível")
	var swap_victim := _put(g_swap, 1, "t_bruce_victim")
	swap_victim.exhausted = true
	g_swap.players[0]["momentum"] = 10
	check(g_swap.can_activate(0, swapper.uid), "Bruce: com uma unidade inimiga a troca de lado é possível")
	g_swap.activate(0, swapper.uid, swap_victim.uid)
	check(
		g_swap.players[0]["board"].has(swap_victim) and not g_swap.players[1]["board"].has(swap_victim),
		"Bruce troca: a unidade inimiga veio para o meu campo",
	)
	check(
		g_swap.players[1]["board"].has(swapper) and not g_swap.players[0]["board"].has(swapper),
		"Bruce troca: o Bruce foi para o campo inimigo",
	)
	check(
		swap_victim.owner == 0 and swap_victim.home_owner == 1,
		"Bruce troca: a roubada responde a mim (%d/%d)" % [swap_victim.owner, swap_victim.home_owner],
	)
	check(
		swapper.owner == 1 and swapper.home_owner == 0,
		"Bruce troca: o Bruce responde ao inimigo (%d/%d)" % [swapper.owner, swapper.home_owner],
	)
	check(not swap_victim.exhausted and not swap_victim.sick, "Bruce troca: a unidade roubada vem pronta para atacar")
	check(swapper.exhausted, "Bruce troca: o Bruce continua virado (pagou a habilidade), então não dá um atacante grátis ao inimigo")
	check(
		g_swap.slots_used(0) == 1 and g_swap.slots_used(1) == 1,
		"Bruce troca: cada lado continua com 1 espaço usado (%d/%d)" % [g_swap.slots_used(0), g_swap.slots_used(1)],
	)
	g_swap.end_turn(0)
	check(
		g_swap.players[0]["board"].has(swapper) and g_swap.players[1]["board"].has(swap_victim),
		"Bruce troca: no fim do turno cada um volta para o seu campo",
	)
	check(
		swapper.owner == 0 and swapper.home_owner == -1 and swap_victim.owner == 1 and swap_victim.home_owner == -1,
		"Bruce troca: os dois donos restaurados",
	)
	check(
		g_swap.slots_used(0) == 1 and g_swap.slots_used(1) == 1,
		"Bruce troca: sem reserva sobrando depois de voltar (%d/%d)" % [g_swap.slots_used(0), g_swap.slots_used(1)],
	)

	# a troca é um para um: funciona com o meu campo cheio e com o campo inimigo cheio
	var g_swap_full := _new_game()
	_quiet(g_swap_full)
	var full_swapper := _put(g_swap_full, 0, "bruce")
	for i in 7:
		_put(g_swap_full, 0, "t_bruce_filler")
	for i in 8:
		_put(g_swap_full, 1, "t_bruce_victim")
	var full_target: Card = g_swap_full.players[1]["board"][0]
	g_swap_full.players[0]["momentum"] = 10
	check(
		not g_swap_full.has_free_slot(0) and g_swap_full.can_activate(0, full_swapper.uid),
		"Bruce troca: com os dois campos cheios ainda dá para trocar",
	)
	g_swap_full.activate(0, full_swapper.uid, full_target.uid)
	check(
		g_swap_full.players[0]["board"].size() == 8 and g_swap_full.players[1]["board"].size() == 8,
		"Bruce troca: os campos continuam com 8 e 8 (%d/%d)"
		% [g_swap_full.players[0]["board"].size(), g_swap_full.players[1]["board"].size()],
	)
	check(
		g_swap_full.slots_used(0) == 8 and g_swap_full.slots_used(1) == 8,
		"Bruce troca: nenhum lado passa de 8 espaços (%d/%d)" % [g_swap_full.slots_used(0), g_swap_full.slots_used(1)],
	)
	g_swap_full.end_turn(0)
	check(
		g_swap_full.players[0]["board"].size() == 8 and g_swap_full.players[1]["board"].size() == 8
		and g_swap_full.players[0]["board"].has(full_swapper),
		"Bruce troca: tudo volta ao normal com os campos cheios",
	)

	# a unidade roubada morre durante a troca: vai para o cemitério do dono de verdade e o Bruce ainda volta para casa
	var g_swap_die := _new_game()
	_quiet(g_swap_die)
	var die_swapper := _put(g_swap_die, 0, "bruce")
	var die_victim := _put(g_swap_die, 1, "t_bruce_victim")
	g_swap_die.players[0]["momentum"] = 10
	g_swap_die.activate(0, die_swapper.uid, die_victim.uid)
	die_victim.damage = 99
	g_swap_die.check_state()
	check(
		g_swap_die.players[1]["graveyard"].has(die_victim) and not g_swap_die.players[0]["graveyard"].has(die_victim),
		"Bruce troca: a roubada que morre vai para o cemitério do dono de verdade",
	)
	# o Bruce ocupa de verdade um espaço do campo inimigo e o meu espaço dele fica reservado até ele voltar
	check(
		g_swap_die.slots_used(0) == 1 and g_swap_die.slots_used(1) == 1,
		"Bruce troca: o espaço de casa do Bruce segue reservado e ele ocupa o campo inimigo (%d/%d)"
		% [g_swap_die.slots_used(0), g_swap_die.slots_used(1)],
	)
	g_swap_die.end_turn(0)
	check(
		g_swap_die.players[0]["board"].has(die_swapper) and die_swapper.owner == 0 and die_swapper.home_owner == -1,
		"Bruce troca: o Bruce volta para casa mesmo sem a troca de volta",
	)

	# o Bruce morre do outro lado: vai para o MEU cemitério e a roubada ainda volta para o dono dela
	var g_swap_bruce_dies := _new_game()
	_quiet(g_swap_bruce_dies)
	var dying_swapper := _put(g_swap_bruce_dies, 0, "bruce")
	var kept_victim := _put(g_swap_bruce_dies, 1, "t_bruce_victim")
	g_swap_bruce_dies.players[0]["momentum"] = 10
	g_swap_bruce_dies.activate(0, dying_swapper.uid, kept_victim.uid)
	dying_swapper.damage = 99
	g_swap_bruce_dies.check_state()
	check(
		g_swap_bruce_dies.players[0]["graveyard"].has(dying_swapper)
		and not g_swap_bruce_dies.players[1]["graveyard"].has(dying_swapper),
		"Bruce troca: o Bruce que morre do outro lado vai para o meu cemitério",
	)
	g_swap_bruce_dies.end_turn(0)
	check(
		g_swap_bruce_dies.players[1]["board"].has(kept_victim) and kept_victim.owner == 1 and kept_victim.home_owner == -1,
		"Bruce troca: a roubada volta para o dono mesmo com o Bruce morto",
	)

	# um Bruce que já está emprestado não pode trocar de lado, e uma Encarnação não é alvo
	var g_swap_lent := _new_game()
	_quiet(g_swap_lent)
	var lent_swapper := _put(g_swap_lent, 0, "bruce")
	_put(g_swap_lent, 1, "t_bruce_victim")
	g_swap_lent.players[0]["momentum"] = 10
	lent_swapper.home_owner = 1 # como se o inimigo o tivesse tomado emprestado
	check(not g_swap_lent.can_activate(0, lent_swapper.uid), "Bruce troca: um Bruce emprestado não pode trocar de lado")
	lent_swapper.home_owner = -1
	check(g_swap_lent.can_activate(0, lent_swapper.uid), "Bruce troca: de volta ao dono ele pode trocar")

	# Rápido: dá para trocar de lado também no turno do inimigo, e tudo volta no fim dele
	var g_swap_fast := _new_game()
	_quiet(g_swap_fast)
	var fast_swapper := _put(g_swap_fast, 0, "bruce")
	var fast_victim := _put(g_swap_fast, 1, "t_bruce_victim")
	_put(g_swap_fast, 1, "t_bruce_filler") # o atacante do inimigo: abre a preparação do combate, onde o Rápido cabe
	g_swap_fast.end_turn(0)
	g_swap_fast.players[0]["momentum"] = 10
	check(
		not g_swap_fast.can_activate(0, fast_swapper.uid),
		"Bruce troca: na fase principal do inimigo, sem janela aberta, não dá para usar",
	)
	g_swap_fast.go_to_combat(1)
	g_swap_fast.pass_priority(1)
	check(
		g_swap_fast.window == "pre_combat" and g_swap_fast.priority == 0 and g_swap_fast.can_activate(0, fast_swapper.uid),
		"Bruce troca: Rápido, pode ser usado na preparação do combate do inimigo",
	)
	g_swap_fast.activate(0, fast_swapper.uid, fast_victim.uid)
	_resolve_stack(g_swap_fast)
	check(
		g_swap_fast.players[0]["board"].has(fast_victim) and g_swap_fast.players[1]["board"].has(fast_swapper),
		"Bruce troca: trocou de lado no turno do inimigo",
	)
	# depois de uma jogada a prioridade volta para o atacante: os dois passam até os ataques começarem
	var pass_guard := 0
	while g_swap_fast.window == "pre_combat" and pass_guard < 4:
		g_swap_fast.pass_priority(g_swap_fast.priority)
		pass_guard += 1
	check(
		g_swap_fast.window == "attacks",
		"Bruce troca: os dois passaram, começam os ataques do inimigo (janela %s)" % g_swap_fast.window,
	)
	g_swap_fast.end_combat(1)
	g_swap_fast.end_turn(1)
	check(
		g_swap_fast.players[0]["board"].has(fast_swapper) and g_swap_fast.players[1]["board"].has(fast_victim),
		"Bruce troca: no fim do turno do inimigo os dois voltam",
	)
	check(
		fast_swapper.home_owner == -1 and fast_victim.home_owner == -1,
		"Bruce troca: sem dono emprestado sobrando depois do turno do inimigo",
	)


## O campo "tags" saiu das cartas: o motor só o lia na busca do Bruno (e num caminho antigo do saque rápido).
## Agora essa busca cita as duas cartas pelo id, em "card_ids", como qualquer outro filtro do CardFilter.
func _test_tags_field_removed() -> void:
	var cards_with_tags: Array = []
	for card_id in CardDB.data()["cards"]:
		if CardDB.data()["cards"][card_id].has("tags"):
			cards_with_tags.append(card_id)
	check(cards_with_tags.is_empty(), "tags: nenhuma carta tem mais o campo \"tags\" (%s)" % ", ".join(cards_with_tags))
	var leaders_with_tags: Array = []
	for leader_id in CardDB.data()["leaders"]:
		if CardDB.data()["leaders"][leader_id].has("tags"):
			leaders_with_tags.append(leader_id)
	check(leaders_with_tags.is_empty(), "tags: nenhum Líder tem o campo \"tags\" (%s)" % ", ".join(leaders_with_tags))
	# a busca do Bruno (a única que lia o campo) segue achando as mesmas duas cartas de antes, agora pelo id
	var bruno_search: Dictionary = { }
	for effect in CardDB.card("bruno")["effects"]:
		if effect.get("action", "") == "search_deck":
			bruno_search = effect
	check(not bruno_search.is_empty(), "tags: o Bruno ainda tem o efeito de busca no deck")
	check(not bruno_search.has("tags") and not bruno_search.has("tags_any"), "tags: a busca do Bruno não usa mais tags")
	var found_by_bruno: Array = []
	for card_id in CardDB.data()["cards"]:
		if CardFilter.matches(card_id, bruno_search):
			found_by_bruno.append(card_id)
	found_by_bruno.sort()
	check(
		found_by_bruno == ["bola_de_neve", "grande_bola_de_neve"],
		"tags: a busca do Bruno acha só a Bola de Neve e a Grande Bola de Neve (%s)" % ", ".join(found_by_bruno),
	)


func _test_mirela_vance() -> void:
	var card: Dictionary = CardDB.card("mirela_vance")
	check(
		int(card["cost"]) == 9 and int(card["atk"]) == 6 and int(card["hp"]) == 6 and card["keywords"].has("imunidade_furia"),
		"Mirela Vance: custo 9, 6/6 e Imunidade a Fúria",
	)

	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var foe_player: int = 1 - p
	var targets: Array = g.valid_targets(p, "any_leader")
	check(
		targets.has(GameState.LEADER_UID[p]) and targets.has(GameState.LEADER_UID[foe_player]),
		"Mirela Vance: os dois Líderes são alvos válidos",
	)

	# o Líder com Vida máxima maior é cortado para 15 e fica totalmente curado
	g.players[p]["leader_max"] = 35
	g.players[p]["leader_hp"] = 20
	var set_max_effect := { "action": "set_leader_max_hp", "amount": 15, "lock": true, "heal_full": true }
	g._apply_effect(p, set_max_effect, GameState.LEADER_UID[p])
	check(
		g.players[p]["leader_max"] == 15 and g.players[p]["leader_hp"] == 15 and g.players[p]["leader_max_locked"],
		"Mirela Vance: a Vida máxima vira 15, a Vida fica cheia e a trava é ligada",
	)

	# depois da trava, nenhum efeito muda a Vida máxima
	g._apply_effect(p, { "action": "leader_max_up", "amount": 1 }, 0)
	check(g.players[p]["leader_max"] == 15 and g.players[p]["leader_hp"] == 15, "trava: leader_max_up não muda mais a Vida máxima")
	g.players[p]["leader_hp"] = 10
	g._apply_effect(p, { "action": "heal_leader", "amount": 99 }, 0)
	check(g.players[p]["leader_hp"] == 15 and g.players[p]["leader_max"] == 15, "trava: a cura continua funcionando até 15")
	g._apply_effect(p, { "action": "set_leader_max_hp", "amount": 30, "lock": true, "heal_full": true }, GameState.LEADER_UID[p])
	check(g.players[p]["leader_max"] == 15, "trava: uma segunda Mirela não troca a Vida máxima")
	g.players[p]["leader_hp"] = 4
	g._apply_effect(p, { "action": "set_leader_max_hp", "amount": 30, "lock": true, "heal_full": true }, GameState.LEADER_UID[p])
	check(g.players[p]["leader_max"] == 15 and g.players[p]["leader_hp"] == 15, "trava: a segunda Mirela ainda cura o Líder por inteiro")

	# o outro Líder não foi afetado
	check(not g.players[foe_player]["leader_max_locked"], "o Líder inimigo continua sem trava")

	# o Líder inimigo também pode ser escolhido
	g.players[foe_player]["leader_hp"] = 20
	g._apply_effect(p, set_max_effect, GameState.LEADER_UID[foe_player])
	check(
		g.players[foe_player]["leader_max"] == 15 and g.players[foe_player]["leader_hp"] == 15,
		"Mirela Vance: também funciona no Líder inimigo",
	)


func _test_cornelia() -> void:
	_tcard("t_cornelia_ally", 1, 3, [])
	_tcard("t_cornelia_foe", 2, 9, [])
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var foe_player: int = 1 - p
	var fireball := Card.new(g._uid(), "bola_de_fogo", foe_player, "hand")
	var skeleton := Card.new(g._uid(), "esqueleto_guerreiro", foe_player, "hand")
	g.players[foe_player]["hand"] = [fireball, skeleton]
	var fireball_cost: int = g.cost_of(foe_player, fireball.data(), fireball)
	var skeleton_cost: int = g.cost_of(foe_player, skeleton.data(), skeleton)

	# Ao Entrar: the owner sees the opponent's hand and picks a card; declining costs nothing
	# summoned by hand: _put would answer the prompt on its own
	var cornelia_uid: int = g._uid()
	g._summon(p, Card.new(cornelia_uid, "cornelia_aldrovane", p), false, 0)
	_run_queued_enters_now(g)
	g.flush_events()
	var cornelia: Card = g.find_unit(cornelia_uid)
	cornelia.sick = false
	check(
		g.phase == "search" and g.pending_search.get("hand_bottom", false) and int(g.pending_search["cost_increase"]) == 2,
		"Cornélia: Ao Entrar abre a mão do oponente para escolher uma carta (+2)",
	)
	check(g.decider() == p and g.pending_search["cards"].size() == 2, "Cornélia: quem escolhe é o dono dela e vê as 2 cartas")
	g.choose_search(p, skeleton.uid)
	check(
		g.phase != "search" and g.players[foe_player]["hand"].has(skeleton),
		"Cornélia: a carta escolhida continua na mão do oponente",
	)
	check(
		g.cost_of(foe_player, skeleton.data(), skeleton) == skeleton_cost + 2,
		"Cornélia: a carta escolhida custa 2 a mais (%d)" % g.cost_of(foe_player, skeleton.data(), skeleton),
	)
	check(
		g.cost_of(foe_player, fireball.data(), fireball) == fireball_cost + 1,
		"Cornélia: o feitiço do oponente custa 1 a mais pela Constante (%d)" % g.cost_of(foe_player, fireball.data(), fireball),
	)
	check(g.cost_of(p, fireball.data(), fireball) == fireball_cost, "Cornélia: a Constante não encarece os feitiços do próprio dono")

	# the client only sees the snapshot: the tax has to travel in it, or the cost badge never changes
	var mirrored_skeleton: Card = Card.from_dict(skeleton.to_dict(), "hand", foe_player)
	check(
		g.cost_of(foe_player, mirrored_skeleton.data(), mirrored_skeleton) == skeleton_cost + 2,
		"Cornélia: a taxa de +2 sobrevive ao snapshot enviado ao cliente (%d)"
		% g.cost_of(foe_player, mirrored_skeleton.data(), mirrored_skeleton),
	)

	# the +2 lasts only while the card stays in that hand
	g.players[foe_player]["hand"].erase(skeleton)
	g._move(skeleton, "graveyard")
	check(skeleton.discount == 0, "Cornélia: ao sair da mão a carta volta ao custo normal")

	# declining the Ao Entrar leaves every cost alone
	var g_decline := _new_game()
	_quiet(g_decline)
	var q: int = g_decline.active
	var untouched := Card.new(g_decline._uid(), "esqueleto_guerreiro", 1 - q, "hand")
	g_decline.players[1 - q]["hand"] = [untouched]
	g_decline._summon(q, Card.new(g_decline._uid(), "cornelia_aldrovane", q), false, 0)
	_run_queued_enters_now(g_decline)
	g_decline.flush_events()
	check(g_decline.phase == "search", "Cornélia: a escolha abre também quando a mão tem uma carta só")
	g_decline.choose_search(q, 0)
	check(untouched.discount == 0, "Cornélia: recusar não encarece nada")

	# Ao Ativar: sacrifice another ally (the extra cost), banish the chosen enemy, and she is exhausted
	var ally := _put(g, p, "t_cornelia_ally")
	var foe_unit := _put(g, foe_player, "t_cornelia_foe")
	check(g.can_activate(p, cornelia.uid), "Cornélia: pode ativar com outra aliada e um inimigo em campo")
	check(g.activate(p, cornelia.uid, foe_unit.uid, cornelia.uid).is_empty(), "Cornélia: ela mesma não pode ser o sacrifício")
	g.activate(p, cornelia.uid, foe_unit.uid, ally.uid)
	_resolve_stack(g)
	check(g.find_unit(ally.uid) == null and g.find_unit(foe_unit.uid) == null, "Cornélia: a aliada é sacrificada e a inimiga é banida")
	check(cornelia.exhausted and g.find_unit(cornelia.uid) != null, "Cornélia: fica exaurida e continua em campo")
	check(not g.can_activate(p, cornelia.uid), "Cornélia: sem outra aliada ou já exaurida não ativa de novo")

	# the Constante disappears with her
	g.players[p]["board"].erase(cornelia)
	check(
		g.cost_of(foe_player, fireball.data(), fireball) == fireball_cost,
		"Cornélia: ao sair do campo os feitiços voltam ao custo normal",
	)


## Censo de Baixas: the caster sacrifices an ally to play it, then the OPPONENT picks one of their own units to sacrifice
## (asked only when they have 2+ units). Queima de Arquivo: discards the whole hand, then draws 4.
func _test_censo_and_queima() -> void:
	_tcard("t_cq_filler", 1, 5, [])
	# no unit to sacrifice -> Censo de Baixas cannot be played
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var o: int = 1 - p
	g.players[p]["momentum"] = 10
	var blocked_uid := _give(g, p, "censo_de_baixas")
	check(g.play_card(p, blocked_uid).is_empty(), "Censo de Baixas: sem unidade aliada para sacrificar não pode ser jogada")

	# the opponent has 2 units -> they choose which one dies (the caster does not)
	var fodder := _put(g, p, "t_cq_filler")
	var foe_a := _put(g, o, "t_cq_filler")
	var foe_b := _put(g, o, "t_cq_filler")
	g.play_card(p, blocked_uid, 0, fodder.uid)
	_resolve_stack(g)
	check(g.find_unit(fodder.uid) == null, "Censo de Baixas: a unidade aliada paga o custo")
	check(
		g.phase == "search" and g.pending_search.get("sacrifice_pick", false) and g.decider() == o,
		"Censo de Baixas: com 2 unidades o OPONENTE escolhe (%s)" % g.phase,
	)
	check(g.choose_search(p, foe_a.uid).is_empty(), "Censo de Baixas: quem jogou não escolhe por ele")
	check(g.choose_search(o, fodder.uid).is_empty(), "Censo de Baixas: uid fora das opções é recusado")
	g.choose_search(o, foe_b.uid)
	_resolve_stack(g)
	check(
		g.phase != "search" and g.find_unit(foe_b.uid) == null and g.find_unit(foe_a.uid) != null,
		"Censo de Baixas: só a unidade escolhida morre (%s)" % g.phase,
	)

	# exactly one enemy unit -> sacrificed without asking
	var g2 := _new_game()
	_quiet(g2)
	var p2: int = g2.active
	g2.players[p2]["momentum"] = 10
	var fodder2 := _put(g2, p2, "t_cq_filler")
	var lone := _put(g2, 1 - p2, "t_cq_filler")
	g2.play_card(p2, _give(g2, p2, "censo_de_baixas"), 0, fodder2.uid)
	_resolve_stack(g2)
	check(
		g2.phase != "search" and g2.find_unit(lone.uid) == null,
		"Censo de Baixas: com uma só unidade ela é sacrificada sem perguntar",
	)

	# no enemy unit -> nothing happens, no prompt
	var g3 := _new_game()
	_quiet(g3)
	var p3: int = g3.active
	g3.players[p3]["momentum"] = 10
	var fodder3 := _put(g3, p3, "t_cq_filler")
	g3.play_card(p3, _give(g3, p3, "censo_de_baixas"), 0, fodder3.uid)
	_resolve_stack(g3)
	check(g3.phase != "search", "Censo de Baixas: sem unidade inimiga nada é perguntado")

	# Queima de Arquivo: the whole hand goes to the graveyard BEFORE the 4 cards are drawn
	var g4 := _new_game()
	_quiet(g4)
	var p4: int = g4.active
	g4.players[p4]["momentum"] = 10
	g4.players[p4]["hand"].clear()
	var archive_uid := _give(g4, p4, "queima_de_arquivo")
	for i in 3:
		_give(g4, p4, "t_cq_filler")
	var grave_before: int = g4.players[p4]["graveyard"].size()
	g4.play_card(p4, archive_uid)
	_resolve_stack(g4)
	check(
		g4.players[p4]["hand"].size() == 4,
		"Queima de Arquivo: a mão antiga some e 4 cartas novas entram (%d)" % g4.players[p4]["hand"].size(),
	)
	check(g4.players[p4]["graveyard"].size() >= grave_before + 3, "Queima de Arquivo: a mão descartada vai ao cemitério")
	check(
		g4.players[p4]["hand"].all(
			func(c: Card):
				return c.card_id != "t_cq_filler",
		),
		"Queima de Arquivo: nenhuma carta da mão antiga sobra",
	)

	# Inspetora Orna Lutuosa: a SACRIFICED ally draws 1 card; any other death only hits the enemy Leader for 1
	var g5 := _new_game()
	_quiet(g5)
	var p5: int = g5.active
	var o5: int = 1 - p5
	g5.players[p5]["momentum"] = 10
	g5.players[p5]["hand"].clear()
	_put(g5, p5, "inspetora_orna_lutuosa")
	var fodder5 := _put(g5, p5, "t_cq_filler")
	var foe_leader_before: int = g5.players[o5]["leader_hp"]
	g5.play_card(p5, _give(g5, p5, "censo_de_baixas"), 0, fodder5.uid)
	_resolve_stack(g5)
	check(g5.players[p5]["hand"].size() == 1, "Inspetora: aliado sacrificado compra 1 carta (%d)" % g5.players[p5]["hand"].size())
	check(g5.players[o5]["leader_hp"] == foe_leader_before, "Inspetora: aliado sacrificado NÃO causa o dano ao Líder inimigo")

	var plain_victim := _put(g5, p5, "t_cq_filler")
	var hand_before_plain: int = g5.players[p5]["hand"].size()
	_kill(g5, plain_victim)
	_resolve_stack(g5)
	check(g5.players[p5]["hand"].size() == hand_before_plain, "Inspetora: morte comum não compra carta")
	check(
		g5.players[o5]["leader_hp"] == foe_leader_before - 1,
		"Inspetora: morte comum causa 1 de dano ao Líder inimigo (%d)" % g5.players[o5]["leader_hp"],
	)

	# a sacrifice FORCED on the opponent (Censo) is a sacrifice for them too: their Inspetora draws
	var g6 := _new_game()
	_quiet(g6)
	var p6: int = g6.active
	var o6: int = 1 - p6
	g6.players[p6]["momentum"] = 10
	g6.players[o6]["hand"].clear()
	_put(g6, o6, "inspetora_orna_lutuosa")
	var forced_victim := _put(g6, o6, "t_cq_filler")
	var fodder6 := _put(g6, p6, "t_cq_filler")
	g6.play_card(p6, _give(g6, p6, "censo_de_baixas"), 0, fodder6.uid)
	_resolve_stack(g6)
	if g6.phase == "search":
		g6.choose_search(o6, forced_victim.uid)
		_resolve_stack(g6)
	check(g6.find_unit(forced_victim.uid) == null, "Inspetora: a unidade do oponente foi sacrificada pelo Censo")
	check(
		g6.players[o6]["hand"].size() == 1,
		"Inspetora: sacrifício forçado do Censo também compra 1 carta para o dono dela (%d)" % g6.players[o6]["hand"].size(),
	)

	# each Inspetora effect fires once per turn: a second sacrifice / second plain death in the same turn does nothing
	var g7 := _new_game()
	_quiet(g7)
	var p7: int = g7.active
	var o7: int = 1 - p7
	g7.players[p7]["hand"].clear()
	_put(g7, p7, "inspetora_orna_lutuosa")
	var first_a := _put(g7, p7, "t_cq_filler")
	var first_b := _put(g7, p7, "t_cq_filler")
	var foe_hp_before_cap: int = g7.players[o7]["leader_hp"]
	g7.kill_as_sacrifice(first_a, 1000)
	g7.kill_as_sacrifice(first_b, 1000)
	g7.check_state()
	g7.flush_events()
	_resolve_stack(g7)
	check(
		g7.players[p7]["hand"].size() == 1,
		"Inspetora: 2 sacrifícios no mesmo turno compram só 1 carta (%d)" % g7.players[p7]["hand"].size(),
	)
	var plain_a := _put(g7, p7, "t_cq_filler")
	var plain_b := _put(g7, p7, "t_cq_filler")
	_kill(g7, plain_a)
	_kill(g7, plain_b)
	_resolve_stack(g7)
	check(
		g7.players[o7]["leader_hp"] == foe_hp_before_cap - 1,
		"Inspetora: 2 mortes comuns no mesmo turno causam só 1 de dano (%d)" % g7.players[o7]["leader_hp"],
	)


## Lucian Mortasa: on death his Primordial enters free, hits the enemy Leader for 3 and every enemy unit for 1.
## Soren: each player holding more than 4 cards discards 1 (controller first), the challenged unit loses its Armadura (not its Escudo), the other Dragões Negros get +1 Vida.
func _test_lucian_soren() -> void:
	_tcard("t_ls_filler", 1, 5, [])
	_tcard("t_ls_dragon", 2, 3, [])
	CardDB.data()["cards"]["t_ls_dragon"]["tribe"] = ["dragoes_negros"]
	_tcard("t_ls_foe", 2, 20, [])
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	var o: int = 1 - p

	# Lucian dies -> the Primordial enters for free, and its Ao Entrar deals 3 to the enemy Leader
	var lucian := _put(g, p, "lucian_mortasa")
	var enemy_unit := _put(g, o, "t_ls_foe")
	var leader_before: int = g.players[o]["leader_hp"]
	_kill(g, lucian)
	_resolve_stack(g)
	check(_count(g, p, "lucian_mortasa_primordial") == 1, "Lucian: ao morrer o Primordial entra em campo")
	check(
		g.players[o]["leader_hp"] == leader_before - 3,
		"Lucian Primordial: Ao Entrar causa 3 ao Líder inimigo (%d -> %d)" % [leader_before, g.players[o]["leader_hp"]],
	)
	check(
		g.hp_left(enemy_unit) == 19,
		"Lucian Primordial: Ao Entrar também causa 1 a cada unidade inimiga (%d)" % g.hp_left(enemy_unit),
	)
	check(
		CardDB.card("lucian_mortasa_primordial").get("transform_only", false),
		"Lucian Primordial: só existe por evolução (fora do deck)",
	)
	check(CardDB.card("lucian_mortasa_primordial").get("cost", 0) == 6, "Lucian Primordial: custa 6")
	check(CardDB.card("lucian_mortasa_primordial")["keywords"].has("roubo_de_vida"), "Lucian Primordial: tem Roubo de Vida")

	# Soren's Ao Entrar: 6 cards (controller) and 5 cards (opponent) -> each discards exactly ONE, controller first
	var g2 := _new_game()
	_quiet(g2)
	var q: int = g2.active
	var r: int = 1 - q
	g2.players[q]["hand"].clear()
	g2.players[r]["hand"].clear()
	for i in 6:
		_give(g2, q, "t_ls_filler")
	for i in 5:
		_give(g2, r, "t_ls_filler")
	var grave_q_before: int = g2.players[q]["graveyard"].size()
	var grave_r_before: int = g2.players[r]["graveyard"].size()
	g2._summon(q, Card.new(g2._uid(), "soren", q), false, 0)
	_run_queued_enters_now(g2)
	g2.flush_events()
	check(g2.phase == "search" and g2.decider() == q, "Soren: o controlador descarta primeiro")
	g2.choose_search(q, int(g2.pending_search["cards"][0]["uid"]))
	g2.flush_events()
	check(
		g2.phase == "search" and g2.decider() == r,
		"Soren: o controlador descarta só 1; depois o oponente decide (%s)" % g2.decider(),
	)
	g2.choose_search(r, int(g2.pending_search["cards"][0]["uid"]))
	g2.flush_events()
	check(g2.phase != "search", "Soren: acabado o último descarte a fase volta ao normal (%s)" % g2.phase)
	check(
		g2.players[q]["hand"].size() == 5 and g2.players[r]["hand"].size() == 4,
		"Soren: cada um descarta só 1 carta (%d / %d)" % [g2.players[q]["hand"].size(), g2.players[r]["hand"].size()],
	)
	check(
		g2.players[q]["graveyard"].size() == grave_q_before + 1 and g2.players[r]["graveyard"].size() == grave_r_before + 1,
		"Soren: as cartas descartadas vão ao cemitério",
	)

	# nobody above the limit -> no choice opens
	var g3 := _new_game()
	_quiet(g3)
	var s3: int = g3.active
	g3.players[s3]["hand"].clear()
	g3.players[1 - s3]["hand"].clear()
	for i in 3:
		_give(g3, s3, "t_ls_filler")
	_give(g3, 1 - s3, "t_ls_filler")
	g3._summon(s3, Card.new(g3._uid(), "soren", s3), false, 0)
	_run_queued_enters_now(g3)
	g3.flush_events()
	check(
		g3.phase != "search" and g3.players[s3]["hand"].size() == 3 and g3.players[1 - s3]["hand"].size() == 1,
		"Soren: com 4 ou menos cartas ninguém descarta",
	)

	# only the opponent above the limit -> only the opponent is asked
	var g4 := _new_game()
	_quiet(g4)
	var s4: int = g4.active
	g4.players[s4]["hand"].clear()
	g4.players[1 - s4]["hand"].clear()
	for i in 5:
		_give(g4, 1 - s4, "t_ls_filler")
	g4._summon(s4, Card.new(g4._uid(), "soren", s4), false, 0)
	_run_queued_enters_now(g4)
	g4.flush_events()
	check(g4.phase == "search" and g4.decider() == 1 - s4, "Soren: só o oponente passa do limite, só ele descarta")
	g4.choose_search(1 - s4, int(g4.pending_search["cards"][0]["uid"]))
	g4.flush_events()
	check(g4.phase != "search" and g4.players[1 - s4]["hand"].size() == 4, "Soren: o oponente termina com 4 cartas")

	# Ao Desafiar: the challenged unit loses its Armadura but keeps the Escudo; Constante: the OTHER Dragões Negros get +1 Vida
	var g5 := _new_game()
	_quiet(g5)
	var a: int = g5.active
	g5.players[a]["hand"].clear()
	g5.players[1 - a]["hand"].clear()
	var soren := _put(g5, a, "soren")
	var ally_dragon := _put(g5, a, "t_ls_dragon")
	var foe := _put(g5, 1 - a, "t_ls_foe")
	g5.check_state()
	check(g5.hp_left(ally_dragon) == 4, "Soren: outro Dragão Negro ganha +1 Vida (%d)" % g5.hp_left(ally_dragon))
	check(g5.hp_left(soren) == 5, "Soren: a Constante não alcança o próprio Soren (%d)" % g5.hp_left(soren))
	foe.armor = 2
	foe.shield = true
	foe.exhausted = true # only a tapped unit can be challenged
	check(g5.armor_of(foe) == 2, "fixture: o alvo tem Armadura 2")
	g5.go_to_combat(a)
	_hit(g5, soren, foe.uid)
	_resolve_stack(g5)
	check(g5.armor_of(foe) == 0, "Soren: Ao Desafiar tira toda a Armadura do alvo (%d)" % g5.armor_of(foe))

	# strip_armor alone: the Escudo stays (in Soren's challenge the hit itself pops it, so it is checked with a test unit)
	_tcard("t_ls_stripper", 1, 1, [{ "trigger": "on_enter", "action": "strip_armor", "target": "enemy_unit" }])
	var g6 := _new_game()
	_quiet(g6)
	var b: int = g6.active
	g6.players[b]["momentum"] = 10
	var shielded := _put(g6, 1 - b, "t_ls_foe")
	shielded.armor = 2
	shielded.shield = true
	check(shielded.shield and g6.armor_of(shielded) == 2, "strip_armor: o alvo começa com Escudo e Armadura 2")
	_play_aimed(g6, b, "t_ls_stripper", shielded.uid)
	check(shielded.shield and g6.armor_of(shielded) == 0, "strip_armor: a Armadura some e o Escudo continua")


## Ataque Duplo: the unit stays tapped between the two attacks and is spent after the second.
func _test_double_attack() -> void:
	_tcard("t_double", 2, 5, [])
	CardDB.data()["cards"]["t_double"]["keywords"] = ["ataque_duplo"]
	var g := _new_game()
	_quiet(g)
	g.players[1]["leader_hp"] = 999
	var unit := _put(g, 0, "t_double")
	check(g.can_attack(unit), "Ataque Duplo: pronta para o primeiro ataque")
	_hit(g, unit)
	check(unit.exhausted and g.can_attack(unit), "Ataque Duplo: fica virada mas ainda pode atacar a segunda vez")
	var second := _hit(g, unit)
	check(not second.is_empty() and g.players[1]["leader_hp"] == 999 - 4, "Ataque Duplo: o segundo ataque acerta o Líder")
	check(not g.can_attack(unit), "Ataque Duplo: esgotada depois do segundo ataque")
	g.end_turn(0)
	check(unit.attacks_made == 0 or g.active == 1, "contador de ataques zera no início do turno do dono")

	# a normal unit is spent after one attack
	_tcard("t_single", 2, 5, [])
	var g_single := _new_game()
	_quiet(g_single)
	var single := _put(g_single, 0, "t_single")
	_hit(g_single, single)
	check(not g_single.can_attack(single), "sem Ataque Duplo, um ataque esgota a unidade")


## Luto: an Aliado Morre effect with "dying_card" only hears that one card dying.
func _test_dying_card_filter() -> void:
	_tcrit("t_mourner", 2, 9, 0)
	CardDB.data()["cards"]["t_mourner"]["effects"] = [
		{
			"trigger": "on_ally_death",
			"dying_card": "t_beloved",
			"action": "buff",
			"target": "self",
			"atk": 2,
			"temp": true,
			"critico_temp": 4,
		}
	]
	_tcard("t_beloved", 1, 1, [])
	_tcard("t_stranger", 1, 1, [])
	var g := _new_game()
	_quiet(g)
	var mourner := _put(g, 0, "t_mourner")
	var stranger := _put(g, 0, "t_stranger")
	_kill(g, stranger)
	check(mourner.temp_atk == 0 and mourner.temp_critico == 0, "Luto: outra aliada morrendo não dispara")
	var beloved := _put(g, 0, "t_beloved")
	_kill(g, beloved)
	check(
		mourner.temp_atk == 2 and mourner.temp_critico == 4,
		"Luto: a amada morrendo dá +2 ATK e Crítico 4 no turno (atk %d, crit %d)" % [mourner.temp_atk, mourner.temp_critico],
	)


## The new Crítico fields survive the network mirror, and "critico:N" is parsed from keywords.
func _test_critico_data() -> void:
	_tcard("t_mirror", 2, 2, [])
	var g := _new_game()
	var unit := _put(g, 0, "t_mirror")
	unit.critico = 2
	unit.temp_critico = 1
	unit.attacks_made = 1
	var copy := Card.from_dict(unit.to_dict(), "board", 0)
	check(
		copy.critico == 2 and copy.temp_critico == 1 and copy.attacks_made == 1 and copy.critico_total() == 3,
		"Crítico e ataques sobrevivem ao to_dict/from_dict",
	)
	var parsed := CardDB.card_for("t_mirror", { })
	check(not parsed.has("critico"), "carta sem Crítico não tem o campo")


func _test_strike_order() -> void:
	check(_strike_result(0, 0) == "--", "rapidez igual: os dois morrem")
	check(_strike_result(1, 0) == "A-", "atacante mais rápido mata antes")
	check(_strike_result(0, 1) == "-B", "desafiado mais rápido mata antes")
	check(_strike_result(3, 2) == "A-", "Rapidez 3 bate antes da 2")
	check(_strike_result(2, 2) == "--", "Rapidez 2 contra 2: simultâneo")
	check(_strike_result(0, 3, true) == "--", "congelada: sem Rapidez (suprimida), bate junto com um atacante sem Rapidez")
	check(_strike_result(1, 3, true) == "A-", "congelada: com a Rapidez suprimida, o atacante com Rapidez bate primeiro")


## Triggers that resolve before the strikes can change the fight.
func _test_challenge_triggers() -> void:
	_tcard("t_a22", 2, 2, [])
	_tcard("t_ct_ping", 2, 2, [{ "trigger": "on_challenge", "action": "damage", "target": "opposed_unit", "amount": 2 }])
	CardDB.data()["cards"]["t_ct_ping"]["keywords"] = ["sobrepujanca"]
	_tcard("t_b12", 1, 2, [])

	# Ao Desafiar kills the challenged unit: it never strikes back
	var g := _new_game()
	_quiet(g)
	var lord := _put(g, 0, "lord_of_the_shadowflame") # 5/5, Ao Desafiar: 2 de dano
	var victim := _put(g, 1, "t_a22")
	victim.exhausted = true
	_hit(g, lord, victim.uid)
	check(g.find_unit(victim.uid) == null and lord.damage == 0, "morto pelo Ao Desafiar: não revida")

	# Sobrepujança with the target already dead: the full hit goes to the Leader
	g = _new_game()
	_quiet(g)
	var trampler := _put(g, 0, "t_ct_ping")
	var small := _put(g, 1, "t_b12")
	small.exhausted = true
	var hp0: int = g.players[1]["leader_hp"]
	_hit(g, trampler, small.uid)
	check(g.find_unit(small.uid) == null and g.players[1]["leader_hp"] == hp0 - 2, "sobrepujança: alvo já morto, dano todo no Líder")

	# the attacker dies to Ao Ser Desafiada: it deals nothing
	g = _new_game()
	_quiet(g)
	var fragile := _put(g, 0, "t_frz_hit") # 1/5
	fragile.damage = 4
	var spear := _put(g, 1, "tritao_lanceiro")
	spear.exhausted = true
	_hit(g, fragile, spear.uid)
	check(g.find_unit(fragile.uid) == null and spear.damage == 0, "atacante morto pelo Ao Ser Desafiada não causa dano")


func _test_nicolas_effect_choice() -> void:
	_tcard("t_nicolas_target", 0, 20, [])
	_tcard("t_nicolas_fire", 0, 20, [])
	CardDB.data()["cards"]["t_nicolas_fire"]["element"] = "fogo"
	var data := CardDB.card("nicolas")
	check(
		data["cost"] == 3 and data["atk"] == 4 and data["hp"] == 3 and data["rarity"] == "legendary",
		"Nicolas: custo, atributos e raridade",
	)
	var g := _new_game()
	_quiet(g)
	var nicolas := _put(g, 0, "nicolas")
	var defender := _put(g, 1, "t_nicolas_target")
	var other := _put(g, 1, "t_nicolas_target")
	defender.exhausted = true
	_hit(g, nicolas, defender.uid)
	check(g.phase == "effect_choice" and defender.damage == 0 and other.damage == 0, "Nicolas: pausa antes do dano de combate")
	check(g.decider() == 0 and g.effect_choice_available(0) and g.effect_choice_available(1), "Nicolas: oferece os dois modos")
	check(
		g.effect_choice_targets(0).has(other.uid) and not g.effect_choice_targets(0).has(defender.uid),
		"Nicolas: tiro só mira outra unidade",
	)
	var state := StateView.snapshot(g, 0)
	var remote := RemoteState.new()
	remote.apply_snapshot(state)
	check(
		remote.phase == "effect_choice" and remote.decider() == 0 and remote.effect_choice_targets(0).has(other.uid),
		"Nicolas: escolha e alvos chegam ao cliente online",
	)
	var sent := { }
	remote.send = func(message: Dictionary):
		sent.merge(message)
	remote.choose_effect_option(0, 0, other.uid)
	check(
		sent == { "t": "act", "a": "effect_choice", "index": 0, "target": other.uid },
		"Nicolas: cliente envia modo e alvo ao servidor",
	)
	check(
		g.choose_effect_option(1, 0, other.uid).is_empty()
		and g.choose_effect_option(0, 0, defender.uid).is_empty() and g.choose_effect_option(0, 9).is_empty(),
		"Nicolas: rejeita jogador, alvo e modo inválidos",
	)
	var shot_events := g.choose_effect_option(0, 0, other.uid)
	check(
		shot_events.any(
			func(e):
				return e["type"] == "effect_choice_chosen" and e["hit_fx"] == "tiro",
		),
		"Nicolas: o modo Tiro anuncia o estilo de disparo",
	)
	check(
		other.damage == 4 and defender.damage == 4 and g.phase != "effect_choice",
		"Nicolas: tiro causa 4 na outra unidade, seguido do combate",
	)

	g = _new_game()
	_quiet(g)
	nicolas = _put(g, 0, "nicolas")
	defender = _put(g, 1, "t_nicolas_target")
	defender.exhausted = true
	_hit(g, nicolas, defender.uid)
	check(not g.effect_choice_available(0) and g.effect_choice_available(1), "Nicolas: tiro indisponível sem outra unidade")
	var punch_events := g.choose_effect_option(0, 1)
	check(
		punch_events.any(
			func(e):
				return e["type"] == "effect_choice_chosen" and e["hit_fx"] == "",
		),
		"Nicolas: o modo Punho em Chamas não dispara projétil",
	)
	check(
		defender.damage == 7 and int(defender.dot_markers.get("queimadura", 0)) == 1,
		"Nicolas: punho causa 3, aplica Queimadura e depois combate",
	)

	g = _new_game()
	_quiet(g)
	nicolas = _put(g, 0, "nicolas")
	defender = _put(g, 1, "t_nicolas_fire")
	defender.exhausted = true
	_hit(g, nicolas, defender.uid)
	g.choose_effect_option(0, 1)
	check(
		defender.damage == 7 and int(defender.dot_markers.get("queimadura", 0)) == 0,
		"Nicolas: respeita imunidade inata de Fogo à Queimadura",
	)

	g = _new_game()
	_quiet(g)
	nicolas = _put(g, 0, "nicolas")
	defender = _put(g, 1, "t_nicolas_target")
	other = _put(g, 1, "t_nicolas_target")
	other.magic_shield = true
	defender.exhausted = true
	_hit(g, nicolas, defender.uid)
	g.choose_effect_option(0, 0, other.uid)
	check(other.damage == 0 and not other.magic_shield, "Nicolas: Escudo Mágico bloqueia o tiro escolhido")

	g = _new_game()
	_quiet(g)
	nicolas = _put(g, 0, "nicolas")
	var leader_hp: int = g.players[1]["leader_hp"]
	_hit(g, nicolas)
	check(g.phase != "effect_choice" and int(g.players[1]["leader_hp"]) == leader_hp - 4, "Nicolas: atacar Líder não oferece escolha")

	g = _new_game()
	_quiet(g)
	nicolas = _put(g, 0, "nicolas")
	defender = _put(g, 1, "t_nicolas_target")
	defender.exhausted = true
	_hit(g, nicolas, defender.uid)
	check(not SimpleAI.step(g, 0).is_empty() and g.phase != "effect_choice", "Nicolas: IA escolhe e retoma o combate")


func _test_generic_effect_choice() -> void:
	var options := [
		{ "title": "Um", "detail": "Recupera 1.", "effects": [{ "action": "heal_leader", "target": "own_leader", "amount": 1 }] },
		{ "title": "Três", "detail": "Recupera 3.", "effects": [{ "action": "heal_leader", "target": "own_leader", "amount": 3 }] },
	]
	_tcard(
		"t_choice_enter",
		1,
		2,
		[
			{ "trigger": "on_enter", "action": "choose_effect", "target": "none", "options": options },
			{ "trigger": "on_enter", "action": "damage", "target": "enemy_leader", "amount": 2 },
		],
	)
	var g := _new_game()
	_quiet(g)
	g.players[0]["leader_hp"] -= 5
	var own_hp: int = g.players[0]["leader_hp"]
	var enemy_hp: int = g.players[1]["leader_hp"]
	_put(g, 0, "t_choice_enter")
	check(
		g.phase == "effect_choice" and int(g.players[1]["leader_hp"]) == enemy_hp,
		"Escolha: Ao Entrar pausa antes dos efeitos seguintes",
	)
	g.choose_effect_option(0, 1)
	check(
		int(g.players[0]["leader_hp"]) == own_hp + 3 and int(g.players[1]["leader_hp"]) == enemy_hp - 2,
		"Escolha: Ao Entrar resolve opção e continua em ordem",
	)
	check(g.phase == "main", "Escolha: Ao Entrar retorna à fase principal")

	_tspell(
		"t_choice_spell",
		"lento",
		[
			{ "trigger": "on_play", "action": "choose_effect", "target": "none", "options": options },
			{ "trigger": "on_play", "action": "damage", "target": "enemy_leader", "amount": 2 },
		],
	)
	g = _new_game()
	_quiet(g)
	g.players[0]["leader_hp"] -= 5
	own_hp = int(g.players[0]["leader_hp"])
	enemy_hp = int(g.players[1]["leader_hp"])
	var spell_uid := _give(g, 0, "t_choice_spell")
	g.play_card(0, spell_uid)
	for i in 4:
		if g.phase == "effect_choice":
			break
		g.pass_priority(g.decider())
	check(
		g.phase == "effect_choice" and int(g.players[1]["leader_hp"]) == enemy_hp,
		"Escolha: feitiço pausa antes dos efeitos seguintes",
	)
	check(
		not g.players[0]["graveyard"].any(
			func(card: Card):
				return card.uid == spell_uid,
		),
		"Escolha: feitiço só vai ao cemitério após resolver",
	)
	g.choose_effect_option(0, 1)
	check(
		int(g.players[0]["leader_hp"]) == own_hp + 3 and int(g.players[1]["leader_hp"]) == enemy_hp - 2,
		"Escolha: feitiço resolve opção e continuação",
	)
	check(
		g.phase == "main"
		and g.players[0]["graveyard"].any(
			func(card: Card):
				return card.uid == spell_uid,
		),
		"Escolha: feitiço termina no cemitério e devolve prioridade",
	)

	g = _new_game()
	_quiet(g)
	g.players[0]["leader_hp"] -= 5
	_put(g, 0, "t_choice_enter")
	check(not SimpleAI.step(g, 0).is_empty() and g.phase == "main", "Escolha: IA responde a opções sem alvo de combate")

	g = _new_game()
	_quiet(g)
	_put(g, 0, "arauto_repeteco")
	g.players[0]["leader_hp"] -= 8
	own_hp = int(g.players[0]["leader_hp"])
	enemy_hp = int(g.players[1]["leader_hp"])
	_put(g, 0, "t_choice_enter")
	g.choose_effect_option(0, 0)
	check(
		g.phase == "effect_choice" and int(g.players[0]["leader_hp"]) == own_hp + 1 and int(g.players[1]["leader_hp"]) == enemy_hp - 2,
		"Escolha: Arauto repete o Ao Entrar e pede uma nova escolha",
	)
	g.choose_effect_option(0, 1)
	check(
		int(g.players[0]["leader_hp"]) == own_hp + 4 and int(g.players[1]["leader_hp"]) == enemy_hp - 4,
		"Escolha: repetição completa os efeitos em ordem",
	)

	var nested := [
		{
			"title": "Aninhada",
			"effects": [
				{ "action": "choose_effect", "target": "none", "options": options },
				{ "action": "damage", "target": "enemy_leader", "amount": 1 },
			],
		}
	]
	_tcard(
		"t_nested_choice",
		1,
		2,
		[
			{ "trigger": "on_enter", "action": "choose_effect", "target": "none", "options": nested },
			{ "trigger": "on_enter", "action": "damage", "target": "enemy_leader", "amount": 2 },
		],
	)
	g = _new_game()
	_quiet(g)
	g.players[0]["leader_hp"] -= 5
	own_hp = int(g.players[0]["leader_hp"])
	enemy_hp = int(g.players[1]["leader_hp"])
	_put(g, 0, "t_nested_choice")
	g.choose_effect_option(0, 0)
	check(
		g.phase == "effect_choice" and int(g.players[1]["leader_hp"]) == enemy_hp,
		"Escolha: opção aninhada pausa ambas as continuações",
	)
	g.choose_effect_option(0, 1)
	check(
		int(g.players[0]["leader_hp"]) == own_hp + 3 and int(g.players[1]["leader_hp"]) == enemy_hp - 3 and g.phase == "main",
		"Escolha: opção aninhada e continuações resolvem em ordem",
	)

	_tcard("t_choice_context", 1, 2, [])
	for draw_before in [true, false]:
		g = _new_game()
		_quiet(g)
		var source := _put(g, 0, "t_choice_context")
		var context := EffectContext.new(g, 0)
		context.self_uid = source.uid
		var draw := { "action": "draw_discounted", "target": "none", "min_base_cost": 0 }
		var bounce := { "action": "return_to_hand", "target": "self", "needs_drawn_card": true }
		var choice := {
			"action": "choose_effect",
			"target": "none",
			"options": [{ "title": "Contexto", "effects": [bounce if draw_before else draw] }],
		}
		g._run_effects(context, [draw, choice] if draw_before else [choice, bounce])
		g.choose_effect_option(0, 0)
		check(
			g.find_unit(source.uid) == null,
			"Escolha: preserva a carta comprada %s da opção" % ("antes" if draw_before else "depois"),
		)


## No momentum and no leader ability, so only test cards give plays.
func _quiet(g: GameState) -> void:
	for p in 2:
		g.players[p]["reservoir"].clear() # the free starting Reservoir card would otherwise bring the Momentum back
		g.players[p]["momentum"] = 0
		g.players[p]["momentum_float"] = 0
		g.players[p]["battery"] = 0
		g.players[p]["ability_used"] = true


func _tcard(id: String, atk: int, hp: int, effects: Array) -> void:
	CardDB.data()["cards"][id] = {
		"name": id,
		"type": "unit",
		"rarity": "common",
		"essence": "neutra",
		"cost": 1,
		"atk": atk,
		"hp": hp,
		"keywords": [],
		"art": "",
		"effects": effects,
		"text": "",
		"flavor": "",
	}


func _tunit(id: String, rarity: String, cost: int, essence: String, extra: Dictionary = { }) -> void:
	var card := {
		"name": id,
		"set": 1,
		"type": "unit",
		"rarity": rarity,
		"essence": essence,
		"cost": cost,
		"atk": 1,
		"hp": 2,
		"keywords": [],
		"art": "",
		"effects": [],
		"text": "",
		"flavor": "",
	}
	card.merge(extra, true)
	CardDB.data()["cards"][id] = card


func _tsummon_random(id: String, options: Dictionary) -> void:
	var effect := { "trigger": "on_enter", "action": "summon_random", "target": "none" }
	effect.merge(options, true)
	_tcard(id, 1, 1, [effect])


## "listen": a card reacting to an event from anywhere, written only in JSON.
## Fixture: when the enemy Leader falls below 12 life and I control 4+ units, 3 damage to all enemy units.
func _test_listeners() -> void:
	_tcard(
		"t_cross",
		1,
		9,
		[
			{
				"listen": "leader_damaged",
				"scope": "enemy",
				"if": {
					"all": [
						{ "crossed_below": { "who": "enemy", "value": 12 } },
						{ "compare": { "stat": "units", "who": "self", "op": ">=", "value": 4 } },
					]
				},
				"action": "damage",
				"target": "all_enemy_units",
				"amount": 3,
			}
		],
	)
	_tcard("t_tough", 1, 9, [])
	var g := _new_game()
	_put(g, 0, "t_cross")
	for i in 3:
		_put(g, 0, "t_tough")
	var victim := _put(g, 1, "t_tough")
	g.players[1]["leader_hp"] = 14
	g.deal_damage(GameState.LEADER_UID[1], 1, null)
	g.check_state()
	check(g.find_unit(victim.uid).damage == 0, "listen: 13 life has not crossed 12 yet")
	g.deal_damage(GameState.LEADER_UID[1], 3, null)
	g.check_state()
	check(g.find_unit(victim.uid).damage == 3, "listen: crossing below 12 with 4 units hits all enemy units")
	g.deal_damage(GameState.LEADER_UID[1], 1, null)
	g.check_state()
	check(g.find_unit(victim.uid).damage == 3, "listen: fires once, not while the life stays below")

	g = _new_game()
	_put(g, 0, "t_cross")
	for i in 2:
		_put(g, 0, "t_tough") # only 3 units
	victim = _put(g, 1, "t_tough")
	g.players[1]["leader_hp"] = 14
	g.deal_damage(GameState.LEADER_UID[1], 3, null)
	check(g.find_unit(victim.uid).damage == 0, "listen: the if (4+ units) is not met with 3")

	g = _new_game()
	_put(g, 1, "t_cross") # the enemy owns it: scope "enemy" means the card's own Leader does not count
	for i in 3:
		_put(g, 1, "t_tough")
	victim = _put(g, 0, "t_tough")
	g.players[1]["leader_hp"] = 14
	g.deal_damage(GameState.LEADER_UID[1], 3, null)
	check(g.find_unit(victim.uid).damage == 0, "listen: scope enemy ignores its own Leader")

	# the other listenable events: unit_damaged, card_drawn, turn_started, turn_ended
	_tcard("t_pain", 1, 20, [{ "listen": "unit_damaged", "scope": "self", "action": "buff", "target": "self", "atk": 1 }])
	_tcard(
		"t_reader",
		1,
		9,
		[{ "listen": "card_drawn", "scope": "ally", "zones": "any", "action": "buff", "target": "self", "hp": 1 }],
	)
	_tcard("t_clock", 1, 9, [{ "listen": "turn_ended", "scope": "ally", "action": "buff", "target": "self", "atk": 2 }])
	g = _new_game()
	var hurt := _put(g, 0, "t_pain")
	g.deal_damage(hurt.uid, 2, null)
	g.check_state()
	check(g.find_unit(hurt.uid).atk == 2, "listen: unit_damaged fires for the unit hurt")
	g = _new_game()
	var reader := _put(g, 0, "t_reader")
	g._draw(0, 1)
	g._draw(1, 1)
	g.check_state()
	check(g.find_unit(reader.uid).hp == 10, "listen: card_drawn with scope ally counts only own draws")
	g = _new_game()
	var clock := _put(g, 0, "t_clock")
	g.end_turn(0)
	check(g.find_unit(clock.uid).atk == 3, "listen: turn_ended fires at the end of its owner's turn")

	# A Plant entering supplies the event source itself, and the custom temporary Vida lasts
	# until that unit's controller starts their next turn.
	_tcard(
		"t_growth",
		1,
		3,
		[
			{
				"listen": "unit_entered",
				"scope": "ally",
				"zones": ["board"],
				"when": { "plant": true },
				"action": "buff",
				"target": "event_source",
				"hp_temp_until_next_turn": 1,
			}
		],
	)
	g = _new_game()
	_put(g, 0, "t_growth")
	var entering_plant := _put(g, 0, "mudinha_do_dossel")
	var entering_human := _put(g, 0, "guardia_dos_ninhos")
	g.check_state()
	check(entering_plant.temp_hp_until_next_turn == 1, "listen unit_entered: Planta recebe Vida temporária até o próximo turno")
	check(entering_human.temp_hp_until_next_turn == 0, "listen unit_entered: não dispara para unidade que não é Planta")


func _test_triggers() -> void:
	_tcard("t_atk", 1, 5, [{ "trigger": "on_attack", "action": "damage", "target": "enemy_leader", "amount": 2 }])
	_tcard("t_chd", 1, 5, [{ "trigger": "on_challenged", "action": "buff", "target": "self", "atk": 3, "temp": true }])
	_tcard("t_turn", 1, 5, [{ "trigger": "on_turn_end", "action": "buff", "target": "self", "atk": 1, "hp": 1 }])
	_tcard("t_hurt", 1, 9, [{ "trigger": "on_survive_damage", "action": "damage", "target": "opposed_unit", "amount": 1 }])
	var g := _new_game()
	var a := _put(g, 0, "t_atk")
	var hp: int = g.players[1]["leader_hp"]
	_hit(g, a)
	check(g.players[1]["leader_hp"] == hp - 3, "Ao Atacar no Líder (2 do efeito + 1 do golpe)")

	g = _new_game()
	_quiet(g)
	var a2 := _put(g, 0, "t_atk")
	var wall_target := _put(g, 1, "t_turn")
	wall_target.exhausted = true
	hp = g.players[1]["leader_hp"]
	_hit(g, a2, wall_target.uid)
	check(g.players[1]["leader_hp"] == hp - 2, "Ao Atacar também dispara ao desafiar")

	g = _new_game()
	_quiet(g)
	var at := _put(g, 0, "kai")
	var challenged := _put(g, 1, "t_chd")
	challenged.exhausted = true
	_hit(g, at, challenged.uid)
	check(g.find_unit(challenged.uid).temp_atk == 3 and g.find_unit(at.uid) == null, "Ao Ser Desafiada: +3 ATK antes de revidar")

	g = _new_game()
	var tt := _put(g, 0, "t_turn")
	g.end_turn(0)
	check(g.find_unit(tt.uid).atk == 2 and g.find_unit(tt.uid).hp == 6, "on_turn_end fires")

	g = _new_game()
	var h := _put(g, 1, "t_hurt")
	g.deal_damage(h.uid, 1, null)
	check(g.find_unit(h.uid).damage == 1, "on_survive_damage no-source safe")

	# Cartas reais: Dlorafya, Salamandra, Espírito da Maré, Ronan
	g = _new_game()
	var ally := _put(g, 0, "kai")
	var foe := _put(g, 1, "sentinela_coral") # 1/4
	var foe2 := _put(g, 1, "tritao_lanceiro") # 2/2
	var d := _put(g, 0, "dlorafya")
	check(g.find_unit(ally.uid).damage == 1, "dlorafya: ally igneo takes 1")
	g.check_state()
	check(
		g.find_unit(foe.uid).damage == 3 and int(g.find_unit(foe.uid).dot_markers.get("queimadura", 0)) == 1
		and g.find_unit(foe2.uid) == null,
		"dlorafya: enemies take 3 e recebem Queimadura",
	)
	check(g.find_unit(d.uid).damage == 1, "dlorafya: self takes 1")

	g = _new_game()
	var sal := _put(g, 0, "salamandra")
	hp = g.players[1]["leader_hp"]
	_hit(g, sal)
	check(g.players[1]["leader_hp"] == hp - 3, "salamandra Ao Atacar (1 + 2 hit)")

	g = _new_game()
	var lord := _put(g, 0, "lord_of_the_shadowflame")
	_tcard("t_big77", 7, 7, [])
	var big := _put(g, 1, "t_big77")
	big.exhausted = true
	_hit(g, lord, big.uid)
	check(g.find_unit(big.uid) == null, "lorde Ao Desafiar: 2 + 5 de combate matam uma 7/7")

	g = _new_game()
	var kai2 := _put(g, 0, "kai")
	var sp := _put(g, 1, "tritao_lanceiro")
	sp.exhausted = true
	_hit(g, kai2, sp.uid)
	check(g.find_unit(kai2.uid).damage == 1, "tritão Ao Ser Desafiada: 1 de dano no atacante")

	g = _new_game()
	_quiet(g)
	var tide := _put(g, 1, "espirito_da_mare")
	tide.exhausted = true
	g.players[1]["leader_hp"] = 10
	_hit(g, _put(g, 0, "serpente_marinha"), tide.uid)
	check(g.players[1]["leader_hp"] == 12, "espírito da maré Ao Ser Desafiada: cura 2 do Líder")

	g = _new_game()
	var ron := _put(g, 0, "ronan")
	g.deal_damage(ron.uid, 1, null)
	g.check_state()
	check(g.find_unit(ron.uid).atk == 5, "ronan Ao Sobreviver a Dano +1 atk")

	g = _new_game()
	var vig := _put(g, 0, "vigia_do_farol_do_norte")
	var hand_n: int = g.players[0]["hand"].size()
	g.deal_damage(vig.uid, 5, null)
	g.check_state()
	g.check_state()
	check(g.players[0]["hand"].size() == hand_n + 1, "vigia Ao Morrer draws 1")

	g = _new_game()
	var h0: int = g.players[0]["hand"].size()
	var h1: int = g.players[1]["hand"].size()
	_put(g, 0, "engenheiro_louco")
	check(
		g.players[0]["hand"].size() == h0 + 2 and g.players[1]["hand"].size() == h1 + 1,
		"engenheiro louco: você compra 2, o oponente compra 1",
	)

	_tcard("t_wall", 1, 9, [])
	# Estrondador Ígneo: hits the middle of the enemy board (1 unit if odd, the 2 middle ones if even)
	for wall_count in [1, 2, 3, 4]:
		g = _new_game()
		var estr := _put(g, 0, "estrondador_igneo")
		var walls: Array = []
		for _i in wall_count:
			walls.append(_put(g, 1, "t_wall"))
		_quiet(g)
		_hit(g, estr)
		var damages: Array = []
		for w in walls:
			damages.append(int(g.find_unit(w["uid"]).damage))
		var expected: Array = { 1: [2], 2: [2, 2], 3: [0, 2, 0], 4: [0, 2, 2, 0] }[wall_count]
		check(damages == expected, "estrondador hits the center of %d enemy units (%s)" % [wall_count, str(damages)])

	# Fênix Menor: dies, revives as 1/1 with no effects
	g = _new_game()
	var f := _put(g, 0, "fenix_menor")
	check(f.atk == 2 and f.hp == 2, "fenix is 2/2")
	g.deal_damage(f.uid, 5, null)
	g.check_state()
	check(g.find_unit(f.uid) == null, "fenix original died")
	check(g.players[0]["board"].size() == 1, "fenix revived")
	var r: Card = g.players[0]["board"][0]
	check(r.card_id == "fenix_menor" and r.atk == 1 and r.hp == 1, "revived as 1/1")
	check(g.card_of(r)["effects"].is_empty() and g.card_of(r)["text"] == "", "revived has no text/effects")
	g.deal_damage(r.uid, 5, null)
	g.check_state()
	check(g.players[0]["board"].is_empty(), "revived fenix stays dead")


func _test_elite_limits() -> void:
	var leader: String = DeckDB.get_deck("fogo")["leader"]
	var base: Dictionary = DeckDB.get_deck("fogo")["cards"].duplicate()
	check(DeckDB.validate_cards(leader, base).is_empty(), "fogo: legal")
	# só as cópias de campeão contam para o limite: 6 x 4 = 24 exatos, depois 25
	var champions_only: Dictionary = {
		"kael_drath_vulcano": 4,
		"ivan_ignisar": 4,
		"lord_of_the_shadowflame": 4,
		"vulnara": 4,
		"kai": 4,
		"victoria": 4,
	}
	check(DeckDB.stats(leader, champions_only)["elite"] == 24, "fogo: 24 campeões")
	check(
		DeckDB.validate_cards(leader, champions_only).filter(
			func(e):
				return "Campeões" in e,
		).is_empty(),
		"24 campeões é legal",
	)
	# one more champion copy goes over the cap
	champions_only["irina_lancachamas"] = 1
	check(
		not DeckDB.validate_cards(leader, champions_only).filter(
			func(e):
				return "Campeões" in e,
		).is_empty(),
		"25 campeões é ilegal",
	)
	champions_only.erase("irina_lancachamas")
	# legendary default is 3 copies
	_tcard("t_lenda", 1, 1, [])
	CardDB.card("t_lenda")["rarity"] = "legendary"
	var lenda_deck: Dictionary = { "t_lenda": 4 }
	check(
		not DeckDB.validate_cards(leader, lenda_deck).filter(
			func(e):
				return "mais de 3 cópias" in e,
		).is_empty(),
		"lendária: 4 cópias é ilegal",
	)
	lenda_deck["t_lenda"] = 3
	check(
		DeckDB.validate_cards(leader, lenda_deck).filter(
			func(e):
				return "t_lenda" in e,
		).is_empty(),
		"lendária: 3 cópias é legal",
	)
	# legendaries are not elite: 3 more of them on top of the 24 champions stay legal for the cap
	champions_only["t_lenda"] = 3
	check(
		DeckDB.validate_cards(leader, champions_only).filter(
			func(e):
				return "Campeões" in e,
		).is_empty(),
		"lendárias não entram no limite de campeões",
	)


func _test_vegetal() -> void:
	var g := GameState.new("vegetal", "fogo", 4242)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	_quiet(g)
	# Thalvaressa: on her owner's turn, each of the first 2 tokens gives +1 Vida to ANOTHER random plant
	# (never the token that just entered, never a non-plant)
	var human_ally := _put(g, 0, "guardia_dos_ninhos") # put first: her own Ao Entrar would buff a plant already on the board
	var plant_ally := _put(g, 0, "semente_teimosa")
	g.check_state()
	# Semente Teimosa summons a Mudinha of its own on entering, and that token already fires the passive once: reset the turn's uses
	# so the checks below start from a clean slate, and measure the plant's Vida only after that first buff
	g.players[0]["passive_uses"] = 0
	g.players[0]["passive_used"] = false
	var plant_base_hp: int = plant_ally.hp
	for seedling: Card in g.players[0]["board"].duplicate(): # and take that Mudinha off the board, or it would be a second plant for the passive to pick
		if seedling.card_id == "mudinha_do_dossel":
			g.players[0]["board"].erase(seedling)
	var human_base_hp: int = int(CardDB.card("guardia_dos_ninhos")["hp"])
	var first_token := _put(g, 0, "mudinha_do_dossel")
	g.check_state()
	check(first_token.hp == 1 and first_token.atk == 0, "Thalvaressa: a ficha invocada não recebe o próprio Crescimento do Dossel")
	check(
		plant_ally.hp == plant_base_hp + 1 and plant_ally.atk == int(CardDB.card("semente_teimosa")["atk"]),
		"Thalvaressa: a outra planta aliada ganha só +1 de Vida",
	)
	check(human_ally.hp == human_base_hp, "Thalvaressa: aliado que não é planta não recebe o buff")
	var second_token := _put(g, 0, "mudinha_do_dossel")
	g.check_state()
	var tokens_hp_gained: int = (first_token.hp - 1) + (second_token.hp - 1)
	check((plant_ally.hp - plant_base_hp) + tokens_hp_gained == 2, "Thalvaressa: o segundo trigger do turno também dispara")
	var third_token := _put(g, 0, "mudinha_do_dossel")
	g.check_state()
	var all_hp_gained: int = (plant_ally.hp - plant_base_hp) + (first_token.hp - 1) + (second_token.hp - 1) + (third_token.hp - 1)
	check(all_hp_gained == 2, "Thalvaressa: o terceiro trigger do turno não dispara (máximo 2)")
	# on the opponent's turn the passive stays silent
	g.active = 1
	g._start_turn(1, false)
	var hp_before_enemy_turn: int = all_hp_gained
	var token_on_enemy_turn := _put(g, 0, "mudinha_do_dossel")
	g.check_state()
	var hp_after_enemy_turn: int = (plant_ally.hp - plant_base_hp) + (first_token.hp - 1) + (second_token.hp - 1) + (
		third_token.hp - 1
	) + (token_on_enemy_turn.hp - 1)
	check(hp_after_enemy_turn == hp_before_enemy_turn, "Thalvaressa: fora do turno do dono o passivo não dispara")
	# Cultivador da Clareira: the +1/+1 goes to ANOTHER unit that was already there (not himself, not the token he summons).
	# Fresh game so the board from the Thalvaressa checks above does not get in the way.
	var garden := _new_game()
	var lone_gardener := _put(garden, 0, "cultivador_da_clareira")
	check(lone_gardener.atk == 2 and lone_gardener.hp == 3, "Cultivador: sozinho, ele não buffa a si mesmo")
	var gardener_ally := _put(garden, 0, "guardia_dos_ninhos")
	var stats_before_second: int = 0
	for unit: Card in garden.players[0]["board"]:
		stats_before_second += unit.atk + unit.hp + unit.temp_atk + unit.temp_hp
	var second_gardener := _put(garden, 0, "cultivador_da_clareira")
	check(second_gardener.atk == 2 and second_gardener.hp == 3, "Cultivador: não buffa a si mesmo com aliados em campo")
	var stats_after_second: int = 0
	for unit: Card in garden.players[0]["board"]:
		stats_after_second += unit.atk + unit.hp + unit.temp_atk + unit.temp_hp # the buff is temporary now, so it lives in temp_atk/temp_hp
	# second Cultivador (2/3) + exactly one temporary +2/+1 on a unit already in play
	check(
		stats_after_second - stats_before_second == (2 + 3) + 3,
		"Cultivador: o buff temporário +2/+1 caiu numa unidade que já estava em campo",
	)
	check(gardener_ally.hp >= 5, "Cultivador: Guardiã continua intacta ou buffada, nunca reduzida")
	# Thalvaressa with nobody to buff (only a non-plant and the token itself): the passive stays silent and keeps its uses
	var quiet_garden := GameState.new("vegetal", "fogo", 4243)
	quiet_garden.mulligan(0, [])
	quiet_garden.mulligan(1, [])
	_calm_start(quiet_garden)
	_quiet(quiet_garden)
	_put(quiet_garden, 0, "guardia_dos_ninhos")
	_put(quiet_garden, 0, "mudinha_do_dossel")
	quiet_garden.check_state()
	check(
		int(quiet_garden.players[0].get("passive_uses", 0)) == 0 and not quiet_garden.players[0]["passive_used"],
		"Thalvaressa: sem alvo válido o passivo não é anunciado nem gasta um uso",
	)
	_put(quiet_garden, 0, "semente_teimosa")
	quiet_garden.check_state() # Semente's own Mudinha fires the passive once on entering; start counting from here
	quiet_garden.players[0]["passive_uses"] = 0
	quiet_garden.players[0]["passive_used"] = false
	_put(quiet_garden, 0, "mudinha_do_dossel")
	quiet_garden.check_state()
	check(
		int(quiet_garden.players[0].get("passive_uses", 0)) == 1,
		"Thalvaressa: com uma planta aliada em campo o passivo volta a disparar",
	)
	# Flor Voraz uses one 1-damage roll per Attack, with a minimum of one, including the Leader in its pool.
	var spread := EffectRegistry.parse(
		{ "action": "damage", "target": "random_enemy_spread", "hits_from": "self_atk", "hits_from_min": 1, "amount": 1 }
	)
	var spread_picks: Array = spread.target.resolve(EffectContext.new(g, 0, ""), spread)
	check(spread_picks.size() == 1, "Flor Voraz: o piso de dano produz um sorteio")
	var only_face := spread_picks.all(
		func(uid: int) -> bool:
			return uid == GameState.LEADER_UID[1],
	)
	check(only_face, "Flor Voraz: sem unidades inimigas, o sorteio atinge o Líder")
	var flower := _put(g, 0, "flor_voraz")
	check(flower.atk == 0 and flower.hp == 1, "Flor Voraz: ficha 0/1")
	var hp_before: int = int(g.players[1]["leader_hp"])
	g.fire_trigger(flower, "on_turn_end")
	g.check_state()
	check(int(g.players[1]["leader_hp"]) == hp_before - 1, "Flor Voraz: com 0 de Ataque causa um golpe")
	flower.atk = 1
	g.fire_trigger(flower, "on_turn_end")
	g.check_state()
	check(int(g.players[1]["leader_hp"]) == hp_before - 2, "Flor Voraz: com 1 de Ataque causa um golpe")
	flower.atk = 3
	g.fire_trigger(flower, "on_turn_end")
	g.check_state()
	check(int(g.players[1]["leader_hp"]) == hp_before - 5, "Flor Voraz: com 3 de Ataque causa três golpes")


func _test_rusco() -> void:
	var r := CardDB.card("rusco")
	check(r["rarity"] == "champion" and r["essence"] == "neutra" and r["tribe"] == ["demihumano"], "rusco: champion neutro demihumano")
	check(
		int(r["cost"]) == 2 and int(r["atk"]) == 2 and int(r["hp"]) == 2 and r["keywords"] == ["escudo"],
		"rusco: 2/2 custo 2 com Escudo",
	)
	# Única: max_copies 1
	var leader: String = DeckDB.get_deck("fogo")["leader"]
	var base: Dictionary = DeckDB.get_deck("fogo")["cards"].duplicate()
	base["rusco"] = 2
	check(
		not DeckDB.validate_cards(leader, base).filter(
			func(e):
				return "mais de 1 cópia" in e,
		).is_empty(),
		"rusco: 2 cópias é ilegal",
	)
	base["rusco"] = 1
	check(
		DeckDB.validate_cards(leader, base).filter(
			func(e):
				return "rusco" in e,
		).is_empty(),
		"rusco: 1 cópia é legal",
	)
	# deck effect: fetches himself at end of turn only after playing a card with cost/ATK/HP == 2
	_tcard("t_one", 1, 1, [])
	_tcard("t_two", 1, 1, [])
	CardDB.card("t_two")["cost"] = 2
	_tcard("t_atk2", 2, 1, [])
	for case in [["t_one", false], ["t_two", true], ["t_atk2", true], ["", false]]:
		var g := _new_game()
		var a := g.active
		g.players[a]["momentum"] = 10
		var ru := Card.new(g._uid(), "rusco", a, "deck")
		g.players[a]["deck"].push_front(ru)
		if case[0] != "":
			var h := Card.new(g._uid(), case[0], a, "hand")
			g.players[a]["hand"].append(h)
			g.play_card(a, h.uid)
		g.end_turn(a)
		var on_board: bool = g.players[a]["board"].any(
			func(u: Card):
				return u.uid == ru.uid,
		)
		check(
			on_board == case[1] and g.players[a]["deck"].has(ru) != case[1] and not g.players[a]["hand"].has(ru),
			"rusco: carta '%s' -> entra em campo = %s" % [case[0], case[1]],
		)
	# the 2 Momentum is paid like an ability: Bateria first, then Momentum
	for case in [[2, 0, true], [0, 2, true], [1, 1, true], [1, 0, false], [0, 1, false]]:
		var gp := _new_game()
		var pa := gp.active
		var rup := Card.new(gp._uid(), "rusco", pa, "deck")
		gp.players[pa]["deck"].push_front(rup)
		gp.players[pa]["played_two"] = true
		gp.players[pa]["momentum"] = case[0]
		gp.players[pa]["battery"] = case[1]
		gp._finish_turn()
		var came: bool = gp.players[pa]["board"].any(
			func(u: Card):
				return u.uid == rup.uid,
		)
		check(
			came == case[2] and gp.players[pa]["deck"].has(rup) != case[2],
			"rusco: Momentum %d + Bateria %d -> entra = %s" % [case[0], case[1], case[2]],
		)
		if came:
			check(
				gp.players[pa]["momentum"] + gp.players[pa]["battery"] == case[0] + case[1] - 2
				and gp.players[pa]["battery"] == maxi(0, case[1] - 2),
				"rusco: paga 2, Bateria primeiro",
			)
	# a Rusco played from the hand does not come back by himself
	var g2 := _new_game()
	var b := g2.active
	g2.players[g2.active]["deck"] = g2.players[g2.active]["deck"].filter(
		func(c: Card):
			return c.card_id != "rusco",
	) # the fogo deck has its own
	var ru2 := Card.new(g2._uid(), "rusco", b, "hand")
	g2.players[b]["hand"].append(ru2)
	g2.players[b]["momentum"] = 10
	g2.play_card(b, ru2.uid)
	g2.end_turn(b)
	check(
		g2.players[b]["hand"].filter(
			func(c: Card):
				return c.card_id == "rusco",
		).is_empty(),
		"rusco: jogado da mão não volta sozinho",
	)
	# casting the Encarnação from the Santuário is playing a card too (Vael costs 2)
	var g3 := GameState.new("vael", "agua", 42)
	g3.mulligan(0, [])
	g3.mulligan(1, [])
	_calm_start(g3)
	var v := g3.active
	g3.players[v]["deck"] = g3.players[v]["deck"].filter(
		func(c: Card):
			return c.card_id != "rusco",
	)
	var ru3 := Card.new(g3._uid(), "rusco", v, "deck")
	g3.players[v]["deck"].push_front(ru3)
	g3.players[v]["momentum"] = 10
	check(g3.can_cast_incarnation(v), "rusco: dá pra conjurar o Vael do Santuário")
	g3.cast_incarnation(v)
	check(bool(g3.players[v]["played_two"]), "rusco: conjurar do Santuário conta como jogar uma carta 2")
	g3.end_turn(v)
	check(
		g3.players[v]["board"].any(
			func(u: Card):
				return u.uid == ru3.uid,
		),
		"rusco: entra depois de conjurar o Vael do Santuário",
	)


## GameState.deck_summon_watches feeds the glow and medallion on the deck pile: it must say what end_turn will do.
func _test_deck_summon_watches() -> void:
	var g0 := _new_game()
	g0.players[g0.active]["deck"] = g0.players[g0.active]["deck"].filter(
		func(c: Card):
			return c.card_id != "rusco",
	)
	check(g0.deck_summon_watches(g0.active).is_empty(), "vigia do deck: sem Rusco no deck, nada a vigiar")
	# states: waiting (condition not met), ready, blocked by Momentum, blocked by room, and not the owner's turn
	for case in [
		["sem carta 2", false, 10, 0, "waiting", ""],
		["pronto", true, 10, 0, "ready", ""],
		["pronto só com Bateria", true, 0, 2, "ready", ""],
		["falta Momentum", true, 1, 0, "blocked", "momentum"],
		["campo cheio", true, 10, 0, "blocked", "room"],
	]:
		var g := _new_game()
		var a := g.active
		g.players[a]["deck"] = g.players[a]["deck"].filter(
			func(c: Card):
				return c.card_id != "rusco",
		)
		var ru := Card.new(g._uid(), "rusco", a, "deck")
		g.players[a]["deck"].push_front(ru)
		g.players[a]["played_two"] = case[1]
		g.players[a]["momentum"] = case[2]
		g.players[a]["battery"] = case[3]
		if case[0] == "campo cheio":
			while g.has_free_slot(a):
				g.players[a]["board"].append(Card.new(g._uid(), "t_one", a, "board"))
		var watches := g.deck_summon_watches(a)
		check(
			watches.size() == 1 and watches[0]["uid"] == ru.uid and watches[0]["fee"] == 2,
			"vigia do deck (%s): uma entrada para o Rusco, custo 2" % case[0],
		)
		check(
			String(watches[0]["state"]) == case[4] and String(watches[0]["missing"]) == case[5],
			"vigia do deck (%s): estado %s/%s" % [case[0], case[4], case[5]],
		)
		# the promise matches the real thing
		var will_enter: bool = watches[0]["state"] == "ready"
		g._finish_turn()
		var came: bool = g.players[a]["board"].any(
			func(u: Card):
				return u.uid == ru.uid,
		)
		check(came == will_enter, "vigia do deck (%s): o aviso bate com o fim do turno" % case[0])
	# on the opponent's turn the deck's owner is not about to summon anything
	var go := _new_game()
	var other := 1 - go.active
	go.players[other]["deck"].push_front(Card.new(go._uid(), "rusco", other, "deck"))
	go.players[other]["played_two"] = true
	go.players[other]["momentum"] = 10
	var opposing := go.deck_summon_watches(other).filter(
		func(w):
			return w["card_id"] == "rusco",
	)
	check(not opposing.is_empty() and opposing[0]["state"] == "waiting", "vigia do deck: fora do turno do dono fica em espera")


## A typo in a card's JSON is reported on load instead of silently doing nothing.
func _test_card_validation() -> void:
	var errs := CardDB.errors()
	var before := errs.size()
	CardDB._validate_card(
		"teste",
		{
			"name": "x",
			"set": 1,
			"type": "unit",
			"cost": 1,
			"text": "",
			"atk": 1,
			"hp": 1,
			"keywords": ["vooo"],
			"effects": [
				{ "trigger": "on_entr", "action": "dammage", "target": "self" },
				{ "trigger": "on_enter", "action": "damage", "target": "inimigo", "if": "sempre" },
			],
		},
	)
	check(errs.size() - before == 5, "validação: keyword, trigger, action, target e if errados (%d)" % (errs.size() - before))
	errs.resize(before)
	CardDB._validate_effects(
		func(message: String):
			errs.append(message),
		[
			{
				"action": "choose_effect",
				"target": "none",
				"options": [
					{ "title": "Inválida", "effects": [{ "action": "não_existe", "target": "self" }] },
					{
						"title": "Dois alvos",
						"effects": [{ "action": "damage", "target": "enemy_unit" }, { "action": "buff", "target": "ally_unit" }],
					},
				],
			},
		],
	)
	check(errs.size() - before == 2, "validação: escolha verifica ações internas e não aceita dois tipos de alvo")
	errs.resize(before)
	CardDB._validate_effects(
		func(message: String):
			errs.append(message),
		[
			{
				"action": "choose_effect",
				"target": "none",
				"options": [{ "title": "Busca", "effects": [{ "action": "search_deck", "target": "none" }] }],
			},
			{ "action": "look_top", "target": "none" },
		],
	)
	check(errs.size() - before == 2, "validação: escolha rejeita outras telas na opção e na mesma lista")
	errs.resize(before)
	# A listener is presented as a Condicional on the physical card, so its full-screen rules text
	# must carry the same explicit label for CardView.colorize_rules to render it in orange and bold.
	for card_id in CardDB.data()["cards"]:
		if String(card_id).begins_with("t_"):
			continue # synthetic fixtures use intentionally terse text
		var cd: Dictionary = CardDB.card(card_id)
		var listeners: Array = cd.get("effects", []).filter(
			func(e: Dictionary):
				return e.has("listen"),
		)
		if not listeners.is_empty():
			var listener_text := String(cd.get("text", ""))
			# "No Fim do Seu Turno" is a generic trigger of its own (it just lives in an artifact, which has no
			# on_turn_end), so a card whose listeners all wait for turn_ended uses that label, not Condicional
			var only_turn_ended: bool = listeners.all(
				func(e: Dictionary):
					return e["listen"] == "turn_ended",
			)
			if only_turn_ended:
				check(
					listener_text.contains("No Fim do Seu Turno:"),
					"%s: listener de turn_ended precisa escrever 'No Fim do Seu Turno:' no texto" % card_id,
				)
			else:
				check(
					listener_text.contains("Condicional:") or listener_text.contains("Condicional ("),
					"%s: listener precisa escrever 'Condicional:' (ou 'Condicional (limite):') no texto" % card_id,
				)


func _test_sim() -> void:
	var wins := [0, 0, 0]
	for s in range(1, 41):
		var g := GameState.new("fogo" if s % 2 else "agua", "agua" if s % 2 else "fogo", s)
		var guard := 0
		while g.phase != "over" and guard < 3000:
			guard += 1
			var ev := SimpleAI.step(g, g.decider())
			if ev.is_empty():
				printerr("AI stuck: seed %d phase %s" % [s, g.phase])
				failures += 1
				break
		check(g.phase == "over", "seed %d finished (turn %d)" % [s, g.turn])
		if g.winner >= 0:
			var deck_win: String = g.players[g.winner]["deck_id"] if g.winner < 2 else "draw"
			wins[0 if deck_win == "fogo" else (1 if deck_win == "agua" else 2)] += 1
	print("sim fogo/agua/draw: ", wins)


func _test_ban() -> void:
	# Overdraw is kept in hand; at the end of the owner's turn they choose what to discard
	var g := _new_game()
	var pl: Dictionary = g.players[0]
	while pl["hand"].size() < GameState.HAND_LIMIT:
		pl["hand"].append(Card.new(g._uid(), "kai", 0, "hand"))
	var graveyard_before: int = pl["graveyard"].size()
	var banished_before: int = pl["banished"].size()
	g._draw(0, 2)
	g.flush_events()
	check(pl["hand"].size() == GameState.HAND_LIMIT + 2, "comprar com a mão cheia mantém as cartas na mão")
	_quiet(g)
	g.end_turn(0)
	check(g.phase == "discard", "mão acima do limite pede descarte no fim do turno")
	var pick: Array = [pl["hand"][0].uid, pl["hand"][1].uid]
	check(g.discard(0, [pick[0]]).is_empty(), "descartar menos que o necessário é recusado")
	var ev: Array = g.discard(0, pick)
	check(pl["hand"].size() == GameState.HAND_LIMIT and pl["graveyard"].size() == graveyard_before + 2, "descartou até o limite da mão")
	check(pl["banished"].size() == banished_before, "carta descartada vai ao cemitério, não é banida")
	check(
		ev.any(
			func(e):
				return e["type"] == "discard",
		)
		and not ev.any(
			func(e):
				return e["type"] == "ban",
		),
		"evento discard",
	)


func _test_ignisar() -> void:
	var ability: Dictionary = CardDB.leader("ivan_ignisar")["ability"]
	check(
		CardDB.leader("ivan_ignisar")["incarnation"] == "ivan_ignisar" and DeckDB.validate("ignisar_controle").is_empty(),
		"Ivan Ignisar: o deck Ignisar Controle é legal",
	)
	check(
		int(ability["cost"]) == 3 and ability["speed"] == "lento" and ability.get("once_per_turn", false),
		"Rescaldo: Lenta, custo 3, uma vez por turno",
	)
	var ivan: Dictionary = CardDB.card("ivan_ignisar")
	check(
		int(ivan["cost"]) == 7 and ivan["tribe"] == ["dragao_primordial", "dragao"],
		"Ivan Ignisar: custo 7, Dragão Primordial e Dragão",
	)
	# Gigante Vulcânico: 9 base, 5 less when the owner dealt 10+ damage to the opponent's Leader in their previous turn
	var gv: Dictionary = CardDB.card("gigante_vulcanico")
	var g := _new_game()
	_quiet(g)
	var a := g.active
	var o := g.opponent(a)
	var foe := _put(g, o, "kael_drath_vulcano")
	var own := _put(g, a, "kael_drath_vulcano")
	check(g.cost_of(a, gv) == 9 and int(gv["atk"]) == 7 and int(gv["hp"]) == 7, "gigante vulcânico: 7/7 custando 9")
	g.deal_damage(foe.uid, 4, null) # damage to units (enemy or own) does not count
	g.deal_damage(GameState.LEADER_UID[o], 5, null)
	g.deal_damage(own.uid, 4, null)
	g.end_turn(a)
	check(g.cost_of(a, gv) == 9, "gigante vulcânico: 5 de dano ao Líder -> custo base")
	# the opponent's turn counts too: 5 more damage to their Leader while it is their turn makes 10 in total
	check(g.window_progress(a, gv) == { "have": 5, "need": 10 }, "gigante vulcânico: o texto mostra 5 de 10 (faltam 5)")
	g.deal_damage(GameState.LEADER_UID[o], 5, null)
	check(g.window_progress(a, gv) == { "have": 10, "need": 10 }, "gigante vulcânico: o texto mostra 10 de 10")
	check(g.cost_of(a, gv) == 4, "gigante vulcânico: dano causado no turno do oponente também conta")
	g.end_turn(o)
	check(g.cost_of(a, gv) == 4, "gigante vulcânico: a janela ainda cobre o turno anterior no turno seguinte")
	# damage to the dealer's own Leader and Fadiga count for the opponent / nobody, never for the dealer
	g.deal_damage(GameState.LEADER_UID[a], 9, null)
	g.suffer_fatigue(o)
	check(
		g.players[a]["damage_this_round"] == 0 and g.players[o]["damage_this_round"] == 9,
		"gigante vulcânico: dano ao próprio Líder conta para o oponente; Fadiga não conta para ninguém",
	)
	g.end_turn(a)
	g.end_turn(o)
	g.deal_damage(foe.uid, 9, null)
	check(g.cost_of(a, gv) == 9, "gigante vulcânico: só dano a unidades, e a janela anterior já passou -> custo base")
	# Gigante Marinho: the same window for Vida recovered (the healing of the opponent's turn counts too)
	var gm: Dictionary = CardDB.card("gigante_marinho")
	g = _new_game()
	_quiet(g)
	a = g.active
	o = g.opponent(a)
	g.players[a]["leader_hp"] = 10
	check(g.cost_of(a, gm) == int(gm["cost"]), "gigante marinho: sem cura -> custo base")
	g._heal_leader(a, 3)
	g.end_turn(a)
	check(g.cost_of(a, gm) == int(gm["cost"]), "gigante marinho: 3 de cura -> custo base")
	check(g.window_progress(a, gm) == { "have": 3, "need": 8 }, "gigante marinho: o texto mostra 3 de 8 (faltam 5)")
	g._heal_leader(a, 5) # healed during the opponent's turn
	check(g.cost_of(a, gm) == int(gm["cost"]) - 5, "gigante marinho: cura no turno do oponente conta (3 + 5 = 8)")
	g.end_turn(o)
	check(g.cost_of(a, gm) == int(gm["cost"]) - 5, "gigante marinho: a janela ainda cobre o turno anterior no turno seguinte")
	g.end_turn(a)
	g.end_turn(o)
	check(g.cost_of(a, gm) == int(gm["cost"]), "gigante marinho: a cura antiga saiu da janela -> custo base")
	# the cost reduction is a Condicional on the card (it works from the hand), never a Constante
	for giant_id in ["gigante_vulcanico", "gigante_marinho", "gigante_eletrico"]:
		var giant_data: Dictionary = CardDB.card(giant_id)
		check(
			CardView._has_conditional_rule(giant_data) and not CardView._has_always_on_rule(giant_data),
			"%s: redução de custo é Condicional, não Constante" % giant_id,
		)
	# Transformar (8): Ivan Ignisar becomes the Primordial in place, still the Encarnação, and its Ao Entrar counts as damage dealt
	var primordial: Dictionary = CardDB.card("ivan_ignisar_primordial")
	check(
		ivan["transform"]["into"] == "ivan_ignisar_primordial"
		and int(ivan["transform"]["cost"]) == 8 and primordial.get("transform_only", false),
		"Ivan Ignisar: Transformar (8) em Ivan Ignisar Primordial",
	)
	_tcard("t_ivan_foe", 1, 5, [])
	g = _new_game()
	_quiet(g)
	a = g.active
	o = g.opponent(a)
	var dragon := _put(g, a, "ivan_ignisar")
	dragon.incarnation = true
	var victim := _put(g, o, "t_ivan_foe")
	var leader_before: int = g.players[o]["leader_hp"]
	g.players[a]["momentum"] = 8
	g.players[a]["battery"] = 0
	g.players[a]["damage_this_round"] = 0 # the base form's Ao Entrar already hit the Leader
	g.transform(a, dragon.uid)
	_resolve_stack(g)
	check(
		dragon.card_id == "ivan_ignisar_primordial" and dragon.incarnation and g.atk_of(dragon) == 8
		and g.has_kw(dragon, "voo") and g.has_kw(dragon, "sobrepujanca"),
		"Ivan Ignisar Primordial: 8/9 Voo Sobrepujança, ainda a Encarnação",
	)
	check(
		victim.damage == 3 and g.players[o]["leader_hp"] == leader_before - 3 and g.players[a]["damage_this_round"] == 3,
		"Ivan Ignisar Primordial: Ao Entrar causa 3 às unidades inimigas e 3 ao Líder",
	)
	check(not g.can_transform(a, dragon.uid), "Ivan Ignisar Primordial: não transforma de novo")


func _eletrica_game() -> GameState:
	var g := GameState.new("eletrica_greedy", "fogo", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false # same reason as in _new_game
	_quiet(g)
	return g


func _test_eletrica() -> void:
	var g := _eletrica_game()
	var a := g.active
	var o := g.opponent(a)
	# Voltexz / Fulgurvoltz: cost drops with Momentum left unspent, with a floor
	var vx: Dictionary = CardDB.card("voltexz")
	var fg: Dictionary = CardDB.card("fulgurvoltz")
	check(g.incarnation_cost(a) == 18 and g.cost_of(a, fg) == 14, "eletrica: custos base 18 e 14")
	# Voltexz drops 1 per plain Momentum left unspent (up to 4 per turn) on each turn that started with 2 or more
	# (the Bateria never counts); Fulgurvoltz counts only those turns
	var copy := g.find_card(_give(g, a, "voltexz")) # a loose copy in the hand cheapens by itself too
	g.players[a]["momentum"] = 3
	g.players[a]["battery"] = 1
	g.end_turn(a)
	g.players[o]["momentum"] = 0
	g.end_turn(o)
	check(
		g.incarnation_cost_mod(a) == -3 and g.players[a]["unspent_turns"] == 1,
		"eletrica: Voltexz cai 1 por Momentum sobrado (3), Fulgurvoltz conta o turno (3 ≥ 2)",
	)
	check(g.incarnation_cost_mod(o) == 0 and g.players[o]["unspent_turns"] == 0, "eletrica: sem Momentum sobrando não conta")
	check(g.incarnation_cost(a) == 15 and g.cost_of(a, fg) == 11, "eletrica: custo cai com o Momentum sobrado")
	check(copy.cost_mod == -3 and g.cost_of(a, vx, copy) == 15, "eletrica: a cópia na mão também fica mais barata")
	# what already sat in the Bateria at the start of the turn is not counted again
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 0
	g.players[a]["battery"] = 2
	g.end_turn(a)
	g.end_turn(o)
	check(
		g.incarnation_cost_mod(a) == 0 and g.players[a]["unspent_turns"] == 0,
		"eletrica: a Bateria cheia não conta como Momentum sobrando",
	)
	# spending on the opponent's turn reduces the savings (counted at the owner's next start)
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 3
	g.players[a]["battery"] = 2
	g.end_turn(a)
	g.players[a]["momentum"] = 1 # spent 2 during the opponent's turn
	g.end_turn(o)
	check(g.incarnation_cost_mod(a) == 0, "eletrica: gasto no turno do oponente deixa só 1 sobrando, Voltexz não cai (mínimo 2)")
	check(g.players[a]["unspent_turns"] == 0, "eletrica: só 1 sobrando não conta como turno de Fulgurvoltz (mínimo 2)")
	# the reduction per turn is capped at 4, however much was left over
	for left_over in [2, 4, 7]:
		g = _eletrica_game()
		a = g.active
		o = g.opponent(a)
		g.players[a]["momentum"] = left_over
		g.players[a]["battery"] = 0
		g.end_turn(a)
		g.end_turn(o)
		var expected_drop := mini(left_over, 4)
		check(
			g.incarnation_cost_mod(a) == -expected_drop and g.incarnation_cost(a) == 18 - expected_drop,
			"eletrica: Voltexz com %d sobrando cai %d (teto 4 por turno)" % [left_over, expected_drop],
		)
	# 4 left every turn: 4 turns take the Voltexz from 18 to 2, and the 5th finds no floor and takes her to 0
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	for round_number in 5:
		_fill_reservoir(g, a, 4) # 4 untapped cards left over, so each turn start sees 4 unspent
		g.players[a]["battery"] = 0
		g.end_turn(a)
		g.end_turn(o)
		if round_number == 3:
			check(g.incarnation_cost(a) == 2, "eletrica: 4 turnos com 4 sobrando levam a Voltexz a 2")
	check(g.incarnation_cost(a) == 0, "eletrica: sem piso, a Voltexz chega a 0 e a Encarnação nunca fica negativa")
	# without a floor the Voltexz reaches 0 (the Fulgurvoltz keeps her floor of 6)
	g = _eletrica_game()
	a = g.active
	g.add_cost_mod(a, null, -40)
	g.players[a]["unspent_turns"] = 40
	check(g.incarnation_cost(a) == 0 and g.cost_of(a, fg) == 6, "eletrica: Voltexz até 0 e piso 6 do Fulgurvoltz")
	# Gigante Elétrico: 9 base, 5 less with at least 2 plain Momentum left over, ignoring the Bateria.
	var gg: Dictionary = CardDB.card("gigante_eletrico")
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	check(g.cost_of(a, gg) == 9 and int(gg["atk"]) == 7 and int(gg["hp"]) == 7, "gigante: 7/7 custando 9")
	check(gg["keywords"] == ["sobrepujanca", "impeto"], "gigante: Sobrepujança e Ímpeto")
	g.players[a]["battery"] = 0
	g.players[a]["momentum"] = 1
	g.end_turn(a)
	g.end_turn(o)
	check(g.players[a]["unspent"] == 1 and g.cost_of(a, gg) == 9, "gigante: 1 sobrando não atinge o requisito")
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["battery"] = 0
	g.players[a]["momentum"] = 2
	g.end_turn(a)
	g.end_turn(o)
	check(g.players[a]["unspent"] == 2 and g.cost_of(a, gg) == 4, "gigante: 2 sobrando reduzem o custo")
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["battery"] = 2
	g.players[a]["momentum"] = 1
	g.end_turn(a)
	g.end_turn(o)
	check(g.cost_of(a, gg) == 9, "gigante: a Bateria já guardada não conta, 1 sobrando + 2 na Bateria não reduz")
	# Zefiran Varkesh: 12 base, 4 less when the turn began with more Momentum than the owner's maximum
	var zefiran: Dictionary = CardDB.card("zefiran_varkesh")
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	check(zefiran["keywords"] == ["rompante"] and int(zefiran["atk"]) == 7, "zefiran: 7 de Ataque com Rompante")
	for _round in 3: # past the second player's bonus turns, so only a real surplus can discount it
		g.end_turn(a)
		g.end_turn(o)
	check(g.cost_of(a, zefiran) == 12, "zefiran: turno normal -> custo base 12")
	g.players[a]["next_momentum"] = 1 # Espírito Carregado: +1 Momentum at the start of the next turn
	g.end_turn(a)
	g.end_turn(o)
	check(g.players[a]["turn_start_momentum"] > g.players[a]["max_momentum"], "zefiran: turno começou acima do máximo")
	check(g.cost_of(a, zefiran) == 8, "zefiran: começou com Momentum acima do máximo -> custa 8")
	g.end_turn(a)
	g.end_turn(o)
	check(g.cost_of(a, zefiran) == 12, "zefiran: o desconto vale só naquele turno")
	check(g.subito_cost(a, zefiran) == 10, "zefiran: Súbito custa 10 fixo")
	g.players[a]["turn_start_momentum"] = g.players[a]["max_momentum"] + 2
	check(g.cost_of(a, zefiran) == 8 and g.subito_cost(a, zefiran) == 10, "zefiran: o desconto não vale para o Súbito")
	# Fulgurvoltz: nothing on entry; Ao Ativar (5, Rápido) banishes the enemy units that are exhausted OR weaker (Ataque + Vida lower than its own 18)
	var fgd: Dictionary = CardDB.card("fulgurvoltz")
	check(fgd["activated"]["cost"] == 5 and fgd["activated"]["speed"] == "rapido", "fulgurvoltz: Ao Ativar custa 5, Rápido")
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	var fv := _put(g, a, "fulgurvoltz")
	var foe1 := _put(g, o, "tritao_lanceiro") # weak
	var foe2 := _put(g, o, "serpente_marinha") # weak, but we exhaust it too
	var foe_strong := _put(g, o, "serpente_marinha")
	foe_strong.hp = 30 # 18 or more: not weaker than Fulgurvoltz, and stays ready
	var foe_strong_tired := _put(g, o, "serpente_marinha")
	foe_strong_tired.hp = 30
	foe_strong_tired.exhausted = true # strong, but exhausted
	foe2.exhausted = true
	check(not g.find_unit(foe1.uid) == null, "fulgurvoltz: entrar não destrói nada")
	g.players[a]["momentum"] = 3
	g.players[a]["battery"] = 2 # Rápido: the Bateria helps pay the 5
	check(g.can_activate(a, fv.uid), "fulgurvoltz: Rápido, a Bateria ajuda a pagar")
	g.players[a]["momentum"] = 3
	g.players[a]["battery"] = 0
	check(not g.can_activate(a, fv.uid), "fulgurvoltz: 3 de Momentum não bastam")
	g.players[a]["momentum"] = 3
	g.players[a]["battery"] = 2
	g.auto_pass[o] = false
	g.activate(a, fv.uid)
	g.flush_events()
	check(
		g.stack.size() == 1 and g.players[a]["momentum"] == 0 and g.players[a]["battery"] == 0,
		"fulgurvoltz: vai para a pilha pagando 5",
	)
	g.pass_priority(o)
	g.flush_events()
	g.auto_pass[o] = true
	check(g.find_unit(foe1.uid) == null and g.find_unit(foe2.uid) == null, "fulgurvoltz: bane as fracas e as exauridas")
	check(g.find_unit(foe_strong_tired.uid) == null, "fulgurvoltz: bane também a forte quando exausta")
	check(
		not g.find_unit(foe_strong.uid) == null and not g.find_unit(fv.uid) == null,
		"fulgurvoltz: a forte e pronta fica, ele também",
	)
	# the Ao Ativar exhausts it: no second use, no attack, and now it can be challenged; a new turn refreshes it
	check(fgd["activated"].get("exhaust", false) and fv.exhausted, "fulgurvoltz: ativar o exaure")
	g.players[a]["momentum"] = 5
	check(not g.can_activate(a, fv.uid) and not g.can_attack(fv), "fulgurvoltz: exausto não ativa de novo nem ataca")
	# he has no Intimidação (only Sobrepujança, which works when he attacks), so even a weak unit may challenge him
	check(
		g.can_challenge(_put(g, o, "tritao_lanceiro"), fv) and g.can_challenge(_put(g, o, "serpente_marinha"), fv),
		"fulgurvoltz exausto: desafiável por qualquer unidade (sem Intimidação)",
	)
	var fv2 := _put(g, a, "fulgurvoltz")
	fv2.exhausted = true # e.g. it attacked this turn
	check(not g.can_activate(a, fv2.uid), "fulgurvoltz: quem atacou não ativa")
	# a counter on the stack stops it
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	fv = _put(g, a, "fulgurvoltz")
	foe1 = _put(g, o, "tritao_lanceiro")
	g.players[a]["momentum"] = 5
	g.players[o]["momentum"] = 5 # the ability now costs 5: above Negação's limit of 4, so it pays the +2
	var neg2 := _give(g, o, "negacao_de_neraqa")
	g.auto_pass[o] = false
	g.activate(a, fv.uid)
	g.flush_events()
	check(g.can_play(o, neg2), "fulgurvoltz: Negação de Neraqa pode responder")
	g.play_card(o, neg2, g.stack[0]["sid"])
	g.pass_priority(a)
	g.flush_events()
	check(g.stack.is_empty() and not g.find_unit(foe1.uid) == null, "fulgurvoltz: habilidade anulada, inimigas ficam")
	# Encarnação retirement uses the current cost (with reductions) plus the tax
	var l: Dictionary = g.players[a]["incarnation"]
	l["casts"] = 1
	g.players[a]["incarnation"]["cost_mod"] = 0
	check(g.incarnation_cost(a) == 19, "voltexz: sem redução, 2a conjuração custa 19")
	g.players[a]["incarnation"]["cost_mod"] = -10
	check(g.incarnation_cost(a) == 9, "voltexz: custo atual 8 + taxa 1 = 9")
	g.players[a]["incarnation"]["cost_mod"] = -30
	check(g.incarnation_cost(a) == 1, "voltexz: custo atual nunca abaixo de 0, só a taxa 1")
	g.players[a]["incarnation"]["cost_mod"] = -10
	l["in_zone"] = false
	g._incarnation_leaves(a)
	check(l["in_zone"] and not l.get("retired", false), "voltexz: volta ao Santuário com custo atual 9")
	g.players[a]["incarnation"]["cost_mod"] = -7
	l["in_zone"] = false
	g._incarnation_leaves(a)
	check(l["in_zone"] and not l.get("retired", false), "voltexz: custo atual 11 + taxa 1 = 12 ainda cabe no teto de Momentum")
	g.players[a]["incarnation"]["cost_mod"] = -5
	l["in_zone"] = false
	g._incarnation_leaves(a)
	check(l.get("retired", false), "voltexz: custo atual 13 + taxa 1 = 14 passa do teto e aposenta")
	# Espírito Carregado: the top deck card goes into the Reservoir tapped, so the Momentum only comes next turn
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	var top_card: Card = g.players[a]["deck"].back()
	var reservoir_before: int = g.players[a]["reservoir"].size()
	var momentum_before: int = g.players[a]["momentum"]
	_put(g, a, "espirito_carregado")
	check(
		g.players[a]["reservoir"].size() == reservoir_before + 1 and g.players[a]["reservoir"].has(top_card) and top_card.exhausted,
		"espírito carregado: a carta do topo vai para o Reservatório, virada",
	)
	check(g.players[a]["momentum"] == momentum_before, "espírito carregado: não dá Momentum no turno em que entra")
	g.players[a]["battery"] = 0 # keep Sobrecarga (full Bateria) out of the count
	g.end_turn(a)
	g.end_turn(o)
	check(not top_card.exhausted, "espírito carregado: a carta desvira no início do próximo turno e vira +1 Momentum")
	# Eletroad only grants a deposit for the turn it enters (it no longer gives Momentum)
	g.players[a]["leader_hp"] = g.players[o]["leader_hp"]
	_put(g, a, "eletroad")
	check(g.reservoir_store_limit(a) == 1, "eletroad: ao entrar permite armazenar 1 carta da mão neste turno")
	var cu := _give(g, a, "carga_acumulada")
	g.players[a]["momentum"] = 5
	g.players[a]["battery"] = 0
	g.play_card(a, cu, 0)
	g._resolve_stack()
	g.flush_events()
	check(g.players[a]["momentum"] == 6, "carga acumulada: custa 0, dá +1")
	# Voltexz Ao Entrar: +X/+X with X = Momentum left + 1 (no cap), Rapidez 1 for her other units (not herself)
	g = _eletrica_game()
	a = g.active
	var ally := _put(g, a, "jack")
	g.players[a]["momentum"] = 9
	g.players[a]["battery"] = 2
	var vs := _put(g, a, "voltexz")
	check(atk_ok(g, ally, 3 + 10, 5 + 10) and ally.rapidez_total() == 1, "voltexz: aliados +10/+10 (9 de Momentum + 1) e Rapidez 1")
	check(
		g.players[a]["momentum"] == 0 and g.players[a]["battery"] == 2,
		"voltexz: gasta todo o Momentum depois do bônus, sem tocar na Bateria",
	)
	check(g.atk_of(vs) == 8 and vs.rapidez_total() == 3, "voltexz: não bufa a si própria (ATK base 8, Rapidez 3 nativa)")
	g = _eletrica_game()
	a = g.active
	ally = _put(g, a, "jack")
	g.players[a]["momentum"] = 2
	_put(g, a, "faisca_viva")
	g._run_effect_dicts(a, CardDB.card("voltexz")["effects"], "on_enter", 0, 0)
	check(g.atk_of(ally) == 6 and g.players[a]["board"][0].hp == 8, "voltexz: 2 de Momentum restante dá +3/+3")
	g.players[a]["momentum"] = 0
	g._run_effect_dicts(a, CardDB.card("voltexz")["effects"], "on_enter", 0, 0)
	check(g.atk_of(ally) == 7 and g.players[a]["board"][0].hp == 9, "voltexz: sem Momentum sobrando, ainda dá +1/+1")
	# Voltexz turns 2+ unspent Momentum into a temporary self-buff at the start of her owner's turn.
	g = _eletrica_game()
	a = g.active
	var start_voltexz := _put(g, a, "voltexz")
	g.players[a]["unspent"] = 0
	g.bus().emit(GameEvent.new("turn_started", a))
	g.check_state()
	check(
		atk_ok(g, start_voltexz, 8, 6) and not start_voltexz.magic_shield,
		"voltexz: sem Momentum sobrando, não ganha o bônus de turno",
	)
	g = _eletrica_game()
	a = g.active
	start_voltexz = _put(g, a, "voltexz")
	g.players[a]["unspent"] = 1
	g.bus().emit(GameEvent.new("turn_started", a))
	g.check_state()
	check(
		atk_ok(g, start_voltexz, 8, 6) and not start_voltexz.magic_shield,
		"voltexz: 1 de Momentum sobrando não chega ao mínimo de 2",
	)
	g = _eletrica_game()
	a = g.active
	start_voltexz = _put(g, a, "voltexz")
	g.players[a]["unspent"] = 2
	g.bus().emit(GameEvent.new("turn_started", a))
	g.check_state()
	check(
		g.atk_of(start_voltexz) == 10 and start_voltexz.hp + start_voltexz.temp_hp == 7
		and start_voltexz.magic_shield and start_voltexz.magic_shield_until_end_turn,
		"voltexz: 2 de Momentum sobrando dá +2/+1 e Escudo Mágico temporários (ATQ %d, Vida %d+%d, escudo %s, fim %s, sobrou %d)"
		% [
			g.atk_of(start_voltexz),
			start_voltexz.hp,
			start_voltexz.temp_hp,
			start_voltexz.magic_shield,
			start_voltexz.magic_shield_until_end_turn,
			g.players[a]["unspent"],
		],
	)
	g.end_turn(a)
	check(
		atk_ok(g, start_voltexz, 8, 6) and not start_voltexz.magic_shield,
		"voltexz: o bônus de Momentum sobrando expira no fim do turno",
	)
	g = _eletrica_game()
	a = g.active
	start_voltexz = _put(g, a, "voltexz")
	start_voltexz.magic_shield = true
	start_voltexz.magic_shield_until_end_turn = true
	g.players[a]["unspent"] = 2
	g.bus().emit(GameEvent.new("turn_started", a))
	g.check_state()
	check(
		start_voltexz.magic_shield_until_end_turn and not start_voltexz.magic_shield_until_next_turn,
		"voltexz: o bônus temporário não torna permanente um Escudo Mágico já temporário",
	)
	# Jack: +1 attack per Momentum left at end of turn
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	var jk := _put(g, a, "jack")
	g.end_turn(a)
	check(g.atk_of(jk) == 3, "jack: sem Momentum sobrando não cresce")
	g.end_turn(o)
	g.players[a]["momentum"] = 2
	g.end_turn(a)
	check(g.atk_of(jk) == 5, "jack: Momentum sobrando dá +1 de Ataque por ponto")
	# Layla: +1 attack per damage taken, up to +3
	# Layla: +1 attack per damage taken, no cap
	var ly := _put(g, g.active, "layla")
	for i in 5:
		g.deal_damage(ly.uid, 1, null)
		g.check_state()
		ly.damage = 0
	check(g.atk_of(ly) == 9, "layla: +1 por dano, sem limite (%d)" % g.atk_of(ly))
	_tcard("t_layla_wall", 0, 20, []) # survives the fight, so the damage can be read
	# Layla: Ao Atacar, 1 de dano à unidade atacada (2 se Atordoada), e nada se o ataque for no Líder
	g = _new_game()
	_quiet(g)
	var layla_attacker := _put(g, g.active, "layla")
	var healthy_victim := _put(g, g.opponent(g.active), "t_layla_wall")
	healthy_victim.exhausted = true # only a tapped unit can be challenged
	_hit(g, layla_attacker, healthy_victim.uid)
	var combat_damage := layla_attacker.atk_total() # the challenge itself also hurts the victim
	check(
		healthy_victim.damage == combat_damage + 1,
		"layla: Ao Atacar causa 1 de dano à unidade atacada (%d)" % healthy_victim.damage,
	)
	g = _new_game()
	_quiet(g)
	layla_attacker = _put(g, g.active, "layla")
	var stunned_victim := _put(g, g.opponent(g.active), "t_layla_wall")
	g._apply_effect(g.active, { "action": "stun", "target": "enemy_unit" }, stunned_victim.uid)
	_hit(g, layla_attacker, stunned_victim.uid)
	check(
		stunned_victim.damage == layla_attacker.atk_total() + 2,
		"layla: Ao Atacar causa 2 de dano a uma unidade Atordoada (%d)" % stunned_victim.damage,
	)
	g = _new_game()
	_quiet(g)
	layla_attacker = _put(g, g.active, "layla")
	var leader_hp_before: int = g.players[g.opponent(g.active)]["leader_hp"]
	_hit(g, layla_attacker)
	check(
		g.players[g.opponent(g.active)]["leader_hp"] == leader_hp_before - layla_attacker.atk_total(),
		"layla: Ao Atacar não causa dano extra quando o alvo é o Líder",
	)
	# Victoria: Ao Atacar, +1 de Ataque permanente
	g = _new_game()
	_quiet(g)
	var vic := _put(g, 0, "victoria")
	_hit(g, vic)
	g.flush_events()
	check(g.atk_of(vic) == 3 and vic.atk == 3, "victoria: +1 de Ataque permanente ao atacar (%d)" % g.atk_of(vic))
	# Esquiva: the first combat damage per turn from a slower unit is avoided
	g = _eletrica_game()
	a = g.active
	o = g.opponent(a)
	var th := _put(g, o, "thorwells") # 5/6
	var weak := _put(g, a, "jack") # 2/4
	g.combat_damage = true
	g.deal_damage(th.uid, 2, weak)
	check(th.damage == 0, "esquiva: dano de combate de Rapidez menor é evitado")
	g.deal_damage(th.uid, 2, weak)
	check(th.damage == 2, "esquiva: só a primeira vez no turno")
	g.combat_damage = false
	g.turn += 1
	g.combat_damage = true
	var strong := _put(g, a, "voltexz") # Rapidez 3, same as Thorwells
	g.deal_damage(th.uid, 1, strong)
	check(th.damage == 3, "esquiva: Rapidez igual ou maior não é evitada")
	g.turn += 1
	g.deal_damage(th.uid, 1, weak)
	check(th.damage == 3, "esquiva: de novo no turno seguinte")
	g.combat_damage = false
	g.turn += 1
	g.deal_damage(th.uid, 1, weak)
	check(th.damage == 4, "esquiva: dano fora de combate não é evitado")
	# Esquiva with an override: Espírito Carregado dodges anything with Rapidez 0 (no Rapidez)
	var sp := _put(g, o, "espirito_carregado")
	var slow := _put(g, a, "jack")
	var fast := _put(g, a, "layla") # Rapidez 1
	g.turn += 1
	g.combat_damage = true
	g.deal_damage(sp.uid, 1, fast)
	check(sp.damage == 1, "esquiva (override): Rapidez 1 acerta")
	g.deal_damage(sp.uid, 1, slow)
	check(sp.damage == 1, "esquiva (override): sem Rapidez é evitada, mesmo com ATK maior")
	g.combat_damage = false
	# Sobrecarga: 3 or more Momentum left unspent until the untap gives a flat +1 Momentum this turn
	g = _eletrica_game()
	a = g.active
	g.players[a]["momentum"] = 0
	g.players[a]["unspent"] = 2
	g._fire_leader_passive(a, "on_turn_start")
	g.check_state()
	check(g.players[a]["momentum"] == 0, "sobrecarga: sobraram só 2, não chega ao mínimo de 3")
	g.players[a]["unspent"] = 3
	g._fire_leader_passive(a, "on_turn_start")
	g.check_state()
	check(g.players[a]["momentum"] == 1, "sobrecarga: sobraram 3, ganha 1 de Momentum")
	g.players[a]["momentum"] = 0
	g.players[a]["unspent"] = 9
	g._fire_leader_passive(a, "on_turn_start")
	g.check_state()
	check(g.players[a]["momentum"] == 1, "sobrecarga: sobrar mais não aumenta o ganho, continua 1")
	# below the threshold (or the first turn): the passive does not even show up in the Crônica
	g = _eletrica_game()
	a = g.active
	g.players[a]["unspent"] = 2
	g.flush_events()
	g._fire_leader_passive(a, "on_turn_start")
	check(not _has_event(g.flush_events(), "passive"), "sobrecarga: sem Momentum sobrando o bastante, não anuncia a passiva")
	g.players[a]["unspent"] = 3
	g._fire_leader_passive(a, "on_turn_start")
	check(_has_event(g.flush_events(), "passive"), "sobrecarga: com 3 sobrando, anuncia a passiva")


func _test_intimidacao() -> void:
	_tcard("t_int", 4, 4, [])
	CardDB.data()["cards"]["t_int"]["keywords"] = ["intimidacao"]
	_tcard("t_plain", 4, 4, [])
	_tcard("t_weak", 2, 3, [])
	_tcard("t_strong", 3, 3, [])
	_tcard("t_weak_taunt", 2, 3, [])
	CardDB.data()["cards"]["t_weak_taunt"]["keywords"] = ["provocacao"]
	_tcard("t_strong_taunt", 3, 3, [])
	CardDB.data()["cards"]["t_strong_taunt"]["keywords"] = ["provocacao"]
	# the defender with ATK 2 or less does not retaliate against an Intimidação attacker
	var g := _new_game()
	_quiet(g)
	var scary := _put(g, g.active, "t_int")
	var weak := _put(g, 1 - g.active, "t_weak")
	weak.exhausted = true
	_hit(g, scary, weak.uid)
	_pass_windows(g)
	check(g.find_unit(weak.uid) == null and g.hp_left(scary) == 4, "intimidação: defensor com ATK 2 ou menos não revida")
	# without the keyword the same defender hits back
	g = _new_game()
	_quiet(g)
	var plain := _put(g, g.active, "t_plain")
	weak = _put(g, 1 - g.active, "t_weak")
	weak.exhausted = true
	_hit(g, plain, weak.uid)
	_pass_windows(g)
	check(g.hp_left(plain) == 2, "intimidação: sem a palavra-chave o defensor revida")
	# ATK 3 retaliates normally, and a buff or debuff counts (the ATK of the moment)
	g = _new_game()
	_quiet(g)
	scary = _put(g, g.active, "t_int")
	var strong := _put(g, 1 - g.active, "t_strong")
	strong.exhausted = true
	_hit(g, scary, strong.uid)
	_pass_windows(g)
	check(g.hp_left(scary) == 1, "intimidação: defensor com ATK 3 revida")
	g = _new_game()
	_quiet(g)
	scary = _put(g, g.active, "t_int")
	weak = _put(g, 1 - g.active, "t_weak")
	weak.exhausted = true
	weak.atk = 3
	_hit(g, scary, weak.uid)
	_pass_windows(g)
	check(g.hp_left(scary) == 1, "intimidação: usa o ATK atual (buff faz o defensor revidar)")
	g = _new_game()
	_quiet(g)
	scary = _put(g, g.active, "t_int")
	strong = _put(g, 1 - g.active, "t_strong")
	strong.exhausted = true
	strong.atk = 2
	_hit(g, scary, strong.uid)
	_pass_windows(g)
	check(g.hp_left(scary) == 4, "intimidação: usa o ATK atual (debuff tira o revide)")
	# a Provocação with ATK 2 or less does not bar the Intimidação attacker (the Leader's face stays open)
	g = _new_game()
	_quiet(g)
	scary = _put(g, g.active, "t_int")
	plain = _put(g, g.active, "t_plain")
	var weak_taunt := _put(g, 1 - g.active, "t_weak_taunt")
	weak_taunt.exhausted = true
	_open_attacks(g)
	var leader_uid: int = GameState.LEADER_UID[1 - g.active]
	check(
		g.attack_targets(scary).has(leader_uid) and g.attack_targets(scary).has(weak_taunt.uid),
		"intimidação: Provocação fraca não obriga nem barra o atacante (pode ir no Líder ou desafiá-la)",
	)
	check(
		g.attack_targets(plain) == [weak_taunt.uid],
		"intimidação: a Provocação fraca continua obrigando atacantes sem a palavra-chave",
	)
	# a Provocação with ATK 3 still forces the Intimidação attacker
	g = _new_game()
	_quiet(g)
	scary = _put(g, g.active, "t_int")
	var strong_taunt := _put(g, 1 - g.active, "t_strong_taunt")
	strong_taunt.exhausted = true
	_open_attacks(g)
	check(g.attack_targets(scary) == [strong_taunt.uid], "intimidação: Provocação com ATK 3 ainda obriga o atacante")
	# Raiturus: Transformar (8) vira o Primordial 9/9 Intimidacao + Ímpeto sem usar a pilha
	g = _eletrica_game()
	var rt := _put(g, g.active, "tony_raiturus")
	g.players[g.active]["momentum"] = 8
	g.players[g.active]["battery"] = 0
	check(g.can_transform(g.active, rt.uid), "raiturus pode transformar com 8")
	g.transform(g.active, rt.uid)
	g.flush_events()
	check(
		rt.card_id == "tony_raiturus_primordial" and g.atk_of(rt) == 9 and rt.hp == 9
		and g.has_kw(rt, "intimidacao") and g.has_kw(rt, "impeto") and g.has_kw(rt, "voo") and g.stack.is_empty(),
		"raiturus vira o Primordial 9/9 Intimidacao + Ímpeto + Voo",
	)
	check(not g.can_transform(g.active, rt.uid), "o Primordial não transforma de novo")
	# a unit transformed the turn it entered is not summoning sick
	g = _eletrica_game()
	var fresh := _put(g, g.active, "tony_raiturus", false)
	g.players[g.active]["momentum"] = 8
	g.players[g.active]["battery"] = 0
	check(fresh.sick, "raiturus recém-jogado está com enjoo de invocação")
	g.transform(g.active, fresh.uid)
	g.flush_events()
	check(not fresh.sick and g.can_attack(fresh), "unidade transformada não tem enjoo de invocação")


func atk_ok(g: GameState, c: Card, atk: int, hp: int) -> bool:
	return g.atk_of(c) == atk and c.hp == hp


func _test_custo_e_contagem() -> void:
	# cost reductions aren't "Constante" (they work off the board) and still apply
	for id in ["voltexz", "fulgurvoltz"]:
		for e in CardDB.card(id)["effects"]:
			if e["action"] == "cost_reduction":
				check(
					e.get("trigger", "") == "" and not str(CardDB.card(id)["text"]).begins_with("Constante"),
					"%s: redução de custo não é Constante" % id,
				)
	var g := _new_game()
	var vag: Dictionary = CardDB.card("a_vagante_sombria")
	check(g.scale_count(0, vag) == -1, "carta sem escala: -1")
	_test_elefante_incomodante()
	_test_incomodante_shout()
	_test_saraya_kovan_package()
	_test_summon_copy_and_elephant_recall()


## Elefante Incomodante: Ataque e Vida = número de cópias aliadas em campo + 1.
func _test_elefante_incomodante() -> void:
	var g := _new_game()
	var elephant_data: Dictionary = CardDB.card("elefante_incomodante")
	check(g.scale_count(0, elephant_data) == 1, "elefante: sem cópias em campo, X vale 1")
	var first := _put(g, 0, "elefante_incomodante")
	g.check_state()
	check(g.atk_of(first) == 2 and first.hp_left() == 2, "elefante: sozinho já nasce 2/2")
	check(g.scale_count(0, elephant_data) == 2, "elefante: o frontend mostra X = cópias aliadas + 1")
	check(
		first.intrinsic_atk == 1 and first.intrinsic_hp == 1 and first.bonus_atk == 0 and first.bonus_hp == 0,
		"elefante: sua escala pertence aos atributos-base, não aos bônus",
	)
	check(
		CardView.stat_value_color(g.atk_of(first), first.atk + first.intrinsic_atk) == Color.WHITE
		and CardView.stat_value_color(first.hp_total(), first.hp + first.intrinsic_hp) == Color.WHITE,
		"elefante: seus atributos-base não aparecem em verde",
	)
	var first_instance := first.to_dict()
	first_instance["constant_sources"] = g.constant_sources_of(first)
	check(
		CardOverlay.StatModifiersPanel.rows_for(first.card_id, first_instance).is_empty(),
		"elefante: a escala-base não aparece como modificador no overlay",
	)
	var mirrored := Card.from_dict(first.to_dict(), "board", 0)
	check(
		mirrored.atk_total() == 2 and mirrored.hp_left() == 2 and mirrored.bonus_atk == 0,
		"elefante: atributos-base sobrevivem ao espelho de rede sem virar bônus",
	)
	g._apply_effect(0, { "action": "buff", "atk": 2, "hp": 1 }, first.uid, "elefante_incomodante")
	first_instance = first.to_dict()
	first_instance["constant_sources"] = g.constant_sources_of(first)
	var buff_rows := CardOverlay.StatModifiersPanel.rows_for(first.card_id, first_instance)
	check(
		g.atk_of(first) == 4 and first.hp_total() == 3 and buff_rows.size() == 1
		and int(buff_rows[0]["changes"]["atk"]) == 2 and int(buff_rows[0]["changes"]["hp"]) == 1,
		"elefante: bônus externo é separado dos atributos-base e aparece no overlay",
	)
	g._apply_effect(0, { "action": "silence" }, first.uid)
	check(
		g.atk_of(first) == 1 and first.hp_total() == 1 and first.intrinsic_atk == 0,
		"elefante: silêncio remove sua fórmula e os bônus",
	)
	g = _new_game()
	first = _put(g, 0, "elefante_incomodante")
	g.check_state()
	var second := _put(g, 0, "elefante_incomodante")
	g.check_state()
	check(
		g.atk_of(first) == 3 and first.hp_left() == 3 and g.atk_of(second) == 3 and second.hp_left() == 3,
		"elefante: dois são 3/3 cada",
	)
	var third := _put(g, 0, "elefante_incomodante")
	g.check_state()
	check(g.atk_of(third) == 4 and third.hp_left() == 4 and g.atk_of(first) == 4, "elefante: três são 4/4 cada")
	# the opponent's copies never count for this player
	var enemy_elephant := _put(g, 1, "elefante_incomodante")
	g.check_state()
	check(g.atk_of(first) == 4 and g.atk_of(enemy_elephant) == 2, "elefante: cópias do oponente não contam")
	# losing a copy shrinks the others, but a damaged one is never killed by the shrink alone
	g.deal_damage(third.uid, 2, null)
	g.check_state()
	g.deal_damage(second.uid, 99, null)
	g.check_state()
	check(
		g.atk_of(first) == 3 and g.atk_of(third) == 3 and third.hp_left() >= 1,
		"elefante: ao perder uma cópia as outras encolhem para 3/3 sem morrer",
	)
	g._apply_effect(0, { "action": "cap_stats", "atk": 1, "hp": 1 }, first.uid)
	check(g.atk_of(first) == 1 and first.hp_total() == 1, "elefante: efeito que reduz atributos totais alcança os atributos-base")


## O grito cinematográfico do Elefante Incomodante: só dispara quando o ataque ao Líder inimigo é letal.
func _test_incomodante_shout() -> void:
	var elephant_data: Dictionary = CardDB.card("elefante_incomodante")
	var card_effects: Array = elephant_data["effects"]
	var shout_effect: Dictionary = { }
	for effect_data in card_effects:
		if effect_data.get("action", "") == "shout":
			shout_effect = effect_data
	check(
		not shout_effect.is_empty() and shout_effect.get("if", "") == "lethal_attack" and shout_effect.get("shout_style", "") == "wild",
		"grito: o Incomodante carrega o efeito shout condicionado a lethal_attack, no estilo wild",
	)
	check(
		String(shout_effect.get("shout", "")).ends_with("MUITO MAIS!"),
		"grito: 'MUITO MAIS!' usa espaço sem quebra para explodir junto no final",
	)
	var card_view := CardView.new()
	var attack_tag: String = CardDB.data()["triggers"]["before_attack"]["name"]
	check(
		not str(card_view._panel_lines(elephant_data)).contains(attack_tag),
		"grito: efeito shout não imprime Ao Atacar no corpo da carta",
	)
	check(
		str(card_view._panel_lines(CardDB.card("barao_estrondoso"))).contains(attack_tag),
		"grito: metadado shout não oculta Ao Atacar de um efeito auto_attack",
	)
	card_view.free()

	# lethal: three copies make each one 3/3, the enemy Leader has 3 life -> the shout is announced with the wild style
	var g := _new_game()
	_quiet(g)
	var a: int = g.active
	var enemy: int = g.opponent(a)
	var first := _put(g, a, "elefante_incomodante")
	_put(g, a, "elefante_incomodante")
	_put(g, a, "elefante_incomodante")
	g.check_state()
	g.players[enemy]["leader_hp"] = 3
	var events := _hit(g, first)
	var shouts: Array = []
	for e in events:
		if e["type"] == "shout":
			shouts.append(e)
	check(
		shouts.size() == 1 and shouts[0]["style"] == "wild" and int(shouts[0]["uid"]) == first.uid,
		"grito: ataque letal ao Líder anuncia o grito (estilo wild, dito pelo atacante)",
	)
	check(
		shouts.size() == 1 and String(shouts[0]["text"]).begins_with("INCOMODAM, INCOMODAM, INCOMODAM, INCOMODAM"),
		"grito: o texto anunciado é a fala completa",
	)
	var attack_triggers := events.filter(
		func(e):
			return e["type"] == "trigger" and e.get("uid", 0) == first.uid and e.get("trigger", "") == "before_attack",
	)
	check(attack_triggers.is_empty(), "grito: shout sozinho não emite o gatilho visual/sonoro Ao Atacar")

	var baron_game := _new_game()
	var baron := _put(baron_game, 0, "barao_estrondoso")
	baron_game._events.clear()
	check(
		baron_game._announce(baron, CardDB.card("barao_estrondoso")["effects"], "before_attack"),
		"grito: Ao Atacar do Barão continua anunciado por ter auto_attack",
	)
	check(
		baron_game._events.size() == 1 and baron_game._events[0]["type"] == "trigger"
		and SfxScript.sound_for_event(baron_game._events[0], false) == "trigger",
		"grito: o Ao Atacar de gameplay do Barão mantém o evento que dispara float e SFX",
	)

	# not lethal: the Leader has more life than the four-power blow
	g = _new_game()
	_quiet(g)
	a = g.active
	enemy = g.opponent(a)
	first = _put(g, a, "elefante_incomodante")
	_put(g, a, "elefante_incomodante")
	_put(g, a, "elefante_incomodante")
	g.check_state()
	g.players[enemy]["leader_hp"] = 5
	events = _hit(g, first)
	var silent := true
	for e in events:
		if e["type"] == "shout":
			silent = false
	check(silent, "grito: ataque que não mata o Líder fica em silêncio")

	# lethal strike power but at a unit: the shout is for the Leader only
	_tcard("t_shout_wall", 1, 1, [])
	g = _new_game()
	_quiet(g)
	a = g.active
	enemy = g.opponent(a)
	first = _put(g, a, "elefante_incomodante")
	_put(g, a, "elefante_incomodante")
	_put(g, a, "elefante_incomodante")
	g.check_state()
	g.players[enemy]["leader_hp"] = 1
	var wall := _put(g, enemy, "t_shout_wall")
	wall.exhausted = true
	events = _hit(g, first, wall.uid)
	silent = true
	for e in events:
		if e["type"] == "shout":
			silent = false
	check(silent, "grito: atacar uma unidade nunca dispara, mesmo com o Líder a 1 de Vida")


## Pacote da Saraya Kovan: Líder neutra que fortalece Feras e Demihumanos + o núcleo de Elefantes.
func _test_saraya_kovan_package() -> void:
	_tcard("t_saraya_human", 2, 2, [])
	CardDB.data()["cards"]["t_saraya_human"]["tribe"] = ["humano"]
	_tcard("t_saraya_beast", 2, 2, [])
	CardDB.data()["cards"]["t_saraya_beast"]["tribe"] = ["fera"]
	_tcard("t_saraya_filler", 1, 1, [])

	# --- Poder do Líder: +1/+1 permanente, só em Fera ou Demihumano aliado ---
	var g := _new_game()
	_quiet(g)
	var p: int = g.active
	g.players[p]["leader_id"] = "saraya_kovan"
	g.players[p]["ability_used"] = false
	g.players[p]["momentum"] = 6
	var human := _put(g, p, "t_saraya_human")
	var beast := _put(g, p, "t_saraya_beast")
	check(g.use_ability(p, human.uid).is_empty() and int(g.players[p]["momentum"]) == 6, "Saraya (Líder): não mira um humano")
	check(not g.use_ability(p, beast.uid).is_empty(), "Saraya (Líder): mira uma Fera aliada")
	_resolve_stack(g)
	check(g.atk_of(beast) == 3 and beast.hp_left() == 3, "Saraya (Líder): a Fera ganha +1/+1 permanente")
	check(int(g.players[p]["momentum"]) == 4, "Saraya (Líder): custa 2 de Momentum")
	check(not g.can_use_ability(p), "Saraya (Líder): só uma vez por turno")

	# --- Saraya em campo: aura +1/+1 em Feras e Demihumanos, não em humanos nem nela mesma ---
	g = _new_game()
	_quiet(g)
	var saraya := _put(g, 0, "saraya_kovan")
	var aura_beast := _put(g, 0, "t_saraya_beast")
	var aura_human := _put(g, 0, "t_saraya_human")
	g.check_state()
	check(g.atk_of(aura_beast) == 3 and aura_beast.hp_left() == 3, "Saraya: Fera aliada tem +1/+1")
	check(g.atk_of(aura_human) == 2 and aura_human.hp_left() == 2, "Saraya: humano aliado não recebe o bônus")
	check(g.atk_of(saraya) == 4 and saraya.hp_left() == 6, "Saraya: não se bonifica (continua 4/6)")

	# --- Saraya: Ao Entrar olha 5 cartas e pega uma Fera/Demihumano; o resto vai ao fundo ---
	g = _new_game()
	_quiet(g)
	g.players[0]["hand"].clear()
	g.players[0]["deck"].clear()
	var beast_in_deck := Card.new(g._uid(), "t_saraya_beast", 0, "deck")
	g.players[0]["deck"].append(beast_in_deck)
	for filler_index in 4:
		g.players[0]["deck"].append(Card.new(g._uid(), "t_saraya_filler", 0, "deck")) # the top is the back
	g.players[0]["momentum"] = 10
	var saraya_hand_uid := _give(g, 0, "saraya_kovan")
	g.play_card(0, saraya_hand_uid, 0)
	_resolve_stack(g)
	check(g.phase == "search" and g.pending_search["cards"].size() == 1, "Saraya: o Ao Entrar oferece só a Fera entre as 5 do topo")
	g.choose_search(0, beast_in_deck.uid)
	g.flush_events()
	check(_hand_has(g, 0, beast_in_deck.uid), "Saraya: a Fera escolhida vai para a mão")
	check(g.players[0]["deck"].size() == 4, "Saraya: as outras 4 continuam no deck")

	# --- Filhote Fujão: olha 3 e pega só um Elefante ---
	g = _new_game()
	_quiet(g)
	g.players[0]["hand"].clear()
	g.players[0]["deck"].clear()
	var elephant_in_deck := Card.new(g._uid(), "tromba_de_aluguel", 0, "deck")
	g.players[0]["deck"].append(elephant_in_deck)
	g.players[0]["deck"].append(Card.new(g._uid(), "t_saraya_beast", 0, "deck")) # a non-elephant Fera is not offered
	g.players[0]["deck"].append(Card.new(g._uid(), "t_saraya_filler", 0, "deck"))
	g.players[0]["momentum"] = 5
	var cub_uid := _give(g, 0, "filhote_fujao")
	g.play_card(0, cub_uid, 0)
	_resolve_stack(g)
	var cub_options: Array = g.pending_search["cards"] if g.phase == "search" else []
	check(
		cub_options.size() == 1 and int(cub_options[0]["uid"]) == elephant_in_deck.uid,
		"Filhote Fujão: só o Elefante entre as 3 é oferecido",
	)
	g.choose_search(0, elephant_in_deck.uid)
	g.flush_events()
	check(_hand_has(g, 0, elephant_in_deck.uid), "Filhote Fujão: o Elefante vai para a mão")

	# --- Chamado ao Picadeiro: Fera ou Demihumano entre as 5 do topo, mas não um humano ---
	g = _new_game()
	_quiet(g)
	g.players[0]["hand"].clear()
	g.players[0]["deck"].clear()
	g.players[0]["deck"].append(Card.new(g._uid(), "t_saraya_human", 0, "deck"))
	var call_beast := Card.new(g._uid(), "t_saraya_beast", 0, "deck")
	g.players[0]["deck"].append(call_beast)
	g.players[0]["momentum"] = 5
	var call_uid := _give(g, 0, "chamado_ao_picadeiro")
	g.play_card(0, call_uid, 0)
	_resolve_stack(g)
	var call_options: Array = g.pending_search["cards"] if g.phase == "search" else []
	check(
		call_options.size() == 1 and int(call_options[0]["uid"]) == call_beast.uid,
		"Chamado ao Picadeiro: só a Fera é oferecida, o humano não",
	)

	# --- Matriarca: barateia os Elefantes da mão e dá +1 de Vida e Armadura 1 aos outros Elefantes ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var elephant_on_board := _put(g, 0, "tromba_de_aluguel")
	var elephant_in_hand := _give(g, 0, "paquiderme_sem_vergonha")
	var non_elephant_in_hand := _give(g, 0, "sentinela_dorminhoca")
	var matriarch_uid := _give(g, 0, "matriarca_pisa_mansinho")
	var elephant_card := g._hand_card(0, elephant_in_hand)
	var non_elephant_card := g._hand_card(0, non_elephant_in_hand)
	var elephant_cost_before := g.cost_of(0, CardDB.card(elephant_card.card_id), elephant_card)
	var non_elephant_cost_before := g.cost_of(0, CardDB.card(non_elephant_card.card_id), non_elephant_card)
	var board_elephant_armor_before := g.armor_of(elephant_on_board)
	var board_elephant_atk_before := g.atk_of(elephant_on_board)
	var board_elephant_hp_before := elephant_on_board.hp_left()
	g.play_card(0, matriarch_uid, 0)
	_resolve_stack(g)
	g.check_state()
	check(
		g.cost_of(0, CardDB.card(elephant_card.card_id), elephant_card) == elephant_cost_before - 1,
		"Matriarca: o Elefante na mão custa 1 a menos",
	)
	check(
		g.cost_of(0, CardDB.card(non_elephant_card.card_id), non_elephant_card) == non_elephant_cost_before,
		"Matriarca: o que não é Elefante continua com o mesmo custo",
	)
	check(
		elephant_on_board.hp_left() == board_elephant_hp_before + 1
		and g.armor_of(elephant_on_board) == board_elephant_armor_before + 1,
		"Matriarca: o outro Elefante ganha +1 de Vida e Armadura 1",
	)
	check(g.atk_of(elephant_on_board) == board_elephant_atk_before, "Matriarca: o outro Elefante não ganha ATK")
	var matriarch_unit := g.find_unit(matriarch_uid)
	check(
		matriarch_unit != null and g.armor_of(matriarch_unit) == 1 and matriarch_unit.hp_left() == 6,
		"Matriarca: não se bonifica (só a Armadura 1 dela)",
	)

	# --- Dona Ribomba (custo 7, 5/7): ao entrar e ao morrer, um Elefante de custo até 6 da mão entra de graça ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var big_elephant_in_hand := _give(g, 0, "matriarca_pisa_mansinho") # costs 5: under the cap of 6
	var second_ribomba_in_hand := _give(g, 0, "dona_ribomba") # costs 7: over the cap, never offered
	var small_elephant_in_hand := _give(g, 0, "tromba_de_aluguel")
	var not_an_elephant_in_hand := _give(g, 0, "sentinela_dorminhoca")
	var ribomba_uid := _give(g, 0, "dona_ribomba")
	g.play_card(0, ribomba_uid, 0)
	_resolve_stack(g)
	check(
		g.phase == "search" and g.pending_search.get("hand_summon", false),
		"Ribomba: o Ao Entrar abre a escolha de um Elefante da mão",
	)
	var ribomba_option_uids: Array = []
	for option in g.pending_search.get("cards", []):
		ribomba_option_uids.append(int(option["uid"]))
	check(
		ribomba_option_uids.has(big_elephant_in_hand) and ribomba_option_uids.has(small_elephant_in_hand)
		and not ribomba_option_uids.has(not_an_elephant_in_hand) and not ribomba_option_uids.has(second_ribomba_in_hand),
		"Ribomba: Elefantes de custo até 6 são oferecidos; o que não é Elefante e a outra Ribomba (custo 7) não",
	)
	g.choose_search(0, big_elephant_in_hand)
	g.flush_events()
	check(
		g.find_unit(big_elephant_in_hand) != null and int(g.players[0]["momentum"]) == 3,
		"Ribomba: o Elefante de custo 5 entra de graça (só os 7 dela foram pagos)",
	)
	_kill(g, g.find_unit(ribomba_uid))
	check(
		g.phase == "search" and g.pending_search.get("hand_summon", false),
		"Ribomba: o Ao Morrer abre outra escolha de Elefante da mão",
	)
	g.choose_search(0, small_elephant_in_hand)
	g.flush_events()
	check(g.find_unit(small_elephant_in_hand) != null, "Ribomba: ao morrer, o outro Elefante da mão entra de graça")

	# Ao Morrer from real combat (not a plain _kill): the owner is still asked even though the blow is what ended her
	g = _new_game()
	_quiet(g)
	var combat_ribomba := _put(g, 0, "dona_ribomba")
	var elephant_waiting_in_hand := _give(g, 0, "tromba_de_aluguel")
	var killer := _put(g, 1, "yresa_petronika_primordial") # 7/13: strikes back for exactly Ribomba's 7 Vida
	killer.exhausted = true
	_hit(g, combat_ribomba, killer.uid)
	check(
		g.find_unit(combat_ribomba.uid) == null and g.phase == "search" and int(g.pending_search.get("player", -1)) == 0,
		"Ribomba: morta em combate, o dono dela é quem escolhe o Elefante",
	)
	g.choose_search(0, elephant_waiting_in_hand)
	g.flush_events()
	check(g.find_unit(elephant_waiting_in_hand) != null, "Ribomba: o Elefante escolhido depois do combate entra de graça")

	# --- Estouro da Manada: até 2 Elefantes de custo até 3 do deck entram de graça (não o de custo 4) ---
	g = _new_game()
	_quiet(g)
	g.players[0]["deck"].clear()
	for stampede_card_id in ["paquiderme_sem_vergonha", "elefante_incomodante", "tromba_de_aluguel", "elefante_incomodante"]:
		g.players[0]["deck"].append(Card.new(g._uid(), stampede_card_id, 0, "deck"))
	g.players[0]["momentum"] = 5
	var stampede_uid := _give(g, 0, "estouro_da_manada")
	g.play_card(0, stampede_uid, 0)
	_resolve_stack(g)
	var small_elephants_on_board := 0
	var big_elephants_on_board := 0
	for unit in g.players[0]["board"]:
		if unit == null:
			continue
		if unit.card_id == "paquiderme_sem_vergonha":
			big_elephants_on_board += 1
		elif CardDB.data()["cards"][unit.card_id].get("tribe", []).has("elefante"):
			small_elephants_on_board += 1
	check(
		small_elephants_on_board == 2 and big_elephants_on_board == 0,
		"Estouro da Manada: 2 Elefantes de custo até 3 entram, o de custo 4 não",
	)
	check(g.players[0]["deck"].size() == 2, "Estouro da Manada: os outros 2 continuam no deck")

	# --- Saraya, Ao Ativar: coloca Fera/Demihumano de custo até 4 da mão em campo de graça e se exaure ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 5
	var activator := _put(g, 0, "saraya_kovan")
	var cheap_beast_uid := _give(g, 0, "filhote_fujao")
	var cost_four_beast_uid := _give(g, 0, "paquiderme_sem_vergonha")
	var expensive_beast_uid := _give(g, 0, "matriarca_pisa_mansinho")
	var human_in_hand_uid := _give(g, 0, "veterinario_de_plantao")
	g.activate(0, activator.uid)
	_resolve_stack(g)
	if g.phase == "search":
		var activator_options: Array = g.pending_search["cards"]
		var option_uids: Array = []
		for option in activator_options:
			option_uids.append(int(option["uid"]))
		check(
			option_uids.has(cheap_beast_uid) and option_uids.has(cost_four_beast_uid)
			and not option_uids.has(expensive_beast_uid) and not option_uids.has(human_in_hand_uid),
			"Saraya (Ativar): só as Feras de custo até 4 são oferecidas",
		)
		g.choose_search(0, cheap_beast_uid)
		g.flush_events()
	check(
		g.find_unit(cheap_beast_uid) != null and int(g.players[0]["momentum"]) == 3,
		"Saraya (Ativar): a Fera entra de graça e a ativação custa 2",
	)
	check(activator.exhausted, "Saraya (Ativar): exaure a Saraya")

	# --- Coleira de Bronze Gigante: +2/+2 em Fera/Demihumano; um humano nem é alvo válido ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var collar_human := _put(g, 0, "t_saraya_human")
	var collar_beast := _put(g, 0, "t_saraya_beast")
	var collar_uid := _give(g, 0, "coleira_de_bronze_gigante")
	check(g.play_card(0, collar_uid, collar_human.uid).is_empty(), "Coleira: não pode ser equipada num humano")
	check(_hand_has(g, 0, collar_uid) and int(g.players[0]["momentum"]) == 10, "Coleira: recusada, continua na mão e nada é pago")
	g.play_card(0, collar_uid, collar_beast.uid)
	_resolve_stack(g)
	check(g.atk_of(collar_beast) == 4 and collar_beast.hp_left() == 4, "Coleira: a Fera equipada fica 4/4")

	# --- Pisoteio Autorizado: só o PRIMEIRO alvo (aliado) é filtrado por tribo ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var stomp_human := _put(g, 0, "t_saraya_human")
	var stomp_beast := _put(g, 0, "t_saraya_beast")
	var stomp_enemy := _put(g, 1, "t_saraya_human")
	var stomp_uid := _give(g, 0, "pisoteio_autorizado")
	check(g.play_card(0, stomp_uid, stomp_human.uid, stomp_enemy.uid).is_empty(), "Pisoteio: um humano aliado não luta")
	g.play_card(0, stomp_uid, stomp_beast.uid, stomp_enemy.uid)
	_resolve_stack(g)
	check(
		g.find_unit(stomp_enemy.uid) == null and g.find_unit(stomp_beast.uid) == null,
		"Pisoteio: Fera 2/2 e inimigo 2/2 se matam (o inimigo pode ser de qualquer tribo)",
	)

	# --- Veterinário de Plantão: cura 3 em todas as Feras/Demihumanos, não em humanos ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var vet_beast := _put(g, 0, "t_saraya_beast")
	var vet_human := _put(g, 0, "t_saraya_human")
	g.deal_damage(vet_beast.uid, 1, null)
	g.deal_damage(vet_human.uid, 1, null)
	var vet_uid := _give(g, 0, "veterinario_de_plantao")
	g.play_card(0, vet_uid, 0)
	_resolve_stack(g)
	check(vet_beast.damage == 0, "Veterinário: cura a Fera aliada")
	check(vet_human.damage == 1, "Veterinário: não cura um humano")


## Puts A Fotocopiadora Primordial on player p's field as an artifact (the board slot it takes is real) and gives p Momentum to use it.
func _place_photocopier(g: GameState, p: int) -> Card:
	var photocopier := Card.new(g._uid(), "a_fotocopiadora_primordial", p)
	g._place_relic(p, photocopier)
	g.flush_events()
	g.players[p]["momentum"] = 10
	return photocopier


## summon_copy (A Fotocopiadora Primordial) e o resgate de Elefantes do cemitério (Elefante Não Esquece).
func _test_summon_copy_and_elephant_recall() -> void:
	_tcard("t_copy_entrant", 2, 3, [{ "trigger": "on_enter", "action": "draw", "target": "none", "amount": 1 }])

	# --- A Fotocopiadora: ficha idêntica (mesmo card_id e TODOS os modificadores), sem disparar o Ao Entrar ---
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var original := _put(g, 0, "t_copy_entrant")
	original.damage = 1
	original.permanent_buffs = { "atk": 2 }
	original.atk += 2
	original.temp_atk = 1
	original.armor = 1
	original.shield = true
	original.keywords.append("provocacao")
	original.frozen = 5
	original.stunned = 7
	original.dot_markers = { "veneno": 3 }
	original.stat_sources = [{ "source": "x", "until": "", "atk": 2 }]
	original.exhausted = true
	var hand_before: int = g.players[0]["hand"].size()
	var copier := _place_photocopier(g, 0)
	check(copier.durability_left() == 2, "Fotocopiadora: começa com 2 de Durabilidade")
	g.activate(0, copier.uid, original.uid)
	_resolve_stack(g)
	check(copier.durability_left() == 1 and g.find_relic(copier.uid) != null, "Fotocopiadora: a ativação gasta 1 de Durabilidade")
	var copies: Array = []
	for unit in g.players[0]["board"]:
		if unit != null and unit.card_id == "t_copy_entrant" and unit.uid != original.uid:
			copies.append(unit)
	check(copies.size() == 1, "Fotocopiadora: surge uma cópia da unidade alvo")
	if copies.size() == 1:
		var copy: Card = copies[0]
		check(copy.data().get("token", false), "Fotocopiadora: a cópia é uma ficha")
		check(
			copy.damage == 1 and copy.atk == original.atk and copy.temp_atk == 1 and copy.hp == original.hp,
			"Fotocopiadora: copia dano, ataque e buffs (permanentes e temporários)",
		)
		check(copy.armor == 1 and copy.shield and copy.keywords.has("provocacao"), "Fotocopiadora: copia Armadura, escudo e keywords")
		check(
			copy.frozen == 5 and copy.stunned == 7 and copy.dot_markers.get("veneno", 0) == 3,
			"Fotocopiadora: copia Congelada, Atordoamento e marcadores de status periódico",
		)
		check(
			copy.permanent_buffs == original.permanent_buffs and copy.stat_sources == original.stat_sources,
			"Fotocopiadora: copia as fontes de buff",
		)
		check(not copy.exhausted and copy.sick, "Fotocopiadora: a cópia acabou de chegar (não herda o estado de exaurida)")
		copy.dot_markers["veneno"] = 9
		copy.permanent_buffs["atk"] = 9
		check(
			original.dot_markers["veneno"] == 3 and original.permanent_buffs["atk"] == 2,
			"Fotocopiadora: a cópia não compartilha dicionários com o original",
		)
		check(g.players[0]["hand"].size() == hand_before, "Fotocopiadora: o Ao Entrar da cópia NÃO dispara (nenhuma carta comprada)")
		check(int(g.players[0]["momentum"]) == 8, "Fotocopiadora: a ativação custa 2")
		copy.shield = false # the copied Escudo would absorb the hit
		copy.armor = 0
		g.deal_damage(copy.uid, 99, null)
		g.check_state()
		var token_in_graveyard := false
		for dead in g.players[0]["graveyard"]:
			if dead.uid == copy.uid:
				token_in_graveyard = true
		check(g.find_unit(copy.uid) == null and not token_in_graveyard, "Fotocopiadora: a ficha some em vez de ir ao cemitério")

	# --- Sem suppress_on_enter a cópia dispara o Ao Entrar normalmente ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var entrant := _put(g, 0, "t_copy_entrant")
	var plain_hand_before: int = g.players[0]["hand"].size()
	var plain_copy_effect: Effect = EffectRegistry.parse_list(
		[{ "trigger": "on_play", "action": "summon_copy", "target": "ally_unit" }]
	)[0]
	plain_copy_effect.apply(EffectContext.new(g, 0, ""), entrant.uid)
	_resolve_stack(g)
	check(g.players[0]["hand"].size() == plain_hand_before + 1, "summon_copy sem suppress_on_enter: o Ao Entrar da cópia dispara")

	# --- Um Campeão não é alvo válido: nada é pago e a carta continua na mão ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var champion := _put(g, 0, "saraya_kovan")
	var champion_copier := _place_photocopier(g, 0)
	check(g.activate(0, champion_copier.uid, champion.uid).is_empty(), "Fotocopiadora: não mira um Campeão")
	check(
		champion_copier.durability_left() == 2 and int(g.players[0]["momentum"]) == 10,
		"Fotocopiadora: recusada, nada é pago nem gasto",
	)

	# --- A cópia de Elefante Incomodante conta para a fórmula (2 em campo = 3/3 cada) ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var incomodante := _put(g, 0, "elefante_incomodante")
	g.check_state()
	check(g.atk_of(incomodante) == 2, "Incomodante sozinho: 2/2")
	g.activate(0, _place_photocopier(g, 0).uid, incomodante.uid)
	_resolve_stack(g)
	g.check_state()
	check(g.atk_of(incomodante) == 3 and incomodante.hp_left() == 3, "Fotocopiadora: a cópia conta como Incomodante (ficam 3/3)")

	# --- Campo cheio: a carta resolve sem criar nada ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var full_board_copier := _place_photocopier(g, 0)
	var full_board_target := _put(g, 0, "t_copy_entrant")
	while g.has_free_slot(0):
		_put(g, 0, "t_copy_entrant")
	var units_before: int = g.slots_used(0)
	g.activate(0, full_board_copier.uid, full_board_target.uid)
	_resolve_stack(g)
	check(g.slots_used(0) == units_before, "Fotocopiadora: campo cheio não cria cópia")

	# --- Elefante Não Esquece: só Elefante de custo até 3 do cemitério é oferecido ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var small_elephant := Card.new(g._uid(), "elefante_incomodante", 0, "graveyard")
	var big_elephant := Card.new(g._uid(), "paquiderme_sem_vergonha", 0, "graveyard")
	var not_elephant := Card.new(g._uid(), "t_copy_entrant", 0, "graveyard")
	g.players[0]["graveyard"].append_array([small_elephant, big_elephant, not_elephant])
	g.play_card(0, _give(g, 0, "elefante_nao_esquece"), 0)
	_resolve_stack(g)
	var recall_options: Array = g.pending_search["cards"] if g.phase == "search" else []
	check(
		recall_options.size() == 1 and int(recall_options[0]["uid"]) == small_elephant.uid,
		"Elefante Não Esquece: só o Elefante de custo até 3 é oferecido",
	)
	g.choose_search(0, small_elephant.uid)
	g.flush_events()
	check(
		g.find_unit(small_elephant.uid) != null and int(g.players[0]["momentum"]) == 7,
		"Elefante Não Esquece: o Elefante volta de graça (só os 3 da carta foram pagos)",
	)

	# --- ... e a busca pode ser recusada ---
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var declined_elephant := Card.new(g._uid(), "elefante_incomodante", 0, "graveyard")
	g.players[0]["graveyard"].append(declined_elephant)
	g.play_card(0, _give(g, 0, "elefante_nao_esquece"), 0)
	_resolve_stack(g)
	g.choose_search(0, 0)
	g.flush_events()
	check(g.find_unit(declined_elephant.uid) == null, "Elefante Não Esquece: recusar deixa o Elefante no cemitério")


func _test_twin_bolts() -> void:
	_tcard("t_twin_big", 1, 9, [])
	var g := _new_game()
	g.players[0]["momentum"] = 10
	var foe := _put(g, 1, "t_twin_big")
	var foe2 := _put(g, 1, "t_twin_big")
	var leader: int = GameState.LEADER_UID[1]
	var lf: int = g.players[1]["leader_hp"]
	# units only: the enemy Leader is not a valid target for either bolt
	var s0 := _give(g, 0, "relampagos_gemeos")
	check(g.play_card(0, s0, leader, foe.uid).is_empty(), "Relâmpagos Gêmeos não mira o Líder (alvo 1)")
	check(g.play_card(0, s0, foe.uid, leader).is_empty(), "Relâmpagos Gêmeos não mira o Líder (alvo 2)")
	# same target twice
	var s1 := _give(g, 0, "relampagos_gemeos")
	check(not g.play_card(0, s1, foe.uid, foe.uid).is_empty(), "Relâmpagos Gêmeos aceita a mesma unidade duas vezes")
	_pass_windows(g)
	g.pass_priority(1)
	g.flush_events()
	check(g.find_unit(foe.uid).damage == 6, "mesma unidade recebe 3 + 3 de dano")
	# different targets
	g.players[0]["momentum"] = 10
	var s2 := _give(g, 0, "relampagos_gemeos")
	g.play_card(0, s2, foe.uid, foe2.uid)
	g.pass_priority(1)
	g.flush_events()
	check(g.find_unit(foe2.uid).damage == 3, "alvo 2 recebeu 3 de dano")
	check(g.find_unit(foe.uid) == null, "alvo 1 recebeu mais 3 de dano (6 + 3 = morreu)")
	check(g.players[1]["leader_hp"] == lf, "o Líder inimigo não leva dano")
	# the first target is gone before it resolves: the second bolt still lands
	g.players[0]["momentum"] = 10
	var s3 := _give(g, 0, "relampagos_gemeos")
	var victim := _put(g, 1, "esqueleto_guerreiro")
	var dmg2: int = g.find_unit(foe2.uid).damage
	g.play_card(0, s3, victim.uid, foe2.uid)
	victim.damage = 1000
	g.check_state()
	g.pass_priority(1)
	g.flush_events()
	check(g.find_unit(foe2.uid).damage == dmg2 + 3, "alvo 1 sumiu: o segundo raio ainda acerta")
	# Choque Direto: 2 to the face only; Choque de Largada: +1 ATK and Ímpeto until end of turn
	g.players[0]["momentum"] = 10
	var cd_card := CardDB.card("choque_direto")
	check(cd_card["cost"] == 2 and cd_card["speed"] == "rapido", "Choque Direto: custo 2, Rápido")
	var s4 := _give(g, 0, "choque_direto")
	var lf3: int = g.players[1]["leader_hp"]
	g.play_card(0, s4, 0, 0)
	g.pass_priority(1)
	g.flush_events()
	check(g.players[1]["leader_hp"] == lf3 - 2, "Choque Direto causa 2 ao Líder inimigo")
	var ally := _put(g, 0, "faisca_viva")
	var s5 := _give(g, 0, "choque_de_largada")
	check(
		CardDB.card("choque_de_largada")["speed"] == "instantaneo" and CardDB.card("choque_de_largada")["cost"] == 1,
		"Choque de Largada: custo 1, Instantâneo",
	)
	g.play_card(0, s5, ally.uid, 0)
	g.pass_priority(1)
	g.flush_events()
	check(ally.atk_total() == 2 and g.has_kw(ally, "impeto"), "Choque de Largada: +1 ATK e Ímpeto")
	# Diabrete Elétrico: Ímpeto, and Ao Morrer gives next-turn Momentum
	var d := _put(g, 0, "diabrete_eletrico")
	check(
		CardDB.card("diabrete_eletrico")["cost"] <= 1 and "demonio" in CardDB.card("diabrete_eletrico")["tribe"],
		"Diabrete Elétrico é barato e Demônio",
	)
	d.damage = 1000
	g.check_state()
	g.flush_events()
	check(g.find_unit(d.uid) == null, "Diabrete Elétrico morre")


## Fúria sem fogo: o elemento Sangue e as cartas Sangria Desatada, Gorbo Escarra-Rubra e Machadada em Dobro.
func _test_furia_blood_cards() -> void:
	_tcard("t_blood_big", 1, 9, [])
	# O elemento Sangue existe, pertence à Fúria e nenhuma das três cartas gera erro de catálogo
	check(
		CardDB.data()["elements"].has("sangue") and CardDB.data()["essences"]["furia"]["elements"].has("sangue"),
		"elemento Sangue cadastrado e liberado para a Fúria",
	)
	# exceção deliberada: a Trevas também aceita Sangue (Coagulhão), a Fluxo não
	check(
		CardDB.data()["essences"]["trevas"]["elements"].has("sangue")
		and not CardDB.data()["essences"]["fluxo"]["elements"].has("sangue"),
		"Sangue liberado também para a Trevas, não para a Fluxo",
	)
	check(CardDB.card("coagulhao")["element"] == "sangue", "Coagulhão é do elemento Sangue")
	check(CardDB.card("drex")["element"] == "sangue", "Drex é do elemento Sangue")
	var catalog_errors: String = str(CardDB.errors())
	for card_id in ["sangria_desatada", "gorbo_escarra_rubra", "machadada_em_dobro"]:
		check(not catalog_errors.contains(card_id), "%s: sem erro de validação do catálogo" % card_id)
	check(
		CardDB.card("sangria_desatada")["element"] == "sangue" and CardDB.card("gorbo_escarra_rubra")["element"] == "sangue",
		"Sangria e Gorbo são do elemento Sangue",
	)
	check(not CardDB.card("machadada_em_dobro").has("element"), "Machadada em Dobro não tem elemento")

	# Sangria Desatada: custa 2, o seu Líder sofre 3 e você compra 2 cartas
	check(CardDB.card("sangria_desatada")["cost"] == 2, "Sangria Desatada: custa 2")
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var own_leader_before: int = g.players[0]["leader_hp"]
	var enemy_leader_before: int = g.players[1]["leader_hp"]
	var hand_before: int = g.players[0]["hand"].size()
	_play_aimed(g, 0, "sangria_desatada", 0)
	check(g.players[0]["leader_hp"] == own_leader_before - 3, "Sangria Desatada: o próprio Líder sofre 3 de dano")
	check(g.players[0]["hand"].size() == hand_before + 2, "Sangria Desatada: compra 2 cartas")
	check(g.players[1]["leader_hp"] == enemy_leader_before, "Sangria Desatada: o Líder inimigo não é afetado")

	# Gorbo Escarra-Rubra: 1 de dano e 1 marcador de Sangramento na unidade escolhida
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var bystander := _put(g, 1, "t_blood_big")
	var foe := _put(g, 1, "t_blood_big")
	var gorbo_uid := _play_aimed(g, 0, "gorbo_escarra_rubra", foe.uid)
	check(foe.damage == 1 and int(foe.dot_markers.get("sangramento", 0)) == 1, "Gorbo: 1 de dano e 1 marcador de Sangramento no alvo")
	check(bystander.damage == 0 and bystander.dot_markers.is_empty(), "Gorbo: a outra unidade inimiga não é afetada")
	check(g.find_unit(gorbo_uid) != null and g.find_unit(gorbo_uid).atk_total() == 3, "Gorbo entra em campo com 3 de Ataque")
	# o Sangramento dispara no fim do turno do dono da unidade: 2 de dano por marcador, e o único marcador some
	_next_turn(g)
	check(foe.damage == 1, "Gorbo: o Sangramento ainda não feriu no início do turno do dono")
	_next_turn(g)
	check(
		foe.damage == 1 + 2 and foe.dot_markers.is_empty(),
		"Gorbo: o Sangramento causa 2 de dano por marcador (3 no total com o dano inicial) e some",
	)
	# a escolha é opcional: sem unidade inimiga ele só entra
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var lonely_uid := _play_aimed(g, 0, "gorbo_escarra_rubra", 0)
	check(g.find_unit(lonely_uid) != null, "Gorbo entra mesmo sem unidade inimiga para escolher")

	# Machadada em Dobro: 2 de dano a duas unidades DIFERENTES e 1 ao Líder inimigo
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var first_foe := _put(g, 1, "t_blood_big")
	var second_foe := _put(g, 1, "t_blood_big")
	var untouched := _put(g, 1, "t_blood_big")
	var enemy_leader: int = GameState.LEADER_UID[1]
	var enemy_leader_hp: int = g.players[1]["leader_hp"]
	var axe_one := _give(g, 0, "machadada_em_dobro")
	check(g.play_card(0, axe_one, first_foe.uid, first_foe.uid).is_empty(), "Machadada: não aceita a mesma unidade duas vezes")
	check(g.play_card(0, axe_one, enemy_leader, second_foe.uid).is_empty(), "Machadada: as duas escolhas são unidades, não o Líder")
	check(not g.play_card(0, axe_one, first_foe.uid, second_foe.uid).is_empty(), "Machadada: aceita duas unidades diferentes")
	_resolve_stack(g)
	check(first_foe.damage == 2 and second_foe.damage == 2 and untouched.damage == 0, "Machadada: 2 de dano a cada unidade escolhida")
	check(g.players[1]["leader_hp"] == enemy_leader_hp - 1, "Machadada: 1 de dano ao Líder inimigo")
	# só uma unidade inimiga no campo: não dá para jogar (precisa de duas diferentes)
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var only_foe := _put(g, 1, "t_blood_big")
	var axe_two := _give(g, 0, "machadada_em_dobro")
	check(
		g.play_card(0, axe_two, only_foe.uid, only_foe.uid).is_empty(),
		"Machadada: com uma só unidade inimiga não há duas diferentes",
	)


func _test_cuspidor_de_brasas() -> void:
	_tcard("t_ember_big", 1, 9, [])
	check(not str(CardDB.errors()).contains("cuspidor_de_brasas"), "Cuspidor de Brasas: sem erro de validação do catálogo")
	check(
		CardDB.card("cuspidor_de_brasas")["element"] == "fogo" and CardDB.card("cuspidor_de_brasas")["tribe"] == ["troll"],
		"Cuspidor de Brasas é um troll de Fogo",
	)
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var bystander := _put(g, 1, "t_ember_big")
	var foe := _put(g, 1, "t_ember_big")
	var cuspidor_uid := _play_aimed(g, 0, "cuspidor_de_brasas", foe.uid)
	check(int(foe.dot_markers.get("queimadura", 0)) == 2, "Cuspidor de Brasas: 2 marcadores de Queimadura no alvo")
	check(bystander.dot_markers.is_empty(), "Cuspidor de Brasas: a outra unidade inimiga não é afetada")
	check(
		g.find_unit(cuspidor_uid) != null and g.find_unit(cuspidor_uid).atk_total() == 3,
		"Cuspidor de Brasas entra em campo com 3 de Ataque",
	)
	# a Queimadura causa dano igual aos marcadores no fim do turno do dono e some
	_next_turn(g)
	_next_turn(g)
	check(foe.damage == 2 and foe.dot_markers.is_empty(), "Cuspidor de Brasas: a Queimadura causa 2 de dano e some")


func _test_camundongo_solicito() -> void:
	check(not str(CardDB.errors()).contains("camundongo_solicito"), "Camundongo Solícito: sem erro de validação do catálogo")
	check(CardDB.essences_of(CardDB.card("camundongo_solicito")) == ["fluxo", "devocao"], "Camundongo Solícito é de Fluxo e Devoção")
	# Ao Entrar: compra 1 carta e cura 1 de Vida do Líder escolhido
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	g.players[0]["leader_hp"] -= 5
	var leader_hp_before: int = g.players[0]["leader_hp"]
	var hand_before: int = g.players[0]["hand"].size()
	var mouse_uid := _play_aimed(g, 0, "camundongo_solicito", GameState.LEADER_UID[0])
	check(g.find_unit(mouse_uid) != null, "Camundongo Solícito entra em campo")
	# a mão perde o próprio Camundongo (jogado) e ganha 1 carta comprada
	check(g.players[0]["hand"].size() == hand_before + 1, "Camundongo Solícito: compra 1 carta ao entrar")
	check(g.players[0]["leader_hp"] == leader_hp_before + 1, "Camundongo Solícito: cura 1 de Vida do Líder")


func _test_furia_remaining_cards() -> void:
	for card_id in ["ticao_teimoso", "javali_sem_freio", "teodoro_sangue_quente", "vulcaozinho_malcriado"]:
		check(not str(CardDB.errors()).contains(card_id), "%s: sem erro de validação do catálogo" % card_id)
	check(
		CardDB.card("javali_sem_freio").get("element", "") == "" and CardDB.card("teodoro_sangue_quente")["element"] == "sangue",
		"Javali não tem elemento; Teodoro é de Sangue",
	)
	_tcard("t_furia_big", 1, 20, [])

	# Tição Teimoso: ao sofrer dano, 1 de dano ao Líder inimigo e +1 de Ataque só neste turno
	var g := _new_game()
	_quiet(g)
	var ember := _put(g, 0, "ticao_teimoso")
	var enemy_leader_before: int = g.players[1]["leader_hp"]
	g.deal_damage(ember.uid, 1, null)
	g.check_state()
	check(g.players[1]["leader_hp"] == enemy_leader_before - 1, "Tição Teimoso: causa 1 de dano ao Líder inimigo ao sofrer dano")
	check(ember.atk_total() == 4, "Tição Teimoso: ganha +1 de Ataque ao sofrer dano")
	g._finish_turn()
	check(ember.atk_total() == 3, "Tição Teimoso: o +1 de Ataque acaba com o turno")

	# Javali Sem Freio: cada dano sofrido dá +1 de Ataque permanente
	var boar := _put(g, 0, "javali_sem_freio")
	check(boar.atk_total() == 4, "Javali Sem Freio: 4 de Ataque quando saudável")
	g.deal_damage(boar.uid, 1, null)
	g.check_state()
	check(boar.atk_total() == 5, "Javali Sem Freio: +1 de Ataque ao sofrer dano")
	g.deal_damage(boar.uid, 1, null)
	g.check_state()
	check(boar.atk_total() == 6, "Javali Sem Freio: o bônus se acumula a cada dano")
	g._finish_turn()
	boar.damage = 0
	check(boar.atk_total() == 6, "Javali Sem Freio: o bônus é permanente (não some com o turno nem com a cura)")

	# Teodoro Sangue-Quente: Líder em 10 ou menos de Vida; ao entrar +3 de Ataque e Ímpeto, e a cada início de turno +2 de Ataque, ambos até o fim do turno
	var g2 := _new_game()
	_quiet(g2)
	g2.players[0]["momentum"] = 10
	g2.players[0]["leader_hp"] = 11
	var calm_uid := _play_aimed(g2, 0, "teodoro_sangue_quente", 0)
	var calm := g2.find_unit(calm_uid)
	check(
		calm != null and calm.atk_total() == 3 and not g2.has_kw(calm, "impeto") and not g2.can_attack(calm),
		"Teodoro: sem bônus (e sem poder atacar) ao entrar com o Líder em 11 de Vida",
	)
	g2.players[0]["leader_hp"] = 10
	var angry_uid := _play_aimed(g2, 0, "teodoro_sangue_quente", 0)
	var angry := g2.find_unit(angry_uid)
	check(
		angry != null and angry.atk_total() == 6 and g2.has_kw(angry, "impeto") and g2.can_attack(angry),
		"Teodoro: +3 de Ataque e Ímpeto ao entrar com o Líder em 10 de Vida, já podendo atacar",
	)
	g2._finish_turn()
	check(angry.atk_total() == 3 and not g2.has_kw(angry, "impeto"), "Teodoro: o bônus acaba no fim do turno")
	g2.players[0]["leader_hp"] = 11
	g2._start_turn(0, false)
	check(angry.atk_total() == 3, "Teodoro: No Início do Seu Turno não dá nada com o Líder em 11 de Vida")
	g2.players[0]["leader_hp"] = 10
	g2._start_turn(0, false)
	check(
		angry.atk_total() == 5 and not g2.has_kw(angry, "impeto"),
		"Teodoro: No Início do Seu Turno com o Líder em 10 de Vida dá só +2 de Ataque (sem Ímpeto)",
	)
	g2._finish_turn()
	check(angry.atk_total() == 3, "Teodoro: o +2 do início do turno também acaba no fim do turno")

	# Vulcãozinho Malcriado: Ao Entrar custa 2 de Vida; Ao Morrer causa 3 a todas as unidades inimigas e ao Líder inimigo
	var g3 := _new_game()
	_quiet(g3)
	g3.players[0]["momentum"] = 10
	var own_leader_before: int = g3.players[0]["leader_hp"]
	var foe_a := _put(g3, 1, "t_furia_big")
	var foe_b := _put(g3, 1, "t_furia_big")
	var volcano_uid := _play_aimed(g3, 0, "vulcaozinho_malcriado", 0)
	var volcano := g3.find_unit(volcano_uid)
	check(
		volcano != null and g3.players[0]["leader_hp"] == own_leader_before - 2,
		"Vulcãozinho: o Líder do dono sofre 2 de dano ao entrar",
	)
	check(volcano != null and g3.has_kw(volcano, "sobrepujanca"), "Vulcãozinho: tem Sobrepujança")
	var enemy_leader_hp: int = g3.players[1]["leader_hp"]
	g3.deal_damage(volcano_uid, 99, null)
	g3.check_state()
	check(foe_a.damage == 3 and foe_b.damage == 3, "Vulcãozinho: Ao Morrer causa 3 de dano a todas as unidades inimigas")
	check(g3.players[1]["leader_hp"] == enemy_leader_hp - 3, "Vulcãozinho: Ao Morrer causa 3 de dano ao Líder inimigo")


func _test_furia_blood_price_cards() -> void:
	for card_id in ["fiado_de_taverna", "marlene_cicatriz_viva", "ogro_cobrador_de_dividas"]:
		check(not str(CardDB.errors()).contains(card_id), "%s: sem erro de validação do catálogo" % card_id)
	_tcard("t_furia_wall", 1, 20, [])

	# Fiado de Taverna: o Líder do dono sofre 3; a unidade alvo sofre 6 e o Líder inimigo sofre 2
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var own_leader_before: int = g.players[0]["leader_hp"]
	var enemy_leader_before: int = g.players[1]["leader_hp"]
	var victim := _put(g, 1, "t_furia_wall")
	_play_aimed(g, 0, "fiado_de_taverna", victim.uid)
	check(g.players[0]["leader_hp"] == own_leader_before - 3, "Fiado de Taverna: o seu Líder sofre 3 de dano")
	check(victim.damage == 6, "Fiado de Taverna: causa 6 de dano à unidade escolhida")
	check(g.players[1]["leader_hp"] == enemy_leader_before - 2, "Fiado de Taverna: causa 2 de dano ao Líder inimigo")

	# Marlene Cicatriz-Viva: cada dano no Líder aliado dá +1 de Ataque permanente; dano no Líder inimigo não conta
	var g2 := _new_game()
	_quiet(g2)
	var scarred := _put(g2, 0, "marlene_cicatriz_viva")
	check(scarred.atk_total() == 2, "Marlene: 2 de Ataque quando o Líder está inteiro")
	g2.deal_damage(GameState.LEADER_UID[0], 2, null)
	g2.check_state()
	check(scarred.atk_total() == 3, "Marlene: +1 de Ataque quando o seu Líder sofre dano")
	g2.deal_damage(GameState.LEADER_UID[1], 2, null)
	g2.check_state()
	check(scarred.atk_total() == 3, "Marlene: dano no Líder inimigo não dá Ataque")
	g2.deal_damage(GameState.LEADER_UID[0], 1, null)
	g2.check_state()
	g2._finish_turn()
	check(scarred.atk_total() == 4, "Marlene: o bônus se acumula e é permanente")

	# Ogro Cobrador de Dívidas: Ímpeto, e o Líder do dono sofre 3 ao entrar
	var g3 := _new_game()
	_quiet(g3)
	g3.players[0]["momentum"] = 10
	var leader_before: int = g3.players[0]["leader_hp"]
	var ogre_uid := _play_aimed(g3, 0, "ogro_cobrador_de_dividas", 0)
	var ogre := g3.find_unit(ogre_uid)
	check(ogre != null and g3.players[0]["leader_hp"] == leader_before - 3, "Ogro Cobrador: o seu Líder sofre 3 de dano ao entrar")
	check(ogre != null and g3.has_kw(ogre, "impeto") and g3.can_attack(ogre), "Ogro Cobrador: tem Ímpeto e já pode atacar")


func _test_overkill() -> void:
	# Leader at 3: the first attack kills it and the game ends in the middle of the combat
	_tcard("t_ok", 4, 3, [])
	var g := _new_game()
	_quiet(g)
	g.players[1]["leader_hp"] = 3
	var a := _put(g, 0, "t_ok")
	var b := _put(g, 0, "t_ok")
	_hit(g, a)
	check(g.phase == "over" and g.winner == 0, "o jogo acaba no meio do combate")
	check(
		g.attack_unit(0, b.uid, GameState.LEADER_UID[1]).is_empty() and g.players[1]["leader_hp"] == 3 - 4,
		"depois do fim, nenhum ataque a mais",
	)
	# runaway chain: past EVENT_CAP no trigger resolves
	var g2 := _new_game()
	g2._events.resize(GameState.EVENT_CAP)
	check(g2._chain_stopped(), "cadeia: acima do limite de eventos os gatilhos param")


## Réquiem: a spell in the graveyard can be cast for its cost + 2, then it is banished (resolved, fizzled or countered).
func _test_requiem() -> void:
	var g := _new_game()
	g.auto_pass = [false, false] # keep the stack open so the test can look at it
	var p := g.active
	var cova := Card.new(g._uid(), "cova_rasa", p, "graveyard")
	g.players[p]["graveyard"].append(cova)
	g.players[p]["momentum"] = 3
	check(g.cost_of(p, CardDB.card("cova_rasa"), cova) == 4, "réquiem: custa o custo base + 2 no cemitério")
	check(not g.can_play(p, cova.uid) and g.requiem_cards(p).is_empty(), "réquiem: sem Momentum para o custo extra não dá para lançar")
	g.players[p]["momentum"] = 4
	check(g.can_play(p, cova.uid) and g.requiem_cards(p) == [cova], "réquiem: com Momentum suficiente a carta é jogável do cemitério")
	var plain := Card.new(g._uid(), "bola_de_fogo", p, "graveyard")
	g.players[p]["graveyard"].append(plain)
	check(not g.can_play(p, plain.uid), "réquiem: feitiço sem a palavra-chave não sai do cemitério")
	var grave_before: int = g.players[p]["graveyard"].size()
	var events := g.play_card(p, cova.uid)
	var play_event: Dictionary = events.filter(
		func(e):
			return e["type"] == "play",
	)[0]
	check(play_event.get("requiem", false) and g.players[p]["momentum"] == 0, "réquiem: paga 4 e o evento de jogada marca réquiem")
	check(g.stack.size() == 1 and g.stack[0].get("requiem", false) and cova.zone == "stack", "réquiem: a carta vai para a pilha")
	check(not g.players[p]["graveyard"].has(cova), "réquiem: sai do cemitério ao ser lançada")
	for i in 5:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	check(
		cova.zone == "banished" and g.players[p]["banished"].has(cova) and not g.players[p]["graveyard"].has(cova),
		"réquiem: banida depois de resolver",
	)
	check(g.players[p]["graveyard"].size() == grave_before - 1 + 3, "réquiem: o efeito resolveu (Moer 3)")

	# countered while on the stack: still banished
	var g2 := _new_game()
	g2.auto_pass = [false, false] # keep the stack open so the test can look at it
	var p2 := g2.active
	var chamado := Card.new(g2._uid(), "chamado_do_alem", p2, "graveyard")
	g2.players[p2]["graveyard"].append(chamado)
	g2.players[p2]["graveyard"].append(Card.new(g2._uid(), "t_s_att", p2, "graveyard"))
	g2.players[p2]["momentum"] = 5
	g2.play_card(p2, chamado.uid)
	check(g2.stack.size() == 1 and g2.players[p2]["momentum"] == 0, "réquiem: Chamado do Além custa 5 do cemitério")
	g2._counter(1 - p2, g2.stack[0]["sid"])
	check(chamado.zone == "banished" and g2.players[p2]["banished"].has(chamado), "réquiem: anulada também é banida")

	# fizzled (target gone): still banished
	_tspell("t_requiem_bolt", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])
	CardDB.data()["cards"]["t_requiem_bolt"]["keywords"] = ["requiem"]
	var g3 := _new_game()
	g3.auto_pass = [false, false] # keep the stack open so the test can look at it
	var p3 := g3.active
	var victim := _put(g3, 1 - p3, "t_s_att")
	var bolt := Card.new(g3._uid(), "t_requiem_bolt", p3, "graveyard")
	g3.players[p3]["graveyard"].append(bolt)
	g3.players[p3]["momentum"] = 2
	g3.play_card(p3, bolt.uid, victim.uid)
	g3.players[1 - p3]["board"].erase(victim)
	for i in 5:
		if g3.stack.is_empty():
			break
		g3.pass_priority(g3.priority)
	check(bolt.zone == "banished", "réquiem: sem alvo (fracassou) também é banida")

	# auto-pass must not skip a window where only a Réquiem is playable
	var g4 := _new_game()
	var p4 := g4.active
	g4.players[p4]["hand"].clear()
	g4.players[p4]["graveyard"].append(Card.new(g4._uid(), "cova_rasa", p4, "graveyard"))
	g4.players[p4]["momentum"] = 4
	check(g4._has_play(p4), "réquiem: conta como jogada possível para o passe automático")

	# the AI casts a Réquiem when it has nothing else
	var g5 := _new_game()
	var p5 := g5.active
	g5.players[p5]["hand"].clear()
	g5.players[p5]["incarnation"]["in_zone"] = false # the AI would cast its Leader first
	var cova5 := Card.new(g5._uid(), "cova_rasa", p5, "graveyard")
	g5.players[p5]["graveyard"].append(cova5)
	_fill_reservoir(g5, p5, 4)
	SimpleAI.step(g5, p5)
	check(cova5.zone != "graveyard", "réquiem: a IA lança do cemitério")


func _test_dud() -> void:
	var g := _new_game()
	var cd := CardDB.card("chamado_do_alem")
	check(g.is_dud(0, cd), "feitiço de reviver com cemitério vazio é inútil")
	g.players[0]["graveyard"].append(Card.new(9999, "t_s_att", 0, "graveyard"))
	check(not g.is_dud(0, cd), "com uma unidade barata no cemitério o feitiço tem efeito")
	check(not g.is_dud(0, CardDB.card("t_s_att")), "unidade nunca é considerada inútil")


## The AI doesn't waste Momentum: Mordida only as a finisher, no heals at almost full life,
## no pointless revives, no sweeper for a lone unit when comfortable.
func _test_ai_no_waste() -> void:
	var g := _new_game()
	_quiet(g)
	var mordida := CardDB.card("mordida_de_defunto")
	var big := _put(g, 0, "esqueleto_guerreiro")
	big.atk = 6
	var small := _put(g, 0, "broto_zumbi")
	g.players[1]["leader_hp"] = 20
	check(SimpleAI._plan_sacrifice_spell(g, 0, mordida).is_empty(), "IA: Mordida sem letal e sem troca boa não é lançada")
	g.players[1]["leader_hp"] = 6
	var plan := SimpleAI._plan_sacrifice_spell(g, 0, mordida)
	check(
		plan.size() == 2 and plan[0] == big.uid and plan[1] == GameState.LEADER_UID[1],
		"IA: Mordida na face quando o ATK de um aliado mata o Líder (plano %s)" % [plan],
	)
	big.atk = 3
	small.atk = 6
	plan = SimpleAI._plan_sacrifice_spell(g, 0, mordida)
	check(plan.size() == 2 and plan[0] == small.uid, "IA: sacrifica o aliado que fecha o letal, não o maior")
	# heal
	var heal := CardDB.card("mare_curativa")
	g.players[0]["leader_hp"] = g.players[0]["leader_max"] - 1
	check(not SimpleAI._spell_is_worth_it(g, 0, heal), "IA: não gasta cura de 3 com Líder a 1 da vida máxima")
	g.players[0]["leader_hp"] = g.players[0]["leader_max"] - 4
	check(SimpleAI._spell_is_worth_it(g, 0, heal), "IA: cura de 3 vale com 4 de vida faltando")
	# A queued Garrafão heal already restores the Leader before the next priority action is chosen.
	var jug_game := _new_game()
	_quiet(jug_game)
	jug_game.self_response_enabled = true
	jug_game.auto_pass[1] = false
	jug_game.players[0]["incarnation"]["in_zone"] = false
	jug_game.players[0]["momentum"] = 10
	jug_game.players[0]["leader_hp"] = jug_game.players[0]["leader_max"] - 3
	var jug := Card.new(jug_game._uid(), "garrafao_curativo", 0)
	jug_game._place_relic(0, jug)
	jug_game.flush_events()
	var held_cards: Array = []
	for card: Card in jug_game.players[0]["hand"]:
		held_cards.append(card.card_id)
	var first_heal := SimpleAI.step(jug_game, 0, held_cards)
	check(not first_heal.is_empty() and jug.durability_left() == 2, "IA: usa um tick do Garrafão para curar o Líder")
	check(
		jug_game.stack.size() == 1 and jug_game.players[0]["leader_hp"] == jug_game.players[0]["leader_max"] - 3,
		"IA: o primeiro tick ainda está pendente quando a próxima ação é escolhida",
	)
	jug_game.pass_priority(1)
	jug_game.flush_events()
	SimpleAI.step(jug_game, 0, held_cards)
	check(jug.durability_left() == 2, "IA: não gasta mais Durabilidade enquanto a cura pendente já leva o Líder ao máximo")
	# revive
	var revive := CardDB.card("chamado_do_alem")
	check(not SimpleAI._spell_is_worth_it(g, 0, revive), "IA: não ressuscita sem alvo")
	g.players[0]["graveyard"].append(Card.new(g._uid(), "esqueleto_guerreiro", 0, "graveyard"))
	var revived_cost := int(CardDB.card("esqueleto_guerreiro")["cost"])
	check(
		SimpleAI._spell_is_worth_it(g, 0, revive) == (revived_cost >= 2 and revived_cost <= 4),
		"IA: só ressuscita unidade que não seja descartável (custo %d)" % revived_cost,
	)
	# sweeper: one enemy unit while comfortable -> no; two or more -> yes
	var sweeper := CardDB.card("tsunami")
	g.players[0]["leader_hp"] = g.players[0]["leader_max"]
	var lone := _put(g, 1, "broto_zumbi")
	lone.hp = 3
	check(not SimpleAI._spell_is_worth_it(g, 0, sweeper), "IA: não usa varredura para matar 1 unidade sem pressão")
	var second := _put(g, 1, "broto_zumbi")
	second.hp = 3
	check(SimpleAI._spell_is_worth_it(g, 0, sweeper), "IA: usa varredura que mata 2+ unidades")
	# this-turn buffs (Choque de Largada: +1 ATK and Ímpeto): only when an ally attacks with them
	var shock := CardDB.card("choque_de_largada")
	var g2 := _new_game()
	_quiet(g2)
	g2.active = 0
	var fresh := _put(g2, 0, "broto_zumbi")
	fresh.sick = true
	check(
		not SimpleAI._spell_is_worth_it(g2, 0, shock),
		"IA: Choque de Largada não é lançado com o campo inimigo vazio (Ímpeto não vai na face)",
	)
	var tapped_enemy := _put(g2, 1, "broto_zumbi")
	tapped_enemy.exhausted = true
	check(SimpleAI._spell_is_worth_it(g2, 0, shock), "IA: Choque de Largada vale para dar Ímpeto e desafiar uma unidade virada")
	g2.active = 1
	check(not SimpleAI._spell_is_worth_it(g2, 0, shock), "IA: buff de turno não é lançado no turno do inimigo")
	# A fresh unit's pre-existing Ímpeto does not make an unrelated temporary buff worthwhile.
	_tspell("t_temp_buff_no_impeto", "lento", [{ "action": "buff", "target": "ally_unit", "atk": 1, "temp": true }])
	var sick_target_game := _new_game()
	_quiet(sick_target_game)
	var sick_target := _put(sick_target_game, 0, "broto_zumbi", false)
	sick_target.keywords.append("impeto")
	var vulnerable_enemy := _put(sick_target_game, 1, "broto_zumbi")
	vulnerable_enemy.keywords.append("vulneravel")
	check(
		not SimpleAI._spell_is_worth_it(sick_target_game, 0, CardDB.card("t_temp_buff_no_impeto")),
		"IA: não gasta buff temporário sem Ímpeto numa unidade com enjoo, mesmo se ela já tiver Ímpeto",
	)
	# An all-ally buff is held when it affects multiple units but only the ready ally can use it.
	_tspell("t_all_temp_buff", "lento", [{ "action": "buff", "target": "all_ally_units", "atk": 1, "temp": true }])
	var area_buff_game := _new_game()
	_quiet(area_buff_game)
	_put(area_buff_game, 0, "broto_zumbi")
	_put(area_buff_game, 0, "broto_zumbi", false)
	var area_buff := CardDB.card("t_all_temp_buff")
	check(
		not SimpleAI._spell_is_worth_it(area_buff_game, 0, area_buff),
		"IA: não gasta buff em área se só uma de várias aliadas consegue aproveitá-lo por causa do enjoo",
	)
	check(
		SimpleAI._face_damage_of_hand_card(area_buff_game, 0, area_buff, SimpleAI._face_capable_attackers(area_buff_game, 0)) == 0,
		"IA: o planejador de letal também não conta buff em área desperdiçado pelo enjoo",
	)
	# Ímpeto is an exception only when it opens a real challenge; the fresh unit must not hit the Leader.
	_tspell(
		"t_all_temp_buff_impeto",
		"lento",
		[{ "action": "buff", "target": "all_ally_units", "atk": 1, "temp": true, "keywords": ["impeto"] }],
	)
	var area_impeto_game := _new_game()
	_quiet(area_impeto_game)
	_put(area_impeto_game, 0, "broto_zumbi")
	var fresh_ally := _put(area_impeto_game, 0, "broto_zumbi", false)
	var exposed_enemy := _put(area_impeto_game, 1, "broto_zumbi")
	exposed_enemy.keywords.append("vulneravel")
	var area_impeto_buff := CardDB.card("t_all_temp_buff_impeto")
	check(
		SimpleAI._temporary_buff_beneficiaries(area_impeto_game, 0, area_impeto_buff["effects"][0]).size() == 2,
		"IA: Ímpeto permite que a aliada com enjoo aproveite o buff ao desafiar uma unidade Vulnerável",
	)
	check(
		SimpleAI._spell_is_worth_it(area_impeto_game, 0, area_impeto_buff),
		"IA: gasta buff em área quando Ímpeto permite aproveitar em mais de uma aliada",
	)
	check(not fresh_ally.keywords.has("impeto"), "IA: ao avaliar o buff, não deixa Ímpeto temporário aplicado antes de jogar a carta")


func _test_ai_crystal_follow_up() -> void:
	_tunit("t_ai_crystal_follow_up", "common", 1, "neutra")
	_tunit("t_ai_crystal_too_expensive", "common", 2, "neutra")
	var no_follow_up := _new_game()
	_quiet(no_follow_up)
	no_follow_up.active = 0
	no_follow_up.phase = "main"
	no_follow_up.players[0]["hand"].clear()
	no_follow_up.players[0]["reservoir"].clear()
	_fill_reservoir(no_follow_up, 0, 0)
	no_follow_up.players[0]["momentum"] = 0
	no_follow_up.players[0]["momentum_float"] = 0
	no_follow_up.players[0]["battery"] = 0
	no_follow_up.players[0]["incarnation"]["in_zone"] = false
	var unused_crystal_uid := _give(no_follow_up, 0, GameState.SECOND_PLAYER_CRYSTAL_ID)
	_give(no_follow_up, 0, "t_ai_crystal_too_expensive")
	var events := SimpleAI._try_play(no_follow_up, 0)
	check(
		events.is_empty()
		and no_follow_up.players[0]["hand"].any(
			func(card: Card):
				return card.uid == unused_crystal_uid,
		),
		"IA: guarda o Cristal quando o Momentum extra não habilita nenhuma jogada",
	)

	var unlocks_play := _new_game()
	_quiet(unlocks_play)
	unlocks_play.active = 0
	unlocks_play.phase = "main"
	unlocks_play.players[0]["hand"].clear()
	unlocks_play.players[0]["reservoir"].clear()
	_fill_reservoir(unlocks_play, 0, 0)
	unlocks_play.players[0]["momentum"] = 0
	unlocks_play.players[0]["momentum_float"] = 0
	unlocks_play.players[0]["battery"] = 0
	unlocks_play.players[0]["incarnation"]["in_zone"] = false
	_give(unlocks_play, 0, GameState.SECOND_PLAYER_CRYSTAL_ID)
	var unlocked_card_uid := _give(unlocks_play, 0, "t_ai_crystal_follow_up")
	events = SimpleAI._try_play(unlocks_play, 0)
	check(
		not events.is_empty()
		and unlocks_play.players[0]["hand"].any(
			func(card: Card):
				return card.uid == unlocked_card_uid,
		)
		and unlocks_play.players[0]["hand"].size() == 1,
		"IA: usa o Cristal quando o Momentum flutuante destrava uma jogada",
	)

	var already_affordable := _new_game()
	_quiet(already_affordable)
	already_affordable.active = 0
	already_affordable.phase = "main"
	already_affordable.players[0]["hand"].clear()
	already_affordable.players[0]["reservoir"].clear()
	already_affordable.players[0]["reservoir"].append(Card.new(already_affordable._uid(), "t_ai_crystal_follow_up", 0, "reservoir"))
	_fill_reservoir(already_affordable, 0, 1)
	already_affordable.players[0]["momentum"] = 1
	already_affordable.players[0]["momentum_float"] = 0
	already_affordable.players[0]["battery"] = 0
	already_affordable.players[0]["incarnation"]["in_zone"] = false
	var preserved_crystal_uid := _give(already_affordable, 0, GameState.SECOND_PLAYER_CRYSTAL_ID)
	var payable_card_uid := _give(already_affordable, 0, "t_ai_crystal_follow_up")
	events = SimpleAI._try_play(already_affordable, 0)
	check(
		not events.is_empty()
		and already_affordable.players[0]["hand"].any(
			func(card: Card):
				return card.uid == preserved_crystal_uid,
		)
		and not already_affordable.players[0]["hand"].any(
			func(card: Card):
				return card.uid == payable_card_uid,
		),
		"IA: faz primeiro a jogada que o Momentum normal já paga, sem gastar o Cristal",
	)


## Ladeira is only spent as part of an affordable, multi-target Bola line in the same turn.
func _test_ai_snowball_combo() -> void:
	_tcard("t_ai_snowball_target", 0, 20, [])
	var no_finisher := _new_game()
	_quiet(no_finisher)
	no_finisher.active = 0
	_fill_reservoir(no_finisher, 0, 10)
	no_finisher.players[0]["momentum"] = 8
	no_finisher.players[0]["incarnation"]["in_zone"] = false
	no_finisher.players[0]["hand"].clear()
	var stranded_ladeira := _give(no_finisher, 0, "ladeira_abaixo_e_sem_freio")
	SimpleAI.step(no_finisher, 0)
	check(
		no_finisher.players[0]["hand"].any(
			func(card: Card):
				return card.uid == stranded_ladeira,
		)
		and int(no_finisher.players[0]["snowball"]) == GameState.SNOWBALL_BASE_LEVEL,
		"IA Bola: não gasta Ladeira sem uma Bola nem alvos",
	)

	var short_on_momentum := _new_game()
	_quiet(short_on_momentum)
	short_on_momentum.active = 0
	_fill_reservoir(short_on_momentum, 0, 10)
	short_on_momentum.players[0]["momentum"] = 4
	short_on_momentum.players[0]["incarnation"]["in_zone"] = false
	short_on_momentum.players[0]["hand"].clear()
	_put(short_on_momentum, 1, "t_ai_snowball_target")
	_put(short_on_momentum, 1, "t_ai_snowball_target")
	var unaffordable_ladeira := _give(short_on_momentum, 0, "ladeira_abaixo_e_sem_freio")
	_give(short_on_momentum, 0, "bola_de_neve")
	SimpleAI.step(short_on_momentum, 0)
	check(
		short_on_momentum.players[0]["hand"].any(
			func(card: Card):
				return card.uid == unaffordable_ladeira,
		),
		"IA Bola: guarda a Ladeira quando não consegue pagar a Bola depois dela",
	)

	var one_target := _new_game()
	_quiet(one_target)
	one_target.active = 0
	_fill_reservoir(one_target, 0, 10)
	one_target.players[0]["momentum"] = 8
	one_target.players[0]["incarnation"]["in_zone"] = false
	one_target.players[0]["hand"].clear()
	_put(one_target, 1, "t_ai_snowball_target")
	_give(one_target, 0, "bola_de_neve")
	var one_target_ladeira := _give(one_target, 0, "ladeira_abaixo_e_sem_freio")
	SimpleAI.step(one_target, 0)
	check(
		one_target.players[0]["hand"].any(
			func(card: Card):
				return card.uid == one_target_ladeira,
		),
		"IA Bola: reserva a Ladeira para uma mesa com pelo menos duas unidades",
	)

	var combo := _new_game()
	_quiet(combo)
	combo.active = 0
	_fill_reservoir(combo, 0, 10)
	combo.players[0]["momentum"] = 8
	combo.players[0]["incarnation"]["in_zone"] = false
	combo.players[0]["hand"].clear()
	_put(combo, 1, "t_ai_snowball_target")
	_put(combo, 1, "t_ai_snowball_target")
	var bola_uid := _give(combo, 0, "bola_de_neve")
	var ladeira_uid := _give(combo, 0, "ladeira_abaixo_e_sem_freio")
	var first_play := SimpleAI.step(combo, 0)
	check(
		not first_play.is_empty()
		and not combo.players[0]["hand"].any(
			func(card: Card):
				return card.uid == ladeira_uid,
		)
		and combo.players[0]["hand"].any(
			func(card: Card):
				return card.uid == bola_uid,
		),
		"IA Bola: planeja Ladeira antes da Bola mesmo quando a Bola veio primeiro na mão",
	)
	_resolve_stack(combo)
	check(
		int(combo.players[0]["snowball"]) == GameState.SNOWBALL_BASE_LEVEL + 1,
		"IA Bola: Ladeira eleva o nível para a Bola do mesmo turno",
	)
	var second_play := SimpleAI.step(combo, 0)
	check(
		not second_play.is_empty()
		and not combo.players[0]["hand"].any(
			func(card: Card):
				return card.uid == bola_uid,
		),
		"IA Bola: prioriza a Bola após preparar o nível temporário",
	)
	_resolve_stack(combo)
	check(
		int(combo.players[0]["snowball"]) == GameState.SNOWBALL_BASE_LEVEL + 2,
		"IA Bola: a Bola quica nas duas unidades e avança o nível",
	)

	var accelerated := _new_game()
	_quiet(accelerated)
	accelerated.active = 0
	_fill_reservoir(accelerated, 0, 10)
	accelerated.players[0]["momentum"] = 7
	accelerated.players[0]["incarnation"]["in_zone"] = false
	accelerated.players[0]["hand"].clear()
	_put(accelerated, 1, "t_ai_snowball_target")
	_put(accelerated, 1, "t_ai_snowball_target")
	var accelerated_bola := _give(accelerated, 0, "bola_de_neve")
	var accelerated_ladeira := _give(accelerated, 0, "ladeira_abaixo_e_sem_freio")
	var ritual_uid := _give(accelerated, 0, "ritual_do_degelo")
	var accelerator_play := SimpleAI.step(accelerated, 0)
	check(
		not accelerator_play.is_empty()
		and not accelerated.players[0]["hand"].any(
			func(card: Card):
				return card.uid == ritual_uid,
		)
		and accelerated.players[0]["hand"].any(
			func(card: Card):
				return card.uid == accelerated_ladeira,
		)
		and accelerated.players[0]["hand"].any(
			func(card: Card):
				return card.uid == accelerated_bola,
		),
		"IA Bola: usa Ritual primeiro quando ele torna Ladeira + Bola pagáveis",
	)
	_resolve_stack(accelerated)
	check(int(accelerated.players[0]["momentum"]) == 9, "IA Bola: o Ritual deixa Momentum suficiente para a sequência")
	var accelerated_ladeira_play := SimpleAI.step(accelerated, 0)
	check(
		not accelerated_ladeira_play.is_empty()
		and not accelerated.players[0]["hand"].any(
			func(card: Card):
				return card.uid == accelerated_ladeira,
		),
		"IA Bola: joga Ladeira como segundo passo do combo",
	)
	_resolve_stack(accelerated)
	var accelerated_bola_play := SimpleAI.step(accelerated, 0)
	check(
		not accelerated_bola_play.is_empty()
		and not accelerated.players[0]["hand"].any(
			func(card: Card):
				return card.uid == accelerated_bola,
		),
		"IA Bola: completa Ritual -> Ladeira -> Bola no mesmo turno",
	)


## The AI counts Veneno/Sangramento as 2 damage per marker (Queimadura as 1) and never spends a marker-only
## effect on a target whose markers already kill it, or that is immune to them.
func _test_ai_dot_awareness() -> void:
	var one_target_dot := [{ "action": "add_dot", "dot": "veneno", "target": "enemy_unit", "amount": 1 }]
	_tspell("t_dot_pick", "lento", one_target_dot)
	_tspell("t_dot_area", "lento", [{ "action": "add_dot", "dot": "veneno", "target": "all_enemy_units", "amount": 1 }])
	_tcard("t_dot_victim", 1, 4, [])
	_tcard("t_dot_fresh", 1, 9, [])
	_tcard("t_dot_poisonous", 1, 4, [])
	CardDB.data()["cards"]["t_dot_poisonous"]["element"] = "veneno"
	var g := _new_game()
	_quiet(g)
	g.players[1]["leader_hp"] = 30
	var victim := _put(g, 1, "t_dot_victim") # 4 life
	check(SimpleAI._spell_is_worth_it(g, 0, CardDB.card("t_dot_area")), "IA: marcador em área vale quando o inimigo está limpo")
	g.add_dot_markers(victim, "veneno", 1)
	check(
		SimpleAI._pick_target(g, 0, "enemy_unit", CardDB.card("t_dot_pick"), 0, true) == victim.uid,
		"IA: 1 Veneno (2 de dano) não mata 4 de Vida, ainda escolhe o alvo",
	)
	g.add_dot_markers(victim, "veneno", 1)
	check(
		g.pending_dot_damage(victim) == 4 and g.dots_already_kill_unit(victim),
		"2 Veneno = 4 de dano pendente, letal para 4 de Vida",
	)
	check(
		SimpleAI._pick_target(g, 0, "enemy_unit", CardDB.card("t_dot_pick"), 0, true) != victim.uid,
		"IA: não põe Veneno em quem já morre dos marcadores",
	)
	check(
		not SimpleAI._spell_is_worth_it(g, 0, CardDB.card("t_dot_area")),
		"IA: não lança marcador em área se todo inimigo já morre dele",
	)
	var fresh := _put(g, 1, "t_dot_fresh")
	check(SimpleAI._spell_is_worth_it(g, 0, CardDB.card("t_dot_area")), "IA: marcador em área volta a valer com um inimigo limpo")
	check(
		SimpleAI._pick_target(g, 0, "enemy_unit", CardDB.card("t_dot_pick"), 0, true) == fresh.uid,
		"IA: manda o marcador para o inimigo que ainda não morre",
	)
	# Sangramento and Veneno are summed; Queimadura counts 1 per marker
	var mixed := _put(g, 1, "t_dot_victim")
	g.add_dot_markers(mixed, "veneno", 1)
	g.add_dot_markers(mixed, "sangramento", 1)
	check(g.dots_already_kill_unit(mixed), "Veneno + Sangramento somam (2+2 = 4 de dano)")
	var burning := _put(g, 1, "t_dot_victim")
	g.add_dot_markers(burning, "queimadura", 2)
	check(not g.dots_already_kill_unit(burning), "2 Queimaduras valem 2 de dano, não matam 4 de Vida")
	# Indestrutível is never "already dying"
	var undying := _put(g, 1, "t_dot_victim")
	undying.keywords.append("indestrutivel")
	g.add_dot_markers(undying, "veneno", 5)
	check(not g.dots_already_kill_unit(undying), "Indestrutível não morre dos marcadores")
	# immune to every marker the effect brings: nothing to gain
	var g2 := _new_game()
	_quiet(g2)
	g2.players[1]["leader_hp"] = 30
	_put(g2, 1, "t_dot_poisonous")
	check(
		not SimpleAI._spell_is_worth_it(g2, 0, CardDB.card("t_dot_area")),
		"IA: Veneno só em área não vale se o inimigo é imune a Veneno",
	)
	check(SimpleAI._pick_target(g2, 0, "enemy_unit", CardDB.card("t_dot_pick"), 0, true) == 0, "IA: não mira Veneno em unidade imune")
	# the enemy Leader: 3 Veneno = 6 damage already pending on a 6-life Leader
	var g3 := _new_game()
	_quiet(g3)
	g3.players[1]["leader_hp"] = 6
	check(
		g3.leader_dot_damage("veneno", 3) == 6 and g3.leader_dot_damage("queimadura", 3) == 3,
		"Líder: Veneno vale 2 por marcador, Queimadura 1",
	)
	g3.players[1]["leader_dots"] = { "veneno": 2 }
	check(not g3.dots_already_kill_leader(1), "Líder com 6 de Vida e 2 Veneno (4 de dano) ainda não morre")
	g3.players[1]["leader_dots"] = { "veneno": 3 }
	check(g3.dots_already_kill_leader(1), "Líder com 6 de Vida e 3 Veneno (6 de dano) já morre")
	# Drex: the activation (markers spread among the enemies + X growth) is skipped when nothing would receive one
	var drex_effects: Array = CardDB.card("drex")["activated"]["effects"]
	var victim_three := _put(g3, 1, "t_dot_victim")
	g3.add_dot_markers(victim_three, "sangramento", 2)
	check(
		SimpleAI._dot_only_effects_are_wasted(g3, 0, drex_effects),
		"IA: Drex não ativa se o Líder e todas as unidades já morrem do Sangramento",
	)
	var extra := _put(g3, 1, "t_dot_fresh")
	check(
		not SimpleAI._dot_only_effects_are_wasted(g3, 0, drex_effects),
		"IA: Drex ativa quando ainda há um inimigo sem marcadores letais",
	)
	extra.hp = 0
	g3.players[1]["leader_dots"] = { }
	check(
		not SimpleAI._dot_only_effects_are_wasted(g3, 0, drex_effects),
		"IA: Drex ativa quando o Líder inimigo ainda aguenta os marcadores",
	)


## The AI's attack clauses: face instead of chip challenges, no pointless trades, no feeding Roubo de Vida.
func _test_ai_attack_clauses() -> void:
	_tcard("t_ai_wall", 2, 6, [])
	_tcard("t_ai_even", 3, 3, [])
	_tcard("t_ai_bruiser", 4, 4, [])
	_tcard("t_ai_big", 5, 5, [])
	_tcard("t_ai_glass", 4, 2, [])
	_tcard("t_ai_small", 2, 2, [])
	_tcard("t_ai_engine", 2, 2, [{ "trigger": "on_turn_end", "action": "heal_leader", "amount": 1 }])
	# 1. a chip challenge is not worth it: the unhurt wall can't punish a 2/5, so the AI goes face
	_tcard("t_ai_chipper", 2, 5, [])
	var g := _new_game()
	_quiet(g)
	var chipper := _put(g, 0, "t_ai_chipper")
	var wall := _put(g, 1, "t_ai_wall")
	wall.exhausted = true # only a tapped unit can be challenged
	g.players[1]["leader_hp"] = 20
	g.go_to_combat(0)
	SimpleAI._try_attack(g, 0)
	check(
		g.players[1]["leader_hp"] == 18 and wall.damage == 0,
		"IA: sem troca boa e sem risco, vai na face em vez de bater de leve (vida %d)" % g.players[1]["leader_hp"],
	)
	# 2. an even trade that leaves the Leader healthy is not taken: the unit stays home
	g = _new_game()
	_quiet(g)
	g.players[0]["deck_id"] = "vegetal" # midrange profile
	_put(g, 0, "t_ai_even")
	var rival := _put(g, 1, "t_ai_bruiser")
	rival.exhausted = true
	g.players[1]["leader_hp"] = 25
	g.go_to_combat(0)
	var events := SimpleAI._try_attack(g, 0)
	check(
		events.is_empty() and rival.damage == 0 and g.players[1]["leader_hp"] == 25,
		"IA: troca igual com o inimigo saudável não acontece, nem exposição à toa",
	)
	# 2b. the same table with an aggro deck: the exposed hit is worth it
	g = _new_game()
	_quiet(g)
	_put(g, 0, "t_ai_even")
	rival = _put(g, 1, "t_ai_bruiser")
	rival.exhausted = true
	g.players[1]["leader_hp"] = 25
	g.go_to_combat(0)
	SimpleAI._try_attack(g, 0)
	check(
		g.players[1]["leader_hp"] == 22 and rival.damage == 0,
		"IA aggro: no mesmo cenário vai na face (vida %d)" % g.players[1]["leader_hp"],
	)
	# 3. a Roubo de Vida target is a worse trade: its strike-back heals the enemy Leader
	_tcard("t_ai_leech", 3, 3, [])
	CardDB.card("t_ai_leech")["keywords"] = ["roubo_de_vida"]
	g = _new_game()
	_quiet(g)
	var attacker := _put(g, 0, "t_ai_even")
	var plain_target := _put(g, 1, "t_ai_even")
	var leech_target := _put(g, 1, "t_ai_leech")
	var plain_score := SimpleAI._challenge_score(g, attacker, plain_target)
	var leech_score := SimpleAI._challenge_score(g, attacker, leech_target)
	check(
		leech_score < plain_score,
		"IA: desafiar Roubo de Vida vale menos (cura o Líder inimigo): %d vs %d" % [leech_score, plain_score],
	)
	# 4. a great trade (kills for free) is still taken even with the face open
	g = _new_game()
	_quiet(g)
	g.players[0]["hand"].clear() # a random burn card in hand would turn this into a rush
	_put(g, 0, "t_ai_big")
	var glass := _put(g, 1, "t_ai_glass")
	glass.exhausted = true
	g.players[1]["leader_hp"] = 20
	g.go_to_combat(0)
	var kill_events := SimpleAI._try_attack(g, 0)
	check(g.find_unit(glass.uid) == null and g.players[1]["leader_hp"] == 20, "IA: matar de graça ainda é melhor que a face")
	# 5. burn in hand makes the exposed engine hit acceptable (the Leader ends inside burn reach)
	g = _new_game()
	_quiet(g)
	var engine := _put(g, 0, "t_ai_engine")
	_put(g, 1, "t_ai_even")
	g.players[1]["leader_hp"] = 15
	check(not SimpleAI._face_hit_is_acceptable(g, 0, engine, 0), "IA: engine exposta não vai na face sem motivo")
	check(SimpleAI._face_hit_is_acceptable(g, 0, engine, 13), "IA: engine exposta vai na face se o burn da mão termina o jogo")
	# 6. rush: the enemy is about to die, so the exposed unit swings at the face instead of trading
	g = _new_game()
	_quiet(g)
	var rusher := _put(g, 0, "t_ai_small")
	_put(g, 0, "t_ai_small")
	var guard := _put(g, 1, "t_ai_even")
	g.players[1]["leader_hp"] = 8
	g.go_to_combat(0)
	SimpleAI._try_attack(g, 0)
	check(
		g.players[1]["leader_hp"] == 6 and guard.damage == 0,
		"IA: com o Líder inimigo perto de morrer, ataca a face em vez de trocar (vida %d)" % g.players[1]["leader_hp"],
	)


## The AI holds Bola de Fogo for the face when its board is racing, and fires it for lethal.
func _test_ai_burn_plan() -> void:
	_tcard("t_ai_racer", 2, 2, [])
	_tcard("t_ai_blocker", 1, 3, [])
	var fireball := CardDB.card("bola_de_fogo")
	var g := _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 5)
	g.players[0]["momentum"] = 5
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false # the Leader's Encarnação would be cast before anything else
	_give(g, 0, "bola_de_fogo")
	_put(g, 0, "t_ai_racer")
	_put(g, 0, "t_ai_racer")
	_put(g, 1, "t_ai_blocker")
	g.players[1]["leader_hp"] = 8
	check(
		SimpleAI._burn_plan(g, 0) == "hold",
		"IA: aggro perto do fim guarda a Bola de Fogo para a face (plano %s)" % SimpleAI._burn_plan(g, 0),
	)
	check(not SimpleAI._spell_is_worth_it(g, 0, fireball), "IA: Bola de Fogo guardada não é gasta em unidade")
	g.players[1]["leader_hp"] = 40
	check(
		SimpleAI._burn_plan(g, 0) == "free" and SimpleAI._spell_is_worth_it(g, 0, fireball),
		"IA: contra um inimigo longe de morrer, a Bola de Fogo é usada normalmente",
	)
	g.players[1]["leader_hp"] = 5
	check(SimpleAI._burn_plan(g, 0) == "lethal", "IA: burn + ataques fecham o letal (plano %s)" % SimpleAI._burn_plan(g, 0))
	var events := SimpleAI._try_play(g, 0)
	check(
		not events.is_empty() and g.players[1]["leader_hp"] == 2,
		"IA: lança a Bola de Fogo na face antes de gastar o Momentum (vida %d)" % g.players[1]["leader_hp"],
	)


## The AI works out the road to lethal: board damage, then the shortfall, then what the hand can add to the face.
func _test_ai_lethal_planner() -> void:
	_tcard("t_ai_racer", 2, 2, [])
	_tcard("t_ai_blocker", 1, 3, [])
	# 1) Irina (Ao Entrar: 4 de dano em qualquer alvo) fecha o letal: o dano vai para o Líder, não para a unidade
	var g := _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 4)
	g.players[0]["momentum"] = 4
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	_give(g, 0, "irina_lancachamas")
	_put(g, 0, "t_ai_racer")
	var enemy_unit := _put(g, 1, "t_ai_blocker")
	g.players[1]["leader_hp"] = 6 # o tabuleiro bate 2, faltam 4: exatamente o dano da Irina
	check(
		SimpleAI._lethal_line(g, 0).size() == 1,
		"IA letal: a Irina cobre o que falta (%d cartas na linha)" % SimpleAI._lethal_line(g, 0).size(),
	)
	SimpleAI._try_play(g, 0)
	for step_count in 6:
		if g.pending_enter.is_empty():
			break
		SimpleAI.step(g, 0, [])
	check(
		g.players[1]["leader_hp"] == 2 and enemy_unit.damage == 0,
		"IA letal: o dano da Irina vai para a face, não para a unidade (vida %d, dano na unidade %d)"
		% [g.players[1]["leader_hp"], enemy_unit.damage],
	)
	# 2) Rompante na mão: o ataque da unidade que acabou de entrar conta como dano na face
	g = _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 3)
	g.players[0]["momentum"] = 3
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	var kai_uid := _give(g, 0, "kai")
	g.players[1]["leader_hp"] = 3 # Kai: 2 de ATQ + 1 de "Ao Atacar"
	check(
		SimpleAI._lethal_line(g, 0).size() == 1,
		"IA letal: um Rompante na mão fecha o letal (%d cartas na linha)" % SimpleAI._lethal_line(g, 0).size(),
	)
	SimpleAI._try_play(g, 0)
	check(g.find_unit(kai_uid) != null, "IA letal: joga o Rompante em vez de outra jogada")
	# 3) Letal fora de alcance: o planejador não interfere e a Irina segue a lógica normal
	g = _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 4)
	g.players[0]["momentum"] = 4
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	_give(g, 0, "irina_lancachamas")
	_put(g, 0, "t_ai_racer")
	g.players[1]["leader_hp"] = 40
	check(SimpleAI._lethal_line(g, 0).is_empty(), "IA letal: sem alcance para o letal, não há linha")
	# 4) Sem Momentum para pagar a carta, também não há linha
	g.players[1]["leader_hp"] = 5
	g.players[0]["momentum"] = 1
	check(SimpleAI._lethal_line(g, 0).is_empty(), "IA letal: carta que não cabe no Momentum não entra na linha")
	# 5) Provocação deitada do inimigo fecha a face para o Rompante
	g = _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 3)
	g.players[0]["momentum"] = 3
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	_give(g, 0, "kai")
	CardDB.data()["cards"]["t_ai_guard"] = {
		"name": "t_ai_guard",
		"type": "unit",
		"rarity": "common",
		"essence": "neutra",
		"cost": 1,
		"atk": 1,
		"hp": 3,
		"keywords": ["provocacao"],
		"art": "",
		"effects": [],
		"text": "",
		"flavor": "",
	}
	var guard := _put(g, 1, "t_ai_guard")
	guard.exhausted = true
	g.players[1]["leader_hp"] = 3
	check(SimpleAI._lethal_line(g, 0).is_empty(), "IA letal: Provocação deitada fecha a face e o Rompante não conta")


## The lethal planner also counts the Leader power and the Ao Ativar of what is already in play.
func _test_ai_lethal_planner_abilities() -> void:
	_tcard("t_ai_racer", 2, 2, [])
	# 1) Poder do Líder (Ronan: 1 de dano em qualquer alvo) cobre 1 ponto que falta, e a IA o usa na face
	var g := _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 4)
	g.players[0]["momentum"] = 4
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	g.players[0]["leader_id"] = "ronan"
	g.players[0]["ability_used"] = false
	_put(g, 0, "t_ai_racer")
	g.players[1]["leader_hp"] = 3 # o tabuleiro bate 2: falta 1
	var line := SimpleAI._lethal_line(g, 0)
	check(line.size() == 1 and line[0]["card"] == null, "IA letal: o poder do Líder cobre o que falta (%d passos)" % line.size())
	SimpleAI._try_play(g, 0)
	check(g.players[1]["leader_hp"] == 2, "IA letal: o poder do Ronan vai para a face (vida %d)" % g.players[1]["leader_hp"])
	check(SimpleAI._lethal_line(g, 0).is_empty(), "IA letal: depois do poder usado, o tabuleiro já fecha o letal")
	# 2) Poder já usado neste ciclo: não há linha
	g = _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 4)
	g.players[0]["momentum"] = 4
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	g.players[0]["leader_id"] = "ronan"
	g.players[0]["ability_used"] = true
	_put(g, 0, "t_ai_racer")
	g.players[1]["leader_hp"] = 3
	check(SimpleAI._lethal_line(g, 0).is_empty(), "IA letal: poder do Líder já usado não entra na linha")
	# 3) Artefato com Ao Ativar de bônus de ATQ (Cristal do Poder: +2 ATQ temporário) pumpa quem ataca
	g = _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 4)
	g.players[0]["momentum"] = 4
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	g.players[0]["leader_id"] = "naelys" # poder sem dano na face
	g.players[0]["ability_used"] = true
	var attacker := _put(g, 0, "t_ai_racer")
	var crystal := _put_relic(g, 0, "cristal_do_poder")
	g.players[1]["leader_hp"] = 4 # o tabuleiro bate 2, o Cristal soma +2
	line = SimpleAI._lethal_line(g, 0)
	check(
		line.size() == 1 and line[0]["activator"] == crystal and line[0]["aim"] == attacker.uid,
		"IA letal: o Cristal do Poder na unidade que ataca fecha o letal (%d passos)" % line.size(),
	)
	SimpleAI._try_play(g, 0)
	check(g.strike_power_of(attacker) == 4, "IA letal: o bônus do Cristal foi aplicado (ATQ %d)" % g.strike_power_of(attacker))
	# 4) Sem unidade que consiga bater na face, o bônus de ATQ não vale nada
	g = _new_game()
	_quiet(g)
	g.active = 0
	_fill_reservoir(g, 0, 4)
	g.players[0]["momentum"] = 4
	g.players[0]["hand"].clear()
	g.players[0]["incarnation"]["in_zone"] = false
	g.players[0]["leader_id"] = "naelys"
	g.players[0]["ability_used"] = true
	_put_relic(g, 0, "cristal_do_poder")
	g.players[1]["leader_hp"] = 2
	check(SimpleAI._lethal_line(g, 0).is_empty(), "IA letal: bônus de ATQ sem atacante não entra na linha")


## Units can enter the board at any position (Hearthstone style), not only on the right edge.
func _test_play_slot() -> void:
	_tcard("t_slot", 1, 1, [])
	var g := _new_game()
	_quiet(g)
	var a := _put(g, 0, "t_slot")
	var b := _put(g, 0, "t_slot")
	g.players[0]["momentum"] = 5
	var left := _give(g, 0, "t_slot")
	check(not g.play_card(0, left, 0, 0, 0).is_empty(), "slot: jogar na esquerda é permitido")
	var uids: Array = g.players[0]["board"].map(
		func(c: Card):
			return c.uid,
	)
	check(uids == [left, a.uid, b.uid], "slot 0 entra na ponta esquerda: %s" % [uids])
	var middle := _give(g, 0, "t_slot")
	g.play_card(0, middle, 0, 0, 2)
	uids = g.players[0]["board"].map(
		func(c: Card):
			return c.uid,
	)
	check(uids == [left, a.uid, middle, b.uid], "slot 2 entra no meio: %s" % [uids])
	var right := _give(g, 0, "t_slot")
	g.play_card(0, right)
	uids = g.players[0]["board"].map(
		func(c: Card):
			return c.uid,
	)
	check(uids.back() == right, "sem slot continua entrando na direita")
	var far := _give(g, 0, "t_slot")
	g.play_card(0, far, 0, 0, 99)
	check(g.players[0]["board"].back().uid == far, "slot além do fim vira direita")


func _test_ossuario() -> void:
	_tcard("t_oss", 1, 1, [])
	var g := _new_game()
	_quiet(g)
	var relic := Card.new(g._uid(), "ossuario_sem_fundo", 0)
	g._place_relic(0, relic)
	g.flush_events()
	check(g.find_relic(relic.uid) != null, "ossuário: fica em campo como relíquia")
	var unit := _put(g, 0, "t_oss")
	check(g.slots_used(0) == 2, "ossuário: ocupa um espaço de unidade")
	var deck_before: int = g.players[0]["deck"].size()
	_kill(g, unit)
	check(g.players[0]["deck"].size() == deck_before - 1, "ossuário: aliado morre -> Moer 1")
	g.players[0]["momentum"] = 4
	check(g.can_activate(0, relic.uid), "ossuário: pode ativar com 4 e unidade no cemitério")
	g.activate(0, relic.uid)
	g.flush_events()
	check(g.phase == "search" and g.pending_search.get("revive", false), "ossuário: abre escolha de reviver")
	if g.phase == "search":
		var options: Array = g.pending_search["cards"]
		g.choose_search(0, int(options[0]["uid"]))
		g.flush_events()
	check(_count(g, 0, "t_oss") == 1, "ossuário: cópia revivida em campo")
	g.destroy_relic(relic)
	g.flush_events()
	check(g.find_relic(relic.uid) == null and g.slots_used(0) == 1, "ossuário: destruído libera o espaço")


func _test_ciclo_da_carpideira() -> void:
	# Urna (Ao Ativar 1) + Carpideira + Espírito: cada volta sacrifica o Espírito, a Carpideira causa 2 de dano
	# e a Urna invoca outro Espírito, mesmo com o campo cheio (1 artefato + 7 unidades = 8 espaços).
	_tcard("t_filler", 1, 5, [])
	var g := _new_game()
	_quiet(g)
	var urn := Card.new(g._uid(), "urna_cochichante", 0)
	g._place_relic(0, urn)
	g.flush_events()
	_put(g, 0, "carpideira_soluco_curto")
	var spirit := _put(g, 0, "espirito_choroso")
	for filler_number in 5:
		_put(g, 0, "t_filler")
	check(g.slots_used(0) == 8, "ciclo: campo cheio com 8 espaços")
	g.players[0]["momentum"] = 3
	var enemy_hp_before: int = g.players[1]["leader_hp"]
	var current_spirit_uid := spirit.uid
	for lap in 3:
		check(g.can_activate(0, urn.uid), "ciclo: volta %d pode ativar a Urna com Momentum sobrando" % lap)
		g.activate(0, urn.uid, current_spirit_uid)
		g.flush_events()
		check(_count(g, 0, "espirito_choroso") == 1, "ciclo: volta %d deixa exatamente 1 Espírito (campo cheio)" % lap)
		check(g.slots_used(0) == 8, "ciclo: volta %d continua com 8 espaços" % lap)
		for unit in g.players[0]["board"]:
			if unit.card_id == "espirito_choroso":
				current_spirit_uid = unit.uid
	check(g.players[1]["leader_hp"] == enemy_hp_before - 6, "ciclo: 3 voltas = 6 de dano no Líder sem unidades inimigas")
	check(g.players[0]["momentum"] == 3, "ciclo: a ativação da Urna custa 0, o Momentum não muda")
	check(urn.durability_left() == 2, "ciclo: cada volta gasta 1 de Durabilidade da Urna (5 -> 2)")


func _test_reembolso_do_ciclo() -> void:
	# Tesoureira Troco-Certo devolve 1 de Momentum por morte aliada, sem limite: cada volta da Urna (custo 1)
	# sai de graça, então o ciclo não para enquanto as peças estiverem em campo.
	var g := _new_game()
	_quiet(g)
	var urn := Card.new(g._uid(), "urna_cochichante", 0)
	g._place_relic(0, urn)
	g.flush_events()
	_put(g, 0, "carpideira_soluco_curto")
	_put(g, 0, "tesoureira_troco_certo")
	var spirit := _put(g, 0, "espirito_choroso")
	g.players[0]["momentum"] = 1
	g.players[1]["leader_hp"] = 99
	var current_spirit_uid := spirit.uid
	var momentum_after_each_lap: Array = []
	for lap in 6:
		g.activate(0, urn.uid, current_spirit_uid)
		g.flush_events()
		momentum_after_each_lap.append(int(g.players[0]["momentum"]))
		for unit in g.players[0]["board"]:
			if unit.card_id == "espirito_choroso":
				current_spirit_uid = unit.uid
	check(momentum_after_each_lap == [1, 1, 1, 1, 1, 1], "reembolso: toda volta sai de graça (veio %s)" % str(momentum_after_each_lap))


func _test_tesoureira_compra_e_descarta() -> void:
	# Tesoureira Troco-Certo: quando um aliado morre, compra 1 carta e DEPOIS descarta 1, só uma vez por turno.
	var g := _new_game()
	_quiet(g)
	g.active = 0
	_put(g, 0, "tesoureira_troco_certo")
	var victim := _put(g, 0, "espirito_choroso")
	var second_victim := _put(g, 0, "espirito_choroso")
	g.flush_events()
	var hand_before: int = g.players[0]["hand"].size()
	var deck_before: int = g.players[0]["deck"].size()
	var graveyard_before: int = g.players[0]["graveyard"].size()
	victim.damage = 1000
	g.check_state()
	var death_events := g.flush_events()
	var draw_events := death_events.filter(
		func(e):
			return e["type"] == "draw" and e["player"] == 0,
	)
	check(
		draw_events.size() == 1 and not draw_events[0].get("routine", false),
		"tesoureira: a morte aliada gera 1 evento de compra (que a Crônica lista)",
	)
	check(
		g.players[0]["hand"].size() == hand_before + 1 and g.players[0]["deck"].size() == deck_before - 1,
		"tesoureira: a carta comprada saiu do deck para a mão",
	)
	check(g.phase == "search" and g.pending_search.get("discard_hand", false), "tesoureira: depois de comprar, pede o descarte")
	g.choose_search(0, int(g.pending_search["cards"][0]["uid"]))
	check(
		g.phase != "search" and g.players[0]["hand"].size() == hand_before,
		"tesoureira: compra 1 e descarta 1, a mão volta ao tamanho de antes",
	)
	check(
		g.players[0]["graveyard"].size() == graveyard_before + 1,
		"tesoureira: a carta descartada vai para o cemitério (a ficha morta não vai)",
	)
	# segunda morte no mesmo turno: nem compra nem pede descarte
	g.flush_events()
	var hand_after_first: int = g.players[0]["hand"].size()
	second_victim.damage = 1000
	g.check_state()
	var second_events := g.flush_events()
	check(
		second_events.filter(
			func(e):
				return e["type"] == "draw",
		).is_empty()
		and g.players[0]["hand"].size() == hand_after_first and g.phase != "search",
		"tesoureira: a 2ª morte no mesmo turno não compra nem descarta",
	)


func _test_fagulha_e_cutucada() -> void:
	# Fagulha Bocejante (Tormenta) exaure para gerar 1 de Momentum; Cutucada no Defunto desvira uma unidade não-Campeã
	# exausta, então os dois juntos geram Momentum de novo na mesma vez.
	var g := _new_game()
	_quiet(g)
	var spark := _put(g, 0, "fagulha_bocejante")
	g.players[0]["turn_start_momentum"] = 2 # gastou tudo: a Fagulha só devolve até o que o turno começou
	g.players[0]["momentum"] = 0
	check(g.can_activate(0, spark.uid), "fagulha: pronta, pode ativar")
	g.activate(0, spark.uid)
	g.flush_events()
	check(int(g.players[0]["momentum"]) == 1 and spark.exhausted, "fagulha: ganha 1 de Momentum e fica exausta")
	check(not g.can_activate(0, spark.uid), "fagulha: exausta não ativa de novo")
	var poke := _give(g, 0, "cutucada_no_defunto")
	var champion := _put(g, 0, "jeff")
	champion.exhausted = true
	var ready_unit := _put(g, 0, "espirito_choroso")
	check(g.valid_targets(0, "ally_unit", poke, false, CardDB.card("cutucada_no_defunto")["effects"]).has(spark.uid), "cutucada: a Fagulha exausta é alvo válido")
	check(
		not g.valid_targets(0, "ally_unit", poke, false, CardDB.card("cutucada_no_defunto")["effects"]).has(ready_unit.uid),
		"cutucada: unidade que não está exausta não é alvo",
	)
	check(not g.valid_targets(0, "ally_unit", poke, false, CardDB.card("cutucada_no_defunto")["effects"]).has(champion.uid), "cutucada: Campeão exausto não é alvo")
	g.play_card(0, poke, spark.uid)
	g.flush_events()
	check(not spark.exhausted, "cutucada: a Fagulha desvira")
	g.activate(0, spark.uid)
	g.flush_events()
	check(int(g.players[0]["momentum"]) == 2, "fagulha + cutucada: segunda ativação gera mais 1 de Momentum")


func _test_degelo_na_moenda() -> void:
	# Zuleica Degela-Tudo desvira a Fagulha por 1 de Momentum e 1 de Vida do Líder; a Fagulha devolve o Momentum
	# ao exaurir de novo, e a Moenda do Seu Belmiro mói 2 cartas do oponente a cada desvirada.
	var g := _new_game()
	_quiet(g)
	var mill_artifact := Card.new(g._uid(), "moenda_do_seu_belmiro", 0)
	g._place_relic(0, mill_artifact)
	g.flush_events()
	var thawer := _put(g, 0, "zuleica_degela_tudo")
	var spark := _put(g, 0, "fagulha_bocejante")
	g.players[0]["turn_start_momentum"] = 2 # a Fagulha só devolve o que foi gasto: começou o turno com 2
	g.players[0]["momentum"] = 1
	g.activate(0, spark.uid)
	g.flush_events()
	var hp_before := int(g.players[0]["leader_hp"])
	var enemy_deck_before: int = g.players[1]["deck"].size()
	for lap in 5:
		g.activate(0, thawer.uid, spark.uid)
		g.flush_events()
		g.activate(0, spark.uid)
		g.flush_events()
	check(
		int(g.players[0]["momentum"]) == 2,
		"moenda: cada volta Zuleica + Fagulha sai de graça (veio %d)" % int(g.players[0]["momentum"]),
	)
	check(int(g.players[0]["leader_hp"]) == hp_before - 5, "moenda: cada volta custa 1 de Vida do Líder")
	check(g.players[1]["deck"].size() == enemy_deck_before - 10, "moenda: cada desvirada mói 2 cartas do oponente")
	check(
		mill_artifact.durability_left() == 4,
		"moenda: 5 moagens gastam 2 de Durabilidade (a cada 2) (sobrou %d)" % mill_artifact.durability_left(),
	)
	for lap in 7:
		g.activate(0, thawer.uid, spark.uid)
		g.flush_events()
		g.activate(0, spark.uid)
		g.flush_events()
	check(not g.players[0]["relics"].has(mill_artifact), "moenda: 12 moagens esgotam os 6 de Durabilidade e a quebram")
	check(
		not g.valid_targets(0, "other_ally_unit", thawer.uid, false, CardDB.card("zuleica_degela_tudo")["activated"]["effects"]).has(
			thawer.uid
		),
		"zuleica: não desvira a si mesma",
	)


func _test_zaza_fuzue() -> void:
	# Zazá Fuzuê: no fim do turno, cada unidade e artefato na mão custa (1) a menos, acumulando; feitiços não
	var g := _new_game()
	_quiet(g)
	var party_mage := _put(g, 0, "zaza_fuzue")
	g.players[0]["hand"].clear()
	var unit_in_hand := g.find_card(_give(g, 0, "geodo_vivo"))
	var artifact_in_hand := g.find_card(_give(g, 0, "moenda_do_seu_belmiro"))
	var spell_in_hand := g.find_card(_give(g, 0, "labareda"))
	var unit_cost := g.cost_of(0, CardDB.card("geodo_vivo"), unit_in_hand)
	var artifact_cost := g.cost_of(0, CardDB.card("moenda_do_seu_belmiro"), artifact_in_hand)
	var spell_cost := g.cost_of(0, CardDB.card("labareda"), spell_in_hand)
	for turn_end in 2:
		g.fire_trigger(party_mage, "on_turn_end")
		g.check_state()
	check(
		g.cost_of(0, CardDB.card("geodo_vivo"), unit_in_hand) == maxi(0, unit_cost - 2),
		"zazá: unidade na mão fica (1) mais barata a cada fim de turno",
	)
	check(
		g.cost_of(0, CardDB.card("moenda_do_seu_belmiro"), artifact_in_hand) == artifact_cost - 2,
		"zazá: artefato na mão também barateia",
	)
	check(g.cost_of(0, CardDB.card("labareda"), spell_in_hand) == spell_cost, "zazá: feitiço não barateia")


func _test_self_response() -> void:
	var g := _new_game()
	g.self_response_enabled = true
	_quiet(g)
	g.players[0]["hand"].clear() # only the bolts below count as legal plays
	g.auto_pass[1] = false # keep the opponent's window open so the hand-over can be observed
	var foe := _put(g, 1, "geodo_vivo")
	var first_bolt := _give(g, 0, "labareda")
	var second_bolt := _give(g, 0, "labareda")
	var third_bolt := _give(g, 0, "labareda")
	g.players[0]["momentum"] = 10
	g.play_card(0, first_bolt, foe.uid)
	check(g.priority == 1 and not g.stack_passed and g.stack.size() == 1, "feitiço lançado: o oponente decide primeiro")
	g.pass_priority(1)
	check(g.priority == 0 and g.stack_passed and g.stack.size() == 1, "oponente passou: a vez volta pra quem lançou, sem resolver")
	g.play_card(0, second_bolt, foe.uid)
	check(
		g.priority == 1 and not g.stack_passed and g.stack.size() == 2,
		"empilha por cima do próprio feitiço: o oponente responde de novo",
	)
	g.pass_priority(1)
	g.pass_priority(0)
	check(g.stack.size() == 1, "os dois passaram em sequência: resolve só o item do topo")
	_resolve_stack(g)
	check(g.stack.is_empty(), "passando de novo, o resto da pilha resolve")
	# the last bolt leaves no other play in hand, so the caster's turn to follow up is skipped
	g.play_card(0, third_bolt, foe.uid)
	g.pass_priority(1)
	check(g.stack.is_empty(), "sem jogada legal pra quem lançou: a pilha resolve direto quando o oponente passa")


## Deck "Ladeira Ascendente": Ritual do Degelo (+3 Momentum agora, -2 no próximo turno; não mexe no nível), Ladeira Abaixo e Sem Freio (sobe metade do nível, arredondada para cima),
## a Wanessa que vira Tempesfrost ao cruzar para Grande, e a Bola de Neve que a Tempesfrost lança no Líder.
## Fixture: turn-8 resources (8 Momentum + 2 Bateria), Wanessa untransformed, Bola de Neve level 3-5.
func _combo_game(level: int, enemy_units: int, momentum: int, battery: int) -> Dictionary:
	var g := _glacial_game()
	var a := g.active
	var o := g.opponent(a)
	g.players[a]["momentum"] = momentum
	g.players[a]["battery"] = battery
	g.players[a]["snowball"] = level
	g.players[o]["leader_hp"] = 60
	var enemies: Array = []
	for i in enemy_units:
		enemies.append(_put(g, o, "teste_alvo_gelo"))
	var princess := _put(g, a, "princesa_wanessa")
	return { "game": g, "me": a, "foe": o, "enemies": enemies, "princess": princess }


## Level after one Ladeira: it grows by half of itself, rounded up.
func _after_ladeira(level: int) -> int:
	return level + (level + 1) / 2


## Dona Gertrudes Fura-Fila: Ao Entrar, a champion from the hand enters for free and is banished at the end of the turn.
func _test_gertrudes() -> void:
	_tcard("teste_alvo_gelo", 0, 20, [])
	# the same-turn Wanessa line: Gertrudes (4) + Ladeira (4) out of 10 Momentum, Wanessa never paid for
	var g := _glacial_game()
	g.players[0]["hand"].clear() # the opening hand is random: start from an empty one
	g.players[1]["hand"].clear()
	var a := g.active
	var o := g.opponent(a)
	g.players[a]["momentum"] = 10
	g.players[a]["battery"] = 0
	g.players[a]["snowball"] = 5
	g.players[o]["leader_hp"] = 60
	var wanessa_uid := _give(g, a, "princesa_wanessa")
	_give(g, a, "teste_alvo_gelo") # a non-champion in hand is not offered
	var gertrudes_uid := _give(g, a, "dona_gertrudes_fura_fila")
	check(g.cost_of(a, CardDB.card("dona_gertrudes_fura_fila")) == 4, "Gertrudes custa 4")
	g.play_card(a, gertrudes_uid, 0)
	for guard in 8:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	g.flush_events()
	check(
		g.phase == "search" and g.pending_search.get("hand_summon", false),
		"Gertrudes: o Ao Entrar abre a escolha de um campeão da mão",
	)
	var offered: Array = g.pending_search["cards"]
	check(offered.size() == 1 and int(offered[0]["uid"]) == wanessa_uid, "Gertrudes: só campeões da mão são oferecidos")
	check(g.choose_search(1 - a, wanessa_uid).is_empty(), "Gertrudes: o oponente não escolhe por você")
	check(not g.choose_search(a, wanessa_uid).is_empty(), "Gertrudes: a escolha é aceita")
	var wanessa := g.find_unit(wanessa_uid)
	check(
		wanessa != null and wanessa.zone == "board" and wanessa.banish_at_turn_end,
		"Gertrudes: a Princesa Wanessa entra em campo, marcada para ser banida",
	)
	check(int(g.players[a]["momentum"]) == 6, "Gertrudes: só o custo dela foi pago (10 - 4), a Wanessa entrou de graça")
	_cast_and_resolve(g, a, "ladeira_abaixo_e_sem_freio")
	check(
		wanessa.card_id == "wanessa_tempesfrost" and not wanessa.sick,
		"Gertrudes: a Ladeira cruza para Grande e a Wanessa já ataca no mesmo turno",
	)
	check(wanessa.banish_at_turn_end, "Gertrudes: transformar não tira a marca de banimento")
	_hit(g, wanessa, GameState.LEADER_UID[o])
	check(int(g.players[o]["leader_hp"]) < 60, "Gertrudes: a Tempesfrost machucou o Líder inimigo")
	g.end_turn(a)
	check(
		g.find_unit(wanessa_uid) == null and g.players[a]["banished"].has(wanessa),
		"Gertrudes: no fim do turno a Wanessa é banida (não vai ao cemitério)",
	)
	check(g.find_unit(gertrudes_uid) != null, "Gertrudes: ela mesma continua em campo")

	# the Ao Entrar of the champion fires: Wanessa freezes an enemy unit
	var enter := _glacial_game()
	enter.players[0]["hand"].clear() # the opening hand is random: start from an empty one
	enter.players[1]["hand"].clear()
	var enter_player := enter.active
	var enemy := _put(enter, enter.opponent(enter_player), "teste_alvo_gelo")
	enter.players[enter_player]["momentum"] = 10
	var enter_wanessa := _give(enter, enter_player, "princesa_wanessa")
	enter.play_card(enter_player, _give(enter, enter_player, "dona_gertrudes_fura_fila"), 0)
	for guard in 8:
		if enter.stack.is_empty():
			break
		enter.pass_priority(enter.priority)
	enter.flush_events()
	enter.choose_search(enter_player, enter_wanessa)
	if enter.phase == "enter_target":
		enter.choose_enter_target(enter_player, enemy.uid)
	check(enemy.frozen > 0, "Gertrudes: o Ao Entrar da Wanessa dispara e congela uma unidade inimiga")

	# no champion in hand: nothing to choose, the game carries on
	var empty := _glacial_game()
	empty.players[0]["hand"].clear() # the opening hand is random: start from an empty one
	empty.players[1]["hand"].clear()
	var empty_player := empty.active
	empty.players[empty_player]["momentum"] = 10
	empty.play_card(empty_player, _give(empty, empty_player, "dona_gertrudes_fura_fila"), 0)
	for guard in 8:
		if empty.stack.is_empty():
			break
		empty.pass_priority(empty.priority)
	empty.flush_events()
	check(empty.phase != "search", "Gertrudes: sem campeão na mão, não abre escolha")

	# a full board: there is no slot for the champion
	var crowded := _glacial_game()
	crowded.players[0]["hand"].clear() # the opening hand is random: start from an empty one
	crowded.players[1]["hand"].clear()
	var crowded_player := crowded.active
	crowded.players[crowded_player]["momentum"] = 10
	_give(crowded, crowded_player, "princesa_wanessa")
	for i in GameState.BOARD_LIMIT - 1:
		_put(crowded, crowded_player, "teste_alvo_gelo")
	crowded.play_card(crowded_player, _give(crowded, crowded_player, "dona_gertrudes_fura_fila"), 0)
	for guard in 8:
		if crowded.stack.is_empty():
			break
		crowded.pass_priority(crowded.priority)
	crowded.flush_events()
	check(crowded.phase != "search", "Gertrudes: com o campo cheio não há onde colocar o campeão")

	# the pick is optional: declining keeps the champion in hand and nothing enters the board
	var declined := _glacial_game()
	declined.players[0]["hand"].clear() # the opening hand is random: start from an empty one
	declined.players[1]["hand"].clear()
	var declined_player := declined.active
	declined.players[declined_player]["momentum"] = 10
	var declined_wanessa := _give(declined, declined_player, "princesa_wanessa")
	declined.play_card(declined_player, _give(declined, declined_player, "dona_gertrudes_fura_fila"), 0)
	for guard in 8:
		if declined.stack.is_empty():
			break
		declined.pass_priority(declined.priority)
	declined.flush_events()
	check(declined.phase == "search", "Gertrudes: a escolha abre antes de recusar")
	check(declined.choose_search(1 - declined_player, 0).is_empty(), "Gertrudes: o oponente não recusa por você")
	check(not declined.choose_search(declined_player, 0).is_empty(), "Gertrudes: recusar (uid 0) é aceito")
	check(
		declined.phase == "main" and declined.pending_search.is_empty(),
		"Gertrudes: recusar fecha a escolha e volta à fase principal",
	)
	var kept_champion := declined.find_unit(declined_wanessa)
	check(
		kept_champion == null
		and declined.players[declined_player]["hand"].any(
			func(card: Card):
				return card.uid == declined_wanessa,
		),
		"Gertrudes: recusada, a Wanessa continua na mão",
	)

	# the pick is private: the other seat sees it face down
	var hidden := _glacial_game()
	hidden.players[0]["hand"].clear() # the opening hand is random: start from an empty one
	hidden.players[1]["hand"].clear()
	var hidden_player := hidden.active
	hidden.players[hidden_player]["momentum"] = 10
	_give(hidden, hidden_player, "princesa_wanessa")
	hidden.play_card(hidden_player, _give(hidden, hidden_player, "dona_gertrudes_fura_fila"), 0)
	for guard in 8:
		if hidden.stack.is_empty():
			break
		hidden.pass_priority(hidden.priority)
	hidden.flush_events()
	var seen_by_opponent: Dictionary = StateView.snapshot(hidden, 1 - hidden_player)
	check(
		String(seen_by_opponent["pending_search"]["cards"][0]["card_id"]) == "",
		"Gertrudes: o adversário não vê qual campeão está na mão",
	)


## Devaneio Gelado: draws 2 and raises the level the Bola de Neve goes back to every turn, for the rest of the game.
## Myrra's Ao Ativar: Escudo + 1 level of Crítico on an ally; Vael also gets +1/+1 for good, anyone else does not.
func _test_myrra_activate() -> void:
	for target_card in ["vael", "guerreiro_igneo"]:
		var g := _new_game()
		_quiet(g)
		g.players[0]["momentum"] = 5
		g.players[0]["battery"] = 0
		var myrra := _put(g, 0, "myrra")
		var ally := _put(g, 0, target_card)
		var base_attack: int = ally.atk
		var base_health: int = ally.hp
		g.auto_pass[1] = true
		check(g.can_activate(0, myrra.uid), "Myrra pode ativar")
		g.activate(0, myrra.uid, ally.uid)
		g.flush_events()
		for guard in 8:
			if g.stack.is_empty():
				break
			g.pass_priority(g.priority)
		g.flush_events()
		check(ally.shield and ally.temp_critico == 1, "Myrra (%s): Escudo e +1 de Crítico" % target_card)
		var expected_bonus := 1 if target_card == "vael" else 0
		check(
			ally.atk == base_attack + expected_bonus and ally.hp == base_health + expected_bonus,
			"Myrra (%s): +1/+1 permanente só para o Vael" % target_card,
		)
		check(int(g.players[0]["momentum"]) == 4 and not g.can_activate(0, myrra.uid), "Myrra: custa 1 e é 1x por turno")


## Hoje Ninguém Erra: every ally that has Crítico goes to Crítico 4 this turn, whatever level it had; the others are untouched.
func _test_hoje_ninguem_erra() -> void:
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var gatuno := _put(g, 0, "gatuno_do_beco_torto")
	var myrra := _put(g, 0, "myrra")
	var akane := _put(g, 0, "akane")
	var plain := _put(g, 0, "lancheiro_sem_freio")
	_cast_and_resolve(g, 0, "hoje_ninguem_erra")
	check(
		gatuno.critico_total() == 4 and myrra.critico_total() == 4 and akane.critico_total() == 4,
		"Hoje Ninguém Erra: quem tem Crítico (1 ou 4) fica com 4",
	)
	check(plain.critico_total() == 0, "Hoje Ninguém Erra: quem não tem Crítico continua sem")
	g.end_turn(0)
	check(
		gatuno.critico_total() == 1 and myrra.critico_total() == 1 and akane.critico_total() == 4,
		"Hoje Ninguém Erra: no fim do turno cada um volta ao seu nível",
	)


func _metalica_game() -> GameState:
	var g := GameState.new("metalica", "fogo", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false
	_quiet(g)
	return g


## Metálica: milling the opponent's deck, Reflexão, artifact-count scaling and Morakhan's leader power.
func _test_metalica() -> void:
	# Zeladorbot 3000: "who": "enemy" sends the opponent's top cards to THEIR graveyard, the own deck is untouched
	var g := _metalica_game()
	var a := g.active
	var b: int = g.opponent(a)
	g.players[a]["momentum"] = 20
	var enemy_deck_before: int = g.players[b]["deck"].size()
	var enemy_graveyard_before: int = g.players[b]["graveyard"].size()
	var own_deck_before: int = g.players[a]["deck"].size()
	var own_hand_before: int = g.players[a]["hand"].size()
	_cast_and_resolve(g, a, "zeladorbot_3000")
	check(
		g.phase == "search" and g.pending_search.get("discard_hand", false),
		"Zeladorbot: depois de comprar, abre a escolha de descarte",
	)
	g.choose_search(a, int(g.pending_search["cards"][0]["uid"]))
	check(g.players[b]["deck"].size() == enemy_deck_before - 1, "Zeladorbot: o deck do oponente perde 1 carta")
	check(g.players[b]["graveyard"].size() == enemy_graveyard_before + 1, "Zeladorbot: a carta moída vai para o cemitério do oponente")
	check(g.players[a]["deck"].size() == own_deck_before - 1, "Zeladorbot: comprou 1 carta do próprio deck")
	check(g.players[a]["hand"].size() == own_hand_before, "Zeladorbot: comprou 1 e descartou 1 (o próprio Zeladorbot já saiu da mão)")

	# Trituração em Massa: mills 2 and replaces itself (draws 1) for 3 Momentum
	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	g.players[a]["momentum"] = 20
	enemy_deck_before = g.players[b]["deck"].size()
	own_deck_before = g.players[a]["deck"].size()
	var momentum_before: int = g.players[a]["momentum"]
	_cast_and_resolve(g, a, "trituracao_em_massa")
	check(g.players[b]["deck"].size() == enemy_deck_before - 2, "Trituração em Massa: o deck do oponente perde 2 cartas")
	check(g.players[a]["deck"].size() == own_deck_before - 1, "Trituração em Massa: compra 1 carta")
	check(g.players[a]["momentum"] == momentum_before - 3, "Trituração em Massa: custa 3")

	# Tyren: no innate Armadura; a hit sets it to 1 (never lowers a higher one); only spell damage grants a temporary Escudo Mágico
	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	g.players[a]["momentum"] = 30
	var tyren := _put(g, b, "tyren")
	check(g.armor_of(tyren) == 0 and not tyren.magic_shield, "Tyren: sem Armadura nem Escudo Mágico ao entrar")
	g.deal_damage(tyren.uid, 1, null)
	g.check_state() # a direct hit only queues the Ao Sobreviver a Dano trigger; this resolves it
	check(tyren.armor == 1, "Tyren: dano que não é de feitiço faz a Armadura passar a ser 1")
	check(not tyren.magic_shield, "Tyren: dano que não é de feitiço não dá Escudo Mágico")
	tyren.armor = 3
	g.deal_damage(tyren.uid, 1, null)
	g.check_state() # a direct hit only queues the Ao Sobreviver a Dano trigger; this resolves it
	check(tyren.armor == 3, "Tyren: uma Armadura maior que 1 não é diminuída")
	tyren.armor = 0
	tyren.damage = 0 # the earlier hits would otherwise leave too little Vida for a 3-damage spell
	var tyren_hp_before: int = g.hp_left(tyren)
	_cast_and_resolve(g, a, "golpe_de_marreta", tyren.uid)
	check(g.hp_left(tyren) == tyren_hp_before - 3, "Tyren: o feitiço que o atinge causa o dano inteiro (o escudo é para o próximo)")
	check(
		tyren.armor == 1 and tyren.magic_shield and tyren.magic_shield_until_next_turn and not tyren.supreme_shield,
		"Tyren: dano de feitiço dá Armadura 1 e Escudo Mágico temporário",
	)
	tyren_hp_before = g.hp_left(tyren)
	_cast_and_resolve(g, a, "golpe_de_marreta", tyren.uid)
	check(
		g.hp_left(tyren) == tyren_hp_before and not tyren.magic_shield,
		"Tyren: o próximo efeito inimigo que o escolhe é cancelado e gasta o Escudo Mágico",
	)
	check(not tyren.supreme_shield, "Tyren: não ganha Escudo Supremo")
	tyren.magic_shield = true
	tyren.magic_shield_until_next_turn = true
	g._start_turn(b, false)
	check(
		not tyren.magic_shield and not tyren.magic_shield_until_next_turn,
		"Tyren: o Escudo Mágico acaba no início do próximo turno do controlador",
	)

	# Biblioteca de Peças: only the 5 cards on top are searched; an artifact buried deeper is not found
	# (the filler is a spell, which is never eligible: Metálica units of cost 4 or less count as "peças" too)
	g = _metalica_game()
	a = g.active
	var buried_artifact_deck := [
		"engrenagem_solta",
		"golpe_de_marreta",
		"golpe_de_marreta",
		"golpe_de_marreta",
		"golpe_de_marreta",
		"golpe_de_marreta",
	]
	g.players[a]["deck"].clear()
	for card_id in buried_artifact_deck:
		g.players[a]["deck"].append(Card.new(g._uid(), card_id, a, "deck"))
	g.players[a]["momentum"] = 20
	_cast_and_resolve(g, a, "biblioteca_de_pecas")
	# nothing eligible in the top 5: a whiff, offering no card and only the way out of shuffling the deck
	check(
		g.phase == "search" and g.pending_search["cards"].is_empty(),
		"Biblioteca de Peças: o artefato fora das 5 do topo não é encontrado",
	)
	g.choose_search(a, 0)
	check(g.phase != "search", "Biblioteca de Peças: embaralhar o deck encerra a busca sem resultado")
	# the shuffle scrambled the deck: put it back in order so the artifact lands among the top 5
	g.players[a]["deck"].clear()
	for card_id in buried_artifact_deck:
		g.players[a]["deck"].append(Card.new(g._uid(), card_id, a, "deck"))
	# with the artifact among the top 5 it is offered face up, and the rest of the top 5 goes to the bottom
	g.players[a]["deck"].append(Card.new(g._uid(), "moedor_de_sucata", a, "deck"))
	_cast_and_resolve(g, a, "biblioteca_de_pecas")
	check(
		g.phase == "search" and g.pending_search["cards"].size() == 1 and g.pending_search["cards"][0]["card_id"] == "moedor_de_sucata",
		"Biblioteca de Peças: oferece o artefato do topo",
	)
	if g.phase == "search":
		# the options of a deck search are private: the opponent's view has no cards at all, the searcher's has them
		check(not StateView.snapshot(g, a)["pending_search"]["cards"].is_empty(), "Biblioteca de Peças: quem busca vê as opções")
		check(StateView.snapshot(g, 1 - a)["pending_search"]["cards"].is_empty(), "Biblioteca de Peças: o oponente não vê as opções")
		var reveal_events: Array = StateView.filter_events(
			[{ "type": "search_reveal", "player": a, "private": true, "cards": g.pending_search["cards"] }],
			1 - a,
		)
		check(reveal_events[0]["cards"].is_empty(), "Biblioteca de Peças: evento da busca escondido do oponente")
		g.choose_search(a, int(g.pending_search["cards"][0]["uid"]))
		check(
			g.players[a]["deck"].size() == 6 and g.players[a]["deck"][0].card_id == "golpe_de_marreta",
			"Biblioteca de Peças: as outras vão para o fundo",
		)

	# Biblioteca de Peças also finds Metálica units of cost 4 or less, but not a bigger unit nor another essence's unit
	g = _metalica_game()
	a = g.active
	g.players[a]["momentum"] = 20
	g.players[a]["deck"].clear()
	for card_id in ["golpe_de_marreta", "brontharax", "kai", "tyren", "golpe_de_marreta"]:
		g.players[a]["deck"].append(Card.new(g._uid(), card_id, a, "deck"))
	_cast_and_resolve(g, a, "biblioteca_de_pecas")
	var offered_ids: Array = []
	if g.phase == "search":
		for offered in g.pending_search["cards"]:
			offered_ids.append(offered["card_id"])
	check(offered_ids == ["tyren"], "Biblioteca de Peças: só a unidade Metálica de custo <= 4 é oferecida (%s)" % [offered_ids])

	# Hora Extra Compulsória: the opponent suffers their next Fadiga now, with cards still in the deck, and the counter advances
	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	g.players[a]["momentum"] = 20
	var enemy_hp_before_fatigue: int = g.players[b]["leader_hp"]
	var enemy_deck_before_fatigue: int = g.players[b]["deck"].size()
	_cast_and_resolve(g, a, "hora_extra_compulsoria")
	check(enemy_hp_before_fatigue - g.players[b]["leader_hp"] == 2, "Hora Extra Compulsória: a primeira Fadiga causa 2")
	check(g.players[b]["deck"].size() == enemy_deck_before_fatigue, "Hora Extra Compulsória: o deck do oponente não muda")
	enemy_hp_before_fatigue = g.players[b]["leader_hp"]
	_cast_and_resolve(g, a, "hora_extra_compulsoria")
	check(enemy_hp_before_fatigue - g.players[b]["leader_hp"] == 4, "Hora Extra Compulsória: a segunda Fadiga já vem dobrada (4)")

	# Moer um deck que acabou (ou que não tem cartas suficientes) faz o oponente sofrer 1 Fadiga; moer o próprio deck não
	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	g.players[a]["momentum"] = 20
	while g.players[b]["deck"].size() > 1:
		g.players[b]["deck"].pop_back()
	var enemy_hp_before_overmill: int = g.players[b]["leader_hp"]
	_cast_and_resolve(g, a, "trituracao_em_massa")
	check(g.players[b]["deck"].is_empty(), "Trituração em Massa: moeu a carta que restava")
	check(
		enemy_hp_before_overmill - g.players[b]["leader_hp"] == 2,
		"Trituração em Massa: faltou carta para moer, então 1 Fadiga (2 de dano)",
	)
	enemy_hp_before_overmill = g.players[b]["leader_hp"]
	_cast_and_resolve(g, a, "trituracao_em_massa")
	check(
		enemy_hp_before_overmill - g.players[b]["leader_hp"] == 4,
		"Trituração em Massa: com o deck vazio, cada uso é 1 Fadiga (a segunda é 4)",
	)

	# Devolução ao Remetente: cancels a spell aimed at an ally and hits the enemy Leader for 3
	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	g.players[a]["momentum"] = 20
	g.players[b]["momentum"] = 20
	var protected_unit := _put(g, b, "rakhana")
	var caster_leader_hp: int = g.players[a]["leader_hp"]
	var counter_uid := _give(g, b, "devolucao_ao_remetente") # in hand BEFORE the spell, or the stack resolves without waiting for a response
	g.play_card(a, _give(g, a, "golpe_de_marreta"), protected_unit.uid)
	g.play_card(b, counter_uid, g.stack[0]["sid"])
	_resolve_stack(g)
	check(protected_unit.damage == 0, "Devolução ao Remetente: o feitiço que mirava a unidade aliada foi anulado")
	check(g.players[a]["leader_hp"] == caster_leader_hp - 3, "Devolução ao Remetente: 3 de dano no Líder de quem lançou")

	# Reflexão: the attacker takes half (rounded up) of the damage; the reflected hit does not reflect again
	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	# Fixture mirrors without Armadura, so the numbers don't move whenever Rakhana is rebalanced
	_tcard("t_mirror", 3, 6, [])
	CardDB.data()["cards"]["t_mirror"]["keywords"] = ["reflexao"]
	var mirror_a := _put(g, a, "t_mirror")
	var mirror_b := _put(g, b, "t_mirror")
	g.deal_damage(mirror_a.uid, 5, mirror_b)
	g.flush_events()
	check(g.hp_left(mirror_a) == 1, "Reflexão: quem tem Reflexão sofre o dano normal (5)")
	check(g.hp_left(mirror_b) == 3, "Reflexão: o atacante sofre metade do dano, arredondada para cima (3)")
	check(g.hp_left(mirror_a) == 1, "Reflexão: o dano refletido não reflete de volta")

	# Berengar Voss grows with every own artifact in play: relics and equipment both count
	g = _metalica_game()
	a = g.active
	g.players[a]["momentum"] = 20
	var uncle := _put(g, a, "berengar_voss")
	var other := _put(g, a, "zeladorbot_3000")
	check(g.atk_of(uncle) == 1 and g.hp_left(uncle) == 4, "Berengar Voss: sem artefatos é 1/4")
	_cast_and_resolve(g, a, "moedor_de_sucata")
	check(g.atk_of(uncle) == 2 and g.hp_left(uncle) == 5, "Berengar Voss: um artefato em campo dá +1/+1")
	_cast_and_resolve(g, a, "engrenagem_solta", other.uid)
	check(g.atk_of(uncle) == 3 and g.hp_left(uncle) == 6, "Berengar Voss: artefato equipado também conta")

	# Berengar Voss: Ao Entrar leva à mão um artefato de custo 3 ou menos do cemitério (o de custo 4 não serve; o Relojoeiro Pino-14, unidade-artefato de custo 3, serve)
	g = _metalica_game()
	a = g.active
	var cheap_artifact := Card.new(g._uid(), "engrenagem_solta", a, "graveyard")
	var unit_artifact := Card.new(g._uid(), "relojoeiro_pino_14", a, "graveyard")
	var pricey_artifact := Card.new(g._uid(), "prensa_hidraulica", a, "graveyard")
	g.players[a]["graveyard"].append(cheap_artifact)
	g.players[a]["graveyard"].append(unit_artifact)
	g.players[a]["graveyard"].append(pricey_artifact)
	g.active = a
	g._run_effect_dicts(a, CardDB.card("berengar_voss")["effects"], "on_enter", 0, 0, SPELL_SOURCE)
	var recoverable: Array = []
	for option in g.pending_search.get("cards", []):
		recoverable.append(int(option["uid"]))
	check(
		g.phase == "search" and recoverable == [cheap_artifact.uid, unit_artifact.uid],
		"Berengar Voss: Ao Entrar oferece artefato de custo 3 ou menos do cemitério (inclusive a unidade-artefato), não o de custo 4",
	)
	if g.phase == "search":
		g.choose_search(a, cheap_artifact.uid)
		check(
			g.players[a]["hand"].has(cheap_artifact) and g.players[a]["graveyard"].has(pricey_artifact),
			"Berengar Voss: o artefato escolhido volta à mão",
		)

	# Berengar's leader power (Peça Sobressalente): looks at the top 3 and takes an artifact FIRST; only a card taken makes it discard 1
	for scenario in ["takes_artifact", "no_artifact_on_top", "declines_search"]:
		g = _metalica_game()
		a = g.active
		g.players[a]["leader_id"] = "berengar_voss"
		g.players[a]["ability_used"] = false
		g.players[a]["momentum"] = 5
		var top_card_ids: Array = ["zeladorbot_3000", "zeladorbot_3000", "zeladorbot_3000"]
		if scenario != "no_artifact_on_top":
			top_card_ids[1] = "moedor_de_sucata"
		for top_card_id in top_card_ids:
			g.players[a]["deck"].append(Card.new(g._uid(), top_card_id, a))
		var hand_before: int = g.players[a]["hand"].size()
		check(g.can_use_ability(a), "Berengar (%s): Peça Sobressalente disponível" % scenario)
		g.use_ability(a)
		_resolve_stack(g)
		if scenario == "no_artifact_on_top":
			# a whiff: the top cards are shown, nothing can be taken, and shuffling the deck is the only way out (no discard follows)
			check(
				g.phase == "search" and g.pending_search["cards"].is_empty(),
				"Berengar: sem artefato no topo a busca não oferece nada",
			)
			g.choose_search(a, 0)
			check(
				g.phase != "search" and g.players[a]["hand"].size() == hand_before,
				"Berengar: sem artefato no topo não pega nem descarta nada",
			)
			continue
		check(
			g.phase == "search" and not g.pending_search.get("discard_hand", false) and g.pending_search["cards"].size() == 1,
			"Berengar (%s): a primeira escolha é a busca, não o descarte" % scenario,
		)
		if scenario == "declines_search":
			# with an artifact on top, taking it is mandatory: refusing is denied and the choice stays open
			g.choose_search(a, 0)
			check(
				g.phase == "search" and g.players[a]["hand"].size() == hand_before,
				"Berengar: com artefato no topo, recusar a busca é negado",
			)
			continue
		g.choose_search(a, int(g.pending_search["cards"][0]["uid"]))
		check(
			g.phase == "search" and g.pending_search.get("discard_hand", false),
			"Berengar: depois de pegar o artefato, pede o descarte",
		)
		g.choose_search(a, int(g.pending_search["cards"][0]["uid"]))
		check(
			g.phase != "search" and g.players[a]["hand"].size() == hand_before,
			"Berengar: pegou 1 e descartou 1, a mão fica do mesmo tamanho",
		)

	# Morakhan's leader power: an ally gets Reflexão until the end of the turn
	g = _metalica_game()
	a = g.active
	var ally := _put(g, a, "zeladorbot_3000")
	g.players[a]["ability_used"] = false
	g.players[a]["momentum"] = 5
	check(g.can_use_ability(a), "Morakhan: Postura da Montanha disponível")
	g.use_ability(a, ally.uid)
	_resolve_stack(g)
	check(g.has_kw(ally, "reflexao"), "Morakhan: a unidade ganha Reflexão")
	check(int(g.players[a]["momentum"]) == 3, "Morakhan: Postura da Montanha custa 2")
	g.end_turn(a)
	check(not g.has_kw(ally, "reflexao"), "Morakhan: a Reflexão some no fim do turno")

	# Morakhan the champion: 0/13 with no Escudo, +1 Ataque each time it is damaged, until its controller's next turn starts
	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	var mountain := _put(g, a, "morakhan")
	var attacker := _put(g, b, "rakhana")
	check(g.atk_of(mountain) == 0 and g.hp_left(mountain) == 13, "Morakhan: 0/13")
	check(not mountain.shield and not g.has_kw(mountain, "escudo"), "Morakhan: sem Escudo")
	check(g.has_kw(mountain, "reflexao"), "Morakhan: tem Reflexão")
	var deck_before_hits: int = g.players[b]["deck"].size()
	g.deal_damage(mountain.uid, 3, attacker)
	g.check_state() # a direct hit only queues the Ao Sobreviver a Dano trigger; this resolves it
	check(g.atk_of(mountain) == 1, "Morakhan: ao sofrer dano ganha +1 de Ataque")
	g.deal_damage(mountain.uid, 3, attacker)
	g.check_state()
	check(g.atk_of(mountain) == 1, "Morakhan: o Ao Sobreviver a Dano é uma vez por turno (o segundo dano não dá bônus)")
	check(g.players[b]["deck"].size() == deck_before_hits - 1, "Morakhan: só mói 1 carta por turno, mesmo sofrendo dois danos")
	g.end_turn(g.active)
	check(g.atk_of(mountain) == 1, "Morakhan: o bônus continua durante o turno do oponente")
	g.deal_damage(mountain.uid, 3, attacker)
	g.check_state()
	check(g.atk_of(mountain) == 2, "Morakhan: no turno seguinte o gatilho volta a funcionar")
	g.end_turn(g.active)
	check(g.atk_of(mountain) == 0, "Morakhan: o bônus some quando o próximo turno do controlador começa")

	# A unit with 0 ATK may attack and challenge: it deals no damage but the attack happens normally
	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	mountain = _put(g, a, "morakhan")
	check(g.atk_of(mountain) == 0 and g.can_attack(mountain), "0 de Ataque: a unidade pode atacar")
	var enemy_leader_hp_before: int = g.players[b]["leader_hp"]
	var face_events := _hit(g, mountain)
	check(not face_events.is_empty() and mountain.exhausted, "0 de Ataque: o ataque ao Líder acontece e vira a unidade")
	check(g.players[b]["leader_hp"] == enemy_leader_hp_before, "0 de Ataque: o ataque ao Líder não causa dano")
	check(g.atk_of(mountain) == 0 and mountain.damage == 0, "0 de Ataque: bater no Líder não machuca quem ataca")

	g = _metalica_game()
	a = g.active
	b = g.opponent(a)
	mountain = _put(g, a, "morakhan")
	var tapped_enemy := _put(g, b, "rakhana")
	tapped_enemy.exhausted = true
	check(g.attack_targets(mountain).has(tapped_enemy.uid), "0 de Ataque: pode desafiar uma unidade virada")
	var challenge_events := _hit(g, mountain, tapped_enemy.uid)
	g.check_state()
	check(not challenge_events.is_empty(), "0 de Ataque: o desafio acontece")
	# the only damage the target takes is Morakhan's Reflexão (half of what it struck back), never a blow of its own
	check(tapped_enemy.damage == ceili(mountain.damage / 2.0), "0 de Ataque: o desafio não causa dano ao alvo (só a Reflexão volta)")
	check(mountain.damage > 0, "0 de Ataque: o defensor revida e Morakhan se machuca")
	check(g.atk_of(mountain) == 1, "0 de Ataque: Morakhan se autoinduz dano e ganha +1 de Ataque")


func _test_devaneio_permanent() -> void:
	var g := _glacial_game()
	var a := g.active
	g.players[a]["momentum"] = 20
	check(g.players[a]["snowball_base"] == 2, "Devaneio: a base da Bola começa em 2")
	_cast_and_resolve(g, a, "devaneio_gelado")
	check(g.players[a]["snowball"] == 3 and g.players[a]["snowball_base"] == 3, "Devaneio: o nível atual e a base sobem 1")
	_cast_and_resolve(g, a, "devaneio_gelado")
	check(g.players[a]["snowball"] == 4 and g.players[a]["snowball_base"] == 4, "Devaneio: duas conjurações somam na base")
	g.players[a]["snowball"] = 9
	g.reset_snowball_level(a)
	check(g.players[a]["snowball"] == 4, "Devaneio: no fim do turno a Bola volta à base elevada, não a 2")
	var other: int = g.opponent(a)
	check(g.players[other]["snowball_base"] == 2, "Devaneio: a base do adversário não muda")


func _test_glacial_combo() -> void:
	_tcard("teste_alvo_gelo", 0, 20, [])
	# the full combo: Ladeira, Ritual, Ladeira, Grande Bola de Neve, then Tempesfrost attacks the Leader
	for level in [3, 4]:
		for enemy_count in [1, 2]:
			var label := "nível %d, %d inimigas" % [level, enemy_count]
			var setup := _combo_game(level, enemy_count, 8, 2)
			var g: GameState = setup["game"]
			var a: int = setup["me"]
			var o: int = setup["foe"]
			var princess: Card = setup["princess"]
			var first_enemy: Card = setup["enemies"][0]
			var waiting_bola := Card.new(g._uid(), "bola_de_neve", a, "hand")
			g.players[a]["hand"].append(waiting_bola)
			# Ladeira goes FIRST: the Ritual's +3 Momentum is capped at 10, so casting it with 8 Momentum wastes 1 and the Grande no longer fits
			_cast_and_resolve(g, a, "ladeira_abaixo_e_sem_freio")
			check(
				int(g.players[a]["snowball"]) == _after_ladeira(level),
				"combo (%s): a primeira Ladeira sobe metade do nível" % label,
			)
			_cast_and_resolve(g, a, "ritual_do_degelo")
			check(
				int(g.players[a]["snowball"]) == _after_ladeira(level),
				"combo (%s): o Ritual não mexe no nível da Bola de Neve" % label,
			)
			_cast_and_resolve(g, a, "ladeira_abaixo_e_sem_freio")
			check(
				int(g.players[a]["snowball"]) == _after_ladeira(_after_ladeira(level)) and g.snowball_is_grande(a),
				"combo (%s): a segunda Ladeira leva o nível a Grande (%d)" % [label, int(g.players[a]["snowball"])],
			)
			check(
				princess.card_id == "wanessa_tempesfrost" and not princess.sick,
				"combo (%s): Wanessa vira Tempesfrost ao nível virar Grande e já pode atacar" % label,
			)
			check(
				g.players[o]["board"].all(
					func(c: Card):
						return c.frozen > 0,
				),
				"combo (%s): ao transformar, todas as unidades inimigas ficam congeladas" % label,
			)
			check(
				waiting_bola.card_id == "grande_bola_de_neve",
				"combo (%s): a Bola de Neve que esperava na mão evoluiu ao cruzar o nível 7" % label,
			)
			var grande_cost := g.cost_of(a, CardDB.card(waiting_bola.card_id))
			check(
				grande_cost == 3 and g.budget(a, true) == 4,
				"combo (%s): sobram 4 de Momentum para a Grande Bola de Neve (custo %d, sobra %d)"
				% [label, grande_cost, g.budget(a, true)],
			)
			g.play_card(a, waiting_bola.uid, first_enemy.uid)
			for guard in 8:
				if g.stack.is_empty():
					break
				g.pass_priority(g.priority)
			g.flush_events()
			check(g.budget(a, true) == 1, "combo (%s): o combo do 8º turno termina com 1 de Momentum sobrando" % label)
			_hit(g, princess, GameState.LEADER_UID[o])
			var leader_damage: int = 60 - int(g.players[o]["leader_hp"])
			check(leader_damage >= 10, "combo (%s): dano ao Líder inimigo foi %d (esperado 10 ou mais)" % [label, leader_damage])

	# two turns earlier (6 Momentum + 2 Bateria) the last Grande Bola de Neve no longer fits
	var early := _combo_game(3, 1, 6, 2)
	var early_game: GameState = early["game"]
	var early_player: int = early["me"]
	_cast_and_resolve(early_game, early_player, "ladeira_abaixo_e_sem_freio")
	_cast_and_resolve(early_game, early_player, "ritual_do_degelo")
	_cast_and_resolve(early_game, early_player, "ladeira_abaixo_e_sem_freio")
	var early_bola := _give(early_game, early_player, "grande_bola_de_neve")
	check(not early_game.can_play(early_player, early_bola), "combo: no 6º turno falta Momentum para a Grande Bola de Neve")

	# two Rituais: both Momentum gains land and the debts add up for the next turn
	var twice := _combo_game(3, 1, 5, 0)
	var twice_game: GameState = twice["game"]
	_cast_and_resolve(twice_game, twice["me"], "ritual_do_degelo")
	_cast_and_resolve(twice_game, twice["me"], "ritual_do_degelo")
	check(
		int(twice_game.players[twice["me"]]["momentum"]) == 9 and int(twice_game.players[twice["me"]]["next_momentum"]) == -4,
		"dois Rituais: Momentum 5 - 1 + 3 - 1 + 3 = 9 e dívida de 4 no próximo turno",
	)

	# Ritual alone: the level stays put and the 3 Momentum come back (net +2)
	var ritual := _combo_game(3, 1, 7, 0)
	var ritual_game: GameState = ritual["game"]
	_cast_and_resolve(ritual_game, ritual["me"], "ritual_do_degelo")
	check(
		int(ritual_game.players[ritual["me"]]["snowball"]) == 3 and int(ritual_game.players[ritual["me"]]["momentum"]) == 9,
		"Ritual do Degelo: o nível continua 3 e o Momentum é 7 - 1 + 3 = 9",
	)
	check(
		int(ritual_game.players[ritual["me"]]["next_momentum"]) == -2,
		"Ritual do Degelo: deixa uma dívida de 2 Momentum para o próximo turno",
	)
	# the debt is charged when the next turn starts and never takes Momentum below 0
	var debt_player: int = ritual["me"]
	_fill_reservoir(ritual_game, debt_player, 5)
	_start_turn_without_reservoir_card(ritual_game, debt_player)
	check(
		int(ritual_game.players[debt_player]["max_momentum"]) == 5 and int(ritual_game.players[debt_player]["momentum"]) == 3
		and int(ritual_game.players[debt_player]["next_momentum"]) == 0,
		"Ritual do Degelo: a dívida tira 2 só do Momentum daquele turno, sem mexer no máximo",
	)
	_start_turn_without_reservoir_card(ritual_game, debt_player)
	check(
		int(ritual_game.players[debt_player]["max_momentum"]) == 5 and int(ritual_game.players[debt_player]["momentum"]) == 5,
		"Ritual do Degelo: no turno seguinte o Momentum volta ao máximo, sem dívida",
	)
	_fill_reservoir(ritual_game, debt_player, 1)
	ritual_game.players[debt_player]["next_momentum"] = -2
	_start_turn_without_reservoir_card(ritual_game, debt_player)
	check(int(ritual_game.players[debt_player]["momentum"]) == 0, "Ritual do Degelo: a dívida nunca deixa o Momentum negativo")

	# the crossing into Grande is heard once: a Wanessa that arrives later is not transformed by a level that was already Grande
	var crossing := _combo_game(5, 1, 10, 0)
	var crossing_game: GameState = crossing["game"]
	_cast_and_resolve(crossing_game, crossing["me"], "ladeira_abaixo_e_sem_freio")
	check(crossing["princess"].card_id == "wanessa_tempesfrost", "Ladeira: nível 5 sobe para 8 e cruza para Grande")
	var late_princess := _put(crossing_game, crossing["me"], "princesa_wanessa")
	crossing_game.set_snowball_level(crossing["me"], 20)
	check(late_princess.card_id == "princesa_wanessa", "snowball_grande só dispara na passagem: já Grande, subir mais não transforma")

	# Tempesfrost: Ao Atacar lança a Bola de Neve no Líder (sem quicar, sem fazer o nível crescer)
	var attack := _combo_game(8, 1, 0, 0)
	var attack_game: GameState = attack["game"]
	var tempesfrost := _put(attack_game, attack["me"], "wanessa_tempesfrost")
	_hit(attack_game, tempesfrost, GameState.LEADER_UID[attack["foe"]])
	_pass_windows(attack_game) # the Bola waits on the stack; combat damage lands once it resolves
	var attack_damage: int = 60 - int(attack_game.players[attack["foe"]]["leader_hp"])
	check(
		attack_damage >= 10 and attack_damage == 8 + attack_game.atk_of(tempesfrost),
		"Tempesfrost: o ataque dá a Bola de Neve (8) + ATK no Líder (%d)" % attack_damage,
	)
	check(int(attack_game.players[attack["me"]]["snowball"]) == 8, "Tempesfrost: a Bola lançada no Líder não faz o nível crescer")
	check(attack["enemies"][0].damage == 0, "Tempesfrost: a Bola no Líder não bate na unidade inimiga")

	# Tempesfrost: the Bola goes on the stack (reactable) before combat damage; countering it keeps the combat damage
	var stacked := _combo_game(8, 1, 0, 0)
	var stacked_game: GameState = stacked["game"]
	var stacked_tempesfrost := _put(stacked_game, stacked["me"], "wanessa_tempesfrost")
	stacked_game.auto_pass = [false, false] # nobody passes by themselves: the Bola stays on the stack
	var stacked_graveyard_before: int = stacked_game.players[stacked["me"]]["graveyard"].size()
	_hit(stacked_game, stacked_tempesfrost, GameState.LEADER_UID[stacked["foe"]])
	check(
		stacked_game.stack.size() == 1 and stacked_game.stack[0]["card_id"] == "grande_bola_de_neve"
		and stacked_game.stack[0].get("virtual", false),
		"Tempesfrost: a Grande Bola de Neve (nível 8) vai para a pilha (reagível)",
	)
	check(int(stacked_game.players[stacked["foe"]]["leader_hp"]) == 60, "Tempesfrost: nada de dano enquanto a Bola espera na pilha")
	stacked_game._counter(stacked["foe"], stacked_game.stack[0]["sid"])
	_pass_windows(stacked_game)
	var stacked_damage: int = 60 - int(stacked_game.players[stacked["foe"]]["leader_hp"])
	check(
		stacked_damage == stacked_game.atk_of(stacked_tempesfrost),
		"Tempesfrost: Bola anulada, sobra só o dano de combate (%d)" % stacked_damage,
	)
	check(
		stacked_game.players[stacked["me"]]["graveyard"].size() == stacked_graveyard_before,
		"Tempesfrost: a Bola virtual não vai ao cemitério",
	)

	# Tempesfrost challenging a tapped enemy unit: the Bola is cast on THAT unit and bounces (the level grows)
	var duel := _combo_game(8, 2, 0, 0)
	var duel_game: GameState = duel["game"]
	var duel_tempesfrost := _put(duel_game, duel["me"], "wanessa_tempesfrost")
	var duel_target: Card = duel["enemies"][0]
	duel_target.exhausted = true
	var duel_leader_before: int = int(duel_game.players[duel["foe"]]["leader_hp"])
	_hit(duel_game, duel_tempesfrost, duel_target.uid)
	_pass_windows(duel_game)
	var duel_total_damage: int = duel["enemies"][0].damage + duel["enemies"][1].damage
	check(duel_target.damage >= 8, "Tempesfrost: desafiar uma unidade lança a Bola de Neve nela (dano %d)" % duel_target.damage)
	check(
		duel["enemies"][1].damage == 9 or duel_total_damage >= 17,
		"Tempesfrost: a Bola lançada numa unidade quica para a vizinha (total %d)" % duel_total_damage,
	)
	check(
		int(duel_game.players[duel["me"]]["snowball"]) >= 9,
		"Tempesfrost: a Bola numa unidade faz o nível crescer (%d)" % int(duel_game.players[duel["me"]]["snowball"]),
	)
	check(
		int(duel_game.players[duel["foe"]]["leader_hp"]) == duel_leader_before,
		"Tempesfrost: desafiar uma unidade não bate no Líder (a unidade tem 20 de Vida, sem sobra)",
	)

	# Fifi Congela-Passos: Ao Entrar freezes AND exhausts the same enemy unit, which Tempesfrost can then challenge
	var fifi := _combo_game(8, 2, 10, 0)
	var fifi_game: GameState = fifi["game"]
	var fifi_victim: Card = fifi["enemies"][0]
	var fifi_bystander: Card = fifi["enemies"][1]
	_cast_and_resolve(fifi_game, fifi["me"], "fifi_congela_passos")
	fifi_game.choose_enter_target(fifi["me"], fifi_victim.uid) # her Ao Entrar target is chosen after she enters
	fifi_game.flush_events()
	check(fifi_victim.exhausted and fifi_victim.frozen > 0, "Fifi: Ao Entrar congela e exaure a unidade escolhida")
	check(not fifi_bystander.exhausted and fifi_bystander.frozen == 0, "Fifi: a outra unidade inimiga não é afetada")
	var fifi_tempesfrost := _put(fifi_game, fifi["me"], "wanessa_tempesfrost")
	fifi_tempesfrost.sick = false
	_hit(fifi_game, fifi_tempesfrost, fifi_victim.uid)
	_pass_windows(fifi_game)
	check(
		fifi_victim.damage >= 8,
		"Fifi + Tempesfrost: a unidade exausta pode ser desafiada e leva a Bola (dano %d)" % fifi_victim.damage,
	)

	# Espectro do Gelo Aprisionante: like Fifi, Ao Entrar freezes AND exhausts the chosen enemy unit (cost 4 now)
	check(
		int(CardDB.card("espectro_do_gelo_aprisionante")["cost"]) == 5
		and int(CardDB.card("espectro_do_gelo_aprisionante")["atk"]) == 2
		and int(CardDB.card("espectro_do_gelo_aprisionante")["hp"]) == 4,
		"Espectro: custo 5, 2/4",
	)
	var espectro := _combo_game(8, 2, 10, 0)
	var espectro_game: GameState = espectro["game"]
	var espectro_victim: Card = espectro["enemies"][0]
	_cast_and_resolve(espectro_game, espectro["me"], "espectro_do_gelo_aprisionante")
	espectro_game.choose_enter_target(espectro["me"], espectro_victim.uid)
	espectro_game.flush_events()
	check(espectro_victim.exhausted and espectro_victim.frozen > 0, "Espectro: Ao Entrar congela e exaure a unidade escolhida")
	check(
		not espectro["enemies"][1].exhausted and espectro["enemies"][1].frozen == 0,
		"Espectro: a outra unidade inimiga não é afetada",
	)

	# Princesa Wanessa: Ao Entrar also freezes AND exhausts the chosen enemy unit
	var wanessa := _combo_game(8, 2, 10, 0)
	var wanessa_game: GameState = wanessa["game"]
	var wanessa_victim: Card = wanessa["enemies"][0]
	_cast_and_resolve(wanessa_game, wanessa["me"], "princesa_wanessa")
	wanessa_game.choose_enter_target(wanessa["me"], wanessa_victim.uid)
	wanessa_game.flush_events()
	check(wanessa_victim.exhausted and wanessa_victim.frozen > 0, "Princesa Wanessa: Ao Entrar congela e exaure a unidade escolhida")
	check(
		not wanessa["enemies"][1].exhausted and wanessa["enemies"][1].frozen == 0,
		"Princesa Wanessa: a outra unidade inimiga não é afetada",
	)

	# Princesa Wanessa: o congelamento por feitiço glacial é 1x por turno e só no turno do dono
	var spell_freeze := _combo_game(3, 5, 30, 0)
	var spell_freeze_game: GameState = spell_freeze["game"]
	_cast_and_resolve(spell_freeze_game, spell_freeze["me"], "devaneio_gelado")
	var frozen_after_first: int = spell_freeze["enemies"].filter(
		func(c: Card):
			return c.frozen > 0,
	).size()
	check(frozen_after_first == 1, "Princesa Wanessa: o primeiro feitiço glacial do turno congela 1 unidade (%d)" % frozen_after_first)
	_cast_and_resolve(spell_freeze_game, spell_freeze["me"], "devaneio_gelado")
	var frozen_after_second: int = spell_freeze["enemies"].filter(
		func(c: Card):
			return c.frozen > 0,
	).size()
	check(
		frozen_after_second == 1,
		"Princesa Wanessa: o segundo feitiço glacial no mesmo turno não congela de novo (%d)" % frozen_after_second,
	)
	var off_turn := _combo_game(3, 5, 30, 0)
	var off_turn_game: GameState = off_turn["game"]
	off_turn_game.active = off_turn["foe"] # pretend it is the opponent's turn
	_cast_and_resolve(off_turn_game, off_turn["me"], "devaneio_gelado")
	var frozen_off_turn: int = off_turn["enemies"].filter(
		func(c: Card):
			return c.frozen > 0,
	).size()
	check(frozen_off_turn == 0, "Princesa Wanessa: no turno do oponente o feitiço glacial não congela (%d)" % frozen_off_turn)

	# Rei Gelado: 5 random slots of the enemy field. Units in them are frozen+exhausted, empty ones are blocked,
	# so units hit + slots blocked is always 5 (whatever the draw)
	check(int(CardDB.card("rei_gelado")["atk"]) == 6 and int(CardDB.card("rei_gelado")["hp"]) == 9, "Rei Gelado: 6/9")
	_tcard("t_rei_glacial_immunity", 1, 20, [])
	CardDB.data()["cards"]["t_rei_glacial_immunity"]["element"] = "gelo"
	var immune_game := _new_game()
	_quiet(immune_game)
	var glacial_targets: Array = []
	for i in GameState.BOARD_LIMIT:
		glacial_targets.append(_put(immune_game, 1, "t_rei_glacial_immunity"))
	var rei_freeze_entries: Array = CardDB.card("rei_gelado")["effects"]
	check(
		rei_freeze_entries.all(
			func(e: Dictionary):
				return bool(e.get("ignores_immunity", false)),
		),
		"Rei Gelado: os dois congelamentos ignoram imunidade",
	)
	EffectRegistry.parse(rei_freeze_entries[0]).apply(EffectContext.new(immune_game, 0, "rei_gelado"), 0)
	var frozen_glacial_targets: Array = glacial_targets.filter(
		func(c: Card):
			return c.frozen > 0,
	)
	check(
		frozen_glacial_targets.size() == 5
		and frozen_glacial_targets.all(
			func(c: Card):
				return c.exhausted,
		),
		"Rei Gelado: congela e exaure 5 unidades de Gelo apesar da imunidade inata",
	)
	for enemy_count in [0, 3, 6, 8]:
		var rei := _combo_game(8, enemy_count, 10, 0)
		var rei_game: GameState = rei["game"]
		var rei_foe: int = rei["foe"]
		_cast_and_resolve(rei_game, rei["me"], "rei_gelado")
		var frozen_units: Array = rei["enemies"].filter(
			func(c: Card):
				return c.frozen > 0,
		)
		var blocked_slots: int = int(rei_game.players[rei_foe]["frozen_slots"])
		check(
			frozen_units.size() + blocked_slots == 5,
			"Rei Gelado (%d inimigas): unidades atingidas (%d) + espaços vazios bloqueados (%d) = 5"
			% [enemy_count, frozen_units.size(), blocked_slots],
		)
		check(
			frozen_units.all(
				func(c: Card):
					return c.exhausted,
			),
			"Rei Gelado (%d inimigas): toda unidade atingida também fica exausta" % enemy_count,
		)
		check(
			rei["enemies"].all(
				func(c: Card):
					return c.frozen > 0 or not c.exhausted,
			),
			"Rei Gelado (%d inimigas): unidade fora dos espaços sorteados não é afetada" % enemy_count,
		)
		check(
			rei["princess"].frozen == 0 and int(rei_game.players[rei["me"]]["frozen_slots"]) == 0,
			"Rei Gelado (%d inimigas): o campo de quem lançou não é afetado" % enemy_count,
		)

	# empty frozen slots take room: with 8 empty slots 5 are blocked, so only 3 units fit
	var block := _combo_game(8, 0, 10, 0)
	var block_game: GameState = block["game"]
	var block_foe: int = block["foe"]
	_cast_and_resolve(block_game, block["me"], "rei_gelado")
	check(int(block_game.players[block_foe]["frozen_slots"]) == 5, "Rei Gelado: campo inimigo vazio tem 5 espaços congelados")
	for filler in 3:
		check(block_game.has_free_slot(block_foe), "Rei Gelado: ainda cabe a unidade %d nos 3 espaços livres" % (filler + 1))
		_put(block_game, block_foe, "teste_alvo_gelo")
	check(not block_game.has_free_slot(block_foe), "Rei Gelado: com 3 unidades e 5 espaços congelados o campo inimigo está cheio")
	# they thaw at the END of the victim's own next turn, not before
	_next_turn(block_game)
	check(
		block_game.active == block_foe and int(block_game.players[block_foe]["frozen_slots"]) == 5,
		"Rei Gelado: os espaços seguem congelados durante o turno do oponente",
	)
	_next_turn(block_game)
	# the 5 thawed; the only blocked slot left is the one the Rei freezes when his owner's turn starts again
	# (at most 1: the random pick may land on a slot that already holds a unit)
	check(
		int(block_game.players[block_foe]["frozen_slots"]) <= 1 and block_game.has_free_slot(block_foe),
		"Rei Gelado: os 5 espaços descongelam no fim do turno do oponente, resta só o do Início do Turno do Rei",
	)

	# Rei Gelado never rolls on what is already frozen: 6 of 8 enemy units are Congeladas, so only the 2 others are hit
	var thin := _combo_game(8, 8, 10, 0)
	var thin_game: GameState = thin["game"]
	var already_frozen: Array = thin["enemies"].slice(0, 6)
	for frozen_unit: Card in already_frozen:
		frozen_unit.frozen = thin_game.turn + 1
	_cast_and_resolve(thin_game, thin["me"], "rei_gelado")
	var newly_hit: Array = thin["enemies"].slice(6).filter(
		func(c: Card):
			return c.frozen > 0 and c.exhausted,
	)
	check(newly_hit.size() == 2, "Rei Gelado: as 2 unidades ainda descongeladas são as atingidas (%d)" % newly_hit.size())
	check(
		already_frozen.all(
			func(c: Card):
				return not c.exhausted,
		),
		"Rei Gelado: unidade que já estava congelada não gasta um sorteio (nem é exaurida)",
	)

	# ...and neither on a slot that is already frozen: 5 blocked, then another 5 asked, only the 3 left get blocked
	var overlap := _combo_game(8, 0, 10, 0)
	var overlap_game: GameState = overlap["game"]
	var overlap_freeze := EffectRegistry.parse({ "action": "freeze_slots", "count": 5, "target": "none" })
	overlap_freeze.apply(EffectContext.new(overlap_game, overlap["me"], "on_enter"), 0)
	overlap_freeze.apply(EffectContext.new(overlap_game, overlap["me"], "on_enter"), 0)
	check(
		int(overlap_game.players[overlap["foe"]]["frozen_slots"]) == 8,
		"Rei Gelado: o segundo sorteio só alcança os 3 espaços ainda livres (8 no total)",
	)

	# at the start of its owner's turn Rei Gelado freezes ONE more slot of the enemy field
	var tick := _combo_game(8, 0, 10, 0)
	var tick_game: GameState = tick["game"]
	_put(tick_game, tick["me"], "rei_gelado")
	var after_enter: int = int(tick_game.players[tick["foe"]]["frozen_slots"]) # his Ao Entrar already froze 5 empty slots
	tick_game.end_turn(tick["me"])
	check(int(tick_game.players[tick["foe"]]["frozen_slots"]) == after_enter, "Rei Gelado: no turno do oponente ele não congela nada")
	tick_game.end_turn(tick["foe"])
	check(
		int(tick_game.players[tick["foe"]]["frozen_slots"]) == 1,
		"Rei Gelado: os 5 do Ao Entrar descongelam e, no início do próprio turno, ele congela 1 espaço novo do campo inimigo",
	)

	# a random status pick (Wanessa / Weyne) never lands on a unit that already has the status
	var picker := _new_game()
	_quiet(picker)
	var pick_units: Array = [_put(picker, 1, "geodo_vivo"), _put(picker, 1, "geodo_vivo"), _put(picker, 1, "geodo_vivo")]
	pick_units[0].frozen = picker.turn + 1
	pick_units[1].frozen = picker.turn + 1
	var random_freeze := EffectRegistry.parse({ "action": "freeze", "target": "random_enemy_unit" })
	var random_context := EffectContext.new(picker, 0, "")
	var only_free_unit_picked := true
	for roll in 30:
		only_free_unit_picked = only_free_unit_picked and random_freeze.target.resolve(random_context, random_freeze) == [
				pick_units[2].uid
			]
	check(only_free_unit_picked, "alvo aleatório de congelar: só sorteia unidade que ainda não está congelada")
	pick_units[2].frozen = picker.turn + 1
	check(
		random_freeze.target.resolve(random_context, random_freeze).is_empty(),
		"alvo aleatório de congelar: tudo congelado = sem alvo (nada é desperdiçado)",
	)
	var random_damage := EffectRegistry.parse({ "action": "damage", "target": "random_enemy_unit", "amount": 1 })
	check(
		not random_damage.target.resolve(random_context, random_damage).is_empty(),
		"alvo aleatório de dano: continua podendo acertar unidade congelada",
	)

	var distinct_damage := EffectRegistry.parse({ "action": "damage", "target": "random_enemy_units", "count": 3, "amount": 2 })
	var distinct_picks_work := true
	for roll in 30:
		var distinct_picks: Array = distinct_damage.target.resolve(random_context, distinct_damage)
		var seen: Dictionary = { }
		for picked_uid in distinct_picks:
			seen[picked_uid] = true
		distinct_picks_work = distinct_picks_work and distinct_picks.size() == 3 and seen.size() == 3
	check(distinct_picks_work, "unidades inimigas aleatórias: escolhe até 3 alvos distintos")
	var short_board := _new_game()
	_quiet(short_board)
	_put(short_board, 1, "geodo_vivo")
	_put(short_board, 1, "geodo_vivo")
	var short_context := EffectContext.new(short_board, 0, "")
	check(
		distinct_damage.target.resolve(short_context, distinct_damage).size() == 2,
		"unidades inimigas aleatórias: nunca escolhe mais alvos do que há no campo",
	)
	var empty_board := _new_game()
	_quiet(empty_board)
	check(
		distinct_damage.target.resolve(EffectContext.new(empty_board, 0, ""), distinct_damage).is_empty(),
		"unidades inimigas aleatórias: sem unidades não há alvos",
	)

	# Repique Desgovernado: "hits" picks over the enemy units (each hit is 1 damage), nothing to pick on an empty board
	var spread := EffectRegistry.parse({ "action": "damage", "target": "random_enemy_unit_spread", "hits": 9, "amount": 1 })
	var spread_picks: Array = spread.target.resolve(random_context, spread)
	check(spread_picks.size() == 9, "dano dividido: sorteia uma unidade por ponto de dano (%d)" % spread_picks.size())
	var spread_only_enemy_units := true
	for picked_uid in spread_picks:
		spread_only_enemy_units = (spread_only_enemy_units
			and pick_units.any(
				func(unit: Card) -> bool:
					return unit.uid == picked_uid,
			))
	check(spread_only_enemy_units, "dano dividido: só cai em unidades inimigas")
	var spread_game := _new_game()
	_quiet(spread_game)
	spread_game.players[0]["momentum"] = 10
	_tcard("t_spread_target", 1, 10, [])
	var spread_victims: Array = [_put(spread_game, 1, "t_spread_target"), _put(spread_game, 1, "t_spread_target")]
	var health_before := 0
	for victim: Card in spread_victims:
		health_before += spread_game.hp_left(victim)
	check(
		int(CardDB.card("repique_desgovernado")["effects"][0]["hits"]) == 8,
		"Repique Desgovernado: o JSON da carta distribui 8 de dano (X = 8)",
	)
	_cast_and_resolve(spread_game, 0, "repique_desgovernado")
	var health_after := 0
	for victim: Card in spread_victims:
		health_after += spread_game.hp_left(victim)
	check(
		health_before - health_after == 8,
		"Repique Desgovernado: tira exatamente os pontos de dano da carta de Vida somados das unidades inimigas (sem sobra de Vida alta)",
	)
	# Total Vida below the 9 hits: every hit must find a unit that still has Vida (no hit wasted on an overkilled one),
	# and the Ao Morrer of the first casualties waits for the end of the spell, so its token is never hit.
	_tcard("t_spread_low", 1, 3, [])
	_tcard("t_spread_dies", 1, 1, [{ "trigger": "on_death", "action": "summon", "target": "none", "card": "mudinha_do_dossel" }]) # Semente Teimosa now summons on entering, so a fixture owns the Ao Morrer token
	var spread_always_clears := true
	var spread_token_untouched := true
	for roll_seed in 25:
		var spread_wipe := _new_game()
		_quiet(spread_wipe)
		spread_wipe.rng.seed = roll_seed + 1
		spread_wipe.players[0]["momentum"] = 10
		var wipe_victims: Array = [
			_put(spread_wipe, 1, "t_spread_dies"),
			_put(spread_wipe, 1, "t_spread_low"),
			_put(spread_wipe, 1, "t_spread_low"),
		]
		_cast_and_resolve(spread_wipe, 0, "repique_desgovernado")
		var survivors: Array = spread_wipe.players[1]["board"].filter(
			func(unit: Card) -> bool:
				return wipe_victims.has(unit),
		)
		spread_always_clears = spread_always_clears and survivors.is_empty()
		var seedlings: Array = spread_wipe.players[1]["board"].filter(
			func(unit: Card) -> bool:
				return unit.card_id == "mudinha_do_dossel",
		)
		spread_token_untouched = spread_token_untouched and seedlings.size() == 1 and seedlings[0].damage == 0
	check(
		spread_always_clears,
		"Repique Desgovernado: com Vida total abaixo de 9, nenhuma unidade sobrevive (nenhum ponto some em excesso)",
	)
	check(spread_token_untouched, "Repique Desgovernado: a ficha do Ao Morrer só nasce depois do feitiço e não leva dano")
	var empty_spread_game := _new_game()
	_quiet(empty_spread_game)
	empty_spread_game.players[0]["momentum"] = 10
	_cast_and_resolve(empty_spread_game, 0, "repique_desgovernado")
	check(
		empty_spread_game.players[1]["leader_hp"] == empty_spread_game.players[1]["leader_max"],
		"Repique Desgovernado: sem unidades inimigas não atinge o Líder",
	)

	# Chamado da Nevasca looks at the top 5 cards and finds a Glacial spell that costs 4 or less there, and nothing else
	var search := _combo_game(3, 0, 10, 0)
	var search_game: GameState = search["game"]
	var searcher: int = search["me"]
	search_game.players[searcher]["deck"].clear()
	var wanted: Array = []
	# the top of the deck is the END of the list: Bola de Neve and Ritual do Degelo qualify but are too deep (not in the top 5);
	# Zero Absoluto costs 5, Nythera is a unit and Carga Acumulada is not Glacial
	for card_id in [
		"bola_de_neve",
		"ritual_do_degelo",
		"ladeira_abaixo_e_sem_freio",
		"estilhaco_gelido",
		"zero_absoluto",
		"nythera",
		"carga_acumulada",
	]:
		var deck_card := Card.new(search_game._uid(), card_id, searcher, "deck")
		search_game.players[searcher]["deck"].append(deck_card)
		if card_id in ["ladeira_abaixo_e_sem_freio", "estilhaco_gelido"]:
			wanted.append(deck_card.uid)
	var chamado_uid := _give(search_game, searcher, "chamado_da_nevasca")
	search_game.play_card(searcher, chamado_uid)
	for guard in 8:
		if search_game.stack.is_empty() or search_game.phase == "search":
			break
		search_game.pass_priority(search_game.priority)
	check(search_game.phase == "search", "Chamado da Nevasca: oferece uma busca (fase %s)" % search_game.phase)
	var offered: Array = search_game.pending_search["cards"].map(
		func(option: Dictionary):
			return int(option["uid"]),
	)
	offered.sort()
	wanted.sort()
	check(
		offered == wanted,
		"Chamado da Nevasca: oferece só feitiços Glaciais de custo 4 ou menos entre as 5 do topo (%s)" % [offered],
	)
	# the overlay must show every card looked at (topmost first), with the eligible ones a subset of them
	var looked_cards: Array = search_game.pending_search["looked_cards"]
	var looked_card_uids: Array = looked_cards.map(
		func(option: Dictionary):
			return int(option["uid"]),
	)
	check(looked_cards.size() == 5, "Chamado da Nevasca: mostra as 5 cartas olhadas, não só as elegíveis (%d)" % looked_cards.size())
	check(
		offered.all(
			func(uid):
				return looked_card_uids.has(uid),
		),
		"Chamado da Nevasca: as elegíveis são um subconjunto das olhadas",
	)
	check(
		search_game.players[searcher]["deck"][search_game.players[searcher]["deck"].size() - 1].uid == looked_card_uids[0],
		"Chamado da Nevasca: a primeira olhada é a carta do topo do deck",
	)
	var opponent_view: Dictionary = StateView.snapshot(search_game, 1 - searcher)["pending_search"]
	check(opponent_view["looked_cards"].is_empty(), "Chamado da Nevasca: o oponente não vê as cartas olhadas")
	# taking one sends the other four looked-at cards to the bottom (no shuffle); the 2 deeper cards stay on top of them
	var taken_uid: int = int(search_game.pending_search["cards"][0]["uid"])
	var looked_uids: Array = search_game.pending_search["to_bottom"].duplicate()
	search_game.choose_search(searcher, taken_uid)
	var deck_after: Array = search_game.players[searcher]["deck"]
	check(deck_after.size() == 6, "Chamado da Nevasca: a carta escolhida sai do deck")
	var bottom_uids: Array = deck_after.slice(0, 4).map(
		func(card: Card):
			return card.uid,
	)
	looked_uids.erase(taken_uid)
	bottom_uids.sort()
	looked_uids.sort()
	check(bottom_uids == looked_uids, "Chamado da Nevasca: as outras cartas olhadas vão para o fundo do deck")

	# a top-N look is mandatory when something is eligible: declining (uid 0) is refused and the choice stays open
	var mandatory := _combo_game(3, 0, 10, 0)
	var mandatory_game: GameState = mandatory["game"]
	var mandatory_player: int = mandatory["me"]
	mandatory_game.players[mandatory_player]["deck"].clear()
	for card_id in [
		"bola_de_neve",
		"ritual_do_degelo",
		"ladeira_abaixo_e_sem_freio",
		"estilhaco_gelido",
		"zero_absoluto",
		"nythera",
		"carga_acumulada",
	]:
		mandatory_game.players[mandatory_player]["deck"].append(Card.new(mandatory_game._uid(), card_id, mandatory_player, "deck"))
	mandatory_game.play_card(mandatory_player, _give(mandatory_game, mandatory_player, "chamado_da_nevasca"))
	for guard in 8:
		if mandatory_game.stack.is_empty() or mandatory_game.phase == "search":
			break
		mandatory_game.pass_priority(mandatory_game.priority)
	var refused_events: Array = mandatory_game.choose_search(mandatory_player, 0)
	check(
		refused_events.is_empty() and mandatory_game.phase == "search",
		"Chamado da Nevasca: com carta elegível, recusar é negado e a escolha continua aberta",
	)

	# a whiff: nothing eligible among the top 5, but the player still sees them and the only way out is to shuffle the deck
	var all_shuffled_the_same := true
	var whiff_keeps_all_cards := true
	var whiff_shows_cards := true
	for seed_number in 12:
		var whiff := _combo_game(3, 0, 10, 0)
		var whiff_game: GameState = whiff["game"]
		var whiff_player: int = whiff["me"]
		whiff_game.rng.seed = seed_number + 1
		whiff_game.players[whiff_player]["deck"].clear()
		var whiff_uids: Array = []
		for card_index in 7:
			var whiff_card := Card.new(whiff_game._uid(), "geodo_vivo", whiff_player, "deck")
			whiff_game.players[whiff_player]["deck"].append(whiff_card)
			whiff_uids.append(whiff_card.uid)
		whiff_game.play_card(whiff_player, _give(whiff_game, whiff_player, "chamado_da_nevasca"))
		for guard in 8:
			if whiff_game.stack.is_empty() or whiff_game.phase == "search":
				break
			whiff_game.pass_priority(whiff_game.priority)
		whiff_shows_cards = (
			whiff_shows_cards and whiff_game.phase == "search" and whiff_game.pending_search["cards"].is_empty()
			and whiff_game.pending_search["looked_cards"].size() == 5
		)
		var whiff_opponent_view: Dictionary = StateView.snapshot(whiff_game, 1 - whiff_player)["pending_search"]
		whiff_shows_cards = whiff_shows_cards and whiff_opponent_view["looked_cards"].is_empty()
		var whiff_events: Array = whiff_game.choose_search(whiff_player, 0)
		var whiff_deck_uids: Array = whiff_game.players[whiff_player]["deck"].map(
			func(card: Card):
				return card.uid,
		)
		var whiff_sorted := whiff_deck_uids.duplicate()
		whiff_sorted.sort()
		whiff_keeps_all_cards = (
			whiff_keeps_all_cards and whiff_sorted == whiff_uids and whiff_game.phase != "search"
			and _has_event(whiff_events, "search_shuffle") and not _has_event(whiff_events, "search_decline")
			and not _has_event(whiff_events, "look_bottom")
		)
		all_shuffled_the_same = all_shuffled_the_same and whiff_deck_uids == whiff_uids
	check(
		whiff_shows_cards,
		"Chamado da Nevasca: sem carta elegível, mostra as 5 olhadas (escondidas do oponente) e não oferece nenhuma",
	)
	check(whiff_keeps_all_cards, "Chamado da Nevasca: sair do whiff embaralha o deck, sem perder cartas e sem search_decline")
	check(not all_shuffled_the_same, "Chamado da Nevasca: sair do whiff realmente embaralha o deck")

	# the consolation draw of a whiff still happens after the shuffle
	var consolation := _combo_game(3, 0, 10, 0)
	var consolation_game: GameState = consolation["game"]
	var consolation_player: int = consolation["me"]
	consolation_game.players[consolation_player]["deck"].clear()
	for card_index in 7:
		consolation_game.players[consolation_player]["deck"].append(
			Card.new(consolation_game._uid(), "geodo_vivo", consolation_player, "deck")
		)
	consolation_game.play_card(consolation_player, _give(consolation_game, consolation_player, "chamado_da_nevasca"))
	for guard in 8:
		if consolation_game.stack.is_empty() or consolation_game.phase == "search":
			break
		consolation_game.pass_priority(consolation_game.priority)
	consolation_game.pending_search["fallback_draw"] = 2
	var hand_before_consolation: int = consolation_game.players[consolation_player]["hand"].size()
	consolation_game.choose_search(consolation_player, 0)
	check(
		consolation_game.players[consolation_player]["hand"].size() == hand_before_consolation + 2,
		"whiff de busca no topo: fallback_draw compra depois de embaralhar",
	)


func _test_deslizamento() -> void:
	var g := _new_game()
	_quiet(g)
	var left := _put(g, 1, "geodo_vivo")
	var center := _put(g, 1, "geodo_vivo")
	var right := _put(g, 1, "geodo_vivo")
	var far := _put(g, 1, "geodo_vivo")
	var effect := EffectRegistry.parse({ "action": "damage", "target": "enemy_unit", "amount": 3, "adjacent_amount": 2 })
	var context := EffectContext.new(g, 0, "")
	effect.apply(context, center.uid)
	check(
		center.damage == 3 and left.damage == 2 and right.damage == 2 and far.damage == 0,
		"deslizamento: 3 no alvo, 2 nas adjacentes (%d/%d/%d/%d)" % [left.damage, center.damage, right.damage, far.damage],
	)


func _test_yresa_fusion() -> void:
	var g := _new_game()
	_quiet(g)
	var yresa := _put(g, 0, "yresa_petronika")
	g.players[0]["momentum"] = 8
	g.transform(0, yresa.uid)
	check(_count(g, 0, "yresa_sentinel") == 2, "yrêsa primordial: Ao Entrar invoca 2 Stonewards")
	var guard := g.players[0]["board"][1] as Card
	check(g.armor_of(yresa) >= 1, "stoneward: adjacente ganha Armadura 1")
	g.players[0]["momentum"] = 5
	check(g.can_activate(0, yresa.uid), "yrêsa: pode fundir com 2 Stonewards")
	g.activate(0, yresa.uid)
	g.pass_priority(0)
	g.pass_priority(1)
	g.flush_events()
	check(_count(g, 0, "yresa_sentinel") == 0 and _count(g, 0, "yresa_colossus") == 1, "fusão: 2 Stonewards viram 1 Colossus")
	var colossus: Card = g.players[0]["board"].filter(
		func(c: Card):
			return c.card_id == "yresa_colossus",
	)[0]
	check(
		colossus.atk == 2 and colossus.hp == 4 and colossus.armor == 2,
		"colossus: +1/+2 e Armadura 1 por Stoneward (%d/%d A%d)" % [colossus.atk, colossus.hp, colossus.armor],
	)
	check(yresa.exhausted and not g.can_activate(0, yresa.uid), "fusão exaure e precisa de 2+ Stonewards")
	check(g.players[0]["graveyard"].is_empty() and guard != null, "fichas fundidas não vão pro cemitério")

# ---- Glacial: Bola de Neve, Amuleto, Câmara de Êxtase, descarte da mão ----


func _glacial_game() -> GameState:
	var g := GameState.new("glacial", "fogo", 42)
	g.mulligan(0, [])
	g.mulligan(1, [])
	_calm_start(g)
	g.self_response_enabled = false
	_quiet(g)
	return g


## Casts a spell from the hand and lets the whole stack resolve.
func _cast_and_resolve(g: GameState, p: int, card_id: String, target := 0) -> void:
	var uid := _give(g, p, card_id)
	g.play_card(p, uid, target)
	_resolve_stack(g)


## Lets everything on the stack resolve (the Ao Entrar of a played unit waits there for a response).
## A Provocação asking "enter tapped?" is answered "no".
func _resolve_stack(g: GameState) -> void:
	for guard in 12:
		if g.phase == "enter_tapped":
			g.choose_enter_tapped(g.decider(), false)
		elif g.stack.is_empty():
			if g.entering_queue.is_empty() or g.phase == "enter_target":
				break
			g.stack_system().settle() # a unit placed by an effect outside a play still owes its Ao Entrar
		else:
			g.pass_priority(g.priority)
	g.flush_events()


func _test_glacial() -> void:
	_tcard("teste_alvo_gelo", 0, 20, [])
	var g := _glacial_game()
	var a := g.active
	var o := g.opponent(a)
	g.players[a]["momentum"] = 30
	var first := _put(g, o, "teste_alvo_gelo")
	var middle := _put(g, o, "teste_alvo_gelo")
	var last := _put(g, o, "teste_alvo_gelo")

	# Bola de Neve from the edge always reaches the first neighbor; later bounces may stop early
	check(
		g.players[a]["snowball"] == GameState.SNOWBALL_BASE_LEVEL and GameState.SNOWBALL_BASE_LEVEL == 2,
		"o nível da Bola de Neve começa em 2",
	)
	_cast_and_resolve(g, a, "bola_de_neve", first.uid)
	var level_after_first_cast: int = int(g.players[a]["snowball"])
	check(
		first.hp_left() == 18 and middle.hp_left() == 17
		and (last.damage == 0 or last.damage == 4)
		and level_after_first_cast == (3 if last.damage == 0 else 4),
		"bola base: o primeiro quique é certo e o seguinte pode parar (%d/%d/%d; nível %d)"
		% [first.hp_left(), middle.hp_left(), last.hp_left(), level_after_first_cast],
	)
	var level_before_second_cast := int(g.players[a]["snowball"])
	var last_damage_before_second_cast: int = last.damage
	_cast_and_resolve(g, a, "bola_de_neve", first.uid)
	var expected_level_after_second_cast := level_before_second_cast + 1
	if last.damage > last_damage_before_second_cast:
		expected_level_after_second_cast += 1
	check(
		first.damage == 2 + level_before_second_cast
		and middle.damage == 4 + level_before_second_cast
		and int(g.players[a]["snowball"]) == expected_level_after_second_cast,
		"segunda bola começa no nível anterior e também pode parar após o primeiro quique",
	)

	# the card text shows the owner's current level where it says {nivel}
	var bola_text := String(CardDB.card("bola_de_neve")["text"])
	check(bola_text.contains("{nivel}"), "texto da bola de neve tem o marcador {nivel}")
	var shown_level: int = int(g.players[a]["snowball"])
	var shown_text := CardView.fill_live_numbers(bola_text, shown_level)
	check(
		not shown_text.contains("{nivel}") and shown_text.contains("Causa %d de dano" % shown_level),
		"texto da bola de neve mostra o nível atual (%d)" % shown_level,
	)
	check(
		CardView.fill_live_numbers(bola_text, GameState.SNOWBALL_BASE_LEVEL).contains("Causa 2 de dano"),
		"sem dono, o texto mostra o nível inicial (2)",
	)

	# one fair continuation roll after the guaranteed first bounce
	var chance_game := _glacial_game()
	var chance_owner: int = chance_game.active
	var chance_foe: int = chance_game.opponent(chance_owner)
	var chance_targets: Array = []
	for _i in 4:
		chance_targets.append(_put(chance_game, chance_foe, "teste_alvo_gelo"))
	var base_snowball := SnowballEffect.new()
	var continued_bounces := 0
	for seed in 100:
		chance_game.rng.seed = seed
		var path: Array = base_snowball._bounce_path(chance_game, chance_targets[0])
		if path.size() >= 2:
			continued_bounces += 1
	check(
		continued_bounces >= 40 and continued_bounces <= 60,
		"bola base: 50%% de chance de continuar após o primeiro quique (%d/100)" % continued_bounces,
	)

	# Grande keeps the old guaranteed path through every unit in the chosen direction
	var grande_game := _glacial_game()
	var grande_owner: int = grande_game.active
	var grande_foe: int = grande_game.opponent(grande_owner)
	grande_game.players[grande_owner]["momentum"] = 30
	var grande_targets: Array = []
	for _i in 3:
		grande_targets.append(_put(grande_game, grande_foe, "teste_alvo_gelo"))
	_cast_and_resolve(grande_game, grande_owner, "grande_bola_de_neve", grande_targets[0].uid)
	check(
		grande_targets[0].damage == 2 and grande_targets[1].damage == 3 and grande_targets[2].damage == 4,
		"Grande Bola de Neve continua quicando em todas as unidades da direção (%d/%d/%d)"
		% [grande_targets[0].damage, grande_targets[1].damage, grande_targets[2].damage],
	)

	# a Bola aimed at a Leader is a plain hit and the level doesn't grow
	var unit_cast_graveyard_before: int = g.players[a]["graveyard"].size()
	var leader_before: int = g.players[o]["leader_hp"]
	var plain_hit := EffectRegistry.parse({ "trigger": "on_attack", "action": "snowball", "target": "random_enemy" })
	var unit_cast_context := EffectContext.new(g, a, "on_attack")
	unit_cast_context.self_uid = first.uid
	plain_hit.apply(unit_cast_context, GameState.LEADER_UID[o])
	# cast by a unit: nothing hits yet, the Bola de Neve card waits on the stack (reactable, counterable)
	check(
		g.stack.size() == 1 and g.stack[0]["kind"] == "card" and g.stack[0]["card_id"] == "bola_de_neve" and g.stack[0]["virtual"],
		"bola de unidade: entra na pilha como a carta Bola de Neve",
	)
	check(g.players[o]["leader_hp"] == leader_before, "bola de unidade: não bate antes de resolver")
	for guard in 8:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	check(
		g.players[o]["leader_hp"] == leader_before - 6 and g.players[a]["snowball"] == 6,
		"bola no Líder: um golpe só, sem aumentar o nível",
	)
	check(g.players[a]["graveyard"].size() == unit_cast_graveyard_before, "bola de unidade: não deixa carta no cemitério")

	# the level is temporary: at the end of the owner's own turn it goes back to 2, and the Grande cards go back to normal
	g.players[a]["snowball"] = 9
	var grande_in_hand := Card.new(g._uid(), "grande_bola_de_neve", a, "hand")
	var grande_in_deck := Card.new(g._uid(), "grande_bola_de_neve", a, "deck")
	g.players[a]["hand"].append(grande_in_hand)
	g.players[a]["deck"].append(grande_in_deck)
	g.players[o]["snowball"] = 6
	g.end_turn(a)
	check(g.players[a]["snowball"] == 2 and not g.snowball_is_grande(a), "fim do turno: o nível da Bola de Neve volta a 2")
	check(
		grande_in_hand.card_id == "bola_de_neve" and grande_in_deck.card_id == "bola_de_neve",
		"fim do turno: Grande Bola de Neve (mão e deck) volta a ser Bola de Neve",
	)
	check(g.players[o]["snowball"] == 6, "fim do turno de um jogador não mexe no nível do outro")
	g.end_turn(o)
	check(g.players[o]["snowball"] == 2, "o nível do outro jogador volta a 2 no fim do turno DELE")

	# Grande Bola de Neve is its own card: own cost, and every hit has Sobrepujança
	check(g.cost_of(a, CardDB.card("bola_de_neve")) == 3, "Bola de Neve comum custa 3")
	check(g.cost_of(a, CardDB.card("grande_bola_de_neve")) == 3, "Grande Bola de Neve continua custando 3")
	# experimento: a Bola de Neve não é mais Única; é lendária, então vai até 3 cópias no deck
	check(DeckDB.copy_limit("bola_de_neve") == 3, "Bola de Neve (experimento) vai até 3 cópias")
	var bola_deck: Dictionary = DeckDB.get_deck("glacial")["cards"].duplicate()
	var bola_leader: String = DeckDB.get_deck("glacial")["leader"]
	bola_deck["bola_de_neve"] = 3
	check(
		DeckDB.validate_cards(bola_leader, bola_deck).filter(
			func(error):
				return "bola_de_neve: mais de" in error,
		).is_empty(),
		"3 Bolas de Neve são legais",
	)
	bola_deck["bola_de_neve"] = 4
	check(
		not DeckDB
		.validate_cards(bola_leader, bola_deck)
		.filter(
			func(error):
				return "bola_de_neve: mais de 3 cópias" in error,
		)
		.is_empty(),
		"4 Bolas de Neve são ilegais",
	)
	check(
		CardDB.card("grande_bola_de_neve").get("transform_only", false),
		"Grande Bola de Neve só existe por evolução (não entra em deck)",
	)
	_tcard("teste_frágil_gelo", 0, 3, [])
	var fragile := _put(g, o, "teste_frágil_gelo")
	g.players[a]["snowball"] = 8
	leader_before = g.players[o]["leader_hp"]
	g.players[a]["momentum"] = 3 # Lento: the Bateria cannot pay it, so give plain Momentum
	_cast_and_resolve(g, a, "grande_bola_de_neve", fragile.uid)
	check(
		g.find_unit(fragile.uid) == null and g.players[o]["leader_hp"] <= leader_before - 5,
		"Grande Bola: o excesso de dano vai pro Líder",
	)

	# crossing level 7 evolves every Bola de Neve of the player: hand, deck and graveyard
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 30
	var hand_bola := Card.new(g._uid(), "bola_de_neve", a, "hand")
	var deck_bola := Card.new(g._uid(), "bola_de_neve", a, "deck")
	var grave_bola := Card.new(g._uid(), "bola_de_neve", a, "graveyard")
	var foe_bola := Card.new(g._uid(), "bola_de_neve", o, "hand")
	g.players[a]["hand"].append(hand_bola)
	g.players[a]["deck"].append(deck_bola)
	g.players[a]["graveyard"].append(grave_bola)
	g.players[o]["hand"].append(foe_bola)
	g.set_snowball_level(a, 6)
	check(hand_bola.card_id == "bola_de_neve" and deck_bola.card_id == "bola_de_neve", "nível 6: nenhuma Bola evolui ainda")
	g.set_snowball_level(a, 7)
	check(
		hand_bola.card_id == "grande_bola_de_neve" and deck_bola.card_id == "grande_bola_de_neve"
		and grave_bola.card_id == "grande_bola_de_neve",
		"nível 7: Bolas da mão, do baralho e do cemitério evoluem",
	)
	check(foe_bola.card_id == "bola_de_neve", "a Bola do oponente não evolui com o nível de quem joga")
	check(g.snowball_is_grande(a) and not g.snowball_is_grande(o), "snowball_is_grande depende do nível de cada jogador")

	# a plain Bola entering the hand after level 7 is converted on arrival
	var late_bola := Card.new(g._uid(), "bola_de_neve", a, "deck")
	g.players[a]["deck"].append(late_bola)
	g._move(late_bola, "hand")
	check(late_bola.card_id == "grande_bola_de_neve", "uma Bola que chega à mão com nível 7+ já vem Grande")

	# the Bola that raises the level to 8 is on the stack: it lands in the graveyard already as a Grande card
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 30
	g.players[a]["snowball"] = 6
	var crossing_target := _put(g, o, "teste_alvo_gelo")
	_put(g, o, "teste_alvo_gelo") # the second hit (7 damage) is what raises the level from 6 to 7
	var crossing_bola := Card.new(g._uid(), "bola_de_neve", a, "hand")
	g.players[a]["hand"].append(crossing_bola)
	g.play_card(a, crossing_bola.uid, crossing_target.uid)
	for guard in 8:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	g.flush_events()
	check(
		int(g.players[a]["snowball"]) >= 7 and crossing_bola.card_id == "grande_bola_de_neve" and crossing_bola.zone == "graveyard",
		"a Bola que cruza o nível 7 termina no cemitério já como Grande",
	)

	# Nythera, Ao Entrar: puts a Bola on top only when none is already in hand or deck
	for level in [6, 7]:
		g = _glacial_game()
		a = g.active
		o = g.opponent(a)
		g.players[a]["deck"] = g.players[a]["deck"].filter(
			func(card: Card):
				return card.card_id not in ["bola_de_neve", "grande_bola_de_neve"],
		)
		g.players[a]["hand"] = g.players[a]["hand"].filter(
			func(card: Card):
				return card.card_id not in ["bola_de_neve", "grande_bola_de_neve"],
		)
		g.players[a]["momentum"] = 30
		g.players[a]["snowball"] = level
		_tcard("teste_frágil_gelo", 0, 3, [])
		var nythera_target := _put(g, o, "teste_frágil_gelo")
		leader_before = g.players[o]["leader_hp"]
		_cast_and_resolve(g, a, "nythera")
		var top_card: Card = g.players[a]["deck"].back()
		var expected_top := "grande_bola_de_neve" if level == 7 else "bola_de_neve"
		check(
			top_card.card_id == expected_top and top_card.zone == "deck",
			"Nythera ao entrar (nível %d): põe %s no topo do deck" % [level, expected_top],
		)
		check(
			g.players[o]["leader_hp"] == leader_before and nythera_target.frozen == 0 and int(g.players[a]["snowball"]) == level,
			"Nythera ao entrar (nível %d): não lança a Bola (sem dano nem nível novo) e não congela mais" % level,
		)

	for existing_zone in ["hand", "deck"]:
		for existing_id in ["bola_de_neve", "grande_bola_de_neve"]:
			g = _glacial_game()
			a = g.active
			g.players[a]["deck"] = g.players[a]["deck"].filter(
				func(card: Card):
					return card.card_id not in ["bola_de_neve", "grande_bola_de_neve"],
			)
			g.players[a]["hand"] = g.players[a]["hand"].filter(
				func(card: Card):
					return card.card_id not in ["bola_de_neve", "grande_bola_de_neve"],
			)
			var existing_bola := Card.new(g._uid(), existing_id, a, existing_zone)
			g.players[a][existing_zone].append(existing_bola)
			_cast_and_resolve(g, a, "nythera")
			var owned_bolas: int = g.players[a]["hand"] \
					.filter(
				func(card: Card):
					return card.card_id in ["bola_de_neve", "grande_bola_de_neve"],
			) \
					.size()
			owned_bolas += g.players[a]["deck"] \
					.filter(
				func(card: Card):
					return card.card_id in ["bola_de_neve", "grande_bola_de_neve"],
			) \
					.size()
			check(owned_bolas == 1, "Nythera: não cria outra Bola quando já há uma na %s (%s)" % [existing_zone, existing_id])

	# Zero Absoluto: rápido, custa 4 e congela todas as unidades inimigas (e só elas)
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 30
	_tcard("teste_alvo_gelo", 3, 20, [])
	var frozen_one := _put(g, o, "teste_alvo_gelo")
	var frozen_two := _put(g, o, "teste_alvo_gelo")
	var own_unit := _put(g, a, "teste_alvo_gelo")
	check(
		g.cost_of(a, CardDB.card("zero_absoluto")) == 5 and CardDB.card("zero_absoluto")["speed"] == "lento",
		"Zero Absoluto custa 5 e é lento",
	)
	_cast_and_resolve(g, a, "zero_absoluto")
	check(
		g.is_frozen(frozen_one) and g.is_frozen(frozen_two) and not g.is_frozen(own_unit),
		"Zero Absoluto congela todas as unidades inimigas e nenhuma aliada",
	)

	# Princesa Wanessa becomes Tempesfrost when her controller casts a Grande Bola de Neve
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 30
	var target_unit := _put(g, o, "teste_alvo_gelo")
	var princess := _put(g, a, "princesa_wanessa")
	g.players[a]["snowball"] = 3
	_cast_and_resolve(g, a, "bola_de_neve", target_unit.uid)
	check(princess.card_id == "princesa_wanessa", "Wanessa não se transforma com uma Bola de Neve comum")
	g.players[a]["snowball"] = 8
	_cast_and_resolve(g, a, "grande_bola_de_neve", target_unit.uid)
	check(
		princess.card_id == "wanessa_tempesfrost" and princess.keywords.has("sobrepujanca") and not princess.keywords.has("voo"),
		"Wanessa vira Tempesfrost ao ver uma Grande Bola de Neve",
	)

	# Amuleto do Primeiro Floco: only the first glacial spell each turn is cheaper
	g = _glacial_game()
	a = g.active
	g.players[a]["momentum"] = 30
	var holder := _put(g, a, "teste_alvo_gelo")
	var amulet := Card.new(g._uid(), "amuleto_do_primeiro_floco", a)
	g.stack_system().attach(holder, amulet)
	var avalanche: Dictionary = CardDB.card("avalanche")
	check(g.cost_of(a, avalanche) == int(avalanche["cost"]) - 2, "amuleto: o primeiro feitiço glacial custa 2 a menos")
	var momentum_before: int = g.players[a]["momentum"]
	_cast_and_resolve(g, a, "avalanche")
	check(momentum_before - int(g.players[a]["momentum"]) == int(avalanche["cost"]) - 2, "amuleto: pagou 2 a menos")
	check(g.cost_of(a, avalanche) == int(avalanche["cost"]), "amuleto: o segundo feitiço do turno custa o normal")

	# two amulets add their discounts, but the amulet's own floor keeps the spell at cost 1 or more
	g = _glacial_game()
	a = g.active
	g.stack_system().attach(_put(g, a, "teste_alvo_gelo"), Card.new(g._uid(), "amuleto_do_primeiro_floco", a))
	g.stack_system().attach(_put(g, a, "teste_alvo_gelo"), Card.new(g._uid(), "amuleto_do_primeiro_floco", a))
	var expensive_spell: Dictionary = CardDB.card("zero_absoluto")
	check(g.cost_of(a, expensive_spell) == int(expensive_spell["cost"]) - 4, "dois amuletos: os descontos se somam")
	var cheap_spell: Dictionary = CardDB.card("bola_de_neve")
	check(g.cost_of(a, cheap_spell) >= 1, "dois amuletos: nunca deixam o feitiço abaixo de 1")

	# Câmara de Êxtase: cancels a lethal damage once, then negates the next 4 hits until the end of the next turn
	g = _glacial_game()
	a = g.active
	var chamber := Card.new(g._uid(), "camara_de_extase", a)
	check(int(CardDB.card("camara_de_extase")["cost"]) == 5, "câmara: custa 5")
	g._place_relic(a, chamber)
	g.players[a]["leader_hp"] = 5
	g.deal_damage(GameState.LEADER_UID[a], 9, null)
	check(g.players[a]["leader_hp"] == 5, "câmara: o dano que mataria é anulado")
	check(g.find_relic(chamber.uid) == null, "câmara: é destruída ao proteger")
	# the next 4 hits do nothing, in this same turn; the 5th one lands in full
	for hit_number in 4:
		g.deal_damage(GameState.LEADER_UID[a], 3, null)
		check(g.players[a]["leader_hp"] == 5, "câmara: o golpe %d depois de proteger é reduzido a 0" % (hit_number + 1))
	g.deal_damage(GameState.LEADER_UID[a], 3, null)
	check(g.players[a]["leader_hp"] == 2, "câmara: o 5º golpe causa o dano inteiro")
	# the protection ends with the controller's next turn, even if hits are left
	g = _glacial_game()
	a = g.active
	g._place_relic(a, Card.new(g._uid(), "camara_de_extase", a))
	g.players[a]["leader_hp"] = 5
	g.deal_damage(GameState.LEADER_UID[a], 9, null)
	g.turn += 3
	g.deal_damage(GameState.LEADER_UID[a], 3, null)
	check(g.players[a]["leader_hp"] == 2, "câmara: depois do fim do próximo turno do dono o dano volta ao normal")

	# the Chamber's event names the unit whose blow was cancelled (the screen needs it to show the hit landing)
	g = _glacial_game()
	a = g.active
	var ward_chamber := Card.new(g._uid(), "camara_de_extase", a)
	g._place_relic(a, ward_chamber)
	g.players[a]["leader_hp"] = 5
	var striker := _put(g, g.opponent(a), "teste_alvo_gelo")
	g._events.clear()
	g.deal_damage(GameState.LEADER_UID[a], 9, striker)
	var ward_event := { }
	for event: Dictionary in g._events:
		if event["type"] == "lethal_ward":
			ward_event = event
	check(
		not ward_event.is_empty() and int(ward_event["src"]) == striker.uid and int(ward_event["uid"]) == ward_chamber.uid,
		"câmara: o evento traz a unidade que bateu e a própria câmara",
	)
	check(int(ward_event.get("hits", 0)) == 4 and g.leader_negations_left(a) == 4, "câmara: começa com 4 camadas (evento e contador)")
	# each negated hit emits an event with the layers still standing, so the screen can break the outer shell
	for expected_left in [3, 2, 1, 0]:
		g._events.clear()
		g.deal_damage(GameState.LEADER_UID[a], 3, striker)
		var negated_events: Array = g._events.filter(
			func(e):
				return e["type"] == "leader_hit_negated",
		)
		check(
			negated_events.size() == 1 and int(negated_events[0]["left"]) == expected_left
			and int(negated_events[0]["src"]) == striker.uid,
			"câmara: o golpe anulado informa %d camada(s) restante(s)" % expected_left,
		)
		check(g.leader_negations_left(a) == expected_left, "câmara: contador de camadas em %d" % expected_left)
	g.turn += 3
	check(g.leader_negations_left(a) == 0, "câmara: sem camadas depois que a janela termina")

	# Morwenna Raiz-Podre: +1/+1 per ally death, at most 4 times (1/4 grows to 5/8 and stops)
	g = _obscura_game()
	a = g.active
	var morwenna := _put(g, a, "morwenna_raiz_podre")
	for ally_number in 6:
		_kill(g, _put(g, a, "teste_alvo_gelo"))
		if ally_number == 0:
			check(g.atk_of(morwenna) == 2 and g.hp_left(morwenna) == 5, "morwenna: a primeira morte de aliado dá +1/+1 (2/5)")
	check(g.atk_of(morwenna) == 5 and g.hp_left(morwenna) == 8, "morwenna: depois de 6 mortes de aliados ela para em 5/8")

	# Folheio Pé-na-Neve: draws 2, then discards 1 of the player's choice; fast, cost 4
	check(CardDB.card("folheio_pe_na_neve")["cost"] == 4 and CardDB.card("folheio_pe_na_neve")["speed"] == "rapido", "folheio: Rápido de custo 4")
	g = _glacial_game()
	a = g.active
	g.players[a]["momentum"] = 30
	var hand_before: int = g.players[a]["hand"].size()
	var graveyard_before: int = g.players[a]["graveyard"].size()
	var folheio_uid := _give(g, a, "folheio_pe_na_neve")
	g.play_card(a, folheio_uid, 0)
	for guard in 8:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	check(g.phase == "search" and g.pending_search.get("discard_hand", false), "folheio: depois de comprar, pede o descarte")
	g.choose_search(a, int(g.pending_search["cards"][0]["uid"]))
	check(g.players[a]["hand"].size() == hand_before + 1, "folheio: compra 2 e descarta 1 (mão %d -> %d)" % [hand_before, g.players[a]["hand"].size()])
	check(g.players[a]["graveyard"].size() == graveyard_before + 2, "folheio: o cemitério ganha o feitiço e a carta descartada")

	# Weyne: her spell trigger works once per turn (buff and freeze), not once per spell
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 30
	var weyne := _put(g, a, "weyne")
	var weyne_victim := _put(g, o, "teste_alvo_gelo")
	var weyne_atk_before: int = g.atk_of(weyne)
	_cast_and_resolve(g, a, "estilhaco_gelido", weyne_victim.uid)
	_cast_and_resolve(g, a, "estilhaco_gelido", weyne_victim.uid)
	check(g.atk_of(weyne) == weyne_atk_before + 1, "weyne: só ganha +1/+1 uma vez por turno, mesmo com 2 feitiços glaciais")

	# Mestra do Gelo Frígido: every glacial spell cast pings a random enemy unit that is already Congelada
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 30
	var frozen_victim := _put(g, o, "teste_alvo_gelo")
	var thawed_bystander := _put(g, o, "teste_alvo_gelo")
	_put(g, a, "mestra_do_gelo_frigido")
	# nobody is frozen yet: the spell goes off and the Mestra has nothing to ping
	_cast_and_resolve(g, a, "estilhaco_gelido", thawed_bystander.uid)
	check(
		frozen_victim.hp_left() == 20 and thawed_bystander.hp_left() == 20 - 2,
		"Mestra do Gelo Frígido: sem unidade Congelada, não causa dano extra",
	)
	frozen_victim.frozen = g.turn + 1
	_cast_and_resolve(g, a, "estilhaco_gelido", thawed_bystander.uid)
	check(
		frozen_victim.hp_left() == 20 - 1 and thawed_bystander.hp_left() == 20 - 2 - 2,
		"Mestra do Gelo Frígido: o feitiço glacial dá 1 de dano na unidade Congelada (e só nela)",
	)
	_cast_and_resolve(g, a, "estilhaco_gelido", thawed_bystander.uid)
	check(frozen_victim.hp_left() == 20 - 2, "Mestra do Gelo Frígido: age a cada feitiço glacial, não só uma vez por turno")
	check(
		CardDB.card("mestra_do_gelo_frigido")["atk"] == 2 and CardDB.card("mestra_do_gelo_frigido")["hp"] == 5
		and CardDB.card("mestra_do_gelo_frigido")["cost"] == 4,
		"Mestra do Gelo Frígido é 2/5 de custo 4",
	)

	# Estilhaço Gélido: 2 damage, 4 when the target is already Congelada
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 30
	var shard_cold := _put(g, o, "teste_alvo_gelo")
	var shard_warm := _put(g, o, "teste_alvo_gelo")
	shard_cold.frozen = g.turn + 1
	_cast_and_resolve(g, a, "estilhaco_gelido", shard_warm.uid)
	_cast_and_resolve(g, a, "estilhaco_gelido", shard_cold.uid)
	check(
		shard_warm.hp_left() == 20 - 2 and shard_cold.hp_left() == 20 - 4,
		"Estilhaço Gélido: 2 de dano, 4 se o alvo estiver Congelado (%d/%d)" % [shard_warm.hp_left(), shard_cold.hp_left()],
	)

	# Bruno (Fluxo, não agressivo): Ao Entrar sobe o nível da Bola de Neve em 1 neste turno e oferece uma Bola de Neve do deck
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	var snowball_before: int = int(g.players[a]["snowball"])
	var base_before: int = int(g.players[a]["snowball_base"])
	var bola_in_deck := Card.new(g._uid(), "bola_de_neve", a, "deck")
	g.players[a]["deck"].append(bola_in_deck)
	var bruno_uid := _give(g, a, "bruno")
	g.players[a]["momentum"] = 30
	g.play_card(a, bruno_uid)
	for guard in 8:
		if g.stack.is_empty() or g.phase == "search":
			break
		g.pass_priority(g.priority)
	check(
		int(g.players[a]["snowball"]) == snowball_before + 1 and int(g.players[a]["snowball_base"]) == base_before,
		"Bruno: Ao Entrar sobe o nível da Bola de Neve em 1 só neste turno (%d -> %d)"
		% [snowball_before, int(g.players[a]["snowball"])],
	)
	check(g.phase == "search", "Bruno: Ao Entrar oferece uma Bola de Neve do deck (fase %s)" % g.phase)
	var search_options: Array = g.pending_search["cards"]
	check(
		not search_options.is_empty()
		and search_options.all(
			func(option: Dictionary) -> bool:
				return option["card_id"] == "bola_de_neve",
		),
		"Bruno: só Bola de Neve é oferecida na busca",
	)
	var bruno_hand_size_before_search: int = g.players[a]["hand"].size()
	g.choose_search(a, int(search_options[0]["uid"]))
	g.flush_events()
	check(
		g.players[a]["hand"].size() == bruno_hand_size_before_search + 1
		and g.players[a]["hand"].any(
			func(c: Card) -> bool:
				return c.card_id == "bola_de_neve",
		),
		"Bruno: a Bola de Neve escolhida vai do deck para a mão",
	)
	var bruno := g.find_unit(bruno_uid)
	check(
		bruno != null and not CardDB.card("bruno")["keywords"].has("rompante"),
		"Bruno: sem Rompante, não é mais uma unidade agressiva",
	)
	check(
		CardDB.card("bruno")["atk"] == 2 and CardDB.card("bruno")["hp"] == 4 and CardDB.card("bruno")["cost"] == 3,
		"Bruno é 2/4 de custo 3",
	)

	# Ysvane: Ao Entrar buffs another random ally and takes a Bola de Neve back from the graveyard (banished after its next cast);
	# each glacial magic shields a random ally; death heals the Leader
	g = _glacial_game()
	a = g.active
	o = g.opponent(a)
	g.players[a]["momentum"] = 30
	var protege := _put(g, a, "teste_alvo_gelo")
	var bola_in_graveyard := Card.new(g._uid(), "bola_de_neve", a, "graveyard")
	g.players[a]["graveyard"].append(bola_in_graveyard)
	var ysvane_uid := _give(g, a, "ysvane")
	g.play_card(a, ysvane_uid)
	for guard in 8:
		if g.stack.is_empty() or g.phase == "search":
			break
		g.pass_priority(g.priority)
	check(g.phase == "search", "Ysvane: Ao Entrar oferece a Bola de Neve do cemitério (fase %s)" % g.phase)
	g.choose_search(a, bola_in_graveyard.uid)
	g.flush_events()
	var ysvane_card: Card = g.players[a]["board"].filter(
		func(c: Card):
			return c.card_id == "ysvane",
	)[0]
	check(
		g.players[a]["hand"].has(bola_in_graveyard) and not g.players[a]["graveyard"].has(bola_in_graveyard),
		"Ysvane: a Bola de Neve volta do cemitério para a mão",
	)
	check(bola_in_graveyard.banish_after_cast, "Ysvane: a Bola recuperada fica marcada para ser banida depois de lançada")
	# the buff always goes to ANOTHER ally (never Ysvane herself, who already has Escudo of her own)
	check(
		protege.shield and ysvane_card.shield and ysvane_card.hp_left() == int(CardDB.card("ysvane")["hp"]),
		"Ysvane: Ao Entrar dá +2 de Vida e Escudo a outra aliada, nunca a si mesma (vida da Ysvane %d)" % ysvane_card.hp_left(),
	)
	check(
		protege.hp_left() + ysvane_card.hp_left() == 28,
		"Ysvane: a outra aliada ganha +2 de Vida (vida somada %d)" % (protege.hp_left() + ysvane_card.hp_left()),
	)
	protege.shield = false
	ysvane_card.shield = false
	var enemy_target := _put(g, o, "teste_alvo_gelo")
	g.play_card(a, bola_in_graveyard.uid, enemy_target.uid)
	for guard in 8:
		if g.stack.is_empty():
			break
		g.pass_priority(g.priority)
	g.flush_events()
	check(
		g.players[a]["banished"].has(bola_in_graveyard) and not g.players[a]["graveyard"].has(bola_in_graveyard),
		"Ysvane: a Bola recuperada é banida depois de lançada, não vai ao cemitério",
	)
	var shielded_count: int = g.players[a]["board"].filter(
		func(c: Card):
			return c.shield,
	).size()
	check(shielded_count == 0, "Ysvane: lançar feitiço glacial não dá mais Escudo (%d)" % shielded_count)
	g.players[a]["leader_hp"] = 10
	_kill(g, ysvane_card)
	check(g.players[a]["leader_hp"] == 13, "Ysvane: Ao Morrer cura 3 do Líder (%d)" % g.players[a]["leader_hp"])


## Engine pieces of the Sagrada essence: Pacifista, Baluarte (activated death ward + Ao Morrer + put_artifact),
## opt-in overflow heal, "ao conjurar feitiço da essência" and the undraftable flag.
func _test_sagrada_engine() -> void:
	var mefi_ability: Dictionary = CardDB.leader("mefi_urdim")["ability"]
	var baluarte_data: Dictionary = CardDB.card("baluarte_santo")
	check(int(mefi_ability["cost"]) == 4, "Mefi'Urdim: Erguer o Baluarte custa 4 Momentum")
	check(
		baluarte_data.get("death_ward", false) and not baluarte_data.has("redirects_destroy") and not baluarte_data.has("activated"),
		"Baluarte: a proteção é automática, sem Ao Ativar",
	)
	# Bênção de Ferro Batido: Armadura 2 and Roubo de Vida, both only until the end of this turn
	_tcard("t_blessing_target", 2, 4, [])
	var blessing_game := _new_game()
	_quiet(blessing_game)
	blessing_game.players[0]["momentum"] = 10
	var blessed := _put(blessing_game, 0, "t_blessing_target")
	_cast_and_resolve(blessing_game, 0, "bencao_de_ferro_batido", blessed.uid)
	check(
		blessed.armor_total() == 2 and blessing_game.has_kw(blessed, "roubo_de_vida"),
		"Bênção: Armadura 2 e Roubo de Vida neste turno",
	)
	blessing_game._finish_turn()
	check(
		blessed.armor_total() == 0 and blessed.armor == 0 and not blessing_game.has_kw(blessed, "roubo_de_vida"),
		"Bênção: Armadura e Roubo de Vida somem no fim do turno",
	)
	# Pacifista: the combat blow is always 0, even with a big Ataque, but it still takes the retaliation
	_tcard("t_pacifist", 5, 6, [])
	CardDB.data()["cards"]["t_pacifist"]["keywords"] = ["pacifista", "toxico"]
	_tcard("t_pacifist_target", 2, 4, [])
	var g := _new_game()
	_quiet(g)
	var pacifist := _put(g, 0, "t_pacifist")
	var leader_before: int = g.players[1]["leader_hp"]
	_hit(g, pacifist)
	check(g.players[1]["leader_hp"] == leader_before, "Pacifista: o golpe no Líder causa 0 mesmo com Ataque 5")
	g = _new_game()
	_quiet(g)
	pacifist = _put(g, 0, "t_pacifist")
	var pacifist_target := _put(g, 1, "t_pacifist_target")
	pacifist_target.exhausted = true
	_hit(g, pacifist, pacifist_target.uid)
	check(
		g.find_unit(pacifist_target.uid) != null and pacifist_target.damage == 0,
		"Pacifista: 0 de dano na unidade, e o Tóxico não dispara",
	)
	check(pacifist.damage == 2, "Pacifista: ainda sofre o golpe de volta (%d)" % pacifist.damage)
	check(g.atk_of(pacifist) == 5, "Pacifista: o Ataque continua valendo para o resto (Intimidação, escala)")

	# Baluarte: its activated ward prevents any real unit death; its Ao Morrer heals the Leader by 3
	_tcard("t_ward_unit", 1, 5, [])
	_tcard("t_ward_immune", 1, 5, [])
	CardDB.data()["cards"]["t_ward_immune"]["keywords"] = ["indestrutivel"]
	CardDB.data()["cards"]["t_bulwark"] = {
		"name": "t_bulwark",
		"type": "artifact",
		"subtypes": ["local"],
		"rarity": "common",
		"essence": "neutra",
		"cost": 0,
		"art": "",
		"text": "",
		"flavor": "",
		"death_ward": true,
		"activated": { "cost": 2, "speed": "rapido", "effects": [{ "action": "arm_death_ward", "target": "none" }] },
		"effects": [{ "trigger": "on_death", "action": "heal_leader", "target": "own_leader", "amount": 3 }],
	}
	_tspell("t_kill_ally", "lento", [{ "trigger": "on_play", "action": "destroy", "target": "ally_unit" }])
	check(
		CardDB.is_local(CardDB.card("t_bulwark")) and CardDB.is_relic(CardDB.card("t_bulwark")),
		"Baluarte: artefato do subtipo local",
	)
	g = _new_game()
	_quiet(g)
	var player: int = g.active
	var protected_unit := _put(g, player, "t_ward_unit")
	var bulwark := Card.new(g._uid(), "t_bulwark", player)
	g._place_relic(player, bulwark)
	g.players[player]["leader_hp"] = 20
	g.players[player]["momentum"] = 2
	check(g.can_activate(player, bulwark.uid), "Baluarte: Ao Ativar custa 2 e está disponível")
	g.activate(player, bulwark.uid)
	_resolve_stack(g)
	check(bulwark.death_ward_armed and g.players[player]["momentum"] == 0, "Baluarte: a ativação arma a proteção e paga 2")
	protected_unit.damage = protected_unit.hp
	g.check_state()
	check(g.find_unit(protected_unit.uid) != null and protected_unit.hp_left() == 1, "Baluarte: a próxima morte por dano é negada")
	check(g.find_relic(bulwark.uid) == null, "Baluarte: é destruído depois de negar a morte")
	check(g.players[player]["leader_hp"] == 23, "Baluarte: Ao Morrer cura 3 do Líder (%d)" % g.players[player]["leader_hp"])
	_cast_and_resolve(g, player, "t_kill_ally", protected_unit.uid)
	check(g.find_unit(protected_unit.uid) == null, "Baluarte: depois de consumido, a unidade morre normalmente")
	# The real Baluarte Santo has no Ao Ativar: it guards on its own, with no activation or Momentum
	g = _new_game()
	_quiet(g)
	player = g.active
	protected_unit = _put(g, player, "t_ward_unit")
	bulwark = Card.new(g._uid(), "baluarte_santo", player)
	g._place_relic(player, bulwark)
	_cast_and_resolve(g, player, "t_kill_ally", protected_unit.uid)
	check(g.find_relic(bulwark.uid) == null and g.find_unit(protected_unit.uid) != null, "Baluarte: protege sozinho, sem ativação")
	# Indestrutível survives destruction without spending an armed Baluarte.
	g = _new_game()
	_quiet(g)
	player = g.active
	var immune_unit := _put(g, player, "t_ward_immune")
	bulwark = Card.new(g._uid(), "t_bulwark", player)
	g._place_relic(player, bulwark)
	g.players[player]["momentum"] = 2
	g.activate(player, bulwark.uid)
	_resolve_stack(g)
	_cast_and_resolve(g, player, "t_kill_ally", immune_unit.uid)
	check(
		g.find_relic(bulwark.uid) != null and bulwark.death_ward_armed and g.find_unit(immune_unit.uid) != null,
		"Baluarte: não gasta com unidade Indestrutível",
	)
	# Banimento também bypasses the death ward and leaves it armed for a later death.
	var banished_unit := _put(g, player, "t_ward_unit")
	g.banish_unit(banished_unit)
	check(g.find_relic(bulwark.uid) != null and bulwark.death_ward_armed, "Baluarte: banimento não consome a proteção")

	# Helena: instantaneous redirect of the next damage to herself (Leader or unit), once, this turn, never periodic damage
	_tcard("t_helena_ally", 1, 5, [])
	CardDB.data()["cards"]["t_helena"] = {
		"name": "t_helena", "type": "unit", "rarity": "champion", "essence": "montanha", "cost": 3, "atk": 2, "hp": 5,
		"keywords": [], "art": "", "text": "", "flavor": "",
		"effects": [{ "trigger": "on_survive_damage", "action": "buff", "target": "self", "armor": 1 }],
		"activated": { "cost": 1, "speed": "instantaneo", "effects": [{ "action": "redirect_next_damage", "target": "ally_or_own_leader" }] },
	}
	g = _new_game()
	_quiet(g)
	player = g.active
	var helena := _put(g, player, "t_helena")
	var helena_ally := _put(g, player, "t_helena_ally")
	g.players[player]["leader_hp"] = 20
	g.players[player]["momentum"] = 3
	g.activate(player, helena.uid, helena_ally.uid)
	_resolve_stack(g)
	g.deal_damage(helena_ally.uid, 3, null)
	g.check_state()
	check(helena_ally.damage == 0 and helena.damage == 3, "Helena: o dano da unidade aliada vai para ela (%d/%d)" % [helena_ally.damage, helena.damage])
	check(g.armor_of(helena) == 1, "Helena: ao sobreviver ganha Armadura permanente")
	g.deal_damage(helena_ally.uid, 2, null)
	check(helena_ally.damage == 2, "Helena: o redirecionamento vale só para o próximo dano")
	g.players[player]["momentum"] = 3
	g.activate(player, helena.uid, GameState.LEADER_UID[player])
	_resolve_stack(g)
	g.deal_damage(GameState.LEADER_UID[player], 2, null)
	check(g.players[player]["leader_hp"] == 20, "Helena: o dano do Líder também é redirecionado (%d)" % g.players[player]["leader_hp"])

	# Parede Falsa: until end of turn, the combat damage of the opponent's units hits that opponent's own Leader
	_tcard("t_wall_attacker", 3, 4, [])
	_tcard("t_wall_defender", 1, 6, [])
	g = _new_game()
	_quiet(g)
	var wall_attacker := _put(g, 0, "t_wall_attacker")
	var wall_defender := _put(g, 1, "t_wall_defender")
	g.players[1]["hand"] = []
	g.players[1]["ability_used"] = true
	var wall_effect := ReflectCombatDamageEffect.new()
	wall_effect.apply(EffectContext.new(g, 1, ""), 0)
	var attacker_leader_hp: int = g.players[0]["leader_hp"]
	_hit(g, wall_attacker, wall_defender.uid)
	_resolve_stack(g)
	check(wall_defender.damage == 0, "Parede Falsa: a unidade defensora não sofre o dano de combate (%d)" % wall_defender.damage)
	check(g.players[0]["leader_hp"] == attacker_leader_hp - 3, "Parede Falsa: o dano vai ao Líder do atacante (%d)" % g.players[0]["leader_hp"])
	check(wall_attacker.damage == 1, "Parede Falsa: o contra-ataque da defensora continua normal (%d)" % wall_attacker.damage)
	g.deal_damage(wall_defender.uid, 2, null)
	check(wall_defender.damage == 2, "Parede Falsa: dano de feitiço não é desviado")
	check(not g.combat_reflect_owners.is_empty(), "Parede Falsa: ativa durante o turno")
	g._finish_turn()
	check(g.combat_reflect_owners.is_empty(), "Parede Falsa: termina com o turno")

	# Marcos: Constante +1 Ataque por Armadura própria; o Líder causa metade (para cima) da maior Armadura aliada
	g = _new_game()
	_quiet(g)
	var marcos := _put(g, 0, "marcos")
	marcos.armor = 3
	g.refresh_scaling()
	check(g.atk_of(marcos) == 1 + 3, "Marcos: +1 Ataque por Armadura (%d)" % g.atk_of(marcos))
	g.players[0]["leader_id"] = "marcos"
	g.players[0]["ability_used"] = false
	g.players[0]["momentum"] = 4
	var shard_target := _put(g, 1, "t_wall_defender")
	g.use_ability(0, shard_target.uid)
	check(shard_target.damage == 2, "Marcos Líder: Armadura 3 causa 2, metade para cima (%d)" % shard_target.damage)
	check(g.armor_of(marcos) == 3, "Marcos Líder: não consome a Armadura")

	# put_artifact through a Lenta Leader ability: unique, needs a free slot, never charges for a no-op
	CardDB.data()["leaders"]["t_leader"] = {
		"name": "t_leader",
		"hp": 30,
		"art": "",
		"incarnation": "ronan",
		"essences": ["neutra"],
		"ability": {
			"name": "Erguer",
			"cost": 3,
			"speed": "lento",
			"text": "",
			"effects": [{ "action": "put_artifact", "target": "none", "card": "t_bulwark", "unique": true }],
		},
	}
	g = _new_game()
	_quiet(g)
	player = g.active
	g.players[player]["leader_id"] = "t_leader"
	g.players[player]["ability_used"] = false
	g.players[player]["momentum"] = 8
	check(g.can_use_ability(player), "Erguer o Baluarte: disponível com o campo livre")
	g.use_ability(player)
	_resolve_stack(g)
	check(
		g.players[player]["relics"].size() == 1 and g.players[player]["relics"][0].card_id == "t_bulwark",
		"Erguer o Baluarte: o artefato entra no campo",
	)
	check(int(g.players[player]["momentum"]) == 5, "Erguer o Baluarte: custo 3")
	g.players[player]["ability_used"] = false
	check(not g.can_use_ability(player), "Erguer o Baluarte: bloqueado enquanto já existe um em campo (unique)")
	g.destroy_relic(g.players[player]["relics"][0])
	g.flush_events()
	check(g.can_use_ability(player), "Erguer o Baluarte: pode erguer de novo quando não há nenhum")

	# lockout_turns: after a Baluarte falls (own turn X, opponent's X+1 or the next own turn X+2) no new one until a clean own turn
	CardDB.data()["leaders"]["t_leader"]["ability"]["effects"][0]["lockout_turns"] = 2
	g = _new_game()
	_quiet(g)
	player = g.active
	g.players[player]["leader_id"] = "t_leader"
	g.players[player]["momentum"] = 8
	var fall_turn: int = g.turn
	g._place_relic(player, Card.new(g._uid(), "t_bulwark", player))
	g.destroy_relic(g.players[player]["relics"][0])
	g.flush_events()
	check(not g.can_use_ability(player), "Erguer o Baluarte: caiu neste turno, bloqueado")
	g.turn = fall_turn + 1
	check(g.relic_fell_within(player, "t_bulwark", 2), "Erguer o Baluarte: caiu no turno X, ainda bloqueado em X+1")
	g.turn = fall_turn + 2
	check(not g.can_use_ability(player), "Erguer o Baluarte: caiu no turno X, bloqueado em X+2")
	g.turn = fall_turn + 4
	check(g.can_use_ability(player), "Erguer o Baluarte: depois de um turno seu sem queda, libera de novo")
	g.turn = fall_turn + 5 # an opponent's turn: the fall happens there
	g._place_relic(player, Card.new(g._uid(), "t_bulwark", player))
	g.destroy_relic(g.players[player]["relics"][0])
	g.flush_events()
	g.turn += 1
	check(not g.can_use_ability(player), "Erguer o Baluarte: caiu no turno do oponente, bloqueado no turno seguinte do dono")
	g.turn += 2
	check(g.can_use_ability(player), "Erguer o Baluarte: a queda no turno do oponente não bloqueia o turno seguinte limpo")
	check(
		not g.relic_fell_within(1 - player, "t_bulwark", 2),
		"Erguer o Baluarte: a trava é de quem perdeu o Baluarte, não do oponente",
	)
	# overflow heal is opt-in: without "overflow_max_hp" nothing grows, with it the surplus becomes maximum Vida
	_tspell("t_heal_plain", "lento", [{ "trigger": "on_play", "action": "heal_unit", "target": "ally_or_own_leader", "amount": 3 }])
	_tspell(
		"t_heal_overflow",
		"lento",
		[{ "trigger": "on_play", "action": "heal_unit", "target": "ally_or_own_leader", "amount": 3, "overflow_max_hp": 1 }],
	)
	g = _new_game()
	_quiet(g)
	player = g.active
	var healed_unit := _put(g, player, "t_ward_unit")
	var max_before: int = g.players[player]["leader_max"]
	g.players[player]["leader_hp"] = max_before
	_cast_and_resolve(g, player, "t_heal_plain", GameState.LEADER_UID[player])
	check(g.players[player]["leader_max"] == max_before, "cura sem overflow_max_hp: o Líder cheio não ganha Vida máxima")
	_cast_and_resolve(g, player, "t_heal_plain", healed_unit.uid)
	check(healed_unit.hp == 5, "cura sem overflow_max_hp: a unidade cheia não ganha Vida máxima")
	_cast_and_resolve(g, player, "t_heal_overflow", GameState.LEADER_UID[player])
	check(
		g.players[player]["leader_max"] == max_before + 1 and g.players[player]["leader_hp"] == max_before + 1,
		"overflow_max_hp: a cura que passa do máximo dá +1 Vida máxima ao Líder",
	)
	healed_unit.damage = 1
	_cast_and_resolve(g, player, "t_heal_overflow", healed_unit.uid)
	check(
		healed_unit.hp == 6 and healed_unit.damage == 0,
		"overflow_max_hp: a unidade curada além do que faltava ganha +1 Vida máxima",
	)
	healed_unit.damage = 3
	_cast_and_resolve(g, player, "t_heal_overflow", healed_unit.uid)
	check(healed_unit.hp == 6 and healed_unit.damage == 0, "overflow_max_hp: cura exata não passa do máximo, sem bônus")

	# "ao conjurar feitiço da essência": spell_cast carries essence_<id>, so a listener can filter on it
	_tcard(
		"t_caster_fan",
		1,
		5,
		[{ "listen": "spell_cast", "scope": "ally", "when": { "essence_fluxo": true }, "action": "buff", "target": "self", "atk": 1 }],
	)
	CardDB.data()["cards"]["t_glacial_spell"] = {
		"name": "t_glacial_spell",
		"type": "spell",
		"rarity": "common",
		"essence": "fluxo",
		"cost": 0,
		"speed": "lento",
		"art": "",
		"effects": [],
		"text": "",
		"flavor": "",
	}
	_tspell("t_neutral_spell", "lento", [])
	g = _new_game()
	_quiet(g)
	player = g.active
	var fan := _put(g, player, "t_caster_fan")
	_cast_and_resolve(g, player, "t_neutral_spell")
	check(g.atk_of(fan) == 1, "listen spell_cast: feitiço de outra essência não dispara")
	_cast_and_resolve(g, player, "t_glacial_spell")
	check(g.atk_of(fan) == 2, "listen spell_cast: feitiço da essência certa dá +1 Ataque (%d)" % g.atk_of(fan))

	# undraftable: the deck check refuses a card flagged in the JSON
	var base_deck: Dictionary = DeckDB.get_deck(DeckDB.ids()[0])
	var undraftable_cards: Dictionary = base_deck["cards"].duplicate()
	CardDB.data()["cards"]["t_undraftable"] = {
		"name": "t_undraftable",
		"type": "artifact",
		"rarity": "common",
		"essence": "neutra",
		"cost": 0,
		"art": "",
		"text": "",
		"flavor": "",
		"effects": [],
		"undraftable": true,
	}
	undraftable_cards["t_undraftable"] = 1
	var undraftable_errors := DeckDB.validate_cards(base_deck["leader"], undraftable_cards)
	check(
		undraftable_errors.any(
			func(e: String):
				return e.begins_with("t_undraftable:"),
		),
		"undraftable: o deck com a carta é recusado",
	)

	# tribe_aura: the OTHER allied units sharing a listed tribe get Ataque/Vida/Armadura while the source is in play
	_tcard(
		"t_aura_source",
		1,
		5,
		[
			{
				"trigger": "constante",
				"action": "tribe_aura",
				"tribe": ["divindade", "celestial", "anjo"],
				"atk": 1,
				"hp": 1,
				"armor": 1,
			}
		],
	)
	CardDB.data()["cards"]["t_aura_source"]["tribe"] = ["humano"]
	_tcard("t_aura_angel", 2, 4, [])
	CardDB.data()["cards"]["t_aura_angel"]["tribe"] = ["anjo"]
	_tcard("t_aura_two_tribe", 2, 4, [])
	CardDB.data()["cards"]["t_aura_two_tribe"]["tribe"] = ["divindade", "celestial"]
	_tcard("t_aura_human", 2, 4, [])
	CardDB.data()["cards"]["t_aura_human"]["tribe"] = ["humano"]
	g = _new_game()
	_quiet(g)
	var angel := _put(g, 0, "t_aura_angel")
	check(g.atk_of(angel) == 2, "tribe_aura: sem a fonte em campo não há bônus")
	var aura_source := _put(g, 0, "t_aura_source")
	var two_tribe := _put(g, 0, "t_aura_two_tribe")
	var aura_human := _put(g, 0, "t_aura_human")
	var enemy_angel := _put(g, 1, "t_aura_angel")
	g._move_dead_units()
	check(
		g.atk_of(angel) == 3 and g.hp_left(angel) == 5 and g.armor_of(angel) == 1,
		"tribe_aura: Anjo ganha +1/+1 e Armadura 1 (%d/%d, arm %d)" % [g.atk_of(angel), g.hp_left(angel), g.armor_of(angel)],
	)
	check(g.atk_of(two_tribe) == 3 and g.armor_of(two_tribe) == 1, "tribe_aura: duas tribos na lista dão o bônus uma vez só")
	check(g.atk_of(aura_human) == 2 and g.armor_of(aura_human) == 0, "tribe_aura: tribo fora da lista não ganha")
	check(g.atk_of(aura_source) == 1 and g.armor_of(aura_source) == 0, "tribe_aura: a própria fonte não se beneficia")
	check(g.atk_of(enemy_angel) == 2 and g.armor_of(enemy_angel) == 0, "tribe_aura: unidades do oponente não ganham")
	g.players[0]["board"].erase(aura_source)
	g._move_dead_units()
	check(g.atk_of(angel) == 2 and g.armor_of(angel) == 0, "tribe_aura: o bônus some quando a fonte sai de campo")

	# tribe_aura with "include_self": the source benefits from its own aura too (Mefi'Urdim)
	_tcard(
		"t_aura_self_source",
		1,
		5,
		[{ "trigger": "constante", "action": "tribe_aura", "tribe": ["celestial"], "include_self": true, "atk": 1, "hp": 1 }],
	)
	CardDB.data()["cards"]["t_aura_self_source"]["tribe"] = ["celestial"]
	g = _new_game()
	_quiet(g)
	var self_source := _put(g, 0, "t_aura_self_source")
	g._move_dead_units()
	check(
		g.atk_of(self_source) == 2 and g.hp_left(self_source) == 6,
		"tribe_aura include_self: a fonte ganha +1/+1 (%d/%d)" % [g.atk_of(self_source), g.hp_left(self_source)],
	)

	# buff "only_tribe": units of other tribe are left untouched
	_tcard(
		"t_only_tribe_buff",
		1,
		5,
		[
			{
				"trigger": "on_enter",
				"action": "buff",
				"target": "all_ally_units",
				"only_tribe": ["anjo"],
				"keywords": ["escudo_magico"],
			}
		],
	)
	g = _new_game()
	_quiet(g)
	var only_angel := _put(g, 0, "t_aura_angel")
	var only_human := _put(g, 0, "t_aura_human")
	_put(g, 0, "t_only_tribe_buff")
	check(only_angel.magic_shield and not only_human.magic_shield, "buff only_tribe: só a tribo listada ganha o Escudo Mágico")

	# Mefi'Urdim: Ao Entrar heals 10, raises the Baluarte Santo, gives Escudo Mágico to his tribe; Constante +1/+1 to the tribe and himself
	g = _new_game()
	_quiet(g)
	g.players[0]["leader_hp"] = 15
	var mefi_angel := _put(g, 0, "uriel")
	var mefi_human := _put(g, 0, "t_aura_human")
	var mefi := _put(g, 0, "mefi_urdim")
	g._move_dead_units()
	check(g.players[0]["leader_hp"] == 22, "Mefi'Urdim: Ao Entrar cura 7 do Líder (%d)" % g.players[0]["leader_hp"])
	check(
		g.players[0]["relics"].any(
			func(relic: Card):
				return relic.card_id == "baluarte_santo",
		),
		"Mefi'Urdim: Ao Entrar invoca o Baluarte Santo",
	)
	check(
		mefi_angel.magic_shield and mefi.magic_shield and not mefi_human.magic_shield,
		"Mefi'Urdim: Escudo Mágico na tribo, incluindo ele, e em mais ninguém",
	)
	check(
		g.atk_of(mefi) == 6 and g.hp_left(mefi) == 11,
		"Mefi'Urdim: ele mesmo ganha +1/+1 da própria aura (%d/%d)" % [g.atk_of(mefi), g.hp_left(mefi)],
	)
	check(
		g.atk_of(mefi_angel) == 6 and g.atk_of(mefi_human) == 2,
		"Mefi'Urdim: o Anjo ganha +1 de Ataque e o humano nada (%d / %d)" % [g.atk_of(mefi_angel), g.atk_of(mefi_human)],
	)

	# Vidal: heals every allied unit fully, purifies them and the Leader, then grants other allies +3/+3.
	_tcard("t_vidal_ally", 2, 5, [])
	g = _new_game()
	_quiet(g)
	g.players[0]["leader_hp"] = 10
	g.players[0]["leader_dots"] = { "veneno": 2, "queimadura": 1 }
	var vidal_ally := _put(g, 0, "t_vidal_ally")
	vidal_ally.damage = 3
	vidal_ally.dot_markers = { "veneno": 2, "sangramento": 1 }
	var vidal_ally_two := _put(g, 0, "t_vidal_ally")
	var vidal_ally_three := _put(g, 0, "t_vidal_ally")
	g.players[0]["momentum"] = 10
	var vidal_uid := _give(g, 0, "vidal")
	g.play_card(0, vidal_uid)
	var vidal := g.find_unit(vidal_uid)
	check(g.phase == "enter_target", "Vidal: Ao Entrar pede o primeiro alvo")
	check(not g.valid_targets(0, "other_ally_unit", vidal.uid).has(vidal.uid), "Vidal: ele mesmo não é alvo válido")
	g.choose_enter_target(0, vidal_ally.uid)
	check(g.phase == "enter_target", "Vidal: depois do primeiro alvo pede o segundo")
	g.choose_enter_target(0, vidal_ally.uid)
	check(g.phase == "enter_target", "Vidal: não deixa repetir o mesmo alvo")
	g.choose_enter_target(0, vidal_ally_three.uid)
	g.flush_events()
	g._move_dead_units()
	check(int(CardDB.card("vidal")["cost"]) == 8, "Vidal: custo 8")
	check(vidal_ally.damage == 0 and vidal_ally.dot_markers.is_empty(), "Vidal: cura e purifica totalmente as unidades aliadas")
	check(
		g.players[0]["leader_hp"] == 10 and g.leader_dot_markers(0, "veneno") == 0 and g.leader_dot_markers(0, "queimadura") == 0,
		"Vidal: purifica o Líder sem alterar sua Vida",
	)
	check(
		g.atk_of(vidal_ally) == 5 and g.hp_left(vidal_ally) == 8
		and g.atk_of(vidal_ally_three) == 5 and g.hp_left(vidal_ally_three) == 8,
		"Vidal: os dois alvos escolhidos ganham +3/+3 permanentes",
	)
	check(
		g.atk_of(vidal_ally_two) == 2 and g.hp_left(vidal_ally_two) == 5 and g.atk_of(vidal) == 0 and g.hp_left(vidal) == 7,
		"Vidal: a terceira unidade e ele mesmo não ganham nada",
	)

	# Arcanjo Uriel: grows by 1 Ataque every time his Leader is healed
	g = _new_game()
	_quiet(g)
	g.players[0]["leader_hp"] = 10
	var archangel := _put(g, 0, "uriel")
	var attack_before := g.atk_of(archangel)
	g._heal_leader(0, 3)
	g.check_state()
	check(
		g.atk_of(archangel) == attack_before + 1,
		"Uriel: cura do Líder dá +1 de Ataque (%d -> %d)" % [attack_before, g.atk_of(archangel)],
	)
	# the Condicional is once per turn: a second heal in the same turn gives nothing
	g._heal_leader(0, 3)
	g.check_state()
	check(g.atk_of(archangel) == attack_before + 1, "Uriel: a segunda cura no mesmo turno não dá Ataque (1x por turno)")

	# graveyard_armor: +1 Armadura per spell of the essence in the owner's graveyard (damage never below 1)
	_tcard(
		"t_grave_armor",
		1,
		20,
		[{ "trigger": "constante", "action": "graveyard_armor", "essence": "devocao", "card_type": "spell" }],
	)
	_tspell("t_sagrada_spell", "lento", [])
	CardDB.data()["cards"]["t_sagrada_spell"]["essence"] = "devocao"
	_tspell("t_neutral_spell", "lento", [])
	g = _new_game()
	_quiet(g)
	var graveyard_unit := _put(g, 0, "t_grave_armor")
	check(g.armor_of(graveyard_unit) == 0, "graveyard_armor: cemitério sem feitiços Sagrados, Armadura 0")
	g.players[0]["graveyard"].append(Card.new(g._uid(), "t_neutral_spell", 0, "graveyard"))
	check(g.armor_of(graveyard_unit) == 0, "graveyard_armor: feitiço de outra essência não conta")
	for i in 3:
		g.players[0]["graveyard"].append(Card.new(g._uid(), "t_sagrada_spell", 0, "graveyard"))
	check(g.armor_of(graveyard_unit) == 3, "graveyard_armor: 3 feitiços Sagrados, Armadura 3 (%d)" % g.armor_of(graveyard_unit))
	g.deal_damage(graveyard_unit.uid, 5, null)
	check(graveyard_unit.damage == 2, "graveyard_armor: dano 5 vira 2 (%d)" % graveyard_unit.damage)
	for i in 8:
		g.players[0]["graveyard"].append(Card.new(g._uid(), "t_sagrada_spell", 0, "graveyard"))
	graveyard_unit.damage = 0
	g.deal_damage(graveyard_unit.uid, 5, null)
	check(graveyard_unit.damage == 1, "graveyard_armor: nunca reduz o dano a menos de 1 (%d)" % graveyard_unit.damage)

	# Nerithia: a partir de 3 feitiços Sagrados, reduz dano para ceil(dano / 2) - 1, sem piso de 1
	g = _new_game()
	_quiet(g)
	var nerithia := _put(g, 0, "nerithia")
	check(g.damage_after_armor(nerithia, 5) == 5, "Nerithia: sem feitiços Sagrados, dano normal")
	g.players[0]["graveyard"].append(Card.new(g._uid(), "t_sagrada_spell", 0, "graveyard"))
	check(g.damage_after_armor(nerithia, 5) == 5, "Nerithia: 1 feitiço Sagrado ainda não ativa a redução")
	g.players[0]["graveyard"].append(Card.new(g._uid(), "t_sagrada_spell", 0, "graveyard"))
	check(g.damage_after_armor(nerithia, 5) == 5, "Nerithia: 2 feitiços Sagrados ainda não ativam a redução")
	g.players[0]["graveyard"].append(Card.new(g._uid(), "t_sagrada_spell", 0, "graveyard"))
	check(g.deal_damage(nerithia.uid, 1, null) == 0 and nerithia.damage == 0, "Nerithia: dano leve pode virar 0")
	check(g.damage_after_armor(nerithia, 5) == 2, "Nerithia: metade de dano ímpar arredonda para cima e reduz 1")
	g.deal_damage(nerithia.uid, 10, null)
	check(nerithia.damage == 4, "Nerithia: dano alto usa ceil(10 / 2) - 1 (%d)" % nerithia.damage)

	# Imunidade contra Obscura: combat damage and AIMED effects of enemy Obscura cards do nothing; area effects still hit
	_tcard("t_immune_obscura", 1, 10, [])
	CardDB.data()["cards"]["t_immune_obscura"]["keywords"] = ["imunidade_trevas"]
	_tcard("t_dark_attacker", 3, 6, [])
	CardDB.data()["cards"]["t_dark_attacker"]["essence"] = "trevas"
	_tcard("t_plain_attacker", 3, 6, [])
	_tspell("t_plain_bolt", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 3 }])
	_tspell("t_dark_bolt", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 3 }])
	CardDB.data()["cards"]["t_dark_bolt"]["essence"] = "trevas"
	_tspell("t_dark_blast", "lento", [{ "trigger": "on_play", "action": "damage", "target": "all_enemy_units", "amount": 3 }])
	CardDB.data()["cards"]["t_dark_blast"]["essence"] = "trevas"
	# combat: a fresh game per attacker (a unit that attacked leaves the main phase)
	g = _new_game()
	_quiet(g)
	var attacker_side: int = g.active
	var immune_unit_obscura := _put(g, g.opponent(attacker_side), "t_immune_obscura")
	immune_unit_obscura.exhausted = true # only an exhausted unit can be challenged
	_hit(g, _put(g, attacker_side, "t_dark_attacker"), immune_unit_obscura.uid)
	_pass_windows(g)
	check(
		immune_unit_obscura.damage == 0,
		"Imunidade contra Trevas: golpe de unidade de Trevas causa 0 (%d)" % immune_unit_obscura.damage,
	)
	g = _new_game()
	_quiet(g)
	attacker_side = g.active
	immune_unit_obscura = _put(g, g.opponent(attacker_side), "t_immune_obscura")
	immune_unit_obscura.exhausted = true
	_hit(g, _put(g, attacker_side, "t_plain_attacker"), immune_unit_obscura.uid)
	_pass_windows(g)
	check(
		immune_unit_obscura.damage == 3,
		"Imunidade contra Trevas: unidade de outro domínio causa dano normal (%d)" % immune_unit_obscura.damage,
	)
	# spells: aimed ones are ignored, area ones still hit
	g = _new_game()
	_quiet(g)
	attacker_side = g.active
	immune_unit_obscura = _put(g, g.opponent(attacker_side), "t_immune_obscura")
	_cast_and_resolve(g, attacker_side, "t_dark_bolt", immune_unit_obscura.uid)
	check(
		immune_unit_obscura.damage == 0,
		"Imunidade contra Trevas: feitiço de Trevas mirado é ignorado (%d)" % immune_unit_obscura.damage,
	)
	_cast_and_resolve(g, attacker_side, "t_plain_bolt", immune_unit_obscura.uid)
	check(
		immune_unit_obscura.damage == 3,
		"Imunidade contra Trevas: feitiço de outro domínio mirado funciona (%d)" % immune_unit_obscura.damage,
	)
	immune_unit_obscura.damage = 0
	_cast_and_resolve(g, attacker_side, "t_dark_blast")
	check(
		immune_unit_obscura.damage == 3,
		"Imunidade contra Trevas: efeito em área de Trevas ainda atinge (%d)" % immune_unit_obscura.damage,
	)
	# The immunity is generic: each essence has its own keyword "imunidade_<essência>" and only blocks that essence
	CardDB.data()["cards"]["t_immune_furia"] = CardDB.data()["cards"]["t_immune_obscura"].duplicate(true)
	CardDB.data()["cards"]["t_immune_furia"]["keywords"] = ["imunidade_furia"]
	g = _new_game()
	_quiet(g)
	attacker_side = g.active
	var immune_unit_furia := _put(g, g.opponent(attacker_side), "t_immune_furia")
	_cast_and_resolve(g, attacker_side, "t_dark_bolt", immune_unit_furia.uid)
	check(immune_unit_furia.damage == 3, "Imunidade contra Fúria não protege de feitiço de Trevas (%d)" % immune_unit_furia.damage)
	CardDB.data()["cards"]["t_dark_bolt"]["essence"] = "furia"
	immune_unit_furia.damage = 0
	_cast_and_resolve(g, attacker_side, "t_dark_bolt", immune_unit_furia.uid)
	check(immune_unit_furia.damage == 0, "Imunidade contra Fúria ignora feitiço de Fúria mirado (%d)" % immune_unit_furia.damage)

	# return_to_hand: general bounce. Not a death (no Ao Morrer), tokens vanish, cost_increase is optional and accumulates
	_tcard("t_bounce_unit", 1, 5, [{ "trigger": "on_death", "action": "damage", "target": "enemy_leader", "amount": 5 }])
	_tspell("t_bounce_ally", "lento", [{ "trigger": "on_play", "action": "return_to_hand", "target": "ally_unit" }])
	_tspell(
		"t_bounce_enemy",
		"lento",
		[{ "trigger": "on_play", "action": "return_to_hand", "target": "enemy_unit", "cost_increase": 2 }],
	)
	g = _new_game()
	_quiet(g)
	player = g.active
	var enemy_side: int = g.opponent(player)
	var enemy_leader_hp: int = g.players[enemy_side]["leader_hp"]
	var bounced_unit := _put(g, player, "t_bounce_unit")
	_cast_and_resolve(g, player, "t_bounce_ally", bounced_unit.uid)
	check(
		g.find_unit(bounced_unit.uid) == null and g.players[player]["hand"].has(bounced_unit),
		"return_to_hand: a unidade sai do campo e vai para a mão",
	)
	check(bounced_unit.cost_mod == 0 and bounced_unit.zone == "hand", "return_to_hand: sem cost_increase o custo não muda")
	check(g.players[enemy_side]["leader_hp"] == enemy_leader_hp, "return_to_hand: não é morte, o Ao Morrer não dispara")
	check(not g.players[player]["graveyard"].has(bounced_unit), "return_to_hand: não passa pelo cemitério")
	var enemy_bounced := _put(g, enemy_side, "t_bounce_unit")
	_cast_and_resolve(g, player, "t_bounce_enemy", enemy_bounced.uid)
	check(
		g.players[enemy_side]["hand"].has(enemy_bounced) and enemy_bounced.cost_mod == 2,
		"return_to_hand: a unidade inimiga volta para a mão do DONO, com cost_increase 2",
	)
	# a token has no card to put in the hand: it just vanishes
	CardDB.data()["cards"]["t_bounce_token"] = CardDB.data()["cards"]["t_bounce_unit"].duplicate(true)
	CardDB.data()["cards"]["t_bounce_token"]["token"] = true
	var token_unit := _put(g, player, "t_bounce_token")
	var hand_before: int = g.players[player]["hand"].size()
	_cast_and_resolve(g, player, "t_bounce_ally", token_unit.uid)
	check(
		g.find_unit(token_unit.uid) == null and g.players[player]["hand"].size() == hand_before,
		"return_to_hand: a ficha some, não vira carta na mão",
	)

	# Ao Morrer + self_card + cost_increase: comes back from the graveyard, one more expensive each time, with no cap
	_tcard("t_resilient", 2, 4, [{ "trigger": "on_death", "action": "return_to_hand", "target": "self_card", "cost_increase": 1 }])
	g = _new_game()
	_quiet(g)
	player = g.active
	var resilient := _put(g, player, "t_resilient")
	for round_number in range(1, 4):
		g.deal_damage(resilient.uid, 99, null)
		g.check_state() # moves the dead unit out and resolves its Ao Morrer
		check(
			g.players[player]["hand"].has(resilient) and not g.players[player]["graveyard"].has(resilient),
			"return_to_hand (Ao Morrer): volta do cemitério para a mão (volta %d)" % round_number,
		)
		check(resilient.cost_mod == round_number, "return_to_hand: o custo sobe 1 por volta, sem teto (%d)" % resilient.cost_mod)
		g.players[player]["hand"].erase(resilient)
		g._summon(player, resilient, false, 0)
		g.flush_events()
		resilient.sick = false

	# Nerithia's death tax is +2 per death on that copy: she costs 4, then 6, 8, 10 (four plays under the Momentum cap).
	g = _new_game()
	_quiet(g)
	player = g.active
	var escalating_nerithia := _put(g, player, "nerithia")
	var other_nerithia := _put(g, player, "nerithia")
	var nerithia_costs := [6, 8, 10, 12]
	var nerithia_mods := [2, 4, 6, 8]
	for i in nerithia_costs.size():
		g.deal_damage(escalating_nerithia.uid, 99, null)
		g.check_state()
		check(g.players[player]["hand"].has(escalating_nerithia), "Nerithia: volta à mão após morrer (%d)" % (i + 1))
		check(escalating_nerithia.cost_mod == nerithia_mods[i], "Nerithia: aumento acumulado da própria cópia (%d)" % nerithia_mods[i])
		check(
			g.cost_of(player, CardDB.card("nerithia"), escalating_nerithia) == nerithia_costs[i],
			"Nerithia: custo base + 2 por morte (%d)" % nerithia_costs[i],
		)
		check(other_nerithia.cost_mod == 0, "Nerithia: outra cópia não recebe o aumento")
		if i < nerithia_costs.size() - 1:
			g.players[player]["hand"].erase(escalating_nerithia)
			g._summon(player, escalating_nerithia, false, 0)
			g.flush_events()
			escalating_nerithia.sick = false

	# copy_atk "highest_ally": the Ataque rises to the strongest OTHER ally; never lowers; "temp" ends with the turn
	_tcard("t_copycat", 1, 9, [])
	_tcard("t_strong_ally", 4, 9, [])
	_tcard("t_weak_ally", 2, 9, [])
	_tspell(
		"t_copy_spell",
		"lento",
		[{ "trigger": "on_play", "action": "buff", "target": "ally_unit", "copy_atk": "highest_ally", "temp": true }],
	)
	g = _new_game()
	_quiet(g)
	player = g.active
	var copycat := _put(g, player, "t_copycat")
	var strong_ally := _put(g, player, "t_strong_ally")
	_put(g, player, "t_weak_ally")
	_cast_and_resolve(g, player, "t_copy_spell", copycat.uid)
	check(g.atk_of(copycat) == 4, "copy_atk: copia o Ataque da aliada mais forte (%d)" % g.atk_of(copycat))
	_cast_and_resolve(g, player, "t_copy_spell", strong_ally.uid)
	check(g.atk_of(strong_ally) == 4, "copy_atk: quem já tem o maior Ataque não ganha nada (%d)" % g.atk_of(strong_ally))
	g.end_turn(player)
	check(g.atk_of(copycat) == 1, "copy_atk com temp: o Ataque copiado acaba no fim do turno (%d)" % g.atk_of(copycat))
	# Ao Desafiar integration: the strike goes out with the copied Ataque
	_tcard(
		"t_challenger",
		1,
		9,
		[{ "trigger": "on_challenge", "action": "buff", "target": "self", "copy_atk": "highest_ally", "temp": true }],
	)
	_tcard("t_challenged_target", 0, 20, [])
	g = _new_game()
	_quiet(g)
	attacker_side = g.active
	var challenger := _put(g, attacker_side, "t_challenger")
	_put(g, attacker_side, "t_strong_ally")
	var challenged := _put(g, g.opponent(attacker_side), "t_challenged_target")
	challenged.exhausted = true
	_hit(g, challenger, challenged.uid)
	_pass_windows(g)
	check(challenged.damage == 4, "copy_atk (Ao Desafiar): o golpe sai com o Ataque copiado (%d)" % challenged.damage)

	# bonus_if_tribe: extra permanent Ataque/Vida only when the target has one of the listed tribe
	_tcard("t_tribe_angel", 1, 3, [])
	CardDB.data()["cards"]["t_tribe_angel"]["tribe"] = ["anjo"]
	_tcard("t_tribe_human", 1, 3, [])
	CardDB.data()["cards"]["t_tribe_human"]["tribe"] = ["humano"]
	_tspell(
		"t_tribe_buff",
		"lento",
		[
			{
				"trigger": "on_play",
				"action": "buff",
				"target": "ally_unit",
				"atk": 1,
				"hp": 1,
				"bonus_if_tribe": { "tribe": ["divindade", "celestial", "anjo"], "atk": 1, "hp": 1 },
			}
		],
	)
	g = _new_game()
	_quiet(g)
	player = g.active
	var tribe_angel := _put(g, player, "t_tribe_angel")
	var tribe_human := _put(g, player, "t_tribe_human")
	_cast_and_resolve(g, player, "t_tribe_buff", tribe_angel.uid)
	_cast_and_resolve(g, player, "t_tribe_buff", tribe_human.uid)
	check(
		g.atk_of(tribe_angel) == 3 and g.hp_left(tribe_angel) == 5,
		"bonus_if_tribe: Anjo ganha +1/+1 e o extra +1/+1 (%d/%d)" % [g.atk_of(tribe_angel), g.hp_left(tribe_angel)],
	)
	check(
		g.atk_of(tribe_human) == 2 and g.hp_left(tribe_human) == 4,
		"bonus_if_tribe: Humano só ganha o bônus base (%d/%d)" % [g.atk_of(tribe_human), g.hp_left(tribe_human)],
	)

	# counter with only_if_destroys: Intercessão can only be aimed at an item that destroys or banishes units
	_tspell("t_kill_spell", "lento", [{ "trigger": "on_play", "action": "destroy", "target": "enemy_unit" }])
	_tspell("t_bolt_spell", "lento", [{ "trigger": "on_play", "action": "damage", "target": "enemy_unit", "amount": 1 }])
	_tspell(
		"t_counter_destroy",
		"instantaneo",
		[
			{
				"trigger": "on_play",
				"action": "counter",
				"target": "enemy_stack",
				"only_if_targets_ally": true,
				"only_if_destroys": true,
			}
		],
	)
	g = _new_game()
	_quiet(g)
	attacker_side = g.active
	var defender_side: int = g.opponent(attacker_side)
	var defended_unit := _put(g, defender_side, "t_tribe_human")
	_give(g, defender_side, "t_counter_destroy") # holding a response keeps the spell waiting on the stack
	g.play_card(attacker_side, _give(g, attacker_side, "t_bolt_spell"), defended_unit.uid)
	check(
		g.stack.is_empty() and defended_unit.damage == 1,
		"only_if_destroys: sem alvo possível para o contra-feitiço, o dano resolve direto (%d)" % defended_unit.damage,
	)
	check(g.card_targets(defender_side, CardDB.card("t_counter_destroy")).is_empty(), "only_if_destroys: não dá para anular um feitiço de dano")
	g = _new_game()
	_quiet(g)
	attacker_side = g.active
	defender_side = g.opponent(attacker_side)
	defended_unit = _put(g, defender_side, "t_tribe_human")
	_give(g, defender_side, "t_counter_destroy")
	g.play_card(attacker_side, _give(g, attacker_side, "t_kill_spell"), defended_unit.uid)
	check(g.stack.size() == 1, "only_if_destroys: o feitiço de destruição espera na pilha")
	check(
		g.card_targets(defender_side, CardDB.card("t_counter_destroy")).size() == 1,
		"only_if_destroys: um feitiço que destrói a unidade aliada pode ser anulado",
	)


## Santa Maria Helena: 0/6 for five, periodic Leader healing, and one first-hit reduction per turn.
## Jack (Attack per leftover Momentum), Kai (Queimadura on any combat damage he deals) and Isarelis (executes a weak enemy).
## Momentum above the Reservoir cap (Eryon's deck), the "momentum_surge" static effect and "auto_attack".
func _test_momentum_refresh() -> void:
	# a refresh gain only wins back spent Momentum: it stops at what the turn started with
	var g := _new_game()
	_quiet(g)
	var a := g.active
	g.players[a]["momentum"] = 6
	g.players[a]["turn_start_momentum"] = 6
	g.players[a]["momentum"] = 2 # spent 4 this turn
	g.gain_momentum(a, 3, true)
	check(g.players[a]["momentum"] == 5, "refresh: recupera os 3 gastos (veio %d)" % g.players[a]["momentum"])
	g.gain_momentum(a, 3, true)
	check(g.players[a]["momentum"] == 6, "refresh: para no Momentum do início do turno (veio %d)" % g.players[a]["momentum"])
	g.gain_momentum(a, 2, true)
	check(g.players[a]["momentum"] == 6, "refresh: sem nada gasto não rende nada")
	# a plain gain still pushes past the start, and a refresh never lowers what is already above it
	g.gain_momentum(a, 2)
	check(g.players[a]["momentum"] == 8, "ganho comum passa do Momentum do início do turno")
	g.gain_momentum(a, 2, true)
	check(g.players[a]["momentum"] == 8, "refresh: nunca derruba o Momentum que já passa do início")

	# Druida das Falhas refreshes its 2 on entering (the card text says "recupera até")
	g = _new_game()
	_quiet(g)
	a = g.active
	g.players[a]["turn_start_momentum"] = 5
	g.players[a]["momentum"] = 3
	_put(g, a, "druida_das_falhas")
	check(g.players[a]["momentum"] == 5, "Druida: recupera 2 de Momentum gasto (veio %d)" % g.players[a]["momentum"])
	var second_druid := _put(g, a, "druida_das_falhas")
	check(second_druid != null and g.players[a]["momentum"] == 5, "Druida: já no Momentum do início, a entrada não rende nada")

	_test_condutor_da_tempestade_cap()

	# Pippa refreshes: hitting the Leader only returns Momentum spent this turn
	g = _new_game()
	_quiet(g)
	a = g.active
	g.players[a]["turn_start_momentum"] = 4
	g.players[a]["momentum"] = 4
	g.gain_momentum(a, 1, true)
	check(g.players[a]["momentum"] == 4, "refresh sem gasto não rende (base da Pippa)")


func _test_condutor_da_tempestade_cap() -> void:
	var g := _new_game()
	_quiet(g)
	var a := g.active
	g.absolute_momentum_cap_enabled = true
	_fill_reservoir(g, a, 14)
	check(g.momentum_cap(a) == 12 and g.players[a]["momentum"] == 12, "Condutor: sem nada, o cap é 12 e só 12 dos 14 contam")
	_put(g, a, "condutor_da_tempestade")
	check(g.momentum_cap(a) == 13, "Condutor: o cap do Reservatório sobe 1 (veio %d)" % g.momentum_cap(a))
	check(
		g.players[a]["momentum"] == 13 and g.players[a]["max_momentum"] == 13,
		"Condutor: a carta a mais no Reservatório passa a contar",
	)

	# before Agiota: stays 15
	g = _new_game()
	_quiet(g)
	a = g.active
	g.absolute_momentum_cap_enabled = true
	_put(g, a, "condutor_da_tempestade")
	var early_agiota := _put(g, a, "agiota_das_nuvens")
	check(g.momentum_cap(a) == 15, "Condutor antes da Agiota: cap 15 (veio %d)" % g.momentum_cap(a))
	g.players[a]["board"].erase(early_agiota)
	check(g.momentum_cap(a) == 13, "Condutor antes da Agiota: sem ela, o cap volta a 12 + 1 (veio %d)" % g.momentum_cap(a))

	# after Agiota: 16
	g = _new_game()
	_quiet(g)
	a = g.active
	g.absolute_momentum_cap_enabled = true
	var late_agiota := _put(g, a, "agiota_das_nuvens")
	_put(g, a, "condutor_da_tempestade")
	check(g.momentum_cap(a) == 16, "Condutor depois da Agiota: cap 16 (veio %d)" % g.momentum_cap(a))
	g.players[a]["board"].erase(late_agiota)
	check(g.momentum_cap(a) == 13, "Condutor depois da Agiota: sem ela, o cap volta a 12 + 1 (veio %d)" % g.momentum_cap(a))

	# the absolute ceiling
	g = _new_game()
	_quiet(g)
	a = g.active
	g.absolute_momentum_cap_enabled = true
	g.players[a]["momentum_cap_extras"] = 7
	_put(g, a, "condutor_da_tempestade")
	_put(g, a, "condutor_da_tempestade")
	check(g.momentum_cap(a) == GameState.MOMENTUM_ABSOLUTE_CAP, "Condutor: o cap nunca passa de 20 (veio %d)" % g.momentum_cap(a))

	# ceiling off (dev mode / scenarios)
	g = _new_game()
	_quiet(g)
	a = g.active
	g.absolute_momentum_cap_enabled = false
	g.players[a]["momentum_cap_extras"] = 7
	_put(g, a, "condutor_da_tempestade")
	_put(g, a, "condutor_da_tempestade")
	check(g.momentum_cap(a) == 21, "Condutor sem o teto absoluto: passa de 20 (veio %d)" % g.momentum_cap(a))


func _test_momentum_overflow() -> void:
	var surge_condition := { "compare": { "stat": "momentum", "op": ">=", "value": 11 } }
	_tcard(
		"t_surge_baron",
		5,
		7,
		[
			{
				"trigger": "constante",
				"action": "momentum_surge",
				"min_momentum": 11,
				"atk": 15,
				"keywords": ["escudo", "sobrepujanca", "impeto"],
				"critico": 4,
			},
			{ "trigger": "before_attack", "action": "auto_attack", "target": "none", "if": surge_condition },
		],
	)

	# gaining: floating Momentum may pass the Reservoir cap, never the absolute cap
	var g := _new_game()
	var a := g.active
	g.players[a]["momentum"] = 9
	g.gain_momentum(a, 5)
	check(g.players[a]["momentum"] == 14, "flutuante: ganho comum passa do teto do Reservatório")
	g.gain_momentum(a, 50)
	check(g.players[a]["momentum"] == GameState.MOMENTUM_ABSOLUTE_CAP, "flutuante: nunca passa do teto absoluto")

	# spending: every card sees the whole Momentum, no matter its domain
	check(
		g.budget(a, false, CardDB.card("t_surge_baron")) == g.players[a]["momentum"],
		"orçamento: carta neutra enxerga todo o Momentum",
	)
	check(
		g.budget(a, false, CardDB.card("jack")) == g.players[a]["momentum"],
		"orçamento: carta de outro domínio enxerga todo o Momentum",
	)

	# the floating part vanishes at the end of the owner's turn, the Reservatório part stays
	g = _new_game()
	_quiet(g)
	a = g.active
	_fill_reservoir(g, a, 5)
	g.gain_momentum(a, 3)
	check(g.players[a]["momentum"] == 8, "flutuante: 5 do Reservatório + 3 flutuantes")
	_next_turn(g)
	check(
		g.players[a]["momentum"] == 5,
		"flutuante: o que não vem do Reservatório some no fim do turno (veio %d)" % g.players[a]["momentum"],
	)

	# the surge: off at 10, on at 11, off again when the Momentum is spent
	g = _new_game()
	_quiet(g)
	a = g.active
	var baron := _put(g, a, "t_surge_baron")
	g.players[a]["momentum"] = 10
	g.refresh_scaling()
	check(
		g.atk_of(baron) == 5 and not g.has_kw(baron, "sobrepujanca") and baron.critico_total() == 0,
		"surto: com 10 de Momentum o Barão é comum",
	)
	g.gain_momentum(a, 1)
	check(
		g.atk_of(baron) == 20 and g.has_kw(baron, "sobrepujanca") and g.has_kw(baron, "impeto") and baron.critico_total() == 4,
		"surto: com 11 vira +15 Ataque, Sobrepujança, Ímpeto e Crítico 4",
	)
	check(baron.shield and g.has_kw(baron, "escudo"), "surto: ao ligar, o Barão ganha Escudo")
	var restored := Card.from_dict(baron.to_dict(), "board", a)
	check(restored.surge_keywords == baron.surge_keywords and restored.surge_critico == 4, "surto: sobrevive ao salvar e carregar")
	check(restored.surge_active and restored.shield, "surto: o estado ligado e o Escudo sobrevivem ao salvar e carregar")
	check(not baron.surge_keywords.has("escudo"), "surto: Escudo não vira palavra-chave fixa, é concedido uma vez")
	# the Escudo is spent by the first damage and is NOT granted again while the surge stays on
	baron.shield = false
	g.refresh_scaling()
	check(not baron.shield, "surto: Escudo gasto não volta a cada atualização enquanto o surto continua")
	# only after the surge goes off and on again is the Escudo granted again
	g.players[a]["momentum"] = 10
	g.refresh_scaling()
	check(not baron.surge_active and not baron.shield, "surto: desligado, sem Escudo")
	g.gain_momentum(a, 1)
	check(baron.shield, "surto: ligar de novo concede um novo Escudo")
	g.players[a]["momentum"] = 10
	g.refresh_scaling()
	baron.shield = false
	g.players[a]["momentum"] = 10
	g.refresh_scaling()
	check(g.atk_of(baron) == 5 and not g.has_kw(baron, "impeto"), "surto: volta ao normal quando o Momentum cai para 10")

	# auto_attack: with the surge on the Barão hits twice (the second blow ends a Leader at 3 life)
	g = _new_game()
	_quiet(g)
	a = g.active
	var enemy: int = g.opponent(a)
	baron = _put(g, a, "t_surge_baron")
	g.players[a]["momentum"] = 11
	g.refresh_scaling()
	g.players[enemy]["leader_hp"] = 30
	_hit(g, baron)
	check(baron.attacks_made == 2, "auto_attack: o Barão atacou duas vezes")
	check(g.players[enemy]["leader_hp"] <= 0 or g.phase == "over", "auto_attack: duas pancadas de 20 derrubam o Líder")

	# without the surge the condition fails: one blow, no extra attack
	g = _new_game()
	_quiet(g)
	a = g.active
	enemy = g.opponent(a)
	baron = _put(g, a, "t_surge_baron")
	g.players[a]["momentum"] = 10
	g.refresh_scaling()
	g.players[enemy]["leader_hp"] = 30
	_hit(g, baron)
	check(baron.attacks_made == 1 and g.players[enemy]["leader_hp"] == 25, "auto_attack: sem o surto é um golpe só")

	# order: the extra attack happens (and animates) BEFORE the declared one, and never at the unit being challenged
	_tcard("t_surge_wall", 1, 40, [])
	g = _new_game()
	_quiet(g)
	a = g.active
	enemy = g.opponent(a)
	baron = _put(g, a, "t_surge_baron")
	var challenged := _put(g, enemy, "t_surge_wall")
	var other_wall := _put(g, enemy, "t_surge_wall")
	challenged.exhausted = true
	other_wall.exhausted = true
	g.players[a]["momentum"] = 11
	g.refresh_scaling()
	var events := _hit(g, baron, challenged.uid)
	var attack_targets: Array = []
	var damage_steps := 0
	for e in events:
		if e["type"] == "attack":
			attack_targets.append(int(e["target"]))
		elif e["type"] == "combat_damage":
			damage_steps += 1
	check(attack_targets.size() == 2 and attack_targets[1] == challenged.uid, "auto_attack: o ataque declarado vem por último")
	check(
		attack_targets.size() == 2 and attack_targets[0] != challenged.uid,
		"auto_attack: o ataque extra nunca escolhe a unidade desafiada",
	)
	check(damage_steps == 2 and baron.attacks_made == 2, "auto_attack: dois combates completos, o extra primeiro")

	# the random pick has NO restriction: even a Barão with Ímpeto (sick) can hit the Leader, and an untapped
	# Imunidade a Desafio / Furtiva / Voo / Provocação unit is a valid pick too. Over many seeds, both ends get picked.
	_tcard("t_surge_ghost", 1, 40, [])
	CardDB.data()["cards"]["t_surge_ghost"]["keywords"] = ["eterea", "furtividade", "voo", "provocacao"]
	var ghost_picked := false
	var leader_picked := false
	for seed_value in range(1, 41):
		g = _new_game()
		_quiet(g)
		g.rng.seed = seed_value
		a = g.active
		enemy = g.opponent(a)
		baron = _put(g, a, "t_surge_baron", false)
		challenged = _put(g, enemy, "t_surge_wall")
		var ghost := _put(g, enemy, "t_surge_ghost") # untapped on purpose
		challenged.exhausted = true
		g.players[a]["momentum"] = 11
		g.refresh_scaling()
		events = _hit(g, baron, challenged.uid)
		attack_targets = []
		for e in events:
			if e["type"] == "attack":
				attack_targets.append(int(e["target"]))
		check(
			attack_targets.size() == 2 and attack_targets[1] == challenged.uid and attack_targets[0] != challenged.uid,
			"auto_attack: sempre um golpe extra antes do declarado (seed %d)" % seed_value,
		)
		if attack_targets.size() == 2:
			ghost_picked = ghost_picked or attack_targets[0] == ghost.uid
			leader_picked = leader_picked or attack_targets[0] == GameState.LEADER_UID[enemy]
	check(ghost_picked, "auto_attack: uma unidade desvirada, Imunidade a Desafio e com Furtividade pode ser sorteada")
	check(leader_picked, "auto_attack: o Líder pode ser sorteado mesmo com Ímpeto")

	# the Barão dies to the counter-blow of the extra attack: the declared attack fizzles and combat still closes
	_tcard("t_surge_brute", 50, 60, [])
	var died_once := false
	for seed_value in range(1, 41):
		g = _new_game()
		_quiet(g)
		g.rng.seed = seed_value
		a = g.active
		enemy = g.opponent(a)
		baron = _put(g, a, "t_surge_baron")
		challenged = _put(g, enemy, "t_surge_brute")
		var other_brute := _put(g, enemy, "t_surge_brute")
		challenged.exhausted = true
		other_brute.exhausted = true
		g.players[a]["momentum"] = 11
		g.refresh_scaling()
		baron.shield = false # the surge Escudo would absorb the first counter-blow; this test wants the Barão to die
		events = _hit(g, baron, challenged.uid)
		var attack_count := 0
		for e in events:
			if e["type"] == "attack":
				attack_count += 1
		# the Barão may also die to the counter-blow of the DECLARED attack (then both attacks happened)
		if attack_count == 1:
			died_once = true
			check(
				g.find_unit(baron.uid) == null and g.hp_left(challenged) == 60,
				"auto_attack: o ataque declarado se desfez junto com o atacante (seed %d)" % seed_value,
			)
			check(
				g.phase != "over" and g.combat_system().pending_attack.is_empty(),
				"auto_attack: nada fica pendente depois do golpe extra (seed %d)" % seed_value,
			)
		else:
			check(attack_count == 2, "auto_attack: sem morte no golpe extra, os dois ataques acontecem (seed %d)" % seed_value)
	check(died_once, "auto_attack: em alguma seed o Barão morreu no contra-ataque do golpe extra")


## The Eryon deck: the Leader's loan, Eryon's sacrifice-for-Momentum, Cobrador's overflow and the named search.
func _test_eryon_deck() -> void:
	# Leader: +1 Momentum now, 1 less at the start of the next turn
	var g := _new_game()
	_quiet(g)
	var a := g.active
	g.players[a]["leader_id"] = "eryon"
	g.players[a]["momentum"] = 10
	g.players[a]["next_momentum"] = 0
	g.players[a]["ability_used"] = false # _quiet blocks the Leader ability; this test needs it
	g.use_ability(a)
	check(g.players[a]["momentum"] == 11, "Eryon Líder: +1 Momentum flutuante (%d)" % g.players[a]["momentum"])
	check(g.players[a]["next_momentum"] == -1, "Eryon Líder: dívida de 1 no próximo turno (%d)" % g.players[a]["next_momentum"])

	# the loan is paid by the debt alone: it does NOT restrict the cards the turn can play
	var other_essence_card_uid := _give(g, a, "esqueleto_guerreiro")
	var neutral_card_uid := _give(g, a, "ajudante_de_gambiarra")
	check(g.can_play(a, other_essence_card_uid), "Eryon Líder: depois do empréstimo ainda joga carta não neutra")
	check(g.can_play(a, neutral_card_uid), "Eryon Líder: depois do empréstimo ainda joga carta neutra")
	check(not g.is_play_restricted(a, CardDB.card("esqueleto_guerreiro")), "Eryon Líder: o empréstimo não cria restrição de jogo")

	# the turn the debt is paid, the loan is blocked; the turn after that it works again
	g._start_turn(a, false)
	check(g.players[a]["paid_debt_this_turn"], "Eryon Líder: pagar a dívida marca o turno como 'com dívida paga'")
	check(not g.can_use_ability(a), "Eryon Líder: no turno em que paga a dívida não pode emprestar de novo")
	g.players[a]["momentum"] = 10
	g._start_turn(a, false)
	check(not g.players[a]["paid_debt_this_turn"], "Eryon Líder: sem dívida no turno seguinte, a marca some")
	check(g.can_use_ability(a), "Eryon Líder: no turno seguinte ao pagamento pode emprestar de novo")

	# Encarnação Eryon: sacrifices ANOTHER ally and gains its cost, at most 3
	g = _new_game()
	_quiet(g)
	a = g.active
	var eryon := _put(g, a, "eryon")
	check(g.valid_targets(a, "other_ally_unit", eryon.uid).is_empty(), "Eryon: sozinho não tem a quem sacrificar")
	var fodder := _put(g, a, "cobrador_de_pedagio_torto")
	g.players[a]["momentum"] = 10
	g.players[g.opponent(a)]["leader_hp"] = 99 # the 10 blows of 2 must not end the game and cut the rest of the effect
	g.activate(a, eryon.uid, fodder.uid)
	check(g.find_unit(fodder.uid) == null, "Eryon: a unidade sacrificada morre")
	# the activation only gains Momentum: the blows wait for the end of the turn, so the player keeps the Momentum to spend
	check(
		g.players[a]["momentum"] == 13 and g.players[g.opponent(a)]["leader_hp"] == 99,
		"Eryon: ativar só ganha Momentum, sem golpes na hora (%d / %d)"
		% [g.players[a]["momentum"], g.players[g.opponent(a)]["leader_hp"]],
	)
	check(
		g.is_play_restricted(a, CardDB.card("esqueleto_guerreiro")),
		"Eryon: sacrificar para ganhar Momentum trava o turno só para cartas neutras",
	)
	var expensive := _put(g, a, "barao_estrondoso")
	g.players[a]["momentum"] = 10
	eryon.activated_turn = -1
	g.activate(a, eryon.uid, expensive.uid)
	check(
		g.players[a]["momentum"] == 14,
		"Eryon: custo 7 rende no máximo 4, passando do teto do Reservatório (%d)" % g.players[a]["momentum"],
	)
	g._finish_turn()
	g.flush_events()
	check(
		g.players[g.opponent(a)]["leader_hp"] == 99 - 20,
		"Eryon: no fim do turno, 14 de Momentum = 10 golpes de 2 (%d)" % g.players[g.opponent(a)]["leader_hp"],
	)
	check(
		g.players[a]["momentum"] == 0,
		"Eryon: no fim do turno, com 11 ou mais, gasta todo o Momentum (%d)" % g.players[a]["momentum"],
	)

	# Eryon, 10+ Momentum after the gain: blows of 2 spread over the enemies (Leader included); below 10 nothing happens
	g = _new_game()
	_quiet(g)
	a = g.active
	var eryon_enemy: int = g.opponent(a)
	eryon = _put(g, a, "eryon")
	fodder = _put(g, a, "barao_estrondoso")
	g.players[a]["momentum"] = 7
	g.players[eryon_enemy]["leader_hp"] = 60
	g.activate(a, eryon.uid, fodder.uid)
	g._finish_turn()
	g.flush_events()
	check(
		g.players[a]["momentum"] == 0,
		"Eryon: com 11 de Momentum no fim do turno gasta todo o Momentum (%d)" % g.players[a]["momentum"],
	)
	check(
		g.players[eryon_enemy]["leader_hp"] == 46,
		"Eryon: 11 de Momentum = 7 golpes de 2 só no Líder (%d)" % g.players[eryon_enemy]["leader_hp"],
	)
	# 10 + 4 = 14 Momentum (past the Reservoir cap) = 10 blows = 20 damage
	g = _new_game()
	_quiet(g)
	a = g.active
	eryon_enemy = g.opponent(a)
	eryon = _put(g, a, "eryon")
	fodder = _put(g, a, "barao_estrondoso")
	g.players[a]["momentum"] = 10
	g.players[a]["battery"] = 2
	g.players[eryon_enemy]["leader_hp"] = 60
	g.activate(a, eryon.uid, fodder.uid)
	g._finish_turn()
	g.flush_events()
	check(
		g.players[eryon_enemy]["leader_hp"] == 40,
		"Eryon: 14 de Momentum = 10 golpes de 2 (%d)" % g.players[eryon_enemy]["leader_hp"],
	)
	check(
		g.players[a]["momentum"] == 0 and g.players[a]["battery"] == 2,
		"Eryon: gasta o Momentum e preserva a Bateria (%d/%d)" % [g.players[a]["momentum"], g.players[a]["battery"]],
	)
	g = _new_game()
	_quiet(g)
	a = g.active
	eryon_enemy = g.opponent(a)
	eryon = _put(g, a, "eryon")
	fodder = _put(g, a, "cobrador_de_pedagio_torto")
	g.players[a]["momentum"] = 5
	g.players[eryon_enemy]["leader_hp"] = 60
	g.activate(a, eryon.uid, fodder.uid)
	check(g.players[a]["momentum"] == 8, "Eryon: 5 + 3 de Momentum (%d)" % g.players[a]["momentum"])
	g.fire_trigger(eryon, "on_turn_end")
	g.flush_events()
	check(
		g.players[a]["momentum"] == 8 and g.players[eryon_enemy]["leader_hp"] == 60,
		"Eryon: terminando o turno com menos de 11 de Momentum não causa dano (%d / %d)"
		% [g.players[a]["momentum"], g.players[eryon_enemy]["leader_hp"]],
	)

	# the lowest case: exactly 11 Momentum = 7 blows of 2
	g = _new_game()
	_quiet(g)
	a = g.active
	eryon_enemy = g.opponent(a)
	eryon = _put(g, a, "eryon")
	g.players[a]["momentum"] = 11
	g.players[eryon_enemy]["leader_hp"] = 60
	g._finish_turn()
	g.flush_events()
	check(
		g.players[eryon_enemy]["leader_hp"] == 46 and g.players[a]["momentum"] == 0,
		"Eryon: terminar com 11 de Momentum dá 7 golpes de 2 (%d / %d)"
		% [g.players[eryon_enemy]["leader_hp"], g.players[a]["momentum"]],
	)

	# the point of waiting: the Momentum is spent on the Barão first, so at the end of the turn nothing is left to blow up
	g = _new_game()
	_quiet(g)
	a = g.active
	eryon_enemy = g.opponent(a)
	eryon = _put(g, a, "eryon")
	g.players[a]["momentum"] = 11
	g.players[eryon_enemy]["leader_hp"] = 60
	var spender := _put(g, a, "barao_estrondoso")
	g.refresh_scaling()
	_hit(g, spender)
	g.flush_events()
	var leader_hp_after_baron: int = g.players[eryon_enemy]["leader_hp"]
	g._finish_turn()
	g.flush_events()
	check(
		g.players[eryon_enemy]["leader_hp"] == leader_hp_after_baron,
		"Eryon: depois que o Barão gasta o Momentum, o fim do turno não dá golpes (%d -> %d)"
		% [leader_hp_after_baron, g.players[eryon_enemy]["leader_hp"]],
	)

	# the end-of-turn blows don't need the activation: ending the turn with 11+ Momentum is enough
	g = _new_game()
	_quiet(g)
	a = g.active
	eryon_enemy = g.opponent(a)
	eryon = _put(g, a, "eryon")
	g.players[a]["momentum"] = 12
	g.players[eryon_enemy]["leader_hp"] = 60
	g._finish_turn()
	g.flush_events()
	check(
		g.players[eryon_enemy]["leader_hp"] == 44 and g.players[a]["momentum"] == 0,
		"Eryon: sem ativar, terminar com 12 de Momentum dá 8 golpes de 2 (%d / %d)"
		% [g.players[eryon_enemy]["leader_hp"], g.players[a]["momentum"]],
	)

	# Barão with the real card: Ímpeto and Escudo are innate; the surge turns on at 11 Momentum
	var baron := _put(g, a, "barao_estrondoso")
	g.players[a]["momentum"] = 10
	g.refresh_scaling()
	check(
		g.atk_of(baron) == 5 and g.has_kw(baron, "impeto") and baron.shield
		and not g.has_kw(baron, "sobrepujanca") and baron.critico_total() == 0,
		"Barão: com 10 de Momentum já tem Ímpeto e Escudo, sem o bônus",
	)
	baron.shield = false
	g.players[a]["momentum"] = 11
	g.refresh_scaling()
	check(
		g.atk_of(baron) == 20 and g.has_kw(baron, "impeto") and not baron.shield
		and g.has_kw(baron, "sobrepujanca") and baron.critico_total() == 4,
		"Barão: com 11 de Momentum ganha +15, Sobrepujança e Crítico 4 sem renovar Escudo",
	)

	# Barão, Ao Atingir o Líder: a hit of 10+ with 10+ Momentum spends all plain Momentum (never the Bateria)
	g = _new_game()
	_quiet(g)
	a = g.active
	var baron_enemy: int = g.opponent(a)
	baron = _put(g, a, "barao_estrondoso")
	g.players[a]["momentum"] = 11
	g.players[a]["battery"] = 2
	g.refresh_scaling()
	g.players[baron_enemy]["leader_hp"] = 60
	_hit(g, baron)
	g.flush_events()
	# two blows of 22 (20 ATK + 2 of Crítico 4): the Momentum is spent only after BOTH, so the declared blow keeps the surge
	check(
		g.players[baron_enemy]["leader_hp"] == 16,
		"Barão: o gasto de Momentum espera os dois golpes, ambos com o surto (Líder com %d)" % g.players[baron_enemy]["leader_hp"],
	)
	check(
		g.players[a]["momentum"] == 0 and g.players[a]["battery"] == 2,
		"Barão: golpe de 10+ no Líder gasta todo o Momentum e preserva a Bateria (%d/%d)"
		% [g.players[a]["momentum"], g.players[a]["battery"]],
	)
	g = _new_game()
	_quiet(g)
	a = g.active
	baron_enemy = g.opponent(a)
	baron = _put(g, a, "barao_estrondoso")
	g.players[a]["momentum"] = 8
	g.refresh_scaling()
	g.players[baron_enemy]["leader_hp"] = 60
	_hit(g, baron)
	g.flush_events()
	check(
		g.players[a]["momentum"] == 8,
		"Barão: golpe de 5 no Líder (abaixo de 10) não gasta Momentum (%d)" % g.players[a]["momentum"],
	)

	# Cobrador de Pedágio Torto: only the oldest copy in play gives +1 Momentum
	var baseline_momentum := 0
	for copies in [0, 1, 3]:
		g = _new_game()
		_quiet(g)
		a = g.active
		for copy_number in copies:
			_put(g, a, "cobrador_de_pedagio_torto")
		g._start_turn(a, false)
		if copies == 0:
			baseline_momentum = int(g.players[a]["momentum"])
		else:
			check(
				int(g.players[a]["momentum"]) == baseline_momentum + 1,
				"Cobrador: %d cópia(s) em campo rendem só +1 Momentum (%d)" % [copies, g.players[a]["momentum"]],
			)
	g = _new_game()
	_quiet(g)
	a = g.active
	for copy_number in 2:
		_put(g, a, "cobrador_de_pedagio_torto")
	_fill_reservoir(g, a, GameState.MOMENTUM_CAP)
	g._start_turn(a, false)
	check(
		int(g.players[a]["momentum"]) == GameState.MOMENTUM_CAP + 1,
		"Cobrador: com o Reservatório cheio, as duas cópias rendem só +1 (%d)" % g.players[a]["momentum"],
	)
	# The Cobrador no longer restricts playable cards when it grants Momentum.
	g = _new_game()
	_quiet(g)
	a = g.active
	_put(g, a, "cobrador_de_pedagio_torto")
	_fill_reservoir(g, a, 4)
	g._start_turn(a, false)
	check(
		not g.is_play_restricted(a, CardDB.card("esqueleto_guerreiro")),
		"Cobrador: ganhar Momentum não restringe cartas de outras essências",
	)
	check(
		not g.is_play_restricted(a, CardDB.card("ajudante_de_gambiarra")),
		"Cobrador: ganhar Momentum mantém cartas neutras jogáveis",
	)
	g = _new_game()
	_quiet(g)
	a = g.active
	_put(g, a, "cobrador_de_pedagio_torto")
	_fill_reservoir(g, a, GameState.MOMENTUM_CAP)
	g._start_turn(a, false)
	check(
		not g.is_play_restricted(a, CardDB.card("esqueleto_guerreiro")),
		"Cobrador: sem ganho real de Momentum (já em 10) não há trava",
	)

	# Recado Urgente finds the Barão (or Gertrudes) anywhere in the deck
	g = _new_game()
	_quiet(g)
	a = g.active
	var deck: Array = g.players[a]["deck"]
	deck.push_front(Card.new(g._uid(), "barao_estrondoso", a))
	g._begin_search(a, { "card_ids": ["barao_estrondoso", "dona_gertrudes_fura_fila"] }, 0)
	check(g.phase == "search" and g.pending_search["cards"].size() == 1, "Recado Urgente: oferece só o Barão do deck")

	# Gertrudes in the deck is NOT offered, and with no Barão left the spell draws 1 card instead of whiffing
	g = _new_game()
	_quiet(g)
	a = g.active
	g.players[a]["deck"].push_front(Card.new(g._uid(), "dona_gertrudes_fura_fila", a))
	var hand_before: int = g.players[a]["hand"].size()
	g._begin_search(a, { "card_ids": ["barao_estrondoso"], "fallback_draw": 1 }, 0)
	check(
		g.phase == "search" and g.pending_search["cards"].is_empty(),
		"Recado Urgente: sem o Barão no deck mostra o deck todo, sem nada para escolher (Gertrudes não conta)",
	)
	var recado_whiff_events: Array = g.choose_search(a, 0)
	check(g.phase != "search" and _has_event(recado_whiff_events, "search_shuffle"), "Recado Urgente: sair do whiff embaralha o deck")
	check(
		g.players[a]["hand"].size() == hand_before + 1,
		"Recado Urgente: sem o Barão no deck compra 1 carta depois de embaralhar (%d)" % (g.players[a]["hand"].size() - hand_before),
	)

	# a deck with nothing in it has nothing to show: no window, just the consolation draw
	g = _new_game()
	_quiet(g)
	a = g.active
	g.players[a]["deck"].clear()
	var empty_hand_before: int = g.players[a]["hand"].size()
	g._begin_search(a, { "card_ids": ["barao_estrondoso"], "fallback_draw": 1 }, 0)
	check(g.phase != "search", "busca de deck inteiro: deck vazio não abre janela")

	# a whole-deck search shows every card in the deck's order (top first), every copy is offered, and the pick is mandatory
	g = _new_game()
	_quiet(g)
	a = g.active
	g.players[a]["deck"].clear()
	var whole_deck_order: Array = []
	for card_id in ["geodo_vivo", "bola_de_neve", "geodo_vivo", "bola_de_neve", "geodo_vivo"]:
		var whole_card := Card.new(g._uid(), card_id, a, "deck")
		g.players[a]["deck"].append(whole_card)
	for index in range(g.players[a]["deck"].size() - 1, -1, -1):
		whole_deck_order.append(g.players[a]["deck"][index].uid) # the top of the deck is the END of the array
	g._begin_search(a, { "card_ids": ["bola_de_neve"] }, 0)
	var shown_uids: Array = g.pending_search["looked_cards"].map(
		func(option: Dictionary):
			return int(option["uid"]),
	)
	check(
		g.phase == "search" and shown_uids == whole_deck_order,
		"busca de deck inteiro: mostra o deck todo na ordem, do topo ao fundo",
	)
	check(g.pending_search["cards"].size() == 2, "busca de deck inteiro: todas as cópias elegíveis são oferecidas")
	check(g.choose_search(a, 0).is_empty() and g.phase == "search", "busca de deck inteiro: com carta elegível, recusar é negado")
	var whole_opponent_view: Dictionary = StateView.snapshot(g, 1 - a)["pending_search"]
	check(
		whole_opponent_view["looked_cards"].is_empty() and whole_opponent_view["cards"].is_empty(),
		"busca de deck inteiro: o oponente não vê as cartas",
	)
	var picked_uid: int = int(g.pending_search["cards"][0]["uid"])
	var pick_events: Array = g.choose_search(a, picked_uid)
	check(
		g.phase != "search"
		and g.players[a]["hand"].any(
			func(card: Card):
				return card.uid == picked_uid,
		)
		and _has_event(pick_events, "search_shuffle") and g.players[a]["deck"].size() == 4,
		"busca de deck inteiro: a carta escolhida vai para a mão e o deck é embaralhado",
	)


## Eight cards added together (Vendedora de Grimório, Sorvetinho Derrete-Lento, Bicho Papão, Agora o Bicho vai Pegar,
## Jurema Falamansa, Goblin das Brasas, Esther, Jovahr) and the engine parameters they brought: search "discount",
## remove "max_target_cost", "unfreeze" + "unit_state", "keywords_until_owner_turn_end", "source_gain_per_kill", "per": "sacrificed_atk".
func _test_eight_new_cards() -> void:
	_tcard("t_eight_cost2_wall", 0, 30, [])
	CardDB.data()["cards"]["t_eight_cost2_wall"]["cost"] = 2
	_tcard("t_eight_cost3_wall", 0, 30, [])
	CardDB.data()["cards"]["t_eight_cost3_wall"]["cost"] = 3
	_tcard("t_eight_fat_three", 3, 3, [])
	_tcard("t_eight_frail_two", 0, 2, [])
	_tcard("t_eight_sturdy_five", 0, 5, [])
	_tspell("t_eight_book_spell", "lento", [])
	CardDB.data()["cards"]["t_eight_book_spell"]["cost"] = 3

	# Goblin das Brasas: dying puts 2 Queimadura markers on a random enemy unit
	var g := _new_game()
	_quiet(g)
	var goblin := _put(g, 0, "goblin_das_brasas")
	var burned_enemy := _put(g, 1, "t_eight_sturdy_five")
	_kill(g, goblin)
	check(
		int(burned_enemy.dot_markers.get("queimadura", 0)) == 2,
		"Goblin das Brasas: ao morrer põe 2 Queimadura numa unidade inimiga",
	)

	# Sorvetinho Derrete-Lento: dying raises the Bola de Neve level, and its base for the rest of the game
	g = _new_game()
	_quiet(g)
	var level_before: int = g.players[0]["snowball"]
	var base_before: int = g.players[0]["snowball_base"]
	var sorvetinho := _put(g, 0, "sorvetinho_derrete_lento")
	_kill(g, sorvetinho)
	check(
		g.players[0]["snowball"] == level_before + 1 and g.players[0]["snowball_base"] == base_before + 1,
		"Sorvetinho: ao morrer sobe a Bola de Neve em 1, de forma permanente",
	)

	# Bicho Papão: challenging a unit that costs 2 or less destroys it; a costlier one only takes the blow
	g = _new_game()
	_quiet(g)
	var bicho := _put(g, 0, "bicho_papao")
	var cheap_wall := _put(g, 1, "t_eight_cost2_wall")
	cheap_wall.exhausted = true
	_hit(g, bicho, cheap_wall.uid)
	check(g.find_unit(cheap_wall.uid) == null, "Bicho Papão: desafiar unidade de custo 2 a destrói")
	g = _new_game()
	_quiet(g)
	bicho = _put(g, 0, "bicho_papao")
	var costly_wall := _put(g, 1, "t_eight_cost3_wall")
	costly_wall.exhausted = true
	_hit(g, bicho, costly_wall.uid)
	check(
		g.find_unit(costly_wall.uid) != null and costly_wall.damage == 3,
		"Bicho Papão: unidade de custo 3 não é destruída, só leva o golpe",
	)

	# Agora o Bicho vai Pegar: fetches a Bicho Papão from the deck and buffs the ones already in play
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var fielded_bicho := _put(g, 0, "bicho_papao")
	var other_unit := _put(g, 0, "t_eight_fat_three")
	var deck_bicho := _stack_on_deck(g, 0, "bicho_papao")
	var spell_uid := _give(g, 0, "agora_o_bicho_vai_pegar")
	var attack_before: int = g.atk_of(fielded_bicho)
	g.play_card(0, spell_uid)
	g.pass_priority(1)
	check(g.phase == "search", "Agora o Bicho vai Pegar: abre a busca pelo Bicho Papão")
	g.choose_search(0, deck_bicho.uid)
	check(g.players[0]["hand"].has(deck_bicho), "Agora o Bicho vai Pegar: o Bicho Papão do deck vai para a mão")
	check(
		g.atk_of(fielded_bicho) == attack_before + 2 and g.has_kw(fielded_bicho, "impeto"),
		"Agora o Bicho vai Pegar: Bicho em campo ganha +2 de Ataque e Ímpeto",
	)
	check(
		g.atk_of(other_unit) == 3 and not g.has_kw(other_unit, "impeto"),
		"Agora o Bicho vai Pegar: outras unidades não são afetadas",
	)
	# with no Bicho Papão on the board the buff reaches nobody and nothing breaks
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var lonely := _put(g, 0, "t_eight_fat_three")
	spell_uid = _give(g, 0, "agora_o_bicho_vai_pegar")
	g.play_card(0, spell_uid)
	g.pass_priority(1)
	check(g.atk_of(lonely) == 3 and not g.has_kw(lonely, "impeto"), "Agora o Bicho vai Pegar: sem Bicho em campo ninguém é afetado")

	# Vendedora de Grimório: looks at the top 3, only a spell there can be taken, and it costs 1 less
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	g.players[0]["deck"].clear()
	_stack_on_deck(g, 0, "t_eight_fat_three")
	var found_spell := _stack_on_deck(g, 0, "t_eight_book_spell")
	_stack_on_deck(g, 0, "t_eight_fat_three")
	var seller_uid := _give(g, 0, "vendedora_de_grimorio")
	g.play_card(0, seller_uid)
	check(g.phase == "search" and g.pending_search["cards"].size() == 1, "Vendedora: só o feitiço entre as 3 do topo é elegível")
	g.choose_search(0, found_spell.uid)
	check(
		g.players[0]["hand"].has(found_spell) and g.cost_of(0, CardDB.card("t_eight_book_spell"), found_spell) == 2,
		"Vendedora: o feitiço pego custa 1 a menos",
	)

	# Jurema Falamansa: the chosen enemy gets Pacifista until the end of its owner's next turn
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var pacified_enemy := _put(g, 1, "t_eight_fat_three")
	var jurema_uid := _give(g, 0, "jurema_falamansa")
	g.play_card(0, jurema_uid)
	check(g.phase == "enter_target", "Jurema: pede a unidade inimiga")
	g.choose_enter_target(0, pacified_enemy.uid)
	if g.summon_window:
		g.pass_priority(1)
	check(g.has_kw(pacified_enemy, "pacifista"), "Jurema: a unidade escolhida fica com Pacifista")
	g.end_turn(0)
	check(g.active == 1 and g.has_kw(pacified_enemy, "pacifista"), "Jurema: Pacifista dura durante o turno do dono da unidade")
	g.end_turn(1)
	check(not g.has_kw(pacified_enemy, "pacifista"), "Jurema: Pacifista acaba no fim do turno do dono da unidade")

	# Esther: sacrificing an ally costs her Leader 2 and gives her Ímpeto and +X/+X (X = the sacrificed Ataque)
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var fodder := _put(g, 0, "t_eight_fat_three")
	var leader_before: int = g.players[0]["leader_hp"]
	var esther_uid := _give(g, 0, "esther")
	g.play_card(0, esther_uid)
	check(g.phase == "enter_target", "Esther: pede a unidade a sacrificar")
	g.choose_enter_target(0, fodder.uid)
	var esther := g.find_unit(esther_uid)
	check(
		g.find_unit(fodder.uid) == null and g.players[0]["leader_hp"] == leader_before - 2,
		"Esther: sacrifica o aliado e o Líder sofre 2",
	)
	check(
		g.atk_of(esther) == 6 and esther.hp_left() == 6 and g.has_kw(esther, "impeto"),
		"Esther: ganha +3/+3 (o Ataque do sacrificado) e Ímpeto",
	)
	# declining the sacrifice changes nothing
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var spared := _put(g, 0, "t_eight_fat_three")
	leader_before = g.players[0]["leader_hp"]
	esther_uid = _give(g, 0, "esther")
	g.play_card(0, esther_uid)
	g.choose_enter_target(0, 0)
	esther = g.find_unit(esther_uid)
	check(
		g.find_unit(spared.uid) != null and g.players[0]["leader_hp"] == leader_before
		and g.atk_of(esther) == 3 and not g.has_kw(esther, "impeto"),
		"Esther: recusar o sacrifício não muda nada",
	)

	# Jovahr: entering offers the very same Maré/Brasa choice as attacking
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var enter_victim := _put(g, 1, "t_eight_sturdy_five")
	var enter_jovahr_uid := _give(g, 0, "jovahr")
	g.play_card(0, enter_jovahr_uid)
	_pass_windows(g)
	check(
		g.phase == "effect_choice" and g.effect_choice_available(0) and g.effect_choice_available(1),
		"Jovahr: Ao Entrar abre a escolha Maré/Brasa",
	)
	g.choose_effect_option(0, 0, enter_victim.uid)
	check(enter_victim.is_frozen(), "Jovahr: Maré no Ao Entrar congela a unidade escolhida")
	# Jovahr, Maré: on attacking, the player picks one enemy and it is frozen (no Ao Entrar anymore)
	g = _new_game()
	_quiet(g)
	var tide_victim := _put(g, 1, "t_eight_sturdy_five")
	var tide_bystander := _put(g, 1, "t_eight_sturdy_five")
	var tide_jovahr := _put(g, 0, "jovahr")
	_hit(g, tide_jovahr)
	_pass_windows(g)
	check(
		g.phase == "effect_choice" and g.effect_choice_available(0) and g.effect_choice_available(1),
		"Jovahr: Ao Atacar abre a escolha Maré/Brasa",
	)
	g.choose_effect_option(0, 0, tide_victim.uid)
	check(tide_victim.is_frozen() and not tide_bystander.is_frozen(), "Jovahr: Maré congela só a unidade escolhida")
	# Jovahr, Brasa: every Congelada enemy takes 3 and 1 Queimadura then thaws; a kill gives +1 Ataque; others are untouched
	g = _new_game()
	_quiet(g)
	var jovahr := _put(g, 0, "jovahr")
	var doomed := _put(g, 1, "t_eight_frail_two")
	var frozen_survivor := _put(g, 1, "t_eight_sturdy_five")
	var not_frozen := _put(g, 1, "t_eight_sturdy_five")
	doomed.frozen = 99
	frozen_survivor.frozen = 99
	var jovahr_attack_before: int = g.atk_of(jovahr)
	_hit(g, jovahr)
	_pass_windows(g)
	g.choose_effect_option(0, 1)
	_pass_windows(g)
	check(g.find_unit(doomed.uid) == null, "Jovahr: Congelada com pouca Vida morre na Brasa")
	check(g.atk_of(jovahr) == jovahr_attack_before + 1, "Jovahr: ganha +1 de Ataque permanente pela morte")
	check(
		frozen_survivor.damage == 3 and int(frozen_survivor.dot_markers.get("queimadura", 0)) == 1 and not frozen_survivor.is_frozen(),
		"Jovahr: Congelada que sobrevive leva 3, 1 Queimadura e descongela",
	)
	check(not_frozen.damage == 0 and not not_frozen.dot_markers.has("queimadura"), "Jovahr: unidade não Congelada não é afetada")


## Ao Desafiar (on_challenge) and Rália: when she challenges a unit she throws a fixed 2 damage at up to 2
## different random enemy units (never the Leader), and that damage heals her Leader and herself.
func _test_ralia_deal_damage() -> void:
	var ralia_data: Dictionary = CardDB.card("ralia")
	check(
		ralia_data["atk"] == 3 and ralia_data["hp"] == 6 and ralia_data["keywords"] == ["intimidacao", "roubo_de_vida"] \
				and ralia_data.get("imune_critico", false),
		"Rália é 3/6 com Intimidação, Roubo de Vida e Desdém",
	)

	# hitting the face is not a challenge: only the 3 of the blow, no effect
	var g := _new_game()
	_quiet(g)
	var a := g.active
	var enemy := g.opponent(a)
	var ralia := _put(g, a, "ralia")
	g.players[enemy]["leader_hp"] = 99
	g.players[a]["leader_hp"] = g.players[a]["leader_max"] - 10
	ralia.damage = 5
	_hit(g, ralia)
	check(
		g.players[enemy]["leader_hp"] == 96,
		"Rália: atacar o Líder não é Desafiar, só o golpe de 3 (%d)" % g.players[enemy]["leader_hp"],
	)
	check(
		g.players[a]["leader_hp"] == g.players[a]["leader_max"] - 7,
		"Rália: atacar o Líder só cura 3 do golpe (%d)" % g.players[a]["leader_hp"],
	)
	check(ralia.damage == 5, "Rália: atacar o Líder não cura a própria Rália (%d)" % ralia.damage)

	# challenging with 4 enemy units in the pool: exactly 2 different picks of 2 each, the enemy Leader is never hit,
	# and the effect's own damage (no source) never fires it again
	_tcard("t_ralia_dummy", 0, 30, [])
	g = _new_game()
	_quiet(g)
	a = g.active
	enemy = g.opponent(a)
	ralia = _put(g, a, "ralia")
	var dummies: Array = []
	for i in 4:
		dummies.append(_put(g, enemy, "t_ralia_dummy"))
	for dummy: Card in dummies:
		dummy.exhausted = true
	g.players[enemy]["leader_hp"] = 99
	g.players[a]["leader_hp"] = g.players[a]["leader_max"] - 20
	_hit(g, ralia, dummies[0].uid)
	var effect_hits := 0
	var hit_twice := false
	for dummy: Card in dummies:
		var effect_damage := dummy.damage - (3 if dummy == dummies[0] else 0)
		effect_hits += effect_damage / 2
		hit_twice = hit_twice or effect_damage > 2
	check(g.players[enemy]["leader_hp"] == 99, "Rália: o efeito nunca acerta o Líder inimigo (%d)" % g.players[enemy]["leader_hp"])
	check(
		effect_hits == 2 and not hit_twice,
		"Rália: 2 unidades inimigas diferentes levam 2 cada (%d golpes, repetido: %s)" % [effect_hits, hit_twice],
	)
	check(
		g.players[a]["leader_hp"] == g.players[a]["leader_max"] - 13,
		"Rália: o golpe cura 3 e o efeito cura 4 (2 x 2) (%d)" % g.players[a]["leader_hp"],
	)

	# she dies to the counter-attack: the effect already resolved when she declared the challenge
	_tcard("t_ralia_brute", 9, 30, [])
	g = _new_game()
	_quiet(g)
	a = g.active
	enemy = g.opponent(a)
	ralia = _put(g, a, "ralia")
	var brute := _put(g, enemy, "t_ralia_brute")
	brute.exhausted = true
	g.players[enemy]["leader_hp"] = 99
	_hit(g, ralia, brute.uid)
	check(g.find_unit(ralia.uid) == null, "Rália: morre no revide de 9")
	check(
		brute.damage == 5 and g.players[enemy]["leader_hp"] == 99,
		"Rália morta no revide: o efeito já tinha batido 2 no bruto, e o Líder ficou intacto (bruto %d, Líder %d)"
		% [brute.damage, g.players[enemy]["leader_hp"]],
	)

	# a Silenciada Rália challenges with no Ao Desafiar
	g = _new_game()
	_quiet(g)
	a = g.active
	enemy = g.opponent(a)
	ralia = _put(g, a, "ralia")
	var silenced_target := _put(g, enemy, "t_ralia_dummy")
	silenced_target.exhausted = true
	g._apply_effect(enemy, { "action": "silence", "target": "enemy_unit" }, ralia.uid)
	g.players[enemy]["leader_hp"] = 99
	_hit(g, ralia, silenced_target.uid)
	check(
		g.players[enemy]["leader_hp"] == 99 and silenced_target.damage == 3,
		"Rália Silenciada: só o golpe de 3 na unidade, sem o efeito (Líder %d, alvo %d)"
		% [g.players[enemy]["leader_hp"], silenced_target.damage],
	)


## The generic play restriction (PlayRestriction + restrict_play + add_play_restriction): filters by
## essence, rarity, card type and cost, "only" vs "forbid", durations in turns, and catalog validation.
func _test_play_restrictions() -> void:
	var fire_spell := CardDB.card("bola_de_fogo") # ígnea, comum, magia, custo 2
	var fire_champion := CardDB.card("ronan") # ígnea, campeão, unidade, custo 4
	var fire_artifact := CardDB.card("manoplas_incandescentes") # ígnea, artefato
	var dark_unit := CardDB.card("esqueleto_guerreiro") # trevas, comum, unidade, custo 1
	var neutral_unit := CardDB.card("ajudante_de_gambiarra")

	var only_fire := { "mode": "only", "match": { "essence": ["furia"] } }
	check(
		not PlayRestriction.blocks(only_fire, fire_spell) and PlayRestriction.blocks(only_fire, dark_unit),
		"restrição: só ígneas barra a não ígnea",
	)
	check(PlayRestriction.blocks(only_fire, neutral_unit), "restrição: só ígneas barra também a neutra")
	var no_champions := { "mode": "forbid", "match": { "rarity": ["champion"] } }
	check(
		PlayRestriction.blocks(no_champions, fire_champion) and not PlayRestriction.blocks(no_champions, fire_spell),
		"restrição: proibir campeões",
	)
	var only_spells := { "mode": "only", "match": { "card_type": ["spell"] } }
	check(
		not PlayRestriction.blocks(only_spells, fire_spell) and PlayRestriction.blocks(only_spells, fire_champion)
		and PlayRestriction.blocks(only_spells, fire_artifact),
		"restrição: só magias barra unidade e artefato",
	)
	var cheap_only := { "mode": "only", "match": { "cost": { "op": "<=", "value": 2 } } }
	check(
		not PlayRestriction.blocks(cheap_only, dark_unit) and not PlayRestriction.blocks(cheap_only, fire_spell)
		and PlayRestriction.blocks(cheap_only, fire_champion),
		"restrição: só custo <= 2",
	)
	var expensive_forbidden := { "mode": "forbid", "match": { "cost": { "op": ">=", "value": 4 } } }
	check(
		PlayRestriction.blocks(expensive_forbidden, fire_champion) and not PlayRestriction.blocks(expensive_forbidden, fire_spell),
		"restrição: proibir custo >= 4",
	)
	var combined := { "mode": "forbid", "match": { "essence": ["furia"], "card_type": ["unit"] } }
	check(
		PlayRestriction.blocks(combined, fire_champion) and not PlayRestriction.blocks(combined, fire_spell)
		and not PlayRestriction.blocks(combined, dark_unit),
		"restrição: filtros combinados exigem todos",
	)

	# duration: turns 1 = rest of this turn only; turns 2 also covers the next turn (whoever's it is)
	var g := _new_game()
	_quiet(g)
	var a: int = g.active
	g.add_play_restriction(a, { "mode": "only", "match": { "essence": ["furia"] } })
	check(g.is_play_restricted(a, dark_unit) and not g.is_play_restricted(1 - a, dark_unit), "restrição: vale só para quem a recebeu")
	g._start_turn(1 - a, false)
	check(not g.is_play_restricted(a, dark_unit), "restrição de 1 turno acaba quando o próximo turno começa")
	g = _new_game()
	_quiet(g)
	a = g.active
	g.add_play_restriction(a, { "mode": "forbid", "match": { "rarity": ["champion"] }, "turns": 2 })
	g._start_turn(1 - a, false)
	check(g.is_play_restricted(a, fire_champion), "restrição de 2 turnos ainda vale no turno seguinte")
	g._start_turn(a, false)
	check(not g.is_play_restricted(a, fire_champion), "restrição de 2 turnos acaba no terceiro turno")

	# it blocks the real play paths: hand and the Encarnação
	g = _new_game()
	_quiet(g)
	a = g.active
	g.players[a]["momentum"] = 10
	var fire_spell_uid := _give(g, a, "bola_de_fogo")
	check(g.can_play(a, fire_spell_uid), "restrição: sem restrição a magia ígnea é jogável")
	g.add_play_restriction(a, { "mode": "forbid", "match": { "card_type": ["spell"] } })
	check(not g.can_play(a, fire_spell_uid), "restrição: proibir magias bloqueia can_play")

	# the restrict_play effect, on the controller and on the opponent
	g = _new_game()
	_quiet(g)
	a = g.active
	var restrict_rival := EffectRegistry.parse(
		{
			"action": "restrict_play",
			"target": "none",
			"who": "opponent",
			"restriction": { "mode": "only", "match": { "essence": ["neutra"] } },
		}
	)
	restrict_rival.apply(EffectContext.new(g, a), 0)
	check(
		g.is_play_restricted(1 - a, dark_unit) and not g.is_play_restricted(a, dark_unit),
		"restrict_play com who=opponent restringe o rival",
	)

	# catalog validation
	var essences: Dictionary = CardDB.data()["essences"]
	check(PlayRestriction.error_of(only_fire, essences) == "", "validação: regra válida passa")
	check(PlayRestriction.error_of({ "mode": "xx", "match": { "rarity": ["common"] } }, essences) != "", "validação: mode inválido")
	check(PlayRestriction.error_of({ "match": { } }, essences) != "", "validação: match vazio")
	check(PlayRestriction.error_of({ "match": { "essence": ["nao_existe"] } }, essences) != "", "validação: essência inexistente")
	check(PlayRestriction.error_of({ "match": { "rarity": ["raro_demais"] } }, essences) != "", "validação: raridade inexistente")
	check(PlayRestriction.error_of({ "match": { "card_type": ["terreno"] } }, essences) != "", "validação: tipo de carta inexistente")
	check(
		PlayRestriction.error_of({ "match": { "cost": { "op": "~", "value": 2 } } }, essences) != "",
		"validação: operador de custo inválido",
	)
	check(PlayRestriction.error_of({ "match": { "mana": [1] } }, essences) != "", "validação: filtro desconhecido")
	check(
		PlayRestriction.error_of({ "match": { "rarity": ["common"] }, "turns": 0 }, essences) != "",
		"validação: turns precisa ser >= 1",
	)


func _test_cortina_de_fumaca() -> void:
	# Cortina de Fumaça Barata: every ally unit gets Furtividade until its owner's next turn starts
	var g := _new_game()
	_quiet(g)
	var a := g.active
	var first_unit := _put(g, a, "esqueleto_guerreiro")
	var second_unit := _put(g, a, "esqueleto_guerreiro")
	var curtain := Card.new(g._uid(), "cortina_de_fumaca_barata", a, "hand")
	g.players[a]["hand"].append(curtain)
	g.players[a]["momentum"] = 10
	g.play_card(a, curtain.uid)
	g.flush_events()
	check(
		g.has_kw(first_unit, "furtividade") and g.has_kw(second_unit, "furtividade"),
		"Cortina de Fumaça: todas as unidades aliadas ganham Furtividade",
	)
	g._start_turn(a, false)
	check(
		not g.has_kw(first_unit, "furtividade") and not g.has_kw(second_unit, "furtividade"),
		"Cortina de Fumaça: a Furtividade acaba quando o turno do dono começa",
	)


func _test_champion_rework() -> void:
	# Jack: at the end of the turn he gains +1 Attack for each Momentum left, and no Vida
	var jack_game := _new_game()
	_quiet(jack_game)
	var jack := _put(jack_game, 0, "jack")
	var jack_attack_before := jack_game.atk_of(jack)
	var jack_health_before := jack.hp
	jack_game.players[0]["momentum"] = 3
	jack_game.fire_trigger(jack, "on_turn_end")
	jack_game.check_state()
	check(
		jack_game.atk_of(jack) == jack_attack_before + 3,
		"Jack: ganha +3 de Ataque com 3 de Momentum sobrando (%d)" % jack_game.atk_of(jack),
	)
	check(jack.hp == jack_health_before, "Jack: não ganha Vida")
	jack_game.players[0]["momentum"] = 0
	jack_game.fire_trigger(jack, "on_turn_end")
	jack_game.check_state()
	check(jack_game.atk_of(jack) == jack_attack_before + 3, "Jack: sem Momentum sobrando não ganha nada")

	# Kai's Ao Atacar damages the Leader without burning; only his combat damage burns.
	var kai_game := _new_game()
	_quiet(kai_game)
	var kai := _put(kai_game, 0, "kai")
	var kai_leader_hp := int(kai_game.players[1]["leader_hp"])
	_hit(kai_game, kai)
	check(
		int(kai_game.players[1]["leader_hp"]) == kai_leader_hp - 3 and kai_game.leader_dot_markers(1, "queimadura") == 1,
		"Kai: Ao Atacar (1) e dano de combate (2) machucam o Líder, mas só o dano de combate queima 1",
	)
	var kai_victim := _put(kai_game, 1, "geodo_vivo")
	kai_victim.dot_markers.clear()
	var kai_second := _put(kai_game, 0, "kai")
	kai_game.players[0]["attacked"] = false
	var markers_before := int(kai_victim.dot_markers.get("queimadura", 0))
	kai_game.deal_damage(kai_victim.uid, 1, kai_second)
	check(
		int(kai_victim.dot_markers.get("queimadura", 0)) == markers_before,
		"Kai: dano fora de combate causado por ele não deixa Queimadura",
	)
	var other_burn := kai_game.leader_dot_markers(1, "queimadura")
	kai_game.deal_damage(GameState.LEADER_UID[1], 1, null)
	check(kai_game.leader_dot_markers(1, "queimadura") == other_burn, "Kai: dano que não é dele não queima")

	# Ao Sobreviver a Dano fires only when the unit survives the hit; Ao Sofrer Dano fires even when it kills
	_tcard("t_avenger", 1, 3, [{ "trigger": "on_survive_damage", "action": "damage", "target": "enemy_leader", "amount": 2 }])
	_tcard("t_last_word", 1, 3, [{ "trigger": "on_damaged", "action": "damage", "target": "enemy_leader", "amount": 2 }])
	var avenger_game := _new_game()
	_quiet(avenger_game)
	var surviving_avenger := _put(avenger_game, 0, "t_avenger")
	var last_word_unit := _put(avenger_game, 0, "t_last_word")
	var enemy_life_before: int = avenger_game.players[1]["leader_hp"]
	avenger_game.deal_damage(surviving_avenger.uid, 1, null)
	avenger_game.check_state()
	check(avenger_game.players[1]["leader_hp"] == enemy_life_before - 2, "Ao Sobreviver a Dano: dispara quando a unidade sobrevive")
	avenger_game.deal_damage(surviving_avenger.uid, 5, null)
	avenger_game.check_state()
	check(avenger_game.players[1]["leader_hp"] == enemy_life_before - 2, "Ao Sobreviver a Dano: não dispara com dano letal")
	avenger_game.deal_damage(last_word_unit.uid, 1, null)
	avenger_game.check_state()
	check(avenger_game.players[1]["leader_hp"] == enemy_life_before - 4, "Ao Sofrer Dano: dispara quando a unidade sobrevive")
	avenger_game.deal_damage(last_word_unit.uid, 5, null)
	avenger_game.check_state()
	check(avenger_game.players[1]["leader_hp"] == enemy_life_before - 6, "Ao Sofrer Dano: dispara também com dano letal")

	# once_per_zone on a trigger: works once while the card stays in one zone
	_tcard(
		"t_once_zone",
		1,
		9,
		[{ "trigger": "on_survive_damage", "action": "buff", "target": "self", "atk": 1, "hp": 2, "once_per_zone": true }],
	)
	var zone_game := _new_game()
	_quiet(zone_game)
	var zone_unit := _put(zone_game, 0, "t_once_zone")
	var zone_atk_before: int = zone_game.atk_of(zone_unit)
	zone_game.deal_damage(zone_unit.uid, 1, null)
	zone_game.check_state()
	zone_game.deal_damage(zone_unit.uid, 1, null)
	zone_game.check_state()
	check(zone_game.atk_of(zone_unit) == zone_atk_before + 1, "once_per_zone: o gatilho só dá o bônus uma vez")

	# Regeneração subpack: Neco Sete-Vidas grows once, Penitente Ulisses punishes the enemy Leader once per turn
	var neco_game := _new_game()
	_quiet(neco_game)
	var neco := _put(neco_game, 0, "neco_sete_vidas")
	neco_game.deal_damage(neco.uid, 1, null)
	neco_game.check_state()
	neco_game.deal_damage(neco.uid, 1, null)
	neco_game.check_state()
	check(neco_game.atk_of(neco) == 2 and neco.hp == 5, "Neco Sete-Vidas: cresce +1/+2 só na primeira vez que sobrevive")
	check(neco_game.has_kw(neco, "regeneracao"), "Neco Sete-Vidas: ganha Regeneração ao sobreviver")
	var penitent_game := _new_game()
	_quiet(penitent_game)
	_put(penitent_game, 0, "penitente_ulisses")
	var wounded_ally := _put(penitent_game, 0, "neco_sete_vidas")
	var penitent_enemy_life: int = penitent_game.players[1]["leader_hp"]
	penitent_game.deal_damage(wounded_ally.uid, 1, null)
	penitent_game.check_state()
	penitent_game.deal_damage(wounded_ally.uid, 1, null)
	penitent_game.check_state()
	check(
		penitent_game.players[1]["leader_hp"] == penitent_enemy_life - 2,
		"Penitente Ulisses: 2 de dano no Líder inimigo, uma vez por turno",
	)

	# Isarelis: Ao Entrar can only pick an enemy unit with Vida <= 3 and destroys it (Escudo does not save it)
	_tcard("t_weak_foe", 1, 3, [])
	_tcard("t_strong_foe", 1, 4, [])
	var isa_game := _new_game()
	_quiet(isa_game)
	isa_game.players[0]["momentum"] = 10
	var weak_foe := _put(isa_game, 1, "t_weak_foe")
	var strong_foe := _put(isa_game, 1, "t_strong_foe")
	strong_foe.damage = 0
	var isarelis := _give(isa_game, 0, "isarelis")
	isa_game.play_card(0, isarelis)
	check(isa_game.phase == "enter_target", "Isarelis: pede o alvo ao entrar")
	var execution_targets := isa_game.valid_targets(0, isa_game.pending_enter["spec"], isarelis)
	check(
		execution_targets.has(weak_foe.uid) and not execution_targets.has(strong_foe.uid),
		"Isarelis: só dá para escolher inimigo com 3 de Vida ou menos",
	)
	check(isa_game.choose_enter_target(0, strong_foe.uid).is_empty(), "Isarelis: alvo com Vida acima de 3 é recusado")
	weak_foe.shield = true
	isa_game.choose_enter_target(0, weak_foe.uid)
	_resolve_stack(isa_game)
	check(isa_game.find_unit(weak_foe.uid) == null, "Isarelis: destrói o alvo mesmo com Escudo")
	check(isa_game.find_unit(strong_foe.uid) != null, "Isarelis: o inimigo forte fica")
	# a wounded big unit counts by its current Vida
	var wounded_game := _new_game()
	_quiet(wounded_game)
	var wounded := _put(wounded_game, 1, "t_strong_foe")
	wounded.damage = 1
	check(wounded_game.valid_targets(0, "weak_enemy_unit").has(wounded.uid), "Isarelis: unidade ferida entra pela Vida atual")


## Silêncio: the unit loses keywords, every ability and its buffs (back to the printed stats); David destroys the 4 strongest enemy units (Ataque 7+).
func _test_silence_and_david() -> void:
	CardDB.data()["cards"]["t_loud"] = {
		"name": "t_loud",
		"type": "unit",
		"rarity": "common",
		"essence": "neutra",
		"cost": 1,
		"atk": 3,
		"hp": 5,
		"keywords": ["provocacao", "escudo"],
		"art": "",
		"text": "",
		"flavor": "",
		"effects": [
			{ "trigger": "on_turn_start", "action": "damage", "target": "enemy_leader", "amount": 2 },
			{ "listen": "leader_damaged", "scope": "enemy", "action": "damage", "target": "own_leader", "amount": 1 },
		],
	}
	_tcard("t_silencer", 1, 1, [{ "trigger": "on_enter", "action": "silence", "target": "enemy_unit" }])

	# the silence itself, applied by a card (a chosen target)
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var loud := _put(g, 1, "t_loud")
	check(loud.has_kw("provocacao") and loud.shield, "Silêncio: a unidade começa com Provocação e Escudo")
	loud.atk += 2 # a buff received before the silence is lost with it
	var silencer := _give(g, 0, "t_silencer")
	g.play_card(0, silencer)
	check(g.phase == "enter_target", "Silêncio: pede o alvo ao entrar")
	g.choose_enter_target(0, loud.uid)
	_resolve_stack(g)
	loud = g.find_unit(loud.uid)
	check(loud.is_silenced(), "Silêncio: a unidade fica Silenciada")
	check(not loud.has_kw("provocacao") and not loud.shield, "Silêncio: perde Provocação e Escudo")
	check(loud.data()["effects"].is_empty(), "Silêncio: os efeitos somem dos dados da unidade")
	check(g.atk_of(loud) == 3 and loud.hp == 5, "Silêncio: volta ao Ataque e à Vida impressos (perde o buff)")
	# temporary buffs, damage already taken and a Vida buff that would not cover it
	var buffed := _put(g, 1, "t_loud")
	buffed.atk += 4
	buffed.hp += 3
	buffed.temp_atk = 2
	buffed.damage = 6 # 5 + 3 Vida: alive with 2 left; after the silence only 5 Vida remain
	buffed.silence()
	check(g.atk_of(buffed) == 3 and buffed.hp == 5, "Silêncio: buffs permanentes e temporários somem")
	check(buffed.hp_left() == 1, "Silêncio: o dano fica, mas a unidade nunca morre por perder Vida (sobra 1)")
	var leader_before: int = g.players[0]["leader_hp"]
	var own_leader_before: int = g.players[1]["leader_hp"]
	g.fire_trigger(loud, "on_turn_start")
	g.check_state()
	check(g.players[0]["leader_hp"] == leader_before, "Silêncio: o efeito Ao Iniciar o Turno não dispara mais")
	g.deal_damage(GameState.LEADER_UID[0], 1, null)
	g.check_state()
	check(g.players[1]["leader_hp"] == own_leader_before, "Silêncio: o Condicional (listen) não reage mais")
	leader_before = g.players[0]["leader_hp"]
	var copy := Card.from_dict(loud.to_dict(), "board", 1)
	check(copy.is_silenced() and not copy.has_kw("provocacao"), "Silêncio: sobrevive ao espelho de rede (to_dict/from_dict)")

	# an unsilenced twin still works (the silence is per unit, not per card)
	var twin := _put(g, 1, "t_loud")
	check(not twin.is_silenced() and twin.has_kw("provocacao"), "Silêncio: outra cópia da mesma carta não é afetada")
	leader_before = g.players[0]["leader_hp"]
	own_leader_before = g.players[1]["leader_hp"]
	g.fire_trigger(twin, "on_turn_start")
	g.check_state()
	check(g.players[0]["leader_hp"] == leader_before - 2, "Silêncio: a cópia sem Silêncio continua disparando")
	check(g.players[1]["leader_hp"] == own_leader_before - 1, "Silêncio: e o Condicional da cópia também reage")

	# David: the 4 strongest enemy units with Ataque 7 or more
	for attack in [7, 8, 9]:
		_tcard("t_atk_%d" % attack, attack, 3, [])
	var david_game := _new_game()
	_quiet(david_game)
	david_game.players[0]["momentum"] = 10
	var big_one := _put(david_game, 1, "t_atk_9")
	var big_two := _put(david_game, 1, "t_atk_9")
	var tied: Array = []
	for i in 3:
		tied.append(_put(david_game, 1, "t_atk_8"))
	var weak := _put(david_game, 1, "t_atk_7")
	var david := _give(david_game, 0, "david_ruina_dos_titas")
	david_game.play_card(0, david)
	_resolve_stack(david_game)
	check(
		david_game.find_unit(big_one.uid) == null and david_game.find_unit(big_two.uid) == null,
		"David: destrói as duas de Ataque 9",
	)
	var tied_survivors := tied.filter(
		func(unit: Card) -> bool:
			return david_game.find_unit(unit.uid) != null,
	)
	check(tied_survivors.size() == 1, "David: no empate pela última vaga, 2 das 3 de Ataque 8 caem e 1 fica")
	check(david_game.find_unit(weak.uid) != null, "David: unidade de Ataque 7 fica atrás das mais fortes quando há 4 alvos maiores")
	check(david_game.find_unit(david) != null, "David: ele mesmo (6/4) fica em campo")

	# fewer than 4 qualify: all of them go, and no dice are rolled
	var few_game := _new_game()
	_quiet(few_game)
	few_game.players[0]["momentum"] = 10
	var only_big := _put(few_game, 1, "t_atk_9")
	var only_weak := _put(few_game, 1, "t_atk_7")
	var rng_state_before := few_game.rng.state
	few_game.play_card(0, _give(few_game, 0, "david_ruina_dos_titas"))
	_resolve_stack(few_game)
	check(
		few_game.find_unit(only_big.uid) == null and few_game.find_unit(only_weak.uid) == null,
		"David: com menos de 4 qualificadas, destrói todas as de Ataque 7+",
	)
	check(few_game.rng.state == rng_state_before, "David: sem empate cruzando o corte, não rola dado")


## Plays `card_id` from player p's hand, aims it at `target_uid` (a unit's Ao Entrar asks for it, a spell/artifact takes it
## with the play) and resolves the stack. Returns the uid the card had in the hand.
func _play_aimed(g: GameState, p: int, card_id: String, target_uid: int) -> int:
	var hand_uid := _give(g, p, card_id)
	if CardDB.card(card_id)["type"] == "unit":
		g.play_card(p, hand_uid)
		if g.phase == "enter_target":
			g.choose_enter_target(p, target_uid)
	else:
		g.play_card(p, hand_uid, target_uid)
	_resolve_stack(g)
	return hand_uid


## True when player p has a card of this kind in the given zone ("hand", "graveyard"...).
func _zone_has(g: GameState, p: int, zone: String, card_id: String) -> bool:
	return g.players[p][zone].any(
		func(card: Card) -> bool:
			return card.card_id == card_id,
	)


## The neutral "tech" pack: targeted answers, Mala Sem Alça and the three doublers.
func _test_tech_cards() -> void:
	_tcard("t_plain", 1, 4, [])
	CardDB.data()["cards"]["t_flyer"] = {
		"name": "t_flyer",
		"type": "unit",
		"rarity": "common",
		"essence": "neutra",
		"cost": 1,
		"atk": 1,
		"hp": 4,
		"keywords": ["voo"],
		"art": "",
		"effects": [],
		"text": "",
		"flavor": "",
	}
	CardDB.data()["cards"]["t_wall"] = {
		"name": "t_wall",
		"type": "unit",
		"rarity": "common",
		"essence": "neutra",
		"cost": 1,
		"atk": 1,
		"hp": 6,
		"armor": 2,
		"keywords": ["provocacao", "escudo"],
		"art": "",
		"effects": [],
		"text": "",
		"flavor": "",
	}
	_tcard("t_token", 1, 1, [])
	CardDB.data()["cards"]["t_token"]["token"] = true

	# Remendeira de Esquina: heals the own Leader
	var g := _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	g.players[0]["leader_max"] = 100
	g.players[0]["leader_hp"] = 20
	_play_aimed(g, 0, "remendeira_de_esquina", GameState.LEADER_UID[0])
	check(g.players[0]["leader_hp"] == 23, "Remendeira: cura 3 do Líder")

	# Estilingueiro Teimoso: 2 damage, only to an enemy with Voo
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var flyer := _put(g, 1, "t_flyer")
	var grounded := _put(g, 1, "t_plain")
	var flying_targets := g.valid_targets(0, "enemy_flying_unit")
	check(flying_targets.has(flyer.uid) and not flying_targets.has(grounded.uid), "Estilingueiro: só mira unidade com Voo")
	_play_aimed(g, 0, "estilingueiro_teimoso", flyer.uid)
	check(flyer.damage == 2 and grounded.damage == 0, "Estilingueiro: 2 de dano na unidade com Voo")

	# Saltador de Cerca: the Provocação is gone until the end of the turn
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var wall := _put(g, 1, "t_wall")
	_play_aimed(g, 0, "saltador_de_cerca", wall.uid)
	check(not wall.has_kw("provocacao"), "Saltador: o alvo perde Provocação")
	g.end_turn(0)
	check(wall.has_kw("provocacao"), "Saltador: a Provocação volta no fim do turno")

	# Furador de Casca: no Escudo, no Armadura
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	wall = _put(g, 1, "t_wall")
	check(wall.shield and g.armor_of(wall) == 2, "Furador: o alvo começa com Escudo e Armadura 2")
	_play_aimed(g, 0, "furador_de_casca", wall.uid)
	check(not wall.shield and g.armor_of(wall) == 0, "Furador: Escudo e Armadura somem")

	# Tia Odete: destroys every enemy ficha and nothing else
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var token_one := _put(g, 1, "t_token")
	var token_two := _put(g, 1, "t_token")
	var real_unit := _put(g, 1, "t_plain")
	var own_token := _put(g, 0, "t_token")
	_play_aimed(g, 0, "tia_odete_faz_tudo", 0)
	check(g.find_unit(token_one.uid) == null and g.find_unit(token_two.uid) == null, "Tia Odete: destrói as fichas inimigas")
	check(
		g.find_unit(real_unit.uid) != null and g.find_unit(own_token.uid) != null,
		"Tia Odete: poupa unidades normais e fichas aliadas",
	)

	# Desmontador de Quinquilharia: destroys a free-standing enemy artifact
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var relic := Card.new(g._uid(), "t_relic", 1, "relics")
	CardDB.data()["cards"]["t_relic"] = {
		"name": "t_relic",
		"type": "artifact",
		"rarity": "common",
		"essence": "neutra",
		"cost": 1,
		"effects": [],
		"text": "",
		"flavor": "",
		"art": "",
	}
	g.players[1]["relics"].append(relic)
	_play_aimed(g, 0, "desmontador_de_quinquilharia", relic.uid)
	check(g.players[1]["relics"].is_empty(), "Desmontador: destrói o artefato inimigo")

	# Zeladora Shhh: silences
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	wall = _put(g, 1, "t_wall")
	_play_aimed(g, 0, "zeladora_shhh", wall.uid)
	check(wall.is_silenced() and not wall.has_kw("provocacao"), "Zeladora Shhh: silencia a unidade")

	# Capa de Última Hora: Escudo for an ally
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var plain := _put(g, 0, "t_plain")
	_play_aimed(g, 0, "capa_de_ultima_hora", plain.uid)
	check(plain.shield, "Capa de Última Hora: a unidade ganha Escudo")

	# Mala Sem Alça: +1/+1, returns to the hand only when the unit DIES
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	plain = _put(g, 0, "t_plain")
	_play_aimed(g, 0, "mala_sem_alca", plain.uid)
	check(g.atk_of(plain) == 2 and g.hp_left(plain) == 5, "Mala: a unidade ganha +1/+1")
	plain.damage = 99
	g.check_state()
	check(_zone_has(g, 0, "hand", "mala_sem_alca"), "Mala: volta para a mão quando a unidade morre")
	check(not _zone_has(g, 0, "graveyard", "mala_sem_alca"), "Mala: não fica no cemitério")
	g = _new_game()
	_quiet(g)
	g.players[0]["momentum"] = 10
	var second := _put(g, 0, "t_plain")
	_play_aimed(g, 0, "mala_sem_alca", second.uid)
	check(not _zone_has(g, 0, "hand", "mala_sem_alca"), "Mala: depois de jogada, sai da mão")
	g._release_equipment(second) # the unit leaves without dying (a bounce or a banish)
	g.check_state()
	check(
		_zone_has(g, 0, "graveyard", "mala_sem_alca") and not _zone_has(g, 0, "hand", "mala_sem_alca"),
		"Mala: se a unidade só sai (sem morrer), a Mala fica no cemitério",
	)

	# Arauto Repeteco: other units' Ao Entrar happen twice, two Arautos still only twice
	_tcard("t_enter_hit", 1, 3, [{ "trigger": "on_enter", "action": "damage", "target": "enemy_leader", "amount": 2 }])
	g = _new_game()
	_quiet(g)
	var leader_before: int = g.players[1]["leader_hp"]
	_put(g, 0, "t_enter_hit")
	check(g.players[1]["leader_hp"] == leader_before - 2, "Arauto: sem o Arauto o Ao Entrar acontece uma vez")
	var herald := _put(g, 0, "arauto_repeteco")
	check(g.players[1]["leader_hp"] == leader_before - 2, "Arauto: o Ao Entrar do próprio Arauto não é dobrado (ele não tem nenhum)")
	_put(g, 0, "arauto_repeteco")
	leader_before = g.players[1]["leader_hp"]
	_put(g, 0, "t_enter_hit")
	check(
		g.players[1]["leader_hp"] == leader_before - 4,
		"Arauto: com Arautos o Ao Entrar acontece duas vezes (e dois Arautos não dão quatro)",
	)
	check(herald != null, "Arauto: continua em campo")

	# Coveiro Bis: Ao Morrer twice, including when the Coveiro dies along with the unit
	_tcard("t_death_hit", 1, 3, [{ "trigger": "on_death", "action": "damage", "target": "enemy_leader", "amount": 2 }])
	g = _new_game()
	_quiet(g)
	var death_unit := _put(g, 0, "t_death_hit")
	leader_before = g.players[1]["leader_hp"]
	death_unit.damage = 99
	g.check_state()
	check(g.players[1]["leader_hp"] == leader_before - 2, "Coveiro: sem o Coveiro o Ao Morrer acontece uma vez")
	var gravedigger := _put(g, 0, "coveiro_bis")
	death_unit = _put(g, 0, "t_death_hit")
	leader_before = g.players[1]["leader_hp"]
	death_unit.damage = 99
	g.check_state()
	check(g.players[1]["leader_hp"] == leader_before - 4, "Coveiro: com o Coveiro o Ao Morrer acontece duas vezes")
	death_unit = _put(g, 0, "t_death_hit")
	leader_before = g.players[1]["leader_hp"]
	death_unit.damage = 99
	gravedigger.damage = 99
	g.check_state()
	check(g.players[1]["leader_hp"] == leader_before - 4, "Coveiro: morrendo junto com a unidade ainda dobra o Ao Morrer dela")

	# Contador Exagerado: text Constantes count double (and never stack)
	_tcard("t_scaler", 1, 1, [{ "trigger": "constante", "action": "scale", "per": "own_graveyard_units", "atk": 1, "hp": 1 }])
	g = _new_game()
	_quiet(g)
	var scaler := _put(g, 0, "t_scaler")
	for i in 3:
		g.players[0]["graveyard"].append(Card.new(g._uid(), "t_plain", 0, "graveyard"))
	g.refresh_scaling()
	check(g.atk_of(scaler) == 4, "Contador: sem ele, +1 por unidade do cemitério (1+3)")
	_put(g, 0, "contador_exagerado")
	g.refresh_scaling()
	check(g.atk_of(scaler) == 7, "Contador: com ele conta em dobro (1+6)")
	_put(g, 0, "contador_exagerado")
	g.refresh_scaling()
	check(g.atk_of(scaler) == 7, "Contador: dois Contadores não dão x4")


## Isarelis' Ao Atingir o Líder destroys the most wounded enemy unit that has Vida <= 3 (an execution).
func _test_isarelis_hit_leader() -> void:
	_tcard("t_big_foe", 1, 8, [])
	var g := _new_game()
	_quiet(g)
	var isarelis := _put(g, 0, "isarelis") # first, so her Ao Entrar has nobody to execute
	var unhurt := _put(g, 1, "t_big_foe")
	var healthy_wounded := _put(g, 1, "t_big_foe")
	healthy_wounded.damage = 2 # Vida 6: wounded, but too healthy to be executed
	var low_a := _put(g, 1, "t_big_foe")
	low_a.damage = 5 # Vida 3
	var low_b := _put(g, 1, "t_big_foe")
	low_b.damage = 6 # Vida 2: the most wounded of the executable ones
	g.fire_trigger(isarelis, "on_hit_leader")
	g.check_state()
	check(g.find_unit(low_b.uid) == null, "Isarelis: Ao Atingir o Líder destrói a mais ferida com 3 de Vida ou menos")
	check(
		g.find_unit(unhurt.uid) != null and g.find_unit(healthy_wounded.uid) != null and g.find_unit(low_a.uid) != null,
		"Isarelis: não destrói as outras (sem ferida, Vida acima de 3, menos ferida)",
	)
	g.fire_trigger(isarelis, "on_hit_leader")
	g.check_state()
	check(g.find_unit(low_a.uid) == null, "Isarelis: no golpe seguinte vai para a próxima mais ferida")
	g.fire_trigger(isarelis, "on_hit_leader")
	g.check_state()
	check(
		g.find_unit(unhurt.uid) != null and g.find_unit(healthy_wounded.uid) != null,
		"Isarelis: sem ferida elegível, não destrói ninguém",
	)


func _test_hermes_pragueiro() -> void:
	_tcard("t_herm_victim", 1, 3, [])
	var g := _new_game()
	_quiet(g)
	var hermes := _put(g, 0, "hermes_pragueiro")
	var own_token := _put(g, 0, "pombo_de_praca")
	var own_unit := _put(g, 0, "t_herm_victim")
	var enemy_token := _put(g, 1, "pombo_de_praca")
	g._move_dead_units()
	check(g.has_kw(own_token, "toxico"), "Hermes: ficha aliada tem Tóxico")
	check(not g.has_kw(own_unit, "toxico"), "Hermes: unidade aliada que não é ficha não ganha Tóxico")
	check(not g.has_kw(enemy_token, "toxico"), "Hermes: ficha inimiga não ganha Tóxico")

	var poisoned := _put(g, 1, "t_herm_victim")
	var bystander := _put(g, 1, "t_herm_victim")
	var clean := _put(g, 1, "t_herm_victim")
	g.add_dot_markers(poisoned, "veneno", 3)
	_kill(g, clean)
	check(int(bystander.dot_markers.get("veneno", 0)) == 0, "Hermes: morte sem Veneno não passa nada")
	_kill(g, poisoned)
	var passed := 0
	for enemy_unit in g.players[1]["board"]:
		passed += int(enemy_unit.dot_markers.get("veneno", 0))
	check(passed == 3, "Hermes: os 3 marcadores de Veneno da unidade morta passam para outra inimiga (%d)" % passed)

	# the contagion ignores immunity: a Veneno-immune unit is the only possible target and still gets the markers
	_tcard("t_herm_immune", 1, 6, [])
	CardDB.data()["cards"]["t_herm_immune"]["element"] = "veneno"
	var enemy_board: Array = g.players[1]["board"]
	while not enemy_board.is_empty():
		_kill(g, enemy_board[0])
	var immune := _put(g, 1, "t_herm_immune")
	var immune_source := _put(g, 1, "t_herm_victim")
	g.add_dot_markers(immune_source, "veneno", 2)
	_kill(g, immune_source)
	check(int(immune.dot_markers.get("veneno", 0)) == 2, "Hermes: o contágio ignora a imunidade a Veneno")

	# a lone poisoned unit has no one to pass them to: they go to the enemy Leader; an allied death never triggers the contagion
	_kill(g, immune)
	var lone := _put(g, 1, "t_herm_victim")
	g.add_dot_markers(lone, "veneno", 2)
	var leader_before := g.leader_dot_markers(1, "veneno")
	_kill(g, lone)
	check(g.leader_dot_markers(1, "veneno") == leader_before + 1, "Hermes: sem outra unidade inimiga o Líder inimigo herda metade (2 -> 1)")
	for case: Array in [[1, 1], [5, 2]]:
		var carrier := _put(g, 1, "t_herm_victim")
		g.add_dot_markers(carrier, "veneno", case[0])
		leader_before = g.leader_dot_markers(1, "veneno")
		_kill(g, carrier)
		check(g.leader_dot_markers(1, "veneno") == leader_before + case[1], "Hermes: o Líder herda metade arredondada para baixo, mínimo 1 (%d -> %d)" % [case[0], case[1]])
	g.add_dot_markers(own_unit, "veneno", 2)
	var enemy_probe := _put(g, 1, "t_herm_victim")
	_kill(g, own_unit)
	check(int(enemy_probe.dot_markers.get("veneno", 0)) == 0, "Hermes: morte de aliada envenenada não contagia")
	g.players[0]["board"].erase(hermes)


func _test_zelador_vinicius_rangel() -> void:
	_tcard("t_zel_plain", 1, 3, [])
	var cases := [
		{ "tokens": 3, "label": "3 fichas", "sacrificed": 2, "destroyed": true },
		{ "tokens": 2, "label": "2 fichas", "sacrificed": 2, "destroyed": true },
		{ "tokens": 1, "label": "1 ficha", "sacrificed": 0, "destroyed": false },
		{ "tokens": 0, "label": "nenhuma ficha", "sacrificed": 0, "destroyed": false },
	]
	for case: Dictionary in cases:
		var g := _new_game()
		_quiet(g)
		g.players[0]["momentum"] = 3
		var plain_ally := _put(g, 0, "t_zel_plain")
		var tokens: Array = []
		for i in int(case["tokens"]):
			tokens.append(_put(g, 0, "pombo_de_praca"))
		var enemy := _put(g, 1, "t_zel_plain")
		g.play_card(0, _give(g, 0, "zelador_vinicius_rangel"))
		if g.phase == "enter_target":
			g.choose_enter_target(0, enemy.uid)
		g.flush_events()
		g._move_dead_units()
		var tokens_left := 0
		for token: Card in tokens:
			if g.find_unit(token.uid) != null:
				tokens_left += 1
		var label: String = case["label"]
		check(int(case["tokens"]) - tokens_left == int(case["sacrificed"]), "Zelador (%s): sacrifica %d fichas (sobraram %d)" % [label, int(case["sacrificed"]), tokens_left])
		check((g.find_unit(enemy.uid) == null) == bool(case["destroyed"]), "Zelador (%s): inimigo destruído = %s" % [label, str(case["destroyed"])])
		check(g.find_unit(plain_ally.uid) != null, "Zelador (%s): aliada que não é ficha nunca é sacrificada" % label)


func _test_maria_helena() -> void:
	var cd := CardDB.card("maria_helena")
	check(int(cd["cost"]) == 5 and int(cd["atk"]) == 0 and int(cd["hp"]) == 12, "Santa Maria Helena: continua custo 5 e vira 0/12")
	check(int(cd["leader_damage_reduction"]) == 3, "Santa Maria Helena: redução do primeiro dano é 3")

	var g := _new_game()
	_quiet(g)
	g.players[0]["leader_max"] = 100
	g.players[0]["leader_hp"] = 20
	var maria := _put(g, 0, "maria_helena")
	check(maria.hp == 12, "Santa Maria Helena: Vida base 12")
	g.fire_trigger(maria, "on_turn_start")
	g.check_state()
	check(g.players[0]["leader_hp"] == 22, "Santa Maria Helena: cura 2 no início do turno")

	var before: int = g.players[0]["leader_hp"]
	check(
		g.deal_damage(GameState.LEADER_UID[0], 5, null) == 2 and g.players[0]["leader_hp"] == before - 2,
		"Santa Maria Helena: primeiro dano do turno é reduzido em 3",
	)
	before = g.players[0]["leader_hp"]
	check(
		g.deal_damage(GameState.LEADER_UID[0], 5, null) == 5 and g.players[0]["leader_hp"] == before - 5,
		"Santa Maria Helena: danos seguintes do mesmo turno não são reduzidos",
	)

	g._start_turn(0, false)
	before = g.players[0]["leader_hp"]
	check(
		g.deal_damage(GameState.LEADER_UID[0], 2, null) == 1 and g.players[0]["leader_hp"] == before - 1,
		"Santa Maria Helena: a redução nunca transforma dano em menos de 1 e reinicia no turno seguinte",
	)


## The AI gives back a champion that came to the Reservatório when the hand does not need that Momentum.
func _test_ai_reservoir_return() -> void:
	for needs_momentum in [false, true]:
		var g := _new_game()
		_quiet(g)
		var a := g.active
		var o := 1 - a
		g.end_turn(a)
		g.players[a]["deck"].push_front(Card.new(g._uid(), "ronan", a, "deck"))
		g.end_turn(o)
		g.players[a]["hand"].clear()
		if needs_momentum:
			_give(g, a, "ronan")
		var champion: Card = g.players[a]["reservoir"].back()
		check(champion.card_id == "ronan", "IA/Reservatório: o champion do fundo do deck entrou no Reservatório")
		SimpleAI.step(g, a)
		if needs_momentum:
			check(g.players[a]["reservoir"].has(champion), "IA/Reservatório: mantém o champion quando a mão precisa do Momentum")
		else:
			check(not g.players[a]["reservoir"].has(champion), "IA/Reservatório: devolve o champion quando a mão não precisa do Momentum")


## Start of the turn: the bottom deck card enters the Reservatório; giving it back puts it face-up at the bottom and
## the next turn brings 2 (never more); spending Momentum outside the Bateria closes the chance to give it back.
func _test_reservoir_turn_card() -> void:
	var g := _new_game()
	_quiet(g)
	var a := g.active
	var o := 1 - a
	g.end_turn(a)
	check(g.reservoir_returnable_uids(a).is_empty(), "Reservatório: fora do próprio turno não há carta para devolver")
	var bottom_card: Card = g.players[a]["deck"].front()
	g.end_turn(o)
	check(
		g.players[a]["reservoir"].size() == 1 and g.players[a]["reservoir"].has(bottom_card) and not bottom_card.exhausted,
		"Reservatório: a carta do fundo do deck entra desvirada no início do turno",
	)
	check(g.reservoir_returnable_uids(a) == [bottom_card.uid], "Reservatório: a carta do turno pode ser devolvida")
	check(g.reservoir_returnable_uids(o).is_empty(), "Reservatório: o oponente não pode devolver nada no turno alheio")
	var deck_size: int = g.players[a]["deck"].size()
	g.return_reservoir_card(a, bottom_card.uid)
	check(
		g.players[a]["reservoir"].is_empty() and g.players[a]["deck"].size() == deck_size + 1 and bottom_card.zone == "deck",
		"Reservatório: a carta devolvida volta ao deck",
	)
	check(
		g.players[a]["deck"].front() == bottom_card and bottom_card.face_up_in_deck,
		"Reservatório: a carta devolvida fica desvirada no fundo, sem embaralhar",
	)
	check(not g.can_return_reservoir_card(a, bottom_card.uid), "Reservatório: a mesma carta não é devolvida duas vezes")

	g.end_turn(a)
	g.end_turn(o)
	var returnable: Array = g.reservoir_returnable_uids(a)
	check(g.players[a]["reservoir"].size() == 2 and returnable.size() == 2, "Reservatório: depois de devolver, o turno seguinte traz 2 cartas")
	check(
		not g.players[a]["reservoir"].has(bottom_card) and g.players[a]["deck"].front() == bottom_card,
		"Reservatório: a carta desvirada no fundo é pulada",
	)
	g._shuffle(g.players[a]["deck"])
	check(not bottom_card.face_up_in_deck, "Reservatório: embaralhar o deck vira de novo a carta devolvida")
	for uid in returnable:
		g.return_reservoir_card(a, uid)
	check(g.players[a]["reservoir"].is_empty(), "Reservatório: cada carta da compensação pode ser devolvida")

	g.end_turn(a)
	g.end_turn(o)
	check(g.players[a]["reservoir"].size() == 2, "Reservatório: a compensação não acumula (continua 2)")
	g.end_turn(a)
	g.end_turn(o)
	check(g.players[a]["reservoir"].size() == 3, "Reservatório: sem devolver, volta a 1 carta por turno")

	var turn_uid: int = g.reservoir_returnable_uids(a)[0]
	g.players[a]["battery"] = 1
	g._pay(a, 1, true)
	check(g.can_return_reservoir_card(a, turn_uid), "Reservatório: gastar da Bateria não fecha a devolução")
	g.players[a]["momentum_float"] = 1
	g._sync_reservoir_momentum(a)
	g._pay(a, 1, false)
	check(not g.can_return_reservoir_card(a, turn_uid), "Reservatório: gastar Momentum fora da Bateria fecha a devolução")

	g.players[a]["reservoir"].clear()
	for _index in g.momentum_cap(a):
		g.players[a]["reservoir"].append(Card.new(g._uid(), "bola_de_fogo", a, "reservoir"))
	var full_deck: int = g.players[a]["deck"].size()
	g.end_turn(a)
	g.end_turn(o)
	check(
		g.players[a]["reservoir"].size() == g.momentum_cap(a) and g.players[a]["deck"].size() == full_deck - 1,
		"Reservatório: cheio, não recebe a carta do fundo (o deck só perde a compra)",
	)


## The free starting Reservatório card (bottom of the deck when the mulligan ends) can be given back on its owner's
## first turn, like the card of the turn; a starting card already spent before that turn cannot.
func _test_reservoir_opening_card() -> void:
	var g := _new_game()
	var first := g.active
	var second := 1 - first
	var first_card: Card = g.players[first]["reservoir"].front()
	var second_card: Card = g.players[second]["reservoir"].front()
	check(g.reservoir_returnable_uids(first).has(first_card.uid), "Carta inicial: quem começa pode devolver a sua no 1º turno")
	check(not g.reservoir_returnable_uids(second).has(second_card.uid), "Carta inicial: o outro jogador não devolve no turno alheio")
	var deck_size: int = g.players[first]["deck"].size()
	g.return_reservoir_card(first, first_card.uid)
	check(
		not g.players[first]["reservoir"].has(first_card) and g.players[first]["deck"].size() == deck_size + 1,
		"Carta inicial: devolvida, volta ao deck",
	)
	check(
		g.players[first]["deck"].front() == first_card and first_card.face_up_in_deck,
		"Carta inicial: fica desvirada no fundo, sem embaralhar",
	)
	g.end_turn(first)
	check(g.reservoir_returnable_uids(second).has(second_card.uid), "Carta inicial: o segundo jogador pode devolver a sua no 1º turno dele")
	g.end_turn(second)
	check(
		g.players[first]["reservoir"].size() == 3, # the turn-1 card stayed, plus 2 on the next turn
		"Carta inicial: depois de devolvê-la, o turno seguinte traz 2 cartas",
	)
	check(not g.reservoir_returnable_uids(first).has(first_card.uid), "Carta inicial: só vale no 1º turno")

	var spent := _new_game()
	var spent_second := 1 - spent.active
	var spent_card: Card = spent.players[spent_second]["reservoir"].front()
	spent_card.exhausted = true
	spent.end_turn(spent.active)
	check(
		not spent.reservoir_returnable_uids(spent_second).has(spent_card.uid),
		"Carta inicial: já gasta antes do turno, não pode ser devolvida",
	)


## Without Eletroad no hand card can be stored; when it enters (Líder not ahead on Vida) 1 can, only that turn.
## Espírito Carregado moves the top of the deck into the Reservatório while the Reservatório is small or smaller than the enemy's.
func _test_reservoir_store_effects() -> void:
	var g := _new_game()
	_quiet(g)
	var p := g.active
	g.players[p]["reservoir_stored_turn"] = -1
	g.players[p]["reservoir_stored_count"] = 0
	var first_uid := _give(g, p, "bola_de_fogo")
	var second_uid := _give(g, p, "bola_de_fogo")
	check(g.reservoir_store_limit(p) == 0, "Eletroad: sem ele não se armazena carta da mão")
	check(not g.can_store_in_reservoir(p, first_uid), "Eletroad: sem ele o depósito da mão é recusado")
	var enemy := g.opponent(p)
	g.players[p]["leader_hp"] = int(g.players[enemy]["leader_hp"]) + 1
	_put(g, p, "eletroad")
	check(g.reservoir_store_limit(p) == 0, "Eletroad: com o Líder à frente em Vida não libera depósito")
	g.players[p]["leader_hp"] = int(g.players[enemy]["leader_hp"])
	_put(g, p, "eletroad")
	check(g.reservoir_store_limit(p) == 1, "Eletroad: ao entrar com Vida igual libera 1 depósito neste turno")
	var reservoir_backup: Array = g.players[p]["reservoir"].duplicate()
	_fill_reservoir(g, p, g.momentum_cap(p))
	g.players[p]["reservoir_stored_turn"] = -1
	check(not g.can_store_in_reservoir(p, first_uid), "Eletroad: com o Reservatório no teto o depósito é recusado")
	g.players[p]["reservoir"] = reservoir_backup
	g._sync_reservoir_momentum(p)
	check(g.can_store_in_reservoir(p, first_uid), "Eletroad: o primeiro depósito do turno é permitido")
	check(g.can_store_in_reservoir(p, _give(g, p, "cristal_de_momentum")), "Eletroad: o Cristal de Momentum também pode ser depositado")
	g.store_in_reservoir(p, first_uid)
	check(not g.can_store_in_reservoir(p, second_uid), "Eletroad: o segundo depósito do turno é recusado")
	g.end_turn(p)
	g.end_turn(enemy)
	check(g.reservoir_store_limit(p) == 0, "Eletroad: no turno seguinte o depósito não está mais liberado")

	var deck_before: int = g.players[p]["deck"].size()
	var reservoir_before: int = g.players[p]["reservoir"].size()
	var ready_before: int = g.reservoir_ready(p)
	_put(g, p, "espirito_carregado")
	check(g.players[p]["deck"].size() == deck_before - 1, "Espírito Carregado: a carta do topo sai do deck")
	check(g.players[p]["reservoir"].size() == reservoir_before + 1, "Espírito Carregado: a carta do topo vai para o Reservatório")
	check(g.players[p]["reservoir"].back().exhausted, "Espírito Carregado: a carta entra virada no Reservatório")
	check(g.reservoir_ready(p) == ready_before, "Espírito Carregado: a carta virada não dá Momentum no mesmo turno")
	_fill_reservoir(g, p, 7)
	_fill_reservoir(g, enemy, 7)
	reservoir_before = g.players[p]["reservoir"].size()
	_put(g, p, "espirito_carregado")
	check(g.players[p]["reservoir"].size() == reservoir_before, "Espírito Carregado: com 7 cartas contra 7 não faz nada")
	_fill_reservoir(g, enemy, 8)
	_put(g, p, "espirito_carregado")
	check(g.players[p]["reservoir"].size() == reservoir_before + 1, "Espírito Carregado: com 7 cartas contra 8 do oponente entra mesmo assim")
	g.players[p]["deck"].clear()
	_fill_reservoir(g, p, 3)
	reservoir_before = g.players[p]["reservoir"].size()
	_put(g, p, "espirito_carregado")
	check(g.players[p]["reservoir"].size() == reservoir_before, "Espírito Carregado: com o deck vazio não faz nada")


func _test_art_crop() -> void:
	var tall_art := Vector2(1000, 2000)
	var window := Vector2(106, 98)
	var plain := CardView.art_source_rect(tall_art, window, { })
	check(
		is_equal_approx(plain.size.x, 1000.0) and is_equal_approx(plain.position.y, 0.0),
		"art_crop: sem recorte a arte preenche a largura e fica no topo",
	)
	var moved := CardView.art_source_rect(tall_art, window, { "y": 1.0 })
	check(is_equal_approx(moved.end.y, 2000.0), "art_crop: y=1 encosta a janela no fim da arte")
	var zoomed := CardView.art_source_rect(tall_art, window, { "zoom": 2.0, "x": 0.0, "y": 0.0 })
	check(is_equal_approx(zoomed.size.x, 500.0) and is_equal_approx(zoomed.position.x, 0.0), "art_crop: zoom 2 mostra metade da arte")
	var past_edges := CardView.art_source_rect(tall_art, window, { "zoom": 9.0, "x": 5.0, "y": -3.0 })
	check(Rect2(Vector2.ZERO, tall_art).encloses(past_edges), "art_crop: x, y e zoom absurdos continuam dentro da arte")
	for card_id in CardDB.data()["cards"]:
		check(
			not CardDB.errors().any(
				func(error: String):
					return error.contains("art_crop") and error.contains(card_id),
			),
			"art_crop inválido em %s" % card_id,
		)


func _test_art_cache_limit() -> void:
	var art_files: Array[String] = []
	for card_id in CardDB.data()["cards"]:
		var art_file: String = CardDB.card(card_id).get("art", "")
		if art_file != "" and not art_files.has(art_file):
			art_files.append(art_file)
		if art_files.size() >= 10:
			break
	check(art_files.size() == 10, "cache de artes: o teste precisa de 10 artes diferentes")
	var original_limit := GraphicsQuality.art_cache_limit
	CardView._tex_cache.clear()

	# Sem limite (PC): tudo que foi mostrado continua carregado.
	GraphicsQuality.art_cache_limit = 0
	for art_file in art_files:
		CardView.texture(art_file)
	check(CardView._tex_cache.size() == 10, "cache de artes: sem limite nenhuma arte é descartada")

	# Com limite (celular): a arte sem uso há mais tempo é a primeira a sair.
	CardView._tex_cache.clear()
	GraphicsQuality.art_cache_limit = 4
	for index in 4:
		CardView.texture(art_files[index])
	CardView.texture(art_files[0]) # usar de novo a mais antiga a renova
	CardView.texture(art_files[4]) # estoura o limite: a menos usada agora é a arte 1
	check(CardView._tex_cache.size() == 4, "cache de artes: nunca passa do limite")
	check(
		CardView._tex_cache.has(art_files[0]) and not CardView._tex_cache.has(art_files[1]),
		"cache de artes: sai a arte sem uso há mais tempo, não a mais antiga",
	)
	check(CardView.texture(art_files[1]) != null, "cache de artes: uma arte descartada carrega de novo quando pedida")

	# A pré-carga carrega as miniaturas, não as artes cheias.
	CardView._tex_cache.clear()
	CardView._thumbnail_cache.clear()
	CardView.queue_art_preload([art_files[0]])
	CardView.load_queued_arts()
	check(CardView._thumbnail_cache.has(art_files[0]) and CardView._tex_cache.is_empty(),
		"cache de artes: a pré-carga carrega só a miniatura")
	var small_copy := CardView.thumbnail(art_files[0])
	check(small_copy != null and small_copy.get_width() <= CardView.THUMBNAIL_WIDTH,
		"cache de artes: a miniatura é a cópia pequena")

	GraphicsQuality.art_cache_limit = original_limit
	CardView._art_preload_queue.clear()
	CardView._tex_cache.clear()
