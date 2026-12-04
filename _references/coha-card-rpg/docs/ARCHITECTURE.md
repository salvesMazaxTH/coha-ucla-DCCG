# Arquitetura atual do COHA Card-RPG

Este é um mapa curto para orientar mudanças. Ele descreve o código encontrado no repositório; não promete paridade total com os projetos de referência. Se este documento divergir do código, confirme o fluxo atual e atualize o mapa quando a diferença for importante.

## Visão geral

O aplicativo de jogo é uma interface Godot. A partida e as regras de combate rodam em JavaScript/Node: o Node usa o motor compartilhado do CSA, enquanto `engine/game/` adapta partida, cartas, baralhos, recursos e transporte para o COHA. Os módulos em `data/` são a fonte de dados das cartas e dos efeitos registrados. A interface não é a autoridade final sobre uma jogada; o motor valida comandos e devolve o estado da partida.

```mermaid
flowchart LR
  subgraph Godot[Aplicativo Godot]
    App[scripts/arena/app.gd]
    UI[scripts/arena/arena.gd e componentes de UI]
    Store[scripts/arena/arena_deck_store.gd]
  end
  subgraph Node[Motor Node]
    HTTP[engine/game/server.js]
    Match[engine/game/match.js]
    LAN[engine/game/lan_server.js]
    CSA[engine/shared/engine e core]
    Cards[engine/game/cards.js e export_cards.js]
  end
  Data[data/ módulos canônicos]
  App -->|carrega catálogo| Cards
  Store --> UI
  UI -->|comandos HTTP e estado JSON| HTTP
  UI -->|comandos e consulta HTTP| LAN
  HTTP --> Match
  LAN --> Match
  Match --> CSA
  Match --> Cards
  Cards --> Data
```

## Módulos e responsabilidades

| Local | Responsabilidade atual | Limite a preservar |
| --- | --- | --- |
| `scenes/arena_app.tscn`, `scripts/arena/app.gd` | Entrada do jogo, catálogo, fluxo entre telas e criação/configuração da partida. | Não concentrar aqui regras de combate nem detalhes internos de cada tela. |
| `scripts/arena/` | Telas da arena, montagem/seleção de deck, apresentação do estado e componentes de interação, animação e overlays. `arena.gd` coordena a tela de partida. | A UI coleta escolhas e apresenta resultados; a regra autoritativa da partida fica no motor Node. `arena.gd` hoje também concentra fluxos de requisição local e de rede; evite ampliar essa concentração e extraia uma responsabilidade quando a tarefa tornar a separação local e clara. |
| `scripts/ui/` | Componentes compartilhados de cartas/mesa/tema reutilizados pela arena. | Confira usos antes de mudar ou remover componentes de base. |
| `scripts/engine/` | Estruturas e utilitários de jogo do lado Godot, como consulta de cartas/decks, alvos, condições e efeitos. | Não presuma que classes neste diretório sejam a autoridade das regras executadas pela partida Node; confirme quem as consome. |
| `scripts/net/`, `scripts/audio/` | Integrações de rede/conta/atualização e áudio do aplicativo. | Mantenha integração externa separada da apresentação e do estado de combate. |
| `data/champions/`, `data/supporters/`, `data/tactics/` | Dados modulares de cartas. `data/championDB.js` agrega os Campeões; `data/statusEffects/` registra efeitos de estado. | Estes módulos são a fonte canônica de conteúdo. Evite duplicar dados em um catálogo exportado ou na UI. |
| `engine/game/match.js` | Fachada/adaptador de partida do COHA: deck único, Momentum/Energia, zonas, ações, IA e estado serializado. O estado do Cemitério identifica a causa da entrada (`mill`, morte em campo, descarte ou Tática), e cartas podem consultar especificamente as que permanecem lá por moagem. | Mudanças de regra de partida devem ser feitas aqui ou no sistema de combate apropriado, não na tela Godot. |
| `engine/game/cards.js`, `export_cards.js` | Descoberta/adaptação de cartas e exportação do catálogo que a UI consome. | O catálogo é derivado dos módulos fonte; não manter uma cópia manual gerada. |
| `engine/game/server.js` | Servidor HTTP local para catálogo, criação e comandos de uma partida local. | Tratar a entrada como contrato entre UI e motor; manter validação no servidor/motor. |
| `engine/game/lan_server.js` | Salas e partidas por rede local; também instancia `ArenaMatch`. | É uma fronteira de transporte/sala, não uma segunda implementação das regras. |
| `engine/shared/engine/`, `engine/shared/core/` | Motor compartilhado de combate e entidades baseado no CSA (resolução, dano, alvos, hooks, status, partida e campeões). | Antes de ampliar o motor, procure o fluxo e as APIs existentes. Não presumir paridade integral com o CSA original. |
| `tests/` | Testes Node/Godot e cenários locais usados para verificar regras, integração e apresentação. | Ao mudar um contrato ou regra, identifique verificações existentes que cubram o fluxo afetado. |

