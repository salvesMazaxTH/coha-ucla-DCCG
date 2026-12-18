# UCLA 3.5: login Google e decks na nuvem

O UCLA 1 e o UCLA 3.5 usam a mesma conta Google no mesmo projeto Supabase.
Só o UCLA 3.5 usa a tabela `public.decks_ucla35` e seus 24 slots na nuvem por conta.
A migration não copia, move, exclui nem altera decks, slots ou tabelas do UCLA 1.

## No Supabase

1. Abra **SQL Editor → New query**. Cole e execute, por inteiro,
   `supabase/migrations/202612180001_decks_ucla35.sql`.
2. Em **Authentication → URL Configuration → Redirect URLs**, acrescente os
   endereços abaixo, sem remover os antigos nem alterar o **Site URL**:
   - `com.csa.ucla35://auth/callback` (Android)
   - `http://127.0.0.1:54323/auth/ucla35/callback` (Windows)
3. Deixe a configuração atual do provedor Google como está. O 3.5 usa o mesmo
   projeto Supabase; os URLs acima são os de retorno ao jogo, não o callback
   do provedor Google.

## No jogo

Use uma versão do UCLA 3.5 com o login reativado e entre na mesma conta Google.
O app 0.1 original não tinha a opção ativa. Os decks locais do 3.5 continuam no
dispositivo quando você está deslogado; eles não são apagados pela migration.
Os decks do UCLA 1 não aparecem na lista do 3.5, mesmo usando a mesma conta.
