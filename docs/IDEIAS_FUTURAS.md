# Banco de ideias do UCLA 1

Este banco aceita ideias soltas, rascunhos e fichas de design prontas para revisão e playtest. Não é preciso definir nome, custo, domínio ou texto final para anotar uma ideia. O Notion guarda as referências externas; aqui ficam os conceitos, textos e regras do UCLA. Anotar não gasta a cota de até 3 cartas novas por dia e não autoriza implementação.

## Prioridade do Set 3: criaturas de Devoção

- Criar 11 criaturas novas de Devoção. Nenhuma pode ter Montanha, Trevas, Fluxo ou Fúria. No máximo 5 das 11 podem ter Natureza e/ou Tormenta; se uma tiver os dois, conta como uma dessas 5. Pelo menos 6 devem ser só Devoção.
- Ponto de partida: 4 criaturas de Devoção no Set 3, todas monodomínio. O lote levará a 15, sem contar fichas, formas alternativas ou Líderes.
- Proposta de distribuição, ainda flexível: 8 de Devoção pura, 2 de Devoção/Natureza e 1 de Devoção/Tormenta.
- Começar com criaturas de Devoção pura que preencham papéis diferentes: iniciativa barata, proteção de aliados e recompensa por proteger ou curar outras criaturas. Evitar repetir o Guardião do Piso Encerado e a Serene.
- Trabalhar em lotes e respeitar a cota diária vigente. Esta seção registra a prioridade, não cartas implementadas.

### Meta de raridades do Set 3

- Priorizar a distribuição de raridades acima da curva de custo. Buscar o mesmo número de Míticas por domínio e, separadamente, o mesmo número de Campeões por domínio. Se a igualdade for impraticável, tolerar diferença de uma carta por raridade entre domínios. Nenhum domínio pode ficar sem ao menos 1 Mítica e 1 Campeão. Multidomínio conta uma vez em cada domínio.
- Base atual em Míticas/Campeões: Devoção 1/1; Fluxo 6/2; Fúria 8/1; Montanha 4/1; Natureza 4/2; Neutra 3/2; Tormenta 2/3; Trevas 6/4. Sem fichas, formas alternativas e Líderes.
- Referência se só adicionarmos cartas, sem reclassificar as prontas: a faixa mínima que preserva os máximos atuais é 7–8 Míticas e 3–4 Campeões por domínio. Para Devoção, isso significa ao menos 6 Míticas e 2 Campeões dentre as 11 novas; as 3 vagas restantes são flexíveis. É uma referência de planejamento, não aprovação para mudar raridades existentes.

## Identidade de Natureza: Crescimento e Veneno

Natureza tem **dois eixos de design**, não uma coleção de arquétipos independentes:

1. **Crescimento — construa uma mesa que toma conta do jogo.** Fichas, enxames, Feras, Plantas e sinergias de tribo são maneiras de desenvolver a mesa, não eixos separados. Isso pode resultar em muitas criaturas pequenas ou numa ameaça enorme. Trovoraz exemplifica a recompensa por já ter construído presença, em vez de pular a construção.
2. **Veneno — controle a mesa por desgaste.** Aplique marcadores, mude o valor dos ataques e bloqueios e colha o resultado depois. Tox e Guardião da Seiva Amarga exemplificam esse jogo. Veneno no Líder é uma rota de finalização mais concentrada em cartas como Viprax, não um efeito padrão de todo aplicador barato.

**Ramp é ferramenta, não um terceiro eixo.** Nas cartas novas, acelere criaturas de Natureza (como Safra Adiantada) ou recompense presença já estabelecida. Evite ramp genérico para qualquer plano. **Defesa é consequência, não um pacote separado.** Natureza resiste com corpos, bloqueios e Regeneração; Escudo, cura e proteção são o lado de Devoção numa parceria entre os domínios.

**Crivo para cartas novas:** ela ajuda a construir a mesa ou faz o oponente pagar por disputá-la? Se nenhuma das opções serve, a estética de planta ou fera não justifica colocá-la em Natureza pura. Esta direção não autoriza nerfs nem reclassificações retroativas.

