# Champion Card-RPG — protótipo jogável

Abra **jogar.bat**. O jogo abre na tela inicial: **JOGAR** (escolhe o seu deck e depois o do oponente), **PARTIDA RÁPIDA** (Vanguarda contra um deck válido aleatório), **MEUS DECKS** (criar, editar, duplicar e excluir) e **SAIR**. F11 alterna tela cheia. A partida começa com 3 cartas do baralho único e campo vazio; a mão comporta até 6 cartas. O launcher usa Godot 4.7.2 e Node.js instalados nesta máquina. Se houver erro, o console permanece aberto e grava `godot-launch.log`.

Para desenvolvimento, veja o [mapa da arquitetura atual](docs/ARCHITECTURE.md) e as [instruções de trabalho do repositório](AGENTS.md).

## Como testar

- Arraste uma carta da mão até o seu campo e solte para jogá-la gratuitamente. Soltar fora cancela. O motor valida a posição e os limites antes de consumir a carta. Esc também cancela o arraste.
- Cartas que acabaram de entrar ficam marcadas **CHEGANDO**: usam a proteção de chegada e só agem a partir do próximo turno.
- Clique num combatente para abrir a barra de ações sobre a mão. Escolha a habilidade e indique o alvo quando necessário; CLAIM pontua automaticamente conforme a Energia atual da carta, sem consumi-la. Clique em uma área vazia da mesa ou em **FECHAR AÇÕES** para desselecionar e voltar à mão; ações já preparadas permanecem.
- O modo padrão é contra a IA: ela joga cartas da própria mão e escolhe habilidades/alvos com o planejador original do CSA. Você controla o jogador 1. O modo manual continua disponível para os testes automatizados.
- **RESOLVER TURNO** executa suas ações preparadas e as ações escolhidas pela IA e inicia o próximo turno, com compra de 1 carta do baralho único para cada lado. A mão comporta até 6 cartas; compras são puladas quando ela está cheia. Unidades sem ação preparada passam.

## Regras definidas pelo Thiago

O combate mantém o motor do CSA: dano, defesa, crítico, redução, mitigação e demais cálculos. Só cartas liberadas aparecem no montador. O acesso às cartas segue estas regras de deck:

- **25 cartas em um baralho único**, com **até 10 campeões**, **1 cópia de cada campeão** e **até 2 cópias de cada apoiador**.
- Você pode usar menos de 10 campeões e preencher as vagas restantes com apoiadores.
- Mão inicial: **3 cartas** do baralho único, com limite máximo de **6 cartas**. Depois, cada jogador compra **1 carta por turno**; quando a mão está cheia, a compra é pulada, sem descartar cartas. Se o baralho acabar, cada tentativa dá uma estrela ao oponente; se a mão também estiver vazia, ele ganha todas as estrelas que faltavam para vencer.
- Cada carta de criatura tem custo de Momentum para entrar em campo. O Momentum é compartilhado pela equipe; preparar 1 Energia numa unidade ativa custa 15 Momentum e pode ser feito uma vez por turno em cada carta.
- Cada habilidade exige a Energia indicada. A Energia fica na carta até ela sair de campo ou um efeito mandar gastá-la. Aceleração é uma opção de entrada do Vael: custa 15 Momentum adicionais e permite agir no mesmo turno, sem a proteção de chegada.
- Os apoiadores adaptados de cartas comuns/épicas dos catálogos UCLA são **experimentais**, com exceção de Tullio Chamarisco, liberado sem essa marca. Seus atributos e kits são reescritos na escala do CSA e não reproduzem literalmente os efeitos das cartas de origem. Tullio vem do UCLA CARD 1; as demais origens estão registradas em seus módulos. A fonte canônica dos atributos e kits são os módulos em `data/supporters/`.

## Telas e decks personalizados

