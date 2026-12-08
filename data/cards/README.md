# Cartas

Cada carta fica em um arquivo JSON próprio, usando o ID do jogo como nome do arquivo, dentro da pasta do seu **set** e do seu **domínio**:
`data/cards/<set>/<domínio>/<id>.json`, por exemplo `set1/furia/kai.json`.

- Sets: identificados só pelo **número**. A pasta é `set<número>/` (`set1/`, `set2/`...) e o nome completo que aparece na UI (ex.: "Nuliterra (2026)") fica em `sets` de `../cards.json`, assim: `"2": {"name": "Nuliterra (2026)"}`. Para criar um set novo: cadastre o número e o nome lá e crie a pasta `set<número>/`.
- Domínios: `furia/`, `fluxo/`, `natureza/`, `montanha/`, `tormenta/`, `trevas/`, `devocao/` e `neutra/`. Pastas vazias não precisam existir.
- O campo `set` da carta é o número do set (ex.: `"set": 2`) e deve bater com a pasta; o campo `essence` deve bater com a pasta do domínio. O carregador acusa erro se não baterem.
- O ID (nome do arquivo) é único no jogo inteiro, mesmo entre sets: duas cartas com o mesmo ID em sets diferentes dão erro. Decks, Líderes e efeitos citam a carta só pelo ID, sem o set.
- Para achar uma carta qualquer: `docs/INDICE_CARTAS.md` (gerado por `tools/generate_card_index.gd`, ver abaixo).

Exemplos:

- `set1/furia/kai.json` — carta do Kai
- `set1/furia/ronan.json` — carta de campeão do Ronan
- `set1/furia/labareda.json` — carta de feitiço Labareda

Para alterar habilidades, edite o campo `keywords` usando os IDs definidos em `../cards.json`, na seção `keywords`.

Por exemplo:

```json
"keywords": ["voo", "impeto"]
```

O arquivo `../cards.json` continua guardando sets, domínios, elementos, gatilhos, palavras-chave e tribos. Os **Líderes** ficam fora dele, um arquivo por Líder, em `data/leaders/set<número>/<id>.json` (ver abaixo). Os decks prontos ficam em `../decks/` (ver o README de lá). O carregamento das cartas individuais é feito por `scripts/engine/card_db.gd`.

## Líderes

Cada Líder tem o próprio arquivo em `data/leaders/set<número>/<id>.json` (sem pasta de domínio, porque um Líder pode ter até 2 domínios, em `essences`). O ID é o nome do arquivo e é único entre todos os sets. Como numa carta, o campo `set` é o número do set (ex.: `"set": 2`) e deve bater com a pasta; o carregador acusa erro se não baterem. Os outros campos são os de antes: `name`, `art`, `incarnation`, `essences`, `ability` e os opcionais `banned`, `unreleased` e `art_focus`. O resto do código continua lendo `CardDB.data()["leaders"]` e `CardDB.leader(id)`.

Uma passiva pode declarar `ability.deckbuilding_exempt_tribes`: criaturas com uma dessas tribos impressas ignoram a restrição de domínio e não contam para o limite de Campeãs. Limites de cópias, tamanho do deck e Encarnação continuam valendo.

## Campos opcionais

