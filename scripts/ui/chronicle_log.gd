extends RefCounted
## Adaptador da Crônica: traduz os eventos autoritativos do motor (`state["events"]`) em entradas de
## leitura para a interface. Não decide nada de regra; só descreve o que o motor já emitiu.
##
## Entrada: Dictionary com `kind`, `icon`, `accent`, `label`, `text`, `actor` (0 aliado, 1 inimigo, -1 neutro),
## `actor_name`, `source_card_id`, `target_card_ids`, `amount` (+ cura/ganho, − dano), `turn`, `seq`, e
## opcionalmente `meter` ("power"|"life") com `meter_value` (Poder ou Vida restante do alvo).
## `kind == "turn"` é um divisor de turno.

const MAX_ENTRIES := 120

const ACCENT_PLAY := Color("#f3c969")
const ACCENT_SPELL := Color("#d9b7ff")
const ACCENT_CLASH := Color("#ffb45c")
const ACCENT_DAMAGE := Color("#ff5d5d")
const ACCENT_HEAL := Color("#62e58d")
const ACCENT_DEATH := Color("#b8aabf")
const ACCENT_TURN := Color("#d9b86d")
const ACCENT_STATUS := Color("#74d7ff")
const ACCENT_MANA := Color("#6fb4ff")
const ACCENT_GUARD := Color("#9fd6ff")
const ACCENT_NEUTRAL := Color("#8d849c")

var entries: Array[Dictionary] = []
var next_seq := 1
var _card_catalog: Dictionary = {}
var _units: Dictionary = {}  # uid -> {card_id, owner}
var _turn := 1


func setup(card_catalog: Dictionary) -> void:
	_card_catalog = card_catalog
	clear()


func clear() -> void:
	entries.clear()
	_units.clear()
	next_seq = 1
	_turn = 1


## Lê `events[from_index:]`; devolve quantas entradas novas foram criadas.
func ingest(events: Array, from_index: int) -> int:
	var added := 0
	for index in range(from_index, events.size()):
		var event: Dictionary = events[index]
		var entry := _entry_for(event)
		if entry.is_empty():
			continue
		entry["seq"] = next_seq
		next_seq += 1
		entries.append(entry)
		added += 1
	while entries.size() > MAX_ENTRIES:
		entries.pop_front()
	return added