## Fichas de design

### Cônega da Passagem

**Status:** primeira da fila de ideias; não implementada.
**Referência mecânica:** Archangel of Tithes (Magic), adaptada para taxar a formação, não cada criatura.
**Papel:** Épica de Devoção pura que segura ataques em grupo ou pressiona bloqueios em grupo. Sem Voo nem Vigilância: atacar com ela abre mão da proteção defensiva enquanto ficar exaurida.

**Ficha proposta (dados e texto final para o JSON):**

```json
{
  "name": "Cônega da Passagem",
  "set": 3,
  "type": "unit",
  "rarity": "epic",
  "essence": "devocao",
  "element": "luz",
  "cost": 4,
  "atk": 3,
  "hp": 5,
  "tribe": [
    "humano"
  ],
  "keywords": [
    "escudo"
  ],
  "art": "devocao/conega_da_passagem.webp",
  "text": "Constante: Se não estiver exaurida, o oponente paga (1) para declarar dois ou mais atacantes contra seu Líder. Quando ela ataca, ele paga (1) para declarar duas ou mais bloqueadoras contra ela.",
  "flavor": "Um peregrino passa. Um exército presta contas."
}
```

**Contrato de implementação:** A taxa é de um orbe de Momentum cheio, sem Bateria. É paga uma vez ao confirmar a respectiva declaração, não por criatura. No ataque, contam apenas os atacantes declarados contra o Líder protegido, não os que desafiam criaturas. No bloqueio, contam apenas bloqueadoras escolhidas manualmente contra a Cônega; interceptação automática por Provocação e efeitos que redirecionam dano não contam. Alvos já declarados não são removidos se uma Cônega entrar depois. Sem orbe para pagar, o jogador ainda pode confirmar com até uma criatura nessa parte da declaração. Múltiplas Cônegas defensoras não acumulam imposto; cada Cônega atacante conta apenas os próprios bloqueios. A regra vale para jogador e IA.

**Arte:** uma sacerdotisa humana de pé sozinha numa ponte de basalto, no limite de um claustro de peregrinos. Duas linhas de luz no piso fazem o portão parecer estreito quando uma formação tenta atravessar. Bastão de ofício curto, vestes claras sobre um manto de viagem, sem asas. A imagem é sobre uma guardiã que regula a passagem, não um anjo cobrador de tributo.

### Náufraga do Avesso

**Set 3 · Épica · Fluxo/Trevas · Criatura: Humano · Elemento: Água · Custo (4) · 3/4 · Rapidez 1**

**Ao Atacar (1x por turno):** Envia a última carta do seu deck ao Cemitério. Se for uma criatura com Ataque igual ou menor que o desta, invoca aquela criatura do Cemitério.

**Fantasia e arte.** Uma mergulhadora que resgata animais presos na face de baixo de um oceano suspenso. Na arte, ela cruza de cabeça para baixo a superfície escura, agarrada a um cabo preso às ruínas acima. Uma criatura translúcida emerge atrás dela, com as primeiras cores do amanhecer filtrando pela água. Traje de mergulho em tecido índigo, couro gasto e placas de madrepérola; acabamento limpo, sem excesso de partículas.

**Como joga.** Manipular o fundo vira preparação, e buffar o Ataque abre a lista de criaturas que ela pode resgatar. Mas é preciso expor a Náufraga no combate: não é uma ativada repetível nem gera valor ao entrar. Na resolução, compara o Ataque da Náufraga em campo com o da carta no Cemitério. Se ela não estiver mais em campo, só envia a carta; se o deck estiver vazio, não faz nada. A criatura resgatada aciona Ao Entrar normalmente, não participa desse ataque e precisa de espaço em campo.

**Playtest.** Testar tanto o ataque às cegas quanto um fundo preparado; a primeira preocupação é se os melhores Ao Entrar de baixo Ataque compensam demais o custo de esperar um ataque. Texto de efeito: 142 caracteres.

### Sismófago de Sal

**Set 3 · Mítica · Montanha · Criatura: Fera · Elemento: Pedra · Custo (4) · 0/5 · Sem palavras-chave inatas**

