# Regras — 0.6 Alpha

## Objetivo

Cada jogador tem um **Líder** com vida entre 20 e 30. Vence quem zerar a vida do Líder inimigo. Se os dois Líderes caírem ao mesmo tempo, é empate.

**Conceder:** a qualquer momento, mesmo fora do seu turno ou com a pilha ocupada, o jogador pode desistir (botão **Conceder**, com confirmação). O oponente vence na hora. A IA nunca concede.

## Formato Comandante

- A seleção de decks começa no Padrão. Selecione **Comandante** para ver os decks pré-prontos e os seus decks desse formato, separados dos decks Padrão.
- Em **Meus Decks → Comandante**, o editor abre direto no catálogo. A primeira criatura Mítica ou Campeã adicionada fica reservada como Comandante; ela não entra na pilha de compra.
- Monte **39 cartas de compra + 1 Comandante**, uma criatura Mítica ou Campeã. O Comandante fica só no Santuário: nenhuma criatura com o mesmo nome pode estar entre as 39 cartas de compra. As outras cartas em geral podem ter até três cópias; até 26 delas podem ser cópias de Campeãs. Se o deck de compra tiver pelo menos um Fragmento de Rai’Emofitir, ele passa a exigir 44 cartas e pode conter até 8 cópias desse Fragmento. Neutras sempre cabem; outras cartas têm que compartilhar pelo menos um domínio com o Comandante.
- Cada Jogador começa com **25 de Vida**, sem Líder, habilidade ou passiva de Líder. Efeitos sobre um Líder atingem o Jogador correspondente; o texto das cartas nesse formato diz “você” ou “o jogador adversário”. O Comandante usa o Santuário e as regras atuais da Encarnação.
- **Grande Comandante** tem **59 cartas de compra + 1 Comandante**, com **5 a 12 Provisões** incluídas nas 59. **XG Comandante** tem **89 cartas de compra + 1 Comandante**, com **10 a 25 Provisões** incluídas nas 89. Nos dois, as demais cartas são limitadas a uma por nome e a primeira Fadiga por deck vazio é letal.
- No **Grande Comandante** e no **XG Comandante**, cada jogador começa com **35 de Vida**. Um jogador também perde ao receber **18 pontos de dano de combate** do Comandante adversário ou de criaturas com o mesmo nome impresso. A contagem não diminui com cura e continua entre conjurações; habilidades e feitiços não contam.
- Online, o formato da sala é o que o anfitrião selecionou ao criá-la. Para entrar, selecione esse mesmo formato e um de seus decks dele.

## Deck

- São **30 cartas no total**: **29 no deck de compra** e a **Encarnação** no Santuário. O Líder fica fora dessa contagem.
- **Fragmento de Rai’Emofitir:** se houver pelo menos uma cópia, o deck de compra deve ter **34 cartas**. Pode incluir até **10 cópias** do Fragmento. A Encarnação continua à parte.
- Nas demais cartas, o máximo é de **2 cópias** por carta, inclusive Míticas. **Campeãs** e cartas **Únicas** só podem ter **1 cópia** de cada. A lista pode ter até **16 Campeãs**, contando a Encarnação.
- Todo deck declara **dois domínios distintos**. Os domínios não neutros do Líder são fixos: Líder dual já define ambos; Líder de um domínio escolhe o segundo; Líder neutro escolhe os dois.
- Cartas **Neutras** entram em qualquer deck. As demais precisam compartilhar pelo menos um domínio declarado. Não há quantidade mínima por domínio, e uma carta dual não libera um terceiro. Exceções explícitas, como a passiva do Vaelor, continuam valendo.
- O deck tem exatamente **1 Encarnação do Líder**, a carta Campeã que é a versão em carta do próprio Líder.

## Encarnação do Líder (Santuário)

- A Encarnação começa no **Santuário**, fora do deck, e pode ser conjurada de lá a qualquer momento da sua fase principal.
- A taxa cresce a cada conjuração: a 2ª custa **+1 de mana**, a 3ª **+3** (1+2), a 4ª **+6** (1+2+3), a 5ª **+10**, e assim por diante.
- Quando a Encarnação morre, ela volta para o Santuário. A morte dela não afeta o Líder.
- **Aposentadoria:** se ela morre ou é **banida** e a próxima conjuração passaria de 10 (o máximo de mana, contando o **custo atual** com reduções, mais a taxa), ela **não** volta ao Santuário: vai para o **fundo do deck** com o custo resetado e vira **carta comum para sempre** (se morrer de novo, vai para o cemitério). Ex.: Ronan (4) conjura por 4→5→7→10 e se aposenta na 4ª morte (a próxima seria 14); Naelthos (5): 5→6→8, e na 3ª morte a próxima seria 11, então se aposenta; Jeff (6): 6→7→9, e na 3ª morte a próxima seria 12, então se aposenta.
- **Voltar para a mão:** a Encarnação **pode** ser devolvida à mão por qualquer efeito de devolver (como qualquer unidade). Na mão ela continua sendo a Encarnação, e o Santuário fica vazio ("NA MÃO"). Jogada da mão, ela custa o **custo normal da carta**, sem a taxa e sem contar como uma nova conjuração. Ela só volta ao Santuário quando **iria para o cemitério ou seria banida**, de onde estiver (campo, mão, descarte).
- **Fortalecimentos permanentes:** bônus permanentes da própria unidade (como Ataque, Vida, Armadura e palavras-chave concedidos por efeitos) acompanham a carta quando ela volta à mão e quando uma Encarnação retorna ao Santuário sem morrer. Bônus temporários, Constantes de aliados e bônus de equipamento não acompanham. Morrer — inclusive ser enviado diretamente ao cemitério — limpa os bônus e a unidade volta ao estado impresso; o equipamento segue as regras próprias dele acima.
- Não confundir com a raridade **Mítica**: esta é uma unidade comum como qualquer outra e não tem relação com o Santuário.

