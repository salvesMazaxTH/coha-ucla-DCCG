extends SceneTree

const Opening := preload("res://scripts/ucla35/opening_match.gd")
const DiscardView := preload("res://scripts/ucla35/formation_discard_hud.gd")
const PanelView := preload("res://scripts/ucla35/formation_mulligan_hud.gd")
const BASE := preload("res://data/ucla35/prebuilts.json")
const FULL := preload("res://data/ucla35/formation_prebuilts.json")
var failures := 0
var decisions := []

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	failures += int(not ok)

func run() -> void:
	var normal := Opening.new()
	var base: Dictionary = BASE.data.farol
	ck(normal.start(base.cards, base.domains, base.cards, base.domains, 0, 43).is_empty() and normal._turn == 1 and not normal.is_mulligan(), "standard begins immediately, without mulligan")
	ck(not normal.choose_mulligan(0, true) and Opening.CRYSTAL in normal.snapshot().players[1].hand, "standard cannot mulligan and its crystal is unchanged")
	var game := Opening.new()
	var deck: Dictionary = FULL.data.farol
	var errors := game.start(deck.cards, deck.domains, deck.cards, deck.domains, 0, 43, Opening.FORMATION_FORMAT)
	var start := game.snapshot()
	ck(errors.is_empty() and start.active == -1 and start.turn == 0 and start.mulligan and start.mulligan_done == [false, false] and not game.begin_next_turn(), "formation waits for two decisions before turn one")
	ck(start.players[0].hand.size() == 6 and start.players[1].hand.size() == 6, "both opening hands contain six cards, before the crystal")
	ck(game.choose_mulligan(1, true) and game.is_mulligan() and not game.choose_mulligan(1, true), "second seat may independently redraw first, but never twice")
	var redraw := game.snapshot()
	ck(redraw.players[1].hand.size() == 6 and redraw.players[1].deck.size() == 44 and not Opening.CRYSTAL in redraw.players[1].hand, "redraw has no penalty and crystal waits for both players")
	var count_before: Array = start.players[1].hand + start.players[1].deck
	var count_after: Array = redraw.players[1].hand + redraw.players[1].deck
	count_before.sort()
	count_after.sort()
	ck(count_before == count_after, "hand returns to deck without creating or losing cards")
	ck(game.choose_mulligan(0, false), "first seat keeps")
	var after := game.snapshot()
	ck(after.turn == 1 and after.active == 0 and not after.mulligan and after.players[0].hand == start.players[0].hand and after.players[1].hand.size() == 7 and after.players[1].hand.back() == Opening.CRYSTAL, "first keeps six, second gains crystal, then the first turn starts")
	var compare := Opening.new()
	compare.start(deck.cards, deck.domains, deck.cards, deck.domains, 0, 43, Opening.FORMATION_FORMAT)
	compare.choose_mulligan(0, false)
	compare.choose_mulligan(1, true)
	ck(after.players == compare.snapshot().players, "redraw is deterministic independent of which seat answers first")

	ck(game.draw(0, 3) == 3 and game.excess_cards(0) == 2, "formation draws are not blocked above seven")
	var before_cleanup: Array = game.snapshot().players[0].hand
	ck(game.discard_excess(1, [0, 1]).is_empty() and game.discard_excess(0, [0]).is_empty() and game.discard_excess(0, [0, 0]).is_empty() and game.discard_excess(0, [0, 99]).is_empty() and game.snapshot().players[0].hand == before_cleanup, "reject wrong seat, partial choice, and duplicate or out of range indexes")
	ck(game.discard_excess(0,[8, 0]) == [before_cleanup[0], before_cleanup[8]] and game.excess_cards(0) == 0 and game.snapshot().players[0].hand.size() == 7, "selected copies discard and return their IDs in hand order")
	ck(normal.draw(0, 14) == 3 and normal.snapshot().players[0].hand.size() == 6 and normal.excess_cards(0) == 0, "standard draws are still capped at six")
	var hud := PanelView.new()
	root.add_child(hud)
	hud.decision_requested.connect(func(seat: int, redraw_hand: bool): decisions.append([seat, redraw_hand]))
	ck(not hud.visible, "opening panel starts hidden")
	hud.present(1, 3)
	hud._exchange.pressed.emit()
	hud._keep.pressed.emit()
	ck(decisions == [[1, true]], "Mulligar emits once and locks both buttons")
	hud.present(1, 3, true)
	hud._keep.pressed.emit()
	ck(decisions == [[1, true]] and hud._heading.text == "AGUARDANDO MÃO", "waiting state does not expose another decision")
	hud.present(0, 3)
	hud._keep.pressed.emit()
	hud.dismiss()
	ck(decisions == [[1, true], [0, false]] and not hud.visible, "next seat can keep, then panel dismisses")
	hud.queue_free()
	var discards := []
	var inspected := []
	var discard_ui := DiscardView.new()
	root.add_child(discard_ui)
	discard_ui.discard_requested.connect(func(seat: int, indices: Array): discards.append([seat, indices]))
	discard_ui.card_inspected.connect(func(id: String): inspected.append(id))
	discard_ui.present(0, before_cleanup, 2)
	ck(discard_ui.visible and discard_ui._picks.size() == 9 and discard_ui._confirm.disabled, "cleanup displays every card and locks confirm until exact count")
	discard_ui._toggle(8)
	discard_ui._toggle(0)
	discard_ui._toggle(1)
	ck(discard_ui._selected == [8, 0] and not discard_ui._confirm.disabled, "cleanup can choose overflow cards but not more than excess")
	discard_ui._toggle(8)
	discard_ui._toggle(3)
	discard_ui._cards.get_child(8).get_child(2).pressed.emit()
	discard_ui._submit()
	discard_ui._submit()
	ck(inspected == [before_cleanup[8]] and discards == [[0, [0, 3]]], "inspection and deselection work; confirmation emits exactly once")
	discard_ui.dismiss()
	ck(not discard_ui.visible, "cleanup panel dismisses")
	discard_ui.queue_free()
	await process_frame
	quit(failures)
