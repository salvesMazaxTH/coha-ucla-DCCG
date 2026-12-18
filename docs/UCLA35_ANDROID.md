# Android do UCLA 3.5

O instalador deste checkout é **UCLA 3.5** (`com.csa.ucla35`). O UCLA 1 (`com.csa.cardgame`) fica instalado separadamente; dados, permissões de instalação e atualizações não são compartilhados.

- Primeira instalação (celular na mesma rede do PC): http://192.168.0.200:8071/
- Próximas versões: **Atualizar jogo** no menu do **UCLA 3.5**. Na primeira atualização, o Android pode pedir permissão para esse app instalar atualizações. O Android ainda pede confirmação antes de atualizar.
- No PC, `gerar_apk.bat` publica um novo APK assinado e inicia o servidor dedicado (porta 8071). O servidor do UCLA 1 (8070) não é reiniciado nem usado.
- Para verificar a compilação sem publicar, use `powershell -NoProfile -ExecutionPolicy Bypass -File tools/publish_android.ps1 -ValidateOnly`.
- As compilações seguintes devem usar a mesma chave de assinatura do 3.5. Ela é criada no perfil Windows deste PC e a senha é protegida pelo Windows (DPAPI); não vai para o Git, OneDrive, APK ou canal HTTP. Não apague ou regenere essa chave: trocar a assinatura quebra a atualização sobre versões já instaladas. Para migrar o publicador para outro PC, é necessário transportar a mesma chave com segurança.
- Se o IP da rede local mudar, atualize `UPDATE_HOST` em `scripts/ui/android_updater.gd` e mantenha o endereço antigo acessível para atualizar instalações existentes, ou reinstale por cima usando o APK assinado novo.