**Ao Entrar:** Escolhe um Líder.  
**Constante:** O dano que esta criatura sofreria é causado ao Líder escolhido em vez dela.

**Fantasia e arte.** Uma espécie de crustáceo cego sob salinas de altitude. Sua carapaça tem placas concêntricas que conduzem vibrações pelas veias de sal até outro ponto do terreno. A cena mostra a fera emergindo de um espelho raso de salmoura, sob luz branca de meio-dia, com ondas geométricas correndo por baixo da crosta. Nada de boneco, costuras ou estética de vodu.

**Como joga.** Todo o dano que a criatura sofreria é redirecionado, em cada ocorrência, sem teto e sem limite por turno. Um golpe de 7 contra ela redireciona 7 e ela não sofre dano nem dispara Ao Sofrer Dano. Calcula Armadura, Escudo e a parcela normal de Sobrepujança antes da troca de destinatário; o dano redirecionado mantém a fonte original, mas não conta como golpe direto contra o Líder para gatilhos de combate. Destruição direta e Banimento funcionam normalmente; não muda Indestrutível. Na interface, Cmd/Grande/XG trocam Líder por jogador. Basta indicar o destinatário, sem contador de uso.

**Playtest.** Conferir dano próprio, combate, dano de marcadores e duas ocorrências seguidas no mesmo turno: ambas redirecionam integralmente. Texto de efeito: 92 caracteres.

### Leilão das Alturas

**Set 3 · Mítico · Fluxo/Tormenta · Encantamento · Custo (5)**

**Na Sua Manutenção:** cada jogador revela a carta do topo do deck. Quem revelar o maior custo escolhe uma das duas e a exila. Pode jogá-la por (3) a menos até o fim do seu próximo turno. A outra vai para o fundo do deck de origem. Em caso de empate, ambas ficam no topo.

**Fantasia e arte.** Duas caravanas aéreas disputam lotes numa feira suspensa. Correntes de vento puxam o lote vencedor de um navio a outro, em meio a bandeirolas e plataformas de madeira sobre um vale aberto.

**Como joga.** Os dois podem vencer o leilão, embora ele só ocorra na Manutenção de quem controla o encantamento. O vencedor pode escolher a carta de qualquer jogador, não necessariamente a de custo maior. Ela fica visível no Exílio jogável do vencedor e segue seu timing normal, com custo mínimo de (0). Se não for jogada no prazo, volta para o fundo do deck de origem. Sem carta em qualquer um dos decks, não há leilão.

**Playtest.** Testar escolha da carta adversária, empate, deck vazio e o prazo de uma carta Lenta ganha na Manutenção do oponente. Não concede turno extra.

### Decreto do Trovão

**Set 3 · Épico · Tormenta · Feitiço Lento · Custo (4)**

Atordoa uma criatura inimiga à sua escolha. Causa 3 de dano a outra criatura inimiga à sua escolha, se houver. Você compra 1 carta e recarrega toda a sua Bateria.

**Fantasia e arte.** O foco é um raio que se bifurca no impacto: um ramo imobiliza, o outro estilhaça. Thorson aparece só de relance, distante, ligeiramente borrado ou fora de foco, mas reconhecível pela silhueta e pelo traje da arte oficial. Não é um retrato dele: o feitiço ocupa o primeiro plano.

**Como joga.** Feito para Thorson memorizar e relançar pelo Ao Atacar antes dos bloqueios. Atordoa uma ameaça e fere outra, sem concentrar ambos os efeitos no mesmo alvo. A cópia do Exílio pode atordoar também a segunda inimiga, se ela sofrer o dano e sobreviver. Com só uma inimiga, atordoa, compra e recarrega, sem causar os 3 de dano.

**Playtest futuro.** Conferir a resolução com uma e duas inimigas, a recarga total da Bateria e o lançamento da cópia Lenta no Ao Atacar. Só proposta; não implementada.

### 6/6 Inerte (nome a definir)

**Set e raridade a definir · Criatura · Custo (3) · 6/6 · Inerte**

