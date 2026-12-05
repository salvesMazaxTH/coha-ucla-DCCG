# Adaptações dos dois prebuilt

Os decks foram reduzidos ao formato deste jogo: 25 cartas, até duas cópias de cada carta (uma para raridade Champion) e sem cartas de recurso. O custo e o Poder abaixo são os valores usados no protótipo; Poder foi reajustado carta a carta, não calculado por uma fórmula única de ATK/HP. A raridade Champion foi mantida nas cartas de raridade `champion` da origem. Os orbes vazios/cheios são marcadores da interface e não ocupam espaço no deck.

## Raízes do Trovão

Plano preservado: Natureza com começo de jogo estável, compra e criaturas grandes. As 12 cartas de recurso do deck original saíram. Da lista original de criaturas/feitiços, ficaram 13 nomes; foram removidos Ayra e Cinzagarra, Varkhess, Beemote da Cratera de Jade, Verme Vharzúlico, Despota da Chacina, Carga Acumulada, Gigante Elétrico e Fio Desencapado. Plantio Acelerado também saiu do UCLA 3; suas duas vagas no deck foram para uma segunda Naira e uma segunda Tox Vipranna. As cópias de Naja Cobradora, Raízes Profundas, Fagulha Bocejante e Espírito Carregado foram reduzidas de três para duas. Com o limite de uma cópia por carta Champion, Tox Vipranna, Sylvar e Voltexz ficaram com uma cópia cada, e as três vagas foram para Labareda (2) e Bola de Fogo (1). Com a regra dos dois domínios principais, o catálogo atual não tem cartas Natureza/Tormenta suficientes para 25 cartas legais (22 no limite de cópias); o deck passou a ser Natureza + Fúria: as cartas só de Tormenta (Fagulha Bocejante, Espírito Carregado, Eletroad, Fulgurvoltz e Voltexz) saíram e entraram Faísca Errante (2), Guerreiro Ígneo (2), Estrondador Ígneo (2) e Fênix Menor (2), além de Labareda e Bola de Fogo; Naira, de Natureza e Tormenta, continua por cobrir Natureza.

| Carta | Custo / Poder | Conversão de efeito |
|---|---:|---|
| Naira, Raiz do Trovão | 6 / 5 | Ao entrar, ganha 1 orbe de mana vazio e compra 1 carta. |
| Raízes Profundas | 2 / — | Ganha 1 orbe vazio, que não dá mana no turno em que entra. |
| Naja Cobradora de Impostos | 3 / 3 | Mantida como criatura; o Tóxico que disparava ao atingir jogador foi removido. |
| Tox Vipranna | 5 / 5 | Mantém o Ao Entrar que põe 2 Venenos numa criatura inimiga. Foram removidas a cura disparada por dano de Veneno, a cura mínima, o bônus temporário e o limite por turno. |
| Carneiro das Copas | 6 / 6 | Mantido como criatura de Poder alto, recebeu Provocação e manteve Regeneração. Sobrepujança não foi carregada para o protótipo. |
| Primevo Colossal | 6 / 6 | Seu efeito de recurso/Tributo virou +1 Poder permanente para as criaturas aliadas ao entrar. |
| Ancião do Primeiro Bosque | 7 / 7 | Ao entrar, compra 1 carta e dá +1 Poder permanente às outras criaturas aliadas AQUI. Provocação redireciona para o Ancião a luta normal da criatura inimiga no menor espaço ocupado; o Ancião mantém sua luta normal. O dano à Vida ainda é calculado pela coluna original depois do combate. Salvaguarda bloqueia efeitos inimigos direcionados. Sobrepujança foi removida. |
| Sylvar, Cerne Andante | 8 / 7 | As duas fichas e o bônus no começo do combate viraram +1 Poder temporário para as criaturas aliadas ao entrar. Provocação foi mantida com o mesmo redirecionamento do Ancião; Regeneração foi mantida; as fichas e Sobrepujança foram removidas. |
| Fagulha Bocejante | 2 / 2 | Prelúdio (`resolutionPhase: preparation`): resolve na hora durante a preparação. Ao ativar sem custo, uma vez por turno, ganha 1 de mana temporária, disponível antes de confirmar o plano. |
| Espírito Carregado | 4 / 3 | Ao entrar, se você tiver a mesma quantidade ou menos orbes que o oponente, ganha 1 orbe vazio. Rapidez, Voo, Esquiva e Obsessão foram removidos. |
| Eletroad | 4 / 4 | Prelúdio opcional ao planejar: com mais orbes que o adversário, ganha 1 orbe temporário cheio e só pode jogar criaturas nesse turno. |
| Fulgurvoltz | 11 / 7 | Se sobrar qualquer mana ao fim do turno, acumula desconto de 1 (mínimo 5). Ativação por 5, uma vez em campo: bane todas as criaturas inimigas aqui. |
| Voltexz | 12 / 8 | Se sobrar qualquer mana ao fim do turno, acumula desconto de 1 (mínimo 6). Ao entrar, pode gastar toda a mana restante para dar às outras aliadas aqui +2 Poder permanente por mana gasta (mínimo +2). Escudo Mágico. |