- Cada carta pode ter até 2 cópias no deck, inclusive Míticas. Campeãs e cartas Únicas (`max_copies: 1`) ficam limitadas a 1.
- `banned`: `true` = carta banida, como um Líder banido. Continua listada nos menus e no catálogo, marcada BANIDO, mas não entra em deck (montador, código de deck, preenchimento automático e servidor de partidas recusam), exceto no modo de desenvolvimento. Um deck com carta banida também conta como banido. O motor das partidas não checa o campo: testes ainda montam decks com a carta.
- `armor`: Armadura impressa da unidade (N). Todo dano que ela receberia cai em N, mas nunca abaixo de 1; os valores somam quando um efeito dá mais (`armor` fixo ou `armor_temp` até o início do próximo turno do dono, no `buff`).
- `adjacent_armor`: enquanto a unidade estiver no campo, as unidades aliadas ao lado dela (posição anterior e seguinte no campo, que segue a ordem em que foram jogadas) ganham N de Armadura. É um Constante (o texto da carta começa com "Constante:") e o Contador Exagerado dobra o valor.
- `token`: `true` = ficha (só existe invocada por `summon`, nunca em deck). Ao morrer ou ser banida some do jogo: não vai ao cemitério nem aos banidos, mas ainda dispara Aliado Morre. Se fosse voltar para a mão, também é apagada do jogo. Não conta nas cartas únicas da essência.
- `inert`: `true` = compatibilidade para unidades Inertes antigas: não podem atacar, bloquear ou ser viradas (nem por efeito). Prefira incluir a keyword `inerte` em `keywords` para que ela também apareça como badge e possa ser concedida por efeitos.
- `tribe_display`: rótulo alternativo na tarja de tribo. É apenas visual: não altera as tribos mecânicas em `tribe`. Cartas que usam esse campo recebem um estilo próprio na tarja.
- `identity`: id (nome minúsculo) do Líder que esta carta encarna, quando o nome dela não é o do Líder. Sem o campo, uma Encarnação só é reconhecida pelo nome igual ao do Líder (ou começando com "Líder,"). Com ele, `CardDB.is_incarnation_option` aceita a carta como Encarnação desse Líder. Veja `set2/tormenta/layla_veyr.json` (Encarnação do Líder Layla, enquanto a Layla do set 1 continua uma carta normal).
- `deck_effects`: efeitos que valem enquanto a carta está no deck (`trigger`, `if`, `action`). Hoje só existe `summon_self` (a cópia sai do deck e entra em campo; `cost` opcional = custo pago na entrada; `battery_first: true` usa primeiro a Bateria e depois os orbes (Rusco)) (ver `_fire_deck_effects` em `game_state.gd`).

A Bateria paga primeiro os custos de feitiços e habilidades Rápidos ou Instantâneos (inclusive Súbito), e de Equipar, mesmo quando Lento. Bloquear usa mana dos orbes, sem gastar Bateria.
- `choose_effect`: pausa a resolução e oferece as opções em `options`; cada opção tem `title`, `detail` e uma lista `effects`. Um alvo escolhido na opção é pedido depois da escolha, com até um tipo de alvo por opção. Em gatilhos de combate, `requires_opposed` exige a unidade adversária do evento, e `exclude_opposed` a exclui dos alvos escolhidos. Há testes para Ao Ser Bloqueada, Ao Entrar e feitiços. Outras telas de escolha, como busca no deck, não podem estar nas opções ou na mesma lista de efeitos; interações indiretas com essas telas ainda precisam de implementação e testes antes do uso. `"chooser": "opponent"` faz o oponente do dono decidir a opção (o alvo do `choose_effect` continua sendo escolhido pelo dono e vira `picked_unit` dentro das opções). Veja `set2/furia/nicolas.json` e `set2/montanha/juiza_marta_quaresma.json`.
- `activated.extra_cost` de tipo `pay_one_of`: o jogador paga **uma** das `options`, que podem ser uma só (Cornélia) ou várias (Drex). Cada opção tem `pick` (`hand_card` = descarte, `other_ally_unit` = sacrifício, `other_ally_unit_with_armor` = tira toda a Armadura de outra unidade aliada) e, opcionalmente, `title`, `detail` e `reason` (sem eles valem os textos padrão do `pick`). Usa a mesma avaliação de opções e a mesma janela de `choose_effect`, mas a escolha é cancelável e o custo é pago antes da habilidade entrar na pilha. Veja `set1/trevas/drex.json`. Outros tipos de custo precisam de implementação própria.

## Flavor text

`flavor` é uma string ou uma lista de até 3 strings. Com lista, a primeira é a frase principal (fora de partida) e, durante a partida, cada carta mostra uma frase fixa sorteada no início dela. O sorteio é só visual e usa RNG próprio (`CardDB.flavor_for`).

```json
"flavor": ["Frase principal.", "Segunda frase.", "Terceira frase."]
```

## Retratos

Os retratos ficam em `assets/portraits/<domínio>/<id>.webp`, na mesma pasta de domínio da carta (`furia/`, `fluxo/`, `neutra/`…). Por enquanto os retratos não são separados por set (o caminho vem do campo `art`, então dá para espelhar os sets depois sem mexer no motor). O campo `art` da carta guarda o caminho relativo a `assets/portraits/`, por exemplo `"art": "furia/kai.webp"`. Retratos de Líderes ficam na pasta do domínio do Líder.

## Índice de cartas

`docs/INDICE_CARTAS.md` lista todas as cartas (set, domínio, ID, nome, raridade, tipo, custo) agrupadas por set. Para regenerar depois de criar ou renomear cartas:

```
godot --headless --path . -s tools/generate_card_index.gd
```
