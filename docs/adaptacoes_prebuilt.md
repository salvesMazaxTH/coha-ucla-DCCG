# Adaptações dos dois prebuilt

Os decks foram reduzidos ao formato deste jogo: 25 cartas, até duas cópias de cada carta e sem cartas de recurso. O custo e o Poder abaixo são os valores usados no protótipo; Poder foi reajustado carta a carta, não calculado por uma fórmula única de ATK/HP. A raridade Champion foi mantida nas cartas de raridade `champion` da origem. Os orbes vazios/cheios são marcadores da interface e não ocupam espaço no deck.

## Raízes do Trovão

Plano preservado: Natureza/Tormenta com começo de jogo estável, compra e criaturas grandes. As 12 cartas de recurso do deck original saíram. Da lista original de criaturas/feitiços, ficaram 13 nomes; foram removidos Ayra e Cinzagarra, Varkhess, Beemote da Cratera de Jade, Verme Vharzúlico, Despota da Chacina, Carga Acumulada, Gigante Elétrico e Fio Desencapado. Plantio Acelerado também saiu do UCLA 3; suas duas vagas no deck foram para uma segunda Naira e uma segunda Tox Vipranna. As cópias de Naja Cobradora, Raízes Profundas, Fagulha Bocejante, Espírito Carregado e Voltexz foram reduzidas de três para duas.

| Carta | Custo / Poder | Conversão de efeito |
|---|---:|---|
| Naira, Raiz do Trovão | 6 / 5 | Ao entrar, ganha 1 orbe de mana vazio e compra 1 carta. |
| Raízes Profundas | 2 / — | Ganha 1 orbe vazio, que não dá mana no turno em que entra. |
| Naja Cobradora de Impostos | 3 / 3 | Mantida como criatura; o Tóxico que disparava ao atingir jogador foi removido. |
| Tox Vipranna | 5 / 5 | Mantém o Ao Entrar que põe 2 Venenos numa criatura inimiga. Foram removidas a cura disparada por dano de Veneno, a cura mínima, o bônus temporário e o limite por turno. |
| Carneiro das Copas | 6 / 6 | Mantido como criatura de Poder alto e recebeu Provocação. Regeneração e Sobrepujança não foram carregadas para o protótipo. |
| Primevo Colossal | 6 / 6 | Seu efeito de recurso/Tributo virou +1 Poder permanente para as criaturas aliadas ao entrar. |
| Ancião do Primeiro Bosque | 7 / 7 | Ao entrar, compra 1 carta e dá +1 Poder permanente às outras criaturas aliadas AQUI. Provocação redireciona para o Ancião a luta normal da criatura inimiga no menor espaço ocupado; o Ancião mantém sua luta normal. O dano à Vida ainda é calculado pela coluna original depois do combate. Salvaguarda bloqueia efeitos inimigos direcionados. Sobrepujança foi removida. |
| Sylvar, Cerne Andante | 8 / 7 | As duas fichas e o bônus no começo do combate viraram +1 Poder temporário para as criaturas aliadas ao entrar. Provocação foi mantida com o mesmo redirecionamento do Ancião; as fichas, Sobrepujança e Regeneração foram removidas. |
| Fagulha Bocejante | 2 / 2 | Prelúdio (`resolutionPhase: preparation`): resolve na hora durante a preparação. Ao ativar sem custo, uma vez por turno, ganha 1 de mana temporária, disponível antes de confirmar o plano. |
| Espírito Carregado | 4 / 3 | Ao entrar, se você tiver a mesma quantidade ou menos orbes que o oponente, ganha 1 orbe vazio. Rapidez, Voo, Esquiva e Obsessão foram removidos. |
| Eletroad | 4 / 4 | Prelúdio opcional ao planejar: com mais orbes que o adversário, ganha 1 orbe temporário cheio e só pode jogar criaturas nesse turno. |
| Fulgurvoltz | 11 / 7 | Se sobrar qualquer mana ao fim do turno, acumula desconto de 1 (mínimo 5). Ativação por 5, uma vez em campo: bane todas as criaturas inimigas aqui. |
| Voltexz | 12 / 8 | Se sobrar qualquer mana ao fim do turno, acumula desconto de 1 (mínimo 6). Ao entrar, pode gastar toda a mana restante para dar às outras aliadas aqui +X Poder permanente, sendo X a mana gasta + 1. Escudo Mágico. |

## Cinzas e Sangue

Plano preservado: Fúria/Trevas aggro, com criaturas baratas, dano direto e feitiços de remoção. As 12 cartas de recurso do deck original saíram. Ficaram 15 nomes; Gorbo Escarra-Rubra, Frenesi Escarlate e Piromante do Ocaso foram retirados. Faísca Errante, Rato do Ossuário, Visconde Mordisco, Labareda, Bola de Fogo, Estrondador Ígneo, Diabrete Sombrio e Fênix Menor foram reduzidos de três cópias para duas.

| Carta | Custo / Poder | Conversão de efeito |
|---|---:|---|
| Esther | 4 / 4 | Sacrificar outra criatura para ganhar marcadores e Rompante virou causar 2 de dano à Vida inimiga ao entrar; não exige sacrifício nem causa dano à própria Vida. |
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
- **Regeneração e retorno da Fênix:** não há prevenção de morte nem retorno de carta nesta versão. O Ao Morrer da Fênix foi convertido em dano à Vida.
- **Rapidez, Longo Alcance e Voo:** removidos; não há declaração de ataque, bloqueio, prioridade de golpe ou evasão de bloqueador.
- **Esquiva:** removida; não há bloqueadores dos quais desviar.
- **Salvaguarda:** mantida. Impede efeitos do oponente que escolham a criatura como alvo; efeitos em área continuam afetando-a.
- **Escudo Mágico:** mantido como uma carga de Salvaguarda. O primeiro efeito inimigo direcionado é bloqueado e consome o escudo; efeitos em área não o consomem.
- **Roubo de Vida:** mantido. Cura o jogador controlador pelo dano que a criatura causa, até 30 de Vida; não cura a criatura atacante.
- **Intimidação e Obsessão:** removidas; não há regras de escolha de bloqueadores ou alvos que esses rótulos alterem no protótipo.
- **Ao Atacar e Ao Atingir o Jogador:** esses gatilhos de origem ainda não são gerais no motor. Guerreiro Ígneo ficou sem o bônus Ao Atacar; Estrondador Ígneo recebeu dano direto Ao Entrar. Aliado Morre agora funciona especificamente para o Diabrete Sombrio, uma vez por turno.

Estas conversões são a primeira versão jogável dos decks. Custos e Poder ainda precisam de partidas de balanceamento; a conversão não declara que os números já estão equilibrados.
