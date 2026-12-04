# Instruções de trabalho do COHA Card-RPG

Estas instruções são a referência de trabalho do repositório. Para o mapa dos módulos e dos fluxos atuais, consulte [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). O código implementado prevalece quando a documentação estiver desatualizada; ao descobrir divergência relevante, confirme o fluxo no código e atualize a documentação afetada.

## Identidade e fontes de referência

- O produto é o COHA Card-RPG. UCLA Card 2 é referência de interface e estética; CSA é referência de combate. Nenhum dos dois substitui o comportamento implementado neste repositório.
- O motor compartilhado do CSA adaptado ao jogo fica em `engine/shared/`; o adaptador das regras e da partida do COHA fica em `engine/game/`. Não afirme paridade total com o CSA sem auditoria explícita.
- Não restaure conteúdo antigo do UCLA removido deste repositório. Antes de remover classes-base ou recursos de interface em `scripts/ui/` e `scripts/engine/`, confira seus usos pela arena.

## Trabalho e decisões de escopo

- Inspecione o código e o estado do repositório antes de editar. Identifique o fluxo afetado, a fonte de verdade e os arquivos que já têm alterações locais; preserve mudanças alheias à tarefa.
- Resolva escolhas de implementação locais, reversíveis e necessárias à tarefa sem interromper para pedir confirmação. Faça pequenas refatorações quando forem necessárias para manter uma responsabilidade clara e evitar novo acoplamento.
- Não altere silenciosamente regras ou intenção do produto. Peça orientação quando houver ambiguidade material sobre comportamento, conteúdo ou prioridade.
- Se a solução exigir capacidade nova do motor, mudança de contrato ou persistência, ou refatoração que atravesse vários subsistemas, apresente antes uma proposta concreta com benefício, escopo, impactos e etapas. Enquanto aguarda uma decisão, avance trabalho independente que não dependa dela.
- Não descarte uma boa necessidade de produto só porque o motor ainda não a implementa: explique a lacuna e proponha a capacidade necessária.
- Mantenha a mudança focada, mas não preserve uma estrutura claramente ruim só para evitar uma pequena extração ou divisão de responsabilidade. Não aproveite a tarefa para reescrever áreas não relacionadas.
- Ao final, informe arquivos alterados e verificações realmente executadas. Nunca declare testes, inspeções visuais ou paridade que não tenham ocorrido.

## Limites de arquitetura e manutenção

- A lógica de regras da partida tem uma fonte de verdade no motor Node. A UI Godot coleta intenção do jogador e apresenta o estado recebido; validações visuais podem ajudar a interface, mas não substituem validação do motor.
- Mantenha dados de cartas, regras de combate, transporte/rede, estado de partida, persistência de decks e apresentação em seus módulos responsáveis. Evite que uma tela ou script de entrada absorva regras e detalhes internos de todos esses domínios.
- Faça dependências e contratos entre módulos explícitos. Evite estado global mutável, ciclos de dependência, cópias divergentes da mesma regra e funções que coordenem tarefas sem relação. Antes de adicionar uma camada ou abstração, confirme que ela resolve uma necessidade real neste fluxo.
- Use sinais, eventos ou funções de fronteira existentes quando forem o mecanismo estabelecido. Não crie um segundo caminho para realizar a mesma operação sem uma razão concreta.
- Ao tocar em dados ou contratos consumidos por mais de uma camada, atualize os consumidores necessários na mesma tarefa e preserve a fonte canônica. A UI pode espelhar limites para orientar o usuário, mas o motor continua responsável pela decisão final.

## Regras de deck (decididas pelo autor)

- **25 cartas em um baralho único**, com no máximo **10 campeões** (uma cópia de cada) e até **2 cópias de cada apoiador**; Táticas seguem os limites implementados no motor.
- O deck pode ter menos de 10 campeões; as vagas restantes podem ser preenchidas por apoiadores.
- Mão inicial: **3 cartas**, com limite máximo de **6 cartas**. A cada turno compra-se 1 carta do mesmo baralho (a compra é pulada com a mão cheia).
- Ao alterar as regras de deck, mantenha coerentes o motor (`engine/game/match.js`, `DECK_LIMITS`), armazenamento (`scripts/arena/arena_deck_store.gd`) e telas de montagem/hub; confirme os consumidores atuais antes de assumir que essa lista é completa.

## Apoiadores

- Ao criar ou rebalancear um Apoiador, compare seus atributos com a média de Campeões da mesma classe e do mesmo custo de Momentum. Registre o tamanho da amostra usada; se não houver correspondência exata, use o custo mais próximo dentro da mesma classe e explicite essa aproximação.
- Como referência, Ataque, Defesa e Esquiva de um Apoiador ficam em torno de 40% da média do Campeão equivalente. É uma faixa de power-level, não uma multiplicação automática que precise ser aplicada sem considerar o kit.
- Crítico e Roubo de Vida não seguem uma proporção fixa em relação aos Campeões: podem ficar bem acima ou abaixo de 40%, conforme o kit e o balanceamento da carta.
- Vida usa uma proporção separada: normalmente mantenha-a entre 47% e 52% da média equivalente de Campeões; em casos excepcionais, pode chegar a 55%.
- Todos os atributos base de um Apoiador (Vida, Ataque, Defesa, Crítico, Esquiva, Roubo de Vida e Velocidade) devem ser múltiplos de 5. Ao converter as faixas de referência de 40% ou 47–52% (até 55% em caso excepcional de Vida), arredonde para o múltiplo de 5 mais próximo dentro da faixa aplicável.
- Velocidade não é reduzida para 40%; mantenha valores normais e adequados à classe e à função da carta.
- Para uma comparação exata, o Apoiador precisa ter classe e custo de Momentum explícitos em seus dados. Não trate classe vazia nem custo padrão/zero como classificação ou custo intencional.