- **Início** → **hub de seleção** (passo 1: seu deck; passo 2: deck do oponente, com opção "aleatório") → arena. O botão MENU da arena volta ao início.
- **Montador de decks**: sem restrição de elemento, classe, domínio ou custo — apenas as regras acima. O resumo mostra o total de cartas, até **10 campeões** e apoiadores sem um limite separado além do tamanho do deck. Busca por nome, filtro (todas/campeões/apoiadores), ordenação, botões −/+ em cada carta (clique esquerdo adiciona, direito remove), LIMPAR e SALVAR. Os limites são aplicados ao montar: o 11º campeão, uma segunda cópia de campeão e a 3ª cópia de um apoiador são recusados. É possível salvar um rascunho incompleto, mas ele aparece como **inválido** e não inicia partida. Decks prontos não são sobrescritos: PERSONALIZAR cria uma cópia.
- **Decks prontos**: Vanguarda e Sinergia Dracônica (25 cartas cada, com 10 campeões e 15 apoiadores).
- Decks do jogador ficam em `user://arena_decks.json` (no Godot: `%APPDATA%/Godot/app_userdata/Champion Arena Godot/`).
- A fonte canônica dos dados das cartas fica em `data/`: campeões (`champions/`), apoiadores (`supporters/`) e Táticas (`tactics/`). Efeitos de status e metadados de campeões também ficam ali. `engine/` mantém o motor e monta o catálogo em memória a partir desses módulos; não há cópia JSON versionada para sincronizar. Os limites do catálogo vêm do motor (`engine/game/match.js`).
- Campeões liberados: Vael, Voltexz, Tharox, Serene, Kai, Zophiróx, Hikari, Nerithia Aun'Sael, Naelys, Vaelor Valkaitor e Jeff the Death.
- Apoiadores liberados: Rato do Ossuário, Cata-Vento Ambulante, Gaivota da Tempestade, Sentinela Coral, Guerreiro Ígneo, Naja Cobradora, Serpente Marinha e Tullio Chamarisco.

## Escolhas provisórias deste teste

- Pelo jogo (com decks escolhidos), o baralho único é embaralhado; a mão inicial tem 3 cartas e garante um campeão quando o deck tem algum. A primeira compra ocorre na passagem para o turno 2, respeitando o limite de 6 cartas na mão.
- Sem decks informados, o motor gera baralhos válidos e mantém o campeão escolhido na mão inicial.
- Apoiadores são `minion`: contam para o limite compartilhado de 4 vagas no campo, podem ser alvos, receber escudos e participar do combate original. Sua proteção de chegada também vale nesta versão.
- Cada equipe pode guardar até 4 cartas nas Barracks. Recuar custa o valor de retreat da carta (10 por padrão), remove toda a Energia e cura a unidade por 1 turno com pelo menos 50% de HP, 2 turnos com pelo menos 25%, ou 3 turnos abaixo disso. Quando a carta mais antiga estiver pronta, o jogador escolhe entre pagar 10 Momentum para retorná-la ao campo, devolvê-la à mão para pagar o custo normal ao jogá-la, ou aguardar nas Barracks. Opções sem espaço ou Momentum ficam desabilitadas; Aguardar mantém a carta pronta e repete a escolha no próximo turno. Não se pode recuar o último combatente do campo.
- Se um ataque preparado perder o alvo porque ele recuou, o motor redireciona o golpe para a unidade ativa mais antiga e desempata aleatoriamente.
- A vitória ocorre quando o oponente não tem mais campeões no campo, nas Barracks, na mão ou no baralho.

## Interface e implementação

A tela usa diretamente `TableView`, `CardView`, `UITheme` e o shader de mármore do UCLA Card 2. A mesa mantém as duas faixas, o divisor, as cartas com suas molduras e as mãos. Trono, Fontes, mana, vida do jogador e as fases antigas não são exibidos. A barra de ações mostra habilidades, custos de Energia e o controle para preparar Energia; os overlays de alvo e de detalhes foram adaptados para o RPG.

O fundo é renderizado uma vez, como no UCLA; não foram adicionados efeitos contínuos ou partículas. As cartas usam o desenho e o comportamento de hover existentes.

O Godot conversa com um processo Node local em `127.0.0.1`, com porta aleatória e token temporário. O processo é encerrado ao fechar a tela. O motor compartilhado do CSA está em `engine/shared/`; o adaptador da partida está em `engine/game/`. Não requer npm install.

