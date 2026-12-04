# Login Google e decks na nuvem

O UCLA 3 usa a mesma autenticação Google e o mesmo projeto Supabase configurados no UCLA Card 2. O login funciona no export web e no executável desktop. A tela inicial permite entrar com Google ou continuar como convidado; o menu também permite conectar ou desconectar a conta.

Os decks do UCLA 3 ficam em `public.ucla3_decks`, separados da tabela `public.decks` do UCLA Card 2. Assim, os dados e o limite de 24 decks de cada jogo não se misturam, embora ambos usem a mesma conta Google.

## Configuração Supabase

O cliente já aponta para o projeto do Card 2 em `scripts/net/supabase_auth.gd`. A chave usada é publishable e pode estar no cliente; nunca coloque uma `service_role` ou chave secreta no jogo.

No projeto Supabase, habilite o provedor **Google** em Authentication → Sign In / Providers. Configure o cliente OAuth do Google e permita o URL público do export web em Authentication → URL Configuration → Redirect URLs. Para o executável desktop, permita também:

```text
http://127.0.0.1:54321/**
```

O callback do provedor Google deve ser o URL de callback do Supabase mostrado na configuração do provedor.

As tabelas `profiles` e `deck_match_stats` são compartilhadas com o UCLA Card 2. Se for configurar um Supabase novo, aplique primeiro as migrações `202610250001` a `202611150001` desta pasta, em ordem, e depois `202612040001_ucla3_decks.sql`. No projeto já usado pelo Card 2, aplique apenas `202612040001_ucla3_decks.sql`.

## Como os decks são guardados

Com a conta Google conectada, criar, editar e excluir decks usa `ucla3_decks` sob as políticas RLS do usuário autenticado. Cada deck leva o identificador `game: "ucla3"`. A conta pode ter até 24 decks do UCLA 3.

No modo convidado, o formato local existente continua em `user://custom_decks.json`. Depois de entrar com Google, o construtor oferece **IMPORTAR DECKS LOCAIS**. Cada deck local só é removido do dispositivo depois que o banco confirma a gravação; falhas deixam a cópia local intacta.
