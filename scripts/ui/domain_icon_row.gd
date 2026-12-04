extends HBoxContainer
## Compact row of domain seals, each with its name as a tooltip (the deck's main domains).
const Rules = preload("res://scripts/game/game_rules.gd")
const Seal = preload("res://scripts/ui/domain_seal.gd")

func setup(domains: Array, icon_size := 18.0, gap := 3) -> HBoxContainer:
	add_theme_constant_override("separation", gap)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for domain_value in domains:
		var domain := String(domain_value)
		var badge := Seal.new().setup(domain, icon_size)
		badge.mouse_filter = Control.MOUSE_FILTER_STOP
		badge.tooltip_text = Rules.domain_name(domain)
		add_child(badge)
	return self
