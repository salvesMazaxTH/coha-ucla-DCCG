class_name PutArtifactEffect
extends Effect
## "put_artifact": {"card": <id>, "unique": true} puts a fresh free-standing artifact on the controller's
## own artifact area, without playing it from the hand (the Leader ability "Erguer o
## Baluarte" uses it, since "summon" only creates units).
## "unique": the effect does nothing while the controller already has a copy of that artifact on the field.
## "lockout_turns": N: nothing happens (and the Leader ability is unavailable) while a copy of that artifact left the
## controller's field N or fewer turns ago. The turn counter ticks on every player's turn, so N = 2 means a fall
## in the controller's own turn X, in the opponent's X+1 or in X+2 blocks the controller's turn X+2, and a fall in X+2 also blocks X+4.
## "durability_left": N: an artifact enters with only N points of Durability left (the rest count as already
## lost), e.g. the Ampola Curativa that the Leva-Frascos Apressado leaves behind has 1 of its 2. Without it, the
## artifact enters with all its Durability.

var card_id := ""
var amount := 1
var per_other_tribe_combat_hit := ""
var unique := false
var lockout_turns := 0
var durability_left := -1 ## -1 = all the Durability

func _read_parameters(data: Dictionary) -> void:
	card_id = String(data.get("card", ""))
	amount = maxi(1, int(data.get("amount", 1)))
	per_other_tribe_combat_hit = String(data.get("per_other_tribe_combat_hit", ""))

	unique = bool(data.get("unique", false))
	lockout_turns = int(data.get("lockout_turns", 0))
	durability_left = int(data.get("durability_left", -1))

func apply(context: EffectContext, _target_uid: int) -> void:
	var game := context.game
	if not can_put(game, context.controller):
		return
	var total := amount if per_other_tribe_combat_hit.is_empty() else combat_hit_count(game, context.controller, context.self_uid, per_other_tribe_combat_hit)
	if unique:
		total = mini(total, 1)
	for i in total:
		if game._chain_stopped():
			break
		var artifact := Card.new(game._uid(), card_id, context.controller)
		if durability_left >= 0:
			var total_durability := int(artifact.data().get("durability", 0))
			artifact.durability_used = maxi(total_durability - durability_left, 0)
		game._place_relic(context.controller, artifact, i == 0)


static func combat_hit_count(game: GameState, controller: int, self_uid: int, tribe: String) -> int:
	var total := 0
	for unit: Card in game.players[controller]["board"]:
		if unit.uid != self_uid and unit.last_combat_damage_turn == game.turn \
				and unit.last_combat_damage_owner == controller \
				and unit.data().get("tribe", []).has(tribe):
			total += 1
	return total

## True when the artifact could enter the field of player p right now. Also asked by the Leader ability,
## so its cost is never paid for an effect that would do nothing.
func can_put(game: GameState, p: int) -> bool:
	if lockout_turns > 0 and game.relic_fell_within(p, card_id, lockout_turns):
		return false
	if unique:
		for relic: Card in game.players[p]["relics"]:
			if relic.card_id == card_id:
				return false
	return true
