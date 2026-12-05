# Formato de cartas e motor

Cada carta tem um JSON próprio em `data/cards/set1/<domínio>/` (pasta do primeiro domínio de `domains`; o `element` é só um rótulo e não define a pasta), com seu `id` exclusivo. O catálogo é montado a partir desses arquivos ao iniciar o jogo. Os decks são arquivos JSON com mapa de `card_id` para quantidade. O menu expande cada quantidade em uma lista de 25 IDs; o motor valida o deck antes de iniciar.

## Campos de carta

```json
{
  "nome_da_carta": {
    "name": "Carta Exemplo",
    "type": "creature",
    "rarity": "common",
    "cost": 2,
    "power": 4,
    "element": "vegetal",
    "domains": ["natureza"],
    "tribes": ["druida"],
    "rules_text": "Ao entrar, compre 1 carta.",
    "etb": [{"op": "draw", "amount": 1}],
    "on_death": []
  }
}
```

Feitiços usam `"type": "spell"` e uma lista `effects`. Criaturas podem ter `etb` e `on_death`. `"token": true` marca uma ficha: ela não pode entrar em decks e desaparece em vez de ir ao cemitério quando morre; fichas podem ter Poder 0. `"cost_sacrifice": true` exige sacrificar outra criatura aliada como custo adicional: a vítima é escolhida ao planejar e sai do campo antes de qualquer criatura planejada entrar. `"optional_sacrifice": true` torna esse sacrifício opcional: soltar a carta sobre uma aliada a sacrifica; num espaço vazio o jogador escolhe a vítima ou clica em SEM SACRIFÍCIO. Efeitos podem usar `"condition": {"sacrificed": true}` (ou `false`) para só resolverem quando o sacrifício foi (ou não foi) pago. Elementos e tribos são rótulos e não restringem o deck. O campo `"domains"` (lista com `furia`, `fluxo`, `natureza`, `tormenta`, `trevas`, `devocao`; vazio ou ausente = neutra) mostra o selo abaixo do orbe de custo (o primeiro domínio define a moldura) e restringe o deck: até dois domínios principais devem cobrir todas as cartas não neutras. Para validar uma lista de IDs, o motor exige 25 cartas, até duas cópias por ID, até 12 cartas `rarity: "champion"` (uma cópia de cada Champion), a regra dos dois domínios principais, tipos criatura/feitiço, custos não negativos e Poder inicial positivo para criaturas jogáveis.

## Alvos e operações

Alvo escolhido é uma referência `{ "kind": "unit", "uid": 123 }` ou `{ "kind": "player", "index": 0 }`, enviada no array `targets` da ação. Um alvo que saiu do campo antes da resolução não recebe o efeito; carta e custo continuam gastos. Alvos nomeados incluem `chosen`, `source`, `friendly_player`, `enemy_player`, `friendly_units`, `enemy_units`, `other_friendly_units`, `all_friendly_units`, `all_enemy_units` e `all_units`.

Efeitos que afetam criaturas ou invocam fichas declaram `location` no próprio objeto do efeito. Os valores são `all` (todos os locais), `source` (o local onde está a carta que origina o efeito) e `other` (os demais locais). Em invocações, os locais permitidos são procurados em ordem e a ficha entra no menor espaço vazio encontrado. `controller: "opponent"` faz a ficha pertencer ao oponente de quem controla a fonte. Com `fill_empty_slots: true`, a invocação preenche todos os espaços vazios encontrados no escopo. Buffs e efeitos em área afetam todas as criaturas dentro do escopo declarado. Para compatibilidade, a omissão de `location` equivale a `all`; as cartas do conjunto atual declaram o escopo explicitamente quando ele importa.

```json
{ "op": "summon_token", "card_id": "esqueleto_guerreiro", "location": "source" }
{ "op": "summon_token", "card_id": "bloco_glacial", "location": "source", "controller": "opponent", "fill_empty_slots": true }
{ "op": "summon_token", "card_id": "esqueleto_guerreiro", "location": "source", "slot": "random" }
{ "op": "summon_token_delayed", "card_id": "fenix_menor_ficha", "location": "source", "slot": "random", "turns": 1 }
{ "op": "buff_power", "target": "friendly_units", "location": "all", "amount": 1 }
{ "op": "banish_units", "target": "enemy_units", "location": "source" }
```

Operações usadas pelos dois prebuilt:

