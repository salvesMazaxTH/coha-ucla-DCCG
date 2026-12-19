extends RefCounted
## Two physical battlefields reveal three distinct effects over a match.

const IDS: Array[String] = [
	"arrival_echo", "move_echo", "death_echo", "free_retreat",
	"one_way_bridge", "edge_toll", "center_neighbors", "ready_edges",
	"ignore_lowest", "first_damage_reduce", "spell_discount", "exactly_two",
	"sanctuary", "first_arrival_destroy", "silence_move", "double_strongest",
	"small_company", "packed_ranks", "first_full_draw", "star_truce", "tiger_grove",
	"no_move_in", "no_move_out",
]
const CATALOG := {
	"arrival_echo": {"name": "Portão da Segunda Chegada", "text": "Ao mover para cá, repita o Ao Entrar."},
	"move_echo": {"name": "Calçada do Eco", "text": "Ao Mover para cá dispara duas vezes."},
	"death_echo": {"name": "Velório sem Silêncio", "text": "Ao Ser Destruída aqui dispara duas vezes."},
	"free_retreat": {"name": "Escadaria de Serviço", "text": "O primeiro recuo normal daqui a cada turno não exaure."},
	"one_way_bridge": {"name": "Ponte sem Guarda", "text": "Daqui, criaturas prontas podem ir direto a outro campo."},
	"edge_toll": {"name": "Pedágio das Pontas", "text": "Mover por conta própria para uma ponta custa (1) a mais."},
	"center_neighbors": {"name": "Tribuna Central", "text": "No meio: 1 de Poder a mais por aliado vizinho."},
	"ready_edges": {"name": "Vigias do Flanco", "text": "Prontas nas pontas ganham 1 de Poder."},
	"ignore_lowest": {"name": "Terra de Ninguém", "text": "A mais fraca de cada lado não soma Poder."},
	"first_damage_reduce": {"name": "Muralha de Vidro", "text": "Primeiro dano por lado a cada turno: 1 a menos."},
	"spell_discount": {"name": "Praça do Alarde", "text": "Feitiços que miram um inimigo aqui custam (1) a menos."},
	"exactly_two": {"name": "Refúgio dos Poucos", "text": "Com exatamente 2 criaturas aqui, ambas ganham 1 de Poder."},
	"sanctuary": {"name":"Santuário do Último Fôlego", "text":"Criaturas aqui não podem ser destruídas."},
	"first_arrival_destroy": {"name":"Fenda da Primeira Queda", "text":"Destrua a primeira criatura de cada lado que se mover para cá."},
	"silence_move": {"name":"Pátio do Silêncio", "text":"Ao Mover não dispara aqui."},
	"double_strongest": {"name":"Espelho dos Colossos", "text":"Dobre o Poder da mais forte de cada lado."},
	"small_company": {"name":"Trincheira dos Poucos", "text":"Com até 2 criaturas aqui, cada uma ganha 3 de Poder."},
	"packed_ranks": {"name":"Muralha Ombro a Ombro", "text":"Lado cheio: cada criatura ganha 1 de Poder."},
	"first_full_draw": {"name":"Arquibancada da Lotação", "text":"Quem encher seu lado primeiro compra 2 cartas."},
	"star_truce": {"name":"Trégua das Estrelas", "text":"Pule a próxima checagem de Estrela."},
	"tiger_grove": {"name":"Ermo do Capim Alto", "text":"Rodada 5: invoque um Tigre de cada lado com vaga."},
	"no_move_in": {"name":"Portões Selados", "text":"Criaturas não podem se mover para cá."},
	"no_move_out": {"name":"Pântano sem Retorno", "text":"Criaturas não podem se mover daqui."},
}
const RNG_SALT := 0x424154544c454631

var active_effects: Array[String] = ["", ""]
var _first := -1
var _next_reveal := 0
var _effect_order: Array[String] = []
var _replacement_zone := -1


func reset(seed_value: int, first: int, excluded: Array[String] = []) -> void:
	_first = first
	_next_reveal = 0
	active_effects.assign(["", ""])
	_effect_order.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ RNG_SALT
	var pool := IDS.duplicate()
	for id in excluded:
		pool.erase(id)
	for i in range(3):
		var index := rng.randi_range(0, pool.size() - 1)
		_effect_order.append(pool[index])
		pool.remove_at(index)
	_replacement_zone = rng.randi_range(0, 1)


## Called on the new active player's turn start; reports the changed zone, or -1.
func advance(active: int, own_turn: int) -> int:
	if _first == -1 or active != _first or _next_reveal >= 3 or own_turn != _next_reveal + 2:
		return -1
	var zone := _next_reveal if _next_reveal < 2 else _replacement_zone
	active_effects[zone] = _effect_order[_next_reveal]
	_next_reveal += 1
	return zone


static func info(id: String) -> Dictionary:
	var definition: Dictionary = CATALOG.get(id, {})
	return definition.duplicate()
