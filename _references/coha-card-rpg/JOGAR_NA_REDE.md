# Jogar pela rede Wi-Fi

1. No PC anfitrião, abra `hospedar_rede.bat` e mantenha a janela aberta. O servidor mostra o endereço Wi-Fi e a página para baixar o aplicativo Android. É necessário ter Node.js instalado.
2. No Motorola, conectado ao mesmo Wi-Fi, abra `http://ENDEREÇO_DO_PC:8071/` e instale o APK. O COHA Card-RPG é um aplicativo separado do UCLA Card 2.
3. Nos dois aparelhos, abra o jogo, escolha **JOGAR NA REDE** e selecione o deck.
4. No PC anfitrião, toque em **CRIAR SALA**. No celular, abra **SERVIDOR**, informe o endereço Wi-Fi exibido pelo `hospedar_rede.bat` e salve.
5. O PC mostrará um código de quatro letras. Compartilhe-o com seu irmão. No celular, escolha **ENTRAR COM CÓDIGO**, digite as quatro letras no teclado da tela ou no teclado físico e confirme.
6. Quando o segundo jogador entrar, a partida começa. Cada jogador prepara suas jogadas e toca em **CONFIRMAR TURNO**; o turno resolve quando ambos confirmam.

O código evita que duas partidas LAN se misturem: cada sala recebe um código próprio e comporta dois jogadores. O anfitrião pode tocar em **COPIAR CÓDIGO**. Para sair, use **CANCELAR SALA** ou **MENU**; fechar o aplicativo sem sair libera a vaga após cerca de 90 segundos.

Se o Windows perguntar sobre o firewall, permita o Node.js nas redes privadas. Se o celular não conectar, confirme que os aparelhos estão na mesma rede e que o Wi-Fi não isola dispositivos. O endereço pode mudar quando o PC troca de rede.