- `damage`: reduz o Poder atual da criatura pela quantidade de dano.
- `damage_player`: reduz a Vida do jogador alvo.
- `destroy`: elimina a criatura e dispara seu Ao Morrer.
- `banish_units`: bane criaturas dentro do alvo/local definido, sem disparar Ao Morrer.
- `summon_token`: invoca a ficha indicada no primeiro espaço livre dentro do escopo de `location`; com `fill_empty_slots`, ocupa todos os espaços livres desse escopo.
- `summon_token_delayed`: agenda a invocação da ficha para o início do turno `turns` turnos à frente (mínimo 1; `1` = início do próximo turno). Os locais são resolvidos ao agendar, então funciona num Ao Morrer: `source` usa o Local onde a criatura morreu. A ficha entra logo depois de `turn_started`, antes dos gatilhos de início de turno, da regeneração, dos status e da compra. Conta como recém-jogada: não luta no combate do turno em que entra (salvo Rompante). Sem espaço vazio nos locais no momento da entrada, a invocação falha (`delayed_summon_fizzled`, razão `no_open_slot`) sem nova tentativa. Eventos: `delayed_summon_scheduled` e, ao entrar, `unit_entered` com `token: true`. A fila fica em `scheduled_summons` do estado do jogador. `"slot": "random"` (também aceito em `summon_token`) sorteia, com o gerador da partida, entre todos os espaços vazios dos locais do escopo.
- `heal` / `heal_player`: remove dano da criatura ou recupera Vida.
- `add_status` / `remove_status`: adiciona ou remove Sangramento, Veneno, Queimadura e Congelado. Congelado é booleano (sem acúmulos), não se aplica a criatura com Poder 0 ou menos e termina após o combate do turno. A criatura congelada não causa dano de combate (é atacada sem revidar), não transborda dano à Vida do jogador e não gera Roubo de Vida; ela ainda recebe dano e ainda exerce Provocação. Escudo não impede o congelamento; só `status_immunities` impede.
- Um feitiço cujo alvo é bloqueado por Escudo Mágico ou Salvaguarda fica bloqueado para todos os efeitos daquela conjuração, não só para o primeiro.
- `buff_power`: altera o Poder; `duration: "permanent"` mantém o bônus, caso contrário ele termina na limpeza do turno.
- `draw`: compra cartas para o jogador alvo.
- `gain_temporary_mana_next_turn`: agenda orbes temporários para o início da próxima rodada; eles ficam disponíveis durante o planejamento que começa então.
- `revive_self_delayed`: agenda o retorno da própria criatura do cemitério após `turns` turnos (mínimo 1). Com `random_anywhere: true`, escolhe uniformemente um dos espaços vazios dos dois locais quando o retorno acontece; sem espaço livre, o retorno falha e a carta continua no cemitério.

`random_count` limita um efeito a uma quantidade de alvos escolhidos aleatoriamente, sem repetir alvos. Se houver menos alvos válidos que o limite, o efeito atinge todos os disponíveis. Gatilhos `on_own_turn_start` e `on_opponent_turn_start` resolvem no começo do turno indicado, antes da compra. `on_own_turn_end` resolve após o combate e antes da limpeza do turno; `own_mana_at_least` consulta a mana disponível restante após as ações planejadas. `on_hit_player` resolve quando uma criatura causa dano de combate direto ao jogador inimigo. `gain_temporary_mana_next_turn` guarda a recompensa no estado do jogador, mesmo se a criatura que a causou sair do campo antes da próxima rodada. `Maestria` é automática: depois de cada feitiço próprio resolvido, cada criatura aliada com essa palavra-chave ganha +2 de Poder até o fim do turno. `Toque Letal` destrói uma criatura que receba dano positivo de combate ou de efeito causado pela fonte, exceto se ela tiver Indestrutível ou o dano for absorvido por Escudo.

`conditional_power_bonus` descreve um bônus contínuo de Poder baseado em outra criatura aliada. Por exemplo, `{"ally_power_at_least": 5, "amount": 4, "location": "all"}` concede +4 enquanto existir outra aliada com Poder atual de pelo menos 5 em qualquer Local. O Poder atual de uma aliada inclui seus bônus temporários e dano marcado; bônus condicionais encadeados não são usados para satisfazer o limiar.

Uma criatura só morre por dano quando recebeu dano marcado e seu Poder atual ficou em 0 ou menos. Portanto, uma ficha intacta com Poder 0 permanece no campo; quando morrer, ela desaparece sem entrar no cemitério.

`can_target_player: true` na carta (feitiço) permite soltá-la sobre o retrato do jogador inimigo; o alvo enviado é `{ "kind": "player", "index": 1 }`. `can_target_any: true` (implica `can_target_player`) amplia o feitiço para qualquer alvo: criaturas de qualquer lado e os dois jogadores, inclusive o próprio (o alvo enviado é `{ "kind": "player", "index": 0 }` para o jogador aliado). O motor já aceita esses alvos; o campo só libera a interface (soltar sobre criatura aliada e sobre o próprio retrato) e dispensa a exigência de criatura inimiga selecionável. Salvaguarda, Escudo Mágico e Repulsão continuam valendo apenas contra alvos inimigos. `amount_if_player` num efeito numérico (ex.: `amount: 5` com `amount_if_player: 4`) substitui a quantidade quando o alvo escolhido é um jogador.

