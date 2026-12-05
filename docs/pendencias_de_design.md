# Decisões em aberto e mecânicas fora do primeiro conjunto

Esta é a lista viva solicitada pelo autor. Uma suposição que permite jogar não equivale a uma decisão final de design.

## Regras definidas pelo autor

- Vida compartilhada inicial de 30 para cada jogador.
- Dois locais, quatro espaços por jogador em cada um; os dois dão acesso à Vida.
- Poder é o atributo unificado. Combate é entre espaços opostos: Poder maior sobrevive com a diferença, Poder igual elimina ambos. O dano marcado nas criaturas permanece entre turnos até ser curado; bônus temporários de Poder expiram no fim do turno. Uma criatura com Poder 0 ou menos continua viva até tomar dano; perder um bônus temporário, por si só, não é dano.
- Sobreviventes diante de espaço vazio causam seu Poder restante à Vida do oponente. No local, os dois danos à Vida ocorrem simultaneamente; o local esquerdo resolve primeiro.
- Criaturas recém-jogadas não participam do combate do turno em que entram: não causam nem recebem dano de combate e não transbordam. Rompante é a exceção: permite à criatura lutar e transbordar já no turno em que entra. Se houver uma criatura sem Rompante na coluna oposta, o confronto é pulado; sua presença ainda impede transbordo pela regra de espaço ocupado. Efeitos das criaturas recém-jogadas, incluindo Ao Entrar, continuam funcionando normalmente.
- Todos os confrontos de cada local calculam dano com o Poder antes do combate e resolvem simultaneamente. Provocação escolhe a criatura inimiga no menor espaço ocupado ainda não escolhida; se ela já tinha uma luta normal, troca essa luta pelo confronto contra a provocadora, que mantém o próprio confronto normal. As criaturas permanecem em seus espaços. Depois do combate, cada sobrevivente causa seu Poder restante à Vida se o espaço oposto da coluna original estiver vazio, inclusive uma criatura que enfrentou uma provocadora. Se o espaço oposto ainda estiver ocupado por uma sobrevivente, não há transbordo.
- Deck de 25, até duas cópias da mesma carta (uma, se for Champion) e até 12 cópias totais de raridade Champion.
- Elementos e tribos ficam como características de carta, sem restrições de deck. Domínios restringem a construção do deck (até dois principais; cartas neutras entram em qualquer deck) e coexistem com o elemento; Essências e cartas de recurso não existem; orbes cheios/vazios são objetos desenhados pela interface.
- O jogador começa com 2 orbes cheios. Orbes vazios enchem no início do turno seguinte; cada turno também acrescenta um orbe cheio até o total chegar a 10. Cartas de ramp acrescentam orbes vazios. Mão inicial de 3; uma vez antes de planejar no primeiro turno, o jogador pode devolver as três ao deck, embaralhar e comprar três (podem ser as mesmas), sem penalidade. Ao fim do turno, descartam-se automaticamente as cartas mais recentes acima do limite de 7.
- Salvaguarda bloqueia efeitos inimigos direcionados. Escudo Mágico bloqueia o primeiro efeito inimigo direcionado e se consome; efeitos em área não o quebram. Escudo anula a próxima instância de dano de combate ou de efeito e se quebra; ticks de status não o atingem. Cura normal e Roubo de Vida respeitam o máximo de Vida atual do jogador (30 no início). Regeneração cura todo o dano marcado da criatura no começo de cada turno, antes dos ticks de Veneno, Sangramento e Queimadura.
- Turnos simultâneos: as cartas são reveladas juntas. Cada jogador escolhe a ordem das suas ações; depois de todas as criaturas entrarem no campo, os Ao Entrar e feitiços do jogador com Iniciativa resolvem primeiro, na ordem escolhida, e só então resolvem os do outro jogador. Ao Morrer resolve antes da próxima ação. A fila já revelada continua mesmo se alguém chegar a zero; vitória se confere ao fim da fila e zero para ambos empata.
- Todas as criaturas planejadas pelos dois jogadores entram no campo como o primeiro passo da resolução, antes de qualquer Ao Entrar ou feitiço. Em seguida, apenas os Ao Entrar e feitiços formam a fila por iniciativa: todas as ações de quem tem Iniciativa, depois as do outro jogador, mantendo a ordem planejada de cada lado; criaturas sem Ao Entrar não ocupam uma ação. Uma invocação cujo espaço escolhido estiver ocupado quando o efeito resolver falha e vai ao descarte, sem substituir a criatura presente.
- Sangramento e Veneno: cada acúmulo causa 1 de dano no começo do turno e não desaparece automaticamente.
- Queimadura: não acumula; causa metade do Poder da criatura, arredondada para baixo em favor da vítima.

