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

## Padrão de redação de `rules_text` (decidido pelo autor, rígido)

Todo `rules_text` novo ou alterado segue estas regras. Elas valem para criaturas, feitiços e fichas. Ao portar ou criar cartas, escreva o texto direto neste padrão; não copie a redação da origem.

**1. Voz e pronomes**
- **Ações que o jogador faz acontecer** ficam no **imperativo, sem pronome**: "Cause 3 de dano…", "Compre 2 cartas.", "Ganhe 1 orbe de mana vazio.", "Invoque…", "Destrua…", "Congele…", "Coloque 1 marcador de Sangramento…", "Recupere 3 de Vida.", "Descarte 1 carta.", "Sacrifique…". Nunca "você compra", "compra 1 carta" (3ª pessoa) nem "o oponente invoca".
- **Estados e mudanças da própria carta ou de outras criaturas** ficam **descritivos, com sujeito explícito**: "o custo desta carta diminui em 1.", "esta criatura retorna ao campo no fim do próximo turno.", "Se ela sobreviver, congele-a." (o imperativo vale para o que o jogador faz; o que acontece ao alvo é descrito).
- **Nunca use "você", "seu/sua/seus" nem o nome da própria carta.** A própria carta é "esta criatura" (em campo) ou "esta carta" (quando o efeito age fora do campo: custo, mão, cemitério). Em vez de possessivo, use "aliado/aliada" e "inimigo/inimiga": "feitiço aliado", "cemitério aliado", "jogador aliado", "jogador inimigo".
- **Sujeito implícito** é permitido apenas quando for o jogador que controla a carta, em condições e opções: "se tiver mais orbes de mana que o oponente", "pode sacrificar…", "Se fizer isso, …". Não escreva "você pode".
- **Oponente**: "jogador inimigo" é o alvo de dano ("cause 2 de dano ao jogador inimigo"); "oponente" aparece em comparações, gatilhos e controle ("mais orbes que o oponente", "sob o controle do oponente", "Ao Início do Turno do Oponente"). Não use "adversário", "inimigo" sozinho para jogador, nem "o dele".
- Para retomar um alvo já citado, use "ela/ele" só como sujeito de uma condição ou consequência curta ("Se ela estiver Congelada, cause 4 de dano em vez disso."). Não encadeie pronomes.

**2. Vocabulário fixo**
- **"carta"**, nunca "card". Números sempre em algarismos: "1 carta", "2 cartas", "3 de dano".
- **Vida é só do jogador** e usa **"recupere N de Vida"**. Nunca "curar", "cura", "regenerar Vida". Criaturas não têm Vida: para tirar dano marcado de criatura, escreva "remova N de dano de…". Nos verbetes do glossário, o mesmo vale ("faz seu controlador recuperar Vida", "o dano marcado é removido").
- **Dano**: "cause N de dano a …" (nunca "dê", "inflija", "sofre"). Dano ao próprio jogador: "cause N de dano ao jogador aliado".
- **Poder (bônus aplicado por efeito)**: sempre **"fortaleça [alvo] em N"**, no imperativo, como "congele" e "destrua": "fortaleça esta criatura em 1.", "fortaleça as outras criaturas aliadas neste Local em 1.", "fortaleça todas as criaturas aliadas em 1." Sem duração, o bônus é **permanente**; para bônus temporário acrescente **"neste turno"** ("fortaleça todas as criaturas aliadas em 1 neste turno."). Nunca escreva "permanente"/"permanentemente" junto de "fortaleça", "até o fim do turno", "ganha +N permanente" nem "recebe". Valor variável: "fortaleça esta criatura em um valor igual ao Poder da criatura sacrificada", "em 2 por mana gasta (mín. 2)".
- **Poder (estado passivo/contínuo)**: bônus que existe enquanto uma condição vale (não é uma ação do efeito) continua descritivo, "ganha +N de Poder": "Enquanto controlar outra criatura aliada com Poder 5 ou mais, esta criatura ganha +4 de Poder.", "Esta criatura ganha +1 de Poder por criatura no cemitério aliado." Nos verbetes do glossário (Maestria), o bônus aplicado por efeito é descrito na voz passiva: "é fortalecida em 2 neste turno".
- **Congelado**: "congele" (verbo) e "Congelada/Congelado" (estado); não repita "neste turno", pois o status já dura o turno (ver glossário).
- **Status de dano contínuo com acúmulo (Veneno, Sangramento)**: "coloque N marcador(es) de Veneno/Sangramento em [alvo]" ("coloque 1 marcador de Sangramento em cada criatura inimiga.", "coloque 2 marcadores de Veneno em uma criatura inimiga."); singular com 1, plural a partir de 2; preposição "em" para o alvo. Nunca "aplique N Veneno", "envenene", "sangre" nem "N acúmulos". **Queimadura** não acumula e não tem marcadores: "aplique Queimadura a [alvo]".
- **Mana**: "orbe de mana vazio" e "orbe de mana temporário" (cheio, válido só no turno). Nunca "mana temporária", "orbe temporário cheio".
- **Local**: sempre "**neste Local**" / "o outro Local" / "entre os dois Locais", com L maiúsculo. Nunca "AQUI", "aqui" nem "neste local".
- **Quantificadores**: "cada" quando há quantidade ou status aplicado individualmente ("cause 1 de dano a cada criatura inimiga", "coloque 1 marcador de Sangramento em cada…"); "todas as" para mudanças de estado sem quantidade ("Destrua todas as criaturas.", "congele todas as criaturas inimigas…", "bana todas as…").
- **Ficha** sempre com F maiúsculo quando for categoria: "Ficha.", "(exceto Ficha)". **Cópia** idem.
- **Invocação de ficha**: "invoque N Nome (Ficha, N de Poder[, Palavra-chave]) [neste Local | sob o controle do oponente]", por exemplo "invoque 1 Espírito Choroso (Ficha, 1 de Poder) neste Local." Sem explicação longa do token; o texto da ficha vive no JSON dela.