## Início da partida

- Os dois jogadores começam com **4 cartas** na mão.
- **Mulligan:** cada jogador pode manter a mão ou, uma vez e sem penalidade, devolver as 4 cartas, embaralhar o deck e comprar 4. A partida começa quando os dois decidem.
- Quem joga primeiro **não compra** no primeiro turno. Depois do mulligan, quem joga em segundo recebe na mão um **Cristal de Momentum** (feitiço lento de custo 0 que dá 1 orbe de mana temporário neste turno) e compra normalmente no seu primeiro turno.
- O limite da mão é **7 cartas**. Se terminar o turno acima desse limite, o jogador bane cartas até ficar com 7.

## Mana e Bateria

- Cada jogador recebe **2 orbes de Momentum cheios** no início do seu primeiro turno, não durante o mulligan nem no turno anterior do oponente. No início de cada turno próprio depois do primeiro, ganha **1 orbe cheio** até ter **10 orbes permanentes**; os vazios enchem no início do turno próprio.
- Efeitos podem adicionar **orbes de mana vazios** ao total (não dão mana imediatamente) ou encher orbes vazios. **Orbes de mana temporários** já vêm cheios e expiram no fim do turno corrente. Ao pagar com orbes, gastam-se os permanentes antes dos temporários.
- O Reservatório foi removido. Nenhuma carta sai do deck ou da mão para gerar mana.
- A **Bateria** começa em **2** para cada jogador, recarrega no início do seu turno e tem capacidade 3 se Agiota das Nuvens estiver em campo. Ela paga **primeiro** feitiços e habilidades **Rápidos ou Instantâneos**, inclusive Súbito. Não paga ações Lentas, conjuração normal de unidades nem Encarnação. Bloquear não custa mana.

## Turno

1. **Manutenção:** suas unidades desviram e seus orbes e sua Bateria recarregam. A etapa automática seguinte não tem prioridade e não usa Deck de Fontes.
2. **Compra:** você compra 1 carta (quem começa não compra no primeiro turno).
3. **Principal 1:** jogue cartas, ative habilidades e conjure a Encarnação.
4. **Combate:** declare ataques ao Líder, bloqueie e distribua dano.
5. **Principal 2:** você pode voltar a jogar ações Lentas.
6. **Fim:** disparam os efeitos de fim de turno. Depois das respostas, descarte até 7 cartas. Dano marcado fica; bônus temporários expiram.

## Combate

- Criaturas com **Prudência** não podem atacar, mas podem bloquear normalmente.
- Ao atacar, a criatura **vira (fica exaurida)**, exceto se tiver **Prontidão**. A carta exaurida aparece deitada. Ela só desvira no início do próximo turno do dono, então fica exposta durante o turno inteiro do oponente.
- **Modelo do combate:** os atacantes são escolhidos e declarados juntos, e seus danos são resolvidos no mesmo combate. Todo atacante vai contra o **Líder inimigo**; criaturas não são alvos de ataque, só podem ser bloqueadoras.
- **Fluxo:**
  1. **IR PARA O COMBATE** abre a **janela de preparação**: o atacante tem a prioridade primeiro, depois o defensor. Os dois podem usar cartas e habilidades **Rápidas** e **Instantâneas**. Ela fecha quando os dois passam seguidos com a pilha vazia.
  2. **Declarar ataques:** o atacante escolhe as criaturas e confirma em **DECLARAR ATACANTES**; **ESCOLHER TODOS** seleciona todas as aptas, e **ENCERRAR COMBATE** encerra a fase. As criaturas declaradas viram (exceto as que têm Prontidão) e seus gatilhos **Ao Atacar** resolvem. Criaturas que **precisam** atacar entram na declaração automaticamente. Depois da declaração os dois jogadores podem reagir (Rápidas e Instantâneas), o atacante primeiro.
  3. **Declarar bloqueios:** só o **defensor** age. Ele aponta cada criatura sua **desvirada** para o atacante que quer bloquear (seta de mira) e confirma em **CONFIRMAR BLOQUEIOS** (ou **NÃO BLOQUEAR**). Bloquear é **grátis**, não vira a criatura e não custa mana. Vários bloqueadores podem tomar o mesmo atacante, e o **Ao Bloquear** (da bloqueadora) e o **Ao Ser Bloqueada** (do atacante) resolvem na hora. Depois, os dois podem reagir.
  4. **Ordem dos bloqueadores:** se um atacante foi bloqueado por mais de uma criatura, o **atacante** escolhe a ordem em que elas recebem o dano.
  5. **Dano:** o atacante distribui o dano de cada atacante entre os bloqueadores, **na ordem**: só passa para a próxima depois de dar a letal à anterior (com Toque Letal, a letal é 1). A tela já propõe a divisão padrão e o atacante pode ajustá-la. Quando não há nada a decidir, o dano cai na hora. Depois, os dois podem reagir. Há uma última janela de fim de combate.
  6. Após as respostas ao dano, o combate termina e o jogo segue para a segunda fase principal.