## Fluxos principais

### Inicialização e catálogo

`project.godot` abre `scenes/arena_app.tscn`, que instancia `scripts/arena/app.gd`. No desktop, o app executa `engine/game/export_cards.js` para carregar o catálogo; no Android, consulta o motor embutido. O resultado é entregue ao armazenamento de catálogo/decks do lado Godot. O catálogo vem dos módulos em `data/` por meio de `engine/game/cards.js` e `export_cards.js`.

### Partida local

`app.gd` abre e configura a arena. `scripts/arena/arena.gd` inicia um processo Node com `engine/game/server.js`, envia comandos HTTP (por exemplo, iniciar, jogar carta, preparar ação e resolver turno) e renderiza o estado e a linha do tempo retornados. O servidor delega a partida a `ArenaMatch` em `engine/game/match.js`; essa classe usa o motor compartilhado em `engine/shared/`.

Habilidades com `resolutionPhase: "preparation"` usam o comando `preparation_action`: o motor resolve o efeito no clique, reserva a ação daquele combatente e guarda os passos para o replay público quando o turno for resolvido. No fluxo LAN, o dono vê o estado atualizado imediatamente; a visão do oponente mantém a equipe que usou o Prelúdio mascarada até a resolução. Táticas continuam sendo preparadas em segredo e resolvidas no envio do turno.

Efeitos de entrada em campo (`onArenaFieldEntry`, `onArenaFieldEntryResolution` e reações `onArenaAllyEnteredField`) ficam enfileirados durante a preparação. Depois que ambos confirmam, `ArenaMatch.turn` resolve essa fila numa etapa própria, antes de qualquer ação de combate e sem usar prioridade de skill. Cada equipe mantém a ordem em que suas cartas entraram; se ambas tiverem entradas, o motor sorteia qual fila começa e alterna entre elas enquanto ambas tiverem itens. Se um efeito abrir uma escolha de cartas, a resolução do turno fica suspensa até a escolha e então continua do mesmo ponto, ainda antes do combate. A timeline dessa etapa transporta os resultados e animações, inclusive moagem de cartas, aos dois clientes.

### Partida em rede local

O fluxo de sala usa `engine/game/lan_server.js`; a tela Godot envia comandos e consulta o estado da sala por HTTP. A sala instancia o mesmo `ArenaMatch`, com estado mascarado por jogador quando necessário. Assim, regras de combate e fluxo da partida devem continuar compartilhados entre partida local e sala, enquanto sala, sincronização e privacidade ficam na fronteira de rede.

### Baralhos

`scripts/arena/arena_deck_store.gd` alimenta as telas de deck e aplica validações úteis para a interface. O catálogo de tipos/limites é fornecido pelo motor, e a validação autoritativa ocorre em `engine/game/match.js` (`DECK_LIMITS` e `normalizeDeck`). Ao alterar regras de deck, siga os consumidores no montador e na partida; não trate a validação visual como suficiente.

## Regras práticas para mudanças

- Encontre primeiro quem possui o estado ou a regra. A UI pode guardar seleção e ações ainda não enviadas; a partida Node possui o estado canônico da luta.
- Preserve a direção `conteúdo → catálogo/adaptação → motor de partida → transporte → UI`. Evite dependências reversas em que dados ou motor chamem telas Godot.
- Mantenha interfaces entre módulos estreitas: comandos de entrada, estado de saída, dados de carta e eventos necessários à apresentação. Evite passar objetos internos mutáveis do motor diretamente para componentes visuais.
- Quando uma alteração tocar partida local e rede local, verifique se ambas continuam usando o mesmo comportamento de `ArenaMatch`.
- Esta página é mapa, não especificação completa de cada habilidade. Para saber o comportamento atual, confira implementação e testes relacionados.

## Referências

- Regras de trabalho, autonomia, escopo e autoria: [../AGENTS.md](../AGENTS.md).
- Como abrir, jogar e verificar o protótipo: [../README.md](../README.md).
- `engine/architecture.md` contém documentação histórica extensa do projeto Champion Arena que serviu de origem para o motor. Como descreve outro produto/estrutura, **não é o mapa autoritativo do COHA**; valide no código antes de usá-lo para orientar alterações aqui.
