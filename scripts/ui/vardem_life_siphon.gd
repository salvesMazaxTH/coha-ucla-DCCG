extends "res://scripts/ui/life_transfer_fx.gd"

const EXTRACT := 0.18
const ABSORB := 0.60
const TOTAL := 1.00

var victim: Control
var vardem: Control

func setup(from_card: Control, to_card: Control, delay: float, detail: float) -> void:
	victim = from_card
	vardem = to_card
	play(from_card, to_card, delay, detail, true, ABSORB, TOTAL)