- **Quem bloqueia:** qualquer criatura **desvirada** do defensor, inclusive uma recém-jogada (enjoo de invocação não impede bloquear). Criaturas **Congeladas**, **Atordoadas**, **Inertes** ou com **Obsessão** nunca bloqueiam. Uma criatura bloqueia **um** ataque voluntariamente por combate; criaturas com Provocação podem interceptar ataques repetidamente enquanto continuarem aptas.
- **Atacante bloqueado** só causa dano aos seus bloqueadores e **não atinge o jogador**, a menos que tenha **Sobrepujança** (o dano que sobra depois da letal da última bloqueadora vai para o jogador). **Atacante sem bloqueio** acerta o Líder inimigo, que não revida.
- **Revide:** a bloqueadora bate de volta no atacante que ela bloqueia.
- **Voo e Furtividade no atacante:** a bloqueadora precisa alcançar o atacante. Atacante com Voo só é bloqueado por criatura com Voo ou Longo Alcance; com Furtividade, só por criatura com Furtividade ou Vigilância.
- **Intimidação no atacante:** se for bloqueado, o ATK de agora (com buffs e debuffs) das criaturas que o bloqueiam precisa somar **4 ou mais**: uma só com ATK 4 ou mais basta, ou um grupo (2 + 2, 3 + 1...). Os bloqueios são atribuídos um de cada vez, então um bloqueio parcial é aceito enquanto o defensor monta a defesa, mas **CONFIRMAR BLOQUEIOS** é recusado enquanto algum atacante com Intimidação tiver um bloqueio abaixo de 4 (a carta mostra "INTIM x/4"). Basta somar mais bloqueadoras ou desfazer esse bloqueio. A interceptação de uma **Provocação** ignora a Intimidação.
- **Provocação (no defensor):** enquanto estiver desvirada e apta a bloquear, a criatura com Provocação mais antiga intercepta automaticamente os atacantes do oponente, mesmo com Voo ou Furtividade. Ela pode interceptar qualquer número de atacantes; se deixar de poder interceptar antes do dano, a próxima Provocação apta assume. O bloqueio segue a regra normal de dano: o excesso de Sobrepujança ainda pode atingir o Líder. Congelamento, Atordoamento, exaustão, Inerte e Obsessão impedem a interceptação.
- **Ataque 0 também ataca e bloqueia:** a animação acontece normalmente e ela não causa dano, mas quem a bloqueia ainda revida.
- **Ordem do dano (Rapidez):** toda criatura tem uma velocidade de 4 níveis. A mais lenta (a da vasta maioria) não mostra nada na carta; as mais ágeis têm a palavra-chave **Rapidez 1**, **Rapidez 2** ou **Rapidez 3** (tag na carta). Sem a palavra-chave, a criatura tem Rapidez 0 (o motor usa exatamente a mesma escala da carta, de 0 a 3). Os golpes saem por degraus, da maior Rapidez para a menor: quem bate primeiro e mata não leva o revide. Rapidez igual bate ao mesmo tempo. Uma criatura **congelada** mantém o ATK, mas tem Rapidez 0 e não pode ser declarada atacante nem bloqueadora até descongelar.
- **Ataque Duplo:** depois que todos os degraus de dano terminam, as lutas com uma criatura de Ataque Duplo acontecem de novo, outra vez do degrau 3 ao 0: ela golpeia de novo e quem ela enfrenta revida de novo. Se algum bloqueador morreu na primeira troca, o segundo golpe é redistribuído entre os que sobraram.
- **Crítico (X):** palavra-chave de 1 a 4. Cada dano de combate que a criatura causa (ataque, revide ou golpe no jogador) tem X × 25% de chance de ser **crítico**: **+2 de dano**, somado antes de Armadura e Escudo. No Crítico 4 o crítico é certo. Efeitos podem dar níveis temporários (até o fim do turno), sempre com o máximo de 4.
- As mortes e o fim de jogo são verificados depois de cada degrau de dano, então o jogo pode acabar no meio do combate.
- **Vida temporária** (de bônus temporários) absorve o dano primeiro. Quando o bônus acaba, o dano marcado cai na mesma quantidade, então a criatura nunca morre só porque o bônus acabou.

## Regras gerais

- Cada lado pode ter no máximo **8 unidades** em campo.
- Enjoo de invocação impede atacar e pagar o custo de exaurir a própria unidade. **Rompante** ignora essa restrição; bloquear nunca exige que a unidade tenha começado o turno em campo.
- A cura do Líder nunca passa da vida inicial dele.
- **Banimento:** carta banida sai do jogo: não vai ao cemitério, então não alimenta Encarnação, Vagante etc. e não conta como morrer. A compra não tem teto durante o turno (a mão pode passar de 7, inclusive no turno do oponente); só no fim do seu turno você descarta as piores até voltar a 7, e elas vão ao **cemitério** (não são banidas). Efeitos de banimento (ex.: em área) serão públicos. **Banir uma unidade em campo** é mais forte que destruir (equivale a exilar): ignora Indestrutível, a unidade não morre (sem Ao Morrer nem Aliado Morre) e não vai ao cemitério; o equipamento dela vai ao cemitério.
- **Fadiga:** comprar uma carta com o deck vazio causa dano ao seu Líder. O dano é de 2 na primeira vez e **dobra** a cada nova compra (2, 4, 8, 16…): com 20 a 25 de vida, mata em até 4 compras. Com o deck vazio, o contador do deck mostra o próximo dano (ex.: -8).

## Efeitos de status

