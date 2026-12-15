# Instruções de trabalho do UCLA 1 (CSA Card Game, Godot)

Estas diretrizes são do UCLA 1. Para regras e implementação, consulte o motor em `scripts/engine/`, o catálogo em `data/cards/` e os registros em `data/cards.json`. Confirme no motor as regras que variam por formato; não trate números de outros projetos como regras daqui.

Releia este arquivo no início de cada novo lote de trabalho no UCLA 1, ao retomar o projeto depois de uma pausa e quando o guia mudar. Em trabalhos longos, releia a seção pertinente ao mudar de frente.

## Escopo, autonomia e verificação

- Antes de editar, confira o fluxo existente e o diff do repositório. Identifique a fonte de verdade e preserve mudanças já feitas pelo usuário ou fora do escopo.
- Resolva escolhas locais, necessárias e reversíveis sem interromper o trabalho. Antes de alterar a intenção do produto, mudar regras, contratos ou persistência ou fazer uma refatoração que atravesse vários subsistemas, proponha uma solução concreta e peça orientação. Enquanto isso, avance o que for independente.
- No fim, diga quais verificações realmente executou, em que ambiente e o que ficou sem validar.

## Ao criar cartas novas (lote, deck pré-montado, Líder, Campeã...)

Antes de propor ou escrever uma carta, leia por inteiro, se estiverem disponíveis na pasta de memória do projeto, `project_mystery_monsters.md` e `feedback_card_names.md`. Diga em uma linha a regra que tirou de cada uma. Na falta dessas referências, siga as diretrizes abaixo e indique que não pôde consultá-las.

- **Monstros misteriosos:** crie mais monstros, principalmente em raridades altas. Quimeras, criptídeos e criaturas de tribo desconhecida podem lembrar animais sem serem uma Fera (animal puro) ou um Demihumano (humanoide-animal racional). Quando fizer sentido uma tribo nova ou nenhuma tribo, proponha e pergunte antes de fixar. Confira o registro `tribe` em `data/cards.json` para não confundir tribos já existentes.
- **Nomes:** para cartas que não são Campeãs, uma abordagem possível é nome próprio com alcunha que vira sobrenome, como Aurelia Cabo-Solto, ou um neologismo que parece palavra real. Varie formatos no lote: nome de origens diferentes, sobrenome colado sem hífen, nome-adjetivo como Leva-Frascos. Evite repetir a mesma fórmula quando houver alternativas. Trevas e Devoção favorecem nomes sérios, fúnebres ou épicos quando combinam com a carta. Prefira nomes curtos, em torno de 20 caracteres quando isso não sacrificar a identidade.

## Identidade mecânica: Natureza

