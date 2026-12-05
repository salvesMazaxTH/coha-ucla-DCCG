# Partidas online do UCLA 3

O menu **ONLINE** usa o fluxo do UCLA 1: escolha um deck pré-pronto ou personalizado válido e use **CRIAR SALA**, **ENTRAR COM CÓDIGO** ou **RETOMAR PARTIDA**. O código tem 4 letras, sem I, L e O. A entrada também oferece o teclado de letras na tela. A iniciativa inicial é sorteada pelo motor.

## Iniciar o servidor

- Para o aplicativo Windows/Android, execute `iniciar_servidor_online.bat` no PC que hospedará as partidas. Ele mantém um servidor Godot sem janela gráfica na porta TCP 8072 enquanto a janela do terminal estiver aberta.
- Para o navegador, `atualizar_e_servir.bat` exporta e serve o jogo. `tools/serve_web.js` inicia o servidor de partidas quando a porta 8072 está livre e encaminha `/ws` para ele. O processo filho é encerrado quando o servidor Web é encerrado; um servidor preexistente é preservado.
- Alternativa por terminal: `godot --headless --path . --script scripts/net/match_server.gd -- 8072`.

No mesmo PC, o endereço em **SERVIDOR** é `ws://127.0.0.1:8072`. Em outro PC ou celular, use `ws://IP-DO-PC-HOSPEDEIRO:8072`. Os aparelhos precisam alcançar esse endereço e a porta TCP precisa estar acessível. O aplicativo também aceita um endereço `wss://` com certificado confiável. No navegador, a conexão usa automaticamente `/ws` na origem da página (HTTPS usa WSS).

O código identifica a sala dentro desse servidor: ambos os jogadores precisam usar o mesmo servidor UCLA 3. O servidor do UCLA 1 não executa as regras do UCLA 3. A versão do aplicativo e do servidor precisa coincidir.

## Autoridade e sigilo

- `scripts/net/match_server.gd` mantém uma instância real de `game_engine.gd` por sala. Cada ação passa pelas APIs existentes do motor, incluindo validação de deck, reserva de mana, alvo, sacrifício, Mobilidade, ativação e confirmação.
- A interface aguarda a resposta autoritativa de cada ação e usa `remote_engine.gd` apenas para consultas de apresentação. Não executa uma segunda partida local nem recebe a ordem dos decks.
- Durante a preparação, cada jogador recebe só o próprio plano e a própria mão. Sacrifícios e movimentos privados são calculados pelo motor para o controlador. O outro jogador recebe apenas o aviso de confirmação, sem conteúdo do plano.
- Depois de ambas as confirmações, o servidor entrega os eventos de resolução e um estado filtrado para cada jogador. O mesmo reprodutor sequencial da arena contra IA anima entradas, efeitos, combate, mortes e transbordo. Compras inimigas não incluem ID nem arte da carta.
- Escolhas obrigatórias de descarte são solicitadas ao dono da mão antes de enviar o resultado final da rodada. O jogador inimigo não escolhe nem recebe essa mão.
- Cada cliente vê o próprio jogador como posição 0. `online_protocol.gd` converte posições de jogador nos estados, eventos e alvos, preservando UIDs, espaços e Locais.

## Reconexão e saída

As credenciais da sala ficam em `user://ucla3_online.cfg`. A conexão tenta retomar automaticamente com o token da posição; ações em trânsito têm IDs para evitar execução duplicada. **RETOMAR PARTIDA** também funciona após reabrir o aplicativo. Salas vazias permanecem por 30 minutos, em memória; encerrar o servidor descarta suas salas.

Sair de uma partida pelo menu é uma desistência confirmada pelo servidor. O oponente recebe vitória. Uma queda de conexão conserva a posição para reconexão e não é tratada imediatamente como desistência.

## Verificações

- `tests/online_integration.gd`: dois clientes WebSocket, sala/código, mãos privadas, planejamento e desfazer, confirmação dupla, turnos, reconexão e desistência.
- `tests/online_arena_integration.gd`: dois controladores reais da arena, mão inicial, ações pela rede, replay e desbloqueio de Resolver.
- `tests/online_private_actions.gd`, com `online_fixture_server.gd`: sacrifício privado, descarte obrigatório, Mobilidade em um estado de partida controlado exclusivamente pelo servidor de teste.
- `tests/online_web_proxy.cjs`: criação de sala pela rota `/ws` do servidor Web.

Use dados de usuário isolados ao executar os testes. Eles configuram um endereço de teste e não devem usar a pasta de dados real do jogador. O servidor de teste usa uma porta separada, por exemplo 18073, passada depois de `--` tanto ao servidor quanto aos testes.
