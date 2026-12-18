extends SceneTree
const Opening := preload("res://scripts/ucla35/opening_match.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, name: String) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failures += 1
func run() -> void:
	var deck: Array = preload("res://data/ucla35/prebuilts.json").data.farol.cards.duplicate()
	ck(deck.size() == 20, "real 20-card fixture")
	ck(not Opening.validate_deck(deck, ["devocao"]).any(func(e): return e.begins_with("Escolha")), "one domain may be selected")
	ck(Opening.validate_deck(deck, ["devocao", "fluxo"]).is_empty(), "two domains")
	ck(not Opening.validate_deck(deck, ["devocao", "natureza", "fluxo"]).is_empty(), "three domains refused")
	ck(not Opening.validate_deck(deck, ["trevas"]).is_empty(), "off-domain refused")
	ck(not Opening.validate_deck(deck.slice(1), ["devocao", "fluxo"]).is_empty(), "19 refused")
	ck(not Opening.validate_quantities(["aldren_bastiao_dos_vivos", "aldren_bastiao_dos_vivos"]).is_empty(), "duplicated Champion refused")
	var elites: Array[String] = []
	for card_id in CardDB.data()["cards"]:
		if Opening.is_elite(card_id):
			elites.append(String(card_id))
		if elites.size() == 13:
			break
	ck(Opening.validate_quantities(elites.slice(0, 12)).is_empty(), "12 Elite copies accepted")
	ck(not Opening.validate_quantities(elites).is_empty(), "13 Elite copies refused")
	var doubled := deck.duplicate()
	ck(Opening.validate_deck(deck, ["devocao","fluxo"]).is_empty(), "ordinary second copy accepted")
	doubled[0] = doubled[1]
	ck(not Opening.validate_deck(doubled, ["devocao", "fluxo"]).is_empty(), "ordinary third copy refused")
	doubled[0] = Opening.CRYSTAL
	ck(not Opening.validate_deck(doubled, ["devocao", "fluxo"]).is_empty(), "crystal excluded from deck")
	for first in 2:
		var game := Opening.new()
		ck(game.start(deck, ["devocao", "fluxo"], deck, ["devocao", "fluxo"], first, 42).is_empty(), "match starts for either seat")
		var s := game.snapshot()
		var full: Array = s.players[first].deck + s.players[first].hand
		ck(full.count("acolito_do_canto_baixo") == 2, "both copies dealt independently into draw pile or hand")
		var second := 1 - first
		ck(s.turn == 1 and s.active == first and s.players[first].hand.size() == 3 and s.players[first].deck.size() == 17, "first skips the draw and no mulligan")
		ck(s.players[second].hand.size() == 4 and s.players[second].hand.count(Opening.CRYSTAL) == 1 and s.players[second].deck.size() == 17, "second has three plus one crystal")
		game.begin_next_turn()
		s = game.snapshot()
		ck(s.turn == 2 and s.active == second and s.players[second].hand.size() == 5 and s.players[second].deck.size() == 16, "second draws on first turn")
		game.begin_next_turn()
		s = game.snapshot()
		ck(s.players[first].hand.size() == 4 and s.players[first].deck.size() == 16, "first resumes normal draw")
	quit(failures)
