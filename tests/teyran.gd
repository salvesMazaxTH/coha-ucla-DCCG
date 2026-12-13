extends SceneTree

func _init() -> void:
	var d := CardDB.card("teyran")
	assert(not d.is_empty() and not str(CardDB.errors()).contains("teyran"))
	assert(int(d["atk"]) == 7 and int(d["hp"]) == 5 and int(d["rapidez"]) == 1)
	assert(d["hit_fx"] == "raio")
	assert(ResourceLoader.exists("res://assets/portraits/tormenta/teyran.webp"))
	assert(ResourceLoader.exists("res://assets/portrait_thumbs/tormenta/teyran.webp"))
	var g := new_game()
	g.players[0]["own_turns_started"] = 2
	g.players[0]["mana_sources"] = [true,false,true,false]
	g._start_turn(0,false)
	assert(g.cost_of(0,d) == 8)
	g._pay(0,2,false)
	g.refill_mana_orbs(0,2)
	assert(g.cost_of(0,d) == 8)
	g.players[0]["mana_sources"] = [true,true,true,true,true,true,true,true]
	g._start_turn(0,false)
	assert(g.cost_of(0,d) == 2)
	for scenario in 3:
		g = new_game()
		var archer := put(g,0,"teyran")
		var first := put(g,1,"serpente_marinha")
		var next: Card = put(g,1,"serpente_marinha") if scenario != 2 else null
		first.stunned = 0 if scenario == 0 else 1
		var leader_hp := int(g.players[1]["leader_hp"])
		g.flush_events()
		g._run_effect_dicts(0,d["effects"],"on_enter",first.uid,archer.uid)
		var to := next.uid if next != null else int(GameState.LEADER_UID[1])
		var has_bolt := false
		for e in g.flush_events():
			if e.get("type") == "damage" and e.get("uid") == to and e.get("shot_origin_uid") == first.uid:
				has_bolt = true
		assert(first.damage == 4 and has_bolt == (scenario != 0))
		assert(g.players[1]["leader_hp"] == leader_hp - (4 if scenario == 2 else 0))
		if next != null:
			assert(next.damage == (4 if scenario == 1 else 0))
	g = new_game()
	var target := put(g,1,"serpente_marinha")
	var c := put(g,0,"teyran")
	g._run_effect_dicts(0,d["effects"],"on_attack",0,c.uid)
	assert(g.phase == "effect_choice" and g.effect_choice_targets(0).has(target.uid))
	g.choose_effect_option(0,0,target.uid)
	assert(target.damage == 4)
	# No wrap: a creature to the left is ignored when the stunned target is rightmost.
	g = new_game()
	var source := put(g, 0, "teyran")
	var left := put(g, 1, "serpente_marinha")
	var last := put(g, 1, "serpente_marinha")
	last.stunned = 1
	var original_hp := int(g.players[1]["leader_hp"])
	g._run_effect_dicts(0, d["effects"], "on_enter", last.uid, source.uid)
	assert(last.damage == 4 and left.damage == 0)
	assert(g.players[1]["leader_hp"] == original_hp - 4)

	# Ao Atacar skips a nonliving unit and never jumps again, even if the second target is stunned.
	g = new_game()
	source = put(g, 0, "teyran")
	target = put(g, 1, "serpente_marinha")
	var gap := put(g, 1, "serpente_marinha")
	var second := put(g, 1, "serpente_marinha")
	var third := put(g, 1, "serpente_marinha")
	target.stunned = 1
	second.stunned = 1
	gap.damage = 99
	original_hp = int(g.players[1]["leader_hp"])
	g._run_effect_dicts(0, d["effects"], "on_attack", 0, source.uid)
	assert(g.phase == "effect_choice" and g.effect_choice_targets(0).has(target.uid))
	g.choose_effect_option(0, 0, target.uid)
	assert(target.damage == 4 and second.damage == 4 and third.damage == 0)
	assert(g.players[1]["leader_hp"] == original_hp)
	print("PASS: Teyran")
	quit()

func new_game() -> GameState:
	var g := GameState.new("eletrica_greedy","fogo",42)
	g.mulligan(0,[])
	g.mulligan(1,[])
	g.active = 0
	g.priority = 0
	g.phase = "main"
	g.step = "main1"
	return g

func put(g: GameState,p: int,id: String) -> Card:
	var c := Card.new(g._uid(),id,p)
	g._summon(p,c,false,0,{},false,-1,false,true)
	return c
