extends "res://scripts/game/game_engine.gd"
## Read-only presentation mirror. The server has already applied visibility and private previews.
func get_snapshot(_viewer_index: int = 0) -> Dictionary:
	return state.duplicate(true)
