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
	"arrival_echo": {"name": "Portão da Segunda Chegada", "text": "Quando uma criatura se move para cá, dispare o Ao Entrar dela. Jogar a criatura direto aqui não dispara duas vezes."},
	"move_echo": {"name": "Calçada do Eco", "text": "O Ao Mover de uma criatura que se move para cá dispara duas vezes."},
	"death_echo": {"name": "Velório sem Silêncio", "text": "O Ao Ser Destruída de criaturas destruídas aqui dispara duas vezes."},
	"free_retreat": {"name": "Escadaria de Serviço", "text": "Por jogador, o primeiro movimento normal daqui para sua Retaguarda a cada turno não exaure a criatura."},
	"one_way_bridge": {"name": "Ponte sem Guarda", "text": "Criaturas prontas daqui podem se mover direto para o outro campo, mesmo sem Mobilidade. O movimento exaure normalmente."},
	"edge_toll": {"name": "Pedágio das Pontas", "text": "Mover uma criatura para uma das pontas daqui custa (1) a mais. Jogar direto aqui ou mover por efeito não paga."},
	"center_neighbors": {"name": "Tribuna Central", "text": "Criaturas na coluna central recebem +1 de Poder por aliado adjacente."},
	"ready_edges": {"name": "Vigias do Flanco", "text": "Criaturas prontas nas pontas recebem +1 de Poder."},
	"ignore_lowest": {"name": "Terra de Ninguém", "text": "Na checagem de controle, a criatura de menor Poder atual de cada lado não soma Poder aqui. Em caso de empate, exclua só uma por lado."},
	"first_damage_reduce": {"name": "Muralha de Vidro", "text": "O primeiro dano que uma criatura de cada lado sofreria aqui a cada turno é reduzido em 1. Isso não impede destruição direta."},
	"spell_discount": {"name": "Praça do Alarde", "text": "Mirar uma criatura inimiga aqui com um feitiço reduz em (1) o custo do feitiço, até (0). Repulsão não é reduzida."},
	"exactly_two": {"name": "Refúgio dos Poucos", "text": "Se você tiver exatamente duas criaturas aqui, cada uma recebe +1 de Poder."},
	"sanctuary": {"name":"Santuário do Último Fôlego", "text":"Criaturas daqui não podem ser destruídas."},
	"first_arrival_destroy": {"name":"Fenda da Primeira Queda", "text":"Para cada jogador, destrua a primeira criatura que se mover para cá."},
	"silence_move": {"name":"Pátio do Silêncio", "text":"Habilidades Ao Mover não disparam aqui."},
	"double_strongest": {"name":"Espelho dos Colossos", "text":"Em cada lado, dobre o Poder da criatura de maior Poder daqui. Em empate, vale a mais à esquerda."},
	"small_company": {"name":"Trincheira dos Poucos", "text":"Se você tiver até duas criaturas aqui, cada uma recebe +3 de Poder."},
	"packed_ranks": {"name":"Muralha Ombro a Ombro", "text":"Se o seu lado estiver cheio, suas criaturas daqui recebem +1 de Poder."},
	"first_full_draw": {"name":"Arquibancada da Lotação", "text":"O primeiro jogador a encher seu lado aqui compra 2 cartas."},
	"star_truce": {"name":"Trégua das Estrelas", "text":"Pule o primeiro checkpoint de Estrela após a revelação deste campo."},
	"tiger_grove": {"name":"Ermo do Capim Alto", "text":"No início da rodada 5, invoque um Tigre para cada jogador com vaga aqui."},
	"no_move_in": {"name":"Portões Selados", "text":"Criaturas não podem se mover para cá, nem por efeito."},
	"no_move_out": {"name":"Pântano sem Retorno", "text":"Criaturas daqui não podem se mover para fora, nem por efeito."},
}
const RNG_SALT := 0x424154544c454631

var active_effects: Array[String] = ["", ""]
var _first := -1
var _next_reveal := 0
var _effect_order: Array[String] = []
var _replacement_zone := -1


func reset(seed_value: int, first: int) -> void:
	_first = first
	_next_reveal = 0
	active_effects.assign(["", ""])
	_effect_order.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ RNG_SALT
	var pool := IDS.duplicate()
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
