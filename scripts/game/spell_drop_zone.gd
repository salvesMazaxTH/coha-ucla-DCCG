extends Control
## Invisible receiver covering a battlefield location for spells that need no target.

signal data_dropped(payload: Dictionary)

var drop_context: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func configure(context: Dictionary) -> void:
	drop_context = context.duplicate(true)

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return drop_context.get("enabled", false) \
		and typeof(data) == TYPE_DICTIONARY \
		and String(data.get("source", "")) == "hand_card" \
		and String(data.get("card_type", "")) == "spell" \
		and not bool(data.get("needs_target", false)) \
		and int(data.get("cost", 0)) <= int(drop_context.get("available_mana", 0))

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if _can_drop_data(Vector2.ZERO, data):
		data_dropped.emit(data.duplicate(true))