Este é um protótipo desktop, com IA local e ainda sem exportação para celular/web ou multiplayer remoto. O fluxo de cartas e a condição de vitória são experimentais; a integração completa e a paridade de todos os campeões/passivas com o servidor CSA ainda precisam de auditoria. O conteúdo do UCLA Card 2 que a arena não usa (cartas, decks, telas antigas, documentação, testes e retratos) foi removido deste repositório; ele só segue como referência de aparência. Ficam as classes-base de interface/cartas que a arena reutiliza (`CardView`, `UITheme`, `TableView`, `CardDB`, `GameState` e dependências) e os retratos dos 8 apoiadores.

## Verificação

- `node tests/arena_engine.mjs`, `arena_card_costs.mjs`, `arena_energy.mjs`: regras do motor, custos das cartas, Energia, Momentum e Aceleração.
- `node tests/arena_board.mjs`, `arena_claim.mjs`, `arena_feedback.mjs`, `arena_barracks.mjs`: campo com 4 vagas, CLAIM/estrelas, feedback e Barracks.
- `node tests/arena_decks.mjs`, `arena_empty_deck.mjs`: baralho único, limite de 6 cartas na mão, compra por turno, esgotamento e catálogo derivado dos módulos canônicos.
- `godot --headless --path . --script tests/arena_app_flow.gd`: armazenamento de decks e navegação início → hub → montador → arena (usa um arquivo de teste, não toca nos decks reais). Com `-- --shots` (sem `--headless`) salva capturas de tela em `.godot/shots/`.
- `godot --path . -s tests/arena_e2e.gd`: partida pela conexão local, cartas no campo, compra e habilidade preparada pela interface; também salva uma imagem em `.godot/arena-preview.png`.

## Visual das cartas e hover

A carta na mão usa `ArenaCardView`, que herda os sinais de interação de `CardView`: arte à esquerda; ATQ, DEF, VEL, CRI, EVA e RDV (roubo de vida) com número e barra ao lado; HP na base e badge de custo de Momentum no canto superior direito. Em campo, o círculo com raio mostra a Energia atual da carta. As barras de ATQ/DEF usam escala de referência 300 e VEL 250; as percentuais usam 100%. São referências gráficas, não limites impostos aos atributos: o número sempre mostra o valor real.

Em campo, o visual acompanha `champion.css` e `championUI.js` do CSA: retrato oval com aro de vidro, apoiador menor e HP segmentado. O brilho giratório contínuo foi omitido por custo de renderização. Passar o mouse sobre a mão ou o campo abre a carta ampliada com os dados atuais enviados pelo motor (incluindo atributos modificados, HP, Momentum e Energia).

## Arraste, IA e legibilidade

A mão usa o input de arraste de `CardView` (mouse e toque), com preview fora do recorte da mão, destaque da área de entrada e cancelamento fora do próprio campo. O slot escolhido é validado pelo motor, e a carta só sai da mão após confirmação. Clique numa carta abre o overlay de leitura com bônus, debuffs, passiva e habilidades; no overlay de uma unidade em campo, **ABRIR AÇÕES** mostra a barra para preparar jogadas ou Energia. O clique direito também abre a leitura.

A IA compra e joga cartas respeitando a própria mão, a proteção de chegada e os limites do campo. As decisões de habilidades usam uma cópia literal do `mediumBot.js` do CSA em `engine/src/ai/`. A IA também pode escolher CLAIM conforme sua avaliação e a Energia disponível na carta. A IA não recebe as ações que o jogador preparou.

As fontes usam MSDF e filtro linear para manter a leitura nas escalas da mesa e do hover. Isso substitui a ampliação pixelada de texto rasterizado, sem exigir atualização por quadro.

## Movimento de contato

Golpes de contato usam os eventos emitidos pelo próprio motor, em ordem de resolução e com a marcação de contato de cada hit. O retrato recua por 130ms, avança por 110ms, mantém o contato por 45ms e retorna por 270ms, seguindo o `contactLungeAnimation.js` do CSA. As barras ficam no lugar; a vida e o escudo são atualizados no impacto. Golpes à distância não provocam avanço; habilidades mistas usam a marcação individual de cada golpe. A interface aguarda o fim da sequência antes de liberar o turno seguinte.