**Exceção: conceito ainda aberto.** Este é um único item do banco, sem design fechado, nome, tribo, arte ou domínio definitivo. As três versões abaixo são alternativas para a mesma carta, mas também podem se tornar três cartas individuais depois. Não combine as três condições numa só carta.

1. **Bateria vazia (Tormenta).** Constante: pode atacar e bloquear mesmo Inerte enquanto sua Bateria estiver vazia. Gastar a Bateria libera a criatura; a recarga pode torná-la Inerte de novo antes do próximo combate.
2. **Última sentinela (Montanha).** Constante: pode atacar e bloquear mesmo Inerte enquanto não houver outra criatura aliada. A escolha é entre usar o 6/6 ou desenvolver a mesa.
3. **Mão vazia (Fúria).** Constante: pode atacar e bloquear mesmo Inerte enquanto você não tiver cartas na mão. Comprar ou devolver uma carta à mão pode tornar a criatura Inerte de novo.

**Precedente.** Usar Vharkess como referência para a exceção a Inerte: a condição libera atacar e bloquear, sem remover Inerte. Quando escolher uma versão, revisar o impacto de um 6/6 cedo e testar a condição em ambos os turnos.

### O Bosque Devora

**Set 3 · Épico · Trevas/Natureza · Feitiço Lento · Custo (3)**

Como custo adicional para lançar este feitiço, sacrifica uma criatura aliada. Você compra um número de cartas igual ao Ataque que ela tinha ao ser sacrificada.

**Fantasia e arte.** Raízes negras engolem uma fera colossal. No mesmo lugar, brota uma árvore nova, com os chifres da fera formando os primeiros galhos.

**Como joga.** Sem teto de compra. Registra o Ataque em campo no momento do sacrifício, incluindo bônus temporários. O sacrifício é pago ao lançar; se o feitiço for anulado, a criatura não volta e não há compra. Se resolver, a compra acontece em um único lote.

**Playtest futuro.** Conferir Ataque zero, bônus temporário e anulação depois de pagar o sacrifício. Só proposta; não implementada.

### Criatura com Milformas (nome a definir)

**Criatura · Palavra-chave inata: Milformas · Demais dados a definir**

**Milformas:** Esta carta conta como todas as tribos ao mesmo tempo, em qualquer zona.

**Como joga.** Milformas é palavra-chave, não tribo. A carta conta para buscas, filtros e efeitos que pedem uma determinada tribo, esteja no campo, no deck, na mão ou no Cemitério, entre outras zonas. Isso não muda seu tipo de carta, domínio ou elemento. Um requisito de tribo exclusiva é diferente: a criatura conta como Dragão, mas não é Dragão puro, então Milformas por si só não a torna elegível para o Dragão do Sino Partido.

**Em aberto.** Nome, custo, Ataque, Vida, domínio, raridade, set, outras habilidades e arte. Só proposta; não implementada.

### Orfebro

**Set 3 · Mítica · Fluxo/Trevas/Natureza · Criatura sem tribo · Custo (6) · 2/4 · Prontidão**

**Ao Entrar:** Destrói 3 dos seus orbes de Momentum permanentes, começando pelos vazios. Depois, você ganha 3 orbes de Momentum permanentes vazios.

**Condicional:** Para cada orbe de Momentum que você ganha, permanente ou temporário, Orfebro recebe 1 marcador +1/+1.

**Como joga.** Se ganhar os três orbes da entrada, passa de 2/4 para 5/7 sem aumentar seu total de orbes permanentes. Ganhar dois orbes temporários num mesmo efeito dá dois marcadores. O orbe novo da Manutenção também conta; recarregar um orbe existente não conta.

**Fantasia e arte.** Monstro sem espécie reconhecível, com raízes negras no lugar das costelas. Três orbes racham entre elas e renascem como frutos translúcidos, cheios de correnteza.

**Em aberto.** Definir como a entrada funciona com menos de três orbes permanentes. Só proposta; não implementada.

### Zerar os orbes permanentes (ideia aberta)

