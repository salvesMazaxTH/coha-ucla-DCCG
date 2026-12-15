class_name NeuralPosition
extends RefCounted
## Compact public position features. Never reads identities in either deck or the opposing hand.
const FEATURE_COUNT := 16
const MODEL_PATH := "res://data/ai/position_model.json"
static var _model: Dictionary = {}
static var _loaded := false

static func features(g: GameState, p: int) -> Array:
	var own: Dictionary = g.players[p]
	var foe: Dictionary = g.players[g.opponent(p)]
	var out: Array = []
	for side: Dictionary in [own, foe]:
		var attack := 0.0
		var health := 0.0
		for unit: Card in side["board"]:
			attack += float(g.atk_of(unit))
			health += float(maxi(0, g.hp_left(unit)))
		out.append_array([float(side["leader_hp"]) / 35.0, float(side["hand"].size()) / 10.0,
			float(side["deck"].size()) / 90.0, float(side["board"].size()) / 10.0,
			attack / 40.0, health / 60.0, float(side["momentum"]) / 10.0,
			float(side["relics"].size() + side["enchantments"].size()) / 10.0])
	return out

## A missing or incompatible model is unavailable; callers must keep their existing policy.
static func available() -> bool:
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(MODEL_PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(MODEL_PATH))
			if parsed is Dictionary and int(parsed.get("version", 0)) == 1:
				_model = parsed
	if int(_model.get("version", 0)) != 1 or int(_model.get("input_size", 0)) != FEATURE_COUNT:
		return false
	var hidden = _model.get("hidden")
	if not hidden is Array or hidden.is_empty() or hidden.size() > 64:
		return false
	if not _finite_number(_model.get("output_bias")):
		return false
	for node in hidden:
		if not node is Dictionary or not node.get("weights") is Array or node["weights"].size() != FEATURE_COUNT:
			return false
		if not _finite_number(node.get("bias")) or not _finite_number(node.get("output_weight")):
			return false
		for weight in node["weights"]:
			if not _finite_number(weight):
				return false
	return true

static func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func evaluate(g: GameState, p: int) -> float:
	if not available():
		return 0.5
	var x := features(g, p)
	var total := float(_model.get("output_bias", 0.0))
	for node: Dictionary in _model["hidden"]:
		var weights: Array = node.get("weights", [])
		if weights.size() != FEATURE_COUNT:
			return 0.5
		var value := float(node.get("bias", 0.0))
		for i in FEATURE_COUNT:
			value += float(weights[i]) * float(x[i])
		total += maxf(0.0, value) * float(node.get("output_weight", 0.0))
	return 1.0 / (1.0 + exp(-clampf(total, -30.0, 30.0)))
