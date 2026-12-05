# Direção e escopo da primeira partida

## Regras definidas pelo autor

- Cada jogador começa com 30 de Vida compartilhada.
- Há dois locais; cada um tem quatro espaços por jogador. Ambos podem causar dano à Vida dos jogadores.
- As criaturas lutam contra o espaço imediatamente oposto. Poder é o atributo unificado: em 4 contra 3, o 3 morre e o 4 sobrevive com 1; Poder igual elimina ambos.
- O dano marcado nas criaturas permanece entre turnos, até ser curado ou a criatura sair do campo; só os bônus temporários de Poder expiram no fim do turno. Uma criatura com Poder 0 ou menos continua viva até tomar dano; perder um bônus temporário não conta como dano. Sobreviventes diante de um espaço vazio causam à Vida inimiga seu Poder que restou após o combate.
- Criaturas recém-jogadas não participam do combate do turno em que entram: não causam nem recebem dano de combate e não transbordam. Rompante é a exceção: permite à criatura lutar e transbordar já no turno em que entra. Se houver uma criatura sem Rompante na coluna oposta, o confronto é pulado; sua presença ainda impede transbordo pela regra de espaço ocupado. Efeitos das criaturas recém-jogadas, incluindo Ao Entrar, continuam funcionando normalmente.
- No mesmo local, o dano de Vida dos dois lados é simultâneo (a Vida final reflete todas as colunas). O local esquerdo resolve primeiro, depois o direito. Só a decisão da partida usa a ordem das colunas: vale a primeira coluna (menor espaço) em que a Vida de algum jogador chega a 0 ou menos, e só há empate se os dois chegarem a 0 ou menos nessa mesma coluna. Quem tem a Vida final acima de 0 por cura de Roubo de Vida do mesmo local não perde.
- Deck de 25 cartas, no máximo duas cópias de cada carta (uma cópia para raridade Champion) e até 12 cópias totais de raridade Champion.
- Não há cartas de recurso, mas a interface desenha orbes de mana: cada um vale 1; o jogador começa com 2 cheios, orbes vazios enchem no próximo turno e cada turno adiciona um novo cheio, até 10 no total. Cartas de ramp podem adicionar orbes vazios.
- Mão inicial de três. Antes de planejar no primeiro turno, o jogador pode uma vez devolver as três cartas ao deck, embaralhar e comprar três novamente, sem penalidade; pode receber as mesmas cartas. A mão pode passar de 7 durante o turno; ao fim dele, descartam-se automaticamente as cartas mais recentes até restarem 7. Elementos e tribos existem sem restringir construção de deck; domínios restringem o deck (até dois domínios principais, cartas sem domínio são neutras) e não substituem o elemento.
- Sangramento e Veneno persistem; cada acúmulo causa 1 de dano no início do turno. Queimadura não acumula e causa metade do Poder, arredondada para baixo.
- As cartas revelam juntas; todas as criaturas dos dois jogadores entram no campo primeiro. Depois resolvem apenas Ao Entrar e feitiços: primeiro todas as ações do jogador com Iniciativa, na ordem escolhida por ele, depois todas as do outro jogador, também na ordem escolhida. Gatilhos Ao Morrer resolvem antes da próxima ação revelada. Uma invocação cujo espaço estiver ocupado falha e vai ao descarte. A partida só verifica vitória ao terminar a fila; Vida 0 para ambos empata.
- Todos os confrontos dentro de um local calculam o dano com o Poder anterior ao dano e resolvem simultaneamente. Provocação escolhe a criatura inimiga no menor espaço ocupado ainda não escolhida e troca sua luta normal, quando existe, pelo confronto com a provocadora; a provocadora mantém seu confronto normal. As cartas não mudam de espaço. Depois do combate, o transbordo sempre usa a coluna original: cada sobrevivente causa seu Poder restante à Vida se o espaço oposto estiver vazio, inclusive uma criatura redirecionada por Provocação.
- Salvaguarda impede efeitos inimigos direcionados. Escudo Mágico bloqueia e consome o primeiro efeito inimigo direcionado; efeitos em área não quebram o escudo. Escudo anula completamente a próxima instância de dano de combate ou de efeito e então se quebra; ticks de Veneno, Sangramento e Queimadura não o atingem, e Indestrutível impede o dano sem gastá-lo. Cura normal e Roubo de Vida respeitam o máximo de Vida atual do jogador, que começa em 30. Regeneração cura todo o dano marcado da criatura no começo de cada turno, antes dos ticks de Veneno, Sangramento e Queimadura.

## O que está implementado

- Tela de título, hub dos dois prebuilt, partida contra IA, mão com arrastar e soltar, colocação de criaturas, escolha de alvos de feitiços/ETBs, desfazer ação, confirmação simultânea, combate, status, vitória/empate e retorno ao menu. Não há sistema ou posição de Líder.
- Dois decks adaptados: **Raízes do Trovão** e **Cinzas e Sangue**. Cada um tem 25 cartas e respeita os limites de cópias e Champion.
- Card-view vertical com arte quase integral, moldura estreita dourada, custo em vermelho no canto superior esquerdo e Poder atual em azul no canto superior direito. O nome fica abaixo da imagem; o texto completo aparece na dica ao passar o cursor.
- O motor está em `scripts/game/game_engine.gd`; a interface e IA em `scripts/game/main.gd`; as cartas individuais em `data/cards/`.

## Suposições de regra ainda abertas

Algumas decisões ainda estão abertas e aparecem em [`pendencias_de_design.md`](pendencias_de_design.md). O fluxo implementado já usa orbes cheios/vazios, compra no começo do turno, efeitos por iniciativa e transbordo calculado pela coluna original depois do combate.

O arquivo [`adaptacoes_prebuilt.md`](adaptacoes_prebuilt.md) registra as conversões de cartas e keywords dos dois decks. O restante do card pool original não foi importado para o primeiro protótipo.