## Cinzas e Sangue

Plano preservado: Fúria/Trevas aggro, com criaturas baratas, dano direto e feitiços de remoção. As 12 cartas de recurso do deck original saíram. Ficaram 15 nomes; Gorbo Escarra-Rubra, Frenesi Escarlate e Piromante do Ocaso foram retirados. Faísca Errante, Rato do Ossuário, Visconde Mordisco, Labareda, Bola de Fogo, Estrondador Ígneo, Diabrete Sombrio e Fênix Menor foram reduzidos de três cópias para duas.

| Carta | Custo / Poder | Conversão de efeito |
|---|---:|---|
| Esther | 4 / 2 | Sacrificar outra criatura aliada é opcional. Se sacrificar, ao entrar você sofre 2 de dano e ela ganha Poder permanente igual ao Poder da sacrificada (os marcadores +X/+X viraram Poder). Rompante é keyword fixa, mesmo sem sacrifício (na origem ela só o ganhava ao sacrificar). |
| Faísca Errante | 1 / 2 | O 1/1 virou Poder 2. Rompante foi mantido: ela pode lutar no turno em que entra. |
| Rato do Ossuário | 1 / 2 | Mantém Ao Morrer: 2 de dano à Vida inimiga. O 2/1 virou Poder 2. |
| Visconde Mordisco | 2 / 3 | O 2/1 virou Poder 3. Rompante e Roubo de Vida foram mantidos. O Roubo de Vida cura o jogador controlador pelo dano causado, até 30 de Vida; não cura a criatura. |
| Labareda | 1 / — | Mantém 2 de dano, agora reduzindo o Poder de uma criatura inimiga. |
| Bola de Fogo | 2 / — | Os 3 de dano a qualquer alvo agora só podem mirar criatura inimiga. |
| Lamento Fúnebre | 2 / — | Mantém 3 de dano direto à Vida inimiga. |
| Guerreiro Ígneo | 2 / 3 | O 2/1 virou Poder 3 e Rompante foi mantido. O +1 de Ataque Ao Atacar foi removido porque este combate não declara atacantes. |
| Estrondador Ígneo | 2 / 3 | O 2/3 virou Poder 3. Sobrepujança foi removida; o dano a bloqueadores Ao Atingir o Jogador virou 1 de dano à Vida inimiga ao entrar. |
| Diabrete Sombrio | 2 / 2 | Rompante foi preservado. Ao Morrer causa 1 de dano à Vida inimiga. Aliado Morre (1x por turno) agora é obrigatório: causa 1 de dano à Vida inimiga, compra 1 carta e descarta 1 carta escolhida pelo jogador. |
| Fênix Menor | 3 / 3 | O 2/2 virou Poder 3. Em vez de voltar como 1/1 ao morrer, causa 1 de dano à Vida inimiga. Voo foi removido. |
| Irina Lançachamas | 4 / 4 | O Ao Entrar agora causa 3 de dano e aplica Queimadura a uma criatura inimiga. O dano original a qualquer alvo e o marcador antigo de Queimadura foram ajustados às regras novas. |
| Erupção | 4 / — | Os modos de 6 de dano a criatura ou 4 a jogador viraram 5 de dano a uma criatura inimiga. |
| Vulcãozinho Malcriado | 5 / 5 | O dano próprio ao entrar foi removido. Ao entrar, causa 1 de dano às criaturas inimigas AQUI; ao morrer, causa 2 à Vida inimiga, em vez de 3 a todas as criaturas e ao jogador. Sobrepujança foi removida. |
| Reduzir a Cinzas | 5 / — | Mantém a destruição de uma criatura inimiga e o dano próprio, reduzido a 1 para cada jogador. O banimento adicional foi removido. |

