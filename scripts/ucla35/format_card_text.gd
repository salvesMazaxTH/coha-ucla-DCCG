extends RefCounted
## Read the same mode-specific values on cards, rules overlays, and in resolution.
const FORMATION := "formation"

static func self_mill_amount(raw: Dictionary, format: String) -> int:
	var config: Dictionary = raw.get("ucla35_self_mill", {})
	return maxi(0, int(config.get(FORMATION if format == FORMATION else "standard", 0)))

static func rules_text(raw: Dictionary, format: String) -> String:
	var printed := String(raw.get("text", ""))
	return String(raw.get("ucla35_text_formation", printed)) if format == FORMATION else printed

static func definition(raw: Dictionary, format: String) -> Dictionary:
	var result := raw.duplicate(true)
	if format != FORMATION:
		return result
	if result.has("ucla35_text_formation"):
		result["text"] = rules_text(result, format)
	return result