O `etb` de uma criatura com alvo escolhido nunca trava o plano: se o jogador inimigo não controla nenhuma criatura que possa ser escolhida (campo vazio ou só criaturas com Salvaguarda), `queue_action` aceita a ação sem alvo e `defer_target` é ignorado; o efeito resolve sem alvos e simplesmente não acontece. Com ao menos um alvo escolhível, o alvo continua obrigatório (`has_selectable_enemy_unit` no motor). Feitiços com alvo escolhido continuam exigindo alvo; a interface os bloqueia com "SEM ALVO VÁLIDO".

`amount_if_status` num efeito numérico (ex.: `{ "status": "frozen", "amount": 4 }` ao lado de `amount: 2`) substitui a quantidade quando o alvo tem o status indicado.

Em feitiços, `location: "chosen"` exige que o plano inclua `location` com o índice do Local escolhido. O motor valida a escolha e aplica o efeito às criaturas presentes nesse Local durante a resolução.

Números podem ser literais ou derivados de Poder: `source_power`, `source_max_power`, `half_source_power`, `half_source_max_power`, `target_power`, `half_target_power`, `source_power_plus_one` e `sacrificed_power` (Poder atual da criatura sacrificada como custo, medido antes de ela sair do campo; vale 0 sem sacrifício). Efeitos desconhecidos geram o evento `effect_unimplemented`; nenhum dos efeitos das cartas nos dois decks atuais usa uma operação desconhecida.

## API principal

```gdscript
var engine = preload("res://scripts/game/game_engine.gd").new()
var result = engine.new_game(deck_a_ids, deck_b_ids, catalog, seed_value)
engine.queue_action(player_index, {
    "card_uid": uid_from_hand,
    "location": 0,
    "slot": 1,
    "targets": []
})
engine.commit_plan(player_index)
```

Uma criatura exige local e espaço. O custo e o espaço ficam reservados durante o planejamento; uma carta não pode entrar em duas ações do mesmo plano. `unqueue_action` desfaz uma ação. Confirmar com fila vazia equivale a passar. Quando ambos confirmam, o motor revela, resolve primeiro todas as ações do jogador com Iniciativa e depois as do outro, combate nos dois locais, limpa dano e começa o próximo turno.

### Voo

A keyword `voo:N` (campo `keywords`; o nível é o custo de mana para decolar, lido por `GameRules.flight_level`) torna a criatura capaz de alternar entre solo e ar. O estado vive em `unit["flying"]`; criaturas entram pousadas. API do motor: `is_airborne(unit)`, `flight_toggle_cost(unit)`, `flight_toggle_error(player, uid)` (vazio se válido), `queue_flight_toggle(player, uid)` e `unqueue_action`. O plano guarda a ação `{"kind": "flight_toggle", "card_uid", "card_id", "card_type": "ability", "cost", "takeoff", "targets": []}`, com custo reservado só ao decolar. Ordem em `_resolve_revealed_plans`: Mobilidade, revelação, alternâncias de Voo, sacrifícios, entradas, ações, combate. Cada criatura alterna uma vez por turno e uma criatura Congelada não decola (o planejamento recusa; se ela ficar Congelada antes da revelação, a decolagem falha com `action_fizzled` `flight_frozen` e o custo é gasto). O evento `flight_toggled` traz `player`, `uid`, `card_id`, `flying`, `cause` (`toggle`, `damage` ou `frozen`), `location`, `slot` e `boards` (tabuleiros antes da virada, para a animação). Dano direto de feitiço ou efeito e o status Congelado derrubam a criatura (`cause` `damage`/`frozen`); dano de combate e ticks de status não. Regras de combate e Provocação por estado de voo estão em [`novo_jogo_design.md`](novo_jogo_design.md).

No primeiro turno, antes de planejar ações, `mulligan_initial_hand(player_index)` devolve a mão inicial inteira ao deck, embaralha e compra a mesma quantidade. Cada jogador pode usar uma vez, sem penalidade.

No turno 1, antes de planejar qualquer ação, `mulligan_initial_hand(player_index)` devolve a mão inicial inteira ao deck, embaralha e compra a mesma quantidade. Pode ser usado uma vez por jogador, sem penalidade.

`get_snapshot(player_index)` mostra a mão e o plano do jogador indicado, oculta mão e plano ainda não revelado do oponente e deixa o tabuleiro público. `get_snapshot(-1)` retorna o estado completo para ferramentas confiáveis. A IA usa a visão do jogador 1 e escolhe cartas, alvos e espaços sem ler a mão do jogador.
