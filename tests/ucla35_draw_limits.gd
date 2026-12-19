extends SceneTree
const Opening := preload("res://scripts/ucla35/opening_match.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1
func run() -> void:
	var deck: Array = preload("res://data/ucla35/prebuilts.json").data.farol.cards.duplicate()
	var ucla := Opening.new()
	ck(ucla.start(deck, ["devocao", "fluxo"], deck, ["devocao", "fluxo"], 0, 33).is_empty(), "legal game initializes")
	var received := []
	ucla.changed.connect(func(value): received.append(value))
	ck(ucla.draw(0, 4) == 3, "multi-draw stops exactly at six")
	var full := ucla.snapshot()
	ck(full.players[0].hand.size() == 6 and full.players[0].deck.size() == deck.size() - Opening.HAND_LIMIT, "remaining cards stay in deck")
	ck(ucla.draw(0, 1) == 0 and ucla.snapshot() == full and received.size() == 1, "full hand has no side effects or event")
	ucla.begin_next_turn()
	ucla.begin_next_turn()
	ck(ucla.snapshot().players[0] == full.players[0], "full hand skips normal draw without discarding")
	ucla._players[0].hand.clear()
	ucla._players[0].deck.clear()
	var empty := ucla.snapshot()
	var sent := received.size()
	ck(ucla.draw(0, 12) == 0 and ucla.snapshot() == empty and received.size() == sent, "empty draw never deals damage or emits")
	var old := GameState.new("agua", "fogo", 19)
	var pl: Dictionary = old.players[0]
	pl.hand.clear()
	old._draw(0, 10)
	ck(GameState.HAND_LIMIT == 6 and pl.hand.size() == 6, "retained inherited draw respects same cap")
	var size_before: int = pl.deck.size()
	old.flush_events()
	old._draw(0, 1)
	ck(pl.deck.size() == size_before and old.flush_events().is_empty(), "inherited full draw leaves deck and history untouched")
	pl.deck.clear()
	pl.hand.clear()
	var hp: int = pl.leader_hp
	old._draw(0, 3)
	ck(pl.leader_hp == hp and pl.hand.is_empty() and old.flush_events().is_empty(), "retained inherited empty draw never deals damage")
	quit(failures)