func _entry_for(event: Dictionary) -> Dictionary:
	var data: Dictionary = event.get("data", {})
	var event_turn := int(event.get("turn", _turn))
	var type := String(event.get("type", ""))
	match type:
		"turn_started":
			_turn = int(data.get("turn", event_turn))
			var initiative := int(data.get("initiative", -1))
			return {"kind": "turn", "turn": _turn, "actor": initiative, "actor_name": _who(initiative) if initiative >= 0 else "", "label": "TURNO", "text": "", "accent": ACCENT_TURN}
		"unit_entered":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			_remember(int(data.get("uid", -1)), card_id, owner)
			var token := bool(data.get("token", false))
			var source_id := String(data.get("source_card", ""))
			var text := "%s entrou %s." % [_card_name(card_id), _place(int(data.get("location", -1)), int(data.get("slot", -1)))]
			if token and not source_id.is_empty():
				text = "%s foi invocada por %s %s." % [_card_name(card_id), _card_name(source_id), _place(int(data.get("location", -1)), int(data.get("slot", -1)))]
			return _make("play", "play", ACCENT_PLAY, "INVOCAÇÃO" if token else "ENTRADA", owner, card_id, [], text, event_turn)
		"unit_returned":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			_remember(int(data.get("uid", -1)), card_id, owner)
			return _make("play", "cycle", ACCENT_PLAY, "RETORNO", owner, card_id, [], "%s retornou %s." % [_card_name(card_id), _place(int(data.get("location", -1)), int(data.get("slot", -1)))], event_turn)
		"spell_resolved":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			return _make("spell", "spark", ACCENT_SPELL, "FEITIÇO", owner, card_id, [], "%s resolveu %s." % [_who(owner), _card_name(card_id)], event_turn)
		"clash":
			return _clash_entry(data, event_turn)
		"unit_damaged":
			var source := String(data.get("source", ""))
			if source == "combat":
				return {}  # o confronto já aparece na linha de `clash`
			var uid := int(data.get("uid", -1))
			var info: Dictionary = _units.get(uid, {})
			var target_id := String(data.get("card_id", info.get("card_id", "")))
			var owner := int(info.get("owner", -1))
			var attacker := (1 - owner) if owner >= 0 else -1
			var amount := int(data.get("amount", 0))
			if amount <= 0:
				return {}
			var entry := _make("damage", "bolt", ACCENT_DAMAGE, "DANO", attacker, source, [target_id], "%s sofreu %d de dano." % [_card_name(target_id), amount], event_turn)
			entry["amount"] = -amount
			entry["meter"] = "power"
			entry["meter_value"] = int(data.get("power", 0))
			return entry
		"player_damaged":
			var victim := int(data.get("player", 0))
			var amount := int(data.get("amount", 0))
			if amount <= 0:
				return {}
			var source := String(data.get("source", ""))
			var from_card := "" if source == "combat" else source
			var entry := _make("damage", "attack" if source == "combat" else "bolt", ACCENT_DAMAGE, "DANO", 1 - victim, from_card, [], "%s perdeu %d de Vida." % [_who(victim), amount], event_turn)
			entry["amount"] = -amount
			entry["meter"] = "life"
			entry["meter_value"] = int(data.get("life", 0))
			return entry
		"status_tick":
			var uid := int(data.get("uid", -1))
			var damage := int(data.get("damage", 0))
			if damage <= 0:
				return {}
			var info: Dictionary = _units.get(uid, {})
			var card_id := String(info.get("card_id", ""))
			var entry := _make("damage", "clock", ACCENT_STATUS, "EFEITO CONTÍNUO", int(info.get("owner", -1)), card_id, [], "%s sofreu %d de dano de efeitos contínuos." % [_card_name(card_id), damage], event_turn)
			entry["amount"] = -damage
			entry["meter"] = "power"
			entry["meter_value"] = int(data.get("power", 0))
			return entry
		"unit_healed":
			var uid := int(data.get("uid", -1))
			var info: Dictionary = _units.get(uid, {})
			var card_id := String(data.get("card_id", info.get("card_id", "")))
			var amount := int(data.get("amount", 0))
			if amount <= 0:
				return {}
			var regeneration := bool(data.get("regeneration", false))
			var entry := _make("heal", "plus", ACCENT_HEAL, "REGENERAÇÃO" if regeneration else "RECUPERAÇÃO", int(info.get("owner", -1)), card_id, [], "%s removeu %d de dano." % [_card_name(card_id), amount], event_turn)
			entry["amount"] = amount
			entry["meter"] = "power"
			entry["meter_value"] = int(data.get("power", 0))
			return entry
		"player_healed", "lifesteal_healed":
			var owner := int(data.get("player", 0))
			var amount := int(data.get("amount", 0))
			if amount <= 0:
				return {}
			var source := String(data.get("source", ""))
			var label := "ROUBO DE VIDA" if type == "lifesteal_healed" else "VIDA"
			var entry := _make("heal", "plus", ACCENT_HEAL, label, owner, source if _card_catalog.has(source) else "", [], "%s recuperou %d de Vida." % [_who(owner), amount], event_turn)
			entry["amount"] = amount
			entry["meter"] = "life"
			entry["meter_value"] = int(data.get("life", 0))
			return entry
		"unit_died":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			var sacrificed := String(data.get("cause", "")) == "sacrifice"
			return _make("death", "cross", ACCENT_DEATH, "SACRIFÍCIO" if sacrificed else "MORTE", owner, card_id, [], "%s foi sacrificada." % _card_name(card_id) if sacrificed else "%s morreu." % _card_name(card_id), event_turn)
		"unit_banished":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			return _make("death", "forbidden", ACCENT_DEATH, "BANIMENTO", owner, card_id, [], "%s foi banida." % _card_name(card_id), event_turn)
		"card_discarded":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			var limit := String(data.get("source_card", "")) == "hand_size_limit"
			return _make("death", "card", ACCENT_DEATH, "DESCARTE", owner, card_id, [], "%s descartou %s%s." % [_who(owner), _card_name(card_id), " por exceder o limite de 7 cartas" if limit else ""], event_turn)
		"status_applied":
			var uid := int(data.get("uid", -1))
			var info: Dictionary = _units.get(uid, {})
			var card_id := String(info.get("card_id", ""))
			var status := _status_name(String(data.get("status", "")))
			if status.is_empty():
				return {}
			return _make("status", "diamond", ACCENT_STATUS, status.to_upper(), 1 - int(info.get("owner", 0)) if info.has("owner") else -1, "", [card_id], "%s ficou sob %s." % [_card_name(card_id), status], event_turn)
		"mana_sources_gained":
			var owner := int(data.get("player", 0))
			var amount := int(data.get("amount", 0))
			var source := String(data.get("source_card", ""))
			var entry := _make("mana", "orb", ACCENT_MANA, "MANA", owner, source if _card_catalog.has(source) else "", [], "%s ganhou %d %s." % [_who(owner), amount, "orbe de mana vazio" if amount == 1 else "orbes de mana vazios"], event_turn)
			entry["amount"] = amount
			return entry
		"temporary_mana_gained":
			var owner := int(data.get("player", 0))
			var amount := int(data.get("amount", 0))
			var source := String(data.get("source_card", ""))
			var entry := _make("mana", "orb", ACCENT_MANA, "MANA", owner, source if _card_catalog.has(source) else "", [], "%s ganhou %d %s." % [_who(owner), amount, "orbe de mana temporário" if amount == 1 else "orbes de mana temporários"], event_turn)
			entry["amount"] = amount
			return entry
		"shield_blocked", "magic_shield_blocked", "safeguard_blocked":
			var card_id := String(data.get("card_id", ""))
			var info: Dictionary = _units.get(int(data.get("uid", -1)), {})
			var owner := int(info.get("owner", -1))
			var guard := "Escudo Mágico" if type == "magic_shield_blocked" else ("Salvaguarda" if type == "safeguard_blocked" else "Escudo")
			return _make("guard", "shield", ACCENT_GUARD, guard.to_upper(), owner, card_id, [], "%s de %s bloqueou o efeito." % [guard, _card_name(card_id)] if type != "shield_blocked" else "Escudo de %s anulou o dano e se quebrou." % _card_name(card_id), event_turn)
		"provocation_resolved":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			var target_id := String(data.get("target_card_id", ""))
			var text := "%s redirecionou o confronto de %s." % [_card_name(card_id), _card_name(target_id)] if bool(data.get("added_clash", false)) else "%s já enfrentava %s." % [_card_name(card_id), _card_name(target_id)]
			return _make("clash", "attack", ACCENT_CLASH, "PROVOCAÇÃO", owner, card_id, [target_id], text, event_turn)
		"mobility_resolved":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			return _make("play", "cycle", ACCENT_PLAY, "MOBILIDADE", owner, card_id, [], "%s mudou de posição." % _card_name(card_id), event_turn)
		"action_fizzled":
			var owner := int(data.get("player", 0))
			var card_id := String(data.get("card_id", ""))
			return _make("guard", "forbidden", ACCENT_NEUTRAL, "SEM EFEITO", owner, card_id, [], "%s não teve alvo válido." % (_card_name(card_id) if not card_id.is_empty() else "A ação"), event_turn)
		"game_over":
			var winner := int(data.get("winner", -1))
			var text := "Partida empatada." if winner == 2 else ("Você venceu a partida!" if winner == 0 else "A IA venceu a partida.")
			return _make("end", "diamond", ACCENT_TURN, "FIM DE JOGO", winner if winner < 2 else -1, "", [], text, event_turn)
	return {}


