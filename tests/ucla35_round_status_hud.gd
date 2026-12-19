extends SceneTree

class MobileBoard extends "res://scripts/ucla35/board_stage.gd":
	func _use_mobile_table() -> bool:
		return true

const BOARD := preload("res://scenes/ucla35_board.tscn")
const DECK := preload("res://data/ucla35/prebuilts.json")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func run() -> void:
	for b in [BOARD.instantiate(), MobileBoard.new()]:
		root.add_child(b)
		b.size = Vector2(2048, 922)
		b._layout()
		var hud: Control = b._round_status_hud
		ck(not hud.visible, "status hidden before match")
		var deck: Dictionary = DECK.data.farol
		b.start_match(deck.cards, deck.domains, deck.cards, deck.domains, 0, 18)
		ck(hud._round.text == "1" and hud._turn.text == "Sua vez", "first round and active player after opening")
		b._opening._turn = 2
		b._opening._active = 1
		b._priority.reset(1)
		b._priority.request_combat()
		b._update_combat_button()
		ck(hud._round.text == "1" and hud._turn.text == "Vez do oponente" and hud._detail.text == "Você pode responder", "response belongs to you without changing whose turn it is")
		b._opening._turn = 23
		b._opening._active = 0
		b._priority.reset(0)
		b._checkpoint_presenting = true
		b._update_combat_button()
		ck(hud._round.text == "12" and hud._detail.text == "Checando controle", "checkpoint retains round and uses distinct status")
		b._checkpoint_presenting = false
		b._hotseat = true
		b._update_combat_button()
		ck(hud._turn.text == "Vez do jogador 1", "hotseat identifies the active player by number")
		var bounds := hud.get_rect()
		var no_collision: bool = not bounds.intersects(b._opponent_hand.get_rect()) and not bounds.intersects(b._reserve_panels[1].get_rect())
		ck(no_collision and bounds.end.x <= b.STAGE_SIZE.x + b._landscape_extra * 0.5, "status plaque stays in bounds and clear of hand and reserve")
		b.queue_free()
		await process_frame
	quit(failures)
