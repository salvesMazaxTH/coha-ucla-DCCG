extends SceneTree
const Opening := preload("res://scripts/ucla35/opening_match.gd")
const Builder := preload("res://scripts/ucla35/local_deck_builder.gd")
const Decks := preload("res://data/ucla35/prebuilts.json")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func run() -> void:
	var farol: Dictionary = Decks.data.farol
	var brasa: Dictionary = Decks.data.brasa
	var allowed: Array = farol.cards + brasa.cards + ["fenix_menor","ronan","rusco","sentenca_do_badalo","raia_do_contrafluxo","ilva_irma_dos_tigres","tigre_do_capim_alto","marco_andante","david_ruina_dos_titas","dona_marta_a_morte","jeff","sarga_quebra_porticos","neria_guia_do_vau","kaelma_ponta_da_incursao","nesra_ladra_de_juramentos","arauto_repeteco","tercio_calador_de_ecos","veto_do_limiar","negacao_de_neraqa","basilio_regente_das_bandeiras","durvan_o_ultimo_abrigo","pira_mundo","ivran_memoria_dos_caminhos","capita_bone_de_lado","maressa_regente_do_brado","pacto_de_mortalha","oferenda_ao_vazio","revivente_eterno","cientista_da_morte","necrofago_espectral","esqueleto_guerreiro","rei_gelado","bloco_glacial","sivara_arauta_da_primeira_estrela","contracorrente","lanca_das_mares","naelthos","aren_marevoth","guardiao_do_piso_encerado","cruzada_pe_de_chumbo","irma_gaze_limpa","nerithia","picada_surpresa","ponto_final_sem_virgula","o_arquivista","engenheiro_louco","guardia_dos_ninhos","contador_exagerado","geada_relampago","investida_da_manada","esther","rato_do_ossuario","ultima_badalada","lucien","naira_raiz_do_trovao","raizes_profundas","eletroad","espirito_carregado","a_vagante_sombria","voltexz","fulgurvoltz","varkhess_o_implacavel","o_espiritomante",Opening.CRYSTAL]
	var wrong: Array = []
	for id in CardDB.data().cards:
		if bool(CardDB.card(id).get("unreleased",false)) == (id in allowed):
			wrong.append(id)
	ck(wrong.is_empty(),"entire catalog is gated by the exact release allowlist")
	var counts := {"devocao":0,"fluxo":0}
	for id: String in CardDB.data().cards:
		if not Builder.is_playable(id):
			continue
		for domain: String in CardDB.essences_of(CardDB.card(id)):
			if counts.has(domain):
				counts[domain] += 1
	ck(counts.devocao == 18 and counts.fluxo == 17, "18 Devoção cards and 17 Fluxo cards, counting multicolored cards in both")
	ck(Opening.validate_deck(farol.cards,farol.domains).is_empty() and Opening.validate_deck(brasa.cards,brasa.domains).is_empty(),"both actual prebuilts remain legal")
	var edit_brasa: Array = brasa.cards.duplicate()
	edit_brasa[0] = "isarelis"
	ck(Opening.validate_deck(edit_brasa,brasa.domains).any(func(e): return e.ends_with("isarelis.")), "unreleased Isarelis is blocked even in an otherwise valid list")
	edit_brasa[0] = "fenix_menor"
	var edit_farol: Array = farol.cards.duplicate()
	edit_farol[0] = "sentenca_do_badalo"
	ck(Opening.validate_deck(edit_brasa,brasa.domains).is_empty() and Opening.validate_deck(edit_farol,farol.domains).is_empty(),"Fenix and Sentenca are legal outside prebuilts")
	edit_farol[0] = Opening.CRYSTAL
	ck(not Opening.validate_deck(edit_farol,farol.domains).is_empty(),"Crystal remains outside the draw deck")
	var maressa := CardDB.card("maressa_regente_do_brado")
	ck(CardDB.essences_of(maressa).has("natureza") and CardDB.essences_of(maressa).has("furia"), "Maressa is both Natureza and Furia")
	ck(ResourceLoader.exists("res://assets/portraits/" + maressa.art), "Maressa has imported full-size art")
	var game := Opening.new()
	ck(game.start(farol.cards,farol.domains,brasa.cards,brasa.domains,0,10).is_empty() and Opening.CRYSTAL in game.snapshot().players[1].hand,"second player still receives the Crystal")
	quit(failures)