func _clash_entry(data: Dictionary, event_turn: int) -> Dictionary:
	var first_uid := int(data.get("first_uid", -1))
	var second_uid := int(data.get("second_uid", -1))
	var first: Dictionary = _units.get(first_uid, {})
	var second: Dictionary = _units.get(second_uid, {})
	if first.is_empty() or second.is_empty():
		return {}
	# Sempre orientado do ponto de vista do aliado: a unidade aliada é a origem.
	var ally := first
	var enemy := second
	var dealt := int(data.get("first_damage", 0))
	var taken := int(data.get("second_damage", 0))
	if int(first.get("owner", 0)) != 0:
		ally = second
		enemy = first
		dealt = int(data.get("second_damage", 0))
		taken = int(data.get("first_damage", 0))
	var ally_id := String(ally.get("card_id", ""))
	var enemy_id := String(enemy.get("card_id", ""))
	var text := "%s causou %d e sofreu %d de dano." % [_card_name(ally_id), dealt, taken]
	if dealt <= 0 and taken <= 0:
		text = "%s e %s se enfrentaram sem dano." % [_card_name(ally_id), _card_name(enemy_id)]
	var entry := _make("clash", "attack", ACCENT_CLASH, "CONFRONTO", 0, ally_id, [enemy_id], text, event_turn)
	entry["amount"] = -dealt
	return entry


func _make(kind: String, icon: String, accent: Color, label: String, actor: int, source_card_id: String, target_card_ids: Array, text: String, turn: int) -> Dictionary:
	return {
		"kind": kind, "icon": icon, "accent": accent, "label": label, "text": text,
		"actor": actor, "actor_name": _who(actor) if actor >= 0 else "",
		"source_card_id": source_card_id, "target_card_ids": target_card_ids,
		"amount": 0, "turn": turn,
	}


func _remember(uid: int, card_id: String, owner: int) -> void:
	if uid >= 0:
		_units[uid] = {"card_id": card_id, "owner": owner}


func _who(player: int) -> String:
	if player < 0:
		return ""
	return "Você" if player == 0 else "IA"


func _card_name(card_id: String) -> String:
	if card_id.is_empty():
		return "Uma carta"
	return String(_card_catalog.get(card_id, {}).get("name", card_id))


func _place(location: int, slot: int) -> String:
	if location < 0:
		return ""
	var side := "no Local da esquerda" if location == 0 else "no Local da direita"
	return side if slot < 0 else "%s, espaço %d" % [side, slot + 1]


func _status_name(status: String) -> String:
	match status:
		"bleeding":
			return "Sangramento"
		"poison":
			return "Veneno"
		"burning":
			return "Queimadura"
		"frozen":
			return "Congelamento"
		"shield":
			return "Escudo"
		"magic_shield":
			return "Escudo Mágico"
		"safeguard":
			return "Salvaguarda"
		_:
			return ""