- Para cartas novas de Natureza, mantenha **dois eixos**: **Crescimento** (construir presença de mesa; fichas, Feras, Plantas e tribos são maneiras de fazê-lo) e **Veneno** (desgastar e punir a disputa pela mesa). Veneno no Líder é rota de finalizadores específicos, não padrão dos aplicadores baratos.
- **Não crie um eixo de ramp genérico.** Aceleração nova deve servir para jogar criaturas de Natureza ou recompensar uma mesa já estabelecida. A defesa de Natureza vem de corpos, bloqueios e Regeneração; proteção e Escudo ficam do lado de Devoção.
- Ao propor uma carta de Natureza pura, diga qual eixo ela atende: ajuda a construir a mesa ou cobra do oponente por disputá-la? Tema visual sozinho não basta. Não altere cartas existentes só para aplicar esta diretriz. Veja [o racional completo](docs/IDEIAS_FUTURAS.md#identidade-de-natureza-crescimento-e-veneno).

## 1. Procure o precedente antes de criar

- Reuse gatilhos catalogados, chaves/IDs, wording, elementos de UI e efeitos quando tiverem o mesmo significado. Por exemplo, o mesmo gatilho deve ter o mesmo identificador interno e o mesmo rótulo na interface. Evite criar uma palavra-chave para um efeito que não se pretende reaproveitar em breve.
- Em portes, use o UCLA 2 como referência mecânica quando cabível. O motor e as decisões do UCLA 1 são a fonte de verdade; não importe automaticamente sistemas, regras ou exceções de outro UCLA.

- Ao portar, confira na origem custo, raridade, texto, atributos e arte. Preserve a identidade e o papel da carta, mas adapte a implementação e o balanço ao UCLA 1. Use um JSON por carta. Prefira sinergias que façam sentido para o kit, com gatilhos, alvos e limites claros; teste os efeitos no motor em vez de só comparar o texto.

## 2. Mantenha a gramática das cartas

- Não flexione o nome de uma carta, nem o de uma ficha. Ao invocar ficha, indique entre parênteses que é uma ficha, seu X/X e as palavras-chave que tiver, seguindo os precedentes do UCLA 1.
- Fichas têm custo base (0), salvo fichas-cópia, que conservam o custo base da carta copiada. Isso não muda o custo das habilidades ativadas.
- Para custo, escreva “custa 1 de Momentum a mais”. Reserve “orbe de Momentum” para falar de orbes como recurso: ganho, contagem e gasto, por exemplo.
- O texto mostrado, o JSON e o comportamento do motor devem dizer a mesma coisa. Confira opções, custos, alvos, duração e restrições no fluxo real.

- Prefira o wording descritivo do jogo ("compra 1 carta"), sem copiar o imperativo de Magic. Use "você" quando evita ambiguidade sobre quem age ou recebe o efeito. Mantenha a terminologia de Momentum do UCLA 1.

- **Marcadores de carta** (inclusive +1/+1, Impulso e marcadores de status) só existem enquanto aquela carta está em jogo, na sua zona atual (campo, área de artefatos etc.). Por padrão, limpe-os no motor assim que a carta mudar de zona, salvo regra explícita da carta. Mudar de posição, de controle ou de forma sem mudar de zona não é sair daquela zona. Uma instrução explícita de transferir marcadores pode ler os valores antes da limpeza.
- Use `put_counters` e escreva «marcador +1/+1» para os ganhos permanentes simétricos que não devem acompanhar a carta entre zonas. Não converta bônus temporários, de um atributo só, efeitos de aura ou ganhos que deliberadamente acompanham a carta entre zonas (ex.: Dona Marta) em marcadores. Marcadores do jogador/Líder não são marcadores da carta no Santuário.

## 3. Varie autoria, espécies e tom

- Não parta sempre de humanos nem de humor. Varie espécies, formatos de nomes e tom entre cartas novas. Se o nome é cômico, a arte precisa acompanhar a piada; se é sério, não faça a arte parecer meme.
- Campeões usam nome próprio sem sufixo por padrão. Preserve as raras exceções antigas; não saia renomeando cartas existentes.

## Direção artística das cartas

- **Padrão: anexe a imagem do Cadete Ganha-Medalha à geração de artes do UCLA 1.** Use a arte do projeto (`assets/portraits/tormenta/cadete_ganha_medalha.webp`), não apenas uma menção ao nome no prompt. Siga outra referência de estilo quando Thiago indicar uma para aquela carta ou lote.
- O Cadete é referência **só de estilo visual e acabamento**: render semi-realista polido, textura limpa, materiais e luz cinematográfica controlada. Não copie o personagem, a pose, o uniforme, os símbolos, a composição, o cenário ou a paleta. Escolha esses elementos pela identidade de cada carta.
- Quando houver referência de personagem, espécie ou composição, dê a cada imagem seu papel no prompt, separado da função do Cadete. Confira a arte em tamanho de carta: rosto, gesto e elementos centrais precisam ficar legíveis sem disputar espaço com nome, badges ou palavras-chave.
- **Preferência artística atual do criador do UCLA 1:** cerca de um terço à metade das cartas novas segue uma direção fortemente inspirada na arte moderna de Magic: The Gathering. É uma proporção aproximada, não uma cota por lote nem a direção de todo o catálogo. Use a inspiração como linguagem visual, sem copiar nenhuma carta específica de Magic: crie personagens, composições, cenários e iconografia próprios do UCLA.

## 4. UI e VFX: valide no jogo

- Use a régua UI AAA Godot para hierarquia, contraste, legibilidade e interação. Confira na escala real da carta, em tela estreita e com mão ou mesa cheias quando relevantes. Preserve o visual estabelecido fora do escopo pedido.
- Use VFX AAA Godot e faça a auditoria sem perda visual: preserve a leitura do evento; elimine primeiro processamento invisível, repetido ou sem efeito perceptível antes de abrir mão de fidelidade.
- Pilhas são organização visual de fichas. Mostre quem participa do combate, com representação de horda quando necessário: nem ataques invisíveis, nem centenas de animações individuais.

- Prefira acabamento limpo, sem microrruído, e movimento com leitura clara em escala de jogo. Quando disponível, use o celular do Thiago como referência de desempenho. Reaproveite o desenho, as escalas de qualidade e os eventos que já existem; não emita gatilhos artificiais só para tocar uma animação.
- Otimize nesta ordem: remova trabalho invisível ou redundante; troque técnicas caras por equivalentes visuais; considere aproximação perceptual; só então reduza detalhes quando a carga exigir. Meça em carga representativa quando puder e separe números medidos de estimativas. Relate compromissos visuais relevantes.

## 5. Deck-code e visualização são entregas, não alterações de conta

- Use o catálogo da versão em trabalho e o validador real do formato. Gere o deck-code pelo jogo e decodifique e valide o resultado antes de entregar.
- Quando pedirem a imagem da grade, renderize as próprias cartas com o Godot e os componentes reais do projeto; não substitua por arte gerada ou um mockup.
- Não salve, sobrescreva ou apague decks na conta sem pedido explícito. Validações não devem tocar nos decks reais.

## Arquitetura e cuidados de Godot

- O motor é a fonte autoritativa das regras e das ações válidas; a UI coleta a intenção e apresenta o resultado. Separe dados das cartas, regras, estado da partida e apresentação. Mantenha uma fonte canônica, reuse eventos e contratos existentes e, ao mudá-los, atualize todos os consumidores necessários.
- Preserve o fluxo estabelecido de arrastar e soltar: uma carta não sai da mão até o motor aceitar a jogada. Não nomeie uma função estática `reload`, para evitar colisão com o método nativo. Mantenha interface e texto de carta em português. Use dados isolados em testes; não grave nos decks ou na conta reais.

## 6. Separe commit local, push e APK

- Quando pedirem para limpar a árvore, organize as mudanças em commits temáticos e preserve alterações fora do escopo. Verifique o estado final da árvore.
- Não faça push nem gere ou publique APK sem pedido. Aprovação para commit local não é autorização para push, build ou publicação.
- Diferencie no relato o que foi corrigido localmente, o que foi realmente testado no celular e o que foi publicado. Não conclua que a versão do telefone mudou só porque o projeto, o commit ou a configuração de exportação mudou.
