-- Deck storage dedicated to UCLA 3, linked to the same Google account as UCLA Card 2.
-- Separate table avoids mixing card data and account deck limits between the games.

create table if not exists public.ucla3_decks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  content jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint ucla3_decks_content_format check (
    jsonb_typeof(content) = 'object'
    and jsonb_typeof(content -> 'leader') = 'string'
    and jsonb_typeof(content -> 'cards') = 'object'
    and content ->> 'game' = 'ucla3'
  )
);

create index if not exists ucla3_decks_user_updated_idx
  on public.ucla3_decks (user_id, updated_at desc);

drop trigger if exists ucla3_decks_set_updated_at on public.ucla3_decks;
create trigger ucla3_decks_set_updated_at
before update on public.ucla3_decks
for each row execute function public.set_updated_at();

alter table public.ucla3_decks enable row level security;

drop policy if exists "Users can manage their own UCLA 3 decks" on public.ucla3_decks;
create policy "Users can manage their own UCLA 3 decks"
  on public.ucla3_decks for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on public.ucla3_decks from public, anon, authenticated;
grant select, insert, update, delete on public.ucla3_decks to authenticated;

create or replace function public.enforce_ucla3_deck_limit()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  max_decks constant integer := 24;
  current_count integer;
begin
  perform pg_advisory_xact_lock(hashtextextended(new.user_id::text, 0));
  select count(*) into current_count
  from public.ucla3_decks d
  where d.user_id = new.user_id;
  if current_count >= max_decks then
    raise exception 'ucla3_deck_limit_reached: at most % UCLA 3 decks per account', max_decks
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

drop trigger if exists ucla3_decks_enforce_limit on public.ucla3_decks;
create trigger ucla3_decks_enforce_limit
before insert on public.ucla3_decks
for each row execute function public.enforce_ucla3_deck_limit();
