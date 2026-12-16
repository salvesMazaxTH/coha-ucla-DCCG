# Rede neural experimental para a IA

Esta etapa coleta partidas de `SimpleAI` usando o `GameState` real e treina um avaliador pequeno de posições com NumPy. A inferência em `NeuralPosition` é GDScript, sem Python nem biblioteca de machine learning no Android. Ela recebe contagens públicas e estatísticas de mesa, sem ler o conteúdo do deck ou as cartas ocultas na mão adversária.

## Coleta e treinamento no PC

```powershell
New-Item -ItemType Directory -Force build/neural
godot --headless --path . -s tools/neural_collect.gd -- build/neural/partidas.jsonl 100 fogo agua 1000
python tools/neural_train.py build/neural/partidas.jsonl --output build/neural/candidato.json
```

O coletor sobrescreve o arquivo de saída; use nomes e sementes distintos em outros lotes. Ele descarta partidas incompletas. O treinador requer Python com NumPy, separa a validação por partida e imprime o erro de Brier; resultados dependem dos decks e das sementes usados. Dividir por partida evita misturar posições da mesma partida, mas não substitui a avaliação contra decks e sementes inéditos.

O modelo produzido é **experimental** e não é ativado no jogo. Quando um simulador define `neural_experimental` no jogador e carrega um modelo compatível, a IA pode reordenar até quatro criaturas da mão sem efeitos; as demais jogadas continuam seguindo a IA atual. As cópias substituem decks, zonas ocultas e a mão adversária por cartas neutras fixas, e usam uma semente independente do estado real. Essa aproximação não prevê o conteúdo real dessas zonas nem representa todas as regras e não deve ser interpretada como uma simulação perfeita.

Para comparar os dois lados com as mesmas sementes (use sementes e decks fora dos dados de treinamento):

```powershell
godot --headless --path . -s tools/neural_compare.gd -- build/neural/candidato.json 20 fogo agua 50000
```

Relate partidas incompletas e empates, além de vitórias e derrotas. O teste alterna qual lado usa a rede, mas decks diferentes e amostras pequenas ainda podem enviesar resultados. Antes de ativar no jogo, é necessário validar contra mais decks e sementes inéditas, medir tempo de decisão no Android e incluir um modelo aprovado na exportação. A simples existência do arquivo não melhora a IA jogável.

## Checkpoint de 15/12/2026: comparação pareada

O comparador aceita um sexto argumento opcional, um caminho **novo** para JSONL. Com ele, cada semente roda três partidas: controle com SimpleAI dos dois lados, rede no assento 0 e rede no assento 1. As três usam os mesmos decks, semente e assento inicial. Um registro é salvo por semente; o resumidor calcula o ganho apenas nas sementes com três resultados válidos. O tempo medido inclui a ação inteira da IA no motor, não só a inferência.

```powershell
godot --headless --path . -s tools/neural_compare.gd -- build/neural/checkpoint_174_20261215.json 2 metalica glacial 340000 build/neural/comparacao_340000.jsonl
python -B tools/neural_summarize.py build/neural/comparacao_340000.jsonl
```

- **Teste inédito do checkpoint de 174 partidas:** 24 sementes (6 por confronto), 72 partidas, sendo 48 com rede e 24 controles. Confrontos no Padrão: Metálica × Glacial, Vegetal × Obscura Lento, Elétrica Greedy × Maré Consagrada e Ignisar Controle × Serene Vigília. Rede **24–24**, sem empates ou partidas incompletas; **nenhum vencedor mudou** em relação ao controle. Tempo médio por ação no PC: **8,74 ms sem rede / 9,16 ms com rede** nessa rodada. Não é uma medição de desempenho no celular.
- **Reteste instrumentado:** 8 das mesmas sementes, 16 partidas com rede e 8 controles. Todos os 24 resultados e contagens de ações por lado coincidiram com a rodada anterior. Em 589 chamadas que chegaram à triagem, houve **1 ranking de duas ou mais opções** e **0 mudanças no primeiro candidato elegível**. Em 41 chamadas havia só uma candidata: o piloto agora nem copia a partida nesses casos. A telemetria é só do simulador. Os sete checks focados em Godot passaram.
- Não houve treino novo nem ativação no jogo. Os lotes instrumentados foram rodados um por vez, com prioridade baixa e teto de 900 MB; pico observado de 642 MB. Godot ainda registrou avisos de objetos retidos no encerramento dos lotes. Os JSONL deste checkpoint ficam em `build/neural/paired_20261215_2100` e `build/neural/telemetry_20261215_2100`.

**Próximo passo:** o problema observado é de cobertura, não evidência de que faltou treino. Abrir o ranking para um conjunto pequeno de jogadas com Ao Entrar determinístico e sem escolha, mantendo legalidade, orçamento e a informação oculta intactos. Primeiro medir quantas decisões reais passam a ser alcançadas e o tempo por ação; só depois comparar força novamente com sementes e decks novos. Não promover o modelo atual para a IA jogável.

## Segundo piloto: Ao Entrar automático

A opção experimental `enter` mantém o mesmo checkpoint e a mesma validação de jogada, reserva de anulação e limite de quatro prévias. Ela também aceita criaturas com até dois efeitos fixos de entrada, como compra própria (só a contagem, usando cartas neutras como substitutas), cura, dano, orbes ou invocação de ficha conhecida sem efeitos. Ignora escolha manual de alvo, custos extras, efeitos opcionais ou condicionais e ações de busca ou aleatoriedade. Se a prévia não resolve por completo, ela não é pontuada. Um letal já resolvido é priorizado acima da estimativa do modelo. A política não é ativada na IA jogável.

Para comparar, repita o comando acima com a última palavra `plain` ou `enter` e use caminhos de JSONL distintos, mantendo as mesmas sementes. O resumidor aceita só uma política por chamada. O formato antigo sem a última palavra continua usando `plain`.

- **Teste:** 8 sementes inéditas, 4 por confronto (Sengoku × Hermes e Gryskarchu × Rai), com ambos os assentos e controle. Foram 24 partidas por política, incluindo 8 controles repetidos, e nenhuma incompleta. Controles coincidiram entre as políticas. Os JSONL ficam em `build/neural/enter_20261215_2108`.
- **Cobertura:** em 380 chamadas por política, abrir Ao Entrar passou de **0 para 7** comparações com duas ou mais opções. Das 15 prévias geradas, 13 foram de criaturas com Ao Entrar. **Nenhuma primeira opção mudou** nessas sete comparações, e nenhum vencedor mudou contra o controle: ambas as políticas ficaram 8–8.
- **Validação:** 16 checks no Godot, incluindo a rede preferir uma criatura que cura ao entrar em vez de um corpo maior num cenário controlado e priorizar dano letal na entrada. Durante os lotes, um Godot por vez, prioridade baixa, pico de memória de 517 MB. Sem medição no Android.

**Próximo passo:** coletar estados em que as duas jogadas levam a consequências diferentes e comparar a preferência da rede com uma referência útil (decisão humana ou continuação simulada). Aumentar a cobertura já deu escolhas ao modelo; não há evidência ainda de que o checkpoint atual escolha melhor que a regra antiga.