## Direção mecânica: card-game-heavy

- A maioria dos Apoiadores deve ter pelo menos uma habilidade com interação forte de card game; frequentemente essa identidade fica na passiva. Campeões também podem explorar essas interações ocasionalmente, sem que isso precise virar regra para todos.
- Não limite essa direção a compra, mão e baralho. Considere, quando fizer sentido para o kit, interações com Momentum, Energia, efeitos de entrada em campo, jogadas de cartas ou habilidades específicas, espécies/tribos e cemitério.
- Não tente incluir todos esses sistemas em cada carta. Escolha sinergias coerentes com a criatura e o kit, usando gatilhos, alvos, custos e limites claros.
- Implemente apenas interações sustentadas pelas regras e APIs existentes do motor. Confira o fluxo real antes de criar um efeito novo e teste seus gatilhos e resultados; não trate texto de carta sem comportamento implementado como habilidade funcional.

## Fontes de criaturas para Apoiadores

- Ao criar um Apoiador portado, use uma criatura comum ou épica do catálogo de origem indicado pelo autor e reescreva seu kit na escala do CSA.
- Se não houver criatura elegível que corresponda ao pedido (espécie ou raridade), informe a incompatibilidade e peça orientação. Não escolha silenciosamente uma carta de raridade Campeã nem invente uma origem.
- Mantenha distintas as referências: UCLA Card 2 orienta UI/estética e CSA orienta combate. Use o catálogo indicado pelo autor para escolher a criatura-base; se a origem não estiver acessível, peça o repositório em vez de presumir outro.

## Cartas autorais

- Este projeto terá muitas cartas totalmente autorais, criadas aqui, além dos Apoiadores portados. Elas não têm criatura de origem, então as regras de origem da seção anterior valem apenas para cartas portadas; as regras de balanceamento e de direção mecânica valem para as autorais também.
- Habilidades, inclusive Supremas, usam `energyCost`; não defina `momentumCost` para uma skill. Energia e Momentum são recursos distintos.
- Campeões `unreleased` herdados do RPG antigo são legado, não padrão de design do COHA. Não copie seus campos, custos ou convenções para novas cartas; consulte-os como referência só quando o autor pedir explicitamente.
- Prefira conceitos genéricos e sérios, com nome curto e direto, como "Esqueleto de Gelo" ou "Dragão de Sombra".
- Nomes curtos e engraçados também são aceitos, desde que continuem curtos, como "Naja Cobradora" ou "Vespa Agiota".
- Evite complementos longos no nome (ex.: "de Impostos"). Se a ideia pedir um complemento, escolha um nome curto que a resuma.
- Para Supremas/ultimates, não use por padrão nomes como "Final", "Último" ou "Supremo", que anunciam escala catastrófica; prefira nomes ligados ao tema ou à mecânica, como "Página em Branco".

## Iniciativa e escopo de mudanças

- Siga a regra detalhada em [Trabalho e decisões de escopo](#trabalho-e-decisões-de-escopo): implemente melhorias locais com os mecanismos existentes e proponha mudanças que ampliem capacidades ou atravessem subsistemas antes de fazê-las.
- Não confunda uma decisão de implementação rotineira com uma mudança de intenção do produto. Se a dúvida não for material, escolha a solução simples e explique-a ao final.

## Convenções Godot/GDScript e interface

- Scripts novos sem `class_name`; use `const X := preload(...)` e funções estáticas.
- **Nunca nomeie uma função estática `reload`**: colide com `Script.reload()` nativo e zera todos os `static var`.
- Evite lambdas multilinha como argumento; tiles em `ScrollContainer` usam `MOUSE_FILTER_PASS`.
- Na barra de ações da arena, clicar fora desseleciona e clicar dentro interage; desselecionar **não** apaga ações planejadas.
- Os testes de deck usam um arquivo próprio via `Store.use_path(...)` e não podem tocar em `user://arena_decks.json`.
- Idioma da conversa e dos textos da interface: português.

## Direção visual de VFX

- Use o CSA original como referência de silhueta, material e movimento nos portes. Dê a cada efeito uma identidade legível na escala do tabuleiro, com preparação, liberação, impacto e dissipação conforme o evento. Preserve o tempo mecânico e a leitura dos indicadores.
- Valide na Godot com quadros de fases distintas, revise o resultado visual e registre plataforma e limitações. Oriente a otimização para Android por medições no aparelho sempre que disponível.

### Hierarquia obrigatória de otimização de VFX

Siga a ordem abaixo. A aparência existente é o alvo de fidelidade. Compare capturas de fases equivalentes e meça o tempo de quadro em carga representativa antes de recorrer a um nível inferior.

1. Elimine trabalho invisível e redundante.
2. Substitua técnicas caras por equivalentes visuais.
3. Use aproximação perceptual quando a equivalência técnica for inviável.
4. Reduza temporariamente detalhes de baixa relevância sob carga extrema, apenas se os níveis anteriores forem insuficientes.
5. Justifique e comunique qualquer compromisso artístico significativo como último recurso.

Separe medições no aparelho, contagens e limites derivados do código, e hipóteses. Use o Motorola Edge 40 Neo como referência móvel e considere também GPUs integradas e a exportação web no renderer Compatibility.
