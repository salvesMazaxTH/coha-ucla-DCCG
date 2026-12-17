extends RefCounted
const DOMAIN_ORDER := ["furia", "fluxo", "natureza", "tormenta", "trevas", "devocao", "montanha"]
static func card_domains(card: Dictionary) -> Array[String]:
	var raw: Variant = card.get("domains", card.get("domain", []))
	var values: Array = raw if typeof(raw) == TYPE_ARRAY else [raw]
	var result: Array[String] = []
	for value in values:
		var domain := String(value).strip_edges().to_lower()
		if domain in DOMAIN_ORDER and domain not in result:
			result.append(domain)
	return result

static func keyword_level(definition: Dictionary, keyword_name: String) -> int:
	for keyword in definition.get("keywords", []):
		var parts := String(keyword).strip_edges().to_lower().replace("repulsão", "repulsao").split(":", false, 1)
		if not parts.is_empty() and parts[0] == keyword_name:
			return maxi(1, int(parts[1])) if parts.size() > 1 else 1
	return 0

static func repulsion_level(definition: Dictionary) -> int:
	return keyword_level(definition, "repulsao")

## Voo N: N is the mana cost to take off. 0 means the card cannot fly.
static func flight_level(definition: Dictionary) -> int:
	return keyword_level(definition, "voo")
