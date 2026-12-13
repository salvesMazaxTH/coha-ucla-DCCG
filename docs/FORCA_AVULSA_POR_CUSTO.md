# Força avulsa das cartas, por custo

Registro vivo dos testes headless do UCLA 1. A pergunta é **quanto esta carta melhora uma situação de jogo por si só?** Este documento não ranqueia decks e não estima win rate de PvP.

## Régua do teste — v1

- **Controle pareado:** a mesma situação roda com e sem uma cópia da carta no slot de teste. Mesa, recursos, mãos de apoio e seed ficam iguais no início. Nenhum deck real é usado como referência.
- **Bateria inicial:** 12 situações × 5 seeds por carta. Recortes: abertura (15), mesa disputada (15), atrás na mesa (10), topdeck (10) e janela de resposta (10). O motor real e a IA normal avançam até dois turnos de jogador; a partida pode terminar antes.
- **Índice de impacto:** diferença de avaliação em relação ao controle. Combina Vida, presença de mesa, cartas em mão e recursos; letal pesa mais. A carta testada não pontua só por ficar na mão. **Útil** = ganho de pelo menos 0,75 ponto; **piorou** = perda de pelo menos 0,75. Os números são pontos do índice, não pontos percentuais.
- **Como ler:** a mediana geral mostra o impacto típico; úteis/total mede frequência. As medianas por situação mostram onde a carta brilha. Média alta com mediana baixa pode sinalizar efeito forte, mas situacional.
- **Limites:** Provisões têm bateria à parte, sob regras de Grande Comandante. Não há Comandante ativo ou setup de combo/tribal montado para nenhuma carta nesta rodada. O resultado inclui como a IA usa a carta; não mede todo o teto. Não usar este ranking isoladamente para decidir nerfs.

## Custo 1

**2026-12-12 · Régua v1 · 52 cartas:** 21 criaturas, 17 feitiços, 6 artefatos e 8 Provisões. **3.120 comparações válidas**, 60 por carta. Catálogo local na base `6bb2f641` (Android 0.33, com as mudanças locais do projeto). Execução em um único Godot headless em prioridade baixa.

### Criaturas

| Carta | Mediana geral | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | --- |
| **Semente Teimosa** | **+3,66** | 45 | 0 | Maior mediana geral do lote; +3,66 em abertura e topdeck. |
| **Molly Piscaluz** | +2,82 | 45 | 0 | Melhor abertura (+3,72); também forte atrás na mesa (+1,86). |
| **Sentinela de Xisto** | +2,73 | 45 | 0 | Melhor criatura atrás na mesa (+1,98, arredondado). |
| Fada do Fogo | +3,06 | 40 | 0 | Segunda maior mediana entre criaturas; +3,06 em abertura e topdeck. |
| Acólito do Canto Baixo | +2,90 | 41 | 0 | Consistente; +3,23 em abertura e topdeck (arredondado). |

### Feitiços

| Carta | Mediana geral | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | --- |
| **Labareda** | **+2,81** | 36 | 5 | Maior mediana de feitiço no geral e melhor resultado em mesa disputada (+3,02). |
| **Maré Curativa** | +1,35 | **54** | 6 | Maior frequência de ganho; +10,18 nas janelas de resposta. |
| **Água Benta de Garrafinha** | +2,05 | 40 | 0 | Feitiço destaque em topdeck (+4,06). |
| **Atraso de Voo** | 0,00 | 18 | 0 | Melhor anulação no recorte de resposta (+11,46). |
| Oferenda ao Vazio | 0,00 | 7 | 0 | Alternativa situacional; +7,98 em resposta. |

### Artefatos

| Carta | Mediana geral | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | --- |
| **Amuleto do Primeiro Floco** | **+0,88** | **40** | 5 | Maior frequência de ganho entre artefatos. |
| Mala Sem Alça | +0,88 | 35 | 4 | Empatou na mediana com o Amuleto, mas ajudou menos vezes. |
| **Ampola Curativa** | +0,86 | 30 | **1** | Só um resultado negativo em 60; ajudou em metade dos cenários. |
| **Dentadura Postiça** | +0,75 | 32 | 0 | Maior impacto médio dos artefatos (+2,24), puxado por topdeck (+10,22 de mediana no recorte). |

### Provisões (Grande Comandante)

| Carta | Mediana geral | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | --- |
| **Água Restauradora** | **+2,05** | 45 | 0 | Maior mediana de Provisão nesta bateria. |
| Carga de Emergência, Despojos do Velório, Safra Adiantada e Lugar Guardado | +1,60 cada | 45 cada | 0 cada | Empate no cenário-base. Não extrapolar para os usos de arquétipo ou Santuário. |

