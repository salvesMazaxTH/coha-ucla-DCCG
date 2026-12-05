# Distribuição Android do UCLA 3

A alpha 0.1 usa o pacote Android `com.csa.ucla3`, com instalação independente do UCLA Card 2 (`com.csa.cardgame`).

No Windows, com o Godot 4.7.2, seus modelos de exportação Android, o SDK Android e o JDK configurados no editor, dê duplo clique em `gerar_apk.bat`. Ele incrementa `application/config/version` e o `version/code` Android, importa os recursos, gera o APK assinado em `build/android/ucla3.apk` e os arquivos assinados do atualizador em `build/update/`. A janela permanece servindo o APK e a atualização na porta 8071. Node.js e `keytool` do JDK também são necessários. Para gerar sem incrementar a versão, rode `powershell -ExecutionPolicy Bypass -File tools/build_android.ps1`.

Para exportar e servir a versão Web local, dê duplo clique em `atualizar_e_servir.bat`. Ele importa os recursos, exporta `build/web/index.html` e serve o resultado na porta 8060. O UCLA 3 não tem o servidor de partidas dedicado que o UCLA 2 iniciava, então esse lançador serve somente o export Web.

O servidor oferece o APK, `update.json` e `update.pck` na porta 8071 e mostra os endereços IPv4 da máquina. Para o atualizador do app conectar, a máquina deve estar no endereço configurado em `ucla3/updates/base_url` no `project.godot`, ou essa configuração deve ser atualizada antes do próximo APK. Ligue o celular à mesma rede. O atualizador verifica o manifesto ao abrir o jogo e ao retornar ao aplicativo. Pacotes compatíveis são ativados na abertura seguinte. Alterações que exigem APK passam pelo instalador do Android.

`gerar_apk.bat` incrementa a versão e o `version/code` Android antes do build, e define essa mesma versão como requisito mínimo do pacote. Para gerar manualmente sem incrementar, passe `-MinimumApk` conforme a necessidade ao chamar `tools/build_android.ps1`.

Guarde uma cópia privada de `.release-keys/`. A chave do APK permite que o Android instale futuras versões por cima desta. A chave do manifesto permite que o atualizador aceite os pacotes futuros. O servidor só entrega o APK, o PCK e o manifesto público.