**3. Estrutura do texto**
- **Primeira linha: palavras-chave**, na ordem em que aparecem no campo `keywords`/`rapidez`, cada uma em frase própria terminada em ponto, com o nível quando houver: "Rapidez 2. Escudo Mágico.", "Repulsão 1.", "Provocação. Regeneração.". **Toda palavra-chave do JSON (`keywords`, `rapidez`) precisa aparecer no texto.** Palavras-chave aparecem **só pelo nome**; a explicação mora no glossário de `scripts/ui/card_overlay.gd`. Nunca copie a explicação da mecânica para o texto (ex.: Provocação, Mobilidade, Maestria, Roubo de Vida).
- **Uma habilidade por linha** (`\n`), depois da linha de palavras-chave. Dentro de uma habilidade, frases terminadas em ponto; efeitos encadeados com vírgula e "e"; condição como "Se …, <imperativo>." ou "se …, <imperativo>" depois do gatilho.
- **Feitiços** não têm linha de gatilho: o texto é direto ("Cause 2 de dano a uma criatura inimiga.").
- **Habilidades passivas** começam com o sujeito ou com "Enquanto": "Enquanto controlar outra criatura aliada com Poder 5 ou mais, esta criatura ganha +4 de Poder."
- **Cartas sem habilidade** (só atributos) usam `rules_text` vazio. Não escreva descrições de ambientação ("Criatura pequena de Fúria"): isso é `flavor_text`, e elemento e tribo já aparecem como rótulos.
- Não repita o que o JSON mostra em outros campos (Poder base, custo, elemento).

**4. Gatilhos e prefixos** (nesta grafia exata, seguidos de dois-pontos e minúscula; o overlay os colore pela regex de `card_overlay.gd`, então mudar um nome exige atualizar a regex)
- `Ao Entrar:` · `Ao Jogar:` (decisão tomada ao jogar a carta, antes de entrar, ex.: sacrifício opcional) · `Ao Morrer:` · `Ao Morrer um Aliado:` · `Ao Fim do Turno:` · `Ao Início do Turno do Oponente:` · `Ao Ir Carta Aliada ao Cemitério:` · `Prelúdio:` · `Custo adicional:` (custo obrigatório extra ao jogar, ex.: "Custo adicional: sacrifique uma criatura aliada.").
- Restrições ficam entre parênteses logo depois do gatilho: "Ao Morrer um Aliado (1x por turno):", "Ao Morrer um Aliado (exceto Ficha):".
- **Ativar**: "Ativar (CUSTO[, LIMITE]): efeito". `CUSTO` é só o número de mana, sem a palavra "mana". `LIMITE` é "1x por turno" ou "1x em campo". Exemplos: "Ativar (3, 1x por turno): …", "Ativar (5, 1x em campo): …". Habilidade de Prelúdio ativada: "Prelúdio: Ativar (0, 1x por turno): …".
- Opcional + consequência: "Ao Jogar: pode sacrificar outra criatura aliada neste Local." / "Ao Entrar: se sacrificou, …". Para opções simples: "pode gastar toda a mana restante. Se fizer isso, …".
- Retorno ao campo: "esta criatura retorna ao campo no fim do próximo turno" (sem "seu" e sem explicar a origem do turno).
- Redução de custo: "o custo desta carta diminui em N (mín. M)." Nunca "custa N a menos".

**5. Sincronia com o código**
- Ao mudar uma redação, confira `card_overlay.gd`: a regex de gatilhos, a regex de palavras-chave e o `GLOSSARY` precisam continuar detectando os mesmos termos. Palavras-chave detectadas pelo texto: Mobilidade, Escudo Mágico, Escudo, Roubo de Vida, Indestrutível, Regeneração, Provocação, Repulsão N, Rompante, Maestria, Toque Letal, Salvaguarda, Rapidez N, Veneno, Sangramento, Queimadura, Congelado/Congelada.
- Nada no motor lê `rules_text` (ele é só apresentação e busca no construtor de deck), mas o texto precisa descrever exatamente o que as `effects` fazem. Texto sem efeito implementado continua proibido.
- `docs/adaptacoes_prebuilt.md` guarda notas históricas de adaptação e não segue este padrão; não o use como modelo de redação.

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