**Efeito:** Destrói todos os orbes de Momentum permanentes dos dois jogadores, cheios ou vazios. Não mexe nos orbes temporários, na Bateria nem nas cartas em campo.

**Primeiro protótipo:** Feitiço Mítico Lento, custo (7). Nome e domínio a definir; custo e raridade provisórios.

**Playtest futuro.** Testar sem trava primeiro. A mesa fica intacta, então quem já estiver na frente pode usar o feitiço para impedir a reação. Se virar só uma forma de consolidar vantagem, testar “Só pode ser lançado se você não controlar criaturas”. Não implementado.

### Belquisazar

- **Tipo:** Criatura Épica de Trevas · Sombra · Humano. **Set sugerido:** 3.
- **Custo:** (4). **Ataque/Vida:** 3/4. **Palavras-chave:** nenhuma.
- **Texto:** Ao Entrar: escolhe uma criatura inimiga. No fim do próximo turno do oponente, destrói aquela criatura se ela não tiver atacado naquele turno.
- **Regra:** declarar um ataque ao Líder ou desafiar uma criatura conta. A sentença não depende de Belquisazar continuar em campo; se a julgada sair de campo, não vale para a carta que voltar. Use o alvo normal, com Salvaguarda e proteções contra destruição funcionando como de costume.
- **Papel:** remoção anunciada. O rival tem como se salvar atacando, mas isso abre mão de manter o bloqueador pronto.
- **Arte (2:3):** rei de um banquete interrompido, sozinho à mesa. À luz das velas, ele percebe que a sombra do próprio trono aponta para ele. Sem letras ou cartas.
- **Frase:** “O silêncio é a única confissão que aceito.”

### Annie White

- **Tipo:** Criatura Épica de Fluxo · Gelo · Humano. **Set sugerido:** 3.
- **Custo:** (3). **Ataque/Vida:** 2/4. **Palavras-chave:** nenhuma.
- **Texto:** Ao Bloquear (1x por turno): após o combate, Congela a criatura bloqueada se ela ainda estiver em campo.
- **Regra:** trava no primeiro bloqueio confirmado no turno. Não corta o dano do ataque corrente; a ordem fica registrada mesmo se Annie morrer naquela troca. Não afeta uma cópia ou a criatura que sair e voltar.
- **Papel:** recompensa bloquear um atacante grande sem neutralizar o ataque atual. Abre uma janela real para Estilhaçar.
- **Arte (2:3):** guarda de um cais congelado firma os pés na última tábua intacta. Ao longe, o gelo se fecha onde alguém acabou de cruzar. Casaco de lã branca, céu cinza e luz de farol âmbar.
- **Frase:** “Pode passar. Voltar é outra história.”

### Evaristo

- **Tipo:** Criatura Incomum de Devoção · Humano. **Set sugerido:** 3.
- **Custo:** (3). **Ataque/Vida:** 2/3. **Palavras-chave:** nenhuma.
- **Texto:** Ao Entrar: até o início do seu próximo turno, na primeira vez que outra criatura aliada bloquear, ela recebe Escudo e você compra 1 carta.
- **Regra:** o Escudo chega depois de confirmar o bloqueio, mas antes do dano. Aplica às outras criaturas, não ao Evaristo; a espera criada pelo Ao Entrar permanece se ele sair de campo. Se ninguém bloquear, expira sem comprar.
- **Papel:** dá a Devoção um motivo para se preparar para o turno inimigo. Funciona com bloqueio voluntário ou Provocação, sem virar uma fonte recorrente de compras.
- **Arte (2:3):** zelador de um santuário, homem mais velho de mãos calejadas, amarra a fivela quebrada do escudo de uma jovem guarda antes de ela sair. Foco na confiança entre os dois, não em efeitos luminosos.
- **Frase:** “Vai. Eu seguro a porta.”

## Na gaveta

- **Novo tipo de carta centrado em personagens:** engavetado a pedido do Thiago. Ainda sem nome nem mecânica definidos.
- **Feitiço de Jeff e Dona Marta:** a arte dos dois em trajes dos anos 50–60 pode virar feitiço. Sem efeito, domínio ou custo definidos.
