extends SceneTree

const IVRAN := "ivran_memoria_dos_caminhos"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func fixture() -> GameState:
	var g := GameState.new("fogo", "agua", 311)
	g.mulligan(0, [])
	g.mulligan(1, [])
	g.phase = "main"
	g.step = "main1"
	g.active = 0
	g.priority = 0
	g.window = ""
	g.stack.clear()
	g.summon_window = false
	g.auto_pass = [false, false]
	g.players[0]["mana_sources"] = [true, true, true, true, true, true]
	g._sync_mana(0)
	return g

func put(g: GameState, id: String, p := 0) -> Card:
	var card := Card.new(g._uid(), id, p, "board")
	card.enter_board(false)
	g.players[p]["board"].append(card)
	return card

func resolve(g: GameState, target := 0) -> void:
	for _i in 56:
		g.stack_system().settle()
		if g.phase == "enter_target" and target > 0:
			g.choose_enter_target(g.decider(), target)
		elif g.stack.is_empty() and g.entering_queue.is_empty() and not g.summon_window:
			return
		elif g.phase == "main" or g.phase == "combat":
			g.pass_priority(g.priority)
		else:
			return

func enter(g: GameState, target := 0) -> void:
	var ivran := Card.new(g._uid(), IVRAN, 0, "hand")
	g.players[0]["hand"].append(ivran)
	ck(not g.play_card(0, ivran.uid).is_empty(), "play Ivran through the normal hand action")
	resolve(g, target)
	ck(g.stack.is_empty() and g.entering_queue.is_empty(), "all entry triggers finish")

func _run() -> void:
	var d := CardDB.card(IVRAN)
	ck(d.get("cost") == 6 and d.get("atk") == 4 and d.get("hp") == 4 and d.get("rarity") == "mythic", "Ivran catalog")
	ck(not str(CardDB.errors()).contains(IVRAN) and DeckDB.commander_card_fits(IVRAN, "varkhess_o_implacavel"), "catalog validates and Varkhess can include Ivran")
	var g := fixture()
	put(g, "arauto_repeteco")
	put(g, "ilva_irma_dos_tigres")
	put(g, "cartomante_de_praca")
	put(g, IVRAN) # not eligible; otherwise this could recurse
	put(g, "cartomante_de_praca", 1)
	var before: int = g.players[0]["hand"].size()
	enter(g)
	ck(g.players[0]["board"].filter(func(c: Card): return c.card_id == "tigre_do_capim_alto").size() == 2, "one Ilva replay doubled by Arauto, not four Tiger summons")
	ck(g.players[0]["hand"].size() == before + 2, "one ally draw is doubled; enemy draw and second Ivran were not selected")
	var shots := fixture()
	put(shots, "garimpeira_do_veio_cego")
	put(shots, "cartomante_de_praca")
	put(shots, "condutor_da_tempestade")
	enter(shots)
	var distinct := int(shots.players[0]["relics"].size() > 0) + int(shots.players[0]["hand"].size() > before) + int(shots.mana_orb_count(0) > 6)
	ck(distinct == 2, "with three eligible allies precisely two distinct ones are selected")
	var aimed := fixture()
	put(aimed, "wendy_pingo_curto")
	var foe := put(aimed, "sentinela_dorminhoca", 1)
	enter(aimed, foe.uid)
	ck(foe.damage == 1, "an aimed replay asks for a fresh target and resolves")
	for folder in ["portraits", "portrait_thumbs"]:
		ck(ResourceLoader.exists("res://assets/%s/%s" % [folder, d.get("art", "")]), folder + " art imported")
	quit(failures)
