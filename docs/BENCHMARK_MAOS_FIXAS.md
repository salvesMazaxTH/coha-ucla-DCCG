# Benchmark de núcleos com mãos fixas

## Rodada 1 — Odran contra Ronan (15/12/2026)

**Objetivo:** a IA do lado do Odran precisa sobreviver e assumir a mesa. Dominar a mesa não exige causar letal.

**Mãos iniciais (1 cópia de cada):**

- **Ronan:** Diabrete Sombrio, Rusco, Victória, Ronan, Ryeskarone, Bola de Fogo, Frenesi Escarlate.
- **Odran:** Sentença do Badalo, Odran, Confessor de Sangue, Última Badalada, Joio e Trigo, **Acólito do Canto Baixo, Isarelis e Lucien**. As três últimas foram selecionadas entre cartas legais no Comandante de Prior do Cerne.

**Configuração:** IA vs. IA no motor do UCLA 1; regras do Comandante normal (25 de Vida; 2 orbes permanentes no primeiro turno próprio, depois +1 por turno próprio; Bateria normal). Mesa vazia, mãos fixas de sete cartas, sem mulligan, carta extra de segundo jogador ou acesso ao Santuário. Decks vazios, compras desativadas inclusive por efeitos, sem Fadiga. Limite de oito turnos próprios por lado. Rusco começa na mão, não no deck.

**Critério:** domínio ao fim do recorte = jogador defensor vivo, mesa inimiga sem criaturas vivas e pelo menos 3 de Ataque total entre as criaturas vivas aliadas por duas viradas de turno consecutivas. Letal, domínio, sobrevivência sem domínio e derrota foram registrados separadamente. Não era obrigatório a carta Odran ficar em campo.

### Resultado

- **Triagem:** 13 trincas, 12 partidas por trinca (6 com cada lado começando), 156 partidas. Acólito + Isarelis + Lucien: **12/12** com domínio. Mantendo as duas primeiras e trocando Lucien por Brann: **6/12**.
- **Validação com sementes novas:** **64/64** com domínio (32/32 defensor começando e 32/32 defensor em segundo). Zero letais, derrotas ou execuções inválidas.
- **Exemplo com o defensor começando:** Odran 2/2 + Lucien 6/6 em campo, mesa inimiga vazia, Vida em 9 a 3 após o recorte. O lado do Ronan ainda tinha uma carta na mão.
- **Sementes:** 949100–949111 por trinca na triagem; 951000–951063 na validação. Paridade alterna a iniciativa (par: Odran começa).

O resultado é do cenário de mãos fixas e da IA atual; não é taxa de vitória de um deck completo nem previsão de PvP.

## Rodada 2 — Seymour e Nerithia

Mesma mão do Ronan, mesmas regras, horizonte e critério da Rodada 1. Saíram Isarelis, Lucien, Acólito do Canto Baixo e Última Badalada. Entraram Seymour, Nerithia Aun’Sael, Sineiro sem Pressa e Feitiço Indeferido. Permaneceram Sentença do Badalo, Odran, Confessor de Sangue e Joio e Trigo.

**Triagem:** 14 duplas, 12 execuções por dupla (sementes 949100–949111). Três empataram com 6/12 domínios e 6 derrotas: Sineiro + Feitiço Indeferido, Sineiro + Lobo de Tapete e Coroinha Pirotécnico + Sentinela Dorminhoca. Sineiro + Feitiço Indeferido foi a primeira empatada na ordem de triagem e avançou para validação; as outras duas não tiveram rodada de desempate. Duas duplas diferentes com Sentinela atingiram o limite de 700 decisões no fim do combate do turno 8, seis vezes cada. Essas 12 execuções não contaram como derrotas, e as duplas com travamentos não avançaram.

**Validação:** nas mesmas 64 sementes de validação da Rodada 1 (951000–951063), a mão escolhida dominou **26/64 (40,6%)** e perdeu **38/64**. Começando: 26 domínios e 6 derrotas em 32. Em segundo: 32 derrotas em 32. Sem letais do defensor, sobrevivências sem domínio ou execuções inválidas na validação.

