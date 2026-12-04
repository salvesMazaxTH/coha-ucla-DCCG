# Instruções de trabalho do UCLA 3

Estas instruções são a referência de trabalho do repositório. Para regras e escopo, consulte [README.md](README.md) e [docs/novo_jogo_design.md](docs/novo_jogo_design.md); para o formato de cartas e efeitos, consulte [docs/formato_cartas_motor.md](docs/formato_cartas_motor.md). O código implementado prevalece quando a documentação estiver desatualizada; ao descobrir divergência relevante, confirme o fluxo no código e atualize a documentação afetada.

## Identidade e fontes de referência

- O produto é o UCLA 3, um jogo de cartas em Godot. As regras autoritativas estão em `scripts/game/game_engine.gd` e `scripts/game/game_rules.gd`; as cartas têm JSON individual em `data/cards/`.
- UCLA Card 1 e UCLA Card 2 são fontes de cartas a portar quando indicadas pelo autor; UCLA Card 2 também é referência visual. Preserve as regras decididas para UCLA 3: uma carta de origem não traz automaticamente seus sistemas, atributos ou restrições de deck.
- Não restaure conteúdo legado removido deste projeto. Antes de remover classes-base ou recursos de interface, confira seus usos pela arena.

## Trabalho e decisões de escopo

- Inspecione o código e o estado do repositório antes de editar. Identifique o fluxo afetado, a fonte de verdade e os arquivos que já têm alterações locais; preserve mudanças alheias à tarefa.
- Resolva escolhas de implementação locais, reversíveis e necessárias à tarefa sem interromper para pedir confirmação. Faça pequenas refatorações quando forem necessárias para manter uma responsabilidade clara e evitar novo acoplamento.
- Não altere silenciosamente regras ou intenção do produto. Peça orientação quando houver ambiguidade material sobre comportamento, conteúdo ou prioridade.
- Se a solução exigir capacidade nova do motor, mudança de contrato ou persistência, ou refatoração que atravesse vários subsistemas, apresente antes uma proposta concreta com benefício, escopo, impactos e etapas. Enquanto aguarda uma decisão, avance trabalho independente que não dependa dela.
- Não descarte uma boa necessidade de produto só porque o motor ainda não a implementa: explique a lacuna e proponha a capacidade necessária.
- Mantenha a mudança focada, mas não preserve uma estrutura claramente ruim só para evitar uma pequena extração ou divisão de responsabilidade. Não aproveite a tarefa para reescrever áreas não relacionadas.
- Ao final, informe arquivos alterados e verificações realmente executadas. Nunca declare testes, inspeções visuais ou paridade que não tenham ocorrido.

## Limites de arquitetura e manutenção

- A lógica autoritativa da partida está no motor Godot (`scripts/game/game_engine.gd` e `scripts/game/game_rules.gd`). A interface coleta a intenção e apresenta o estado; validações visuais não substituem a validação do motor.
- Mantenha dados de cartas, regras de combate, estado da partida e apresentação em seus módulos responsáveis. Evite que a tela absorva regras e detalhes internos de todos esses domínios.
- Faça dependências e contratos entre módulos explícitos. Evite estado global mutável, ciclos de dependência, cópias divergentes da mesma regra e funções que coordenem tarefas sem relação. Antes de adicionar uma camada ou abstração, confirme que ela resolve uma necessidade real neste fluxo.
- Use sinais, eventos ou funções de fronteira existentes quando forem o mecanismo estabelecido. Não crie um segundo caminho para realizar a mesma operação sem uma razão concreta.
- Ao tocar em dados ou contratos consumidos por mais de uma camada, atualize os consumidores necessários na mesma tarefa e preserve a fonte canônica. A UI pode espelhar limites para orientar o usuário, mas o motor continua responsável pela decisão final.

## Regras de deck (decididas pelo autor)

- **25 cartas por deck**, no máximo **2 cópias de cada carta** (**1 cópia** para cartas de raridade Champion) e até **12 cópias totais de cartas Champion**. Os tipos suportados são criatura e feitiço.
- Champion é uma raridade, não um tipo de unidade ou líder; não há sistema nem posição de Líder. Não há classes Campeão/Apoiador para construir o deck.
- Elementos e tribos são rótulos de carta e não restringem a construção do deck.
- **Domínios** (Fúria, Fluxo, Natureza, Tormenta, Trevas, Devoção) existem e **restringem a construção do deck**: um deck tem até **dois domínios principais** e toda carta não neutra precisa ter pelo menos um deles (cartas A, B e C de domínios únicos X, Y e Z tornam o deck ilegal). Cartas sem `domains` são neutras e entram em qualquer deck. O domínio **não substitui o elemento**: os dois coexistem na carta. Efeito em partida é excepcional. Cartas de recurso, Essências e CLAIM não existem neste jogo; o selo de domínio fica abaixo do orbe de custo. A regra vive em `scripts/game/game_rules.gd` (`card_domains`, `deck_domain_info`, `deck_accepts_domains`, `validate_deck`).
- A mana é automática, representada na interface por orbes cheios e vazios, com limite de 10. Cartas podem conceder orbes vazios; siga o motor para custos e momento em que eles enchem.
- A mão inicial tem 3 cartas e não há mulligan. Ao alterar regras de deck, mantenha coerentes `scripts/game/game_rules.gd`, o motor, os decks JSON e as telas que os consomem.

## Cartas e balanceamento