## Keywords e gatilhos que precisaram de uma decisão explícita

- **Tóxico:** o gatilho de Naja Cobradora ao causar dano ao jogador não existe no motor atual e foi removido. Tox Vipranna conserva o efeito de aplicar 2 Venenos por ser Ao Entrar. Cada acúmulo de Veneno causa 1 de dano no começo de cada turno e não é consumido.
- **Sobrepujança:** removida. Qualquer criatura que sobreviva diante de um espaço vazio já causa dano à Vida; não há um dano excedente separado.
- **Provocação:** mantida e adaptada ao combate simultâneo por espaços. Cada criatura com a keyword escolhe a criatura inimiga no menor espaço ocupado ainda não escolhida. Se ela já tinha uma luta normal, troca essa luta pelo confronto contra a provocadora; a provocadora mantém seu confronto normal. As unidades não mudam de espaço e todo o dano é calculado antes de aplicar qualquer dano. Depois, cada sobrevivente causa à Vida seu Poder restante sempre que o espaço oposto da coluna original estiver vazio, inclusive uma criatura que enfrentou uma provocadora.
- **Prelúdio:** uma habilidade ativada com `resolutionPhase: preparation` resolve imediatamente na fase de preparação, antes da confirmação dos planos. Seus efeitos ficam disponíveis ao montar o plano daquele turno; não são adiados até a resolução dos planos.
- **Rompante:** permite lutar no turno em que a criatura entra, ignorando a regra de enjoo de invocação. Ela ainda usa o combate normal por espaços opostos; se sobreviver e o espaço oposto estiver vazio, também causa transbordo à Vida pelo Poder restante. Rompante não protege a criatura de feitiços ou efeitos antes do combate. Foi preservado na Faísca Errante, no Visconde Mordisco e no Guerreiro Ígneo, além do Diabrete Sombrio.
- **Regeneração:** portada como no UCLA 2 — no começo de cada turno, antes dos ticks de Veneno, Sangramento e Queimadura, todo o dano marcado na criatura é curado. Só Carneiro das Copas e Sylvar, que a tinham na origem, a receberam.
- **Retorno da Fênix:** não há prevenção de morte nem retorno de carta nesta versão. O Ao Morrer da Fênix foi convertido em dano à Vida.
- **Rapidez, Longo Alcance e Voo:** removidos; não há declaração de ataque, bloqueio, prioridade de golpe ou evasão de bloqueador.
- **Esquiva:** removida; não há bloqueadores dos quais desviar.
- **Salvaguarda:** mantida. Impede efeitos do oponente que escolham a criatura como alvo; efeitos em área continuam afetando-a.
- **Escudo Mágico:** mantido como uma carga de Salvaguarda. O primeiro efeito inimigo direcionado é bloqueado e consome o escudo; efeitos em área não o consomem.
- **Roubo de Vida:** mantido. Cura o jogador controlador pelo dano que a criatura causa, até o máximo de Vida atual dele (30 no início); não cura a criatura atacante.
- **Intimidação e Obsessão:** removidas; não há regras de escolha de bloqueadores ou alvos que esses rótulos alterem no protótipo.
- **Ao Atacar e Ao Atingir o Jogador:** esses gatilhos de origem ainda não são gerais no motor. Guerreiro Ígneo ficou sem o bônus Ao Atacar; Estrondador Ígneo recebeu dano direto Ao Entrar. Aliado Morre agora funciona especificamente para o Diabrete Sombrio, uma vez por turno.