**Exemplos:** começando, Feitiço Indeferido anulou a Bola de Fogo no primeiro turno e preservou o Sineiro. Num caso de domínio, terminaram Seymour 2/4 e Nerithia 4/5 contra mesa vazia, em 15 a 24 de Vida. Jogando em segundo, um caso de derrota terminou no turno global 11, com Victória 6/3 e Rusco ainda na mesa inimiga. A queda de 64 para 26 domínios é o efeito das quatro trocas combinadas neste cenário, não mede Seymour ou Nerithia isoladamente.

### Controle pareado — Rodada 2 com Cristal

Mesmas mãos, condições e 64 sementes (951000–951063), repetidas com e sem o Cristal de Momentum. Na versão com cristal, o fluxo nativo de manter a mão entregou um cristal apenas ao segundo jogador; as sete cartas fixas foram mantidas. Nenhuma outra regra mudou.

- **Odran começando:** 26 domínios e 6 derrotas, com ou sem Cristal para o lado do Ronan.
- **Odran em segundo:** 0 domínios e 32 derrotas, com ou sem Cristal para o lado do Odran.
- **0/64 resultados mudaram** no pareamento. **0/64 cristais foram jogados** pela IA, apesar de a carta estar na mão correta em todos os casos. Isso mede oferecer o Cristal à IA atual, não o potencial de uma linha que de fato o gaste.

### Reteste com prévias da IA habilitadas

Limitação descoberta depois: a classe de cenário usada nas primeiras rodadas desativava as cópias de estado que a IA normalmente usa (inclusive para o Cristal). Os resultados acima descrevem aquele cenário, mas a comparação da IA antiga com a nova precisa manter as prévias habilitadas. No novo isolamento, as cópias criadas pela IA também respeitam as regras do cenário: decks vazios, compras desligadas e sem Fadiga.

Nas 32 sementes em que o Odran joga em segundo (951001 a 951063, ímpares), com a mesma mão da Rodada 2:

| IA | Cristais jogados entre as 32 execuções com Cristal | Domínios com Cristal | Derrotas com Cristal |
| --- | ---: | ---: | ---: |
| Anterior, com prévias | 0 | 0 | 32 |
| Nova, com prévias | 32 | 0 | 32 |

As respectivas execuções sem Cristal também foram 32 derrotas por versão. Na semente 951001, a nova IA gastou o Cristal para adiantar Nerithia (terceiro turno próprio, global 6), não Seymour. Nessa semente, a morte veio no turno global 11 com a IA nova, contra 9 com a anterior. Não é uma média do tempo de sobrevivência.

A nova decisão compara as linhas sem e com o orbe temporário e considera pressão de letal, mesa e reserva de anulação. Os 12 testes focados do Cristal e os 15 testes de reserva de anulação passaram no Godot headless. Isso confirma mudança de decisão e preservação da reserva, não ganho de taxa de domínio neste confronto.

## Rodada 3 — Limpar sem morrer, jogando em segundo

**Critério aprovado:** terminar vivo e sem criaturas inimigas em campo; não é preciso manter presença aliada. Mesmo recorte de oito turnos por lado, mão do Ronan intacta, IA nova do Cristal, prévias habilitadas e as 32 sementes ímpares 951001–951063. O núcleo comum do defensor foi Sentença do Badalo, Odran, Seymour, Sineiro sem Pressa e Feitiço Indeferido.

| Dupla restante | Sobreviveu | Limpou e sobreviveu |
| --- | ---: | ---: |
| Nerithia + Joio e Trigo | 0/32 | 0/32 |
| Maria Helena + Joio e Trigo | 0/32 | 0/32 |
| **Maria Helena + Expurgo Sagrado** | **32/32** | **32/32** |
| Nerithia + Expurgo Sagrado | 0/32 | 0/32 |

Na semente 951001, Maria Helena entrou no terceiro turno próprio com o Cristal; o Expurgo entrou no sexto e deixou os dois campos vazios. A rodada fechou em 3 a 38 de Vida. Trocando apenas Maria Helena por Nerithia, ela entrou no mesmo terceiro turno, mas o defensor morreu no turno global 11, antes de chegar ao sexto turno próprio para lançar Expurgo. Os números valem para estas mãos e este piloto, não para partidas completas.
