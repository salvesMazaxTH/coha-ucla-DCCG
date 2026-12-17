extends "res://scripts/ui/card_view.gd"
var card_data: Dictionary = {}
var below_cost_badge := false

func _ready() -> void:
	resized.connect(queue_redraw)

func present(d: Dictionary, live: Dictionary) -> void:
	card_data = d.duplicate()
	var clean_keywords: Array[String] = []
	for item in live.get("keywords", d.get("keywords", [])):
		var parts := String(item).to_lower().split(":", false, 1)
		if not parts.is_empty() and not CardDB.retired_ucla35_keyword(parts[0]) and not clean_keywords.has(parts[0]):
			clean_keywords.append(parts[0])
	if clean_keywords.has("escudo_magico"):
		clean_keywords.erase("escudo_magico")
		if not clean_keywords.has("escudo"):
			clean_keywords.append("escudo")
	if live.has("shield"):
		clean_keywords.erase("escudo")
		if bool(live.shield):
			clean_keywords.append("escudo")
	card_data["keywords"] = clean_keywords
	inst = {"damage": 0, "keywords": clean_keywords, "rapidez": int(live.get("rapidez", d.get("rapidez", 0))),
		"repulsao_total": int(live.get("repulsao_total", d.get("repulsao_level", 1)))}
	for item in live.get("keywords", d.get("keywords", [])):
		var parts := String(item).to_lower().split(":", false, 1)
		if parts.size() == 2 and parts[0] in ["rapidez", "repulsao"]:
			var stat_key := "rapidez" if parts[0] == "rapidez" else "repulsao_total"
			if not live.has(stat_key):
				inst[stat_key] = int(parts[1])
	battlefield_stats_only = true
	queue_redraw()

func _draw() -> void:
	if card_data.is_empty() or size.x <= 0.0:
		return
	var s := minf(size.x / 120.0, size.y / 170.0)
	var inset := 13.0 * s if below_cost_badge else 0.0
	_kw_badges(Rect2(Vector2(0, inset), size - Vector2(0, inset)), card_data, s, true)