O movimento reaproveita a arte existente em um único retrato temporário por golpe, com tweens e um pequeno deslocamento do alvo; não adiciona partículas nem shaders. Os efeitos específicos de cada habilidade do CSA ainda não foram portados.

## Momentum e Energia

Cada jogador tem uma reserva de 0 a 60 Momentum, compartilhada por sua equipe. No início do turno 1 recebe 15; o ganho aumenta em 5 por turno até 30 no turno 4 e permanece nesse valor, sempre respeitando o teto de 60. Efeitos explícitos de kits também podem alterar a reserva.

O Momentum paga a entrada das cartas, Aceleração e a preparação de Energia: 15 por unidade de Energia. Ações não gastam Momentum. Cada habilidade verifica seu custo de Energia contra a Energia anexada à carta; a Energia só é removida quando a carta sai de campo ou um efeito específico a descarta. A UI oferece **PREPARAR ENERGIA** na barra de ações de uma unidade ativa.

## CLAIM e estrelas

CLAIM ocupa a ação do combatente e marca 2 pontos por Energia da carta no momento da resolução, até 6 pontos por campeão ou 4 por minion/apoiador. A Energia não é consumida, nem se usa Momentum do jogador. CLAIM segue o redutor original do CSA a partir de 53 pontos. A recompensa-base por abate é fixa: 3 pontos por campeão e 1 por apoiador, sem esse redutor; habilidades podem conceder bônus próprios.

No fim dos turnos 6, 9 e 12, e em todos os turnos a partir do 13, quem lidera recebe uma estrela; em empate, ninguém recebe. Não há checkpoint de estrela no turno 3. O primeiro a atingir 45 pontos recebe uma estrela adicional (ambos caso atinjam no mesmo turno). A partida é uma melhor de cinco estrelas: alcançando 3, vence conforme os critérios de desempate do CSA. O placar mostra pontos, estrelas, próximo checkpoint e a barra laranja de Momentum de cada jogador.

## Feedback de combate

Dano, cura, roubo de vida, escudo e buffs exibem números flutuantes coloridos e um brilho temporário no retrato, em sequência conforme os eventos do CSA. Dano faz o alvo tremer; esquiva e imunidade recebem texto próprio sem tremor. O retrato usa o próprio desenho e tweens, sem partículas ou shader novo; o custo cresce com a quantidade de eventos e o texto permanece até 1,9s. Os efeitos específicos de cada habilidade e eventos fora da resolução de ações ainda não foram todos portados. Os retratos em campo foram ampliados aproximadamente 30% e reduzem quando necessário para acomodar oito unidades.

## Escudos visuais

O retrato exibe a bolha oval do escudo do CSA: regular azul, mágico roxo e supremo dourado; variantes explícitas de sangue, fogo e veneno usam suas cores próprias. A prioridade é a mesma do CSA: última variante visual explícita, senão supremo, mágico e regular. O indicador de vida mostra o valor do escudo regular, ou M/SUP para as proteções especiais. Os dados de escudos completos são sincronizados por evento de combate, incluindo consumo, e no estado final de cada turno.

A bolha é desenhada estaticamente no próprio retrato, com aros e malha discretos, sem partículas, shader adicional ou atualização contínua; isso reduz custo em aparelhos fracos, mas não reproduz a animação contínua do reflexo giratório do CSA. Boons aplicados durante ações têm brilho verde oval, números e feedback; eventos que ocorrem fora da resolução de ações ainda não têm toda a fila visual portada.

O efeito do escudo é uma película translúcida com malha que cobre todo o retrato; o aro de seleção usa dourado para não ser confundido com escudo. Durante a chegada, a arte fica em tons de cinza e um badge com cadeado aparece no centro. A conversão é armazenada em cache por retrato (até 256 px), sem shader de atualização contínua; custa uma textura adicional por retrato de chegada usado.

O placar usa três estrelas com animação de conquista; durante checkpoints, a próxima estrela do líder (ou de ambos em empate) pulsa. A transição anuncia checkpoints e avisa no turno anterior. O campo ajusta automaticamente a escala dos combatentes para caberem quatro; ao liberar vagas, voltam a crescer até o tamanho normal.
