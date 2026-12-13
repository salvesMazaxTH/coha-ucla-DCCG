extends Effect
## "lasting_growth": the card whose Condicional heard the event gets +atk/+hp that it keeps in every zone
## (hand, deck, graveyard, field, Santuário). The growth belongs to the card, not to one copy: every copy its
## owner has, and every copy that shows up later, carries it (see GameState.add_lasting_growth).
## The shared version does not feed on its own name. With instance_only, growth belongs to the actual listener.

var attack_gain := 0
var health_gain := 0
var instance_only := false

func _read_parameters(data: Dictionary) -> void:
	attack_gain = int(data.get("atk", 0))
	health_gain = int(data.get("hp", 0))
	instance_only = bool(data.get("instance_only", false))

func apply(context: EffectContext, _target_uid: int) -> void:
	var card_id := context.listening_card_id
	if card_id == "":
		return
	var listener := context.game.find_unit(context.self_uid)
	if instance_only:
		if listener == null or listener.zone != "board":
			return
		listener.add_lasting_growth(attack_gain, health_gain)
		context.game.emit_event({"type": "buff", "uid": listener.uid, "atk": attack_gain, "hp": health_gain, "keywords": []})
		return
	if context.event != null and context.event.source != null and context.event.source.card_id == card_id:
		return
	var announce: bool = listener != null and listener.zone == "board" and listener.card_id == card_id
	context.game.add_lasting_growth(context.controller, card_id, attack_gain, health_gain, announce)
