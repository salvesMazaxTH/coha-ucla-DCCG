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
	ck(deck.size() == 15, "real 15-card fixture")
	ck(not Opening.validate_deck(deck, ["devocao"]).any(func(e): return e.begins_with("Escolha")), "one domain may be selected")
	ck(Opening.validate_deck(deck, ["devocao", "fluxo"]).is_empty(), "two domains")
	ck(not Opening.validate_deck(deck, ["devocao", "natureza", "fluxo"]).is_empty(), "three domains refused")
	ck(not Opening.validate_deck(deck, ["trevas"]).is_empty(), "off-domain refused")
	ck(not Opening.validate_deck(deck.slice(1), ["devocao", "fluxo"]).is_empty(), "14 refused")
	var doubled := deck.duplicate()
	doubled[0] = doubled[1]
	ck(not Opening.validate_deck(doubled, ["devocao", "fluxo"]).is_empty(), "duplicate refused")
	doubled[0] = Opening.CRYSTAL
	ck(not Opening.validate_deck(doubled, ["devocao", "fluxo"]).is_empty(), "crystal excluded from deck")
	for first in 2:
		var game := Opening.new()
		ck(game.start(deck, ["devocao", "fluxo"], deck, ["devocao", "fluxo"], first, 42).is_empty(), "match starts for either seat")
		var s := game.snapshot()
		var second := 1 - first
		ck(s.turn == 1 and s.active == first and s.players[first].hand.size() == 3 and s.players[first].deck.size() == 12, "first skips the draw and no mulligan")
		ck(s.players[second].hand.size() == 4 and s.players[second].hand.count(Opening.CRYSTAL) == 1 and s.players[second].deck.size() == 12, "second has three plus one crystal")
		game.begin_next_turn()
		s = game.snapshot()
		ck(s.turn == 2 and s.active == second and s.players[second].hand.size() == 5 and s.players[second].deck.size() == 11, "second draws on first turn")
		game.begin_next_turn()
		s = game.snapshot()
		ck(s.players[first].hand.size() == 4 and s.players[first].deck.size() == 11, "first resumes normal draw")
	quit(failures)
