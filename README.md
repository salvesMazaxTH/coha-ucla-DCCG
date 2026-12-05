# UCLA 3

Jogo de cartas para dois jogadores, com partidas contra IA e online por código de sala. A tela inicial leva ao hub de decks pré-prontos e personalizados.

## Online

Execute `iniciar_servidor_online.bat` no PC hospedeiro. No jogo, abra **ONLINE**, escolha o deck e clique em **CRIAR SALA** ou **ENTRAR COM CÓDIGO**. Em outro aparelho, configure **SERVIDOR** com `ws://IP-DO-PC:8072`. O servidor Web também inicia o servidor de partidas e oferece a conexão `/ws`. Veja [configuração e funcionamento](docs/online.md).

## Abrir

Dê dois cliques em [`jogar.bat`](jogar.bat). O launcher procura Godot 4.7.2 em `%USERPROFILE%\tools\godot` e, como alternativa, no pacote do WinGet.

## Jogar

1. Escolha **Jogar** na tela inicial e selecione **Raízes do Trovão** ou **Cinzas e Sangue** no hub. A IA usa o outro prebuilt.
2. Arraste uma criatura da mão e solte num espaço vazio seu quando ele brilhar. Feitiços com alvo devem ser soltos sobre uma criatura inimiga; feitiços sem alvo devem ser soltos na zona **FEITIÇO**. A carta sai da mão ao ser solta. Se uma criatura tiver um alvo de Ao Entrar, escolha a criatura inimiga depois de posicioná-la.
3. Clique em **Desfazer última** para retirar a ação mais recente. A ordem restante é a ordem que você escolheu.
4. Clique em **Confirmar ações e resolver**. Os dois planos revelam juntos, a IA escolhe e confirma suas ações, e o turno resolve.
5. Após a partida, use **Voltar ao menu** para começar outra.

O custo e o Poder aparecem nos cantos superiores da carta. Passe o cursor sobre uma carta para ler seu texto. O plano e a mão da IA ficam ocultos até a revelação. As artes vieram do UCLA Card 2; esta versão não tem Líderes nem espaço de Líder.

## Regras da primeira versão

- 30 de Vida compartilhada por jogador; a partida termina quando a Vida chega a zero.
- Dois locais, cada um com quatro espaços por jogador. Cartas lutam contra o espaço diretamente oposto.
- Poder é o atributo unificado: o dano reduz o Poder atual e fica marcado entre turnos, até ser curado ou a criatura sair do campo. Bônus temporários de Poder expiram no fim do turno. Poder maior sobrevive com a diferença; Poder igual elimina ambos.
- Todos os confrontos de uma localidade usam o Poder antes do dano e resolvem simultaneamente. Provocação escolhe a criatura inimiga no menor espaço ocupado: ela troca seu confronto normal (ou o ataque à Vida, se estivesse livre) pelo confronto contra a provocadora. A provocadora mantém seu confronto normal; as cartas não mudam de espaço. O mesmo alvo não é redirecionado duas vezes no local.
- Depois das lutas, cada sobrevivente cujo espaço oposto esteja vazio causa à Vida inimiga seu Poder restante. Isso também vale para a criatura que enfrentou a provocadora: o transbordo é sempre verificado na coluna original dela. Uma sobrevivente ainda oposta a uma criatura continua bloqueada, mesmo sem ter lutado com ela. O local esquerdo resolve antes do direito; dano à Vida dentro do local é simultâneo, mas a decisão da partida usa a ordem das colunas: vence quem não estiver a 0 ou menos de Vida na primeira coluna (menor espaço) em que alguém chegou a 0 ou menos, e só há empate se os dois chegarem a 0 ou menos nessa mesma coluna. A cura de Roubo de Vida do mesmo local ainda pode salvar o jogador (a Vida final precisa ser 0 ou menos).
- Criaturas recém-jogadas não participam do combate do turno em que entram: não causam nem recebem dano de combate e não transbordam. Rompante é a exceção: permite à criatura lutar e transbordar já no turno em que entra. Se houver uma criatura sem Rompante na coluna oposta, o confronto é pulado; sua presença ainda impede transbordo pela regra de espaço ocupado. Efeitos das criaturas recém-jogadas, incluindo Ao Entrar, continuam funcionando normalmente.
- Turnos simultâneos. Cada jogador ordena suas ações; planos revelam juntos e depois resolvem alternadamente pela iniciativa. Ao Morrer resolve antes da próxima ação.
- Na resolução, todas as criaturas planejadas pelos dois jogadores entram no campo antes de qualquer Ao Entrar ou feitiço. Depois, apenas Ao Entrar e feitiços ocupam a fila alternada; criaturas sem Ao Entrar não criam uma ação extra.
- Orbes de mana desenhados na interface: cada jogador começa com um orbe cheio. No início de cada turno, os orbes vazios enchem e o jogador ganha um orbe cheio, até 10 no total; sem ramp, há 1 mana no primeiro turno, 2 no segundo e assim por diante. Cartas de ramp acrescentam orbes vazios, que só enchem no próximo turno. Mão inicial de três, sem mulligan, e uma compra a partir do segundo turno.
- Roubo de Vida cura o jogador controlador pelo dano causado pela criatura, até 30 de Vida. Salvaguarda impede efeitos inimigos que escolham a criatura como alvo. Escudo Mágico bloqueia e consome a primeira tentativa inimiga direcionada; efeitos em área não o gastam. Escudo anula completamente a próxima instância de dano de combate ou de efeito e então se quebra; ticks de Veneno, Sangramento e Queimadura não o atingem. Indestrutível impede que qualquer dano (de combate, efeitos ou status) seja marcado na criatura e a protege de efeitos de destruição. Regeneração cura todo o dano marcado da criatura no começo de cada turno, antes dos ticks de Veneno, Sangramento e Queimadura.
- Deck de 25 cartas, até duas cópias de cada carta (uma cópia para cartas Champion) e até 12 cópias Champion. Um deck tem até dois domínios principais (Fúria, Fluxo, Natureza, Tormenta, Trevas, Devoção) e toda carta não neutra precisa ter pelo menos um deles; cartas sem domínio são neutras. Não há cartas de recurso; elementos e tribos continuam como marcas de carta e coexistem com o domínio, exibido num selo abaixo do orbe de custo.
- Sangramento e Veneno causam 1 de dano por acúmulo no início do turno e persistem. Queimadura é uma marca única e causa metade do Poder atual, arredondada para baixo.

## Conteúdo e decisões

- Cada carta tem seu JSON em [`data/cards/`](data/cards/), organizado por conjunto e domínio (a pasta é o primeiro domínio da carta; o elemento continua sendo só um campo); listas e quantidades ficam em [`data/decks/prebuilt/`](data/decks/prebuilt/).
- A lista carta a carta das conversões de **Raízes do Trovão** e **Cinzas e Sangue** está em [`docs/adaptacoes_prebuilt.md`](docs/adaptacoes_prebuilt.md).
- A fila de regras que ainda usa suposições provisórias está em [`docs/pendencias_de_design.md`](docs/pendencias_de_design.md).
- A API e o formato dos efeitos estão em [`docs/formato_cartas_motor.md`](docs/formato_cartas_motor.md).

O primeiro conjunto usa efeitos que o motor executa: dano, destruição, cura, compra, bônus de Poder e status. Cartas e keywords fora deste catálogo ainda não estão no jogo.
