# UCLA 3.5: partidas e Android na rede local

Este checkout é independente do UCLA 1. As salas e a instalação do Android não são compartilhadas.

- **Android:** no mesmo Wi-Fi do PC, abra `http://192.168.0.200:8071/` para instalar. Depois use **Atualizar jogo** dentro do UCLA 3.5. O Android distingue `com.csa.ucla35` de `com.csa.cardgame`.
- **Partidas:** no menu **Online**, escolha um deck, crie uma sala e compartilhe o código. O outro jogador entra com o código no próprio UCLA 3.5. A versão do cliente precisa bater com a do servidor.
- **Conta:** as salas locais não usam login do UCLA 1, nem sincronizam decks ou estatísticas com ele. Os decks do 3.5 ficam no app.

A máquina serve partidas e APK somente enquanto estiver ligada, conectada e com os serviços rodando. Se mudar de IPv4, atualize o endereço na tela **Servidor** do Android (porta 8062) e o endereço abaixo. Não exponha as portas do roteador à internet para usar a rede local.

Do checkout do 3.5, no PowerShell 7.4 ou superior:

```powershell
pwsh -NoProfile -File tools/start_ucla35_online.ps1 -LanAddress 192.168.0.200
node tools/serve_apk.js 8071
```

O primeiro comando inicia o proxy TLS (8062) e o servidor Godot em loopback (8063). O segundo serve um APK já publicado. As portas 8060, 8061 e 8070 são do UCLA 1; o `atualizar_e_servir.bat` deste checkout sobe apenas os servidores de partidas do 3.5 e pede confirmação antes de reiniciá-los. Para um novo APK, use o publicador do 3.5 e reinicie o servidor de partidas na nova versão depois que as salas terminarem. Preserve a chave de assinatura do 3.5: o Android exige a mesma assinatura para atualizar a instalação.
