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