## Suposições provisórias que o motor usa

| Tema | Comportamento atual | Decisão ainda necessária |
|---|---|---|
| Iniciativa inicial | Sorteada no início; alterna a cada turno. | Definir se é sorteio, escolha ou outro critério. |
| Orbes de mana | Início com um cheio; os vazios enchem no início do turno seguinte; um novo cheio entra por turno, até 10. | A regra foi definida; falta conferir no jogo as cartas de ramp e a apresentação visual. |
| Compra | Compra 1 carta por turno a partir do turno 2. | Confirmar quantidade e momento exatos. |
| Momento dos status | Sangramento, Veneno e Queimadura causam dano no começo do turno, antes de comprar e planejar. Todos os danos de status daquele início são aplicados antes de checar mortes. | O início foi definido para Sangramento e Veneno; confirmar Queimadura e a ordem exata entre status. |
| Queimadura | Usa o Poder atual antes dos danos de Sangramento/Veneno; metade arredondada para baixo. A marca permanece. | Confirmar se causa dano em cada início de turno e quando pode ser removida. |
| Vários Ao Morrer | Iniciativa primeiro; depois jogador, local esquerdo/direito e espaço em ordem crescente. | Escolher o critério final de ordem. |
| Alvo removido | O alvo inexistente faz o efeito não acontecer; carta e mana não voltam. | Confirmar o fizzle e o custo pago. |
| Vitória por local | Checa Vida depois de cada local; se alguém chegar a zero no esquerdo, o direito não resolve. | Confirmar se o dano simultâneo do local esquerdo encerra imediatamente. |
| Morte em combate | Todos os confrontos do local aplicam dano simultâneo; Ao Morrer resolve depois das mortes e antes do dano à Vida do local. | Confirmar a posição do Ao Morrer em relação ao dano direto à Vida. |
| Deck vazio | A compra falha; não há penalidade nem derrota. | Definir se haverá fadiga ou outra regra de deck vazio. |
| Cura de jogador | Limitada ao `max_life` atual (30 no início). | Cartas futuras podem alterar o máximo de Vida. |
| Mão | Sem limite. | Definir limite e comportamento quando excedido. |

## Não incluído na primeira versão jogável; destino final ainda aberto

- Outros status e proteções da origem ainda fora do conjunto atual: atordoamento, congelamento, paralisia, imobilização, imunidades, armadura e prevenção de dano.
- Keywords de combate ainda fora do primeiro conjunto: sobrepujança, rapidez, voo, esquiva, longo alcance, toque letal, ataques extras e restrições de ataque/bloqueio. Rompante já está implementado.
- Gatilhos além de Ao Entrar/Ao Morrer: Ao Atacar, Ao Bloquear, Ao Atingir o Jogador, Ao Sofrer Dano, Aliado Morre, habilidades ativadas e efeitos que observam feitiços.
- Resposta a feitiços depois da revelação, anulação, velocidade instantânea/lenta e escolhas no meio da resolução. Nesta versão a janela de planejamento fecha na revelação.
- Retorno à mão, transformação e cópia continuam fora do conjunto. O motor já oferece retorno atrasado da própria criatura para cartas que o definem; o Revivente Eterno sorteia um espaço vazio entre os dois locais e falha se não houver espaço. Banimento e fichas têm suporte básico.
- Busca, mill, efeitos de deck vazio e demais efeitos de descarte.
- Equipamentos, suportes, artefatos e tipos de carta fora de criatura/feitiço.
- Efeitos que referenciam raridade, elemento, tribo, cura de jogador ou Poder máximo; estes podem ganhar usos caso apareçam no próximo conjunto.
- Balanceamento dos custos e Poder dos dois decks; os valores atuais permitem jogar, mas não foram balanceados por uma bateria de partidas humanas.

## Próxima classificação pedida pelo autor

Ao expandir o conjunto, cada mecânica acima deve ser marcada como **manter**, **adaptar** ou **remover**, com texto e momento do efeito especificados. A conversão carta a carta e as keywords tratadas explicitamente nestes dois prebuilt estão em [`adaptacoes_prebuilt.md`](adaptacoes_prebuilt.md).