Estas conversões são a primeira versão jogável dos decks. Custos e Poder ainda precisam de partidas de balanceamento; a conversão não declara que os números já estão equilibrados.
- **Revivente Eterno:** custo 3 e Ataque 3 da origem viram custo 3 e Poder 3; a Vida separada da origem foi absorvida pelo Poder unificado. Ao Morrer, retorna no fim do próximo turno em um espaço vazio sorteado entre os dois locais; se o campo estiver cheio, permanece no cemitério. A keyword Obsessão foi omitida porque no UCLA 2 significava que a criatura não bloqueia, e o UCLA 3 não possui bloqueios.

## Portabilidade de Trevas (UCLA Card 2)

Cartas da essência Trevas convertidas com operações já existentes no motor. O elemento ficou `sombra`, como nas outras cartas de Trevas. Nenhuma delas entrou em deck pronto, e os números ainda precisam de partidas de balanceamento.

| Carta | Custo / Poder | Adaptação |
|---|---|---|
| Morcego Mensageiro | 2 / 2 | 2/2 virou Poder 2. O Ao Entrar aplica 1 Sangramento a uma criatura inimiga escolhida; deixou de ser opcional, porque o motor não tem alvo opcional. |
| Cantora de Velório | 2 / 1 | 2/1 virou Poder 1, para compensar a ficha. O Ao Entrar invoca sempre um Espírito Choroso no mesmo local, desde que haja espaço livre ali. |
| Espírito Choroso (ficha) | 0 / 1 | Ficha 1/1 virou Poder 1, sem efeito. |
| Carpideira | 2 / 1 | Nome encurtado de "Carpideira Soluço-Curto". 1/2 virou Poder 1. O alvo aleatório, que podia incluir o jogador, virou 2 de dano à Vida inimiga, pois o motor não tem alvos aleatórios. Recebeu o limite de 1x por turno, como o Diabrete Sombrio, para não escalar com mortes em massa. |
| Lorde Sanguessuga | 7 / 6 | 6/7 virou Poder 6, com Roubo de Vida mantido. Ao Entrar recupera 3 de Vida. Os 3 Sangramentos distribuídos aleatoriamente viraram 1 Sangramento em cada criatura inimiga AQUI, até 4 acúmulos. O tributo da origem foi removido. |
| Sangria Geral | 4 / — | Sem mudança: aplica 1 Sangramento a cada criatura inimiga, nos dois locais. |
| Replicador Maldito | 3 / 2 | 2/3 virou Poder 2. Ao Morrer, invoca no local onde morreu uma cópia de si mesmo sem o efeito, como no original (que também cria a cópia como ficha). A cópia é a definição `replicador_maldito_copia`: mesmo nome, arte, custo e Poder, com `token: true` e sem `on_death`. |
| Replicador Maldito (cópia, ficha) | 3 / 2 | Texto "Cópia: sem efeito." Não vai para o cemitério e não aparece no construtor de deck. |
| Drex (fora do prebuilt) | 4 / 3 | Roubo de Vida e Escudo mantidos. A ativação (1 mana, 1x por turno) aplica 1 Sangramento a cada criatura inimiga AQUI e dá +1 Poder permanente ao Drex. Foram removidos o espalhamento aleatório de Sangramento, a cura condicionada ao dano de status e o custo extra de descarte/sacrifício. |

Ficaram de fora por exigirem capacidade nova do motor ou da interface:

- **Sacrifício como custo de feitiço:** Colheita de Almas, Pacto de Mortalha, Mordida de Defunto e Tributo ao Abismo. O motor cobra `cost_sacrifice` em qualquer ação, mas a interface e a IA só oferecem o sacrifício para criaturas.
- **Retorno do cemitério para o campo:** Chamado do Além e O Espiritomante.
- **Moer (mill) e Garimpar:** Cova Rasa, Titânico Morcegalma e Tributo ao Abismo.
- **Anular:** Oferenda ao Vazio e Elias Mordren.
- **Outras capacidades sem equivalente:** Coveiro Bis (Ao Morrer duas vezes), Ceifador do Último Toque (condenar e Toque Letal), Banquete Carmesim (contagem de cura no turno).
- **Duplicatas de cartas existentes:** Fênix da Chama Profana repetiria o retorno do Revivente Eterno e perderia Voo.
- **Tipo não suportado:** Ossuário Sem Fundo é um artefato.