**Anotação rápida:** Semente no geral; Molly na abertura; Sentinela pra estabilizar; Labareda pra disputar mesa; Atraso de Voo pra responder.

## Custo 2

**2026-12-12 · Régua v1 · 140 cartas:** 71 criaturas, 56 feitiços e 13 artefatos. **8.400 comparações válidas**, 60 por carta, sem incompletos. Mesma base de regras `6bb2f641` e mesmos estados, seeds, horizonte e avaliação do custo 1. Um processo Godot em prioridade baixa.

Nesta bateria, a mediana geral das criaturas e dos artefatos foi **zero**. Nenhuma carta desses dois tipos melhorou pelo menos metade dos 60 testes nesse horizonte. A IA frequentemente não baixou a carta de custo 2 antes do fim da janela, sobretudo quando disputava Momentum com a mão de apoio. Dentro desses dois tipos, os destaques abaixo usam a **média geral e recortes**, não uma falsa diferença de mediana. Os números são **pontos do índice**, não win rate.

### Criaturas

| Carta | Mediana geral | Média geral | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | ---: | --- |
| Cervo Musgoso | 0,00 | +3,76 | 28 | 0 | Maior média entre criaturas; melhor topdeck do lote (+12,57). |
| Vael | 0,00 | +3,74 | 28 | 0 | Praticamente empatado com o Cervo na média; +12,47 em topdeck. |
| Meteorologista Pessimista | 0,00 | +3,54 | 28 | 0 | Terceira maior média entre criaturas; abertura +5,08. |
| Sineiro Sem Pressa | 0,00 | +3,21 | 28 | 0 | Melhor abertura de todo o lote (+5,75). |
| Oráculo de Quartzo | 0,00 | +3,20 | 28 | 0 | Topdeck forte (+10,59) e abertura +5,08. |
| Guerreiro Ígneo | 0,00 | +3,02 | 28 | 0 | Terceiro entre criaturas no recorte de topdeck (+11,06). |

### Feitiços

| Carta | Mediana geral | Média geral | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | ---: | --- |
| Bola de Fogo | +3,03 | +3,89 | 45 | 0 | Melhor média e mediana geral do lote; topdeck +11,30. |
| Raio Encadeado | +3,02 | +2,52 | 46 | 0 | Mais vezes útil do lote (46/60); abertura +3,48. |
| Lança das Marés | +3,02 | +2,46 | 45 | 5 | Empata com Raio na mediana geral; mais resultados negativos. |
| Fio Desencapado | +2,81 | +2,29 | 36 | 0 | Melhor carta atrás na mesa (+2,97); mesa disputada +3,02. |
| Estilhaço Gélido | +2,81 | +2,09 | 36 | 0 | Empata na mediana geral com Fio; mesa disputada +3,02. |
| Devolução ao Remetente | 0,00 | +2,60 | 15 | 0 | Melhor resposta (+12,81); generalizar só para casos com alvos legais. |
| Feitiço Indeferido | 0,00 | +2,38 | 17 | 0 | Empate em resposta (+11,46). |
| Muralha Cara-de-Pedra | 0,00 | +2,38 | 17 | 0 | Empate em resposta (+11,46). |
| Tremor de Contenção | 0,00 | +1,71 | 5 | 0 | Resposta +9,34 quando o custo adicional é pagável. |

### Artefatos

| Carta | Mediana geral | Média geral | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | ---: | --- |
| Manoplas Incandescentes | 0,00 | +2,41 | 28 | 0 | Maior média de artefato; topdeck +10,41. |
| Antena de Varal | 0,00 | +2,35 | 28 | 0 | Melhor topdeck entre os artefatos (+10,86). |
| Coração da Montanha | 0,00 | +1,31 | 28 | 0 | Melhor abertura entre os artefatos (+2,88). |

**Anotação rápida:** Bola de Fogo no geral; Raio Encadeado em consistência; Sineiro Sem Pressa na abertura; Fio Desencapado pra recuperar mesa; Cervo Musgoso no topdeck; Devolução ao Remetente pra responder.

## Custo 3

**2026-12-13 · Régua v1.1 · 126 cartas:** 83 criaturas, 32 feitiços, 6 artefatos e 5 encantamentos. Sem Provisões elegíveis. **7.560 comparações válidas**, 60 por carta e nenhuma incompleta. Catálogo local na base `e4ae7553`, incluindo mudanças locais; Godot 4.7.2 headless, um processo com prioridade baixa.

**Correção v1.1:** o baralho provisório usado ao construir o cenário era curto demais para a mão inicial. Ao trocar o baralho pela situação de teste, a régua v1 mantinha a Fadiga já acumulada. Agora começa em zero para os dois lados. Situações, seeds, horizonte e função de avaliação continuam iguais. Os custos 1 e 2 acima são registros históricos v1; não use para comparar efeitos sensíveis à Fadiga sem rodar novamente.