- **Veneno e Sangramento (UCLA 2):** acumulam. No fim do turno do controlador, cada marcador elegível causa 2 de dano e é removido. Os marcadores recebidos durante o próprio turno do alvo aguardam o fim do próximo turno dele. Veneno retido por carta ainda causa dano, mas não é removido.
- **Congelamento (UCLA 2):** acumula. Enquanto tiver um marcador, a unidade não ataca nem bloqueia, e sua Rapidez fica em zero. Desvira normalmente. Perde um marcador no fim do próprio turno.
- **Queimadura (UCLA 3):** sem acúmulo e só em unidades. No começo de cada turno, após Regeneração, as unidades queimadas dos dois lados sofrem metade da Vida restante, arredondada para baixo. A marca fica mesmo quando o dano chega a zero; purificação ou sair do campo a remove. Ignora Armadura e Escudos, mas não Indestrutível.
- **Imunidades a status:** o elemento não concede imunidade. Só uma criatura que declare Imunidade a Congelamento, Veneno ou Queimadura tem essa proteção; efeitos que ignoram imunidade ainda a afetam.
- **Repulsão N:** o inimigo paga N de mana extra para escolher esta unidade como alvo de feitiço ou habilidade. A Bateria segue a velocidade da ação. Área, efeitos aleatórios e escolhas que não sejam declarar alvos não pagam. O UCLA 1 não tem Tributo nem Deck de Fontes.
- **Bônus permanentes de Ataque e Vida:** acompanham a mesma unidade se ela voltar do campo para a mão.
- **Maestria:** quando um feitiço seu resolve, suas criaturas com Maestria ganham +1 de Poder e +1 de Vida até o fim do turno. Se o feitiço for anulado ou perder todos os alvos, não conta.
- **Exílio e Banimento:** cartas exiladas e jogáveis aparecem junto à mão, mas não contam como cartas na mão. Banimento não permite jogar cartas.
- **Preparar N:** na sua Fase Principal, com a pilha vazia, pague N de Momentum e exile a carta da mão com a face para cima. Preparar não vai à pilha. Na Fase Principal de um turno seu posterior, com a pilha vazia, você pode jogá-la do Exílio sem pagar o custo de Momentum.

## Velocidade, pilha e janelas

- **Lenta:** só com a pilha vazia, na sua Principal 1 ou 2 e com prioridade.
- **Rápida:** pode abrir uma pilha vazia nas janelas de resposta, mas não entrar acima de outro item. **Instantânea:** também pode responder a itens na pilha. Na Manutenção e na Compra, a prioridade com a pilha vazia é só do jogador ativo, e só Instantâneas estão disponíveis.
- Feitiços, unidades, Encarnação, equipamentos e habilidades vão à pilha. Habilidades ativadas sem alvo que só geram mana imediata são exceção; **Transformar** também continua sendo ação direta.
- Quem conjura ou ativa mantém prioridade. Um passe entrega prioridade ao outro jogador; dois passes seguidos resolvem só o item mais novo. A prioridade reabre para o jogador ativo antes do próximo item.
- Criaturas entram direto, inclusive por Súbito ou pelo Santuário, sem passar pela Pilha. O Ao Entrar normalmente vai à Pilha e pode receber respostas mesmo com a criatura já em campo; não some só porque ela saiu de campo. O Veto do Limiar armado antes da entrada pode impedir a invocação elegível: a carta vai direto ao cemitério e não dispara Ao Entrar.
- Gatilhos que acontecem ao mesmo tempo entram primeiro para o jogador ativo, depois para o oponente; os mais novos ficam no topo. Escolhas de alvos e efeitos suspendem a resolução até serem feitas.
- **Paradas:** escolha em quais etapas seu lado deve receber uma janela, separadamente no seu turno e no turno inimigo. **Auto-passe** pula janelas em que você não pode agir. Declarar, bloquear, ordenar e distribuir dano são escolhas, não passes de prioridade.

## Olhar o topo do deck

- Alguns efeitos (ex.: Serpente Marinha) olham as N cartas do topo do deck. Só o dono vê essas cartas; ele coloca 1 na mão, e só essa é revelada ao oponente. As outras vão para o fundo do deck. O Oráculo das Marés faz o mesmo, mas revela a carta pega ao oponente e embaralha o deck em vez de mandar as outras para o fundo.

## Tipos de carta