- Criaturas têm um único atributo numérico de combate: **Poder**, que representa ataque e resistência. Dano marcado reduz o Poder atual; use custo de mana, Poder, raridade, texto e efeitos implementados para avaliar o equilíbrio.
- Não invente atributos separados de Ataque, Vida, Defesa, Esquiva, Crítico ou Velocidade ao converter uma carta. Preserve uma mecânica de origem apenas se houver regra ou keyword equivalente definida para UCLA 3; caso contrário, proponha uma adaptação coerente.
- Ao portar cartas de UCLA Card 1 ou 2, preserve a identidade e o papel reconhecível da carta, mas reescreva custo, Poder e efeitos para as regras deste jogo. Enxugue textos longos quando necessário e não copie automaticamente sistemas da origem.
- Verifique se cada operação de efeito e keyword existe no motor antes de declarar uma carta funcional. Se a portabilidade exigir capacidade nova, explique a lacuna e proponha a mudança necessária.

## Direção mecânica: card-game-heavy

- Dê às cartas uma identidade mecânica reconhecível, sem exigir que toda carta tenha habilidade. Considere, quando fizer sentido para o kit, interações com mão, deck, cemitério, orbes de mana, Ao Entrar/Ao Morrer, locais, elementos e tribos.
- Não inclua sistemas que UCLA 3 não possui, como Momentum, Energia anexada a criaturas ou CLAIM.
- Não tente incluir todos esses sistemas em cada carta. Escolha sinergias coerentes com a criatura e o kit, usando gatilhos, alvos, custos e limites claros.
- Implemente apenas interações sustentadas pelas regras e APIs existentes do motor. Confira o fluxo real antes de criar um efeito novo e teste seus gatilhos e resultados; não trate texto de carta sem comportamento implementado como habilidade funcional.

## Fontes para cartas portadas

- Use o repositório de origem indicado pelo autor e confirme a carta, sua raridade, texto, custo, atributos e arte antes de propor a versão UCLA 3.
- Não imponha a classificação Campeão/Apoiador da origem como categoria de deck aqui. Mapeie a raridade para o campo `rarity` do JSON e adapte atributos ao Poder único e custos à mana de UCLA 3.
- Preserve elementos/tribos somente como rótulos compatíveis. Domínio e elemento coexistem: preserve o domínio da carta de origem no campo `domains` e o elemento no campo `element`; se algum dos dois não for óbvio na conversão, registre a dúvida para a carta específica.

## Cartas autorais

- Cada carta tem seu próprio JSON em `data/cards/`, com `type`, `rarity`, `cost`, `power`, `element`, `tribes`, `rules_text` e os campos de efeito aplicáveis. Não reúna o catálogo inteiro em um único `cards.json`.
- Custos de carta são pagos com mana automática/orbes. Não use campos de Energia ou Momentum por criatura, nem crie cartas-fontes. Toda carta declara `domains` (lista; vazia ou ausente = neutra).
- Aplique às cartas autorais as mesmas regras de Poder unificado, mana e operações sustentadas pelo motor.
- Prefira conceitos genéricos e sérios, com nome curto e direto, como "Esqueleto de Gelo" ou "Dragão de Sombra".
- Nomes curtos e engraçados também são aceitos, desde que continuem curtos, como "Naja Cobradora" ou "Vespa Agiota".
- Evite complementos longos no nome (ex.: "de Impostos"). Se a ideia pedir um complemento, escolha um nome curto que a resuma.
- Não introduza Líderes ou categorias de carta que o motor não suporta.

## Iniciativa e escopo de mudanças

- Siga a regra detalhada em [Trabalho e decisões de escopo](#trabalho-e-decisões-de-escopo): implemente melhorias locais com os mecanismos existentes e proponha mudanças que ampliem capacidades ou atravessem subsistemas antes de fazê-las.
- Não confunda uma decisão de implementação rotineira com uma mudança de intenção do produto. Se a dúvida não for material, escolha a solução simples e explique-a ao final.

## Convenções Godot/GDScript e interface

- Scripts novos sem `class_name`; use `const X := preload(...)` e funções estáticas.
- **Nunca nomeie uma função estática `reload`**: colide com `Script.reload()` nativo e zera todos os `static var`.
- Evite lambdas multilinha como argumento; tiles em `ScrollContainer` usam `MOUSE_FILTER_PASS`.
- Preserve o contrato de arrastar e soltar existente: criaturas vão para um espaço válido; feitiços seguem o fluxo próprio da zona de feitiço/alvo; a carta só sai da mão quando a jogada é confirmada pelo drop aceito.
- Se criar ou executar ferramentas de validação de deck, isole seus dados de teste e não sobrescreva decks reais do usuário.
- Idioma da conversa e dos textos da interface: português.

## Direção visual de VFX

- Use UCLA Card 2 como referência de silhueta, material e movimento de VFX quando o autor pedir porte visual. Dê a cada efeito leitura clara na escala do tabuleiro, com preparação, impacto e dissipação coerentes com o evento, sem mudar o tempo mecânico.
- Ao relatar validação visual ou desempenho, diga em que plataforma e condições ocorreu; não declare inspeção ou medição que não foi feita.

### Hierarquia obrigatória de otimização de VFX

Siga a ordem abaixo. A aparência existente é o alvo de fidelidade. Compare capturas de fases equivalentes e meça o tempo de quadro em carga representativa antes de recorrer a um nível inferior.

1. Elimine trabalho invisível e redundante.
2. Substitua técnicas caras por equivalentes visuais.
3. Use aproximação perceptual quando a equivalência técnica for inviável.
4. Reduza temporariamente detalhes de baixa relevância sob carga extrema, apenas se os níveis anteriores forem insuficientes.
5. Justifique e comunique qualquer compromisso artístico significativo como último recurso.

Separe medições reais, limites derivados do código e hipóteses. Só recomende compromissos visuais depois de identificar a limitação e considerar alternativas menos perceptíveis.