O valor de Hora Extra Compulsória na primeira passagem (+23,02 de mediana) foi descartado: um replay confirmou que ela dava 32 de dano em vez de partir do primeiro tick de 2. Com a correção, ficou em +0,61 de mediana e +0,24 de média.

A carta de teste saiu da mão em 3.073 das 7.560 comparações (40,6%); 116 das 126 cartas tiveram mediana zero. Nesse horizonte curto, média e recortes ajudam a desempatar. Sair da mão não garante que a carta resolveu.

### Criaturas

| Carta | Mediana | Média | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | ---: | --- |
| Aurelia Cabo-Solto | +0,68 | +1,88 | 30 | 0 | Maior mediana (+0,68); Mais comparações úteis (30/60) |
| Alderion, Arauto da Primavera | 0,00 | +4,19 | 25 | 0 | Maior média (+4,19); Melhor abertura (+6,10) |
| Teodoro Sangue-Quente | 0,00 | +3,26 | 25 | 0 | Melhor topdeck (+13,99) |
| Vulnara | 0,00 | +2,56 | 25 | 0 | Melhor resposta (+2,90) |
| Kai | 0,00 | +3,40 | 25 | 0 | Entre as três maiores médias do tipo |
| Capitã Boné-de-Lado | 0,00 | +3,28 | 25 | 0 | Entre as três maiores médias do tipo |

### Feitiços

| Carta | Mediana | Média | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | ---: | --- |
| Repique da Queda | +1,60 | +1,81 | 38 | 1 | Maior mediana (+1,60); Mais comparações úteis (38/60); Melhor mesa disputada (+1,60); Melhor atrás na mesa (+1,80) |
| Queima de Arquivo | 0,00 | +3,46 | 25 | 0 | Maior média (+3,46); Melhor abertura (+3,55) |
| Brinde Envenenado | 0,00 | +2,32 | 26 | 0 | Melhor topdeck (+10,68) |
| Negação de Neraqa | 0,00 | +2,23 | 14 | 0 | Melhor resposta (+11,46) |
| Hora Extra Compulsória | +0,61 | +0,24 | 30 | 9 | Recalculada com Fadiga inicial zero |

### Artefatos

| Carta | Mediana | Média | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | ---: | --- |
| Garrafão Curativo | 0,00 | +1,18 | 25 | 0 | Maior média (+1,18); Mais comparações úteis (25/60); Melhor abertura (+1,39); Melhor topdeck (+4,05); Melhor resposta (+0,89) |
| A Fotocopiadora Primordial | 0,00 | +0,53 | 18 | 0 | Entre as três maiores médias do tipo |
| Moedor de Sucata | 0,00 | +0,53 | 18 | 0 | Entre as três maiores médias do tipo |

### Encantamentos

| Carta | Mediana | Média | Úteis / 60 | Piorou | Destaque |
| --- | ---: | ---: | ---: | ---: | --- |
| Vigília dos Sem-Túmulo | 0,00 | +0,89 | 23 | 0 | Maior média (+0,89); Mais comparações úteis (23/60); Melhor abertura (+1,35); Melhor resposta (+0,17) |
| O Tempo Fecha | 0,00 | +0,86 | 23 | 0 | Melhor topdeck (+2,58) |
| Oficina de Portas Abertas | 0,00 | +0,83 | 23 | 0 | Entre as três maiores médias do tipo |

**Anotação rápida:** maior média: **Alderion, Arauto da Primavera** (+4,19); abertura: **Alderion, Arauto da Primavera** (+6,10); mesa disputada: **Repique da Queda** (+1,60); recuperação: **Repique da Queda** (+1,80); topdeck: **Teodoro Sangue-Quente** (+13,99); resposta: **Negação de Neraqa** (+11,46).

## Próximas rodadas

**Custo 4:** ainda não rodado.

Para cada custo novo, acrescentar uma seção com **data, base do catálogo, versão da régua, cartas testadas e número de comparações válidas**. Separar criaturas, feitiços, artefatos, encantamentos e Provisões quando aplicável. Anotar o melhor geral, a melhor abertura da curva, o melhor resultado atrás na mesa, o melhor topdeck e a melhor resposta.

| Carta | Mediana geral | Úteis / válidos | Piorou | Destaque e ressalva |
| --- | ---: | ---: | ---: | --- |

Se mudarem as situações, o horizonte ou o cálculo do índice, dar um número novo à régua. Não tratar resultados de versões diferentes como uma comparação direta sem repetir a rodada anterior.