- **Unidade (Incomum, Épica, Mítica ou Campeã):** são unidades, com Ataque e Vida.
- **Feitiço:** produz o efeito e vai para o cemitério.
- **Artefato:** tipo de carta próprio (categoria ainda em expansão). Fica em jogo até algo o remover.
  - **Equipamento:** é um artefato ("Artefato · Equipamento"). Anexa-se a uma unidade aliada, fica visível sob ela e dá o bônus. Quando a unidade morre, o equipamento vai junto para o cemitério; se ela volta à mão sem morrer, o equipamento também volta à mão, separado, e deixa de dar o bônus. Cada unidade tem no máximo um; equipar outro devolve o antigo à mão.
  - **Local:** artefato solto no campo ("Artefato · Local"). Ocupa um espaço e nunca luta. Alguns não vão no deck: só entram em jogo por um efeito (o Baluarte Santo, erguido pela habilidade do Líder Mefi'Urdim). Quando outra unidade aliada fosse morrer por qualquer efeito, inclusive dano de combate, o Baluarte é destruído e aquele efeito é anulado; banimento ignora essa proteção. Ao morrer, cura 3 do Líder do dono.
  - **Ocupante:** termo geral para qualquer carta que fica em jogo ocupando um espaço do campo: unidades (inclusive a Encarnação do Líder e as fichas) e artefatos soltos (Local e artefato puro). Feitiço nunca é ocupante, e o equipamento também não, pois fica sob a unidade sem ocupar espaço próprio. Não confundir com "permanente", que só descreve bônus (ex.: "+1 de Ataque permanente").
  - **Artefato puro:** sem subtipo ("subtypes": []), só "Artefato". Também fica solto no campo, ocupando um espaço, e nunca luta, mas não é um lugar como o Local (Ampola e Garrafão Curativos).
  - **Durabilidade (`durability`):** todo artefato que não é Local tem Durabilidade, um contador de pontos que aparece no artefato em campo (inclusive o equipamento sob a unidade) como um escudo rachado com o número dentro, no canto inferior direito da carta (onde a unidade tem a Vida); o número fica vermelho no último ponto. Cada artefato define o que gasta a sua Durabilidade, e isso vem escrito no texto da carta: em geral cada Ao Ativar gasta 1, e um artefato autônomo gasta 1 a cada disparo do efeito (ou a cada N disparos, quando é um motor repetível como a Moenda). Com 0 restantes o artefato se quebra: o efeito já na pilha ainda resolve, e ele vai ao cemitério (o equipamento quebrado deixa de dar o bônus e a unidade continua em campo). Um equipamento também pode gastar Durabilidade por ataque da unidade equipada (o Machado Duas-Alvoradas, Mítico, 2 de Durabilidade e no máximo 1 cópia por baralho: depois de cada ataque, com os golpes já dados, perde 1; então o último ataque ainda conta o bônus). Equipamento que só dá atributos tem 1 de Durabilidade "decorativa" (mostrada em branco, nunca gasta pelo uso), mas qualquer efeito "perde Durabilidade" o quebra. Ao sair do campo o artefato volta inteiro. Um efeito pode tirar Durabilidade de um artefato solto ou, mirando uma unidade, do equipamento dela (`lose_durability`).

## Tribos

- Uma unidade pode ter uma ou mais **tribos** (ex.: Ronan é Dragonoide, Humano e Dragão), no campo `"tribe"` do JSON. Os nomes ficam em `tribe` no `cards.json`. Algumas cartas não têm tribo.
- A tribo aparece numa faixa logo acima do nome, e também no texto completo.
- Efeitos de busca no deck podem filtrar por tribo (`"tribe": "merfolk"`). É a base para sinergias de tribo.

## Keywords

| Keyword           | Efeito                                                                                                                                                                                                                                                                                        |
| ----------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Ao Entrar         | O efeito acontece quando a unidade entra em campo. Se ele pede alvo, o dono escolhe **depois** que a unidade já está no campo (pode ser ela mesma, se o alvo permitir) ou **recusa** e o efeito não acontece. Diferente de custo adicional (Necrófago), que é pago antes de a unidade entrar. |
| Ao Morrer         | O efeito acontece quando a unidade morre.                                                                                                                                                                                                                                                     |
| Sobrepujança | O excesso depois de atribuir dano letal a todos os bloqueadores pode atingir o Líder. |
| Roubo de Vida     | O dano causado pela unidade cura o seu Líder.                                                                                                                                                                                                                                                 |
| Rompante | A criatura pode atacar e ativar habilidades que exigem virá-la já no turno em que entra em campo. |
| Voo | Só pode ser bloqueada por Voo ou Longo Alcance. |
| Longo Alcance | Pode bloquear unidades com Voo. |
| Furtividade | Só pode ser bloqueada por Furtividade ou Vigilância. |
| Vigilância | Pode bloquear unidades com Furtividade. |
| Prontidão | Atacar não exaure esta criatura. |
| Intimidação | Bloqueadores precisam somar 4 de Ataque; Provocação ignora essa exigência. |
| Obsessão | Nunca bloqueia. |
| Prudência | Não pode atacar. |
| Provocação | Enquanto desvirada e apta, intercepta ataques. A mais antiga tem preferência. |
| Salvaguarda  | Não pode ser alvo de feitiços, habilidades ou efeitos **do oponente**. Efeitos sem alvo (área, aleatórios) ainda a afetam, e a unidade ainda pode atacar, bloquear e receber dano de combate normalmente. Os efeitos do próprio dono a miram normalmente.                                                                                    |
| Proteção contra <domínio> | Existe uma por domínio (Proteção contra Trevas, Fúria...). O dano de combate de unidades daquele domínio do oponente é 0, e feitiços, habilidades e efeitos dele do oponente que **escolhem** a unidade como alvo são ignorados, sem gastar nada (Escudo e Escudo Mágico continuam). Efeitos sem alvo ou em área ainda a afetam, e cartas do próprio dono ou de outros domínios também. |
| Pacifista | O dano de combate desta unidade é sempre zero. |
| Inerte | Não ataca, não bloqueia e não pode ser exaurida por efeitos. |
| Regeneração       | No início de cada turno (de qualquer jogador), todo o dano desta unidade é curado.                                                                                                                                                                                                               |
| Reflexão          | Sempre que sofrer dano de uma unidade (combate ou efeito), devolve a ela metade desse dano, arredondada pra cima. Não reflete dano de Fadiga nem de feitiço sem unidade de origem, e não reflete o próprio reflexo. |
| Escudo            | Anula a próxima instância de dano.                                                                                                                                                                                                                                                            |
| Congelamento | O marcador impede atacar e bloquear e suprime Rapidez. Perde um marcador no fim do turno do dono. |
| Atordoamento | Tem a mesma regra de Congelamento e não exaure a unidade. Os marcadores acumulam. |
| Exaurir / Espaços congelados | **Exaurir** deixa a unidade exausta (não pode ser declarada atacante nem bloqueadora enquanto estiver exausta) até o início do turno do dono. Inerte ignora a tentativa de exaurir. O Rei Gelado ainda congela espaços do campo (5 ao entrar e 1 no início de cada turno seu), sorteando só entre os que ainda não estão congelados: unidade num espaço sorteado é congelada e exaurida; espaço vazio não aceita ocupantes até o fim do próximo turno do dono do campo. Sorteios de status nunca caem em quem já tem aquele status. |
| Indestrutível     | Não sofre dano (sempre 0) e não é destruída por efeitos de "destruir". Sacrifício e remoção do jogo (banimento) ainda a afetam.                                                                                                                                                               |
| Toque Letal       | Quando esta unidade causar dano de combate a uma unidade, destrua aquela unidade imediatamente. Escudo, Indestrutível e outras proteções absolutas que impeçam o dano ou a destruição sobrevivem.                                                                                                                                 |
| Esquiva           | A primeira vez em cada turno que receberia dano de combate de uma unidade com **Rapidez** menor que a dela, o dano é evitado. (Algumas cartas trocam a condição, ex.: "sem Rapidez" ou "Rapidez N ou menor".)                                                                                                    |
| Crítico (X)       | Cada dano de combate causado tem X × 25% de chance de ganhar +2 de dano (certo no nível 4). Ver "Crítico" no combate. |
| Ataque Duplo      | Pode atacar duas vezes por turno; fica exausta depois do primeiro ataque, mas ainda pode fazer o segundo. |
| Escudo Mágico | Uma Salvaguarda temporária: a unidade ainda pode ser escolhida como alvo, mas o primeiro efeito **do oponente** que a **escolhe** como alvo (de qualquer origem: feitiço, unidade, artefato ou Habilidade de Líder) não faz nada a ela e só quebra o escudo; o resto dessa carta também a ignora. Efeitos sem alvo (área, aleatórios, ricochetes) passam inteiros através dele sem quebrá-lo, assim como o dano de combate, o dano periódico e os efeitos do próprio dono. |
| Escudo Supremo    | Uma carga única que absorve **tudo**: qualquer dano (inclusive o periódico) e qualquer efeito de qualquer origem (feitiço, unidade, artefato, Habilidade de Líder, do inimigo ou do próprio dono), incluindo destruir, banir e sacrificar. A carga é gasta e some. Pode estar num artefato (Baluarte Santo). Não existe em todo lugar: só as cartas que o concedem (nada de efeitos em massa), e várias concessões duram só "neste turno" ou "até o início do próximo turno". Silenciar remove. |
| Súbito (N) | Pode invocar por N em janela de velocidade Rápida, usando a Bateria primeiro. A criatura entra direto, sem passar pela Pilha. |

## Cemitério e Obscura

- **Moer N:** as N cartas do topo do seu deck vão para o seu cemitério (termo da comunidade de MTG, nome confirmado).
- **Reviver:** devolve ao campo uma unidade do cemitério do dono (ex.: O Espiritomante, custo máximo 4). A carta sai do cemitério.
- **Reviver a si mesma (Ao Morrer):** a unidade volta como uma **nova instância**, por isso não participa do combate em que morreu. Enquanto está em campo, sua entrada deixa o cemitério. O Revivente Eterno volta sempre igual, no fim do turno subsequente ao turno em que morreu. A Fênix da Chama Profana volta imediatamente com -2/-2 do que tinha ao morrer e não volta se Ataque ou Vida chegar a 0. Uma unidade não volta se o campo estiver cheio quando o retorno for resolvido.
- **Sacrifício:** a unidade sacrificada morre na hora (efeitos Ao Morrer e Aliado Morre resolvem). Como _efeito_ (Colheita de Almas) ou como **custo adicional** (Necrófago Espectral: custa 0, mas exige sacrificar uma unidade que você controla; com o campo cheio, o sacrifício libera a vaga).
- **Redução de custo por cemitério:** a Vagante Sombria escuta o jogo de qualquer zona (deck, mão, cemitério, campo): sempre que uma carta _sua_ vai para o seu cemitério, o custo dela cai em 1, de forma permanente (nunca menos que 0). Só conta o que acontece depois que ela existe no jogo: cartas que já estavam no cemitério não reduzem. Fichas e cartas banidas não vão ao cemitério, então não contam.

## Elétrica: Mana guardada

- **Redução de custo da Voltexz:** é um **Condicional** (`listen: turn_started`), não uma redução estática. Ela custa 18. No início de cada turno seu em que sobraram 2 ou mais de mana dos orbes permanentes do turno anterior (já descontado o que você gastou no turno do oponente), o custo da Voltexz cai 1 por orbe que sobrou, no máximo 4 por turno, onde quer que ela esteja (Santuário, mão ou campo). Não há piso: ela pode chegar a 0. É acumulativo e permanente, não há como "desfazer" um turno (4 sobrando em 3 turnos a levam de 18 para 6). Ela **ignora a Bateria**: o que sobrou conta mesmo indo para a Bateria, e o que já estava na Bateria no início do turno não conta de novo. A Encarnação guarda o total no jogador (`incarnation.cost_mod`), então ele vale para qualquer cópia dela. O Fulgurvoltz continua com redução estática: custa 3 a menos por turno seu que começou com 2 ou mais de mana sobrando, nunca menos que 6.
- **Gigante Elétrico:** custa 5 a menos quando sobraram pelo menos 2 de mana dos orbes permanentes do turno anterior, lido antes do desvirar. A Bateria é ignorada: o que já estava nela não conta.
- **Fulgurvoltz (7/7, Rapidez 1, Sobrepujança):** não bane nada ao entrar. Seu Ao Ativar (5, **Rápido**) **exaure a unidade** (não pode estar exausta; quem atacou no turno não ativa, e quem ativou não ataca; exausta, ela não pode bloquear) e bane as unidades inimigas que cumprirem **pelo menos uma** de duas condições, conferidas na resolução: estar **exaurida**, ou ter **Ataque + Vida menor** que o do Fulgurvoltz naquele momento. Cada cópia só pode usar este Ao Ativar uma vez enquanto permanecer na mesma zona; ao mudar de zona, seu uso é restaurado. Uma unidade forte e pronta para agir escapa. Vai para a pilha, então o oponente pode responder e anulá-lo (ex.: Negação de Neraqa, que precisa pagar o +2, já que o custo passa de 4). Por ser Rápido, a Bateria ajuda a pagá-lo.
- **Orbe extra do Espírito Carregado:** o Espírito Carregado ganha 1 orbe de mana vazio ao entrar se não tiver mais orbes que o oponente.
- **Sobrecarga (Líder Voltexz):** passiva. No início do seu turno, se sobraram 3 ou mais de mana até o seu desvirar, ganhe 1 de mana neste turno. "Sobrou" = qualquer orbe que você não gastou, lido antes de encher os orbes de mana (o que ficou cheio durante o turno do oponente conta).
- **Voltexz em campo:** no início do seu turno, se sobraram 2 ou mais de mana até o seu desvirar, ela ganha +2/+1 e Escudo Mágico até o fim do turno.
- **Efeitos no deck (`deck_effects`):** efeitos que a carta tem enquanto está no deck, não em campo. `summon_self` tira aquela cópia do deck e a coloca em campo (sem embaralhar e sem comprar; com o campo cheio, ela fica no deck). O `cost` opcional é pago na entrada como uma habilidade (por ser um gatilho sem velocidade, a Bateria não paga); sem como pagar, a cópia fica no deck. Rusco: no fim do seu turno, se você jogou da mão uma carta com custo, ATK ou VIDA impressos exatamente 2 (`if: played_two`), e você paga 2 de mana, ele sai do deck e entra em campo.
- Efeitos podem ter condição `if` (ex.: só se sobrou mana, só se a Bateria está cheia) e bônus proporcional à mana restante (Voltexz: +1/+1 por orbe cheio nas suas _outras_ unidades, de +1/+1 a +5/+5: mesmo sem mana sobrando dá +1/+1; depois do bônus, a Voltexz gasta toda a mana, sem contar a Bateria).

## Glacial: Bola de Neve

- **Nível da Bola de Neve:** cada jogador tem um nível, que começa em 2. A Bola de Neve (feitiço Lento, Mítica, custo 3) acerta uma unidade inimiga com o nível atual de dano e **quica** para a primeira unidade seguinte numa direção sorteada (se só houver um lado com unidades, segue por ele), causando 1 de dano a mais. Depois de cada quique, há 50% de chance de continuar na mesma direção; se falhar, para. No fim, o dano do último golpe vira o nível de **toda** Bola de Neve futura desse jogador, de qualquer fonte (a carta, Bruno ao entrar, Nythera, Wanessa Tempesfrost...). O texto da carta mostra o nível atual do dono no lugar de `{nivel}` (na mão, no Santuário, na escolha de cartas e na visão ampliada); fora de uma partida mostra 1.
- **Líder como alvo:** acertar um Líder é um golpe só e **não** aumenta o nível.
- **Recuperar do cemitério:** Ysvane (Ao Entrar) devolve uma Bola de Neve (ou Grande Bola de Neve) do cemitério para a mão (`grave_retrieve`). Essa cópia fica marcada e, quando o lançamento termina (resolvida, anulada ou sem alvo), é **banida** em vez de ir ao cemitério: cada cópia rende no máximo dois lançamentos.
- **Grande Bola de Neve:** é uma carta própria (arte, custo 3, texto), não draftável (`transform_only`). Quando o nível do jogador chega a 7, toda Bola de Neve dele (mão, baralho, cemitério e a que estiver na pilha) vira Grande Bola de Neve, e uma Bola que chegar a essas zonas depois disso já vem Grande. A Grande sempre quica por todas as unidades restantes na direção sorteada, causando 1 de dano a mais a cada quique; cada golpe também tem Sobrepujança (o excesso vai ao Líder dono da unidade; efeito `overflow_to_leader`). Uma Bola lançada por unidade (Nythera, Tempesfrost) não é uma carta que possa evoluir, mas com o nível em 7 ou mais o motor lança a Grande Bola de Neve no lugar da comum.
- **Princesa Wanessa** se transforma em Wanessa Tempesfrost automaticamente quando o seu controlador lança uma Grande Bola de Neve (evento `snowball_cast`, antes dos golpes) ou quando o nível da Bola de Neve cruza para Grande (evento `snowball_grande`, por exemplo com Ladeira Abaixo e Sem Freio). A Tempesfrost lança a Bola de Neve no alvo do ataque: no Líder é um golpe simples (sem quicar, sem subir o nível); se outro efeito a lançar em uma unidade inimiga, a Bola quica normalmente. A Bola da Tempesfrost vai para a **pilha** como a carta Bola de Neve (ou Grande Bola de Neve), com o fantasma voando da Tempesfrost: dá para reagir e anulá-la. Ela é uma carta virtual (não passa pela mão nem pelo cemitério) e não conta como feitiço lançado (`spell_cast`), então escutas de feitiço não disparam. O dano de combate da Tempesfrost só acontece depois que a pilha esvazia; se a Bola for anulada, sobra apenas o dano de combate.
- **Amuleto do Primeiro Floco:** o primeiro feitiço de Gelo lançado por turno custa (2) a menos, mas nunca menos de (1). Vários Amuletos em campo acumulam o desconto (o piso de 1 continua valendo; só o primeiro feitiço de Gelo do turno).
- **Câmara de Êxtase:** se o seu Líder fosse morrer por uma instância de dano, o dano é anulado, a Câmara é destruída e, até o fim do seu próximo turno, os próximos 4 danos ao seu Líder (inclusive no mesmo turno) são reduzidos a 0.
- **Descarte da mão (Folheio Pé-na-Neve):** você escolhe a carta na mesma tela do descarte do overdraw. Todo descarte, inclusive o de overdraw no fim do turno (mão acima de 7), vai ao **cemitério**; nada é banido.

## Habilidade de Líder: limite de uso

- Algumas habilidades têm `once_per_turn`: 1 uso por turno, em qualquer turno (o seu ou o do adversário), reiniciando a cada turno.
- Outras têm `once_per_cycle` (Pavio Curto, do Ronan): **1 uso entre o início de um turno seu e o início do seu próximo turno**. Só o início do _seu_ turno recarrega. Se usou no seu turno, não usa no do adversário; se não usou, pode usar no do adversário (e no seu turno seguinte recarrega de qualquer forma). O jogador vê isso como "1× até seu próximo turno".
- Outras têm `blocked_after_debt` (Redistribuir o Fôlego, do Eryon): não podem ser usadas no turno em que o dono paga uma dívida de mana (`next_momentum` negativo). Assim o empréstimo não se renova para sempre: usa-se em um turno, paga-se no seguinte (sem poder emprestar de novo) e só então volta a funcionar.

## Passivas de Líder

- Algumas habilidades de Líder são **passivas**: não custam mana, não são clicáveis e disparam sozinhas num gatilho. Nem todo Líder é passivo: o Jeff (_Ceifa_) tem uma habilidade ativa, Lenta, de 1 orbe de mana, uma vez por turno: você sacrifica uma unidade aliada à sua escolha, compra 1 carta e o Líder recupera 1 de Vida.

## Identidade visual dos domínios

- **Trevas:** gradiente de pretos e cinzas-escuros (mais para o preto), com uma caveira em cinza escuro no lugar da arte ainda não feita.

## Controles

- **Clique esquerdo:** jogar uma carta, escolher alvos e responder às escolhas (ex.: entrar exaurida).
- **Selecione as unidades e confirme a declaração.** Na defesa, atribua bloqueadoras desviradas às atacantes e confirme os bloqueios.
- **Clique direito numa carta:** abre o texto completo em tela cheia.
- **Clique direito ou Esc durante a escolha de alvo:** cancela.

## Gatilhos

Gatilhos dizem _quando_ um efeito acontece. Eles abrem o texto da carta no lugar de frases por extenso, e ficam em `triggers` no `cards.json`.

**Gatilhos vão à pilha** quando disparam durante uma janela normal. Efeitos internos em zonas ocultas não revelam cartas ao adversário.

| Gatilho                     | Quando                                                   |
| --------------------------- | -------------------------------------------------------- |
| Ao Jogar                    | A carta é jogada da mão (feitiços e equipamentos).       |
| Ao Entrar                   | A unidade entra em campo.                                |
| Ao Morrer                   | A unidade morre.                                         |
| Ao Atacar | A unidade é declarada atacante. |
| Ao Ser Bloqueada | Uma unidade inimiga bloqueia esta atacante. |
| Ao Bloquear | Esta unidade bloqueia uma atacante. |
| Ao Sofrer Dano              | A unidade sofre dano, mesmo letal (Escudo anulando o dano não conta). |
| Ao Sobreviver a Dano        | A unidade sofre dano e continua em campo.                |
| Ao Atingir o Líder          | A unidade causa dano a um Líder.                         |
| No Início da Sua Manutenção      | Começa o turno do dono da unidade.                       |
| No Fim do Seu Turno         | Termina o turno do dono da unidade.                      |
| No Início de Qualquer Turno | Começa qualquer turno (do dono ou do oponente).          |
| No Fim de Qualquer Turno    | Termina qualquer turno (do dono ou do oponente).         |

### Habilidades ativáveis

Não são gatilhos automáticos: o dono decide quando usar. O custo em mana aparece entre parênteses logo após o nome, e a Bateria ajuda a pagar se ele for Rápido ou Instantâneo.

- **Ao Ativar (n) [selo de velocidade] (limites):** a habilidade **vai para a pilha** como um feitiço da velocidade indicada (Lento, Rápido ou Instantâneo). Pode ser respondida e anulada. Exemplo: Yuki, _Ao Ativar (2) [RÁPIDO] (1x por turno): ganhe +2 de Ataque neste turno._
- **Transformar (n):** é um tipo específico de ativável. Só pode ser usado na sua Fase Principal com a pilha vazia. A unidade vira a carta indicada no mesmo lugar (mantém dano e equipamento) e o Ao Entrar da nova forma dispara. Transformar não inicia nem remove o enjoo de invocação: a nova forma só pode atacar ou pagar um custo de exaurir se já estava sem enjoo ou tiver **Rompante**. Wanessa Tempesfrost tem Rompante. **Não usa a pilha**, então não pode ser anulado. Exemplo: Alexa Neruvya, _Transformar (8): Alexa Neruvya Primordial._
  | Aliado Morre | Outra unidade que você controla **morre**, mesmo que volte na hora (Revivente, Fênix) ou seja a Encarnação voltando ao Santuário. A que morreu não ativa o próprio efeito (para isso existe Ao Morrer). Sacrifício conta. Um efeito pode ser "exceto dano de combate" (`not_in_combat`) ou "exceto fichas" (`not_token`): não dispara se a morte vem do dano de combate / se quem morreu era uma ficha (ex.: Cientista da Morte). |
  | (qualquer gatilho) | Um efeito pode ter "uma vez por turno" (`once_per_turn`): o limite é por unidade e reinicia a cada turno, de qualquer jogador (ex.: Diabrete Sombrio). |
  | Constante | Sempre, enquanto a unidade está em campo (só em campo; reduções de custo não são Constante). Também são Constante: o bônus de tribo de outra unidade aliada (`tribe_aura`) e a Armadura por feitiços no cemitério (`graveyard_armor`). Não dispara: é recalculado a cada mudança de estado (ex.: Jeff The Death recebe +1/+1 por unidade no cemitério do dono; o dano sofrido continua valendo se o bônus encolher). |

Alvos de gatilhos que não pedem escolha do jogador: `self`, `opposed_unit` (a unidade do outro lado do bloqueio, ou a fonte do dano), `attack_target` (em Ao Atacar: o Líder inimigo), `all_ally_units`, `other_ally_units` (todas as suas outras unidades, sem a fonte), `all_units` (ambos os lados; o efeito de dano aceita `ally_reduce` para reduzir o dano em aliados de um elemento), `random_ally_unit`, `random_other_ally_unit`, `random_enemy_unit`, `random_enemy_and_adjacent` (uma unidade inimiga aleatória e as adjacentes), `all_enemy_units`, `enemy_leader`, `own_leader` e `both_leaders` (em efeitos de compra, cada líder alvo compra). Só Ao Jogar e Ao Entrar podem usar alvo escolhido pelo jogador.

**"Qualquer alvo"** (texto padrão das cartas, alvo `any`) = qualquer unidade em campo, de qualquer lado, ou o Líder inimigo. Não inclui o seu próprio Líder.
