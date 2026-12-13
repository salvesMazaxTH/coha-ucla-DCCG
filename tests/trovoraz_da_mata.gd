extends SceneTree

const ID := "trovoraz_da_mata"
var failed := 0
var checked := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, caption: String) -> void:
	checked += 1
	if not ok:
		failed += 1
	print(("PASS " if ok else "FAIL ") + caption)

func _put(g: GameState, side: int, key: String, attack: int) -> Card:
	var card := Card.new(g._uid(), key, side, "board")
	card.enter_board(false)
	card.atk = attack
	g.players[side]["board"].append(card)
	return card

func _run() -> void:
	var data := CardDB.card(ID)
	ck(data.cost == 15 and data.atk == 10 and data.hp == 10 and data.rarity == "mythic", "stats and rarity")
	ck(data.essence == ["natureza", "tormenta"] and data.tribe == ["fera"], "domains and tribe")
	ck(CardDB.has_element(data, "vegetal") and CardDB.has_element(data, "raio") and data.keywords == ["sobrepujanca"], "both elements and keyword")
	var g := GameState.new("fogo", "agua", 42)
	var hand := Card.new(g._uid(), ID, 0, "hand")
	g.players[0]["hand"].append(hand)
	ck(g.cost_of(0, data, hand) == 15, "no discount from the hand")
	_put(g, 1, "tritao_lanceiro", 20)
	ck(g.cost_of(0, data, hand) == 15, "enemy attack does not count")
	var ally := _put(g, 0, "tritao_lanceiro", 3)
	ally.exhausted = true
	ck(g.cost_of(0, data, hand) == 12, "tapped ally still counts")
	var token := _put(g, 0, "lobo_de_guarda", 2)
	ck(token.is_token() and g.cost_of(0, data, hand) == 10, "tokens count as creatures")
	ally.temp_atk = 4
	ck(g.cost_of(0, data, hand) == 6, "temporary attack bonus immediately counts")
	token.temp_atk = -10
	ck(g.cost_of(0, data, hand) == 8, "negative attack contributes zero")
	ally.temp_atk = 18
	ck(g.cost_of(0, data, hand) == 0, "cost floors at zero")
	g.players[0]["board"].erase(ally)
	ck(g.cost_of(0, data, hand) == 15, "discount disappears when the ally leaves")
	ck(ResourceLoader.exists("res://assets/portraits/natureza/%s.webp" % ID)
		and ResourceLoader.exists("res://assets/portrait_thumbs/natureza/%s.webp" % ID), "portrait and thumbnail imported")
	print("TROVORAZ_CHECKS ", checked, " FAILED ", failed)
	quit(1 if failed else 0)
